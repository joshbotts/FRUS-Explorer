// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import Foundation
import Testing
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
// The package builds FTS5Store and WordCloudKit as modules of their own; Xcode compiles them into the app.
#if canImport(FTS5Store)
import FTS5Store
#endif
#if canImport(WordCloudKit)
import WordCloudKit
#endif

// Collocates' window, its ranking and the vocabulary they pair with, which moved into FRUSCoreKit with
// the scan (FRUS Explorer Light, S29b); the caveat's words, the app's view's, are Xcode's alone.
//
// Version history:
//   1.0 — S-2: initial implementation
//   1.1 — 2026-11-24 (FRUS Explorer Light, S29b): moved into the kit's suites
//   1.2 — #2218: the list's rows, where the definition of unpriced stands, and the note's wiring, Xcode's alone
//   1.3 — 2026-12-28 (row L185): a phrase is read around as one; the suite on the sentence that said it wasn't is gone

// MARK: - CollocationWindowTests

/// The window scan: which words count as "near" a match, and how overlapping neighbourhoods combine.
@Suite("Collocation window")
struct CollocationWindowTests {

    private func scan(_ body: String, _ stems: [String], window: Int = 2) -> CollocationWindow.DocumentScan {
        scan(body, matching: stems.map { .stem($0) }, window: window)
    }

    /// A scan for what a search looks for, as Collocates makes one, of a document with no heading in its text.
    private func scan(_ body: String, matching anchors: [KeywordAnchor], window: Int,
                      header: String = "") -> CollocationWindow.DocumentScan {
        CollocationWindow.scan(body: body, of: SearchResult(documentId: "d1", volumeId: "vol1", header: header, snippet: "",
                                                            bm25Score: 0),
                               matcher: KeywordMatcher(anchors), windowSize: window)
    }

