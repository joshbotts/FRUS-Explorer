// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - CollectionSelectedPassages

/// The fourth text depth (L46; the Collections design's §8.1, candidate 1): a document prints the passages chosen from
/// it, in the document's order, under the volume's heading and dateline, with *Left out of this collection.* where its
/// text is left out. It is what a course reader does most: abridge.
///
/// **One cut, in the kit** (the third review's J29). The assembly places each passage in the document's text as it is
/// now (``resolve(highlights:selectedHighlightIds:imported:model:bodyText:)``) and cuts the document's render model to
/// what prints (``cut(_:passages:)``): its heading and its dateline, the passages' nodes as the volume prints them, the
/// sign between, and the notes those call. The web page, the PDF and Word draw that model through the one path each has
/// for a document's text, so no exporter decides what an abridged document prints.
///
/// The owner's eight answers for L46 (Wave 6 prep, 2026-11-27, its §2; the plan of record's record of L46 numbers them as
/// decisions), each where it is kept:
/// 1. **The sign** is words, in italics on a line of their own (``omissionSign``): read aloud as words, and found in no
///    volume, where `* * *`, an ellipsis and `[omission]` are each the editors' mark of an era. Where the words it stands
///    for held one of those marks, the mark prints under it, on a line of its own, as the volume prints it (L70; decision
///    303; ``OmissionMarks``), and a mark left out with no words prints where the volume prints it, with no sign.
/// 2. **The dateline always prints**, above the first passage, as the volume prints it: the one the kit's one reading
///    takes (`DocumentHeadingReading`), the first at the top level or in an opener, else the first in a closer.
/// 3. **A document with no passage prints its heading only**, as at Index depth, and its row and the Note on the Text say
///    so (``Resolution/printsHeadingOnly``).
/// 4. **A stale highlight prints where its stored words are found** in the text as it is now (`HighlightReanchor`), and
///    is otherwise left out and said (``Placement/notFound``).
/// 5. **Every scope offers the depth**, as it does the other three.
/// 6. **The passages are the document's chosen highlights**, none chosen meaning all (`selectedHighlightIds`); *Highlights
///    in body* says only whether they are drawn in their colours.
/// 7. **Its footnotes are those its passages call**, with the volume's own numbers, under the two switches as ever, and
///    the source note by the design's §3.5 rule.
/// 8. **A passage that came with a collection file is kept on its entry** (``entryText(keeping:)``) and prints until the
///    recipient chooses highlights for that document, each first found in the text and put to the excerpt check
///    (`ExcerptVerifier`).
///
/// Version history:
///   1.0 — L46: initial implementation
///   1.1 — L70: the editors' marks of omission (``OmissionMarks``): the cut keeps beside the sign a mark the words it
///          leaves out held, and prints a mark left out with no words where the volume prints it
///   1.2 — L74: the cut prints with the head a call to a source note after the heading or inside an opener, so the note
///          prints as at Full depth
///   1.3 — L113 (#2090): ``Resolution/leftOut``, the passages left out, so a document's settings mark which
///   1.4 — L134 (#2217): "none chosen" in an entry that keeps a collection file's passages prints those, as an empty
///          selection does (``choosesNoHighlight(_:)``), and unchecking the last highlight there writes the empty
///          selection (``selection(afterSetting:included:in:highlightIds:keepsFilePassages:)``)
///   1.5 — L173: words of the book's own that a volume's file tags as a source note (`.printedMark`), such as
///          "[Extract.]", print with the head where they stand beside it, and otherwise with the text they head
public enum CollectionSelectedPassages {

    // MARK: The sign (answer 1)

    /// The words that stand where a document's text is left out: between two passages, and before the first or after the
    /// last where text is left out. The owner's choice for L46 (Wave 6 prep, its §2), over *Omitted by the compiler.* and
    /// a sign (⁂ or ◆): words, which a screen reader reads as words, and which no volume prints.
    public static var omissionSign: String {
        String(localized: "collection.passages.omission", defaultValue: "Left out of this collection.")
    }

    /// The sign as a node of the cut: a paragraph of its words in italics, so that each format draws it on a line of its
    /// own as it draws a paragraph of the volume's. It is flat text of the cut, and only of the cut: the highlights the cut
    /// draws are placed in its own text (``Cut/highlights(_:)``), so none falls on the sign.
    public static var omissionNode: FRUSRenderNode {
        .paragraph([.italicText([.plainText(omissionSign)])])
    }

    /// The sign with the editors' marks of omission the words it stands for held (L70; the plan of record's decision 303):
    /// the sign, then the marks on a line of their own under it, in the volume's type and as the volume prints them, so
    /// that a reader of the abridged document sees that the volume marks an omission there too, and a screen reader reads
    /// the sign and then the volume's text. A line of their own, not the sign's: the volumes' commonest mark from 1925 to
    /// 1991 is a row of periods, which after the sign's last word would read as the sign's own. Like the sign, the marks
    /// are flat text of the cut alone, so no highlight falls on one. With none, the sign alone.
    ///
    /// - Parameter marks: The marks, as the volume prints them, in the document's order.
    /// - Returns: The sign's paragraph, then the marks'.
    static func omissionNodes(keeping marks: [String]) -> [FRUSRenderNode] {
        marks.isEmpty ? [omissionNode] : [omissionNode, .paragraph([.plainText(marks.joined(separator: " "))])]
    }

    // MARK: The editors' marks of omission (L70)

    /// The forms of an editors' mark of omission a volume's text holds (L70; the plan of record's decision 303), which the
    /// cut keeps beside the sign where the text it leaves out held one. Which forms are marks depends on the year the
    /// volume was published (``init(volumePublishedIn:)``), as the volumes' own accounts of their method say; measured over
    /// the 553 catalogue volumes at corpus `216cdb764`, each document's own text, its notes left out.
    ///
    /// Version history:
    ///   1.0 — L70: initial implementation
    public struct OmissionMarks: OptionSet, Sendable, Hashable {
        /// The forms, a bit each.
        public let rawValue: Int

        /// Creates the forms `rawValue` names.
        public init(rawValue: Int) { self.rawValue = rawValue }

        /// A row of three or more asterisks, spaced or not: a centred paragraph of its own, or inline at a sentence's end.
        /// The editors' mark before Secretary Kellogg's order of 1925 (`Editors-Annotations-Followups-2026-11-08.md`, Lane
        /// 0b): 8,800 runs in 4,880 documents, in all 84 volumes published before 1925.
        public static let asteriskRows = OmissionMarks(rawValue: 1 << 0)

        /// An ellipsis: three or four periods, spaced or not, or the character, inside a line; or a row of periods that is
        /// a paragraph of its own, the "seven periods spread across the page" that "identify excisions of an entire
        /// paragraph or more" (`frus1955-57v16`, 1990). The mark from the 1925 order to the 1991 statute, the editors' cut
        /// or a reviewer's redaction, which the text does not tell apart. Not one that the first note called after it in
        /// its paragraph says is the source's (*Ellipsis in the source text.*), nor a run of five or more periods inside a
        /// line, which is a form's blank or a table's leader.
        public static let ellipses = OmissionMarks(rawValue: 1 << 1)

