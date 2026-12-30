// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - CitationBlockSplitter

/// Splits a pasted block of footnotes into individual citations (#263).
///
/// The plan for this feature says "the citation engine needs zero changes", which is true of
/// `CitationMatchingEngine` and `CitationParser` — and hides where the work actually is.
/// `CitationParser.parse` takes **one** citation; nothing in the app turned a chapter's worth of
/// footnotes into the list of citations to hand it. That is this type.
///
/// ## Why not simply split on newlines
/// Real footnote blocks — the shape a historian pastes out of a manuscript or a PDF — break the
/// naive rule in both directions:
///
/// - **A footnote wraps.** Copied from a two-column PDF or a word processor at a narrow measure,
///   one citation arrives as three lines. Splitting per line yields three unparseable fragments
///   instead of one good citation.
/// - **Several footnotes share a line.** Pasted from a running notes paragraph, `1. … 2. … 3. …`
///   arrives unbroken.
///
/// So the numbered marker is the primary signal and the newline is the fallback, in that order.
///
/// Version history:
///   1.0 — Session 2026-08-10: #263 (F-10)
///   1.1 — Session 2026-10-24 (FRUS Explorer Light, S15a): public, with `Entry`'s memberwise
///          initialiser spelled out, for the web edition's Batch mode
public enum CitationBlockSplitter {

    /// A citation lifted out of a pasted block.
    public struct Entry: Identifiable, Sendable, Equatable {
        /// 1-based position in the paste, so the table's order matches what the user pasted even
        /// after rows resolve out of order.
        public let index: Int
        /// The footnote number as printed, when the block carried one. Display only — a footnote
        /// number is not a document number, and conflating them is the mistake this feature is
        /// most likely to invite.
        public let marker: String?
        /// The citation text, with any leading marker removed, ready for `CitationParser`.
        public let text: String

        public var id: Int { index }

        public init(index: Int, marker: String?, text: String) {
            self.index = index
            self.marker = marker
            self.text = text
        }
    }

    /// A leading footnote marker: `1.` / `12)` / `[3]` / `3 ` at the start of a citation.
    ///
    /// Deliberately bounded to 1–3 digits. FRUS chapters do not run to four-digit footnotes, and
    /// an unbounded match would eat the leading year of a citation that opens with one.
    private static let markerPattern = #"^\s*(?:\[(\d{1,3})\]|(\d{1,3})\s*[.)])\s+"#

    private static let markerRegex = try? NSRegularExpression(pattern: markerPattern)

    /// Whether `line` opens a new footnote.
    public static func leadingMarker(_ line: String) -> String? {
        guard let markerRegex else { return nil }
        let range = NSRange(line.startIndex..., in: line)
        guard let match = markerRegex.firstMatch(in: line, range: range) else { return nil }
        for group in 1...2 where match.range(at: group).location != NSNotFound {
            if let r = Range(match.range(at: group), in: line) { return String(line[r]) }
        }
        return nil
    }

    /// Removes a leading footnote marker from `line`, if it has one.
    public static func stripMarker(_ line: String) -> String {
        guard let markerRegex else { return line }
        let range = NSRange(line.startIndex..., in: line)
        guard let match = markerRegex.firstMatch(in: line, range: range),
              let full = Range(match.range, in: line) else { return line }
        return String(line[full.upperBound...])
    }

    /// Splits `block` into citations.
    ///
    /// - Parameter block: Pasted text — one citation, a numbered footnote list, or a run of lines.
    /// - Returns: One entry per citation, in paste order. Empty when nothing usable was found.
    ///
    /// The rule, in order:
    /// 1. **A line opening with a footnote marker starts a new citation**, and subsequent
    ///    marker-less lines are appended to it — that is what un-wraps a citation broken across
    ///    lines by a narrow column.
    /// 2. **If the block carries no markers at all**, each non-empty line is one citation. This is
    ///    the plain list case, and treating a wrapped citation as two rows here is accepted: with
    ///    no marker there is no signal to tell a wrap from a new entry, and two rows that each
    ///    fail is more legible than one silently glued pair.
    /// 3. **Blank lines always end a citation**, under either rule.
    public static func split(_ block: String) -> [Entry] {
        let lines = block.components(separatedBy: .newlines)
        let hasMarkers = lines.contains { leadingMarker($0) != nil }

        var entries: [Entry] = []
        var currentText = ""
        var currentMarker: String?

        func flush() {
            let trimmed = currentText.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                entries.append(Entry(index: entries.count + 1, marker: currentMarker, text: trimmed))
            }
            currentText = ""
            currentMarker = nil
        }

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty { flush(); continue }
            if let marker = leadingMarker(line) {
                flush()
                currentMarker = marker
                currentText = stripMarker(line)
            } else if hasMarkers {
                // A continuation of the footnote above — join with a space, not a newline, so the
                // parser sees the citation as it was printed rather than as it was wrapped.
                currentText += currentText.isEmpty ? trimmed : " " + trimmed
            } else {
                flush()
                currentText = trimmed
            }
        }
        flush()
        return entries
    }
}

