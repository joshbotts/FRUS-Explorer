// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData

// The app's half of `SmartCollectionSnapshot` (FRUS Explorer Light, S18b): inserting a snapshot into
// SwiftData. The saved search's run, the result limit and the snapshot's values are FRUSCoreKit's
// (`FRUSCoreKit/Collections/SmartCollectionSnapshot.swift`). Since L44, the sequence that runs a smart collection's search
// and makes its snapshot, which the Collections list, the Mac window and a smart collection's editor each run
// (`createFromLinkedSearch(of:appState:in:)`).

extension SmartCollectionSnapshot {

    /// Builds a new static collection from a smart collection's resolved results and inserts it into
    /// `context`, with its entries.
    ///
    /// The snapshot is FRUSCoreKit's `snapshot(of:results:)`: every setting of the smart collection under
    /// its display name (suffixed) and with **no** `savedSearchId`, so it is a normal editable collection,
    /// and its entries are the smart collection's apparatus blocks around one `.document` entry per result
    /// (#1996, the third review's J39). The values are written into the models as Import from JSON writes
    /// them (`writeImport`), every field the values carry, so the snapshot holds every setting they hold;
    /// the models' dates are now. A carried block that names a headnote draft gets one of its own, so the
    /// two collections share no draft (#1999). The caller saves the context and selects/opens the result.
    ///
    /// - Returns: The newly inserted snapshot `Collection`.
    @discardableResult
    static func create(
        from smart: Collection,
        results: [DocumentRef],
        into context: ModelContext
    ) -> Collection {
        // The smart collection's live entries: `documentEntries` goes on listing an entry deleted from the context
        // until a save processes the deletion (#1359), and a block the reader has just deleted must not travel.
        let entries = (smart.documentEntries ?? []).filter { !$0.isDeleted }
            .sorted { $0.sortOrder < $1.sortOrder }
            .map(CollectionEntryExport.init)
        let value = snapshot(of: CollectionExport(smart, entries: entries), results: results)
        let snapshot = Collection.newForImport(value)
        let now = Date.now
        snapshot.createdAt = now
        snapshot.lastModified = now
        context.insert(snapshot)

        for entryValue in value.entries {
            let entry = CollectionEntry.newForImport(entryValue)
            entry.collectionId = snapshot.id
            entry.createdAt = now
            entry.lastModified = now
            entry.collection = snapshot
            context.insert(entry)
            GeneratedSummary.duplicateHeadnoteDraft(id: entryValue.headnoteSummaryId, to: entry, in: context)
        }

        return snapshot
    }

    /// A saved search's results at a smart collection's limit (``resultLimit``), for the snapshot and for every resolve
    /// (`CollectionContentResolver.smartRefs(for:)`).
    ///
    /// - Throws: What a reader can be told (``CollectionSearchError/thrown(for:running:)``), or a `CancellationError`.
    static func resultRefs(of parameters: SearchParameters,
                           searchService: SearchService) async throws -> [SmartCollectionDocumentRef] {
        do {
            return try await documentRefs(parameters: parameters, searchService: searchService, limit: resultLimit)
        } catch {
            throw CollectionSearchError.thrown(for: error, running: parameters)
        }
    }

