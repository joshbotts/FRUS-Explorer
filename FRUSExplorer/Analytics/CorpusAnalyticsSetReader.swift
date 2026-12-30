// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import SwiftUI
import SwiftData

// MARK: - CorpusChartSet

/// The set of documents that a chart of Corpus Analytics is kept to, as the reader's choice is remembered (row L194): one of
/// their own, by its record, or the documents a search looked in, by its filters. What it came to when it was last read is a
/// ``CorpusAnalyticsSetReader/Outcome``.
///
/// Version history:
///   1.0 — 2026-12-30: row L194
enum CorpusChartSet: Hashable, Sendable {

    /// A tag, a collection, a working corpus or a saved search.
    case record(ReaderSetRecord)
    /// The documents a search looked in.
    case search(AnalyticsSearchScope)

    /// The set that a hand-over or a saved chart names, or `nil` for one that counts volumes, or everything.
    init?(record: ReaderSetRecord?, search: AnalyticsSearchScope?) {
        if let record {
            self = .record(record)
        } else if let search {
            self = .search(search)
        } else {
            return nil
        }
    }

    /// The reader's set it is, or `nil` for a search.
    var record: ReaderSetRecord? {
        if case .record(let record) = self { return record }
        return nil
    }

    /// The search it is, or `nil` for one of the reader's sets.
    var search: AnalyticsSearchScope? {
        if case .search(let search) = self { return search }
        return nil
    }

    /// The record that an open chart follows: the set's own, or that of the set the search was inside.
    var followed: ReaderSetRecord? { record ?? search?.set }
}

// MARK: - CorpusChartScope

/// What a chart of Corpus Analytics counts: every indexed volume, the volumes chosen, or a set of documents, with what the
/// scope's button reads and, for a set, what it came to when it was read.
///
/// One value, so that a choice of one kind lets go of the others, and so that a test can drive what the chart's link opens and
/// what its lines count.
///
/// Version history:
///   1.0 — 2026-12-30: row L194
struct CorpusChartScope: Equatable {

    /// The volumes chosen, or `nil`. Never none: a choice of no volume is every volume.
    private(set) var volumeIds: [String]?
    /// The set, or `nil` for volumes and for everything.
    private(set) var set: CorpusChartSet?
    /// What the scope's button reads, or `nil` for every indexed volume.
    private(set) var label: String?
    /// What ``set`` came to, or `nil` until it has been read.
    private(set) var outcome: CorpusAnalyticsSetReader.Outcome?

    /// Every indexed volume.
    init() {}

    /// The scope that a hand-over or a saved chart names.
    ///
    /// - Parameters:
    ///   - volumeIds: Its volumes, or `nil`.
    ///   - label: What its button reads.
    ///   - record: The reader's set it is, or `nil`.
    ///   - search: The search it is, or `nil`.
    init(volumeIds: [String]?, label: String?, record: ReaderSetRecord?, search: AnalyticsSearchScope?) {
        if let set = CorpusChartSet(record: record, search: search) {
            choose(set, label: label)
        } else {
            choose(volumeIds: volumeIds, label: label)
        }
    }

    /// Counts the volumes chosen, or every volume.
    mutating func choose(volumeIds ids: [String]?, label: String?) {
        self = CorpusChartScope()
        guard let ids, !ids.isEmpty else { return }
        volumeIds = ids
        self.label = label
    }

    /// Counts a set, once it has been read. Choosing the same one again has it read again.
    mutating func choose(_ set: CorpusChartSet, label: String?) {
        self = CorpusChartScope()
        self.set = set
        self.label = label
    }

    /// Takes what the set came to.
    ///
    /// - Parameters:
    ///   - outcome: What was read.
    ///   - name: The set's name as it stands, or `nil` for one that has gone, which keeps the name it had.
    mutating func take(_ outcome: CorpusAnalyticsSetReader.Outcome, name: String?) {
        guard set != nil else { return }
        self.outcome = outcome
        if let name { label = name }
    }

    /// Whether it leaves out any indexed document.
    var isNarrowed: Bool { volumeIds != nil || set != nil }

    /// The set as it was read, or `nil` for volumes, and until it has been.
    var reading: CorpusAnalyticsSetReading? { outcome?.reading }

    /// What the analytics service counts, or `nil` for a set that hasn't been read.
    var counted: CorpusAnalyticsScope? {
        self.set == nil ? CorpusAnalyticsScope(volumeIds: volumeIds) : reading?.scope
    }

    /// How many volumes the chart looks in, which the line beside its link counts out of.
    ///
    /// - Parameter indexed: The volumes this device has indexed.
    func searchedVolumeCount(indexed: Set<String>) -> Int {
        if set != nil { return reading?.documents.volumeIds.count ?? 0 }
        return volumeIds.map { indexed.intersection($0).count } ?? indexed.count
    }

