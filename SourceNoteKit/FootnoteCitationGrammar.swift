// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - FootnoteArchivalCitation

/// One archival unit a FRUS editorial footnote points at — material the volume did **not** print.
///
/// This is a third body of archival evidence, distinct from the two the app already stores: a
/// document's own source note (`document_sources`, where the printed document came from) and a
/// cross-reference between two printed documents (`cross_references`). A footnote citation says
/// *there is another document, we did not print it, and here is where it lives*.
///
/// Version history:
///   1.0 — Session 2026-08-10: #784
///   1.1 — 2026-11-26 (decision 191, index version 76): ``Anchor/centralForeignPolicyFile``
public struct FootnoteArchivalCitation: Sendable, Equatable {

    /// Which self-identifying phrase opened the citation.
    public enum Anchor: String, Sendable, Equatable {
        /// `… Executive Secretariat Files, Lot 66–D95 …`
        case lotFile
        /// `… Johnson Library, National Security File, Country File, Vietnam …`
        case presidentialLibrary
        /// `… National Archives, RG 59, Central Foreign Policy File, D780382–0612 …` — the
        /// Department's file from 1973, cited with a P-, D- or N-Reel film number, `[no film
        /// number]` or none (decision 191). Its `parsed` is `.cfpfFile`, which no authority record
        /// answers: a caller that joins citations to the collection authority leaves it out,
        /// because a lot whose aliases name the file would otherwise claim it.
        case centralForeignPolicyFile
    }

    /// The anchor that matched.
    public let anchor: Anchor

    /// The citation in the shape `SourceNoteParser` produces for the *same* archival unit, so
    /// `CollectionKeying.identity(of:note:)` and the collection-authority lookup apply unchanged.
    /// This is the whole reason the harvest can join the rest of the archival substrate.
    public let parsed: ParsedSourceNote

    /// The clause the anchor was found in — the text the authority lookup is given, and what a
    /// reader is shown. Never the whole footnote: the clause **is** the citation.
    public let citation: String

    /// `true` when the unit came from an `Ibid.` rather than from a phrase in this clause.
    public let inherited: Bool

    /// Creates a citation record.
    public init(anchor: Anchor, parsed: ParsedSourceNote, citation: String, inherited: Bool) {
        self.anchor = anchor
        self.parsed = parsed
        self.citation = citation
        self.inherited = inherited
    }
}

// MARK: - FootnoteCitationScanner

/// The anchor-first grammar for archival citations in editorial-footnote prose, plus the
/// document-ordered `Ibid.` state it needs (#784).
///
/// ## Why this is a separate entry point and not `SourceNoteParser.parse`
/// `SourceNoteParser` reads a *source note* — one citation, sentence-bounded, describing one
/// document's provenance. Footnote prose is unbounded narrative that may contain no citation, one,
/// or several, interleaved with page references and cross-references. The parser's own comment at
/// `SourceNoteParser.swift:425-427` records the consequence: a bare `PRC nn` candidate "is already
/// unreachable from citation scans, which are sentence-bounded". **That exclusion list is
/// calibrated to the sentence bound.** Routing footnote prose through `decimalClassLocation` would
/// remove the bound and void the calibration — which is why decimal classes and subject-numeric
/// designators are out of scope here, and why this file never calls into that path.
///
/// ## Anchor-first, and only two anchors
/// A citation is recognised by a **self-identifying repository phrase** and only then by an
/// identifier — the shape `extractCitations` already uses. #784 measured the three candidate units
/// separately: lot files and presidential libraries had **0 false positives in 80 read samples**;
/// decimal classes were 56% the citing document's *own* class; subject-numeric designators were
/// **87.2% out of vocabulary** at the strictest gate (`A10` is a newspaper page, `CF 341` a
/// Conference-File folder, `NSDD 104` a directive). Only the clean two are harvested.
///
/// ## Four things this refuses to do, each measured
/// 1. **Absence claims are not citations.** `frus1952-54v01p2/d140` footnote 2 reads, in full,
///    *"Not found in Department of State files or at the Truman Library."* Harvesting that asserts
///    the opposite of what the editor wrote. The guard is applied **per clause**, so the
///    parenthetical citation in `"Not printed. (Truman Library, Papers of Clark M. Clifford)"`
///    still lands — the absence clause and the citation clause are different clauses.
/// 2. **A head-nested footnote is the printed document's own provenance, not an external one.**
///    Not enforced here (the caller chooses which notes to feed) but enforced by every caller —
///    see ``FootnoteCitationScanner/scan(note:)``'s note on the extractor contract.
/// 3. **`Ibid.` never inherits across a publication citation.** In the 19th-century volumes the
///    overwhelmingly common `Ibid.` refers to a *book or a page*, not an archive: of 13,432
///    measured `(Ibid., …)` occurrences the largest class is page/volume references. A state
///    machine that inherited "the last archive named" would attribute `(Ibid., p. 68.)` in
///    `frus1872p2v2` to whatever archive appeared three footnotes earlier.
/// 4. **`Ibid.` is not seeded from the document's own source note.** A bare `Ibid.` in footnote 1
///    would then resolve to the unit the printed document came from — true, but a self-reference,
///    and the whole point of the harvest is what lies *outside* the printed record.
///
/// ## What the `Ibid.` machinery is actually worth
/// #784 lists it as a non-negotiable and sizes it at "12,482 notes inherit their repository". At
/// this feature's declared scope that figure does not survive: of 13,432 `(Ibid., …)` occurrences
/// measured over the shippable corpus, 4,209 are decimal classes and 1,471 subject-numeric (both
/// out of scope), 5,863 are page/volume references to publications, 769 name a lot (which the
/// anchor grammar reads without any state at all) and 6 name a library. The inheritance is still
/// implemented — the pass is document-ordered anyway, so it is nearly free — but it is worth
/// roughly a tenth of the direct harvest, not the bulk of it.
///
/// ## The Central Foreign Policy File, and one exception to refusal 4 (decision 191)
/// From index version 76 a third anchor reads the Department's file from 1973: the phrase
/// `Central Foreign Policy File(s)`, with the film number the clause gives (``SourceNoteParser/
/// cfpfFilmNumber(in:)``), `[no film number]`, or none. Measured over the catalogue's body
/// footnotes before the rule: 7,887 clauses, 20 of 20 read a real citation. An `Ibid.` that names
/// a film number of its own (`Ibid., D780382–0612`) is the same file, a different telegram: it is
/// read when the citation within reach is the file (142), and, when nothing in the document has
/// been cited yet, when the document's own source note is the file (150; the owner's choice of
/// 2026-11-26). That is the one place a source note seeds anything here, and only for an `Ibid.`
/// that names its own film number: a bare `Ibid.` first in a document still inherits nothing,
/// for refusal 4's reason. The subject-numeric files of 1963–73 are read too, as classes, by
/// ``FootnoteIbidGapWalker/shippedAdmissionVerdict(composes:)``.
///
/// Version history:
///   1.0 — Session 2026-08-10: #784
///   1.1 — 2026-11-26 (decision 191, index version 76): the Central Foreign Policy File anchor,
///          an `Ibid.` that names a film number, and ``beginDocument(sourceNote:)``
///   1.2 — 2026-11-29 (L72, index version 77): a class candidate's serial is read in any spelling the one
///          spelling folds (`SourceNoteParser.printsClassBeforeSerial(_:key:)`)
///   1.3 — 2026-12-19 (L144, index version 79): a class whose qualifier stands before its serial carries the
///          serial (`396.1–GE/7–2255`, `501.BB Palestine/9–2247`), and a class read after the Commission's
///          designation is refused as `commissionFile` (``FootnoteCitationScanner/namesTheCommissionsFile(_:key:)``),
///          the designation's *Conf.* kept in one clause with its number
///          (``FootnoteCitationScanner/marksTheCommissionsNumber(_:rest:)``); and a class filed *in file* or *in
///          Department of State file* at the end of a sentence of prose is read where the class reader reads none
///          (``FootnoteCitationScanner/classAfterInFile(_:)``, the owner's answer 700), its qualifier spaced too;
///          and initials after a class are read as the capitals they stand for
///          (``FootnoteCitationScanner/joiningInitials(_:)``, the owner's answer 698), and a qualifier the corpus
///          prints both in words and in initials as its initials
///          (``FootnoteCitationScanner/givingQualifiersAsInitials(_:)``, the same answer)
///   1.4 — 2026-12-21 (L159, index version 80, the owner's answer 704): the class reader reads a source note with
///          the same two steps (`SourceNoteParser.decimalClassLocation(inCitation:volumeYear:)`), and spaced capitals
///          before a year, or after the class's dash, are read as their capitals, as before the item's slash
///   1.5 — 2026-12-21 (L159, index version 80, the owner's answer 730): a qualifier the volume glosses after a class's
///          dot stays in the class's clause (``FootnoteCitationScanner/marksAGlossedQualifier(_:rest:)``) and is joined
///          to the class as the class reader joins it (``FootnoteCitationScanner/joiningGlossedQualifier(_:)``); and
///          a class filed *in files* is read as one filed *in file* is (``FootnoteCitationScanner/inFileAnchorRegex``),
///          and a class filed *in file* where the class read first in its clause has no serial
///   1.6 — 2026-12-22 (L159, index version 80, the owner's answer 737): a clause that gives no class with its serial
///          is read again whole, without the full stops it keeps because they end no sentence: an abbreviation's, an
///          initial's, a one-digit date's, and the one at its head after a closing parenthesis
///          (``FootnoteCitationScanner/keepingStops(_:)``)
///   1.7 — 2026-12-22 (L171, index version 81, the owner's answer 766): a file's mark, printed with spaces, is joined to
///          its class before the class is read (``FootnoteCitationScanner/joiningFileMarks(_:)``), and both channels
///          read a class by one chain of steps (``FootnoteCitationScanner/classReading(of:)``)
///   1.8 — 2026-12-22 (L171, index version 81, the owner's answer 765): initials after a class are read in the prints
///          version 80 left: hard against the class or what follows them, without their last stop, with a second set
///          after a dash, behind a letter in parentheses, and with a year run in; and the European War's and the
///          Pacific War's file in parentheses, or misprinted
///   1.9 — 2026-12-22 (L171, index version 81, the owner's answer 814): a pair of parentheses inside a lot's name ends
///          no clause (``FootnoteCitationScanner/endOfParentheses(inLotNameOf:openedAt:after:)``), and *No.* before a
///          number is not the word "no" of an absence claim
///   1.10 — 2026-12-22 (L171, index version 81, the owner's answer 797): a film number is read in every form the volumes
///          print (``SourceNoteParser/printedFilmNumber(in:)``)
///   1.11 — 2026-12-22 (L171, the owner's answer 797): a lot has the record group its clause prints
///   1.12 — 2026-12-22 (L171, index version 81, the owner's answer 797): a lot is read where "No." stands before its number
public struct FootnoteCitationScanner: Sendable {

    /// How many body footnotes back an `Ibid.` may reach for the unit it inherits.
    ///
    /// `Ibid.` on the printed page means *the source last cited*, with no distance limit. The cap
    /// exists because this scanner cannot see everything a reader can: a footnote may cite a
    /// document by cross-reference (`see Document 45`) or by an idiom this grammar does not read,
    /// and an unbounded reach would silently attribute the `Ibid.` to an archive named much
    /// earlier. Three is the printed page's neighbourhood.
    public static let ibidReach = 3

    /// The most recent archival citation in this document, and which body footnote carried it.
    private var lastArchival: (citation: FootnoteArchivalCitation, ordinal: Int)?

    /// Position of the note being scanned among this document's body footnotes.
    private var ordinal = -1

    /// Clauses that named a lot or a library inside an absence claim, so a caller can report how
    /// much the guard removed rather than leaving it invisible.
    public private(set) var absenceBlockedCount = 0

    /// Whether the document's own source note cites the Central Foreign Policy File, which an
    /// `Ibid.` naming a film number first in the document refers to (decision 191).
    private var sourceNoteIsCFPF = false

    /// Whether anything in this document has been cited yet: the source note seeds only the first.
    private var citedInDocument = false

    /// Creates a scanner positioned before any document.
    public init() {}

    /// Resets the `Ibid.` state at a document boundary.
    ///
    /// Deliberately takes no source note: see refusal 4 in the type documentation.
    public mutating func beginDocument() {
        lastArchival = nil
        ordinal = -1
        sourceNoteIsCFPF = false
        citedInDocument = false
    }

    /// Resets the state at a document boundary, knowing the document's own source note.
    ///
    /// The note seeds one thing (decision 191): an `Ibid.` that names a Central Foreign Policy
    /// File film number, when it is the first citation in the document and the note itself cites
    /// that file. Nothing else here reads it, and a bare `Ibid.` still inherits nothing from it.
    ///
    /// - Parameter sourceNote: The document's parsed source note, or `nil` for none.
    public mutating func beginDocument(sourceNote: ParsedSourceNote?) {
        beginDocument()
        if case .cfpfFile? = sourceNote { sourceNoteIsCFPF = true }
    }

