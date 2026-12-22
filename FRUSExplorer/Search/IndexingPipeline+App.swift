// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import CoreSpotlight
import Foundation
import OSLog
import SwiftData

// MARK: - IndexingPipeline + the app

/// The app's half of `IndexingPipeline`, which lives in FRUSCoreKit: what needs the app's bundle,
/// its settings, Spotlight or SwiftData.
///
/// - The initialiser every app call site uses, with the signature the pipeline had before it moved:
///   it passes the bundled resources, `UserDefaults` (`.standard` unless a test passes a suite) and
///   the Spotlight donor.
/// - ``IndexingResources/bundled``, the app's stores behind the kit's providers.
/// - ``StoredUserContent``, the reader's notes, summaries and tags, read from SwiftData for the rows a
///   pass writes.
/// - Spotlight: the donated item's shape, its schema version and the rebuild.
/// - `updateSummary(_:)`, which takes the SwiftData summary.
///
/// Version history:
///   1.0 — Session 2026-10-04 (FRUSCoreKit, part 2): the Spotlight section, `updateSummary(_:)` and
///          the pipeline's old initialiser, moved out of `IndexingPipeline.swift` when it moved into
///          the kit; `IndexingResources.bundled` and `SpotlightDonor`, new with the kit's seams
///   1.1 — 2026-10-31: `updateSummary(_:)` writes the summary's `indexedText`, a structured summary's
///          fields as plain text, where it wrote the stored JSON
///   1.2 — 2026-11-27 (CI fix): `SpotlightDonor` reaches Spotlight only outside a unit test's host
///   1.3 — 2026-12-22 (L173, decision 1165): `StoredUserContent`, and the initialiser's `userContent:`
extension IndexingPipeline {

    /// Creates a pipeline over the app's bundled resources, its settings and Spotlight.
    ///
    /// - Parameters:
    ///   - fts5Store: The shared FTS5 store. Must use the same `databaseURL`.
    ///   - databaseURL: Path to the shared SQLite database file.
    ///   - volumesDirectory: Directory containing downloaded volume XML files.
    ///   - stateTracker: Optional tracker for interrupted-indexing sentinel persistence.
    ///   - concurrencyLimit: Maximum simultaneous XML parsers. Default 4.
    ///   - defaults: Where the pipeline's stamps are kept. Default `.standard`.
    ///   - userContent: The reader's notes, summaries and tags, which each pass puts back into the rows it
    ///     writes. The app's boot passes its store (``StoredUserContent``); a test of anything else, none.
    init(
        fts5Store: FTS5Store,
        databaseURL: URL,
        volumesDirectory: URL,
        stateTracker: IndexingStateTracker? = nil,
        concurrencyLimit: Int = 4,
        defaults: UserDefaults = .standard,
        userContent: (any DocumentUserContentSource)? = nil
    ) throws {
        try self.init(fts5Store: fts5Store, databaseURL: databaseURL, volumesDirectory: volumesDirectory,
                      resources: .bundled, stateTracker: stateTracker,
                      concurrencyLimit: concurrencyLimit, defaults: defaults, donor: SpotlightDonor(),
                      userContent: userContent)
    }

    /// Updates the summary text for a document that is already in the index.
    ///
    /// Writes `summary.indexedText` to `document_cache` (a structured summary's fields as plain
    /// text); the `user_content` FTS5 sync trigger makes the new text immediately searchable.
    func updateSummary(_ summary: GeneratedSummary) async throws {
        try await updateSummaryText(
            volumeId: summary.volumeId,
            documentId: summary.documentId,
            responseText: summary.indexedText
        )
    }

    // MARK: - Spotlight

