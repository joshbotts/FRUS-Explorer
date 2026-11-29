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

// MARK: - OmissionMarkFixtures

/// Three documents, each shaped as its volume prints one and each holding the editors' mark of omission of its era (L70;
/// the plan of record's decision 303), indexed by the kit's pipeline and parsed by its parser, so every offset a test
/// uses is the flat text's own. The volumes are the bundled manifest's, so a document's year is its volume's
/// `publicationDate`, as the assembly reads it.
///
/// - `frus1861` d275, published 1861: a despatch shaped as d275 prints, an extract whose cuts are rows of asterisks, each
///   a centred paragraph of its own, with one more inline at a sentence's end (the asterisk rows' record,
///   `Editors-Annotations-Followups-2026-11-08.md`, Lane 0b).
/// - `frus1932v01` d335, published 1947: a telegram shaped as d335 prints, an extract whose cut of a paragraph or more is
///   a row of periods across the page and whose cut inside one is an ellipsis; one ellipsis more is the source's, as its
///   footnote says; and the editors' *[apparent omission]* (Lane 1's remark on a gap in the original as received).
/// - `frus1977-80v03` d14, published 2013: a memorandum of conversation with the editors' *[omission in the original]*
///   and an ellipsis, which a volume of its year says is the original's (*All ellipses are in the original documents.*).
///
/// Version history:
///   1.0 — L70: initial implementation, with the gap's suite
enum OmissionMarkFixtures {

    // MARK: frus1861 d275

    /// The row of asterisks the despatch prints as a paragraph of its own, as `frus1861` d275 prints its two.
    static let row = "* * * * * * * * *"
    /// The first paragraph, d275's own.
    static let law = "The Swedish law is very strict against the violation of the rights of neutrals, and I am assured "
        + "that there is no apprehension that any of the ports of this kingdom or of Norway will be prostituted to the "
        + "wicked purpose of fitting out privateers."
    /// The second paragraph, before the first row.
    static let audience = "The King received me at the palace on Monday, and spoke at some length of the troubles at home."
    /// The third paragraph, after the first row.
    static let friendship = "His Majesty desires that the friendly relations of the two countries may continue unbroken."
    /// The fourth paragraph, after the second row, with an inline row at its end.
    static let riksdag = "The Riksdag rose on Saturday without voting the new duties."
    /// The inline row at the fourth paragraph's end.
    static let inlineRow = "* * *"
    /// The closing courtesy.
    static let courtesy = "I have the honor to be, with much respect, your obedient servant,"

    // MARK: frus1932v01 d335

    /// The row of periods spread across the page, the cut of a paragraph or more (the volumes' own words, as
    /// `frus1955-57v16` prints them: "ellipses of seven periods spread across the page identify excisions of an entire
    /// paragraph or more"), as `frus1932v01` d335 prints it.
    static let periodRow = ". . . . . . . . . . . . . ."
    /// The first paragraph.
    static let forDavis = "260. For Norman Davis. MacDonald has asked me to say that the Prime Minister will see you on Tuesday."
    /// The second, which opens with the editors' ellipsis, after the row.
    static let simon = "… Simon would be very happy for a discussion of those naval matters referred to in paragraph 2 of your "
        + "237, September 9, 6 p.m."
    /// The third, whose ellipsis is the source's, as its note says, and which holds the editors' *[apparent omission]*.
    static let parityQuote = "He read me the Prime Minister’s words: “we shall not … abandon the principle of parity.”"
    /// The rest of the third paragraph, after the note's call.
    static let parityRest = " The Cabinet [apparent omission] will meet on Monday."
    /// The fourth, with an ellipsis inside it.
    static let reply = "The Foreign Office expects the Japanese reply . . . before the end of the month."
    /// The fifth.
    static let text = "Davis may care to see the text before he leaves."

    // MARK: frus1977-80v03 d14

