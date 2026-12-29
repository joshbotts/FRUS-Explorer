// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// MARK: - PlanFixtures

/// The documents L34's suites draw: one of each shape the plan decides by.
///
/// Version history:
///   1.0 — L34: initial implementation
enum PlanFixtures {

    /// From 1955 on: the heading opens on the volume's number and calls the source note, numbered, as
    /// `frus1977-80v06` d1 does; a body note; an attachment with its own heading.
    static let modern = """
    <div type="document" subtype="historical-document" n="1" xml:id="d1">
      <head>1. Letter From President Carter to Soviet General Secretary Brezhnev<note n="1" type="source" xml:id="d1fn1">Source: Carter Library, Presidential Papers. Secret.</note></head>
      <opener><dateline rendition="#right"><placeName>Washington</placeName>, <date calendar="gregorian" when="1977-01-26">January 26, 1977</date>.</dateline></opener>
      <p>Dear Mr. General Secretary: I write to you early in my term.<note n="2" xml:id="d1fn2">Brezhnev replied on February 4.</note></p>
      <frus:attachment><head>Enclosure</head><p>A list of the points made.</p></frus:attachment>
    </div>
    """

    /// The volume's printed source note before 1955: unnumbered, leading the document above its
    /// heading, as `frus1946v06` d475 prints it; the notes the volume numbers 44 and 45.
    static let early = """
    <div type="document" subtype="historical-document" n="475" xml:id="d475">
      <note rend="inline" type="source">861.00/2–2246: Telegram</note>
      <head>The Chargé in the Soviet Union (Kennan) to the Secretary of State</head>
      <opener><dateline rendition="#right"><placeName>Moscow</placeName>, <date calendar="gregorian" when="1946-02-22">February 22, 1946—9 p.m.</date></dateline></opener>
      <p>511. Answer to Dept’s 284, Feb 3 [13]<note n="44" xml:id="d475fn44">Not printed.</note> involves questions so intricate.<note n="45" xml:id="d475fn45">See footnote 44.</note></p>
    </div>
    """

    /// A dateline in the closer alone, and a note inside it.
    static let closerDateline = """
    <div type="document" subtype="historical-document" n="9" xml:id="d9">
      <head>9. Letter From Chairman Khrushchev to President Kennedy</head>
      <p>Dear Mr. President, I have received your letter.</p>
      <closer><dateline><placeName>Moscow</placeName><note n="3" xml:id="d9fn3">Delivered by hand.</note>, <date when="1962-10-26">October 26, 1962</date>.</dateline></closer>
    </div>
    """

    /// An editorial note: its heading is inside the wrapper the parser makes.
    static let editorialNote = """
    <div type="document" subtype="editorial-note" n="12" xml:id="d12">
      <head>12. Editorial Note</head>
      <p>The President met the Secretary on the morning of the 14th.</p>
    </div>
    """

    /// The source note's text the index stores for each fixture.
    static let modernSource = "Source: Carter Library, Presidential Papers. Secret."
    static let earlySource = "861.00/2–2246: Telegram"

    /// A document of `xml`, resolved as the assembly resolves it: the one reading of its parse as its
    /// heading and dateline.
    static func document(_ xml: String, id: String, volume: String = "frus1977-80v06", depth: CollectionBodyDepth = .full,
                         title: String? = nil, sourceNote: String? = nil, notes: [String] = [],
                         includeHeadnote: Bool = false, headnote: String? = nil,
                         footnotes: Bool? = nil, citationNumber: String? = nil) async throws -> CollectionExportDocument {
        let ast = try await ListShapeFixtures.ast(xml)
        var converter = ASTToRenderNodeConverter()
        let model = converter.convert(ast)
        let reading = DocumentHeadingReading(documentNodes: ast.nodes)
        let number = citationNumber ?? String(id.dropFirst())
        return CollectionExportDocument(
            documentId: id, volumeId: volume, sortOrder: 0, bodyDepth: depth, title: "\(volume) — \(id)",
            titleOverride: title, bodyText: buildFlatText(from: model), noteTexts: notes,
            citation: "Foreign Relations of the United States, _Volume VI_, Document \(number).",
            historyStateGovURL: "https://history.state.gov/historicaldocuments/\(volume)/\(id)",
            renderModel: model, header: reading.printedHeading, dateline: reading.dateline,
            summaryText: depth == .summaryOnly ? "A summary." : nil,
            sourceNoteText: sourceNote, includeHeadnote: includeHeadnote, headnoteText: headnote,
            includeFootnotesOverride: footnotes)
    }

    /// The document part of `html` whose anchor is `anchor`.
    static func section(_ html: String, anchor: String) throws -> String {
        let start = try #require(html.range(of: "<section id=\"\(anchor)\""))
        let end = html.range(of: "<section id=\"doc-", range: start.upperBound..<html.endIndex)?.lowerBound
            ?? html.range(of: "</body>", range: start.upperBound..<html.endIndex)?.lowerBound ?? html.endIndex
        return String(html[start.lowerBound..<end])
    }

    /// The Word package's text as a string: its parts are stored, not compressed.
    static func package(_ items: [CollectionExportItem], options: CollectionExportOptions) -> String {
        let data = DocxCollectionExporter().documentData(
            metadata: CollectionExportMetadata(name: "Plan", note: nil, exportDate: CollectionRenderingFixtures.exportDate),
            items: items, options: options)
        return String(decoding: data, as: UTF8.self)
    }

    /// The web page for `items`.
    static func page(_ items: [CollectionExportItem], options: CollectionExportOptions, preview: Bool = false) -> String {
        var renderer = CollectionItemHTMLRenderer(options: options)
        renderer.showsSummaryPlaceholders = preview
        return renderer.pageHTML(metadata: CollectionExportMetadata(name: "Plan", note: nil), items: items)
    }

    /// The paragraphs of `package` holding `text`, each whole.
    static func paragraphs(in package: String, holding text: String) -> [String] {
        package.components(separatedBy: "<w:p>").filter { $0.contains(text) }
    }
}

// MARK: - DocumentHeadingReadingTests

/// The one reading of a heading and a dateline (L34; the design's §3.4), which every place that
/// quotes a heading reads.
@Suite("L34: the one reading of a document's heading and dateline")
struct DocumentHeadingReadingTests {

    @Test("The volume's own number is read by its form, in either form the corpus prints (J23, #2002)")
    func numberByItsForm() {
        let cases: [(String, String?, String)] = [
            ("1. Letter From President Carter to Soviet General Secretary Brezhnev", "1.",
             "Letter From President Carter to Soviet General Secretary Brezhnev"),
            ("373a. Memorandum for the Record", "373a.", "Memorandum for the Record"),
            ("No. 98. Mr. Fish to Mr. Mathews.", "No. 98.", "Mr. Fish to Mr. Mathews."),
            ("No. 75 Mr. Low to Mr. Fish.", "No. 75", "Mr. Low to Mr. Fish."),
            ("No. 194 a. Mr. Campbell to Mr. Fish.", "No. 194 a.", "Mr. Campbell to Mr. Fish."),
            ("No. 5525.—United States of America.", "No. 5525.", "United States of America."),
            ("No. 2.", "No. 2.", ""),
            ("The Chargé in the Soviet Union (Kennan) to the Secretary of State", nil,
             "The Chargé in the Soviet Union (Kennan) to the Secretary of State"),
            // Not a document's number: a decimal, a year with no stop, a bracketed page.
            ("1.5 Million Tons of Wheat", nil, "1.5 Million Tons of Wheat"),
            ("1946 Annual Report", nil, "1946 Annual Report"),
            ("[238] *No. 2.—the arman contract.", nil, "[238] *No. 2.—the arman contract."),
        ]
        for (heading, number, words) in cases {
            let split = DocumentHeadingReading.splitNumber(heading)
            #expect(split.number == number && split.words == words, "\(heading) → \(split)")
        }
    }

    @Test("A heading's call and the volume's number are apart from its words (#1992, #2002)")
    func headingWithACall() async throws {
        let reading = DocumentHeadingReading(documentNodes: try await ListShapeFixtures.ast(PlanFixtures.modern).nodes)
        #expect(reading.words == "Letter From President Carter to Soviet General Secretary Brezhnev")
        #expect(reading.number == "1." && reading.calls == ["1"])
        #expect(reading.printedHeading == "1. Letter From President Carter to Soviet General Secretary Brezhnev")
        #expect(!reading.printedHeading.contains("["), "a call is written into the heading")
        #expect(reading.dateline == "Washington, January 26, 1977.")
    }

    @Test("A dateline is read in an opener, and in a closer where there is no other, its call apart (#1994)")
    func datelines() async throws {
        let early = DocumentHeadingReading(documentNodes: try await ListShapeFixtures.ast(PlanFixtures.early).nodes)
        #expect(early.dateline == "Moscow, February 22, 1946—9 p.m.")
        #expect(early.number == nil && early.words == "The Chargé in the Soviet Union (Kennan) to the Secretary of State")
        let closer = DocumentHeadingReading(documentNodes: try await ListShapeFixtures.ast(PlanFixtures.closerDateline).nodes)
        #expect(closer.dateline == "Moscow, October 26, 1962.")
        #expect(closer.datelineCalls == ["3"])
    }

    @Test("An editorial note's heading is read inside its wrapper (#2003)")
    func editorialNote() async throws {
        let ast = try await ListShapeFixtures.ast(PlanFixtures.editorialNote)
        guard case .editorialNote? = ast.nodes.first else { Issue.record("the parser did not wrap the note"); return }
        let reading = DocumentHeadingReading(documentNodes: ast.nodes)
        #expect(reading.number == "12." && reading.words == "Editorial Note")
        // L26's rule: a note that prints no source note of its own gives no dateline.
        #expect(reading.dateline == nil)
    }

    @Test("The index's two strings read the same way, with what the index holds")
    func fromTheIndex() {
        let reading = DocumentHeadingReading(indexedHeader: " No. 98.  Mr. Fish to Mr. Mathews. ",
                                             indexedDateline: "Washington, January 1, 1873.")
        #expect(reading.number == "No. 98." && reading.words == "Mr. Fish to Mr. Mathews.")
        #expect(reading.dateline == "Washington, January 1, 1873." && reading.calls.isEmpty)
        #expect(DocumentHeadingReading(indexedHeader: "", indexedDateline: "  ").dateline == nil)
    }
}

// MARK: - CollectionDocumentPlanTests

/// One plan for three formats (L34; the design's §3.8): what each document prints, in what order and
/// under what words, decided once in the kit and drawn the same by the web page and Word (the PDF's
/// half is the app's, in `CollectionExportParityTests`).
@Suite("L34: one plan for the web page, Word and the PDF")
struct CollectionDocumentPlanTests {

    typealias F = PlanFixtures

    // MARK: The three openings

