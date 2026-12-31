// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData
import SQLite3

// The envelope, its records and their tolerant decoder (`ResearchDataEnvelope` and the
// `…Export` records), the format version and the encoder's settings are FRUSCoreKit's
// (`FRUSCoreKit/Export/ResearchDataEnvelope.swift`), as is the Markdown note file
// (`ResearchNoteMarkdownExport`, `FRUSCoreKit/Export/ResearchNoteMarkdownExport.swift`), moved there
// unchanged so FRUS Explorer Light, the web edition, reads and writes this file. What reads
// SwiftData, `ResearchDataExporter` below, stays here.

// MARK: - ResearchDataExporter

/// Builds and serializes a `ResearchDataEnvelope` from the user's SwiftData store,
/// and renders per-note Markdown files for interop with Obsidian-style tools.
///
/// Entry point: `DataExportSections`, the **Contents** and export rows at the top of
/// Settings ▸ System ▸ **Data & Recovery** (`DataRecoveryView`). One declaration on both
/// platforms — the separate macOS `SettingsDataPane` this comment used to name was folded into
/// `DataRecoveryView` by S-4b and no longer exists.
///
/// Version history:
///   1.0 — Session 154: initial implementation
///   1.1 — Wave R-5: the envelope carries the research trail, and the stale `SettingsDataPane`
///          entry point above was corrected
///   1.2 — #1491: a note's Markdown citation cites the number through `CitableDocumentNumber`
///   1.3 — FRUS Explorer Light: the envelope, its records, the format version, the encoder's
///          settings and the Markdown note file moved to FRUSCoreKit, unchanged; the version and
///          `exportJSONData(_:)` forward to it, and a note's file is rendered there
///   1.4 — FRUS Explorer Light: format version 7 — `makeEnvelope` writes the eight model types 6
///          left out and the fields 6 dropped from the types it carried; `inventoryCounts`
///          counts the eight for **Contents**
///   1.5 — #1791: `makeEnvelope` writes each record once, however many copies of it are stored, a
///          collection and an archive visit plan with every copy's children; the Markdown export
///          and the method appendix likewise; `trailCounts` and `inventoryCounts` count distinct ids
///   1.6 — 2026-10-27 (FRUS Explorer Light, S18b): a collection and its entries map to their records through
///          `CollectionExport.init(_:entries:)` and `CollectionEntryExport.init(_:)`, which FRUSCoreKit's
///          collection code reads the same values through; the records written are unchanged
///   1.7 — #1915 (L24): every other type maps to its record through an initialiser of its own
///          ("The records the models map to"), which Import from JSON reads a library's copy
///          through too; the records written are unchanged
///   1.8 — L43: format version 8, the collections' own facts, an entry's date line, a section's headnote default and
///          a headnote's writer; a collection's headnote drafts written whatever `includeGeneratedSummaries` says (J45)
///   1.9 — L47: the templates the reader saved (`collectionTemplates`, version 8), one copy of each, oldest first,
///          with their count in **Contents**
///   2.0 — 2026-12-31 (row L195, the owner's answer 1038): `appendixFiles(of:)`, the query log's two files, whose CSV begins with
///          the mark that Excel needs
///   2.1 — 2026-12-31 (row L207): the names of the highlight colors, with the synced preferences (version 9)
@MainActor
enum ResearchDataExporter {

    /// Current `ResearchDataEnvelope.formatVersion`: FRUSCoreKit's
    /// `ResearchDataEnvelope.currentFormatVersion`, declared beside the envelope with the reason
    /// for each bump. Bump it there.
    static let currentFormatVersion = ResearchDataEnvelope.currentFormatVersion

    /// Builds an envelope from the current contents of `modelContext`.
    ///
    /// - Parameters:
    ///   - modelContext: The SwiftData context to read from.
    ///   - includeGeneratedSummaries: When `true`, populates `summaries` from
    ///     all `GeneratedSummary` records; when `false`, from the collections' headnote drafts alone (L43, J45).
    ///   - activeProjectId: The active project (#377 Phase 4), recorded in the envelope header as
    ///     the project this backup was generated under. `nil` (Global Context) → no header project.
    static func makeEnvelope(
        modelContext: ModelContext,
        includeGeneratedSummaries: Bool,
        activeProjectId: UUID? = nil
    ) throws -> ResearchDataEnvelope {
        // Each record once (#1791). A record can be stored as several copies under one id, which
        // `DuplicateCopies` explains and every list reads once, so the file writes one of each: the
        // one last modified, for a type that records it, and otherwise the first in the fetch's
        // order. A collection and an archive visit plan carry the children of every copy, one of
        // each, as `DuplicateRecordCleanup` leaves them when it collapses the copies. Synced
        // preferences have no id and are written whole, as before.
        let notes = ResearchNote.oneCopyEach(try modelContext.fetch(FetchDescriptor<ResearchNote>()))
        let tags = DuplicateCopies.oneEach(try modelContext.fetch(FetchDescriptor<UserTag>()),
                                           id: \.id, lastModified: \.lastModified)
        let tagAssignments = DuplicateCopies.oneEach(
            try modelContext.fetch(FetchDescriptor<DocumentTagAssignment>()), id: \.id)
        let highlights = DuplicateCopies.oneEach(
            try modelContext.fetch(FetchDescriptor<DocumentHighlight>()), id: \.id)
        let collectionCopies = try modelContext.fetch(FetchDescriptor<Collection>())
        let collections = DuplicateCopies.oneEach(collectionCopies, id: \.id,
                                                  lastModified: \.lastModified)
        let entriesByCollection = Dictionary(grouping: collectionCopies, by: \.id).mapValues { copies in
            DuplicateCopies.oneEach(copies.flatMap { $0.documentEntries ?? [] }, id: \.id,
                                    lastModified: \.lastModified)
        }
        let prompts = DuplicateCopies.oneEach(
            try modelContext.fetch(FetchDescriptor<SummarizationPrompt>()), id: \.id,
            lastModified: \.lastModified)
        let projects = DuplicateCopies.oneEach(try modelContext.fetch(FetchDescriptor<Project>()),
                                               id: \.id, lastModified: \.lastModified)
        // A collection's headnote drafts travel whatever the switch says (format version 8; the third review's J45):
        // a draft is the author's own headnote, and a restore from a file made with the switch off lost every one.
        // The switch governs the AI's summaries of documents alone.
        let storedSummaries = try modelContext.fetch(FetchDescriptor<GeneratedSummary>())
        let summaries = DuplicateCopies.oneEach(
            includeGeneratedSummaries ? storedSummaries : storedSummaries.filter(\.isHeadnoteDraft),
            id: \.id, lastModified: \.lastModified)

        // The research trail (Wave R-5). Unconditional — see `ResearchDataEnvelope`'s note on D5.
        // Sorted oldest-first in the fetch rather than after the fact: an appendix is read forward
        // in time, and sorting in the descriptor also makes the file deterministic, which raw
        // fetch order (which CloudKit can reorder between runs) is not. Rows with a `nil`
        // timestamp — possible only via the optional-for-CloudKit columns — sort to the front.
        // A trail row's copies record one event, so the first copy stands for it.
        let readingHistory = DuplicateCopies.oneEach(try modelContext.fetch(
            FetchDescriptor<ReadingHistoryEntry>(sortBy: [SortDescriptor(\.accessedAt)])), id: \.id)
        let searchHistory = DuplicateCopies.oneEach(try modelContext.fetch(
            FetchDescriptor<SearchHistoryEntry>(sortBy: [SortDescriptor(\.executedAt)])), id: \.id)
        let exportHistory = DuplicateCopies.oneEach(try modelContext.fetch(
            FetchDescriptor<ExportHistoryEntry>(sortBy: [SortDescriptor(\.exportedAt)])), id: \.id)

        // Archive visits (format version 6). Sorted by name-then-id so the file is
        // deterministic, like the trail fetches above.
        let archiveVisitCopies = try modelContext.fetch(
            FetchDescriptor<ArchiveVisitPlan>(sortBy: [SortDescriptor(\.name),
                                                       SortDescriptor(\.createdAt)]))
        let archiveVisits = DuplicateCopies.oneEach(archiveVisitCopies, id: \.id,
                                                    lastModified: \.lastModified)
        let archiveVisitCopiesById = Dictionary(grouping: archiveVisitCopies, by: \.id)
        let documentsByVisit = archiveVisitCopiesById.mapValues { copies in
            DuplicateCopies.oneEach(copies.flatMap { $0.documents ?? [] }, id: \.id,
                                    lastModified: \.lastModified)
        }
        let targetsByVisit = archiveVisitCopiesById.mapValues { copies in
            DuplicateCopies.oneEach(copies.flatMap { $0.targets ?? [] }, id: \.id,
                                    lastModified: \.lastModified)
        }

        // Format version 7: the eight model types 6 left out, each oldest first by when it was
        // made, like the fetches above. Synced preferences oldest first too, which puts the record
        // the app reads (the earliest-created, `SettingsSyncCoordinator`) first.
        let savedSearches = SavedSearch.oneCopyEach(try modelContext.fetch(
            FetchDescriptor<SavedSearch>(sortBy: [SortDescriptor(\.createdAt)])))
        let workingCorpora = DuplicateCopies.oneEach(try modelContext.fetch(
            FetchDescriptor<WorkingCorpus>(sortBy: [SortDescriptor(\.createdAt)])), id: \.id,
            lastModified: \.lastModified)
        let customVolumeScopes = DuplicateCopies.oneEach(try modelContext.fetch(
            FetchDescriptor<CustomVolumeScope>(sortBy: [SortDescriptor(\.createdAt)])), id: \.id,
            lastModified: \.lastModified)
        let classificationOverrides = DuplicateCopies.oneEach(try modelContext.fetch(
            FetchDescriptor<DocumentClassificationOverride>(sortBy: [SortDescriptor(\.createdAt)])),
            id: \.id)
        let personClusterOverrides = DuplicateCopies.oneEach(try modelContext.fetch(
            FetchDescriptor<PersonClusterOverride>(sortBy: [SortDescriptor(\.createdAt)])), id: \.id)
        let annotationReviews = DuplicateCopies.oneEach(try modelContext.fetch(
            FetchDescriptor<AnnotationReview>(sortBy: [SortDescriptor(\.reviewedAt)])), id: \.id)
        let projectLeads = DuplicateCopies.oneEach(try modelContext.fetch(
            FetchDescriptor<ProjectLeadEntry>(sortBy: [SortDescriptor(\.firstSurfacedAt)])), id: \.id,
            lastModified: { $0.lastComputedAt })
        let syncedPreferences = try modelContext.fetch(
            FetchDescriptor<SyncedPreferences>(sortBy: [SortDescriptor(\.createdAt)]))
        // Format version 8 (L47): the templates the reader saved, one copy of each (#1791), oldest first.
        let collectionTemplates = CollectionTemplate.oneCopyEach(try modelContext.fetch(
            FetchDescriptor<CollectionTemplate>(sortBy: [SortDescriptor(\.createdAt)])))

        let highlightsByNoteId = Dictionary(grouping: highlights, by: \.noteId)

        // The active project's header pointer (#377 Phase 4) — resolved against the already-fetched
        // `projects`, so no extra fetch. `nil` id or no match → no header project.
        let activeProject = activeProjectId.flatMap { id in projects.first { $0.id == id } }

        return ResearchDataEnvelope(
            formatVersion: currentFormatVersion,
            exportedAt: .now,
            exportedForProjectName: activeProject?.name,
            exportedForProjectResearchQuestion: activeProject?.researchQuestion,
            // Each record as the importer reads the library's copy of it too (#1915, L24): one
            // mapping per type, in "The records the models map to" below.
            notes: notes.map { note in
                ResearchNoteExport(note, linkedHighlightIds: (highlightsByNoteId[note.id] ?? []).map(\.id))
            },
            tags: tags.map(UserTagExport.init),
            tagAssignments: tagAssignments.map(DocumentTagAssignmentExport.init),
            highlights: highlights.map(DocumentHighlightExport.init),
            collections: collections.map { collection in
                // Format version 7: the whole collection and the whole of each entry, as stored
                // (`CollectionExport.init(_:entries:)` and `CollectionEntryExport.init(_:)`, which
                // FRUSCoreKit's collection code reads the same values through).
                CollectionExport(collection, entries: (entriesByCollection[collection.id] ?? [])
                    .sorted { $0.sortOrder < $1.sortOrder }
                    .map(CollectionEntryExport.init))
            },
            prompts: prompts.filter { !$0.isStandard }.map(SummarizationPromptExport.init),
            projects: projects.map(ProjectExport.init),
            summaries: summaries.map(GeneratedSummaryExport.init),
            readingHistory: readingHistory.map(ReadingHistoryEntryExport.init),
            searchHistory: searchHistory.map(SearchHistoryEntryExport.init),
            exportHistory: exportHistory.map(ExportHistoryEntryExport.init),
            archiveVisits: archiveVisits.map { plan in
                ArchiveVisitPlanExport(
                    plan,
                    documents: (documentsByVisit[plan.id] ?? [])
                        .sorted { $0.documentKey < $1.documentKey }
                        .map(ArchiveVisitDocumentExport.init),
                    // EVERY stored row, orphans included: whether a key still derives from the
                    // seeds is a render-time question this export deliberately does not ask.
                    targets: (targetsByVisit[plan.id] ?? [])
                        .sorted { $0.targetKey < $1.targetKey }
                        .map(ArchiveVisitTargetExport.init))
            },
            savedSearches: savedSearches.map(SavedSearchExport.init),
            workingCorpora: workingCorpora.map(WorkingCorpusExport.init),
            customVolumeScopes: customVolumeScopes.map(CustomVolumeScopeExport.init),
            classificationOverrides: classificationOverrides.map(DocumentClassificationOverrideExport.init),
            personClusterOverrides: personClusterOverrides.map(PersonClusterOverrideExport.init),
            annotationReviews: annotationReviews.map(AnnotationReviewExport.init),
            projectLeads: projectLeads.map(ProjectLeadEntryExport.init),
            syncedPreferences: syncedPreferences.map(SyncedPreferencesExport.init),
            collectionTemplates: collectionTemplates.map(CollectionTemplateExport.init)
        )
    }