    /// The words a run contributes, for assertions that care about membership rather than spacing.
    private func words(_ scan: CollocationWindow.DocumentScan) -> [String] {
        scan.runs.flatMap { $0.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init) }
    }

    @Test("The window is measured in WORDS, not characters")
    func windowIsWords() {
        // KWICBuilder's radius is characters; a measure needs words. With ±2, exactly two words
        // either side survive — regardless of how long they are.
        let result = scan("alpha extraordinarily circumstantial treaty determined subsequent negotiations",
                        ["treati"], window: 2)
        #expect(words(result) == ["extraordinarily", "circumstantial", "determined", "subsequent"],
                "got \(words(result)) — a character radius would cut a different set entirely")
    }

    @Test("The match itself is not one of its own neighbours")
    func anchorIsExcluded() {
        let result = scan("the treaty was signed", ["treati"], window: 5)
        #expect(!words(result).contains("treaty"),
                "a term is not a collocate of itself; leaving the centre in makes every query its own top result")
    }

    @Test("Overlapping windows are merged, so a shared neighbour is counted once")
    func overlapsMerge() {
        // Two matches three words apart with ±5: their windows overlap heavily. `between` sits in
        // both. Counting it twice would inflate it exactly where the query term is densest.
        let result = scan("treaty alpha between beta treaty", ["treati"], window: 5)
        let counted = words(result).filter { $0 == "between" }.count
        #expect(counted == 1, "‘between’ appeared \(counted) times — overlapping windows are double-counting")
        #expect(Set(words(result)) == ["alpha", "between", "beta"])
    }

    @Test("A gap between neighbourhoods starts a new run, so distant prose is never spliced")
    func gapsSplitRuns() {
        // Two matches far apart: the collected text must not read as one continuous passage, or the
        // lemmatiser sees an adjacency the document never contained.
        let filler = Array(repeating: "filler", count: 30).joined(separator: " ")
        let result = scan("treaty alpha \(filler) beta treaty", ["treati"], window: 1)
        #expect(result.runs.count == 2, "got \(result.runs.count) run(s): \(result.runs)")
        #expect(result.runs[0].contains("alpha"))
        #expect(result.runs[1].contains("beta"))
    }

    @Test("Contiguous coverage stays ONE run, carrying the document's own punctuation")
    func contiguousCoverageIsOneRun() {
        let result = scan("the alliance, signed in haste, preceded the treaty", ["treati"], window: 4)
        #expect(result.runs.count == 1)
        #expect(result.runs[0].contains(","),
                "runs are spans of the document's prose — stripping punctuation would hand the lemmatiser a word list")
    }

    @Test("Matches at the edges clamp instead of trapping")
    func edgeMatches() {
        let atStart = scan("Treaty obligations were reviewed", ["treati"], window: 10)
        #expect(words(atStart) == ["obligations", "were", "reviewed"])
        let atEnd = scan("the parties reviewed the treaty", ["treati"], window: 10)
        #expect(words(atEnd) == ["the", "parties", "reviewed", "the"])
    }

    @Test("Matching is by Porter stem, so the words counted are the words the reader sees highlighted")
    func matchesByStem() {
        let hit = scan("their alliances were reaffirmed quickly", ["allianc"], window: 1)
        #expect(!hit.runs.isEmpty)
        #expect(hit.anchorCount == 1)
        // The stem the app gave *alliance* until row L185, which *allied* and *ally* share.
        #expect(scan("their alliances were reaffirmed quickly", ["alli"], window: 1).anchorCount == 0)
        #expect(scan("the Allied powers", ["allianc"], window: 1).anchorCount == 0)
    }

    /// Until row L185 each word of a phrase was a place to read around, wherever it stood.
    @Test("Around a phrase the window is counted from its two ends, and its words apart from it are no centre")
    func theWindowRoundAPhrase() {
        let phrase: [KeywordAnchor] = [.sequence(["missil", "crisi"])]
        let result = scan("one two three missile crisis four five six; a crisis, seven eight nine", matching: phrase, window: 2)
        #expect(result.anchorCount == 1)
        #expect(result.runs == ["two three", "four five"])
        // A word of the phrase that stands apart in the window is text there, for the ranking to leave out.
        let wide = scan("one missile crisis four; a crisis, seven", matching: phrase, window: 3)
        #expect(wide.runs == ["one", "four; a crisis"])
        #expect(wide.strayWords == ["crisis"])
        #expect(scan("one crisis, one missile", matching: phrase, window: 3).anchorCount == 0)
    }

    @Test("A search of single words has no word apart from its matches, an opening's among them")
    func noStrayWords() {
        #expect(scan("negotiated, negotiators and negotiations", matching: [.prefix("negoti")], window: 5).strayWords == [])
        #expect(scan("the treaty and the treaties", matching: [.stem("treati")], window: 5).strayWords == [])
        // Where words must stand near one another, one that doesn't is apart.
        let near = scan("military aid to Europe; x x x militarily x x", matching: [.near([.prefix("militar"), .stem("europ")], within: 2)],
                        window: 4)
        #expect(near.anchorCount == 2)
        #expect(near.strayWords == ["militarily"])
    }

    @Test("A word whose stem merely looks similar is not a match")
    func nearMissesAreNotMatches() {
        #expect(scan("the treatment was described", ["treati"]).anchorCount == 0)
    }

    @Test("The per-document match bound is applied and REPORTED")
    func anchorBoundIsReported() {
        let body = Array(repeating: "treaty filler", count: CollocationWindow.maxAnchorsPerDocument + 17)
            .joined(separator: " ")
        let result = scan(body, ["treati"], window: 1)
        #expect(result.anchorCount == CollocationWindow.maxAnchorsPerDocument + 17,
                "the true match count is reported even when the window bound bites")
        #expect(result.omittedAnchorCount == 17,
                "one memo using the term 200+ times would otherwise describe the corpus; the bound has to be visible")
    }

    @Test("Degenerate inputs yield nothing rather than trapping")
    func degenerateInputs() {
        #expect(scan("", ["treati"]).runs.isEmpty)
        #expect(scan("the treaty", []).runs.isEmpty)
        #expect(scan("the treaty", ["treati"], window: 0).runs.isEmpty)
        #expect(scan("treaty", ["treati"], window: 5).runs.isEmpty,
                "a lone match with no neighbours contributes no window")
    }
}

// MARK: - CollocationAnalysisTests

/// Turning window text into a ranking — and refusing to when the two sides are not comparable.
@Suite("Collocation analysis")
struct CollocationAnalysisTests {

    private let reference = KeynessReference(
        terms: ["treaty": 50_000, "ratify": 400, "government": 20_000, "commitment": 900],
        totalTokens: 1_000_000, cutoffCount: 12, wordForm: .dictionary,
        distinctTerms: 250_000, generated: "2026-07-27")

    private func rank(
        _ counts: [String: Int],
        windowTokens: Int = 10_000,
        anchors: Set<String> = [],
        scanned: Int = 40,
        inScope: Int = 40,
        offered: Int? = nil,
        anchorCount: Int = 60,
        omitted: Int = 0
    ) -> CollocationAnalysis.Outcome {
        CollocationAnalysis.rank(
            counts: counts, windowTokenCount: windowTokens, anchorLemmas: anchors,
            windowSize: 10, documentsScanned: scanned, documentsInScope: inScope,
            documentsOffered: offered ?? inScope,
            anchorCount: anchorCount, omittedAnchorCount: omitted,
            wordForm: .dictionary, reference: reference)
    }

