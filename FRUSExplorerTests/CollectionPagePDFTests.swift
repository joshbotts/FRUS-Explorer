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
@testable import FRUSExplorer

// MARK: - CollectionPagePDFTests

/// The page in the app's half (L48): the PDF read back, for its paper and its breaks; the device's paper as the export
/// sheet keeps it and hands it to the formats laid out on paper. The kit's half is `CollectionPageRuleTests`.
///
/// Version history:
///   1.0 — L48: initial implementation
///   1.1 — L107: the query log's page reads from its top down (#2078)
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
