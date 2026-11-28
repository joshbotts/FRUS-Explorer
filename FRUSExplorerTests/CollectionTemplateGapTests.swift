// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData
import Testing
@testable import FRUSExplorer

// MARK: - CollectionTemplateGapTests (L47)

/// L47's gap, shown first (decision 183), written against the code before L47: *Save as Template* and *Same settings
/// as…* (the Collections design's candidates 2 and 9, decision 164).
///
/// - **A saved template has nowhere to live.** The model set has no record type for one, so step 1 can offer only its
///   six templates (`CollectionPreset`).
/// - **A copy of the fields 1.0 has hands a document another's records** (the third review's J1, its one S1). Built as
///   L47's brief first read, "one document's settings copied to others. It writes the fields 1.0 has", the copy is the
///   one 1.0 already makes of an entry's settings, Duplicate's (`Collection.duplicate(in:)`), across two documents. The
///   kit takes a document's chosen notes and its headnote by id with no check of their document
///   (`CollectionContentAssembly`), so the target then prints the source's title, research notes and headnote, names
///   the source's highlights, and an edit of its headnote, which deletes the draft it names
///   (`GeneratedSummary.deleteHeadnoteDraft(for:in:)`, as the inspector's Edit and Regenerate do), deletes the
///   source's.
///
/// `sameSettings(from:to:in:)` is that copy here; L47 makes it the row's own rule, and the assertions stay.
///
/// Version history:
///   1.0 — L47: initial implementation
@Suite("L47's gap: no record type for a saved template, and a copy of 1.0's fields hands a document another's records",
       .serialized)
@MainActor
struct CollectionTemplateGapTests {

    static let volume = "frus1946v06"

    // MARK: Save as Template

