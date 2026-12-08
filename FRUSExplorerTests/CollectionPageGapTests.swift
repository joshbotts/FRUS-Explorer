// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import PDFKit
import SwiftData
import Testing
@testable import FRUSExplorer

// MARK: - CollectionPageGapTests

/// L48's gap, shown first (decision 183): the page's two choices that a collection keeps (the owner's answer of
/// 2026-11-27, "Split by who it follows"): each document on a new page or run on, and page numbers in Word. A
/// collection file that asks for them is imported, and the collection is exported as the export sheet exports it
/// (`ExportFormat.exportOptions(for:)`), in the three formats that print pages.
///
/// Written against the code before L48, which knows neither key: the import drops both, and each export prints what
/// 1.0 prints. So the four tests that ask for a choice fail there, each at what it asks for, and the control passes:
/// before a choice is set, each format prints what it printed (J28), a page for each document in the PDF on Letter,
/// a break after each document's text in the printed web page, and in Word no break, no page size and no footer.
///
/// The third choice, Letter or A4, is the device's (the same answer) and has no key a file could carry; the control
/// reads its gap, a PDF of 612 by 792 points and a Word file that names no size.
///
/// Version history:
///   1.0 — L48: initial implementation
///   1.1 — L112: with no choice set, the web page's own break falls after each document's section, and run on undoes it
@MainActor
@Suite("L48's gap: a collection's page choices reach its PDF, its web page and its Word file")
struct CollectionPageGapTests {

    /// A collection file of no entries whose top level holds `pageKeys`, each a line ending in a comma.
    private static func file(_ pageKeys: String) -> String {
        """
        {
          "format" : "fruscollection",
          "formatVersion" : 2,
          "minimumReaderVersion" : 1,
          "name" : "The page",\(pageKeys)
          "composition" : {
            "applyHighlights" : false,
            "defaultBodyDepth" : "full",
            "footnoteStyle" : "all",
            "includeNotes" : false,
            "includeWordCloud" : false,
            "tocStyle" : "citation"
          },
          "entries" : []
        }
        """
    }

    /// The collection a file holding `pageKeys` imports as, with the container that holds it.
    private static func imported(_ pageKeys: String) throws -> (collection: FRUSExplorer.Collection,
                                                                container: ModelContainer) {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let file = try NativeCollectionSerializer.decode(Data(Self.file(pageKeys).utf8))
        let collection = NativeCollectionSerializer.apply(file, into: context)
        try context.save()
        return (collection, container)
    }

    /// The Word file of the two telegrams' collection (`CollectionRenderingFixtures.plain()`) under `collection`'s
    /// options, as text: the package is stored, not deflated, so each part's XML is in it as written.
    private static func wordPackage(for collection: FRUSExplorer.Collection) async throws -> String {
        let (metadata, items, _) = try await CollectionRenderingFixtures.plain()
        let data = DocxCollectionExporter().documentData(metadata: metadata, items: items,
                                                         options: ExportFormat.docx.exportOptions(for: collection))
        return String(decoding: data, as: UTF8.self)
    }

    /// The PDF of the same collection under `collection`'s options.
    private static func pdf(for collection: FRUSExplorer.Collection) async throws -> PDFDocument {
        let (metadata, items, _) = try await CollectionRenderingFixtures.plain()
        let url = try await PDFCollectionExporter().export(metadata: metadata, items: items,
                                                           options: ExportFormat.pdf.exportOptions(for: collection))
        return try #require(PDFDocument(url: url))
    }

    /// The web page of the same collection under `collection`'s options.
    private static func webPage(for collection: FRUSExplorer.Collection) async throws -> String {
        let (metadata, items, _) = try await CollectionRenderingFixtures.plain()
        let url = try await HTMLCollectionExporter().export(metadata: metadata, items: items,
                                                            options: ExportFormat.html.exportOptions(for: collection))
        return try String(contentsOf: url, encoding: .utf8)
    }

