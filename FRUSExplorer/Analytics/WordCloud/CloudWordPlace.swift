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

import Foundation
import SwiftData

// MARK: - CloudWordPlace

/// The documents a word cloud is made of, as a chart and a search can be kept to them (row L194, the owner's answer 1016): what
/// *Analyze within this corpus* and *Search within this corpus* look in, from a word's menu.
///
/// Until then only the clouds of whole volumes had the chart, since a chart took no other scope, and none had the search.
/// *Search for this term*, from the cloud of a working corpus of 282 documents, searched 321,000.
///
/// Version history:
///   1.0 — 2026-12-30: row L194; the reading of a volume scope and of a subject area is `WordCloudView`'s own, moved here
enum CloudWordPlace: Equatable {

    /// Whole volumes: a volume, a subseries, a volume scope or a subject area. Never none, which would be every volume (#258).
    case volumes([String])
    /// One of the reader's sets: a tag, a collection, a working corpus or a saved search.
    case set(ReaderSetRecord)
    /// The documents dated in a range of days. A chart goes by whole years, so it can't be kept to them.
    case dates(DateRange)

    /// What a cloud is made of, or `nil` for one with nothing to add to its menu: every indexed volume, which the older items
    /// look in; a single document, which a search would list; and volumes that can't be told.
    ///
    /// - Parameters:
    ///   - scope: The cloud's scope.
    ///   - volumeIdsOfSubseries: The volumes of a subseries.
    ///   - context: The reader's records, for a volume scope's.
    ///   - indexedVolumeIds: The volumes this device has indexed.
    @MainActor
    init?(_ scope: WordCloudScope, volumeIdsOfSubseries: (String) -> [String], in context: ModelContext, indexedVolumeIds: Set<String>) {
        let volumeIds: [String]
        switch scope {
        case .corpus, .document:
            return nil
        case .collection(let id):
            self = .set(ReaderSetRecord(kind: .collection, id: id))
            return
        case .userTag(let id):
            self = .set(ReaderSetRecord(kind: .tag, id: id))
            return
        case .savedSearch(let id):
            self = .set(ReaderSetRecord(kind: .savedSearch, id: id))
            return
        case .workingCorpus(let id):
            self = .set(ReaderSetRecord(kind: .workingCorpus, id: id))
            return
        case .dateRange(let start, let end):
            self = .dates(DateRange(earliest: start, latest: end))
            return
        case .volume(let id):
            volumeIds = [id]
        case .subseries(let id):
            volumeIds = volumeIdsOfSubseries(id)
        case .customScope(let id):
            var descriptor = FetchDescriptor<CustomVolumeScope>(predicate: #Predicate { $0.id == id })
            descriptor.fetchLimit = 1
            guard let record = try? context.fetch(descriptor).first,
                  case .resolved(let ids) = CustomScopeResolver.indexedResolution(memberVolumeIds: record.volumeIds, indexed: indexedVolumeIds)
            else { return nil }
            volumeIds = ids.sorted()
        case .subjectCategory(let category, let subcategory):
            // #308 Phase 3: the COMPLETE volume-grain map when the document index is bundled — the
            // profile map is top-15 per volume (10.8% of memberships). Falls back to profiles.
            let resolved = DocumentSubjectStore.shared?.subjectsByVolume ?? VolumeSubjectProfilesStore.shared?.resolvedByVolume ?? [:]
            volumeIds = (subcategory.map { ScopeFacets.volumeIds(forCategory: category, subcategory: $0, resolvedByVolume: resolved) }
                ?? ScopeFacets.volumeIds(forCategory: category, resolvedByVolume: resolved)).sorted()
        }
        guard !volumeIds.isEmpty else { return nil }
        self = .volumes(volumeIds)
    }

    // MARK: - What it opens

    /// The chart of a query over the cloud's documents, or `nil` for a range of dates.
    ///
    /// - Parameters:
    ///   - query: The word, as the cloud counts it (`CloudWordSearch`).
    ///   - title: The cloud's title, which the chart's scope takes for its name, or `nil` for one with none.
    func chart(of query: String, title: String?) -> AnalyticsParameters? {
        switch self {
        case .volumes(let ids): AnalyticsParameters(term: query, scopeVolumeIds: ids, scopeLabel: title)
        case .set(let record): AnalyticsParameters(term: query, scopeLabel: title, scopeRecord: record)
        case .dates: nil
        }
    }

    /// The search for a query in the cloud's documents. A tag goes as Search's own tag filter. Any other set goes beside the
    /// search and not in it (``setToSearchInside``).
    ///
    /// - Parameters:
    ///   - query: The word, as the cloud counts it.
    ///   - indexedVolumeIds: The volumes this device has indexed, which are all that the cloud counted.
    func search(for query: String, indexedVolumeIds: Set<String>) -> SearchParameters {
        switch self {
        case .volumes(let ids):
            let indexed = ids.filter(indexedVolumeIds.contains)
            return SearchParameters(keywords: query, volumeIds: indexed.isEmpty ? ids : indexed)
        case .set(let record):
            return SearchParameters(keywords: query, userTagIds: record.kind == .tag ? [record.id.uuidString] : [])
        case .dates(let range):
            return SearchParameters(keywords: query, dateRange: range)
        }
    }

    /// The set that the search runs inside, which has to be read for its documents first, or `nil` for a search whose filters
    /// say it all.
    var setToSearchInside: ReaderSetRecord? {
        guard case .set(let record) = self, record.kind != .tag else { return nil }
        return record
    }

    /// What *Search within this corpus* comes to, once the cloud's set has been read.
    enum Handover: Equatable {
        /// A search for Search to open, and the set it runs inside, where it has one.
        case search(SearchParameters, inside: NamedDocumentSet?)
        /// No search, since there's nothing to look in: why, in a sentence.
        case nothing(String)
    }

    /// The search that *Search within this corpus* opens, with the set's documents, or the reason that there's none.
    ///
    /// The set is read as it stands when the item is chosen, and not as the cloud counted it. It can have been deleted or
    /// emptied since, and a saved search can fail to run. **Search isn't opened then**: inside a set of nothing it finds
    /// nothing, and says only that, as it does of a word that isn't there.
    ///
    /// - Parameters:
    ///   - query: The word, as the cloud counts it.
    ///   - reader: Reads the set, as it reads one for a chart: whole, where the cloud took a search's first 1,000 results.
    ///   - title: The cloud's title, for a set with no name to give.
    /// - Returns: What it comes to, or `nil` when the task is cancelled.
    @MainActor
    func handover(of query: String, reader: CorpusAnalyticsSetReader, title: String) async -> Handover? {
        let parameters = search(for: query, indexedVolumeIds: reader.indexedVolumeIds)
        guard let record = setToSearchInside else { return .search(parameters, inside: nil) }
        guard let reading = try? await reader.read(.record(record)).reading else { return nil }
        if let why = CorpusAnalyticsCopy.whyNothing(in: reading) { return .nothing(why) }
        return .search(parameters, inside: NamedDocumentSet(record: record, name: reader.name(of: record) ?? title,
                                                            documentKeys: reading.documentKeys))
    }

    // MARK: - The menu's words

    /// *Analyze within this corpus*, worded for what the cloud is made of, or `nil` for one that has no such chart.
    static func analyzeLabel(for scope: WordCloudScope) -> String? {
        switch scope {
        case .volume:
            String(localized: "wordcloud.word.analyze.volume", defaultValue: "Analyze within this volume")
        case .subseries:
            String(localized: "wordcloud.word.analyze.subseries", defaultValue: "Analyze within this subseries")
        case .customScope:
            String(localized: "wordcloud.word.analyze.customScope", defaultValue: "Analyze within this scope")
        case .subjectCategory:
            String(localized: "wordcloud.word.analyze.subject", defaultValue: "Analyze within this subject")
        case .workingCorpus:
            String(localized: "wordcloud.word.analyze.workingCorpus", defaultValue: "Analyze within this corpus")
        case .userTag:
            String(localized: "wordcloud.word.analyze.tag", defaultValue: "Analyze within this tag")
        case .collection:
            String(localized: "wordcloud.word.analyze.collection", defaultValue: "Analyze within this collection")
        case .savedSearch:
            String(localized: "wordcloud.word.analyze.savedSearch", defaultValue: "Analyze within this saved search")
        case .corpus, .document, .dateRange:
            nil
        }
    }

    /// *Search within this corpus*, worded in the same way, or `nil` for a cloud of every volume or of one document.
    static func searchLabel(for scope: WordCloudScope) -> String? {
        switch scope {
        case .volume:
            String(localized: "wordcloud.word.search.volume", defaultValue: "Search within this volume")
        case .subseries:
            String(localized: "wordcloud.word.search.subseries", defaultValue: "Search within this subseries")
        case .customScope:
            String(localized: "wordcloud.word.search.customScope", defaultValue: "Search within this scope")
        case .subjectCategory:
            String(localized: "wordcloud.word.search.subject", defaultValue: "Search within this subject")
        case .workingCorpus:
            String(localized: "wordcloud.word.search.workingCorpus", defaultValue: "Search within this corpus")
        case .userTag:
            String(localized: "wordcloud.word.search.tag", defaultValue: "Search within this tag")
        case .collection:
            String(localized: "wordcloud.word.search.collection", defaultValue: "Search within this collection")
        case .savedSearch:
            String(localized: "wordcloud.word.search.savedSearch", defaultValue: "Search within this saved search")
        case .dateRange:
            String(localized: "wordcloud.word.search.dates", defaultValue: "Search within these dates")
        case .corpus, .document:
            nil
        }
    }
}
