// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
@testable import FRUSExplorer

// MARK: - WordCloudBenchTests

/// Tests the Word Cloud settings bench (S-5b) — the "Keeps N of M terms" arithmetic and the
/// canned sample it falls back to.
///
/// The point of the bench is that a threshold visibly costs something. These tests are mostly
/// assertions that each control actually moves the number, which is exactly the property that
/// failed the first time it was built: the sample was the *head* of a cached cloud, where every
/// count is in the hundreds, so no threshold could touch it.
struct WordCloudBenchTests {

    private func evaluate(_ sample: [TermCount],
                          minLength: Int = 3,
                          minCount: Int = 1,
                          filterMarkings: Bool = true,
                          includeDiplomatic: Bool = true,
                          extraStopwords: Set<String> = [],
                          lens: WordCloudLens = .allTerms) -> WordCloudBench {
        WordCloudBench.evaluate(
            sample: sample,
            tuning: WordCloudTuning(minimumLength: minLength,
                                    minimumCount: minCount,
                                    foldPlurals: true,
                                    filterMarkings: filterMarkings),
            lens: lens,
            includeDiplomatic: includeDiplomatic,
            extraStopwords: extraStopwords,
            isFromUserCorpus: false)
    }

    // MARK: - The controls bite

    /// Raising the minimum length must drop terms, or the control is decoration.
    @Test("Minimum length removes shorter terms")
    func minimumLengthBites() {
        let sample = [TermCount(term: "war", count: 10),
                      TermCount(term: "treaty", count: 10),
                      TermCount(term: "negotiation", count: 10)]
        #expect(evaluate(sample, minLength: 3).keptCount == 3)
        #expect(evaluate(sample, minLength: 4).keptCount == 2)
        #expect(evaluate(sample, minLength: 7).keptCount == 1)
        #expect(evaluate(sample, minLength: 20).keptCount == 0)
    }

    /// The occurrence threshold applies to the sample's own counts.
    @Test("Minimum occurrences removes low-count terms")
    func minimumCountBites() {
        let sample = [TermCount(term: "treaty", count: 9),
                      TermCount(term: "armistice", count: 4),
                      TermCount(term: "blockade", count: 1)]
        #expect(evaluate(sample, minCount: 1).keptCount == 3)
        #expect(evaluate(sample, minCount: 5).keptCount == 1)
        #expect(evaluate(sample, minCount: 10).keptCount == 0)
    }

    /// A word the user has hidden must not appear in the preview of what is kept.
    @Test("The user's hidden words are removed")
    func hiddenWordsBite() {
        let sample = [TermCount(term: "treaty", count: 9), TermCount(term: "armistice", count: 9)]
        #expect(evaluate(sample).keptCount == 2)
        let trimmed = evaluate(sample, extraStopwords: ["treaty"])
        #expect(trimmed.keptCount == 1)
        #expect(trimmed.kept.first?.term == "armistice")
    }

    /// Classification markings are what the markings filter exists to remove. "confidential" is
    /// pinned as present in the bundled markings layer by `WordCloudCriteriaTests`.
    @Test("The markings filter removes classification chrome")
    func markingsBite() {
        let sample = [TermCount(term: "confidential", count: 9),
                      TermCount(term: "armistice", count: 9)]
        #expect(evaluate(sample, filterMarkings: true, includeDiplomatic: false).keptCount == 1)
        #expect(evaluate(sample, filterMarkings: false, includeDiplomatic: false).keptCount == 2)
    }