    private func result(_ outcome: CollocationAnalysis.Outcome) -> CollocationResult? {
        if case .ranked(let r) = outcome { return r }
        return nil
    }

    @Test("A neighbour concentrated beside the query outranks one that is common everywhere")
    func distinctivenessRanks() throws {
        // `ratify` is rare corpus-wide (400 in a million) and frequent in these windows — 75x
        // over-represented. `government` is mild corpus boilerplate at 1.2x. Both are
        // over-represented, so this is a test of ORDERING, not of filtering.
        let r = try #require(result(rank(["ratify": 300, "government": 250])))
        #expect(r.scores.count == 2, "precondition: both must rank, or this tests filtering")
        #expect(r.scores.first?.term == "ratify",
                "ranked \(r.scores.map(\.term)) — leading with corpus boilerplate is a frequency list")
    }

    @Test("Ranking is by EVIDENCE, and a frequent neighbour can outrank a more concentrated one")
    func rankingIsByEvidenceNotEffect() throws {
        // Not a defect — a documented property of log-likelihood, and the reason a collocation
        // surface must show the effect size rather than the score alone. `government` here is 15x
        // over-represented across 3,000 window tokens; `ratify` is 22x across 90. G² prefers the
        // evidence (10,277 vs 371); the effect size prefers the concentration.
        //
        // Collocation feels this harder than the word cloud did: window corpora are small, so a
        // merely-common word with a modest lift can sit above the word a researcher would call the
        // actual collocate. Whatever ranks the list on screen, BOTH numbers have to be on it.
        let r = try #require(result(rank(["ratify": 90, "government": 3_000])))
        let ratify = try #require(r.scores.first(where: { $0.term == "ratify" }))
        let government = try #require(r.scores.first(where: { $0.term == "government" }))
        #expect(government.logLikelihood > ratify.logLikelihood)
        #expect(ratify.foldOverRepresentation > government.foldOverRepresentation)
        #expect(r.scores.first?.term == "government",
                "the shipped order follows G²; a surface that wants the other order must sort on foldOverRepresentation explicitly")
    }

    @Test("The query's own lemmas are excluded from its collocates")
    func anchorLemmasExcluded() throws {
        // With two matches within 2N words, each falls inside the other's window — so the query term
        // reaches the tally as a legitimate co-occurrence and would top its own list.
        let r = try #require(result(rank(["treaty": 1_500, "ratify": 90], anchors: ["treaty"])))
        #expect(r.scores.map(\.term) == ["ratify"],
                "got \(r.scores.map(\.term)) — at 3x over-represented the anchor is the TOP score, so only the exclusion can remove it")
        // Precondition, stated rather than assumed: without the exclusion `treaty` would rank first.
        let unfiltered = try #require(result(rank(["treaty": 1_500, "ratify": 90])))
        #expect(unfiltered.scores.first?.term == "treaty")
    }

    @Test("The denominator is the window token total, not the sum of the ranked terms")
    func denominatorIsTheWindowTotal() throws {
        let counts = ["ratify": 90, "government": 250]
        let tight = try #require(result(rank(counts, windowTokens: 340)))
        let real = try #require(result(rank(counts, windowTokens: 200_000)))
        let a = try #require(tight.scores.first(where: { $0.term == "ratify" }))
        let b = try #require(real.scores.first(where: { $0.term == "ratify" }))
        #expect(a.logLikelihood != b.logLikelihood,
                "using the sum of the counts would inflate every relative frequency — and unevenly against the reference")
        #expect(real.windowTokenCount == 200_000)
    }

    @Test("Under-represented neighbours are dropped, so the list means one thing")
    func onlyOverRepresented() throws {
        // `government` at 0.05% of the windows against 2% of the corpus is strongly UNDER-used.
        let r = try #require(result(rank(["ratify": 90, "government": 5])))
        #expect(r.scores.map(\.term) == ["ratify"])
    }

    @Test("A neighbourhood too thin to rank says so, rather than showing an empty list")
    func floorReported() {
        #expect(rank(["ratify": 2, "commitment": 1])
                == .unavailable(.noNeighboursAboveFloor(minimum: Keyness.defaultMinimumScopeCount,
                                                        wordForm: .dictionary)))
    }

    @Test("No matches is distinct from nothing distinctive")
    func distinctEmptyStates() {
        #expect(rank([:], anchorCount: 0) == .unavailable(.noMatches))
        #expect(rank(["ratify": 90], anchorCount: 0) == .unavailable(.noMatches))
        // Everything present but nothing over-used: a real result about ordinary prose.
        #expect(rank(["government": 5]) == .unavailable(.nothingDistinctive(wordForm: .dictionary)))
    }

    @Test("The bounds travel with the result, so a partial scan can never read as a complete one")
    func boundsTravel() throws {
        let r = try #require(result(rank(["ratify": 90], scanned: 280, inScope: 1_000,
                                         offered: 280, omitted: 44)))
        #expect(r.wasBounded)
        #expect(r.documentsScanned == 280)
        #expect(r.documentsInScope == 1_000)
        #expect(r.omittedAnchorCount == 44)
        let whole = try #require(result(rank(["ratify": 90], scanned: 40, inScope: 40)))
        #expect(!whole.wasBounded)
    }

    @Test("A document with no indexed text is not a bounded scan")
    func missingTextIsNotTruncation() throws {
        // The scan was offered all 40 and reached all 40; 3 simply had no cached body. Keying
        // `wasBounded` on documentsScanned would report a COMPLETE ranking as partial, and tell a
        // researcher their evidence is clipped when it is not.
        let r = try #require(result(rank(["ratify": 90], scanned: 37, inScope: 40, offered: 40)))
        #expect(!r.wasBounded)
        #expect(r.documentsScanned == 37)
    }

    @Test("The reference's unpriced cutoff travels too")
    func cutoffTravels() throws {
        let r = try #require(result(rank(["ratify": 90])))
        #expect(r.referenceCutoffCount == 12,
                "without it the view cannot distinguish a word the corpus never used from one it never priced")
        #expect(r.generated == "2026-07-27")
    }
}

