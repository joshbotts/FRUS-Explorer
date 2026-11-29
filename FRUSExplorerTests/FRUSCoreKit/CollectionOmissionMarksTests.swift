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

// MARK: - The forms, by the year a volume was published (L70)

/// Which forms of an editors' mark of omission a volume prints, by the year it was published, and what each form reads as
/// a mark (L70; decision 303): the rule `CollectionSelectedPassages.marks(in:forms:)` applies inside each block of a
/// document's flat text.
@Suite("L70: the editors' marks of omission, by form and by year")
struct CollectionOmissionMarkFormTests {

    typealias M = CollectionSelectedPassages.OmissionMarks
    typealias P = CollectionSelectedPassages

    /// A document of `paragraphs`, each a paragraph of its own, with `notes` as its footnotes.
    static func model(_ paragraphs: [[FRUSRenderNode]], notes: [FRUSRenderNode] = []) -> FRUSDocumentRenderModel {
        FRUSDocumentRenderModel(documentId: "d1", bodyNodes: paragraphs.map { .paragraph($0) }, footnotes: notes)
    }

    /// The marks of `forms` in a document of `paragraphs` of plain text, as it prints them.
    static func marks(_ paragraphs: [String], _ forms: M) -> [String] {
        P.marks(in: model(paragraphs.map { [.plainText($0)] }), forms: forms).map(\.text)
    }

    @Test("Before 1925 the rows of asterisks and the brackets; from 1925 to 1991 the ellipsis too; from 1992, the brackets")
    func formsByYear() {
        #expect(M(volumePublishedIn: 1861) == [.asteriskRows, .omissionBrackets])
        #expect(M(volumePublishedIn: 1924) == [.asteriskRows, .omissionBrackets])
        #expect(M(volumePublishedIn: 1925) == [.asteriskRows, .ellipses, .omissionBrackets])
        #expect(M(volumePublishedIn: 1947) == [.asteriskRows, .ellipses, .omissionBrackets])
        #expect(M(volumePublishedIn: 1991) == [.asteriskRows, .ellipses, .omissionBrackets])
        #expect(M(volumePublishedIn: 1992) == .omissionBrackets)
        #expect(M(volumePublishedIn: 2013) == .omissionBrackets)
        // A volume whose year is not known: the one form that is a mark in every year.
        #expect(M(volumePublishedIn: nil) == .omissionBrackets)
    }

    @Test("A row of three or more asterisks, spaced or not, a paragraph of its own or inline")
    func asteriskRows() {
        #expect(Self.marks(["* * * * * * * * *", "Sir: ********", "at home. * * *"], .asteriskRows)
                == ["* * * * * * * * *", "********", "* * *"])
        // Two asterisks, or one after a name, are not a row.
        #expect(Self.marks(["a note** here", "Robert Pastor*"], .asteriskRows).isEmpty)
        // Not read where the volume's year does not print it.
        #expect(Self.marks(["* * *"], .omissionBrackets).isEmpty)
    }

    @Test("An ellipsis: three or four periods or the character in a line, or a row of periods alone; not a blank")
    func ellipses() {
        #expect(Self.marks(["… Simon would be happy", "the end. . . .", "reply . . . before", "as received....",
                            ". . . . . . . . . . . . . ."], .ellipses)
                == ["…", ". . . .", ". . .", "....", ". . . . . . . . . . . . . ."])
        // A run of five or more periods inside a line is a form's blank or a table's leader.
        #expect(Self.marks(["operative on this . . . . . day of", "Total......... $70"], .ellipses).isEmpty)
        // No mark joins one paragraph to the next: a paragraph that ends with a period and one that opens with an
        // ellipsis give the ellipsis alone, where the second paragraph begins.
        let joined = P.marks(in: Self.model([[.plainText("he said.")], [.plainText(". . . the Ambassador")]]),
                             forms: .ellipses)
        #expect(joined.map(\.text) == [". . ."] && joined.first?.range.lowerBound == "he said.".utf16.count,
                "\(joined)")
    }

    @Test("An ellipsis that the next note in its paragraph says is the source's is not a mark")
    func theSourcesEllipsis() {
        let sourceNote = FRUSRenderNode.footnoteBody(id: "d1fn1", type: .footnote, printedNumber: "1", sequentialNumber: 1,
                                                     displayLabel: "1", children: [.plainText("Ellipsis in the source text.")])
        let otherNote = FRUSRenderNode.footnoteBody(id: "d1fn2", type: .footnote, printedNumber: "2", sequentialNumber: 2,
                                                    displayLabel: "2", children: [.plainText("Telegram 237.")])
        let model = Self.model([
            [.plainText("“we shall not … abandon parity.”"),
             .footnoteMarker(id: "d1fn1", type: .footnote, sequentialNumber: 1, displayLabel: "1"), .plainText(" Then")],
            [.plainText("He added … that"), .footnoteMarker(id: "d1fn2", type: .footnote, sequentialNumber: 2,
                                                            displayLabel: "2")],
            [.plainText("And …")],
        ], notes: [sourceNote, otherNote])
        // The first's note says it is the source's; the second's says something else; the third has no note.
        #expect(P.marks(in: model, forms: .ellipses).map(\.range.lowerBound)
                == [("“we shall not … abandon parity.” Then" + "He added ").utf16.count,
                    ("“we shall not … abandon parity.” Then" + "He added … that" + "And ").utf16.count])
    }

    @Test("A bracket that names an omission, in its variants; not a longer remark that names one")
    func brackets() {
        #expect(Self.marks(["first [omission] and", "[apparent omission]", "[Omission in the original]",
                            "[omission in transcript]", "[omission?]"], .omissionBrackets)
                == ["[omission]", "[apparent omission]", "[Omission in the original]", "[omission in transcript]",
                    "[omission?]"])
        #expect(Self.marks(["[The omission concerns the possibility of a third intervention]",
                            "[Here follows text, with the omission of the first paragraph.]",
                            "[Omitted here is discussion of Laos.]"], .omissionBrackets).isEmpty)
    }
}

