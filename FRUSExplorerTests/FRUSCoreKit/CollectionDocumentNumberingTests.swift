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

// MARK: - NumberedListSource

/// A block's data source over the shipped catalogue and values a test gives, which names documents as the collection's own
/// does: by their short forms, and by the collection's numbers where it has them.
///
/// Version history:
///   1.0 — L193: initial implementation
struct NumberedListSource: CollectionGeneratedBlockDataSource {
    /// The catalogue, by volume.
    var catalogue: [String: VolumeManifestEntry] = [:]
    /// The collection's citation style.
    var citationStyle: CitationStyle = .historyAtState
    /// The collection's own numbers, or `nil`.
    var documentNumbering: CollectionDocumentNumbering?
    /// The numbers the index stores, where they aren't the ids'.
    var stored: [String: String] = [:]
    /// Who is named in which documents.
    var mentions: [CollectionGeneratedBlocks.PersonMention] = []
    /// The tags and what they reach.
    var tags: [CollectionGeneratedBlocks.TagRecord] = []
    /// The documents' source notes.
    var sources: [CollectionGeneratedBlocks.SourceRecord] = []
    /// The documents' dates.
    var dates: [String: DocumentDateMetadata] = [:]
    /// The terms the documents link.
    var terms: [CollectionGeneratedBlocks.TermMention] = []
    /// What the documents cite.
    var cited: [CitedReference] = []
    /// The pages the documents are printed on.
    var pages: [String: ClosedRange<Int>] = [:]

    /// The source over the shipped catalogue.
    static func shipped() throws -> NumberedListSource {
        NumberedListSource(catalogue: Dictionary(try testManifestEntries().map { ($0.volumeId, $0) },
                                                  uniquingKeysWith: { first, _ in first }))
    }

    func citation(volumeId: String, documentId: String, printedNumber: String?) -> String { "\(volumeId)/\(documentId)." }

    func shortCitation(volumeId: String, documentId: String, printedNumber: String?) -> String {
        let number = CitableDocumentNumber.resolve(printed: printedNumber, documentId: documentId)
        return catalogue[volumeId].map {
            CitationItalics.underscored(FRUSShortCitation($0).citation(documentNumber: number, in: citationStyle))
        } ?? "\(volumeId)/\(documentId)"
    }

    func shortVolumeCitation(volumeId: String) -> String {
        catalogue[volumeId].map { CitationItalics.underscored(FRUSShortCitation($0).volume(in: citationStyle)) } ?? volumeId
    }

    func shortVolumeName(volumeId: String) -> String {
        catalogue[volumeId].map { FRUSShortCitation($0).volume(in: citationStyle, namesSeries: false) } ?? volumeId
    }

    func documentNumbers(for documents: [(volumeId: String, documentId: String)]) async -> [String: String] { stored }
    func dateMetadata(for documents: [(volumeId: String, documentId: String)]) async -> [String: DocumentDateMetadata] { dates }
    func documentSources(for documents: [(volumeId: String, documentId: String)]) async
        -> [CollectionGeneratedBlocks.SourceRecord] { sources }
    func archivalResolution(recordGroup: String?, lotFile: String?) -> CollectionGeneratedBlocks.ArchivalLink? { nil }
    func personMentions(for documents: [(volumeId: String, documentId: String)]) async
        -> [CollectionGeneratedBlocks.PersonMention] { mentions }
    func tagRecords() async -> [CollectionGeneratedBlocks.TagRecord] { tags }
    func linkedTerms(for documents: [(volumeId: String, documentId: String)]) async
        -> [CollectionGeneratedBlocks.TermMention] { terms }
    func citedReferences(for documents: [(volumeId: String, documentId: String)]) async -> [CitedReference] { cited }
    func printedPages(for documents: [(volumeId: String, documentId: String)]) async -> [String: ClosedRange<Int>] { pages }

    /// `id`'s mention of `name`.
    static func mention(_ name: String, _ volume: String, _ id: String, _ description: String? = nil)
        -> CollectionGeneratedBlocks.PersonMention {
        .init(identityKey: name, name: name, description: description, role: nil, volumeId: volume, documentId: id)
    }
}

// MARK: - CollectionDocumentNumberingTests

/// A collection's own numbers for its documents (L193; the owner's answers 764 and 1043 to 1050): the rule that numbers them,
/// the words they're written in, and how a list names a document by one.
///
/// Several expectations are rows of the owner's own collection as the page they approved printed them. A failure of one that
/// follows a change of the words says "this moved", not "do not move it" (the owner's decision 9).
///
/// Version history:
///   1.0 — L193: initial implementation
@Suite("L193: a collection's own numbers for its documents")
struct CollectionDocumentNumberingTests {

    /// Four entries, the first document in two places.
    private static let entered: [(volumeId: String, documentId: String)] = [
        ("frus1941v02", "d486"), ("frus1981-88v01", "d76"), ("frus1961-63v15", "d245"), ("frus1941v02", "d486"),
    ]