    /// How many rows each trail table holds, for the **Contents** inventory: the distinct ids, which
    /// are the rows the JSON export writes (#1791).
    ///
    /// Three fetches of the ids alone, deliberately not three `@Query` properties. The trail grows
    /// without bound by design (contract D5 — nothing prunes it), and a `@Query` would load every row
    /// of it into the Data & Recovery pane and re-run on each iCloud sync. That is the exact fault
    /// the History window was fixed for; the inventory only ever needed the numbers. Not
    /// `fetchCount`, which counts every stored copy of a row (`DuplicateCopies`).
    ///
    /// - Parameter modelContext: The SwiftData context to read from.
    /// - Returns: The per-table counts, in the order the inventory lists them.
    static func trailCounts(modelContext: ModelContext)
        -> (visits: Int, searches: Int, exports: Int) {
        (
            distinctCount(ReadingHistoryEntry.self, id: \.id, in: modelContext),
            distinctCount(SearchHistoryEntry.self, id: \.id, in: modelContext),
            distinctCount(ExportHistoryEntry.self, id: \.id, in: modelContext)
        )
    }

    /// How many records each of the eight types format version 7 added holds, and the saved templates of version 8
    /// (L47), for the **Contents** inventory: the distinct ids, which are the records the JSON export writes (#1791).
    ///
    /// Fetches of the ids alone, like ``trailCounts(modelContext:)``, and taken in the same pass that
    /// writes the file, so the numbers on screen and the file on offer describe one read. The review
    /// ledger and the Suggested Next leads grow with use, and the inventory only needs the numbers.
    /// Synced preferences have no id; their count is every record, as the file writes them.
    ///
    /// - Parameter modelContext: The SwiftData context to read from.
    /// - Returns: The counts, zero for a type the store cannot count.
    static func inventoryCounts(modelContext: ModelContext) -> InventoryCounts {
        func count<Model: PersistentModel>(_ type: Model.Type, id: KeyPath<Model, UUID>) -> Int {
            distinctCount(type, id: id, in: modelContext)
        }
        return InventoryCounts(
            savedSearches: count(SavedSearch.self, id: \.id),
            workingCorpora: count(WorkingCorpus.self, id: \.id),
            volumeScopes: count(CustomVolumeScope.self, id: \.id),
            classificationCorrections: count(DocumentClassificationOverride.self, id: \.id),
            personCorrections: count(PersonClusterOverride.self, id: \.id),
            reviewedChanges: count(AnnotationReview.self, id: \.id),
            suggestedLeads: count(ProjectLeadEntry.self, id: \.id),
            syncedSettings: (try? modelContext.fetchCount(FetchDescriptor<SyncedPreferences>())) ?? 0,
            collectionTemplates: count(CollectionTemplate.self, id: \.id))
    }

    /// How many distinct ids `type` holds, reading the ids alone: the records the JSON export writes,
    /// where `fetchCount` would count every stored copy (#1791).
    ///
    /// - Parameters:
    ///   - type: The model type to count.
    ///   - id: Its identity.
    ///   - modelContext: The SwiftData context to read from.
    /// - Returns: The count, zero when the store cannot be read.
    private static func distinctCount<Model: PersistentModel>(
        _ type: Model.Type, id: KeyPath<Model, UUID>, in modelContext: ModelContext
    ) -> Int {
        var descriptor = FetchDescriptor<Model>()
        descriptor.propertiesToFetch = [id]
        guard let records = try? modelContext.fetch(descriptor) else { return 0 }
        return DuplicateCopies.count(records) { $0[keyPath: id] }
    }

    /// The counts ``inventoryCounts(modelContext:)`` returns, one for each of the **Contents** rows
    /// format version 7 added, and the saved templates' row of version 8 (L47).
    struct InventoryCounts: Equatable {
        var savedSearches = 0
        var workingCorpora = 0
        var volumeScopes = 0
        var classificationCorrections = 0
        var personCorrections = 0
        var reviewedChanges = 0
        var suggestedLeads = 0
        var syncedSettings = 0
        /// The templates the reader saved (L47).
        var collectionTemplates = 0
    }