    /// Multi-word markings only ever reach a cloud through the entity path — the word path
    /// rejects anything containing a space before the markings check is even consulted. That is
    /// exactly the false positive the filter was written for ("Top Secret" tagged as a place),
    /// so it is worth pinning at the grain where it happens.
    @Test("Multi-word markings are dropped from entity lenses")
    func multiWordMarkingsInEntityLenses() {
        let sample = [TermCount(term: "top secret", count: 9), TermCount(term: "havana", count: 9)]
        let filtered = evaluate(sample, filterMarkings: true,
                                includeDiplomatic: false, lens: .places)
        #expect(filtered.keptCount == 1)
        #expect(filtered.kept.first?.term == "havana")
        #expect(evaluate(sample, filterMarkings: false,
                         includeDiplomatic: false, lens: .places).keptCount == 2)
    }

    /// The diplomatic-boilerplate layer is opt-in and strictly additive; "telegram" is its probe
    /// word, pinned by `WordCloudStopwordsTests`.
    @Test("The diplomatic layer removes boilerplate")
    func diplomaticLayerBites() {
        let sample = [TermCount(term: "telegram", count: 9), TermCount(term: "armistice", count: 9)]
        #expect(evaluate(sample, includeDiplomatic: true).keptCount == 1)
        #expect(evaluate(sample, includeDiplomatic: false).keptCount == 2)
    }

    // MARK: - Agreement with the tokenizer

    /// The bench must not claim a term survives when the cloud would drop it. Both sides run the
    /// same predicate; this pins that they are wired to the same one.
    @Test("Kept terms are exactly those the tokenizer accepts")
    func agreesWithTokenizer() {
        let sample = WordCloudBench.canonicalSample
        let tuning = WordCloudTuning(minimumLength: 5, minimumCount: 2,
                                     foldPlurals: true, filterMarkings: true)
        let tokenizer = WordCloudTokenizer.configured(
            tuning: tuning, lens: .allTerms, includeDiplomatic: true, extraStopwords: [],
            wordForm: .dictionary)
        let bench = WordCloudBench.evaluate(sample: sample, tuning: tuning, lens: .allTerms,
                                            includeDiplomatic: true, extraStopwords: [],
                                            isFromUserCorpus: false)
        let expected = sample.filter { $0.count >= 2 && tokenizer.accepts($0.term.lowercased()) }
        #expect(bench.kept == expected)
    }

    // MARK: - The canned sample

    /// The fallback sample exists to make every control visibly move. If it stops doing that it
    /// has stopped earning its place, so each claim in its doc comment is asserted here.
    @Test("The canned sample exercises every control")
    func cannedSampleIsUseful() {
        let sample = WordCloudBench.canonicalSample
        let baseline = evaluate(sample, minLength: 3, minCount: 1,
                                filterMarkings: false, includeDiplomatic: false)

        #expect(evaluate(sample, minLength: 5, minCount: 1,
                         filterMarkings: false, includeDiplomatic: false).keptCount
                < baseline.keptCount, "minimum length does not bite the canned sample")
        #expect(evaluate(sample, minLength: 3, minCount: 3,
                         filterMarkings: false, includeDiplomatic: false).keptCount
                < baseline.keptCount, "minimum occurrences does not bite the canned sample")
        #expect(evaluate(sample, minLength: 3, minCount: 1,
                         filterMarkings: true, includeDiplomatic: false).keptCount
                < baseline.keptCount, "the markings filter does not bite the canned sample")
        #expect(evaluate(sample, minLength: 3, minCount: 1,
                         filterMarkings: false, includeDiplomatic: true).keptCount
                < baseline.keptCount, "the diplomatic layer does not bite the canned sample")
    }

    /// Under the shipped defaults the sample must still show *something* — a preview that is
    /// empty out of the box would read as a broken feature.
    @Test("The canned sample keeps terms under the default criteria")
    func cannedSampleSurvivesDefaults() {
        let bench = WordCloudBench.evaluate(
            sample: WordCloudBench.canonicalSample,
            tuning: .standard,
            lens: .allTerms,
            includeDiplomatic: true,
            extraStopwords: [],
            isFromUserCorpus: false)
        #expect(bench.keptCount > 5)
        #expect(bench.sampleSize == WordCloudBench.canonicalSample.count)
    }

    // MARK: - Sample provenance

    /// The defect the lens stamp exists to prevent. Whether a cloud is written to disk depends
    /// on its *scope*, not its lens, so an entity-lens cloud can be the most recent cached one.
    /// Its terms are multi-word names, and the word path rejects anything containing a space —
    /// so measuring one against `.allTerms` criteria reports a near-total drop that says nothing
    /// about the user's settings.
    @Test("An entity-lens sample measured against word criteria would be meaningless")
    func entityLensSampleWouldMislead() {
        let entityTerms = [TermCount(term: "united states", count: 400),
                           TermCount(term: "john f. kennedy", count: 220),
                           TermCount(term: "soviet union", count: 180),
                           TermCount(term: "west berlin", count: 90)]

        // Under the word path every one of them dies on the space alone.
        #expect(evaluate(entityTerms).keptCount == 0)
        // Under the lens they were computed for, they survive — which is why the fix is to
        // record the lens rather than to filter the terms.
        #expect(evaluate(entityTerms, includeDiplomatic: false, lens: .places).keptCount > 0)
    }

    /// A result carries no lens until one is stamped, and the stamp round-trips through the
    /// Codable form the disk cache stores. Entries written before S-5b decode with `nil`, which
    /// the reader treats as unusable.
    @Test("The lens stamp round-trips and is absent by default")
    func lensStampRoundTrips() throws {
        var result = WordCloudResult(terms: [TermCount(term: "treaty", count: 3)],
                                     documentCount: 1, totalTokenCount: 3)
        #expect(result.lens == nil)

        result.lens = .people
        let decoded = try JSONDecoder().decode(
            WordCloudResult.self, from: try JSONEncoder().encode(result))
        #expect(decoded.lens == .people)

        // A pre-S-5b payload has no `lens` key at all and must still decode.
        let legacy = Data(#"{"terms":[],"documentCount":0,"totalTokenCount":0}"#.utf8)
        #expect(try JSONDecoder().decode(WordCloudResult.self, from: legacy).lens == nil)
    }

    /// The lens stamp's twin for the tagger (#1373 review round 3). A stored All-terms cloud whose
    /// tagger stamp does not say it was counted as designed — written before #1373, so unstamped, or
    /// counted without a lemmatiser — is a cloud of unknown or printed forms, and the bench would
    /// measure the reader's settings against it as though it were their vocabulary. `loadSample`
    /// asks `WordFrequencyService.isReusable`, the rule the service applies before it reuses an
    /// entry, and takes the next newest one that passes.
    ///
    /// Written into the host's real cache, because that is the directory `loadSample` reads. The
    /// three entries are dated a day ahead, newest first in the order below, so they are the newest
    /// there whatever a concurrent test writes; and they are removed when the test ends.
    @Test("The bench skips a stored cloud whose tagger stamp it cannot trust, for the next newest it can (#1373)")
    func loadSampleSkipsAnUntrustedStamp() throws {
        let run = UUID().uuidString
        func stored(_ word: String, analysis: NaturalLanguageHealth?) -> WordCloudResult {
            var result = WordCloudResult(terms: [TermCount(term: word, count: 7)],
                                         documentCount: 2, totalTokenCount: 7)
            result.lens = .allTerms
            result.languageAnalysis = analysis
            return result
        }
        let unlemmatised = NaturalLanguageHealth(lemmatizes: false, classifiesWords: true,
                                                 recognizesNames: true)
        // One fixture per way to fail the rule, each newer than the one that passes: a reader that
        // skipped only the unstamped entry would sample the unlemmatised one.
        let entries: [(key: String, result: WordCloudResult, secondsAhead: TimeInterval)] = [
            ("test-1373-bench-unstamped-\(run)", stored("benchunstamped", analysis: nil), 86_400),
            ("test-1373-bench-unlemmatised-\(run)", stored("benchunlemmatised", analysis: unlemmatised), 86_340),
            ("test-1373-bench-stamped-\(run)", stored("benchstamped", analysis: .fullyWorking), 86_280),
        ]
        defer { discardWordCloudDiskEntries(entries.map(\.key)) }
        for entry in entries {
            WordCloudDiskCache.save(entry.result, key: entry.key)
            let url = try #require(WordCloudDiskCache.fileURL(for: entry.key))
            try FileManager.default.setAttributes(
                [.modificationDate: Date().addingTimeInterval(entry.secondsAhead)], ofItemAtPath: url.path)
        }
        let sample = WordCloudBench.loadSample()
        #expect(sample.isFromUserCorpus, "the bench fell back to the canned list")
        #expect(sample.terms.map(\.term) == ["benchstamped"],
                "the bench sampled \(sample.terms.map(\.term)), not the newest entry whose stamp it can trust")
    }

    // MARK: - Copy

    /// The consequence line names both numbers and scopes itself to the sample.
    @Test("The summary reports kept and total")
    func summaryWording() {
        let bench = WordCloudBench(kept: [TermCount(term: "treaty", count: 1)],
                                   sampleSize: 4, isFromUserCorpus: false)
        #expect(bench.summary == "Keeps 1 of 4 terms in this sample")
        #expect(bench.droppedCount == 3)
    }

    /// Before the first read there is nothing to report, and the line must not claim "0 of 0".
    @Test("An unloaded bench says it is still measuring")
    func pendingWording() {
        #expect(WordCloudBench.empty.summary == "Measuring…")
        #expect(WordCloudBench.empty.sampleSize == 0)
    }

    /// The provenance line must distinguish the user's own terms from the stand-in, or the
    /// numbers read as a corpus statistic when they are not.
    @Test("Provenance distinguishes real terms from the stand-in")
    @MainActor func provenanceWording() {
        let mine = WordCloudBench(kept: [], sampleSize: 1, isFromUserCorpus: true)
        let canned = WordCloudBench(kept: [], sampleSize: 1, isFromUserCorpus: false)
        #expect(mine.provenance != canned.provenance)
        // Both name the clouds that can supply the sample (L174): a volume's or a collection's never does, and a date
        // range's can since its count is kept (row L172).
        let kinds = "a subseries, a subject, a date range, or all your indexed volumes"
        #expect(WordCloudLoader.keepsOnDisk(.dateRange(startISO: "1961-01-01", endISO: "1963-12-31")))
        #expect(mine.provenance.contains("the last word cloud the app counted for \(kinds)"))
        #expect(canned.provenance.hasPrefix("These are example words. Open a word cloud of \(kinds)"))
    }
}