// MARK: - BatchCitationOutcome

/// What a batch row resolved to (#263).
///
/// Version history:
///   1.0 — Session 2026-08-10: #263 (F-10)
///   1.1 — #1474 review round 1: a lone candidate is `resolved` only when it is a document the
///          engine vouches for; a lone best guess, nearest-document match or volume row is
///          `ambiguous(count: 1)`, which the table draws with the candidate's own label
///   1.2 — #1503: a page several documents share (`MatchStrategy.sharedPage`) is never vouched
///          for, and its count is every document on the page, listed or not
///   1.3 — #1503 review round 1: the count is read from `CitationMatch.sharedPageTotal`, which a
///          best guess keeps — its strategy no longer names the page's documents
///   1.4 — #1506 (owner decision D17): a lone best guess is `bestGuess`, counted in a bucket of its
///          own (`summary(of:locale:)`), where since #1474 it was counted as ambiguous; #1504: the
///          nearest-document strategy is gone
///   1.5 — #1506 review round 1: every lone row the engine labels a best guess is `bestGuess`
///          (`CitationMatch.isBestGuess`) — a volume row whose volume fails a cited field, and the
///          row a subseries no volume has gets, among them, which 1.4 counted as ambiguous beside
///          their own "Best guess — …" label
///   1.6 — Session 2026-10-24 (FRUS Explorer Light, S15a): public, for the web edition's Batch mode
public enum BatchCitationOutcome: Sendable, Equatable {
    /// Exactly one candidate, and it is a document the engine vouches for — found by its number
    /// or its page in a volume that carries every field the citation names. The row a reader can
    /// act on without thinking.
    case resolved
    /// Exactly one candidate, and the engine labels it a best guess (`CitationMatch.isBestGuess`):
    /// a document from a volume the citation does not name, or not printed on the cited page; a
    /// volume offered for download, or not yet indexed, that does not carry a cited field; or the
    /// row a citation whose subseries no volume has gets. It looks like an answer and may be the
    /// wrong one, so it is counted apart from the rows that visibly ask the reader to choose
    /// (#1506, owner decision D17), and the table shows its own label ("Best guess — this volume
    /// does not match the cited part 2"), so the summary's word and the row's label agree.
    case bestGuess
    /// More than one candidate, or a single one that is neither vouched for nor a best guess. The
    /// count is carried because "3 possibilities" and "12" are different problems for someone
    /// triaging a chapter; a count of one is a volume with no document that carries every cited
    /// field — offered for download, not yet indexed, or a link's volume holding nothing it names —
    /// or one document of a page a volume numbering its pages per document prints in it alone, and
    /// the table shows that candidate's own label rather than a count.
    case ambiguous(count: Int)
    /// The engine returned nothing.
    case missing
    /// The engine threw, or the text did not parse into anything to look up. Distinct from
    /// `missing` on purpose: "we looked and found nothing" and "we could not look" send a
    /// researcher to different next steps.
    case failed(reason: String)

