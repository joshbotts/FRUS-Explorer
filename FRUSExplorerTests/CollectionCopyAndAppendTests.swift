// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData
import SwiftUI
import Testing
@testable import FRUSExplorer

// MARK: - CollectionImportHeadnoteDraftTests (#1999)

/// A `.fruscollection` file names a headnote by its draft's id, and an import opened on its author's
/// own account used to point its entry at the original's draft: editing the copy's headnote deleted the
/// original's, and deleting the copy took them all (#1999). Seen in 1.0 (1861) before the fix, in the Mac
/// check copy at `1.0-release` on 2026-11-27: after the imported copy's headnote was edited, the original's
/// read *No headnote yet*, and its entry still named a draft the store no longer held. The import now gives
/// each such entry a draft of its own, as Duplicate does; a document's own summary stays shared, and an id
/// this account does not hold is kept as the file wrote it.
///
/// **Since L58 the file carries a headnote as its text** (decision 166) and no longer names its draft, so a file the
/// app writes now makes its own draft from the text on every import. A file 1.0 wrote still names a draft by its id,
/// and the import still copies it where it resolves: the id path is tested on such a file (`asOneZeroWrote`).
///
/// Version history:
///   1.0 — L29 (#1999, the import's half): initial implementation
///   1.1 — L58: the file carries the headnote as its text; the id path is held on a file as 1.0 wrote it
@Suite("A collection file opened on its author's account makes its own headnote drafts (#1999)", .serialized)
@MainActor
struct CollectionImportHeadnoteDraftTests {

    static let volume = "frus1961-63v01"

    /// A saved collection of one document whose headnote is the reader's own draft, as Edit saves one.
    static func authorsCollection(in context: ModelContext, headnote: GeneratedSummary)
        throws -> (Collection, CollectionEntry) {
        let collection = Collection(name: "L29 Original")
        context.insert(collection)
        let entry = CollectionEntry(collectionId: collection.id, documentId: "d1", volumeId: volume, sortOrder: 0)
        entry.collection = collection
        entry.includeHeadnote = true
        context.insert(entry)
        context.insert(headnote)
        entry.headnoteSummaryId = headnote.id
        try context.save()
        return (collection, entry)
    }

    /// `collection` written to a shared file and opened again through the import every path calls: the file this
    /// build writes, or, with `asOneZeroWrote`, the file 1.0 wrote, which names each headnote by its summary's id and
    /// carries none of its text (`NativeCollectionFormat.swift` before L58).
    static func reimported(_ collection: Collection, in context: ModelContext,
                           asOneZeroWrote: Bool = false) throws -> Collection {
        var file = NativeCollectionSerializer.makeFile(from: collection, includeNotes: false) { _ in [] }
        if asOneZeroWrote {
            let entries = (collection.documentEntries ?? []).sorted { $0.sortOrder < $1.sortOrder }
            for index in file.entries.indices where index < entries.count {
                file.entries[index].headnote = nil
                file.entries[index].headnoteSummaryId = entries[index].headnoteSummaryId
            }
        }
        let decoded = try NativeCollectionSerializer.decode(try NativeCollectionSerializer.encode(file))
        let copy = NativeCollectionSerializer.apply(decoded, into: context)
        try context.save()
        return copy
    }

    static func summary(_ id: UUID, in context: ModelContext) throws -> GeneratedSummary? {
        try context.fetch(FetchDescriptor<GeneratedSummary>(predicate: #Predicate { $0.id == id })).first
    }

    @Test("An imported entry whose headnote names a draft on this account gets a draft of its own",
          arguments: [false, true])
    func importCopiesTheDraft(asOneZeroWrote: Bool) throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let draft = GeneratedSummary(documentId: "d1", volumeId: Self.volume, promptId: UUID(),
                                     responseText: "ORIGINAL headnote written by the author.",
                                     authorship: .userWritten, isHeadnoteDraft: true)
        let (original, entry) = try Self.authorsCollection(in: context, headnote: draft)

        // This build's file carries the text, and 1.0's the id: either way the copy's draft is its own.
        let copy = try Self.reimported(original, in: context, asOneZeroWrote: asOneZeroWrote)
        let copied = try #require(copy.documentEntries?.first)
        let copiedId = try #require(copied.headnoteSummaryId, "the import dropped the headnote")
        #expect(copiedId != draft.id, "the imported entry names the original's draft, which its edits delete")
        let copiedDraft = try #require(try Self.summary(copiedId, in: context))
        #expect(copiedDraft.isHeadnoteDraft && copiedDraft.authorship == .userWritten)
        #expect(copiedDraft.responseText == "ORIGINAL headnote written by the author.")
        #expect(copiedDraft.documentId == "d1" && copiedDraft.volumeId == Self.volume)

        // What the copy's Edit does to its own draft, and what deleting the copy does: neither reaches the
        // original's headnote.
        GeneratedSummary.deleteHeadnoteDraft(for: copied, in: context)
        copy.deleteWithChildren(in: context)
        try context.save()
        #expect(try Self.summary(draft.id, in: context)?.responseText == "ORIGINAL headnote written by the author.",
                "the original's headnote went with the copy's")
        #expect(entry.headnoteSummaryId == draft.id)
        withExtendedLifetime(container) {}
    }

    @Test("In a file 1.0 wrote, a headnote that names the document's own summary stays shared, and an id this account lacks stays as written")
    func importKeepsSummariesAndUnknownIds() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        // A document summary belongs to the document, not to the entry: Duplicate shares it too.
        let documentSummary = GeneratedSummary(documentId: "d1", volumeId: Self.volume, promptId: UUID(),
                                               responseText: "A summary of the document.")
        let (original, _) = try Self.authorsCollection(in: context, headnote: documentSummary)
        let copy = try Self.reimported(original, in: context, asOneZeroWrote: true)
        #expect(copy.documentEntries?.first?.headnoteSummaryId == documentSummary.id)

        // A colleague's file names a draft of theirs, which this store lacks: kept, so the resolver falls back
        // as before, and nothing is made.
        let elsewhere = UUID()
        original.documentEntries?.first?.headnoteSummaryId = elsewhere
        try context.save()
        let before = try context.fetchCount(FetchDescriptor<GeneratedSummary>())
        let colleagues = try Self.reimported(original, in: context, asOneZeroWrote: true)
        #expect(colleagues.documentEntries?.first?.headnoteSummaryId == elsewhere)
        #expect(try context.fetchCount(FetchDescriptor<GeneratedSummary>()) == before)

        // The file this build writes carries the headnote the document prints as its text, the document's own
        // summary here, and the import makes a draft of its own from it (L58; decision 166).
        let current = try Self.reimported(original, in: context)
        let currentId = try #require(current.documentEntries?.first?.headnoteSummaryId)
        #expect(currentId != documentSummary.id && currentId != elsewhere)
        let made = try #require(try Self.summary(currentId, in: context))
        #expect(made.isHeadnoteDraft && made.responseText == "A summary of the document." && made.authorship == .aiGenerated)
        #expect(made.writerName == nil, "Apple Intelligence's headnote names no person")
        withExtendedLifetime(container) {}
    }

    /// L58 (decisions 166, 193 and 194): a headnote travels as its text with its writer's name, Off as Off, and every
    /// import makes a draft of its own, so a recipient's export names the sender, and two imports of one file share
    /// nothing with each other or with the original.
    @Test("A file carries a headnote as its text and its writer, Off as Off; each import makes its own draft")
    func headnoteTravelsAsItsText() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let draft = GeneratedSummary(documentId: "d1", volumeId: Self.volume,
                                     promptId: GeneratedSummaryExport.headnoteDraftPromptId,
                                     responseText: "Jane's headnote.", authorship: .aiEdited,
                                     isHeadnoteDraft: true, writerName: "Jane Doe")
        let (original, _) = try Self.authorsCollection(in: context, headnote: draft)
        original.defaultIncludeHeadnote = true
        original.authorLine = "Jane Doe"
        // A second document switched Off, with a draft of its own that must not travel (decision 193).
        let off = CollectionEntry(collectionId: original.id, documentId: "d2", volumeId: Self.volume, sortOrder: 1)
        off.collection = original
        off.includeHeadnote = false
        context.insert(off)
        let abandoned = GeneratedSummary(documentId: "d2", volumeId: Self.volume,
                                         promptId: GeneratedSummaryExport.headnoteDraftPromptId,
                                         responseText: "An abandoned draft.", authorship: .userWritten,
                                         isHeadnoteDraft: true)
        context.insert(abandoned)
        off.headnoteSummaryId = abandoned.id
        try context.save()

        let file = NativeCollectionSerializer.makeFile(from: original, includeNotes: false) { _ in [] }
        #expect(file.entries[0].headnote == FRUSCollectionFile.Headnote(text: "Jane's headnote.", format: "general",
                                                                        authorship: "aiEdited", writerName: "Jane Doe"))
        #expect(file.entries[1].includeHeadnote == false && file.entries[1].headnote == nil)
        let json = String(decoding: try NativeCollectionSerializer.encode(file), as: UTF8.self)
        #expect(!json.contains("An abandoned draft.") && !json.contains(draft.id.uuidString))

        let first = try Self.reimported(original, in: context)
        let second = try Self.reimported(original, in: context)
        let firstEntries = (first.documentEntries ?? []).sorted { $0.sortOrder < $1.sortOrder }
        let secondEntries = (second.documentEntries ?? []).sorted { $0.sortOrder < $1.sortOrder }
        let firstId = try #require(firstEntries.first?.headnoteSummaryId)
        let secondId = try #require(secondEntries.first?.headnoteSummaryId)
        #expect(Set([firstId, secondId, draft.id]).count == 3, "each import's draft is its own")
        let made = try #require(try Self.summary(firstId, in: context))
        #expect(made.responseText == "Jane's headnote." && made.authorship == .aiEdited && made.isHeadnoteDraft)
        #expect(made.writerName == "Jane Doe", "the sender's name stays on the sender's headnote")
        #expect(firstEntries.last?.includeHeadnote == false, "Off arrives Off (J6)")
        #expect(firstEntries.last?.headnoteSummaryId == nil)

        // The recipient renames the copy's author line: the sender's headnote keeps the sender's name.
        first.authorLine = "The Recipient"
        #expect(CollectionHeadnoteWriter(authorship: made.authorship ?? .aiGenerated, storedName: made.writerName,
                                         authorLine: first.authorLine) == .personFromDraft(name: "Jane Doe"))
        withExtendedLifetime(container) {}
    }
}