    /// Scans one **body** footnote and returns the archival units it points at, in reading order.
    ///
    /// The caller's contract — enforced by `DocumentFootnoteExtractor` on the generator side and
    /// by `IndexingPipeline.collectFootnoteCitations` in the app — is that `note` is a footnote
    /// from the document's *body*: not a `<note type="source">`, and not a note nested in the
    /// document's `<head>`. A head-nested note carries the printed document's own provenance
    /// (`Photostatic copy obtained from the Franklin D. Roosevelt Library, Hyde Park, N. Y.`),
    /// which `document_sources` already records; harvesting it here would report the editors
    /// pointing *outside* the printed record when they were describing the printed record itself.
    /// Measured over the shippable corpus: 258 head-nested notes carry an anchor.
    public mutating func scan(note: String) -> [FootnoteArchivalCitation] {
        ordinal += 1
        var found: [FootnoteArchivalCitation] = []
        var sawPublicationCitation = false

        for clause in Self.clauses(of: note) {
            if Self.isAbsenceClaim(clause) {
                if Self.hasAnyAnchor(clause) { absenceBlockedCount += 1 }
                continue
            }
            let direct = Self.citations(inClause: clause)
            if !direct.isEmpty {
                found.append(contentsOf: direct)
                if let last = direct.last { lastArchival = (last, ordinal) }
                citedInDocument = true
                continue
            }
            if Self.namesAPublication(clause) {
                sawPublicationCitation = true
                continue
            }
            if let inherited = inheritedCitation(inClause: clause) {
                found.append(inherited)
                lastArchival = (inherited, ordinal)
                citedInDocument = true
            }
        }

        // Refusal 3: a note whose only citation was to a publication invalidates the archival
        // state, so the next `Ibid.` cannot reach past it. Applied per *note* rather than per
        // clause because a note that both cites an archive and names a publication has already
        // set the state from the archive above, in clause order.
        if found.isEmpty, sawPublicationCitation { lastArchival = nil }
        return found
    }

    /// Resolves an `Ibid.` clause against the state, or returns `nil` when nothing may be
    /// inherited.
    private func inheritedCitation(inClause clause: String) -> FootnoteArchivalCitation? {
        // Decision 191: `Ibid., D780382–0612` names a telegram of its own in the Central Foreign
        // Policy File — the file of the citation within reach, or, first in the document, of the
        // document's own source note. Anything but the film number (and a box or a date) after the
        // `Ibid.` names a unit of its own, as for a lot or a library.
        if Self.isIbidClause(clause), let (printed, film) = SourceNoteParser.printedFilmNumber(in: clause),
           Self.ibidStandsAlone(clause, removing: printed) {
            let withinReach = lastArchival.map { ordinal - $0.ordinal <= Self.ibidReach } ?? false
            if withinReach, case .cfpfFile? = lastArchival?.citation.parsed {
                return FootnoteArchivalCitation(anchor: .centralForeignPolicyFile,
                                                parsed: .cfpfFile(fileIdentifier: film),
                                                citation: clause, inherited: true)
            }
            if lastArchival == nil, !citedInDocument, sourceNoteIsCFPF {
                return FootnoteArchivalCitation(anchor: .centralForeignPolicyFile,
                                                parsed: .cfpfFile(fileIdentifier: film),
                                                citation: clause, inherited: true)
            }
            return nil
        }
        guard Self.isIbidClause(clause),
              Self.ibidStandsAlone(clause),
              let (previous, previousOrdinal) = lastArchival,
              ordinal - previousOrdinal <= Self.ibidReach
        else { return nil }
        // The tail of `(Ibid., Box 47)` is a finer location inside the inherited unit, never a
        // different unit — a clause naming a different unit would have matched an anchor above.
        let identifier = Self.boxOrFolder(in: clause)
        let parsed: ParsedSourceNote
        switch previous.parsed {
        case .lotFile(let rg, let lot, let existing):
            parsed = .lotFile(recordGroup: rg, lotNumber: lot, fileIdentifier: identifier ?? existing)
        case .presidentialLibrary(let library, let collection, let existing):
            parsed = .presidentialLibrary(library: library, collection: collection,
                                          fileIdentifier: identifier ?? existing)
        case .cfpfFile(let existing):
            // A bare `Ibid.` after the Central Foreign Policy File: the same telegram (decision 191).
            parsed = .cfpfFile(fileIdentifier: existing)
        default:
            return nil
        }
        return FootnoteArchivalCitation(anchor: previous.anchor, parsed: parsed,
                                        citation: clause, inherited: true)
    }

    // MARK: - The anchors

    /// Every archival citation anchored in one clause: lots, then libraries, then the Central
    /// Foreign Policy File (decision 191).
    static func citations(inClause clause: String) -> [FootnoteArchivalCitation] {
        lotCitations(inClause: clause) + libraryCitations(inClause: clause)
            + centralForeignPolicyFileCitations(inClause: clause)
    }

    /// Whether a clause carries any anchor — used only to count what a guard removed.
    static func hasAnyAnchor(_ clause: String) -> Bool {
        !lotCitations(inClause: clause).isEmpty || !libraryCitations(inClause: clause).isEmpty
            || !centralForeignPolicyFileCitations(inClause: clause).isEmpty
    }

    /// The Central Foreign Policy File citation in one clause (decision 191): the phrase is the
    /// anchor, and the clause's film number, when it gives one, the file identifier. One a clause:
    /// the corpus cites one telegram at a time.
    static func centralForeignPolicyFileCitations(inClause clause: String) -> [FootnoteArchivalCitation] {
        guard let regex = Self.centralForeignPolicyFileRegex,
              regex.firstMatch(in: clause, range: NSRange(clause.startIndex..., in: clause)) != nil
        else { return [] }
        return [FootnoteArchivalCitation(
            anchor: .centralForeignPolicyFile,
            parsed: .cfpfFile(fileIdentifier: SourceNoteParser.cfpfFilmNumber(in: clause)),
            citation: clause, inherited: false)]
    }

    /// Whether a whole note would yield at least one archival citation on its own — no `Ibid.`
    /// state, no side effects.
    ///
    /// This exists so a caller can **measure what an exclusion cost**: the generator runs it over
    /// the notes `DocumentFootnoteExtractor` refuses (head-nested, `type="source"`) and reports
    /// the count in the artifact's coverage block. A guard whose cost is never measured is a guard
    /// nobody can argue with.
    public static func carriesArchivalAnchor(_ note: String) -> Bool {
        clauses(of: note).contains { !isAbsenceClaim($0) && hasAnyAnchor($0) }
    }

    /// Lot-file citations in one clause.
    ///
    /// Two designator shapes, both taken from `SourceNoteParser` rather than re-invented:
    /// - the **D/F designator** (`Lot 66–D95`, `Lot 57 D 155`, `Lot 55F44`), read with the
    ///   parser's own `lotFileRegex`, which is why a lot harvested here normalises to exactly the
    ///   `lot_file_norm` a source note would produce;
    /// - the **bare number behind a `Files: Lot` anchor** (`S/S Files: Lot 122`, `FE Files, Lot
    ///   244`), which is the pre-1950 form and is only accepted behind that anchor — the same
    ///   restriction `SourceNoteParser.tryInlineLotFile` applies, and the reason a bare `Lot 5` in
    ///   running prose cannot mint a citation.
    ///
    /// And a number that is called one, *Lot File No. 122* (`frus1944v02` d243), read with the parser's `numberedLotRegex`
    /// since index version 81.
    static func lotCitations(inClause clause: String) -> [FootnoteArchivalCitation] {
        var results: [FootnoteArchivalCitation] = []
        var claimedRanges: [Range<String.Index>] = []

        if let regex = SourceNoteParser.lotFileRegex {
            let ns = NSRange(clause.startIndex..., in: clause)
            for match in regex.matches(in: clause, range: ns) {
                guard let whole = Range(match.range, in: clause),
                      let captured = Range(match.range(at: 1), in: clause) else { continue }
                claimedRanges.append(whole)
                let lot = String(clause[captured]).trimmingCharacters(in: .whitespaces)
                results.append(FootnoteArchivalCitation(
                    anchor: .lotFile,
                    parsed: .lotFile(recordGroup: SourceNoteParser.lotFileRecordGroup(lot, citedIn: clause[..<whole.upperBound]),
                                     lotNumber: lot,
                                     fileIdentifier: boxOrFolder(in: clause)),
                    citation: clause, inherited: false))
            }
        }

        for regex in [Self.anchoredBareLotRegex, SourceNoteParser.numberedLotRegex].compactMap({ $0 }) {
            let ns = NSRange(clause.startIndex..., in: clause)
            for match in regex.matches(in: clause, range: ns) {
                guard let whole = Range(match.range, in: clause),
                      let captured = Range(match.range(at: 1), in: clause) else { continue }
                // A designator match already covers this text (`Files: Lot 57 D 155` matches
                // both); the designator reading is the specific one and wins.
                if claimedRanges.contains(where: { $0.overlaps(whole) }) { continue }
                let lot = String(clause[captured]).trimmingCharacters(in: .whitespaces)
                results.append(FootnoteArchivalCitation(
                    anchor: .lotFile,
                    parsed: .lotFile(recordGroup: SourceNoteParser.lotFileRecordGroup(lot, citedIn: clause[..<whole.upperBound]),
                                     lotNumber: lot,
                                     fileIdentifier: boxOrFolder(in: clause)),
                    citation: clause, inherited: false))
            }
        }
        return results
    }

    /// Presidential-library and manuscript-repository citations in one clause.
    ///
    /// The repository phrase is the anchor; the collection is the comma segment that follows it.
    /// `CollectionKeying.identity` then applies its own `isLibraryRepositoryName` gate and
    /// `leadingMergeSegment` reduction, so a segment that is really a place (`Franklin D.
    /// Roosevelt Library, Hyde Park, N. Y.`) reaches the authority as `hyde park` and resolves to
    /// nothing rather than to the wrong collection.
    static func libraryCitations(inClause clause: String) -> [FootnoteArchivalCitation] {
        guard let regex = Self.libraryRegex else { return [] }
        let ns = NSRange(clause.startIndex..., in: clause)
        var results: [FootnoteArchivalCitation] = []
        for match in regex.matches(in: clause, range: ns) {
            guard let libraryRange = Range(match.range(at: 1), in: clause),
                  let whole = Range(match.range, in: clause) else { continue }
            let library = String(clause[libraryRange]).trimmingCharacters(in: .whitespaces)
            let collection = Self.firstSegment(after: whole.upperBound, in: clause)
            guard !collection.isEmpty else { continue }
            results.append(FootnoteArchivalCitation(
                anchor: .presidentialLibrary,
                parsed: .presidentialLibrary(library: library, collection: collection,
                                             fileIdentifier: boxOrFolder(in: clause)),
                citation: clause, inherited: false))
        }
        return results
    }

    /// The comma segment beginning at `index`, trimmed, bounded by the next `,` `;` `:` or end.
    static func firstSegment(after index: String.Index, in clause: String) -> String {
        var rest = String(clause[index...])
        rest = rest.trimmingCharacters(in: CharacterSet(charactersIn: " ,;:"))
        let stop = rest.firstIndex { $0 == "," || $0 == ";" || $0 == ":" }
        let segment = stop.map { String(rest[..<$0]) } ?? rest
        return segment.trimmingCharacters(in: .whitespaces)
    }

    // MARK: - Clause splitting

    /// Splits a footnote into the clauses the anchors are read inside.
    ///
    /// Parentheses are boundaries — the parenthetical citation is the corpus's commonest form
    /// (`… approved the conclusions in this report (NSC Action 173, Executive Secretariat Files,
    /// Lot 66–D95).`) — as are `;` and a **sentence-ending** period. A pair inside a lot's own name is none
    /// (``endOfParentheses(inLotNameOf:openedAt:after:)``).
    ///
    /// "Sentence-ending" is doing real work. A naive split on `. ` cuts `Franklin D. Roosevelt
    /// Library` into `Franklin D` and `Roosevelt Library, Hyde Park, N` and `Y.`, destroying the
    /// anchor it was supposed to bound. A period therefore ends a clause only when the word
    /// before it is neither a single letter (`D.`, `N.`, `Y.`) nor a known abbreviation.
    static func clauses(of text: String) -> [String] {
        var clauses: [String] = []
        var current = ""
        var index = text.startIndex
        func flush() {
            let trimmed = current.trimmingCharacters(in: .whitespaces)
            if !trimmed.isEmpty { clauses.append(trimmed) }
            current = ""
        }
        while index < text.endIndex {
            let character = text[index]
            if character == "(", let end = Self.endOfParentheses(inLotNameOf: text, openedAt: index, after: current) {
                current.append(contentsOf: text[index...end])
                index = text.index(after: end)
                continue
            }
            switch character {
            case "(", ")", ";":
                flush()
            case ".":
                let next = text.index(after: index)
                let followedByBreak = next >= text.endIndex || text[next].isWhitespace
                if followedByBreak, Self.endsSentence(current),
                   !Self.marksTheCommissionsNumber(current, rest: text[next...]),
                   !Self.marksAGlossedQualifier(current, rest: text[next...]) {
                    flush()
                } else {
                    current.append(character)
                }
            default:
                current.append(character)
            }
            index = text.index(after: index)
        }
        flush()
        return clauses
    }