// MARK: - CollocationVocabularyPairingTests

/// The guard against the failure this feature is most likely to have: counting the neighbours in one
/// vocabulary and pricing them in another.
///
/// Three tokenisations meet in collocation — SQLite `porter unicode61` chose the documents, the app's
/// `PorterStemmer` finds the match, and the neighbours must be **NLTagger lemmas** to be
/// priceable against the bundled reference. Landing the neighbours in stem space instead compiles,
/// runs, and produces a confident ranking in which almost nothing is found in the reference — so
/// every term scores as unique to the scope. `Keyness.vocabularyOverlap` exists to catch exactly
/// that, and this suite points it at the shipped artifact.
@Suite("Collocation vocabulary pairing")
struct CollocationVocabularyPairingTests {

    /// Decodes the shipped reference straight from the bundle, or in the package from the repository
    /// (`WordCloudResources`).
    ///
    /// Deliberately NOT through `BundledKeynessBaseline`: that type holds one static that
    /// `BundledKeynessBaselineTests` injects fixtures into, and a suite reading it in the same test
    /// run sees whatever the other suite last injected. These two cases passed in isolation and
    /// failed in the full suite for exactly that reason — the artifact is the fixed point, the
    /// loader is not.
    private func referenceTerms() throws -> [String: Int] {
        let file = try JSONDecoder().decode(KeynessBaselineFile.self, from: WordCloudResources.data("keyness-baseline"))
        return try #require(file.lenses[WordCloudLens.allTerms.rawValue]).terms
    }

    /// Ordinary FRUS-register prose, of the kind a window would actually collect.
    private let passage = """
    The Secretary said that the proposed treaty would commit the United States to consult its \
    partners before any decision affecting the security of Western Europe, and that the Senate \
    would expect the commitment to be discharged through constitutional processes rather than \
    by automatic obligation. The Ambassador replied that his government sought a guarantee of \
    military assistance, and that anything less would be read in Paris as a withdrawal of \
    American support for the defense of the continent.
    """

