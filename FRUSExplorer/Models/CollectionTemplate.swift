// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData

// MARK: - CollectionTemplate

/// A template the reader saved with **Save as Template…** (L47; the Collections design's candidate 2, decision 164):
/// step 1's seven settings under a name (C2-4, decision 195), listed in step 1 after the six for every collection.
///
/// ## Why it is a record type of its own
/// It is authored content, kept for other collections, so it belongs to no collection (the design's §8.1, item 2). A
/// collection stores what a template writes and never which template wrote it (§4.3), so renaming or deleting one
/// leaves every collection as it is, and a collection file carries the settings and not the template. The rules that
/// read it, its order, which are in force and when a save is refused, are FRUSCoreKit's (`CollectionSavedTemplates`),
/// over ``savedTemplate``.
///
/// ## Its fields
/// Each of the seven is stored as the collection stores it, under the name a template's value gives it
/// (`CollectionDocumentSettings`), and each is written by every save, with a default, so the first template a
/// Development build saves makes every field in CloudKit (a `nil` makes none, `CloudKitSchemaInventory`). The footnote
/// pair is the two flags a collection reads (`effectiveIncludeFootnotes`, `effectiveIncludeSourceNote`), never the
/// legacy `footnoteStyle`.
///
/// ## Copies under one id
/// A record type that syncs can arrive twice under one id (`DuplicateRecordCleanup`'s *Why duplicates exist*). This one
/// is authored content, so the cleanup leaves its copies alone, as #1791 ruled for notes and the design's §7.6 for any
/// new type of authored content: what lists templates takes one copy of each id (``oneCopyEach(_:)``), a rename writes
/// every copy, and a delete removes every copy (``copies(of:in:)``).
///
/// Enrolled in `frusModelTypes` (**a new CloudKit record type: deploy the schema to Production before shipping**; R11's
/// one promotion, with L43's and L48's fields).
///
/// Version history:
///   1.0 — L47: initial implementation
@Model final class CollectionTemplate {

    // MARK: - Identity

    var id: UUID = UUID()

    /// The name the reader gave it. Not unique: two devices can save two of one name, as working corpora can.
    var name: String = ""

    // MARK: - Step 1's seven (decision 195)

    /// Which line leads a document with no title of the author's: a `CollectionDocumentPlan.Opening` raw value,
    /// `volumeHeading` or `citation`.
    var opening: String = "volumeHeading"
    /// A `CollectionBodyDepth` raw value.
    var bodyDepth: String = "full"
    /// Whether the volume's footnotes print.
    var includeFootnotes: Bool = true
    /// Whether each document's archival source note prints.
    var includeSourceNote: Bool = false
    /// Whether the researcher's notes print.
    var includeNotes: Bool = true
    /// Whether the researcher's highlights are drawn in the text.
    var applyHighlights: Bool = false
    /// Whether a document prints its headnote by default.
    var includeHeadnotes: Bool = false

    // MARK: - Bookkeeping

    /// Creation timestamp; optional for CloudKit schema compatibility.
    var createdAt: Date?
    /// Last save or rename; optional for CloudKit schema compatibility.
    var lastModified: Date?

    // MARK: - Init

    /// A template of `documents` under `name`.
    ///
    /// - Parameters:
    ///   - name: Its name, as the reader typed it, trimmed.
    ///   - documents: The seven settings it writes.
    init(name: String, documents: CollectionDocumentSettings) {
        self.id = UUID()
        self.name = name
        self.opening = Self.openingValue(documents.opening)
        self.bodyDepth = documents.bodyDepth.rawValue
        self.includeFootnotes = documents.footnotes
        self.includeSourceNote = documents.sourceNote
        self.includeNotes = documents.notes
        self.applyHighlights = documents.highlights
        self.includeHeadnotes = documents.headnotes
        let now = Date.now
        createdAt = now
        lastModified = now
    }

    /// The stored opening for a template's: the volume's heading, or the citation, which a title of the author's reads
    /// as, since a collection never sets the title's.
    static func openingValue(_ opening: CollectionDocumentPlan.Opening) -> String {
        (opening == .volumeHeading ? CollectionDocumentPlan.Opening.volumeHeading
                                   : CollectionDocumentPlan.Opening.citation).rawValue
    }

    // MARK: - Its values

    /// The seven settings it writes. Setting it stores each and stamps the record.
    var documents: CollectionDocumentSettings {
        get {
            CollectionDocumentSettings(
                opening: opening == CollectionDocumentPlan.Opening.volumeHeading.rawValue ? .volumeHeading : .citation,
                bodyDepth: CollectionBodyDepth(rawValue: bodyDepth) ?? .full,
                footnotes: includeFootnotes, sourceNote: includeSourceNote, notes: includeNotes,
                highlights: applyHighlights, headnotes: includeHeadnotes)
        }
        set {
            opening = Self.openingValue(newValue.opening)
            bodyDepth = newValue.bodyDepth.rawValue
            includeFootnotes = newValue.footnotes
            includeSourceNote = newValue.sourceNote
            includeNotes = newValue.notes
            applyHighlights = newValue.highlights
            includeHeadnotes = newValue.headnotes
            lastModified = .now
        }
    }

    /// The template's values, which FRUSCoreKit's rules read (`CollectionSavedTemplates`).
    var savedTemplate: CollectionSavedTemplate {
        CollectionSavedTemplate(id: id, name: name, documents: documents, lastModified: lastModified)
    }

    // MARK: - Copies under one id (#1791)

    /// `templates` with one copy of each id, the copy last changed (`DuplicateCopies`), in the order their ids first
    /// appear: what step 1 lists and what the research data export writes.
    static func oneCopyEach(_ templates: [CollectionTemplate]) -> [CollectionTemplate] {
        DuplicateCopies.oneEach(templates, id: \.id, lastModified: \.lastModified)
    }

    /// Every copy the store holds of the template with `id`: what a rename writes and a delete removes.
    static func copies(of id: UUID, in context: ModelContext) -> [CollectionTemplate] {
        (try? context.fetch(FetchDescriptor<CollectionTemplate>(predicate: #Predicate { $0.id == id }))) ?? []
    }

    /// Renames every copy of the template with `id` to `name`, stamping each.
    static func rename(_ id: UUID, to name: String, in context: ModelContext) {
        for copy in copies(of: id, in: context) {
            copy.name = name
            copy.lastModified = .now
        }
    }

    /// Deletes every copy of the template with `id`. Collections keep what any of them wrote.
    static func delete(_ id: UUID, in context: ModelContext) {
        for copy in copies(of: id, in: context) { context.delete(copy) }
    }
}
