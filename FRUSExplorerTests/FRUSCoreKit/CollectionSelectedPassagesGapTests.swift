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

// MARK: - SelectedPassagesFixtures

/// A telegram shaped as document 475 of `frus1946v06` prints, trimmed (L46): the source note on a line above the
/// heading (the form before 1955), an opener with the classification marking beside the dateline, four paragraphs,
/// a footnote called in the first and another in the third; and a short second document. The volume is indexed by
/// the kit's pipeline and parsed by its parser, so every offset a test uses is the flat text's own.
///
/// Version history:
///   1.0 — L46: initial implementation, with the gap's suite
enum SelectedPassagesFixtures {

    static let volume = "frus1946v06"

    /// The first passage: the rest of the first paragraph after its footnote call.
    static let firstPassage = "involves questions so intricate that I cannot compress answers into a single brief message."
    /// The second passage: the third paragraph whole, with the call to note 45 inside it.
    static let secondPassage = "Part 2: Background of this outlook. At bottom of the Kremlin’s neurotic view of world affairs is "
        + "the traditional and instinctive Russian sense of insecurity."
    /// The second paragraph's words, which no passage holds.
    static let leftOutParagraph = "Part 1: Basic features of the post-war Soviet outlook, as put forward by the official propaganda machine."
    /// The fourth paragraph's words, which no passage holds.
    static let lastParagraph = "Part 3: Its projection in practical policy on the official level."
    /// The first paragraph's opening, before the first passage.
    static let openingWords = "511. Answer to Dept’s 284, Feb 3"
    /// A passage a reader highlighted in an earlier version of the text, which a correction removed.
    static let removedWords = "the words of an earlier version of this telegram that a correction removed from the volume"

    static let documents: [(id: String, xml: String)] = [
        ("d475", """
        <note rend="inline" type="source">861.00/2–2246: Telegram</note>
        <head><hi rend="italic">The Chargé in the Soviet Union</hi> (Kennan) <hi rend="italic">to the Secretary of State</hi></head>
        <opener><seg rendition="#left"><hi rend="smallcaps">secret</hi></seg>
        <dateline rendition="#right"><placeName>Moscow</placeName>, <date calendar="gregorian" when="1946-02-22T21:00:00+03:00">February 22, 1946—9 p.m.</date><lb/>[Received February 22—3:52 p.m.]</dateline></opener>
        <p>\(openingWords)<note n="44" xml:id="d475fn44">Not printed; the Department asked for an interpretive analysis.</note> \(firstPassage)</p>
        <p>\(leftOutParagraph)</p>
        <p>Part 2: Background of this outlook.<note n="45" xml:id="d475fn45">See Foreign Relations, 1943, vol. iii, p. 531.</note> At bottom of the Kremlin’s neurotic view of world affairs is the traditional and instinctive Russian sense of insecurity.</p>
        <p>\(lastParagraph)</p>
        """),
        ("d476", """
        <note rend="inline" type="source">800.00B International Red Day/2–2546: Telegram</note>
        <head><hi rend="italic">The Chargé in the Soviet Union</hi> (Kennan) <hi rend="italic">to the Secretary of State</hi></head>
        <opener><dateline rendition="#right"><placeName>Moscow</placeName>, <date calendar="gregorian" when="1946-02-25">February 25, 1946</date>.</dateline></opener>
        <p>The Soviet press today reports the observance of International Red Army Day in some detail.</p>
        """),
    ]

