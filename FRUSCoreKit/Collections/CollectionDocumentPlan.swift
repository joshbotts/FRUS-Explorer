// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - CollectionExportPlan

/// What a collection's export prints, decided once for the web page, the PDF and Word (L34; the
/// Collections design §3.8): the contents list's rows, and each document's lines in order.
///
/// Until L34 each exporter decided for itself what a document's parts were, in what order and under
/// what words, and the three drifted: the PDF's contents list stopped at its first page (#1984), the
/// source note printed twice (#1991), the web page numbered its contents rows with its sections and
/// blocks among them (#1993), a title of the author's stood with nothing of the volume's beside it
/// (#1998), and a call whose note did not print was a button that did nothing (#2007). The exporters
/// now draw this plan in order. **None decides a part's presence, place or wording**; each keeps its
/// own typography and pagination.
///
/// **The highlight walk is untouched.** Every node of a document's text is drawn, and the plan's words
/// that are not the volume's (*As published:*, a call drawn as text) are drawn outside the walk that
/// counts highlight offsets, as *Source:* always was.
///
/// **No two regions share a name** (L121, #2199). Where the volume's heading leads, each document's section is a region
/// named by its short citation (``CollectionDocumentPlan/regionName``). The plan sees every document of the export at
/// once, so where two regions would share a name, as one document entered twice does (decision A4), each adds its
/// entry's place among them. The web page, the preview and the tagged PDF take their names from it.
///
/// Version history:
///   1.0 — L34: initial implementation
///   1.1 — L121: each region a name of its own (``nameRegionsApart(_:)``)
///   1.2 — L193: each document's own number, where the collection numbers its documents (``CollectionDocumentNumbering``)
public struct CollectionExportPlan: Sendable {

    /// The contents list's rows, in the items' order: a section's heading, an apparatus block's title,
    /// and each document, the documents alone numbered (#1993).
    public let contents: [CollectionContentsRow]
    /// One entry per item, in the items' order: the item, and the document's plan where it is one.
    public let items: [Item]

    /// One item and what the plan decided for it.
    public struct Item: Sendable {
        /// The item, as the assembly resolved it.
        public let item: CollectionExportItem
        /// The level the item's heading takes in the export's outline: a section's own (its level + 1,
        /// the collection's title being 1), a document's leading line, an apparatus block's title.
        /// `nil` for prose and an excerpt, which have none.
        public let headingLevel: Int?
        /// The document's plan, where the item is a document.
        public let document: CollectionDocumentPlan?
    }

    /// Plans an export.
    ///
    /// - Parameters:
    ///   - items: The resolved items, in order.
    ///   - options: The export's options.
    ///   - forPreview: Whether the plan is the live preview's, which marks a requested headnote with
    ///     nothing stored (``CollectionDocumentPlan/isHeadnoteMissing``) for its author.
    ///   - firstNumber: The first document's number, 1 in an export. `nil` for items whose place in the collection isn't
    ///     known, a fragment's, which then print no number.
    public init(items: [CollectionExportItem], options: CollectionExportOptions, forPreview: Bool = false,
                firstNumber: Int? = 1) {
        var planned: [Item] = []
        var sectionLevel = 0
        var number = firstNumber
        for item in items {
            switch item {
            case .heading(_, let level):
                sectionLevel = CollectionContentsRow.clamped(level)
                planned.append(Item(item: item, headingLevel: sectionLevel + 1, document: nil))
            case .generated:
                // A block is titled at a section's first level: it is listed in the contents as one.
                planned.append(Item(item: item, headingLevel: 2, document: nil))
            case .document(let doc):
                let plan = CollectionDocumentPlan(document: doc, options: options, sectionLevel: sectionLevel,
                                                  forPreview: forPreview, number: number)
                number = number.map { $0 + 1 }
                planned.append(Item(item: item, headingLevel: plan.documentLevel, document: plan))
            case .prose, .excerpt:
                planned.append(Item(item: item, headingLevel: nil, document: nil))
            }
        }
        self.items = Self.nameRegionsApart(planned)
        self.contents = CollectionContentsRow.rows(for: items, style: options.tocStyle)
    }

    /// `items`, each document's region named apart from every other (L121, #2199; the owner's answer 355). Where two or
    /// more regions would share a name, as one document entered twice does (decision A4), or two documents a volume leaves
    /// unnumbered, each takes its entry's place among them, in the items' order
    /// (``CollectionDocumentPlan/regionName(_:entry:of:)``). A name no other region shares is kept as it is.
    ///
    /// - Parameter items: The planned items, in order.
    /// - Returns: The items, the names that would repeat each with its entry's place.
    static func nameRegionsApart(_ items: [Item]) -> [Item] {
        var counts: [String: Int] = [:]
        for case let name? in items.map({ $0.document?.regionName }) { counts[name, default: 0] += 1 }
        var entries: [String: Int] = [:]
        return items.map { planned in
            guard var plan = planned.document, let name = plan.regionName, let count = counts[name], count > 1 else {
                return planned
            }
            let entry = entries[name, default: 0] + 1
            entries[name] = entry
            plan.regionName = CollectionDocumentPlan.regionName(name, entry: entry, of: count)
            return Item(item: planned.item, headingLevel: planned.headingLevel, document: plan)
        }
    }
}

// MARK: - CollectionContentsRow