// MARK: - CollectionDuplicateSettingsTests (#1996)

/// Duplicate copied a collection's settings by name, and left out *Stamp active project* and *Append the
/// query log* (#1996). The test compares the two collections as the research data export records them,
/// every stored field, so a setting added later and left out of Duplicate fails here once the export
/// carries it. (The walk over the schema itself is L43's, with what a snapshot must not copy.)
///
/// Version history:
///   1.0 — L29 (#1996): initial implementation
@Suite("Duplicate copies every setting of a collection (#1996)", .serialized)
@MainActor
struct CollectionDuplicateSettingsTests {

    /// A collection with every setting away from its default, and one entry of each kind.
    static func everySetting(in context: ModelContext) -> Collection {
        let collection = Collection(name: "Everything", note: "A note.", projectIds: [UUID()])
        collection.subtitle = "A reader"
        collection.authorLine = "A. Researcher"
        collection.introductionText = "An introduction."
        collection.introductionRichText = Data("{\\rtf1 An introduction.}".utf8)
        collection.includeColophon = true
        collection.includeProjectProvenance = true
        collection.includeMethodAppendix = true
        collection.savedSearchId = UUID()
        collection.defaultBodyDepth = "index"
        collection.effectiveIncludeFootnotes = false
        collection.effectiveIncludeSourceNote = true
        collection.tocStyle = "headerAndDateline"
        collection.applyHighlights = true
        collection.includeNotes = false
        collection.includeWordCloud = true
        collection.defaultIncludeHeadnote = true
        collection.summaryPromptId = UUID()
        // L43: the collection's own facts.
        collection.citationStyle = CitationStyle.turabian.rawValue
        collection.opening = CollectionDocumentPlan.Opening.volumeHeading.rawValue
        collection.labelsJSON = #"{"contents":"Documents","marginalia":"A later build's"}"#
        collection.defaultIncludeRelatedDocuments = true
        // L48: the page's two choices the collection keeps.
        collection.documentBreak = CollectionDocumentBreak.runOn.rawValue
        collection.pageNumbersInWord = true
        // L193: whether it numbers its documents.
        collection.numbersDocuments = true
        context.insert(collection)
        let kinds: [CollectionEntryKind] = [.heading, .document, .prose, .excerpt, .generated]
        for (index, kind) in kinds.enumerated() {
            let entry = CollectionEntry(collectionId: collection.id, documentId: kind == .document ? "d1" : "",
                                        volumeId: kind == .document ? "frus1961-63v01" : "", sortOrder: index,
                                        researchNoteId: UUID(), selectedNoteIds: [UUID()])
            entry.entryKind = kind
            entry.collection = collection
            entry.text = "Text \(index)"
            entry.level = 2
            entry.titleOverride = "Title \(index)"
            entry.bodyDepthOverride = "summaryOnly"
            entry.applyHighlightsOverride = true
            entry.includeNotesOverride = false
            entry.includeSourceNoteOverride = true
            entry.includeFootnotesOverride = false
            entry.summaryPromptIdOverride = UUID()
            entry.selectedHighlightIds = [UUID()]
            entry.includeRelatedDocuments = true
            entry.includeHeadnote = true
            entry.headnoteSummaryId = UUID()
            entry.excerptStart = 3
            entry.excerptEnd = 9
            entry.excerptRenderingVersion = "v1"
            entry.excerptColorTag = "green"
            entry.generatedBlockType = kind == .generated ? CollectionGeneratedBlockType.chronology.rawValue : nil
            // L43: an entry's own facts.
            entry.dateLine = "Moscow, 22 February 1946"
            entry.headnoteDefault = false
            context.insert(entry)
        }
        return collection
    }

    /// The collection's values with what a copy makes new left out: its id, its name, its dates.
    static func settings(of collection: Collection) -> CollectionExport {
        var value = CollectionExport(collection, entries: [])
        value.id = UUID(uuidString: "00000000-0000-0000-0000-000000000000")!
        value.name = ""
        value.createdAt = nil
        value.lastModified = nil
        return value
    }

    /// An entry's values with what a copy makes new left out: its id, its collection's id, its dates.
    static func values(of entry: CollectionEntry) -> CollectionEntryExport {
        var value = CollectionEntryExport(entry)
        value.id = UUID(uuidString: "00000000-0000-0000-0000-000000000000")!
        value.createdAt = nil
        value.lastModified = nil
        return value
    }

    @Test("A duplicate of a collection with every setting changed equals it but for its id, name and dates")
    func duplicateCopiesEverySetting() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let source = Self.everySetting(in: context)
        try context.save()
        let copy = source.duplicate(in: context)
        try context.save()

        #expect(copy.includeProjectProvenance && copy.includeMethodAppendix,
                "Duplicate dropped Stamp active project or Append the query log")
        #expect(Self.settings(of: copy) == Self.settings(of: source))
        #expect(copy.id != source.id && copy.name == "Everything copy")
        let sourceEntries = CollectionEntryOrdering.modelOrder(of: source)
        let copyEntries = CollectionEntryOrdering.modelOrder(of: copy)
        #expect(copyEntries.map(Self.values) == sourceEntries.map(Self.values))
        #expect(Set(copyEntries.map(\.id)).isDisjoint(with: sourceEntries.map(\.id)))
        withExtendedLifetime(container) {}
    }
}

// MARK: - SmartCollectionSnapshotInsertTests (#1996, J39)

/// What Create Static Snapshot inserts: every setting of the smart collection but its link, and its own
/// apparatus blocks in their places around the search's documents (the design's §4.5; the third review's
/// J39). Until L29 the snapshot carried the composition alone and no block. The kit's
/// `CollectionValuesTests.snapshotCarriesSettingsAndBlocks` holds the values; this holds what the app's
/// `create(from:results:into:)` makes of them.
///
/// Version history:
///   1.0 — L29 (#1996, J39): initial implementation
@Suite("Create Static Snapshot inserts every setting and the smart collection's own blocks (#1996, J39)", .serialized)
@MainActor
struct SmartCollectionSnapshotInsertTests {

    @Test("The snapshot inserted holds every setting but the link, and the blocks before and after the results")
    func snapshotInsertsSettingsAndBlocks() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        // A smart collection's own entries are its blocks: here a Chronology among four entries from before its
        // link, which stay behind, and a Bibliography.
        let smart = CollectionDuplicateSettingsTests.everySetting(in: context)
        let back = CollectionEntry(collectionId: smart.id, documentId: "", volumeId: "", sortOrder: 9)
        back.entryKind = .generated
        back.generatedBlockType = CollectionGeneratedBlockType.bibliography.rawValue
        back.collection = smart
        context.insert(back)
        // A Persons Index the reader deleted a moment ago, before a save processed it: still listed, never carried.
        let deleted = CollectionEntry(collectionId: smart.id, documentId: "", volumeId: "", sortOrder: 10)
        deleted.entryKind = .generated
        deleted.generatedBlockType = CollectionGeneratedBlockType.personsIndex.rawValue
        deleted.collection = smart
        context.insert(deleted)
        try context.save()
        context.delete(deleted)

        let snapshot = SmartCollectionSnapshot.create(from: smart, results: [("d8", "v1"), ("d2", "v2")],
                                                      into: context)
        try context.save()

        var expected = CollectionDuplicateSettingsTests.settings(of: smart)
        expected.savedSearchId = nil
        #expect(CollectionDuplicateSettingsTests.settings(of: snapshot) == expected)
        #expect(snapshot.savedSearchId == nil && snapshot.name == "Everything (Snapshot)")
        let entries = CollectionEntryOrdering.modelOrder(of: snapshot)
        #expect(entries.map { $0.generatedBlockType ?? "\($0.volumeId)/\($0.documentId)" }
                == [CollectionGeneratedBlockType.chronology.rawValue, "v1/d8", "v2/d2",
                    CollectionGeneratedBlockType.bibliography.rawValue])
        #expect(entries.map(\.sortOrder) == [0, 1, 2, 3])
        #expect(entries.filter { $0.entryKind == .generated }.count == 2)
        withExtendedLifetime(container) {}
    }
}

// MARK: - CollectionAppendBeforeBackMatterTests (#1995)

/// An entry added to a collection used to take one past the highest position, so once a template had placed
/// a Bibliography at the end, every document, passage, heading and note block added afterwards was listed
/// and printed after it (#1995). Each append now lands ahead of the run of apparatus blocks that ends the
/// collection, and leaves room there, so an append from another device that has not seen this one's lands
/// ahead of them too.
///
/// The tests call the append functions the picker, the reader and both editors call, and follow the model
/// as an open editor does (`CollectionEntryOrdering.reconciled`) where an append came from outside it.
///
/// Version history:
///   1.0 — L29 (#1995): initial implementation
@Suite("An entry added to a collection lands before its back matter (#1995)", .serialized)
@MainActor
struct CollectionAppendBeforeBackMatterTests {

    static let volume = "frus1961-63v11"