    /// The brief's kit test: for each of the three openings, which line is the document's heading, and that
    /// *As published:* is inside the volume's heading, read in the web page and in the Word package.
    @Test("Each opening says which line is the document's heading, with As published: inside the volume's, in the page and the package")
    func threeOpenings() async throws {
        let untitled = try await F.document(F.early, id: "d475", volume: "frus1946v06")
        let titled = try await F.document(F.early, id: "d475", volume: "frus1946v06", title: "The Long Telegram")
        let anchor = "doc-frus1946v06-d475"

        // The citation leads: 1.0's opening.
        let citation = CollectionDocumentPlan(document: untitled, options: CollectionExportOptions())
        #expect(citation.opening == .citation)
        #expect(citation.headingLine?.role == .citation && citation.headingLine?.headingLevel == 2)
        var html = try F.section(F.page([.document(untitled)], options: CollectionExportOptions()), anchor: anchor)
        #expect(html.contains("<h2 class=\"doc-lead\"><a href=\"https://history.state.gov/historicaldocuments/frus1946v06/d475\""))
        #expect(html.contains("<h3 class=\"doc-heading\">The Chargé in the Soviet Union"), "the volume's heading is one level down")
        #expect(!html.contains("As published"))

        // A title of the author's leads, the volume's heading one level down with As published: inside it.
        let title = CollectionDocumentPlan(document: titled, options: CollectionExportOptions())
        #expect(title.opening == .title && title.headingLine?.role == .title && title.headingLine?.text == "The Long Telegram")
        #expect(title.lines.map(\.role).prefix(3) == [.title, .citation, .address])
        html = try F.section(F.page([.document(titled)], options: CollectionExportOptions()), anchor: anchor)
        #expect(html.contains("<h2 class=\"doc-lead\">The Long Telegram</h2>"))
        #expect(html.contains("<p class=\"doc-citation\"><a href="))
        #expect(html.contains("<h3 class=\"doc-heading\"><span class=\"as-published\" data-skip=\"1\">As published: </span>The Chargé"),
                "As published: is not inside the volume's heading")
        var package = F.package([.document(titled)], options: CollectionExportOptions())
        // The contents row holds the title too; the document's own paragraph is the heading.
        let lead = F.paragraphs(in: package, holding: "The Long Telegram</w:t>").filter { $0.contains("Heading2") }
        #expect(lead.count == 1 && lead.first?.contains("<w:outlineLvl w:val=\"1\"/>") == true, "\(lead)")
        let published = F.paragraphs(in: package, holding: "As published: </w:t>")
        #expect(published.count == 1)
        #expect(published.first?.contains("<w:pStyle w:val=\"Heading3\"/><w:outlineLvl w:val=\"2\"/>") == true
                && published.first?.contains("The Chargé in the Soviet Union") == true, "\(published)")

        // The volume's heading leads: the citation is a small line before it, and the region is named by the citation.
        // L121 (the owner's answer 355; decision 9): until L121 the name was "Document 475", the citation's number
        // alone, which every volume repeats. It is now the short citation, and this fixture has none, so it is the
        // full citation, as a contents row falls back to it; `CollectionRegionNameTests` holds the rule.
        var options = CollectionExportOptions()
        options.volumeHeadingLeads = true
        let volume = CollectionDocumentPlan(document: untitled, options: options)
        #expect(volume.opening == .volumeHeading && volume.headingLine == nil, "the heading is the text's own")
        #expect(volume.lines.first(where: { $0.role == .text })?.drawing?.headingLevel == 2)
        let region = "Foreign Relations of the United States, Volume VI, Document 475"
        #expect(volume.regionName == region)
        html = try F.section(F.page([.document(untitled)], options: options), anchor: anchor)
        #expect(html.hasPrefix("<section id=\"\(anchor)\" aria-label=\"\(region)\">"), "\(html.prefix(120))")
        #expect(html.contains("<p class=\"doc-citation\">") && html.contains("<h2 class=\"doc-heading\">The Chargé"))
        package = F.package([.document(untitled)], options: options)
        let small = F.paragraphs(in: package, holding: "Document 475.</w:t>")
        #expect(small.contains { $0.contains("<w:pStyle w:val=\"DocCitation\"/><w:keepNext/>") },
                "Word does not keep the citation line with its heading (J16): \(small)")
        #expect(F.paragraphs(in: package, holding: "The Chargé in the Soviet Union (Kennan)")
            .contains { $0.contains("<w:outlineLvl w:val=\"1\"/>") }, "the volume's heading is not the document's")
    }

    @Test("Where the text does not print, a title stands over As published: and the volume's heading and dateline (#1998, J16)")
    func titleAtSummaryDepth() async throws {
        let titled = try await F.document(F.early, id: "d475", volume: "frus1946v06", depth: .summaryOnly,
                                          title: "The Long Telegram")
        let plan = CollectionDocumentPlan(document: titled, options: CollectionExportOptions())
        #expect(plan.lines.map(\.role) == [.title, .citation, .address, .volumeHeading, .dateline, .summary])
        let heading = try #require(plan.lines.first { $0.role == .volumeHeading })
        #expect(heading.label == "As published:" && heading.headingLevel == 3)
        #expect(plan.lines.first { $0.role == .dateline }?.text == "Moscow, February 22, 1946—9 p.m.")
        let html = F.page([.document(titled)], options: CollectionExportOptions())
        #expect(html.contains("<h3 class=\"doc-heading\"><span class=\"as-published\">As published: </span>The Chargé"))
        // 1.0's opening is unchanged: an untitled document at summary depth prints no volume's heading.
        let untitled = try await F.document(F.early, id: "d475", volume: "frus1946v06", depth: .summaryOnly)
        #expect(!CollectionDocumentPlan(document: untitled, options: CollectionExportOptions()).lines
            .contains { $0.role == .volumeHeading })
    }

    // MARK: The source note, once (#1991)

    @Test("The source note prints once, where the volume puts it: on the heading from 1955, as Source: before (#1991)")
    func sourceNoteOnce() async throws {
        var both = CollectionExportOptions()
        both.includeSourceNote = true
        // From 1955: the heading's note is kept among the footnotes, and the Source: line is left out.
        let modern = try await F.document(F.modern, id: "d1", sourceNote: F.modernSource)
        let modernPlan = CollectionDocumentPlan(document: modern, options: both)
        #expect(!modernPlan.lines.contains { $0.role == .sourceNote })
        var html = F.page([.document(modern)], options: both)
        #expect(html.components(separatedBy: "Carter Library, Presidential Papers").count - 1 == 2,
                "the source note's text is not in the popover and the notes list alone")
        #expect(!html.contains("class=\"source-note\""))
        // Before 1955: the labelled Source: line is kept, and the unlabelled copy and its glyph are left out.
        let early = try await F.document(F.early, id: "d475", volume: "frus1946v06", sourceNote: F.earlySource)
        let earlyPlan = CollectionDocumentPlan(document: early, options: both)
        #expect(earlyPlan.lines.contains { $0.role == .sourceNote && $0.text == F.earlySource })
        html = F.page([.document(early)], options: both)
        #expect(html.components(separatedBy: "861.00/2–2246").count - 1 == 1, "the note prints more than once")
        // The class with its element: the page's stylesheet, the reader's, names the class alone.
        #expect(!html.contains("class=\"fn-marker fn-marker-unnumbered\""), "the glyph of a note that does not print is drawn")
        #expect(html.contains("popovertarget=\"fn-doc-frus1946v06-d475-x-d475fn44\""), "note 44 stopped printing")
        let package = F.package([.document(early)], options: both)
        #expect(package.components(separatedBy: "861.00/2–2246").count - 1 == 1)
        // Footnotes off: the Source: line is the one copy, in either era, as in 1.0.
        var sourceOnly = both
        sourceOnly.includeFootnotes = false
        #expect(CollectionDocumentPlan(document: modern, options: sourceOnly).lines.contains { $0.role == .sourceNote })
        // Source note off: the footnote copy prints, as in 1.0.
        let footnotesOnly = CollectionExportOptions()
        let noLine = try await F.document(F.early, id: "d475", volume: "frus1946v06")
        #expect(F.page([.document(noLine)], options: footnotesOnly).contains("class=\"fn-marker fn-marker-unnumbered\""))
    }

    // MARK: A call with no note behind it (#2007)

    @Test("With footnotes off a call is the volume's number as text, and no button names a missing note (#2007)")
    func callsAsText() async throws {
        var off = CollectionExportOptions()
        off.includeFootnotes = false
        let early = try await F.document(F.early, id: "d475", volume: "frus1946v06")
        let html = try F.section(F.page([.document(early)], options: off), anchor: "doc-frus1946v06-d475")
        #expect(!html.contains("popovertarget"), "a call is still a button with no popover behind it")
        #expect(html.contains("[13]<sup class=\"fn-call\" data-skip=\"1\">44</sup>")
                && html.contains("<sup class=\"fn-call\" data-skip=\"1\">45</sup>"), "the volume's numbers are gone")
        #expect(!html.contains("fn-glyph") && !html.contains("\u{2022}"), "a mark of the app's own stays without its note")
        // The serializer's reader path is unchanged: every note, every call a button.
        let model = try #require(early.renderModel)
        let reader = FRUSRenderNodeHTMLSerializer().serialize(model)
        #expect(reader.components(separatedBy: "popovertarget=").count - 1 == 3)
    }

    // MARK: Word prints the volume's numbers (#2001)

    @Test("Word prints the volume's number at a call and at its note, never its own count (#2001)")
    func wordCustomMarks() async throws {
        let early = try await F.document(F.early, id: "d475", volume: "frus1946v06")
        let package = F.package([.document(early)], options: CollectionExportOptions())
        #expect(package.contains("[13]</w:t></w:r><w:r><w:rPr><w:rStyle w:val=\"FootnoteReference\"/></w:rPr>"
                                 + "<w:footnoteReference w:customMarkFollows=\"1\" w:id=\"2\"/>"
                                 + "<w:t xml:space=\"preserve\">44</w:t></w:r>"), "the call after [13] is not 44")
        #expect(package.contains("<w:footnote w:id=\"2\">"))
        let notes = try #require(package.range(of: "<w:footnotes")).lowerBound
        let notesPart = String(package[notes...])
        #expect(notesPart.contains("<w:rStyle w:val=\"FootnoteReference\"/></w:rPr><w:t xml:space=\"preserve\">44</w:t></w:r>"))
        #expect(notesPart.contains("<w:t xml:space=\"preserve\">45</w:t>"))
        #expect(!package.contains("<w:footnoteRef/>"), "a note opens on Word's own count")
        // The unnumbered source note, printed among the footnotes here, is marked as the PDF marks it.
        #expect(notesPart.contains("<w:t xml:space=\"preserve\">\u{2022}</w:t>"))
    }

    // MARK: No placeholder in an export (J10)

    @Test("A requested headnote with nothing stored prints nothing in an export, and its placeholder in the preview (J10)")
    func noPlaceholderInAnExport() async throws {
        let doc = try await F.document(F.modern, id: "d1", includeHeadnote: true, headnote: nil)
        let missing = "generate one in the document view"
        #expect(!F.page([.document(doc)], options: CollectionExportOptions()).contains(missing))
        #expect(!F.package([.document(doc)], options: CollectionExportOptions()).contains(missing))
        #expect(F.page([.document(doc)], options: CollectionExportOptions(), preview: true).contains(missing))
        #expect(!CollectionDocumentPlan(document: doc, options: CollectionExportOptions()).lines.contains { $0.role == .headnote })
    }

    // MARK: One heading rule for every level (J32)

    @Test("Each heading takes its level in the collection's outline, in the page and the package (J32)")
    func headingLevels() async throws {
        let doc = try await F.document(F.modern, id: "d1", title: "The first letter")
        let items: [CollectionExportItem] = [.heading("Part", level: 1), .heading("Chapter", level: 2),
                                             .heading("Section", level: 3), .document(doc)]
        let plan = CollectionExportPlan(items: items, options: CollectionExportOptions())
        #expect(plan.items.map(\.headingLevel) == [2, 3, 4, 5])
        let drawing = try #require(plan.items[3].document?.lines.first { $0.role == .text }?.drawing)
        #expect(drawing.headingLevel == 6 && drawing.attachmentHeadingLevel == 7 && drawing.notesHeadingLevel == 6)
        let html = F.page(items, options: CollectionExportOptions())
        #expect(html.contains("<h5 class=\"doc-lead\">The first letter</h5>"))
        #expect(html.contains("<h6 class=\"doc-heading\"><span class=\"as-published\" data-skip=\"1\">As published: </span>1. Letter From"))
        #expect(html.contains("<p class=\"attachment-heading\" role=\"heading\" aria-level=\"7\">Enclosure</p>"),
                "past six levels a heading is not drawn as a paragraph with its level")
        #expect(html.contains("<h6 class=\"fn-section-heading\">Footnotes</h6>"))
        let package = F.package(items, options: CollectionExportOptions())
        // The heading's paragraph, not the contents' row that names it first.
        #expect(F.paragraphs(in: package, holding: ">Chapter</w:t>").contains { $0.contains("<w:pStyle w:val=\"SectionHeading2\"/>") })
        #expect(F.paragraphs(in: package, holding: ">The first letter</w:t>").contains { $0.contains("<w:outlineLvl w:val=\"4\"/>") })
        #expect(F.paragraphs(in: package, holding: ">Enclosure</w:t>").first?.contains("<w:outlineLvl w:val=\"6\"/>") == true)
    }

    // MARK: The contents rows (#1993, #1994, #1998, #2002, J46)

    @Test("The contents rows number the documents alone, alike in the page and the package (#1993)")
    func contentsNumbers() async throws {
        let first = try await F.document(F.modern, id: "d1")
        let second = try await F.document(F.early, id: "d475", volume: "frus1946v06")
        let items: [CollectionExportItem] = [
            .heading("Part One", level: 1), .document(first), .heading("Part Two", level: 1), .document(second),
            .generated(CollectionGeneratedBlock(type: .bibliography, title: "Bibliography", rows: [])),
        ]
        let rows = CollectionContentsRow.rows(for: items, style: .citation)
        #expect(rows.map(\.number) == [nil, 1, nil, 2, nil])
        let html = F.page(items, options: CollectionExportOptions())
        #expect(html.contains("<ol role=\"list\">"))
        #expect(html.contains("<span class=\"toc-number\">1.</span>") && html.contains("<span class=\"toc-number\">2.</span>"))
        #expect(!html.contains("<span class=\"toc-number\">3.</span>"), "a section or a block is numbered")
        let package = F.package(items, options: CollectionExportOptions())
        #expect(package.contains("<w:t xml:space=\"preserve\">2. </w:t></w:r><w:r><w:rPr></w:rPr><w:t xml:space=\"preserve\">Foreign Relations"))
        // Each row links to its entry, and ends at its words: in the Word and Pages run no application
        // filled a page field (the owner's choice of 2026-11-27, Drop the field).
        #expect(package.contains("<w:hyperlink w:anchor=\"frus_row_4\" w:history=\"1\">"))
        #expect(package.contains("<w:bookmarkStart w:id=\"4\" w:name=\"frus_row_4\"/>"))
        #expect(!package.contains("PAGEREF") && !package.contains("w:leader=\"dot\""))
        #expect(!package.contains("TOC \\o"), "Word's contents is still a field it rebuilds from the styles")
    }

    @Test("A Header & Dateline row reads the heading's words and the dateline, never a second number (#1994, #2002)")
    func headerAndDatelineRows() async throws {
        let modern = try await F.document(F.modern, id: "d1")
        let early = try await F.document(F.early, id: "d475", volume: "frus1946v06")
        let closer = try await F.document(F.closerDateline, id: "d9")
        let rows = CollectionContentsRow.rows(for: [.document(modern), .document(early), .document(closer)],
                                              style: .headerAndDateline)
        #expect(rows.map(\.numberedText) == [
            "1. Letter From President Carter to Soviet General Secretary Brezhnev — Washington, January 26, 1977.",
            "2. The Chargé in the Soviet Union (Kennan) to the Secretary of State — Moscow, February 22, 1946—9 p.m.",
            "3. Letter From Chairman Khrushchev to President Kennedy — Moscow, October 26, 1962.",
        ])
        let noLines = rows.allSatisfy { $0.lines.isEmpty }
        #expect(noLines)
    }

    @Test("A titled row has As published: and the volume's heading under it, and the citation after them in Citation style (#1998, J46)")
    func titledRows() async throws {
        let titled = try await F.document(F.modern, id: "d1", title: "The first letter")
        let byHeader = CollectionContentsRow.rows(for: [.document(titled)], style: .headerAndDateline)[0]
        #expect(byHeader.text == "The first letter")
        #expect(byHeader.lines == ["As published: 1. Letter From President Carter to Soviet General Secretary Brezhnev — Washington, January 26, 1977."])
        let byCitation = CollectionContentsRow.rows(for: [.document(titled)], style: .citation)[0]
        #expect(byCitation.lines == ["As published: 1. Letter From President Carter to Soviet General Secretary Brezhnev",
                                     "Foreign Relations of the United States, _Volume VI_, Document 1."])
        let html = F.page([.document(titled)], options: CollectionExportOptions())
        #expect(html.contains("<span class=\"toc-line\">As published: 1. Letter From President Carter"))
    }

    /// L49 (the owner's "Wherever a document repeats"): a row cites its document by the short form the assembly made,
    /// under the author's title too, since the export prints the full citation at the document's head; a document
    /// made with no short form, as a host may make one, keeps the full citation, as every row did before L49.
    @Test("A row cites its document by the short form, under a title too, and in full where none was made (L49)")
    func shortFormRows() {
        let full = "_Foreign Relations of the United States_, 1946, Eastern Europe, The Soviet Union, Volume VI, Document 475."
        let short = "_FRUS_, 1946, vol. VI, doc. 475."
        func document(title: String? = nil, shortCitation: String) -> CollectionExportDocument {
            CollectionExportDocument(documentId: "d475", volumeId: "frus1946v06", sortOrder: 0,
                                     title: "frus1946v06 — d475", titleOverride: title, bodyText: "",
                                     citation: full, shortCitation: shortCitation,
                                     header: "475. The Chargé in the Soviet Union (Kennan) to the Secretary of State")
        }
        func row(_ doc: CollectionExportDocument) -> CollectionContentsRow {
            CollectionContentsRow.rows(for: [.document(doc)], style: .citation)[0]
        }
        #expect(row(document(shortCitation: short)).text == short)
        let titled = row(document(title: "The Long Telegram", shortCitation: short))
        #expect(titled.text == "The Long Telegram")
        #expect(titled.lines == ["As published: 475. The Chargé in the Soviet Union (Kennan) to the Secretary of State",
                                 short], "\(titled.lines)")
        #expect(row(document(shortCitation: "")).text == full)
    }

    // MARK: #2005 and decision 165

    @Test("A headnote the app's model wrote names the model among the export's sources (#2005)")
    func generatedHeadnoteSource() async throws {
        var doc = try await F.document(F.modern, id: "d1", includeHeadnote: true, headnote: "The President writes early.")
        #expect([CollectionExportItem.document(doc)].provenanceSources.contains(.appModel))
        doc = try await F.document(F.modern, id: "d1", includeHeadnote: true, headnote: nil)
        #expect(![CollectionExportItem.document(doc)].provenanceSources.contains(.appModel), "a headnote that does not print")
        let written = CollectionExportDocument(documentId: "d1", volumeId: "v", sortOrder: 0, title: "t", bodyText: "",
                                               includeHeadnote: true, headnoteText: "Mine.", headnoteAuthorship: .userWritten)
        #expect(![CollectionExportItem.document(written)].provenanceSources.contains(.appModel))
    }

    @Test("A citation record's title names the document's number once, and no call (decision 165)")
    func recordTitles() async throws {
        let volume = FRUSVolumeMetadata(title: "Foreign Relations of the United States, 1977–1980, Volume VI, Soviet Union",
                                        editors: [], generalEditor: nil, publicationDate: "2013",
                                        publicationPlace: "Washington", publisher: "GPO")
        func title(_ header: String, _ number: String?) -> String {
            ZoteroJSONExporter.makeItem(document: FRUSDocumentMetadata(documentId: "d1", documentNumber: number,
                                                                       header: header, dateline: nil),
                                        volume: volume, year: "2013", url: nil, isEditorialNote: false).title
        }
        #expect(title("1. Letter From President Carter to Soviet General Secretary Brezhnev", "1")
                == "Document 1: Letter From President Carter to Soviet General Secretary Brezhnev")
        #expect(title("No. 98. Mr. Fish to Mr. Mathews.", "100") == "Document 100: Mr. Fish to Mr. Mathews.")
        #expect(title("No. 2.", "95") == "Document 95: No. 2.", "a heading that is its number alone")
        #expect(title("No. 98. Mr. Fish to Mr. Mathews.", nil) == "No. 98. Mr. Fish to Mr. Mathews.")
        #expect(title("", "7") == "Document 7: d1")
        // The collection's record of the fixture reads its heading through the one reading: no "[1]".
        let doc = try await F.document(F.modern, id: "d1")
        #expect(!doc.header.contains("["))
    }
}

