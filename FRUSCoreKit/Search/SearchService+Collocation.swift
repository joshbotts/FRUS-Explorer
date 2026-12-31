// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

#if canImport(FTS5Store)
import FTS5Store
#endif
#if canImport(WordCloudKit)
import WordCloudKit
#endif

// MARK: - SearchService + collocation

/// The collocation panel's measure over a retained result set. It reads the service's pipeline and what
/// the query looks for, and tokenises through WordCloudKit with a tagger its caller gives: the app's form,
/// which awaits NaturalLanguage's readiness gate and passes NaturalLanguage's tagger, stays the app's.
///
/// Version history:
///   1.0 — Session 2026-10-04 (FRUSCoreKit, part 2): moved out of `SearchService.swift` verbatim
///         when the service moved into FRUSCoreKit
///   1.1 — #1608: the reference is a `KeynessReference`, and the ranking is told the form the
///         tokenizer counted in
///   1.2 — 2026-11-24 (FRUS Explorer Light, S29b): back in FRUSCoreKit, public, which now depends on
///         WordCloudKit: the pass counts with the tagger its caller gives, S29a's `WordCloudTagger`, and
///         the app's form awaits the gate and passes NaturalLanguage's
///   1.3 — 2026-12-28 (row L185): it reads around what the search found, by the matcher the passages in the list and the
///         concordance use (``KeywordMatcher``): around a phrase and not each of its words, and around an exact word, a
///         wildcard, a word with a hyphen and one typed without its accent, which it had nothing to rank for. Every word a
///         search looks for is left out of the ranking
///   1.4 — 2026-12-31 (row L199): it reads the documents' text beside the pipeline, as the service's other questions are asked
extension SearchService {