    /// The memorandum's first paragraph.
    static let opened = "The President opened by saying that the summit must show the allies working together."
    /// The second, with the original's ellipsis and the editors' bracket.
    static let germans = "Blumenthal said the Germans would not move … unless the Japanese moved first [omission in the "
        + "original] and that the British would follow."
    /// The editors' bracket in the second paragraph.
    static let bracket = "[omission in the original]"
    /// The third.
    static let paper = "The President asked for a paper on the options by Friday."

    /// The fixture's volumes, each with its one document.
    static let volumes: [(volume: String, document: String, xml: String)] = [
        ("frus1861", "d275", """
        <head><hi rend="italic">Mr. <persName type="from">Angel</persName> to Mr. <persName type="to">Seward</persName></hi>.</head>
        <note rend="inline" type="source">[Extract.]</note>
        <opener><seg rendition="#left">No. 76.]</seg>
        <dateline rendition="#right"><hi rend="smallcaps">Legation of the United States</hi>,<lb/><placeName><hi rend="italic">Stockholm</hi>,</placeName> <date calendar="gregorian" when="1861-05-22"><hi rend="italic">May</hi> 22, 1861</date>.</dateline></opener>
        <p rend="center">\(row)</p>
        <p>\(law)</p>
        <p>\(audience)</p>
        <p rend="center">\(row)</p>
        <p>\(friendship)</p>
        <p rend="center">\(row)</p>
        <p>\(riksdag) \(inlineRow)</p>
        <p>\(courtesy)</p>
        <closer><signed>B. F. ANGEL.</signed></closer>
        """),
        ("frus1932v01", "d335", """
        <note rend="inline" type="source">550.S1/172: Telegram</note>
        <head><hi rend="italic">The Ambassador in Great Britain (<persName type="from">Mellon</persName>) to the <gloss type="to">Secretary of State</gloss></hi></head>
        <opener><dateline rendition="#right"><placeName><hi rend="smallcaps">London</hi></placeName>, <date calendar="gregorian" when="1932-09-10T14:00:00+01:00">September 10, 1932—2 p.m.</date><lb/>[Received September 10—12:35 p.m.]</dateline></opener>
        <p>\(forDavis)</p>
        <p rend="center">\(periodRow)</p>
        <p>\(simon)</p>
        <p>\(parityQuote)<note n="10" xml:id="d335fn10">Ellipsis in the source text.</note>\(parityRest)</p>
        <p>\(reply)</p>
        <p>\(text)</p>
        <closer><signed><hi rend="smallcaps">Mellon</hi></signed></closer>
        """),
        ("frus1977-80v03", "d14", """
        <head>Memorandum of Conversation</head>
        <opener><dateline><placeName>Washington</placeName>, <date calendar="gregorian" when="1977-03-14T15:05:00-05:00">March 14, 1977, 3:05–4:10 p.m.</date></dateline></opener>
        <p>\(opened)</p>
        <p>\(germans)</p>
        <p>\(paper)</p>
        """),
    ]