        /// A bracket that names an omission: *[omission]*, *[apparent omission]*, *[omission in the original]*, *[omission
        /// in transcript]*, in every year. Most are the editors' remark on a gap in the original as received rather than
        /// their own cut (Lane 1), so nothing the app says calls one theirs.
        public static let omissionBrackets = OmissionMarks(rawValue: 1 << 2)

        /// The forms a volume published in `year` prints as its marks of an omission, by the volumes' own practice:
        /// - **before 1925,** the rows of asterisks and the brackets: an ellipsis there is the source's own (187, most in a
        ///   French pleading and a radio code book's blanks);
        /// - **from 1925 to 1991,** all three: the ellipsis is the mark, and the rows of asterisks are those of the volumes
        ///   that print the years before the order (`frus1916`, published 1925);
        /// - **from 1992,** the brackets alone: the volumes print their omissions in brackets and say that "all ellipses and
        ///   brackets that appear in the source text are so identified by footnotes" (`frus1958-60v13`, 1992), then that
        ///   "all ellipses are in the original documents" (from 2013), and their asterisks are the sources' too;
        /// - **in a year not known,** the brackets alone, the one form that is a mark in every year.
        ///
        /// - Parameter year: The year the volume was published, or `nil`.
        public init(volumePublishedIn year: Int?) {
            switch year {
            case .some(..<1925): self = [.asteriskRows, .omissionBrackets]
            case .some(...1991): self = [.asteriskRows, .ellipses, .omissionBrackets]
            default: self = .omissionBrackets
            }
        }
    }

    /// An editors' mark of omission in a document's flat text: where it is, what it prints, and its form.
    struct Mark: Equatable, Sendable {
        /// Its range of the document's flat text, in UTF-16 code units.
        let range: Range<Int>
        /// Its characters, as the volume prints them.
        let text: String
        /// Its form, one of ``OmissionMarks``'s.
        let form: OmissionMarks
    }