    /// Runs `smart`'s saved search and inserts its static snapshot (D8) in the active project, then saves: the one
    /// sequence the Collections list, the Mac's Collections window and, since L44, a smart collection's own editor run
    /// (the Collections design's §4.5), each of which opens the result. Non-destructive: the smart collection is
    /// untouched.
    ///
    /// - Throws: `CollectionResolveError.searchServiceUnavailable` where Search is not ready, `.savedSearchMissing`
    ///   where the linked saved search is gone, and `.savedSearchTagDeleted` where a deleted tag left it with nothing
    ///   (L174), each in the words the export says them in; ``CollectionSearchError`` where the search didn't run; or
    ///   `ModelContext.TakenBack` where the snapshot couldn't be saved. ``sentence(for:)`` says each.
    /// - Returns: The snapshot.
    @MainActor
    static func createFromLinkedSearch(of smart: Collection, appState: AppState,
                                       in context: ModelContext) async throws -> Collection {
        guard let searchId = smart.savedSearchId else { throw CollectionResolveError.savedSearchMissing }
        guard let searchService = appState.searchService else { throw appState.whyNoSearchService }
        let descriptor = FetchDescriptor<SavedSearch>(predicate: #Predicate { $0.id == searchId })
        guard let savedSearch = try? context.fetch(descriptor).first else {
            throw CollectionResolveError.savedSearchMissing
        }
        // The saved search's run is FRUSCoreKit's (FRUS Explorer Light, S18b), at a smart collection's limit. Its person
        // is found in the index as it stands, as Search finds them (#2210).
        let parameters = await savedSearch.searchParameters.findingPerson(using: appState.personMentionStore)
        let refs = try await resultRefs(of: parameters, searchService: searchService)
            .map { (documentId: $0.documentId, volumeId: $0.volumeId) }
        if refs.isEmpty, appState.filtersByDeletedTag(parameters.userTagIds, in: context) {
            throw CollectionResolveError.savedSearchTagDeleted
        }
        // Row L198: all of it, or nothing.
        return try context.addingAllOrNothing {
            let snapshot = create(from: smart, results: refs, into: context)
            if let pid = appState.activeProjectId, !snapshot.projectIds.contains(pid) {
                snapshot.projectIds.append(pid)
            }
            return snapshot
        } save: {
            try context.save()
        }
    }

    /// What *Couldn’t Create Snapshot* says of `error`: that it couldn't be saved, or why the saved search didn't run (row
    /// L198, issue 2403; the owner's answer 978).
    static func sentence(for error: any Error) -> String {
        guard let failed = error as? ModelContext.TakenBack else { return CollectionSearchError.sentence(for: error) }
        FailureWords.note(failed.underlying, "Saving a snapshot")
        return String(localized: "collection.snapshot.error.notSaved",
                      defaultValue: "The app couldn’t save the snapshot, so nothing was added. Make sure this device has free space, then try again.")
    }
}

// MARK: - CollectionSearchError

/// A smart collection's saved search couldn't be run (row L198, issue 2403; the owner's answer 978).
///
/// Thrown where the search is run, so that each screen that needs a smart collection's documents says the same: its
/// preview, its export and what that will print, its snapshot and *Add to Archives Visit…*. They read "The operation
/// couldn’t be completed. (FRUSExplorer.FTS5Error error 0.)" until then.
enum CollectionSearchError: ReadableError, Equatable {
    /// The index couldn't be read.
    case notRun

    var errorDescription: String? {
        String(localized: "collection.resolve.error.search",
               defaultValue: "The app couldn’t run this collection’s saved search. Try again in a moment, or index the volumes again if this keeps happening.")
    }

    /// What is thrown for `error`, met while a saved search ran: what a search with nothing to look for says in Search
    /// (`SearchQueryRefusal`), and ``notRun`` for anything of the index's. A cancelled run stays one.
    static func thrown(for error: any Error, running parameters: SearchParameters) -> any Error {
        if error is CancellationError { return error }
        let readable = SearchQueryRefusal.readable(error, for: parameters)
        if readable is any ReadableError { return readable }
        FailureWords.note(error, "Running a smart collection’s search")
        return notRun
    }

    /// What a reader is told where a collection's documents couldn't be found. Only the search can fail with an error that
    /// isn't the app's own, so its sentence stands for any other.
    static func sentence(for error: any Error) -> String {
        FailureWords.sentence(for: error, "Finding a collection’s documents") { _ in notRun.errorDescription ?? "" }
    }
}

extension AppState {

    /// Why there is no search to run a saved search with: the app is still starting, or its index wouldn't open, which
    /// waiting doesn't mend. A smart collection said "Search is not ready yet. Try again in a moment." of both until row L198
    /// (issue 2407).
    var whyNoSearchService: any Error {
        searchIndexFailure == nil ? CollectionResolveError.searchServiceUnavailable : BrowserIndexingError.pipelineUnavailable
    }
}