/// One row of a collection's contents list, as all three formats print it (L34).
///
/// - **The documents alone are numbered, in collection order** (#1993). A section's heading and an
///   apparatus block's title are rows without a number. The web page's ordered list counted every row,
///   so its fourth document was row 6 where the PDF and Word called it 4.
/// - **A row quotes the volume's heading through the one reading** (`DocumentHeadingReading`): its words
///   without the volume's own number, which the row's number would stand beside (#2002), and without
///   its calls (#1992), with the dateline wherever the document prints one (#1994).
/// - **A title of the author's never stands alone** (#1998; decisions 154 and 197): under it, in small
///   type, *As published:* and the volume's heading as the volume prints it, its own number kept, and in
///   *Citation* style the citation after that (J46).
/// - **A row cites its document by the short form** (L49; `CollectionExportDocument.shortCitation`),
///   "_FRUS_, 1946, vol. VI, doc. 475.", in the collection's style, since the export prints the document's full
///   citation at its head: the owner's answer for L49, "Wherever a document repeats". Until L49 a row printed the
///   full citation (decision 233).
///
/// Version history:
///   1.0 — L34 (#1993, #1994, #1998, #2002): initial implementation
///   1.1 — L49: the short form in place of the full citation, wherever a row cites its document
///   1.2 — L121: a row's citation is `CollectionDocumentPlan.shortForm(of:)`, which a region's name reads too
public struct CollectionContentsRow: Sendable, Equatable {

    /// What a row lists.
    public enum Kind: Sendable, Equatable {
        /// A document, with its number among the collection's documents.
        case document(number: Int)
        /// A section's heading.
        case section
        /// An apparatus block's title.
        case block
    }

    /// What the row lists.
    public let kind: Kind
    /// The row's nesting: a section's own level, 1 to 3, and for a document or a block the level of the
    /// section it is in (1 outside any).
    public let level: Int
    /// The row's first line, without its number: the words a format prints after "4. ".
    public let text: String
    /// The lines under it, in small type, each a line of its own.
    public let lines: [String]
    /// The document the row links to, where it lists one.
    public let document: CollectionExportDocument?

    /// Creates a row.
    public init(kind: Kind, level: Int, text: String, lines: [String] = [], document: CollectionExportDocument? = nil) {
        self.kind = kind
        self.level = level
        self.text = text
        self.lines = lines
        self.document = document
    }

    /// The document's number among the collection's documents, or `nil` for a section or a block.
    public var number: Int? {
        if case .document(let number) = kind { return number }
        return nil
    }

    /// The first line as printed: "4. The Long Telegram" for a document, the text alone otherwise.
    public var numberedText: String {
        number.map { "\($0). \(text)" } ?? text
    }

    /// Two rows are the same row: the same kind, level and words. The document is the row's link, not its
    /// words.
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.kind == rhs.kind && lhs.level == rhs.level && lhs.text == rhs.text && lhs.lines == rhs.lines
    }

    /// A heading level clamped to the outline's (`CollectionOutline.maxLevel`).
    static func clamped(_ level: Int) -> Int { min(max(level, 1), CollectionOutline.maxLevel) }

    /// The rows of `items`' contents list in `style`. Prose and an excerpt are no row.
    ///
    /// - Parameters:
    ///   - items: The resolved items, in order.
    ///   - style: The collection's contents style.
    /// - Returns: The rows, in the items' order.
    public static func rows(for items: [CollectionExportItem], style: CollectionToCStyle) -> [CollectionContentsRow] {
        var rows: [CollectionContentsRow] = []
        var level = 1
        var number = 0
        for item in items {
            switch item {
            case .heading(let text, let raw):
                level = clamped(raw)
                rows.append(CollectionContentsRow(kind: .section, level: level, text: text))
            case .generated(let block):
                rows.append(CollectionContentsRow(kind: .block, level: level, text: block.title))
            case .document(let doc):
                number += 1
                let (text, lines) = documentLines(doc, style: style)
                rows.append(CollectionContentsRow(kind: .document(number: number), level: level, text: text,
                                                  lines: lines, document: doc))
            case .prose, .excerpt:
                break
            }
        }
        return rows
    }

    /// A document row's first line and the lines under it.
    static func documentLines(_ doc: CollectionExportDocument, style: CollectionToCStyle) -> (String, [String]) {
        let reading = DocumentHeadingReading(indexedHeader: doc.header, indexedDateline: doc.dateline)
        // The short form (L49), else the full citation where the caller made none, else the title (L121: shared).
        let citation = CollectionDocumentPlan.shortForm(of: doc)
        if let title = doc.trimmedTitleOverride {
            // The author's date line follows their title on the row's first line (L43; the design's §3.4).
            let first = doc.printedDateLine.map { "\(title) — \($0)" } ?? title
            var lines: [String] = []
            let published = [reading.printedHeading, style == .headerAndDateline ? reading.dateline : nil]
                .compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " — ")
            if !reading.printedHeading.isEmpty {
                lines.append("\(CollectionDocumentPlan.asPublishedLabel) \(published)")
            }
            if style == .citation || reading.printedHeading.isEmpty { lines.append(citation) }
            return (first, lines)
        }
        switch style {
        case .citation:
            return (citation, [])
        case .headerAndDateline:
            guard !reading.words.isEmpty else { return (citation, []) }
            if let dateline = reading.dateline { return ("\(reading.words) — \(dateline)", []) }
            return (reading.words, [])
        }
    }
}

// MARK: - CollectionDocumentNumbering

