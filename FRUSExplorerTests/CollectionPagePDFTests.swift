// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import PDFKit
import Testing
#if canImport(UIKit)
import UIKit
import WebKit
#endif
@testable import FRUSExplorer

// MARK: - CollectionPagePDFTests

/// The page in the app's half (L48): the PDF read back, for its paper and its breaks; the device's paper as the export
/// sheet keeps it and hands it to the formats laid out on paper. The kit's half is `CollectionPageRuleTests`.
///
/// Version history:
///   1.0 — L48: initial implementation
///   1.1 — L107: the query log's page reads from its top down (#2078)
///   1.2 — L191: `CollectionWebPageRenderTests`, the web page printed and measured in WebKit; no gap over a heading in the
///          PDF (`noGapOverAHeading`)
///   1.3 — L212: what the PDF's pages end on and begin with
@MainActor
@Suite("The page: the PDF's paper and breaks read back, and the device's paper (L48)")
struct CollectionPagePDFTests {

    typealias F = CollectionRenderingFixtures

    /// The PDF of `items` under `options`. Its figures print their placeholder: a unit test's host leaves the app's
    /// figure store unconfigured.
    private static func pdf(_ metadata: CollectionExportMetadata, _ items: [CollectionExportItem],
                            _ options: CollectionExportOptions) async throws -> PDFDocument {
        let url = try await PDFCollectionExporter().export(metadata: metadata, items: items, options: options)
        return try #require(PDFDocument(url: url))
    }