    @Test("Each entry takes the next number, and a document entered twice has both")
    func eachEntryIsNumbered() {
        let numbering = CollectionDocumentNumbering(documents: Self.entered)
        #expect(numbering.name(volumeId: "frus1981-88v01", documentId: "d76") == "Item 2")
        #expect(numbering.name(volumeId: "frus1941v02", documentId: "d486") == "Items 1 and 4")
        #expect(numbering.name(volumeId: "frus1941v02", documentId: "d487") == nil, "a document the collection doesn't hold")
        #expect(numbering.named("_FRUS_, 1941, vol. II, doc. 486.", volumeId: "frus1941v02", documentId: "d486")
                == "Items 1 and 4 (_FRUS_, 1941, vol. II, doc. 486)")
        #expect(numbering.named("_FRUS_, 1941, vol. II, doc. 487.", volumeId: "frus1941v02", documentId: "d487")
                == "_FRUS_, 1941, vol. II, doc. 487.", "a document with no number keeps its citation")
    }

    @Test("Three or more in a row are a range, two are not, and each number is written once")
    func ranges() {
        #expect(CollectionDocumentNumbering.ranges([24, 10, 12, 11, 23, 10]) == ["10–12", "23", "24"])
        #expect(CollectionDocumentNumbering.ranges([Int]()).isEmpty)
        #expect(CollectionDocumentNumbering.ranges([1, 2, 3, 4]) == ["1–4"])
        let numbering = CollectionDocumentNumbering(documents: Self.entered)
        #expect(numbering.phrase([7, 3, 2, 1, 4]) == "Items 1–4 and 7")
        #expect(numbering.list(of: Self.entered) == "Items 1–4", "a document entered twice brings both its numbers")
        #expect(numbering.list(of: [Self.entered[1]]) == "Item 2")
        #expect(numbering.list(of: [("frus1941v02", "d999")]) == nil)
    }

    @Test("Parentheses inside parentheses are brackets: Potsdam's name, and a page the note cited")
    func brackets() {
        let numbering = CollectionDocumentNumbering(documents: [("frus1945Berlinv02", "d710a-1"), ("frus1946v06", "d660")])
        #expect(numbering.named("_FRUS_, The Conference of Berlin (The Potsdam Conference), 1945, vol. II.",
                                volumeId: "frus1945Berlinv02", documentId: "d710a-1")
                == "Item 1 (_FRUS_, The Conference of Berlin [The Potsdam Conference], 1945, vol. II)")
        let byPage = CollectionContentAssembly.citedByPage("_FRUS_, 1946, vol. VI, doc. 660.", page: 931)
        #expect(numbering.named(byPage, volumeId: "frus1946v06", documentId: "d660")
                == "Item 2 (_FRUS_, 1946, vol. VI, doc. 660 [p. 931])")
    }

    @Test("The two words are the collection's to change, and the word for several falls back to its word for one")
    func theWords() {
        let documents: [(volumeId: String, documentId: String)] = [("a", "d1"), ("a", "d2"), ("a", "d3")]
        func list(_ json: String?) -> String? {
            CollectionDocumentNumbering(documents: documents, wording: CollectionWording(json: json)).list(of: documents)
        }
        #expect(list(nil) == "Items 1–3")
        #expect(list(#"{"item":"Reading","items":"Readings"}"#) == "Readings 1–3")
        #expect(list(#"{"item":"Reading"}"#) == "Reading 1–3", "one field filled in is enough")
        #expect(list(#"{"items":"Readings"}"#) == "Readings 1–3")
        let words = CollectionWording(json: #"{"item":"Reading"}"#)
        #expect(CollectionDocumentNumbering.name(of: 1204, wording: words) == "Reading 1204", "an ordinal takes no comma")
        #expect(words.text(for: .items) == "Reading" && words.ownWord(for: .items) == nil)
        #expect(words.rewordedLabels == [.item])
        // Neither is a block's title, so no block takes one for its own.
        #expect(CollectionWording.Label.allCases.filter(\.isDocumentNumbers) == [.item, .items])
        #expect(CollectionWording.Label.item.blockType == nil && CollectionWording.Label.items.blockType == nil)
    }

    @Test("A volume's words without the series' name are its short form's, in every style")
    func volumeNames() throws {
        for entry in try testManifestEntries() {
            let short = FRUSShortCitation(entry)
            for style in CitationStyle.allCases {
                let series = style == .historyAtState ? "_FRUS_, " : "*FRUS*, "
                let words = short.volume(in: style, namesSeries: false)
                #expect(short.volume(in: style) == series + words, "\(entry.volumeId)")
                #expect(!words.isEmpty)
            }
        }
    }
}

// MARK: - CollectionNumberedPlanTests

/// The number over each document, in the plan, the web page and Word (L193; the owner's answer 1043).
///
/// Version history:
///   1.0 — L193: initial implementation
///   1.1 — L212: in Word it's part of the heading, so that Word's list of headings has it (the owner's answer 1112)
@Suite("L193: the collection's number over each document")
struct CollectionNumberedPlanTests {

    private typealias F = PlanFixtures

    /// The options of a collection that numbers its documents, with `leads` for its opening and `labels` for its words.
    static func options(volumeHeadingLeads leads: Bool = false, labels: String? = nil) -> CollectionExportOptions {
        CollectionExportOptions(volumeHeadingLeads: leads, wording: CollectionWording(json: labels), numbersDocuments: true)
    }

    /// A titled document, a section's heading, an untitled one and the first again: three numbers.
    static func items() async throws -> [CollectionExportItem] {
        let titled = try await F.document(F.early, id: "d475", volume: "frus1946v06", title: "The Long Telegram")
        let modern = try await F.document(F.modern, id: "d1")
        return [.document(titled), .heading("Part Two", level: 1), .document(modern), .document(titled)]
    }