    /// A saved collection of `documents` followed by `blocks`, numbered as an editor numbers its outline
    /// after a template places them, and the outline an open editor holds.
    static func collection(_ documents: [String], blocks: [CollectionGeneratedBlockType],
                           in context: ModelContext) throws -> (Collection, [CollectionEntry]) {
        let collection = Collection(name: "Ends in apparatus")
        context.insert(collection)
        var outline: [CollectionEntry] = []
        CollectionDocumentDiscovery.appendEntries(documents.map { (documentId: $0, volumeId: volume) },
                                                  collection: collection, sortedEntries: &outline,
                                                  modelContext: context)
        for type in blocks {
            let block = CollectionEntry(collectionId: collection.id, documentId: "", volumeId: "", sortOrder: 0)
            block.entryKind = .generated
            block.generatedBlockType = type.rawValue
            block.collection = collection
            context.insert(block)
            switch type.defaultPosition {
            case .frontMatter: outline.insert(block, at: 0)
            case .backMatter: outline.append(block)
            }
        }
        CollectionEntryOrdering.renumber(outline, in: collection)
        try context.save()
        return (collection, outline)
    }

    /// What an entry reads as in the order: its block type, its document, or its kind and text.
    static func label(_ entry: CollectionEntry) -> String {
        switch entry.entryKind {
        case .generated: return entry.generatedBlockType ?? "?"
        case .document: return entry.documentId
        default: return "\(entry.kind):\(entry.text ?? "")"
        }
    }

    static func capture(_ documentId: String) -> CollectionExcerptCapture {
        CollectionExcerptCapture(text: "A passage.", volumeId: volume, documentId: documentId, start: 0, end: 10,
                                 renderingVersion: nil, colorTag: nil)
    }

    @Test("A document, a heading, a note block and a passage added to a collection that ends in two blocks are each ahead of both, in the order added")
    func appendsLandAheadOfTheBackMatter() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let (collection, opened) = try Self.collection(["d1", "d2"], blocks: [.bibliography, .personsIndex],
                                                       in: context)
        var outline = opened

        // From the reader, with the editor open: the editor follows the model.
        CollectionDocumentDiscovery.appendToCollection(documentId: "d3", volumeId: Self.volume,
                                                       collection: collection, modelContext: context)
        outline = CollectionEntryOrdering.reconciled(outline, with: collection) ?? outline
        // From the editor: a heading and a note block, each numbered after as the editors do.
        for kind in [CollectionEntryKind.heading, .prose] {
            let block = try #require(CollectionEntryOrdering.appendBlock(kind: kind, to: collection,
                                                                         outline: &outline, modelContext: context))
            block.text = kind == .heading ? "Part II" : "A note"
            CollectionEntryOrdering.renumber(outline, in: collection)
        }
        // A passage from the reader, then the editor's Add Documents.
        CollectionExcerpts.appendToCollection(Self.capture("d1"), collection: collection, modelContext: context)
        outline = CollectionEntryOrdering.reconciled(outline, with: collection) ?? outline
        CollectionDocumentDiscovery.appendEntries([(documentId: "d4", volumeId: Self.volume)],
                                                  collection: collection, sortedEntries: &outline,
                                                  modelContext: context)
        try context.save()

        let expected = ["d1", "d2", "d3", "heading:Part II", "prose:A note", "excerpt:A passage.", "d4",
                        "bibliography", "personsIndex"]
        #expect(CollectionEntryOrdering.modelOrder(of: collection).map(Self.label) == expected)
        #expect(outline.map(Self.label) == expected, "the editor's outline does not list what the model holds")
        let positions = (collection.documentEntries ?? []).map(\.sortOrder)
        #expect(Set(positions).count == positions.count, "two entries share a position: \(positions.sorted())")
        withExtendedLifetime(container) {}
    }

    @Test("A Chronology a template put at the head stays ahead: a document added goes after it, before the back matter")
    func frontMatterStaysAhead() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let (collection, _) = try Self.collection([], blocks: [.chronology, .bibliography], in: context)
        CollectionDocumentDiscovery.appendToCollection(documentId: "d1", volumeId: Self.volume,
                                                       collection: collection, modelContext: context)
        try context.save()
        #expect(CollectionEntryOrdering.modelOrder(of: collection).map(Self.label)
                == ["chronology", "d1", "bibliography"])

        // A collection whose last entry is not a block takes an append at its end, as before.
        let (plain, _) = try Self.collection(["d1"], blocks: [.chronology], in: context)
        CollectionDocumentDiscovery.appendToCollection(documentId: "d2", volumeId: Self.volume,
                                                       collection: plain, modelContext: context)
        #expect(CollectionEntryOrdering.modelOrder(of: plain).map(Self.label) == ["chronology", "d1", "d2"])
        withExtendedLifetime(container) {}
    }

    /// Two devices that append to one collection before either has synced: each writes its own entries, and a
    /// block's position is whichever device's write CloudKit keeps (last writer wins, per record). Each device's
    /// store here is a container of its own holding the same records, and the merge is taken both ways.
    @Test("Two appends from two devices that have not seen each other still end ahead of the blocks")
    func twoDevicesAppendAheadOfTheBlocks() throws {
        let collectionId = UUID()
        let ids = (0..<4).map { _ in UUID() }
        func device() throws -> (ModelContainer, Collection) {
            let container = try ModelContainer.makeTestContainer()
            let context = container.mainContext
            let collection = Collection(name: "Shared")
            collection.id = collectionId
            context.insert(collection)
            for (index, label) in ["d1", "d2", "bibliography", "personsIndex"].enumerated() {
                let isBlock = index >= 2
                let entry = CollectionEntry(collectionId: collectionId, documentId: isBlock ? "" : label,
                                            volumeId: isBlock ? "" : Self.volume, sortOrder: index)
                entry.id = ids[index]
                if isBlock {
                    entry.entryKind = .generated
                    entry.generatedBlockType = label
                }
                entry.collection = collection
                context.insert(entry)
            }
            try context.save()
            return (container, collection)
        }
        let (containerA, onA) = try device()
        let (containerB, onB) = try device()
        CollectionDocumentDiscovery.appendToCollection(documentId: "d3", volumeId: Self.volume,
                                                       collection: onA, modelContext: containerA.mainContext)
        try CollectionDocumentDiscovery.appendDocuments(
            ["d4", "d5", "d6"].map { CollectionDocumentRef(volumeId: Self.volume, documentId: $0) },
            to: onB, modelContext: containerB.mainContext)
        try containerA.mainContext.save()

        let a = Dictionary(uniqueKeysWithValues: (onA.documentEntries ?? []).map { ($0.id, $0) })
        let b = Dictionary(uniqueKeysWithValues: (onB.documentEntries ?? []).map { ($0.id, $0) })
        let added = a.values.filter { !ids.contains($0.id) } + b.values.filter { !ids.contains($0.id) }
        #expect(added.map(\.documentId).sorted() == ["d3", "d4", "d5", "d6"])
        for blockKeptFrom in [a, b] {
            let blocks = ids[2...].map { blockKeptFrom[$0]!.sortOrder }
            let late = added.filter { entry in blocks.contains { $0 <= entry.sortOrder } }.map(\.documentId)
            #expect(late.isEmpty, "\(late) sit at or after a block at \(blocks): added \(added.map { ($0.documentId, $0.sortOrder) })")
        }
        withExtendedLifetime((containerA, containerB)) {}
    }
}

// MARK: - CollectionPassageListTests (L192)

/// What *Add Highlighted Passages…* offers, and what *Choose All* and each color choose of it (`CollectionPassageList`; the
/// owner's answers 771 and 962). `CollectionHighlightChoiceTests` taps the sheet itself.
///
/// Version history:
///   1.0 — L192: initial implementation
///   1.1 — L207: a color by the reader's name for it, and gray for one that this version doesn't know
@Suite("Add Highlighted Passages: what each color and Choose All choose, and what's in the collection already (answer 962)")
@MainActor
struct CollectionPassageListTests {

    /// Three of the reader's colors, and one more. They're the kit's first, in its own order, so that no test names one.
    private static let (a, b, c, d) = (HighlightColor.allCases[0], HighlightColor.allCases[1], HighlightColor.allCases[2],
                                       HighlightColor.allCases[3])

    /// A highlight's words, as they'd go in.
    private static func capture(_ text: String, in documentId: String = "d1", at start: Int? = 0, version: String? = "one",
                                color: HighlightColor? = a) -> CollectionExcerptCapture {
        CollectionExcerptCapture(text: text, volumeId: "frus1961-63v06", documentId: documentId, start: start,
                                 end: start.map { $0 + text.utf16.count }, renderingVersion: version, colorTag: color?.rawValue)
    }

    /// A list of one passage for each of `passages`: its color, and whether the collection has it.
    private static func list(_ passages: [(HighlightColor?, isInCollection: Bool)]) -> CollectionPassageList {
        CollectionPassageList(passages: passages.enumerated().map { place, passage in
            CollectionPassage(id: UUID(), capture: capture("Passage \(place)", color: passage.0), documentLabel: "d1",
                              isInCollection: passage.isInCollection)
        })
    }

    @Test("Each color chooses its own passages and Choose All every one, but none that the collection has")
    func whatIsChosen() throws {
        let list = Self.list([(Self.a, false), (Self.c, false), (Self.a, true), (Self.a, false), (Self.b, false), (Self.d, true)])
        let ids = list.passages.map(\.id)
        // The last has nothing to choose, so it isn't offered. The others stand in the order of the reader's own buttons.
        #expect(list.colors.map(\.color) == [Self.a, Self.b, Self.c])
        #expect(list.colors.map(\.takes) == [[ids[0], ids[3]], [ids[4]], [ids[1]]])
        #expect(list.takenByAll == [ids[0], ids[1], ids[3], ids[4]])
        #expect(list.offersChoices)

        let first = list.colors[0]
        var chosen = first.turned(true, in: [ids[1]])
        #expect(chosen == [ids[0], ids[1], ids[3]], "a color let go of what was chosen in another")
        #expect(first.hasAll(of: chosen) && first.hasSome(of: chosen))
        #expect(first.turned(true, in: chosen) == chosen, "turned on twice, a color chooses something else")
        chosen = first.turned(false, in: chosen)
        #expect(chosen == [ids[1]])
        #expect(!first.hasAll(of: chosen) && !first.hasSome(of: chosen))
    }