    /// Builds the query-log method appendix from the stored trail (M-2).
    ///
    /// Fetched here rather than through a `@Query` for the reason `DataExportSections` gives about
    /// the trail counts: the table grows without bound by design, so it is read in the same pass
    /// that writes the file and not held on a Settings screen.
    ///
    /// - Parameters:
    ///   - modelContext: the context to read from.
    ///   - activeProjectId: the project heading the appendix, or `nil` in global context.
    ///   - generatedAt: the export timestamp.
    /// - Returns: the appendix, or one with no rows if the fetch fails — an empty appendix says
    ///   "no searches recorded", which is a true statement about a trail nothing could be read from.
    static func methodAppendix(modelContext: ModelContext,
                               activeProjectId: UUID?,
                               generatedAt: Date = Date()) -> QueryMethodAppendix {
        // One row per recorded search, not per stored copy of one (#1791).
        let searches = DuplicateCopies.oneEach(
            (try? modelContext.fetch(FetchDescriptor<SearchHistoryEntry>())) ?? [], id: \.id)
        let corpora = (try? modelContext.fetch(FetchDescriptor<WorkingCorpus>())) ?? []
        let project = activeProjectId.flatMap { id in
            (try? modelContext.fetch(FetchDescriptor<Project>()))?.first { $0.id == id }
        }
        return QueryMethodAppendix.make(
            searches: searches,
            corpusNames: Dictionary(corpora.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first }),
            projectName: project?.name,
            researchQuestion: project?.researchQuestion,
            generatedAt: generatedAt,
            corpusCoverage: coverage(of: corpora, searchedBy: searches,
                                     project: activeProjectId, in: modelContext)
        )
    }

    /// The query log's two files, each under its name.
    ///
    /// The CSV begins with the mark that Excel needs to read it as UTF-8 (`ChartInspectorData.csvFile(_:)`, row L195, the owner's
    /// answer 1038). Markdown is read as UTF-8 without one.
    ///
    /// - Parameter appendix: The log.
    /// - Returns: The Markdown and the CSV.
    static func appendixFiles(of appendix: QueryMethodAppendix) -> [(name: String, data: Data)] {
        [("frus-query-log.md", Data(appendix.markdown.utf8)), ("frus-query-log.csv", ChartInspectorData.csvFile(appendix.csv))]
    }

    /// How much of each **searched** corpus the project examined (W-13 session 2).
    ///
    /// ## Why the corpora are chosen this way
    /// A `WorkingCorpus` carries no project identifier — there is no such thing in this schema as
    /// "this project's corpora", and inventing one for an export would be inventing a fact. What
    /// does exist is `SearchHistoryEntry.appliedCorpusId`: the only record in the app where a
    /// corpus id and a project id sit together. So the universe is *the corpora this log searched
    /// inside*, which is also exactly the bridge the appendix was missing — from what was searched
    /// to what was examined.
    ///
    /// Every searched corpus is measured here, not only the active project's, because
    /// ``QueryMethodAppendix/scoped(toProject:)`` narrows both the rows and this table together.
    /// Measuring the union costs one extra `partition` per corpus over an already-gathered key set.
    ///
    /// ## Gathered once
    /// The three engagement gathers each read every note, visit and collection on the device.
    /// Running them per corpus would repeat that per corpus, so they run once and every corpus is
    /// partitioned against the same sets — which also guarantees the rows cannot disagree.
    ///
    /// - Parameters:
    ///   - corpora: every working corpus on the device.
    ///   - searches: the recorded searches, unscoped.
    ///   - projectId: the project whose engagement counts, or `nil` for the whole device.
    ///   - modelContext: the context to read from.
    /// - Returns: one row per searched corpus, or `[]` when no search named one.
    private static func coverage(of corpora: [WorkingCorpus],
                                 searchedBy searches: [SearchHistoryEntry],
                                 project projectId: UUID?,
                                 in modelContext: ModelContext) -> [QueryMethodAppendix.CorpusCoverage] {
        // **The project's own searches, not every search on the device.** The Settings route
        // exports the whole trail while naming the active project in its header, so taking the
        // corpora from all rows would list one another project searched and report THIS project's
        // engagement against it — a fraction whose numerator and denominator describe different
        // populations, and which would read as a real zero. Narrowing here keeps every coverage
        // line about one population; `applicableCoverage` then drops any the rows do not mention.
        let searched = Set(searches
            .filter { projectId == nil || $0.projectId == projectId }
            .compactMap(\.appliedCorpusId))
        let measurable = corpora.filter { searched.contains($0.id) }
        guard !measurable.isEmpty else { return [] }
        let keys = DocumentEngagementService.gather(forProject: projectId, in: modelContext)
        let isOpenedComplete = AppState.isResearchLoggingEnabled
        return measurable.map { corpus in
            QueryMethodAppendix.CorpusCoverage(
                corpusId: corpus.id,
                corpusName: corpus.name,
                coverage: DocumentEngagementService.partition(corpusKeys: corpus.documentKeys,
                                                              keys: keys,
                                                              isOpenedComplete: isOpenedComplete),
                truncation: corpus.truncationAtCapture,
                isMeaningCapture: corpus.isMeaningCapture,
                isDerived: corpus.isDerived)
        }
    }

    /// The method-appendix lines for a collection export, or `[]` (M-2).
    ///
    /// One helper rather than the same six lines at each construction site: the export sheet and
    /// the live preview must agree, or the researcher approves a preview that is not what ships.
    ///
    /// Returns early when the collection has not opted in, so a collection that never enables the
    /// appendix pays no fetch — the trail table grows without bound and this runs on every preview
    /// keystroke.
    ///
    /// - Parameters:
    ///   - enabled: `Collection.includeMethodAppendix`.
    ///   - modelContext: the context to read the trail from.
    ///   - activeProject: the project the export is generated under. `nil` narrows to nothing —
    ///     see ``QueryMethodAppendix/scoped(toProject:)``.
    @MainActor
    static func collectionMethodAppendixLines(enabled: Bool,
                                              modelContext: ModelContext,
                                              activeProject: Project?) -> [String] {
        guard enabled else { return [] }
        let appendix = methodAppendix(modelContext: modelContext,
                                      activeProjectId: activeProject?.id)
            .scoped(toProject: activeProject?.id)
        return CollectionExportMetadata.methodAppendix(enabled: true, appendix: appendix)
    }

    /// Serializes an envelope as pretty-printed, key-sorted JSON with ISO-8601 dates, with
    /// FRUSCoreKit's `ResearchDataEnvelope.makeEncoder()`.
    static func exportJSONData(_ envelope: ResearchDataEnvelope) throws -> Data {
        try envelope.jsonData()
    }

    /// Renders one Markdown file per note, with YAML front matter containing the
    /// document citation, canonical `history.state.gov` URL, and tag names.
    ///
    /// Citations are looked up via `appState.indexingPipeline` and
    /// `appState.manifestStore`; a note's front matter omits `citation` if the
    /// source volume hasn't been indexed.
    static func markdownExports(
        notes: [ResearchNote],
        tags: [UserTag],
        appState: AppState
    ) async -> [ResearchNoteMarkdownExport] {
        // uniquingKeysWith: CloudKit sync can transiently surface duplicate ids;
        // uniqueKeysWithValues would crash on them.
        let tagNamesById = Dictionary(tags.map { ($0.id, $0.name) },
                                      uniquingKeysWith: { first, _ in first })
        var results: [ResearchNoteMarkdownExport] = []
        results.reserveCapacity(notes.count)
        // One file per note, not per stored copy of one (#1791).
        for note in ResearchNote.oneCopyEach(notes) {
            let citation = await citation(forVolumeId: note.volumeId, documentId: note.documentId, appState: appState)
            results.append(markdownExport(for: note, citation: citation, tagNamesById: tagNamesById))
        }
        return results
    }

    /// Looks up a formatted history.state.gov citation for a document, or `nil`
    /// if the volume isn't indexed or isn't in the manifest.
    private static func citation(forVolumeId volumeId: String, documentId: String, appState: AppState) async -> String? {
        guard let pipeline = appState.indexingPipeline,
              let volumeEntry = appState.manifestStore.entry(forVolumeId: volumeId),
              let documents = await FailureWords.passingOver("Reading a volume to cite a note’s document", { try await pipeline.documents(forVolume: volumeId) }),
              let documentEntry = documents.first(where: { $0.documentId == documentId })
        else { return nil }

        // The number through `CitableDocumentNumber.resolve` (#1491), as every export cites it: a
        // document printed without a number is cited with none, not with the editors' bracketed
        // description as its number.
        return HistoryAtStateCitationFormatter().format(
            document: FRUSDocumentMetadata(citing: documentEntry, printedNumber: documentEntry.documentNumber),
            volume: FRUSVolumeMetadata(volumeEntry)
        )
    }

    /// Builds a single Markdown export for `note`, with FRUSCoreKit's
    /// `ResearchNoteMarkdownExport.render`, which takes the note's values.
    private static func markdownExport(
        for note: ResearchNote,
        citation: String?,
        tagNamesById: [UUID: String]
    ) -> ResearchNoteMarkdownExport {
        ResearchNoteMarkdownExport.render(
            noteId: note.id,
            documentId: note.documentId,
            volumeId: note.volumeId,
            bodyText: note.bodyText,
            userTagIds: note.userTagIds,
            createdAt: note.createdAt,
            lastModified: note.lastModified,
            citation: citation,
            tagNamesById: tagNamesById
        )
    }
}

// MARK: - The records the models map to (#1915, L24)
//
// Each model as the research data export writes it: `ResearchDataExporter.makeEnvelope` maps every
// record through these, and Import from JSON maps the library's copy of a record through the same
// ones before it writes a file's newer copy over it (`ResearchImportPlan.Item.written(over:)`), so a
// field the import keeps is read as the export reads it. A collection and its entries map in
// `Collection.swift` (`CollectionExport.init(_:entries:)`, `CollectionEntryExport.init(_:)`). Until
// L24 these were inline in `makeEnvelope`; the records written are unchanged.