    /// Writes the fixture volume, each document numbered as the corpus numbers it.
    static func writeVolume(to directory: URL) throws -> URL {
        let blocks = documents.map { doc in
            "<div type=\"document\" subtype=\"historical-document\" n=\"\(doc.id.dropFirst())\" xml:id=\"\(doc.id)\">\(doc.xml)</div>"
        }.joined(separator: "\n")
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>\(volume)</title></titleStmt>
          <publicationStmt><date>1969</date></publicationStmt>
          <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
          <text><body><div type="compilation" xml:id="comp1">
          \(blocks)
          </div></body></text>
        </TEI>
        """
        let url = directory.appendingPathComponent("\(volume).xml")
        try xml.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    /// The store over the fixture volume in `directory`, its volume indexed and both documents parsed, with no record.
    @MainActor
    static func store(in directory: URL) async throws -> FixtureContentStore {
        let volumes = directory.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        let volumeURL = try writeVolume(to: volumes)
        let (pipeline, _) = try await makeTestPipeline(dir: directory, volumesDir: volumes)
        try await pipeline.indexVolume(volume)
        let manifest = try testManifestEntries().filter { $0.volumeId == volume }
        let store = FixtureContentStore(manifestEntries: manifest, indexingPipeline: pipeline)
        for doc in documents {
            store.asts["\(volume)/\(doc.id)"] = try await FRUSDocumentParser().parseDocument(documentId: doc.id,
                                                                                          volumeURL: volumeURL)
        }
        return store
    }

    /// A document's render model, converted from the store's parse as the assembly converts it.
    @MainActor
    static func model(_ documentId: String, in store: FixtureContentStore) throws -> FRUSDocumentRenderModel {
        let ast = try #require(store.asts["\(volume)/\(documentId)"])
        var converter = ASTToRenderNodeConverter(volumeId: volume)
        return converter.convert(ast)
    }

    /// A highlight over `words` in `model`'s flat text, as the reader stores one: its UTF-16 offsets, its words and
    /// the document's rendering version, or `version` for one made against another.
    static func highlight(_ words: String, in model: FRUSDocumentRenderModel, id: UUID = UUID(), color: String = "yellow",
                          shift: Int = 0, version: String? = nil, storedWords: String? = nil) throws
        -> DocumentHighlightExport {
        let flat = buildFlatText(from: model)
        let range = try #require(flat.range(of: words), "“\(words)” is not in the flat text")
        let start = NSRange(range, in: flat).location + shift
        return DocumentHighlightExport(
            id: id, volumeId: volume, documentId: model.documentId, startOffset: start,
            endOffset: start + words.utf16.count, colorTag: color, selectedText: storedWords ?? words,
            renderingVersion: version ?? ASTToRenderNodeConverter.renderingVersion(for: model))
    }

    /// A collection's entry for `document`, or for an apparatus block.
    static func entry(_ sortOrder: Int, document: String = "", kind: CollectionEntryKind = .document,
                      configure: (inout CollectionEntryExport) -> Void = { _ in }) -> CollectionEntryExport {
        var entry = CollectionEntryExport(
            id: UUID(), documentId: document, volumeId: document.isEmpty ? "" : volume, sortOrder: sortOrder,
            selectedNoteIds: [], kind: kind.rawValue, level: 1, text: nil, selectedHighlightIds: [])
        configure(&entry)
        return entry
    }

    /// A collection at `depth` holding `entries`, its footnotes and source notes on.
    static func collection(depth: String, applyHighlights: Bool = false, _ entries: [CollectionEntryExport])
        -> CollectionExport {
        CollectionExport(
            id: UUID(), name: "The Long Telegram", projectIds: [], entries: entries,
            defaultBodyDepth: depth, footnoteStyle: "all", tocStyle: "citation",
            applyHighlights: applyHighlights, includeNotes: true, includeWordCloud: false,
            defaultIncludeHeadnote: false, summaryPromptId: nil)
    }

    /// The web page `collection` exports to, resolved through `store`.
    @MainActor
    static func page(_ collection: CollectionExport, store: FixtureContentStore) async throws -> String {
        let assembly = CollectionContentAssembly(collection: collection, notes: [], source: store,
                                                 locale: Locale(identifier: "en_US"))
        let items = try await assembly.resolve(
            entries: collection.entries.map { CollectionContentAssembly.Entry($0, proseParagraphs: nil) },
            introduction: nil, purpose: .export)
        return CollectionItemHTMLRenderer(options: CollectionExportOptions(composing: collection))
            .pageHTML(metadata: CollectionExportMetadata(name: collection.name, note: nil), items: items)
    }

    /// The words of the Note on the Text `collection` resolves to through `store`, or `nil` where it has none.
    @MainActor
    static func noteOnTheText(_ collection: CollectionExport, store: FixtureContentStore) async throws -> String? {
        let assembly = CollectionContentAssembly(collection: collection, notes: [], source: store,
                                                 locale: Locale(identifier: "en_US"))
        let items = try await assembly.resolve(
            entries: collection.entries.map { CollectionContentAssembly.Entry($0, proseParagraphs: nil) },
            introduction: nil, purpose: .export)
        for item in items {
            if case .generated(let block) = item, block.type == .noteOnTheText {
                return block.rows.map(\.text).joined(separator: "\n")
            }
        }
        return nil
    }

    /// How many times `needle` occurs in `haystack`.
    static func count(_ needle: String, in haystack: String) -> Int {
        haystack.components(separatedBy: needle).count - 1
    }
}

/// Runs `body` in a fresh temporary directory, removed afterwards, on the main actor, where the store is.
@MainActor
func withSelectedPassagesDirectory<T>(_ body: @MainActor (URL) async throws -> T) async throws -> T {
    let dir = FileManager.default.temporaryDirectory
        .appendingPathComponent("FRUSSelectedPassages-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: dir) }
    return try await body(dir)
}

// MARK: - L46's gap, shown first (decision 183)

/// What 1.0 (1861) prints for a collection at the fourth text depth, the passages its author highlighted (L46; the
/// Collections design's §8.1, candidate 1), shown before the row was built: **written against the code before L46**,
/// committed alone, and run then, so each test failed at what the row builds.
///
/// A depth is a stored string, and 1.0 reads one it does not know as the full text (`CollectionBodyDepth.resolve`), so a
/// collection set to `selectedPassages` printed every word of every document, the sign for an omission nowhere, every
/// footnote, and a document with no highlight whole; a passage carried by a collection file was dropped on import; and
/// the Note on the Text said nothing of any of it. The owner's answers (Wave 6 prep, 2026-11-27, its §2) are what each
/// test expects: the sign *Left out of this collection.* (1), the dateline always (2), a document with no passage its
/// heading only, and said (3), a stale highlight where its words are found and otherwise said (4), the notes the
/// passages call (7), and an imported passage kept on its entry until the recipient chooses (8).
@Suite("L46's gap: the selected passages a collection prints, before L46")
@MainActor
struct CollectionSelectedPassagesGapTests {

    typealias F = SelectedPassagesFixtures

    @Test("A document at the passages depth prints its heading, its dateline and its passages, with the sign between")
    func passagesPrintWithTheSign() async throws {
        try await withSelectedPassagesDirectory { dir in
            let store = try await F.store(in: dir)
            let model = try F.model("d475", in: store)
            store.highlightRecords = [try F.highlight(F.firstPassage, in: model),
                                      try F.highlight(F.secondPassage, in: model, color: "blue")]
            let page = try await F.page(F.collection(depth: "selectedPassages", [F.entry(0, document: "d475")]),
                                        store: store)
            #expect(page.contains("The Chargé in the Soviet Union"), "the volume's heading does not print")
            #expect(page.contains("February 22, 1946—9 p.m."), "the dateline does not print (decision 2)")
            #expect(page.contains(F.firstPassage) && page.contains("Russian sense of insecurity."),
                    "a passage does not print")
            #expect(!page.contains("Basic features of the post-war Soviet outlook"),
                    "the paragraph between the two passages prints")
            #expect(!page.contains("Its projection in practical policy"), "the paragraph after the last passage prints")
            #expect(!page.contains("511. Answer to Dept"), "the words before the first passage print")
            // Before the first passage, between the two and after the last (decision 1).
            #expect(F.count("Left out of this collection.", in: page) == 3,
                    "the sign prints \(F.count("Left out of this collection.", in: page)) times")
        }
    }

    @Test("Its footnotes are the ones its passages call (decision 7)")
    func footnotesThePassagesCall() async throws {
        try await withSelectedPassagesDirectory { dir in
            let store = try await F.store(in: dir)
            let model = try F.model("d475", in: store)
            store.highlightRecords = [try F.highlight(F.firstPassage, in: model),
                                      try F.highlight(F.secondPassage, in: model)]
            let page = try await F.page(F.collection(depth: "selectedPassages", [F.entry(0, document: "d475")]),
                                        store: store)
            #expect(page.contains("See Foreign Relations, 1943"), "the note the second passage calls does not print")
            #expect(!page.contains("interpretive analysis"), "note 44, called before the first passage, prints")
        }
    }

    @Test("A document with no passage prints its heading only (decision 3)")
    func noPassageHeadingOnly() async throws {
        try await withSelectedPassagesDirectory { dir in
            let store = try await F.store(in: dir)
            let model = try F.model("d475", in: store)
            store.highlightRecords = [try F.highlight(F.firstPassage, in: model)]
            let page = try await F.page(F.collection(depth: "selectedPassages", [F.entry(0, document: "d475"),
                                                                                F.entry(1, document: "d476")]),
                                        store: store)
            #expect(!page.contains("International Red Army Day"), "d476, with no highlight, prints its text")
            #expect(page.contains("Document 476"), "d476's citation does not print")
        }
    }

    @Test("A collection file's passages print for a recipient who has no highlight of them (decision 8)")
    func importedPassagesPrint() async throws {
        try await withSelectedPassagesDirectory { dir in
            let store = try await F.store(in: dir)
            let model = try F.model("d475", in: store)
            let sent = try F.highlight(F.firstPassage, in: model)
            let json = """
            {"format":"fruscollection","formatVersion":2,"minimumReaderVersion":1,"name":"From a colleague",
             "composition":{"defaultBodyDepth":"selectedPassages","footnoteStyle":"all","tocStyle":"citation",
                            "applyHighlights":false,"includeNotes":true,"includeWordCloud":false},
             "entries":[{"kind":"document","volumeId":"\(F.volume)","documentId":"d475",
                         "passages":[{"text":"\(F.firstPassage)","start":\(sent.startOffset),"end":\(sent.endOffset),
                                      "renderingVersion":"\(sent.renderingVersion)","colorTag":"yellow"}]}]}
            """
            let file = try NativeCollectionSerializer.decode(Data(json.utf8))
            let imported = NativeCollectionSerializer.importedValues(from: file)
            let page = try await F.page(imported.collection, store: store)
            #expect(page.contains(F.firstPassage), "the file's passage does not print")
            #expect(!page.contains("Basic features of the post-war Soviet outlook"), "the recipient's export prints the text")
            #expect(page.contains("Left out of this collection."), "the sign does not print")
        }
    }

    @Test("The Note on the Text names the documents in selected passages, the one with none, and a passage left out")
    func noteOnTheTextSaysSo() async throws {
        try await withSelectedPassagesDirectory { dir in
            let store = try await F.store(in: dir)
            let model = try F.model("d475", in: store)
            store.highlightRecords = [
                try F.highlight(F.firstPassage, in: model),
                // Made against an earlier text, at the last paragraph's place, with words this text no longer holds.
                try F.highlight(F.lastParagraph, in: model, version: "0123456789abcdef", storedWords: F.removedWords),
            ]
            let note = try await F.noteOnTheText(
                F.collection(depth: "selectedPassages", [
                    F.entry(0, document: "d475"), F.entry(1, document: "d476"),
                    F.entry(2, kind: .generated) { $0.generatedBlockType = CollectionGeneratedBlockType.noteOnTheText.rawValue },
                ]), store: store)
            let words = try #require(note, "the Note on the Text has nothing to say")
            #expect(words.contains("selected passages"), "the Note does not name the documents given in passages: \(words)")
            #expect(words.contains("Document 2"), "the Note does not name the document with no passage: \(words)")
            #expect(words.contains("not found"), "the Note does not say a passage is left out: \(words)")
        }
    }
}