/// A collection's own numbers for its documents (L193; the owner's answers 764 and 1043 to 1050): *Item 1*, *Item 2* and so
/// on, which an export prints over each document and in every list that names one, where the collection asks for them
/// (``CollectionExportOptions/numbersDocuments``).
///
/// - **They are the contents list's numbers** (#1993; ``CollectionContentsRow``): each document entry takes the next one, in
///   the collection's order and through the whole of it, whatever prints of the document. A document entered twice has two. A
///   heading, a note, a quoted passage and a list the app makes have none, and an entry with no ids, which prints nothing,
///   has none.
/// - **Nobody should take one for a number of the volume's.** The volumes print three kinds at a document's head already:
///   *76.* before its heading, in 78,890 documents of 238 volumes; *No. 1262*, in 17,689 of 42; and a letter's own *No. 94.]*,
///   in 44,201 of 345. None opens with *Item* and a number (counted over a full index at version 81, 2026-12-29). So the
///   number is always a word and a figure, and it stands on a line of its own.
/// - **The words are labels** the collection can reword (``CollectionWording/Label/item``, ``CollectionWording/Label/items``).
///
/// **How a list names a document** (answer 1044): a row that names one document gives its number and then the document, by its
/// short form in parentheses, "Item 26 (_FRUS_, 1964–1968, vol. XXIX, pt. 1, doc. 330)" (``named(_:volumeId:documentId:)``);
/// a row that can name many gives the numbers alone, "Items 10–12, 23, 24" (``list(of:)``).
///
/// Version history:
///   1.0 — L193: initial implementation
public struct CollectionDocumentNumbering: Sendable, Equatable {

    /// The word before one number: "Item", or the collection's own.
    public let word: String
    /// The word before several: "Items", or the collection's own.
    public let pluralWord: String
    /// Each document's numbers, by `"volumeId/documentId"`, in the collection's order: two for one entered twice.
    private let numbers: [String: [Int]]

    /// The numbers of a collection's documents.
    ///
    /// - Parameters:
    ///   - documents: Each document entry in the collection's order, a document entered twice in both its places.
    ///   - wording: The collection's words, for the two before a number.
    public init(documents: [(volumeId: String, documentId: String)], wording: CollectionWording = CollectionWording()) {
        word = wording.text(for: .item)
        pluralWord = wording.text(for: .items)
        var numbers: [String: [Int]] = [:]
        for (index, document) in documents.enumerated() {
            numbers[Self.key(document.volumeId, document.documentId), default: []].append(index + 1)
        }
        self.numbers = numbers
    }

    /// A document's own number as its head prints it: "Item 3".
    ///
    /// - Parameters:
    ///   - number: The number.
    ///   - wording: The collection's words.
    public static func name(of number: Int, wording: CollectionWording) -> String {
        "\(wording.text(for: .item)) \(number)"
    }

    /// A document by its number, "Item 3", or by both where it was entered twice, "Items 4 and 9"; `nil` for a document the
    /// collection does not hold.
    public func name(volumeId: String, documentId: String) -> String? {
        numbers[Self.key(volumeId, documentId)].map(phrase)
    }

    /// A row's words for one document (answer 1044): its number, then `citation` in parentheses, "Item 3 (_FRUS_, 1981–1988,
    /// vol. I, doc. 76)"; `citation` as it is for a document the collection does not hold.
    ///
    /// - Parameters:
    ///   - citation: The document's short form, ending in its period.
    ///   - volumeId: The document's volume.
    ///   - documentId: The document's id.
    public func named(_ citation: String, volumeId: String, documentId: String) -> String {
        name(volumeId: volumeId, documentId: documentId).map { "\($0) \(Self.inParentheses(citation))" } ?? citation
    }

    /// The numbers of several documents, as a row that can name many prints them (answer 1044): "Items 10–12, 23, 24", or
    /// "Item 28" for one; `nil` where the collection holds none of them.
    ///
    /// - Parameter documents: The documents, in any order.
    public func list(of documents: [(volumeId: String, documentId: String)]) -> String? {
        let named = Set(documents.flatMap { numbers[Self.key($0.volumeId, $0.documentId)] ?? [] })
        guard !named.isEmpty else { return nil }
        return "\(named.count == 1 ? word : pluralWord) \(Self.ranges(named).joined(separator: ", "))"
    }

    /// The documents numbered `numbers` in a sentence, as the Note on the Text writes them: "Item 3", "Items 2 and 5",
    /// "Items 1–4 and 7".
    public func phrase(_ numbers: [Int]) -> String {
        "\(Set(numbers).count == 1 ? word : pluralWord) \(CollectionNoteOnTheText.joined(Self.ranges(numbers)))"
    }

    /// `numbers` in order, each once, a run of three or more as a range: "10–12", "23", "24". The Note on the Text's own
    /// phrase writes its numbers so too (``CollectionNoteOnTheText/documentsPhrase(_:)``).
    static func ranges(_ numbers: some Sequence<Int>) -> [String] {
        let sorted = Set(numbers).sorted()
        var parts: [String] = []
        var index = 0
        while index < sorted.count {
            var end = index
            while end + 1 < sorted.count, sorted[end + 1] == sorted[end] + 1 { end += 1 }
            if end - index >= 2 {
                parts.append("\(sorted[index])–\(sorted[end])")
            } else {
                parts.append(contentsOf: sorted[index...end].map(String.init))
            }
            index = end + 1
        }
        return parts
    }

    /// `text` in parentheses, without its closing period, its own parentheses made brackets, as the Chicago Manual writes
    /// parentheses inside parentheses: three volumes' short forms have them, the two on Potsdam and 1894's *Nicaragua
    /// (Mosquito Territory)*, and so has a *See also* line's page, "doc. 660 (p. 931)".
    static func inParentheses(_ text: String) -> String {
        "(\(bracketed(CitationPunctuation.withoutTerminalPeriod(text))))"
    }

    /// `text` with its parentheses made brackets, to stand inside others.
    static func bracketed(_ text: String) -> String {
        text.replacingOccurrences(of: "(", with: "[").replacingOccurrences(of: ")", with: "]")
    }