// MARK: - CollectionFactsPlanTests (L43)

/// The new facts a collection's plan reads (L43): the author's date line under a title, the collection's own words
/// for the export's labels, and the options a collection's values give.
@Suite("L43: the date line, the collection's words and its facts in the plan")
struct CollectionFactsPlanTests {

    typealias F = PlanFixtures

    /// `doc` with `dateLine`, as the assembly resolves an entry that stores one.
    static func withDateLine(_ doc: CollectionExportDocument, _ dateLine: String?) -> CollectionExportDocument {
        CollectionExportDocument(
            documentId: doc.documentId, volumeId: doc.volumeId, sortOrder: doc.sortOrder, bodyDepth: doc.bodyDepth,
            title: doc.title, titleOverride: doc.titleOverride, dateLine: dateLine, bodyText: doc.bodyText,
            noteTexts: doc.noteTexts, citation: doc.citation, historyStateGovURL: doc.historyStateGovURL,
            renderModel: doc.renderModel, header: doc.header, dateline: doc.dateline,
            sourceNoteText: doc.sourceNoteText, includeHeadnote: doc.includeHeadnote, headnoteText: doc.headnoteText,
            relatedDocumentCitations: doc.relatedDocumentCitations)
    }

    /// Decision 163, the design's §3.3: the author's date line stands under their title, above the citation and the
    /// words *As published:*, in the plan, the web page and Word.
    @Test("The author's date line stands under the title, above the citation, in the plan, the page and Word")
    func dateLineUnderTitle() async throws {
        let titled = Self.withDateLine(
            try await F.document(F.early, id: "d475", volume: "frus1946v06", title: "The Long Telegram"),
            "  Moscow, 22 February 1946 ")
        let plan = CollectionDocumentPlan(document: titled, options: CollectionExportOptions())
        #expect(plan.lines.map(\.role).prefix(4) == [.title, .titleDateLine, .citation, .address])
        #expect(plan.lines[1].text == "Moscow, 22 February 1946", "trimmed")
        #expect(plan.lines[1].headingLevel == nil, "the date line is no heading")

        let html = try F.section(F.page([.document(titled)], options: CollectionExportOptions()),
                                 anchor: "doc-frus1946v06-d475")
        let title = try #require(html.range(of: "<h2 class=\"doc-lead\">The Long Telegram</h2>"))
        let line = try #require(html.range(of: "<p class=\"dateline title-date-line\">Moscow, 22 February 1946</p>"))
        let published = try #require(html.range(of: "As published: </span>"))
        #expect(title.upperBound <= line.lowerBound && line.upperBound <= published.lowerBound, "out of order")

        let package = F.package([.document(titled)], options: CollectionExportOptions())
        let paragraphs = F.paragraphs(in: package, holding: "Moscow, 22 February 1946</w:t>")
        #expect(paragraphs.contains { $0.contains("<w:pStyle w:val=\"Dateline\"/>") }, "\(paragraphs)")

        let row = CollectionContentsRow.rows(for: [.document(titled)], style: .citation)[0]
        #expect(row.text == "The Long Telegram — Moscow, 22 February 1946", "the row names the title and its date line")
    }

    /// The third review's J41: a date line is given only under a title, and one stored without a title, as 1.0 leaves
    /// it when a title is cleared, prints nowhere: not in the plan, the page, Word or the contents row.
    @Test("A date line with no title prints nowhere (J41)")
    func dateLineWithoutTitle() async throws {
        let untitled = Self.withDateLine(try await F.document(F.early, id: "d475", volume: "frus1946v06"),
                                         "Moscow, 22 February 1946")
        #expect(untitled.printedDateLine == nil)
        let plan = CollectionDocumentPlan(document: untitled, options: CollectionExportOptions())
        #expect(!plan.lines.contains { $0.role == .titleDateLine })
        #expect(!F.page([.document(untitled)], options: CollectionExportOptions()).contains("22 February 1946"))
        #expect(!F.package([.document(untitled)], options: CollectionExportOptions()).contains("22 February 1946"))
        let row = CollectionContentsRow.rows(for: [.document(untitled)], style: .headerAndDateline)[0]
        #expect(!row.text.contains("22 February"))
        // An empty date line under a title prints nothing either.
        let blank = Self.withDateLine(try await F.document(F.early, id: "d475", volume: "frus1946v06",
                                                           title: "The Long Telegram"), "   ")
        #expect(blank.printedDateLine == nil)
    }