    /// Builds a single `CSSearchableItem` from cached document fields, shared by
    /// `SpotlightDonor` and `rebuildSpotlightIndex()`. Internal so the test
    /// suite pins the donated shape against the real builder.
    ///
    /// ## `textContent` is the W-9 step 1 field
    /// `title` + `contentDescription` + `keywords` made documents findable by exact words.
    /// **`textContent` is the property Apple's on-device semantic search matches against**
    /// (`CSUserQuery` ranked results, and the system Spotlight UI) — the V-5 assessment
    /// measured that it was never set, which made the whole capability silently unavailable
    /// while every donation looked complete. The bound is **3,200 characters — the corpus's
    /// own chunk size** (`provenance.chunkChars`): the unit the semantic program already
    /// treats as one span of meaning, and a ceiling that keeps a full-corpus donation's text
    /// volume around a gigabyte rather than five.
    ///
    /// ## The title is the lists' title (#1372)
    /// It goes through `DocumentDisplayTitle`, so a Spotlight result names a document exactly as
    /// every in-app list does — in particular an editorial note whose printed head only says
    /// *Editorial Note* is *Editorial Note 2*, not one of 2,560 identical results.
    static func makeSearchableItem(
        volumeId: String, documentId: String, header: String, bodyText: String,
        documentNumber: String? = nil, isEditorialNote: Bool = false
    ) -> CSSearchableItem {
        let attrs = CSSearchableItemAttributeSet(contentType: .text)
        attrs.title = DocumentDisplayTitle.text(
            .init(header: header.isEmpty ? nil : header,
                  documentNumber: (documentNumber?.isEmpty == false) ? documentNumber : nil,
                  isEditorialNote: isEditorialNote),
            documentId: documentId)
        attrs.contentDescription = String(bodyText.prefix(300))
        attrs.keywords = [volumeId, documentId]
        attrs.textContent = String(bodyText.prefix(3_200))
        return CSSearchableItem(
            uniqueIdentifier: "\(volumeId)/\(documentId)",
            domainIdentifier: volumeId,
            attributeSet: attrs
        )
    }

    /// The donated item shape's version. Bump when `makeSearchableItem` changes what it
    /// donates; `rebuildSpotlightIndexIfNeeded` re-donates every already-indexed document
    /// once per bump, because Spotlight only learns a new field through re-submission.
    ///
    ///   1 — title / contentDescription / keywords (the original donation)
    ///   2 — + `textContent` (W-9 step 1)
    ///   3 — #1375 / #1372: re-donate after the index-v55 rebuild, whose titles lose the stray
    ///       markup-boundary spaces and whose editorial notes gain their heads. The v55 re-index
    ///       runs `indexAllVolumes()`, which never donates, so without this bump Spotlight would
    ///       keep "( Kennan )" and titles of the form "d245" until each volume was re-downloaded.
    ///       The title now also goes through `DocumentDisplayTitle`.
    ///   4 — #1421: re-donate after the index-v59 rebuild. `contentDescription` (the line under a
    ///       Spotlight result) and `textContent` are prefixes of `body_text`, which v59 re-joins as
    ///       printed; like v55's, the v59 re-index runs `indexAllVolumes()`, so without this bump
    ///       Spotlight would keep showing "Moscow , January 20, 1961 ." until each volume was
    ///       re-downloaded.
    static let currentSpotlightSchemaVersion = 4

    /// UserDefaults key holding the last donated schema version.
    static let spotlightSchemaVersionKey = "spotlightSchemaVersionApplied"

    /// Re-donates the Spotlight index once per `currentSpotlightSchemaVersion` bump — the
    /// `applyBrokenRefsIndexIfNeeded` idiom: gated, idempotent, cheap no-op when current.
    /// The stamp is written only after a successful rebuild, so a failed donation retries
    /// on the next launch rather than recording a coverage the index does not have.
    public func rebuildSpotlightIndexIfNeeded() async throws {
        let applied = UserDefaults.standard.integer(forKey: Self.spotlightSchemaVersionKey)
        guard applied != Self.currentSpotlightSchemaVersion else { return }
        try await rebuildSpotlightIndex()
        UserDefaults.standard.set(Self.currentSpotlightSchemaVersion,
                                  forKey: Self.spotlightSchemaVersionKey)
    }

