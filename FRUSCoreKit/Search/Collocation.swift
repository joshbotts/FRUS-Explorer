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

#if canImport(FTS5Store)
import FTS5Store
#endif
#if canImport(WordCloudKit)
import WordCloudKit
#endif

// MARK: - CollocationWindow

/// The text lying within ±N words of a query's matches in one document.
///
/// The inverse of the concordance: where `KWICBuilder` shows *each* occurrence in context for
/// reading, this collects the neighbourhoods for *counting*.
///
/// ## Words, not characters
/// `KWICBuilder`'s radius is characters, snapped outward to a word boundary — right for a readable
/// line, wrong for a measure. "Within ten words" is what a researcher means and what a proximity
/// operator counts, so the window here is a count of words.
///
/// ## Overlapping windows are MERGED, not double-counted
/// Two matches within 2N words share neighbours. Counting a shared word once per match inflates it
/// exactly where the query term is dense — which is exactly where a researcher is most likely to be
/// looking. So the windows are unioned and every token is counted once.
///
/// The choice matters less than its consistency: the same merge decides both the counts and the
/// total they are divided by. Applying it to one and not the other is invisible on screen and wrong
/// everywhere.
///
/// Version history:
///   1.0 — S-2: initial implementation
///   1.1 — 2026-11-24 (FRUS Explorer Light, S29b): moved into FRUSCoreKit, public, with the result and
///          the analysis, so a host collects and ranks a search's neighbours by the app's rules
public enum CollocationWindow {

    /// One document's contribution.
    public struct DocumentScan: Equatable, Sendable {
        /// The merged window text, as runs of the document's own prose. Runs are kept separate
        /// rather than concatenated so a caller can join them with a break the lemmatiser will
        /// respect — splicing two distant passages into one sentence invents adjacency.
        public let runs: [String]
        /// How many matches of the query were found.
        public let anchorCount: Int
        /// Matches beyond ``maxAnchorsPerDocument`` that contributed no window.
        public let omittedAnchorCount: Int
    }

    /// Matches counted per document before the rest are dropped.
    ///
    /// A single memo that uses the query term two hundred times would otherwise dominate a
    /// collocation over a thousand documents, and the result would describe that memo's habits
    /// rather than the corpus's. Bounded, and the omission is reported rather than absorbed.
    public static let maxAnchorsPerDocument = 200

    /// Collects the merged ±`windowSize`-word neighbourhoods of every match in `body`.
    ///
    /// - Parameters:
    ///   - body: the document's indexed text.
    ///   - stems: Porter stems of the query's positive terms — the same set the concordance and the
    ///     highlighter match on, so the words treated as matches here are the words the reader sees
    ///     highlighted.
    ///   - windowSize: how many words either side of a match to collect.
    public static func scan(body: String, stems: [String], windowSize: Int) -> DocumentScan {
        guard !body.isEmpty, !stems.isEmpty, windowSize > 0 else {
            return DocumentScan(runs: [], anchorCount: 0, omittedAnchorCount: 0)
        }
        let stemSet = Set(stems)
        // The same near-free rejection the highlighter and KWIC use: Porter only rewrites suffixes,
        // so a word whose first character is not among the stems' first characters cannot stem to
        // one. Worth far more here than in KWIC — this runs over a whole result set.
        let firstLetters = Set(stemSet.compactMap { $0.first })

        // One pass, recording each word's range. Deliberately NOT `Array(body)` the way KWIC does:
        // a `Character` is 16 bytes, so a 1.2 MB document — and the corpus has one — would
        // materialise ~20 MB before a single word was examined, on a path that runs over hundreds
        // of documents.
        var wordRanges: [Range<String.Index>] = []
        var anchorPositions: [Int] = []
        var index = body.startIndex
        while index < body.endIndex {
            guard body[index].isLetter || body[index].isNumber else {
                index = body.index(after: index)
                continue
            }
            let wordStart = index
            while index < body.endIndex, body[index].isLetter || body[index].isNumber {
                index = body.index(after: index)
            }
            let range = wordStart..<index
            if let first = body[range].first?.lowercased().first, firstLetters.contains(first),
               stemSet.contains(PorterStemmer.stem(body[range].lowercased())) {
                anchorPositions.append(wordRanges.count)
            }
            wordRanges.append(range)
        }

        guard !anchorPositions.isEmpty else {
            return DocumentScan(runs: [], anchorCount: 0, omittedAnchorCount: 0)
        }
        let used = anchorPositions.prefix(maxAnchorsPerDocument)
        let anchorSet = Set(anchorPositions)

        // Union the windows into covered word indices, then walk them once in order. The anchor's
        // own position is excluded: it is the centre, not a neighbour, and leaving it in makes every
        // query term the top collocate of itself.
        var covered = Set<Int>()
        for position in used {
            let lower = max(0, position - windowSize)
            let upper = min(wordRanges.count - 1, position + windowSize)
            for i in lower...upper where !anchorSet.contains(i) { covered.insert(i) }
        }
        guard !covered.isEmpty else {
            return DocumentScan(runs: [], anchorCount: anchorPositions.count,
                                omittedAnchorCount: max(0, anchorPositions.count - used.count))
        }

        // Contiguous runs become one span of the document's own text, punctuation and all, so the
        // lemmatiser sees prose rather than a word list. A gap starts a new run.
        var runs: [String] = []
        var runStart = -1
        var previous = -2
        for i in covered.sorted() {
            if i != previous + 1 {
                if runStart >= 0 {
                    runs.append(String(body[wordRanges[runStart].lowerBound..<wordRanges[previous].upperBound]))
                }
                runStart = i
            }
            previous = i
        }
        if runStart >= 0 {
            runs.append(String(body[wordRanges[runStart].lowerBound..<wordRanges[previous].upperBound]))
        }
        return DocumentScan(runs: runs, anchorCount: anchorPositions.count,
                            omittedAnchorCount: max(0, anchorPositions.count - used.count))
    }
}

