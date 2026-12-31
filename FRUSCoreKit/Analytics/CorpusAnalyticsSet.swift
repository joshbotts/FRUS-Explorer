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

// MARK: - CorpusAnalyticsSetReading

/// What the set that Corpus Analytics counts came to when it was read on this device (row L194): one of the reader's own, or
/// the documents a search looked in.
///
/// The chart counts text, so it counts the documents of the volumes this device has indexed, and says how many of the set
/// that leaves out. Whether a document is indexed is decided by its volume, as `WorkingCorpusResolver` decides it.
///
/// Version history:
///   1.0 — 2026-12-30: row L194
public struct CorpusAnalyticsSetReading: Equatable, Sendable {

    /// The kind of set, or `nil` for the documents a search looked in.
    public let kind: ReaderSetRecord.Kind?
    /// How it was read, or why it has no documents.
    public let source: SemanticMapScopeReading.Source
    /// How many documents it names, those in volumes this device hasn't indexed among them.
    public let total: Int
    /// The documents to count: those in volumes this device has indexed.
    public let documents: CorpusAnalyticsDocuments
    /// The same documents, as `"volumeId/documentId"`, for the search that a link of the chart's opens inside them.
    public let documentKeys: [String]

    /// Reads a set.
    ///
    /// - Parameters:
    ///   - kind: The kind of set, or `nil` for the documents a search looked in.
    ///   - documentKeys: Every document it names, as `"volumeId/documentId"`.
    ///   - source: How it was read.
    ///   - indexedVolumeIds: The volumes this device has indexed.
    public init(kind: ReaderSetRecord.Kind?, documentKeys: some Sequence<String>, source: SemanticMapScopeReading.Source,
                indexedVolumeIds: Set<String>) {
        let named = CorpusAnalyticsDocuments(documentKeys: documentKeys)
        self.kind = kind
        self.source = source
        total = named.count
        let keys = WorkingCorpusResolver(indexedVolumeIds: indexedVolumeIds).resolve(documentKeys: named.documentKeys).indexedKeys
        self.documentKeys = keys
        documents = keys.count == named.count ? named : CorpusAnalyticsDocuments(documentKeys: keys)
    }

    /// Reads one of the reader's sets as the maps read it, without the documents of volumes this device hasn't indexed.
    ///
    /// - Parameters:
    ///   - reading: The set, with every document that its record names.
    ///   - indexedVolumeIds: The volumes this device has indexed.
    public init(_ reading: SemanticMapScopeReading, indexedVolumeIds: Set<String>) {
        self.init(kind: reading.kind, documentKeys: reading.documentKeys, source: reading.source,
                  indexedVolumeIds: indexedVolumeIds)
    }

    /// What the chart counts.
    public var scope: CorpusAnalyticsScope { .documents(documents) }

    /// How many of its documents are in volumes this device hasn't indexed.
    public var notIndexed: Int { total - documents.count }
}

// MARK: - AnalyticsSearchScope

/// The documents a search looked in, as what a chart counts (row L194, the owner's answer 1019): the search's filters, kept
/// without its words, which are the chart's term.
///
/// The reader narrows a search in many ways at once, and a chart takes one scope. So where a search was narrowed by more
/// than the chart has a scope for, the chart counts exactly the documents the filters let through, and its scope's button
/// reads *Your search*.
///
/// **It keeps the filters and not their documents,** so that a saved chart, or a window that opens again, asks the index as
/// it stands. One of the reader's sets is kept by its record. Only documents that nothing names are kept as they are: a held
/// list's, or a project's history.
///
/// Version history:
///   1.0 — 2026-12-30: row L194
public struct AnalyticsSearchScope: Codable, Equatable, Hashable, Sendable {

    /// The search's filters: which documents it looked in, less any set of documents, which is ``set`` or ``documents``. It
    /// has no words, and it doesn't say whether the reader's notes and summaries were searched, since a chart reads the
    /// documents' own text.
    public let filters: SearchParameters
    /// The set of the reader's that the search was inside, or `nil`.
    public let set: ReaderSetRecord?
    /// The set's name as Search showed it.
    public let setName: String?
    /// The documents the search was kept to, where they aren't one of the reader's sets, or `nil` for a search that wasn't.
    public let documents: CorpusAnalyticsDocuments?

    /// The documents that a search looked in.
    ///
    /// - Parameters:
    ///   - parameters: The search, as it ran.
    ///   - set: The set it ran inside as Search names it, or `nil`. It's kept by its record only where it was all that kept the
    ///     search to certain documents: with a held list as well, what's kept is the documents that both allow.
    public init(_ parameters: SearchParameters, inside set: NamedDocumentSet?) {
        var filters = parameters
        filters.keywords = nil
        filters.phrase = nil
        filters.prefixWildcard = nil
        filters.excludedTerms = []
        filters.booleanMode = .and
        filters.documentIds = nil
        filters.includeDocumentText = true
        filters.includeSummaries = false
        filters.includeNotes = false
        self.filters = filters
        if let record = set?.record, parameters.documentIds == set?.documentKeys {
            self.set = record
            setName = set?.name
            documents = nil
        } else {
            self.set = nil
            setName = nil
            documents = parameters.documentIds.map { CorpusAnalyticsDocuments(documentKeys: $0) }
        }
    }

    /// The search's filters as one search asks them of the index: with the documents of the set it was inside, or the ones it
    /// was kept to.
    ///
    /// - Parameter setKeys: The documents of ``set`` as they stand, or `nil` where there is no set.
    /// - Returns: The filters, with no words.
    public func parameters(insideSet setKeys: [String]?) -> SearchParameters {
        var parameters = filters
        parameters.documentIds = documents.map(\.documentKeys) ?? setKeys
        return parameters
    }

    /// The filters have no hash of their own, so two scopes that differ in one of them alone can share one.
    public func hash(into hasher: inout Hasher) {
        hasher.combine(set)
        hasher.combine(filters.volumeIds)
        hasher.combine(filters.personRollupId)
        hasher.combine(documents?.count)
    }
}