    /// `html` as a screen reader meets it: without what is hidden from it, its tags or its addresses, the regions' names kept.
    static func spoken(_ html: String) -> String {
        html.replacingOccurrences(of: #"<p[^>]*aria-hidden="true"[^>]*>.*?</p>"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"<section[^>]*aria-label="([^"]*)"[^>]*>"#, with: "$1 ", options: .regularExpression)
            .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
    }

    @Test("The number is the plan's first line, the contents list's own, and runs through the whole collection")
    func thePlansFirstLine() async throws {
        let plan = CollectionExportPlan(items: try await Self.items(), options: Self.options())
        let documents = plan.items.compactMap(\.document)
        #expect(documents.compactMap(\.numberLine?.text) == ["Item 1", "Item 2", "Item 3"])
        #expect(documents.allSatisfy { $0.lines.first?.role == .number && $0.lines.filter { $0.role == .number }.count == 1 })
        #expect(documents.allSatisfy { $0.numberLine?.headingLevel == nil }, "the number is no heading of its own")
        #expect(plan.contents.compactMap(\.number) == [1, 2, 3], "the contents list and the documents' heads agree")
        #expect(documents.map(\.headingLine?.role) == [.title, .citation, .title], "what leads is what led")
    }

    @Test("A collection that doesn't number its documents has no number on its page or in Word, and none of its style")
    func offHasNone() async throws {
        let items = try await Self.items()
        for leads in [false, true] {
            let options = CollectionExportOptions(volumeHeadingLeads: leads)
            let plan = CollectionExportPlan(items: items, options: options)
            #expect(plan.items.compactMap(\.document).allSatisfy { $0.numberLine == nil })
            let page = F.page(items, options: options), package = F.package(items, options: options)
            // The print rules name the number's class on every page, with a document's other first lines (L212). Nothing here has it.
            #expect(!page.contains("class=\"doc-number\"") && !page.contains(".doc-number {") && !page.contains("Item 1"),
                    "the page has the number, or its style")
            #expect(!package.contains("DocumentNumber") && !package.contains("Item 1"), "the file has the number, or its style")
        }
    }

    @Test("On the web page the number is inside the heading that leads, once, before its words and outside its link")
    func insideTheHeading() async throws {
        let html = F.page(try await Self.items(), options: Self.options())
        #expect(html.contains("<h2 class=\"doc-lead\"><span class=\"doc-number\">Item 1</span> The Long Telegram</h2>"))
        // The document in a section takes that section's level, and its citation's link doesn't take in the number.
        #expect(html.contains("<h3 class=\"doc-lead\"><span class=\"doc-number\">Item 2</span> <a href="))
        #expect(html.contains(".doc-number {"), "the page has the number and not its style")
        let spoken = Self.spoken(html)
        for number in 1...3 {
            #expect(spoken.components(separatedBy: "Item \(number)").count == 2, "Item \(number) is said other than once")
        }
    }