    /// What a link of the chart's opens: the term, in the documents that the chart counts.
    ///
    /// - Parameters:
    ///   - term: The committed term.
    ///   - years: The years to ask for, or `nil` where the chart's leave none of the scope's out.
    ///   - bar: The volumes of a bar that was tapped, or `nil` for the link over the chart. Only those of the scope's are
    ///     opened, since the bar counts no others: until row L194 a tap on a subseries opened every volume of it.
    /// - Returns: The search, or `nil` until the set has been read.
    func destination(term: String, years: ClosedRange<Int>?, bar: [String]? = nil) -> AnalyticsSearchHandoff.Destination? {
        guard let set else {
            guard let bar else {
                return AnalyticsSearchHandoff.destination(term: term, years: years, volumeIds: volumeIds, set: nil)
            }
            let inScope = volumeIds.map { Set($0).intersection(bar).sorted() } ?? bar
            // No volume at all would be no filter at all.
            return AnalyticsSearchHandoff.destination(term: term, years: years, volumeIds: inScope.isEmpty ? bar : inScope, set: nil)
        }
        guard let outcome else { return nil }
        let charted: AnalyticsSearchHandoff.ChartedSet = switch set {
        case .record(let record): .record(record, name: label ?? "", reading: outcome.reading)
        case .search(let search): .search(outcome.search ?? search, inside: outcome.inside)
        }
        return AnalyticsSearchHandoff.destination(term: term, years: years, volumeIds: bar, set: charted)
    }

    /// The set as the chart's saved files name it, or `nil` for volumes, and until it has been read.
    ///
    /// - Parameter resources: The app's data files, which name a subject area that narrowed a search.
    func countedSet(resources: IndexingResources) -> CorpusAnalyticsExport.CountedSet? {
        guard let set, let reading else { return nil }
        return switch set {
        case .record: CorpusAnalyticsExport.CountedSet(reading, name: label ?? "")
        case .search(let search):
            CorpusAnalyticsExport.CountedSet(search: outcome?.search ?? search, reading: reading, resources: resources)
        }
    }
}

// MARK: - CorpusAnalyticsSetReader

/// Reads the set of documents that a chart counts, from the reader's records as they stand and by this device's search.
///
/// **It reads the same four records as the maps do,** through their reader (``SemanticMapScopeReader``): a tag's documents are
/// its assignments, a collection's are those its entries name, a working corpus's are the ones it holds. Two things differ.
/// The chart counts text, so it leaves out the documents of volumes this device hasn't indexed, and says how many those are.
/// And a saved search is read whole, where the maps and the word clouds take its first 1,000 results: a count over the first
/// thousand of 16,000 would be of nothing a reader could name.
///
/// **A saved search runs with its parameters as they were saved,** any set of documents among them (the owner's answer 1037),
/// so one saved inside a working corpus is counted inside it, as the maps have it.
///
/// Version history:
///   1.0 — 2026-12-30: row L194
@MainActor
struct CorpusAnalyticsSetReader {

    /// The maps' reader, over the same records, with this device's search and its people.
    let records: SemanticMapScopeReader
    /// The volumes this device has indexed.
    let indexedVolumeIds: Set<String>

    /// A set as the chart counts it.
    struct Outcome: Equatable {
        /// Its documents, and how they were read.
        let reading: CorpusAnalyticsSetReading
        /// For a search, the set it was inside, as Search names it, which the chart's link opens Search inside again.
        var inside: NamedDocumentSet?
        /// For a search, the search as the index was asked for it: its set by the name it has now, and the person that it
        /// filters by under the number they have now. A chart is saved with the search as it was, and Search finds the person
        /// again as it runs, so the link's count has to as well.
        var search: AnalyticsSearchScope?
    }

    /// Reads a set.
    ///
    /// - Parameter set: The set.
    /// - Returns: What it came to. A search inside a set that has nothing to count comes to that set, which is what is wrong
    ///   with it.
    /// - Throws: `CancellationError` when the task is cancelled, and what the index throws when it can't say which documents a
    ///   search looked in. A saved search that couldn't run isn't thrown: its reading says so.
    func read(_ set: CorpusChartSet) async throws -> Outcome {
        switch set {
        case .record(let record):
            return Outcome(reading: try await read(record))
        case .search(let search):
            var inside: NamedDocumentSet?
            if let record = search.set {
                let reading = try await read(record)
                guard !reading.documents.isEmpty else { return Outcome(reading: reading) }
                inside = NamedDocumentSet(record: record, name: name(of: record) ?? search.setName ?? "",
                                          documentKeys: reading.documentKeys)
            }
            guard let service = records.searchService else { throw CancellationError() }
            let parameters = await search.parameters(insideSet: inside?.documentKeys)
                .findingPerson(using: records.personMentionStore)
            let keys = try await service.documentKeysAllowed(by: parameters)
            try Task.checkCancellation()
            return Outcome(reading: CorpusAnalyticsSetReading(
                kind: nil, documentKeys: keys, source: .search(searchedVolumes: indexedVolumeIds.count, keptFirst: nil),
                indexedVolumeIds: indexedVolumeIds), inside: inside, search: AnalyticsSearchScope(parameters, inside: inside))
        }
    }