    @Test("Every color that the reader can highlight in is offered, in its own order, with its own name")
    func everyColorIsOffered() {
        let list = Self.list(HighlightColor.allCases.reversed().map { ($0, false) })
        #expect(list.colors.map(\.color) == HighlightColor.allCases)
        #expect(list.colors.allSatisfy { $0.takes.count == 1 })
        let none = HighlightColorNames(), names = none.naming(.blue, "Policy")
        for color in HighlightColor.allCases {
            #expect(CollectionPassageCopy.color(color, 1, names: none) == "\(color.displayName), 1 passage")
            #expect(CollectionPassageCopy.color(color, 6, names: none) == "\(color.displayName), 6 passages")
        }
        #expect(CollectionPassageCopy.color(.blue, 6, names: names) == "Policy, blue, 6 passages")
        #expect(CollectionPassageCopy.color(.blue, 1, names: names) == "Policy, blue, 1 passage")
    }

    /// A passage in a color that only a later version knows is gray wherever this one shows it, so *Gray* chooses it along with
    /// the gray ones. It was in no color's list, and had no dot.
    @Test("A passage in a color this version doesn't know is chosen by Gray")
    func aLaterVersionsColorIsGray() {
        let later = CollectionExcerptCapture(text: "A passage", volumeId: "frus1961-63v06", documentId: "d1", start: 0, end: 9,
                                             renderingVersion: "one", colorTag: "orange")
        let passage = CollectionPassage(id: UUID(), capture: later, documentLabel: "d1", isInCollection: false)
        #expect(passage.color == .gray)
        // Beside a blue one, since a color that would choose everything isn't offered.
        let others = Self.list([(.blue, false), (.gray, false)]).passages
        let list = CollectionPassageList(passages: [passage] + others)
        #expect(list.colors.map(\.color) == [.blue, .gray])
        #expect(list.colors.map(\.takes) == [[others[0].id], [passage.id, others[1].id]])
    }

    /// The reader can choose one themselves that the collection has. The color's mark says that some of it is chosen, and
    /// turning the color off lets go of that one too.
    @Test("A color lets go of a passage that the reader chose themselves")
    func oneChosenByHand() {
        let list = Self.list([(Self.a, false), (Self.a, true), (Self.c, false)])
        let ids = list.passages.map(\.id), first = list.colors[0]
        #expect(first.hasSome(of: [ids[1]]) && !first.hasAll(of: [ids[1]]))
        let on = first.turned(true, in: [ids[1]])
        #expect(on == [ids[0], ids[1]])
        #expect(first.turned(false, in: on).isEmpty)
    }

    @Test("Where one color would choose everything, only Choose All is offered, and nothing is where one passage is left")
    func whatIsOffered() {
        let one = Self.list([(Self.b, false), (Self.b, false), (Self.c, true)])
        #expect(one.colors.isEmpty && one.offersChoices)
        // A passage with no color is in none of them. Choose All takes it, so the one color isn't everything.
        let unknown = Self.list([(Self.b, false), (nil, false)])
        #expect(unknown.colors.map(\.color) == [Self.b] && unknown.takenByAll.count == 2)
        #expect(!Self.list([(Self.b, false), (Self.b, true)]).offersChoices)
        #expect(!Self.list([(Self.b, true), (Self.c, true)]).offersChoices && !Self.list([]).offersChoices)
    }

    @Test("What goes in keeps the list's order, and leaves out a highlight deleted since it was chosen")
    func whatGoesIn() {
        let list = Self.list([(Self.a, false), (Self.c, false), (Self.b, false)])
        let ids = list.passages.map(\.id)
        #expect(list.chosen([ids[2], UUID(), ids[0]]).map(\.id) == [ids[0], ids[2]])
    }

    /// Two passages are one when their words and their document are. Words that a document has twice are told apart by their
    /// place, where both were taken from the same text of it.
    @Test("A passage is in the collection when its words, its document and its place are")
    func whatIsTheSamePassage() {
        let words = Self.capture("The term “miscalculation” should be stored away", at: 40)
        #expect(words.isSamePassage(as: words))
        #expect(words.isSamePassage(as: Self.capture(words.text, at: 40, color: Self.d)), "another color made it another passage")
        #expect(!words.isSamePassage(as: Self.capture(words.text, at: 900)), "the same words further on are the same passage")
        #expect(words.isSamePassage(as: Self.capture(words.text, at: 52, version: "two")), "a corrected document's places were compared")
        #expect(words.isSamePassage(as: Self.capture(words.text, at: nil, version: nil, color: nil)))
        #expect(!words.isSamePassage(as: Self.capture(words.text, in: "d2", at: 40)))
        #expect(!words.isSamePassage(as: Self.capture("The term", at: 40)))
    }

    /// Every highlight in the store is read, and the collection's own are listed.
    @Test("The list holds the highlights in the collection's documents, in the collection's order, and marks those it has")
    func theListForACollection() throws {
        let container = try ModelContainer.makeTestContainer(), context = container.mainContext
        let collection = Collection(name: "Berlin")
        context.insert(collection)
        // The collection has d2 ahead of d1, and the reader highlighted in d1 first.
        let highlights = [("d1", "We are in Berlin", Self.c), ("d2", "In Vienna", Self.a), ("d9", "Elsewhere", Self.d),
                          ("d2", "", Self.b), ("d1", "Noah’s Ark", Self.a)].enumerated().map { place, item in
            DocumentHighlight(volumeId: "frus1961-63v06", documentId: item.0, startOffset: place * 100, endOffset: place * 100 + 9,
                              colorTag: item.2.rawValue, selectedText: item.1, renderingVersion: "one")
        }
        for highlight in highlights { context.insert(highlight) }
        var outline: [CollectionEntry] = []
        CollectionDocumentDiscovery.appendEntries([(documentId: "d2", volumeId: "frus1961-63v06"), (documentId: "d1", volumeId: "frus1961-63v06")],
                                                  collection: collection, sortedEntries: &outline, modelContext: context)
        let ark = try #require(CollectionExcerpts.capture(from: highlights[4]))
        CollectionExcerpts.append([ark], to: collection, sortedEntries: &outline, modelContext: context)
        #expect(CollectionExcerpts.captures(in: outline) == [ark], "the collection's own passages are read otherwise than they went in")

        let list = CollectionPassageList(
            highlights: highlights, documentKeys: ["frus1961-63v06/d2", "frus1961-63v06/d1"],
            documentLabels: ["frus1961-63v06/d2": "83. Memorandum of Conversation"], held: CollectionExcerpts.captures(in: outline))
        #expect(list.passages.map(\.capture.text) == ["In Vienna", "We are in Berlin", "Noah’s Ark"])
        #expect(list.passages.map(\.documentLabel) == ["83. Memorandum of Conversation", "d1", "d1"])
        #expect(list.passages.map(\.isInCollection) == [false, false, true])
        #expect(list.passages.map(\.id) == [highlights[1].id, highlights[0].id, highlights[4].id])
        withExtendedLifetime(container) {}
    }

    @Test("The counts are said as the app says a count")
    func theWords() {
        #expect(CollectionPassageCopy.insert(0) == "Insert Excerpts")
        #expect(CollectionPassageCopy.insert(1) == "Insert 1 Excerpt")
        #expect(CollectionPassageCopy.insert(1_204) == "Insert \(1_204.formatted()) Excerpts")
        #expect(CollectionPassageCopy.chosen(0) == "No passages chosen")
        #expect(CollectionPassageCopy.chosen(1) == "1 passage chosen")
        #expect(CollectionPassageCopy.chosen(1_204) == "\(1_204.formatted()) passages chosen")
    }

    /// The sheet reads the reader's highlights once, and again when one changes: a tick draws it, and read them all again
    /// before L192. Both editors tell it what the collection has.
    @Test("The sheet keeps its list from one tick to the next, and both editors say what the collection has")
    func theSheetKeepsItsList() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        func source(_ file: String) throws -> String {
            try String(contentsOf: root.appending(path: "FRUSExplorer/Collections/\(file)"), encoding: .utf8)
        }
        let sheet = try source("CollectionExcerpts.swift")
        let made = sheet.ranges(of: "CollectionPassageList(highlights:")
        let kept = try #require(sheet.range(of: "let list = keptList.value("), "the sheet doesn't keep its list")
        #expect(made.count == 1 && made[0].lowerBound > kept.upperBound, "the sheet makes its list \(made.count) times")
        #expect(sheet[kept.upperBound..<made[0].lowerBound].count < 220, "the sheet's list is made outside what keeps it")
        for (editor, sheets) in [("CollectionEditorView.swift", 2), ("MacCollectionManagerView.swift", 1)] {
            let code = try source(editor)
            #expect(code.ranges(of: "CollectionAddHighlightsSheet(\n").count == sheets)
            #expect(code.ranges(of: "held: CollectionExcerpts.captures(in: sortedEntries)\n").count == sheets,
                    "\(editor) doesn't say what the collection has")
        }
    }
}

// MARK: - MenuRowSourceTests (L192)

/// The menus that fill a row of a list on iPhone and iPad are `MenuRow`s, which open wherever the row is tapped (#2398). A
/// plain `Menu` in a row answers on its words alone, and nothing on the screen shows the difference. `MenuRowTouchTests`
/// taps across all three.
///
/// Version history:
///   1.0 — L192 (#2398): initial implementation
@Suite("A menu that fills a row of a list opens wherever the row is tapped (#2398)")
struct MenuRowSourceTests {