    /// The index of the PDF's page whose text holds `words`, its lines joined by spaces.
    private static func page(of words: String, in pdf: PDFDocument) -> Int? {
        (0..<pdf.pageCount).first { index in
            (pdf.page(at: index)?.string ?? "")
                .components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }
                .joined(separator: " ").contains(words)
        }
    }

    /// The Word paragraph, `<w:p>` to `</w:p>`, that holds `needle`, and the paragraph before it.
    private static func paragraph(holding needle: String, in package: String) -> (paragraph: Substring,
                                                                                previous: Substring?)? {
        guard let hit = package.range(of: needle),
              let open = package[..<hit.lowerBound].range(of: "<w:p>", options: .backwards),
              let close = package[hit.upperBound...].range(of: "</w:p>") else { return nil }
        let paragraph = package[open.lowerBound..<close.upperBound]
        guard let previousOpen = package[..<open.lowerBound].range(of: "<w:p>", options: .backwards),
              let previousClose = package[previousOpen.upperBound...].range(of: "</w:p>") else {
            return (paragraph, nil)
        }
        return (paragraph, package[previousOpen.lowerBound..<previousClose.upperBound])
    }

    // MARK: Each choice, asked for

    @Test("Page numbers in Word: the Word file has a footer that numbers its pages")
    func wordNumbersItsPages() async throws {
        let (collection, container) = try Self.imported(#"\#n  "pageNumbersInWord" : true,"#)
        let package = try await Self.wordPackage(for: collection)
        #expect(package.contains("<w:footerReference"), "the Word file's section names no footer")
        #expect(package.contains("<w:ftr") && package.contains(" PAGE "), "no footer of the Word file numbers its pages")
        withExtendedLifetime(container) {}
    }

    @Test("Each document on a new page: in Word, the second document begins a page")
    func wordStartsEachDocumentOnANewPage() async throws {
        let (collection, container) = try Self.imported(#"\#n  "documentBreak" : "newPage","#)
        let package = try await Self.wordPackage(for: collection)
        // The second document's first paragraph holds its contents row's bookmark.
        let second = try #require(Self.paragraph(holding: "w:name=\"\(DocxCollectionExporter.bookmarkName(row: 2))\"",
                                                 in: package))
        let breaksBefore = second.paragraph.contains("<w:pageBreakBefore/>")
            || (second.previous.map { $0.contains("<w:br w:type=\"page\"/>") && !$0.contains("<w:t") } ?? false)
        #expect(breaksBefore, "the second document runs on from the first in the Word file:\n\(second.paragraph)")
        withExtendedLifetime(container) {}
    }

    @Test("Run on: in the PDF, the second document begins on the first document's page")
    func pdfRunsDocumentsOn() async throws {
        let (collection, container) = try Self.imported(#"\#n  "documentBreak" : "runOn","#)
        let pdf = try await Self.pdf(for: collection)
        let first = Self.page(of: "The Ambassador saw the Foreign Minister", in: pdf)
        let second = Self.page(of: "The Executive Committee met", in: pdf)
        #expect(first != nil && second != nil, "the PDF prints neither document's text")
        #expect(first == second, "the PDF starts the second document on a page of its own (\(String(describing: first)), \(String(describing: second)))")
        withExtendedLifetime(container) {}
    }

    @Test("Run on, and a new page for each: the printed web page follows the choice")
    func webPageFollowsTheChoice() async throws {
        let runOn = try Self.imported(#"\#n  "documentBreak" : "runOn","#)
        let runOnPage = try await Self.webPage(for: runOn.collection)
        #expect(runOnPage.contains("section[id^=\"doc-\"] + * { page-break-before: auto; break-before: auto; }"),
                "run on: the printed web page still breaks after each document (L112: the rule it undoes)")

        let newPage = try Self.imported(#"\#n  "documentBreak" : "newPage","#)
        let newPagePage = try await Self.webPage(for: newPage.collection)
        #expect(newPagePage.contains("break-before: page"),
                "a new page for each: the printed web page does not start each document on a page of its own")
        withExtendedLifetime((runOn.container, newPage.container)) {}
    }

    // MARK: The control: no choice set

    @Test("With no choice set, each format prints its own: the PDF a page per document on Letter, the web page a break after each document, Word nothing")
    func noChoiceIsWhatEachFormatPrinted() async throws {
        let (collection, container) = try Self.imported("")
        let pdf = try await Self.pdf(for: collection)
        let mediaBox = try #require(pdf.page(at: 0)?.bounds(for: .mediaBox))
        #expect(mediaBox.size == CGSize(width: 612, height: 792), "the PDF's page is \(mediaBox.size), not Letter")
        let first = Self.page(of: "The Ambassador saw the Foreign Minister", in: pdf)
        let second = Self.page(of: "The Executive Committee met", in: pdf)
        #expect(first != nil && second != nil && first != second, "the PDF runs the documents on")

        let page = try await Self.webPage(for: collection)
        // Since L112 (L107's (a), answer 222) the page's own break falls after each document's section, its notes with it,
        // where 1.0's fell after its text; neither choice's rule is on the page.
        #expect(page.contains("section[id^=\"doc-\"] + * { page-break-before: always; break-before: page; }"))
        #expect(!page.contains(".frus-document { page-break-after"))
        #expect(!page.contains("break-before: auto") && !page.contains("section[id^=\"doc-\"], section[id^=\"doc-\"] + *"))

        let package = try await Self.wordPackage(for: collection)
        #expect(package.contains("<w:sectPr/>"), "the Word file's section names a page size, margins or a footer")
        #expect(!package.contains("<w:footerReference") && !package.contains("<w:pageBreakBefore/>"))
        withExtendedLifetime(container) {}
    }
}