    /// Words the query's matches keep company with, ranked by how distinctive that company is.
    ///
    /// ## Why this takes the whole retained set where the concordance takes a page
    /// The concordance shows *these lines*, so it must agree with the rows on screen. A collocation
    /// is a *measure*, and a measure over twenty-five documents cannot clear its own floor: a page
    /// yields ~400 window tokens across ~290 distinct lemmas, so almost nothing reaches three
    /// occurrences and the panel reads as broken rather than bounded. Measured on the real index:
    /// the whole retained iOS set is 4.3 MB and about 1.4 s; a page is 0.1 MB and empty.
    ///
    /// ## The bound is on MATCHES, not documents or bytes
    /// Cost has two drivers and they scale differently. Bytes drive the fetch and the scan; matches
    /// drive the `NLTagger` pass, which is the expensive one — measured at 80,124 surviving
    /// tokens/sec, a dense query over a full macOS set is 6.4 s of tagging against 4.2 s of
    /// everything else. A byte cap leaves that unbounded. `maxMatches` caps the term that actually
    /// costs, and ``CollocationResult/wasBounded`` reports when it bit.
    ///
    /// - Parameters:
    ///   - results: the retained result set — everything the user could page to, not the page.
    ///   - parameters: the executed query, for what it looks for (``keywordAnchors(from:)``).
    ///   - windowSize: words either side of each match.
    ///   - configuration: the resolved live tokenisation. The caller resolves it on the main actor.
    ///   - reference: the corpus reference the caller read for `configuration.languageAnalysis`, so
    ///     it is counted in the form the tokenizer counts in (#1608).
    ///   - tagger: the tagger whose walks the tokenizer reads (S29a). A tagger that warms up before its
    ///     first walk is awaited by its host before this is called: the app's form awaits
    ///     NaturalLanguage's readiness gate, then passes its tagger. The reference must be the one
    ///     looked up for this tagger's identity.
    ///   - maxMatches: the match budget, ``collocationMatchBudget(windowSize:)`` by default.
    public func collocation<Tagger: WordCloudTagger & Sendable>(
        for results: [SearchResult],
        parameters: SearchParameters,
        windowSize: Int,
        configuration: CollocationConfiguration,
        reference: KeynessReference,
        tagger: Tagger,
        maxMatches: Int? = nil
    ) async throws -> CollocationAnalysis.Outcome {
        let maxMatches = maxMatches ?? Self.collocationMatchBudget(windowSize: windowSize)
        // The matcher the passages in the list and the concordance use, so the places read around are the words the reader
        // sees marked. For a `NEAR(a b, N)` search it finds each word where it stands near the other, so the collocates are of
        // the pair: the right reading of "what appears near this query".
        let matcher = KeywordMatcher(Self.keywordAnchors(from: parameters))
        guard !results.isEmpty, !matcher.anchors.isEmpty else { return .unavailable(.noMatches) }

        var counts: [String: Int] = [:]
        var strayWords = Set<String>()
        var windowTokenCount = 0
        var documentsScanned = 0
        var anchorCount = 0
        var omittedAnchorCount = 0
        var budgetSpent = 0
        var documentsOffered = 0

        // Chunked the way every other bulk body-text reader in the app is: one keyed fetch per 400
        // documents, scanned, then dropped. The whole retained set is never resident at once, which
        // is what keeps a search of 15,000 results from holding tens of megabytes of prose.
        var offset = 0
        while offset < results.count, budgetSpent < maxMatches {
            try Task.checkCancellation()
            let chunk = results[offset..<min(offset + Self.collocationChunkSize, results.count)]
            offset += Self.collocationChunkSize
            let keys = chunk.map { WordCloudDocumentKey(volumeId: $0.volumeId, documentId: $0.documentId) }
            let bodies = try await asking { try await $0.documentBodyTextsByKey(forKeys: keys) }

            // The scan is per-document and independent, so it fans out. Measured single-threaded, a
            // dense macOS set is ~2.7 s of scanning alone; this is the difference between a panel
            // that appears and one that looks hung.
            let scans = await withTaskGroup(of: CollocationWindow.DocumentScan.self) { group in
                for result in chunk {
                    guard let body = bodies["\(result.volumeId)/\(result.documentId)"] else { continue }
                    group.addTask {
                        CollocationWindow.scan(body: body, of: result, matcher: matcher, windowSize: windowSize)
                    }
                }
                var collected: [CollocationWindow.DocumentScan] = []
                for await scan in group { collected.append(scan) }
                return collected
            }

            // Runs are joined with a newline, never a space: two passages from opposite ends of a
            // document are not a sentence, and the lemmatiser is context-dependent. A line break is
            // the cheapest boundary it respects.
            var windowText: [String] = []
            documentsOffered += chunk.count
            for scan in scans {
                documentsScanned += 1
                anchorCount += scan.anchorCount
                omittedAnchorCount += scan.omittedAnchorCount
                budgetSpent += scan.anchorCount
                strayWords.formUnion(scan.strayWords)
                windowText.append(contentsOf: scan.runs)
            }
            if !windowText.isEmpty {
                // One tokenizer pass per CHUNK rather than per window: NaturalLanguage's tagger builds a
                // fresh `NLTagger` on every call, and a window-at-a-time loop would construct thousands.
                windowTokenCount += configuration.tokenizer
                    .accumulate(from: windowText.joined(separator: "\n"), into: &counts, tagger: tagger)
            }
        }

        // The query's own terms, in the form the collocates are counted in, so the exclusion
        // compares like with like. Stems would not match — the counts are lemmas, or printed forms
        // on a launch with no lemmatiser (#1608), and the same tokenizer makes both. Those the texts hold apart from any
        // match are the query's own as well: the *militarily* of `NEAR(militar* europ*, 5)` that stands near no *Europe*.
        var anchorLemmas: [String: Int] = [:]
        configuration.tokenizer.accumulate(
            from: (Self.searchedWords(from: parameters) + strayWords.sorted()).joined(separator: "\n"),
            into: &anchorLemmas, tagger: tagger)

        return CollocationAnalysis.rank(
            counts: counts,
            windowTokenCount: windowTokenCount,
            anchorLemmas: Set(anchorLemmas.keys),
            windowSize: windowSize,
            documentsScanned: documentsScanned,
            documentsInScope: results.count,
            // What the BUDGET stopped, distinct from what simply had no cached body text.
            // `documentsScanned < documentsInScope` conflates the two, and a scan that covered
            // everything it was offered must not report itself as truncated.
            documentsOffered: documentsOffered,
            anchorCount: anchorCount,
            omittedAnchorCount: omittedAnchorCount,
            // The form the neighbours were ACTUALLY counted in, read off the tokenizer that counted
            // them, so the ranking cannot be told one form while holding counts of the other.
            wordForm: configuration.tokenizer.wordForm,
            reference: reference
        )
    }

    /// Window tokens collected before the scan stops — the budget on the term that actually costs.
    ///
    /// 200,000 surviving tokens is about 2.5 s of tagging at the measured 80,124 tokens/sec. That
    /// covers every iOS result set outright and every sparse macOS one; it clips only a dense query
    /// over a full macOS set, where the collocates drawn from a 200,000-token sample are
    /// statistically indistinguishable from those drawn from the whole.
    public static let collocationTokenBudget = 200_000

    /// Matches affordable at a given window size.
    ///
    /// The budget is on TOKENS, not matches, because a match is not a fixed amount of work: at ±10 a
    /// match contributes ~10 surviving tokens, at ±50 about five times that. A fixed match budget
    /// calibrated at ±10 would let the ±50 the picker offers cost five times its measurement — 12 s
    /// where 2.5 s was intended, on a control the user is invited to move.
    public static func collocationMatchBudget(windowSize: Int) -> Int {
        // ~48% of raw words survive stopwording and the length floor, measured corpus-wide:
        // 1,286 MB of body text yields 94.6M surviving tokens, ~13.6 bytes each against ~6.5
        // bytes per raw word.
        let tokensPerMatch = max(1, Int((Double(2 * windowSize) * 0.48).rounded()))
        return max(1, collocationTokenBudget / tokensPerMatch)
    }

    /// Documents per keyed body-text fetch, matching every other bulk reader in the app (400 pairs
    /// is 800 binds, under SQLite's 999-variable limit).
    public static let collocationChunkSize = 400
}