    #if canImport(NaturalLanguage)
    // NaturalLanguage's lemmas against the reference they counted: where the platform has no
    // NaturalLanguage (Linux) there are no such lemmas to pair, and the stem test below runs alone.
    @Test("Neighbours counted the app's way are found in the corpus reference")
    @MainActor
    func lemmaCountsPairWithTheBaseline() async throws {
        // The tagger's verdict before the first walk on the main actor, as the app awaits it.
        _ = await WordCloudTestTagging.readyHealth()
        let reference = try referenceTerms()
        // The SAME construction the word cloud counts with, which is what the reference was built by:
        // the kit's assembly over the bundled lists, which the app's `configured` calls.
        let tokenizer = WordCloudTokenizer.configured(
            tuning: .standard, lens: .allTerms, includeDiplomatic: true, wordForm: .dictionary,
            stopwords: try WordCloudResources.stopwords(), lexicons: try WordCloudResources.lexicons())
        var counts: [String: Int] = [:]
        let total = tokenizer.accumulate(from: passage, into: &counts)

        #expect(total > 20, "the passage produced only \(total) surviving tokens")
        let overlap = Keyness.vocabularyOverlap(scopeCounts: counts, referenceCounts: reference)
        #expect(overlap > 0.8,
                "only \(overlap) of these neighbours are priced by the reference — the signature of counting in the wrong vocabulary, not of a rare passage")
    }
    #endif

    @Test("Counting the neighbours as Porter stems instead would be caught")
    func stemCountsWouldFailThePairing() throws {
        let reference = try referenceTerms()
        // The plausible wrong turn: the anchor IS found by Porter stem, so a reader might reasonably
        // count the neighbours the same way. This asserts the guard would notice.
        var stems: [String: Int] = [:]
        for word in passage.split(whereSeparator: { !$0.isLetter }) where word.count >= 3 {
            stems[PorterStemmer.stem(word.lowercased()), default: 0] += 1
        }
        let overlap = Keyness.vocabularyOverlap(scopeCounts: stems, referenceCounts: reference)
        #expect(overlap < 0.8,
                "Porter stems scored \(overlap) against a lemma reference — if this ever rises, the guard in the sibling test has stopped discriminating and both are vacuous")
    }
}

// MARK: - CollocationCaveatCopyTests

#if !SWIFT_PACKAGE // the caveat's words are the app's view's (`CollocationCaveatCopy`, in `CollocationView.swift`)

/// Collocates' caveat printed its counts through `%lld`, with no locale to group them: "6387 matches, in 1512
/// documents that had indexed text." and "The scan stopped at 500 of your 1204 results" (#1683).
///
/// Version history:
///   1.0 — #1683: initial implementation
@Suite("Collocates' caveat groups its counts (#1683)")
struct CollocationCaveatCopyTests {

    private static let enUS = Locale(identifier: "en_US")

    @Test("What the scan read is grouped, and singular at one")
    func scannedIsGrouped() {
        #expect(CollocationCaveatCopy.counted(occurrences: 6_387, documents: 1_512, locale: Self.enUS)
                == "6,387 occurrences of your terms, in 1,512 documents that had indexed text")
        #expect(CollocationCaveatCopy.counted(occurrences: 1, documents: 1, locale: Self.enUS)
                == "1 occurrence of your terms, in 1 document that had indexed text")
        #expect(CollocationCaveatCopy.counted(occurrences: 12, documents: 3, locale: Self.enUS)
                == "12 occurrences of your terms, in 3 documents that had indexed text")
    }

    /// Row 1.1's copy pass (answers 414 and 415): the sentences and rows the view printed through `%lld`.
    @Test("The line on one document, the note on unpriced words and the rows' numbers are grouped")
    func notesAndRowsAreGrouped() {
        #expect(CollocationCaveatCopy.omitted(1_052, locale: Self.enUS)
                == "The app left out 1,052 more occurrences, so that no single document dominates the ranking.")
        #expect(CollocationCaveatCopy.omitted(1, locale: Self.enUS)
                == "The app left out 1 more occurrence, so that no single document dominates the ranking.")
        #expect(CollocationCaveatCopy.unpriced(cutoff: 1_100, locale: Self.enUS)
                == "Unpriced: a word used fewer than 1,100 times in the whole series has no series-wide count, so it scores as if the series never used it.")
        #expect(CollocationCaveatCopy.rowCounts(fold: "3.4", nearby: 1_212, seriesWide: 3_438, locale: Self.enUS)
                == "3.4× more often here · 1,212 nearby · 3,438 series-wide")
        #expect(CollocationCaveatCopy.rowCountsUnpriced(fold: "8.0", nearby: 6, cutoff: 1_100, locale: Self.enUS)
                == "8.0× more often here · 6 nearby · fewer than 1,100 series-wide (unpriced)")
    }

    @Test("Where the scan stopped names both counts, grouped")
    func boundedIsGrouped() {
        #expect(CollocationCaveatCopy.bounded(offered: 1_000, inScope: 7_500, locale: Self.enUS)
                == "The scan stopped at 1,000 of your 7,500 results, so this ranking covers part of them, not all.")
    }
}
#endif

// MARK: - WhatHasNoLineTests

#if !SWIFT_PACKAGE // the two views' sentences, and a row's numbers as the view gives them to VoiceOver

