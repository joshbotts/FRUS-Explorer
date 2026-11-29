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

// MARK: - SourceNoteCallFixtures

/// Three documents whose source note the volume calls where the selected passages depth's cut did not keep the call (L74;
/// §5's *Found by L70*), each shaped as its volume prints one, indexed by the kit's pipeline and parsed by its parser:
///
/// - `frus1861` d5, published 1861: the source note *[Extract.]* on a line of its own right after the heading, as the
///   volume's despatches print it (`frus1861` d5 to d8 among 530 documents before 1925);
/// - `frus1945-50Intel` d171, published 1996: the heading, a dateline at the top level, then the source note;
/// - `frus1948v01p2` d2, published 1976: the source note inside an opener that stands before the heading, after the file's
///   name.
///
/// Version history:
///   1.0 — L74: initial implementation, with the gap's suite
enum SourceNoteCallFixtures {

    /// One fixture document: where it is, its XML, the words of its source note, and the paragraph a passage takes.
    struct Document {
        let volume: String
        let id: String
        let xml: String
        let sourceWords: String
        let passage: String
    }

    static let despatch = Document(
        volume: "frus1861", id: "d5",
        xml: """
        <head><hi rend="italic">Mr. <persName type="from">Adams</persName> to Mr. <persName type="to">Seward</persName></hi>.</head>
        <note rend="inline" type="source">[Extract.]</note>
        <opener><seg rendition="#left">No. 12.]</seg>
        <dateline rendition="#right"><hi rend="smallcaps">Legation of the United States</hi>,<lb/><placeName><hi rend="italic">London</hi>,</placeName> <date calendar="gregorian" when="1861-06-14"><hi rend="italic">June</hi> 14, 1861</date>.</dateline></opener>
        <p>Lord John Russell received me this morning, and assured me that no further step would be taken without notice to this legation.</p>
        <p>The Queen’s proclamation of neutrality was read in both houses on Thursday.</p>
        <closer><signed>CHARLES FRANCIS ADAMS.</signed></closer>
        """,
        sourceWords: "[Extract.]",
        passage: "Lord John Russell received me this morning, and assured me that no further step would be taken without "
            + "notice to this legation.")

    static let directive = Document(
        volume: "frus1945-50Intel", id: "d171",
        xml: """
        <head>171. Central Intelligence Group Directive No. 15</head>
        <dateline><placeName>Washington</placeName>, <date calendar="gregorian" when="1946-10-01">October 1, 1946</date>.</dateline>
        <note rend="inline" type="source">[Source: Central Intelligence Agency Historical Files, HS/HC–275. Secret.]</note>
        <p>The Director of Central Intelligence will coordinate the collection of foreign intelligence by the departments.</p>
        <p>This directive will be reviewed at the end of six months.</p>
        """,
        sourceWords: "Central Intelligence Agency Historical Files",
        passage: "The Director of Central Intelligence will coordinate the collection of foreign intelligence by the "
            + "departments.")

    static let memorandum = Document(
        volume: "frus1948v01p2", id: "d2",
        xml: """
        <opener><seg rend="inline">Department of State Atomic Energy Files</seg><note n="2" type="source" xml:id="d2fn2">Lot 57D688, the Department of State consolidated lot file on atomic energy policy, 1944–1962.</note></opener>
        <head><hi rend="italic">Memorandum of Conversation, by Mr. <persName type="from">Edmund A. Gullion</persName>, Special Assistant to the Under Secretary of State</hi> (<persName type="to"><hi rend="italic">Lovett</hi></persName>)</head>
        <opener><seg rendition="#left"><hi rend="smallcaps">top secret</hi></seg><dateline rendition="#right">[<placeName><hi rend="smallcaps">Washington</hi></placeName>,] <date calendar="gregorian" when="1948-01-27">January 27, 1948</date>.</dateline></opener>
        <p>Mr. McCloy reported on a conversation which he had with Professor Bohr on the prospects of the Russians.</p>
        <p>Professor Bohr thought that the Russians would succeed in developing a weapon within a few years.</p>
        """,
        sourceWords: "Lot 57D688",
        passage: "Mr. McCloy reported on a conversation which he had with Professor Bohr on the prospects of the Russians.")