    /// Whether reading a set runs a saved search, which the chart says while it waits for it.
    func runsASavedSearch(_ set: CorpusChartSet) -> Bool {
        guard let record = set.followed, let kind = record.kind else { return false }
        return records.savedSearch(readFor: kind, id: record.id) != nil
    }

    /// The name of one of the reader's sets as it stands, or `nil` for one that has gone.
    func name(of record: ReaderSetRecord) -> String? {
        record.kind.flatMap { records.name(of: $0, id: record.id) }
    }

    /// Reads one of the reader's own sets, whole.
    private func read(_ record: ReaderSetRecord) async throws -> CorpusAnalyticsSetReading {
        // A kind this build doesn't have can only be in a chart saved by a later one.
        guard let kind = record.kind else { return none(nil, .gone) }
        if let reading = records.readWithoutSearching(kind, id: record.id) {
            return CorpusAnalyticsSetReading(reading, indexedVolumeIds: indexedVolumeIds)
        }
        guard let saved = records.savedSearch(readFor: kind, id: record.id) else {
            return none(kind, kind == .collection ? .linkedSearchGone : .gone)
        }
        guard let service = records.searchService else { return none(kind, .searchFailed) }
        let parameters = await saved.searchParameters.findingPerson(using: records.personMentionStore)
        do {
            let keys = try await service.matchKeys(parameters: parameters)
            try Task.checkCancellation()
            return CorpusAnalyticsSetReading(
                kind: kind, documentKeys: keys, source: .search(searchedVolumes: indexedVolumeIds.count, keptFirst: nil),
                indexedVolumeIds: indexedVolumeIds)
        } catch {
            if Task.isCancelled { throw CancellationError() }
            #if DEBUG
            print("[CorpusAnalyticsSetReader] the saved search could not run: \(error)")
            #endif
            return none(kind, .searchFailed)
        }
    }

    /// A set with no documents, and why.
    private func none(_ kind: ReaderSetRecord.Kind?, _ source: SemanticMapScopeReading.Source) -> CorpusAnalyticsSetReading {
        CorpusAnalyticsSetReading(kind: kind, documentKeys: [String](), source: source, indexedVolumeIds: indexedVolumeIds)
    }
}

// MARK: - ReaderSetObserver

/// Says when one of the reader's sets changes while a chart of it is open: a document tagged, an entry added to a collection,
/// the set deleted, here or on another device (the owner's answer 1018: an open chart follows its set).
///
/// Mounted behind the chart, so it lives as long as the chart is of that set, and live: `@Query` follows the shared container,
/// so a tag given in another window reaches it once it's saved. Each query asks for the one record's id. The ids of two kinds
/// of record are never alike, so the queries of the other kinds find nothing.
///
/// A working corpus doesn't change once it's saved, and is followed for its deletion.
///
/// Version history:
///   1.0 — 2026-12-30: row L194
struct ReaderSetObserver: View {

    /// Called whenever the set's documents, or whether it's there, are no longer what they were.
    private let onChange: () -> Void

    @Query private var tags: [UserTag]
    @Query private var assignments: [DocumentTagAssignment]
    @Query private var collections: [Collection]
    @Query private var entries: [CollectionEntry]
    @Query private var corpora: [WorkingCorpus]
    @Query private var savedSearches: [SavedSearch]

    /// Follows a set.
    ///
    /// - Parameters:
    ///   - record: The set. The host gives the view the record as its identity, so that another set starts afresh.
    ///   - onChange: Called on a change.
    init(_ record: ReaderSetRecord, onChange: @escaping () -> Void) {
        self.onChange = onChange
        let id = record.id
        _tags = Query(filter: #Predicate<UserTag> { $0.id == id })
        _assignments = Query(filter: #Predicate<DocumentTagAssignment> { $0.tagId == id })
        _collections = Query(filter: #Predicate<Collection> { $0.id == id })
        _entries = Query(filter: #Predicate<CollectionEntry> { $0.collectionId == id })
        _corpora = Query(filter: #Predicate<WorkingCorpus> { $0.id == id })
        _savedSearches = Query(filter: #Predicate<SavedSearch> { $0.id == id })
    }

    /// What the chart reads of the set, as one number, of which only a change is used.
    private var fingerprint: Int {
        var hasher = Hasher()
        hasher.combine([tags.isEmpty, collections.isEmpty, corpora.isEmpty, savedSearches.isEmpty])
        hasher.combine(Set(assignments.map { "\($0.volumeId)/\($0.documentId)" }))
        hasher.combine(ResearchDocumentAggregation.distinctDocumentKeys(in: entries))
        hasher.combine(collections.first?.savedSearchId)
        return hasher.finalize()
    }

    var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .accessibilityHidden(true)
            .onChange(of: fingerprint) { onChange() }
    }
}