    /// Writes each fixture volume, its document numbered as the corpus numbers it.
    static func writeVolumes(to directory: URL) throws -> [String: URL] {
        var urls: [String: URL] = [:]
        for (volume, document, body) in volumes {
            let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>\(volume)</title></titleStmt>
              <publicationStmt><date>1969</date></publicationStmt>
              <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
              <text><body><div type="compilation" xml:id="comp1">
              <div type="document" subtype="historical-document" n="\(document.dropFirst())" xml:id="\(document)">\(body)</div>
              </div></body></text>
            </TEI>
            """
            let url = directory.appendingPathComponent("\(volume).xml")
            try xml.write(to: url, atomically: true, encoding: .utf8)
            urls[volume] = url
        }
        return urls
    }

    /// The store over the fixture volumes in `directory`, each indexed and its document parsed, with no record. Each
    /// volume's manifest entry is the bundled one, so the assembly reads its `publicationDate`.
    @MainActor
    static func store(in directory: URL) async throws -> FixtureContentStore {
        let volumesDirectory = directory.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumesDirectory, withIntermediateDirectories: true)
        let urls = try writeVolumes(to: volumesDirectory)
        let (pipeline, _) = try await makeTestPipeline(dir: directory, volumesDir: volumesDirectory)
        for (volume, _, _) in volumes { try await pipeline.indexVolume(volume) }
        let ids = Set(volumes.map(\.volume))
        let manifest = try testManifestEntries().filter { ids.contains($0.volumeId) }
        let store = FixtureContentStore(manifestEntries: manifest, indexingPipeline: pipeline)
        for (volume, document, _) in volumes {
            let url = try #require(urls[volume])
            store.asts["\(volume)/\(document)"] = try await FRUSDocumentParser().parseDocument(documentId: document,
                                                                                            volumeURL: url)
        }
        return store
    }

    /// A document's render model, converted from the store's parse as the assembly converts it.
    @MainActor
    static func model(_ volume: String, _ document: String, in store: FixtureContentStore) throws -> FRUSDocumentRenderModel {
        let ast = try #require(store.asts["\(volume)/\(document)"])
        var converter = ASTToRenderNodeConverter(volumeId: volume)
        return converter.convert(ast)
    }

    /// The range of `words` in `model`'s flat text, in UTF-16 code units.
    static func range(_ words: String, in model: FRUSDocumentRenderModel) throws -> Range<Int> {
        let flat = buildFlatText(from: model)
        let found = try #require(flat.range(of: words), "“\(words)” is not in the flat text")
        let location = NSRange(found, in: flat).location
        return location..<location + words.utf16.count
    }

    /// A highlight over `words` in `model`'s flat text, as the reader stores one.
    static func highlight(_ words: String, in model: FRUSDocumentRenderModel, volume: String) throws
        -> DocumentHighlightExport {
        let range = try Self.range(words, in: model)
        return DocumentHighlightExport(
            id: UUID(), volumeId: volume, documentId: model.documentId, startOffset: range.lowerBound,
            endOffset: range.upperBound, colorTag: "yellow", selectedText: words,
            renderingVersion: ASTToRenderNodeConverter.renderingVersion(for: model))
    }

    /// A collection in selected passages holding the one document of `volume`, its footnotes and source notes on.
    static func collection(_ volume: String, _ document: String) -> CollectionExport {
        let entry = CollectionEntryExport(
            id: UUID(), documentId: document, volumeId: volume, sortOrder: 0, selectedNoteIds: [],
            kind: CollectionEntryKind.document.rawValue, level: 1, text: nil, selectedHighlightIds: [])
        return CollectionExport(
            id: UUID(), name: "Abridged", projectIds: [], entries: [entry],
            defaultBodyDepth: CollectionBodyDepth.selectedPassages.rawValue, footnoteStyle: "all", tocStyle: "citation",
            applyHighlights: false, includeNotes: true, includeWordCloud: false, defaultIncludeHeadnote: false,
            summaryPromptId: nil)
    }

    /// The web page a collection of `volume`'s document exports to, with `passages` as its highlights.
    @MainActor
    static func page(_ volume: String, _ document: String, passages: [String], store: FixtureContentStore) async throws
        -> String {
        let model = try Self.model(volume, document, in: store)
        store.highlightRecords = try passages.map { try Self.highlight($0, in: model, volume: volume) }
        return try await SelectedPassagesFixtures.page(collection(volume, document), store: store)
    }

    /// The words a web page prints in its body, its tags taken out and its white space read as one space.
    static func printedWords(_ page: String) -> String {
        let body = page.range(of: "<body").map { String(page[$0.lowerBound...]) } ?? page
        return body.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
    }
}

/// Runs `body` in a fresh temporary directory, removed afterwards, on the main actor, where the store is.
@MainActor
func withOmissionMarksDirectory<T>(_ body: @MainActor (URL) async throws -> T) async throws -> T {
    let dir = FileManager.default.temporaryDirectory
        .appendingPathComponent("FRUSOmissionMarks-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: dir) }
    return try await body(dir)
}

// MARK: - L70's gap, shown first (decision 183)

/// What 1.1's selected passages depth (L46) prints where the text it leaves out held an editors' mark of omission, shown
/// before the row was built: **written against the code before L70**, committed alone, and run then, so each test failed
/// at what the row builds.
///
/// The cut prints *Left out of this collection.* wherever text that is not white space is left out
/// (`CollectionSelectedPassages.cut(_:passages:)`), and the mark goes with the text, so one sign stands for two cuts, the
/// collection's and the editors', and a reader of the abridged document cannot see that the editors cut there too. Where
/// the text left out is the mark alone, the sign says the collection left out text it did not. The owner's rule (decision
/// 303): where the text left out held an editors' mark of omission, the cut keeps the mark beside the sign.
@Suite("L70's gap: the editors' marks of omission in text a collection leaves out, before L70")
@MainActor
struct CollectionOmissionMarksGapTests {

    typealias F = OmissionMarkFixtures
    static let sign = "Left out of this collection."

    @Test("A row of asterisks in text left out of a volume before 1925 prints beside the sign")
    func asteriskRowBesideTheSign() async throws {
        try await withOmissionMarksDirectory { dir in
            let store = try await F.store(in: dir)
            let page = try await F.page("frus1861", "d275", passages: [F.law, F.friendship], store: store)
            let words = F.printedWords(page)
            #expect(words.contains(F.law) && words.contains(F.friendship), "a passage does not print: \(words)")
            #expect(!words.contains(F.audience), "the paragraph left out prints")
            // The second paragraph and the row after it are left out between the two passages: the row stands beside
            // the sign there, as the volume prints it.
            #expect(words.contains(Self.sign + " " + F.row + " " + F.friendship),
                    "the row left out between the passages is not beside the sign: \(words)")
        }
    }

    @Test("An ellipsis in text left out of a volume of 1925 to 1991 prints beside the sign")
    func ellipsisBesideTheSign() async throws {
        try await withOmissionMarksDirectory { dir in
            let store = try await F.store(in: dir)
            let page = try await F.page("frus1932v01", "d335", passages: [F.forDavis, F.reply], store: store)
            let words = F.printedWords(page)
            #expect(!words.contains("Simon would be very happy"), "the paragraph left out prints")
            // The row of periods, the editors' cut of a paragraph or more, is the first mark left out between the two.
            #expect(words.contains(F.forDavis + " " + Self.sign + " " + F.periodRow),
                    "the row of periods left out between the passages is not beside the sign: \(words)")
        }
    }

    @Test("A bracketed omission in text left out prints beside the sign, after the statute too")
    func bracketBesideTheSign() async throws {
        try await withOmissionMarksDirectory { dir in
            let store = try await F.store(in: dir)
            let page = try await F.page("frus1977-80v03", "d14", passages: [F.opened, F.paper], store: store)
            let words = F.printedWords(page)
            #expect(!words.contains("Blumenthal"), "the paragraph left out prints")
            #expect(words.contains(F.opened + " " + Self.sign + " " + F.bracket + " " + F.paper),
                    "the bracket left out between the passages is not beside the sign: \(words)")
        }
    }

    @Test("Where the text left out is the mark alone, it prints where the volume prints it, and no sign stands there")
    func theMarkAlone() async throws {
        try await withOmissionMarksDirectory { dir in
            let store = try await F.store(in: dir)
            // Between the third paragraph and the fourth the volume prints a row and nothing else.
            let page = try await F.page("frus1861", "d275", passages: [F.friendship, F.riksdag], store: store)
            let words = F.printedWords(page)
            #expect(words.contains(F.friendship + " " + F.row + " " + F.riksdag),
                    "the row between the two passages does not print between them, alone: \(words)")
        }
    }
}