    /// The index of the first page from `first` on whose text holds `words`, its lines joined by spaces. The cover's
    /// contents list repeats every heading, block title and citation, so a check of the body starts at page 1.
    private static func page(of words: String, in pdf: PDFDocument, from first: Int = 0) -> Int? {
        (first..<pdf.pageCount).first { index in
            (pdf.page(at: index)?.string ?? "")
                .components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }
                .joined(separator: " ").contains(words)
        }
    }

    // MARK: Paper

    @Test("The device's paper is every page's size, and with none chosen the PDF is Letter, as 1.0's", arguments: [
        (CollectionPaperSize?.none, CGSize(width: 612, height: 792)),
        (CollectionPaperSize.letter, CGSize(width: 612, height: 792)),
        (CollectionPaperSize.a4, CGSize(width: 595.28, height: 841.89)),
    ])
    func paperIsEveryPagesSize(paper: CollectionPaperSize?, size: CGSize) async throws {
        let (metadata, items, base) = try await F.plain()
        var options = base
        options.paperSize = paper
        let pdf = try await Self.pdf(metadata, items, options)
        #expect(pdf.pageCount == 3, "cover, then a page for each of the two documents")
        for index in 0..<pdf.pageCount {
            let box = try #require(pdf.page(at: index)?.bounds(for: .mediaBox))
            #expect(abs(box.width - size.width) < 0.01 && abs(box.height - size.height) < 0.01,
                    "page \(index + 1) is \(box.size)")
        }
        // Each page's folio is its number, at the foot of the page.
        for index in 0..<pdf.pageCount {
            let text = pdf.page(at: index)?.string ?? ""
            #expect(text.components(separatedBy: .newlines).contains("\(index + 1)"), "page \(index + 1) has no folio")
        }
    }

    @Test("A figure prints no wider than the paper's text column: 468 points on Letter, 451.28 on A4")
    func figureFitsTheColumn() {
        let letter = PDFCollectionExporter.PageGeometry(paper: .letter), a4 = PDFCollectionExporter.PageGeometry(paper: .a4)
        #expect(letter.contentWidth == 468 && abs(a4.contentWidth - 451.28) < 0.001)
        #expect(PDFCollectionExporter.figureDisplaySize(pixelWidth: 4_000, pixelHeight: 100).width == 468)
        #expect(PDFCollectionExporter.figureDisplaySize(pixelWidth: 4_000, pixelHeight: 100,
                                                        maxWidth: a4.contentWidth).width == a4.contentWidth)
    }

    // MARK: Over a heading

    /// A volume prints a document's source note above its heading where the file number stands there. The note prints once,
    /// in the *Source:* line, and its call draws nothing, but the PDF drew that call's line break all the same, 12 points
    /// of nothing over the heading: the same fault as Word's (`CollectionPageRuleTests.wordNoEmptyLineOverAHeading`).
    @Test("A source note above a document's heading leaves no gap over it in the PDF (#2396)")
    func noGapOverAHeading() async throws {
        let heading = "The Consul at Saigon to the Secretary of State"
        /// How far a document's heading stands under the line before it, its text opening with `opening`.
        func gap(_ opening: String) async throws -> CGFloat {
            let model = try await ListShapeFixtures.renderModel(
                "<div type=\"document\" n=\"12\" xml:id=\"d12\">\(opening)<head>\(heading)</head><p>The harvest was good.</p></div>")
            var options = CollectionExportOptions()
            options.includeSourceNote = true
            let pdf = try await Self.pdf(CollectionExportMetadata(name: "Rice", note: nil), [.document(CollectionExportDocument(
                documentId: "d12", volumeId: "frus1946v08", sortOrder: 0, title: "d12", bodyText: buildFlatText(from: model),
                citation: "The citation.", renderModel: model, sourceNoteText: "851A.00/50a: Telegram"))], options)
            let page = try #require(pdf.page(at: pdf.pageCount - 1))
            let lines = (page.selection(for: page.bounds(for: .mediaBox))?.selectionsByLine() ?? []).map {
                (words: ($0.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines), box: $0.bounds(for: page))
            }
            let at = try #require(lines.lastIndex { $0.words == heading }, "the heading isn't on the page: \(lines.map(\.words))")
            try #require(at > 0, "the heading is the page's first line")
            return lines[at - 1].box.midY - lines[at].box.midY
        }
        let plain = try await gap(""), noted = try await gap("<note rend=\"inline\" type=\"source\">851A.00/50a: Telegram</note>")
        #expect(abs(noted - plain) < 0.5, "the heading stands \(noted) points under the line before it, and \(plain) with no note above it")
    }

    // MARK: Between documents

    @Test("Run on: the two documents share the page after the cover; a new page for each is 1.0's PDF")
    func runOnAndNewPage() async throws {
        let (metadata, items, base) = try await F.plain()
        var options = base
        let unchosen = try await Self.pdf(metadata, items, options)
        options.documentBreak = .newPage
        let newPage = try await Self.pdf(metadata, items, options)
        options.documentBreak = .runOn
        let runOn = try await Self.pdf(metadata, items, options)

        #expect(unchosen.pageCount == 3 && newPage.pageCount == 3)
        #expect(Self.page(of: "The Ambassador saw", in: newPage) == 1 && Self.page(of: "The Executive Committee", in: newPage) == 2)
        #expect(runOn.pageCount == 2, "run on takes \(runOn.pageCount) pages")
        #expect(Self.page(of: "The Ambassador saw", in: runOn) == 1 && Self.page(of: "The Executive Committee", in: runOn) == 1)
        // The second document's heading comes after the first's text, on the same page.
        let text = (runOn.page(at: 1)?.string ?? "")
        let first = try #require(text.range(of: "Gavin"))
        let second = try #require(text.range(of: "Memorandum"))
        #expect(first.upperBound < second.lowerBound)
    }

    @Test("Run on with section headings, prose and a block between the documents keeps them all in one flow")
    func runOnFlowsWithTheStructure() async throws {
        let (metadata, items, base) = try await F.plain()
        var options = base
        options.documentBreak = .runOn
        let structured: [CollectionExportItem] = [
            .heading("Part I", level: 1), items[0],
            .prose([[F.span("Between the two telegrams.")]]),
            .heading("Part II", level: 1), items[1],
            .generated(CollectionGeneratedBlock(type: .bibliography, title: "Bibliography",
                                                rows: [CollectionGeneratedRow(text: "Foreign Relations, 1961–1963, Volume XI.")])),
        ]
        let pdf = try await Self.pdf(metadata, structured, options)
        #expect(pdf.pageCount == 2, "the body takes \(pdf.pageCount - 1) pages")
        for words in ["Part I", "The Ambassador saw", "Between the two telegrams.", "Part II", "The Executive Committee",
                      "Bibliography"] {
            #expect(Self.page(of: words, in: pdf, from: 1) == 1, "\(words) is not on the body's one page")
        }
    }

    @Test("Run on keeps a document's heading with the first lines of its text, wherever the page ends")
    func runOnKeepsTheHeadingWithItsText() async throws {
        let (metadata, _, base) = try await F.plain()
        var options = base
        options.documentBreak = .runOn
        // Thirty documents of lengths that end at every height of a page, each with no model, so each prints its body
        // text: a numbered first line, then filler.
        let items: [CollectionExportItem] = (1...30).map { number in
            let filler = String(repeating: "The negotiations continued through the afternoon. ", count: 3 + (number * 7) % 23)
            return .document(CollectionExportDocument(
                documentId: "d\(number)", volumeId: "frus1961-63v11", sortOrder: number,
                title: "Document \(number)", bodyText: "Text of document \(number) begins here. \(filler)",
                citation: "Foreign Relations of the United States, 1961–1963, Volume XI, Document \(number)."))
        }
        let pdf = try await Self.pdf(metadata, items, options)
        #expect(pdf.pageCount > 2 && pdf.pageCount < 31, "run on took \(pdf.pageCount) pages for 30 documents")
        // The contents list holds every citation too, over as many pages as it needs, so the body is read from the
        // page its first text is on, which the flow opens fresh after the contents.
        let body = try #require(Self.page(of: "Text of document 1 begins here.", in: pdf), "the PDF prints no body")
        for number in 1...30 {
            let heading = Self.page(of: "Volume XI, Document \(number).", in: pdf, from: body)
            let text = Self.page(of: "Text of document \(number) begins here.", in: pdf, from: body)
            #expect(heading != nil && heading == text, "document \(number)'s heading is on page \(String(describing: heading)), its text on \(String(describing: text))")
        }
    }

    // MARK: What a page ends on (L212)

    /// The lines of each page of `pdf` from the first that holds `words`, from the top down, its number left out.
    private static func lines(of pdf: PDFDocument, from words: String) throws -> [[String]] {
        let first = try #require((1..<pdf.pageCount).first { pdf.page(at: $0)?.string?.contains(words) == true }, "the PDF prints no \(words)")
        return (first..<pdf.pageCount).map { index in
            guard let page = pdf.page(at: index) else { return [] }
            return (page.selection(for: page.bounds(for: .mediaBox))?.selectionsByLine() ?? [])
                .map { (words: ($0.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines), top: $0.bounds(for: page).maxY) }
                .filter { !$0.words.isEmpty && Int($0.words) == nil }
                .sorted { $0.top > $1.top }.map(\.words)
        }
    }

    /// A document of `lines` lines, `content` after them, under `head`, with the source that `source` names.
    private static func document(_ number: Int, head: String, lines: Int, content: String = "", source: String? = nil) async throws -> CollectionExportItem {
        let text = (1...lines).map { "Line \($0) of document \(number)." }.joined(separator: "<lb/>")
        let model = try await ListShapeFixtures.renderModel(
            "<div type=\"document\" n=\"\(number)\" xml:id=\"d\(number)\"><head>\(head)</head><p>\(text)</p>\(content)</div>")
        return .document(CollectionExportDocument(
            documentId: "d\(number)", volumeId: "frus1952-54v07p2", sortOrder: number, title: "No. \(number)",
            bodyText: buildFlatText(from: model), citation: "Foreign Relations of the United States, 1952–1954, Volume VII, Document \(number).",
            historyStateGovURL: "https://history.state.gov/historicaldocuments/frus1952-54v07p2/d\(number)",
            renderModel: model, sourceNoteText: source))
    }

    /// L212: a section's heading asked whether it fit with 20 points under it, and the document that ran on under it whether its own
    /// lines and three of its text did, so a page could end on the heading, *Lines and a table*. Three lines were too few for a
    /// document that opens with a heading of two, *No. 636* and *Editorial Note*, whose text began the next page. A block's title had
    /// the same trouble with its first row.
    @Test("Run on, no page ends on a section's heading, a block's title or a document's first lines, wherever they fall (L212)")
    func runOnEndsNoPageOnAHeading() async throws {
        let (metadata, _, base) = try await F.plain()
        var options = base
        options.documentBreak = .runOn
        options.volumeHeadingLeads = true
        var items: [CollectionExportItem] = []
        for number in 1...70 {
            items.append(.prose([[F.span((1...(1 + number * 5 % 23)).map { "Line \($0) of block \(number)." }.joined(separator: "\n"))]]))
            items.append(.heading("Section \(number)", level: 1))
            if number % 3 == 0 { items.append(.heading("Part \(number)", level: 2)) }
            if number % 5 == 0 {
                // A row of several lines, each of which begins with the word that the other texts' lines do.
                items.append(.generated(CollectionGeneratedBlock(type: .bibliography, title: "Reading \(number)", rows: [
                    CollectionGeneratedRow(text: Array(repeating: "Line", count: 90).joined(separator: " "))])))
            } else {
                items.append(try await Self.document(number, head: "No. \(number)<lb/><hi rend=\"italic\">Editorial Note</hi>", lines: 3 + number * 7 % 19))
            }
        }
        let pages = try Self.lines(of: try await Self.pdf(metadata, items, options), from: "Line 1 of block 1.")
        // What the test rests on: the headings stand at many heights of a page, and each is a line this reads.
        #expect(pages.count > 30 && pages.joined().filter { $0.hasPrefix("Section ") }.count == 70, "\(pages.count) pages")
        let stranded = pages.compactMap(\.last).filter { !$0.hasPrefix("Line") }
        #expect(stranded.isEmpty, "\(stranded.count) pages end on \(stranded.prefix(5))")
        #expect(pages.allSatisfy { !$0.isEmpty }, "a page has nothing on it")
    }

    /// L212: inside a document too, where each begins a page of its own.
    @Test("No page of a long document ends on an attachment's label or heading, or on its notes' heading (L212)")
    func aLongDocumentEndsNoPageOnAHeading() async throws {
        let (metadata, _, options) = try await F.plain()
        let attachments = (1...60).map { number in
            "<frus:attachment><note rend=\"inline\"><hi rend=\"strong\">Tab \(number)</hi></note><head>Paper Prepared in the Department<lb/>for the Council</head><p>"
                + (1...(2 + number * 5 % 17)).map { "Line \($0) of paper \(number)." }.joined(separator: "<lb/>") + "</p></frus:attachment>"
        }.joined()
        let items = [try await Self.document(1, head: "Memorandum", lines: 3, content: attachments)]
        let pages = try Self.lines(of: try await Self.pdf(metadata, items, options), from: "Line 1 of document 1.")
        #expect(pages.count > 12 && pages.joined().filter { $0.hasPrefix("Tab ") }.count == 60, "\(pages.count) pages")
        let stranded = pages.compactMap(\.last).filter { !$0.hasPrefix("Line ") }
        #expect(stranded.isEmpty, "\(stranded.count) pages end on \(stranded.prefix(5))")
    }

    /// L212: as on the web page, a document whose text ended at a page's foot left its *Source:* line on a page of its own.
    @Test("No page of the PDF begins with a Source line, wherever on the page its document ends (L212)")
    func theSourceLineStaysWithItsDocument() async throws {
        let (metadata, _, options) = try await F.plain()
        var items: [CollectionExportItem] = []
        for number in 1...50 {
            items.append(try await Self.document(number, head: "Telegram", lines: number + 15, content: number % 2 == 0 ? "<closer><signed>Polk</signed></closer>" : "",
                                                 source: "861.77/684: Telegram"))
        }
        let pages = try Self.lines(of: try await Self.pdf(metadata, items, options), from: "Line 1 of document 1.")
        #expect(pages.count > 55 && pages.joined().filter { $0.hasPrefix("Source: 861.77/684") }.count == 50, "\(pages.count) pages")
        let apart = pages.filter { $0.first?.hasPrefix("Source:") == true }
        #expect(apart.isEmpty, "\(apart.count) pages begin with a Source line")
    }

    // MARK: The query log's page

    /// #2078 (L107): the query log's page reads from its top down, its heading first, as every other page of the PDF
    /// does, and a log too long for one page goes on at the top of the next. Until L107 its first line was drawn at the
    /// foot of the page and each line after it above the one before, in Core Graphics' space, whose origin is the page's
    /// lower left: the page read from the foot up, its heading last.
    @Test("The query log reads from the top of its page down, its heading first, and a long one goes on at the next page's top")
    func queryLogReadsDown() async throws {
        let (_, items, options) = try await F.plain()
        let lines = ["Method"] + (1...80).map { "Query \($0) of the log." }
        let metadata = CollectionExportMetadata(name: "", note: nil, methodAppendixLines: lines, exportDate: F.exportDate)
        let pdf = try await Self.pdf(metadata, items, options)
        // Each line's page, and how far below the page's top its text begins. The last match: the log is the PDF's last
        // part.
        let places: [(page: Int, top: CGFloat)] = try lines.map { line in
            let selection = try #require(pdf.findString(line, withOptions: []).last, "\(line) is not printed")
            let page = try #require(selection.pages.first)
            return (pdf.index(for: page), page.bounds(for: .mediaBox).height - selection.bounds(for: page).maxY)
        }
        let first = try #require(places.first), last = try #require(places.last)
        // Its 81 lines run past one page: 32 to a page on Letter, 20 points apart, as L107 measured them.
        #expect(last.page > first.page, "the log's 81 lines fit on one page, so no page of it turns")
        // The heading, and each page's first line, at the top margin: 72 points and a line's leading.
        #expect(first.top < 72 + 14, "the heading begins \(first.top) points below the page's top")
        for (before, after) in zip(places, places.dropFirst()) {
            if after.page == before.page {
                #expect(after.top > before.top, "a line is drawn above the one before it: \(before), then \(after)")
            } else {
                #expect(after.page == before.page + 1 && after.top < 72 + 14,
                        "a page of the log begins \(after.top) points below its top: \(before), then \(after)")
            }
        }
    }

    // MARK: The device's paper

    @Test("The device's paper: none until chosen, kept once chosen, forgotten with Not chosen, and a later build's size read as none")
    func paperMemory() throws {
        let suite = "frus.tests.paper.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        #expect(CollectionPaperSizeMemory.paperSize(in: defaults) == nil)
        CollectionPaperSizeMemory.remember(.a4, in: defaults)
        #expect(CollectionPaperSizeMemory.paperSize(in: defaults) == .a4)
        CollectionPaperSizeMemory.remember(nil, in: defaults)
        #expect(CollectionPaperSizeMemory.paperSize(in: defaults) == nil)
        #expect(defaults.object(forKey: CollectionPaperSizeMemory.defaultsKey) == nil, "Not chosen keeps a value")
        defaults.set("tabloid", forKey: CollectionPaperSizeMemory.defaultsKey)
        #expect(CollectionPaperSizeMemory.paperSize(in: defaults) == nil)
    }

    @Test("The sheet's line says what the PDF and Word print before a choice, and that the choice is the device's after")
    func paperCaptions() {
        let pdf = CollectionPaperSizeMemory.caption(for: nil, format: .pdf)
        let word = CollectionPaperSizeMemory.caption(for: nil, format: .docx)
        #expect(pdf.contains("Letter") && word.contains("no paper size") && pdf != word)
        #expect(CollectionPaperSizeMemory.caption(for: .a4, format: .pdf) == CollectionPaperSizeMemory.caption(for: .letter, format: .docx))
    }

    @Test("The format hands the device's paper to the PDF and Word exporters alone, and the collection's two choices to all")
    func theFormatsOptions() throws {
        let collection = FRUSExplorer.Collection(name: "The page")
        collection.documentBreak = CollectionDocumentBreak.newPage.rawValue
        collection.pageNumbersInWord = true
        for format in ExportFormat.allCases {
            let options = format.exportOptions(for: collection, paperSize: .a4)
            #expect(options.paperSize == (format == .pdf || format == .docx ? .a4 : nil), "\(format)")
            #expect(options.documentBreak == .newPage && options.pageNumbersInWord, "\(format)")
            #expect(format.exportOptions(for: collection).paperSize == nil, "\(format): a paper with none passed")
        }
        #expect(ExportFormat.allCases.filter(\.printsOnPaper) == [.pdf, .docx])
    }
}

