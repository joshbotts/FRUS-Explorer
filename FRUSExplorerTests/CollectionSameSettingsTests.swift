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

// MARK: - CollectionSameSettingsTests (L47)

/// *Same settings as…*'s writes over the app's entries (L47; the design's candidate 9; the third review's J1): the
/// write is the kit's rule over values (`CollectionEntryChoices`), it reaches documents alone and never the source,
/// it counts the targets it changed, and *Undo* writes back each one's own. What a target prints after it is
/// `CollectionTemplateGapTests`'.
///
/// Version history:
///   1.0 — L47: initial implementation
@Suite("Same settings as…: the writes", .serialized)
@MainActor
struct CollectionSameSettingsTests {

    struct Fixture {
        let container: ModelContainer
        let context: ModelContext
        let collection: Collection
        let source: CollectionEntry
        let target: CollectionEntry
        let alike: CollectionEntry
        let heading: CollectionEntry
    }

    /// A source with choices of its own, a target with others, a document whose choices already are the source's, and a
    /// heading.
    static func fixture() throws -> Fixture {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = Collection(name: "L47 Writes")
        context.insert(collection)
        func entry(_ document: String, _ order: Int) -> CollectionEntry {
            let entry = CollectionEntry(collectionId: collection.id, documentId: document, volumeId: "frus1946v06",
                                        sortOrder: order)
            entry.collection = collection
            context.insert(entry)
            return entry
        }
        let heading = entry("", 0)
        heading.entryKind = .heading
        heading.text = "Part I"
        heading.includeNotesOverride = false
        let source = entry("d475", 1)
        source.bodyDepthOverride = CollectionBodyDepth.summaryOnly.rawValue
        source.summaryPromptIdOverride = UUID()
        source.includeFootnotesOverride = false
        source.includeRelatedDocuments = true
        source.applyHighlightsOverride = true
        source.includeHeadnote = true
        source.titleOverride = "The Long Telegram"
        let target = entry("d476", 2)
        target.bodyDepthOverride = CollectionBodyDepth.index.rawValue
        target.includeSourceNoteOverride = true
        target.includeNotesOverride = false
        target.includeHeadnote = false
        target.titleOverride = "Its own title"
        let alike = entry("d477", 3)
        alike.takeSameSettings(source.sameSettingsChoices)
        try context.save()
        return Fixture(container: container, context: context, collection: collection, source: source,
                       target: target, alike: alike, heading: heading)
    }

    /// An entry's values with its dates cleared, which the write's save stamps.
    static func values(_ entry: CollectionEntry) -> CollectionEntryExport {
        var values = CollectionEntryExport(entry)
        values.lastModified = nil
        values.createdAt = nil
        return values
    }

    @Test("The write over an entry is the kit's rule over its values")
    func theWriteIsTheKitsRule() throws {
        let f = try Self.fixture()
        let expected = f.source.sameSettingsChoices.applied(to: Self.values(f.target))
        _ = CollectionSameSettingsWrite.apply(from: f.source, to: [f.target])
        try f.context.save()
        #expect(Self.values(f.target) == expected)
        #expect(f.target.titleOverride == "Its own title")
        #expect(f.target.includeSourceNoteOverride == nil, "a choice the source follows was not taken as following")
        withExtendedLifetime(f.container) {}
    }

    @Test("Only other documents take the settings, and the count is of those whose choices changed")
    func documentsAlone() throws {
        let f = try Self.fixture()
        let sourceBefore = Self.values(f.source)
        let headingBefore = Self.values(f.heading)
        let result = CollectionSameSettingsWrite.apply(from: f.source, to: [f.source, f.heading, f.target, f.alike])
        try f.context.save()
        #expect(result.changed == 1, "only the target had other choices")
        #expect(Set(result.undo.before.keys) == [f.target.id, f.alike.id])
        #expect(Self.values(f.source) == sourceBefore)
        #expect(Self.values(f.heading) == headingBefore, "a heading took a document's settings")
        withExtendedLifetime(f.container) {}
    }

    @Test("Undo writes back each target's own choices, and nothing else")
    func undoWritesBack() throws {
        let f = try Self.fixture()
        let before = Self.values(f.target)
        let result = CollectionSameSettingsWrite.apply(from: f.source, to: [f.target])
        try f.context.save()
        #expect(Self.values(f.target) != before)
        CollectionSameSettingsWrite.undo(result.undo, in: f.collection.documentEntries ?? [])
        try f.context.save()
        #expect(Self.values(f.target) == before)
        withExtendedLifetime(f.container) {}
    }
}