// MARK: - WordsSoughtTogether

/// How a search asked for its words to stand together, which Collocates doesn't hold them to.
///
/// Collocates reads the words around each of the search's words wherever that word stands
/// (`SearchService.positiveTerms(from:)`). A search for the phrase "missile crisis" finds 310 documents, and they hold
/// *missile* 1,186 times and *crisis* 732, so 1,918 places are read, of which 1,144 are apart from the phrase (the whole
/// series, index version 81). The note under Collocates says so for a search that asked for its words together
/// (``CollocationCaveatCopy/eachWordCounts(_:)``), and for no other.
///
/// Version history:
///   1.0 — 2026-12-23 (row L176, the owner's answer 836): initial implementation
public enum WordsSoughtTogether: Equatable, Sendable {
    /// As a phrase: in quotation marks, or in Advanced Search's phrase field.
    case inPhrase
    /// Near one another: in a `NEAR(…)`.
    case nearOneAnother

    /// What `parameters` ask, or `nil` where their words may stand anywhere in a document.
    ///
    /// Read from the parse the search itself runs (`SearchService.parsedQuery(for:columnPrefix:)`), so an excluded
    /// phrase, or a quotation mark round one word, asks for nothing. A search with both a phrase and a `NEAR` reads as a
    /// phrase, and the sentence is true of its words either way.
    ///
    /// - Parameter parameters: The search that found the documents.
    public init?(askedBy parameters: SearchParameters) {
        let searched = SearchService.parsedQuery(for: parameters).operands.filter { !$0.isNegated }
        if searched.contains(where: { $0.kind == .phrase && Self.wordCount(of: $0.text) > 1 }) {
            self = .inPhrase
        } else if searched.contains(where: {
            $0.kind == .proximity && Self.wordCount(of: SearchService.strippingNearScaffolding($0.text)) > 1
        }) {
            self = .nearOneAnother
        } else {
            return nil
        }
    }

    /// How many words `text` holds, by the rule that takes a search's words from it.
    private static func wordCount(of text: String) -> Int {
        text.split(whereSeparator: \.isWhitespace)
            .filter { !FTS5InlineQueryParser.trimmingTokenizerSeparators(String($0)).isEmpty }.count
    }
}

// MARK: - CollocationResult