// MARK: - CollectionHighlightPDFTests

/// A highlight's color in an exported PDF stands behind its own words (row L172, the owner's answer 739).
///
/// The exporter paints the color itself, since Core Text draws no background, and left out where the text's box stands on
/// the page: the color was 72 points to the left of its words and 92 below them, about six lines down, over words the
/// reader never marked. PDFKit gives a page's words and where they stand, and nothing of the color behind them, so each
/// page is drawn and its pixels are read against its words.
///
/// Version history:
///   1.0 — 2026-12-22: row L172 — initial implementation
@MainActor
@Suite("A collection PDF draws a highlight's color behind its own words (L172)")
struct CollectionHighlightPDFTests {

    /// A page of the PDF as it is seen: its lines of text, where each stands, and which pixels are yellow.
    private struct DrawnPage {
        /// The page's lines, each with the box its words stand in, in points from the page's lower left.
        let lines: [(words: String, box: CGRect)]
        private let width: Int, height: Int, pixels: [UInt8]
        private static let scale = 2.0

        init(_ page: PDFPage) throws {
            let bounds = page.bounds(for: .mediaBox)
            lines = (page.selection(for: bounds)?.selectionsByLine() ?? []).map {
                (($0.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines), $0.bounds(for: page))
            }
            // Constants of their own, since a closure may not read the page's before every one of them is set.
            let width = Int(bounds.width * Self.scale), height = Int(bounds.height * Self.scale)
            var bytes = [UInt8](repeating: 255, count: width * height * 4)
            let drawn: Bool = bytes.withUnsafeMutableBytes { buffer in
                guard let context = CGContext(data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
                                              bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
                      let content = page.pageRef else { return false }
                context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
                context.fill(CGRect(x: 0, y: 0, width: width, height: height))
                context.scaleBy(x: Self.scale, y: Self.scale)
                context.drawPDFPage(content)
                return true
            }
            try #require(drawn, "the page could not be drawn")
            self.width = width
            self.height = height
            pixels = bytes
        }

        /// The share of a line across `box`'s middle that is yellow or ink, from its left edge to its right: 1 where the
        /// color stands behind the whole of it, and only the letters' own share where none does.
        func covered(_ box: CGRect) -> Double { share(of: box) { $0.yellow || $0.ink } }

        /// The share of the same line that is yellow.
        func yellow(_ box: CGRect) -> Double { share(of: box) { $0.yellow } }

        private func share(of box: CGRect, _ counts: ((yellow: Bool, ink: Bool)) -> Bool) -> Double {
            let row = height - 1 - Int(box.midY * Self.scale)
            let columns = Int((box.minX + 1) * Self.scale)..<Int((box.maxX - 1) * Self.scale)
            let hits = columns.filter { column in
                let at = (row * width + column) * 4
                let red = Int(pixels[at]), blue = Int(pixels[at + 2])
                return counts((yellow: red - blue > 40, ink: red < 200))
            }
            return Double(hits.count) / Double(columns.count)
        }
    }