extension ResearchNoteExport {
    /// The note's record, with the highlights that name it (`DocumentHighlight.noteId`), which the
    /// note itself does not store.
    init(_ note: ResearchNote, linkedHighlightIds: [UUID]) {
        self.init(
            id: note.id,
            documentId: note.documentId,
            volumeId: note.volumeId,
            bodyText: note.bodyText,
            projectIds: note.projectIds,
            userTagIds: note.userTagIds,
            selectedSummaryIds: note.selectedSummaryIds,
            linkedHighlightIds: linkedHighlightIds,
            createdAt: note.createdAt,
            lastModified: note.lastModified,
            richText: note.richText
        )
    }
}

extension UserTagExport {
    /// The tag's record.
    init(_ tag: UserTag) {
        self.init(id: tag.id, name: tag.name, createdAt: tag.createdAt, lastModified: tag.lastModified)
    }
}

extension DocumentTagAssignmentExport {
    /// The assignment's record.
    init(_ assignment: DocumentTagAssignment) {
        self.init(
            id: assignment.id,
            volumeId: assignment.volumeId,
            documentId: assignment.documentId,
            tagId: assignment.tagId,
            createdAt: assignment.createdAt
        )
    }
}

extension DocumentHighlightExport {
    /// The highlight's record.
    init(_ highlight: DocumentHighlight) {
        self.init(
            id: highlight.id,
            volumeId: highlight.volumeId,
            documentId: highlight.documentId,
            startOffset: highlight.startOffset,
            endOffset: highlight.endOffset,
            colorTag: highlight.colorTag,
            noteId: highlight.noteId,
            selectedText: highlight.selectedText,
            renderingVersion: highlight.renderingVersion,
            createdAt: highlight.createdAt
        )
    }
}

extension SummarizationPromptExport {
    /// The prompt's record. The export writes the researcher's own prompts alone.
    init(_ prompt: SummarizationPrompt) {
        self.init(
            id: prompt.id,
            name: prompt.name,
            promptText: prompt.promptText,
            responseFormat: prompt.responseFormat,
            schema: prompt.schema,
            createdAt: prompt.createdAt,
            lastModified: prompt.lastModified
        )
    }
}

extension ProjectExport {
    /// The project's record.
    init(_ project: Project) {
        self.init(
            id: project.id,
            name: project.name,
            researchQuestion: project.researchQuestion,
            defaultDateRangeStart: project.defaultDateRangeStart,
            defaultDateRangeEnd: project.defaultDateRangeEnd,
            defaultSubjectTagIds: project.defaultSubjectTagIds,
            defaultCountryTagIds: project.defaultCountryTagIds,
            createdAt: project.createdAt,
            lastModified: project.lastModified,
            defaultUserTagIds: project.defaultUserTagIds,
            leadAxisWeights: project.leadAxisWeights
        )
    }
}

extension GeneratedSummaryExport {
    /// The summary's record.
    init(_ summary: GeneratedSummary) {
        self.init(
            id: summary.id,
            documentId: summary.documentId,
            volumeId: summary.volumeId,
            promptId: summary.promptId,
            responseText: summary.responseText,
            responseFormat: summary.responseFormat,
            wasChunked: summary.wasChunked,
            projectId: summary.projectId,
            createdAt: summary.createdAt,
            lastModified: summary.lastModified,
            // Coerced, not passed through: a legacy NULL *means* `.aiGenerated` everywhere
            // else in the app, and exporting `null` would tell a reader the provenance was
            // unknown when the app treats it as known. Never write an ambiguity the reader
            // has to resolve with a rule they do not have.
            authorship: summary.authorship ?? .aiGenerated,
            isHeadnoteDraft: summary.isHeadnoteDraft,
            writerName: summary.writerName
        )
    }
}

extension ReadingHistoryEntryExport {
    /// The recorded visit's record.
    init(_ visit: ReadingHistoryEntry) {
        self.init(
            id: visit.id,
            documentId: visit.documentId,
            volumeId: visit.volumeId,
            displayTitle: visit.displayTitle,
            projectId: visit.projectId,
            accessedAt: visit.accessedAt
        )
    }
}

extension SearchHistoryEntryExport {
    /// The recorded search's record.
    init(_ search: SearchHistoryEntry) {
        self.init(
            id: search.id,
            queryText: search.queryText,
            resultCount: search.resultCount,
            projectId: search.projectId,
            executedAt: search.executedAt,
            loadedCount: search.loadedCount,
            matchCount: search.matchCount,
            fetchLimit: search.fetchLimit,
            indexedVolumeCount: search.indexedVolumeCount,
            scopeSignature: search.scopeSignature,
            appliedCorpusId: search.appliedCorpusId,
            renderedExpression: search.renderedExpression
        )
    }
}

extension ExportHistoryEntryExport {
    /// The recorded export's record.
    init(_ export: ExportHistoryEntry) {
        self.init(
            id: export.id,
            format: export.format,
            documentCount: export.documentCount,
            collectionName: export.collectionName,
            projectId: export.projectId,
            exportedAt: export.exportedAt
        )
    }
}

extension ArchiveVisitPlanExport {
    /// The plan's record with `documents` and `targets`, which the plan's own relationships hold.
    init(_ plan: ArchiveVisitPlan, documents: [ArchiveVisitDocumentExport],
         targets: [ArchiveVisitTargetExport]) {
        self.init(
            id: plan.id,
            name: plan.name,
            inquiryText: plan.inquiryText,
            projectIds: plan.projectIds,
            tiers: plan.tiers,
            deliverables: plan.deliverables,
            documents: documents,
            targets: targets,
            createdAt: plan.createdAt,
            lastModified: plan.lastModified
        )
    }
}

extension ArchiveVisitDocumentExport {
    /// The seeded document's record.
    init(_ document: ArchiveVisitDocument) {
        self.init(
            id: document.id,
            documentKey: document.documentKey,
            includeSource: document.includeSource,
            includeExternalRefs: document.includeExternalRefs,
            createdAt: document.createdAt,
            lastModified: document.lastModified
        )
    }
}

extension ArchiveVisitTargetExport {
    /// The stored target's record.
    init(_ target: ArchiveVisitTarget) {
        self.init(
            id: target.id,
            targetKey: target.targetKey,
            tierId: target.tierId,
            included: target.included,
            userNote: target.userNote,
            createdAt: target.createdAt,
            lastModified: target.lastModified
        )
    }
}

extension SavedSearchExport {
    /// A saved search's record (format version 7): the search as the app runs it,
    /// `SavedSearch.searchParameters`, and the run watermark's three values.
    init(_ search: SavedSearch) {
        let freshness = search.freshness
        self.init(
            id: search.id,
            name: search.name,
            parameters: search.searchParameters,
            lastRunAt: freshness?.lastRunAt,
            matchCountAtLastRun: freshness?.matchCountAtLastRun,
            indexedVolumeCountAtLastRun: freshness?.indexedVolumeCountAtLastRun,
            createdAt: search.createdAt,
            lastModified: search.lastModified
        )
    }
}

extension WorkingCorpusExport {
    /// The working corpus's record.
    init(_ corpus: WorkingCorpus) {
        self.init(
            id: corpus.id,
            name: corpus.name,
            documentKeys: corpus.documentKeys,
            capturedAt: corpus.capturedAt,
            sourceQuery: corpus.sourceQuery,
            sourceDescription: corpus.sourceDescription,
            indexedVolumeCountAtCapture: corpus.indexedVolumeCountAtCapture,
            wasTruncatedAtCapture: corpus.wasTruncatedAtCapture,
            totalMatchCountAtCapture: corpus.totalMatchCountAtCapture,
            createdAt: corpus.createdAt,
            lastModified: corpus.lastModified
        )
    }
}

extension CollectionTemplateExport {
    /// The saved template's record (L47): its seven settings as stored.
    init(_ template: CollectionTemplate) {
        self.init(
            id: template.id,
            name: template.name,
            opening: template.opening,
            bodyDepth: template.bodyDepth,
            includeFootnotes: template.includeFootnotes,
            includeSourceNote: template.includeSourceNote,
            includeNotes: template.includeNotes,
            applyHighlights: template.applyHighlights,
            includeHeadnotes: template.includeHeadnotes,
            createdAt: template.createdAt,
            lastModified: template.lastModified
        )
    }
}

extension CustomVolumeScopeExport {
    /// The volume scope's record.
    init(_ scope: CustomVolumeScope) {
        self.init(
            id: scope.id,
            name: scope.name,
            volumeIds: scope.volumeIds,
            createdAt: scope.createdAt,
            lastModified: scope.lastModified
        )
    }
}

extension DocumentClassificationOverrideExport {
    /// The classification correction's record.
    init(_ override: DocumentClassificationOverride) {
        self.init(
            id: override.id,
            volumeId: override.volumeId,
            documentId: override.documentId,
            isEditorialNote: override.isEditorialNote,
            parsedIsEditorialNote: override.parsedIsEditorialNote,
            createdAt: override.createdAt
        )
    }
}