    /// The closing parenthesis of a pair that belongs to a lot's name, or `nil` for any other opening one, which ends its
    /// clause (the owner's answer 814, index version 81).
    ///
    /// `frus1950-55Intel` d38's footnote cites *(National Archives, RG 59, S/S–NSC (Miscellaneous) Files: Lot 66 D 95,
    /// Records of Action by the National Security Council)*. Cut at the pair inside, the citation began at "Files", so an
    /// Archives Visit gave the lot no name and quoted the citation without its start. The corpus prints 767 such pairs in
    /// its body footnotes: *S/S–NSC (Miscellaneous) Files*, nearly all of them, *FE/SEA (Laos) Files*, *Special Group (CI)
    /// Files*.
    ///
    /// The pair is the name's where "files", "file" or "records" follows it, then the lot, and where a word comes before
    /// it. `frus1958-60v05mSupp` co_d37 prints *(ARA/WST) Files, Lot 64 D 1* after a quotation, and kept, the pair would
    /// carry the quoted sentence into the citation.
    ///
    /// - Parameters:
    ///   - text: The note's text.
    ///   - open: The opening parenthesis.
    ///   - clause: The clause so far, before it.
    /// - Returns: The pair's closing parenthesis, or `nil`.
    static func endOfParentheses(inLotNameOf text: String, openedAt open: String.Index,
                                 after clause: String) -> String.Index? {
        guard let before = clause.last(where: { !$0.isWhitespace }), before.isLetter || before.isNumber,
              let close = text[open...].dropFirst().firstIndex(where: { $0 == "(" || $0 == ")" }), text[close] == ")"
        else { return nil }
        let rest = String(text[text.index(after: close)...].prefix(24))
        let isTheName = rest.range(of: #"^\s*(?:files?|records?)[\s,:]+lots?\b"#,
                                   options: [.regularExpression, .caseInsensitive]) != nil
        return isTheName ? close : nil
    }