    /// Classifies a completed lookup.
    ///
    /// Counting alone is not enough (#1474 review round 1): the engine's fallbacks usually keep
    /// ONE volume, so a lone candidate is often a best guess from a volume the citation does not
    /// name (`FRUS, 1961–1963, vol. V, pt. 2, doc. 84`), which Paste mode labels as such and this
    /// table drew as a green "Resolved". So is a volume offered for download, which no tap opens.
    ///
    /// A page several documents share (#1503) counts every one of them, though the engine lists at
    /// most `CitationMatchingEngine.sharedPageListLimit`: in a volume numbering its pages per
    /// document "10 possible documents" would understate a page hundreds share. The count is
    /// `CitationMatch.sharedPageTotal`, which a best guess keeps when it replaces the
    /// `.sharedPage` strategy (#1503 review round 1: a best guess's page counted the ten listed).
    /// It is at least the listed rows; a document also listed by its cited number that is not on
    /// the page is not added to the page's count.
    ///
    /// A lone candidate the engine does not vouch for is a best guess when the engine labels it one
    /// (`CitationMatch.isBestGuess`), and ambiguous otherwise (#1506). Until review round 1 only a
    /// document under `.bestGuess` counted, so a volume row labelled "Best guess — this volume does
    /// not match the cited part 2" — `FRUS, 1961–1963, vol. V, pt. 2, doc. 84` with Volume V not
    /// downloaded — was summarised as "1 ambiguous · 0 best guesses".
    ///
    /// - Parameter matches: The engine's ranked candidates.
    public static func classify(matches: [CitationMatch]) -> BatchCitationOutcome {
        switch matches.count {
        case 0: return .missing
        case 1:
            if vouchesForDocument(matches[0]) { return .resolved }
            return matches[0].isBestGuess ? .bestGuess : .ambiguous(count: 1)
        default:
            let shared = matches.compactMap { match -> Int? in
                if let total = match.sharedPageTotal { return total }
                if case .sharedPage(let documents) = match.matchStrategy { return documents }
                return nil
            }.max() ?? 0
            return .ambiguous(count: max(matches.count, shared))
        }
    }

    /// Whether `match` is a document the engine found with confidence: by its printed or digitally
    /// assigned number, or by page, in a volume that carries every cited field. Every result from
    /// a volume that fails one is `.bestGuess`, so the strategy alone decides. A page several
    /// documents share is not one (#1503), nor the one document a page number names in a volume
    /// that numbers its pages per document — the lone candidate this guard exists for (#1503
    /// review round 1).
    private static func vouchesForDocument(_ match: CitationMatch) -> Bool {
        guard !match.documentId.isEmpty, !match.requiresDownload else { return false }
        switch match.matchStrategy {
        case .exactDocumentNumber, .superimposedDocumentNumber, .pageRange:
            return true
        case .titleFragmentMatch, .manifestOnly, .bestGuess, .sharedPage:
            return false
        }
    }

    /// Sort weight for "worst first" triage — the point of the table is to find what needs work.
    ///
    /// A best guess sorts after the rows that could not be looked up or found nothing, and before
    /// the ambiguous ones (#1506): its one answer reads like a resolution and comes from a volume
    /// the citation does not name, or from the wrong page, so it is the row likeliest to be
    /// accepted unchecked, where an ambiguous row visibly asks for a choice.
    public var triageOrder: Int {
        switch self {
        case .failed: return 0
        case .missing: return 1
        case .bestGuess: return 2
        case .ambiguous: return 3
        case .resolved: return 4
        }
    }

    /// The Batch table's summary of `outcomes`: "12 citations · 7 resolved · 2 ambiguous · 2 best
    /// guesses · 1 unresolved" (#1506).
    ///
    /// Every bucket is named, a zero included, so the summary reads the same way for every paste;
    /// "unresolved" counts the rows that found nothing and those that could not be looked up. The
    /// counts are grouped for `locale`, and the two nouns are singular at one ("1 citation", "1 best
    /// guess") — the summary this replaced printed "%lld citations" ungrouped, through
    /// `String(format:)`, and so read "1 citations" (#1374's defect, listed in the count scan's
    /// baseline until #1506).
    ///
    /// - Parameters:
    ///   - outcomes: One outcome per row, in any order.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The summary, its parts joined by middle dots.
    public static func summary(of outcomes: [BatchCitationOutcome],
                               locale: Locale = .autoupdatingCurrent) -> String {
        var resolved = 0, ambiguous = 0, bestGuesses = 0, unresolved = 0
        for outcome in outcomes {
            switch outcome {
            case .resolved: resolved += 1
            case .ambiguous: ambiguous += 1
            case .bestGuess: bestGuesses += 1
            case .missing, .failed: unresolved += 1
            }
        }
        func count(_ value: Int) -> String { value.formatted(.number.locale(locale)) }
        return [
            CountCopy.phrase(outcomes.count,
                             one: String(localized: "citation.batch.summary.citations.one", defaultValue: "%@ citation"),
                             many: String(localized: "citation.batch.summary.citations.many", defaultValue: "%@ citations"),
                             locale: locale),
            String(format: String(localized: "citation.batch.summary.resolved %@", defaultValue: "%@ resolved"),
                   count(resolved)),
            String(format: String(localized: "citation.batch.summary.ambiguous %@", defaultValue: "%@ ambiguous"),
                   count(ambiguous)),
            CountCopy.phrase(bestGuesses,
                             one: String(localized: "citation.batch.summary.bestGuesses.one", defaultValue: "%@ best guess"),
                             many: String(localized: "citation.batch.summary.bestGuesses.many", defaultValue: "%@ best guesses"),
                             locale: locale),
            String(format: String(localized: "citation.batch.summary.unresolved %@", defaultValue: "%@ unresolved"),
                   count(unresolved)),
        ].joined(separator: " · ")
    }
}

