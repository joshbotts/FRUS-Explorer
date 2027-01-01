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

import SwiftUI

// MARK: - CollocationView

/// What the query's matches keep company with, across the whole result set.
///
/// ## Shared, like the concordance
/// `SearchView` (iOS) and `SearchSheet` (macOS) are parallel implementations that share no results
/// list. The panel is shared anyway, for the reason the concordance is: a measure whose presentation
/// differs between platforms is a measure that cannot be compared across them.
///
/// ## Two numbers, because one of them is misleading alone
/// The list is ranked on log-likelihood, which measures **evidence** and therefore grows with how
/// much text a scope contains. Window corpora are small, so a merely-common neighbour with a modest
/// lift can outrank the word a researcher would call the collocate — measured in
/// `CollocationAnalysisTests`, `government` at 15× scores 10,277 while `ratify` at 22× scores 371.
/// The effect size sits beside the score for exactly that reason, and the ordering control lets a
/// reader rank on either.
///
/// Version history:
///   1.0 — S-2: initial implementation
///   1.1 — #1373: says when this device's tagger cannot lemmatise, rather than ranking printed forms
///   1.2 — #1539: that refusal says the app checks again on each return, and the panel rebuilds when
///          a re-check adopts a better verdict (`CollocationRebuildKey.language`)
///   1.3 — #1608: a launch with no lemmatiser ranks printed forms against the reference counted as
///          printed, and the list opens with a row that says so (`CollocationResult.printedFormsNote`);
///          a count of printed forms that ranked nothing says so too, above its refusal
///   1.4 — #1683: the caveat's counts of what the scan read, and of where it stopped, are grouped
///          (`CollocationCaveatCopy`)
///   1.5 — #1683: on the Mac the Within picker takes its own size, so its label and its left cap are on screen,
///          and Rank by does too, so the two labels start at one edge
///   1.6 — 2026-11-23 (FRUS Explorer Light, S29a): a reference counted by another tokenizer is named
///          (`Mismatch.tokenizer`), as the Word Cloud names it; the app's own counts never meet one
///   1.7 — #2218: the note is the list's first row, whole on every platform, and the definition of *unpriced* is a
///          row of its own just above the first word marked so, in the order shown (`CollocationListRow`)
///   1.8 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   1.9 — 2026-12-23 (row L176, the owner's answer 836): the note says that each word of a phrase counts on its own,
///          and what the score measures; the refusals say what the app compares, in the app's own words
///   1.10 — 2026-12-28 (row L185, the owner's answer 945): VoiceOver reads the score a row ends in under *Evidence* (#2372);
///          the first of those sentences is gone, since a phrase is read as one; and *No Collocates* says what's left to say
///   1.11 — 2026-12-31 (row L200): *No Collocates* takes the room there is, so the Mac's rows above it stay where they are;
///          the list says when it comes up, to be put back where the reader had it when a phone is turned (`ComesUpInReading`)
///   1.12 — 2026-12-31 (row L201, #2428; the owner's answer 1095): VoiceOver reads a word's place in the list before the word,
///          and has *Copy* as its action
struct CollocationView: View {

    /// Which set the search is showing, so the panel can say what it measured over.
    let scope: ResultSetScope

    /// The outcome to present.
    let outcome: CollocationAnalysis.Outcome
    /// Whether the search has words, and not filters alone. It has nothing to read around without any.
    let searchHasWords: Bool
    /// Words either side of a match, adjustable here.
    @Binding var windowSize: Int
    /// Which number the list is ordered on.
    @Binding var order: CollocationOrder
    /// Whether a scan is in flight.
    let isLoading: Bool