/// What the concordance and Collocates say where they have nothing, now that they find every place a search does (row L185);
/// and what VoiceOver reads of a Collocates row (#2372).
///
/// Until this row both gave the search's own form as the reason: a phrase, a wildcard, an exact word. None of those is one now.
///
/// Version history:
///   1.0 — 2026-12-28 (row L185): initial implementation
@Suite("What the concordance and Collocates say where they have nothing (row L185)")
struct WhatHasNoLineTests {

    @Test("A page with no line says that the words are the reader's own, or that there are none")
    @MainActor
    func theConcordancesEmptyPage() {
        #expect(ConcordanceView.emptyDetail(searchHasWords: true)
                == "Your words aren’t in the text of these documents. They’re only in your own notes or summaries, which the Concordance doesn’t read.")
        #expect(ConcordanceView.emptyDetail(searchHasWords: false)
                == "This search has filters and no words, so there’s nothing to line up. Add a word or a phrase to see each place it’s used.")
    }

    @Test("The line under a page with some lines counts the documents without one, and agrees at one")
    @MainActor
    func documentsWithoutALine() {
        let us = Locale(identifier: "en_US")
        #expect(ConcordanceView.withoutLines(2, locale: us)
                == "On this page, 2 documents have no line, because your words are only in your own notes or summaries.")
        #expect(ConcordanceView.withoutLines(1, locale: us)
                == "On this page, 1 document has no line, because your words are only in your own note or summary.")
    }

    @Test("Collocates gives the same two reasons")
    @MainActor
    func noCollocates() {
        #expect(CollocationView.detail(for: .noMatches)
                == "Collocates couldn’t find your words in the text of these results. It doesn’t look in your notes or summaries.")
        #expect(CollocationView.detail(for: .noMatches, searchHasWords: false)
                == "This search has filters and no words, so there’s nothing to read around. Add a word or a phrase to see what’s used near it.")
        // The other refusals are about the count, whatever the search held.
        #expect(CollocationView.detail(for: .scanFailed, searchHasWords: false) == CollocationView.detail(for: .scanFailed))
    }

    /// `government` near a search's matches, from `CollocationAnalysisTests`: 15 times as often as in the series.
    @Test("VoiceOver reads the score a row ends in under Evidence, before its counts, and the counts alone under Concentration")
    @MainActor
    func theScoreIsRead() {
        let score = KeynessScore(term: "government", scopeCount: 3_000, referenceCount: 20_000, logLikelihood: 10_277.31,
                                 logRatio: 3.907)
        let counts = "15× more often here · 3,000 nearby · 20,000 series-wide"
        #expect(CollocationView.spokenNumbers(score, order: .evidence, cutoffCount: 110) == "Score 10,277.3. \(counts)")
        #expect(CollocationView.spokenNumbers(score, order: .effect, cutoffCount: 110) == counts)
        // Its place first, which the list draws and VoiceOver said nowhere (L201, #2428).
        #expect(CollocationView.spokenWord(score, rank: 3) == "3, \(score.term)")
        let unpriced = KeynessScore(term: "komar", scopeCount: 6, referenceCount: 0, logLikelihood: 41.2, logRatio: 3)
        #expect(CollocationView.spokenNumbers(unpriced, order: .evidence, cutoffCount: 110)
                == "Score 41.2. 8.0× more often here · 6 nearby · fewer than 110 series-wide (unpriced)")
    }
}
#endif

// MARK: - CollocationListRowTests

#if !SWIFT_PACKAGE // the list's rows and its orders are the app's view's (`CollocationView.swift`)

/// Where Collocates' definition of *unpriced* stands (#2218, the owner's answer 618): a row of its own, just above the
/// first word the list marks *(unpriced)* in the order shown, and in no list without such a word.
///
/// 1.1 opened the note under the pickers with the definition whenever the series' counts left out rare words, whatever
/// the list held, and iPhone and iPad cut that note at four lines. Read from the rows the view draws, under each order.
/// The words are a few of *missile*'s at ±10 words, where *komar* is the first unpriced word under *Evidence*.
///
/// Version history:
///   1.0 — #2218: initial implementation
@Suite("Collocates' definition of unpriced stands above the first unpriced word (#2218)")
struct CollocationListRowTests {

    /// The fewest uses a word needs to have a series-wide count, in the counts that ship with the app.
    private static let cutoff = 110

    /// A word used six times near the matches and `seriesWide` times in the series, scored `evidence` (G²) and
    /// `ratio` (log₂ of its multiple).
    private static func word(_ term: String, seriesWide: Int, evidence: Double, ratio: Double) -> KeynessScore {
        KeynessScore(term: term, scopeCount: 6, referenceCount: seriesWide, logLikelihood: evidence, logRatio: ratio)
    }

