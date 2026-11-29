// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData

/// Resolves a `WordCloudScope` into the concrete set of document keys (and a
/// human-readable title) that `WordFrequencyService` needs.
///
/// Resolution runs on the main actor because five of the scopes
/// (`.collection`, `.userTag`, `.savedSearch`, `.customScope`, `.workingCorpus`) read SwiftData
/// and/or re-run a search. The FTS-backed scopes (`.document`, `.volume`,
/// `.subseries`) read the index; `.corpus` is left for the service to enumerate so
/// its (potentially enormous) key list is never materialised on the main actor.
///
/// Version history:
///   1.0 — Word Cloud feature: initial implementation
///   1.1 — #258 Phase 5: `.customScope` — per-member-volume key enumeration (the
///          indexed grain by construction: un-indexed members contribute no rows,
///          so the cloud's existing "no indexed text in this scope yet" empty state
///          is the honest `.noIndexedMembers` rendering, never an inversion);
///          a dangling id keeps the generic-title + empty-keys pattern
///   1.2 — #1359 review: a collection scope titles an unnamed collection through
///          `CollectionEditorNaming.listName` ("Untitled Collection"), not a blank string
///   1.3 — 2026-09-30: #1483 — the corpus scope is titled "Entire Corpus", as the scope menu
///          and bar spell it under the same key
///   1.4 — 2026-11-29: L65 — `.workingCorpus`: the record by its id, its name through `CorporaAxis.displayName`, its
///          documents those this device has indexed (`indexedVolumeIds`), and what it amounts to here (`coverage`)
@MainActor
struct WordCloudScopeResolver {

    /// The resolved scope: its title and either an explicit key set or the corpus flag.
    struct Resolved: Sendable {
        /// The originating scope.
        let scope: WordCloudScope
        /// Human-readable title for the cloud (volume/collection/tag/search name, etc.).
        let title: String
        /// The documents whose text feeds the cloud. Empty when `isCorpus` is true.
        let keys: [WordCloudDocumentKey]
        /// When true, the caller should use `WordFrequencyService.corpusTopTerms`.
        let isCorpus: Bool
        /// What a working corpus amounts to on this device (L65): how many of its documents are indexed here, which
        /// the cloud says beside its count and in its exports. `nil` for every other scope, and for a corpus whose
        /// record has gone.
        var coverage: WorkingCorpusResolution? = nil
    }

    /// Manifest store for volume/subseries titles and membership.
    let manifestStore: ManifestStore
    /// Indexing pipeline for FTS-backed document enumeration.
    let pipeline: IndexingPipeline?
    /// Search service used to re-run saved searches.
    let searchService: SearchService?
    /// SwiftData context for collections, tags, saved searches, volume scopes and working corpora.
    let modelContext: ModelContext
    /// The volumes this device has indexed (`AppState.indexedVolumeIds`), against which a working corpus's documents
    /// are read (L65). A corpus may name documents in volumes this device has not indexed, and the count reads the
    /// index; empty for a caller that resolves no working corpus.
    var indexedVolumeIds: Set<String> = []

