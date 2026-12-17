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
// The package builds WordCloudKit as a module of its own; Xcode compiles it into the app. Testable, for
// `KeynessScore`'s memberwise initialiser, which a case below builds a score with.
#if canImport(WordCloudKit)
@testable import WordCloudKit
#endif
// The package builds FTS5Store as a module of its own; Xcode compiles it into the app. For the index a case below
// builds.
#if canImport(FTS5Store)
import FTS5Store
#endif

// MARK: - KeynessCloudTests

/// Turning a computed cloud into a keyness ranking — and refusing to, when the two sides are not
/// comparable.
///
/// The kit's ranking since FRUS Explorer Light's S29b, over references a case injects
/// (`KeynessFixtureReferences`); in Xcode each case also holds the app's ranking, which reads
/// `BundledKeynessBaseline`, to the kit's answer.
///
/// `.serialized` because every case injects into one shared static, and in Xcode the loader's.
///
/// Version history:
///   1.0 — S-1: initial implementation
///   1.1 — 2026-11-24 (FRUS Explorer Light, S29b): moved into the kit's suites with the ranking
///   1.2 — L106 (#2080): the floor a ranking states, at minimum counts from the settings' lowest (1) to their highest (20), shown first
///   1.3 — 2026-12-17 (row L137, #2239): ``DistinctiveSeriesCountTests``, which ranks a volume's Distinctive over an
///          index that holds its front matter and a chapter's note
@Suite("Keyness cloud", .serialized)
@MainActor
struct KeynessCloudTests {

    private static let lexicons = "lex-digest"
    private static let stopwords = "stop-digest"

    /// A reference where `treaty` is ordinary corpus vocabulary and `quemoy` is rare.
    private func injectReference(
        _ terms: [String: Int] = ["treaty": 50_000, "quemoy": 40, "government": 200_000],
        totalTokens: Int = 1_000_000,
        cutoffCount: Int = 12,
        tuning: WordCloudTuning = .standard,
        includeDiplomatic: Bool = true,
        distinctTerms: Int = 250_000
    ) {
        let file = KeynessBaselineFile(
            version: 1, generated: "2026-07-27",
            provenance: .init(volumeCount: 552, documentCount: 314_479,
                              tuning: .standard, topTermsPerList: 50),
            termsPerLens: 20_000,
            configuration: .init(tuning: tuning, includeDiplomatic: includeDiplomatic,
                                 lexiconsDigest: Self.lexicons, stopwordsDigest: Self.stopwords),
            lenses: [WordCloudLens.allTerms.rawValue: .init(
                totalTokens: totalTokens, distinctTerms: distinctTerms,
                terms: terms, cutoffCount: cutoffCount)])
        KeynessFixtureReferences.inject(file, digests: (lexicons: Self.lexicons, stopwords: Self.stopwords))
    }

    private func rank(
        _ terms: [(String, Int)],
        scopeTotal: Int = 10_000,
        fetchedTermCount: Int? = nil,
        termLimit: Int = 220,
        lens: WordCloudLens = .allTerms,
        tuning: WordCloudTuning = .standard,
        includeDiplomatic: Bool = true,
        languageAnalysis: NaturalLanguageHealth = .fullyWorking
    ) -> KeynessCloud.Outcome {
        KeynessFixtureReferences.rank(terms: terms.map { TermCount(term: $0.0, count: $0.1) },
                                      scopeTotal: scopeTotal,
                                      fetchedTermCount: fetchedTermCount ?? terms.count,
                                      termLimit: termLimit, lens: lens,
                                      tuning: tuning, includeDiplomatic: includeDiplomatic,
                                      languageAnalysis: languageAnalysis)
    }

    // MARK: - #1373: terms counted without the lemmatiser, with no reference counted as printed
    //
    // Since #1608 such terms are ranked against the reference counted as printed
    // (`PrintedFormKeynessTests`). `injectReference()` loads the dictionary-form reference alone,
    // so this is the case that is left: the printed-form file is not there, and the terms are
    // refused rather than scored against lemma counts.