    /// The three menus, each as it opens in its file, on one line.
    @Test("Sort by Date, Suggested for… and Add Volumes By… are each a row's menu", arguments: [
        ("Collections/CollectionEditorView.swift", "if offersDateSort { MenuRow { CollectionDateSortItems(sort: sortByDate) } label: {"),
        ("Collections/CollectionCompositionRows.swift", "Section { MenuRow { ForEach(CollectionPreset.suggestionOrder(for: collection.documentSettings)) { preset in"),
        ("Settings/CustomScopesView.swift", "private var addByFacetMenu: some View { MenuRow {"),
    ])
    func eachIsARowsMenu(_ path: String, opening: String) throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let code = try String(contentsOf: root.appending(path: "FRUSExplorer/\(path)"), encoding: .utf8)
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
        #expect(code.contains(opening), "\(path) has the menu in a row that answers on its words alone, or it has moved")
    }
}

// MARK: - CollectionFactsCopyTests (L43)

/// What a copy of a collection carries of L43's facts, and the walk over the schema that holds every stored property
/// of a collection and its entries to the values Duplicate and Create Static Snapshot are compared by (the plan's L43
/// brief; the third review's J39). `CollectionDuplicateSettingsTests` and `SmartCollectionSnapshotInsertTests` compare
/// copies by those values, with every setting changed, the new facts among them.
///
/// Version history:
///   1.0 — L43: initial implementation
@Suite("L43: a collection's facts in copies, a new collection's, and a headnote's writer", .serialized)
@MainActor
struct CollectionFactsCopyTests {

    /// The stored properties of `type` the schema mirrors, by their Swift names.
    static func storedProperties(of type: any PersistentModel.Type) -> Set<String> {
        let prefix = "CD_\(type)."
        return Set(CloudKitSchemaInventory.mirroredIdentifiers(of: Schema([type]))
            .filter { $0.hasPrefix(prefix) }
            .map { String($0.dropFirst(prefix.count + 3)) })
    }

    /// The fields a value carries, by their Swift names.
    static func fields(of value: Any) -> Set<String> {
        Set(Mirror(reflecting: value).children.compactMap(\.label))
    }

    /// Every stored property of a collection and its entries is a field of the values the copies are compared by, but
    /// for the ones the walk names, each with its reason. A property added to a model and not to its values fails
    /// here, so it cannot be dropped by Duplicate or the snapshot unnoticed.
    @Test("Every stored property of a collection and its entries is carried by the values a copy is compared by")
    func schemaWalk() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = CollectionDuplicateSettingsTests.everySetting(in: context)
        let entry = try #require(collection.documentEntries?.first)

        // A collection's entries are its relationship, `documentEntries`, which the values carry as `entries`.
        let collectionLeftOut = Self.storedProperties(of: Collection.self)
            .subtracting(Self.fields(of: CollectionExport(collection)))
        #expect(collectionLeftOut == ["documentEntries"], "\(collectionLeftOut.sorted())")
        // An entry's parent, which every copy makes new: the relationship and the parent's id.
        let entryLeftOut = Self.storedProperties(of: CollectionEntry.self)
            .subtracting(Self.fields(of: CollectionEntryExport(entry)))
        #expect(entryLeftOut == ["collection", "collectionId"], "\(entryLeftOut.sorted())")
        // And L43's seven are in the schema the walk reads.
        #expect(Self.storedProperties(of: Collection.self).isSuperset(
            of: ["citationStyle", "opening", "labelsJSON", "defaultIncludeRelatedDocuments"]))
        #expect(Self.storedProperties(of: CollectionEntry.self).isSuperset(of: ["dateLine", "headnoteDefault"]))
        #expect(Self.storedProperties(of: GeneratedSummary.self).contains("writerName"))

        // What a copy makes new, and what a snapshot must not copy (J39): its saved-search link first, which would
        // make the snapshot the smart collection again. Duplicate keeps it, as a copy of a smart collection is one.
        let duplicate = collection.duplicate(in: context)
        #expect(duplicate.savedSearchId == collection.savedSearchId)
        let snapshot = SmartCollectionSnapshot.create(from: collection, results: [], into: context)
        #expect(snapshot.savedSearchId == nil)
        #expect(snapshot.citationStyle == collection.citationStyle && snapshot.opening == collection.opening)
        #expect(snapshot.labelsJSON == collection.labelsJSON, "a later build's word travels too")
        withExtendedLifetime(container) {}
    }

    /// Decisions 159 and 160: a collection the reader makes opens on the volume's heading, in the style chosen in
    /// Settings ▸ Display; both are written, so CloudKit makes both fields from the first one made.
    @Test("A new collection opens on the volume's heading, in the style chosen in Settings")
    func newCollectionDefaults() {
        let collection = Collection(name: "New")
        #expect(collection.citationStyle == nil && collection.opening == nil, "1.0's collection names neither")
        collection.applyNewCollectionDefaults(citationStyle: .turabian)
        #expect(collection.citationStyle == "turabian")
        #expect(collection.opening == CollectionDocumentPlan.Opening.volumeHeading.rawValue)
        let options = CollectionExportOptions(composing: collection)
        #expect(options.volumeHeadingLeads && options.citationStyle == .turabian)
    }

    /// Decisions 194 and 234: a headnote the reader writes carries the collection's author line, trimmed, as its
    /// writer's name, and a copy of the draft keeps it.
    @Test("A headnote carries its writer's name, the author line, and a copy of the draft keeps it")
    func headnoteWriter() throws {
        #expect(CollectionEntryInspector.headnoteWriterName(authorLine: "  Jane Doe ") == "Jane Doe")
        #expect(CollectionEntryInspector.headnoteWriterName(authorLine: "  ") == nil)
        #expect(CollectionEntryInspector.headnoteWriterName(authorLine: nil) == nil)

        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = Collection(name: "Headnotes")
        context.insert(collection)
        let entry = CollectionEntry(collectionId: collection.id, documentId: "d1", volumeId: "frus1946v06", sortOrder: 0)
        entry.collection = collection
        context.insert(entry)
        let draft = GeneratedSummary(documentId: "d1", volumeId: "frus1946v06",
                                     promptId: GeneratedSummaryExport.headnoteDraftPromptId,
                                     responseText: "Kennan's answer.", authorship: .userWritten,
                                     isHeadnoteDraft: true, writerName: "Jane Doe")
        context.insert(draft)
        entry.headnoteSummaryId = draft.id
        try context.save()

        let copy = collection.duplicate(in: context)
        try context.save()
        let copiedId = try #require(copy.documentEntries?.first?.headnoteSummaryId)
        #expect(copiedId != draft.id)
        let copied = try #require(try context.fetch(FetchDescriptor<GeneratedSummary>(
            predicate: #Predicate { $0.id == copiedId })).first)
        #expect(copied.writerName == "Jane Doe" && copied.isHeadnoteDraft)
        withExtendedLifetime(container) {}
    }

    /// The third review's J45: the research export carries a collection's headnote drafts whatever the AI-summaries
    /// switch says, since a draft is the author's own headnote; the switch governs the AI's summaries alone.
    @Test("The research export carries headnote drafts with the AI-summaries switch off (J45)")
    func exportCarriesHeadnoteDrafts() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let draft = GeneratedSummary(documentId: "d1", volumeId: "frus1946v06",
                                     promptId: GeneratedSummaryExport.headnoteDraftPromptId,
                                     responseText: "My headnote.", authorship: .userWritten,
                                     isHeadnoteDraft: true, writerName: "Jane Doe")
        let summary = GeneratedSummary(documentId: "d1", volumeId: "frus1946v06", promptId: UUID(),
                                       responseText: "The model's summary.")
        context.insert(draft)
        context.insert(summary)
        try context.save()

        let off = try ResearchDataExporter.makeEnvelope(modelContext: context, includeGeneratedSummaries: false)
        #expect(off.summaries.map(\.id) == [draft.id], "the switch left the author's headnote out")
        #expect(off.summaries.first?.writerName == "Jane Doe")
        let on = try ResearchDataExporter.makeEnvelope(modelContext: context, includeGeneratedSummaries: true)
        #expect(Set(on.summaries.map(\.id)) == [draft.id, summary.id])
        withExtendedLifetime(container) {}
    }
}

// MARK: - NoteOnTheTextSettingsLineTests (L58)

/// The Note on the Text's line in the collection's settings (L58; the design's §3.6): shown where the collection has no
/// Note and one would have something to say, by the rule its export reads, the headnotes looked up in the store only
/// where nothing else would be said.
///
/// Version history:
///   1.0 — L58: initial implementation
@Suite("The collection settings offer a Note on the Text where it would say something (L58)", .serialized)
@MainActor
struct NoteOnTheTextSettingsLineTests {

    @Test("Offered where the Note would say something and the collection has none; never for a smart collection")
    func offeredWhereItWouldSpeak() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = Collection(name: "Line")
        context.insert(collection)
        let entry = CollectionEntry(collectionId: collection.id, documentId: "d1", volumeId: "frus1946v06", sortOrder: 0)
        entry.collection = collection
        context.insert(entry)
        try context.save()
        #expect(!CollectionApparatusStep.wantsNoteOnTheText(collection), "a document printed whole: nothing to say")
        // L193: the collection's own numbers are the author's too, and the Note says what they are.
        collection.numbersDocuments = true
        #expect(CollectionApparatusStep.wantsNoteOnTheText(collection), "the collection's own numbers")
        collection.numbersDocuments = false