    /// The design's §5.2: the collection's own words print where the app's would, in the plan's labels and the
    /// contents heading of the page and Word; *Source:* and *As published:* are not the author's to change.
    @Test("The collection's own words print over the headnote, summary, See also, research note and contents")
    func wordingPrints() async throws {
        var json: String?
        for (label, word) in [(CollectionWording.Label.headnote, "Abstract"), (.researchNote, "Commentary"),
                              (.seeAlso, "Compare"), (.contents, "Documents"), (.bibliography, "Works Cited")] {
            json = CollectionWording.updating(json, label: label, with: word)
        }
        var options = CollectionExportOptions()
        options.wording = CollectionWording(json: json)
        let base = try await F.document(F.early, id: "d475", volume: "frus1946v06", sourceNote: F.earlySource,
                                        notes: ["My note."], includeHeadnote: true, headnote: "Kennan's answer.")
        let doc = CollectionExportDocument(
            documentId: base.documentId, volumeId: base.volumeId, sortOrder: 0, title: base.title, bodyText: base.bodyText,
            noteTexts: base.noteTexts, citation: base.citation, historyStateGovURL: base.historyStateGovURL,
            renderModel: base.renderModel, header: base.header, dateline: base.dateline,
            sourceNoteText: base.sourceNoteText, includeHeadnote: true, headnoteText: "Kennan's answer.",
            relatedDocumentCitations: ["Foreign Relations of the United States, Document 473."])
        let plan = CollectionDocumentPlan(document: doc, options: options)
        #expect(plan.lines.first { $0.role == .headnote }?.label == "Abstract")
        #expect(plan.lines.first { $0.role == .researchNote }?.label == "Commentary")
        #expect(plan.lines.first { $0.role == .seeAlso }?.label == "Compare")
        #expect(plan.lines.first { $0.role == .sourceNote }?.label == CollectionDocumentPlan.sourceLabel, "Source: is fixed")

        #expect(F.page([.document(doc)], options: options).contains("<h2>Documents</h2>"))
        #expect(F.package([.document(doc)], options: options).contains(">Documents</w:t>"))
        // The app's words where the collection has none.
        #expect(F.page([.document(doc)], options: CollectionExportOptions()).contains("<h2>Contents</h2>"))

        // A block takes the collection's word for its title, and keeps the app's where there is none.
        let block = CollectionGeneratedBlock(type: .bibliography, title: CollectionGeneratedBlockType.bibliography.displayName,
                                             rows: [])
        #expect(CollectionContentAssembly.worded(block, options: options).title == "Works Cited")
        let chronology = CollectionGeneratedBlock(type: .chronology, title: "Chronology", rows: [])
        #expect(CollectionContentAssembly.worded(chronology, options: options).title == "Chronology")
    }

    /// The design's §7.3, the first review's first finding: the labels are one map, read and written as a plain map,
    /// so a build that does not know a label's name carries it through an edit of another.
    @Test("A label this build does not know survives an edit of another")
    func unknownLabelSurvives() throws {
        let later = #"{"marginalia":"Margin notes","headnote":"Abstract"}"#
        let edited = try #require(CollectionWording.updating(later, label: .contents, with: "Documents"))
        let map = try JSONDecoder().decode([String: String].self, from: Data(edited.utf8))
        #expect(map == ["marginalia": "Margin notes", "headnote": "Abstract", "contents": "Documents"])
        // Emptying a label, or giving it the app's own word, returns it to the app's word; the rest stay.
        let cleared = try #require(CollectionWording.updating(edited, label: .headnote, with: "  "))
        #expect(CollectionWording(json: cleared).ownWord(for: .headnote) == nil)
        #expect(CollectionWording(json: cleared).storedWords["marginalia"] == "Margin notes")
        let appWord = CollectionWording.updating(cleared, label: .contents, with: CollectionWording.Label.contents.appWord)
        #expect(CollectionWording(json: appWord).ownWord(for: .contents) == nil)
        #expect(CollectionWording(json: appWord).storedWords == ["marginalia": "Margin notes"])
        // The last own word gone leaves nothing to store; a value that is not a map reads as the app's words.
        #expect(CollectionWording.updating(#"{"contents":"Documents"}"#, label: .contents, with: "") == nil)
        #expect(CollectionWording(json: "not json").text(for: .summary) == CollectionWording.Label.summary.appWord)
        #expect(CollectionWording(json: later).rewordedLabels == [.headnote])
    }

    /// The options a collection's values give (L43): each fact read as 1.0 prints where it is absent or unknown.
    @Test("A collection's values give its style, opening, words and See also; absent ones read as 1.0's")
    func optionsReadTheFacts() {
        let untouched = CollectionExportOptions(composing: CollectionExport(id: UUID(), name: "1.0's", projectIds: [],
                                                                            entries: []))
        #expect(untouched.citationStyle == .historyAtState && !untouched.volumeHeadingLeads)
        #expect(untouched.wording == CollectionWording() && !untouched.includeRelatedDocumentsDefault)

        let set = CollectionExportOptions(composing: CollectionExport(
            id: UUID(), name: "1.1's", projectIds: [], entries: [], citationStyle: "turabian", opening: "volumeHeading",
            labelsJSON: #"{"contents":"Documents"}"#, defaultIncludeRelatedDocuments: true))
        #expect(set.citationStyle == .turabian && set.volumeHeadingLeads && set.includeRelatedDocumentsDefault)
        #expect(set.wording.text(for: .contents) == "Documents")

        let unknown = CollectionExportOptions(composing: CollectionExport(
            id: UUID(), name: "A later build's", projectIds: [], entries: [], citationStyle: "mla", opening: "margin"))
        #expect(unknown.citationStyle == .historyAtState && !unknown.volumeHeadingLeads)
    }
}

// MARK: - CollectionDocumentCopyAnchorTests

/// A document entered twice is two places on the web page (L36, #2004): each copy has its own section,
/// contents row and note ids, and a document entered once keeps the anchor it has always had.
@Suite("L36: a document entered twice is two places on the web page (#2004)")
struct CollectionDocumentCopyAnchorTests {

    private typealias F = PlanFixtures

    /// The values of every `attribute="…"` in `html`, in order.
    static func values(of attribute: String, in html: String) -> [String] {
        var values: [String] = []
        var rest = html[...]
        while let start = rest.range(of: " \(attribute)=\"") {
            let tail = rest[start.upperBound...]
            guard let end = tail.firstIndex(of: "\"") else { break }
            values.append(String(tail[..<end]))
            rest = tail[end...]
        }
        return values
    }

    /// The page's contents list, from `<nav>` to `</nav>`.
    static func contents(_ html: String) throws -> String {
        let start = try #require(html.range(of: "<nav>"))
        let end = try #require(html.range(of: "</nav>", range: start.upperBound..<html.endIndex))
        return String(html[start.lowerBound..<end.upperBound])
    }

    @Test("Each id is written once, each contents row leads to its own copy, and the second copy's calls open its own notes")
    func aDocumentEnteredTwiceIsTwoPlaces() async throws {
        let doc = try await F.document(F.modern, id: "d1", sourceNote: F.modernSource)
        let items: [CollectionExportItem] = [.document(doc), .heading("Part Two", level: 1), .document(doc)]
        for preview in [false, true] {
            let page = preview ? "the preview" : "the export"
            let html = F.page(items, options: CollectionExportOptions(), preview: preview)
            let ids = Self.values(of: "id", in: html)
            let repeated = Set(ids.filter { id in ids.filter { $0 == id }.count > 1 }).sorted()
            #expect(repeated.isEmpty, "\(page) writes these ids more than once: \(repeated)")
            // The section's row leads to its heading since L112 (#2109); the documents' rows are this test's.
            let rows = Self.values(of: "href", in: try Self.contents(html))
                .filter { $0.hasPrefix("#doc-") }.map { String($0.dropFirst()) }
            #expect(rows == ["doc-frus1977-80v06-d1", "doc-frus1977-80v06-d1_2"],
                    "\(page)'s contents rows lead to \(rows)")
            for row in rows {
                #expect(html.contains("<section id=\"\(row)\""), "\(page) has no section for its row \(row)")
            }
            guard rows.count == 2, rows[0] != rows[1] else { continue }
            let second = try F.section(html, anchor: rows[1])
            let calls = Self.values(of: "popovertarget", in: second)
            #expect(!calls.isEmpty, "\(page)'s second copy has no note call to follow")
            let own = Set(Self.values(of: "id", in: second))
            for call in calls {
                #expect(own.contains(call), "in \(page) a call in the second copy opens \(call), outside it")
            }
        }
    }

    @Test("A document entered once keeps the anchor it has always had, and so do its notes")
    func aDocumentEnteredOnceKeepsItsAnchor() async throws {
        let doc = try await F.document(F.modern, id: "d1", sourceNote: F.modernSource)
        let other = try await F.document(F.early, id: "d475", volume: "frus1946v06")
        let html = F.page([.document(doc), .document(other)], options: CollectionExportOptions())
        #expect(html.contains("<section id=\"doc-frus1977-80v06-d1\""))
        #expect(html.contains("<section id=\"doc-frus1946v06-d475\""))
        #expect(!html.contains("d1_") && !html.contains("d475_"), "a document entered once was numbered as a copy")
        #expect(Self.values(of: "popovertarget", in: html).allSatisfy { $0.hasPrefix("fn-doc-frus1977-80v06-d1-") || $0.hasPrefix("fn-doc-frus1946v06-d475-") },
                "a note's id is no longer scoped by its document's anchor")
    }

    @Test("The numbering is by anchor: a third entry is _3, and two ids the sanitiser writes alike are two places too")
    func theNumberingIsByAnchor() {
        let keys: [(volumeId: String, documentId: String)] = [
            ("frus1946v06", "d475"), ("frus1946v06", "d1"), ("frus1946v06", "d475"), ("frus1946v06", "d475"),
            ("frus1946v06", "a_b"), ("frus1946v06", "a-b"),
        ]
        #expect(CollectionItemHTMLRenderer.anchorIds(forKeys: keys) == [
            "doc-frus1946v06-d475", "doc-frus1946v06-d1", "doc-frus1946v06-d475_2", "doc-frus1946v06-d475_3",
            "doc-frus1946v06-a-b", "doc-frus1946v06-a-b_2",
        ])
        #expect(CollectionItemHTMLRenderer.anchorIds(forKeys: []).isEmpty)
    }
}

// MARK: - CollectionRegionNameGapTests (L121)

/// L121, shown first (decision 183): where the volume's heading leads (J16), each document's region is a landmark a
/// reader moves by, and no two regions of an export may share a name (#2199). Before L121 the kit named a region by its
/// citation's number alone (`CollectionDocumentPlan.regionName`), and each volume numbers its documents from 1, so
/// document 1 of two volumes was two regions named "Document 1", and so was one document entered twice (decision A4).
/// The web edition's browser test found it on the preview, which draws the page the HTML export writes, as axe-core's
/// `landmark-unique`.
///
/// The tests hold no naming rule: only that the names differ, in the export's plan and on the page, the export's and
/// the preview's. Written against the code before L121 and run on it, where both fail at each of their three places: the
/// plan, the export and the preview each name two regions "Document 1". `CollectionRegionNameTests` holds L121's rule.
///
/// Version history:
///   1.0 — L121: initial implementation
@Suite("L121, shown first: where the volume's heading leads, no two documents' regions share a name")
struct CollectionRegionNameGapTests {

    private typealias F = PlanFixtures

    /// The volume's heading leads, as it does in a new collection (decision 159).
    static var options: CollectionExportOptions {
        var options = CollectionExportOptions()
        options.volumeHeadingLeads = true
        return options
    }

    /// `doc` as the assembly cites it in History at State: its full citation, and its short form (L49).
    static func cited(_ doc: CollectionExportDocument, _ citation: String, short: String) -> CollectionExportDocument {
        CollectionExportDocument(
            documentId: doc.documentId, volumeId: doc.volumeId, sortOrder: doc.sortOrder, bodyDepth: doc.bodyDepth,
            title: doc.title, bodyText: doc.bodyText, citation: citation, shortCitation: short,
            historyStateGovURL: doc.historyStateGovURL, renderModel: doc.renderModel, header: doc.header,
            dateline: doc.dateline)
    }