    /// The pages of a collection of one document, `paragraphs`, whose words `marked` are highlighted in yellow.
    private func pages(_ paragraphs: [String], marking marked: String) async throws -> [DrawnPage] {
        let model = try await ListShapeFixtures.renderModel(
            "<div type=\"document\" n=\"1\" xml:id=\"d1\"><head>1. Memorandum</head>"
                + paragraphs.map { "<p>\($0)</p>" }.joined() + "</div>")
        let flat = buildFlatText(from: model)
        let range = try #require(flat.range(of: marked), "the document does not hold the words to mark")
        let start = flat.utf16.distance(from: flat.startIndex, to: range.lowerBound)
        var options = CollectionExportOptions()
        options.applyHighlights = true
        let url = try await PDFCollectionExporter().export(
            metadata: CollectionExportMetadata(name: "Highlights", note: nil),
            items: [.document(CollectionExportDocument(
                documentId: "d1", volumeId: "frus1961-63v05", sortOrder: 1, title: "Memorandum", bodyText: flat,
                renderModel: model,
                highlights: [ExportHighlight(startOffset: start, endOffset: start + marked.utf16.count, color: .yellow)]))],
            options: options)
        let pdf = try #require(PDFDocument(url: url))
        return try (0..<pdf.pageCount).map { try DrawnPage(try #require(pdf.page(at: $0))) }
    }

    @Test("A highlight of one line colors that line from its first word to its last, and no other")
    func oneLine() async throws {
        let lines = ["The delegation arrived.", "The Ambassador agreed at once.", "Nothing more was said."]
        let pages = try await pages(lines + (1...12).map { "The record goes on, item \($0)." }, marking: lines[1])
        let printed = pages.flatMap { page in page.lines.map { (page, $0.words, $0.box) } }
        let marked = printed.filter { $0.1 == lines[1] }
        try #require(marked.count == 1, "the marked line is printed \(marked.count) times: \(printed.map(\.1))")
        #expect(marked[0].0.covered(marked[0].2) > 0.99, "the color covers \(marked[0].0.covered(marked[0].2)) of its line")
        for (page, words, box) in printed where words != lines[1] && box.width > 4 {
            #expect(page.yellow(box) == 0, "“\(words)” is colored, and was never marked")
        }
        #expect(printed.count > 14, "the page's other lines were not read: \(printed.map(\.1))")
    }

    @Test("A highlight that runs over a page break colors each of its lines on both pages, and none of the rest")
    func acrossAPageBreak() async throws {
        let sentence = { (number: Int) in "In article \(number) the parties undertake to consult one another without delay." }
        let marked = (1...90).map(sentence).joined(separator: " ")
        let pages = try await pages(["The text opens here.", marked, "The text closes here."], marking: marked)
        var colored = 0, plain = 0, across = 0
        for page in pages {
            // A marked line's words are the marked text's own, down to a last line of one word. A page's number is shorter.
            let ofTheMarked = page.lines.filter { $0.words.count > 3 && marked.contains($0.words) }
            if !ofTheMarked.isEmpty { across += 1 }
            for line in ofTheMarked {
                colored += 1
                #expect(page.covered(line.box) > 0.98, "“\(line.words)” is colored over \(page.covered(line.box)) of its width")
            }
            for line in page.lines where line.box.width > 4 && !ofTheMarked.contains(where: { $0.box == line.box }) {
                plain += 1
                #expect(page.yellow(line.box) == 0, "“\(line.words)” is colored, and was never marked")
            }
        }
        #expect(across >= 2, "the marked words fit on \(across) page, so nothing crosses a break")
        #expect(colored > 50 && plain >= 4, "\(colored) marked lines and \(plain) others were read")
    }
}

#if canImport(UIKit) // The web view and its print formatter are iPhone's and iPad's
// MARK: - CollectionWebPageRenderTests

/// The exported web page in WebKit itself (L191), where Safari shows it and prints it: the ends of its printed pages
/// (#2397), and the width a document's text has in a narrow window (#2395). What the rules say is `CollectionPageRuleTests`',
/// which runs without a web view.
///
/// Version history:
///   1.0 — L191 (#2395, #2397): initial implementation
///   1.1 — L212: a document's first lines stay with its text, and its *Source:* line with the end of it
@MainActor
@Suite("A collection's web page in WebKit: printed, no page ends on a heading; in a narrow window, its text has the page's width")
struct CollectionWebPageRenderTests {

    typealias F = CollectionRenderingFixtures

    /// US Letter with one-inch margins.
    private final class LetterPages: UIPrintPageRenderer {
        override var paperRect: CGRect { CGRect(x: 0, y: 0, width: 612, height: 792) }
        override var printableRect: CGRect { paperRect.insetBy(dx: 72, dy: 72) }
    }

    /// The lines of each page that `html` prints, from the top down: the page's own print formatter, which the share
    /// sheet's Print uses, drawn into a PDF.
    private static func printedPages(_ html: String) async throws -> [[String]] {
        let harness = OffsetEngineTestHarness()
        try await harness.load(html)
        let pages = LetterPages()
        pages.addPrintFormatter(harness.webView.viewPrintFormatter(), startingAtPageAt: 0)
        let count = pages.numberOfPages
        pages.prepare(forDrawingPages: NSRange(location: 0, length: count))
        let data = UIGraphicsPDFRenderer(bounds: pages.paperRect).pdfData { context in
            for index in 0..<count {
                context.beginPage()
                pages.drawPage(at: index, in: pages.paperRect)
            }
        }
        let pdf = try #require(PDFDocument(data: data))
        return (0..<pdf.pageCount).map { index in
            guard let page = pdf.page(at: index) else { return [] }
            let lines = page.selection(for: page.bounds(for: .mediaBox))?.selectionsByLine() ?? []
            return lines.map { (words: ($0.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines), top: $0.bounds(for: page).maxY) }
                .filter { !$0.words.isEmpty }.sorted { $0.top > $1.top }.map(\.words)
        }
    }

    /// A document of two paragraphs with one note, whose first paragraph runs to `lines` lines.
    private static func document(_ number: Int, lines: Int) async throws -> CollectionExportItem {
        let opening = (1...max(lines, 1)).map { "Line \($0) of document \(number)." }.joined(separator: "<lb/>")
        let model = try await ListShapeFixtures.renderModel("""
            <div type="document" n="\(number)" xml:id="d\(number)"><head>Memorandum \(number)</head><opener><dateline>Washington, March 4, 1946.</dateline></opener><p>\(opening)</p><p>The Secretary said that the note would be answered within the week, after the Council had met, and that until then nothing should be said of it to the press or to the other delegations at the conference.<note n="1" xml:id="d\(number)fn1">Not printed.</note></p></div>
            """)
        return .document(CollectionExportDocument(
            documentId: "d\(number)", volumeId: "frus1946v06", sortOrder: number, title: "Memorandum \(number)",
            bodyText: buildFlatText(from: model), citation: "_Foreign Relations of the United States_, 1946, Volume VI, Document \(number).",
            historyStateGovURL: "https://history.state.gov/historicaldocuments/frus1946v06/d\(number)", renderModel: model))
    }

    /// #2397 (L191): printed from Safari, a page could end on a heading, with what it heads on the next: "1946" and a list
    /// of notes' heading in a collection of 51 pages. WebKit does not keep `break-after: avoid`, which keeps Chrome's
    /// headings. Here a section's heading, and then a document's notes', falls at each line of a page, 36 of them: after
    /// each document the page turns, so each stands under a block, or in a document, one line longer than the one before.
    /// Until L191 WebKit left some of each kind at a page's foot, and pages with nothing on them.
    @Test("Printed from WebKit, no page ends on a section's heading or on the notes' heading, wherever on the page it falls (#2397)")
    func noPrintedPageEndsOnAHeading() async throws {
        var items: [CollectionExportItem] = [try await Self.document(100, lines: 1)]
        for lines in 1...36 {
            items.append(.prose([[F.span((1...lines).map { "Line \($0) of block \(lines)." }.joined(separator: "\n"))]]))
            items.append(.heading("Section \(lines)", level: 1))
            items.append(try await Self.document(lines, lines: 2))
        }
        for lines in 1...36 { items.append(try await Self.document(200 + lines, lines: lines)) }
        let html = CollectionItemHTMLRenderer(options: CollectionExportOptions())
            .pageHTML(metadata: CollectionExportMetadata(name: "Headings", note: nil, exportDate: F.exportDate), items: items)
        let pages = try await Self.printedPages(html)
        // The contents list names every section and document, over as many pages as it needs; the body begins after it.
        let first = try #require(pages.firstIndex { $0.contains("Line 1 of document 100.") }, "the page prints no body")
        let body = Array(pages[first...])
        // What the test rests on: a block and a document of 36 lines take more than a page, so a heading has stood at each
        // line of one, and each heading is a line of its own that this reads.
        #expect(body.count > 73, "\(body.count) pages for 73 documents: no heading stands near a page's foot")
        let sections = body.flatMap { $0 }.filter { $0.hasPrefix("Section ") }
        let notes = body.flatMap { $0 }.filter { $0.caseInsensitiveCompare("Footnotes") == .orderedSame }
        #expect(sections.count == 36 && notes.count == 73, "\(sections.count) sections' headings and \(notes.count) notes' are read")

        let stranded = body.compactMap(\.last).filter { $0.hasPrefix("Section ") || $0.caseInsensitiveCompare("Footnotes") == .orderedSame }
        #expect(stranded.isEmpty, "\(stranded.count) pages end on a heading: \(stranded)")
        let blank = body.filter(\.isEmpty).count
        #expect(blank == 0, "\(blank) pages have nothing on them")
    }

    /// How a document opens on the page (L212).
    enum Opening: String, CaseIterable, CustomTestStringConvertible {
        case citationOverTheHeading = "the citation and address over the volume's heading"
        case numberOverThem = "the collection's number over them"
        case citationAsTheHeading = "the citation as the document's heading"

        /// The export's options for it.
        var options: CollectionExportOptions {
            var options = CollectionExportOptions(volumeHeadingLeads: self != .citationAsTheHeading)
            options.numbersDocuments = self == .numberOverThem
            return options
        }
        var testDescription: String { rawValue }
    }

    /// How a document ends, over its *Source:* line (L212).
    enum Ending: String, CaseIterable, CustomTestStringConvertible {
        case signature = "a signature", note = "a note"
        var testDescription: String { rawValue }
    }

    /// A document of `lines` lines under a heading of about three, as the volumes have them, and one that ends in `ending` with
    /// the line that says where the original is under it.
    private static func memorandum(_ number: Int, lines: Int, ending: Ending? = nil) async throws -> CollectionExportItem {
        let head = "Memorandum \(number) From the Assistant Secretary of State for European Affairs (Perkins) to the Under "
            + "Secretary of State for Political Affairs (Merchant) and the Counselor of the Department (MacArthur)"
        let text = (1...lines).map { "Line \($0) of document \(number)." }.joined(separator: "<lb/>")
        let note = ending == .note ? "<note n=\"1\" xml:id=\"d\(number)fn1\">Not printed.</note>" : ""
        let model = try await ListShapeFixtures.renderModel("""
            <div type="document" n="\(number)" xml:id="d\(number)"><head>\(head)</head><opener><dateline>Washington, March 4, 1946.</dateline></opener><p>\(text)\(note)</p>\(ending == .signature ? "<closer><signed>Polk</signed></closer>" : "")</div>
            """)
        return .document(CollectionExportDocument(
            documentId: "d\(number)", volumeId: "frus1946v06", sortOrder: number, title: head,
            bodyText: buildFlatText(from: model), citation: "_Foreign Relations of the United States_, 1946, Volume VI, Document \(number).",
            historyStateGovURL: "https://history.state.gov/historicaldocuments/frus1946v06/d\(number)",
            renderModel: model, sourceNoteText: ending == nil ? nil : "861.77/684: Telegram"))
    }

    /// The pages of `items`' own text, after the contents list, which names them all.
    private static func body(of items: [CollectionExportItem], options: CollectionExportOptions, from line: String) async throws -> [[String]] {
        let html = CollectionItemHTMLRenderer(options: options)
            .pageHTML(metadata: CollectionExportMetadata(name: "Pages", note: nil, exportDate: F.exportDate), items: items)
        let pages = try await printedPages(html)
        let first = try #require(pages.firstIndex { $0.contains(line) }, "the page prints no body")
        return Array(pages[first...])
    }

    /// L212: printed from Safari, a page could end on a document's citation and address, with its heading and its text on the
    /// next: 49 of 936 documents that began at random heights of a page. Here each begins one line lower than the one before,
    /// under a block of text, and is longer than a page, since a shorter one is kept whole and is never at a page's foot.
    @Test("Printed from WebKit, no page ends on a document's number, citation, address or heading, wherever on the page it begins (L212)",
          arguments: Opening.allCases)
    func noPrintedPageEndsOnADocumentsFirstLines(opening: Opening) async throws {
        var items = [try await Self.memorandum(100, lines: 1)]
        for lines in 1...36 {
            items.append(.prose([[F.span((1...lines).map { "Line \($0) of block \(lines)." }.joined(separator: "\n"))]]))
            items.append(try await Self.memorandum(lines, lines: 40))
        }
        let body = try await Self.body(of: items, options: opening.options, from: "Line 1 of document 100.")
        // What the test rests on: each document after the first takes more than a page, and its address is a line this reads.
        let addresses = body.flatMap { $0 }.filter { $0.hasPrefix("https://history.state.gov/") }
        #expect(body.count > 73 && addresses.count == 37, "\(body.count) pages, \(addresses.count) addresses")
        let stranded = body.compactMap(\.last).filter { !$0.hasPrefix("Line ") }
        #expect(stranded.isEmpty, "\(stranded.count) pages end on a document's first lines: \(stranded.prefix(4))")
        #expect(body.allSatisfy { !$0.isEmpty }, "a page has nothing on it")
    }

    /// L212: printed from Safari, the *Source:* line of a document whose text ended near a page's foot had the next page to
    /// itself: 25 of 168, and 4 of 42 in Chrome. Here each document is one line longer than the one before.
    @Test("Printed from WebKit, no Source line is cut off from its document, wherever on the page that ends (L212)", arguments: Ending.allCases)
    func theSourceLineStaysWithItsDocument(ending: Ending) async throws {
        var items: [CollectionExportItem] = []
        for number in 1...40 { items.append(try await Self.memorandum(number, lines: number + 4, ending: ending)) }
        let body = try await Self.body(of: items, options: CollectionExportOptions(volumeHeadingLeads: true), from: "Line 1 of document 1.")
        let sources = body.flatMap { $0 }.filter { $0.hasPrefix("Source: 861.77/684") }
        #expect(sources.count == 40 && body.count > 48, "\(sources.count) Source lines on \(body.count) pages: few documents reach a page's foot")
        let apart = body.filter { $0.first?.hasPrefix("Source:") == true }
        #expect(apart.isEmpty, "\(apart.count) pages begin with a Source line")
    }

    /// #2395 (L191): in the Mac's preview at its narrowest, 263 points, a document's text was 119 px wide inside a page of
    /// 263, 13 characters a line. The text's sides, and its notes', now stand where its title's do up to 504 px, and 48 px
    /// inside them from 600.
    @Test("In a narrow window a document's text and notes line up with its title, and from 600 px stand 48 px inside it (#2395)",
          arguments: [263, 393, 480, 504, 552, 600, 700])
    func narrowWindowGivesTheTextItsWidth(width: Int) async throws {
        let items = [try await Self.document(1, lines: 3)]
        let html = CollectionItemHTMLRenderer(options: CollectionExportOptions())
            .pageHTML(metadata: CollectionExportMetadata(name: "Widths", note: nil, exportDate: F.exportDate), items: items)
        let harness = OffsetEngineTestHarness()
        harness.webView.frame = CGRect(x: 0, y: 0, width: width, height: 700)
        try await harness.load(html)
        let raw = try #require(try await harness.evaluateString("""
            (() => { const box = (s) => document.querySelector(s).getBoundingClientRect();
              const title = box('.doc-lead'), text = box('.frus-document p.body'), notes = box('.fn-list');
              return [innerWidth, text.left - title.left, title.right - text.right, notes.left - title.left, title.right - notes.right].join(' '); })()
            """))
        let measured = raw.split(separator: " ").compactMap { Double($0) }
        try #require(measured.count == 5, "\(raw)")
        #expect(measured[0] == Double(width), "the page is laid out \(measured[0]) px wide")
        let margin = min(48, max(0, Double(width - 504) / 2))
        for (index, side) in ["the text's left", "the text's right", "the notes' left", "the notes' right"].enumerated() {
            #expect(abs(measured[index + 1] - margin) < 1, "\(side) stands \(measured[index + 1]) px inside the title, not \(margin)")
        }
    }
}
#endif
