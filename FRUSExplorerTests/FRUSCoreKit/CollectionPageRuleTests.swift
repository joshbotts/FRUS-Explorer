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

// MARK: - CollectionPageRuleTests

/// The page (L48; the Collections design's §8.1, candidate 7) as the kit has it: the two sizes of paper, the options a
/// collection's values give, the Word package's section, footer and breaks, the printed web page's rules, and the
/// collection file's two keys. The PDF, which is the app's, is `CollectionPagePDFTests`'.
///
/// The plan's brief: held by "the PDF's page size and breaks read back, and Word's package read for its page size and
/// its footer". Before a choice is set, each format prints what it printed (J28), so every pin of the exports holds
/// (`CollectionRenderingPinTests`, which set none of the three).
///
/// Version history:
///   1.0 — L48: initial implementation
///   1.1 — L107: a page of the volume turning between two blocks breaks no page in Word, and between two tables keeps them two (#2077); printed, the web page
///          prints each note once, in its list, and its call (#2015), and the bundled print stylesheet is the page's own
///   1.2 — L112: the printed page's rules read the print layer's break, now before whatever follows a document's section,
///          which run on undoes and a new page keeps
///   1.3 — L134 (#2219): printed, a section's heading and a block of the reader's own text stay with what follows them
///   1.4 — L191: a block of a document's text that prints nothing makes no paragraph in Word (#2396); printed, every
///          heading stays with what follows it in WebKit as in Chromium, and a document closes on a margin (#2397); and in a
///          narrow window a document's text has the page's side margins alone (#2395). `CollectionWebPageRenderTests` prints
///          and measures the page in WebKit
@Suite("The page: Letter or A4, a new page for each document or run on, page numbers in Word (L48)")
struct CollectionPageRuleTests {

    typealias F = CollectionRenderingFixtures

    // MARK: Paper

    @Test("Letter is 612 by 792 points, 12240 by 15840 twentieths; A4 595.28 by 841.89, 11906 by 16838")
    func paperSizes() {
        let letter = CollectionPaperSize.letter, a4 = CollectionPaperSize.a4
        #expect(letter.widthInPoints == 612 && letter.heightInPoints == 792)
        #expect(letter.widthInTwips == 12240 && letter.heightInTwips == 15840)
        #expect(a4.widthInPoints == 595.28 && a4.heightInPoints == 841.89)
        #expect(a4.widthInTwips == 11906 && a4.heightInTwips == 16838)
        // 210 by 297 millimetres, to the hundredth of a point and to the twentieth of one.
        #expect(abs(a4.widthInPoints - 210 / 25.4 * 72) < 0.005 && abs(a4.heightInPoints - 297 / 25.4 * 72) < 0.005)
        for paper in CollectionPaperSize.allCases {
            #expect(abs(Double(paper.widthInTwips) - paper.widthInPoints * 20) < 1)
            #expect(abs(Double(paper.heightInTwips) - paper.heightInPoints * 20) < 1)
        }
        #expect(CollectionPaperSize(rawValue: "a4") == .a4 && CollectionPaperSize(rawValue: "legal") == nil)
    }

    // MARK: The options a collection's values give