    @Test("A saved template is a record type of its own, holding its name and step 1's seven settings")
    func savedTemplateIsARecordType() throws {
        let schema = Schema(ModelContainer.frusModelTypes)
        let entity = try #require(schema.entities.first { $0.name == "CollectionTemplate" },
                                  "The model set has no record type for a saved template: \(schema.entities.map(\.name).sorted())")
        let attributes = Set(entity.properties.map(\.name))
        for name in ["id", "name", "opening", "bodyDepth", "includeFootnotes", "includeSourceNote", "includeNotes",
                     "applyHighlights", "includeHeadnotes", "createdAt", "lastModified"] {
            #expect(attributes.contains(name), "A saved template stores no \(name): \(attributes.sorted())")
        }
    }

    // MARK: Same settings as…

    /// The source: `frus1946v06` d475 with a title, a date line, an edited headnote, one of its two research notes and
    /// one of its highlights chosen, and its own choices; the target, d476, with a note and a highlight of its own and
    /// every choice following.
    struct Fixture {
        let container: ModelContainer
        let context: ModelContext
        let collection: Collection
        let source: CollectionEntry
        let target: CollectionEntry
        let sourceHeadnote: GeneratedSummary
        let sourceChosenNote: ResearchNote
        let targetNote: ResearchNote
        let sourceHighlight: DocumentHighlight
        let targetHighlight: DocumentHighlight
        let notes: [ResearchNote]
    }

    static func fixture() throws -> Fixture {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = Collection(name: "L47 Same settings")
        context.insert(collection)

        let chosen = ResearchNote(documentId: "d475", volumeId: volume, bodyText: "SOURCE note, chosen.")
        let other = ResearchNote(documentId: "d475", volumeId: volume, bodyText: "SOURCE note, not chosen.")
        let own = ResearchNote(documentId: "d476", volumeId: volume, bodyText: "TARGET's own note.")
        for note in [chosen, other, own] { context.insert(note) }
        let sourceHighlight = DocumentHighlight(volumeId: volume, documentId: "d475", startOffset: 0, endOffset: 10,
                                                selectedText: "Moscow's p", renderingVersion: "test")
        let targetHighlight = DocumentHighlight(volumeId: volume, documentId: "d476", startOffset: 0, endOffset: 8,
                                                selectedText: "Telegram", renderingVersion: "test")
        context.insert(sourceHighlight)
        context.insert(targetHighlight)
        let headnote = GeneratedSummary(documentId: "d475", volumeId: volume, promptId: UUID(),
                                        responseText: "SOURCE headnote, written by the compiler.",
                                        authorship: .userWritten, isHeadnoteDraft: true)
        context.insert(headnote)

        let source = CollectionEntry(collectionId: collection.id, documentId: "d475", volumeId: volume, sortOrder: 0)
        source.collection = collection
        source.titleOverride = "The Long Telegram"
        source.dateLine = "Moscow, 22 February 1946"
        source.selectedNoteIds = [chosen.id]
        source.selectedHighlightIds = [sourceHighlight.id]
        source.includeHeadnote = true
        source.headnoteSummaryId = headnote.id
        source.bodyDepthOverride = CollectionBodyDepth.index.rawValue
        source.includeNotesOverride = true
        source.applyHighlightsOverride = true
        source.includeFootnotesOverride = false
        source.includeRelatedDocuments = true
        context.insert(source)

        let target = CollectionEntry(collectionId: collection.id, documentId: "d476", volumeId: volume, sortOrder: 1)
        target.collection = collection
        context.insert(target)
        try context.save()
        return Fixture(container: container, context: context, collection: collection, source: source, target: target,
                       sourceHeadnote: headnote, sourceChosenNote: chosen, targetNote: own,
                       sourceHighlight: sourceHighlight, targetHighlight: targetHighlight, notes: [chosen, other, own])
    }

    /// *Same settings as…* from `source` to `target`: before L47, the one copy of an entry's settings 1.0 makes,
    /// Duplicate's field list (`Collection.duplicate(in:)`), less what places an entry and what its kind is.
    static func sameSettings(from source: CollectionEntry, to target: CollectionEntry, in context: ModelContext) {
        target.titleOverride = source.titleOverride
        target.dateLine = source.dateLine
        target.headnoteDefault = source.headnoteDefault
        target.selectedNoteIds = source.selectedNoteIds
        target.bodyDepthOverride = source.bodyDepthOverride
        target.applyHighlightsOverride = source.applyHighlightsOverride
        target.includeNotesOverride = source.includeNotesOverride
        target.includeSourceNoteOverride = source.includeSourceNoteOverride
        target.includeFootnotesOverride = source.includeFootnotesOverride
        target.summaryPromptIdOverride = source.summaryPromptIdOverride
        target.selectedHighlightIds = source.selectedHighlightIds
        target.includeRelatedDocuments = source.includeRelatedDocuments
        target.includeHeadnote = source.includeHeadnote
        target.headnoteSummaryId = source.headnoteSummaryId
    }

    @Test("The target takes the source's choices and keeps its own title, date line, notes, highlights and headnote")
    func targetKeepsItsOwnRecords() throws {
        let f = try Self.fixture()
        Self.sameSettings(from: f.source, to: f.target, in: f.context)
        try f.context.save()

        // What it takes: the source's choices.
        #expect(f.target.bodyDepthOverride == CollectionBodyDepth.index.rawValue)
        #expect(f.target.includeNotesOverride == true && f.target.applyHighlightsOverride == true)
        #expect(f.target.includeFootnotesOverride == false && f.target.includeRelatedDocuments == true)
        #expect(f.target.includeHeadnote == true)

        // What names the source's own words and records, which the target must not take.
        #expect(f.target.titleOverride == nil, "The target took the source's title: \(f.target.titleOverride ?? "")")
        #expect(f.target.dateLine == nil, "The target took the source's date line: \(f.target.dateLine ?? "")")
        #expect(!f.target.selectedNoteIds.contains(f.sourceChosenNote.id), "The target names the source's chosen note")
        #expect(!f.target.selectedHighlightIds.contains(f.sourceHighlight.id),
                "The target names the source's highlight, so it prints none of its own")
        #expect(f.target.headnoteSummaryId != f.sourceHeadnote.id, "The target names the source's headnote draft")
        withExtendedLifetime(f.container) {}
    }

    @Test("What the target prints after the copy: its own notes and no headnote or title of the source's")
    func targetPrintsItsOwn() async throws {
        let f = try Self.fixture()
        Self.sameSettings(from: f.source, to: f.target, in: f.context)
        try f.context.save()

        let resolver = CollectionContentResolver(appState: AppState(), modelContext: f.context)
        let documents = try await resolver.resolve(collection: f.collection, entries: [f.source, f.target],
                                                   allNotes: f.notes, purpose: .preview).documents
        try #require(documents.count == 2)
        let target = documents[1]
        #expect(target.documentId == "d476")
        #expect(target.noteTexts == ["TARGET's own note."],
                "The target prints the source's notes: \(target.noteTexts)")
        #expect(target.headnoteText != "SOURCE headnote, written by the compiler.",
                "The target prints the source's headnote")
        #expect(target.titleOverride == nil, "The target prints the source's title: \(target.titleOverride ?? "")")
        withExtendedLifetime(f.container) {}
    }

    @Test("An edit of the target's headnote leaves the source's")
    func editingTheTargetsHeadnoteLeavesTheSources() throws {
        let f = try Self.fixture()
        Self.sameSettings(from: f.source, to: f.target, in: f.context)
        try f.context.save()

        // The inspector's Edit and Regenerate delete the draft the entry names before writing their own.
        GeneratedSummary.deleteHeadnoteDraft(for: f.target, in: f.context)
        try f.context.save()
        let sourceId = f.sourceHeadnote.id
        let left = try f.context.fetch(FetchDescriptor<GeneratedSummary>(predicate: #Predicate { $0.id == sourceId }))
        #expect(left.first?.responseText == "SOURCE headnote, written by the compiler.",
                "Editing the target's headnote deleted the source's")
        withExtendedLifetime(f.container) {}
    }
}