    @Test("With no printed-form reference loaded, terms counted without the lemmatiser are not ranked against the dictionary-form one (#1373, #1608)")
    func unlemmatisedTermsAreNotRanked() {
        injectReference()
        defer { KeynessFixtureReferences.clear() }
        let terms = [("treaty", 1_200), ("quemoy", 600)]
        // The control: the same terms, counted by a working tagger, DO rank — so the refusal below
        // is the gate's doing and not a property of the fixture.
        #expect(ranking(rank(terms)) != nil)
        let unlemmatised = NaturalLanguageHealth(lemmatizes: false, classifiesWords: true,
                                                 recognizesNames: true)
        #expect(rank(terms, languageAnalysis: unlemmatised)
                == .unavailable(.languageAnalysisUnavailable))
    }

    private func ranking(_ outcome: KeynessCloud.Outcome) -> KeynessCloud.Ranking? {
        if case .ranked(let r) = outcome { return r }
        return nil
    }

    // MARK: - The measure

    @Test("A word rare corpus-wide but common here outranks a word that is common everywhere")
    func distinctivenessBeatsFrequency() throws {
        injectReference()
        defer { KeynessFixtureReferences.clear() }
        // BOTH terms must survive the over-representation filter, or this proves nothing about
        // ORDERING: the first version scored `treaty` at 3% of a scope against 5% of the reference,
        // so it was dropped as under-represented and "quemoy first" held trivially, in a list of one.
        //
        // Here `treaty` is 12% of the scope against 5% corpus-wide — genuinely over-represented, and
        // five times more frequent in the scope than `quemoy`, so a frequency cloud puts it first.
        // `quemoy` is 6% of the scope against 0.004% corpus-wide. If keyness cannot reverse that
        // pair it is not doing anything.
        let r = try #require(ranking(rank([("treaty", 1_200), ("quemoy", 600)])))
        #expect(r.scores.count == 2,
                "precondition: both terms must be ranked, or this tests filtering rather than ordering — got \(r.scores.map(\.term))")
        #expect(r.scores.first?.term == "quemoy",
                "ranked \(r.scores.map(\.term)) — a keyness list that leads with the corpus's own common vocabulary is a frequency list")
    }

    @Test("Under-represented words are excluded, because a size ranking cannot carry a sign")
    func onlyOverRepresented() throws {
        injectReference()
        defer { KeynessFixtureReferences.clear() }
        // `government` is 20% of the reference and 0.3% of this scope — strongly UNDER-represented.
        let r = try #require(ranking(rank([("quemoy", 60), ("government", 30)])))
        #expect(r.scores.map(\.term) == ["quemoy"])
        let allOverused = r.scores.filter { !$0.isOverused }.isEmpty
        #expect(allOverused)
    }

    @Test("The scope denominator is the TRUE total, not the sum of the listed terms")
    func usesTrueScopeTotal() throws {
        injectReference()
        defer { KeynessFixtureReferences.clear() }
        let terms = [("quemoy", 60), ("treaty", 300)]
        let tight = try #require(ranking(rank(terms, scopeTotal: 360)))
        let true_ = try #require(ranking(rank(terms, scopeTotal: 100_000)))
        // Same counts, different denominators, materially different scores. If the caller passed the
        // sum of the terms instead of WordCloudResult.totalTokenCount, every relative frequency
        // would be inflated — and inflated unevenly against the reference.
        let a = try #require(tight.scores.first(where: { $0.term == "quemoy" }))
        let b = try #require(true_.scores.first(where: { $0.term == "quemoy" }))
        #expect(a.logLikelihood != b.logLikelihood)
    }

    @Test("The low-frequency floor keeps a one-mention word off the top")
    func floorApplies() throws {
        injectReference()
        defer { KeynessFixtureReferences.clear() }
        let r = try #require(ranking(rank([("quemoy", 60), ("kamchatka", 2)])))
        let terms = r.scores.map(\.term)
        #expect(!terms.contains("kamchatka"),
                "a word appearing twice can top a keyness ranking without saying anything about the documents")
        #expect(r.minimumScopeCount == Keyness.defaultMinimumScopeCount)
    }

    @Test("A scope with nothing above the floor reports that, rather than an empty ranking")
    func nothingAboveFloor() {
        injectReference()
        defer { KeynessFixtureReferences.clear() }
        #expect(rank([("a", 1), ("b", 2)])
                == .unavailable(.noTermsAboveFloor(minimum: Keyness.defaultMinimumScopeCount)))
    }

    @Test("A scope whose every word is typical reports that, and it is not an error")
    func nothingDistinctive() {
        injectReference()
        defer { KeynessFixtureReferences.clear() }
        // Only under-represented terms survive the floor.
        #expect(rank([("government", 10)]) == .unavailable(.nothingOverRepresented))
    }

    // MARK: - Honest disclosure

    @Test("Truncation is DETECTED, not assumed — the caveat is true either way")
    func truncationIsComputed() throws {
        injectReference()
        defer { KeynessFixtureReferences.clear() }
        // Fewer terms than the limit: the scope simply ran out, so the ranking is complete.
        let complete = try #require(ranking(rank([("quemoy", 60), ("treaty", 300)], termLimit: 220)))
        #expect(!complete.rankedAmongTopFrequent)
        // Exactly the limit: the frequency cut is what bounded the candidates.
        let truncated = try #require(ranking(rank([("quemoy", 60), ("treaty", 300)], termLimit: 2)))
        #expect(truncated.rankedAmongTopFrequent,
                "a cloud that returned exactly its limit was cut short, and a caveat claiming completeness would be false")
        #expect(truncated.candidateCount == 2)
    }

    @Test("Hiding one word does not turn a truncated fetch into a claim of completeness")
    func sessionHideDoesNotFlipTheCaveat() throws {
        injectReference()
        defer { KeynessFixtureReferences.clear() }
        // The cloud fetched its full limit and the user then hid one word from this cloud, so the
        // list handed to `rank` is one short. Judging truncation from THAT would flip the caveat to
        // "ranked over every word occurring at least 3 times here" — false, and unfalsifiable by a
        // reader.
        let r = try #require(ranking(rank([("quemoy", 60), ("treaty", 300)],
                                          fetchedTermCount: 220, termLimit: 220)))
        #expect(r.rankedAmongTopFrequent,
                "a fetch that hit its limit is truncated no matter how many words were hidden afterwards")
    }

    @Test("An unpriced term is distinguishable from one the corpus never used")
    func unpricedIsNotUnused() throws {
        injectReference(cutoffCount: 110)
        defer { KeynessFixtureReferences.clear() }
        // `matsu` is absent from the reference — but the reference only prices words occurring 110+
        // times corpus-wide, so its absence means "rarer than 110", not "never used". It is also
        // exactly the row a high keyness score floats to the top.
        let r = try #require(ranking(rank([("matsu", 40)])))
        let score = try #require(r.scores.first)
        #expect(score.referenceCount == 0)
        #expect(r.isUnpriced(score),
                "a bare '0 corpus-wide' would assert something the truncated reference cannot support")
        // With a cutoff of 1 nothing is truncated, so a zero really does mean unused.
        KeynessFixtureReferences.clear()
        injectReference(cutoffCount: 1)
        let complete = try #require(ranking(rank([("matsu", 40)])))
        let completeScore = try #require(complete.scores.first)
        #expect(!complete.isUnpriced(completeScore))
    }

    @Test("candidateCount reports what was SCORED, not what was handed in")
    func candidateCountExcludesFlooredTerms() throws {
        injectReference()
        defer { KeynessFixtureReferences.clear() }
        // Three terms in, one below the floor: a candidateCount echoing the input would overstate
        // the ranking's reach in the caveat the user reads.
        let r = try #require(ranking(rank([("quemoy", 60), ("treaty", 300), ("kamchatka", 1)])))
        #expect(r.candidateCount == 2)
    }

    /// #2080: the caveat under Distinctive names the floor the ranking states, "Ranked over every word occurring at
    /// least 3 times here". The count keeps no word below the reader's minimum count (1 to 20 in the settings), since
    /// `WordCloudCount.finalize` drops them before the ranking sees the scope. So at a minimum count of 4 or more, a word
    /// that occurs three times was never a candidate, and a floor of 3 names words the ranking never saw. The export
    /// under a collection's cloud has passed the higher of the two since L55 (`WordCloudExport`); the screen's ranking,
    /// and the export of the screen's cloud, which reads the same ranking, passed none and stated 3.
    @Test("The floor a ranking states is the count's minimum where that is higher, so the caveat names a floor that held (#2080)",
          arguments: [1, 2, 3, 4, 5, 20])
    func theStatedFloorHeld(minimumCount: Int) throws {
        injectReference()
        defer { KeynessFixtureReferences.clear() }
        var tuning = WordCloudTuning.standard
        tuning.minimumCount = minimumCount
        // Fewer terms than the limit, as a scope that ran out of words gives: the ranking says it is complete under
        // its floor, which is the caveat that names the floor.
        let r = try #require(ranking(rank([("quemoy", 60), ("treaty", 300)], termLimit: 220, tuning: tuning)),
                             "the settings' minimum count refused the comparison")
        #expect(!r.rankedAmongTopFrequent)
        #expect(r.minimumScopeCount == max(Keyness.defaultMinimumScopeCount, minimumCount),
                "a count that kept no word below \(minimumCount) states a floor of \(r.minimumScopeCount)")
    }

    @Test("The reference's coverage travels with the ranking, so the view can disclose it")
    func coverageTravels() throws {
        injectReference(cutoffCount: 110, distinctTerms: 254_027)
        defer { KeynessFixtureReferences.clear() }
        let r = try #require(ranking(rank([("quemoy", 60)])))
        #expect(r.referenceCutoffCount == 110,
                "without the cutoff a view cannot distinguish UNPRICED from absent-from-the-corpus")
        #expect(r.referenceDistinct == 254_027)
        #expect(r.referenceRetained == 3)
        #expect(r.generated == "2026-07-27")
    }

    // MARK: - Refusing to compare

    @Test("No artifact means no ranking — never a ranking against nothing")
    func noArtifact() {
        KeynessFixtureReferences.clear()
        #expect(rank([("quemoy", 60)]) == .unavailable(.noArtifact))
    }

    @Test("An unpriced lens is reported as such, not silently scored against an empty reference")
    func lensNotPriced() {
        injectReference()
        defer { KeynessFixtureReferences.clear() }
        #expect(rank([("kennedy", 60)], lens: .people) == .unavailable(.lensNotPriced(.people)))
    }

    @Test("Turning boilerplate exclusion off blocks the comparison")
    func boilerplateMismatchBlocks() {
        injectReference()
        defer { KeynessFixtureReferences.clear() }
        // The one-tap case from the cloud's own Options menu. With the layer off the scope fills
        // with department/telegram/washington at reference count zero, which keyness would rank as
        // the corpus's most distinctive vocabulary.
        #expect(rank([("quemoy", 60)], includeDiplomatic: false)
                == .unavailable(.configurationMismatch([.diplomaticLayer])))
    }

    @Test("Settings that only shrink the scope are still comparable")
    func shrinkingSettingsAllowed() {
        injectReference()
        defer { KeynessFixtureReferences.clear() }
        // A longer minimum length and a higher minimum count remove terms from the scope; every term
        // that survives still has a reference. Refusing these would withhold keyness from a user
        // whose settings cost nothing.
        for tuning in [WordCloudTuning(minimumLength: 5), WordCloudTuning(minimumCount: 9)] {
            if case .unavailable(let reason) = rank([("quemoy", 60)], tuning: tuning) {
                Issue.record("\(tuning) should not block keyness — got \(reason)")
            }
        }
    }

    // MARK: - Layout input

    @Test("The effect size is carried alongside G², and they can disagree about rank")
    func effectSizeIsIndependentOfSignificance() throws {
        // REAL figures, not invented ones: the scope and reference counts below are what
        // `FRUS, The Conference of Berlin (Potsdam), 1945, Vol. II` and the shipped
        // keyness-baseline.json actually contain. A first attempt at a synthetic fixture put both
        // rankings the same way round, and this test's own precondition caught it.
        //
        // `reparation` ranks 3rd on G² and `babelsberg` 5th — but babelsberg is 320x
        // over-represented against reparation's 25x. Ranked on evidence they go one way; ranked on
        // effect they go the other. A reader shown only the score would take reparation to be the
        // stronger finding, when babelsberg is the word that is almost unique to this volume.
        injectReference(["reparation": 21_314, "babelsberg": 507], totalTokens: 94_622_813)
        defer { KeynessFixtureReferences.clear() }
        let r = try #require(ranking(rank([("reparation", 1_423), ("babelsberg", 429)],
                                          scopeTotal: 250_418)))
        let common = try #require(r.scores.first(where: { $0.term == "reparation" }))
        let rare = try #require(r.scores.first(where: { $0.term == "babelsberg" }))
        #expect(common.logLikelihood > rare.logLikelihood,
                "precondition: G² must favour the higher-volume term, or this proves nothing")
        #expect(rare.logRatio > common.logRatio,
                "…while the effect size favours the more concentrated one — which is why both are shown")
        // ~25x vs ~320x — the numbers the row actually renders, via the property it renders them
        // from. Printing `logRatio` itself would show "4.7x" and "8.3x": a 13-fold understatement of
        // the gap, on a screen where nothing would look wrong.
        #expect(common.foldOverRepresentation > 20 && common.foldOverRepresentation < 30)
        #expect(rare.foldOverRepresentation > 250 && rare.foldOverRepresentation < 400)
        #expect(rare.foldOverRepresentation / common.foldOverRepresentation > 10,
                "the effect sizes must differ by an order of magnitude, or the fold conversion is not doing its job")
    }

    @Test("A term absent from the reference gets a finite effect size, not an infinity")
    func absentTermHasFiniteEffectSize() throws {
        injectReference()
        defer { KeynessFixtureReferences.clear() }
        let r = try #require(ranking(rank([("matsu", 40)])))
        let score = try #require(r.scores.first)
        // The +0.5 continuity correction. Without it the ratio is log2(x/0) = infinity, which the
        // fold conversion would render as "inf× more often here" and which breaks every sort.
        #expect(score.referenceCount == 0)
        #expect(score.logRatio.isFinite)
        #expect(score.foldOverRepresentation.isFinite,
                "an infinite multiple would render as \"inf× more often here\"")
    }

    @Test("Layout counts are positive and preserve the ranking's order")
    func layoutTermsArePositiveAndOrdered() throws {
        injectReference()
        defer { KeynessFixtureReferences.clear() }
        let r = try #require(ranking(rank([("quemoy", 60), ("treaty", 300)])))
        let layout = KeynessCloud.layoutTerms(r.scores)
        // WordCloudLayout.place returns NOTHING when the largest count is <= 0, and normalises over
        // Ints — a signed Double handed to it directly would empty the cloud.
        let counts = layout.map(\.count)
        let smallest = counts.min() ?? 0
        let descending = counts.sorted().reversed().map { $0 }
        #expect(smallest > 0)
        #expect(layout.map(\.term) == r.scores.map(\.term))
        #expect(counts == descending)
    }

    @Test("A tiny positive score still yields a drawable word")
    func tinyScoresSurviveTheIntConversion() {
        let score = KeynessScore(term: "x", scopeCount: 3, referenceCount: 3,
                                 logLikelihood: 0.0001, logRatio: 0.1)
        // Rounding to Int would give 0, and a 0 as the LARGEST count empties the whole cloud.
        #expect(KeynessCloud.layoutTerms([score]).first?.count == 1)
    }
}