    /// A run of three or more asterisks, spaced or not.
    private static let asteriskRowRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: "\\*(?:[ \\t\\u00A0\\u2002\\u2003\\u2009]*\\*){2,}")
    /// A paragraph that is a row of three or more periods and nothing else, the row in its first group.
    private static let periodRowRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: "^\\s*(\\.(?:[ \\t\\u00A0\\u2009]*\\.){2,})\\s*$")
    /// An ellipsis inside a line: the character, a period after it or not; or three or four periods, spaced or not, that
    /// no other period runs on from or into.
    private static let ellipsisRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: "\\u2026+(?:[ \\u00A0]?\\.)?|(?<![.\\u2026][ \\u00A0\\u2009]?)\\.(?:[ \\u00A0\\u2009]?\\.){2,3}(?![ \\u00A0\\u2009]?\\.)")
    /// A bracket that names an omission: the word first, or after *apparent*, *possible*, *probable* or *obvious*, with at
    /// most eighty characters after it, so a longer remark that names one (*[The omission concerns …]*) is not one.
    private static let omissionBracketRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: "\\[\\s*(?:(?:apparent|possible|probable|obvious)\\s+)?omission\\b[^\\[\\]]{0,80}\\]",
        options: [.caseInsensitive])
    /// A note that says an ellipsis is the source's: *Ellipsis in the source text.*, *Ellipses in the original.*, *All
    /// ellipses in the source text.*
    private static let sourceEllipsisNoteRegex: NSRegularExpression? = try? NSRegularExpression(
        pattern: "\\bellips[ie]s\\b[^.]{0,60}\\b(?:in|appear in|are in|is in)\\s+(?:the\\s+)?(?:source|original)",
        options: [.caseInsensitive])

    /// The editors' marks of `forms` in `model`'s text, in the document's order. Each is read inside one block of the flat
    /// text (`buildFlatTextBlocks(from:)`, whose blocks join to it), so that no mark joins the end of one paragraph to the
    /// start of the next.
    ///
    /// - Parameters:
    ///   - model: The document's render model.
    ///   - forms: The forms its volume prints as marks (``OmissionMarks/init(volumePublishedIn:)``).
    /// - Returns: Its marks, in order.
    static func marks(in model: FRUSDocumentRenderModel, forms: OmissionMarks) -> [Mark] {
        guard !forms.isEmpty else { return [] }
        let calls = forms.contains(.ellipses) ? sourceEllipsisCalls(in: model) : []
        var found: [Mark] = []
        var offset = 0
        for block in buildFlatTextBlocks(from: model) {
            let text = block as NSString
            let whole = NSRange(location: 0, length: text.length)
            let end = offset + text.length
            func mark(_ range: NSRange, _ form: OmissionMarks) -> Mark {
                Mark(range: offset + range.location..<offset + NSMaxRange(range), text: text.substring(with: range),
                     form: form)
            }
            if forms.contains(.asteriskRows) {
                found += (asteriskRowRegex?.matches(in: block, range: whole) ?? []).map { mark($0.range, .asteriskRows) }
            }
            if forms.contains(.ellipses) {
                if let row = periodRowRegex?.firstMatch(in: block, range: whole) {
                    found.append(mark(row.range(at: 1), .ellipses))
                } else {
                    for match in ellipsisRegex?.matches(in: block, range: whole) ?? [] {
                        // The first call after it in its paragraph, where one is, to a note that says the ellipsis is the
                        // source's: then it is not the volume's mark.
                        let after = offset + NSMaxRange(match.range)
                        if calls.first(where: { $0.position >= after && $0.position <= end })?.saysSource == true { continue }
                        found.append(mark(match.range, .ellipses))
                    }
                }
            }
            if forms.contains(.omissionBrackets) {
                found += (omissionBracketRegex?.matches(in: block, range: whole) ?? [])
                    .map { mark($0.range, .omissionBrackets) }
            }
            offset = end
        }
        return found.sorted { $0.range.lowerBound < $1.range.lowerBound }
    }

    /// A call to a note in a document's flat text: where it stands, and whether its note says an ellipsis is the source's.
    private struct Call {
        /// Its place in the flat text, in UTF-16 code units.
        let position: Int
        /// Whether its note says an ellipsis is the source's (``sourceEllipsisNoteRegex``).
        let saysSource: Bool
    }

    /// The calls to notes in `model`'s body, in order and at their places in its flat text, where a note of it says an
    /// ellipsis is the source's; none where no note says so. The walk is `buildFlatText(from:)`'s, so a call in a list's
    /// label, a table's caption or words of the book's own, which are not flat text, is not read.
    private static func sourceEllipsisCalls(in model: FRUSDocumentRenderModel) -> [Call] {
        var sourceKeys: Set<String> = []
        for note in model.footnotes {
            guard case .footnoteBody(let id, _, _, let seq, _, let children) = note else { continue }
            let text = flatText(of: children)
            if sourceEllipsisNoteRegex?.firstMatch(in: text, range: NSRange(location: 0, length: (text as NSString).length))
                != nil {
                sourceKeys.insert(FRUSRenderNode.footnoteDOMKey(id: id, sequentialNumber: seq))
            }
        }
        guard !sourceKeys.isEmpty else { return [] }
        var calls: [Call] = []
        var position = 0
        func walk(_ nodes: [FRUSRenderNode]) {
            for node in nodes {
                switch node {
                case .plainText(let text), .formulaText(let text):
                    position += text.utf16.count
                case .lineBreak:
                    position += 1
                case .footnoteMarker(let id, _, let seq, _):
                    let key = FRUSRenderNode.footnoteDOMKey(id: id, sequentialNumber: seq)
                    calls.append(Call(position: position, saysSource: sourceKeys.contains(key)))
                case .tableBlock(_, let rows):
                    rows.forEach { $0.forEach { walk($0.children) } }
                case .listBlock(_, _, let items, _):
                    items.forEach { walk($0.children) }
                case .figureBlock, .elementSpace, .pageBreak, .printedMark:
                    break
                default:
                    walk(children(of: node))
                }
            }
        }
        walk(model.bodyNodes)
        return calls
    }

    // MARK: None chosen (answer 3)

    /// The selection that chooses none of a document's highlights, so that the document prints its heading only at this
    /// depth (answer 3: "a document with no highlight, or none of those chosen for it").
    ///
    /// An empty `selectedHighlightIds` means every highlight (A8), and the inspector wrote "none" as *Highlights in body*
    /// off. At this depth the switch says only whether the passages are drawn in their colours (answer 6), so the
    /// inspector writes "none" as this id instead, which no highlight has: `UUID()` never makes it. Every reader of the
    /// selection, 1.0's included, finds no highlight by it, so at Full depth it draws none.
    public static let noneChosen = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0))

    // MARK: A passage

    /// One passage: words of a document, where they were in its flat text, against which rendering of it, and their
    /// colour. A highlight gives one (``init(_:)``); a collection file carries them as text (`FRUSCollectionFile.Entry`'s
    /// `passages`), and an import keeps them on the entry (``entryText(keeping:)``).
    ///
    /// Version history:
    ///   1.0 — L46: initial implementation
    public struct Passage: Codable, Sendable, Equatable, Hashable {
        /// The words, as a highlight stores them (`selectedText`): `flatTextExcerpt`'s form, or the raw slice of a
        /// highlight made before 2026-07-03. Empty for a highlight made before Session 131, which stored none.
        public var text: String
        /// Where the words began in the document's flat text, in UTF-16 code units, or `nil`.
        public var start: Int?
        /// Where they ended, exclusive, or `nil`.
        public var end: Int?
        /// The `renderingVersion` of the text the offsets were taken in, or `nil`.
        public var renderingVersion: String?
        /// The highlight's colour (`HighlightColor`'s raw value), or `nil`.
        public var colorTag: String?

        /// Creates a passage.
        public init(text: String, start: Int? = nil, end: Int? = nil, renderingVersion: String? = nil,
                    colorTag: String? = nil) {
            self.text = text
            self.start = start
            self.end = end
            self.renderingVersion = renderingVersion
            self.colorTag = colorTag
        }

        /// The passage a highlight gives: its words, its offsets, its version and its colour.
        public init(_ highlight: DocumentHighlightExport) {
            self.init(text: highlight.selectedText, start: highlight.startOffset, end: highlight.endOffset,
                      renderingVersion: highlight.renderingVersion, colorTag: highlight.colorTag)
        }

        /// Its colour, as `DocumentHighlight.color` reads one: gray for a tag this version doesn't know. A passage that
        /// names none is yellow.
        public var color: HighlightColor { colorTag.map(HighlightColor.init(stored:)) ?? .yellow }
    }

    // MARK: The passages kept on an entry (answer 8)

    /// How a document entry's `text` keeps the passages an import brought: a document entry leaves `text` empty by rule
    /// (`Collection.swift`'s `text`), and every build since 1.0 reads it on headings, note blocks and excerpts alone, so
    /// the field CloudKit already holds keeps them and nothing is promoted.
    private struct Kept: Codable {
        /// The passages, in the file's order.
        var importedPassages: [Passage]
    }

    /// The passages a collection file brought for a document, as its entry keeps them in `text`; `nil` for none.
    ///
    /// - Parameter passages: The file's passages for the document.
    /// - Returns: The entry's `text`: a JSON object naming them, its keys sorted.
    public static func entryText(keeping passages: [Passage]) -> String? {
        guard !passages.isEmpty else { return nil }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return (try? encoder.encode(Kept(importedPassages: passages))).map { String(decoding: $0, as: UTF8.self) }
    }

    /// The passages a document entry keeps from a collection file, read from its `text`; `nil` where it keeps none.
    ///
    /// - Parameter text: A document entry's `text`.
    /// - Returns: The passages, or `nil`.
    public static func importedPassages(inEntryText text: String?) -> [Passage]? {
        guard let text, text.hasPrefix("{"),
              let kept = try? JSONDecoder().decode(Kept.self, from: Data(text.utf8)),
              !kept.importedPassages.isEmpty else { return nil }
        return kept.importedPassages
    }

    // MARK: Which passages a document offers (answers 6 and 8)

    /// Where a document's passages come from.
    public enum Origin: String, Sendable, Equatable {
        /// The highlights chosen for the document in its settings (`selectedHighlightIds`).
        case chosenHighlights
        /// The passages a collection file brought, kept on the entry until highlights are chosen (answer 8).
        case collectionFile
        /// Every highlight of the document, none being chosen (answer 6).
        case allHighlights
    }

    /// The passages a document entry prints from, before any is placed: the highlights chosen for it; else, where none is
    /// chosen, the passages a collection file brought (answer 8); else every highlight it has (answer 6).
    ///
    /// "None chosen" (``noneChosen``) chooses none (decision 281), unless the entry keeps a file's passages, which print
    /// then as they do for an empty selection (#2217, L134): the document's settings say the file's passages print again
    /// when no passage of the reader's is selected, and 1.1 wrote "none chosen" when the last was unchecked.
    ///
    /// - Parameters:
    ///   - highlights: The document's highlights.
    ///   - selectedHighlightIds: The entry's selection: empty for every highlight, ``noneChosen`` for none.
    ///   - imported: The passages the entry keeps from a collection file, or `nil`.
    /// - Returns: The passages, in the document's order, and where they came from.
    public static func candidates(highlights: [DocumentHighlightExport], selectedHighlightIds: [UUID],
                                  imported: [Passage]?) -> (passages: [Passage], origin: Origin) {
        let ordered = highlights.sorted { ($0.startOffset, $0.endOffset) < ($1.startOffset, $1.endOffset) }
        if !choosesNoHighlight(selectedHighlightIds) {
            let chosen = Set(selectedHighlightIds)
            return (ordered.filter { chosen.contains($0.id) }.map(Passage.init), .chosenHighlights)
        }
        if let imported, !imported.isEmpty { return (imported, .collectionFile) }
        if !selectedHighlightIds.isEmpty { return ([], .chosenHighlights) }
        return (ordered.map(Passage.init), .allHighlights)
    }

    /// Whether a selection names none of the document's highlights: it is empty, which means every highlight (answer 6),
    /// or it is ``noneChosen``. Where the entry keeps a collection file's passages, those print for either (answer 8;
    /// #2217, L134).
    ///
    /// - Parameter selectedHighlightIds: An entry's selection.
    /// - Returns: Whether it names no highlight.
    public static func choosesNoHighlight(_ selectedHighlightIds: [UUID]) -> Bool {
        selectedHighlightIds.allSatisfy { $0 == noneChosen }
    }

    /// The selection a document's settings write at this depth when one of its highlights is checked or unchecked (L46),
    /// the highlights chosen in the order they were checked:
    /// - **None of the reader's chosen** is ``noneChosen``, and the document prints its heading only (decision 281); in an
    ///   entry that keeps a collection file's passages it is the empty selection, and those print again, as the settings
    ///   say they do (#2217, L134). *Index / outline* still prints such a document's heading alone.
    /// - **Every highlight chosen** is the empty selection, so that one made later is chosen too (A8); in an entry that
    ///   keeps a file's passages it stays a list, since the empty selection prints those (answer 8).
    ///
    /// - Parameters:
    ///   - id: The highlight checked or unchecked.
    ///   - included: Whether it is checked now.
    ///   - stored: The entry's selection before.
    ///   - highlightIds: The document's highlights, every one its settings list.
    ///   - keepsFilePassages: Whether the entry keeps passages a collection file brought.
    /// - Returns: The entry's selection after.
    public static func selection(afterSetting id: UUID, included: Bool, in stored: [UUID], highlightIds: [UUID],
                                 keepsFilePassages: Bool) -> [UUID] {
        let current = stored.isEmpty && !keepsFilePassages ? highlightIds : stored
        var selected = current.filter { $0 != noneChosen }
        if included {
            if !selected.contains(id) { selected.append(id) }
        } else {
            selected.removeAll { $0 == id }
        }
        if selected.isEmpty { return keepsFilePassages ? [] : [noneChosen] }
        if !keepsFilePassages, Set(selected).isSuperset(of: highlightIds) { return [] }
        return selected
    }

    // MARK: Where each prints (answer 4)

    /// Where a passage prints in the document's text as it is now.
    public enum Placement: Sendable, Equatable {
        /// At these offsets of the flat text, in UTF-16 code units.
        case printed(start: Int, end: Int)
        /// Nowhere: its words are not in the text as it is now (answer 4), or, for a passage from a file, do not pass
        /// the excerpt check (answer 8).
        case notFound
    }

    /// Where each passage prints in `model`'s text (answer 4).
    ///
    /// - **One made against this text** (its `renderingVersion` is the document's) prints at its offsets. One from a
    ///   collection file prints there only where those offsets give its words back (`HighlightReanchor.extracts`), as a
    ///   passage that came as text must.
    /// - **One made against another** is found by its stored words, by the search the re-anchor offer uses
    ///   (`HighlightReanchor.locate`): it prints where its words are, once and near where they were. One whose words are
    ///   not there, or are there more than once, or far from where they were, which is how a renumbered document reads, is
    ///   left out; so is one that stored no words, which cannot be found by them.
    /// - **A passage from a collection file** must also pass the excerpt check over the document's indexed text
    ///   (`ExcerptVerifier`), as a quotation does before it leaves the app (answer 8; the third review's J12).
    ///
    /// - Parameters:
    ///   - passages: The passages, in any order.
    ///   - model: The document's render model.
    ///   - fromFile: Whether the passages came with a collection file.
    ///   - bodyText: The document's indexed text, which the excerpt check reads; `nil` where the index holds none, and the
    ///     check then has nothing to refuse by.
    /// - Returns: Each passage's placement, in `passages`' order.
    public static func place(_ passages: [Passage], in model: FRUSDocumentRenderModel, fromFile: Bool,
                             bodyText: String?) -> [Placement] {
        let version = ASTToRenderNodeConverter.renderingVersion(for: model)
        let blocks = buildFlatTextBlocks(from: model)
        let length = blocks.reduce(0) { $0 + $1.utf16.count }
        return passages.map { passage in
            let found = Self.placement(of: passage, version: version, blocks: blocks, length: length, fromFile: fromFile)
            guard fromFile, case .printed(_, _) = found else { return found }
            return ExcerptVerifier.verify(passage.text, against: bodyText) == .notFound ? .notFound : found
        }
    }

    /// One passage's placement, before the excerpt check.
    private static func placement(of passage: Passage, version: String, blocks: [String], length: Int,
                                  fromFile: Bool) -> Placement {
        if passage.renderingVersion == version, let start = passage.start, let end = passage.end,
           start >= 0, end > start, end <= length {
            // Made against this text: its offsets hold. A passage that came as text is held to its words there.
            if !fromFile || HighlightReanchor.extracts(passage: passage.text, start: start, end: end, in: blocks) {
                return .printed(start: start, end: end)
            }
        }
        guard !passage.text.isEmpty else { return .notFound }
        let located = HighlightReanchor.locate(passage: passage.text, storedStart: passage.start ?? 0,
                                               storedEnd: passage.end ?? 0, in: blocks)
        switch located {
        case .here(let match), .moved(let match):
            return .printed(start: match.start, end: match.end)
        case .foundFar(let match) where passage.start == nil:
            // A passage a file names by its words alone has no place to be far from.
            return .printed(start: match.start, end: match.end)
        default:
            return .notFound
        }
    }

    // MARK: What a document prints at this depth

    /// What a document prints at this depth, as the assembly resolved it: the editor's row and the Note on the Text say
    /// it (answers 3 and 4).
    ///
    /// Version history:
    ///   1.0 — L46: initial implementation
    ///   1.1 — L113 (#2090): ``leftOut`` and ``leavesOut(_:)``, which passages are left out, where only their count was
    public struct Resolution: Sendable, Equatable {
        /// Where its passages came from.
        public var origin: Origin
        /// How many passages it offered: chosen, from a file, or all its highlights.
        public var offered: Int
        /// How many print.
        public var printed: Int
        /// How many are left out because their words are not in its text as it is now (answer 4).
        public var notFound: Int
        /// Whether they were placed at all: `false` where its text is not on this device, which prints no text at any
        /// depth (a preview shows the citation's card), so nothing is said of what is left out.
        public var placed: Bool
        /// The passages left out because their words are not in its text as it is now (#2090, L113), in the order it
        /// offered them: ``notFound`` of them where ``resolve(highlights:selectedHighlightIds:imported:model:bodyText:)``
        /// placed them, and none where it did not. A document's settings mark each in their list (``leavesOut(_:)``).
        /// Placement reads a passage's values alone, so two passages with the same values are both left out or both
        /// print, and a value names every passage it stands for.
        public var leftOut: [Passage]

        /// Creates a resolution.
        public init(origin: Origin, offered: Int, printed: Int, notFound: Int, placed: Bool, leftOut: [Passage] = []) {
            self.origin = origin
            self.offered = offered
            self.printed = printed
            self.notFound = notFound
            self.placed = placed
            self.leftOut = leftOut
        }

        /// Whether `passage` is one of those left out (``leftOut``) (#2090, L113).
        public func leavesOut(_ passage: Passage) -> Bool { leftOut.contains(passage) }

        /// Whether the document prints its heading only (answer 3): it offers no passage, or none of those it offers is
        /// found in its text.
        public var printsHeadingOnly: Bool { offered == 0 || (placed && printed == 0) }
    }

    /// Resolves a document entry's passages against its text: which it offers (``candidates(highlights:selectedHighlightIds:imported:)``)
    /// and where each prints (``place(_:in:fromFile:bodyText:)``).
    ///
    /// - Parameters:
    ///   - highlights: The document's highlights.
    ///   - selectedHighlightIds: The entry's selection.
    ///   - imported: The passages the entry keeps from a collection file, or `nil`.
    ///   - model: The document's render model, or `nil` where its volume is not on this device.
    ///   - bodyText: The document's indexed text, which the excerpt check reads.
    /// - Returns: What it prints, and each printed passage's range of the flat text with its colour, in the document's
    ///   order.
    public static func resolve(highlights: [DocumentHighlightExport], selectedHighlightIds: [UUID], imported: [Passage]?,
                               model: FRUSDocumentRenderModel?, bodyText: String?)
        -> (resolution: Resolution, printed: [(range: Range<Int>, color: HighlightColor)]) {
        let (passages, origin) = candidates(highlights: highlights, selectedHighlightIds: selectedHighlightIds,
                                            imported: imported)
        guard let model else {
            return (Resolution(origin: origin, offered: passages.count, printed: 0, notFound: 0, placed: false), [])
        }
        let placements = place(passages, in: model, fromFile: origin == .collectionFile, bodyText: bodyText)
        var printed: [(range: Range<Int>, color: HighlightColor)] = []
        var leftOut: [Passage] = []
        for (passage, placement) in zip(passages, placements) {
            if case .printed(let start, let end) = placement {
                printed.append((start..<end, passage.color))
            } else {
                leftOut.append(passage)
            }
        }
        printed.sort { ($0.range.lowerBound, $0.range.upperBound) < ($1.range.lowerBound, $1.range.upperBound) }
        return (Resolution(origin: origin, offered: passages.count, printed: printed.count,
                           notFound: leftOut.count, placed: true, leftOut: leftOut), printed)
    }

    // MARK: The cut (the third review's J29)

    /// A document's render model cut to what it prints at this depth, and where each of its printed ranges stands in the
    /// cut's own flat text.
    ///
    /// Version history:
    ///   1.0 — L46: initial implementation
    public struct Cut: Sendable {
        /// The heading and the dateline, the passages' nodes, the sign where text is left out, and the notes they call.
        public let model: FRUSDocumentRenderModel
        /// Each range of the document's flat text the cut prints, and the offset it begins at in the cut's.
        public let segments: [(source: Range<Int>, at: Int)]

        /// `highlights`, given in the document's flat text, placed in the cut's: each part of one that the cut prints, at
        /// its place there. The part of one the cut leaves out is drawn nowhere, and none falls on the sign.
        ///
        /// - Parameter highlights: Highlights in the document's flat text.
        /// - Returns: The parts that print, in the cut's flat text.
        public func highlights(_ highlights: [ExportHighlight]) -> [ExportHighlight] {
            highlights.flatMap { highlight in
                segments.compactMap { segment -> ExportHighlight? in
                    let lower = max(highlight.startOffset, segment.source.lowerBound)
                    let upper = min(highlight.endOffset, segment.source.upperBound)
                    guard lower < upper else { return nil }
                    let shift = segment.at - segment.source.lowerBound
                    return ExportHighlight(startOffset: lower + shift, endOffset: upper + shift, color: highlight.color)
                }
            }
        }
    }

    /// Cuts `model` to the passages `passages` covers (the third review's J29):
    ///
    /// - **the head:** the nodes before the heading that print no text (the source note's call, which the volumes before
    ///   1955 put above the heading, and a page break), then the heading, then the dateline (answer 2), each whole and
    ///   once, wherever a passage falls; with them the calls to a source note after the heading or inside an opener
    ///   (L74), so the note prints as at Full depth, and words of the book's own beside the heading (L173);
    /// - **the passages**, in the document's order, each the document's nodes cut to its range as the volume prints them:
    ///   a paragraph begun inside one prints from there, and a call to a note at its last word goes with it;
    /// - **the sign** where words are left out (answer 1): before the first passage, between two, after the last; under it,
    ///   on a line of their own, the editors' marks of omission the words left out held (L70; decision 303), the first of
    ///   each form in the document's order (``omissionNodes(keeping:)``); passages with nothing but white space, the marks or
    ///   the head between them print as one, the marks as the volume prints them, and so does a mark left out with no
    ///   words before the first passage or after the last, with no sign, since the collection leaves out none of the
    ///   document's words there;
    /// - **the notes** the cut calls, and those they call in turn, with the volume's own numbers (answer 7): the plan
    ///   decides from them, as at Full depth, where the source note prints (§3.5).
    ///
    /// - Parameters:
    ///   - model: The document's render model.
    ///   - passages: The ranges of its flat text that print, in any order; they may overlap.
    ///   - forms: The forms of the editors' mark of omission its volume prints (``OmissionMarks/init(volumePublishedIn:)``);
    ///     none, the default, cuts the text as L46 cut it, every mark left out with the words around it.
    /// - Returns: The cut, and where its printed ranges stand in its flat text.
    public static func cut(_ model: FRUSDocumentRenderModel, passages: [Range<Int>], marks forms: OmissionMarks = [])
        -> Cut {
        let flat = Array(buildFlatText(from: model).utf16)
        let nodes = model.bodyNodes
        let heading = headingNode(in: nodes)
        let dateline = datelineNode(in: nodes)
        let head = [heading, dateline].compactMap { $0 }
        let leading = heading.map { leadingNodes(before: $0.path, in: nodes) } ?? []
        // What the head and the nodes before the heading do not print and that prints with them: the calls to a source note
        // beside the head (L74), so that the plan prints the note as at Full depth, and words of the book's own (L173).
        let besideHead = callsAndMarks(besideHeadingAt: heading?.path, dateline: dateline?.path, in: nodes)
        let skipped = Set(head.map(\.path) + leading.map { $0.path } + besideHead.map { $0.path })

        let headRanges = head.map(\.range)
        // The editors' marks of omission outside the head (L70), which print where the volume prints them or beside the
        // sign, and are not words the collection leaves out.
        let marks = Self.marks(in: model, forms: forms).filter { mark in !headRanges.contains { $0.overlaps(mark.range) } }
        let markRanges = marks.map(\.range)

        // Whether words are left out in `range`: text that is neither white space nor an editors' mark, outside the head.
        func leavesOutWords(_ range: Range<Int>) -> Bool {
            guard !range.isEmpty else { return false }
            return subtracting(headRanges + markRanges, from: range).contains { part in
                String(decoding: flat[part], as: UTF16.self).contains { !$0.isWhitespace }
            }
        }
        // The marks `range` holds whole that the sign standing for it keeps: the first of each form, in order.
        func keptMarks(_ range: Range<Int>) -> [String] {
            var seen: OmissionMarks = []
            var kept: [String] = []
            for mark in marks where range.lowerBound <= mark.range.lowerBound && mark.range.upperBound <= range.upperBound {
                if seen.insert(mark.form).inserted { kept.append(mark.text) }
            }
            return kept
        }

        // Each passage clamped to the text, so a range past its end prints nothing rather than trap.
        let clamped = passages.map { range -> Range<Int> in
            let lower = min(max(0, range.lowerBound), flat.count)
            return lower..<min(max(lower, range.upperBound), flat.count)
        }
        // The printed ranges, merged, with the head taken out: it prints above them, once. Two with nothing but white space
        // or the editors' marks between them print as one, what lies between them with them; two with the head between
        // them stay two, since the head prints above, and no sign stands between them.
        func printedPieces(_ ranges: [Range<Int>]) -> [Range<Int>] {
            var merged: [Range<Int>] = []
            for range in ranges.filter({ !$0.isEmpty }).sorted(by: { $0.lowerBound < $1.lowerBound }) {
                for piece in subtracting(headRanges, from: range) {
                    if let last = merged.last, piece.lowerBound <= last.upperBound {
                        merged[merged.count - 1] = last.lowerBound..<max(last.upperBound, piece.upperBound)
                    } else {
                        merged.append(piece)
                    }
                }
            }
            var pieces: [Range<Int>] = []
            for piece in merged {
                if let last = pieces.last {
                    let gap = last.upperBound..<piece.lowerBound
                    if !headRanges.contains(where: { $0.overlaps(gap) }), !leavesOutWords(gap) {
                        pieces[pieces.count - 1] = last.lowerBound..<piece.upperBound
                        continue
                    }
                }
                pieces.append(piece)
            }
            return pieces
        }
        var pieces = printedPieces(clamped)
        // A stretch left out with no words that holds an editors' mark (L70): before the first passage, after the last, or
        // with the head beside it. Its marks print in their places, as the volume prints them, and no sign stands there.
        if !pieces.isEmpty, !marks.isEmpty {
            let bounds = [0] + pieces.flatMap { [$0.lowerBound, $0.upperBound] } + [flat.count]
            let stretches = stride(from: 0, to: bounds.count, by: 2).map { bounds[$0]..<max(bounds[$0], bounds[$0 + 1]) }
            let inPlace = stretches.filter { !leavesOutWords($0) }
                .flatMap { stretch in markRanges.filter { $0.overlaps(stretch) } }
            if !inPlace.isEmpty { pieces = printedPieces(clamped + inPlace) }
        }

        var body: [FRUSRenderNode] = []
        var segments: [(source: Range<Int>, at: Int)] = []
        var position = 0
        // The sign standing for the words left out in `range`, with the marks they held under it (L70).
        func appendSign(for range: Range<Int>) {
            for node in omissionNodes(keeping: keptMarks(range)) {
                body.append(node)
                position += flatLength(node)
            }
        }

        // The head: what prints no text before the heading, then the heading and the dateline. A call to a source note
        // beside the head (L74) prints in the document's order among those before the heading where it stands before it,
        // or where the document has no heading, and else right after the heading, so the head keeps the heading, then the
        // dateline, as L46 printed it.
        func precedesHeading(_ path: [Int]) -> Bool { heading.map { path.lexicographicallyPrecedes($0.path) } ?? true }
        let beforeHeading = besideHead.filter { precedesHeading($0.path) }
        let afterHeading = besideHead.filter { !precedesHeading($0.path) }
        // Words of the book's own keep their side of the dateline (L173): "[Extract.]" stands above the place and the date
        // in most despatches, and under them in the others.
        func followsDateline(_ item: (path: [Int], node: FRUSRenderNode)) -> Bool {
            guard case .printedMark = item.node, let dateline else { return false }
            return dateline.path.lexicographicallyPrecedes(item.path)
        }
        body += (leading + beforeHeading).sorted { $0.path.lexicographicallyPrecedes($1.path) }.map { $0.node }
        for node in head {
            body.append(node.node)
            segments.append((node.range, position))
            position += node.range.count
            let isHeading = node.path == heading?.path
            body += afterHeading.filter { followsDateline($0) != isHeading }.map { $0.node }
        }

        // The passages, each with the sign before it where words are left out before it. The top level's lengths are read
        // once, so a passage walks only the nodes it meets.
        let topLengths = nodes.map(flatLength)
        var printedUpTo = 0
        for piece in pieces {
            let before = printedUpTo..<piece.lowerBound
            if leavesOutWords(before) { appendSign(for: before) }
            var walk = 0
            body += restrict(nodes, to: piece, position: &walk, skipping: skipped, path: [], lengths: topLengths)
            segments.append((piece, position))
            position += piece.count
            printedUpTo = piece.upperBound
        }
        let after = printedUpTo..<flat.count
        if leavesOutWords(after) { appendSign(for: after) }

        // The notes the cut calls, and those they call.
        let called = FRUSDocumentRenderModel.callKeys(in: body)
        let keys = called.union(model.keysCited(inNotes: called))
        let notes = model.footnotes.filter { note in
            guard case .footnoteBody(let id, _, _, let seq, _, _) = note else { return false }
            return keys.contains(FRUSRenderNode.footnoteDOMKey(id: id, sequentialNumber: seq))
        }
        var cut = FRUSDocumentRenderModel(documentId: model.documentId, bodyNodes: body, footnotes: notes, volumeId: model.volumeId)
        cut.listedReferences = model.listedReferences
        return Cut(model: cut, segments: segments)
    }

    // MARK: The head

    /// A node of the head, where it is in the tree and in the flat text.
    private struct HeadNode {
        /// The indices that lead to it from the body's top level.
        let path: [Int]
        /// The node.
        let node: FRUSRenderNode
        /// Its range of the flat text.
        let range: Range<Int>
    }

    /// The nodes a document's head is read from: its top level, or, for one wrapped editorial note that prints a source
    /// note of its own, the note's own nodes, as the index reads it (`IndexingPipeline.ownFieldNodes(of:)`).
    private static func headNodes(in nodes: [FRUSRenderNode]) -> (nodes: [FRUSRenderNode], path: [Int]) {
        if nodes.count == 1, case .editorialNoteBlock(let children) = nodes[0],
           children.contains(where: callsASourceNote) {
            return (children, [0])
        }
        return (nodes, [])
    }

    /// Whether `node` holds a call to a source note.
    private static func callsASourceNote(_ node: FRUSRenderNode) -> Bool {
        if case .footnoteMarker(_, .source, _, _) = node { return true }
        return children(of: node).contains(where: callsASourceNote)
    }

    /// The document's heading: its first, at the top level or inside a wrapping editorial note, as
    /// `FRUSDocumentRenderModel.headingCallKeys` reads it.
    private static func headingNode(in nodes: [FRUSRenderNode]) -> HeadNode? {
        var position = 0
        for (index, node) in nodes.enumerated() {
            let length = flatLength(node)
            if case .heading = node { return HeadNode(path: [index], node: node, range: position..<position + length) }
            if case .editorialNoteBlock(let children) = node {
                var inner = position
                for (childIndex, child) in children.enumerated() {
                    let childLength = flatLength(child)
                    if case .heading = child {
                        return HeadNode(path: [index, childIndex], node: child, range: inner..<inner + childLength)
                    }
                    inner += childLength
                }
            }
            position += length
        }
        return nil
    }

    /// The document's dateline as the one reading takes it (`DocumentHeadingReading`): the first at the top level or in
    /// an opener, in document order, else the first in a closer.
    private static func datelineNode(in nodes: [FRUSRenderNode]) -> HeadNode? {
        let (scope, prefix) = headNodes(in: nodes)
        func first(enteringClosers: Bool) -> HeadNode? {
            var position = 0
            for (index, node) in scope.enumerated() {
                let length = flatLength(node)
                switch node {
                case .dateline:
                    return HeadNode(path: prefix + [index], node: node, range: position..<position + length)
                case .letterOpener(let children):
                    if let found = firstDateline(in: children, at: position, path: prefix + [index]) { return found }
                case .letterCloser(let children) where enteringClosers:
                    if let found = firstDateline(in: children, at: position, path: prefix + [index]) { return found }
                default:
                    break
                }
                position += length
            }
            return nil
        }
        return first(enteringClosers: false) ?? first(enteringClosers: true)
    }

    /// The nodes before the heading at `path` that print no text, with their paths: those of the top level before it, and
    /// where it is inside an editorial note, those of the note before it. The source note's call, which the volumes before
    /// 1955 put above the heading, is one; the plan prints its note by §3.5's rule, as at Full depth.
    private static func leadingNodes(before path: [Int], in nodes: [FRUSRenderNode]) -> [(path: [Int], node: FRUSRenderNode)] {
        guard let first = path.first else { return [] }
        var leading = nodes.prefix(first).enumerated()
            .filter { printsNoText($0.element) }
            .map { (path: [$0.offset], node: $0.element) }
        if path.count == 2, case .editorialNoteBlock(let children) = nodes[first] {
            leading += children.prefix(path[1]).enumerated()
                .filter { printsNoText($0.element) }
                .map { (path: [first, $0.offset], node: $0.element) }
        }
        return leading
    }

    /// The calls to a source note beside the head that neither the head nor the nodes before the heading print (L74; the
    /// owner's answer of 2026-11-29): at the heading's level, the top level or the wrapping editorial note's, those after
    /// the heading, on a line of their own right after it or after a dateline or an opener, as 1,415 documents at corpus
    /// `216cdb764` call theirs; and those inside an opener, before the heading or after it (26 more). They print with the
    /// head, so the cut calls the note and the plan prints it as at Full depth (§3.5). In a document with no heading, every
    /// call at the top level (6 documents). A source note inside the text, an attachment's, a list's or a closer's, belongs
    /// to what it stands in, and goes with it.
    ///
    /// With them, words of the book's own at the heading's level (`.printedMark`, L173), as far as the document's text: the
    /// "[Extract.]" under a despatch's heading says what the document is, whichever passages print. One further on heads
    /// what follows it, and goes with that.
    ///
    /// - Parameters:
    ///   - headingPath: The heading's path, or `nil` where the document has none.
    ///   - datelinePath: The head's dateline's path: it prints whole, with any call inside it.
    ///   - nodes: The document's top-level nodes.
    /// - Returns: The calls and the words, with their paths, in the document's order.
    private static func callsAndMarks(besideHeadingAt headingPath: [Int]?, dateline datelinePath: [Int]?,
                                      in nodes: [FRUSRenderNode]) -> [(path: [Int], node: FRUSRenderNode)] {
        // The heading's level: the top level, or that of the editorial note wrapping it.
        var scope = nodes, prefix: [Int] = []
        var headingIndex = -1
        if let headingPath, let first = headingPath.first, let last = headingPath.last {
            headingIndex = last
            if headingPath.count == 2, case .editorialNoteBlock(let children) = nodes[first] {
                scope = children
                prefix = [first]
            }
        }
        var calls: [(path: [Int], node: FRUSRenderNode)] = []
        // Every call to a source note in an opener's nodes, but the dateline's.
        func collect(_ node: FRUSRenderNode, at path: [Int]) {
            guard path != datelinePath else { return }
            if case .footnoteMarker(_, .source, _, _) = node {
                calls.append((path, node))
                return
            }
            for (index, child) in children(of: node).enumerated() { collect(child, at: path + [index]) }
        }
        var textHasBegun = false
        for (index, node) in scope.enumerated() {
            switch node {
            case .footnoteMarker(_, .source, _, _) where index > headingIndex:
                // One before the heading prints already, among the nodes that print no text.
                calls.append((prefix + [index], node))
            case .printedMark where index > headingIndex && !textHasBegun:
                calls.append((prefix + [index], node))
            case .letterOpener:
                collect(node, at: prefix + [index])
            case .dateline, .footnoteMarker, .printedMark, .pageBreak, .elementSpace:
                break
            default:
                if index > headingIndex { textHasBegun = true }
            }
        }
        return calls
    }

    /// The first dateline among an opener's or a closer's children, which begin at `start` of the flat text.
    private static func firstDateline(in children: [FRUSRenderNode], at start: Int, path: [Int]) -> HeadNode? {
        var position = start
        for (index, child) in children.enumerated() {
            let length = flatLength(child)
            if case .dateline = child { return HeadNode(path: path + [index], node: child, range: position..<position + length) }
            position += length
        }
        return nil
    }

    // MARK: Cutting the tree

    /// `nodes`, which begin at `position` of the flat text, cut to `range`: each node whose text falls in it, its text cut
    /// to it, and each node that prints no text where it stands inside it. `position` ends past `nodes`. `lengths`, where
    /// given, is each node's length of the flat text, read once by the caller.
    private static func restrict(_ nodes: [FRUSRenderNode], to range: Range<Int>, position: inout Int,
                                 skipping skipped: Set<[Int]>, path: [Int], lengths: [Int]? = nil) -> [FRUSRenderNode] {
        var kept: [FRUSRenderNode] = []
        for (index, node) in nodes.enumerated() {
            let nodePath = path + [index]
            let start = position
            let length = lengths?[index] ?? flatLength(node)
            let end = start + length
            position = end
            guard !skipped.contains(nodePath) else { continue }
            // A node that prints no text stands at one point: inside the range, for a call at its last word, and for words
            // of the book's own at its first, since they head what follows them (L173).
            if length == 0 {
                switch node {
                case .footnoteMarker:
                    if range.lowerBound < start && start <= range.upperBound { kept.append(node) }
                case .printedMark:
                    if range.contains(start) { kept.append(node) }
                default:
                    if range.lowerBound < start && start < range.upperBound { kept.append(node) }
                }
                continue
            }
            let lower = max(start, range.lowerBound), upper = min(end, range.upperBound)
            guard lower < upper else { continue }
            if let cut = restrictNode(node, to: range, start: start, lower: lower, upper: upper,
                                      skipping: skipped, path: nodePath) {
                kept.append(cut)
            }
        }
        return kept
    }

    /// One node that `range` meets, cut to it; `nil` where nothing of it is left.
    private static func restrictNode(_ node: FRUSRenderNode, to range: Range<Int>, start: Int, lower: Int, upper: Int,
                                     skipping skipped: Set<[Int]>, path: [Int]) -> FRUSRenderNode? {
        func inner(_ children: [FRUSRenderNode]) -> [FRUSRenderNode]? {
            var walk = start
            let cut = restrict(children, to: range, position: &walk, skipping: skipped, path: path)
            return cut.isEmpty ? nil : cut
        }
        switch node {
        case .plainText(let text):
            return .plainText(slice(text, from: lower - start, to: upper - start))
        case .formulaText(let text):
            return .formulaText(slice(text, from: lower - start, to: upper - start))
        case .lineBreak:
            return node
        case .heading(let c): return inner(c).map(FRUSRenderNode.heading)
        case .dateline(let c): return inner(c).map(FRUSRenderNode.dateline)
        case .letterOpener(let c): return inner(c).map(FRUSRenderNode.letterOpener)
        case .letterCloser(let c): return inner(c).map(FRUSRenderNode.letterCloser)
        case .salutation(let c): return inner(c).map(FRUSRenderNode.salutation)
        case .paragraph(let c): return inner(c).map(FRUSRenderNode.paragraph)
        case .boldText(let c): return inner(c).map(FRUSRenderNode.boldText)
        case .italicText(let c): return inner(c).map(FRUSRenderNode.italicText)
        case .smallCapsText(let c): return inner(c).map(FRUSRenderNode.smallCapsText)
        case .underlineText(let c): return inner(c).map(FRUSRenderNode.underlineText)
        case .termText(let c): return inner(c).map(FRUSRenderNode.termText)
        case .suppliedText(let c): return inner(c).map(FRUSRenderNode.suppliedText)
        case .sicText(let c): return inner(c).map(FRUSRenderNode.sicText)
        case .corrText(let c): return inner(c).map(FRUSRenderNode.corrText)
        case .editorialNoteBlock(let c): return inner(c).map(FRUSRenderNode.editorialNoteBlock)
        case .titlePageBlock(let c): return inner(c).map(FRUSRenderNode.titlePageBlock)
        case .attachmentHeading(let c): return inner(c).map(FRUSRenderNode.attachmentHeading)
        case .attachmentBlock(let n, let c): return inner(c).map { .attachmentBlock(n: n, children: $0) }
        case .unknown(let name, let c): return inner(c).map { .unknown(name: name, children: $0) }
        case .persNameLink(let ref, let c, let person):
            return inner(c).map { .persNameLink(ref: ref, children: $0, person: person) }
        case .glossLink(let ref, let c, let entry):
            return inner(c).map { .glossLink(ref: ref, children: $0, entry: entry) }
        case .crossRefLink(let target, let volumeId, let broken, let citing, let c):
            return inner(c).map { .crossRefLink(target: target, volumeId: volumeId, broken: broken, citing: citing,
                                                children: $0) }
        case .footnoteBody(let id, let type, let printedNumber, let seq, let label, let c):
            return inner(c).map { .footnoteBody(id: id, type: type, printedNumber: printedNumber, sequentialNumber: seq,
                                                displayLabel: label, children: $0) }
        case .tableBlock(let caption, let rows):
            // A row prints where a cell of it does, each cell cut to the range; the caption where the range opens the table.
            var walk = start
            var keptRows: [[TableCell]] = []
            for row in rows {
                var cells: [TableCell] = []
                var meets = false
                for cell in row {
                    let cellStart = walk
                    let cut = restrict(cell.children, to: range, position: &walk, skipping: skipped, path: path + [-1])
                    if max(cellStart, range.lowerBound) < min(walk, range.upperBound) { meets = true }
                    cells.append(TableCell(rowSpan: cell.rowSpan, colSpan: cell.colSpan, children: cut))
                }
                if meets { keptRows.append(cells) }
            }
            guard !keptRows.isEmpty else { return nil }
            return .tableBlock(caption: range.lowerBound <= start ? caption : nil, rows: keptRows)
        case .listBlock(let type, let heading, let items, let trailing):
            // An item prints where its words do, with its label; the list's heading where the range opens the list, and
            // what follows its last item where the range runs to its end.
            var walk = start
            var keptItems: [ListItemEntry] = []
            for item in items {
                let itemStart = walk
                let cut = restrict(item.children, to: range, position: &walk, skipping: skipped, path: path + [-1])
                if max(itemStart, range.lowerBound) < min(walk, range.upperBound), !cut.isEmpty {
                    keptItems.append(ListItemEntry(lead: item.lead, children: cut, id: item.id))
                }
            }
            guard !keptItems.isEmpty else { return nil }
            return .listBlock(type: type, heading: range.lowerBound <= start ? heading : nil, items: keptItems,
                              trailing: range.upperBound >= walk ? trailing : [])
        case .footnoteMarker, .pageBreak, .figureBlock, .elementSpace, .printedMark:
            return nil
        }
    }

    // MARK: The flat text's walk

    /// What a node adds to the flat text, in UTF-16 code units, by `buildFlatText(from:)`'s walk.
    static func flatLength(_ node: FRUSRenderNode) -> Int {
        flatText(of: [node]).utf16.count
    }

    /// Whether a node prints no text of the flat text's, and prints with the heading it stands above: a call, a page break,
    /// words of the book's own (L173).
    private static func printsNoText(_ node: FRUSRenderNode) -> Bool {
        switch node {
        case .footnoteMarker, .pageBreak, .printedMark: return true
        default: return false
        }
    }

    /// A node's children, in order, for the walks that look inside one: every kind that holds nodes, a table's cells and
    /// a list's items and leads among them.
    private static func children(of node: FRUSRenderNode) -> [FRUSRenderNode] {
        switch node {
        case .heading(let c), .dateline(let c), .letterOpener(let c), .letterCloser(let c), .salutation(let c),
             .paragraph(let c), .boldText(let c), .italicText(let c), .smallCapsText(let c), .underlineText(let c),
             .termText(let c), .suppliedText(let c), .sicText(let c), .corrText(let c), .editorialNoteBlock(let c),
             .titlePageBlock(let c), .attachmentHeading(let c), .attachmentBlock(_, let c), .unknown(_, let c),
             .persNameLink(_, let c, _), .glossLink(_, let c, _), .crossRefLink(_, _, _, _, let c),
             .footnoteBody(_, _, _, _, _, let c), .printedMark(let c):
            return c
        case .tableBlock(let caption, let rows):
            return (caption ?? []) + rows.flatMap { $0.flatMap(\.children) }
        case .listBlock(_, let heading, let items, let trailing):
            func leads(_ leads: [ListLead]) -> [FRUSRenderNode] {
                leads.flatMap { lead -> [FRUSRenderNode] in
                    switch lead { case .label(let c), .other(let c): return c }
                }
            }
            return (heading ?? []) + items.flatMap { leads($0.lead) + $0.children } + leads(trailing)
        case .figureBlock(let figure):
            return (figure.head ?? []) + figure.captions.flatMap { $0 }
        case .plainText, .formulaText, .lineBreak, .elementSpace, .pageBreak, .footnoteMarker:
            return []
        }
    }

    /// The UTF-16 units `from..<to` of `text`.
    private static func slice(_ text: String, from: Int, to: Int) -> String {
        let units = Array(text.utf16)
        return String(decoding: units[max(0, from)..<min(units.count, to)], as: UTF16.self)
    }

    /// `range` with each of `taken` removed: the parts left, in order. A range taken may reach past either end of a part, as
    /// a passage begun inside the heading meets the head's range, or a stretch left out that begins inside an editors' mark
    /// meets the mark's (L74): what is left of the part is clamped to it. Unclamped, as L46 built it, the part's side
    /// before such a range had its lower bound past its upper one, and the range traps.
    static func subtracting(_ taken: [Range<Int>], from range: Range<Int>) -> [Range<Int>] {
        var parts = [range]
        for cut in taken where !cut.isEmpty {
            parts = parts.flatMap { part -> [Range<Int>] in
                guard part.overlaps(cut) else { return [part] }
                let before = part.lowerBound..<max(part.lowerBound, cut.lowerBound)
                let after = min(part.upperBound, cut.upperBound)..<part.upperBound
                return [before, after].filter { !$0.isEmpty }
            }
        }
        return parts
    }
}