extension PersonClusterOverrideExport {
    /// The person correction's record.
    init(_ override: PersonClusterOverride) {
        self.init(
            id: override.id,
            kind: override.kind,
            volumeIdA: override.volumeIdA,
            refA: override.refA,
            volumeIdB: override.volumeIdB,
            refB: override.refB,
            createdAt: override.createdAt
        )
    }
}

extension AnnotationReviewExport {
    /// The reviewed change's record.
    init(_ review: AnnotationReview) {
        self.init(
            id: review.id,
            annotationType: review.annotationType,
            annotationId: review.annotationId,
            volumeId: review.volumeId,
            documentId: review.documentId,
            contentHash: review.contentHash,
            changeKind: review.changeKind,
            reviewedAt: review.reviewedAt
        )
    }
}

extension ProjectLeadEntryExport {
    /// A Suggested Next lead's record (format version 7).
    ///
    /// A score that is not a finite number is written as 0: `JSONEncoder` refuses NaN and the
    /// infinities, so one such score would fail the whole export, and the score is recomputed
    /// whenever Suggested Next refreshes, where the dismissal and the dates are the researcher's.
    init(_ lead: ProjectLeadEntry) {
        self.init(
            id: lead.id,
            projectId: lead.projectId,
            volumeId: lead.volumeId,
            documentId: lead.documentId,
            aggregateScore: lead.aggregateScore.isFinite ? lead.aggregateScore : 0,
            contributingSeedKeys: lead.contributingSeedKeys,
            header: lead.header,
            documentNumber: lead.documentNumber,
            isEditorialNote: lead.isEditorialNote,
            firstSurfacedAt: lead.firstSurfacedAt,
            lastComputedAt: lead.lastComputedAt,
            dismissed: lead.dismissed
        )
    }
}

extension SyncedPreferencesExport {
    /// The set of synced preferences' record.
    init(_ preferences: SyncedPreferences) {
        self.init(
            createdAt: preferences.createdAt,
            updatedAt: preferences.updatedAt,
            wcMinLength: preferences.wcMinLength,
            wcMinCount: preferences.wcMinCount,
            wcFoldPlurals: preferences.wcFoldPlurals,
            wcFilterMarkings: preferences.wcFilterMarkings,
            wcExcludeBoilerplate: preferences.wcExcludeBoilerplate,
            wcGlobalStopwordsJSON: preferences.wcGlobalStopwordsJSON,
            wcLensStopwordsJSON: preferences.wcLensStopwordsJSON,
            citationStyleRaw: preferences.citationStyleRaw,
            defaultDocumentModeRaw: preferences.defaultDocumentModeRaw,
            researchLoggingEnabled: preferences.researchLoggingEnabled,
            listOrderJSON: preferences.listOrderJSON,
            highlightNamesJSON: preferences.highlightNamesJSON
        )
    }
}

// MARK: - Index database export (W-19 row L-2)

/// Copies the SQLite search index to a destination the reader chooses, optionally without the
/// reader's own writing.
///
/// This is what `Docs/Agentic-Analysis-Guide.md` §2 and §11 teach by hand, made a button. The
/// guide's audience is a researcher pointing an outside AI agent at the index; getting a *correct*
/// copy out of a live WAL database, and deciding what of their own goes with it, are the two things
/// that recipe exists to get right, and both are easy to get wrong by hand.
///
/// Three properties are load-bearing and each one is a documented trap:
///
/// 1. **`sqlite3_backup`, never a file copy.** The database runs in WAL mode, so recent writes may
///    live entirely in the `-wal` sidecar. Copying `frus.db` alone yields a stale or torn database.
///    The backup API reads through an open connection and therefore sees the WAL.
/// 2. **`VACUUM` only when stripping, and always followed by a rebuild of BOTH FTS tables — as
///    insurance, not as a demonstrated repair.** `document_cache` declares
///    `PRIMARY KEY (volume_id, document_id)`, so its rowid is not an `INTEGER PRIMARY KEY` alias
///    and SQLite reserves the right to renumber it on `VACUUM`, while `frus_documents` and
///    `user_content` are FTS5 *external-content* tables keyed on that rowid — so a renumbering
///    would leave every full-text match pointing at the wrong document, at plausible scores, with
///    nothing failing.
///
///    **Measured 2026-08-31, and the measurement is why this comment is hedged:** on this SQLite
///    build `VACUUM` did *not* renumber, even over a table with deleted rows and a rowid gap, and
///    an FTS match resolved correctly afterwards without any rebuild. The rebuild is kept because
///    the guarantee is SQLite's to withdraw and the cost here is one statement on a file the reader
///    is already waiting on — but no test in this suite can prove it necessary, and none pretends
///    to. Do not let a green suite be read as evidence that removing it is safe.
/// 3. **The strip is only an erase because of the `VACUUM`, so everything that held the writing
///    is freed before it.** Nulling the columns removes the words from the live rows and emptying
///    `user_content` removes them from the index — but they remain in pages SQLite has freed and
///    not reused, and a page-level backup copies those faithfully. On the author's own store 56.2%
///    of the file is freelist. `VACUUM` drops every page that is free when it runs, the live
///    index's own among them, and nothing drops a page freed after it. Until 2026-10-27 the strip
///    left `user_content` to the rebuild after the `VACUUM` (note 2), which then freed the pages
///    that held its terms, the stems of the notes' and summaries' words with the documents and
///    positions they were at, and a stripped copy kept them: macOS's SQLite defaults to `FAST`
///    (measured on macOS 27.2, SQLite 3.54.0), which zeroes what it deletes inside a page but
///    writes nothing over a page it frees. So the index is now emptied before the `VACUUM`, and
///    the strip's first statement turns `secure_delete` on, so that SQLite writes zeros over
///    whatever is freed after it as well. Offering a consent checkbox over a file that still
///    contains the text would be worse than offering no checkbox at all.
/// 4. **The copy says what it is.** A bare `.sqlite` cannot be told from any other, and the two
///    facts that decide whether a number from it is usable — which index generation wrote the rows,
///    and whether the reader's own writing is in there — are invisible from inside the file. So the
///    export stamps `research_provenance` with the same facts `ResearchStateRecord` puts on the
///    clipboard. Pairing that clipboard record with the right file was previously the reader's own
///    discipline, which is exactly the kind of step §13 exists to remove.
/// 5. **Four rules stop being remembered and start being structural.** `research_documents`,
///    `research_cross_references` and `research_suppressed_volumes` pre-apply the guide's
///    EXCLUSIONS block and its edition fold. See `installResearchViews`.
/// 6. **The copy is built away from the destination, and only handed over once it is complete
///    (#1538).** The Mac's save panel grants the sandbox ONE path, the file the reader chose.
///    SQLite cannot write a database through that grant alone: its first write transaction creates
///    `<file>-journal` beside the file, which the sandbox refuses ("Operation not permitted"),
///    and SQLite reports that as "unable to open database file". So every export failed on every
///    sandboxed Mac build from build 45 on, and each failure left a 0-byte file where the reader
///    asked for the copy. The tests never saw it: they write into the temporary directory, where
///    a sibling journal is allowed. Now the backup, the strip, the views, the stamp and the
///    verification all run on a file in a staging directory (`stagingDirectory(appropriateFor:)`),
///    and the finished file is moved to the destination last — so nothing appears there unless a
///    whole copy does, and an existing file there is left alone when the copy fails. The copy is
///    switched from the live index's WAL mode to a rollback journal before anything else is
///    written, so it is ONE file: moved alone, a WAL-mode copy does not even open read-only. A
///    file already at the destination is REPLACED in one step (`replaceItemAt`), so a hand-over
///    that fails leaves it as it was — unless the copy was staged on another volume, where no swap
///    is possible (see `handOver`). "Complete" is not "verified": a copy whose verification
///    found problems is still handed over, with the problems in the `Report`, as before #1538.
///    The sandbox itself is in no test; a sandboxed probe running this type's own code is the
///    measurement (`Planning/DEVELOPMENT-PLAN.md`, lane STOR, review round 1).
///
/// Version history:
///   1.0 — W-19 L-2: initial implementation
///   1.1 — W-19 L-8 residue: `research_provenance` stamp and the three `research_*` views
///   1.2 — #1538: built in a staging directory and moved to the destination once complete
///   1.3 — #1538 review: an existing file is replaced in one step; the tests observe every step
///   1.4 — FRUS Explorer Light: the strip's statements moved to FRUSCoreKit
///          (`ResearchDatabaseStrip.steps`), unchanged and in their order; `strip(_:)` runs them
///   1.5 — FRUS Explorer Light: the strip turns `secure_delete` on first and empties your-content
///          index before `VACUUM` (note 3), so a stripped copy's free pages keep no word of the
///          notes and summaries
///   1.6 — 2026-12-29 (row L198, the owner's answer 977): `ExportError` says why the copy failed and what to do, where it
///          gave SQLite's or the system's own words
enum IndexDatabaseExporter {

    /// What an export produced, for the surface to report honestly.
    struct Report: Sendable, Equatable {
        /// Size of the written file in bytes.
        var byteCount: Int64
        /// Whether the reader's own writing was removed.
        var strippedWriting: Bool
        /// Problems the post-export integrity check found. Empty is the expected result; a
        /// non-empty list means the copy is not trustworthy and the surface must say so rather
        /// than presenting a file that looks fine.
        var integrityProblems: [String]
    }