    @Test("Where the volume's heading leads the region is named by the number, and the line it stands on is not said again")
    func inTheRegionsName() async throws {
        let documents = try await CollectionRegionNameGapTests.threeDocuments()
        let items: [CollectionExportItem] = [.document(documents[0]), .document(documents[2]), .document(documents[0])]
        let options = Self.options(volumeHeadingLeads: true)
        let names = CollectionExportPlan(items: items, options: options).items.compactMap(\.document).map(\.regionName)
        // Each begins with a number no other has, so none needs its entry's place (#2199).
        #expect(names == ["Item 1, FRUS, 1977–1980, vol. VI, doc. 1", "Item 2, FRUS, 1946, vol. VI, doc. 475",
                          "Item 3, FRUS, 1977–1980, vol. VI, doc. 1"])
        let html = F.page(items, options: options)
        #expect(html.contains("aria-label=\"Item 2, FRUS, 1946, vol. VI, doc. 475\">\n"
                              + "  <p class=\"doc-number\" aria-hidden=\"true\">Item 2</p>\n  <p class=\"doc-citation\">"))
        let spoken = Self.spoken(html)
        for number in 1...3 {
            #expect(spoken.components(separatedBy: "Item \(number)").count == 2, "Item \(number) is said other than once")
        }
    }

    @Test("With its parts marked, the number and the words after it are two parts, and neither holds the other")
    func twoParts() async throws {
        let items = try await Self.items()
        let html = CollectionPartMarkTests.page(items, options: Self.options(), marks: true)
        #expect(html.contains("<h2 class=\"doc-lead\"><span class=\"doc-number\" data-part=\"number\" data-part-name=\"Number\">Item 1"
                              + "</span> <span style=\"display: block\" data-part=\"title\" data-part-name=\"Title\">The Long Telegram</span></h2>"))
        let leading = CollectionPartMarkTests.page([items[2]], options: Self.options(volumeHeadingLeads: true), marks: true)
        #expect(leading.contains("<p class=\"doc-number\" aria-hidden=\"true\" data-part=\"number\" data-part-name=\"Number\">Item 1</p>"))
        for (item, leads) in [(items[0], false), (items[2], false), (items[2], true)] {
            let options = Self.options(volumeHeadingLeads: leads)
            let document = try #require(CollectionExportPlan(items: [item], options: options).items[0].document)
            let page = CollectionPartMarkTests.page([item], options: options, marks: true)
            // The collection's own name is a part of the page too, above its documents.
            #expect(CollectionPartMarkTests.parts(in: page) == ["collectionName"] + document.lines.map(\.role.rawValue))
        }
    }

    @Test("A fragment prints a number only where its caller says which")
    func aFragment() async throws {
        let renderer = CollectionItemHTMLRenderer(options: Self.options())
        let item = try await Self.items()[0]
        #expect(!renderer.itemHTML(item).contains("doc-number"))
        #expect(renderer.itemHTML(item, number: 7).contains("<span class=\"doc-number\">Item 7</span>"))
    }

    @Test("In Word the number is the first line of its document's heading, in a style the file defines, where the contents row leads")
    func inWord() async throws {
        let items = try await Self.items()
        let package = F.package(items, options: Self.options())
        let headings = F.paragraphs(in: package, holding: ">Item 1 </w:t>")
        #expect(headings.count == 1, "\(headings)")
        let heading = try #require(headings.first)
        #expect(heading.contains("<w:pPr><w:pStyle w:val=\"Heading2\"/><w:keepNext/><w:outlineLvl w:val=\"1\"/></w:pPr>"), "\(heading)")
        // The line's end is inside the paragraph, and the row's bookmark holds the number and the title.
        #expect(heading.contains("<w:bookmarkStart w:id=\"1\" w:name=\"frus_row_1\"/><w:r><w:rPr>"
                                 + "<w:rStyle w:val=\"DocumentNumberInHeading\"/></w:rPr><w:t xml:space=\"preserve\">Item 1 </w:t><w:br/></w:r>"),
                "\(heading)")
        #expect(heading.contains(">The Long Telegram</w:t>"))
        #expect(!package.contains("<w:pStyle w:val=\"DocumentNumber\"/>"), "the number has a paragraph beside the heading that has it")
        // In both the heading's style and the words', bold would cancel itself.
        let style = try #require(package.components(separatedBy: "<w:style w:type=\"character\" w:styleId=\"DocumentNumberInHeading\">").last?
            .components(separatedBy: "</w:style>").first)
        #expect(style.contains("<w:sz w:val=\"20\"/>") && !style.contains("<w:b/>"), "\(style)")
        // A new page for each document breaks before the number, not after it.
        var paged = Self.options()
        paged.documentBreak = .newPage
        let last = try #require(F.paragraphs(in: F.package(items, options: paged), holding: ">Item 3 </w:t>").first)
        #expect(last.contains("<w:keepNext/><w:pageBreakBefore/><w:outlineLvl"), "\(last)")
    }

    /// What Word's list of headings shows of `package`, its Navigation pane (L212): a line for each heading, with its level, 1 for
    /// the topmost, and its words on one line. A paragraph is one by an outline level of its own, or of its style's.
    static func wordsHeadings(in package: String) throws -> [String] {
        func level(in xml: String) -> Int? {
            xml.components(separatedBy: "<w:outlineLvl w:val=\"").dropFirst().first.flatMap { Int($0.prefix { $0 != "\"" }) }
        }
        func value(after mark: String, in xml: String) -> String? {
            xml.components(separatedBy: mark).dropFirst().first.map { String($0.prefix { $0 != "\"" }) }
        }
        var styles: [String: Int] = [:]
        for style in package.components(separatedBy: "<w:style w:type=\"paragraph\" w:styleId=\"").dropFirst() {
            styles[String(style.prefix { $0 != "\"" })] = level(in: style.components(separatedBy: "</w:style>")[0])
        }
        let body = try #require(package.components(separatedBy: "<w:body>").dropFirst().first?.components(separatedBy: "</w:body>").first)
        return body.components(separatedBy: "<w:p>").dropFirst().compactMap { paragraph in
            let paragraph = paragraph.components(separatedBy: "</w:p>")[0]
            guard let level = level(in: paragraph) ?? value(after: "<w:pStyle w:val=\"", in: paragraph).flatMap({ styles[$0] }), level < 9
            else { return nil }
            let words = paragraph.components(separatedBy: "<w:t").dropFirst().filter { $0.hasPrefix(" ") || $0.hasPrefix(">") }
                .compactMap { $0.components(separatedBy: "</w:t>")[0].components(separatedBy: ">").last }
            return "\(level + 1) \(words.joined())"
        }
    }

    @Test("Word's list of headings has the number at the start of its document's line, or on a line over the volume's own heading (L212)")
    func inWordsListOfHeadings() async throws {
        let items = try await Self.items()
        var list = try Self.wordsHeadings(in: F.package(items, options: Self.options()))
        #expect(list.filter { $0.contains("Item ") } == [
            "2 Item 1 The Long Telegram", "3 Item 2 Foreign Relations of the United States, Volume VI, Document 1.",
            "3 Item 3 The Long Telegram"], "\(list)")

        // Where the volume's heading leads, the citation stands between it and the number.
        let titled = items[0], untitled = items[2], leads = Self.options(volumeHeadingLeads: true)
        list = try Self.wordsHeadings(in: F.package([untitled, titled], options: leads))
        var number = try #require(list.firstIndex(of: "2 Item 1"), "\(list)")
        #expect(list[number + 1].hasPrefix("3 1. Letter From President Carter"), "\(list)")
        #expect(list.contains("4 Enclosure") && list.contains("2 Item 2 The Long Telegram"), "\(list)")

        // So too where the text doesn't print, and the volume's heading is a line of the plan's.
        let citedAlone = try await F.document(F.modern, id: "d1", depth: .index)
        list = try Self.wordsHeadings(in: F.package([.document(citedAlone)], options: leads))
        number = try #require(list.firstIndex(of: "2 Item 1"), "\(list)")
        #expect(list[number + 1].hasPrefix("3 1. Letter From President Carter"), "\(list)")

        // Without numbers the volume's heading is the document's, as it was.
        list = try Self.wordsHeadings(in: F.package([untitled], options: CollectionExportOptions(volumeHeadingLeads: true)))
        #expect(list.contains { $0.hasPrefix("2 1. Letter From President Carter") } && list.contains("3 Enclosure"), "\(list)")
    }

    @Test("The collection's own word prints over the document, in its region's name and in Word")
    func itsOwnWord() async throws {
        let items = try await Self.items()
        let labels = #"{"item":"Reading"}"#
        #expect(F.page(items, options: Self.options(labels: labels)).contains("<span class=\"doc-number\">Reading 2</span>"))
        #expect(F.package(items, options: Self.options(labels: labels)).contains(">Reading 3 </w:t>"))
        let named = CollectionExportPlan(items: [items[2]], options: Self.options(volumeHeadingLeads: true, labels: labels))
        #expect(named.items[0].document?.regionName?.hasPrefix("Reading 1, ") == true)
    }
}

// MARK: - CollectionNumberedListTests