    /// Rebuilds the on-device Spotlight index from `document_cache`, without
    /// re-parsing any volume XML (Session 154).
    ///
    /// Deletes every FRUS Explorer item from the system Spotlight index, then
    /// re-submits one `CSSearchableItem` per cached document using the header and
    /// body-text prefix already stored in `document_cache` — the same shape as
    /// `SpotlightDonor`, batched to avoid building one enormous array
    /// for a full-corpus rebuild. Use this to recover from a Spotlight index that
    /// has drifted from the on-disk search index without a full reindex.
    public func rebuildSpotlightIndex() async throws {
        try await CSSearchableIndex.default().deleteAllSearchableItems()

        // Each batch is read by `donatedDocuments(afterRowId:limit:)`, its statement fully
        // stepped and finalized before the Spotlight submission suspends: the actor is
        // reentrant, and an open statement held across an `await` could observe (or block)
        // another call mutating or rebuilding the database mid-iteration.
        var lastRowId: Int64 = 0
        var total = 0
        while true {
            let page = try donatedDocuments(afterRowId: lastRowId, limit: 500)
            lastRowId = page.lastRowId
            let batch = page.documents.map(Self.makeSearchableItem(for:))
            guard !batch.isEmpty else { break }
            try await CSSearchableIndex.default().indexSearchableItems(batch)
            total += batch.count
        }

        Self.spotlightLogger.info("rebuildSpotlightIndex: resubmitted \(total, privacy: .public) items")
    }

    /// The pipeline's log, for the Spotlight rebuild: the kit's own logger is private to it, so
    /// this one names the same subsystem and category.
    static let spotlightLogger = Logger(subsystem: "bottsywattsy.FRUS-Explorer", category: "IndexingPipeline")

    /// `makeSearchableItem` for a donated document.
    static func makeSearchableItem(for document: DonatedDocument) -> CSSearchableItem {
        makeSearchableItem(
            volumeId: document.volumeId, documentId: document.documentId,
            header: document.header, bodyText: document.bodyText,
            documentNumber: document.documentNumber, isEditorialNote: document.isEditorialNote
        )
    }
}

// MARK: - SpotlightDonor

/// Submits each indexed volume's documents to the default Spotlight index, and withdraws a removed
/// volume's. Errors are silently ignored — Spotlight is best-effort.
///
/// It does neither in a unit test's host (``reachesSpotlight(_:)``), where the figure store is left
/// unconfigured for the same reason: the tests run inside the app, and every pipeline they build with
/// the app's initialiser is given this donor, so each removal waited on the simulator's Spotlight
/// daemon, which `removeVolume` awaits. On CI's runner the daemon first answered between 7 and 86
/// minutes after the host launched (16 runs), and on 2026-11-27 three runs of the unit target ran a
/// test past its 20 minutes waiting on it (`DocumentRevisionsTests`' removed-volume tests twice,
/// `ResultSelectionTests`' launch test once), where the test's own work took a tenth of a second.
///
/// Version history:
///   1.0 — Session 2026-10-04 (FRUSCoreKit, part 2): `IndexingPipeline.submitSpotlightItems(for:)`
///          and `removeVolume`'s Spotlight delete, as the pipeline's donor
///   1.1 — 2026-11-27 (CI fix): nothing reaches Spotlight in a unit test's host
struct SpotlightDonor: IndexedDocumentDonor {

    /// Whether a donor in this process reaches Spotlight: everywhere but a unit test's host
    /// (`FigureImageStore.isUnitTestHost(_:)`). A UI test's app is not one, so it still donates.
    ///
    /// - Parameter environment: `ProcessInfo.processInfo.environment`.
    static func reachesSpotlight(_ environment: [String: String]) -> Bool {
        !FigureImageStore.isUnitTestHost(environment)
    }

    /// Submits CSSearchableItem records for all of a volume's documents, outside a unit test's host.
    func donate(volumeId: String, documents: [DonatedDocument]) {
        guard Self.reachesSpotlight(ProcessInfo.processInfo.environment) else { return }
        let items = documents.map(IndexingPipeline.makeSearchableItem(for:))
        CSSearchableIndex.default().indexSearchableItems(items) { _ in }
    }

    /// Deletes every item donated for the volume, outside a unit test's host.
    func withdraw(volumeId: String) async {
        guard Self.reachesSpotlight(ProcessInfo.processInfo.environment) else { return }
        try? await CSSearchableIndex.default().deleteSearchableItems(withDomainIdentifiers: [volumeId])
    }
}

