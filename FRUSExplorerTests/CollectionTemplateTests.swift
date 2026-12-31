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

// MARK: - CollectionTemplateTests (L47)

/// Save as Template's record (L47; the Collections design's candidate 2, decisions 164 and 195): `CollectionTemplate`
/// stores step 1's seven under a name and gives them back; choosing one writes them as one of the six's are written;
/// copies under one id are read once, renamed and deleted together, and the launch's cleanup leaves them, as #1791
/// ruled for notes (the design's §7.6); the research export's version 8 carries it and Import from JSON gives it back;
/// and a collection file carries the settings and not the template. The rules over values are
/// `CollectionSavedTemplateRulesTests`'.
///
/// Version history:
///   1.0 — L47: initial implementation
@Suite("Save as Template: the record", .serialized)
@MainActor
struct CollectionTemplateTests {

    /// *Full text as printed* with research notes on: no template of the six's seven.
    static let edited = CollectionDocumentSettings(opening: .volumeHeading, bodyDepth: .full, footnotes: true,
                                                   sourceNote: true, notes: true, highlights: false, headnotes: false)

    @Test("A template stores the seven it is given and gives them back, an author's title read as the citation")
    func storesTheSeven() throws {
        let template = CollectionTemplate(name: "Course reader", documents: Self.edited)
        #expect(template.documents == Self.edited)
        #expect(template.opening == "volumeHeading" && template.bodyDepth == "full")
        #expect(template.savedTemplate.name == "Course reader" && template.savedTemplate.documents == Self.edited)
        #expect(template.createdAt != nil && template.lastModified == template.createdAt)
        var titled = CollectionPreset.citationsWithNotes.documents
        titled.opening = .title
        template.documents = titled
        #expect(template.opening == "citation")
        #expect(template.documents.opening == .citation && template.documents.bodyDepth == .index)
    }

    @Test("Choosing a saved template writes its seven to a collection, which then has it in force")
    func choosingWritesTheSeven() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = Collection(name: "L47 Choose")
        context.insert(collection)
        let template = CollectionTemplate(name: "Course reader", documents: Self.edited)
        context.insert(template)
        try context.save()
        #expect(CollectionSavedTemplates.inForce(collection.documentSettings, among: [template.savedTemplate]).isEmpty)

        collection.applyDocuments(template.documents)
        try context.save()
        #expect(collection.documentSettings == Self.edited)
        #expect(CollectionSavedTemplates.inForce(collection.documentSettings, among: [template.savedTemplate])
                    .map(\.id) == [template.id])
        #expect(CollectionSavedTemplates.summary(of: collection.documentSettings, saved: [template.savedTemplate])
                    == "Course reader")
        // A collection keeps what a template wrote: deleting the template changes nothing in it.
        CollectionTemplate.delete(template.id, in: context)
        try context.save()
        #expect(collection.documentSettings == Self.edited)
        withExtendedLifetime(container) {}
    }

    @Test("Copies under one id are listed once, renamed and deleted together, and the launch's cleanup leaves them")
    func copiesUnderOneId() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let first = CollectionTemplate(name: "Course reader", documents: Self.edited)
        let copy = CollectionTemplate(name: "Course reader (iPad)", documents: Self.edited)
        copy.id = first.id
        copy.lastModified = (first.lastModified ?? .now).addingTimeInterval(60)
        context.insert(first)
        context.insert(copy)
        try context.save()

        // #1791's rule for authored content: the cleanup deletes no copy of a template.
        DuplicateRecordCleanup.run(context: context)
        let stored = try context.fetch(FetchDescriptor<CollectionTemplate>())
        #expect(stored.count == 2, "the cleanup deleted a copy of a saved template")

        // Step 1 and the export read one copy: the one last changed.
        let listed = CollectionTemplate.oneCopyEach(stored)
        #expect(listed.count == 1 && listed.first?.name == "Course reader (iPad)")

        CollectionTemplate.rename(first.id, to: "Seminar reader", in: context)
        try context.save()
        #expect(try context.fetch(FetchDescriptor<CollectionTemplate>()).map(\.name) == ["Seminar reader",
                                                                                         "Seminar reader"])
        CollectionTemplate.delete(first.id, in: context)
        try context.save()
        #expect(try context.fetchCount(FetchDescriptor<CollectionTemplate>()) == 0)
        withExtendedLifetime(container) {}
    }

    @Test("The research export writes one record of each, counted in Contents, and Import from JSON gives it back")
    func theResearchExportCarriesIt() async throws {
        let library = try ModelContainer.makeTestContainer()
        let context = library.mainContext
        let template = CollectionTemplate(name: "Course reader", documents: Self.edited)
        let copy = CollectionTemplate(name: "Course reader", documents: Self.edited)
        copy.id = template.id
        context.insert(template)
        context.insert(copy)
        try context.save()

        let envelope = try ResearchDataExporter.makeEnvelope(modelContext: ModelContext(library),
                                                             includeGeneratedSummaries: false)
        #expect(envelope.formatVersion == ResearchDataEnvelope.currentFormatVersion)
        let record = try #require(envelope.collectionTemplates.first)
        #expect(envelope.collectionTemplates.count == 1, "the export wrote a copy twice")
        #expect(record.id == template.id && record.name == "Course reader")
        #expect(record.savedTemplate.documents == Self.edited)
        #expect(ResearchDataExporter.inventoryCounts(modelContext: context).collectionTemplates == 1)

        let file = try ResearchImportFile(data: try ResearchDataExporter.exportJSONData(envelope))
        let empty = try ModelContainer.makeTestContainer()
        let outcome = try await ResearchDataImporter.importFile(file, mainContext: empty.mainContext, pipeline: nil,
                                                                settingsSync: nil,
                                                                batchSize: ResearchDataImporter.batchSize,
                                                                progress: { _, _ in })
        #expect(outcome.added == 1)
        let imported = try #require(try ModelContext(empty).fetch(FetchDescriptor<CollectionTemplate>()).first)
        // The record as the file carries it: the file writes its dates to the second (ISO 8601), where the record in
        // memory keeps the fractions `Date.now` gave it, so the import is held to the file's copy.
        let filed = try #require(file.envelope.collectionTemplates.first)
        #expect(CollectionTemplateExport(imported) == filed)
        var withoutDates = record
        withoutDates.createdAt = filed.createdAt
        withoutDates.lastModified = filed.lastModified
        #expect(filed == withoutDates, "the file lost a field of the template other than its dates' fractions")
        withExtendedLifetime(library) {}
        withExtendedLifetime(empty) {}
    }

    @Test("A collection file carries the settings a template wrote, and not the template")
    func aCollectionFileCarriesTheSettings() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = Collection(name: "L47 File")
        context.insert(collection)
        let template = CollectionTemplate(name: "A name only this library knows", documents: Self.edited)
        context.insert(template)
        collection.applyDocuments(template.documents)
        try context.save()

        let file = NativeCollectionSerializer.makeFile(from: collection, includeNotes: false) { _ in [] }
        let text = try #require(String(data: try NativeCollectionSerializer.encode(file), encoding: .utf8))
        #expect(!text.contains("A name only this library knows") && !text.contains(template.id.uuidString),
                "the collection file names the template")
        let opened = NativeCollectionSerializer.apply(try NativeCollectionSerializer.decode(Data(text.utf8)),
                                                      into: context)
        try context.save()
        #expect(opened.documentSettings == Self.edited)
        withExtendedLifetime(container) {}
    }
}
