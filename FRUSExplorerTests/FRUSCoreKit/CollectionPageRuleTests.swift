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

    // MARK: The printed web page

    @Test("The printed web page: no rule of the page's own until a choice is set, then one for that choice after 1.0's")
    func webPagePrintRules() async throws {
        #expect(CollectionItemHTMLRenderer.printBreakCSS(for: nil) == nil)
        let runOn = try #require(CollectionItemHTMLRenderer.printBreakCSS(for: .runOn))
        let newPage = try #require(CollectionItemHTMLRenderer.printBreakCSS(for: .newPage))
        for css in [runOn, newPage] {
            #expect(css.contains("@media print {\n  .frus-document { page-break-after: auto; break-after: auto; }"),
                    "the break after each document's text, 1.0's, is not undone on paper")
        }
        #expect(!runOn.contains("break-before"))
        #expect(newPage.contains("section[id^=\"doc-\"], section[id^=\"doc-\"] + * { break-before: page; }"))

        let fixture = try await F.everything()
        func page(_ documentBreak: CollectionDocumentBreak?) -> String {
            var options = fixture.options
            options.documentBreak = documentBreak
            return CollectionItemHTMLRenderer(options: options).pageHTML(metadata: fixture.metadata, items: fixture.items)
        }
        let unchosen = page(nil)
        #expect(!unchosen.contains("(L48)") && unchosen.contains(".frus-document { page-break-after: always; }"))
        for (choice, css) in [(CollectionDocumentBreak.runOn, runOn), (.newPage, newPage)] {
            let html = page(choice)
            let rule = try #require(html.range(of: css), "\(choice): the page does not carry its rule")
            let printLayer = try #require(html.range(of: ".frus-document { page-break-after: always; }"))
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