    /// Document 1 of two volumes, which print the same heading, and document 475 of a third.
    static func threeDocuments() async throws -> [CollectionExportDocument] {
        [
            cited(try await F.document(F.modern, id: "d1", volume: "frus1977-80v06"),
                  "_Foreign Relations of the United States_, 1977–1980, Volume VI, Soviet Union, Document 1.",
                  short: "_FRUS_, 1977–1980, vol. VI, doc. 1."),
            cited(try await F.document(F.modern, id: "d1", volume: "frus1961-63v06"),
                  "_Foreign Relations of the United States_, 1961–1963, Volume VI, Kennedy-Khrushchev Exchanges, Document 1.",
                  short: "_FRUS_, 1961–1963, vol. VI, doc. 1."),
            cited(try await F.document(F.early, id: "d475", volume: "frus1946v06"),
                  "_Foreign Relations of the United States_, 1946, Eastern Europe, The Soviet Union, Volume VI, Document 475.",
                  short: "_FRUS_, 1946, vol. VI, doc. 475."),
        ]
    }

    /// The name of each document's region on `html`, in the page's order: the `aria-label` of each `<section id="doc-…">`,
    /// or `nil` for a section with none.
    static func regionNames(in html: String) -> [String?] {
        html.components(separatedBy: "<section id=\"doc-").dropFirst().map { tail -> String? in
            let tag = tail.prefix { $0 != ">" }
            guard let start = tag.range(of: " aria-label=\"") else { return nil }
            return String(tag[start.upperBound...].prefix { $0 != "\"" })
        }
    }

    /// The names more than one region carries, sorted.
    static func repeated(_ names: [String?]) -> [String] {
        let given = names.compactMap { $0 }
        return Set(given.filter { name in given.filter { $0 == name }.count > 1 }).sorted()
    }

    /// Each region of `items` is named, and by a name of its own, in the plan, the export's page and the preview's.
    static func expectNamesOfTheirOwn(_ items: [CollectionExportItem], regions: Int) {
        let planned = CollectionExportPlan(items: items, options: options).items.compactMap(\.document).map(\.regionName)
        let named = planned.count == regions && !planned.contains(nil)
        #expect(named, "the plan names its regions \(planned)")
        let planRepeats = repeated(planned)
        #expect(planRepeats.isEmpty, "the plan names more than one region \(planRepeats): \(planned)")
        for preview in [false, true] {
            let page = preview ? "the preview" : "the export"
            let names = regionNames(in: F.page(items, options: options, preview: preview))
            #expect(names == planned, "\(page)'s regions are named \(names), where the plan says \(planned)")
            let pageRepeats = repeated(names)
            #expect(pageRepeats.isEmpty, "\(page) names more than one region \(pageRepeats): \(names)")
        }
    }

    @Test("Document 1 of two volumes and document 475 of a third: three regions, three names, in the plan and on the page")
    func twoVolumesOneNumber() async throws {
        let documents = try await Self.threeDocuments()
        Self.expectNamesOfTheirOwn(documents.map { .document($0) }, regions: 3)
    }

    @Test("One document entered twice (A4): two regions, two names, in the plan and on the page")
    func oneDocumentTwice() async throws {
        let doc = try await Self.threeDocuments()[0]
        Self.expectNamesOfTheirOwn([.document(doc), .heading("Part Two", level: 1), .document(doc)], regions: 2)
    }
}

// MARK: - CollectionRegionNameTests (L121)

/// L121's rule (the owner's answer 355): where the volume's heading leads, a document's region is named by its short
/// citation (L49), without its italics or its closing period, as a contents row names the document. Where two regions of
/// an export would share a name, as one document entered twice does (decision A4), each adds its entry's place among
/// them. Read in the export's plan, on the export's page and the preview's, and in a fragment of one item; the tagged
/// PDF's section titles are `TaggedPDFTests`' (`CollectionTests.swift`, the app's).
///
/// Version history:
///   1.0 — L121: initial implementation
@Suite("L121: a document's region is named by its short citation, apart from every other")
struct CollectionRegionNameTests {

    private typealias F = PlanFixtures
    private typealias Gap = CollectionRegionNameGapTests

    /// The names the export's plan gives `items`' regions, in order, having checked that the export's page and the
    /// preview's write the same.
    static func names(_ items: [CollectionExportItem],
                      options: CollectionExportOptions = Gap.options) -> [String?] {
        let planned = CollectionExportPlan(items: items, options: options).items.compactMap(\.document).map(\.regionName)
        for preview in [false, true] {
            let page = preview ? "the preview" : "the export"
            let written = Gap.regionNames(in: F.page(items, options: options, preview: preview))
            #expect(written == planned, "\(page)'s regions are named \(written), where the plan says \(planned)")
        }
        return planned
    }

    /// A document cited by `short` alone, as a host may make one with nothing to print.
    static func document(_ id: String, volume: String, short: String, citation: String = "",
                         title: String? = nil) -> CollectionExportDocument {
        CollectionExportDocument(documentId: id, volumeId: volume, sortOrder: 0, title: title ?? "\(volume) — \(id)",
                                 bodyText: "", citation: citation, shortCitation: short)
    }

    @Test("Document 1 of two volumes and document 475 of a third are each named by their short citations")
    func twoVolumesOneNumber() async throws {
        let documents = try await Gap.threeDocuments()
        let names = Self.names(documents.map { .document($0) })
        #expect(names == ["FRUS, 1977–1980, vol. VI, doc. 1", "FRUS, 1961–1963, vol. VI, doc. 1",
                          "FRUS, 1946, vol. VI, doc. 475"])
    }

    @Test("A document entered twice (A4) adds its entry's place to each name, and one entered once keeps its own")
    func oneDocumentTwice() async throws {
        let documents = try await Gap.threeDocuments()
        let items: [CollectionExportItem] = [.document(documents[0]), .heading("Part Two", level: 1),
                                             .document(documents[2]), .document(documents[0])]
        let names = Self.names(items)
        #expect(names == ["FRUS, 1977–1980, vol. VI, doc. 1, entry 1 of 2", "FRUS, 1946, vol. VI, doc. 475",
                          "FRUS, 1977–1980, vol. VI, doc. 1, entry 2 of 2"])
    }

    @Test("A document alone is named by its short citation, on the page and in a fragment of its own")
    func oneDocumentAlone() async throws {
        let doc = try await Gap.threeDocuments()[2]
        let names = Self.names([.document(doc)])
        #expect(names == ["FRUS, 1946, vol. VI, doc. 475"])
        let fragment = CollectionItemHTMLRenderer(options: Gap.options).itemHTML(.document(doc))
        let written = Gap.regionNames(in: fragment)
        #expect(written == ["FRUS, 1946, vol. VI, doc. 475"], "\(fragment.prefix(120))")
    }

    @Test("Where the citation or a title of the author's leads, no region is named")
    func otherOpenings() async throws {
        let documents = try await Gap.threeDocuments()
        let items: [CollectionExportItem] = [.document(documents[0]), .document(documents[1]), .document(documents[0])]
        let cited = Self.names(items, options: CollectionExportOptions())
        #expect(cited == [nil, nil, nil])
        // A title leads where the author wrote one, whatever the collection's opening (#1998).
        let titled = try await F.document(F.early, id: "d475", volume: "frus1946v06", title: "The Long Telegram")
        let named = Self.names([.document(titled), .document(titled)])
        #expect(named == [nil, nil])
    }

    @Test("The name is the contents row's words: the short form in the collection's style, else the full citation, else the title")
    func theNamesForm() {
        func name(_ doc: CollectionExportDocument) -> String? {
            CollectionDocumentPlan(document: doc, options: Gap.options).regionName
        }
        // A Chicago or Turabian collection's short form gives the volume's number in arabic figures (L49).
        let chicago = name(Self.document("d475", volume: "frus1946v06", short: "_FRUS_, 1946, vol. 6, doc. 475."))
        #expect(chicago == "FRUS, 1946, vol. 6, doc. 475")
        // A host that made no short form: the full citation, as a contents row falls back to it.
        let full = name(Self.document("d475", volume: "frus1946v06", short: "", citation:
            "_Foreign Relations of the United States_, 1946, Eastern Europe, The Soviet Union, Volume VI, Document 475."))
        #expect(full == "Foreign Relations of the United States, 1946, Eastern Europe, The Soviet Union, Volume VI, Document 475")
        // A document its volume prints without a number is named by its volume's short form.
        let unnumbered = name(Self.document("d710a-1", volume: "frus1945Berlinv02",
                                            short: "_FRUS_, The Conference of Berlin (The Potsdam Conference), 1945, vol. II."))
        #expect(unnumbered == "FRUS, The Conference of Berlin (The Potsdam Conference), 1945, vol. II")
        // Neither citation: the title, as a contents row falls back to it.
        let titled = name(Self.document("d475", volume: "frus1946v06", short: "", title: "The Long Telegram"))
        #expect(titled == "The Long Telegram")
        // None of the three: no name, and the section is written without one.
        let none = name(Self.document("d475", volume: "frus1946v06", short: "", title: ""))
        #expect(none == nil)
        // The row and the region read one rule.
        let doc = Self.document("d475", volume: "frus1946v06", short: "", title: "The Long Telegram")
        let row = CollectionContentsRow.rows(for: [.document(doc)], style: .citation)[0].text
        #expect(row == CollectionDocumentPlan.shortForm(of: doc))
    }

    @Test("Two documents named alike, as two a volume prints without numbers are, take their places too")
    func twoNamedAlike() {
        let short = "_FRUS_, The Conference of Berlin (The Potsdam Conference), 1945, vol. II."
        let names = Self.names([.document(Self.document("d710a-1", volume: "frus1945Berlinv02", short: short)),
                                .document(Self.document("d710a-2", volume: "frus1945Berlinv02", short: short))])
        #expect(names == ["FRUS, The Conference of Berlin (The Potsdam Conference), 1945, vol. II, entry 1 of 2",
                          "FRUS, The Conference of Berlin (The Potsdam Conference), 1945, vol. II, entry 2 of 2"])
    }
}

// MARK: - CollectionPartMarkTests (L45)

/// The parts of a document on the Mac's preview are the plan's lines (L45; the Collections design's §5.3): with
/// `marksParts` each line is marked with its role and its name where it stands, the text's elements in one element of
/// their own, and nothing is made a control (the third review's J33). An export, and the preview on iPhone, set no mark,
/// and `CollectionRenderingPinTests` holds the export's pages to the byte. The iPad's preview marks them too since L59,
/// and since L84 the collection's own parts are marked beside them (`CollectionFrontMatterPartTests`), and since L191 what
/// stands between and around the documents (`CollectionOutlinePartTests`).
@Suite("L45: each line of a document's plan is a part the preview marks, once and in its order")
struct CollectionPartMarkTests {

    private typealias F = PlanFixtures

    /// A document of `xml` as the assembly resolves it, with the lines `PlanFixtures.document` cannot give: the
    /// author's date line, the *See also* line and a summary at any depth.
    static func document(_ xml: String, id: String, volume: String = "frus1946v06", depth: CollectionBodyDepth = .full,
                         title: String? = nil, dateLine: String? = nil, sourceNote: String? = nil, notes: [String] = [],
                         includeHeadnote: Bool = false, headnote: String? = nil, related: [String] = [],
                         summary: String? = nil, renders: Bool = true) async throws -> CollectionExportDocument {
        let ast = try await ListShapeFixtures.ast(xml)
        var converter = ASTToRenderNodeConverter()
        let model = converter.convert(ast)
        let reading = DocumentHeadingReading(documentNodes: ast.nodes)
        return CollectionExportDocument(
            documentId: id, volumeId: volume, sortOrder: 0, bodyDepth: depth, title: "\(volume) — \(id)",
            titleOverride: title, dateLine: dateLine, bodyText: buildFlatText(from: model), noteTexts: notes,
            citation: "Foreign Relations of the United States, _Volume VI_, Document \(id.dropFirst()).",
            historyStateGovURL: "https://history.state.gov/historicaldocuments/\(volume)/\(id)",
            renderModel: renders ? model : nil, header: reading.printedHeading, dateline: reading.dateline,
            summaryText: summary, sourceNoteText: sourceNote, includeHeadnote: includeHeadnote, headnoteText: headnote,
            relatedDocumentCitations: related)
    }