        // A headnote of Apple Intelligence's, found in the store: the Note would name its writer.
        entry.includeHeadnote = true
        #expect(!CollectionApparatusStep.wantsNoteOnTheText(collection), "a headnote with nothing stored prints none")
        let summary = GeneratedSummary(documentId: "d1", volumeId: "frus1946v06", promptId: UUID(),
                                       responseText: "The model's summary.")
        context.insert(summary)
        try context.save()
        #expect(CollectionApparatusStep.wantsNoteOnTheText(collection))
        entry.includeHeadnote = nil

        entry.titleOverride = "The Long Telegram"
        #expect(CollectionApparatusStep.wantsNoteOnTheText(collection), "a title of the compiler's")

        let note = CollectionEntry(collectionId: collection.id, documentId: "", volumeId: "", sortOrder: 1)
        note.entryKind = .generated
        note.generatedBlockType = CollectionGeneratedBlockType.noteOnTheText.rawValue
        note.collection = collection
        context.insert(note)
        try context.save()
        #expect(!CollectionApparatusStep.wantsNoteOnTheText(collection), "the collection has its Note")

        context.delete(note)
        collection.savedSearchId = UUID()
        try context.save()
        #expect(!CollectionApparatusStep.wantsNoteOnTheText(collection), "a smart collection's settings run no search")
        withExtendedLifetime(container) {}
    }
}

// MARK: - HeadnoteWriterChipTests (L69)

/// The headnote card's chip names whose headnote it is, as every export names the writer under it (L69; decision 297;
/// `HeadnoteWriterChip`): Apple Intelligence; a person by the name the headnote was stamped with, by the collection's
/// author line, and by a collection file's name for it; an edit of Apple Intelligence's draft, named and not; and the two
/// headnotes that name nobody, told apart. VoiceOver reads the export's own line, in the collection's word for a headnote.
///
/// Until L69 the chip read the authorship alone, so every person's headnote read *Yours*, a colleague's among them.
///
/// Version history:
///   1.0 — L69: initial implementation
@Suite("The headnote card's chip names whose headnote it is, as the export does (L69)", .serialized)
@MainActor
struct HeadnoteWriterChipTests {

    /// The chip of a headnote with `authorship`, stamped `stored`, in a collection whose author line is `authorLine`.
    private static func chip(_ authorship: SummaryAuthorship, stored: String?, authorLine: String?,
                             word: String = "Headnote") -> HeadnoteWriterChip {
        HeadnoteWriterChip(authorship: authorship, storedName: stored, authorLine: authorLine, headnoteWord: word)
    }

    @Test("Apple Intelligence's headnote reads AI draft, and VoiceOver reads the export's line")
    func appleIntelligence() {
        let chip = Self.chip(.aiGenerated, stored: nil, authorLine: "Jane Doe")
        #expect(chip.writer == .appleIntelligence)
        #expect(chip.text == "AI draft" && chip.systemImage == "sparkles" && chip.isAIAssisted)
        #expect(chip.accessibilityLabel == "Headnote by Apple Intelligence (on-device)")
        #expect(Self.chip(.aiGenerated, stored: "Jane Doe", authorLine: nil).writer == .appleIntelligence,
                "the model's headnote is the model's, whatever name it carries")
    }

    @Test("A person's headnote names them by its stamp, else by the collection's author line as it reads now")
    func personByStampElseAuthorLine() {
        let stamped = Self.chip(.userWritten, stored: "Jane Doe", authorLine: "Prepared for HIST 310")
        #expect(stamped.writer == .person("Jane Doe"), "the stamp, not the author line as it reads now")
        #expect(stamped.text == "Jane Doe" && stamped.systemImage == "person" && !stamped.isAIAssisted)
        #expect(stamped.accessibilityLabel == "Headnote by Jane Doe")

        // The reader's own: stamped with the author line as Edit stamps it (decision 234), so it names the author line
        // where it read Yours, and keeps that name when the author line changes.
        let written = CollectionEntryInspector.headnoteWriterName(authorLine: "  Prepared for HIST 310 ")
        let own = Self.chip(.userWritten, stored: written, authorLine: "Jane Doe and John Smith")
        #expect(own.writer == .person("Prepared for HIST 310"))
        #expect(own.accessibilityLabel == "Headnote by Prepared for HIST 310")

        // One never stamped takes the author line as it reads now, trimmed, as the export does.
        #expect(Self.chip(.userWritten, stored: nil, authorLine: "  Jane Doe ").writer == .person("Jane Doe"))
    }

    @Test("An edit of Apple Intelligence's draft names its editor, and with no name says only that it was edited")
    func editedDraft() {
        let named = Self.chip(.aiEdited, stored: "Jane Doe", authorLine: nil)
        #expect(named.writer == .personFromDraft("Jane Doe"))
        #expect(named.text == "AI \u{00B7} edited by Jane Doe" && named.systemImage == "pencil" && named.isAIAssisted)
        #expect(named.accessibilityLabel == "Headnote by Jane Doe, from a draft by Apple Intelligence")

        for stored in [nil, CollectionHeadnoteWriter.unnamed] {
            let nobody = Self.chip(.aiEdited, stored: stored, authorLine: nil)
            #expect(nobody.writer == .unnamedFromDraft)
            #expect(nobody.text == "AI \u{00B7} edited" && nobody.isAIAssisted)
            #expect(nobody.accessibilityLabel == "Headnote drafted by Apple Intelligence and edited")
        }
    }

    @Test("The two headnotes that name nobody are told apart, and only the one written here takes an author line")
    func namedByNobody() {
        let yours = Self.chip(.userWritten, stored: nil, authorLine: nil)
        let unnamed = Self.chip(.userWritten, stored: CollectionHeadnoteWriter.unnamed, authorLine: nil)
        #expect(yours.writer == .yours && yours.text == "Yours")
        #expect(unnamed.writer == .unnamed && unnamed.text == "Writer not named")
        #expect(yours.systemImage == "person" && unnamed.systemImage == "person")
        // The export prints no line under either, so VoiceOver reads the chip's words.
        #expect(yours.exportLine == nil && yours.accessibilityLabel == "Yours")
        #expect(unnamed.exportLine == nil && unnamed.accessibilityLabel == "Writer not named")

        // An author line set later names the one written here, and never the one its file named nobody for.
        #expect(Self.chip(.userWritten, stored: nil, authorLine: "Jane Doe").writer == .person("Jane Doe"))
        #expect(Self.chip(.userWritten, stored: CollectionHeadnoteWriter.unnamed, authorLine: "Jane Doe").writer
                == .unnamed)
        // An author line of spaces names nobody, and a stamp of spaces is a stamp that names nobody.
        #expect(Self.chip(.userWritten, stored: nil, authorLine: "   ").writer == .yours)
        #expect(Self.chip(.userWritten, stored: "  ", authorLine: "Jane Doe").writer == .unnamed)
    }

    @Test("VoiceOver reads the export's own line for every writer it names, in the collection's word for a headnote")
    func spokenIsTheExportsLine() {
        let cases: [(SummaryAuthorship, String?, String?)] = [
            (.aiGenerated, nil, nil), (.userWritten, "Jane Doe", nil), (.userWritten, nil, "Jane Doe"),
            (.aiEdited, "Jane Doe", nil), (.aiEdited, nil, nil), (.userWritten, nil, nil),
            (.userWritten, CollectionHeadnoteWriter.unnamed, "Jane Doe"),
        ]
        for (authorship, stored, authorLine) in cases {
            let chip = Self.chip(authorship, stored: stored, authorLine: authorLine, word: "Abstract")
            let exported = CollectionAIAttribution.headnoteLabel(
                writer: CollectionHeadnoteWriter(authorship: authorship, storedName: stored, authorLine: authorLine),
                label: "Abstract")
            #expect(chip.exportLine == exported, "\(authorship) \(stored ?? "nil") \(authorLine ?? "nil")")
            #expect(chip.accessibilityLabel == (exported ?? chip.text))
        }
        #expect(Self.chip(.userWritten, stored: "Jane Doe", authorLine: nil, word: "Abstract").accessibilityLabel
                == "Abstract by Jane Doe")
    }

    /// The UI suite's file (`UITestColleagueCollectionSeeder`), imported as Import Collection… imports it: each draft is
    /// stamped with the file's name for it, so the chip names the colleague and not the collection's author line, which
    /// the file gave it, nor a later one of the recipient's.
    @Test("A colleague's headnote from a collection file names the colleague, never an author line")
    func colleaguesFile() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = NativeCollectionSerializer.apply(UITestColleagueCollectionSeeder.colleagueFile(), into: context)
        try context.save()
        let entries = (collection.documentEntries ?? []).sorted { $0.sortOrder < $1.sortOrder }
        try #require(entries.count == 3)
        func chip(_ entry: CollectionEntry) throws -> HeadnoteWriterChip {
            let id = try #require(entry.headnoteSummaryId)
            let draft = try #require(try context.fetch(FetchDescriptor<GeneratedSummary>(
                predicate: #Predicate { $0.id == id })).first)
            return HeadnoteWriterChip(authorship: draft.authorship ?? .aiGenerated, storedName: draft.writerName,
                                      authorLine: collection.authorLine, headnoteWord: "Headnote")
        }
        #expect(collection.authorLine == UITestColleagueCollectionSeeder.fileAuthorLine)
        #expect(try chip(entries[0]).writer == .person(UITestColleagueCollectionSeeder.colleagueName))
        #expect(try chip(entries[0]).accessibilityLabel == "Headnote by Jane Doe")
        #expect(try chip(entries[1]).writer == .personFromDraft(UITestColleagueCollectionSeeder.colleagueName))
        #expect(try chip(entries[2]).writer == .unnamed)

        collection.authorLine = "The Recipient"
        try context.save()
        #expect(try chip(entries[0]).writer == .person(UITestColleagueCollectionSeeder.colleagueName))
        #expect(try chip(entries[2]).writer == .unnamed, "no author line claims a headnote its file named nobody for")
        withExtendedLifetime(container) {}
    }
}