    /// Why an export could not be produced, in a reader's words (row L198, the owner's answer 977). What SQLite or the
    /// system said of it goes in the log, as a code (``FailureWords/note(_:_:)``).
    enum ExportError: ReadableError, Equatable {
        /// The live index could not be opened or read.
        case indexUnreadable
        /// There is no space for the copy on the disk named: the one it was being built on, or moved to.
        case noSpace(disk: String)
        /// The app may not write in the folder named, the one the reader chose.
        case notAllowed(folder: String)
        /// The reader chose to replace a file that Finder has locked.
        case locked(URL)
        /// Anything else. The copy is handed over whole or not at all, so nothing was saved.
        case unfinished

        var errorDescription: String? {
            switch self {
            case .indexUnreadable:
                return String(localized: "export.database.error.source.v2",
                              defaultValue: "The app couldn’t read its search index to copy it. Try again in a moment.")
            case .noSpace(let disk):
                return String(localized: "export.database.error.noSpace %@",
                              defaultValue: "There isn’t enough space on “\(disk)” for the copy. Free up some space there, or choose another folder.")
            case .notAllowed(let folder):
                return SemanticMapPlateScope.insideQuotes(String(format: String(
                    localized: "failure.save.notAllowed %@",
                    defaultValue: "The app can’t save in “%@”. Choose another folder."), folder))
            case .locked(let file):
                return ExportDestinationWriter.lockedLine(file)
            case .unfinished:
                return String(localized: "export.database.error.unfinished",
                              defaultValue: "The app couldn’t finish the copy, so nothing was saved. Try again, or choose another folder.")
            }
        }
    }

    /// What SQLite said of a step that failed: its code, which the log keeps with the step and the cause is read from, and
    /// its message, which a copy's *Diagnostic* prints.
    private struct SQLiteFailure: Error {
        /// The app's own name for the step.
        let step: String
        let code: Int32
        let message: String
        /// What `db` says now of `step`.
        init(_ step: String, _ db: OpaquePointer?, code: Int32? = nil) {
            self.step = step
            self.code = code ?? db.map(sqlite3_errcode) ?? SQLITE_CANTOPEN
            message = db.map { String(cString: sqlite3_errmsg($0)) } ?? "unknown"
        }
    }

    /// What a reader is told of `failure`, met while the copy was built in `staging`.
    private static func readable(_ failure: SQLiteFailure, staging: URL) -> ExportError {
        FailureWords.note(IndexingError.sqliteError(code: failure.code, message: ""), "Copying the index", during: failure.step)
        switch failure.code & 0xFF {
        case SQLITE_FULL: return .noSpace(disk: ExportDestinationWriter.name(ofDiskHolding: staging))
        // The copy is new, so a damaged database is the live one.
        case SQLITE_CORRUPT, SQLITE_NOTADB: return .indexUnreadable
        default: return .unfinished
        }
    }

    /// The steps of building a copy, at each of which `export`'s observer is called (#1538).
    ///
    /// Every step, not just the first: a step that opened a connection at the destination — or
    /// moved the copy there early and wrote on — would recreate the journal the sandbox refuses,
    /// and an observer called once after the page copy could not see it.
    enum CopyStep: String, CaseIterable, Sendable {
        /// The page copy, `sqlite3_backup`.
        case pageCopy
        /// The switch from WAL to a rollback journal.
        case singleFile
        /// The removal of the reader's own writing; skipped when it is kept.
        case strip
        /// The `research_*` views.
        case views
        /// The `research_provenance` stamp.
        case provenance
        /// The verification, the last step before the hand-over.
        case verified
    }

    /// Copies `source` to `destination`, optionally stripping the reader's own writing.
    ///
    /// Synchronous and potentially long: the author's own store is ~6.3 GiB including freelist.
    /// Call it off the main actor.
    ///
    /// The copy is built, stripped, stamped and verified in a staging directory and moved to
    /// `destination` only then (note 6 on the type, #1538): no connection is ever opened in
    /// `destination`'s folder, so SQLite never needs a journal beside the file the reader chose, and
    /// a copy that fails creates nothing there and leaves any file already there as it was. A copy
    /// whose verification found problems is still handed over, with the problems in the `Report`,
    /// because the surface tells the reader so rather than withholding the file. A file already at
    /// `destination` is replaced in one step, so a hand-over that fails leaves it as it was (unless
    /// the copy had to be staged on another volume; see `handOver`).
    ///
    /// - Parameters:
    ///   - source: The live index. Read only; never modified.
    ///   - destination: Written, replacing any existing file — once the copy is complete.
    ///   - includeMyWriting: When `false`, summaries, notes and tag names are removed from the copy
    ///     and the freed pages reclaimed. When `true` the copy is byte-faithful in content.
    ///   - stamp: The state to record inside the copy. Deliberately not optional: a copy that
    ///     cannot say which index generation wrote it is the failure this parameter exists to
    ///     prevent, and a default would let a call site skip it silently.
    ///   - observeStagedCopy: Called after each ``CopyStep``, with the path of the file the writing
    ///     connection has open, read from that connection. For the tests, which pin that the path
    ///     lies outside `destination`'s folder and that nothing is at `destination` until the
    ///     hand-over; the app passes nothing.
    /// - Returns: A `Report` describing what was written.
    static func export(from source: URL, to destination: URL, includeMyWriting: Bool,
                       stamp: ResearchStateRecord,
                       observeStagedCopy: (CopyStep, String) -> Void = { _, _ in }) throws -> Report {
        let staging = try stagingDirectory(appropriateFor: destination)
        defer { try? FileManager.default.removeItem(at: staging) }
        let staged = staging.appendingPathComponent(destination.lastPathComponent)

        let problems: [String]
        do {
            problems = try buildCopy(from: source, at: staged, includeMyWriting: includeMyWriting,
                                     stamp: stamp, observeStagedCopy: observeStagedCopy)
        } catch let failure as SQLiteFailure {
            throw readable(failure, staging: staging)
        }
        try handOver(staged, to: destination)

        let size = (try? FileManager.default.attributesOfItem(atPath: destination.path)[.size]) as? Int64
        return Report(byteCount: size ?? 0,
                      strippedWriting: !includeMyWriting,
                      integrityProblems: problems)
    }