    /// Two unpriced words among three priced ones, in neither order's sequence. Each unpriced word has the larger
    /// multiple, as the counts' continuity correction gives it.
    private static let scores = [
        word("boat", seriesWide: 0, evidence: 100, ratio: 7),
        word("sites", seriesWide: 2_400, evidence: 400, ratio: 2.5),
        word("komar", seriesWide: 0, evidence: 650, ratio: 8),
        word("soviet", seriesWide: 90_000, evidence: 900, ratio: 2),
        word("launch", seriesWide: 5_100, evidence: 700, ratio: 3),
    ]

    /// The rows top to bottom, a word's as its place and its term and the definition's as `definition`.
    private static func layout(_ rows: [CollocationListRow]) -> [String] {
        rows.map { row in
            switch row {
            case .unpricedDefinition: "definition"
            case .word(let rank, let score): "\(rank) \(score.term)"
            }
        }
    }

    @Test("Under Evidence the definition stands just above the first unpriced word, wherever it ranks")
    func evidence() {
        let rows = CollocationListRow.rows(for: Self.scores, order: .evidence, cutoffCount: Self.cutoff)
        #expect(Self.layout(rows) == ["1 soviet", "2 launch", "definition", "3 komar", "4 sites", "5 boat"])
    }

    @Test("Under Concentration it stands just above the first unpriced word, below every priced one")
    func concentration() {
        let rows = CollocationListRow.rows(for: Self.scores, order: .effect, cutoffCount: Self.cutoff)
        #expect(Self.layout(rows) == ["1 launch", "2 sites", "3 soviet", "definition", "4 komar", "5 boat"])
    }

    @Test("A list with no unpriced word has no definition", arguments: CollocationOrder.allCases)
    func noUnpricedWord(order: CollocationOrder) {
        let priced = Self.scores.filter { $0.referenceCount > 0 }
        let rows = CollocationListRow.rows(for: priced, order: order, cutoffCount: Self.cutoff)
        #expect(!rows.contains(.unpricedDefinition))
        #expect(rows.count == priced.count)
    }

    /// At a cutoff of one the series' counts leave nothing out, so a word they don't count is one the series never
    /// used: priced, and ranked by its multiple with the rest.
    @Test("Counts that leave nothing out price every word, so the list has no definition",
          arguments: CollocationOrder.allCases)
    func cutoffOfOne(order: CollocationOrder) {
        let rows = CollocationListRow.rows(for: Self.scores, order: order, cutoffCount: 1)
        #expect(!rows.contains(.unpricedDefinition))
        #expect(!CollocationOrder.isUnpriced(Self.scores[2], cutoffCount: 1))
        if order == .effect {
            #expect(Self.layout(rows) == ["1 komar", "2 boat", "3 launch", "4 sites", "5 soviet"])
        }
    }

    @Test("Each row has its own identity, and a word keeps its identity when the order changes")
    func identities() {
        let evidence = CollocationListRow.rows(for: Self.scores, order: .evidence, cutoffCount: Self.cutoff)
        let effect = CollocationListRow.rows(for: Self.scores, order: .effect, cutoffCount: Self.cutoff)
        #expect(Set(evidence.map(\.id)).count == evidence.count)
        #expect(Set(evidence.map(\.id)) == Set(effect.map(\.id)))
        #expect(evidence.contains { $0.id == .word("komar") })
    }
}

// MARK: - CollocationNoteWiringTests

/// The note and the definition as the view draws them (#2218): the note as the list's first row and the definition as
/// a row of its own, both whole on every platform, and nothing of either under the pickers. Read where they are
/// written, as the note on printed forms is (`PrintedFormWiringTests`): the rows' order is held above, and a view that
/// stopped drawing them this way would still pass it.
///
/// Version history:
///   1.0 — #2218: initial implementation
@Suite("Collocates' note is a row of the list, whole on every platform (#2218)")
struct CollocationNoteWiringTests {

    private typealias Scan = NaturalLanguageReadinessScanTests

    private static let path = "FRUSExplorer/Search/CollocationView.swift"

    /// The view's source with its comments removed.
    private static func code() throws -> String {
        let text = Scan.code(try String(contentsOf: Scan.repoRoot.appending(path: path), encoding: .utf8))
        #expect(text.count > 5_000, "\(path) is implausibly small — did it move?")
        return text
    }

    /// The body of the declaration that begins `header` in `source`, with all whitespace removed.
    private static func body(of header: String, in source: String) throws -> String {
        let declaration = try #require(source.range(of: header), "\(header) is no longer in \(path)")
        let range = try #require(Scan.braceBody(in: source, after: declaration.upperBound))
        return squeezed(source[range])
    }

