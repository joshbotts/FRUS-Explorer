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
import SQLite3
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
///   1.4 — 2026-12-22 (L173, answer 799): `SearchIndexFile`, which opens the index, and opens it again or makes a
///          new one when the launch could not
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

// MARK: - OpenedSearchIndex

/// The search index, open: its FTS5 store, and the pipeline over the same file.
///
/// Version history:
///   1.0 — 2026-12-22 (L173, answer 799): initial implementation
///   1.1 — 2026-12-31 (row L199, #2410): `searchService(people:)`, whose searches read beside the pipeline
struct OpenedSearchIndex: Sendable {

    /// The FTS5 store.
    let store: FTS5Store

    /// The pipeline.
    let pipeline: IndexingPipeline

    /// Whether the file is a new one, made in place of one that would not open
    /// (``SearchIndexFile/openAgainOrReplace()``). It is empty, and the rebuild that asked for it fills it.
    var isReplacement = false

    /// The app's search service over this index. Its searches read beside the pipeline (`IndexingPipeline.openReader()`), so one
    /// that is sent while the pipeline groups the index's people doesn't wait for it (row L199, #2410).
    ///
    /// - Parameter people: The people's store, open over the same file.
    func searchService(people: PersonMentionStore?) -> SearchService {
        SearchService(fts5Store: store, pipeline: pipeline, personMentionStore: people, reader: pipeline.openReader())
    }
}

// MARK: - SearchIndexFile

/// The search index's file: how the launch opens it, and how Rebuild From Scratch opens it again, or makes a new
/// one, when the launch could not (L173, answer 799).
///
/// ## What is deleted, and when
/// Only the index's own files, each by its name (``files(at:)``). The folder they are in holds the reader's volumes
/// and both SwiftData stores too, so nothing here lists the folder or matches a pattern.
///
/// The old index is never deleted to make room for a new one. It is set aside under another name, which takes no
/// space, and deleted once the new one is open. When no new one can be made, as on a full disk, it goes back.
///
/// Version history:
///   1.0 — 2026-12-22 (L173, answer 799): initial implementation
///   1.1 — 2026-12-31 (row L213): `open()` opens what pages read by, beside the pipeline
struct SearchIndexFile: Sendable {

    /// The index's file, `frus.db`.
    let databaseURL: URL

    /// The folder the volumes are in.
    let volumesDirectory: URL

    /// Where the pipeline keeps the sentinel of a volume it is storing.
    var stateTracker: IndexingStateTracker?

    /// The reader's notes, summaries and tags, for the rows each pass writes.
    var userContent: (any DocumentUserContentSource)?

    /// Where the pipeline's stamps are kept: the app's settings, unless a test passes its own.
    var defaults: UserDefaults = .standard

    /// The files SQLite may keep a database in: the database, its write-ahead log, that log's shared index and a
    /// rollback journal.
    static func files(at url: URL) -> [URL] {
        ["", "-wal", "-shm", "-journal"].map { URL(fileURLWithPath: url.path + $0) }
    }

    /// Where an index that would not open waits while a new one is made in its place.
    var setAsideURL: URL {
        databaseURL.deletingLastPathComponent().appendingPathComponent("frus-set-aside.db")
    }

    /// Opens the index, or makes an empty one where there is no file.
    ///
    /// Once an index is open, one that was set aside is deleted. That is how ``openAgainOrReplace()`` ends, and if the
    /// app was stopped before it could, the next launch does it. And the volumes that were removed while there was no
    /// index are taken out of it (``noteRemoval(of:)``), before anything can read their rows.
    ///
    /// The app's pages read it beside the pipeline from here on (`IndexingPipeline.openPagesReaders()`, row L213).
    ///
    /// - Throws: The store's error or the pipeline's, which ``reason(for:)`` puts in words for the log.
    func open() async throws -> OpenedSearchIndex {
        let store = try FTS5Store(databaseURL: databaseURL)
        let pipeline = try IndexingPipeline(
            fts5Store: store, databaseURL: databaseURL, volumesDirectory: volumesDirectory,
            stateTracker: stateTracker, defaults: defaults, userContent: userContent)
        delete(Self.files(at: setAsideURL))
        for volumeId in await notedRemovals {
            // One that is on the device again keeps its rows. One whose rows can't be deleted now stays noted.
            let volume = volumesDirectory.appendingPathComponent("\(volumeId).xml")
            if !FileManager.default.fileExists(atPath: volume.path) {
                guard (try? await pipeline.removeVolume(volumeId)) != nil else { continue }
            }
            await forgetRemoval(of: volumeId)
        }
        pipeline.openPagesReaders()
        return OpenedSearchIndex(store: store, pipeline: pipeline)
    }

    /// Notes in the app's settings that a volume was removed while the app had no index, so that ``open()`` takes its
    /// rows out.
    ///
    /// The index that would not open may be whole. On a full disk the reader removes volumes to make room, and Rebuild
    /// From Scratch or the next launch then opens it and keeps it, with the rows of every volume they removed.
    @MainActor
    func noteRemoval(of volumeId: String) {
        defaults.set(notedRemovals.union([volumeId]).sorted(), forKey: Self.notedRemovalsKey)
    }

    /// Takes one volume out of the list, and leaves any that was noted meanwhile.
    @MainActor
    private func forgetRemoval(of volumeId: String) {
        defaults.set(notedRemovals.subtracting([volumeId]).sorted(), forKey: Self.notedRemovalsKey)
    }

    /// The volumes removed while the app had no index.
    @MainActor
    private var notedRemovals: Set<String> { Set(defaults.stringArray(forKey: Self.notedRemovalsKey) ?? []) }