    /// The page of `items`, its parts marked where `marks` says, as the preview on `preview` draws it.
    static func page(_ items: [CollectionExportItem], options: CollectionExportOptions = CollectionExportOptions(),
                     marks: Bool, preview: Bool = false) -> String {
        var renderer = CollectionItemHTMLRenderer(options: options)
        renderer.showsSummaryPlaceholders = preview
        renderer.marksParts = marks
        return renderer.pageHTML(metadata: CollectionExportMetadata(name: "Parts", note: nil), items: items)
    }

    /// The parts marked in `html`, in the page's order.
    static func parts(in html: String) -> [String] {
        CollectionDocumentCopyAnchorTests.values(of: "data-part", in: html)
    }

    /// The opening tag of each element marked as a part in `html`.
    static func markedTags(in html: String) -> [String] {
        html.components(separatedBy: "<").dropFirst().compactMap { piece in
            guard let end = piece.firstIndex(of: ">") else { return nil }
            let tag = String(piece[..<end])
            return tag.contains(" data-part=\"") ? tag : nil
        }
    }

    /// Three documents that between them hold every line a plan prints: a title, its date line, the citation as a
    /// line, the address, a headnote, the text, the *Source:* line, *See also* and a research note; the citation as
    /// the heading, with flat text; and, with the volume's heading leading, that heading and its dateline standing
    /// alone over a summary.
    static func everyLine() async throws -> [CollectionExportDocument] {
        let first = try await document(F.early, id: "d475", title: "The Long Telegram", dateLine: "Moscow, 22 February 1946",
                                       sourceNote: F.earlySource, notes: ["Kennan's own account."],
                                       includeHeadnote: true, headnote: "Kennan sets out the Soviet outlook.",
                                       related: ["Foreign Relations of the United States, _Volume VI_, Document 476."])
        let second = try await document(F.modern, id: "d1", volume: "frus1977-80v06", notes: ["A note."], renders: false)
        let third = try await document(F.early, id: "d476", depth: .summaryOnly, summary: "A summary of the reply.")
        return [first, second, third]
    }

    @Test("Each line of each document's plan is marked once, in the plan's order, and every role is among them")
    func eachLineIsAPart() async throws {
        let docs = try await Self.everyLine()
        var options = CollectionExportOptions()
        options.includeNotes = true
        var seen: Set<String> = []
        for (doc, leads) in zip(docs, [false, false, true]) {
            options.volumeHeadingLeads = leads
            let plan = CollectionDocumentPlan(document: doc, options: options)
            let html = Self.page([.document(doc)], options: options, marks: true)
            let section = try F.section(html, anchor: CollectionItemHTMLRenderer.anchorId(doc: doc))
            let marked = Self.parts(in: section)
            #expect(marked == plan.lines.map(\.role.rawValue), "\(doc.documentId) marked \(marked)")
            seen.formUnion(marked)
        }
        let every: [CollectionDocumentPlan.Role] = [.title, .titleDateLine, .citation, .address, .headnote, .volumeHeading,
                                                     .dateline, .text, .summary, .sourceNote, .seeAlso, .researchNote]
        #expect(seen == Set(every.map(\.rawValue)), "the fixtures marked \(seen.sorted()), not every role")
    }

    @Test("A part is named by its role's name, the text's elements stand in one element, and the lead heading stays its section's own child")
    func whereEachMarkStands() async throws {
        let docs = try await Self.everyLine()
        var options = CollectionExportOptions()
        options.includeNotes = true
        let html = Self.page(docs.map { .document($0) }, options: options, marks: true)
        #expect(html.contains(" data-part=\"sourceNote\" data-part-name=\"Source note\""))
        var leading = options
        leading.volumeHeadingLeads = true
        let alone = Self.page([.document(docs[2])], options: leading, marks: true)
        #expect(alone.contains(" data-part=\"dateline\" data-part-name=\"Volume’s dateline\""))
        // The serializer's elements, inside one element that carries the mark, with no space before them.
        #expect(html.contains("<div data-part=\"text\" data-part-name=\"Text\"><div class=\"frus-document\">"),
                "the text's elements do not stand in one marked element")
        // `section > .doc-lead` styles the lead heading, so it is marked where it stands and wrapped in nothing.
        let first = try F.section(html, anchor: CollectionItemHTMLRenderer.anchorId(doc: docs[0]))
        #expect(first.contains("\">\n  <h2 class=\"doc-lead\" data-part=\"title\""), "the title is not the section's first child")
        let second = try F.section(html, anchor: CollectionItemHTMLRenderer.anchorId(doc: docs[1]))
        #expect(second.contains("\">\n  <h2 class=\"doc-lead\" data-part=\"citation\""), "the citation is not the section's first child")
        let names = [CollectionDocumentPlan.Role.title, .titleDateLine, .citation, .address, .headnote, .volumeHeading,
                     .dateline, .text, .summary, .sourceNote, .seeAlso, .researchNote].map(\.partName)
        #expect(Set(names).count == names.count, "two parts share a name: \(names)")
        #expect(!names.contains { $0.isEmpty })
    }

    @Test("A part is marked, never made a control: no role, no tab stop, no button or link around it (J33)")
    func aPartIsNoControl() async throws {
        let docs = try await Self.everyLine()
        var options = CollectionExportOptions()
        options.includeNotes = true
        let html = Self.page(docs.map { .document($0) }, options: options, marks: true, preview: true)
        let tags = Self.markedTags(in: html)
        #expect(tags.count >= 12, "the page marked \(tags.count) parts")
        for tag in tags {
            let name = tag.prefix { !$0.isWhitespace }
            #expect(!["a", "button", "input", "select", "summary"].contains(String(name)), "a part is a <\(name)>")
            #expect(!tag.contains("tabindex"), "a part takes a tab stop: <\(tag)>")
            #expect(!tag.contains("role=\"button\"") && !tag.contains("role=\"link\""), "a part is a control: <\(tag)>")
        }
        // The links and footnote calls inside the parts are the page's own, as they are unmarked.
        let unmarked = Self.page(docs.map { .document($0) }, options: options, marks: false, preview: true)
        #expect(unmarked.components(separatedBy: "popovertarget=").count == html.components(separatedBy: "popovertarget=").count)
        #expect(unmarked.components(separatedBy: "<a ").count == html.components(separatedBy: "<a ").count)
    }

    @Test("The preview's placeholders are the parts they stand for: a headnote not yet written, a summary not yet made")
    func placeholdersAreTheirParts() async throws {
        let headnote = try await Self.document(F.early, id: "d475", includeHeadnote: true)
        let summary = try await Self.document(F.early, id: "d476", depth: .summaryOnly)
        let html = Self.page([.document(headnote), .document(summary)], marks: true, preview: true)
        #expect(html.contains("<div class=\"headnote\" data-part=\"headnote\""), "the missing headnote's note is not the headnote's part")
        #expect(html.contains("<div class=\"summary-placeholder\" data-part=\"summary\""), "the summary card is not the summary's part")
    }

    @Test("An export marks nothing, nor does the preview of a device that does not point")
    func nothingElseIsMarked() async throws {
        let docs = try await Self.everyLine()
        var options = CollectionExportOptions()
        options.includeNotes = true
        for preview in [false, true] {
            let html = Self.page(docs.map { .document($0) }, options: options, marks: false, preview: preview)
            #expect(!html.contains("data-part"), preview ? "the iPhone's preview marks a part" : "an export marks a part")
        }
        // A heading is no document's line, and is marked only where its row in Contents is known (L191).
        let html = Self.page([.heading("Part One", level: 1), .document(docs[1])], options: options, marks: true)
        #expect(html.contains("<h2 class=\"section-heading\" id=\"section-1\">Part One</h2>"), "a section's heading is marked")
    }
}

// MARK: - CollectionFrontMatterPartGapTests (L84)

/// L84, shown first (decision 183): *Show Parts* marks each line of a document's plan and nothing of the collection's own
/// (#2131, R9b's finding on an iPad): its title, subtitle, author line and note on the title page, and its introduction,
/// which the assembly puts before every other item (`CollectionContentAssembly.introductionItems(_:)`). The page is drawn
/// as the pointed preview draws it, the iPad's and the Mac's, its parts marked, over a collection that sets all five and
/// holds one document after a note block of its author's.
///
/// Written against the code before L84 and run on it, where both tests fail at each of their marks: the page marks the
/// document's lines and no line of the title page, and the introduction is a prose block like any other.
///
/// Version history:
///   1.0 — L84: initial implementation
///   1.1 — L84's fix: `page()` tells the renderer that the items lead with the introduction
///         (`leadsWithIntroduction`), as the preview does for a collection that has one; the code before L84 had no way
///         to say it, and the run there set nothing else
@MainActor
@Suite("L84, shown first: Show Parts marks the collection's own parts, on its title page and its introduction")
struct CollectionFrontMatterPartGapTests {

    /// A collection that sets every line of its title page.
    static let metadata = CollectionExportMetadata(name: "R9b check", note: "Read beside the Long Telegram.",
                                                   subtitle: "Kennan and the Soviet outlook", authorLine: "Jane Doe")

    /// A paragraph of prose, as the host decodes it.
    static func prose(_ text: String) -> [[ProseFormattedSpan]] {
        [[ProseFormattedSpan(text: text, bold: false, italic: false, underline: false, colorHex: nil, linkURL: nil)]]
    }

    /// The collection's introduction.
    static let introduction = prose("These telegrams set out the Soviet outlook in February 1946.")

    /// The pointed preview's page: the introduction, a note block of the author's, then d475, its parts marked, under
    /// `titlePage`'s lines.
    static func page(titlePage: CollectionExportMetadata = CollectionFrontMatterPartGapTests.metadata)
        async throws -> String {
        let doc = try await CollectionPartMarkTests.document(PlanFixtures.early, id: "d475",
                                                             sourceNote: PlanFixtures.earlySource)
        var renderer = CollectionItemHTMLRenderer()
        renderer.showsSummaryPlaceholders = true
        renderer.marksParts = true
        renderer.leadsWithIntroduction = true
        let items = CollectionContentAssembly.introductionItems(introduction)
            + [.prose(prose("A note block of the author's, between the introduction and the document.")), .document(doc)]
        return renderer.pageHTML(metadata: titlePage, items: items)
    }

    /// The opening tag that begins with `start`, the `occurrence`th on the page.
    static func openingTag(_ start: String, occurrence: Int = 1, in html: String) throws -> String {
        var found = try #require(html.range(of: start), "the page has no \(start)")
        for _ in 1..<max(occurrence, 1) {
            found = try #require(html.range(of: start, range: found.upperBound..<html.endIndex),
                                 "the page has fewer than \(occurrence) of \(start)")
        }
        let end = try #require(html.range(of: ">", range: found.lowerBound..<html.endIndex))
        return String(html[found.lowerBound..<end.upperBound])
    }

    @Test("Each line of the title page is marked as a part, with a name, on the title page")
    func titlePageLines() async throws {
        let html = try await Self.page()
        let header = try #require(html.range(of: "</header>"), "the page has no title page")
        let titlePage = String(html[..<header.lowerBound])
        let starts = ["<h1", "<p class=\"collection-subtitle\"", "<p class=\"collection-author\"",
                      "<p class=\"collection-note\""]
        for start in starts {
            let tag = try Self.openingTag(start, in: titlePage)
            #expect(tag.contains(" data-part=\"") && tag.contains(" data-part-name=\""), "unmarked: \(tag)")
        }
    }

    @Test("The introduction is marked as a part, and the author's note block after it is not")
    func introduction() async throws {
        let html = try await Self.page()
        let first = try Self.openingTag("<div class=\"prose-block\"", in: html)
        #expect(first.contains(" data-part=\"") && first.contains(" data-part-name=\""), "unmarked: \(first)")
        let second = try Self.openingTag("<div class=\"prose-block\"", occurrence: 2, in: html)
        #expect(second == "<div class=\"prose-block\">", "the note block is marked: \(second)")
    }
}

// MARK: - CollectionFrontMatterPartTests (L84)