    /// A document's key.
    private static func key(_ volumeId: String, _ documentId: String) -> String { "\(volumeId)/\(documentId)" }
}

// MARK: - CollectionDocumentPlan

/// The lines one document prints, in order, each with its text, its role, its heading level and its
/// label (L34; the Collections design §3.8 and its three openings, §3.3).
///
/// - **The collection's own number stands first,** above whichever line leads, where the collection numbers its documents
///   (L193; ``CollectionDocumentNumbering``).
/// - **A title of the author's leads wherever one is given**, at the heading's size, and the citation
///   follows as a small line. The volume's heading then stands one level down with *As published:*
///   inside it (decision 154): inside the text, where the text prints; where it does not, as a line of
///   its own read from the one reading, with its dateline under it (#1998, J16).
/// - **Otherwise the citation leads**, at the heading's size, as 1.0 opened every document.
/// - **The volume's heading leads** where ``CollectionExportOptions/volumeHeadingLeads`` asks: the citation
///   is a small line before it, and the document's region is named by its short citation (J16, L121). Nothing
///   sets it before L43, which makes it the collection's *Opening*.
/// - **The source note prints once** (#1991; §3.5): where the volume puts it on the heading (from 1955),
///   among the footnotes; where it leads the document unnumbered (before 1955), as *Source:* after the
///   text, its unlabelled copy and the app's glyph for it left out.
/// - **A requested headnote with nothing stored prints nothing** in an export (J10): 1.0 printed an
///   instruction to the author in a file made for a reader.
///
/// **One heading rule for every level** (J32). The collection's title is level 1 and a section of level
/// *L* is *L* + 1, so a document's leading line is one level below the section it is in. The volume's
/// heading under a title is one level below that, an attachment's heading one level below the volume's,
/// and the document's notes are headed one level below the document's leading line. The web page draws
/// a level past six as a paragraph with the heading role and the level; Word draws each as its outline
/// level.
///
/// Version history:
///   1.0 — L34 (#1991, #1998, #2007; J10, J16, J19, J32): initial implementation
///   1.1 — L43: the author's date line under a title (`Role.titleDateLine`, decision 163; only under a title, J41),
///          and the labels in the collection's own words (`CollectionExportOptions.wording`); the opening that sets
///          `volumeHeadingLeads` is the collection's own
///   1.2 — L58: a headnote's caption names its writer (`CollectionAIAttribution.headnoteLabel(writer:label:)`,
///          decision 194), where it was worded for the device's user
///   1.3 — L52: ``printedParts(bodyDepth:opening:includesFootnotes:includesSourceNote:)``, the parts of a document the
///          plan prints, by its settings alone, which *Abbreviations & Terms* keeps a term by (decision 188)
///   1.4 — L46: the selected passages depth draws its text as Full does, from the cut the assembly made of the render
///          model (`CollectionSelectedPassages`), and where no passage prints, the lines Index draws
///   1.5 — L121: ``regionName`` is the words a contents row names the document by (``shortForm(of:)``), where J16
///          named it by the citation's number alone, and the export's plan sets it apart where two would share it
///   1.6 — L193: the collection's own number, a line of its own above the rest (`Role.number`), which begins the region's
///          name where the volume's heading leads
public struct CollectionDocumentPlan: Sendable, Equatable {

    /// The words that mark where the volume's begin, under a title of the author's (decision 154). They
    /// are fixed: an author cannot change or empty them.
    public static var asPublishedLabel: String {
        String(localized: "collection.document.asPublished", defaultValue: "As published:")
    }

    /// How a document opens (§3.3).
    public enum Opening: String, Sendable, Equatable {
        /// The citation leads, at the heading's size, and the volume's heading follows: 1.0's opening.
        case citation
        /// The volume's heading leads, and the citation is a small line above it.
        case volumeHeading
        /// A title of the author's leads.
        case title
    }

    /// What a line is: the role each format draws it by, and the role L60's tagged PDF marks it with.
    public enum Role: String, Sendable, Equatable {
        /// The collection's own number for the document, "Item 3" (L193), where the collection numbers its documents. The
        /// first line of the document wherever it prints.
        case number
        /// A title of the author's.
        case title
        /// The author's date line, under their title (L43; decision 163).
        case titleDateLine
        /// The citation: the document's heading where it leads, a small line otherwise.
        case citation
        /// The document's address on history.state.gov.
        case address
        /// The headnote, with its attribution.
        case headnote
        /// The volume's heading as a line of its own, where the text does not print.
        case volumeHeading
        /// The volume's dateline, under its heading's words, where the text does not print.
        case dateline
        /// The document's text, as the volume prints it: its heading, dateline and body, and its notes.
        case text
        /// A summary, in the text's place.
        case summary
        /// The *Source:* line.
        case sourceNote
        /// The *See also:* line.
        case seeAlso
        /// One research note.
        case researchNote
    }

    /// How a document's text is drawn, where it prints with its render model.
    public struct TextDrawing: Sendable, Equatable {
        /// The words drawn inside the volume's heading before its own (*As published:*), or `nil`.
        public let headingLabel: String?
        /// The level of the volume's heading.
        public let headingLevel: Int
        /// The level of an attachment's heading.
        public let attachmentHeadingLevel: Int
        /// The level of the heading over the document's notes.
        public let notesHeadingLevel: Int
        /// Which notes print, and how each call is drawn.
        public let footnotes: FootnotePrinting
        /// Whether the document's highlights are drawn.
        public let appliesHighlights: Bool