/// What appears near a query's matches, ranked by how distinctive it is of that neighbourhood.
///
/// Version history:
///   1.0 — S-2: initial implementation
///   1.1 — #1608: ``wordForm``, and the note a ranking of printed forms carries
///   1.2 — 2026-11-24 (FRUS Explorer Light, S29b): moved into FRUSCoreKit, public
///   1.3 — 2026-12-23 (row L176): ``wordsSoughtTogether``
public struct CollocationResult: Equatable, Sendable {

    /// Neighbours over-represented beside the query, most distinctive first.
    public let scores: [KeynessScore]
    /// Words either side of each match that were collected.
    public let windowSize: Int
    /// Documents whose text was actually scanned.
    public let documentsScanned: Int
    /// Documents in the result set.
    public let documentsInScope: Int
    /// Documents the scan actually reached before the budget stopped it. Distinct from
    /// ``documentsScanned``, which counts only those that had cached text — conflating the two made
    /// a complete scan report itself as truncated whenever a document was missing from the cache.
    public let documentsOffered: Int
    /// Matches found across the scanned documents.
    public let anchorCount: Int
    /// Matches dropped by the per-document bound.
    public let omittedAnchorCount: Int
    /// Surviving tokens inside the merged windows — the denominator the scores divide by.
    public let windowTokenCount: Int
    /// The floor a neighbour had to clear to be ranked.
    public let minimumCount: Int
    /// The smallest corpus count the reference prices; below it a neighbour is *unpriced*.
    public let referenceCutoffCount: Int
    /// The reference artifact's generation stamp.
    public let generated: String?
    /// The form the neighbours and the reference were both counted in (#1608). `.printed` is the
    /// fallback of a launch whose language analysis has no lemmatiser.
    public let wordForm: WordCloudWordForm
    /// How the search asked for its words to stand together, or `nil` where they could stand anywhere. It's the search
    /// this ranking was made for, so the note can't describe a later one.
    public let wordsSoughtTogether: WordsSoughtTogether?

    /// A result of `scores`, spelt out so a host can make one (FRUS Explorer Light, S29b).
    public init(scores: [KeynessScore], windowSize: Int, documentsScanned: Int, documentsInScope: Int,
                documentsOffered: Int, anchorCount: Int, omittedAnchorCount: Int, windowTokenCount: Int,
                minimumCount: Int, referenceCutoffCount: Int, generated: String?, wordForm: WordCloudWordForm,
                wordsSoughtTogether: WordsSoughtTogether? = nil) {
        self.scores = scores
        self.windowSize = windowSize
        self.documentsScanned = documentsScanned
        self.documentsInScope = documentsInScope
        self.documentsOffered = documentsOffered
        self.anchorCount = anchorCount
        self.omittedAnchorCount = omittedAnchorCount
        self.windowTokenCount = windowTokenCount
        self.minimumCount = minimumCount
        self.referenceCutoffCount = referenceCutoffCount
        self.generated = generated
        self.wordForm = wordForm
        self.wordsSoughtTogether = wordsSoughtTogether
    }

    /// What the panel says above a ranking of printed forms, or `nil` for one of dictionary forms
    /// (#1608): ``CollocationAnalysis/printedFormsNote(for:)``.
    public var printedFormsNote: String? { CollocationAnalysis.printedFormsNote(for: wordForm) }

    /// Whether the budget stopped the scan short of the whole result set.
    ///
    /// Keyed on what the scan was OFFERED, not on what had text: a result set containing documents
    /// whose body was never cached is not a bounded scan, and reporting it as one would tell a
    /// researcher their ranking is partial when it is complete.
    public var wasBounded: Bool { documentsOffered < documentsInScope }
}

// MARK: - CollocationAnalysis

/// Builds a ``CollocationResult`` from window text.
///
/// Kept separate from the scan so the statistical half is testable without a database: the scan
/// turns documents into window text, this turns window text into a ranking.
///
/// ## Why not `KeynessCloud.rank`
/// That entry point is documented as "a re-ranking, not a second computation" over the word cloud's
/// already-truncated top-N list, and three of its parameters exist to describe that truncation.
/// Collocation counts its own tokens from scratch and truncates nothing, so it scores through
/// `Keyness` directly and reports its own bounds.
///
/// Version history:
///   1.0 — S-2: initial implementation
///   1.1 — #1373: `Unavailable.languageAnalysisUnavailable`
///   1.2 — #1608: `rank` takes the form the neighbours were counted in and a ``KeynessReference``,
///          and refuses a reference counted in the other form; the two refusals that are a result
///          of the count carry its form, and ``printedFormsNote(for:)`` is what the panel says of
///          a count of printed forms, ranked or not
///   1.3 — 2026-11-24 (FRUS Explorer Light, S29b): moved into FRUSCoreKit, public
public enum CollocationAnalysis {