    /// Where an export builds its copy: a fresh directory the sandbox lets the app write, never
    /// `destination`'s own folder.
    ///
    /// The system's item-replacement directory for `destination` first — on the destination's
    /// volume where it can be, so the final move is a rename — and, when the system will not make
    /// one (a volume the sandbox does not let the app write at its root), a fresh directory in the
    /// app's own temporary directory, from which the move is a copy.
    ///
    /// - Parameters:
    ///   - destination: The file the reader chose.
    ///   - replacementDirectory: Makes the item-replacement directory. The tests pass one that
    ///     throws, to reach the fallback.
    /// - Throws: ``ExportError/noSpace(disk:)`` or ``ExportError/unfinished`` when neither can be created.
    static func stagingDirectory(
        appropriateFor destination: URL,
        replacementDirectory: (URL) throws -> URL = { destination in
            try FileManager.default.url(for: .itemReplacementDirectory, in: .userDomainMask,
                                        appropriateFor: destination, create: true)
        }
    ) throws -> URL {
        if let replacement = try? replacementDirectory(destination) {
            return replacement
        }
        let fallback = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSIndexExport-\(UUID().uuidString)", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: fallback, withIntermediateDirectories: true)
        } catch {
            FailureWords.note(error, "Making a folder to copy the index in")
            throw FailureCause(error) == .noSpace
                ? ExportError.noSpace(disk: ExportDestinationWriter.name(ofDiskHolding: FileManager.default.temporaryDirectory))
                : ExportError.unfinished
        }
        return fallback
    }

    /// Builds the whole copy at `staged`: the page copy, the strip, the views, the stamp and the
    /// verification. Both connections are closed when it returns, so the file can be moved.
    ///
    /// - Returns: The problems the verification found; empty is the expected result.
    private static func buildCopy(from source: URL, at staged: URL, includeMyWriting: Bool,
                                  stamp: ResearchStateRecord,
                                  observeStagedCopy: (CopyStep, String) -> Void) throws -> [String] {
        var src: OpaquePointer?
        guard sqlite3_open_v2(source.path, &src, SQLITE_OPEN_READONLY, nil) == SQLITE_OK, let src else {
            let code = src.map(sqlite3_errcode) ?? SQLITE_CANTOPEN
            sqlite3_close(src)
            FailureWords.note(IndexingError.sqliteError(code: code, message: ""), "Opening the index to copy it")
            throw ExportError.indexUnreadable
        }
        defer { sqlite3_close(src) }

        var dst: OpaquePointer?
        guard sqlite3_open_v2(staged.path, &dst,
                              SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE, nil) == SQLITE_OK,
              let dst else {
            let failure = SQLiteFailure("making the copy’s file", dst)
            sqlite3_close(dst)
            throw failure
        }
        defer { sqlite3_close(dst) }
        func observe(_ step: CopyStep) {
            observeStagedCopy(step, sqlite3_db_filename(dst, "main").map { String(cString: $0) } ?? "")
        }

        // The page copy. `-1` copies every remaining page in one call; the source is read through
        // its connection, so WAL content is included and no checkpoint of the live database is
        // needed — this must never write to the file the app is using.
        guard let backup = sqlite3_backup_init(dst, "main", src, "main") else {
            throw SQLiteFailure("copying the pages", dst)
        }
        let stepResult = sqlite3_backup_step(backup, -1)
        let finishResult = sqlite3_backup_finish(backup)
        guard stepResult == SQLITE_DONE, finishResult == SQLITE_OK else {
            throw SQLiteFailure("copying the pages", dst, code: stepResult == SQLITE_DONE ? finishResult : stepResult)
        }
        observe(.pageCopy)

        // The page copy carries the live index's WAL mode in its header, and a WAL-mode file keeps
        // its last writes and its lock state in `-wal` and `-shm` beside it — two more files at the
        // destination the sandbox would refuse, and a copy moved there alone does not open read-only
        // at all ("unable to open database file", measured). A rollback journal folds every write
        // into the one file, so the file the reader gets is the whole copy.
        try exec(dst, step: "making the copy a single file", sql: "PRAGMA journal_mode=DELETE")
        observe(.singleFile)

        if !includeMyWriting {
            try strip(dst)
            observe(.strip)
        }

        // After the strip, so the views are built over the rows the reader will actually get, and
        // before the verification, so a copy that failed to take either one fails the export
        // rather than arriving quietly incomplete.
        try installResearchViews(dst)
        observe(.views)
        try writeProvenance(dst, stamp: stamp, includeMyWriting: includeMyWriting)
        observe(.provenance)

        let problems = verify(dst)
        observe(.verified)
        return problems
    }

    /// Moves the finished copy to `destination`, replacing a file the reader agreed to replace.
    ///
    /// Nothing is written beside `destination` but `destination` itself. A file already there is
    /// REPLACED (`replaceItemAt`, which swaps the two in one step), never removed and then moved
    /// over: removed first, a move that then failed — a full disk, an ejected volume, a refusal —
    /// lost the reader's earlier export with nothing in its place. The one case the swap cannot do
    /// is a copy staged on another volume, the fallback in ``stagingDirectory(appropriateFor:replacementDirectory:)``:
    /// it fails there with `EXDEV` (measured in a sandboxed probe), and since no file can be written
    /// beside the destination to swap through, the old file is removed and the copy moved across.
    private static func handOver(_ staged: URL, to destination: URL) throws {
        let fileManager = FileManager.default
        do {
            if fileManager.fileExists(atPath: destination.path) {
                do {
                    _ = try fileManager.replaceItemAt(destination, withItemAt: staged)
                    return
                } catch where crossesVolumes(error) {
                    try fileManager.removeItem(at: destination)
                }
            }
            try fileManager.moveItem(at: staged, to: destination)
        } catch {
            FailureWords.note(error, "Moving the index’s copy where the reader chose")
            let folder = destination.deletingLastPathComponent()
            switch FailureCause(error) {
            case .noSpace: throw ExportError.noSpace(disk: ExportDestinationWriter.name(ofDiskHolding: folder))
            case .notAllowed where ExportDestinationWriter.isLocked(destination): throw ExportError.locked(destination)
            case .notAllowed: throw ExportError.notAllowed(folder: ExportDestinationWriter.name(ofFolder: folder))
            case .connectionLost, .unreachable, .other: throw ExportError.unfinished
            }
        }
    }

    /// Whether `error` says the staged copy and the destination are on different volumes: POSIX
    /// `EXDEV` anywhere in its chain of underlying errors. `replaceItemAt` reports it as a Cocoa
    /// write error (code 512) with the POSIX error underneath — measured in the sandboxed probe.
    static func crossesVolumes(_ error: Error) -> Bool {
        var current: NSError? = error as NSError
        while let nsError = current {
            if nsError.domain == NSPOSIXErrorDomain && nsError.code == Int(EXDEV) { return true }
            current = nsError.userInfo[NSUnderlyingErrorKey] as? NSError
        }
        return false
    }

    /// Removes the reader's own writing from an already-copied database.
    ///
    /// The order is the whole correctness argument: have SQLite write zeros over whatever it frees,
    /// null the columns, drop the tag names, empty your-content index, reclaim the freed pages, and
    /// only then rebuild both external-content indexes against the rowids `VACUUM` may have
    /// renumbered. The statements are FRUSCoreKit's `ResearchDatabaseStrip.steps`, in that order and
    /// all on `db`, so a host outside the app strips an export with this sequence.
    private static func strip(_ db: OpaquePointer) throws {
        for step in ResearchDatabaseStrip.steps {
            try exec(db, step: step.action, sql: step.sql)
        }
    }

    /// Creates the views that turn four of the guide's house rules from prose into structure.
    ///
    /// `Docs/Agentic-Analysis-Guide.md` §12 hands an agent about forty rules as a block of text,
    /// and a block of text binds nothing: an agent that skips one produces a plausible number, not
    /// an error. A view binds. A column absent from `research_documents` cannot be selected from
    /// it, and a row its `WHERE` removes cannot be counted. These are the rules a view can carry,
    /// and deliberately no more:
    ///
    /// - **EXCLUSIONS.** `research_documents` drops front matter and editorial notes, and does not
    ///   offer `summary_text` or `note_text` — so the reader's own writing is *unreachable* through
    ///   the view rather than merely forbidden, in an unstripped copy exactly as in a stripped one.
    ///   `research_cross_references` drops `is_broken = 1`.
    /// - **IDENTITY.** A view has no `rowid`, so `SELECT rowid FROM research_documents` is an error
    ///   rather than a plausible identifier. That is the whole of §12's third identity rule.
    /// - **KNOWN TRAPS.** `subject_tag_ids` is always NULL and the block says to ignore it, so the
    ///   view does not offer it either.
    /// - **SCOPING.** `research_suppressed_volumes` folds the first edition of each edition pair.
    ///
    /// **The fold is computed, never hard-coded, and it is conditional on this copy.** A first
    /// edition is suppressed only where its second edition is also present *in this database*. The
    /// series ships three second editions and only two have a first edition beside them
    /// (`frus1977-80v09Ed2` has none), and a reader's library may hold either, both or neither.
    /// Hard-coding the two known first editions would delete documents that are not duplicates
    /// wherever a reader holds one without its second — a worse error than the double-count it set
    /// out to fix.
    ///
    /// **The fold is a view of its own rather than an inlined clause, because an agent that cannot
    /// see what was suppressed cannot report it.** `SELECT * FROM research_suppressed_volumes`
    /// names the volumes; nothing has to be taken on trust. Nothing else here is hidden either:
    /// `sqlite_master` carries every definition verbatim, so a reader can read the exact clause
    /// they are working under.
    ///
    /// **It keeps the second edition, the LATER text, as the guide does since v1.44.** In
    /// `manifest.json` both `Ed2` volumes were published after their twins, 2018 over 2017 and
    /// 2021 over 2014, and at index version 71 each prints every document of its first edition and
    /// the `ve15p2` one 39 more, which this view's earlier fold (suppressing the `Ed2`) left out of
    /// every count. **Two limits, both measured, both worth knowing before trusting the fold.** The
    /// two editions are not interchangeable: the Iran pair shares 377 document ids and 350 of them
    /// carry identical text, so a claim resting on how a first edition worded a re-edited document
    /// belongs to that volume, not to this view. And `research_cross_references` folds nothing: it
    /// removes broken edges, which is the rule §12 states, and inventing an edition policy for
    /// edges that no rule asks for would be this artifact making history rather than serving it.
    private static func installResearchViews(_ db: OpaquePointer) throws {
        try exec(db, step: "preparing the research views", sql: """
            DROP VIEW IF EXISTS research_documents;
            DROP VIEW IF EXISTS research_cross_references;
            DROP VIEW IF EXISTS research_suppressed_volumes;

            CREATE VIEW research_suppressed_volumes AS
            SELECT DISTINCT substr(later.volume_id, 1, length(later.volume_id) - 3) AS volume_id
            FROM document_cache AS later
            WHERE later.volume_id GLOB '*Ed[0-9]'
              AND EXISTS (SELECT 1 FROM document_cache AS first_edition
                          WHERE first_edition.volume_id =
                                substr(later.volume_id, 1, length(later.volume_id) - 3));

            CREATE VIEW research_documents AS
            SELECT volume_id, document_id, document_number, header, dateline,
                   source_note, despatch_serial, body_text, user_tag_ids
            FROM document_cache
            WHERE is_front_matter = 0
              AND is_editorial_note = 0
              AND volume_id NOT IN (SELECT volume_id FROM research_suppressed_volumes);

            CREATE VIEW research_cross_references AS
            SELECT source_volume_id, source_document_id, target_volume_id, target_document_id,
                   reference_type, context
            FROM cross_references
            WHERE is_broken = 0;
            """)
    }

    /// Stamps the copy with what it is, so a number taken from it can be re-derived later.
    ///
    /// The same facts `ResearchStateRecord` puts on the clipboard, taken from that same type,
    /// because two definitions of "the state of this index" would be two things to keep in step.
    ///
    /// What the table does NOT carry is the record's two arrays — the indexed volume list and the
    /// subject-vocabulary digests — and that is the one deliberate difference between the two
    /// surfaces. Both are answerable from the copy itself (`SELECT DISTINCT volume_id FROM
    /// document_cache`, `SELECT DISTINCT digest FROM document_subject_volumes`), and a stored
    /// second copy is a second place for them to be wrong. The clipboard record carries them
    /// because a clipboard has no rows to be asked.
    ///
    /// `my_writing_included` is the row that motivated the table: nothing else in the file
    /// distinguishes a stripped copy from an unstripped one, because a stripped column is NULL and
    /// so is a column for a document the reader never annotated.
    ///
    /// `semantic_provenance_digest` is written even when the vectors were not loaded, as SQL NULL.
    /// A missing KEY would be ambiguous between an export taken before this stamp existed and one
    /// taken with the vectors unloaded; a NULL value says only the second.
    private static func writeProvenance(_ db: OpaquePointer,
                                        stamp: ResearchStateRecord,
                                        includeMyWriting: Bool) throws {
        try exec(db, step: "preparing the provenance stamp", sql: """
            DROP TABLE IF EXISTS research_provenance;
            CREATE TABLE research_provenance (key TEXT PRIMARY KEY, value TEXT);
            """)

        let rows: [(String, String?)] = [
            ("exported_at", stamp.recordedAt),
            ("my_writing_included", includeMyWriting ? "1" : "0"),
            ("app_version", stamp.appVersion),
            ("app_build", stamp.appBuild),
            ("installed_index_version", String(stamp.installedIndexVersion)),
            ("current_index_version", String(stamp.currentIndexVersion)),
            ("installed_fts_schema_version", String(stamp.installedFTSSchemaVersion)),
            ("current_fts_schema_version", String(stamp.currentFTSSchemaVersion)),
            ("semantic_provenance_digest", stamp.semanticProvenanceDigest),
            ("documentation",
             "https://github.com/joshbotts/FRUS-Explorer/blob/v2/Docs/Agentic-Analysis-Guide.md")
        ]

        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, "INSERT INTO research_provenance (key, value) VALUES (?, ?)",
                                 -1, &stmt, nil) == SQLITE_OK else {
            throw SQLiteFailure("writing the provenance stamp", db)
        }
        defer { sqlite3_finalize(stmt) }

        for (key, value) in rows {
            sqlite3_reset(stmt)
            sqlite3_clear_bindings(stmt)
            sqlite3_bind_text(stmt, 1, key, -1, SQLITE_TRANSIENT_RE)
            if let value {
                sqlite3_bind_text(stmt, 2, value, -1, SQLITE_TRANSIENT_RE)
            } else {
                sqlite3_bind_null(stmt, 2)
            }
            guard sqlite3_step(stmt) == SQLITE_DONE else {
                throw SQLiteFailure("writing the provenance stamp", db)
            }
        }
    }

    /// Runs the same checks the app's own Index Health screen runs, against the copy.
    ///
    /// The `rank` argument on `integrity-check` is `1` deliberately: with the default the check
    /// tests only the FTS index's internal consistency and passes on an index that has drifted from
    /// its content table. Form `1` is the one that cross-checks against `document_cache`.
    ///
    /// - Returns: Human-readable problems; empty means the copy verified.
    private static func verify(_ db: OpaquePointer) -> [String] {
        var problems: [String] = []
        var stmt: OpaquePointer?
        if sqlite3_prepare_v2(db, "PRAGMA quick_check", -1, &stmt, nil) == SQLITE_OK {
            var step = sqlite3_step(stmt)
            while step == SQLITE_ROW {
                let row = String(cString: sqlite3_column_text(stmt, 0))
                if row != "ok" { problems.append("quick_check: \(row)") }
                step = sqlite3_step(stmt)
            }
            // A check that breaks off hasn't found the copy whole (L210). It had passed for one that had.
            if step != SQLITE_DONE { problems.append("quick_check could not run") }
        } else {
            problems.append("quick_check could not run")
        }
        sqlite3_finalize(stmt)

        for table in ["frus_documents", "user_content"] {
            do {
                try exec(db, step: "verifying \(table)",
                         sql: "INSERT INTO \(table)(\(table), rank) VALUES('integrity-check', 1)")
            } catch {
                // SQLite's own words, for the *Diagnostic* line that a damaged copy prints to be sent in a report.
                problems.append("\(table): \((error as? SQLiteFailure)?.message ?? "could not be checked")")
            }
        }
        return problems
    }

    private static func exec(_ db: OpaquePointer, step: String, sql: String) throws {
        let rc = sqlite3_exec(db, sql, nil, nil, nil)
        guard rc == SQLITE_OK else { throw SQLiteFailure(step, db, code: rc) }
    }
}