/// How a collection's lists name its documents (L193): by its own numbers (answer 1044), and without them across volumes by
/// each volume's short form (answer 1048). The rows are the owner's own collection's, as the page they approved printed them.
///
/// Version history:
///   1.0 — L193: initial implementation
@Suite("L193: the lists that name a collection's documents")
@MainActor
struct CollectionNumberedListTests {

    typealias Blocks = CollectionGeneratedBlocks
    typealias Source = NumberedListSource
    typealias Ref = (volumeId: String, documentId: String)

    /// The five documents that name Carter, at the places the owner's collection has them: 10, 11, 12, 23 and 24 of 24.
    static let carter: [Ref] = [("frus1977-80v17p3", "d152"), ("frus1977-80v08", "d181"), ("frus1977-80v01", "d96"),
                                ("frus1977-80v11p1", "d115"), ("frus1977-80v11p1", "d123")]
    static let collection: [Ref] = (1...9).map { ("frus1961-63v15", "d\($0)") } + carter.prefix(3)
        + (10...19).map { ("frus1961-63v15", "d\($0)") } + carter.suffix(2)

    /// The rows of `type` over `documents`, as "text | secondary", indented rows after two spaces.
    static func rows(_ type: CollectionGeneratedBlockType, _ documents: [Ref], _ source: Source) async -> [String] {
        await Blocks.resolve(type: type, documents: documents, dataSource: source, locale: Locale(identifier: "en_US")).rows
            .map { String(repeating: "  ", count: $0.indentLevel) + $0.text + ($0.secondaryText.map { " | \($0)" } ?? "") }
    }