    /// What the panel says of neighbours counted and compared as printed, or `nil` for a count in
    /// dictionary forms (#1608).
    ///
    /// The owner's condition for the fallback, in one place: that it happened, why, and that the
    /// result can differ from a device whose language analysis reduces words to their dictionary
    /// forms. The example is a verb on purpose: under the default settings a regular plural is
    /// folded by rule in a printed count too, so "negotiation" and "negotiations" are one word in
    /// both, and a plural would be a false example.
    ///
    /// One sentence for a ranking and for a count that ranked nothing
    /// (``Unavailable/printedFormsNote``): "no word appears at least three times" is as much a
    /// result of counting "negotiated" and "negotiating" apart as a ranking is.
    ///
    /// It says nothing of the re-check. As first written it closed "FRUS Explorer checks again each
    /// time you come back to it, and this panel is ranked again if it recovers", and on an iPhone 17
    /// at the default text size the note was then seven lines and left two rows of the ranking on
    /// screen. The panel still rebuilds when a re-check adopts a lemmatiser
    /// (`CollocationRebuildKey.language`), and the note going is what says so.
    ///
    /// - Parameter wordForm: The form the neighbours and the reference were counted in.
    public static func printedFormsNote(for wordForm: WordCloudWordForm) -> String? {
        guard wordForm == .printed else { return nil }
        return String(localized: "search.collocation.printedForms.note",
                      defaultValue: "Compared as printed: this device’s language analysis isn’t reducing words to their dictionary forms right now, so “negotiate” and “negotiated” count as two words, here and in the corpus reference. A device that does reduce them (a Mac, or another iPhone or iPad) can rank these neighbors differently.")
    }

    /// Why a collocation could not be produced.
    public enum Unavailable: Equatable, Sendable {
        /// No verdict yet.
        case pending
        /// The scan could not finish — it was cancelled, or the index could not be read.
        ///
        /// Emphatically NOT folded into ``noMatches``. A cancelled scan says nothing whatever about
        /// the query, and "none of these results contains a whole word this measure can centre on"
        /// is a specific, checkable, false claim about it. Switching modes or re-running a search
        /// cancels a scan in flight, so this is the common case, not the rare one.
        case scanFailed
        /// The bundled reference is missing or would not decode.
        case noArtifact
        /// The live tokenisation is not comparable to the reference's.
        case configurationMismatch([KeynessBaselineFile.Configuration.Mismatch])
        /// The neighbours and the reference are counted in different forms, and no setting fixes
        /// it (#1373). Since #1608 a launch with no lemmatiser counts the neighbours as printed and
        /// ranks them against the reference counted as printed, so this is left for the launch whose
        /// printed-form reference did not load — and for a caller that hands ``rank`` a reference of
        /// the other form.
        case languageAnalysisUnavailable
        /// The query matched nothing whose neighbourhood could be collected.
        case noMatches
        /// Neighbours were collected, but none occurs often enough to be ranked. `wordForm` is the
        /// form they were counted in (#1608): counted as printed, "negotiated" twice and
        /// "negotiating" twice are two words under a floor of three, where a count in dictionary
        /// forms ranks "negotiate" at four.
        case noNeighboursAboveFloor(minimum: Int, wordForm: WordCloudWordForm)
        /// Every neighbour is *under*-represented — the query sits in ordinary prose. `wordForm` is
        /// the form the neighbours and the reference were counted in (#1608).
        case nothingDistinctive(wordForm: WordCloudWordForm)