// MARK: - Research-state record (W-19 row L-7)

/// The facts that make a machine-assisted run reproducible, as one small JSON.
///
/// `Docs/Agentic-Analysis-Guide.md` §13 lists what to capture beside a finding, because the
/// database does not fully self-describe: two of its entries change under the reader's feet in
/// normal use, and a number that mattered has to be re-derivable afterwards. Until now every entry
/// needed either a SQL client or a hunt through three screens. This is one paste.
///
/// **It answers §13's table, not the row that scheduled it**, and the difference is deliberate:
///
/// - §13 asks for the **date**, which the scheduling row omitted. Stamped here, because the whole
///   record is a claim about a moment.
/// - §13 asks for **the queries**. Not included, and that is not an omission: the app already
///   exports them with their hit counts through `QueryMethodAppendix`, which carries the recorded
///   zeros a claim of absence rests on. Duplicating them here would produce a second, thinner copy
///   of the better artifact.
/// - The record adds the **FTS schema version**, which §13 does not name and the row did not
///   mention. It is a second stamp that independently triggers a rebuild, so a record carrying only
///   the date-index version could report a matched pair while the index was mid-migration.
/// - The record adds the **semantic provenance digest**, per the row — the pin every vector
///   artifact agrees on, and the thing that decides whether two runs' neighbours are comparable.
///
/// Every JSON key is a literal, never `String(localized:)`: this is a wire format read by tools,
/// and translating its keys would break the readers it exists for.
///
/// Version history:
///   1.0 — W-19 L-7: initial implementation
struct ResearchStateRecord: Codable, Equatable, Sendable {

    /// When the record was taken. §13's first row.
    var recordedAt: String
    /// `CFBundleShortVersionString`.
    var appVersion: String
    /// `CFBundleVersion` — the build.
    var appBuild: String
    /// The date-index generation the installed rows were written by, from `UserDefaults`.
    var installedIndexVersion: Int
    /// The generation this build would write. Unequal to the installed one means a re-index is
    /// pending or running, and extraction may differ across rows.
    var currentIndexVersion: Int
    /// The installed FTS5 schema version — the second stamp that can force a rebuild.
    var installedFTSSchemaVersion: Int
    /// The FTS5 schema version this build expects.
    var currentFTSSchemaVersion: Int
    /// Every indexed volume, sorted. §13 says to save the list and not the count, so this is the
    /// list; the count is derivable and the list is not.
    var indexedVolumeIds: [String]
    /// Distinct subject-vocabulary digests across indexed volumes, sorted. More than one means
    /// volumes were indexed either side of a vocabulary change.
    var subjectVocabularyDigests: [String]
    /// The semantic artifacts' provenance digest, or `nil` when the vectors are not loaded.
    var semanticProvenanceDigest: String?

    /// Builds the record from the app's live state.
    ///
    /// - Parameters:
    ///   - pipeline: The index, for the two queries only this can answer.
    ///   - semanticDigest: The bundled vectors' digest, or `nil` if unloaded.
    ///   - now: The stamp, injectable so a test is not a clock.
    /// - Returns: The record, with both SQLite reads degrading to empty rather than throwing — a
    ///   record missing one field is worth more than no record, and an empty array is visibly not
    ///   an answer.
    static func make(
        pipeline: IndexingPipeline?,
        semanticDigest: String?,
        now: Date = Date()
    ) -> ResearchStateRecord {
        let volumes = (try? pipeline?.allIndexedVolumeIds()) ?? []
        let digests = (try? pipeline?.documentSubjectDigests()) ?? []
        return ResearchStateRecord(
            recordedAt: ISO8601DateFormatter().string(from: now),
            appVersion: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString")
                as? String ?? "?",
            appBuild: Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion")
                as? String ?? "?",
            installedIndexVersion: UserDefaults.standard.integer(
                forKey: IndexingPipeline.dateIndexVersionKey),
            currentIndexVersion: IndexingPipeline.currentDateIndexVersion,
            installedFTSSchemaVersion: UserDefaults.standard.integer(
                forKey: IndexingPipeline.ftsSchemaVersionKey),
            currentFTSSchemaVersion: IndexingPipeline.currentFTSSchemaVersion,
            // SORTED, and this is not cosmetic: the in-memory form is a Set, whose iteration order
            // varies per process, so an unsorted list would make two records of an unchanged
            // library diff against each other. §13 prescribes `ORDER BY 1` for the same reason.
            indexedVolumeIds: volumes.sorted(),
            subjectVocabularyDigests: digests,
            semanticProvenanceDigest: semanticDigest)
    }

    /// The record as pretty-printed JSON with sorted keys, ready for the clipboard.
    ///
    /// Sorted keys so two records of the same state are textually identical and can be diffed;
    /// pretty-printed because a human pastes this into notes as often as a tool parses it.
    func jsonText() -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        guard let data = try? encoder.encode(self),
              let text = String(data: data, encoding: .utf8) else { return "{}" }
        return text
    }
}

// `SQLITE_TRANSIENT` is a macro the Swift importer does not surface; every SQLite call site in this
// project declares its own, suffixed by file. Tells SQLite to copy the bound bytes, which the
// provenance stamp needs because its values are Swift `String`s that go out of scope before `step`.
private let SQLITE_TRANSIENT_RE = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