    /// Whether a period closing `text` is the Commission's designation before its file's number, which ends no
    /// sentence (plan of record row L144, index version 79): `frus1919Parisv01` d111 prints *(file No. Paris Peace
    /// Conf. 184.21/22b)*. Cut after *Conf.*, the number stood in a clause of its own, which the class channel took
    /// for the Department's file `184.21`: 106 class rows in the Paris volumes were stored so, measured on a full
    /// index at version 78 built with the app's resources. Kept whole, the clause is read as one citation, and the
    /// class reader reads no class from it; were it to read one, ``namesTheCommissionsFile(_:key:)`` refuses it.
    /// Only *Paris Peace Conf.* before a digit is read so; *Conf.* anywhere else still ends its sentence.
    ///
    /// - Parameters:
    ///   - text: The clause so far, without the period.
    ///   - rest: The note's text after the period.
    /// - Returns: Whether the period is the designation's own.
    static func marksTheCommissionsNumber(_ text: String, rest: Substring) -> Bool {
        guard text.range(of: #"\bParis\s+Peace\s+Conf$"#, options: [.regularExpression, .caseInsensitive]) != nil
        else { return false }
        return rest.drop(while: { $0.isWhitespace }).first?.isNumber == true
    }

    /// Whether a period closing `text` is a class's dot before a qualifier the volume glosses, which ends no sentence
    /// (plan of record row L159, the owner's answer 730, index version 80). `frus1948v05p1` d252 prints
    /// `501.<gloss>BC</gloss>/4–1248`, and the note's text has a space each side of the gloss: *in Department of State
    /// file 501. BC /4–1248*. Cut after the dot, the class ended its clause with no item, and the qualifier and the
    /// item began the next, so no class was read with its serial: 109 such prints in 15 volumes, none stored as a class
    /// row on a full index at version 79 (`501.BC` 70 of them, `357.AC` 32, `501.AA` 3). Kept whole, the clause is read
    /// as a source note's citation of the same file is (``joiningGlossedQualifier(_:)``). Only a class's digits before
    /// the period, and two to six capitals and the item's slash after it, are read so: a sentence that ends in a year,
    /// or before capitals that no slash follows, still ends there.
    ///
    /// - Parameters:
    ///   - text: The clause so far, without the period.
    ///   - rest: The note's text after the period.
    /// - Returns: Whether the period is the class's own.
    static func marksAGlossedQualifier(_ text: String, rest: Substring) -> Bool {
        guard text.range(of: #"(?<![\d.])\d{3}[A-Z]?(?:\.\d+)?$"#, options: .regularExpression) != nil else {
            return false
        }
        return String(rest.prefix(24)).range(of: #"^\s+[A-Z]{2,6}\s*/"#, options: .regularExpression) != nil
    }

    /// Whether a period closing `text` ends a sentence rather than an abbreviation.
    static func endsSentence(_ text: String) -> Bool {
        let word = text.split(whereSeparator: { $0.isWhitespace }).last.map(String.init) ?? ""
        let bare = word.trimmingCharacters(in: CharacterSet(charactersIn: "([\"“‘")).lowercased()
        if bare.count <= 1 { return false }
        return !Self.abbreviations.contains(bare)
    }

    /// Words whose trailing period is an abbreviation mark, not a sentence end.
    ///
    /// Every entry is one that appears immediately before an archival citation somewhere in the
    /// corpus, so cutting there would split a citation from its anchor.
    static let abbreviations: Set<String> = [
        "vol", "vols", "no", "nos", "pp", "p", "pt", "ch", "n", "ed", "eds", "esp", "cf", "ca",
        "mr", "mrs", "ms", "dr", "jr", "sr", "st", "mt", "ft", "gen", "lt", "col", "capt", "adm",
        "maj", "sen", "rep", "gov", "amb", "asst", "assoc", "dept", "govt", "univ", "inc", "co",
        "corp", "u.s", "u.k", "u.n", "d.c", "n.y", "washington.", "jan", "feb", "mar", "apr",
        "jun", "jul", "aug", "sept", "sep", "oct", "nov", "dec",
    ]

    // MARK: - The three refusals

    /// Whether the clause claims material was **not** found.
    ///
    /// Scoped to the clause, never the note: `"Not printed. (Truman Library, Papers of Clark M.
    /// Clifford)"` has an absence-shaped first clause and a real citation in its second, and both
    /// readings are correct.
    static func isAbsenceClaim(_ clause: String) -> Bool {
        guard let regex = Self.absenceRegex else { return false }
        let ns = NSRange(clause.startIndex..., in: clause)
        return regex.firstMatch(in: clause, range: ns) != nil
    }

    /// Whether the clause cites a **publication** — a page, a volume, another FRUS volume, the
    /// *Bulletin*. Such a clause invalidates the `Ibid.` state (refusal 3).
    static func namesAPublication(_ clause: String) -> Bool {
        guard let regex = Self.publicationRegex else { return false }
        let ns = NSRange(clause.startIndex..., in: clause)
        return regex.firstMatch(in: clause, range: ns) != nil
    }

    /// Whether the clause's class is the American Commission to Negotiate Peace's own file, printed after the file's
    /// designation (plan of record row L144, a finding of L72's, index version 79): `frus1919Parisv08` d5's footnote
    /// reads *The English text filed under Paris Peace Conf, 181.213302/2 has been substituted …*, and the harvest
    /// stored `181.213302` as the Department's class. The Commission's classes are its own scheme (RG 256), which a
    /// source note keeps out of its class column (L72, decision 341), and a footnote's row has no record group to
    /// tell them apart by, so the clause is refused. Only a class read from the text after the designation is the
    /// Commission's: the designation is the parser's own (`Paris Peace Conf.`, `Paris Peace Conference`, or `Conf`
    /// and a comma), and a lot of 1968 named *Paris Peace Conference, 1968–1969* gives no class to refuse.
    ///
    /// - Parameters:
    ///   - clause: A footnote's clause.
    ///   - key: The class the clause yields.
    /// - Returns: Whether `key` is read from the text after the Commission's designation.
    static func namesTheCommissionsFile(_ clause: String, key: String) -> Bool {
        guard let regex = Self.commissionFileRegex,
              let match = regex.firstMatch(in: clause, range: NSRange(clause.startIndex..., in: clause)),
              let end = Range(match.range, in: clause)?.upperBound else { return false }
        return SourceNoteParser.decimalClassLocation(inCitation: String(clause[end...])) == key
    }

    /// The Commission's designation before a number, as `SourceNoteParser` reads it at a note's head.
    static let commissionFileRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\bParis\s+Peace\s+Conf(?:erence|\.)?,?\s*(?=\d)"#, options: .caseInsensitive)

    /// The class a clause files a paper under after *in file* or *in Department of State file* (or *in files*, since
    /// index version 80), where the class reader reads none (plan of record row L144, found outside its row; the
    /// owner's answer 700, index version 79): *A memorandum of this conversation is in file 740.00/6–2051.*
    /// (`frus1951v04p1` d283's note 3). The reader takes a class that leads its segment or follows a file-number label,
    /// so a class at the end of a sentence of prose was never read: 450 such citations in 415 documents, of which the
    /// index at version 78 stored 25. Since index version 80 the class filed so is read too where the class reader
    /// reads a class with no serial before the phrase (plan of record row L159, the owner's answer 730): *ALCO /M
    /// (50) 131, are in file 763.0221/11–750* (`frus1950v04` d203's note 1) opens its clause on a minutes' number.
    ///
    /// Anchored, as #784's design asks of footnote prose: the phrase is the anchor, and only the text from the class
    /// on reaches the class reader, which reads it as it reads a source note's citation, the class first and then
    /// its item. The prose before the phrase never does, so the reader's calibration to a citation's bound holds.
    /// The phrase must stand directly before a dotted class and its item's slash (`740.00/`, `396.1–LO/`), so a
    /// Numerical File case number (`in file 774/12`) and a number in prose give nothing, and the candidate then
    /// meets the harvest's own gates (its serial, the schedule and the vocabulary) as any other does. A qualifier the
    /// volume glosses reaches the note's text with a space each side (*in file 751.5– MAP /4–1651*, `frus1951v04p1`
    /// d164's note 5), and the phrase allows it, for the four of the 450 that were missed for that reason alone (the
    /// row's own decision, within answer 700).
    static func classAfterInFile(_ clause: String) -> String? {
        textAfterInFile(clause).flatMap { SourceNoteParser.decimalClassLocation(inCitation: $0) }
    }

    /// The text from the class on, after *in file*, *in files* or *in Department of State file*, or `nil` where the
    /// phrase does not stand directly before a dotted class and its item. ``classCandidate(inClause:)`` tests the
    /// serial of a class read here on this text, not on the clause: the test closes only a clause's first dash, so a
    /// hyphen in the prose before the phrase would leave a glossed qualifier's dash open and its item unread (*The
    /// aide-mémoire summarized here … is in file 768.5– MAP /1–2651*, `frus1951v04p2` d372's note 2).
    static func textAfterInFile(_ clause: String) -> String? {
        guard let regex = inFileAnchorRegex,
              let match = regex.firstMatch(in: clause, range: NSRange(clause.startIndex..., in: clause)),
              let end = Range(match.range, in: clause)?.upperBound else { return nil }
        return String(clause[end...])
    }

    /// *in file* or *in Department of State file*, directly before a dotted class, a qualifier, and the item's slash.
    /// The qualifier stands after a dash, with a space allowed each side of the dash and the qualifier, as a glossed
    /// qualifier prints; or after a space, capitalised as the class reader reads the spaced spelling (*in file
    /// 740.00119 Council/9–2949*, `frus1949v03` d572's note 3; the owner's answer 698), its case kept where the
    /// phrase's is not. Since index version 80 *in files* is read as *in file* is (plan of record row L159, the owner's
    /// answer 730): *are in files 411.409/1–2050 and 1–2350* (`frus1950v03` d701's note 1). The body notes print a
    /// class with its item after *in files* 26 times, and a full index at version 79 stored 4 of them. A clause that
    /// names two files gives the first, as any clause does (``classCandidates(inNote:)``).
    static let inFileAnchorRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\bin\s+(?:Department\s+of\s+State\s+)?files?\s+(?=\d{3}[0-9A-Za-z]*\.[0-9A-Za-z]+"#
            + #"(?:\s*[–—-]\s*[0-9A-Za-z]+|(?-i:\s+[A-Z][A-Za-z.&'’]*(?:\s+(?:[A-Z][A-Za-z.&'’]*|of|and|the|for))*"#
            + #"(?:\s+\d{4})?))?\s*/)"#,
        options: .caseInsensitive)

    /// The clause as the class reader is given it, with a class's dot joined to the capitals the volume glosses after
    /// it: *file 501. BC /4–1248* is read as *file 501.BC /4–1248*, and *740.00119. FEAC /2–746* (`frus1946v08` d133's
    /// note 66) as *740.00119-FEAC /2–746*, the file's key in 157 source notes (plan of record row L159, the owner's
    /// answer 730, index version 80). The class reader joins them so in a citation it reads
    /// (`SourceNoteParser.collapsingClassPunctuation(_:)`), but the phrase *in file* is read before that, and it found
    /// no class after it (``textAfterInFile(_:)``). Joined as the class reader joins them, with a full stop where the
    /// class has no extension and a dash where it has one, and only before the item's slash, as
    /// ``marksAGlossedQualifier(_:rest:)`` keeps them in one clause. The class reader decides between the two by
    /// looking for a full stop anywhere before the capitals, which in a footnote's prose may be a sentence's: joined
    /// here first, the class is read by its own extension. Only the reading is joined: a candidate keeps its clause
    /// as printed.
    static func joiningGlossedQualifier(_ clause: String) -> String {
        guard let regex = glossedQualifierRegex else { return clause }
        let ns = clause as NSString
        var out = ""
        var cursor = 0
        for match in regex.matches(in: clause, range: NSRange(location: 0, length: ns.length)) {
            out += ns.substring(with: NSRange(location: cursor, length: match.range.location - cursor))
            out += ns.substring(with: match.range(at: 1))
            out += match.range(at: 2).location == NSNotFound ? "." : "-"
            out += ns.substring(with: match.range(at: 3))
            cursor = match.range.location + match.range.length
        }
        return out + ns.substring(from: cursor)
    }

    /// A class, its extension or none, its dot, a space, and two to six capitals before the item's slash.
    private static let glossedQualifierRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"(?<![\d.])(\d{3}[A-Z]?(\.\d+)?)\.\s+([A-Z]{2,6})(?=\s*/)"#, options: [])

    /// The clause read whole: each full stop it keeps before a space and a capital is left out, so the class reader
    /// reads the clause as one sentence (plan of record row L159, the owner's answer 737, index version 80). A clause
    /// ends at a full stop that ends a sentence (``clauses(of:)``), so one it keeps ends none: an initial's (*Albert
    /// M. Cornelius*), an abbreviation's (*Mr.*, *U.S.*), a one-digit date's (*on March 9.*), or the one at the head
    /// of a clause after a closing parenthesis, as in *(for Heid, No. 44). File Nos. 661.119/3420*.
    /// ``endsSentence(_:)`` reads a full stop after a word of at most one character, or after an abbreviation it
    /// lists, as no sentence's end, and at a clause's head the word is empty. The class reader ends a sentence at
    /// every full stop before a space and a capital, and reads the first: in *Memorandum of conversation by Mr.
    /// Satterthwaite, 867N.01/5–3049* (`frus1949v06` d705's note 2) it read *Memorandum of conversation by Mr.*, and
    /// no class. Read whole, the clauses of 107 citations in 35 volumes give a class that index version 80 stores,
    /// counted on the corpus at `e971439bc`. The stop at a clause's head gives none of them: it reads
    /// `frus1918Russiav03` d116's *661.119/3420*, in the note on the document's heading, which the index does not
    /// store, and *PPS 27/1* (`frus1948v03` d66) and *JHK 6/18/1981* (`frus1981-88v41` d49), which the chain
    /// refuses. A class's own initials are joined before this (``joiningInitials(_:)``), and only
    /// ``classCandidate(inClause:)`` reads a clause so, where the clause as printed gives no class with its serial and
    /// no Subject-Numeric designation, which stands with none. Only the reading is changed: a candidate keeps its
    /// clause as printed.
    static func keepingStops(_ clause: String) -> String {
        guard let regex = keptStopRegex else { return clause }
        return regex.stringByReplacingMatches(
            in: clause, range: NSRange(clause.startIndex..., in: clause), withTemplate: "")
    }

    /// A full stop before a space and what the class reader takes for a sentence's start, as
    /// `SourceNoteParser.citationSentence(of:)`'s boundary reads it.
    private static let keptStopRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\.(?=\s+[A-Z\[“"])"#, options: [])

    /// A citation's text as the class reader is given it, a source note's and a footnote's clause alike: a file's mark
    /// is joined to its class (``joiningFileMarks(_:)``), then initials are read as the capitals they stand for
    /// (``joiningInitials(_:)``), then a qualifier in words as its initials (``givingQualifiersAsInitials(_:)``). The
    /// mark comes first, since the later steps read what follows a whole class: `800.51 W89 U.S.S.R./62` is the file
    /// `800.51W89-USSR` (plan of record row L171, index version 81).
    ///
    /// - Parameter text: A source note's text, or a footnote's clause.
    /// - Returns: The text to read the class from. Reading it a second time changes nothing, so a clause may reach the
    ///   class reader already read so.
    static func classReading(of text: String) -> String {
        guard printsALetterAfterAClass(text) else { return text }
        return givingQualifiersAsInitials(joiningInitials(joiningFileMarks(text)))
    }

    /// Whether `text` prints a letter or a parenthesis after a dotted class, or run into it, where every pass of
    /// ``classReading(of:)`` begins. **A pass that reads from anywhere else must widen this test.**
    ///
    /// Four notes in five print none (`611.41/1–1552`, `Box 12. Secret`), and each pass looks behind every character of
    /// its text for a class, so the test keeps the passes from the notes they can't change: 6 seconds of reading for
    /// the corpus's 264,793 source notes in place of 73, with the same reading of each of them, of the 43,908 clauses
    /// the index stores a class for and of the 322,223 footnotes that print a dotted number.
    private static func printsALetterAfterAClass(_ text: String) -> Bool {
        letterAfterAClassRegex?.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
    }

    /// A dotted class, with a space after its full stop allowed before a digit; a comma, a full stop, a dash or a space,
    /// or nothing; and a letter or a parenthesis.
    private static let letterAfterAClassRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\d[0-9A-Za-z]{0,3}\.(?:\s?\d|[A-Za-z])[0-9A-Za-z]{0,12}?(?:[.,]?\s|\s?[–—-]\s?|\s?)[(A-Za-z]"#,
        options: [])

    /// The text with a file's mark joined to its class: `800.51 W 89 France/507` (`frus1927v02` d684) is read as
    /// `800.51W89 France/608` (`frus1929v02` d130) is (plan of record row L171, the owner's answer 766, index version
    /// 81, which amends decision 340).
    ///
    /// A mark divides a class by a letter or two and a number: the file of a company, a person or a subject (`W 89`, the
    /// World War's debts; `St 2`, Standard Oil), or, with a small letter, the rest of a country's number and what follows
    /// it (`711.60 c 12Anti-War/1`, Poland's, beside Germany's `711.6212Anti-War/18`). The volumes for 1921 to 1928
    /// print nearly every mark with spaces, and those before and after print most of them together. The class reader
    /// takes a class and one more word, so it kept the letter alone (`800.51W`) or dropped the mark (`352.1153` from
    /// `352.1153 St 2/1`), and a file printed both ways sat under two keys or three.
    ///
    /// **A mark is keyed as it is where FRUS prints it with no space**, which is the whole of the rule. Only the spaces
    /// go, and the full stop of `St. 2`; and a name or initials hard against the number are set off from it
    /// (`800.51W89France/816`), so the class reader leaves them out or reads them as it does after a space.
    ///
    /// Not marks, and left as printed: a letter with no number (`462.00 R/8–3145`), a number that opens on 0 (`398.245
    /// R0/2–855`), a file's initials and a year (`740.0011 EW 1939/17717½`, `EW 39`), a letter and a number that run on to
    /// a dash and a digit or to a second number and the slash (`825.001 A1 2/6`, a misprint), and an officer's file,
    /// class 123, which has its own rule. A mark stands before its item's slash, with a name allowed between, or ends
    /// the text (`File No. 211.65 C 38.`).
    ///
    /// A small letter alone, printed apart from its class before a name or the slash, is the class's own letter, and is
    /// joined in the capital its one spelling has, as a lone capital always was (`891.51 A/531`): `411.60 d Finnish
    /// Vessels/103` (`frus1932v02` d110) is `411.60D`, as `411.60d Finnish Vessels/130` (`frus1934v02` d132) is. What
    /// follows it is left out, a mark too: d109 of that volume prints the same file as `411.60 d F49/3` in 1928, and the
    /// later notes, which print it in words, number on from there.
    public static func joiningFileMarks(_ text: String) -> String {
        let joined = rewriting(text, fileMarkRegex) { match, printed in
            func part(_ group: Int) -> String { printed.substring(with: match.range(at: group)) }
            let end = match.range.location + match.range.length
            // A name hard against the number (`W 89France`): a capital and a small letter, or a capital and a stop.
            let next = printed.substring(with: NSRange(location: end, length: min(2, printed.length - end)))
            let isNameHardAfter = next.first?.isUppercase == true
                && next.dropFirst().first.map { $0.isLowercase || $0 == "." } == true
            let letters = part(3)
            guard !part(2).isEmpty || !part(4).isEmpty || letters.hasSuffix(".") || isNameHardAfter else { return nil }
            return part(1).filter { !$0.isWhitespace } + letters.filter(\.isLetter) + part(5)
                + (isNameHardAfter ? " " : "")
        }
        return rewriting(joined, classLetterApartRegex) { match, printed in
            printed.substring(with: match.range(at: 1)) + printed.substring(with: match.range(at: 2)).uppercased()
        }
    }

    /// A dotted class other than 123, a mark's letters, and its number with the letter that can follow it (`711.60 f
    /// 12A`, `840.51 FC 60H`), a space allowed after the class's full stop, after the class and after the letters. *No*
    /// is a word (`704.1900 No. 442`), and a year is no mark's number. The initials of the war's files are none either,
    /// whatever year follows them: FRUS prints `740.0011 European War 1039/1145` (`frus1939v01` d491).
    private static let fileMarkRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"(?<![0-9A-Za-z.])(?!123\.|740\.\s?\d+\s?[EP]W)(\d{3}[A-Za-z]?\.\s?\d+[a-z]?)(\s?)"#
            + #"(?!No\b)([A-Z][a-z]{1,2}(?:\.(?=\s?\d))?|[A-Z]{1,2}|[a-z])(\s?)"#
            + #"((?!19\d\d)[1-9]\d{0,3}(?:[A-Za-z](?![A-Za-z]|\.[A-Z])\d{0,2})?)"#
            + #"(?!\.?\d|\s?[–—-]\s?\d|\s\d+\s*/)(?=[^/;:\n]{0,60}/|(?:\s\d+)?\.?\]?\s*$)"#,
        options: [])

    /// A dotted class other than 123, a space and a small letter alone, before a name or the item's slash.
    private static let classLetterApartRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"(?<![0-9A-Za-z.])(?!123\.)(\d{3}\.\d+)\s([a-z])(?=\s[A-Z]|\s?/)"#, options: [])

    /// `text` with each match of `regex` written as `write` gives it, or left as printed where `write` gives `nil`.
    private static func rewriting(_ text: String, _ regex: NSRegularExpression?,
                                  _ write: (NSTextCheckingResult, NSString) -> String?) -> String {
        guard let regex else { return text }
        let printed = text as NSString
        var out = ""
        var cursor = 0
        for match in regex.matches(in: text, range: NSRange(location: 0, length: printed.length)) {
            guard let written = write(match, printed) else { continue }
            out += printed.substring(with: NSRange(location: cursor, length: match.range.location - cursor)) + written
            cursor = match.range.location + match.range.length
        }
        return cursor == 0 ? text : out + printed.substring(from: cursor)
    }

    /// The clause as the class reader is given it, with initials printed after a class joined into the capitals they
    /// stand for: `740.0011 E. W. 1939/4356` is read as `740.0011 EW 1939/4356` is, and `832.00 T A/3–1054` as
    /// `832.00 TA/3–1054` (plan of record row L144; the owner's answer 698). The reader ends a sentence at a full
    /// stop, a space and a capital, so it read *E.* alone, after the class, as the class's lettered subdivision
    /// (`740.0011E`), and *T* before *A* likewise: 28 class rows, measured on a full index at version 79 before this,
    /// among them `893.00P` from *P. R. Shanghai* and `811.111U` from *U. S. S. R.* Printed without spaces
    /// (`740.00119 E.W./7–2744`, `800.51W89 U.S.S.R./20`), initials were read as words and left out of the key: 95
    /// rows more. Joined, initials are keyed as the reader keys their undotted print; a lone letter before the
    /// item's slash stays a subdivision (`891.51 A/531`). Only the reading is joined: a candidate keeps its clause as
    /// printed. Since index version 80 the class reader joins a source note's initials too
    /// (`SourceNoteParser.decimalClassLocation(inCitation:volumeYear:)`, plan of record row L159, the owner's answer
    /// 704), and spaced capitals before a year are joined as before the slash: `740.0011 E W 1939/7908½` is read as
    /// `740.0011 EW 1939/7908½` is. Two source notes print that, `frus1941v02` d86 and `frus1944v02` d110, and no
    /// footnote the index stores a class for. Spaced capitals after the class's dash are joined too: *396.1–P A/3–451*
    /// (`frus1951v03p1` d588) is the file `396.1-PA`, which the reader read as `396.1P-A`. The corpus prints that
    /// three times, all in footnotes.
    ///
    /// Since index version 81 the prints that version 80 left are read too, each as the file's own print beside it
    /// (plan of record row L171, the owner's answer 765):
    /// - **hard against the class**, where the class ends on a digit and the initials have their stops:
    ///   `740.00111A.R.–N.C./5` (`frus1940v05` d327), which was keyed `740.00111AR-NC`, and `893.00P.R.Harbin/15`. A
    ///   letter with no stop there is the class's own (`740.00112A`, `751K`), and initials before a number that is no
    ///   year are a mark (`811.114C.G.44/29½`);
    /// - **behind a letter in parentheses**, which is passed over with *Defense* before it: `811.20 (D) E.D.B./854`
    ///   is `811.20-EDB`, a file with serials of its own;
    /// - **a second set after a dash** joins the first (`A.R.–N.C.` is `ARNC`, as `frus1941v06` prints it), and a word
    ///   after a dash is set off and left out, as *(Peace)* is (`A.R.–Subs`);
    /// - **without the last stop** before the item's slash (`E.W/`, `P. W/`, `E W./`);
    /// - **with what follows run in**: a word or a parenthesis (`EW(Peace)/`), or the war's year (`EW1939/`, `EW39/`,
    ///   `740.0011EW1939/`), which is written in full, as the serial's test reads a year;
    /// - and three capitals that a space breaks before the slash (`751K.5-M SP/`, `110.15 MC G /`), two misprints.
    static func joiningInitials(_ clause: String) -> String {
        var s = replacing(clause, beforeInitialsRegex, with: " ")
        s = rewriting(s, dottedInitialsRegex) { match, text in
            let printed = text.substring(with: match.range(at: 1))
            let end = match.range.location + match.range.length
            // A dash before a word is left out with it, and what is hard against the initials is set off from them.
            let isSetOff = printed.last?.isWhitespace == true || match.range(at: 2).location != NSNotFound
                || text.substring(with: NSRange(location: end, length: min(1, text.length - end))).first
                    .map { $0.isLetter || $0.isNumber || $0 == "(" } == true
            return printed.filter(\.isLetter) + (isSetOff ? " " : "")
        }
        s = rewriting(s, spacedInitialsRegex) { match, text in text.substring(with: match.range).filter(\.isLetter) }
        s = replacing(s, classLetterBeforeInitialsRegex, with: "$1 $2")
        s = replacing(s, brokenInitialsRegex, with: "$1$2$3$4")
        s = replacing(s, warYearRegex, with: " $1 1939")
        return replacing(s, initialsBeforeParenthesisRegex, with: "$1 ")
    }

    /// `text` with each match of `regex` replaced by `template`.
    private static func replacing(_ text: String, _ regex: NSRegularExpression?, with template: String) -> String {
        regex?.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text), withTemplate: template)
            ?? text
    }

    /// The clause as the class reader is given it, with a qualifier the corpus prints after a class both in words and
    /// in initials given as its initials: `740.0011 European War 1939/4356` is read as `740.0011 EW 1939/4356` is, so
    /// a file printed both ways is stored under one key (plan of record row L144; the owner's answer 698). A
    /// qualifier in words is otherwise left out of the key and one in capitals kept in it, so the two prints of one
    /// file were stored apart. Searching the footnotes for a class printed both ways found these four pairs, and only
    /// these. Given as initials, they move 381 class rows in 17 classes, measured against a full index at version 79
    /// built before this, to keys the channel already used at version 78 (`740.00119-EW`, `740.0011-EW`,
    /// `740.00119-EAC`). European War and Pacific War stay apart. Since index version 80 the class reader gives a
    /// source note's words as their initials too (`SourceNoteParser.decimalClassLocation(inCitation:volumeYear:)`,
    /// plan of record row L159, the owner's answer 704), so a source note and a footnote printing one of the four
    /// files give it one key. Since index version 81 the words are read too after a comma or a full stop, and hard
    /// against the class (`740.0011, European War 1939/`, `740.0011European War 1939/`); and in the war's own classes
    /// the file is read in parentheses (`740.0011 (E. W.)/11–742`, `740.0011 (European War 1939)/`), and in the seven
    /// misprints the source notes hold (``misprintedWarFiles``; plan of record row L171, the owner's answer 765).
    static func givingQualifiersAsInitials(_ clause: String) -> String {
        // The separator and the words, given as a space and the initials, so a dash before the words reads as the
        // spaced spelling does.
        var s = rewriting(clause, warFileInParenthesesRegex) { match, text in
            text.substring(with: match.range(at: 1)).hasPrefix("E") ? " EW" : " PW"
        }
        s = rewriting(s, misprintedWarFileRegex) { match, text in
            misprintedWarFiles[text.substring(with: match.range(at: 1))].map { " " + $0 }
        }
        return rewriting(s, qualifierInWordsRegex) { match, text in
            qualifierInitials[text.substring(with: match.range(at: 1))].map { " " + $0 }
        }
    }

    /// The qualifiers the corpus prints after a class both in words and in initials, by their words.
    static let qualifierInitials: [String: String] = [
        "European War": "EW", "Pacific War": "PW", "Moral Embargo": "ME", "European Advisory Commission": "EAC",
    ]

    /// The European War's file and the Pacific War's as the source notes misprint them after a class of theirs, to
    /// their initials: *Eurapean War* (`frus1940v01` d82), *Eupropean War* (`frus1941v01` d129), *European. War*
    /// (`frus1940v02` d666), *Pacific war* (`frus1942v03` d464), *Peace EW* (`frus1947v02` d193), *pw* (`frus1948v06`),
    /// and *BW* for *EW*, in six notes of four volumes whose serials stand in the European War's file by number and by
    /// date (`740.0011 BW 1939/26911`, 2 January 1943, `frus1943v04` d690).
    static let misprintedWarFiles: [String: String] = [
        "Eurapean War": "EW", "Eupropean War": "EW", "European. War": "EW", "Peace EW": "EW", "BW": "EW",
        "Pacific war": "PW", "pw": "PW",
    ]

    /// A dotted class, as a look-behind can hold it.
    private static let dottedClass = #"\d[0-9A-Za-z]{0,3}\.[0-9A-Za-z]{1,12}"#

    /// A class of the war's own files, `740.0011` to `740.00119`, its full stop spaced or not.
    private static let warClass = #"740\.\s?\d{1,9}[A-Z]?"#

    /// One of ``qualifierInitials``' words after a dotted class, as a whole word: after a space or a dash
    /// (`740.0011–European War 1939/13538`, `frus1941v01` d751's note 54), and since index version 81 after a comma or a
    /// full stop and a space, or hard against a class that ends on a digit, and where the war's class has its full stop
    /// spaced (`740. 0011 European War 1939/3643`, `frus1940v01` d646).
    private static let qualifierInWordsRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: "(?:(?<=\(dottedClass))|(?<=\(warClass)))" + #"(?:[.,]?\s|\s?[–—-]\s?|(?<=\d))"#
            + #"(European War|Pacific War|Moral Embargo|European Advisory Commission)\b"#,
        options: [])

    /// One of ``misprintedWarFiles`` after a class of the war's.
    private static let misprintedWarFileRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: "(?<=\(warClass))" + #"\s(Eurapean War|Eupropean War|European\. War|Peace EW|BW|Pacific war|pw)\b"#,
        options: [])