        /// The same, with the volume's heading and its attachments' one level lower, for a format in which the collection's own
        /// number is a heading over them: Word, where the volume's heading leads (L212).
        var underANumber: TextDrawing {
            TextDrawing(headingLabel: headingLabel, headingLevel: headingLevel + 1, attachmentHeadingLevel: attachmentHeadingLevel + 1,
                        notesHeadingLevel: notesHeadingLevel, footnotes: footnotes, appliesHighlights: appliesHighlights)
        }
    }

    /// One line the document prints.
    public struct Line: Sendable, Equatable {
        /// What the line is.
        public let role: Role
        /// The line's words, with `_…_` marking italics as each format reads them. Empty for the text.
        public let text: String
        /// The words before the text, set apart: *As published:*, *Source:*, *See also:*, *Headnote*,
        /// *Summary* or *Research Note*. `nil` for a line with none.
        public let label: String?
        /// The level the line is a heading at, or `nil` for a line that is not one.
        public let headingLevel: Int?
        /// The address the line links to, or `nil`.
        public let link: String?
        /// The format a headnote's or a summary's text was written in.
        public let format: ResponseFormat
        /// The caption under a headnote or a summary saying who wrote it, or `nil`.
        public let attribution: String?
        /// How the text is drawn, for the text's line.
        public let drawing: TextDrawing?

        /// Creates a line.
        public init(role: Role, text: String, label: String? = nil, headingLevel: Int? = nil, link: String? = nil,
                    format: ResponseFormat = .general, attribution: String? = nil, drawing: TextDrawing? = nil) {
            self.role = role
            self.text = text
            self.label = label
            self.headingLevel = headingLevel
            self.link = link
            self.format = format
            self.attribution = attribution
            self.drawing = drawing
        }
    }

    /// How the document opens.
    public let opening: Opening
    /// The level of the document's leading line: one below the section it is in.
    public let documentLevel: Int
    /// The lines, in the order they print.
    public let lines: [Line]
    /// Whether the entry asked for a headnote that has nothing stored: an export prints nothing for it
    /// (J10), and only the live preview tells its author.
    public let isHeadnoteMissing: Bool

    /// The line that is the document's heading: the first at the document's level. A line in the text,
    /// the volume's heading where it leads, is not one of the plan's own lines, so it is `nil` there.
    public var headingLine: Line? {
        lines.first { $0.headingLevel == documentLevel }
    }

    /// The name of the document's region where the volume's heading leads (J16): its short citation, without its italics
    /// or its closing period, "FRUS, 1961–1963, vol. VI, doc. 1" (L121, the owner's answer 355; ``regionName(of:)``).
    /// ``CollectionExportPlan`` adds the entry's place where another region of the export would share it. `nil` where
    /// another line leads, or the document has nothing to name it by.
    ///
    /// The collection's own number begins it where the document has one (L193): "Item 3, FRUS, 1981–1988, vol. I, doc. 76".
    /// The web page then hides the printed line from VoiceOver, which has just said it.
    public internal(set) var regionName: String?

    /// The collection's own number for the document, its first line; `nil` where it has none (L193).
    public var numberLine: Line? { lines.first.flatMap { $0.role == .number ? $0 : nil } }

    // MARK: Planning one document