// MARK: - The cut keeps the editors' marks (L70)

/// The cut of each fixture document to its passages, with its volume's marks (L70; decisions 303 and the row's own):
/// a mark the words left out held stands after the sign on its line, the first of each form; a mark left out alone
/// prints where the volume prints it, with no sign; a mark inside a passage prints once, as the volume prints it; and no
/// highlight falls on a kept mark.
@Suite("L70: the cut keeps the editors' marks of omission")
@MainActor
struct CollectionOmissionMarksCutTests {

    typealias F = OmissionMarkFixtures
    typealias P = CollectionSelectedPassages
    typealias M = CollectionSelectedPassages.OmissionMarks

    /// The cut of `volume`'s document to `passages`, with the marks its year prints, and the cut's flat text.
    func cut(_ volume: String, _ document: String, _ passages: [String], year: Int?, store: FixtureContentStore) throws
        -> (cut: P.Cut, flat: String, model: FRUSDocumentRenderModel) {
        let model = try F.model(volume, document, in: store)
        let cut = P.cut(model, passages: try passages.map { try F.range($0, in: model) },
                        marks: M(volumePublishedIn: year))
        return (cut, buildFlatText(from: cut.model), model)
    }

    /// The cut's flat text where the sign stands for words left out that held `marks`: the sign's paragraph, then the
    /// marks' paragraph under it, which the flat text joins with no separator, as it joins every two paragraphs.
    func sign(_ marks: String...) -> String {
        P.omissionSign + marks.joined(separator: " ")
    }

    @Test("A row of asterisks left out before 1925 stands after the sign, the first row of the words it stands for")
    func asteriskRows() async throws {
        try await withOmissionMarksDirectory { dir in
            let store = try await F.store(in: dir)
            let (_, flat, _) = try cut("frus1861", "d275", [F.law, F.friendship], year: 1861, store: store)
            // Before the first passage the despatch's number and a row; between the two, a paragraph and a row; after the
            // last, a row, a paragraph with a row at its end, the courtesy and the signature, the first row standing for
            // all three.
            #expect(flat.hasSuffix(sign(F.row) + F.law + sign(F.row) + F.friendship + sign(F.row)), "\(flat)")
            #expect(!flat.contains(F.audience) && !flat.contains(F.riksdag) && !flat.contains("No. 76."))
            // Without its year's forms the cut is L46's: the sign alone.
            let model = try F.model("frus1861", "d275", in: store)
            let plain = buildFlatText(from: P.cut(model, passages: [try F.range(F.law, in: model)]).model)
            #expect(!plain.contains("*") && P.count(of: P.omissionSign, in: plain) == 2, "\(plain)")
        }
    }

    @Test("A mark left out with no words prints where the volume prints it, and no sign stands there")
    func theMarkAlone() async throws {
        try await withOmissionMarksDirectory { dir in
            let store = try await F.store(in: dir)
            // Between the third paragraph and the fourth, a row and nothing else.
            let (_, flat, _) = try cut("frus1861", "d275", [F.friendship, F.riksdag], year: 1861, store: store)
            #expect(flat.contains(F.friendship + F.row + F.riksdag), "\(flat)")
            // After the last passage, the inline row at its paragraph's end with the courtesy and the signature.
            #expect(flat.hasSuffix(F.riksdag + sign(F.inlineRow)), "\(flat)")
            // A row of periods alone between two passages of 1947, and a passage that opens with an ellipsis.
            let telegram = try self.cut("frus1932v01", "d335", [F.forDavis, F.simon], year: 1947, store: store)
            #expect(telegram.flat.contains(F.forDavis + F.periodRow + F.simon), "\(telegram.flat)")
            #expect(P.count(of: P.omissionSign, in: telegram.flat) == 1, "a sign stands where only the row is left out")
        }
    }