    /// The European War's file or the Pacific War's in parentheses, in initials or in words and with its year or none,
    /// after a class of the war's.
    private static let warFileInParenthesesRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: "(?<=\(warClass))" + #"\s?\(([EP]\.?\s?W\.?|European War|Pacific War)(?:\s19\d{2})?\)"#, options: [])

    /// What stands between a class and its initials: a letter in parentheses, with *Defense* before it or none; or
    /// nothing, after a class that ends on a digit, where the initials do not run on to a number that is no year.
    private static let beforeInitialsRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: "(?:(?<=\(dottedClass))" + #"\s?(?:Defense\s)?\([A-Z]\)\s?(?=(?:[A-Z]\.\s?){2,})"#
            + #"|(?<=\d[0-9A-Za-z]{0,3}\.[0-9A-Za-z]{0,11}\d)(?=(?:[A-Z]\.\s?){2,}+(?!\d{1,3}\b)))"#,
        options: [])

    /// Two or more initials, each a capital and a full stop, after a dotted class and a space or a dash; a second set
    /// after a dash; the last stop of either missing or not, as before a slash (`800.51W89 U.S.S.R/22`) or where the
    /// scanner ends a clause (`740.00119 E.A.C. 9–1944`, `frus1944v01` d61's note 98); and a dash left before a word.
    private static let dottedInitialsRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: "(?<=\(dottedClass)" + #"(?:\s|\s?[–—-]\s?))"#
            + #"((?:[A-Z]\.\s*){2,}(?:(?<=\.)[A-Z](?![A-Za-z0-9.]))?(?:[–—-]\s?(?:[A-Z]\.\s?)+(?:[A-Z](?=\s*/))?)?)"#
            + #"([–—-]\s?(?=[A-Z][a-z]))?"#,
        options: [])

    /// Two or more single capitals, each spaced from the next or, since index version 81, with its full stop, the last
    /// one's missing or not; after a dotted class and a space or a dash, and before the item's slash, or before a year
    /// and the slash (the dash and the year since index version 80).
    private static let spacedInitialsRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: "(?<=\(dottedClass)" + #"(?:\s|\s?[–—-]\s?))[A-Z](?:(?:\.\s*|\s)[A-Z])+\.?(?=\s*(?:\d{4}\s*)?/)"#,
        options: [])

    /// A class letter of the war's files with a file's initials run into it or spaced from both: `740.00112AEW/` and
    /// `740.00112 A EW/` are the file `740.00112A EW/`.
    private static let classLetterBeforeInitialsRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"(?<=740\.\d{1,9})\s?([A-Z])\s?([EP]W)(?=\s*(?:19\d{2}\s*)?/)"#, options: [])

    /// Three capitals after a dotted class that a space breaks, before the item's slash.
    private static let brokenInitialsRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: "(?<=\(dottedClass)[\\s–—-])" + #"(?:([A-Z])\s([A-Z]{2})|([A-Z]{2})\s([A-Z]))(?=\s*/)"#, options: [])

    /// The war's initials with its year run in, or cut to two figures, after its class: `EW1939/`, `EW39/`, `EW 39/`
    /// (*BW* is a misprint of *EW*, ``misprintedWarFiles``).
    private static let warYearRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: "(?<=\(warClass))" + #"\s?[–—-]?\s?([BEP]W)\s?(?:19)?39(?=\s*/)"#, options: [])

    /// Capitals after a dotted class, hard against a parenthesis: `EW(Peace)/`, `FEAC(Info)/`.
    private static let initialsBeforeParenthesisRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: "(?<=\(dottedClass)" + #"(?:\s|\s?[–—-]\s?))([A-Z]{2,6})(?=\()"#, options: [])

    /// Whether the clause is an `Ibid.` reference carrying no anchor of its own.
    static func isIbidClause(_ clause: String) -> Bool {
        clause.range(of: #"\bibid\b"#, options: [.regularExpression, .caseInsensitive]) != nil
    }

    /// Whether an `Ibid.` **stands for the whole previous citation** rather than for only part of
    /// it.
    ///
    /// This is the difference between two readings that look alike and mean different things:
    ///
    /// | clause | reading |
    /// |---|---|
    /// | `(Ibid.)`, `Ibid., Box 53` | *the same unit* — inherit |
    /// | `Ibid., National Security File, Country File, Vietnam` | *the same **library**, a
    ///   different collection* — the clause names its own unit, and it is not the previous one |
    /// | `Ibid., Central Files, 684A.86/8–956` | *the same repository, a decimal file* — a unit
    ///   this grammar deliberately does not read |
    ///
    /// The first corpus run inherited all three, and produced exactly the wrong answers the second
    /// and third rows describe: a footnote naming the Johnson Library's *National Security File*
    /// was recorded against *Recordings and Transcripts*, and one naming a Central Files decimal
    /// number was recorded against a Conference-Files lot. Both were found by reading the sample
    /// file, which is why the generator writes one.
    ///
    /// So: everything after the `Ibid.` must be a **finer location inside the same unit** — a box,
    /// a folder, a date — and nothing else. Anything alphanumeric that survives the strip is the
    /// clause naming something of its own, and inheritance is refused.
    ///
    /// - Parameters:
    ///   - clause: The `Ibid.` clause.
    ///   - removing: Text to set aside before deciding, as a box or a date is: the film number an
    ///     `Ibid.` names in the Central Foreign Policy File (decision 191). `nil` for the rule as it was.
    static func ibidStandsAlone(_ clause: String, removing: String? = nil) -> Bool {
        guard let ibid = clause.range(of: #"\bibid\b\.?"#,
                                      options: [.regularExpression, .caseInsensitive,
                                                .backwards]) else { return false }
        var rest = String(clause[ibid.upperBound...])
        if let removing, !removing.isEmpty {
            rest = rest.replacingOccurrences(of: removing, with: " ")
        }
        for regex in [Self.boxRegex, Self.dateTailRegex] {
            guard let regex else { continue }
            rest = regex.stringByReplacingMatches(
                in: rest, range: NSRange(rest.startIndex..., in: rest), withTemplate: " ")
        }
        return !rest.contains { $0.isLetter || $0.isNumber }
    }

    /// The box or folder designation in a clause, if it names one.
    static func boxOrFolder(in clause: String) -> String? {
        guard let regex = Self.boxRegex else { return nil }
        let ns = NSRange(clause.startIndex..., in: clause)
        guard let match = regex.firstMatch(in: clause, range: ns),
              let range = Range(match.range, in: clause) else { return nil }
        return String(clause[range]).trimmingCharacters(in: .whitespaces)
    }

    // MARK: - Compiled expressions

    /// `Files: Lot 122`, `FE Files, Lot 244` — the pre-1950 bare-number form, only behind the
    /// `Files` anchor. Mirrors `SourceNoteParser.tryInlineLotFile`'s own requirement.
    static let anchoredBareLotRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\bFiles?\s*[:,]?\s*Lot\s+(\d{1,4})\b"#, options: .caseInsensitive)

    /// A presidential library, the Hoover Institution, or the Nixon Presidential Materials, with
    /// up to three leading name words so `Franklin D. Roosevelt Library` and `Dwight D. Eisenhower
    /// Library` are captured whole. The surname list is `CollectionKeying`'s.
    static let libraryRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"((?:[A-Z][\w.]*\s+){0,3}(?:Roosevelt|Truman|Eisenhower|Kennedy|Johnson|Nixon|Ford|Carter|Reagan|Bush|Clinton)\s+(?:Presidential\s+)?(?:Librar(?:y|ies)|Presidential\s+Materials))|(Hoover\s+Institution)"#,
        options: [])

    /// The absence vocabulary, calibrated on the corpus's own phrasing. A "no" before a number is *No.*, a document's: "a
    /// record copy of NSC Action No. 711 is located in S/S–NSC (Miscellaneous) files" (`frus1952-54v15p1` d391) says
    /// where the copy is (the owner's answer 814).
    static let absenceRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\b(?:not|no(?!\.?\s*\d)|never|nor)\b[^,;]{0,60}?\b(?:found|locate[d]?|identified|retained|present|extant)\b|\b(?:has|have|was|were|could)\s+not\s+been\s+(?:found|located|identified)\b|\bno\s+(?:record|copy|text|trace|indication)\b"#,
        options: .caseInsensitive)

    /// Publication-citation cues (refusal 3).
    static let publicationRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\b(?:pp?\.\s*\d|vol(?:ume)?s?\.?\s+[ivxlcdm\d]|op\.\s*cit|Foreign\s+Relations\b|Department\s+of\s+State\s+Bulletin|Public\s+Papers\b|Congressional\s+Record\b)"#,
        options: .caseInsensitive)

    /// `Box 47`, `Box H–115` (the Nixon H-Files), `Folder 3`.
    static let boxRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\b(?:Box|Folder)e?s?\s+[A-Za-z]?[–—\-]?\d+[A-Za-z]?(?:\s*[–—\-]\s*\d+)?"#,
        options: .caseInsensitive)

    /// The Central Foreign Policy File's own name, the anchor of decision 191.
    static let centralForeignPolicyFileRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\bCentral\s+Foreign\s+Policy\s+Files?\b"#, options: .caseInsensitive)

    /// The Department's Central Files by name (`Central Files 1964–66`, `Central File`), which a
    /// subject-numeric class needs in its clause (decision 191) — not `central foreign policy`,
    /// which `CollectionKeying.centralFilesAnchorSegment` also answers to.
    static let centralFilesPhraseRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\bCentral\s+Files?\b"#, options: .caseInsensitive)

    /// The White House Central Files, a presidential library's collection whose subject codes
    /// (`FG 806`, `PR 7`) can share a category with the Department's: never the Department's file.
    static let whiteHouseCentralFilesRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\bWhite\s+House\s+Central\s+Files?\b"#, options: .caseInsensitive)

    /// Whether `regex` matches anywhere in `text`.
    static func matches(_ regex: NSRegularExpression?, _ text: String) -> Bool {
        guard let regex else { return false }
        return regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
    }

    /// The date shapes that appear as the tail of an `Ibid.` — `10/27/65`, `February 14, 1965`,
    /// `Feb. 14`, a bare year. Stripped before ``ibidStandsAlone(_:)`` decides, because a date is
    /// a finer location inside a folder, not a different unit.
    static let dateTailRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: #"\b\d{1,2}/\d{1,2}/\d{2,4}\b|\b(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Sept|Oct|Nov|Dec)[a-z]*\.?\s+\d{1,2}(?:\s*[–—\-]\s*\d{1,2})?(?:,\s*\d{4})?|\b(?:18|19|20)\d{2}\b"#,
        options: .caseInsensitive)
}