    /// Plans one document.
    ///
    /// - Parameters:
    ///   - doc: The resolved document.
    ///   - options: The export's options.
    ///   - sectionLevel: The level of the section the document is in, 1 to 3, or 0 outside any.
    ///   - forPreview: Whether the plan is the live preview's.
    ///   - number: The document's number among the collection's, as the contents list counts them, which prints where the
    ///     collection numbers its documents (L193); `nil` where its place isn't known.
    public init(document doc: CollectionExportDocument, options: CollectionExportOptions, sectionLevel: Int = 0,
                forPreview: Bool = false, number: Int? = nil) {
        let level = min(max(sectionLevel, 0), CollectionOutline.maxLevel) + 2
        let reading = DocumentHeadingReading(indexedHeader: doc.header, indexedDateline: doc.dateline)
        let citation = doc.citation.isEmpty ? doc.title : doc.citation
        let link = doc.historyStateGovURL.isEmpty ? nil : doc.historyStateGovURL
        let opening: Opening = doc.trimmedTitleOverride != nil ? .title
            : (options.volumeHeadingLeads ? .volumeHeading : .citation)
        // The volume's heading: one level down under a title, the document's heading where it leads.
        let volumeLevel = opening == .title ? level + 1 : level + (opening == .citation ? 1 : 0)
        let label = opening == .title ? Self.asPublishedLabel : nil
        var lines: [Line] = []

        // The collection's own number, above whichever line leads (L193).
        let ownNumber = options.numbersDocuments
            ? number.map { CollectionDocumentNumbering.name(of: $0, wording: options.wording) } : nil
        if let ownNumber { lines.append(Line(role: .number, text: ownNumber)) }

        // The opening: a title, or the citation at the heading's size, or the citation as a small line.
        switch opening {
        case .title:
            lines.append(Line(role: .title, text: doc.trimmedTitleOverride ?? "", headingLevel: level))
            // The author's date line stands under the title, above the citation and *As published:* (decision 163).
            if let dateLine = doc.printedDateLine { lines.append(Line(role: .titleDateLine, text: dateLine)) }
            lines.append(Line(role: .citation, text: citation, link: link))
        case .citation:
            lines.append(Line(role: .citation, text: citation, headingLevel: level, link: link))
        case .volumeHeading:
            lines.append(Line(role: .citation, text: citation, link: link))
        }
        if let link { lines.append(Line(role: .address, text: link, link: link)) }

        // The headnote, above the volume's words: it is the author's, or the app's for them.
        let headnote = doc.headnoteText.flatMap { $0.isEmpty ? nil : $0 }
        if doc.includeHeadnote, let headnote {
            // Its caption names who wrote it (L58; decision 194), in the collection's word for a headnote.
            let word = options.wording.text(for: .headnote)
            lines.append(Line(role: .headnote, text: headnote, label: word, format: doc.headnoteFormat,
                              attribution: CollectionAIAttribution.headnoteLabel(writer: doc.headnoteWriter,
                                                                                 label: word)))
        }

        // The text, a summary or nothing, by the document's depth. At the selected passages depth the render model is the
        // cut (L46), drawn as the full text is; with no passage it is `nil`, and the document prints as at Index depth.
        let includeFootnotes = doc.includeFootnotesOverride ?? options.includeFootnotes
        let sourceNote = doc.sourceNoteText.flatMap { $0.isEmpty ? nil : $0 }
        var printsSourceLine = sourceNote != nil
        let textPrints = doc.bodyDepth.printsText
            && (doc.renderModel != nil || (doc.bodyDepth == .full && !doc.bodyText.isEmpty))
        if doc.bodyDepth.printsText, let model = doc.renderModel {
            let printing = Self.footnotePrinting(model: model, includeFootnotes: includeFootnotes,
                                                 sourceLinePrints: printsSourceLine)
            printsSourceLine = printing.sourceLinePrints
            lines.append(Line(role: .text, text: "", drawing: TextDrawing(
                headingLabel: label, headingLevel: volumeLevel, attachmentHeadingLevel: volumeLevel + 1,
                notesHeadingLevel: level + 1, footnotes: printing.footnotes,
                appliesHighlights: doc.applyHighlightsOverride ?? options.applyHighlights)))
        } else if textPrints {
            // A body with no render model prints as its flat text, the heading's words among them.
            lines.append(Line(role: .text, text: doc.bodyText))
        } else {
            // Where the text does not print, the volume's heading is a line of its own under a title or
            // where it leads, with its dateline under it (#1998, J16).
            if opening != .citation, !reading.printedHeading.isEmpty {
                lines.append(Line(role: .volumeHeading, text: reading.printedHeading, label: label,
                                  headingLevel: volumeLevel))
                if let dateline = reading.dateline { lines.append(Line(role: .dateline, text: dateline)) }
            }
            if doc.bodyDepth == .summaryOnly, let summary = doc.summaryText, !summary.isEmpty {
                lines.append(Line(role: .summary, text: summary, label: options.wording.text(for: .summary),
                                  format: doc.summaryFormat,
                                  attribution: CollectionAIAttribution.label()))
            }
        }

        // After the text: the source note, the documents it names in the collection, the research notes.
        if printsSourceLine, let sourceNote {
            lines.append(Line(role: .sourceNote, text: SourceNoteDisplay.withoutLeadingLabel(sourceNote),
                              label: Self.sourceLabel))
        }
        if !doc.relatedDocumentCitations.isEmpty {
            // Each citation's own period comes off before the "; " join, and the line ends in one (#1392).
            let joined = doc.relatedDocumentCitations.map(CitationPunctuation.withoutTerminalPeriod)
                .joined(separator: "; ") + "."
            lines.append(Line(role: .seeAlso, text: joined, label: options.wording.text(for: .seeAlso)))
        }
        if doc.includesNotes(options: options) {
            for note in doc.noteTexts where !note.isEmpty {
                lines.append(Line(role: .researchNote, text: note, label: options.wording.text(for: .researchNote)))
            }
        }

        self.opening = opening
        self.documentLevel = level
        self.lines = lines
        self.isHeadnoteMissing = forPreview && doc.includeHeadnote && headnote == nil
        let name = [ownNumber, Self.regionName(of: doc)].compactMap { $0 }.joined(separator: ", ")
        self.regionName = opening == .volumeHeading && !name.isEmpty ? name : nil
    }

    // MARK: The source note, once

    /// Which notes a document's text prints, and whether the *Source:* line prints beside them (#1991; the
    /// design's §3.5).
    ///
    /// | Where the volume has the source note | Both on | Footnotes on, Source note off | Footnotes off, Source note on |
    /// |---|---|---|---|
    /// | A footnote on the heading (from 1955) | among the footnotes, once | among the footnotes | *Source:* after the text |
    /// | A line above the heading, unnumbered (before 1955) | *Source:* after the text, once | among the footnotes | *Source:* after the text |
    ///
    /// The era is read from where the note's call is, never from whether it is numbered: 29 volumes of
    /// 1955 on number the note on the heading `n="0"`, which the app reads as unnumbered
    /// (`ASTToRenderNodeConverter.printedLabel(from:)`). A note the source note calls goes with it.
    ///
    /// - Parameters:
    ///   - model: The document's render model.
    ///   - includeFootnotes: Whether the document's footnotes print.
    ///   - sourceLinePrints: Whether the *Source:* line has a note to print.
    /// - Returns: The notes that print, and whether the *Source:* line does.
    public static func footnotePrinting(model: FRUSDocumentRenderModel, includeFootnotes: Bool,
                                        sourceLinePrints: Bool) -> (footnotes: FootnotePrinting, sourceLinePrints: Bool) {
        guard includeFootnotes else { return (.none, sourceLinePrints) }
        let sourceKeys = model.sourceNoteKeys
        guard sourceLinePrints, !sourceKeys.isEmpty else { return (.all, sourceLinePrints) }
        // From 1955: the heading calls its source note, and that call must keep its note.
        if !model.headingCallKeys.isDisjoint(with: sourceKeys) { return (.all, false) }
        // Before 1955: the labelled line is the copy kept, and the unlabelled one goes with what it calls.
        let leftOut = sourceKeys.union(model.keysCited(inNotes: sourceKeys))
        return (FootnotePrinting(printedKeys: Set(model.footnoteKeys).subtracting(leftOut)), true)
    }