// MARK: - CollectionDistinctiveTermsTests (L55)

/// A collection export's distinctive terms are a keyness reading's (L55; the Collections design's A12): the reading's
/// first scores, each with its measures and a word the reference does not price without a corpus count, and the facts
/// its caveats say; or why there is no reading, in the four reasons the export can say.
///
/// Version history:
///   1.0 — L55: initial implementation
@Suite("A collection export's distinctive terms are the keyness reading's (L55)")
struct CollectionDistinctiveTermsTests {

    /// A reading of four terms against a reference where `treaty` is ordinary, `quarantine` rare and `babelsberg`
    /// unpriced.
    private static func reading(wordForm: WordCloudWordForm = .dictionary) -> KeynessCloud.Outcome {
        let reference = KeynessReference(terms: ["treaty": 50_000, "quarantine": 400], totalTokens: 1_000_000,
                                         cutoffCount: 12, wordForm: wordForm, distinctTerms: 250_000,
                                         generated: "2026-07-27")
        let terms = [TermCount(term: "quarantine", count: 40), TermCount(term: "treaty", count: 30),
                     TermCount(term: "babelsberg", count: 12), TermCount(term: "line", count: 2)]
        return KeynessCloud.rank(terms: terms, scopeTotal: 10_000, fetchedTermCount: terms.count, termLimit: .max,
                                 availability: .available(reference))
    }