// MARK: - FootnoteClassCandidate (#834's measurement, harvested since #1009)

/// A central-file **class number** seen in a footnote clause — the decimal channel #784 deferred
/// and #834 exists to price.
///
/// **This type began as #834's measurement and is now the harvest.** Since #1009 its candidates —
/// serial-carrying keys that compose under a shipped schedule (the 1910–49 one alone until index
/// version 79, the owner's answer 701) and round-trip through
/// `decimalClassKey`, subject-numeric excluded — are written into `external-citation-index.json`'s
/// class axis (schema 2: 31,259 decimal references over 8,138 class pairs and 4,460 target keys)
/// and into the app's `external_citations` table as `centralFileClass` rows. It began life as the
/// instrument for the gate #834 made binding — "re-run the own-class measurement first" — which it
/// cleared against the real corpus through the real clause splitter before the grammar changed.
/// See `FootnoteCitationScanner.classCandidates(inNote:)`.
public struct FootnoteClassCandidate: Sendable, Equatable {

    /// How self-identifying the clause was. A candidate carries all three verdicts rather than one
    /// label, because the whole question is what each successive relaxation costs.
    public struct Evidence: Sendable, Equatable {
        /// The clause named the repository: `Central Files`, `Central Foreign Policy File`.
        /// This is the rule #834 mandates ("anchor-first grammar only").
        public let namesRepository: Bool
        /// The clause carried an explicit file-number **label** — `file No. 711.684/11`. Not a
        /// repository phrase, but self-identifying in the same way: the label says the number that
        /// follows is a central-file number. **This is the era-appropriate anchor**, and whether it
        /// is admissible is the measurement's central question (see the type's own note below).
        public let namesFileNumber: Bool
        /// The class is followed by a **document serial** — `793.94/9732`, `185.1521/69`. This is
        /// how the filing system itself writes a complete citation: the class names the file, the
        /// serial names the paper within it. Self-identifying without any label, and it is what
        /// separates a real bare citation from a number in prose — measured, the shape-only rule
        /// reads `771` out of "total, 771,967" and `500` out of "quota of 2,500,000", and neither
        /// carries a serial.
        public let carriesSerial: Bool
        /// None of the above — the segment merely has the SHAPE of a class. The upper bound, and
        /// the rule `decimalClassLocation`'s own contract warns against ("callers gate by
        /// classification"). Measured to be heavily contaminated; never a proposal.
        public var shapeOnly: Bool { !namesRepository && !namesFileNumber && !carriesSerial }
    }

    /// The canonical class key, via the shared `SourceNoteParser.decimalClassKey` vocabulary — the
    /// same spelling `collection-usage-index.json` and `decimal-class-labels.json` use.
    public let classKey: String
    /// The clause it was read from, verbatim, for sample review.
    public let clause: String
    /// What made it recognisable.
    public let evidence: Evidence
    /// A subject-numeric designator (`POL 27 VIET S`) rather than a decimal file number (`763.72`).
    /// #784 priced these at 87.2% out of vocabulary; #834 keeps them out of scope, so they are
    /// counted separately rather than dropped.
    public let isSubjectNumeric: Bool
    /// Why the harvest would refuse this clause, if it would: an absence claim, a publication
    /// citation, or since index version 79 the Commission's own file (`commissionFile`). Recorded
    /// rather than filtered, so the refusals' cost is disclosed.
    public let refusal: String?

    public init(classKey: String, clause: String, evidence: Evidence,
                isSubjectNumeric: Bool, refusal: String?) {
        self.classKey = classKey
        self.clause = clause
        self.evidence = evidence
        self.isSubjectNumeric = isSubjectNumeric
        self.refusal = refusal
    }
}

extension FootnoteCitationScanner {

    /// Every central-file class candidate in one footnote's prose (#834 measurement).
    ///
    /// ## Why this lives here and not in the generator
    /// The clause splitter (``clauses(of:)``), the absence-claim guard and the publication test are
    /// `internal` to `SourceNoteKit`. A measurement that re-implemented them in the generator
    /// module would be a MIRROR of the harvest's walk — it would report a numerator the harvest
    /// would never produce, and would drift silently the first time the splitter changed. Running
    /// it here means the clauses measured are the clauses harvested, by construction.
    ///
    /// ## Three verdicts, because the constraint may not survive contact with the corpus
    /// #834 mandates "anchor-first grammar only; never route through `decimalClassLocation`",
    /// where the anchor is a repository phrase. But `CollectionKeying.centralFilesAnchorSegment`
    /// matches only `central files` / `central foreign policy` — **post-war naming**. The pre-war
    /// footnotes #834 exists to reach are spelled `file No. 711.684/11`, which carry no such
    /// phrase. So the mandated rule may structurally miss the signal the issue is for, and the
    /// measurement has to be able to say so: each candidate records whether the clause named the
    /// repository, named a file number, or merely had the shape, and the report gives the yield of
    /// each rule separately.
    ///
    /// `decimalClassLocation` IS called here, which the issue forbids for the harvest. That is the
    /// point of a measurement: the forbidden rule is the upper bound the permitted ones are priced
    /// against. Its output no longer stops at the measurement: since #1009 these candidates,
    /// filtered, are the decimal channel of `external-citation-index.json`.
    ///
    /// ## What it deliberately does NOT do
    /// No `Ibid.` inheritance — still, and now by division of labour rather than by deferral.
    /// #1014 W-1 measured the gap (1,169 references, 4.1% of the channel) and #1009 shipped the
    /// rule in `FootnoteIbidGapWalker`, which carries the cross-footnote state this function
    /// deliberately lacks and re-derives the direct channel as it walks so the two must agree.
    /// Inheriting here as well would double-count.
    ///
    /// - Parameter note: One footnote's text, as `DocumentFootnoteExtractor` yields it.
    /// - Returns: One candidate per clause that yields a class key. A clause naming two classes
    ///   contributes its first, matching `decimalClassLocation`'s own first-match contract.
    public static func classCandidates(inNote note: String) -> [FootnoteClassCandidate] {
        clauses(of: note).compactMap { classCandidate(inClause: $0) }
    }