    @Test("An ellipsis left out of a volume of 1925 to 1991 stands after the sign; the first of each form, in order")
    func ellipsesAndTwoForms() async throws {
        try await withOmissionMarksDirectory { dir in
            let store = try await F.store(in: dir)
            // Between the first passage and the fourth paragraph: a row of periods, an ellipsis, the source's ellipsis and
            // the editors' bracket. The row stands for the two of its form; the bracket follows it.
            let (_, flat, _) = try cut("frus1932v01", "d335", [F.forDavis, F.reply], year: 1947, store: store)
            #expect(flat.contains(F.forDavis + sign(F.periodRow, "[apparent omission]") + F.reply), "\(flat)")
            // A mark inside a passage prints once, as the volume prints it, and the text after the last holds none.
            #expect(P.count(of: "reply . . . before", in: flat) == 1, "the passage's ellipsis does not print once")
            #expect(flat.hasSuffix(F.reply + P.omissionSign), "\(flat)")
            // Two marks of one form: the first.
            let twoRows = try self.cut("frus1932v01", "d335", [F.forDavis, F.parityQuote], year: 1947, store: store)
            #expect(twoRows.flat.contains(F.forDavis + sign(F.periodRow) + F.parityQuote), "\(twoRows.flat)")
        }
    }

    @Test("An ellipsis the volume's note says is the source's is not kept; the bracket beside it is")
    func theSourcesEllipsisIsNotKept() async throws {
        try await withOmissionMarksDirectory { dir in
            let store = try await F.store(in: dir)
            // Left out between the two: the paragraph whose ellipsis its note says is the source's, with the editors'
            // bracket after it.
            let (_, flat, _) = try cut("frus1932v01", "d335", [F.simon, F.reply], year: 1947, store: store)
            #expect(flat.contains(F.simon + sign("[apparent omission]") + F.reply), "\(flat)")
        }
    }

    @Test("After the statute a bracket stands after the sign, and the original's ellipsis does not")
    func afterTheStatute() async throws {
        try await withOmissionMarksDirectory { dir in
            let store = try await F.store(in: dir)
            let (_, flat, _) = try cut("frus1977-80v03", "d14", [F.opened, F.paper], year: 2013, store: store)
            #expect(flat.contains(F.opened + sign(F.bracket) + F.paper), "\(flat)")
            #expect(!flat.contains("…"), "the original's ellipsis is kept")
        }
    }

    @Test("No highlight falls on a kept mark, and every segment prints the volume's words where the cut places them")
    func highlightsMissTheMarks() async throws {
        try await withOmissionMarksDirectory { dir in
            let store = try await F.store(in: dir)
            let (cut, flat, model) = try self.cut("frus1861", "d275", [F.law, F.friendship, F.riksdag], year: 1861,
                                                  store: store)
            let law = try F.range(F.law, in: model), riksdag = try F.range(F.riksdag, in: model)
            // One highlight from the first passage to the last, over what is left out and the row printed in place.
            let placed = cut.highlights([ExportHighlight(startOffset: law.lowerBound, endOffset: riksdag.upperBound,
                                                         color: .yellow)])
            let cutFlat = Array(flat.utf16)
            let words = placed.map { String(decoding: cutFlat[$0.startOffset..<$0.endOffset], as: UTF16.self) }
            #expect(words.allSatisfy { !$0.contains(P.omissionSign) }, "a highlight falls on the sign: \(words)")
            #expect(words == [F.law, F.friendship + F.row + F.riksdag], "\(words)")
            // The kept rows stand outside every segment.
            let documentFlat = Array(buildFlatText(from: model).utf16)
            for segment in cut.segments {
                let source = String(decoding: documentFlat[segment.source], as: UTF16.self)
                let printed = String(decoding: cutFlat[segment.at..<segment.at + segment.source.count], as: UTF16.self)
                #expect(source == printed, "a segment's text moved: “\(source)” prints as “\(printed)”")
            }
            // Before the first passage, between the first and the second, and after the last; none where the row alone is
            // left out, between the second and the third.
            #expect(P.count(of: P.omissionSign, in: flat) == 3 && flat.contains(sign(F.row) + F.law), "\(flat)")
        }
    }
}