    @Test("The Persons Index: the numbers alone, or each volume's documents together under its short form")
    func persons() async throws {
        var source = try Source.shipped()
        source.mentions = Self.carter.map { Source.mention("Carter, Jimmy", $0.volumeId, $0.documentId, "President") }
        let plain = await Self.rows(.personsIndex, Self.collection, source)
        #expect(plain == ["Carter, Jimmy | President — Documents 152 (1977–1980, vol. XVII, pt. 3); 181 (1977–1980, vol. VIII); "
                          + "96 (1977–1980, vol. I); 115, 123 (1977–1980, vol. XI, pt. 1)"])
        source.documentNumbering = CollectionDocumentNumbering(documents: Self.collection)
        let numbered = await Self.rows(.personsIndex, Self.collection, source)
        #expect(numbered == ["Carter, Jimmy | President — Items 10–12, 23, 24"])
        // A Chicago or Turabian collection writes a volume's number in arabic figures, as its citations do.
        source.documentNumbering = nil
        source.citationStyle = .turabian
        let turabian = await Self.rows(.personsIndex, Self.collection, source)
        #expect(turabian.first?.contains("152 (1977–1980, vol. 17, pt. 3); 181 (1977–1980, vol. 8);") == true, "\(turabian)")
    }

    @Test("A volume's documents share its name wherever they stand in the collection's order")
    func oneVolumeApart() async throws {
        var source = try Source.shipped()
        let documents: [Ref] = [("frus1961-63v11", "d255"), ("frus1964-68v29p1", "d330"), ("frus1961-63v11", "d260")]
        source.mentions = documents.map { Source.mention("Rusk, Dean", $0.volumeId, $0.documentId) }
        let rows = await Self.rows(.personsIndex, documents, source)
        #expect(rows == ["Rusk, Dean | Documents 255, 260 (1961–1963, vol. XI); 330 (1964–1968, vol. XXIX, pt. 1)"])
    }

    @Test("One volume's collection names its documents by their numbers alone, as it did")
    func oneVolume() async throws {
        var source = try Source.shipped()
        let documents: [Ref] = [("frus1961-63v15", "d245"), ("frus1961-63v15", "d251")]
        source.mentions = documents.map { Source.mention("Ulbricht, Walter", $0.volumeId, $0.documentId) }
        source.tags = [.init(name: "Berlin", documents: documents)]
        #expect(await Self.rows(.personsIndex, documents, source) == ["Ulbricht, Walter | Documents 245, 251"])
        #expect(await Self.rows(.thematicIndex, documents, source) == ["Berlin", "  Document 245", "  Document 251"])
    }

    @Test("The Thematic Index and Sources & Archives: the number, then the document's short form in parentheses")
    func oneDocumentRows() async throws {
        var source = try Source.shipped()
        let documents: [Ref] = [("frus1964-68v29p1", "d330"), ("frus1961-63v11", "d255")]
        source.tags = [.init(name: "Prisoners", documents: documents)]
        source.sources = documents.map {
            .init(volumeId: $0.volumeId, documentId: $0.documentId, repository: "Johnson Library", recordGroup: nil,
                  lotFile: nil, seriesName: "National Security File", rawText: "Johnson Library, National Security File")
        }
        #expect(await Self.rows(.thematicIndex, documents, source)
                == ["Prisoners", "  Document 330 (1964–1968, vol. XXIX, pt. 1)", "  Document 255 (1961–1963, vol. XI)"])
        let plain = await Self.rows(.archivalSources, documents, source)
        #expect(plain.dropFirst() == ["  Document 330 (1964–1968, vol. XXIX, pt. 1)", "  Document 255 (1961–1963, vol. XI)"])
        source.documentNumbering = CollectionDocumentNumbering(documents: documents)
        #expect(await Self.rows(.thematicIndex, documents, source)
                == ["Prisoners", "  Item 1 (_FRUS_, 1964–1968, vol. XXIX, pt. 1, doc. 330)", "  Item 2 (_FRUS_, 1961–1963, vol. XI, doc. 255)"])
        let numbered = await Self.rows(.archivalSources, documents, source)
        #expect(numbered.dropFirst() == ["  Item 1 (_FRUS_, 1964–1968, vol. XXIX, pt. 1, doc. 330)", "  Item 2 (_FRUS_, 1961–1963, vol. XI, doc. 255)"])
    }

    @Test("A document its volume prints without a number: its id with its volume, or the collection's number")
    func unnumbered() async throws {
        var source = try Source.shipped()
        let documents: [Ref] = [("frus1945Berlinv02", "d710"), ("frus1945Berlinv02", "d710a-1"), ("frus1941v02", "d486")]
        source.stored = ["frus1945Berlinv02/d710": "710", "frus1945Berlinv02/d710a-1": "[Unnumbered document following Document 710 (#1)]",
                         "frus1941v02/d486": "486"]
        source.mentions = documents.map { Source.mention("Stalin, Joseph", $0.volumeId, $0.documentId) }
        source.tags = [.init(name: "Potsdam", documents: [documents[1]])]
        let volume = "The Conference of Berlin [The Potsdam Conference], 1945, vol. II"
        #expect(await Self.rows(.personsIndex, documents, source)
                == ["Stalin, Joseph | Documents 710 (\(volume)); Unnumbered (d710a-1, \(volume)); 486 (1941, vol. II)"])
        #expect(await Self.rows(.thematicIndex, documents, source) == ["Potsdam", "  Unnumbered (d710a-1, \(volume))"])
        source.documentNumbering = CollectionDocumentNumbering(documents: documents)
        #expect(await Self.rows(.personsIndex, documents, source) == ["Stalin, Joseph | Items 1–3"])
        #expect(await Self.rows(.thematicIndex, documents, source) == ["Potsdam", "  Item 2 (_FRUS_, \(volume))"])
    }

    @Test("The Chronology, the Bibliography and Abbreviations & Terms")
    func theOtherBlocks() async throws {
        var source = try Source.shipped()
        let documents: [Ref] = [("frus1981-88v01", "d76"), ("frus1961-63v15", "d245"), ("frus1961-63v15", "d251")]
        source.dates = ["frus1981-88v01/d76": .init(dateISO: "1981-12-23", dateISOMax: nil, precision: .day, certainty: nil)]
        source.pages = ["frus1961-63v15/d245": 642...646]
        source.terms = documents.suffix(2).map {
            .init(volumeId: $0.volumeId, documentId: $0.documentId, ref: "t_GDR", term: "GDR",
                  definition: "German Democratic Republic", parts: .text)
        }
        source.documentNumbering = CollectionDocumentNumbering(documents: documents)
        #expect(await Self.rows(.chronology, documents, source)
                == ["December 23, 1981 | Item 1 (_FRUS_, 1981–1988, vol. I, doc. 76)", "Undated",
                    "  Item 2 (_FRUS_, 1961–1963, vol. XV, doc. 245)", "  Item 3 (_FRUS_, 1961–1963, vol. XV, doc. 251)"])
        // A list of volumes, so the volume's own number stays first.
        #expect(await Self.rows(.bibliography, documents, source)
                == ["_FRUS_, 1961–1963, vol. XV", "  Document 245, pp. 642–646 (Item 2)", "  Document 251 (Item 3)",
                    "_FRUS_, 1981–1988, vol. I", "  Document 76 (Item 1)"])
        #expect(await Self.rows(.abbreviations, documents, source)
                == ["GDR | German Democratic Republic (_FRUS_, 1961–1963, vol. XV) — Items 2, 3"])
        source.documentNumbering = nil
        #expect(await Self.rows(.abbreviations, documents, source)
                == ["GDR | German Democratic Republic (_FRUS_, 1961–1963, vol. XV) — Documents 245, 251"])
    }

    @Test("Documents Cited, Not Included names the collection's documents by its numbers, and what they cite by its citation")
    func documentsCited() async throws {
        var source = try Source.shipped()
        let documents: [Ref] = [("frus1941v02", "d1"), ("frus1941v02", "d486")]
        source.cited = [CitedReference(sourceVolumeId: "frus1941v02", sourceDocumentId: "d486",
                                       targetVolumeId: "frus1941v02", targetDocumentId: "d900")]
        #expect(await Self.rows(.documentsCited, documents, source) == ["frus1941v02/d900.", "  _FRUS_, 1941, vol. II, doc. 486."])
        source.documentNumbering = CollectionDocumentNumbering(documents: documents)
        #expect(await Self.rows(.documentsCited, documents, source)
                == ["frus1941v02/d900.", "  Item 2 (_FRUS_, 1941, vol. II, doc. 486)"])
    }

    @Test("A source that makes no short form names a volume by its id, as every one did")
    func aPlainSource() async {
        var source = Source()
        let documents: [Ref] = [("a", "d1"), ("b", "d2")]
        source.mentions = documents.map { Source.mention("X", $0.volumeId, $0.documentId) }
        #expect(await Self.rows(.personsIndex, documents, source) == ["X | Documents 1 (a); 2 (b)"])
    }
}

// MARK: - CollectionNumberedNoteTests

/// The Note on the Text says which numbers its documents go by (L193; answers 1047 and 1049).
///
/// Version history:
///   1.0 — L193: initial implementation
@Suite("L193: the Note on the Text says which numbers it uses")
struct CollectionNumberedNoteTests {

    typealias Note = CollectionNoteOnTheText

    /// What a Note begins with where it names a document by the contents list's number.
    static let contentsNumbers = "This note numbers the documents as the contents list does, not as their volumes do."
    /// What a numbered collection's Note begins with.
    static let ownNumbers = "This collection numbers its documents in its own order, as _Item 1_, _Item 2_, and so on. "
        + "A number after _Document_ or _doc._ is the document’s number in its volume."

    /// Two documents, the first with a title of the author's.
    static func titled(numbers: Bool = false, labels: String? = nil) -> Note {
        Note(documents: [Note.Document(number: 1, hasTitle: true), Note.Document(number: 2)],
             wording: CollectionWording(json: labels), numbersDocuments: numbers)
    }