    /// The window sizes offered. A short list rather than a free stepper: these are the spans that
    /// mean something — a clause, a sentence, a paragraph — and an arbitrary 13 is not a better
    /// question than 10.
    static let windowSizes = [5, 10, 20, 50]

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            switch outcome {
            case .ranked(let result):
                if isLoading { loading } else { list(result) }
            case .unavailable(let reason):
                if isLoading { loading } else { unavailable(reason) }
            }
        }
    }

    // MARK: - Pieces

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                Picker(selection: $windowSize) {
                    ForEach(Self.windowSizes, id: \.self) {
                        Text(CountCopy.phrase($0,
                                              one: String(localized: "search.collocation.window.one",
                                                          defaultValue: "±%@ word"),
                                              many: String(localized: "search.collocation.window.many",
                                                           defaultValue: "±%@ words"))).tag($0)
                    }
                } label: {
                    Text(String(localized: "search.collocation.window.label", defaultValue: "Within"))
                }
                #if os(macOS)
                .pickerStyle(.segmented)
                // Its own size, label and four segments (#1683). Held to 300 pt it needed more than
                // that: its label sat off the panel's leading edge and the control's left cap was cut,
                // in the Mac check copy on 2026-10-20 as on 2026-10-11.
                .fixedSize()
                #endif
                Spacer(minLength: 8)
            }
            Picker(selection: $order) {
                ForEach(CollocationOrder.allCases, id: \.self) { Text($0.pickerLabel).tag($0) }
            } label: {
                Text(String(localized: "search.collocation.order.label", defaultValue: "Rank by"))
            }
            .pickerStyle(.segmented)
            #if os(macOS)
            // Its own size too, so that its label starts where Within's does: centred in a 300 pt frame,
            // it began about ten points to the right of the picker above it (#1683).
            .fixedSize()
            #endif
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    /// What the scan could and could not see, which the list's first row says (#2218). Stated, never implied by a
    /// short list.
    ///
    /// Without the definition of *unpriced*, which is a row of its own just above the first word the list marks so
    /// (``CollocationListRow``). Until #2218 the definition opened this note whatever the list held, under the
    /// pickers, where iPhone and iPad cut the note at four lines and the Mac gave the rest in a tooltip.
    private func scanNote(_ result: CollocationResult) -> String {
        var parts: [String] = [
            // WHICH set was measured, then how much of it the scan read, in one sentence (row 1.1's copy pass, answer
            // 414). No count of results: macOS's over-cap advisory sits above every panel with those figures.
            scope.collocationNote(occurrences: result.anchorCount, documents: result.documentsScanned)
        ]
        if result.wasBounded {
            parts.append(CollocationCaveatCopy.bounded(offered: result.documentsOffered,
                                                       inScope: result.documentsInScope))
        }
        if result.omittedAnchorCount > 0 {
            parts.append(CollocationCaveatCopy.omitted(result.omittedAnchorCount))
        }
        // Under Concentration a row ends in its multiple, with its "×", and needs no sentence.
        if order == .evidence { parts.append(CollocationCaveatCopy.score) }
        return parts.joined(separator: " ")
    }

    private func list(_ result: CollocationResult) -> some View {
        List {
            // What the scan measured, as the list's first row (#2218). A row, not a line of the header: a row wraps
            // to its whole length at every text size and scrolls with the list, where the header cut the note at
            // four lines on iPhone and iPad, and anything taller would push the rows out of a column that does not
            // scroll.
            noteRow(scanNote(result), identifier: Self.noteIdentifier)
            // A ranking of printed forms says so before its first word (#1608), as a row for the same reason.
            if let note = result.printedFormsNote {
                printedFormsNoteRow(note)
            }
            // The words in the order shown, and what *unpriced* means just above the first word marked so (#2218,
            // the owner's answer 618): where a reader meets the label, and in no list without one.
            ForEach(CollocationListRow.rows(for: result.scores, order: order,
                                            cutoffCount: result.referenceCutoffCount)) { row in
                switch row {
                case .unpricedDefinition:
                    noteRow(CollocationCaveatCopy.unpriced(cutoff: result.referenceCutoffCount),
                            identifier: Self.unpricedDefinitionIdentifier)
                case .word(let rank, let score):
                    wordRow(rank: rank, score: score, result)
                }
            }
        }.measuresLastRows()
        .modifier(ComesUpInReading())
        #if os(iOS)
        .listStyle(.plain)
        #else
        .listStyle(.inset)
        #endif
    }

    /// A ranked word's row: its place in the order shown, the word with its numbers, and the number the list is
    /// ordered on.
    private func wordRow(rank: Int, score: KeynessScore, _ result: CollocationResult) -> some View {
        HStack(spacing: 10) {
            Text("\(rank)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.tertiary)
                .frame(minWidth: 28, alignment: .trailing)
            VStack(alignment: .leading, spacing: 1) {
                Text(score.term).font(.body)
                Text(Self.counts(score, cutoffCount: result.referenceCutoffCount))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .monospacedDigit()
            }
            Spacer()
            // The number the list is SORTED on. Always showing G² while ranking on effect made
            // the list look unsorted — the trailing column descended, then did not.
            Text(Self.rankedValue(score, order: order))
                .font(.callout.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(minWidth: 56, alignment: .trailing)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: Self.spokenWord(score, rank: rank)))
        .accessibilityValue(Text(Self.spokenNumbers(score, order: order, cutoffCount: result.referenceCutoffCount)))
        .contextMenu { copyButton(score) }
        // VoiceOver offers no menu of a row's, so it has the item as the row's action (#2006; L201).
        .accessibilityActions { copyButton(score) }
    }

    /// *Copy*, for a word's menu and for VoiceOver.
    private func copyButton(_ score: KeynessScore) -> some View {
        Button {
            #if os(iOS)
            UIPasteboard.general.string = score.term
            #else
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(score.term, forType: .string)
            #endif
        } label: {
            Label(String(localized: "common.copy", defaultValue: "Copy"),
                  systemImage: "doc.on.doc")
        }
    }

    /// The accessibility identifier of the list's first row, which says what the scan measured (#2218).
    static let noteIdentifier = "search.collocation.note"

    /// The accessibility identifier of the row that says what *unpriced* means (#2218).
    static let unpricedDefinitionIdentifier = "search.collocation.unpricedDefinition"

    /// A row of the list that is a sentence rather than a word (#2218): the note, and the definition of *unpriced*.
    /// Drawn as the note on printed forms is, whole at every text size.
    private func noteRow(_ text: String, identifier: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier(identifier)
    }

    /// The accessibility identifier of the row that says a ranking compared printed forms (#1608).
    static let printedFormsNoteIdentifier = "search.collocation.printedFormsNote"

    /// The row that says the neighbours were counted and compared as printed (#1608): the first row
    /// of a ranking, and the first row above a refusal that is a result of the same count.
    private func printedFormsNoteRow(_ note: String) -> some View {
        Text(note)
            .font(.caption)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier(Self.printedFormsNoteIdentifier)
    }

    /// The trailing number, which is always whatever the list is ordered by.
    private static func rankedValue(_ score: KeynessScore, order: CollocationOrder) -> String {
        switch order {
        case .evidence:
            return scoreFormatter.string(from: NSNumber(value: score.logLikelihood)) ?? ""
        case .effect:
            let fold = score.foldOverRepresentation
            return (fold >= 10 ? fold.formatted(.number.precision(.fractionLength(0)))
                               : fold.formatted(.number.precision(.fractionLength(1)))) + "×"
        }
    }

    /// The row's word as VoiceOver reads it, after its place in the list, "3, missile": the number drawn before it was said
    /// nowhere (L201, #2428; the owner's answer 1095). Not private, so that a test can read it.
    static func spokenWord(_ score: KeynessScore, rank: Int) -> String {
        String(format: String(localized: "search.collocation.row.a11y %@ %@", defaultValue: "%1$@, %2$@"), rank.formatted(), score.term)
    }

    /// The row's numbers as VoiceOver reads them after its word (#2372): under *Evidence* the score the list is ordered by, which
    /// stands at the row's end and not in its line, and then the line. Under *Concentration* the row ends in its multiple,
    /// which the line starts with. Not private, so that a test can read it.
    static func spokenNumbers(_ score: KeynessScore, order: CollocationOrder, cutoffCount: Int) -> String {
        let counts = counts(score, cutoffCount: cutoffCount)
        guard order == .evidence else { return counts }
        return CollocationCaveatCopy.spokenRow(score: rankedValue(score, order: order), counts: counts)
    }

    /// The row's numbers: the effect size, then both raw counts — with *unpriced* said plainly.
    private static func counts(_ score: KeynessScore, cutoffCount: Int) -> String {
        let fold = score.foldOverRepresentation
        let formatted = fold >= 10
            ? fold.formatted(.number.precision(.fractionLength(0)))
            : fold.formatted(.number.precision(.fractionLength(1)))
        if CollocationOrder.isUnpriced(score, cutoffCount: cutoffCount) {
            return CollocationCaveatCopy.rowCountsUnpriced(fold: formatted, nearby: score.scopeCount, cutoff: cutoffCount)
        }
        return CollocationCaveatCopy.rowCounts(fold: formatted, nearby: score.scopeCount,
                                               seriesWide: score.referenceCount)
    }

    private var loading: some View {
        VStack(spacing: 10) {
            ProgressView()
            Text(String(localized: "search.collocation.loading",
                        defaultValue: "Reading the words around your matches…"))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func unavailable(_ reason: CollocationAnalysis.Unavailable) -> some View {
        let message = ContentUnavailableView(
            String(localized: "search.collocation.unavailable.title", defaultValue: "No Collocates"),
            systemImage: "circle.grid.cross",
            description: Text(Self.detail(for: reason, searchHasWords: searchHasWords))
        )
        if let note = reason.printedFormsNote {
            // "No word appears at least three times" and "nothing here is used more than across the
            // corpus" are results of the count, and on a launch with no lemmatiser the count was of
            // printed forms: a device that reduces words can rank where this one found nothing. So
            // the refusal says what a ranking says, in the same first row (#1608). A list, because
            // a list scrolls: the note and the refusal together are taller than the panel at the
            // accessibility text sizes. Every other refusal is drawn as it always was.
            List {
                printedFormsNoteRow(note)
                message
                    .listRowSeparator(.hidden)
            }.measuresLastRows()
            #if os(iOS)
            .listStyle(.plain)
            #else
            .listStyle(.inset)
            #endif
        } else {
            // All the room there is, or a Mac's Search window centers its rows around the page (L18), as it did here: the search
            // field and every row under it sank by about 50 points, under an empty band (row L200).
            message.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    /// What the panel says for each refusal. Not private, so that a test can read the sentences.
    static func detail(for reason: CollocationAnalysis.Unavailable, searchHasWords: Bool = true) -> String {
        switch reason {
        case .pending:
            return String(localized: "search.collocation.unavailable.pending",
                          defaultValue: "Loading the series’ word counts…")
        case .scanFailed:
            return String(localized: "search.collocation.unavailable.scanFailed",
                          defaultValue: "The app couldn’t finish reading your results. Close Collocates and open it again.")
        case .noArtifact:
            return String(localized: "search.collocation.unavailable.noArtifact",
                          defaultValue: "The app couldn’t read its word counts for the series, so Collocates has nothing to compare your results with. Quit the app and open it again. If Collocates still doesn’t load, check for an update to the app.")
        case .configurationMismatch(let mismatches):
            let differences = WordCloudSettingNames.differences(mismatches)
            let sentence = differences.count > 1
                ? String(localized: "search.collocation.unavailable.mismatch.several %@",
                         defaultValue: "Collocates compares your results with the series’ word counts, and your Word Cloud settings count words differently: %@. To use Collocates, change those back in Settings → Word Cloud.")
                : String(localized: "search.collocation.unavailable.mismatch %@",
                         defaultValue: "Collocates compares your results with the series’ word counts, and your Word Cloud settings count words differently: %@. To use Collocates, change that back in Settings → Word Cloud.")
            return String(format: sentence, differences.joined(separator: "; "))
        case .languageAnalysisUnavailable:
            // Since #1608 a launch with no lemmatiser ranks printed forms and says so in the list's
            // first row; this is what is left for one whose printed-form reference did not load.
            return String(localized: "search.collocation.unavailable.languageAnalysis",
                          defaultValue: "This device’s language analysis isn’t reducing words to their dictionary forms right now, so the words near your matches can’t be compared with the series’ word counts. The app checks again each time you come back to it, and this panel updates if it recovers; if it doesn’t, quitting and reopening the app may restore it.")
        case .noMatches:
            guard searchHasWords else {
                return String(localized: "search.collocation.unavailable.noWords",
                              defaultValue: "This search has filters and no words, so there’s nothing to read around. Add a word or a phrase to see what’s used near it.")
            }
            return String(localized: "search.collocation.unavailable.noMatches.v2",
                          defaultValue: "Collocates couldn’t find your words in the text of these results. It doesn’t look in your notes or summaries.")
        case .noNeighboursAboveFloor(let minimum, _):
            return CountCopy.phrase(minimum,
                                    one: String(localized: "search.collocation.unavailable.floor.one",
                                                defaultValue: "No word appears at least %@ time near your matches, so Collocates ranks nothing: a word used once or twice can top a ranking while telling you nothing about the documents. Widen the window or run a broader search to give Collocates more text to read."),
                                    many: String(localized: "search.collocation.unavailable.floor.many",
                                                 defaultValue: "No word appears at least %@ times near your matches, so Collocates ranks nothing: a word used once or twice can top a ranking while telling you nothing about the documents. Widen the window or run a broader search to give Collocates more text to read."))
        case .nothingDistinctive:
            // The words near the matches are compared with the series' bundled reference (row Copy-2a, the owner's
            // answer 266: "across the corpus" read as the reader's own index).
            return String(localized: "search.collocation.unavailable.nothingDistinctive.v2",
                          defaultValue: "Compared with the whole series, no word is used more often near your matches. That is a real result, not an error: this query sits in ordinary FRUS prose.")
        }
    }

    private static let scoreFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 1
        f.minimumFractionDigits = 1
        return f
    }()
}

// MARK: - CollocationOrder

/// Which number the collocate list is ranked on.
///
/// Two orderings rather than one because the two numbers genuinely disagree, and which one a
/// researcher wants depends on the question. Evidence answers "how sure are we"; effect answers
/// "how concentrated is it". Neither is the right default for every query, so the control is
/// visible rather than buried.
enum CollocationOrder: String, CaseIterable, Sendable {
    /// Log-likelihood — the corpus-linguistics standard, and comparable with published figures.
    case evidence
    /// The fold difference — how much more often the word appears here than corpus-wide.
    case effect

    /// The control's label.
    var pickerLabel: String {
        switch self {
        case .evidence: String(localized: "search.collocation.order.evidence", defaultValue: "Evidence")
        case .effect: String(localized: "search.collocation.order.effect", defaultValue: "Concentration")
        }
    }

    /// Applies the ordering. Both are **total** — the term breaks ties — so the list cannot
    /// reshuffle under the reader between renders.
    ///
    /// Concentration sorts **priced terms first**. A term absent from the reference gets the +0.5
    /// continuity correction, which by construction hands it the largest ratio in the list — so a
    /// naive sort by effect returns the unpriced tail and nothing else, each row advertising a
    /// multiple that the same row's "(unpriced)" label says is an upper bound. Ranking a
    /// measurement above an upper bound is the only defensible order.
    func apply(to scores: [KeynessScore], cutoffCount: Int = 1) -> [KeynessScore] {
        switch self {
        case .evidence:
            return scores.sorted { $0.logLikelihood == $1.logLikelihood
                ? $0.term < $1.term : $0.logLikelihood > $1.logLikelihood }
        case .effect:
            func unpriced(_ s: KeynessScore) -> Bool { Self.isUnpriced(s, cutoffCount: cutoffCount) }
            return scores.sorted {
                if unpriced($0) != unpriced($1) { return !unpriced($0) }
                return $0.logRatio == $1.logRatio ? $0.term < $1.term : $0.logRatio > $1.logRatio
            }
        }
    }

    /// Whether `score` is *unpriced*: a word the series' counts leave out, so its multiple is an upper bound, which its
    /// row says. The one test the order, a row's numbers and the definition's row read (#2218).
    ///
    /// - Parameters:
    ///   - score: A ranked word.
    ///   - cutoffCount: The fewest uses a word needs to have a series-wide count. At one the counts leave nothing out,
    ///     so a word they don't count is one the series never used, and is priced.
    /// - Returns: Whether the word is unpriced.
    static func isUnpriced(_ score: KeynessScore, cutoffCount: Int) -> Bool {
        score.referenceCount == 0 && cutoffCount > 1
    }
}

// MARK: - CollocationListRow

/// A row of Collocates' list below its notes (#2218): a ranked word, or what *unpriced* means, just above the first
/// word the list marks *(unpriced)* in the order shown.
///
/// Until #2218 the definition opened the note under the pickers whatever the list held, and iPhone and iPad cut that
/// note at four lines. As a row of its own it stands where a reader first meets the label, and a list with no unpriced
/// word has none (the owner's answer 618). Under *Evidence* that's wherever the first such word ranks. Under
/// *Concentration* it's after the last priced word, since ``CollocationOrder/apply(to:cutoffCount:)`` sorts the priced
/// words first.
///
/// Version history:
///   1.0 — #2218: the words, numbered in the order shown, and the definition's row
enum CollocationListRow: Identifiable, Equatable {
    /// What *unpriced* means, above the first word marked so.
    case unpricedDefinition
    /// A ranked word, with its place in the order shown, counted from 1. The definition's row takes no place.
    case word(rank: Int, score: KeynessScore)

    /// A row's identity in the list.
    enum RowID: Hashable {
        /// The definition's row.
        case unpricedDefinition
        /// A word's row, by its term.
        case word(String)
    }

    /// The row's identity: a word's is its term, as it was before #2218, so a row keeps its identity when the order
    /// changes, and the definition's is one no word can take.
    var id: RowID {
        switch self {
        case .unpricedDefinition: .unpricedDefinition
        case .word(_, let score): .word(score.id)
        }
    }

    /// The list's rows: `scores` in `order`, each numbered by its place, with the definition's row just above the first
    /// unpriced word, if any word is.
    ///
    /// - Parameters:
    ///   - scores: The ranking's words (`CollocationResult.scores`).
    ///   - order: The order the list is shown in.
    ///   - cutoffCount: The fewest uses a word needs to have a series-wide count
    ///     (`CollocationResult.referenceCutoffCount`).
    /// - Returns: The rows, top to bottom.
    static func rows(for scores: [KeynessScore], order: CollocationOrder, cutoffCount: Int) -> [CollocationListRow] {
        var rows: [CollocationListRow] = []
        rows.reserveCapacity(scores.count + 1)
        var defined = false
        for (index, score) in order.apply(to: scores, cutoffCount: cutoffCount).enumerated() {
            if !defined, CollocationOrder.isUnpriced(score, cutoffCount: cutoffCount) {
                rows.append(.unpricedDefinition)
                defined = true
            }
            rows.append(.word(rank: index + 1, score: score))
        }
        return rows
    }
}

// MARK: - CollocationRebuildKey

/// The inputs that change what a collocation should contain.
///
/// **`page` is deliberately NOT a member**, unlike ``ConcordanceRebuildKey``. The concordance shows
/// the rows on screen, so it must follow the page; a collocation reads the whole retained result set,
/// so turning a page changes nothing about the answer — and rebuilding would rescan thousands of
/// documents to produce the identical ranking.
///
/// `window` **is** a member, because it changes the answer, and so is `language` (#1539): a
/// re-check that adopts a better language-analysis verdict changes whether the panel can rank at
/// all, so the panel showing the refusal rebuilds on its own when the reader comes back to the app.
///
/// Version history:
///   1.0 — S-2: initial implementation
///   1.1 — #1539: `language`, `LanguageAnalysisMonitor.revision`
struct CollocationRebuildKey: Equatable {
    /// Whether the collocates panel is open at all.
    let mode: Bool
    /// Words either side of a match.
    let window: Int
    /// Bumped once per COMPLETED search, so a rebuild cannot fire against a half-replaced set.
    let version: Int
    /// How many times a re-check has replaced the language-analysis verdict (#1539).
    let language: Int
}

// MARK: - SearchCollocationDefaults

/// Storage keys for the collocation controls.
///
/// Persisted rather than held as view state so the two search surfaces agree, and so the macOS
/// window — which rebuilds its view on retarget — does not silently reset the reader's window size.
enum SearchCollocationDefaults {
    /// Words either side of a match.
    static let windowKey = "frus.search.collocation.window"
    /// Which number the list is ranked on (`CollocationOrder`).
    static let orderKey = "frus.search.collocation.order"
}