    /// The class candidate in ONE clause, or `nil` — the per-clause half of
    /// ``classCandidates(inNote:)``, factored out so the #1014 gap walker reads clauses through
    /// the identical rule rather than through a second implementation that could drift.
    static func classCandidate(inClause clause: String) -> FootnoteClassCandidate? {
        // The class is read with its mark and its initials joined and a qualifier printed both ways given as its
        // initials (``classReading(of:)``), and a class filed *in file* is read, and its serial tested, on the text from
        // the class on (L144). The candidate keeps the clause as printed. The class reader reads every text so since
        // version 80 (L159), and the reading is kept here for the anchor and the serial.
        // A class's dot is joined to the capitals the volume glosses after it first (``joiningGlossedQualifier(_:)``,
        // L159, the owner's answer 730), so the anchor finds the class and the class is read by its own extension.
        let reading = classReading(of: joiningGlossedQualifier(clause))
        // Where that reading gives no class with its serial, the clause is read again whole, its kept full stops ending
        // no sentence (``keepingStops(_:)``, L159, the owner's answer 737), and that class is taken only with its
        // serial: so a class the first reading gives with its serial is never moved, nor one the second gives without.
        // A Subject-Numeric designation printed with no serial is admitted so (decision 191), and is kept as read.
        var located = classLocation(inReading: reading)
        if located.map({ !$0.carriesSerial && !CollectionKeying.isSubjectNumericClass($0.key) }) ?? true {
            let whole = keepingStops(reading)
            if whole != reading, let again = classLocation(inReading: whole), again.carriesSerial {
                located = again
            }
        }
        guard let found = located else { return nil }
        let key = found.key
        let carriesSerial = found.carriesSerial
        let lowered = clause.lowercased()
        let evidence = FootnoteClassCandidate.Evidence(
            namesRepository: CollectionKeying.centralFilesAnchorSegment(in: clause) != nil,
            // The same label vocabulary `SourceNoteParser.strippingFileNumberLabel` strips —
            // matched on the whole clause rather than a leading segment, because in footnote
            // prose the label sits mid-sentence ("…transmitted in despatch 44, file No.
            // 711.684/11, not printed").
            namesFileNumber: lowered.contains("file no") || lowered.contains("file number"),
            // The class immediately followed by its serial, tested above.
            carriesSerial: carriesSerial)
        let refusal: String?
        if isAbsenceClaim(clause) {
            refusal = "absenceClaim"
        } else if namesAPublication(clause) {
            refusal = "publication"
        } else if namesTheCommissionsFile(clause, key: key) {
            refusal = "commissionFile"
        } else {
            refusal = nil
        }
        return FootnoteClassCandidate(
            classKey: key, clause: clause, evidence: evidence,
            isSubjectNumeric: CollectionKeying.isSubjectNumericClass(key),
            refusal: refusal)
    }

    /// The class one reading of a clause gives, and whether its serial follows it: the class reader's class, or the
    /// class filed *in file* where the reader reads none or one with no serial. ``classCandidate(inClause:)``'s
    /// reading, factored out so it reads the clause whole by the same rule (L159, the owner's answer 737).
    ///
    /// - Parameter reading: The clause as the class reader is given it.
    /// - Returns: The class and whether it stands before its serial, or `nil` when the reading gives no class.
    private static func classLocation(inReading reading: String) -> (key: String, carriesSerial: Bool)? {
        let read = SourceNoteParser.decimalClassLocation(inCitation: reading)
        // The class reader's class, and whether it stands before its serial: the class immediately followed by it,
        // matched on the punctuation-collapsed clause with the SAME helper `decimalClassLocation` applies before it
        // reads a key, so `501. BC Indonesia/1-2045` is tested in the spelling the key was derived from rather than the
        // printed one; and since index version 77 in any spelling the one spelling folds, since the key is that
        // spelling (`860c.01/198` for `860C.01`), and every class on the clause with its initials joined, as its key
        // was read.
        let readSerial = read.map { SourceNoteParser.printsClassBeforeSerial(reading, key: $0) }
        // A class filed *in file* is read, and its serial tested, on the text from the class on
        // (``textAfterInFile(_:)``), where the class reader reads none (L144) or, since version 80, where the class it
        // reads has no serial (L159, the owner's answer 730): *ALCO /M (50) 131, are in file 763.0221/11–750* opens
        // its clause on a minutes' number, which the class reader reads as a class with no item.
        let filedText = readSerial == true ? nil : textAfterInFile(reading)
        if let filedText, let filedKey = SourceNoteParser.decimalClassLocation(inCitation: filedText) {
            return (filedKey, SourceNoteParser.printsClassBeforeSerial(filedText, key: filedKey))
        }
        return read.map { ($0, readSerial ?? false) }
    }
}

// MARK: - FootnoteIbidGapWalker (#1014)

/// The cross-footnote state the #834 measurement deliberately lacked: what a bare `Ibid.`'s
/// referent is, for the decimal channel. Built as W-1's measurement instrument; **promoted to
/// the harvest's inheritance engine at W-1b** after the measurement validated it — the corpus
/// numbers below are the evidence the promotion rests on.
///
/// ## Why `classCandidates` cannot answer the question
/// `classCandidates(inNote:)` takes a **single note**, so it cannot see the preceding footnote
/// that ``FootnoteCitationScanner/ibidReach`` is measured against, and it requires a decimal
/// class **inside the clause**, so a bare `Ibid.` yields zero candidates and is structurally
/// invisible to it. `FootnoteCitationScanner`'s own `Ibid.` machinery carries lot/library units,
/// not class keys. This walker is the missing instrument: a document-ordered walk that arms on
/// class citations and asks, at every bare `Ibid.`, what the printed page's referent would be.
///
/// ## What "the printed page's referent" means here, and the one rule under it
/// `Ibid.` means *the source last cited* — whatever kind of source that was. So the state is a
/// single "last cited" slot that class candidates and lot/library citations **compete** for, in
/// clause order, exactly as they compete on the page:
///
/// - a bare `Ibid.` whose last-cited is a **lot or library** belongs to the existing channel
///   (which already inherits it) and is counted as such, never as a gap;
/// - one whose last-cited is a class candidate the shipped harvest rule **admits** is the gap;
/// - one whose last-cited is a class the rule **refuses** (subject-numeric, no serial, fails the
///   schedule, out of the shared vocabulary, inside an absence claim) inherits a key the harvest
///   would refuse directly — counted apart, because adding these to the gap would price a rule
///   nobody proposes.
///
/// The walker mirrors `FootnoteCitationScanner.scan`'s refusals: an absence clause arms nothing
/// but a class it *names* is recorded (with its `absenceClaim` refusal), a publication-refused
/// class clause sets the publication flag instead of arming, and a note with no citations whose
/// clauses named a publication **clears** the state (refusal 3). Two shadow states price the
/// constraints: one ignores publication clears (what refusal 3 costs), one ignores the reach cap
/// (what `ibidReach = 3` costs), and neither ever feeds the gap count.
///
/// ## Three callers, one rule
/// The admission rule is **injected** by the caller so this file does not import the schedule.
/// The W-1 measurement (`MEASURE_IBID_GAP=1`) classifies every bare `Ibid.`;
/// `ExternalCitationIndexRunner` and `IndexingPipeline` harvest ONLY the
/// ``Outcome/inheritsAdmittedClass(key:distance:chained:)`` observations, with the identical
/// verdict closure — so a row in the artifact, a row in `external_citations`, and a count in
/// the measurement report are the same walk over the same clauses. The walker also re-derives
/// the direct channel as it goes (``NoteResult/directAdmitted`` plus
/// ``NoteResult/directAdmittedInArchivalClauses``), and the generator makes their sum equalling
/// the direct pass FATAL rather than assumed — measured exact over 470,827 footnotes
/// (28,703 + 18 = 28,721) before the rule shipped.
///
/// ## What W-1 measured, for the record
/// 1,169 inheritances (4.1% of the direct channel), 380 keys, 113 volumes; 96.5% at distance
/// ≤ 1; the reach cap costs 5 admitted references and refusal 3 costs 86; the 1910–1945 band
/// gains 27 and pre-1910 zero. `ibidStandsAlone` did NOT change: the explicit
/// `Ibid., Central Files, 684A.86/8–956` form was already harvested (5,070 references),
/// because the class is in the clause. Full verdict:
/// `Planning/Completed/Ibid-Gap-Measurement-2026-08-27.md`.
///
/// Version history:
///   1.0 — Session 2026-08-27: #1014 W-1 (measurement instrument)
///   1.1 — Session 2026-08-27: #1014 W-1b — promoted to the harvest's inheritance engine
///   1.2 — 2026-11-26 (decision 191, index version 76): the shipped chain admits the
///          subject-numeric files of 1963–73 (``subjectNumericVerdict(_:)``), and an `Ibid.` that
///          names one under its referent's repository is harvested
///          (``Outcome/inheritsRepository(key:distance:)``, ``beginDocument(sourceNote:note:)``)
public struct FootnoteIbidGapWalker: Sendable {

    /// What a bare `Ibid.` clause turned out to refer to.
    public enum Outcome: Sendable, Equatable {
        /// The gap: the last-cited source is a class the shipped rule admits, within reach.
        /// `chained` when the state was re-armed by an earlier bare `Ibid.` in the same run.
        case inheritsAdmittedClass(key: String, distance: Int, chained: Bool)
        /// The last-cited source is a class the shipped rule refuses; `reason` is the refusal.
        case inheritsRefusedClass(key: String, reason: String, distance: Int)
        /// The last-cited source is a lot or library — the existing channel's inheritance.
        case lastCitedIsArchival
        /// The last-cited class is farther back than ``FootnoteCitationScanner/ibidReach``.
        case beyondReach(key: String, distance: Int, admitted: Bool)
        /// A publication citation cleared the state (refusal 3); without that clear, an
        /// in-reach class would have been inherited.
        case blockedByPublication(key: String, admitted: Bool)
        /// Nothing citable precedes it within this document.
        case noPriorCitation
        /// Not a bare `Ibid.`: one that names a subject-numeric file of its own (`Ibid., POL 15
        /// VIET S`), under the repository its referent named — an admitted central-file class
        /// `distance` notes back, or, `distance` `nil`, the document's own Central Files source
        /// note, when nothing in the document precedes it (decision 191, the owner's choice).
        /// Measured: 605 within reach, 1,174 from the source note. Harvested, inherited.
        case inheritsRepository(key: String, distance: Int?)
    }

    /// One bare `Ibid.` clause, classified.
    public struct Observation: Sendable, Equatable {
        /// The verdict.
        public let outcome: Outcome
        /// The bare `Ibid.` clause, verbatim.
        public let ibidClause: String
        /// The clause that armed the state, verbatim — empty for ``Outcome/noPriorCitation``.
        public let armingClause: String
    }

    /// What one note contributed: its bare-`Ibid.` observations plus the counters the report
    /// needs from the direct channel.
    public struct NoteResult: Sendable {
        /// The bare `Ibid.` clauses, classified, in clause order.
        public var observations: [Observation] = []
        /// Class candidates in this note the injected rule ADMITS — the shipped channel's own
        /// count, re-derived for parity.
        public var directAdmitted = 0
        /// Clauses that are an `Ibid.` NOT standing alone but carrying an admitted class of
        /// their own (`Ibid., Central Files, 684A.86/8–956`) — already harvested; context for
        /// the `ibidStandsAlone` question #1014 step 2 has to decide.
        public var explicitIbidAdmitted = 0
        /// Clauses carrying BOTH an archival anchor and a class candidate — a rule would have
        /// to choose, so they are disclosed rather than silently resolved.
        public var ambiguousClauses = 0
        /// Admitted candidates inside clauses an archival anchor won. The runner counts these in
        /// `decimalReferences` (its two passes are independent) while this walk gives the clause
        /// to the archival citation — so the parity claim is `directAdmitted` PLUS this.
        public var directAdmittedInArchivalClauses = 0
    }

    /// What the last-cited slot holds.
    private enum LastCited: Sendable {
        case classCandidate(FootnoteClassCandidate, ordinal: Int, chained: Bool)
        case archival(ordinal: Int)
    }

    /// The shipped harvest rule, injected as a VERDICT: `nil` when the rule admits the
    /// candidate, else the first failing guard's name in the runner's own guard order
    /// (`absenceClaim` / `publication` / `subjectNumeric` / `noSerial` / `notComposing` /
    /// `notInVocabulary`). A closure rather than an import, so this file stays free of the
    /// schedule; see the type note.
    private let admissionVerdict: @Sendable (FootnoteClassCandidate) -> String?

    private var lastCited: LastCited?
    /// Shadow: never cleared by a publication note. Prices refusal 3.
    private var shadowClass: (candidate: FootnoteClassCandidate, ordinal: Int,
                              clearedByPublication: Bool)?
    private var ordinal = -1
    /// Whether the document's own source note cites the Department's Central Files (decision 191).
    private var sourceNoteIsCentralFiles = false
    /// Whether anything in this document has been cited or armed yet.
    private var citedInDocument = false

    /// Creates a walker with the caller's admission rule.
    public init(admissionVerdict: @escaping @Sendable (FootnoteClassCandidate) -> String?) {
        self.admissionVerdict = admissionVerdict
    }

