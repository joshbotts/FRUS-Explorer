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

// MARK: - Selected passages in the app (L46)

/// The app's half of the selected passages depth (L46): the PDF, which the app draws; the export sheet's sentence; the
/// collection file written from the store and imported into it; and what the editor's row says.
@Suite("L46: selected passages in the app")
@MainActor
struct CollectionSelectedPassagesAppTests {

    typealias F = SelectedPassagesFixtures
    typealias P = CollectionSelectedPassages

    @Test("The PDF prints the heading, the dateline, the passages and the sign, and not the text left out")
    func pdf() async throws {
        try await withSelectedPassagesDirectory { dir in
            let store = try await F.store(in: dir)
            let model = try F.model("d475", in: store)
            store.highlightRecords = [try F.highlight(F.firstPassage, in: model),
                                      try F.highlight(F.secondPassage, in: model)]
            let collection = F.collection(depth: "selectedPassages", [F.entry(0, document: "d475")])
            let items = try await CollectionContentAssembly(collection: collection, notes: [], source: store,
                                                            locale: Locale(identifier: "en_US"))
                .resolve(entries: collection.entries.map { CollectionContentAssembly.Entry($0, proseParagraphs: nil) },
                         introduction: nil, purpose: .export)
            let url = try await PDFCollectionExporter().export(
                metadata: CollectionExportMetadata(name: collection.name, note: nil), items: items,
                options: CollectionExportOptions(composing: collection))
            defer { try? FileManager.default.removeItem(at: url) }
            let text = try #require(PDFDocument(url: url)?.string)
                .components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }.joined(separator: " ")
            #expect(text.contains("February 22, 1946—9 p.m."), "the dateline does not print")
            #expect(text.contains("involves questions so intricate"), "the first passage does not print")
            #expect(text.contains("Russian sense of insecurity."), "the second passage does not print")
            #expect(!text.contains("Basic features of the post-war Soviet outlook"), "the PDF prints the text left out")
            #expect(P.count(of: "Left out of this collection.", in: text) == 3, "the sign: \(text)")
        }
    }

    @Test("The export sheet counts the documents in selected passages, and one with none among the citations")
    func sheetSentence() {
        func document(_ id: String, _ depth: CollectionBodyDepth, offered: Int = 1) -> CollectionExportDocument {
            CollectionExportDocument(
                documentId: id, volumeId: F.volume, sortOrder: 0, bodyDepth: depth, title: "", bodyText: "",
                passages: depth == .selectedPassages
                    ? P.Resolution(origin: .allHighlights, offered: offered, printed: offered, notFound: 0, placed: true)
                    : nil)
        }
        let mixed = CollectionExportTally(documents: [document("d1", .selectedPassages),
                                                      document("d2", .selectedPassages, offered: 0),
                                                      document("d3", .full)],
                                          options: CollectionExportOptions())
        #expect(mixed.inPassages == 1 && mixed.asCitations == 1 && mixed.inFull == 1)
        let sentence = CollectionExportSentence.text(for: mixed, format: .pdf, drawsWordCloud: false)
        #expect(sentence == "3 documents: 1 in full, 1 in selected passages, and 1 as a citation.", "\(sentence)")
        let all = CollectionExportTally(documents: [document("d1", .selectedPassages), document("d2", .selectedPassages)],
                                        options: CollectionExportOptions())
        #expect(CollectionExportSentence.text(for: all, format: .pdf, drawsWordCloud: false)
                    .hasPrefix("Passages chosen from each of 2 documents"))
    }

    @Test("A collection file carries the chosen highlights as passages, and an import keeps them on the entry")
    func collectionFile() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let collection = Collection(name: "Kennan")
        collection.defaultBodyDepth = CollectionBodyDepth.selectedPassages.rawValue
        context.insert(collection)
        let entry = CollectionEntry(collectionId: collection.id, documentId: "d475", volumeId: F.volume, sortOrder: 0)
        entry.collection = collection
        context.insert(entry)
        let chosen = DocumentHighlight(volumeId: F.volume, documentId: "d475", startOffset: 200, endOffset: 290,
                                       colorTag: "green", selectedText: F.firstPassage,
                                       renderingVersion: "0123456789abcdef")
        let other = DocumentHighlight(volumeId: F.volume, documentId: "d475", startOffset: 10, endOffset: 20,
                                      selectedText: "not chosen", renderingVersion: "0123456789abcdef")
        context.insert(chosen)
        context.insert(other)
        entry.selectedHighlightIds = [chosen.id]
        try context.save()

        let file = NativeCollectionSerializer.makeFile(from: collection, includeNotes: false, resolveNoteTexts: { _ in [] })
        let passages = try #require(file.entries.first?.passages)
        #expect(passages == [P.Passage(text: F.firstPassage, start: 200, end: 290, renderingVersion: "0123456789abcdef",
                                       colorTag: "green")])

        // The recipient's store: the passages kept on the entry, which a 1.0 device carries and never prints.
        let recipient = ModelContext(try ModelContainer.makeTestContainer())
        let imported = NativeCollectionSerializer.apply(
            try NativeCollectionSerializer.decode(try NativeCollectionSerializer.encode(file)), into: recipient)
        try recipient.save()
        let importedEntry = try #require(imported.documentEntries?.first)
        #expect(P.importedPassages(inEntryText: importedEntry.text) == passages)
        #expect(P.depth(of: importedEntry) == .selectedPassages)
        #expect(P.offered(by: importedEntry, in: recipient).origin == .collectionFile)
        // And Duplicate keeps them, as it keeps every stored field.
        let copy = imported.duplicate(in: recipient)
        #expect(P.importedPassages(inEntryText: copy.documentEntries?.first?.text) == passages)
    }

    @Test("The row's chip and its sentence say what the document prints (answers 3 and 4)")
    func chipWords() {
        func r(_ offered: Int, _ printed: Int, placed: Bool = true) -> P.Resolution {
            P.Resolution(origin: .allHighlights, offered: offered, printed: printed, notFound: placed ? offered - printed : 0,
                         placed: placed)
        }
        #expect(P.chipText(r(0, 0)) == "No passages")
        #expect(P.chipText(r(2, 0)) == "No passage found")
        #expect(P.chipText(r(3, 2)) == "1 passage left out")
        #expect(P.chipText(r(4, 1)) == "3 passages left out")
        #expect(P.chipText(r(1, 1)) == "1 passage")
        #expect(P.chipText(r(2, 2, placed: false)) == "2 passages")
        #expect(P.chipText(nil) == nil)
        #expect(P.sentence(r(0, 0)) == "No passage of this document is chosen, so it prints its heading only.")
        #expect(P.sentence(r(3, 2)) == "1 passage is left out: its words are not found in the document’s text as it now reads.")
    }

    @Test("A document follows its section's depth and the collection's, as the export's cascade does")
    func depthFollows() throws {
        let context = ModelContext(try ModelContainer.makeTestContainer())
        let collection = Collection(name: "Depths")
        context.insert(collection)
        func add(_ order: Int, kind: CollectionEntryKind, depth: String? = nil) -> CollectionEntry {
            let entry = CollectionEntry(collectionId: collection.id, documentId: kind == .document ? "d\(order)" : "",
                                        volumeId: kind == .document ? F.volume : "", sortOrder: order)
            entry.entryKind = kind
            entry.bodyDepthOverride = depth
            entry.collection = collection
            context.insert(entry)
            return entry
        }
        let first = add(0, kind: .document)
        _ = add(1, kind: .heading, depth: CollectionBodyDepth.selectedPassages.rawValue)
        let inSection = add(2, kind: .document)
        let own = add(3, kind: .document, depth: CollectionBodyDepth.index.rawValue)
        try context.save()
        #expect(P.depth(of: first) == .full)
        #expect(P.depth(of: inSection) == .selectedPassages)
        #expect(P.depth(of: own) == .index)
        collection.defaultBodyDepth = CollectionBodyDepth.selectedPassages.rawValue
        #expect(P.depth(of: first) == .selectedPassages)
    }
}