    @Test("The rows are the reading's first scores, a word the reference does not price without a corpus count")
    func rows() throws {
        let outcome = Self.reading()
        guard case .ranked(let ranking) = outcome else { Issue.record("no reading: \(outcome)"); return }
        #expect(Set(ranking.scores.map(\.term)) == ["quarantine", "babelsberg"], "the fixture no longer reads as it should")
        guard case .ranked(let printed) = CollectionWordCloud.Distinctive(outcome) else {
            Issue.record("the export has no reading"); return
        }
        #expect(printed.rows.map(\.term) == ranking.scores.map(\.term))
        for (row, score) in zip(printed.rows, ranking.scores) {
            #expect(row.keyness == score.logLikelihood && row.fold == score.foldOverRepresentation
                    && row.count == score.scopeCount)
            #expect(row.corpusCount == (score.term == "babelsberg" ? nil : score.referenceCount), "\(score.term)")
        }
        #expect(printed.overRepresentedCount == 2 && printed.minimumCount == ranking.minimumScopeCount
                && printed.rankedAmongTopFrequent == false && printed.candidateCount == ranking.candidateCount
                && printed.referenceCutoffCount == 12 && printed.comparedAsPrinted == false)
        // A limit keeps the first rows and says how many there were.
        guard case .ranked(let cut) = CollectionWordCloud.Distinctive(outcome, limit: 1) else {
            Issue.record("the export has no reading"); return
        }
        #expect(cut.rows.map(\.term) == [ranking.scores[0].term] && cut.overRepresentedCount == 2)
        // A reading counted as printed says so.
        guard case .ranked(let printedForms) = CollectionWordCloud.Distinctive(Self.reading(wordForm: .printed)) else {
            Issue.record("the export has no reading"); return
        }
        #expect(printedForms.comparedAsPrinted)
    }

    @Test("A reading that could not be made gives the reason the export can say")
    func reasons() {
        let cases: [(KeynessCloud.Unavailable, CollectionWordCloud.Distinctive.Unavailable)] = [
            (.noTermsAboveFloor(minimum: 3), .noTermsAboveFloor(minimum: 3)),
            (.nothingOverRepresented, .nothingOverRepresented),
            (.configurationMismatch([.foldPlurals]), .settingsDiffer),
            (.noArtifact, .noReference),
            (.pending, .noReference),
            (.languageAnalysisUnavailable, .noReference),
            (.lensNotPriced(.people), .noReference),
        ]
        for (reason, said) in cases {
            #expect(CollectionWordCloud.Distinctive(.unavailable(reason)) == .unavailable(said), "\(reason)")
        }
    }
}