    // MARK: What prints of the volume's document

    /// The parts of a document a plan prints (L52; decision 188), from its settings alone: what *Abbreviations & Terms*
    /// keeps a term by. Read from the settings, never from the parse, so a preview whose volume is not on the device,
    /// which shows the citation's card, lists what its export prints.
    ///
    /// - **At full depth,** the text and its heading; with the footnotes, the footnotes and the source note, which prints
    ///   among them whatever *Source note* says (``footnotePrinting(model:includeFootnotes:sourceLinePrints:)``). **At the
    ///   selected passages depth** (L46) the same parts, since passages of the text print: a term the editors linked only
    ///   in text the passages leave out is kept too, which the index's mentions, read by part and not by place, cannot
    ///   tell apart.
    /// - **At another depth,** the volume's heading where it prints as a line of its own: under a title of the author's,
    ///   or where it leads (``Opening``). A citation that names the heading, as a Chicago note does, is the app's naming of
    ///   the document, not its heading.
    /// - **At any depth,** the source note where *Source note* is on, as the *Source:* line.
    /// - **Never** what a document names on its `@ana`, which no export prints (``TermMentionParts/annotation``).
    ///
    /// - Parameters:
    ///   - bodyDepth: The document's depth, as the cascade resolves it.
    ///   - opening: How it opens: ``Opening/title`` under a title of the author's.
    ///   - includesFootnotes: Whether its footnotes print.
    ///   - includesSourceNote: Whether its *Source note* is on.
    /// - Returns: The parts that print.
    public static func printedParts(bodyDepth: CollectionBodyDepth, opening: Opening, includesFootnotes: Bool,
                                    includesSourceNote: Bool) -> TermMentionParts {
        var parts: TermMentionParts = []
        if bodyDepth.printsText {
            parts.formUnion([.text, .heading])
            if includesFootnotes { parts.formUnion([.footnote, .sourceNote]) }
        } else if opening != .citation {
            parts.insert(.heading)
        }
        if includesSourceNote { parts.insert(.sourceNote) }
        return parts
    }

    // MARK: Words

    /// The label over a headnote.
    static var headnoteLabel: String {
        String(localized: "collection.headnote.label", defaultValue: "Headnote")
    }

    /// The label over a summary.
    static var summaryLabel: String {
        String(localized: "collection.summary.label", defaultValue: "Summary")
    }

    /// The label before a source note.
    static var sourceLabel: String {
        String(localized: "collection.source.label", defaultValue: "Source:")
    }

    /// The label before the documents a document names in the collection.
    static var seeAlsoLabel: String {
        String(localized: "collection.related.label", defaultValue: "See also:")
    }

    /// The label over a research note.
    static var researchNoteLabel: String {
        String(localized: "collection.researchNote.label", defaultValue: "Research Note")
    }

    /// The name of `doc`'s region where the volume's heading leads (L121, the owner's answer 355): the words a contents
    /// row names it by (``shortForm(of:)``), its short citation in the collection's style, without their italics or their
    /// closing period: "FRUS, 1946, vol. VI, doc. 475", or "FRUS, 1946, vol. 6, doc. 475" in a Chicago or Turabian
    /// collection. `nil` where there are none. Until L121 the region was named by the citation's number alone ("Document
    /// 475"), which each volume repeats.
    static func regionName(of doc: CollectionExportDocument) -> String? {
        let name = CitationPunctuation.withoutTerminalPeriod(CitationPlainText.plain(shortForm(of: doc)))
        return name.isEmpty ? nil : name
    }

    /// A region's name where other regions of the export would share it (L121): the name, then this entry's place among
    /// those that share it, "FRUS, 1961–1963, vol. VI, doc. 1, entry 2 of 2". A screen reader speaks it, so the place is
    /// said in words, where a bare "(2)" could be heard as part of the document's number.
    ///
    /// - Parameters:
    ///   - name: The name the regions would share.
    ///   - entry: This region's place among them, from 1, in the export's order.
    ///   - count: How many regions share it.
    static func regionName(_ name: String, entry: Int, of count: Int) -> String {
        String(format: String(localized: "collection.region.entry %@ %@ %@", defaultValue: "%1$@, entry %2$@ of %3$@"),
               name, entry.formatted(.number), count.formatted(.number))
    }

    /// The words that name `doc` wherever the collection names it again (L49): its short citation in the collection's
    /// style, else its full citation where the caller made no short form, else its title. A contents row in *Citation*
    /// style prints them (``CollectionContentsRow``), and the document's region is named by them (L121).
    static func shortForm(of doc: CollectionExportDocument) -> String {
        [doc.shortCitation, doc.citation].first { !$0.isEmpty } ?? doc.title
    }
}

// MARK: - CollectionPageText

/// What Word and the PDF make of a document's nodes before they draw them (L193), where the web page has the browser do it:
/// both write paragraphs, and a node with no paragraph around it would be one alone.
///
/// Version history:
///   1.0 — L193: initial implementation
enum CollectionPageText {