    @Test("Without numbers of its own, it says so only where it calls a document by its number")
    func theContentsLists() {
        let named = Self.titled().paragraphs
        #expect(named.first == Self.contentsNumbers)
        #expect(named.last?.hasPrefix("This collection’s author set the title of document 1;") == true, "\(named)")
        let everyOne = Note(documents: [Note.Document(number: 1, hasTitle: true), Note.Document(number: 2, hasTitle: true)])
        #expect(everyOne.paragraphs.count == 1 && !everyOne.paragraphs.contains(Self.contentsNumbers), "no document is named")
        let allHeadnotes = Note(documents: (1...3).map { Note.Document(number: $0, headnote: .person(name: "Jane Doe")) })
        #expect(allHeadnotes.paragraphs == ["Jane Doe wrote the headnotes."], "no document is named")
        #expect(Note(documents: [Note.Document(number: 1)]).paragraphs.isEmpty, "nothing to say is still nothing to say")
        #expect(Note(documents: [Note.Document(number: 1)], quotedPassageCount: 1).paragraphs.count == 1)
    }

    @Test("With them, it begins with them wherever it prints, and names a document by its own")
    func itsOwn() {
        let named = Self.titled(numbers: true).paragraphs
        #expect(named.first == Self.ownNumbers)
        #expect(named.last?.hasPrefix("This collection’s author set the title of Item 1;") == true, "\(named)")
        #expect(!named.contains(Self.contentsNumbers), "one sentence about numbers, not two")
        // A numbered collection's Note always has the numbers to explain, but an empty one's has none.
        #expect(Note(documents: [Note.Document(number: 1)], numbersDocuments: true).paragraphs == [Self.ownNumbers])
        #expect(!Note(documents: [], numbersDocuments: true).hasSomethingToSay)
        let some = Note(documents: (1...7).map { Note.Document(number: $0, bodyDepth: $0 == 5 || $0 == 6 ? .full : .index) },
                        numbersDocuments: true)
        #expect(some.paragraphs.last == "Items 1–4 and 7 are listed by their citations alone.", "\(some.paragraphs)")
    }

    @Test("The collection's own word is in both sentences, and is named among its words once")
    func theWords() {
        let both = Self.titled(numbers: true, labels: #"{"item":"Reading","items":"Readings","headnote":"Abstract"}"#).paragraphs
        #expect(both.first?.contains("as _Reading 1_, _Reading 2_, and so on.") == true, "\(both)")
        #expect(both.contains { $0.contains("set the title of Reading 1;") })
        #expect(both.last == "These labels use the collection author’s own words in place of FRUS Explorer’s defaults: "
                + "_Reading_ for Item and _Abstract_ for Headnote.", "\(both)")
        let severalAlone = Self.titled(numbers: true, labels: #"{"items":"Readings"}"#).paragraphs
        #expect(severalAlone.last?.hasSuffix("default: _Readings_ for Items.") == true, "\(severalAlone)")
        // Off, the two words print nowhere, so the Note doesn't name them.
        #expect(Self.titled(labels: #"{"item":"Reading","items":"Readings"}"#).paragraphs.count == 2)
    }
}

// MARK: - CollectionNumberedResolveTests

/// The numbers through a whole resolve (L193): a document's head and every list that names it give one number, a document
/// entered twice has two, and the numbers are the whole collection's whatever part of it a preview resolves.
///
/// Version history:
///   1.0 — L193: initial implementation
@Suite("L193: one number for a document, at its head and in every list")
@MainActor
struct CollectionNumberedResolveTests {

    typealias Fixtures = CollectionResolutionFixtures

    /// Runs `body` in a fresh temporary directory, removed afterwards.
    private func withDirectory<T>(_ body: @MainActor (URL) async throws -> T) async throws -> T {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSNumberingTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        return try await body(dir)
    }

    /// The fixture's collection with d7 entered again after the excerpt, a Note on the Text, and its documents numbered where
    /// `numbered`.
    static func collection(numbered: Bool) -> CollectionExport {
        var collection = Fixtures.staticCollection()
        collection.entries.append(Fixtures.entry(20, kind: .document, document: "d7"))
        collection.entries.append(Fixtures.entry(21, kind: .generated) {
            $0.generatedBlockType = CollectionGeneratedBlockType.noteOnTheText.rawValue
        })
        collection.numbersDocuments = numbered
        return collection
    }

    /// The blocks among `items`, by type.
    static func blocks(_ items: [CollectionExportItem]) -> [CollectionGeneratedBlockType: CollectionGeneratedBlock] {
        var blocks: [CollectionGeneratedBlockType: CollectionGeneratedBlock] = [:]
        for case .generated(let block) in items { blocks[block.type] = block }
        return blocks
    }