        /// What the panel says beside this refusal when it is a result of a count of printed forms,
        /// or `nil` (#1608). Only the two refusals reached after the neighbours were counted and
        /// compared carry a form; every other one says nothing about the words near the matches.
        public var printedFormsNote: String? {
            switch self {
            case .noNeighboursAboveFloor(_, let wordForm), .nothingDistinctive(let wordForm):
                return CollocationAnalysis.printedFormsNote(for: wordForm)
            case .pending, .scanFailed, .noArtifact, .configurationMismatch,
                 .languageAnalysisUnavailable, .noMatches:
                return nil
            }
        }
    }

    /// The outcome of asking what appears near a query.
    public enum Outcome: Equatable, Sendable {
        case ranked(CollocationResult)
        case unavailable(Unavailable)

        /// The outcome to show before any verdict exists.
        public static let pending = Outcome.unavailable(.pending)
    }

    /// Tokenises window text and ranks it against the corpus reference.
    ///
    /// - Parameters:
    ///   - counts: term → occurrences inside the merged windows, produced by the caller with
    ///     ``WordCloudTokenizer/accumulate(from:into:)`` so the terms are in the same form the
    ///     reference is keyed by. Counting them any other way — Porter stems, or the other
    ///     ``WordCloudWordForm`` — compares two different vocabularies and fails systematically.
    ///   - wordForm: the form `counts` are in: the tokenizer's own (`WordCloudTokenizer.wordForm`).
    ///     A reference counted in the other form is refused, not ranked against (#1608).
    ///   - windowTokenCount: surviving tokens across those same windows. `accumulate` returns it;
    ///     it is the denominator, and it must come from the same merge policy as `counts`.
    ///   - anchorLemmas: the query terms in lemma form, excluded from the ranking. A term is not a
    ///     collocate of itself, and with two matches within 2N words each would otherwise appear in
    ///     the other's window.
    ///   - reference: the corpus counts and true total, from the host's lookup (`KeynessReferences`;
    ///     the app's `BundledKeynessBaseline`).
    ///   - wordsSoughtTogether: how the search asked for its words to stand together, which the result carries to its
    ///     note.
    public static func rank(
        counts: [String: Int],
        windowTokenCount: Int,
        anchorLemmas: Set<String>,
        windowSize: Int,
        documentsScanned: Int,
        documentsInScope: Int,
        documentsOffered: Int,
        anchorCount: Int,
        omittedAnchorCount: Int,
        wordForm: WordCloudWordForm,
        reference: KeynessReference,
        wordsSoughtTogether: WordsSoughtTogether? = nil,
        minimumCount: Int = Keyness.defaultMinimumScopeCount
    ) -> Outcome {
        // Before anything is said about the query: printed forms against dictionary-form counts
        // would score every inflected neighbour as a word the corpus never used, and the reverse
        // would miss them. Both hosts take the tokenizer and the reference from one verdict
        // (`CollocationConfiguration`), so this is a guard against a caller that does not.
        guard reference.wordForm == wordForm else {
            return .unavailable(.languageAnalysisUnavailable)
        }
        guard anchorCount > 0, windowTokenCount > 0, !counts.isEmpty else {
            return .unavailable(.noMatches)
        }
        let neighbours = counts.filter { !anchorLemmas.contains($0.key) }
        guard neighbours.values.contains(where: { $0 >= minimumCount }) else {
            return .unavailable(.noNeighboursAboveFloor(minimum: minimumCount, wordForm: wordForm))
        }
        let scored = Keyness.score(
            scopeCounts: neighbours,
            referenceCounts: reference.terms,
            scopeTotal: windowTokenCount,
            referenceTotal: reference.totalTokens,
            minimumScopeCount: minimumCount
        )
        let overRepresented = scored.filter(\.isOverused)
        guard !overRepresented.isEmpty else {
            return .unavailable(.nothingDistinctive(wordForm: wordForm))
        }

        return .ranked(CollocationResult(
            scores: overRepresented,
            windowSize: windowSize,
            documentsScanned: documentsScanned,
            documentsInScope: documentsInScope,
            documentsOffered: documentsOffered,
            anchorCount: anchorCount,
            omittedAnchorCount: omittedAnchorCount,
            windowTokenCount: windowTokenCount,
            minimumCount: minimumCount,
            referenceCutoffCount: reference.cutoffCount,
            generated: reference.generated,
            wordForm: wordForm,
            wordsSoughtTogether: wordsSoughtTogether
        ))
    }
}