    /// Where the app's settings keep ``notedRemovals``.
    private static let notedRemovalsKey = "frus.searchIndex.volumesRemovedWithoutIndex"

    /// Opens the index that would not open at the launch, or makes a new, empty one in its place.
    ///
    /// It tries the file again first, since one that would not open isn't always damaged: the disk may have been full,
    /// or iOS may have started the app while the device was locked. A file that opens this time is used, and nothing is
    /// deleted. Nor is one that SQLite could not open for a reason that passes (``mayBeDamage(_:)``).
    ///
    /// - Parameter open: How a file is opened. Default: ``open()``. A test passes one that fails as it would on a disk
    ///   that is full.
    /// - Returns: The index, which says whether it is new (``OpenedSearchIndex/isReplacement``).
    /// - Throws: What stopped it. The old file is then where it was.
    func openAgainOrReplace(
        opening open: (SearchIndexFile) async throws -> OpenedSearchIndex = { try await $0.open() }
    ) async throws -> OpenedSearchIndex {
        do {
            return try await open(self)
        } catch {
            guard Self.mayBeDamage(error) else { throw error }
        }
        let index = Self.files(at: databaseURL), aside = Self.files(at: setAsideURL)
        delete(aside)
        try rename(index, to: aside)
        do {
            var opened = try await open(self)
            opened.isReplacement = true
            return opened
        } catch {
            delete(index)
            try? rename(aside, to: index)
            throw error
        }
    }

    /// Whether an index that would not open may be damaged. Not when SQLite says that another connection holds the
    /// file, or that there was no memory or no room: each of those passes, and the file may be whole.
    static func mayBeDamage(_ error: any Error) -> Bool {
        let code: Int32? = switch error {
        case FTS5Error.sqliteError(let code, _): code
        case IndexingError.sqliteError(let code, _): code
        default: nil
        }
        // The low byte is the primary code, where a connection gives extended ones.
        return code.map { ![SQLITE_BUSY, SQLITE_LOCKED, SQLITE_NOMEM, SQLITE_FULL].contains($0 & 0xFF) } ?? true
    }

    /// What stopped the index opening, for the log: SQLite's code where there is one, and its message. Neither names a
    /// file.
    static func reason(for error: any Error) -> String {
        switch error {
        case FTS5Error.sqliteError(let code, let message), IndexingError.sqliteError(let code, let message):
            return "SQLite \(code), \(message)"
        case FTS5Error.openFailed(_, let message), FTS5Error.schemaCreationFailed(let message),
             IndexingError.databaseOpenFailed(let message):
            return message
        default:
            return "\((error as NSError).domain) \((error as NSError).code)"
        }
    }

    /// Deletes the index, and one that was set aside. For a reset, which promises that the index goes, where it can't be
    /// opened to be emptied (`ResetService.resetSearchIndex(appState:erasing:)`). No volume is left cut short by it, as
    /// where the index is emptied (L167).
    ///
    /// The list of the documents whose type the reader corrected goes with the files (L197). Where they stay, so does it: it's
    /// what says which types in them are the reader's (`IndexingPipeline.writtenCorrections`).
    ///
    /// - Returns: Whether its files have gone (row L198).
    @discardableResult
    func deleteIndex() async -> Bool {
        let files = Self.files(at: databaseURL) + Self.files(at: setAsideURL)
        delete(files)
        await stateTracker?.forgetAll()
        let areGone = !files.contains { FileManager.default.fileExists(atPath: $0.path) }
        if areGone { defaults.removeObject(forKey: IndexingPipeline.writtenCorrectionsKey) }
        return areGone
    }

    /// Deletes each of `files` that is there.
    private func delete(_ files: [URL]) {
        for file in files { try? FileManager.default.removeItem(at: file) }
    }

    /// Gives each of `files` that is there the name beside it in `names`, or none of them: a rename that fails puts
    /// back those before it.
    private func rename(_ files: [URL], to names: [URL]) throws {
        var renamed: [(old: URL, new: URL)] = []
        for (old, new) in zip(files, names) where FileManager.default.fileExists(atPath: old.path) {
            do {
                try FileManager.default.moveItem(at: old, to: new)
                renamed.append((old, new))
            } catch {
                for pair in renamed.reversed() { try? FileManager.default.moveItem(at: pair.new, to: pair.old) }
                throw error
            }
        }
    }
}

// MARK: - SearchIndexFailure

/// A search index that would not open at the launch, and how to start the app's work with it once one is open
/// (L173, answer 799).
///
/// `AppState.searchIndexFailure` holds it from the launch until there is an index. It is how the app tells an index
/// that failed to open from one that isn't open yet: a missing pipeline means either.
///
/// Version history:
///   1.0 — 2026-12-22 (L173, answer 799): initial implementation
struct SearchIndexFailure {

    /// The index's file.
    let file: SearchIndexFile

    /// The launch's own steps with an index, for one that opens later in the session.
    let start: @MainActor (OpenedSearchIndex) async -> Void
}

// MARK: - SearchIndexToRebuild

/// What Rebuild From Scratch has to rebuild (`AppState.searchIndexToRebuild()`; L173, answer 799).
///
/// Version history:
///   1.0 — 2026-12-22 (L173, answer 799): initial implementation
enum SearchIndexToRebuild {
    /// The index: the one the app has been using, or a new one in place of a file that would not open.
    case ready(IndexingPipeline)
    /// None. The file that would not open at the launch opened this time, so it was kept, and nothing was deleted.
    case kept
    /// None. No new index could be made, and nothing was deleted.
    case notMade
    /// None yet: the app is still starting.
    case starting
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