// MARK: - Distinctive counts the series' documents alone (row L137, #2239)

/// What a volume's Distinctive ranks (row L137, #2239, the owner's answer 652): the series' documents alone, as the
/// bundled reference counts them. A volume's index also holds its front matter, such as the President's message that
/// opens a nineteenth-century volume, and the editors' note that opens a chapter ("For previous documentation, see…"),
/// and the reference counted neither.
///
/// The fixture's volume speaks one word in each: "proclamation" five times in its message, "armistice" five times
/// in its chapter's note, and "envoy" six times in its two documents. The reference prices "envoy" and neither of the
/// others, so a count that holds the message or the note ranks their words as the scope's most distinctive, unpriced,
/// and above the words of its documents.
///
/// `.serialized`, as `KeynessCloudTests` is: every case injects a reference into one shared static.
@Suite("Distinctive counts the series' documents alone (#2239)", .serialized)
@MainActor
struct DistinctiveSeriesCountTests {

    private static let lexicons = "lex-2239"
    private static let stopwords = "stop-2239"

    /// A volume of the shape #2239 measured: a message in its front matter, a chapter whose heading carries the
    /// editors' note, and two documents. None of the words the cases read is a bundled stopword.
    static let volumeXML = """
    <?xml version="1.0"?>
    <TEI><text>
    <front>
      <div type="section" xml:id="message"><head>Message</head>
        <p>The proclamation went to Congress. The proclamation was read aloud. The proclamation was printed.
        The proclamation was signed. The proclamation was answered.</p></div>
    </front>
    <body>
      <div type="chapter" xml:id="ch1"><head>Korea<note n="1" xml:id="ch1fn1">For the armistice, see the papers on the
        armistice. The armistice was signed. The armistice held. The armistice is printed above.</note></head>
        <div type="document" xml:id="d1" n="1"><head>1. Memorandum</head>
          <p>The envoy met the delegates. The envoy wrote home. The envoy waited. The envoy left the city.</p></div>
        <div type="document" xml:id="d2" n="2"><head>2. Memorandum</head>
          <p>The envoy reported the treaty terms. The envoy accepted the treaty.</p></div>
      </div>
    </body></text></TEI>
    """