/// The collection's own parts on the preview's page (L84; #2131): what each is marked and named, that no mark is a
/// document role's, which items stay unmarked, and that an export and the iPhone's preview mark none. The page the
/// gap suite draws is the one the iPad's and the Mac's previews draw for a collection that sets every field.
///
/// Version history:
///   1.0 — L84: initial implementation
@MainActor
@Suite("L84: the collection's own parts are marked and named apart from a document's, and an export marks none")
struct CollectionFrontMatterPartTests {

    private typealias Gap = CollectionFrontMatterPartGapTests

    /// Every role a document's plan has.
    static let everyRole: [CollectionDocumentPlan.Role] = [
        .title, .titleDateLine, .citation, .address, .headnote, .volumeHeading, .dateline, .text, .summary,
        .sourceNote, .seeAlso, .researchNote,
    ]

    @Test("The title page's four lines and the introduction lead the page's parts, in its order, each by its own mark")
    func theOrder() async throws {
        let html = try await Gap.page()
        let marked = CollectionPartMarkTests.parts(in: html)
        let own = CollectionFrontMatterPart.allCases.map(\.rawValue)
        #expect(Array(marked.prefix(own.count)) == own, "the page's first parts are \(marked.prefix(own.count))")
        let doc = try PlanFixtures.section(
            html, anchor: CollectionItemHTMLRenderer.anchorId(volumeId: "frus1946v06", documentId: "d475"))
        #expect(Array(marked.dropFirst(own.count)) == CollectionPartMarkTests.parts(in: doc),
                "a part stands outside a document's section after the title page and the introduction")
        #expect(html.contains("<h1 data-part=\"collectionName\" data-part-name=\"Collection name\">R9b check</h1>"))
        #expect(html.contains(
            "<div class=\"prose-block\" data-part=\"collectionIntroduction\" data-part-name=\"Introduction\">"))
    }

    @Test("No mark of the collection's own is a role's, and the seventeen parts' names are all different")
    func apartFromADocuments() {
        let own = Set(CollectionFrontMatterPart.allCases.map(\.rawValue))
        #expect(own.isDisjoint(with: Self.everyRole.map(\.rawValue)), "a mark of the collection's is a role's")
        let names = CollectionFrontMatterPart.allCases.map(\.partName) + Self.everyRole.map(\.partName)
        #expect(Set(names).count == names.count, "two parts share a name: \(names)")
        #expect(CollectionFrontMatterPart.allCases.map(\.partName)
                == ["Collection name", "Subtitle", "Author line", "Collection note", "Introduction"])
    }

    @Test("A note block that leads where the collection has no introduction is not marked as one")
    func whatStaysUnmarked() async throws {
        var renderer = CollectionItemHTMLRenderer()
        renderer.marksParts = true
        let stamped = CollectionExportMetadata(name: "Stamped", note: nil, projectName: "Kennan",
                                               projectResearchQuestion: "What did the telegram change?")
        let html = renderer.pageHTML(metadata: stamped, items: [.prose(Gap.prose("A note block that opens the page."))])
        #expect(try Gap.openingTag("<div class=\"prose-block\"", in: html) == "<div class=\"prose-block\">",
                "a note block is marked as the introduction where the renderer was not told the items lead with one")
        // Told so, where the first item is no prose, nothing is marked as the introduction.
        renderer.leadsWithIntroduction = true
        let doc = try await CollectionPartMarkTests.document(PlanFixtures.early, id: "d475")
        let documentFirst = renderer.pageHTML(metadata: stamped, items: [.document(doc), .prose(Gap.prose("After."))])
        #expect(!documentFirst.contains("collectionIntroduction"))
    }

    @Test("An export marks none of the collection's own parts, nor does the iPhone's preview, which marks nothing")
    func nothingElseIsMarked() async throws {
        let doc = try await CollectionPartMarkTests.document(PlanFixtures.early, id: "d475")
        let items = CollectionContentAssembly.introductionItems(Gap.introduction) + [.document(doc)]
        for preview in [false, true] {
            var renderer = CollectionItemHTMLRenderer()
            renderer.showsSummaryPlaceholders = preview
            // The flag alone marks nothing: an export never reads it.
            renderer.leadsWithIntroduction = true
            let html = renderer.pageHTML(metadata: Gap.metadata, items: items)
            #expect(!html.contains("data-part"), preview ? "the iPhone's preview marks a part" : "an export marks a part")
            #expect(renderer.headerHTML(metadata: Gap.metadata)
                    == CollectionItemHTMLRenderer().headerHTML(metadata: Gap.metadata))
        }
    }
}

// MARK: - CollectionOutlinePartTests (L191)

/// What stands between and around a collection's documents is a part of its preview's page too (L191; #2426): a section's
/// heading and a note, each by its row in Contents, and what Apparatus adds, the app's own lists, the project's lines, the
/// query log and the colophon. Until L191 the page marked none of them, so with *Show Parts* on they had no outline and a
/// click on one opened nothing. The everything collection of `CollectionRenderingFixtures` prints one of each but for the
/// lists, of which it has two.
///
/// Version history:
///   1.0 — L191 (#2426): initial implementation
@MainActor
@Suite("L191: a section's heading, a note, the app's lists, the project's lines, the query log and the colophon are parts")
struct CollectionOutlinePartTests {

    private typealias F = CollectionRenderingFixtures
    private typealias Gap = CollectionFrontMatterPartGapTests

    /// The everything collection's page as the pointed preview draws it, each item with an entry's id but for the
    /// introduction, which leads the items, and the ids.
    static func page() async throws -> (html: String, items: [CollectionExportItem], ids: [UUID?]) {
        let (metadata, items, options) = try await F.everything()
        let ids: [UUID?] = items.indices.map { $0 == 0 ? nil : UUID() }
        var renderer = CollectionItemHTMLRenderer(options: options)
        renderer.marksParts = true
        renderer.leadsWithIntroduction = true
        renderer.entryIds = ids
        return (renderer.pageHTML(metadata: metadata, items: items), items, ids)
    }

    @Test("Each heading and note carries its part's name and its entry's id, in the items' order")
    func headingsAndNotesCarryTheirRows() async throws {
        let (html, items, ids) = try await Self.page()
        let headings = zip(items, ids).compactMap { item, id -> UUID? in
            if case .heading = item { return id } else { return nil }
        }
        #expect(headings.count == 3)
        #expect(CollectionDocumentCopyAnchorTests.values(of: "data-row", in: html) == headings.map(\.uuidString))
        let first = try Gap.openingTag("<h2 class=\"section-heading\"", in: html)
        #expect(first == "<h2 class=\"section-heading\" id=\"section-1\" data-part=\"sectionHeading\" "
                + "data-part-name=\"Section heading\" data-row=\"\(headings[0].uuidString)\">")
        // The introduction keeps its own mark, and a note after it is a note.
        let note = UUID()
        var renderer = CollectionItemHTMLRenderer()
        renderer.marksParts = true
        renderer.leadsWithIntroduction = true
        renderer.entryIds = [nil, note]
        let two = renderer.pageHTML(metadata: CollectionExportMetadata(name: "Notes", note: nil),
                                    items: [.prose(Gap.introduction), .prose(Gap.prose("A note between documents."))])
        #expect(try Gap.openingTag("<div class=\"prose-block\"", in: two).contains("data-part=\"collectionIntroduction\""))
        #expect(try Gap.openingTag("<div class=\"prose-block\"", occurrence: 2, in: two)
                == "<div class=\"prose-block\" data-part=\"noteBlock\" data-part-name=\"Note block\" data-row=\"\(note.uuidString)\">")
    }

    @Test("The app's lists, the project's two lines, the query log and the colophon carry the part Apparatus sets")
    func whatApparatusAddsIsMarked() async throws {
        let (html, _, _) = try await Self.page()
        for (start, part) in [
            ("<p class=\"collection-project\"", CollectionApparatusPart.project),
            ("<p class=\"collection-project-question\"", .project),
            ("<section class=\"generated-block generated-archivalSources\"", .block(.archivalSources)),
            ("<section class=\"generated-block generated-bibliography\"", .block(.bibliography)),
            ("<section class=\"method-appendix\"", .queryLog),
            ("<footer class=\"colophon\"", .colophon),
        ] {
            let tag = try Gap.openingTag(start, in: html)
            let name = part.partName.replacingOccurrences(of: "&", with: "&amp;")
            #expect(tag == start + " data-part=\"\(part.rawValue)\" data-part-name=\"\(name)\">", "\(tag)")
        }
    }

    @Test("A passage and the contents list are no part, and no part here stands inside a document's section")
    func whatIsLeftOut() async throws {
        let (html, items, _) = try await Self.page()
        #expect(items.contains { if case .excerpt = $0 { return true } else { return false } })
        #expect(try Gap.openingTag("<figure class=\"excerpt-block", in: html).contains("data-part") == false)
        let nav = try CollectionDocumentCopyAnchorTests.contents(html)
        #expect(!nav.contains("data-part"), "the contents list is marked, so its links would lead nowhere")
        let own = Set(CollectionRowPart.allCases.map(\.rawValue) + CollectionApparatusPart.allCases.map(\.rawValue))
        for document in items.documents {
            let anchor = CollectionItemHTMLRenderer.anchorId(volumeId: document.volumeId, documentId: document.documentId)
            let parts = CollectionPartMarkTests.parts(in: try Self.ownSection(html, anchor: anchor))
            #expect(own.isDisjoint(with: parts), "\(anchor) holds \(parts)")
        }
    }

    /// The section of the page's document whose anchor is `anchor`, to the tag that closes it: it can hold others, its
    /// notes' among them. (`PlanFixtures.section` runs on to the next document, through what stands between the two.)
    private static func ownSection(_ html: String, anchor: String) throws -> String {
        let start = try #require(html.range(of: "<section id=\"\(anchor)\"")).lowerBound
        var depth = 0
        var from = start
        while let tag = html.range(of: "</?section\\b", options: .regularExpression, range: from..<html.endIndex) {
            depth += html[tag].hasPrefix("</") ? -1 : 1
            if depth == 0 { return String(html[start..<tag.upperBound]) }
            from = tag.upperBound
        }
        return try #require(nil as String?, "the section \(anchor) is never closed")
    }

    /// J33: the marks make nothing a control, so a heading stays a heading and the lists' links stay links to the keyboard
    /// and to VoiceOver.
    @Test("Every mark is unlike the others and every name too, and a marked part is no control")
    func marksAndNames() async throws {
        let marks = CollectionRowPart.allCases.map(\.rawValue) + CollectionApparatusPart.allCases.map(\.rawValue)
            + CollectionFrontMatterPart.allCases.map(\.rawValue) + CollectionFrontMatterPartTests.everyRole.map(\.rawValue)
        #expect(Set(marks).count == marks.count, "\(marks)")
        let names = CollectionRowPart.allCases.map(\.partName) + CollectionApparatusPart.allCases.map(\.partName)
            + CollectionFrontMatterPart.allCases.map(\.partName) + CollectionFrontMatterPartTests.everyRole.map(\.partName)
        #expect(Set(names).count == names.count && !names.contains(""), "two parts share a name: \(names)")
        for part in CollectionApparatusPart.allCases { #expect(CollectionApparatusPart(rawValue: part.rawValue) == part) }
        #expect(CollectionApparatusPart(rawValue: "block.atlas") == nil && CollectionApparatusPart(rawValue: "sourceNote") == nil)
        #expect(CollectionApparatusPart.allCases.count == CollectionGeneratedBlockType.allCases.count + 3)
        for tag in CollectionPartMarkTests.markedTags(in: try await Self.page().html) {
            #expect(!tag.hasPrefix("a ") && !tag.hasPrefix("button") && !tag.contains("tabindex") && !tag.contains("role=\"button\""),
                    "a part is a control: <\(tag)>")
        }
    }

    @Test("An export, and the iPhone's preview, mark none of them, and an item with no entry is left as it was")
    func nothingElseIsMarked() async throws {
        let (metadata, items, options) = try await F.everything()
        let unmarked = CollectionItemHTMLRenderer(options: options).pageHTML(metadata: metadata, items: items)
        #expect(!unmarked.contains("data-part") && !unmarked.contains("data-row"))
        // The ids alone mark nothing: an export never reads them.
        var renderer = CollectionItemHTMLRenderer(options: options)
        renderer.entryIds = items.map { _ in UUID() }
        #expect(renderer.pageHTML(metadata: metadata, items: items) == unmarked)
        // A heading and a note whose entry isn't known: nothing could be opened from them.
        renderer.marksParts = true
        renderer.entryIds = []
        let unknown = renderer.pageHTML(metadata: metadata, items: items)
        #expect(!unknown.contains("sectionHeading") && !unknown.contains("noteBlock") && unknown.contains("data-part=\"colophon\""))
    }
}