    @Test("A collection's values give its two choices, an unknown break reading as none; the paper is never the collection's")
    func optionsReadTheCollectionsChoices() {
        func options(documentBreak: String?, pageNumbers: Bool?) -> CollectionExportOptions {
            CollectionExportOptions(composing: CollectionExport(
                id: UUID(), name: "The page", projectIds: [], entries: [],
                documentBreak: documentBreak, pageNumbersInWord: pageNumbers))
        }
        let none = options(documentBreak: nil, pageNumbers: nil)
        #expect(none.documentBreak == nil && none.pageNumbersInWord == false && none.paperSize == nil)
        #expect(options(documentBreak: "runOn", pageNumbers: true).documentBreak == .runOn)
        #expect(options(documentBreak: "runOn", pageNumbers: true).pageNumbersInWord)
        #expect(options(documentBreak: "newPage", pageNumbers: false).documentBreak == .newPage)
        #expect(options(documentBreak: "oddPage", pageNumbers: nil).documentBreak == nil,
                "a later build's break reads as each format's own")
        // The standard options are 1.0's page.
        let standard = CollectionExportOptions()
        #expect(standard.paperSize == nil && standard.documentBreak == nil && !standard.pageNumbersInWord)
    }

    @Test("The line under the break's control says each format's default, and what each choice prints in all three")
    func theBreaksSentences() {
        let sentences = [nil, CollectionDocumentBreak.newPage, .runOn].map(CollectionDocumentBreak.sentence(for:))
        #expect(Set(sentences).count == 3)
        #expect(sentences[0].contains("PDF") && sentences[0].contains("web page") && sentences[0].contains("Word"),
                "no choice: the line names what each format prints")
        #expect(CollectionDocumentBreak.allCases == [.newPage, .runOn])
    }

    // MARK: Word

    /// The Word package of a fixture's items under its options as `change` leaves them, as text: stored, not deflated,
    /// so each part's XML is in it as written. With `figures`, the fixture's figure images, which name a relationship.
    static func package(_ fixture: (metadata: CollectionExportMetadata, items: [CollectionExportItem],
                                    options: CollectionExportOptions),
                        figures: Bool = true,
                        _ change: (inout CollectionExportOptions) -> Void) -> String {
        var options = fixture.options
        change(&options)
        let exporter = figures ? DocxCollectionExporter(figureImages: F.FixedFigureImages()) : DocxCollectionExporter()
        let data = exporter.documentData(metadata: fixture.metadata, items: fixture.items, options: options,
                                         wordCloud: F.cloud)
        return String(decoding: data, as: UTF8.self)
    }

    /// The text from `open` to the end of `close` in `text`.
    static func part(_ text: String, from open: String, through close: String) throws -> Substring {
        let start = try #require(text.range(of: open), "no \(open)")
        let end = try #require(text[start.upperBound...].range(of: close), "no \(close) after \(open)")
        return text[start.lowerBound..<end.upperBound]
    }

    @Test("With none of the three, Word's section is 1.0's empty one, and the package has no footer")
    func wordWithNoChoice() async throws {
        let package = Self.package(try await F.plain(), figures: false) { _ in }
        #expect(package.contains("    <w:sectPr/>\n"))
        #expect(!package.contains("footer1.xml") && !package.contains("<w:pageBreakBefore/>"))
        // The plain collection, with no figure image, names no relationship, so its document declares no namespace
        // for one.
        #expect(!package.contains("xmlns:r="))
    }

    @Test("The device's paper gives Word's section that size and one-inch margins", arguments: CollectionPaperSize.allCases)
    func wordPageSize(paper: CollectionPaperSize) async throws {
        let package = Self.package(try await F.plain()) { $0.paperSize = paper }
        let section = try Self.part(package, from: "<w:sectPr>", through: "</w:sectPr>")
        #expect(section == "<w:sectPr><w:pgSz w:w=\"\(paper.widthInTwips)\" w:h=\"\(paper.heightInTwips)\"/>"
                + "<w:pgMar w:top=\"1440\" w:right=\"1440\" w:bottom=\"1440\" w:left=\"1440\" w:header=\"720\" "
                + "w:footer=\"720\" w:gutter=\"0\"/></w:sectPr>")
        #expect(!package.contains("footer1.xml"), "a paper alone asks for no footer")
    }

    @Test("Page numbers in Word: a footer part holding a PAGE field, its content type, its relationship and the section's reference")
    func wordPageNumbers() async throws {
        // No figure image, so the footer is the one relationship the document names.
        let package = Self.package(try await F.plain(), figures: false) { $0.pageNumbersInWord = true; $0.paperSize = .a4 }
        // The part, a centred paragraph whose field has no stored result, so no reader prints a wrong number.
        #expect(package.contains("word/footer1.xml"))
        let footer = try Self.part(package, from: "<w:ftr", through: "</w:ftr>")
        #expect(footer.contains("<w:jc w:val=\"center\"/>"))
        #expect(footer.contains("<w:fldChar w:fldCharType=\"begin\"/>") && footer.contains("> PAGE </w:instrText>"))
        #expect(footer.contains("<w:fldChar w:fldCharType=\"separate\"/>") && footer.contains("<w:fldChar w:fldCharType=\"end\"/>"))
        #expect(!footer.contains("<w:t>"), "the field stores a result")
        // What names it: the content type, the relationship, and the section's reference before its size.
        #expect(package.contains("<Override PartName=\"/word/footer1.xml\""))
        #expect(package.contains("officedocument.wordprocessingml.footer+xml"))
        #expect(package.contains("Id=\"rIdFooter1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/footer\" Target=\"footer1.xml\""))
        let section = try Self.part(package, from: "<w:sectPr>", through: "</w:sectPr>")
        #expect(section.hasPrefix("<w:sectPr><w:footerReference w:type=\"default\" r:id=\"rIdFooter1\"/><w:pgSz "))
        #expect(package.contains("<w:document xmlns:w=\"http://schemas.openxmlformats.org/wordprocessingml/2006/main\" xmlns:r="),
                "the document names the footer's relationship without declaring its namespace")
    }

    @Test("A new page for each: each document after the first, and the item after a document, begin a page in Word")
    func wordNewPageForEach() async throws {
        // The everything collection: prose, a heading, d7, a heading, an excerpt, a heading, d8, d9, d10, d7 again, d11,
        // an excerpt and two blocks.
        let fixture = try await F.everything()
        let breaking = Self.package(fixture) { $0.documentBreak = .newPage }
        let document = try Self.part(breaking, from: "<w:document", through: "</w:document>")
        // Every break is a paragraph property, never a run that leaves an empty paragraph on the new page, past the
        // two 1.0 writes before the word cloud and before the body.
        #expect(document.components(separatedBy: "<w:br w:type=\"page\"/>").count - 1 == 2)
        // Each of the six documents begins a page, d7 too, though a heading stands before it; and after a document,
        // the item that is not one: the heading after d7, and the excerpt after d11. The prose and the heading before
        // d7 follow the body's own break.
        let breaks = document.components(separatedBy: "<w:pageBreakBefore/>").count - 1
        #expect(breaks == 8, "\(breaks) breaks")
        /// The properties of the paragraph that holds the contents list's `row`th bookmark.
        func properties(ofRow row: Int) throws -> Substring {
            let mark = try #require(document.range(of: "w:name=\"\(DocxCollectionExporter.bookmarkName(row: row))\""))
            let open = try #require(document[..<mark.lowerBound].range(of: "<w:p>", options: .backwards))
            return document[open.lowerBound..<mark.lowerBound]
        }
        // Row 1 is the heading that opens the body, row 2 d7, row 3 the heading after it.
        #expect(!(try properties(ofRow: 1)).contains("<w:pageBreakBefore/>"), "the body's first heading breaks twice")
        #expect(try properties(ofRow: 2).contains("<w:keepNext/><w:pageBreakBefore/>"),
                "d7 does not begin a page, its properties in CT_PPr's order: the style, keep with next, the break")
        #expect(try properties(ofRow: 3).contains("<w:pageBreakBefore/>"), "the heading after d7 runs on from it")
        // The keep-with rule precedes the break wherever both are written.
        #expect(!document.contains("<w:pageBreakBefore/><w:keepNext/>"))

        // Run on, and no choice, are 1.0's: no break between items.
        for documentBreak in [CollectionDocumentBreak.runOn, nil] {
            let package = Self.package(fixture) { $0.documentBreak = documentBreak }
            #expect(!package.contains("<w:pageBreakBefore/>"))
        }
    }

    @Test("A break before a paragraph goes after its style and keep-with rules, and makes properties where it has none")
    func pageBreakBeforeIsPlacedInOrder() {
        let styled = "    <w:p>\n      <w:pPr><w:pStyle w:val=\"Heading2\"/><w:keepNext/><w:outlineLvl w:val=\"1\"/></w:pPr>\n      <w:r/>\n    </w:p>\n"
        #expect(DocxCollectionExporter.withPageBreakBefore(styled)
                == "    <w:p>\n      <w:pPr><w:pStyle w:val=\"Heading2\"/><w:keepNext/><w:pageBreakBefore/><w:outlineLvl w:val=\"1\"/></w:pPr>\n      <w:r/>\n    </w:p>\n")
        let plain = "<w:p><w:pPr><w:pStyle w:val=\"Normal\"/></w:pPr><w:r/></w:p><w:p><w:pPr><w:pStyle w:val=\"Normal\"/></w:pPr></w:p>"
        #expect(DocxCollectionExporter.withPageBreakBefore(plain)
                == "<w:p><w:pPr><w:pStyle w:val=\"Normal\"/><w:pageBreakBefore/></w:pPr><w:r/></w:p><w:p><w:pPr><w:pStyle w:val=\"Normal\"/></w:pPr></w:p>",
                "the second paragraph is left as it is")
        #expect(DocxCollectionExporter.withPageBreakBefore("<w:p><w:r/></w:p>") == "<w:p><w:pPr><w:pageBreakBefore/></w:pPr><w:r/></w:p>")
        #expect(DocxCollectionExporter.withPageBreakBefore("") == "")
    }

    /// #2077 (L107): a page of the volume turning between two blocks of a document turns no page of the Word file. Until
    /// L107 Word wrote a paragraph holding a page break wherever the volume's `<pb/>` stood between two blocks, so under
    /// every choice a document broke where its volume's page had turned, Run on's included, which asks for no break at
    /// all. A `<pb/>` inside a paragraph, a list or a note has always printed nothing, and the PDF and the web page break
    /// at none.
    @Test("A page of the volume turning between two paragraphs breaks no page in Word, under each choice",
          arguments: [CollectionDocumentBreak?.none, .runOn, .newPage])
    func wordVolumePageTurns(documentBreak: CollectionDocumentBreak?) async throws {
        let model = try await ListShapeFixtures.renderModel("""
            <div type="document" n="12" xml:id="d12"><head>12. Memorandum for the Record</head><p>The meeting began at ten.</p><pb n="13" xml:id="pg_13" facs="0013"/><p>It ended at noon.</p></div>
            """)
        let document = CollectionExportDocument(documentId: "d12", volumeId: "frus1961-63v11", sortOrder: 0, title: "d12",
                                                bodyText: buildFlatText(from: model), renderModel: model)
        let fixture = (metadata: CollectionExportMetadata(name: "", note: nil, exportDate: F.exportDate),
                       items: [CollectionExportItem.document(document)], options: CollectionExportOptions())
        let package = Self.package(fixture, figures: false) { $0.documentBreak = documentBreak }
        let between = try Self.part(package, from: "The meeting began at ten.", through: "It ended at noon.")
        #expect(!between.contains("<w:br w:type=\"page\"/>") && !between.contains("<w:pageBreakBefore/>"), "\(between)")
    }

    /// #2077's fix, where the volume's page turned between two tables (L107): the tables stay two in Word, with no break
    /// between them. Word joins two tables with nothing between them into one, and until L107 the paragraph that held
    /// the page's break kept them apart, so where it stood the package writes an empty paragraph. The 553 volumes hold 76
    /// such turns in 39 volumes, between tables that are two: `frus1969-76ve16`'s d11 has a table of 7 columns, the
    /// page's turn and one of 11.
    @Test("A page of the volume turning between two tables keeps them two tables in Word, with no break between them")
    func wordPageTurnBetweenTables() async throws {
        let model = try await ListShapeFixtures.renderModel("""
            <div type="document" n="12" xml:id="d12"><head>12. Memorandum for the Record</head><table><row><cell>The first table.</cell></row></table><pb n="13" xml:id="pg_13" facs="0013"/><table><row><cell>The second table.</cell><cell>Its second column.</cell></row></table></div>
            """)
        let document = CollectionExportDocument(documentId: "d12", volumeId: "frus1961-63v11", sortOrder: 0, title: "d12",
                                                bodyText: buildFlatText(from: model), renderModel: model)
        let fixture = (metadata: CollectionExportMetadata(name: "", note: nil, exportDate: F.exportDate),
                       items: [CollectionExportItem.document(document)], options: CollectionExportOptions())
        let package = Self.package(fixture, figures: false) { $0.documentBreak = .runOn }
        let tables = try Self.part(package, from: "The first table.", through: "The second table.")
        let gap = try Self.part(String(tables), from: "</w:tbl>", through: "<w:tbl>")
        #expect(gap.contains("<w:p"), "nothing stands between the two tables, and Word joins them: \(gap)")
        #expect(!gap.contains("<w:br w:type=\"page\"/>") && !gap.contains("<w:pageBreakBefore/>"), "\(gap)")
    }

    /// #2396 (L191): in Word an empty line stood between a document's address and its heading. The volumes before 1955 print
    /// a document's file number above its heading, where the app reads it as the source note. With *Source Note* on it
    /// prints once, in the *Source:* line (#1991), and its call prints nothing, but Word wrote that call's paragraph all the
    /// same, empty. Of the series' 314,616 documents about 188,000 print their source note there, and in the reader's own
    /// file 26 documents had the line. A block of the text that prints nothing makes no paragraph now, an empty `<p/>`
    /// included; a table's empty cell keeps the one Word asks of every cell; and where the note prints among the footnotes,
    /// its mark stands at the heading's end since L193 (the owner's answer 1050), where it had a line of its own above it.
    @Test("A source note above a document's heading leaves no empty line there in Word, and an empty cell keeps its paragraph (#2396)")
    func wordNoEmptyLineOverAHeading() async throws {
        let model = try await ListShapeFixtures.renderModel("""
            <div type="document" n="12" xml:id="d12"><note rend="inline" type="source">851A.00/50a: Telegram</note><head>The Consul at Saigon to the Secretary of State</head><p/><p>The harvest was good.</p><table><row><cell>Rice</cell><cell/></row></table></div>
            """)
        /// The Word file's paragraphs, the contents list's before the document's: each one's XML, and whether a table's cell
        /// holds it. As the app resolves a document, it carries its note for the *Source:* line only with *Source Note* on.
        func paragraphs(sourceLine: Bool) throws -> [(xml: Substring, isACells: Bool)] {
            let document = CollectionExportDocument(
                documentId: "d12", volumeId: "frus1946v08", sortOrder: 0, title: "d12", bodyText: buildFlatText(from: model),
                citation: "The citation.", historyStateGovURL: "https://history.state.gov/historicaldocuments/frus1946v08/d12",
                renderModel: model, sourceNoteText: sourceLine ? "851A.00/50a: Telegram" : nil)
            let fixture = (metadata: CollectionExportMetadata(name: "", note: nil, exportDate: F.exportDate),
                           items: [CollectionExportItem.document(document)], options: CollectionExportOptions())
            let package = Self.package(fixture, figures: false) { $0.includeSourceNote = sourceLine }
            let text = String(try Self.part(package, from: "<w:body>", through: "</w:body>"))
            var found: [(xml: Substring, isACells: Bool)] = []
            var rest = text[...]
            while let open = rest.range(of: "<w:p>"), let close = rest[open.upperBound...].range(of: "</w:p>") {
                let before = text[..<open.lowerBound]
                let cells = before.components(separatedBy: "<w:tc>").count - before.components(separatedBy: "</w:tc>").count
                found.append((rest[open.lowerBound..<close.upperBound], cells > 0))
                rest = rest[close.upperBound...]
            }
            return found
        }
        func isEmpty(_ xml: Substring) -> Bool { !xml.contains("<w:r>") }
        /// The paragraph over the document's heading.
        func overTheHeading(_ paragraphs: [(xml: Substring, isACells: Bool)]) throws -> Substring {
            let at = try #require(paragraphs.lastIndex { $0.xml.contains("The Consul at Saigon to the Secretary of State") },
                                  "the heading prints nowhere")
            try #require(at > 0, "nothing stands over the heading")
            return paragraphs[at - 1].xml
        }

        // The note prints once, in the Source line: what stands over the heading is the document's address.
        let sourced = try paragraphs(sourceLine: true)
        let line = try overTheHeading(sourced)
        #expect(line.contains("historicaldocuments/frus1946v08/d12"), "over the heading stands \(line)")
        #expect(sourced.filter { !$0.isACells && isEmpty($0.xml) }.isEmpty, "the document's text has an empty paragraph")
        #expect(sourced.filter { $0.isACells && isEmpty($0.xml) }.count == 1, "the table's empty cell lost its paragraph")
        #expect(sourced.contains { $0.xml.contains("851A.00/50a: Telegram") }, "the note prints nowhere")
        // It prints among the footnotes: its mark is at the heading's end, and the address stands over the heading here too.
        let noted = try paragraphs(sourceLine: false)
        let over = try overTheHeading(noted)
        #expect(over.contains("historicaldocuments/frus1946v08/d12"), "over the heading stands \(over)")
        let heading = try #require(noted.last { $0.xml.contains("The Consul at Saigon to the Secretary of State") }).xml
        #expect(heading.contains("<w:footnoteReference"), "the note's mark is gone: \(heading)")
        #expect(noted.filter { !$0.isACells && isEmpty($0.xml) }.isEmpty, "the document's text has an empty paragraph")
    }

    /// Word joins two tables with nothing between them, and an empty `<p/>` between two kept them apart with the empty
    /// paragraph it made until L191, which writes it no more: the paragraph that stands between any two tables
    /// (`tableSeparator`, L112) keeps them two.
    @Test("Two tables with an empty paragraph of the volume's between them stay two tables in Word")
    func wordTablesAroundAnEmptyParagraph() async throws {
        let package = try await CollectionExportPolishTests.wordPackage("""
            <div type="document" n="19" xml:id="d19"><head>19. Memorandum</head><table><row><cell>The first table.</cell></row></table><p/><table><row><cell>The second table.</cell></row></table></div>
            """)
        let tables = try Self.part(package, from: "The first table.", through: "The second table.")
        let gap = try Self.part(String(tables), from: "</w:tbl>", through: "<w:tbl>")
        let paragraphs = ["<w:p>", "<w:p/>"].reduce(0) { $0 + gap.components(separatedBy: $1).count - 1 }
        #expect(paragraphs == 1, "the two tables have \(gap) between them")
    }

    // MARK: The printed web page

    /// The print layer's own break between documents falls before whatever follows a document's section since L112, its
    /// notes with it (1.0's fell after its text alone): run on undoes it, and a new page keeps it and adds one before
    /// each document.
    @Test("The printed web page: no rule of the page's own until a choice is set, then one for that choice after the print layer's")
    func webPagePrintRules() async throws {
        #expect(CollectionItemHTMLRenderer.printBreakCSS(for: nil) == nil)
        let runOn = try #require(CollectionItemHTMLRenderer.printBreakCSS(for: .runOn))
        let newPage = try #require(CollectionItemHTMLRenderer.printBreakCSS(for: .newPage))
        let pageRule = "section[id^=\"doc-\"] + * { page-break-before: always; break-before: page; }"
        #expect(runOn.contains("@media print {\n  section[id^=\"doc-\"] + * { page-break-before: auto; break-before: auto; }"),
                "run on does not undo the print layer's break after each document")
        #expect(!runOn.contains("break-before: page"))
        #expect(newPage.contains("section[id^=\"doc-\"], section[id^=\"doc-\"] + * { break-before: page; }"))
        #expect(!newPage.contains("auto"), "a new page undoes a break")

        let fixture = try await F.everything()
        func page(_ documentBreak: CollectionDocumentBreak?) -> String {
            var options = fixture.options
            options.documentBreak = documentBreak
            return CollectionItemHTMLRenderer(options: options).pageHTML(metadata: fixture.metadata, items: fixture.items)
        }
        let unchosen = page(nil)
        #expect(!unchosen.contains("(L48)") && unchosen.contains(pageRule))
        for (choice, css) in [(CollectionDocumentBreak.runOn, runOn), (.newPage, newPage)] {
            let html = page(choice)
            let rule = try #require(html.range(of: css), "\(choice): the page does not carry its rule")
            let printLayer = try #require(html.range(of: pageRule))
            #expect(printLayer.upperBound < rule.lowerBound, "\(choice): the rule comes before the one it undoes")
            #expect(html.replacingOccurrences(of: "\n" + css, with: "") == unchosen,
                    "\(choice): the page differs from the unchosen one in more than its rule")
        }
        // Every document's section has the anchor the rule selects it by.
        for anchor in CollectionItemHTMLRenderer.anchorIds(forDocuments: fixture.items.documents) {
            #expect(anchor.hasPrefix("doc-") && unchosen.contains("<section id=\"\(anchor)\""))
        }
    }

    /// #2015 (L107): printed, a note prints once, in the list under its document's text, as the reader's own page prints
    /// it and the PDF does, and its call prints. The page writes each note it prints twice, as a popover inside the
    /// document and in that list. Until L107 the print rule showed the popovers, which kept the popover's fixed place, and
    /// hid the calls: WebKit printed every note over the first page and Chromium over every page, and each again in its
    /// list (measured on three documents of `frus1946v06` with 30 notes: 54 and 420 printings). The issue's first rule, the
    /// popovers set in the text, printed each note twice in both engines, so the popovers are hidden on paper instead,
    /// by a rule with the screen rule's selector.
    @Test("Printed, a note prints once, in the list under its document, and its call prints")
    func webPagePrintsEachNoteOnce() async throws {
        let fixture = try await F.everything()
        let html = CollectionItemHTMLRenderer(options: fixture.options).pageHTML(metadata: fixture.metadata,
                                                                                 items: fixture.items)
        let css = try Self.part(html, from: "<style>", through: "</style>")
        let paper = ReaderPageTests.rules(in: String(css)).filter { ReaderPageTests.isPrintOnly($0.atRule) }
        #expect(paper.contains { $0.selectors.contains("aside.footnote") && $0.declarations["display"] == "none" },
                "the popovers are not hidden on paper")
        for rule in paper {
            let display = rule.declarations["display"]?.replacingOccurrences(of: " !important", with: "")
            if rule.selectors.contains(where: { $0.hasSuffix(".footnote") }) {
                #expect(display == nil || display == "none", "\(rule.selectors) shows a note's popover on paper")
            }
            if rule.selectors.contains(where: { $0.hasSuffix(".fn-marker") || $0.hasSuffix(".footnotes-section")
                                                || $0.hasSuffix(".fn-list") }) {
                #expect(display != "none", "\(rule.selectors) hides a call or a document's list of notes on paper")
            }
        }
        // The page writes the notes' list and their calls that print.
        #expect(html.contains("<section class=\"footnotes-section\">") && html.contains("<button class=\"fn-marker"))
    }

    /// The classes of every heading that the page writes: a section's, a document's own two, an attachment's, the notes', a
    /// block's and a list's.
    static let headings = [".section-heading", ".doc-lead", ".doc-heading", ".attachment-heading", ".fn-section-heading",
                           ".generated-title", ".list-heading"]

    /// A heading and a block of the reader's own text stay with what follows them on paper (#2219, L134; #2397, L191). The
    /// break after a document falls before whatever follows it, and a heading or a text block that leads into the next
    /// document was left alone on its page when that document, kept whole, moved to the next: Chrome printed R12's *Tables*
    /// alone on a page, and five text blocks of a larger collection. L134's rule was for a section's heading and a text
    /// block; since L191 it is every heading's, after Chrome left a list's, "The White House", at a page's foot.
    @Test("Printed, every heading and a block of your own text stay with what follows them (#2219, #2397)")
    func webPageKeepsHeadingsAndBlocksWithWhatFollows() async throws {
        let fixture = try await F.everything()
        let html = CollectionItemHTMLRenderer(options: fixture.options).pageHTML(metadata: fixture.metadata,
                                                                                 items: fixture.items)
        let css = String(try Self.part(html, from: "<style>", through: "</style>"))
        for selector in Self.headings + [".prose-block"] {
            let paper = ReaderPageTests.declarations(of: selector, in: css, onPaper: true)
            let screen = ReaderPageTests.declarations(of: selector, in: css)
            #expect(paper["break-after"] == "avoid" && paper["page-break-after"] == "avoid",
                    "\(selector) is not kept with what follows it on paper: \(paper)")
            #expect(screen["break-after"] == nil && screen["break-inside"] == nil, "\(selector) has a break rule on screen: \(screen)")
        }
        #expect(html.contains("<h2 class=\"section-heading\""), "the page's section headings carry the class")
        #expect(html.contains("<div class=\"prose-block\""), "the page's text blocks carry the class")
        for heading in [".doc-lead", ".doc-heading", ".fn-section-heading", ".generated-title"] {
            #expect(html.contains("class=\"\(heading.dropFirst())\""), "the page writes no \(heading), so its rule keeps nothing")
        }
    }

    /// #2397 (L191): WebKit reads `break-after: avoid`, answers `@supports` that it knows it, and doesn't keep it. It keeps
    /// `break-inside: avoid`, so there each heading holds a clear box after its words, whose height its negative margin
    /// gives back: a heading whose words and box don't fit the page goes to the next, and nothing else moves. The rules are
    /// in an `@supports` of WebKit's own font, since the same boxes in Chromium pulled a section's notes onto the word
    /// cloud's last page (L134, decision 920). What they do is `CollectionWebPageRenderTests`', which prints the page.
    @Test("In WebKit alone, each heading asks for room under itself on paper, and gives its height back (#2397)")
    func webKitsHeadingsAskForRoom() throws {
        let rules = ReaderPageTests.rules(in: CollectionItemHTMLRenderer.printCSS)
        let webKits = rules.filter { $0.atRule == "@media print\n@supports (font: -apple-system-body)" }
        #expect(webKits.count == 14, "WebKit's rules: \(webKits.map(\.selectors))")
        func rule(_ selectors: [String]) throws -> [String: String] {
            try #require(webKits.first { $0.selectors == selectors }, "no rule of WebKit's for \(selectors)").declarations
        }
        #expect(try rule(Self.headings) == ["break-inside": "avoid"])
        #expect(try rule(Self.headings.map { $0 + "::after" })
                == ["content": "\"\"", "display": "block", "height": "var(--heading-room, 5rem)",
                    "margin-bottom": "calc(-1 * var(--heading-room, 5rem))"],
                "the box has a height that its margin doesn't give back, or a heading has none")
        // More room under a section's heading, and more again over one or two headings straight under it.
        func room(_ selector: String) throws -> Double {
            try #require(rule([selector])["--heading-room"].flatMap { Double($0.replacingOccurrences(of: "rem", with: "")) })
        }
        let rooms = try [".section-heading", ".section-heading:has(+ .section-heading)",
                         ".section-heading:has(+ .section-heading + .section-heading)"].map(room)
        #expect(rooms == rooms.sorted() && Set(rooms).count == 3 && rooms[0] > 5, "\(rooms)")
        #expect(try rule([".section-heading + section", ".prose-block + section"]) == ["break-inside": "auto"])
        // L212: over a document that prints its text, a section's heading asks for what the document's first line would have, and
        // more, since that line asks for nothing there. If both asked, the heading would stay on a page the document had left.
        let first = "section[id^=\"doc-\"]:has(> .frus-document) > :is(.doc-number, .doc-lead, .doc-citation):first-child"
        let over = try ["section > .frus-document", ".section-heading + section > .frus-document",
                        ".section-heading + .section-heading + section > .frus-document"].map { try room(".section-heading:has(+ \($0))") }
        #expect(try over == over.sorted() && Set(over).count == 3 && over[0] > room(first), "\(over)")
        #expect(try rule([".section-heading + section:has(> .frus-document) > :is(.doc-number, .doc-lead, .doc-citation):first-child::after"])
                == ["content": "none"])
        // No other engine reads one of them, and none is on the screen.
        #expect(rules.filter { $0.declarations.keys.contains("--heading-room") }.count == 7)
        #expect(rules.allSatisfy { ReaderPageTests.isPrintOnly($0.atRule) })
    }

    /// L212: printed, a page could end on a document's citation and address with its heading and text on the next, 49 of 936 in
    /// WebKit, and a *Source:* line could have a page to itself, 25 of 168, and 4 of 42 in Chrome. These are the rules that both
    /// engines read, and WebKit's boxes beside them; what they do is `CollectionWebPageRenderTests`'.
    @Test("Printed, a document's first lines stay with its text, and its Source line and See also with the end of it (L212)")
    func webPageKeepsADocumentTogether() async throws {
        let rules = ReaderPageTests.rules(in: CollectionItemHTMLRenderer.printCSS)
        func rule(_ selectors: [String], inWebKit: Bool = false) throws -> [String: String] {
            let atRule = inWebKit ? "@media print\n@supports (font: -apple-system-body)" : "@media print"
            return try #require(rules.first { $0.selectors == selectors && $0.atRule == atRule }, "no rule for \(selectors)").declarations
        }
        let withText = "section[id^=\"doc-\"]:has(> .frus-document) > "
        #expect(try rule([withText + ":is(.doc-number, .doc-citation, .doc-url)"]) == ["break-after": "avoid"])
        #expect(try rule([".source-note", ".see-also"]) == ["break-before": "avoid"])
        let closing = "section[id^=\"doc-\"] > :is(.frus-document, .footnotes-section):has(+ :is(.source-note, .see-also))"
        #expect(try rule([closing]) == ["padding-bottom": "0", "margin-bottom": "1.5rem"])
        // Each of WebKit's boxes gives its height back, so that nothing on the page moves.
        let boxes = [[withText + ":is(.doc-number, .doc-citation):first-child::after"],
                     [closing + " :is(.letter-closer, .fn-list-item):last-child::after", ".source-note:has(+ .see-also)::after"]]
        for selectors in boxes {
            let box = try rule(selectors, inWebKit: true), height = try #require(box["height"])
            #expect(box["content"] == "\"\"" && box["display"] == "block")
            #expect(box["margin-bottom"] == (height.hasPrefix("var") ? "calc(-1 * \(height))" : "-\(height)"), "\(box)")
        }
        // And the line that holds one is kept whole with it.
        #expect(try rule([withText + ":is(.doc-number, .doc-lead, .doc-citation):first-child"], inWebKit: true)["break-inside"] == "avoid")
        #expect(try rule([closing + " :is(.letter-closer, .fn-list-item):last-child", ".source-note:has(+ .see-also)"], inWebKit: true)
                == ["break-inside": "avoid"])
        // The page writes each of these classes, or its rule keeps nothing. The collection of everything has its source note among the
        // footnotes, as the volumes have had it since 1955, so a second document has the line.
        let fixture = try await F.everything()
        let withTheLine = CollectionExportItem.document(CollectionExportDocument(
            documentId: "d12", volumeId: "frus1946v08", sortOrder: 9, title: "d12", bodyText: "The harvest was good.",
            citation: "The citation.", sourceNoteText: "851A.00/50a: Telegram"))
        let html = CollectionItemHTMLRenderer(options: fixture.options)
            .pageHTML(metadata: fixture.metadata, items: fixture.items + [withTheLine])
        for written in ["class=\"doc-citation\"", "class=\"doc-url\"", "class=\"source-note\"", "class=\"see-also\"", "class=\"fn-list-item\""] {
            #expect(html.contains(written), "the page writes no \(written)")
        }
    }

    /// #2397 (L191): where a page ends WebKit drops a margin and keeps a padding, so a document that ended near its page's
    /// foot left a blank page after it, 20 in 16 prints of two collections. The two spaces that closed a document are one
    /// margin now, as tall as the two were, so documents that run on stand as far apart as they did.
    @Test("Printed, a document closes on a margin as tall as the padding and the margin it had, and the page's end on none (#2397)")
    func aDocumentClosesOnAMargin() async throws {
        let paper = ReaderPageTests.rules(in: CollectionItemHTMLRenderer.printCSS)
        let last = ["section[id^=\"doc-\"] > .frus-document:last-child", "section[id^=\"doc-\"] > .footnotes-section:last-child"]
        let rule = try #require(paper.first { $0.selectors == last })
        #expect(rule.declarations == ["padding-bottom": "0", "margin-bottom": "6rem"])
        // The reader's page's 48 px and the section's 3rem, 16 px to the rem.
        for (selector, padding) in [(".frus-document", "24px 48px 48px"), (".footnotes-section", "0 48px 48px")] {
            #expect(ReaderPageTests.declarations(of: selector, in: ReaderPage.documentCSS)["padding"] == padding, "\(selector)")
        }
        #expect(ReaderPageTests.declarations(of: "section", in: CollectionItemHTMLRenderer.ownLayersCSS)["margin-bottom"] == "3rem")
        let ofADocument = "body > section[id^=\"doc-\"]:last-child > :last-child"
        let end = try #require(paper.first { $0.selectors == ["body > :last-child", "body > :last-child > :last-child", ofADocument] })
        #expect(end.declarations == ["margin-bottom": "0"])
        // Where a document ends the page, its own rule gives it the 6rem, so the one that takes them away has to be the stronger. It
        // wasn't until L212, and a page printed from Safari could end on a blank one (`CollectionWebPageRenderTests`).
        func strength(_ selector: String) -> Int {
            selector.matches(of: /\.|\[|:/).count * 100 + selector.matches(of: /(?:^|\s)[a-z]/).count
        }
        #expect(last.allSatisfy { strength($0) < strength(ofADocument) }, "\(last.map(strength)), \(strength(ofADocument))")
    }

    // MARK: The page in a narrow window

    /// #2395 (L191): the page has side margins of its own and the reader's document has 48 px inside them, so the Mac's
    /// preview at its narrowest, 263 points, gave a document's text 13 characters a line. The reader's close up from 600 px
    /// down, where they are the same 48 px, so nothing jumps as a window narrows, and are gone at 504. The rule is the
    /// screen's: paper prints as it did. The reader's own page has the one pair of margins and keeps it.
    @Test("In a window under 600 px a document's side margins close up, from the reader's 48 px to none at 504 (#2395)")
    func narrowWindowClosesTheTextsMargins() async throws {
        let fixture = try await F.plain()
        let html = CollectionItemHTMLRenderer(options: fixture.options).pageHTML(metadata: fixture.metadata,
                                                                                 items: fixture.items)
        let rules = ReaderPageTests.rules(in: String(try Self.part(html, from: "<style>", through: "</style>")))
        let narrow = rules.filter { $0.atRule == "@media screen and (max-width: 600px)" }
        #expect(narrow.map(\.selectors) == [[".frus-document", ".footnotes-section"]])
        let margin = "max(0px, (100vw - 504px) / 2)"
        #expect(narrow.first?.declarations == ["padding-left": margin, "padding-right": margin])
        // At 600 px that is the reader's own 48, which its page keeps at every width.
        #expect((600 - 504) / 2 == 48)
        for selector in [".frus-document", ".footnotes-section"] {
            let padding = ReaderPageTests.declarations(of: selector, in: ReaderPage.documentCSS)["padding"]
            #expect(padding?.contains(" 48px ") == true, "\(selector): \(padding ?? "none")")
        }
        #expect(!ReaderPage.documentCSS.contains("100vw"))
        // The rule comes after the reader's, whose element and class it shares, or it would lose to it.
        let position = { (selector: String, atRule: String?) in rules.firstIndex { $0.selectors.contains(selector) && $0.atRule == atRule } }
        let reader = try #require(position(".frus-document", nil))
        let ours = try #require(position(".frus-document", "@media screen and (max-width: 600px)"))
        #expect(reader < ours)
    }

    /// The app bundles the page's print rules as `frus-print.css`, written alike in Session 146 and read by nothing since;
    /// #2015's fix is made in both (L107), and this keeps them so.
    @Test("The bundled print stylesheet holds the rules the page prints by")
    func bundledPrintStylesheetIsThePagesOwn() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let bundled = try String(contentsOf: root.appending(path: "FRUSExplorer/Resources/frus-print.css"),
                                 encoding: .utf8)
        func rules(_ css: String) -> [String] {
            ReaderPageTests.rules(in: css).map { rule in
                "\(rule.atRule ?? "") \(rule.selectors) \(rule.declarations.sorted { $0.key < $1.key })"
            }
        }
        #expect(!rules(bundled).isEmpty)
        #expect(rules(bundled) == rules(CollectionItemHTMLRenderer.printCSS))
    }

    // MARK: The collection file

    @Test("The collection file carries the two choices only where they are set, and an import reads them back")
    func collectionFileKeys() throws {
        func file(documentBreak: String?, pageNumbers: Bool) -> FRUSCollectionFile {
            NativeCollectionSerializer.makeFile(
                from: CollectionExport(id: UUID(), name: "The page", projectIds: [], entries: [],
                                       documentBreak: documentBreak, pageNumbersInWord: pageNumbers),
                includeNotes: false, resolveNoteTexts: { _ in [] })
        }
        // Neither: a version-1 file, as before L48, with neither key.
        let plain = file(documentBreak: nil, pageNumbers: false)
        #expect(plain.formatVersion == 1 && plain.documentBreak == nil && plain.pageNumbersInWord == nil)
        let plainJSON = String(decoding: try NativeCollectionSerializer.encode(plain), as: UTF8.self)
        #expect(!plainJSON.contains("documentBreak") && !plainJSON.contains("pageNumbersInWord"))

        // Either makes a version-2 file a 1.0 reader still opens.
        for (documentBreak, pageNumbers) in [("runOn", false), (nil, true)] as [(String?, Bool)] {
            let chosen = file(documentBreak: documentBreak, pageNumbers: pageNumbers)
            #expect(chosen.formatVersion == 2 && chosen.minimumReaderVersion == 1)
            let decoded = try NativeCollectionSerializer.decode(NativeCollectionSerializer.encode(chosen))
            let imported = NativeCollectionSerializer.importedValues(from: decoded).collection
            #expect(imported.documentBreak == documentBreak)
            #expect(imported.pageNumbersInWord == pageNumbers)
        }
        // An empty break is no break.
        #expect(file(documentBreak: "", pageNumbers: false).documentBreak == nil)

        // A file written before L48 names neither, and imports as 1.0 prints.
        let older = try NativeCollectionSerializer.decode(Data("""
        {"format":"fruscollection","formatVersion":2,"minimumReaderVersion":1,"name":"Before L48",
         "composition":{"defaultBodyDepth":"full","footnoteStyle":"all","tocStyle":"citation","applyHighlights":false,
                        "includeNotes":true,"includeWordCloud":false},"entries":[]}
        """.utf8))
        let fromOlder = NativeCollectionSerializer.importedValues(from: older).collection
        #expect(fromOlder.documentBreak == nil && fromOlder.pageNumbersInWord == false)
    }
}