// MARK: - HeadnoteWriteYourOwnTests (L83)

/// A headnote its compiler writes from a blank start is captioned as theirs, on a document that has an Apple Intelligence
/// summary (L83; #2130). **Write Your Own** opens the headnote card's editor blank, and what it saves is `.userWritten`,
/// stamped with the collection's author line, so the caption every export prints under it, the writer the Note on the
/// Text names and the card's chip name the compiler alone. What **Edit** saves over the model's text stays an edit of its
/// draft, however much of that text is replaced, so no export names a person alone for text Apple Intelligence drafted.
///
/// Until L83 every save over the model's text was `.aiEdited` and nothing on the card started a headnote blank: R9b's
/// headnote on `frus1946v06` d475, every word of the summary deleted and the owner's own typed, was captioned *Headnote by*
/// the owner, *from a draft by Apple Intelligence*.
///
/// The tests drive the card's own rule (`CollectionEntryInspector.headnoteSave(draft:seedText:seedAuthorship:startedBlank:)`)
/// and its own write (`swapHeadnoteDraft(text:authorship:format:for:in:)`), then read what the export resolves
/// (`CollectionContentResolver`), the plan all three formats print from (`CollectionDocumentPlan`) and the chip.
///
/// Version history:
///   1.0 — L83: initial implementation
///   1.1 — L94: `regenerateAsksFirst()`, Regenerate's question over a headnote the reader wrote or edited (D5)
@Suite("A headnote written from a blank start is its compiler's, and an edit of the model's draft stays one (L83)",
       .serialized)
@MainActor
struct HeadnoteWriteYourOwnTests {

    /// The collection's author line, which a headnote its compiler writes is stamped with.
    private static let authorLine = "Jane Doe"
    /// The summary Apple Intelligence wrote for d475, which the card opens on.
    private static let summaryText = "Kennan's analysis of the sources of Soviet conduct, as Apple Intelligence summarized it."
    /// A headnote of the compiler's own, sharing no word with the summary but the document's.
    private static let ownText = "The Treasury asked; the chargé answered at length, in five parts."

    @Test("Whose headnote a save is, by how the editor opened and who wrote the text the card shows")
    func saveAuthorship() {
        let seeds: [SummaryAuthorship?] = [.aiGenerated, .aiEdited, .userWritten, nil]
        for seed in seeds {
            #expect(CollectionEntryInspector.headnoteSaveAuthorship(seedAuthorship: seed, startedBlank: true)
                    == .userWritten, "a blank start over \(String(describing: seed)) is the compiler's own")
        }
        #expect(CollectionEntryInspector.headnoteSaveAuthorship(seedAuthorship: .aiGenerated, startedBlank: false)
                == .aiEdited, "an edit of the model's draft")
        #expect(CollectionEntryInspector.headnoteSaveAuthorship(seedAuthorship: .aiEdited, startedBlank: false)
                == .aiEdited, "an edit of an edit of the model's draft")
        #expect(CollectionEntryInspector.headnoteSaveAuthorship(seedAuthorship: .userWritten, startedBlank: false)
                == .userWritten, "an edit of a person's headnote")
        #expect(CollectionEntryInspector.headnoteSaveAuthorship(seedAuthorship: nil, startedBlank: false)
                == .userWritten, "Edit on a card that shows no headnote opens blank")
    }

    @Test("Every word replaced under Edit is still an edit of the model's draft; the same words from a blank start are not")
    func everyWordReplaced() {
        #expect(CollectionEntryInspector.headnoteSave(draft: Self.ownText, seedText: Self.summaryText,
                                                      seedAuthorship: .aiGenerated, startedBlank: false)
                == CollectionEntryInspector.HeadnoteSave(text: Self.ownText, authorship: .aiEdited))
        #expect(CollectionEntryInspector.headnoteSave(draft: "  \(Self.ownText)\n", seedText: Self.summaryText,
                                                      seedAuthorship: .aiGenerated, startedBlank: true)
                == CollectionEntryInspector.HeadnoteSave(text: Self.ownText, authorship: .userWritten),
                "trimmed, and the compiler's own")
    }

    @Test("Nothing is saved for an editor emptied, or holding the text the card shows, from either start")
    func nothingToSave() {
        for blank in [false, true] {
            #expect(CollectionEntryInspector.headnoteSave(draft: " \n\t", seedText: Self.summaryText,
                                                          seedAuthorship: .aiGenerated, startedBlank: blank) == nil,
                    "an empty editor, blank \(blank)")
            #expect(CollectionEntryInspector.headnoteSave(draft: "\(Self.summaryText)\n", seedText: " \(Self.summaryText)",
                                                          seedAuthorship: .aiGenerated, startedBlank: blank) == nil,
                    "the model's own words stay the model's, typed or pasted from a blank start (blank \(blank))")
        }
    }

    /// L94 (D5 of the owner's Mac sitting of 2026-12-03, answer 148, "Ask first"): Regenerate asks before it replaces a
    /// headnote the reader wrote or edited, and regenerates an untouched draft, or nothing, at once.
    @Test("Regenerate asks first over a headnote of the reader's own or their edit of a draft, never over an untouched one")
    func regenerateAsksFirst() {
        #expect(CollectionEntryInspector.regenerateAsksFirst(seedAuthorship: .userWritten), "a headnote of the reader's own")
        #expect(CollectionEntryInspector.regenerateAsksFirst(seedAuthorship: .aiEdited), "an edit of Apple Intelligence's draft")
        #expect(!CollectionEntryInspector.regenerateAsksFirst(seedAuthorship: .aiGenerated), "an untouched draft")
        #expect(!CollectionEntryInspector.regenerateAsksFirst(seedAuthorship: nil), "no headnote")
        // A summary stored before authorship was recorded is the model's, so it regenerates at once.
        let legacy = GeneratedSummary(documentId: "d475", volumeId: "frus1946v06", promptId: UUID(),
                                      responseText: Self.summaryText)
        legacy.authorship = nil
        #expect(!CollectionEntryInspector.regenerateAsksFirst(
            seedAuthorship: CollectionEntryInspector.headnoteSeedAuthorship(legacy)))
        #expect(CollectionEntryInspector.replaceHeadnoteQuestion == "Replace your headnote with a new draft?",
                "the owner's words (answer 148)")
    }

    @Test("Who wrote the text the card shows: a summary stored before authorship was is the model's, an empty one none")
    func seedAuthorship() {
        let legacy = GeneratedSummary(documentId: "d475", volumeId: "frus1946v06", promptId: UUID(),
                                      responseText: Self.summaryText)
        legacy.authorship = nil
        #expect(CollectionEntryInspector.headnoteSeedAuthorship(legacy) == .aiGenerated)
        let own = GeneratedSummary(documentId: "d475", volumeId: "frus1946v06", promptId: UUID(),
                                   responseText: Self.ownText, authorship: .userWritten)
        #expect(CollectionEntryInspector.headnoteSeedAuthorship(own) == .userWritten)
        let empty = GeneratedSummary(documentId: "d475", volumeId: "frus1946v06", promptId: UUID(), responseText: "")
        #expect(CollectionEntryInspector.headnoteSeedAuthorship(empty) == nil)
        #expect(CollectionEntryInspector.headnoteSeedAuthorship(nil) == nil)
    }

    @Test("Written from a blank start over d475's summary, the headnote is captioned with its compiler alone")
    func blankStartIsCaptionedAsTheCompilers() async throws {
        let (container, collection, entry, summary) = try Self.collectionWithASummary()
        let context = container.mainContext
        let before = try await Self.resolvedDocument(collection, entry, in: context)
        #expect(before.headnoteText == Self.summaryText && before.headnoteWriter == .appleIntelligence,
                "the export opens on the model's summary, as the card does")

        try Self.save(Self.ownText, over: summary, startedBlank: true, entry: entry, in: context)

        let after = try await Self.resolvedDocument(collection, entry, in: context)
        #expect(after.headnoteText == Self.ownText)
        #expect(after.headnoteAuthorship == .userWritten)
        #expect(after.headnoteWriter == .person(name: Self.authorLine), "the writer the Note on the Text names")
        #expect(try Self.caption(of: after, in: collection) == "Headnote by Jane Doe")
        let chip = try Self.chip(of: entry, in: collection, context: context)
        #expect(chip.writer == .person(Self.authorLine) && !chip.isAIAssisted)
        #expect(chip.accessibilityLabel == "Headnote by Jane Doe")
        #expect(summary.responseText == Self.summaryText && summary.authorship == .aiGenerated && !summary.isHeadnoteDraft,
                "the document's own summary is untouched")
        withExtendedLifetime(container) {}
    }

    @Test("Every word of d475's summary replaced under Edit, the headnote is still captioned as an edit of its draft")
    func editStaysAnEditOfTheDraft() async throws {
        let (container, collection, entry, summary) = try Self.collectionWithASummary()
        let context = container.mainContext
        try Self.save(Self.ownText, over: summary, startedBlank: false, entry: entry, in: context)

        let after = try await Self.resolvedDocument(collection, entry, in: context)
        #expect(after.headnoteText == Self.ownText)
        #expect(after.headnoteAuthorship == .aiEdited)
        #expect(after.headnoteWriter == .personFromDraft(name: Self.authorLine))
        #expect(try Self.caption(of: after, in: collection) == "Headnote by Jane Doe, from a draft by Apple Intelligence")
        #expect(try Self.chip(of: entry, in: collection, context: context).writer == .personFromDraft(Self.authorLine))

        // The card then shows that edit, and Write Your Own over it is the compiler's own.
        let edited = try #require(try Self.draft(of: entry, in: context))
        try Self.save("A second headnote, written blank.", over: edited, startedBlank: true, entry: entry, in: context)
        #expect(try Self.chip(of: entry, in: collection, context: context).writer == .person(Self.authorLine))
        #expect(try context.fetch(FetchDescriptor<GeneratedSummary>(predicate: #Predicate { $0.isHeadnoteDraft })).count
                == 1, "the edit's draft gave way to the new one")
        withExtendedLifetime(container) {}
    }

    // MARK: - Helpers

    /// A collection with headnotes on and an author line, holding d475, whose summary under the collection's prompt is
    /// Apple Intelligence's, as R9b's was.
    private static func collectionWithASummary() throws
        -> (ModelContainer, FRUSExplorer.Collection, CollectionEntry, GeneratedSummary) {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let promptId = UUID()
        let collection = Collection(name: "R9b check")
        collection.authorLine = authorLine
        collection.defaultIncludeHeadnote = true
        collection.summaryPromptId = promptId
        context.insert(collection)
        let entry = CollectionEntry(collectionId: collection.id, documentId: "d475", volumeId: "frus1946v06",
                                    sortOrder: 0)
        entry.collection = collection
        context.insert(entry)
        let summary = GeneratedSummary(documentId: "d475", volumeId: "frus1946v06", promptId: promptId,
                                       responseText: summaryText)
        context.insert(summary)
        try context.save()
        return (container, collection, entry, summary)
    }

    /// Saves `text` as the card's editor saves it, opened over `seed`: blank where `startedBlank`, else on its text.
    private static func save(_ text: String, over seed: GeneratedSummary, startedBlank: Bool, entry: CollectionEntry,
                             in context: ModelContext) throws {
        let save = try #require(CollectionEntryInspector.headnoteSave(
            draft: text, seedText: CollectionEntryInspector.headnoteSeedText(seed),
            seedAuthorship: CollectionEntryInspector.headnoteSeedAuthorship(seed), startedBlank: startedBlank))
        CollectionEntryInspector.swapHeadnoteDraft(text: save.text, authorship: save.authorship, for: entry, in: context)
    }

    /// The entry's document as the export resolves it.
    private static func resolvedDocument(_ collection: FRUSExplorer.Collection, _ entry: CollectionEntry,
                                         in context: ModelContext) async throws -> CollectionExportDocument {
        let items = try await CollectionContentResolver(appState: AppState(), modelContext: context)
            .resolve(collection: collection, entries: [entry], allNotes: [], purpose: .preview)
        return try #require(items.documents.first)
    }

    /// The caption the plan every format prints from gives the document's headnote.
    private static func caption(of document: CollectionExportDocument,
                                in collection: FRUSExplorer.Collection) throws -> String? {
        let plan = CollectionDocumentPlan(document: document, options: CollectionExportOptions(composing: collection))
        return try #require(plan.lines.first { $0.role == .headnote }, "the plan prints no headnote").attribution
    }

    /// The entry's headnote draft.
    private static func draft(of entry: CollectionEntry, in context: ModelContext) throws -> GeneratedSummary? {
        let id = try #require(entry.headnoteSummaryId)
        return try context.fetch(FetchDescriptor<GeneratedSummary>(predicate: #Predicate { $0.id == id })).first
    }

    /// The card's chip for the entry's headnote draft.
    private static func chip(of entry: CollectionEntry, in collection: FRUSExplorer.Collection,
                             context: ModelContext) throws -> HeadnoteWriterChip {
        let stored = try #require(try Self.draft(of: entry, in: context))
        return HeadnoteWriterChip(authorship: stored.authorship ?? .aiGenerated, storedName: stored.writerName,
                                  authorLine: collection.authorLine, headnoteWord: "Headnote")
    }
}

// MARK: - TitleOverridePlaceholderTests (#2084, L109)

/// *Title override*'s placeholder is what the export's heading prints when the field is left blank: the document's
/// citation in the collection's style, else the volume and the document. The citation comes from `exportCitation`, which
/// marks its italics `_…_` for the exporters (``CitationItalics``), and a placeholder draws its text as written, so
/// before L109 the field showed `_Foreign Relations of the United States_` with its underscores, and VoiceOver, handed
/// the field by its placeholder, read them too (#2084). The placeholder is now the citation as Copy Citation hands it out
/// (``CitationPlainText``): the italics' words without their marks.
///
/// Version history:
///   1.0 — L109 (#2084): initial implementation
@Suite("Title override's placeholder is the citation without the exporters' italic marks (#2084, L109)")
@MainActor
struct TitleOverridePlaceholderTests {

    /// A volume of the bundled manifest, as `CitationFormatterTests` cites it.
    static let volumeId = "frus1952-54v01p1"

    @Test("Each style's citation comes without its italic marks, and loses nothing else",
          arguments: CitationStyle.allCases)
    func placeholderDropsTheItalicMarks(style: CitationStyle) async throws {
        let entry = try #require(ManifestStore().bundledEntries.first { $0.volumeId == Self.volumeId },
                                 "the bundled manifest must carry \(Self.volumeId)")
        let citation = await CollectionEntryInspector.exportCitation(
            documentId: "d41", volumeId: Self.volumeId, manifestEntry: entry, pipeline: nil, style: style)
        // What the field drew before L109: the export's citation, its italics marked for the exporters.
        try #require(citation.contains("_Foreign Relations of the United States"),
                     "the \(style.rawValue) citation marks no series name: \(citation)")

        let placeholder = CollectionEntryInspector.titlePlaceholder(
            citation: citation, volumeTitle: entry.displayTitle, volumeId: Self.volumeId, documentId: "d41")
        #expect(!placeholder.contains("_") && !placeholder.contains("*"), "\(style.rawValue): \(placeholder)")
        #expect(placeholder.contains("Foreign Relations of the United States"), "\(style.rawValue): \(placeholder)")
        // Only the marks come off: the citation has no underscore of its own.
        #expect(placeholder == citation.replacingOccurrences(of: "_", with: ""), "\(style.rawValue): \(placeholder)")
        #expect(placeholder == CitationPlainText.plain(citation), "the text Copy Citation hands out")
    }

    @Test("Without a citation the placeholder names the volume, by its title where it has one, and the document")
    func placeholderWithoutACitation() {
        #expect(CollectionEntryInspector.titlePlaceholder(
            citation: "", volumeTitle: "Western Europe", volumeId: "frus1961-63v13", documentId: "d12")
                == "Western Europe — d12")
        #expect(CollectionEntryInspector.titlePlaceholder(
            citation: "", volumeTitle: "", volumeId: "frus1865p1", documentId: "eta_d1")
                == "frus1865p1 — eta_d1")
    }
}