// MARK: - StoredUserContent

/// The reader's notes, summaries and tags, read from the app's SwiftData store for the pipeline to put
/// back into the rows of each volume it stores (L173, decision 1165).
///
/// The values are the ones the launch's replay writes, by the same rules, so the two agree and the
/// replay after a pass finds nothing to change: one text for all of a document's notes
/// (`ResearchNote.indexedTextPerDocument(_:)`, #1280), its newest summary that is not a draft
/// (`GeneratedSummary.newestNonDraftPerDocument(_:)`), and its tags in the column's own order
/// (`DocumentTagAssignment.tagColumnPlan(for:carrying:sweepingStaleRows:)`).
///
/// **It reads one volume's records at a time,** as each volume is stored, and not the library's once
/// for a pass. A pass over the whole series takes minutes, and a note written during it on a volume
/// not reached yet would be in no copy read at its start; the note's own write finds no row to change.
/// The three fetches are cheap beside the volume they follow. Measured on 2026-12-22 on the M5 MacBook
/// Air, over 553 volumes: 0.2 seconds in all for a library of 2,000 records, 4.8 for 13,000 and 14.9
/// for 65,000, in a rebuild of about six minutes.
///
/// A kind of record that cannot be read is left out, which writes nothing for it and clears nothing.
///
/// Version history:
///   1.0 — 2026-12-22 (L173, decision 1165): initial implementation
struct StoredUserContent: DocumentUserContentSource {

    /// The container the reader's records are in: the app's own.
    let container: ModelContainer

    func userContent(inVolume volumeId: String) -> [DocumentUserContent] {
        let context = ModelContext(container)
        let notes = (try? context.fetch(FetchDescriptor<ResearchNote>(
            predicate: #Predicate { $0.volumeId == volumeId }))) ?? []
        let summaries = (try? context.fetch(FetchDescriptor<GeneratedSummary>(
            predicate: #Predicate { $0.volumeId == volumeId }))) ?? []
        let assignments = (try? context.fetch(FetchDescriptor<DocumentTagAssignment>(
            predicate: #Predicate { $0.volumeId == volumeId }))) ?? []

        var written: [String: (note: String?, summary: String?, tags: String?)] = [:]
        for row in ResearchNote.indexedTextPerDocument(notes) {
            written[row.documentId, default: (nil, nil, nil)].note = row.text
        }
        for summary in GeneratedSummary.newestNonDraftPerDocument(summaries) {
            written[summary.documentId, default: (nil, nil, nil)].summary = summary.indexedText
        }
        let tags = DocumentTagAssignment.tagColumnPlan(
            for: assignments.map { (volumeId: $0.volumeId, documentId: $0.documentId, tagId: $0.tagId) },
            carrying: [], sweepingStaleRows: false).writes
        for row in tags {
            written[row.documentId, default: (nil, nil, nil)].tags = row.userTagIds
        }
        return written.map {
            DocumentUserContent(documentId: $0.key, noteText: $0.value.note, summaryText: $0.value.summary,
                                userTagIds: $0.value.tags)
        }
    }
}

// MARK: - IndexingResources + the app's bundle

extension IndexingResources {

    /// The app's bundled data files, through the stores that already hold them, so each decode keeps
    /// its first-use timing and the app holds one copy (#736).
    static let bundled = IndexingResources(
        personAuthority: { PersonAuthorityIndexStore.shared },
        documentSubjects: { DocumentSubjectStore.shared },
        decimalClassLabels: { DecimalClassLabelStore.shared },
        brokenRefs: { BrokenRefsIndexStore.shared },
        citedPages: { CitedPageMapStore.shared },
        collectionAliasFallback: { parsed, raw in
            CollectionAuthorityStore.shared?.record(forParsed: parsed, note: raw)
                .map(IndexingPipeline.CollectionAliasFallback.init(record:))
        })
}

// MARK: - UserDefaults + IndexingStampStore

/// `UserDefaults` already has every method the stamp store asks for, under the same names.
extension UserDefaults: IndexingStampStore {}