// MARK: - CollectionExportPolishTests (L112)

/// L112, each shown first (decision 183): a collection's exports, polish. Written against the code at `bb91267d` and run on
/// it before anything changed.
///
/// - **#2109:** a section's and a block's contents rows on the web page link to nothing, where a document's row links to
///   its entry. (Word's link to their bookmarks already; the PDF's are `TaggedPDFTests`'.)
/// - **L107's (a), answer 222:** printed with no break chosen, the web page breaks after each document's text alone, so
///   its notes, source note, *See also* and research note begin the next page.
/// - **L107's (b), answer 223:** two tables the volume prints one after the other with nothing between them are one table
///   in Word, which joins two tables with nothing between them.
/// - **L107's (c), answer 224:** a table's first row that the volume marks as a label (`<row role="label">`) is an ordinary
///   row in Word: not a header row, so kept with nothing and repeated on no page.
///
/// The proof that (c) leaves the reader and the index as they were is ``labelRowsLeaveTheReaderAsItWas()``, whose pins
/// were taken on the code before the change.
///
/// Version history:
///   1.0 — L112: initial implementation
@Suite("L112, shown first: a collection's exports, polish")
struct CollectionExportPolishTests {

    typealias F = CollectionRenderingFixtures

    /// A document whose first table opens on two label rows, a title across the table and its columns' headings, and
    /// holds a third, a label across the table between two of its rows (`frus1955-57v06`'s d19 has both kinds).
    static let labelRowsXML = """
        <div type="document" n="19" xml:id="d19"><head>19. Memorandum From the Director of the Office</head><p>The agreements signed this year follow.</p><table><row role="label"><cell cols="3">Public Law 480 Agreements—Title I</cell></row><row role="label"><cell>Country</cell><cell>Date</cell><cell>Amount</cell></row><row><cell>Japan</cell><cell>May 31</cell><cell>85.0</cell></row><row role="label"><cell cols="3">Area-Wide</cell></row><row><cell>Pakistan</cell><cell>June 1</cell><cell>12.5</cell></row></table><p>The figures are in millions of dollars.</p></div>
        """