    /// A document's nodes with a source note's call that stands on a line of its own put at the heading's end (the owner's
    /// answer 1050), where the volumes from 1955 on call theirs.
    ///
    /// The archive's file number is a note that stands over the heading, unnumbered, in 188,958 documents of 267 volumes, and
    /// under it or after the dateline in 1,411, 305 of them both (counted in the volumes at `e971439bc`, those that hold words
    /// of the book's own among them). Its call, a dot, made a line of its own there in Word and the PDF. The web page and the
    /// reader draw the archive's mark in its place, a button, and that stays where it was.
    ///
    /// Any call over the heading moves, a numbered one too (83 documents). **A space parts it from a call that ends the heading
    /// already,** as in 26,076 of these documents, so that the two aren't read as one. A number goes before the heading's own:
    /// the volumes number their notes in the order they stand in, so the one over the heading is the lower in each of the 46
    /// that have both.
    ///
    /// No highlight moves: a call is no part of the flat text, and neither is that space. A document with no heading keeps its
    /// calls where they are, and so does one whose calls print nothing (`FootnotePrinting.Call.omitted`).
    ///
    /// - Parameters:
    ///   - nodes: The document's body.
    ///   - notes: Which of its notes print, and so which of its calls.
    static func callsAtTheHeading(_ nodes: [FRUSRenderNode], notes: FootnotePrinting) -> [FRUSRenderNode] {
        for (index, node) in nodes.enumerated() {
            switch node {
            case .heading(let words):
                var moved: [FRUSRenderNode] = []
                var result: [FRUSRenderNode] = []
                var place = 0
                for (at, other) in nodes.enumerated() where at != index {
                    if isDrawnCall(other, notes: notes), at < index || isUnnumberedSourceCall(other) {
                        moved.append(other)
                    } else {
                        if at < index { place += 1 }
                        result.append(other)
                    }
                }
                result.insert(.heading(heading(words, endingIn: moved)), at: place)
                return result
            case .editorialNoteBlock(let children):
                // An editorial note's heading is inside its wrapper, and so is what the volume prints around it.
                var result = nodes
                result[index] = .editorialNoteBlock(callsAtTheHeading(children, notes: notes))
                return result
            default:
                continue
            }
        }
        return nodes
    }

    /// A heading's `words` with `calls` at its end: the numbers, then any that ended it already, then the dots.
    private static func heading(_ words: [FRUSRenderNode], endingIn calls: [FRUSRenderNode]) -> [FRUSRenderNode] {
        func isNumbered(_ node: FRUSRenderNode) -> Bool {
            if case .footnoteMarker(_, _, _, let label) = node { return label != nil }
            return false
        }
        let numbers = calls.filter(isNumbered)
        let own = numbers.isEmpty ? 0 : words.reversed().prefix(while: isNumbered).count
        var heading = Array(words.dropLast(own))
        for run in numbers.map({ [$0] }) + [Array(words.suffix(own))] + calls.filter({ !isNumbered($0) }).map({ [$0] })
        where !run.isEmpty {
            if endsInACall(heading) { heading.append(.elementSpace) }
            heading += run
        }
        return heading
    }

    /// Whether the last thing `nodes` draw is a note's call, inside words set in italics as well.
    private static func endsInACall(_ nodes: [FRUSRenderNode]) -> Bool {
        switch nodes.last {
        case .footnoteMarker: return true
        case .italicText(let children), .boldText(let children), .smallCapsText(let children), .underlineText(let children),
             .suppliedText(let children), .unknown(_, let children):
            return endsInACall(children)
        default: return false
        }
    }

    /// Whether `node` is the call of a source note that the volume printed with no number: a dot.
    private static func isUnnumberedSourceCall(_ node: FRUSRenderNode) -> Bool {
        if case .footnoteMarker(_, .source, _, nil) = node { return true }
        return false
    }

    /// Whether `node` is a call that draws something.
    private static func isDrawnCall(_ node: FRUSRenderNode, notes: FootnotePrinting) -> Bool {
        guard case .footnoteMarker(let id, _, let number, let label) = node else { return false }
        return notes.call(key: FRUSRenderNode.footnoteDOMKey(id: id, sequentialNumber: number), label: label) != .omitted
    }

    /// A piece of a letter's opening or closing: a line of its text, or a block.
    enum LetterPart {
        /// Nodes that stand on one line, with the volume's own breaks among them.
        case line([FRUSRenderNode])
        /// A dateline, a salutation, a paragraph, a list or a table.
        case block(FRUSRenderNode)
    }

    /// A letter's opening or closing as its lines and its blocks (L193; L191's finding 7), as the web page writes it: what
    /// stands between two blocks is one run of text, a signature with its title under it. Word and the PDF made a paragraph of
    /// each node, so *J. W. G*[*erard*] was three lines, *Secretary of State* stood apart from the name before it, and a line
    /// break of the volume's was an empty line. Of the volumes' 279,852 closings 53,910 are in more than one piece, and of
    /// their 386,670 openings 13,443 (at `e971439bc`).
    static func letterParts(_ nodes: [FRUSRenderNode]) -> [LetterPart] {
        var parts: [LetterPart] = []
        var line: [FRUSRenderNode] = []
        func endLine() {
            if !line.isEmpty { parts.append(.line(line)) }
            line = []
        }
        for node in nodes {
            if !DocxCollectionExporter.holdsBlock(node) {
                line.append(node)
            } else {
                endLine()
                // A signature that holds a list or a table is its own lines and blocks.
                if case .unknown(_, let children) = node {
                    parts += letterParts(children)
                } else {
                    parts.append(.block(node))
                }
            }
        }
        endLine()
        return parts
    }
}

// MARK: - CollectionExportDocument's title

extension CollectionExportDocument {
    /// The title of the author's, trimmed, or `nil` where none is given.
    public var trimmedTitleOverride: String? {
        let title = titleOverride?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return title.isEmpty ? nil : title
    }

    /// The author's date line as it prints (L43; J41): trimmed, and only under a title of the author's. A date line
    /// whose title has been cleared is kept on the entry, which the inspector shows, and prints nowhere until a title
    /// is given again. `nil` where none prints.
    public var printedDateLine: String? {
        guard trimmedTitleOverride != nil else { return nil }
        let line = dateLine?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return line.isEmpty ? nil : line
    }
}