// MARK: - BatchCitationRow

/// One row of the footnote triage table (#263).
///
/// Version history:
///   1.0 — Session 2026-08-10: #263 (F-10)
///   1.1 — Session 2026-10-24 (FRUS Explorer Light, S15a): public, with its memberwise initialiser
///          spelled out, for the web edition's Batch mode
public struct BatchCitationRow: Identifiable, Sendable {
    public let entry: CitationBlockSplitter.Entry
    public var outcome: BatchCitationOutcome
    /// The engine's candidates, kept so a resolved row opens directly and an ambiguous one can
    /// list its options without a second lookup.
    public var matches: [CitationMatch]

    public var id: Int { entry.index }

    public init(entry: CitationBlockSplitter.Entry, outcome: BatchCitationOutcome, matches: [CitationMatch]) {
        self.entry = entry
        self.outcome = outcome
        self.matches = matches
    }

    /// The best candidate, for the one-tap open on a resolved row.
    public var primaryMatch: CitationMatch? { matches.first }

    /// The caption a row with ONE candidate the engine does not vouch for shows in place of a
    /// count: that candidate's own label — "Best guess — this volume does not match the cited
    /// part 2", "Volume identified — download to find the specific document" — rather than "1
    /// possible documents" (#1474 review round 1); a best guess counted as such since #1506 shows
    /// it too. `nil` for every other outcome.
    public var loneCandidateLabel: String? {
        guard outcome == .ambiguous(count: 1) || outcome == .bestGuess else { return nil }
        return primaryMatch?.confidenceLabel
    }
}

// MARK: - BatchCitationRunner

/// Runs a pasted block through the citation engine, row by row (#263).
///
/// Sequential rather than concurrent, deliberately. `CitationMatchingEngine` is an actor over the
/// same index the rest of the app reads, and a chapter's footnotes are tens of rows, not
/// thousands — fanning them out would contend for the index to shave a second off a paste the
/// user is about to read line by line anyway. It also keeps rows arriving in paste order, which
/// is what makes partial progress legible.
///
/// Version history:
///   1.0 — Session 2026-08-10: #263 (F-10)
///   1.1 — #1474: hands the engine the parse whole, so a footnote's part and link reach it
///   1.2 — Session 2026-10-24 (FRUS Explorer Light, S15a): public, for the web edition's Batch mode
///   1.3 — 2026-12-29 (row L198, issue 2403; the owner's answer 978): a row that threw says that it wasn't looked up
///          (``notLookedUp``), where it gave the error's own text
public enum BatchCitationRunner {

    /// What stands beside a citation that couldn't be looked for, in a pasted block and in a collection's Add Documents.
    public static var notLookedUp: String {
        String(localized: "citation.notLookedUp",
               defaultValue: "Not looked up: the app couldn’t read its index.")
    }

    /// Looks up every citation in `entries`.
    ///
    /// - Parameters:
    ///   - entries: The split citations.
    ///   - engine: The shared matching engine.
    ///   - parser: The shared parser.
    ///   - onRow: Called as each row completes, so the table can fill in progressively.
    ///
    /// A row that throws becomes `.failed` rather than aborting the batch: one malformed footnote
    /// in a chapter must not cost the reader the other forty.
    public static func run(
        entries: [CitationBlockSplitter.Entry],
        engine: CitationMatchingEngine,
        parser: CitationParser,
        onRow: @MainActor (BatchCitationRow) -> Void
    ) async {
        for entry in entries {
            // The parse whole, not a field-by-field copy of it: the copy this replaced dropped
            // every field added since, so a footnote's part and link never reached the engine
            // (#1474).
            let input = parser.parse(entry.text)
            var row: BatchCitationRow
            do {
                let matches = try await engine.match(input: input)
                row = BatchCitationRow(entry: entry,
                                       outcome: .classify(matches: matches),
                                       matches: matches)
            } catch {
                row = BatchCitationRow(entry: entry,
                                       outcome: .failed(reason: (error as? any ReadableError)?.errorDescription ?? notLookedUp),
                                       matches: [])
            }
            let completed = row
            await MainActor.run { onRow(completed) }
        }
    }
}