    /// The Word package of one document made from `xml`, run on.
    static func wordPackage(_ xml: String) async throws -> String {
        let model = try await ListShapeFixtures.renderModel(xml)
        let document = CollectionExportDocument(documentId: "d19", volumeId: "frus1955-57v06", sortOrder: 0, title: "d19",
                                                bodyText: buildFlatText(from: model), renderModel: model)
        let fixture = (metadata: CollectionExportMetadata(name: "", note: nil, exportDate: F.exportDate),
                       items: [CollectionExportItem.document(document)], options: CollectionExportOptions())
        return CollectionPageRuleTests.package(fixture, figures: false) { $0.documentBreak = .runOn }
    }

    // MARK: #2109

    /// #2109: each section's and each block's row in the page's contents list is a link, as each document's is, to the
    /// place on the page that heading stands: an id the page gives that heading, and no other element.
    @Test("A section's and a block's contents rows link to their headings, as a document's row does (#2109)")
    func contentsRowsLinkToTheirHeadings() async throws {
        let fixture = try await F.everything()
        let html = CollectionItemHTMLRenderer(options: fixture.options).pageHTML(metadata: fixture.metadata,
                                                                                 items: fixture.items)
        let nav = String(try CollectionPageRuleTests.part(html, from: "<nav>", through: "</nav>"))
        let body = String(html[try #require(html.range(of: "</nav>")).upperBound...])
        var headings: [String] = []
        for item in fixture.items {
            switch item {
            case .heading(let text, _): headings.append(text)
            case .generated(let block): headings.append(block.title)
            default: break
            }
        }
        #expect(headings.count == 5, "the fixture's three sections and two blocks")
        // Each row of a section or a block, in the list's order: the `<li>` that holds its words.
        let rows = nav.components(separatedBy: "<li class=\"toc-section").dropFirst()
            .map { String($0.components(separatedBy: "</li>")[0]) }
        #expect(rows.count == headings.count, "the list has \(rows.count) rows of sections and blocks")
        for (row, heading) in zip(rows, headings) {
            let words = heading.replacingOccurrences(of: "_", with: "")
            let link = row.range(of: "<a href=\"#").map { row[$0.upperBound...] }
            guard let link, let close = link.firstIndex(of: "\"") else {
                Issue.record("the row of “\(words)” links to nothing: \(row.prefix(120))")
                continue
            }
            let anchor = String(link[..<close])
            let places = body.components(separatedBy: "id=\"\(anchor)\"").count - 1
            #expect(places == 1, "“\(words)” leads to #\(anchor), which the page has \(places) times")
            let place = try #require(body.range(of: "id=\"\(anchor)\""))
            let element = body[..<place.lowerBound].suffix(60)
            let after = body[place.upperBound...].prefix(160)
            #expect(element.range(of: "<h[2-4] class=\"[^\"]*\"\\s*$", options: .regularExpression) != nil,
                    "#\(anchor) is not a heading's: \(element)")
            #expect(after.replacingOccurrences(of: "<em>", with: "").replacingOccurrences(of: "</em>", with: "")
                        .contains(words.replacingOccurrences(of: "&", with: "&amp;")),
                    "#\(anchor) is not “\(words)”'s heading: \(after)")
        }
    }