    /// The SHIPPED admission chain, guard for guard in the runner's own order, with the schedule
    /// test injected — the one definition all three callers build their verdict from
    /// (`ExternalCitationIndexRunner`, `IndexingPipeline`, `IbidGapMeasurement`). The chain
    /// living in three modules was exactly the drift the walker exists to prevent.
    ///
    /// - Parameter composes: Whether a key composes under the schedules the caller reads — the one
    ///   guard whose data (the bundled labels artifact) this package deliberately does not read. The
    ///   app's index reads all three since version 79 (the owner's answer 701).
    public static func shippedAdmissionVerdict(
        composes: @escaping @Sendable (String) -> Bool
    ) -> @Sendable (FootnoteClassCandidate) -> String? {
        { candidate in
            if let refusal = candidate.refusal { return refusal }
            if candidate.isSubjectNumeric { return subjectNumericVerdict(candidate) }
            if !candidate.evidence.carriesSerial { return "noSerial" }
            if !composes(candidate.classKey) { return "notComposing" }
            if SourceNoteParser.decimalClassKey(candidate.classKey) == nil {
                return "notInVocabulary"
            }
            return nil
        }
    }

    /// The subject-numeric half of the shipped chain (decision 191, index version 76): `nil` when
    /// a Subject-Numeric designator of 1963–73 is admitted, else why not.
    ///
    /// Read bare, these designators were 87.2% out of vocabulary (#784), so the rule is
    /// anchor-first: the clause names the Department's Central Files (`Central Files 1964–66, POL
    /// 27 VIET S`), or its repository is inherited (``Outcome/inheritsRepository(key:distance:)``);
    /// not the White House Central Files, a library's collection whose codes can share a category;
    /// not the Central Foreign Policy File alone, which `centralFilesAnchorSegment` also answers to;
    /// a lead the source-note grammar reads a designation by (`CollectionKeying
    /// .subjectNumericLead(ofCandidate:)`: a category of the two handbooks, ``ParsedSourceNote/
    /// subjectNumericCategories``, or one of the seven organization leads); and a key the shared
    /// vocabulary holds. Measured before the rule over the catalogue's body footnotes: 4,409 clauses
    /// with the phrase and a handbook category, 40 of 40 read a real citation, and 155 more with
    /// another lead, most of them an organization's (`UN 6 CHICOM`, `NATO 3`, `AID 9 PAK`), which
    /// the source-note grammar reads as it reads a category. Before version 76 every
    /// subject-numeric candidate was refused here, as `subjectNumeric`.
    ///
    /// - Parameter candidate: A subject-numeric class candidate.
    /// - Returns: `nil`, or `subjectNumeric` (no repository named), `subjectNumericWhiteHouse`,
    ///   `subjectNumericForeignPolicyFile`, `subjectNumericOutOfVocabulary`, `notInVocabulary`.
    public static func subjectNumericVerdict(_ candidate: FootnoteClassCandidate) -> String? {
        let clause = candidate.clause
        guard candidate.evidence.namesRepository else { return "subjectNumeric" }
        if FootnoteCitationScanner.matches(FootnoteCitationScanner.whiteHouseCentralFilesRegex, clause) {
            return "subjectNumericWhiteHouse"
        }
        if FootnoteCitationScanner.matches(FootnoteCitationScanner.centralForeignPolicyFileRegex, clause),
           !FootnoteCitationScanner.matches(FootnoteCitationScanner.centralFilesPhraseRegex, clause) {
            return "subjectNumericForeignPolicyFile"
        }
        // The lead the source-note grammar reads a designation by, so a file it reads in a source
        // note is read in a footnote too: a handbook category, or one of the seven organization
        // leads (`UN 6 CHICOM`, `NATO 3 FR`).
        guard CollectionKeying.subjectNumericLead(ofCandidate: candidate.classKey) != nil else {
            return "subjectNumericOutOfVocabulary"
        }
        if SourceNoteParser.decimalClassKey(candidate.classKey) == nil { return "notInVocabulary" }
        return nil
    }

    /// Whether the injected rule admits `candidate`.
    private func isAdmitted(_ candidate: FootnoteClassCandidate) -> Bool {
        admissionVerdict(candidate) == nil
    }

    /// Resets the state at a document boundary. Deliberately seeds nothing from the document's
    /// own source note — `FootnoteCitationScanner`'s refusal 4, for the same reason.
    public mutating func beginDocument() {
        lastCited = nil
        shadowClass = nil
        ordinal = -1
        sourceNoteIsCentralFiles = false
        citedInDocument = false
    }

    /// Resets the state at a document boundary, knowing the document's own source note.
    ///
    /// The note seeds one thing (decision 191): an `Ibid.` naming a subject-numeric file of its own,
    /// first in the document, when the note cites the Department's Central Files
    /// (`CollectionKeying.centralFilesForm(parsed:note:)`, either form). A bare `Ibid.` still
    /// inherits nothing from it.
    ///
    /// - Parameters:
    ///   - sourceNote: The document's parsed source note, or `nil`.
    ///   - note: Its text, which the form is read from too.
    public mutating func beginDocument(sourceNote: ParsedSourceNote?, note: String?) {
        beginDocument()
        if let sourceNote, let note {
            sourceNoteIsCentralFiles = CollectionKeying.centralFilesForm(parsed: sourceNote, note: note) != nil
        }
    }

    /// Walks one **body** footnote in document order.
    public mutating func scan(note: String) -> NoteResult {
        ordinal += 1
        var result = NoteResult()
        var sawPublicationClause = false
        var citedInThisNote = false

        for clause in FootnoteCitationScanner.clauses(of: note) {
            let candidate = FootnoteCitationScanner.classCandidate(inClause: clause)

            if FootnoteCitationScanner.isAbsenceClaim(clause) {
                // Parity with `scan`: an absence clause yields no citation. But a class it NAMES
                // is still the page's last-mentioned file, so it arms — carrying its
                // `absenceClaim` refusal, which keeps it out of the gap count.
                if let candidate {
                    arm(candidate, chained: false)
                    citedInThisNote = true
                }
                continue
            }

            let archival = FootnoteCitationScanner.citations(inClause: clause)
            if !archival.isEmpty, candidate != nil { result.ambiguousClauses += 1 }
            if !archival.isEmpty {
                // The existing channel's territory wins the slot, matching how
                // `FootnoteCitationScanner` would set `lastArchival` from this clause.
                if let candidate, isAdmitted(candidate) {
                    result.directAdmittedInArchivalClauses += 1
                }
                lastCited = .archival(ordinal: ordinal)
                citedInThisNote = true
                citedInDocument = true
                continue
            }

            if let candidate {
                if isAdmitted(candidate) { result.directAdmitted += 1 }
                let bareIbid = FootnoteCitationScanner.isIbidClause(clause)
                    && FootnoteCitationScanner.ibidStandsAlone(clause)
                // Decision 191: `Ibid., POL 15 VIET S` names a file of its own under the
                // repository its referent named, which makes it a citation of the Central Files.
                if !bareIbid, FootnoteCitationScanner.isIbidClause(clause), !isAdmitted(candidate),
                   let named = repositoryInherited(candidate), let context = centralFilesContext() {
                    result.observations.append(Observation(
                        outcome: .inheritsRepository(key: named.classKey, distance: context.distance),
                        ibidClause: clause, armingClause: context.armingClause))
                    arm(named, chained: false)
                    citedInThisNote = true
                    continue
                }
                if !bareIbid {
                    if FootnoteCitationScanner.isIbidClause(clause), isAdmitted(candidate) {
                        result.explicitIbidAdmitted += 1
                    }
                    if candidate.refusal == "publication" {
                        // The clause is a publication citation that happens to contain a
                        // class-shaped number; the page's referent is the publication.
                        sawPublicationClause = true
                    } else {
                        arm(candidate, chained: false)
                        citedInThisNote = true
                    }
                    continue
                }
                // A clause can be BOTH a bare `Ibid.` and yield a candidate only if the key was
                // read from the box/date tail `ibidStandsAlone` strips — treat it as the bare
                // `Ibid.` it is and fall through.
            }

            // BEFORE the bare-`Ibid.` classification, exactly as `scan` tests publications
            // before `inheritedCitation`: a clause that names a publication and trails off in
            // `…and ibid` is citing the publication again, and the first corpus run classified
            // two of them as class inheritances — found by reading the sample file, the same
            // way both lot/library `Ibid.` defects were found.
            if FootnoteCitationScanner.namesAPublication(clause) {
                sawPublicationClause = true
                continue
            }

            if FootnoteCitationScanner.isIbidClause(clause),
               FootnoteCitationScanner.ibidStandsAlone(clause) {
                let observation = classify(ibidClause: clause)
                result.observations.append(observation)
                // The page's referent chains: a second `Ibid.` refers to what the first one
                // did. Mirrors the scanner re-arming `lastArchival` from an inherited citation.
                if case .inheritsAdmittedClass = observation.outcome,
                   case .classCandidate(let candidate, _, _) = lastCited {
                    arm(candidate, chained: true)
                    citedInThisNote = true
                } else if case .inheritsRefusedClass = observation.outcome,
                          case .classCandidate(let candidate, _, _) = lastCited {
                    arm(candidate, chained: true)
                    citedInThisNote = true
                } else if case .lastCitedIsArchival = observation.outcome {
                    lastCited = .archival(ordinal: ordinal)
                    citedInThisNote = true
                }
                continue
            }
        }

        // Refusal 3, per note, exactly as `FootnoteCitationScanner.scan` applies it: a note
        // whose only citation was to a publication invalidates the state. The shadow remembers.
        if !citedInThisNote, sawPublicationClause {
            lastCited = nil
            if var shadow = shadowClass {
                shadow.clearedByPublication = true
                shadowClass = shadow
            }
        }
        return result
    }

    /// Arms both the live slot and the shadow.
    private mutating func arm(_ candidate: FootnoteClassCandidate, chained: Bool) {
        lastCited = .classCandidate(candidate, ordinal: ordinal, chained: chained)
        shadowClass = (candidate, ordinal, false)
        citedInDocument = true
    }

    /// `candidate` read with the repository its `Ibid.` inherits, when that reading is admitted: a
    /// subject-numeric designator whose clause names no repository of its own (decision 191).
    private func repositoryInherited(_ candidate: FootnoteClassCandidate) -> FootnoteClassCandidate? {
        guard candidate.isSubjectNumeric, candidate.refusal == nil,
              !candidate.evidence.namesRepository else { return nil }
        let named = FootnoteClassCandidate(
            classKey: candidate.classKey, clause: candidate.clause,
            evidence: FootnoteClassCandidate.Evidence(
                namesRepository: true, namesFileNumber: candidate.evidence.namesFileNumber,
                carriesSerial: candidate.evidence.carriesSerial),
            isSubjectNumeric: true, refusal: nil)
        return isAdmitted(named) ? named : nil
    }

    /// Where an `Ibid.` naming a file of its own finds the Central Files (decision 191): an
    /// admitted central-file class within ``FootnoteCitationScanner/ibidReach`` notes, or, when
    /// nothing in the document precedes it, the document's own Central Files source note. `nil`
    /// otherwise — after a lot, a library or the Central Foreign Policy File among them.
    private func centralFilesContext() -> (distance: Int?, armingClause: String)? {
        if case .classCandidate(let previous, let armedOrdinal, _) = lastCited, isAdmitted(previous),
           ordinal - armedOrdinal <= FootnoteCitationScanner.ibidReach {
            return (ordinal - armedOrdinal, previous.clause)
        }
        if lastCited == nil, !citedInDocument, sourceNoteIsCentralFiles {
            return (nil, "")
        }
        return nil
    }

    /// Classifies one bare `Ibid.` against the state.
    private func classify(ibidClause clause: String) -> Observation {
        switch lastCited {
        case .archival:
            return Observation(outcome: .lastCitedIsArchival, ibidClause: clause,
                               armingClause: "")
        case .classCandidate(let candidate, let armedOrdinal, let chained):
            let distance = ordinal - armedOrdinal
            let admitted = isAdmitted(candidate)
            if distance > FootnoteCitationScanner.ibidReach {
                return Observation(
                    outcome: .beyondReach(key: candidate.classKey, distance: distance,
                                          admitted: admitted),
                    ibidClause: clause, armingClause: candidate.clause)
            }
            if admitted {
                return Observation(
                    outcome: .inheritsAdmittedClass(key: candidate.classKey, distance: distance,
                                                    chained: chained),
                    ibidClause: clause, armingClause: candidate.clause)
            }
            return Observation(
                outcome: .inheritsRefusedClass(key: candidate.classKey,
                                               reason: admissionVerdict(candidate)
                                                   ?? "notAdmitted",
                                               distance: distance),
                ibidClause: clause, armingClause: candidate.clause)
        case nil:
            if let shadow = shadowClass, shadow.clearedByPublication,
               ordinal - shadow.ordinal <= FootnoteCitationScanner.ibidReach {
                return Observation(
                    outcome: .blockedByPublication(key: shadow.candidate.classKey,
                                                   admitted: isAdmitted(shadow.candidate)),
                    ibidClause: clause, armingClause: shadow.candidate.clause)
            }
            return Observation(outcome: .noPriorCitation, ibidClause: clause, armingClause: "")
        }
    }

}