    static let documents = [despatch, directive, memorandum]

    /// Writes each fixture volume, its one document numbered as the corpus numbers it.
    static func writeVolumes(to directory: URL) throws -> [String: URL] {
        var urls: [String: URL] = [:]
        for doc in documents {
            let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>\(doc.volume)</title></titleStmt>
              <publicationStmt><date>1969</date></publicationStmt>
              <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
              <text><body><div type="compilation" xml:id="comp1">
              <div type="document" subtype="historical-document" n="\(doc.id.dropFirst())" xml:id="\(doc.id)">\(doc.xml)</div>
              </div></body></text>
            </TEI>
            """
            let url = directory.appendingPathComponent("\(doc.volume).xml")
            try xml.write(to: url, atomically: true, encoding: .utf8)
            urls[doc.volume] = url
        }
        return urls
    }

    /// The store over the fixture volumes in `directory`, each indexed and its document parsed, with the bundled manifest's
    /// entries for them.
    @MainActor
    static func store(in directory: URL) async throws -> FixtureContentStore {
        let volumesDirectory = directory.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumesDirectory, withIntermediateDirectories: true)
        let urls = try writeVolumes(to: volumesDirectory)
        let (pipeline, _) = try await makeTestPipeline(dir: directory, volumesDir: volumesDirectory)
        for doc in documents { try await pipeline.indexVolume(doc.volume) }
        let ids = Set(documents.map(\.volume))
        let store = FixtureContentStore(manifestEntries: try testManifestEntries().filter { ids.contains($0.volumeId) },
                                        indexingPipeline: pipeline)
        for doc in documents {
            store.asts["\(doc.volume)/\(doc.id)"] = try await FRUSDocumentParser().parseDocument(
                documentId: doc.id, volumeURL: try #require(urls[doc.volume]))
        }
        return store
    }

    /// The web page a collection of `doc` alone exports to at `depth`, its footnotes on and its *Source note* as given,
    /// with the document's paragraph as its one highlight.
    @MainActor
    static func page(_ doc: Document, depth: CollectionBodyDepth, sourceNote: Bool, store: FixtureContentStore)
        async throws -> String {
        let ast = try #require(store.asts["\(doc.volume)/\(doc.id)"])
        var converter = ASTToRenderNodeConverter(volumeId: doc.volume)
        let model = converter.convert(ast)
        store.highlightRecords = [try OmissionMarkFixtures.highlight(doc.passage, in: model, volume: doc.volume)]
        var collection = OmissionMarkFixtures.collection(doc.volume, doc.id)
        collection.defaultBodyDepth = depth.rawValue
        collection.includeFootnotes = true
        collection.includeSourceNote = sourceNote
        return try await SelectedPassagesFixtures.page(collection, store: store)
    }
}

// MARK: - L74's gap, shown first (decision 183)

/// What the selected passages depth (L46) prints of a document's source note where the volume calls it after the heading,
/// or inside an opener, shown before the row was built: **written against the code before L74**, committed alone, and run
/// then, so each test failed at what the row builds.
///
/// The cut keeps the calls that stand before the heading and print no text, and those inside the head
/// (`CollectionSelectedPassages.cut(_:passages:marks:)`, `leadingNodes(before:in:)`), so a source note called anywhere
/// else at the head's level is called by nothing the cut prints, and its note is not among the cut's. At Full depth the same
/// document prints it, among the footnotes or as the *Source:* line by the design's §3.5. The owner's answer (L74): it
/// prints at this depth as it does at Full.
@Suite("L74's gap: a source note called after the heading, at the selected passages depth, before L74")
@MainActor
struct CollectionSourceNoteCallGapTests {

    typealias F = SourceNoteCallFixtures

    /// How many times `words` print in `page`'s body, its tags taken out.
    func count(_ words: String, in page: String) -> Int {
        OmissionMarkFixtures.printedWords(page).components(separatedBy: words).count - 1
    }

    /// Checks that `doc`'s source note prints as often at the selected passages depth as at Full, with *Source note* off
    /// and on.
    func printsAsAtFull(_ doc: SourceNoteCallFixtures.Document) async throws {
        try await withOmissionMarksDirectory { dir in
            let store = try await F.store(in: dir)
            for sourceNote in [false, true] {
                let full = try await F.page(doc, depth: .full, sourceNote: sourceNote, store: store)
                let passages = try await F.page(doc, depth: .selectedPassages, sourceNote: sourceNote, store: store)
                let atFull = count(doc.sourceWords, in: full), atPassages = count(doc.sourceWords, in: passages)
                #expect(atFull > 0, "\(doc.volume) \(doc.id) prints no source note at Full (Source note \(sourceNote))")
                #expect(atPassages == atFull,
                        "\(doc.volume) \(doc.id), Source note \(sourceNote): the source note prints \(atPassages) times at Selected passages, \(atFull) at Full")
                #expect(OmissionMarkFixtures.printedWords(passages).contains(doc.passage), "the passage does not print")
            }
        }
    }

    @Test("A source note on a line after the heading, before 1925, prints at Selected passages as at Full")
    func rightAfterTheHeading() async throws { try await printsAsAtFull(F.despatch) }

    @Test("A source note after the heading and a dateline, from 1992, prints at Selected passages as at Full")
    func afterTheDateline() async throws { try await printsAsAtFull(F.directive) }

    @Test("A source note inside an opener before the heading prints at Selected passages as at Full")
    func insideAnOpener() async throws { try await printsAsAtFull(F.memorandum) }
}

// MARK: - The cut keeps the source note's call (L74)

/// The cut of each fixture document to one passage (L74): the call to its source note prints with the head, once, where
/// the volume has it beside the heading, so the cut's notes hold the source note and the plan prints it as at Full depth
/// (the design's §3.5), with *Source note* off and on. A source note inside the text stays with its text.
@Suite("L74: the cut keeps a source note's call beside the head")
@MainActor
struct CollectionSourceNoteCallCutTests {

    typealias F = SourceNoteCallFixtures
    typealias P = CollectionSelectedPassages

    /// `doc`'s render model and its cut to its passage.
    func cut(_ doc: F.Document, store: FixtureContentStore) throws -> (model: FRUSDocumentRenderModel, cut: P.Cut) {
        let ast = try #require(store.asts["\(doc.volume)/\(doc.id)"])
        var converter = ASTToRenderNodeConverter(volumeId: doc.volume)
        let model = converter.convert(ast)
        return (model, P.cut(model, passages: [try OmissionMarkFixtures.range(doc.passage, in: model)]))
    }

    /// The DOM keys of the calls to a source note among `nodes`, at any depth, in order.
    func sourceCalls(in nodes: [FRUSRenderNode]) -> [String] {
        var keys: [String] = []
        func walk(_ node: FRUSRenderNode) {
            if case .footnoteMarker(let id, .source, let seq, _) = node {
                keys.append(FRUSRenderNode.footnoteDOMKey(id: id, sequentialNumber: seq))
            }
            switch node {
            case .heading(let c), .dateline(let c), .letterOpener(let c), .letterCloser(let c), .paragraph(let c),
                 .italicText(let c), .editorialNoteBlock(let c), .unknown(_, let c), .attachmentBlock(_, let c):
                c.forEach(walk)
            default:
                break
            }
        }
        nodes.forEach(walk)
        return keys
    }

    @Test("Each shape's cut calls its source note once, and its notes hold it")
    func theCallPrintsOnce() async throws {
        try await withOmissionMarksDirectory { dir in
            let store = try await F.store(in: dir)
            for doc in F.documents {
                let (model, cut) = try cut(doc, store: store)
                #expect(!model.sourceNoteKeys.isEmpty, "\(doc.id): the fixture has no source note")
                #expect(cut.model.sourceNoteKeys == model.sourceNoteKeys, "\(doc.id): the cut's notes lack the source note")
                #expect(sourceCalls(in: cut.model.bodyNodes) == Array(model.sourceNoteKeys),
                        "\(doc.id): the cut calls the source note \(sourceCalls(in: cut.model.bodyNodes).count) times")
            }
        }
    }

    @Test("The plan prints the source note at Selected passages as at Full, Source note off and on (§3.5)")
    func thePlanPrintsAsAtFull() async throws {
        try await withOmissionMarksDirectory { dir in
            let store = try await F.store(in: dir)
            for doc in F.documents {
                let (model, cut) = try cut(doc, store: store)
                for sourceLine in [false, true] {
                    let full = CollectionDocumentPlan.footnotePrinting(model: model, includeFootnotes: true,
                                                                       sourceLinePrints: sourceLine)
                    let passages = CollectionDocumentPlan.footnotePrinting(model: cut.model, includeFootnotes: true,
                                                                           sourceLinePrints: sourceLine)
                    #expect(passages.sourceLinePrints == full.sourceLinePrints, "\(doc.id), Source note \(sourceLine)")
                    // Among the notes the cut keeps, the same source notes print as at Full.
                    let printedAtFull = model.sourceNoteKeys.filter { full.footnotes.prints($0) }
                    let printedInCut = cut.model.sourceNoteKeys.filter { passages.footnotes.prints($0) }
                    #expect(printedInCut == printedAtFull, "\(doc.id), Source note \(sourceLine)")
                }
            }
        }
    }

    @Test("The head keeps its order: a call after the heading prints after it, one before it before it")
    func theHeadsOrder() async throws {
        try await withOmissionMarksDirectory { dir in
            let store = try await F.store(in: dir)
            for doc in F.documents {
                let (_, cut) = try cut(doc, store: store)
                let nodes = cut.model.bodyNodes
                let headingIndex = try #require(nodes.firstIndex { if case .heading = $0 { return true }; return false })
                let callIndex = try #require(nodes.firstIndex {
                    if case .footnoteMarker(_, .source, _, _) = $0 { return true }; return false
                }, "\(doc.id): the call is not at the cut's top level")
                if doc.id == "d2" {
                    #expect(callIndex < headingIndex, "the opener's call before the heading prints after it")
                } else {
                    #expect(callIndex == headingIndex + 1, "\(doc.id): the call does not follow the heading")
                }
                // The dateline follows the heading, as L46 prints it.
                let datelineIndex = try #require(nodes.firstIndex { if case .dateline = $0 { return true }; return false })
                #expect(headingIndex < datelineIndex, "\(doc.id): the dateline prints before the heading")
            }
        }
    }

    @Test("A document with no heading prints its source note's call first, as it would before a heading")
    func noHeading() {
        // The source note, an undated dateline, then the text, as `frus1946v04` d93 prints them (6 documents of 1925 to
        // 1991 have no heading).
        let call = FRUSRenderNode.footnoteMarker(id: "d93fn1", type: .source, sequentialNumber: 1, displayLabel: nil)
        let model = FRUSDocumentRenderModel(documentId: "d93", bodyNodes: [
            call, .dateline([.plainText("undated")]),
            .paragraph([.plainText("The passage the reader chose.")]),
            .paragraph([.plainText("A paragraph left out.")]),
        ], footnotes: [
            .footnoteBody(id: "d93fn1", type: .source, printedNumber: nil, sequentialNumber: 1, displayLabel: nil,
                          children: [.plainText("C.P.(Gen)Doc. 1.B.13.")]),
        ])
        let flat = buildFlatText(from: model)
        let start = (flat as NSString).range(of: "The passage the reader chose.")
        let cut = P.cut(model, passages: [start.location..<start.location + start.length])
        #expect(cut.model.sourceNoteKeys == model.sourceNoteKeys, "\(cut.model.sourceNoteKeys)")
        #expect(sourceCalls(in: cut.model.bodyNodes).count == 1)
    }

    @Test("A source note inside text left out, an attachment's, stays with its text")
    func aSourceNoteInsideTheText() {
        // The document's own source note after the heading, and an attachment's own after the attachment's heading.
        let own = FRUSRenderNode.footnoteMarker(id: "d9fn1", type: .source, sequentialNumber: 1, displayLabel: nil)
        let inAttachment = FRUSRenderNode.footnoteMarker(id: "d9fn2", type: .source, sequentialNumber: 2, displayLabel: nil)
        let notes: [FRUSRenderNode] = [
            .footnoteBody(id: "d9fn1", type: .source, printedNumber: nil, sequentialNumber: 1, displayLabel: nil,
                          children: [.plainText("The document's own source.")]),
            .footnoteBody(id: "d9fn2", type: .source, printedNumber: nil, sequentialNumber: 2, displayLabel: nil,
                          children: [.plainText("The attachment's own source.")]),
        ]
        let model = FRUSDocumentRenderModel(documentId: "d9", bodyNodes: [
            .heading([.plainText("The Ambassador to the Secretary of State")]), own,
            .paragraph([.plainText("The passage the reader chose.")]),
            .attachmentBlock(n: "1", children: [.attachmentHeading([.plainText("Enclosure")]), inAttachment,
                                                .paragraph([.plainText("The enclosure, left out.")])]),
        ], footnotes: notes)
        let flat = buildFlatText(from: model)
        let start = (flat as NSString).range(of: "The passage the reader chose.")
        let cut = P.cut(model, passages: [start.location..<start.location + start.length])
        #expect(cut.model.sourceNoteKeys == [FRUSRenderNode.footnoteDOMKey(id: "d9fn1", sequentialNumber: 1)],
                "\(cut.model.sourceNoteKeys)")
    }
}

// MARK: - The cut's ranges reach past a part's ends (L74)

/// The count after L74 (its record) trapped on a document of `frus1865p4` that ends in a row of asterisks: a passage of
/// its last words began inside the row, so the stretch before it ended inside the mark, and `subtracting(_:from:)` built
/// the part after the mark's range with its lower bound past its upper one. The same happened to a passage begun inside the
/// heading, which meets the head's range. Each now prints, and each part is clamped to the range it is taken from.
@Suite("L74: a passage begun inside the heading or a mark does not trap the cut")
struct CollectionCutBoundsTests {

    typealias P = CollectionSelectedPassages

    @Test("A range taken that reaches past either end of a part leaves what is left of the part")
    func subtractingClamps() {
        #expect(P.subtracting([5..<15], from: 10..<20) == [15..<20])
        #expect(P.subtracting([15..<25], from: 10..<20) == [10..<15])
        #expect(P.subtracting([5..<25], from: 10..<20) == [])
        #expect(P.subtracting([12..<14], from: 10..<20) == [10..<12, 14..<20])
        #expect(P.subtracting([0..<5, 25..<30], from: 10..<20) == [10..<20])
    }

    /// A model of a heading and `paragraphs`.
    static func model(_ paragraphs: [String]) -> FRUSDocumentRenderModel {
        FRUSDocumentRenderModel(documentId: "d1", bodyNodes: [.heading([.plainText("Mr. Bigelow to Mr. Seward.")])]
                                    + paragraphs.map { .paragraph([.plainText($0)]) }, footnotes: [])
    }

    @Test("A passage begun inside the heading prints the heading once and the passage's text after it")
    func passageBegunInTheHeading() {
        let model = Self.model(["The Emperor received me at Saint Cloud on Thursday.", "A paragraph left out."])
        let end = ("Mr. Bigelow to Mr. Seward." + "The Emperor received me at Saint Cloud on Thursday.").utf16.count
        let cut = P.cut(model, passages: [4..<end])
        let flat = buildFlatText(from: cut.model)
        #expect(flat.hasPrefix("Mr. Bigelow to Mr. Seward.The Emperor received me"), "\(flat)")
        #expect(flat.components(separatedBy: "Mr. Bigelow").count == 2, "the heading prints twice: \(flat)")
    }

    @Test("A passage that ends or begins inside a row of asterisks leaves the rest of the row out with it")
    func passageInsideAMark() {
        let row = "* * * * * * * * *"
        let model = Self.model(["The Senate adjourned without a vote.", row])
        let count = buildFlatText(from: model).utf16.count
        // The document's last twelve units, inside the row, as the count's passage took them.
        let tail = P.cut(model, passages: [count - 12..<count], marks: [.asteriskRows])
        #expect(buildFlatText(from: tail.model).hasSuffix(String(row.suffix(12))), "\(buildFlatText(from: tail.model))")
        // A passage that ends inside the row.
        let start = "Mr. Bigelow to Mr. Seward.".utf16.count
        let head = P.cut(model, passages: [start..<count - 12], marks: [.asteriskRows])
        #expect(buildFlatText(from: head.model).contains("The Senate adjourned without a vote."))
    }
}