    // MARK: L107's (a)

    /// L107's (a), answer 222: with no break chosen, a printed page broke after each document's text, the
    /// `div.frus-document`, so the list of its notes, its source note, *See also* and research note, which follow the
    /// text inside the document's `<section id="doc-…">`, began the next page. L107 measured it on three documents of
    /// `frus1946v06` in Chromium and WebKit, 3 of 3 in each. The break between documents falls after the document's whole
    /// section; under either of L48's choices the page prints as it did. Moving the break was not enough, measured on the
    /// same three documents: `section { break-inside: avoid; }` kept the list of notes, a `<section>`, whole, so a list
    /// longer than what was left of its text's last page moved whole to the next, in Chromium for 3 of 3 and in WebKit
    /// for 1. So the list may break, and its heading is kept with its first note.
    @Test("Printed with no break chosen, a document's notes stay with its text, and the page turns after the document")
    func webPagePrintKeepsADocumentsNotesWithIt() async throws {
        let fixture = try await F.everything()
        typealias Rule = (selectors: [String], declarations: [String: String], atRule: String?)
        func paperRules(_ documentBreak: CollectionDocumentBreak?) throws -> [Rule] {
            var options = fixture.options
            options.documentBreak = documentBreak
            let html = CollectionItemHTMLRenderer(options: options).pageHTML(metadata: fixture.metadata,
                                                                             items: fixture.items)
            let css = try CollectionPageRuleTests.part(html, from: "<style>", through: "</style>")
            return ReaderPageTests.rules(in: String(css)).filter { ReaderPageTests.isPrintOnly($0.atRule) }
        }
        /// The value the page's rules give `property` on `selector` on paper: the last rule's that sets it.
        func value(_ property: String, on selector: String, in rules: [Rule]) -> String? {
            rules.last { $0.selectors.contains(selector) && $0.declarations[property] != nil }?.declarations[property]
        }
        let forced: Set<String> = ["always", "page"]
        let section = "section[id^=\"doc-\"]", next = "section[id^=\"doc-\"] + *"
        let unchosen = try paperRules(nil)
        for property in ["page-break-after", "break-after"] {
            #expect(!forced.contains(value(property, on: ".frus-document", in: unchosen) ?? ""),
                    "the page breaks after a document's text, \(property): its notes begin the next page")
        }
        let turns = forced.contains(value("page-break-after", on: section, in: unchosen) ?? "")
            || forced.contains(value("break-after", on: section, in: unchosen) ?? "")
            || forced.contains(value("page-break-before", on: next, in: unchosen) ?? "")
            || forced.contains(value("break-before", on: next, in: unchosen) ?? "")
        #expect(turns, "with no break chosen, the page no longer turns after each document")
        for documentBreak in [nil, CollectionDocumentBreak.runOn, .newPage] {
            let rules = try paperRules(documentBreak)
            #expect(value("break-inside", on: "section.footnotes-section", in: rules) == "auto",
                    "\(String(describing: documentBreak)): the list of notes is kept whole and moves past its text's page")
            #expect(value("break-after", on: ".fn-section-heading", in: rules) == "avoid",
                    "\(String(describing: documentBreak)): the notes' heading can end a page alone")
        }

        // Run on: no break after a document, its text or its section.
        let runOn = try paperRules(.runOn)
        for (property, selector) in [("page-break-after", ".frus-document"), ("break-after", ".frus-document"),
                                     ("page-break-after", section), ("break-after", section),
                                     ("page-break-before", next), ("break-before", next)] {
            #expect(!forced.contains(value(property, on: selector, in: runOn) ?? ""), "run on: \(selector) \(property)")
        }
        // A new page for each: each document's section begins a page, and so does what follows it.
        let newPage = try paperRules(.newPage)
        #expect(value("break-before", on: section, in: newPage) == "page")
        #expect(value("break-before", on: next, in: newPage) == "page")
    }

    // MARK: L107's (b)

    /// L107's (b), answer 223: Word joins two tables with nothing between them into one. L107 counted 219 such pairs
    /// through the exporter in 79 volumes, 214 that the volume prints together and 5 where a page turned between two
    /// tables inside a `<p>`; `frus1955-57v06`'s d19 holds one. Decision 516's empty paragraph kept apart only the pairs a
    /// page turned between outside a `<p>`.
    @Test("Two tables the volume prints one after the other stay two tables in Word, in the text and inside a paragraph")
    func wordTablesPrintedTogetherStayTwo() async throws {
        let package = try await Self.wordPackage("""
            <div type="document" n="19" xml:id="d19"><head>19. Memorandum</head><table><row><cell>The first table.</cell></row></table><table><row><cell>The second table.</cell><cell>Its second column.</cell></row></table><p>The figures follow. <table><row><cell>The third table.</cell></row></table><pb n="13" xml:id="pg_13" facs="0013"/><table><row><cell>The fourth table.</cell></row></table></p></div>
            """)
        for (first, second) in [("The first table.", "The second table."), ("The third table.", "The fourth table.")] {
            let tables = try CollectionPageRuleTests.part(package, from: first, through: second)
            let gap = try CollectionPageRuleTests.part(String(tables), from: "</w:tbl>", through: "<w:tbl>")
            #expect(gap.contains("<w:p"), "nothing stands between “\(first)” and “\(second)”, and Word joins them: \(gap)")
            #expect(!gap.contains("<w:br w:type=\"page\"/>") && !gap.contains("<w:pageBreakBefore/>"), "\(gap)")
        }
    }

    // MARK: L107's (c)

    /// The rows of the table in `package` that holds `text`, each from its `<w:tr>`.
    static func rows(ofTableHolding text: String, in package: String) throws -> [String] {
        let words = try #require(package.range(of: text), "no \(text)")
        let open = try #require(package[..<words.lowerBound].range(of: "<w:tbl>", options: .backwards))
        let close = try #require(package[words.upperBound...].range(of: "</w:tbl>"))
        return package[open.lowerBound..<close.upperBound].components(separatedBy: "<w:tr>").dropFirst().map { String($0) }
    }

    /// L107's (c), answer 224: the render nodes kept no row's `role`, so Word wrote a label row as any row: in Pages 16,
    /// `frus1955-57v06`'s d19 drew the *Public Law 480 Agreements—Title I* table's title row alone at a page's foot. 362 of
    /// the corpus's 21,501 tables begin with a label row, in 67 volumes. A table's first rows that are labels are header
    /// rows, kept whole and with the row after them and repeated at the top of each page the table runs onto, as L94's
    /// caption row is; a label between two rows is kept whole and with the row after it.
    @Test("A table's label rows are header rows in Word, and a label inside the table is kept with the row after it")
    func wordLabelRows() async throws {
        let package = try await Self.wordPackage(Self.labelRowsXML)
        let rows = try Self.rows(ofTableHolding: "Public Law 480", in: package)
        try #require(rows.count == 5, "the table's five rows: \(rows.count)")
        for (index, row) in rows.enumerated() {
            let label = [0, 1, 3].contains(index), header = index < 2
            #expect(row.hasPrefix("<w:trPr><w:cantSplit/>") == label, "row \(index + 1) is kept whole: \(!label)")
            #expect(row.contains("<w:tblHeader/>") == header, "row \(index + 1) is a header row: \(!header)")
            let paragraphs = row.components(separatedBy: "<w:p>").count - 1 + row.components(separatedBy: "<w:p ").count - 1
            let kept = row.components(separatedBy: "<w:keepNext/>").count - 1
            #expect(kept == (label ? paragraphs : 0), "row \(index + 1): \(kept) of \(paragraphs) paragraphs kept with the next")
        }
    }

    /// The proof that (c) changes only Word (the orchestrator's go, decision 183): the reader's page for a document with
    /// label rows, byte for byte; the flat text the highlights' offsets count in and its `renderingVersion`, which the
    /// index stores as `body_hash`; and the printed text the index stores as `body_text`. Each was taken on the code
    /// before L112 (`bb91267d`) and holds after it.
    @Test("A table's label rows leave the reader's page, its text and its rendering version as they were")
    func labelRowsLeaveTheReaderAsItWas() async throws {
        let ast = try await ListShapeFixtures.ast(Self.labelRowsXML)
        let model = try await ListShapeFixtures.renderModel(Self.labelRowsXML)
        let html = FRUSRenderNodeHTMLSerializer().serialize(model)
        // Taken at `bb91267d`, before the row's role reached the render nodes.
        #expect(html == "<div class=\"frus-document\"><h2 class=\"doc-heading\">19. Memorandum From the Director of the Office</h2><p class=\"body\">The agreements signed this year follow.</p><table class=\"frus-table\"><tr><td class=\"frus-cell\" colspan=\"3\">Public Law 480 Agreements—Title I</td></tr><tr><td class=\"frus-cell\">Country</td><td class=\"frus-cell\">Date</td><td class=\"frus-cell\">Amount</td></tr><tr><td class=\"frus-cell\">Japan</td><td class=\"frus-cell\">May 31</td><td class=\"frus-cell\">85.0</td></tr><tr><td class=\"frus-cell\" colspan=\"3\">Area-Wide</td></tr><tr><td class=\"frus-cell\">Pakistan</td><td class=\"frus-cell\">June 1</td><td class=\"frus-cell\">12.5</td></tr></table><p class=\"body\">The figures are in millions of dollars.</p></div>")
        #expect(buildFlatText(from: model) == "19. Memorandum From the Director of the OfficeThe agreements signed this year follow.Public Law 480 Agreements—Title ICountryDateAmountJapanMay 3185.0Area-WidePakistanJune 112.5The figures are in millions of dollars.")
        #expect(ASTToRenderNodeConverter.renderingVersion(for: model) == "c46f530dd223634a")
        let printed = "19. Memorandum From the Director of the Office The agreements signed this year follow. Public Law 480 Agreements—Title I Country Date Amount Japan May 31 85.0 Area-Wide Pakistan June 1 12.5 The figures are in millions of dollars."
        #expect(FRUSASTNode.printedText(of: ast.nodes, excludingFootnotes: true) == printed)
        #expect(FRUSASTNode.printedText(of: ast.nodes, excludingFootnotes: false) == printed)
    }
}
