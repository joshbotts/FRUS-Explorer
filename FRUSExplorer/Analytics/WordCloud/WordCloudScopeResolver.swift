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
///   1.5 — 2026-12-12: #2210 (L124) — a saved search by person finds its person in the index as it stands
///          (`personMentionStore`), as Search does when it is opened
///   1.6 — 2026-12-22: L172 (the owner's answers 740 and 786) — a date range is every document dated in it, where it was
///          the earliest 5,000; and a saved search counted in part says how much of it (`searchCut`)
///   1.7 — 2026-12-30: L194 — a collection linked to a saved search is that search's results, which are what it prints, where
///          it was the documents that such a collection leaves out, and so nothing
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
        /// How much of a saved search the keys are, where it has more results than the cloud counts (L172), which the
        /// cloud says under its title and in its exports. So for a collection linked to one. `nil` for every other scope, and
        /// for a search counted whole.
        var searchCut: SavedSearchCut? = nil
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
    /// The index's people, among whom a saved search by person finds its person (#2210); `nil` for a caller that
    /// resolves no saved search.
    var personMentionStore: PersonMentionStore? = nil

    /// Resolves `scope` to its title and document keys.
    /// - Parameter scope: The scope to resolve.
    /// - Returns: The resolved title + keys (or corpus flag).
    func resolve(_ scope: WordCloudScope) async throws -> Resolved {
        switch scope {
        case let .document(volumeId, documentId):
            let title = manifestStore.entry(forVolumeId: volumeId)?.displayTitle ?? volumeId
            return Resolved(
                scope: scope, title: title,
                keys: [WordCloudDocumentKey(volumeId: volumeId, documentId: documentId)],
                isCorpus: false
            )

        case let .volume(volumeId):
            let title = manifestStore.entry(forVolumeId: volumeId)?.displayTitle ?? volumeId
            return Resolved(scope: scope, title: title,
                            keys: try await keys(forVolume: volumeId), isCorpus: false)

        case let .subseries(subseriesId):
            let volumeIds = manifestStore.citableEntries
                .filter { $0.subseries == subseriesId }
                .map(\.volumeId)
            var keys: [WordCloudDocumentKey] = []
            for volumeId in volumeIds {
                keys.append(contentsOf: try await self.keys(forVolume: volumeId))
            }
            return Resolved(scope: scope, title: subseriesId, keys: keys, isCorpus: false)

        case .corpus:
            // The cloud folds every document indexed on this device, so its title says so (row Copy-2a, the owner's
            // answer 266: "Entire Corpus" read as the whole series, on screen and on the export's title).
            return Resolved(
                scope: scope,
                title: String(localized: "wordcloud.scope.corpus.v2", defaultValue: "All Indexed Volumes"),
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
            // One linked to a saved search holds that search's results, and prints nothing that was added to it by hand
            // (`SmartCollectionRule`). Its cloud read the entries, and came out empty (L194). A search that has been deleted
            // leaves it with nothing.
            if let searchId = collection?.savedSearchId {
                guard let saved = try savedSearch(searchId) else {
                    return Resolved(scope: scope, title: title, keys: [], isCorpus: false)
                }
                let found = try await results(of: saved)
                return Resolved(scope: scope, title: title, keys: found.keys, isCorpus: false, searchCut: found.cut)
            }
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
            let saved = try savedSearch(id)
            let title = saved?.name ?? String(localized: "wordcloud.scope.search",
                                              defaultValue: "Saved search")
            guard let saved else { return Resolved(scope: scope, title: title, keys: [], isCorpus: false) }
            let found = try await results(of: saved)
            return Resolved(scope: scope, title: title, keys: found.keys, isCorpus: false, searchCut: found.cut)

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
            // Every document dated in the range (L172, the owner's answer 740). It was the earliest 5,000, under the
            // whole range's title: 1961 to 1963, which holds 10,892, stopped at April 14, 1962, six months before the
            // Cuban missile crisis. The read is Chronology's own for the save of a range, which takes the documents its
            // list does, with no limit and none of their display fields.
            let range = DateRange(earliest: startISO, latest: endISO)
            let entries = (try await pipeline?.documentDatesInDateRange(range)) ?? []
            let keys = entries.map { WordCloudDocumentKey(volumeId: $0.volumeId, documentId: $0.documentId) }
            return Resolved(
                scope: scope,
                title: WordCloudScope.dateRangeTitle(startISO: startISO, endISO: endISO),
                keys: keys, isCorpus: false
            )
        }
    }

    /// A working corpus's `"volumeId/documentId"` keys as the count's keys, split at the first `/`, in their order; a
    /// key with no `/` is skipped, never invented into a document (`CorporaAxis.volumeSections`' rule).
    static func documentKeys(_ composite: [String]) -> [WordCloudDocumentKey] {
        composite.compactMap { key in
            let parts = key.split(separator: "/", maxSplits: 1)
            guard parts.count == 2 else { return nil }
            return WordCloudDocumentKey(volumeId: String(parts[0]), documentId: String(parts[1]))
        }
    }

    /// A saved search's record, or `nil` for one that has been deleted.
    private func savedSearch(_ id: UUID) throws -> SavedSearch? {
        var descriptor = FetchDescriptor<SavedSearch>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    /// The results of a saved search that a cloud counts, its first 1,000 (`SavedSearchCut.limit`), and how much of it they
    /// are where it has more.
    private func results(of saved: SavedSearch) async throws -> (keys: [WordCloudDocumentKey], cut: SavedSearchCut?) {
        guard let searchService else { return ([], nil) }
        let parameters = await saved.searchParameters.findingPerson(using: personMentionStore)
        let limit = SavedSearchCut.limit
        let results = try await searchService.search(parameters: parameters, limit: limit)
        let keys = results.map { WordCloudDocumentKey(volumeId: $0.volumeId, documentId: $0.documentId) }
        // A list as long as the limit may be a longer one cut (L172). The search gives only what it was asked
        // for, so its count is a second read, of the same match under the same filters. One that fails fails
        // the cloud, as the search itself would: a cloud that can't tell doesn't pass for the whole search.
        guard results.count >= limit else { return (keys, nil) }
        return (keys, SavedSearchCut(counted: results.count,
                                     total: try await searchService.searchCount(parameters: parameters)))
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

// MARK: - SemanticMapScopeReader (L77)

/// Reads one of the reader's own sets for the semantic map (row L77 of the plan of record from 2026-11-25, #2120): the
/// documents a tag, a collection, a working corpus or a saved search names, as `"volumeId/documentId"` keys, and how
/// they were read (`SemanticMapScopeReading`, the kit's), which the map's sentence says.
///
/// **Beside the word cloud's resolver, reading the same four records another way, on purpose.** The cloud counts its
/// documents' text, so it keeps only the documents this device has indexed: a working corpus's indexed keys, and a tag's
/// documents from the index's copy of its assignments (`document_cache.user_tag_ids`), which holds only volumes indexed
/// here. The map reads no text and draws the whole series from its bundled artifact, so it keeps every document a
/// record names, and a document of a volume not on this device is drawn where the map places it:
/// - **a tag**: its assignments (`DocumentTagAssignment`), which sync with the reader's research (the owner's to choose,
///   against the index's copy: the plan of record's §4);
/// - **a collection**: the distinct documents its document and passage entries name
///   (`ResearchDocumentAggregation.distinctDocumentKeys`), never a heading, a note block or a generated block; or, for a
///   collection linked to a saved search, that search's results, which are what it prints (`SmartCollectionRule`);
/// - **a working corpus**: its keys.
///
/// A saved search can only be run, and a search reaches only the volumes indexed on this device. It's read to the limit
/// the cloud reads it to (`SavedSearchCut.limit`); the reading says how many volumes that was, and whether the limit was
/// reached.
///
/// **A record that has gone**, deleted here or on another device, reads as no documents, never as the whole series, as
/// the cloud reads a collection or a corpus that has gone.
///
/// Version history:
///   1.0 — 2026-11-30: L77 — initial implementation
///   1.1 — 2026-12-12: #2210 (L124) — a saved search by person finds its person in the index as it stands
///          (`personMentionStore`), as Search does when it is opened
///   1.2 — 2026-12-30 (row L194): `savedSearch(readFor:id:)`, which Corpus Analytics' reader asks too
@MainActor
struct SemanticMapScopeReader {

    /// SwiftData context for the four records.
    let modelContext: ModelContext
    /// The search service that runs a saved search, or `nil` before this device has one.
    let searchService: SearchService?
    /// How many volumes this device has indexed (`AppState.indexedVolumeIds`), which is all a search reaches.
    let indexedVolumeCount: Int
    /// The index's people, among whom a saved search by person finds its person (#2210); `nil` where there are none to
    /// read.
    var personMentionStore: PersonMentionStore? = nil

    /// Reads a set from its record alone: a tag, a working corpus, a collection not linked to a saved search, or any
    /// set whose record has gone.
    ///
    /// - Parameters:
    ///   - kind: The kind of set.
    ///   - id: Its record's id.
    /// - Returns: The reading, or `nil` for a set that must be searched, which ``read(_:id:)`` runs.
    func readWithoutSearching(_ kind: SemanticMapScopeRecord.Kind, id: UUID) -> SemanticMapScopeReading? {
        switch kind {
        case .tag:
            guard let tag = fetch(UserTag.self, #Predicate<UserTag> { $0.id == id }) else { return gone(kind) }
            let tagId = tag.id
            let assignments = (try? modelContext.fetch(FetchDescriptor<DocumentTagAssignment>(
                predicate: #Predicate { $0.tagId == tagId }))) ?? []
            let keys = Set(assignments.map { "\($0.volumeId)/\($0.documentId)" })
            return SemanticMapScopeReading(kind: kind, documentKeys: keys.sorted(), source: .record)
        case .collection:
            guard let collection = fetch(Collection.self, #Predicate<Collection> { $0.id == id }) else { return gone(kind) }
            guard collection.savedSearchId == nil else { return nil }
            let keys = ResearchDocumentAggregation.distinctDocumentKeys(in: collection.documentEntries ?? [])
            return SemanticMapScopeReading(kind: kind, documentKeys: keys.sorted(), source: .record)
        case .workingCorpus:
            guard let corpus = fetch(WorkingCorpus.self, #Predicate<WorkingCorpus> { $0.id == id }) else { return gone(kind) }
            return SemanticMapScopeReading(kind: kind, documentKeys: corpus.documentKeys, source: .record)
        case .savedSearch:
            guard fetch(SavedSearch.self, #Predicate<SavedSearch> { $0.id == id }) != nil else { return gone(kind) }
            return nil
        }
    }

    /// Reads a set, running its search where it has one.
    ///
    /// - Parameters:
    ///   - kind: The kind of set.
    ///   - id: Its record's id.
    /// - Returns: The reading.
    func read(_ kind: SemanticMapScopeRecord.Kind, id: UUID) async -> SemanticMapScopeReading {
        if let reading = readWithoutSearching(kind, id: id) { return reading }
        guard let saved = savedSearch(readFor: kind, id: id) else {
            return SemanticMapScopeReading(kind: kind, documentKeys: [],
                                           source: kind == .collection ? .linkedSearchGone : .gone)
        }
        guard let searchService else {
            return SemanticMapScopeReading(kind: kind, documentKeys: [], source: .searchFailed)
        }
        let limit = SavedSearchCut.limit
        do {
            let results = try await searchService.search(
                parameters: saved.searchParameters.findingPerson(using: personMentionStore), limit: limit)
            return SemanticMapScopeReading(
                kind: kind, documentKeys: results.map { "\($0.volumeId)/\($0.documentId)" },
                source: .search(searchedVolumes: indexedVolumeCount,
                                keptFirst: results.count >= limit ? limit : nil))
        } catch {
            #if DEBUG
            print("[SemanticMapScopeReader] the saved search could not run: \(error)")
            #endif
            return SemanticMapScopeReading(kind: kind, documentKeys: [], source: .searchFailed)
        }
    }

    /// The saved search that a set ``readWithoutSearching(_:id:)`` has no answer for is read by: itself, or the one a
    /// collection follows. `nil` where that search has gone.
    ///
    /// - Parameters:
    ///   - kind: The kind of set.
    ///   - id: Its record's id.
    /// - Returns: The search.
    func savedSearch(readFor kind: SemanticMapScopeRecord.Kind, id: UUID) -> SavedSearch? {
        let searchId: UUID? = switch kind {
        case .savedSearch: id
        case .collection: fetch(Collection.self, #Predicate<Collection> { $0.id == id })?.savedSearchId
        case .tag, .workingCorpus: nil
        }
        guard let searchId else { return nil }
        return fetch(SavedSearch.self, #Predicate<SavedSearch> { $0.id == searchId })
    }

    /// A set's name as its item in the map's menu reads it, or `nil` for one whose record has gone.
    ///
    /// - Parameters:
    ///   - kind: The kind of set.
    ///   - id: Its record's id.
    /// - Returns: The name.
    func name(of kind: SemanticMapScopeRecord.Kind, id: UUID) -> String? {
        switch kind {
        case .tag: return fetch(UserTag.self, #Predicate<UserTag> { $0.id == id }).map(Self.name(of:))
        case .collection: return fetch(Collection.self, #Predicate<Collection> { $0.id == id }).map(Self.name(of:))
        case .workingCorpus: return fetch(WorkingCorpus.self, #Predicate<WorkingCorpus> { $0.id == id }).map(Self.name(of:))
        case .savedSearch: return fetch(SavedSearch.self, #Predicate<SavedSearch> { $0.id == id }).map(Self.name(of:))
        }
    }

    /// A tag's name in the menu.
    static func name(of tag: UserTag) -> String { tag.name }

    /// A collection's name in the menu: the name its rows print, "Untitled Collection" for one with none.
    static func name(of collection: Collection) -> String {
        CollectionEditorNaming.listName(savedName: collection.name)
    }

    /// A working corpus's name in the menu, as its rows read it.
    static func name(of corpus: WorkingCorpus) -> String { CorporaAxis.displayName(corpus) }

    /// A saved search's name in the menu, "Untitled" for one with none, as the word cloud's scope menu names one.
    static func name(of search: SavedSearch) -> String {
        search.name.isEmpty
            ? String(localized: "semanticMap.scope.research.untitled", defaultValue: "Untitled")
            : search.name
    }

    /// The kind's own name, as the word cloud's scope menu names it: the title of its list in *Your Research*, and the
    /// name of a set whose record has gone and whose request carried none.
    ///
    /// - Parameter kind: The kind of set.
    /// - Returns: The name.
    static func kindName(_ kind: SemanticMapScopeRecord.Kind) -> String {
        switch kind {
        case .tag: return String(localized: "semanticMap.scope.set.kind.tag", defaultValue: "Tag")
        case .collection: return String(localized: "semanticMap.scope.set.kind.collection", defaultValue: "Collection")
        case .workingCorpus:
            return String(localized: "semanticMap.scope.set.kind.workingCorpus", defaultValue: "Working Corpus")
        case .savedSearch: return String(localized: "semanticMap.scope.set.kind.savedSearch", defaultValue: "Saved Search")
        }
    }

    /// A set whose record has gone: no documents.
    private func gone(_ kind: SemanticMapScopeRecord.Kind) -> SemanticMapScopeReading {
        SemanticMapScopeReading(kind: kind, documentKeys: [], source: .gone)
    }

    /// The first record of a type that matches, or `nil`.
    private func fetch<Model: PersistentModel>(_ type: Model.Type, _ predicate: Predicate<Model>) -> Model? {
        var descriptor = FetchDescriptor<Model>(predicate: predicate)
        descriptor.fetchLimit = 1
        return try? modelContext.fetch(descriptor).first
    }
}