    @Test("d7 is Items 1 and 4, d8 Item 2 and d9 Item 3, at their heads, in the lists, in See also and in the Note")
    func everywhereAlike() async throws {
        try await withDirectory { dir in
            let store = try await FixtureContentStore.make(in: dir)
            let collection = Self.collection(numbered: true)
            let assembly = CollectionContentAssembly(collection: collection, notes: Fixtures.notes, source: store,
                                                     locale: Locale(identifier: "en_US"))
            let items = try await assembly.resolve(entries: Fixtures.entries(of: collection), introduction: nil, purpose: .export)
            let options = CollectionExportOptions(composing: collection)
            let heads = CollectionExportPlan(items: items, options: options).items.compactMap(\.document)
            #expect(items.documents.map(\.documentId) == ["d7", "d8", "d9", "d7"])
            #expect(heads.compactMap(\.numberLine?.text) == ["Item 1", "Item 2", "Item 3", "Item 4"])

            let blocks = Self.blocks(items)
            let quarantine = try #require(blocks[.thematicIndex]).rows.map(\.text)
            #expect(quarantine == ["Quarantine", "Items 1 and 4 (_FRUS_, 1961–1963, vol. XI, doc. 7)",
                                   "Item 3 (_FRUS_, 1961–1963, vol. XI, doc. 9)"])
            let bibliography = try #require(blocks[.bibliography]).rows.map(\.text)
            #expect(bibliography.contains { $0.hasPrefix("Document 7") && $0.hasSuffix(" (Items 1 and 4)") }, "\(bibliography)")
            #expect(blocks[.chronology]?.rows.contains { $0.secondaryText == "Item 2 (_FRUS_, 1961–1963, vol. XI, doc. 8)" } == true)
            #expect(items.documents[0].relatedDocumentCitations == ["Item 2 (_FRUS_, 1961–1963, vol. XI, doc. 8)"])
            let note = try #require(blocks[.noteOnTheText]).rows.map(\.text)
            #expect(note.first == CollectionNumberedNoteTests.ownNumbers)
            #expect(note.contains { $0.contains("set the title of Item 2;") }, "\(note)")
        }
    }

    @Test("Off, the same collection resolves to what it did, but for the Note's sentence about the contents list")
    func off() async throws {
        try await withDirectory { dir in
            let store = try await FixtureContentStore.make(in: dir)
            let collection = Self.collection(numbered: false)
            let assembly = CollectionContentAssembly(collection: collection, notes: Fixtures.notes, source: store,
                                                     locale: Locale(identifier: "en_US"))
            let items = try await assembly.resolve(entries: Fixtures.entries(of: collection), introduction: nil, purpose: .export)
            #expect(!ResolvedItemsDump.text(of: items).contains("Item "))
            #expect(Self.blocks(items)[.noteOnTheText]?.rows.first?.text == CollectionNumberedNoteTests.contentsNumbers)
            #expect(items.documents[0].relatedDocumentCitations == ["_FRUS_, 1961–1963, vol. XI, doc. 8."])
        }
    }

    @Test("A preview of the first document alone numbers its lists over the whole collection")
    func aCappedPreview() async throws {
        try await withDirectory { dir in
            let store = try await FixtureContentStore.make(in: dir)
            let collection = Self.collection(numbered: true)
            let assembly = CollectionContentAssembly(collection: collection, notes: Fixtures.notes, source: store,
                                                     locale: Locale(identifier: "en_US"))
            let entries = Fixtures.entries(of: collection)
            let capped = entries.filter { $0.kind != .document || $0.sortOrder == 1 }
            let items = try await assembly.resolve(entries: capped, introduction: nil, purpose: .preview)
            #expect(items.documents.map(\.documentId) == ["d7"])
            #expect(Self.blocks(items)[.thematicIndex]?.rows.map(\.text).dropFirst()
                    == ["Items 1 and 4 (_FRUS_, 1961–1963, vol. XI, doc. 7)", "Item 3 (_FRUS_, 1961–1963, vol. XI, doc. 9)"])
        }
    }

    @Test("A smart collection numbers what its saved search finds, in the order it prints them")
    func aSmartCollection() async throws {
        try await withDirectory { dir in
            let store = try await FixtureContentStore.make(in: dir)
            var collection = Self.collection(numbered: true)
            collection.savedSearchId = UUID()
            store.smartRefs = ["d9", "d7"].enumerated().map {
                SmartCollectionDocumentRef(documentId: $0.element, volumeId: Fixtures.volume, sortOrder: $0.offset)
            }
            let assembly = CollectionContentAssembly(collection: collection, notes: Fixtures.notes, source: store,
                                                     locale: Locale(identifier: "en_US"))
            let items = try await assembly.resolve(entries: [], introduction: nil, purpose: .export)
            let plan = CollectionExportPlan(items: items, options: CollectionExportOptions(composing: collection))
            #expect(items.documents.map(\.documentId) == ["d9", "d7"])
            #expect(plan.items.compactMap(\.document?.numberLine?.text) == ["Item 1", "Item 2"])
            #expect(Self.blocks(items)[.thematicIndex]?.rows.map(\.text)
                    == ["Quarantine", "Item 1 (_FRUS_, 1961–1963, vol. XI, doc. 9)", "Item 2 (_FRUS_, 1961–1963, vol. XI, doc. 7)"])
        }
    }

    @Test("The setting goes out in the collection's file, only where it's on, and comes back; an older file has none")
    func theCollectionsFile() throws {
        for numbered in [false, true] {
            let collection = CollectionExport(id: UUID(), name: "Course reader", projectIds: [], entries: [],
                                              labelsJSON: numbered ? #"{"item":"Reading"}"# : nil, numbersDocuments: numbered)
            let file = NativeCollectionSerializer.makeFile(from: collection, includeNotes: false) { _ in [] }
            #expect(file.numbersDocuments == (numbered ? true : nil))
            #expect(file.formatVersion == (numbered ? 2 : 1), "an untouched collection stays a version-1 file")
            #expect(file.minimumReaderVersion == (numbered ? 1 : nil), "an older app opens it, and prints no numbers")
            let json = String(decoding: try NativeCollectionSerializer.encode(file), as: UTF8.self)
            #expect(json.contains("numbersDocuments") == numbered)
            let read = NativeCollectionSerializer.importedValues(
                from: try NativeCollectionSerializer.decode(Data(json.utf8))).collection
            #expect(read.numbersDocuments == numbered)
            #expect(CollectionExportOptions(composing: read).numbersDocuments == numbered)
        }
        #expect(!CollectionExportOptions(composing: CollectionExport(id: UUID(), name: "1.1's", projectIds: [], entries: []))
            .numbersDocuments)
    }
}