// MARK: - CollectionTemplateStepRulesTests (L44)

/// The two steps' rules over values (L44; the Collections design's §4.3): what step 1's row says of a collection's
/// documents, the line a template's choice writes, step 2's shortcuts, and the one tap on step 2's row, which only adds.
/// Decision 139's table, divided, is `CollectionTests.presetApply`'s, against the app's model.
///
/// Version history:
///   1.0 — L44: initial implementation
///   1.1 — 2026-12-16: L134 (#2249), shown first: the line after **All** and after **None** reads as the blocks it names
@Suite("The two steps' rules")
struct CollectionTemplateStepRulesTests {

    /// A new collection's seven (decision 159): 1.0's model defaults — the full text with footnotes and research notes,
    /// no source note — with the volume's heading leading.
    static let newCollection = CollectionDocumentSettings(opening: .volumeHeading, bodyDepth: .full, footnotes: true,
                                                          sourceNote: false, notes: true, highlights: false,
                                                          headnotes: false)

    /// A collection's values with nothing set, as a file from before format version 7 gives them.
    static func values(opening: String? = nil, footnoteStyle: String? = nil) -> CollectionExport {
        CollectionExport(id: UUID(), name: "Values", projectIds: [], entries: [], footnoteStyle: footnoteStyle,
                         opening: opening)
    }

    @Test("A collection's seven are read as its export reads them, an absent opening as the citation's")
    func sevenReadAsTheExportReadsThem() {
        let unset = CollectionDocumentSettings(composing: Self.values())
        #expect(unset == CollectionDocumentSettings(opening: .citation, bodyDepth: .full, footnotes: true,
                                                    sourceNote: false, notes: true, highlights: false, headnotes: false))
        // The legacy footnote style, where the pair is unset: `sourceNoteOnly` is the source note without footnotes.
        let legacy = CollectionDocumentSettings(composing: Self.values(opening: "volumeHeading",
                                                                       footnoteStyle: "sourceNoteOnly"))
        #expect(legacy.opening == .volumeHeading)
        #expect(legacy.footnotes == false && legacy.sourceNote == true)
    }

    /// The third review's J26: a new collection equals no template and ties at two between *Full text as printed* and
    /// *Summaries*; the tie goes to the one earlier in the grid, whose differences the row's line names.
    @Test("A new collection is like Full text as printed, with two settings that differ (J26)")
    func aNewCollectionIsLikeFullTextAsPrinted() throws {
        #expect(CollectionPreset.matching(Self.newCollection) == nil)
        #expect(Self.newCollection.differences(from: CollectionPreset.summaries.documents).count == 2,
                "the tie J26 measured is gone: Summaries no longer differs from a new collection at two")
        let nearest = CollectionPreset.nearest(to: Self.newCollection)
        #expect(nearest.preset == .fullTextAsPrinted)
        #expect(nearest.differences == [.sourceNote, .notes])
        let state = CollectionDocumentsState(Self.newCollection)
        #expect(state == .like(.fullTextAsPrinted, differences: [.sourceNote, .notes]))
        #expect(state.summary == "Like Full text as printed · 2 differ")
        // Each item holds a comma, so semicolons join them (#2249, L134).
        #expect(state.differencesSentence(Self.newCollection)
                == "Like Full text as printed, except Archival source note, Off; and Research notes, On.")
        #expect(CollectionPreset.suggestionOrder(for: Self.newCollection).first == .fullTextAsPrinted)
    }

    /// Decision 158: a collection that equals one of the four heading templates in 1.0 has no opening set, which reads as
    /// the citation leading, so it reads *1 differs* until its Opening is changed (the design's §4.3).
    @Test("A 1.0 collection that equals Full text as printed but for its opening reads 1 differs")
    func aCollectionFromBeforeReadsOneDiffers() {
        var settings = CollectionPreset.fullTextAsPrinted.documents
        settings.opening = .citation
        let state = CollectionDocumentsState(settings)
        #expect(state == .like(.fullTextAsPrinted, differences: [.opening]))
        #expect(state.summary == "Like Full text as printed · 1 differs")
        #expect(CollectionDocumentsState(CollectionPreset.summaries.documents).summary == "Summaries")
    }

    @Test("A choice's line says what changed, old to new, or that nothing did")
    func aChoicesLineSaysWhatChanged() {
        #expect(Self.newCollection.changeSentence(to: CollectionPreset.fullTextAsPrinted.documents)
                == "Changed Archival source note from Off to On and Research notes from On to Off.")
        let summaries = CollectionPreset.summaries.documents
        #expect(summaries.changeSentence(to: summaries)
                == "Nothing changed: this collection’s documents already had these settings.")
        #expect(CollectionPreset.citationsWithNotes.documents.changeSentence(to: CollectionPreset.summaries.documents)
                == "Changed Opening from The citation leads to The volume’s heading leads and Body depth from Index / outline to Summary only.")
    }

    @Test("Step 2's shortcuts: Suggested for a template sets its set exactly, All every block and the cloud, None none")
    func theShortcuts() {
        let current = CollectionApparatusSettings(contentsStyle: .headerAndDateline, wordCloud: false,
                                                  blocks: [.chronology])
        #expect(CollectionApparatusShortcut.suggested(.fullTextAsPrinted).applied(to: current)
                == CollectionPreset.fullTextAsPrinted.suggestedApparatus)
        let all = CollectionApparatusShortcut.all.applied(to: current)
        #expect(all.blocks == Set(CollectionGeneratedBlockType.allCases) && all.wordCloud)
        #expect(all.contentsStyle == .headerAndDateline, "All changed the contents list's style")
        let none = CollectionApparatusShortcut.none.applied(to: current)
        #expect(none.blocks.isEmpty && !none.wordCloud && none.contentsStyle == .headerAndDateline)
        #expect(CollectionApparatusShortcut.suggested(.summaries).title == "Suggested for Summaries")

        let change = CollectionApparatusChange(from: current, to: CollectionPreset.fullTextAsPrinted.suggestedApparatus)
        #expect(change.added == [.bibliography, .archivalSources, .noteOnTheText])
        #expect(change.removed == [.chronology])
        #expect(change.sentence == "Added Bibliography, Sources & Archives and Note on the Text. Removed Chronology. "
                + "Contents list from Header & Dateline to Citation.")
        #expect(CollectionApparatusChange(from: current, to: current).sentence
                == "Nothing changed: this collection already had this apparatus.")
    }

    /// L134 (#2249), shown first: after **All** the line names the nine blocks it added, and after **None** the nine it
    /// removed. *Documents Cited, Not Included* holds a comma of its own, so a list joined by commas alone read as ten
    /// blocks. The list is read as a reader reads one (``itemsAsRead(_:)``), and each item must be one block's name.
    @Test("L134 (#2249): after All, and after None, the line reads as the blocks it names", arguments: [true, false])
    func theLineReadsAsItsBlocks(_ all: Bool) throws {
        let none = CollectionApparatusSettings(contentsStyle: .citation, wordCloud: false, blocks: [])
        let every = CollectionApparatusShortcut.all.applied(to: none)
        let change = all ? CollectionApparatusChange(from: none, to: every) : CollectionApparatusChange(from: every, to: none)
        let names = (all ? change.added : change.removed).map(\.displayName)
        #expect(names.count == CollectionGeneratedBlockType.allCases.count)
        #expect(names.contains { $0.contains(",") }, "no block's name holds a comma: this test reads nothing")
        let sentence = change.sentence
        let verb = try #require(sentence.range(of: all ? "Added " : "Removed "), "\(sentence)")
        let end = try #require(sentence.range(of: ".", range: verb.upperBound..<sentence.endIndex), "\(sentence)")
        #expect(Self.itemsAsRead(String(sentence[verb.upperBound..<end.lowerBound])) == names, "\(sentence)")
    }

    /// A list as a reader reads one: at its semicolons where it has any, else at its commas, and at its last *and*.
    static func itemsAsRead(_ list: String) -> [String] {
        let separator: Character = list.contains(";") ? ";" : ","
        var items = list.split(separator: separator).map { $0.trimmingCharacters(in: .whitespaces) }
        guard let last = items.popLast() else { return [] }
        if last.hasPrefix("and ") {
            items.append(String(last.dropFirst(4)))
        } else if let and = last.range(of: " and ", options: .backwards) {
            items += [String(last[..<and.lowerBound]), String(last[and.upperBound...])]
        } else {
            items.append(last)
        }
        return items
    }

    /// L134 (#2249): the joiner itself. Commas join a list whose items hold none, as before; where any item holds one,
    /// semicolons join them all, with one before the last *and*, so a block's name with a comma stays one item. The
    /// owner's answer 592, "Use semicolons".
    @Test("L134 (#2249): a list joins with commas, or with semicolons where an item holds a comma",
          arguments: [
            ([], ""),
            (["Bibliography"], "Bibliography"),
            (["Documents Cited, Not Included"], "Documents Cited, Not Included"),
            (["Bibliography", "Chronology"], "Bibliography and Chronology"),
            (["Bibliography", "Sources & Archives", "Note on the Text"],
             "Bibliography, Sources & Archives and Note on the Text"),
            (["Documents Cited, Not Included", "Note on the Text"], "Documents Cited, Not Included; and Note on the Text"),
            (["Bibliography", "Documents Cited, Not Included", "Note on the Text"],
             "Bibliography; Documents Cited, Not Included; and Note on the Text"),
          ] as [([String], String)])
    func aListWithACommaTakesSemicolons(_ items: [String], _ joined: String) {
        #expect(CollectionTemplateWords.joined(items) == joined)
        if items.count > 1 { #expect(Self.itemsAsRead(joined) == items, "\(joined) reads as other items") }
    }

    /// The third review's J14: the one tap on step 2's row only adds, so it takes away nothing the author placed; it
    /// leaves the contents list's style, which a tap cannot add; and it is offered only where the documents are a
    /// template's.
    @Test("The one tap on step 2's row adds the suggested set and removes nothing (J14)")
    func theOneTapOnlyAdds() throws {
        let documents = CollectionPreset.fullTextWithAnnotations.documents
        let apparatus = CollectionApparatusSettings(contentsStyle: .citation, wordCloud: true,
                                                    blocks: [.bibliography])
        let offer = try #require(CollectionApparatusSettings.offer(documents: documents, apparatus: apparatus))
        #expect(offer.preset == .fullTextWithAnnotations)
        #expect(offer.adding.blocks == [.bibliography, .chronology, .personsIndex, .noteOnTheText])
        #expect(offer.adding.contentsStyle == .citation, "the one tap changed the contents list's style")
        #expect(offer.adding.wordCloud, "the one tap turned the word cloud off")
        let change = CollectionApparatusChange(from: apparatus, to: offer.adding)
        #expect(change.removed.isEmpty)
        #expect(change.addLabel == "Add Chronology, Persons Index and Note on the Text")

        #expect(CollectionApparatusSettings.offer(documents: Self.newCollection, apparatus: apparatus) == nil,
                "a collection whose documents are no template's was offered a set")
        #expect(CollectionApparatusSettings.offer(documents: documents, apparatus: offer.adding) == nil,
                "a collection with the whole set was offered it again")
    }

    @Test("A choice that follows says what it follows and what that is")
    func aChoiceSaysWhatItFollows() {
        #expect(CollectionSetting.follows(CollectionSetting.onOff(true), fromSection: true) == "Follow the section: On")
        #expect(CollectionSetting.follows(CollectionSetting.onOff(false), fromSection: false)
                == "Follow the collection: Off")
        #expect(CollectionSetting.templateSettings == [.opening, .bodyDepth, .footnotes, .sourceNote, .notes,
                                                       .highlights, .headnotes])
        #expect(Set(CollectionSetting.allCases.map(\.displayName)).count == CollectionSetting.allCases.count)
    }
}