    /// Resolves `scope` to its title and document keys.
    /// - Parameter scope: The scope to resolve.
    /// - Returns: The resolved title + keys (or corpus flag).
    func resolve(_ scope: WordCloudScope) async throws -> Resolved {
        switch scope {
        case let .document(volumeId, documentId):
            let title = manifestStore.entry(forVolumeId: volumeId)?.title ?? volumeId
            return Resolved(
                scope: scope, title: title,
                keys: [WordCloudDocumentKey(volumeId: volumeId, documentId: documentId)],
                isCorpus: false
            )

        case let .volume(volumeId):
            let title = manifestStore.entry(forVolumeId: volumeId)?.title ?? volumeId
            return Resolved(scope: scope, title: title,
                            keys: try await keys(forVolume: volumeId), isCorpus: false)

        case let .subseries(subseriesId):
            let volumeIds = manifestStore.bundledEntries
                .filter { $0.subseries == subseriesId }
                .map(\.volumeId)
            var keys: [WordCloudDocumentKey] = []
            for volumeId in volumeIds {
                keys.append(contentsOf: try await self.keys(forVolume: volumeId))
            }
            return Resolved(scope: scope, title: subseriesId, keys: keys, isCorpus: false)

        case .corpus:
            return Resolved(
                scope: scope,
                title: String(localized: "wordcloud.scope.corpus", defaultValue: "Entire Corpus"),
                keys: [], isCorpus: true
            )

        case let .collection(id):
            var descriptor = FetchDescriptor<Collection>(predicate: #Predicate { $0.id == id })
            descriptor.fetchLimit = 1
            let collection = try modelContext.fetch(descriptor).first
            // An unnamed collection (a new one whose editor waits in the background Collections tab) reads
            // "Untitled Collection", the same label the picker and the rail give it — never a blank heading.
            let title = collection.map { CollectionEditorNaming.listName(savedName: $0.name) }
                ?? String(localized: "wordcloud.scope.collection", defaultValue: "Collection")
            let keys = (collection?.documentEntries ?? []).map {
                WordCloudDocumentKey(volumeId: $0.volumeId, documentId: $0.documentId)
            }
            return Resolved(scope: scope, title: title, keys: keys, isCorpus: false)

        case let .userTag(id):
            var descriptor = FetchDescriptor<UserTag>(predicate: #Predicate { $0.id == id })
            descriptor.fetchLimit = 1
            let tag = try modelContext.fetch(descriptor).first
            let title = tag?.name ?? String(localized: "wordcloud.scope.tag", defaultValue: "Tag")
            let keys = (try await pipeline?.documentKeys(forUserTagId: id.uuidString)) ?? []
            return Resolved(scope: scope, title: title, keys: keys, isCorpus: false)

        case let .savedSearch(id):
            var descriptor = FetchDescriptor<SavedSearch>(predicate: #Predicate { $0.id == id })
            descriptor.fetchLimit = 1
            let saved = try modelContext.fetch(descriptor).first
            let title = saved?.name ?? String(localized: "wordcloud.scope.search",
                                              defaultValue: "Saved search")
            var keys: [WordCloudDocumentKey] = []
            if let saved, let searchService {
                let results = try await searchService.search(
                    parameters: saved.searchParameters,
                    limit: SearchViewModel.searchHardLimit
                )
                keys = results.map { WordCloudDocumentKey(volumeId: $0.volumeId, documentId: $0.documentId) }
            }
            return Resolved(scope: scope, title: title, keys: keys, isCorpus: false)

        case let .customScope(id):
            // #258 Phase 5. Dereference the record (never copy the member list into the
            // scope value — sketch §8-Q3); a dangling id (deleted on another device)
            // yields the generic title + empty keys, matching `.collection`'s pattern —
            // an explicitly empty cloud, never a fallback to `.corpus`. Members are raw
            // manifest ids, so key enumeration per volume IS the indexed-grain
            // intersection: `keys(forVolume:)` returns nothing for un-indexed volumes.
            var descriptor = FetchDescriptor<CustomVolumeScope>(
                predicate: #Predicate { $0.id == id })
            descriptor.fetchLimit = 1
            let record = try modelContext.fetch(descriptor).first
            let title = record?.name ?? String(localized: "wordcloud.scope.customScope",
                                               defaultValue: "Volume Scope")
            var keys: [WordCloudDocumentKey] = []
            for volumeId in record?.volumeIds ?? [] {
                keys.append(contentsOf: try await self.keys(forVolume: volumeId))
            }
            return Resolved(scope: scope, title: title, keys: keys, isCorpus: false)

        case let .workingCorpus(id):
            // L65. The record by its id, never a copy of its keys: a corpus stays fixed once captured (decision 265).
            // A record deleted here or on another device gives the generic title and no documents, as a collection's
            // does, and never the whole series. The documents are those whose volume this device has indexed, by
            // `WorkingCorpusResolver`'s rule, which the coverage sentence beside the count is worded from, so the two
            // read one set.
            var descriptor = FetchDescriptor<WorkingCorpus>(predicate: #Predicate { $0.id == id })
            descriptor.fetchLimit = 1
            guard let record = try modelContext.fetch(descriptor).first else {
                return Resolved(scope: scope,
                                title: String(localized: "wordcloud.scope.workingCorpus",
                                              defaultValue: "Working Corpus"),
                                keys: [], isCorpus: false)
            }
            let coverage = WorkingCorpusResolver(indexedVolumeIds: indexedVolumeIds).resolve(record)
            return Resolved(scope: scope, title: CorporaAxis.displayName(record),
                            keys: Self.documentKeys(coverage.indexedKeys), isCorpus: false, coverage: coverage)

        case let .subjectCategory(category, subcategory):
            // #308 Phase 1 (F6): the word-cloud arm of the detected-topic facets. The bundled
            // volume-subject profiles are volume-grain, so this resolves like `.subseries` —
            // category (optionally + sub-category) → volume set → per-volume keys. An empty
            // volume set (category absent, e.g. the profiles index is unavailable) yields an
            // explicitly empty cloud, never a `.corpus` fallback; `keys(forVolume:)` per volume
            // IS the indexed-grain intersection.
            // #308 Phase 3: the COMPLETE volume-grain map when the document index is bundled — the
        // profile map is top-15 per volume (10.8% of memberships). Falls back to profiles.
            let resolved = DocumentSubjectStore.shared?.subjectsByVolume
                ?? VolumeSubjectProfilesStore.shared?.resolvedByVolume ?? [:]
            let volumeIds: Set<String>
            if let subcategory {
                volumeIds = ScopeFacets.volumeIds(forCategory: category, subcategory: subcategory,
                                                  resolvedByVolume: resolved)
            } else {
                volumeIds = ScopeFacets.volumeIds(forCategory: category, resolvedByVolume: resolved)
            }
            var keys: [WordCloudDocumentKey] = []
            for volumeId in volumeIds.sorted() {
                keys.append(contentsOf: try await self.keys(forVolume: volumeId))
            }
            let title = subcategory.map { "\(category) · \($0)" } ?? category
            return Resolved(scope: scope, title: title, keys: keys, isCorpus: false)

        case let .dateRange(startISO, endISO):
            let range = DateRange(earliest: startISO, latest: endISO)
            let rows = (try await pipeline?.documentsInDateRange(
                range, scopeVolumeIds: nil, ascending: true, limit: Self.dateRangeKeyLimit)) ?? []
            let keys = rows.map { WordCloudDocumentKey(volumeId: $0.volumeId, documentId: $0.documentId) }
            return Resolved(
                scope: scope,
                title: WordCloudScope.dateRangeTitle(startISO: startISO, endISO: endISO),
                keys: keys, isCorpus: false
            )
        }
    }

    /// Hard cap on documents pulled for a date-range cloud, mirroring the Chronology
    /// browser's load limit so a very wide range stays responsive.
    private static let dateRangeKeyLimit = 5000

    /// A working corpus's `"volumeId/documentId"` keys as the count's keys, split at the first `/`, in their order; a
    /// key with no `/` is skipped, never invented into a document (`CorporaAxis.volumeSections`' rule).
    static func documentKeys(_ composite: [String]) -> [WordCloudDocumentKey] {
        composite.compactMap { key in
            let parts = key.split(separator: "/", maxSplits: 1)
            guard parts.count == 2 else { return nil }
            return WordCloudDocumentKey(volumeId: String(parts[0]), documentId: String(parts[1]))
        }
    }

    /// Document keys for one volume, or an empty array when the volume isn't indexed.
    private func keys(forVolume volumeId: String) async throws -> [WordCloudDocumentKey] {
        let entries = (try await pipeline?.documents(forVolume: volumeId)) ?? []
        return entries.map { WordCloudDocumentKey(volumeId: $0.volumeId, documentId: $0.documentId) }
    }
}

// MARK: - WorkingCorpusCloudChoice

/// A working corpus as the word cloud's menus offer it (L65): its name, with how many of its documents this device
/// has indexed, and whether it can be chosen.
///
/// The cloud reads the index, so a corpus none of whose documents is indexed here is listed and cannot be chosen, as
/// a volume scope with no volume indexed is in the scope menu (`WordCloudScopeBar.customScopeItem`): its cloud could
/// only be empty. A corpus's rows in Settings and in Browse offer *Word Cloud* on the same condition.
///
/// Version history:
///   1.0 — 2026-11-29: L65: initial implementation
struct WorkingCorpusCloudChoice: Equatable {

    /// The menu item's words: *Berlin 1961 (142 of 267 indexed)*, or *Berlin 1961 — none indexed yet*.
    let title: String
    /// Whether choosing it opens a cloud: some document of the corpus is indexed on this device.
    let isEnabled: Bool

    /// The choice for a corpus called `name` that amounts to `coverage` on this device.
    ///
    /// - Parameters:
    ///   - name: The corpus's name, as its rows show it (`CorporaAxis.displayName`).
    ///   - coverage: The corpus resolved against this device's index.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    init(name: String, coverage: WorkingCorpusResolution, locale: Locale = .autoupdatingCurrent) {
        isEnabled = coverage.indexedCount > 0
        if isEnabled {
            title = String(format: String(localized: "wordcloud.scope.workingCorpus.item %@ %@ %@",
                                          defaultValue: "%1$@ (%2$@ of %3$@ indexed)"),
                           name, coverage.indexedCount.formatted(.number.locale(locale)),
                           coverage.totalCount.formatted(.number.locale(locale)))
        } else {
            title = String(format: String(localized: "wordcloud.scope.workingCorpus.none %@",
                                          defaultValue: "%@ — none indexed yet"), name)
        }
    }

    /// The choice for `corpus` on a device that has indexed `indexedVolumeIds`.
    init(_ corpus: WorkingCorpus, indexedVolumeIds: Set<String>) {
        self.init(name: CorporaAxis.displayName(corpus),
                  coverage: WorkingCorpusResolver(indexedVolumeIds: indexedVolumeIds).resolve(corpus))
    }
}