#if os(iOS)
// MARK: - HeadnoteButtonsTests (L170)

/// The buttons under a headnote keep their words whole at every text size (the owner's answer 860).
///
/// ## The defect it stops
/// On an iPhone all three stayed on one line however large the text was. At the large sizes each was squeezed and its words
/// broke, side by side: at the largest, Edit took two lines, Regenerate three and Write Your Own four.
///
/// ## What it measures
/// The buttons in a form, as a document's settings have them. A list draws a button's label in a way of its own, and outside a
/// list the old row stood whole. They're compared with the same three in a stack of the system's own, pixel for pixel.
///
/// Version history:
///   1.0 — 2026-12-23: L170
@Suite("The buttons under a headnote keep their words whole (L170)") @MainActor
struct HeadnoteButtonsTests {

    /// Every button the card can show, with nothing for them to do.
    private var buttons: HeadnoteButtons {
        HeadnoteButtons(hasHeadnote: true, offersBlankStart: true, offersDraft: true, canDraft: true,
                        edit: {}, writeYourOwn: {}, draft: {})
    }

    /// `row` in a form `width` points wide with the card's margins around it: drawn, and how tall it is.
    private func drawn(_ row: some View, in width: CGFloat, at size: DynamicTypeSize) async throws -> (picture: DrawnView, height: CGFloat) {
        let frames = SampleFrames()
        let form = Form {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    row.onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frames.frames["row"] = $0 }
                }.padding(12)
            }
        }.frame(width: width).dynamicTypeSize(size)
        let picture = try await DrawnView(form, in: .init(style: .light, contrast: .normal))
        return (picture, try #require(frames.frames["row"], "the form drew no row").height)
    }

    /// 402 points is an iPhone 17's screen.
    @Test("At large text sizes on an iPhone they're drawn as a stack of the three would be",
          arguments: [.xxxLarge, .accessibility1, .accessibility3, .accessibility5] as [DynamicTypeSize])
    func atLargeSizes(_ size: DynamicTypeSize) async throws {
        let words = [(title: "Edit", image: "pencil"), (title: "Write Your Own", image: "square.and.pencil"),
                     (title: "Regenerate", image: "sparkles")]
        let byHand = VStack(alignment: .leading, spacing: 8) {
            ForEach(words, id: \.title) { word in
                Button {} label: {
                    if size.isAccessibilitySize { Text("\(Image(systemName: word.image)) \(word.title)") }
                    else { Label(word.title, systemImage: word.image) }
                }.buttonStyle(.borderless)
            }
        }.font(.caption)
        let (row, stack) = (try await drawn(buttons, in: 402, at: size), try await drawn(byHand, in: 402, at: size))
        #expect(row.height == stack.height, "the row is \(row.height) points tall, and a stack of the three \(stack.height)")
        #expect(row.picture.isSame(as: stack.picture))
    }

    /// 640 points is wider than an iPhone's screen, so there's no picture of it.
    @Test("Where there's room, all three share a line")
    func withRoom() async throws {
        let edit = Button {} label: { Label("Edit", systemImage: "pencil") }.buttonStyle(.borderless).font(.caption)
        let (row, one) = (try await drawn(buttons, in: 640, at: .large).height, try await drawn(edit, in: 640, at: .large).height)
        #expect(row < one * 1.5, "the row is \(row) points tall, and one button \(one)")
    }
}
#endif