    private static func squeezed(_ text: some StringProtocol) -> String {
        String(text.unicodeScalars.filter { !CharacterSet.whitespacesAndNewlines.contains($0) }.map(Character.init))
    }

    @Test("The note is the list's first row, above the note on printed forms and the words, and the pickers have none")
    func noteIsTheListsFirstRow() throws {
        let source = try Self.code()
        let header = try Self.body(of: "private var header: some View", in: source)
        #expect(!header.contains("outcome"), "the pickers draw from the result again: the note belongs in the list")
        let list = try Self.body(of: "private func list(_ result: CollocationResult) -> some View", in: source)
        #expect(list.hasPrefix(Self.squeezed("List { noteRow(scanNote(result), identifier: Self.noteIdentifier)")),
                "the list doesn't open with the note: \(list.prefix(80))")
        let printed = try #require(list.range(of: Self.squeezed("if let note = result.printedFormsNote")))
        let rows = try #require(list.range(of: "ForEach("))
        #expect(printed.upperBound <= rows.lowerBound)
    }

    @Test("The definition is drawn by its own row alone, where the list's rows place it")
    func definitionHasItsOwnRow() throws {
        let source = try Self.code()
        #expect(source.components(separatedBy: "CollocationCaveatCopy.unpriced(").count == 2,
                "the definition is drawn somewhere besides its own row")
        let list = try Self.body(of: "private func list(_ result: CollocationResult) -> some View", in: source)
        #expect(list.contains(Self.squeezed(
            "ForEach(CollocationListRow.rows(for: result.scores, order: order, cutoffCount: result.referenceCutoffCount))")),
                "the list doesn't draw the rows that place the definition")
        #expect(list.contains(Self.squeezed("""
            case .unpricedDefinition:
                noteRow(CollocationCaveatCopy.unpriced(cutoff: result.referenceCutoffCount),
                        identifier: Self.unpricedDefinitionIdentifier)
            """)), "the definition's row doesn't draw the definition")
    }

    /// Under *Concentration* a row ends in its multiple, so the sentence on the score would be false there.
    @Test("The note says what the score measures while the list ranks by Evidence")
    func noteSaysWhatTheScoreIs() throws {
        let source = try Self.code()
        #expect(source.components(separatedBy: "CollocationCaveatCopy.score)").count == 2)
        let note = try Self.body(of: "private func scanNote(_ result: CollocationResult) -> String", in: source)
        #expect(note.contains(Self.squeezed("if order == .evidence { parts.append(CollocationCaveatCopy.score) }")))
        #expect(CollocationCaveatCopy.score
                == "The score on the right, log-likelihood (G²), measures how strong the evidence is that a word is used more near your matches than across the series.")
    }

    /// Row L176 (the owner's answer 836): each names what the app compares, and what to change back.
    @Test("A setting that differs is named with where to change it back, and so are two")
    @MainActor
    func settingsThatDiffer() {
        #expect(CollocationView.detail(for: .configurationMismatch([.diplomaticLayer]))
                == "Collocates compares your results with the series’ word counts, and your Word Cloud settings count words differently: “Hide common diplomatic words” is off. To use Collocates, change that back in Settings → Word Cloud.")
        let two = CollocationView.detail(for: .configurationMismatch([.diplomaticLayer, .foldPlurals]))
        #expect(two.contains("“Hide common diplomatic words” is off; "), "\(two)")
        #expect(two.hasSuffix(". To use Collocates, change those back in Settings → Word Cloud."), "\(two)")
        // Two mismatches with one name are one setting to the reader.
        #expect(CollocationView.detail(for: .configurationMismatch([.lexicons, .stopwords])).contains("change that back"))
    }

    /// 1.1 cut the note at four lines on iPhone and iPad, and only the Mac gave the rest, in a tooltip.
    @Test("The note and the definition are whole at every text size, and drawn alike on every platform")
    func rowsAreWhole() throws {
        let source = try Self.code()
        #expect(!source.contains("lineLimit"), "a line limit cuts a sentence of Collocates again")
        let row = try Self.body(of: "private func noteRow(_ text: String, identifier: String) -> some View",
                                in: source)
        #expect(row.hasPrefix("Text(text)"), "the row no longer draws its sentence: \(row.prefix(60))")
        #expect(row.contains(Self.squeezed(".fixedSize(horizontal: false, vertical: true)")))
        #expect(row.contains(Self.squeezed(".accessibilityIdentifier(identifier)")))
        #expect(!row.contains("#if"), "the row is drawn differently by platform")
    }
}
#endif