    /// The reference: "envoy" and "treaty" priced as ordinary series vocabulary, the other two words not priced at all.
    private func injectReference() {
        let file = KeynessBaselineFile(
            version: 1, generated: "2026-10-12",
            provenance: .init(volumeCount: 553, documentCount: 314_616, tuning: .standard, topTermsPerList: 50),
            termsPerLens: 20_000,
            configuration: .init(tuning: .standard, includeDiplomatic: true,
                                 lexiconsDigest: Self.lexicons, stopwordsDigest: Self.stopwords),
            lenses: [WordCloudLens.allTerms.rawValue: .init(
                totalTokens: 1_000_000, distinctTerms: 250_000,
                terms: ["envoy": 60, "treaty": 400, "government": 200_000], cutoffCount: 12)])
        KeynessFixtureReferences.inject(file, digests: (lexicons: Self.lexicons, stopwords: Self.stopwords))
    }

    /// An index of ``volumeXML`` in a temporary directory, with its pipeline.
    private func withIndex(_ body: @MainActor (IndexingPipeline) async throws -> Void) async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSDistinctive2239-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        try Data(Self.volumeXML.utf8).write(to: volumes.appendingPathComponent("vol1.xml"))
        let databaseURL = dir.appendingPathComponent("test.sqlite")
        let store = try FTS5Store(databaseURL: databaseURL)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: databaseURL,
                                            volumesDirectory: volumes, concurrencyLimit: 1)
        try await pipeline.indexVolume("vol1")
        try await body(pipeline)
    }

    /// The count of every row of the fixture's index, as the corpus cloud counts its index, at the standard settings
    /// over the bundled lists.
    private func count(_ pipeline: IndexingPipeline,
                       keys: [WordCloudDocumentKey]) async throws -> WordCloudResult {
        _ = await WordCloudTestTagging.readyHealth()
        return try await WordCloudCount.count(
            keys: keys, pipeline: pipeline,
            tokenizer: WordCloudTokenizer.configured(
                tuning: .standard, lens: .allTerms, includeDiplomatic: true, wordForm: .dictionary,
                stopwords: try WordCloudResources.stopwords(), lexicons: try WordCloudResources.lexicons()),
            tagger: WordCloudTestTagging.tagger, countedUnder: .fullyWorking,
            indexVersion: pipeline.installedDateIndexVersion, limit: 220, minimumCount: 1)
    }

    @Test("A volume's Distinctive ranks its documents' words, and none of its front matter's or its chapter note's")
    func frontMatterAndChapterNotesAreLeftOut() async throws {
        // Every word the cases read is printed in its dictionary form, so a host with no lemmatiser counts them alike.
        try await withIndex { pipeline in
            let keys = try await pipeline.allDocumentKeys()
            // The control: the index holds the message and the chapter's note beside the two documents.
            #expect(Set(keys.map(\.documentId)) == ["message", "ch1", "d1", "d2"], "\(keys)")
            let result = try await count(pipeline, keys: keys)
            let counts = Dictionary(uniqueKeysWithValues: result.terms.map { ($0.term, $0.count) })
            // Frequency counts everything the scope holds.
            #expect(counts["proclamation"] == 5 && counts["armistice"] == 5 && counts["envoy"] == 6, "\(counts)")

            // Distinctive, as the Word Cloud ranks it. No await from here to the end.
            injectReference()
            defer { KeynessFixtureReferences.clear() }
            let outcome = KeynessFixtureReferences.rank(
                terms: result.terms, scopeTotal: result.totalTokenCount,
                fetchedTermCount: result.terms.count, termLimit: 220, lens: .allTerms,
                tuning: .standard, includeDiplomatic: true, languageAnalysis: .fullyWorking)
            guard case .ranked(let ranking) = outcome else {
                Issue.record("the volume has no Distinctive ranking: \(outcome)")
                return
            }
            let ranked = ranking.scores.map(\.term)
            #expect(ranked.contains("envoy"), "\(ranked)")
            #expect(!ranked.contains("proclamation"), "the President's message was ranked: \(ranked)")
            #expect(!ranked.contains("armistice"), "the chapter's note was ranked: \(ranked)")
        }
    }
}
