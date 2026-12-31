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

// MARK: - CorpusAnalyticsScope

/// Which documents ``CorpusAnalyticsService`` counts: every indexed one, those of some volumes, or a set of documents.
///
/// It takes the place of the optional set of volumes that each of the service's methods took until row L194. That read an
/// empty set as no scope at all, which suits a choice of volumes and is wrong for a set of the reader's: the chart of a tag
/// that is on no document would have been the whole series' chart. Here each case says what it is, and a set with nothing in
/// it counts nothing.
///
/// Version history:
///   1.0 — 2026-12-30: row L194 (the owner's answers 748 and 749)
public enum CorpusAnalyticsScope: Equatable, Sendable {
    /// Every indexed document.
    case everything
    /// The documents of these volumes: none of them, for an empty set.
    case volumes(Set<String>)
    /// These documents, those of them that the index holds.
    case documents(CorpusAnalyticsDocuments)

    /// The scope that a choice of volumes makes, where none chosen means every volume, as the scope's button and
    /// `SearchParameters.volumeIds` have it.
    ///
    /// - Parameter volumeIds: The volumes chosen, or none for every one.
    public init(volumeIds: Set<String>) {
        self = volumeIds.isEmpty ? .everything : .volumes(volumeIds)
    }

    /// The same for a list, or for no list, which is every volume.
    public init(volumeIds: [String]?) {
        self.init(volumeIds: Set(volumeIds ?? []))
    }

    /// Whether the scope holds no document, whatever the index does, so that there is nothing to read.
    var isEmpty: Bool {
        switch self {
        case .everything: false
        case .volumes(let ids): ids.isEmpty
        case .documents(let documents): documents.isEmpty
        }
    }

    /// Whether the scope holds a document.
    ///
    /// - Parameters:
    ///   - volumeId: The document's volume.
    ///   - documentId: Its id in the volume.
    func contains(volumeId: String, documentId: String) -> Bool {
        switch self {
        case .everything: true
        case .volumes(let ids): ids.contains(volumeId)
        case .documents(let documents): documents.contains(volumeId: volumeId, documentId: documentId)
        }
    }

    /// What tells this scope from another in the service's caches, or `nil` for everything, whose results are kept under the
    /// term alone.
    var cacheKey: String? {
        switch self {
        case .everything: nil
        case .volumes(let ids): ids.sorted().joined(separator: "|")
        case .documents(let documents): documents.cacheKey
        }
    }
}

// MARK: - CorpusAnalyticsDocuments

/// A set of documents to chart, held so that asking for one of them costs two lookups and no new string.
///
/// Every matching document of a term is asked about, up to 321,749 of them, and so is every document of the index for the
/// other side of a share.
///
/// Version history:
///   1.0 — 2026-12-30: row L194
public struct CorpusAnalyticsDocuments: Equatable, Sendable {

    /// The ids of the documents, by volume.
    private let idsByVolume: [String: Set<String>]
    /// How many documents there are, each once.
    public let count: Int
    /// What tells this set from another in a cache that lives no longer than the process: the same documents make the same
    /// key, in whatever order they came, and a set that gains or loses one has another. The ids themselves would make a key
    /// of 300,000 characters for a working corpus of 15,000 documents.
    let cacheKey: String

    /// Creates a set.
    ///
    /// - Parameter documentKeys: The documents, as `"volumeId/documentId"`. One named twice is one document, and a key with
    ///   no slash in it names none.
    public init(documentKeys: some Sequence<String>) {
        var ids: [String: Set<String>] = [:]
        for key in documentKeys {
            guard let slash = key.utf8.firstIndex(of: UInt8(ascii: "/")) else { continue }
            ids[String(key[..<slash]), default: []].insert(String(key[key.index(after: slash)...]))
        }
        self.init(idsByVolume: ids)
    }

    /// Creates a set from its documents' ids, by volume.
    private init(idsByVolume: [String: Set<String>]) {
        self.idsByVolume = idsByVolume
        count = idsByVolume.values.reduce(0) { $0 + $1.count }
        cacheKey = "documents:\(count):\(idsByVolume.hashValue)"
    }

    /// No documents.
    public static let none = CorpusAnalyticsDocuments(documentKeys: [])

    /// Whether there are none.
    public var isEmpty: Bool { count == 0 }

    /// The volumes they are in.
    public var volumeIds: Set<String> { Set(idsByVolume.keys) }

    /// Whether the set holds a document.
    ///
    /// - Parameters:
    ///   - volumeId: The document's volume.
    ///   - documentId: Its id in the volume.
    public func contains(volumeId: String, documentId: String) -> Bool {
        idsByVolume[volumeId]?.contains(documentId) ?? false
    }

    /// The documents, as `"volumeId/documentId"`, in order of volume and then of id.
    public var documentKeys: [String] {
        idsByVolume.sorted { $0.key < $1.key }.flatMap { volume in volume.value.sorted().map { "\(volume.key)/\($0)" } }
    }
}

/// Written as each volume's list of ids, a fifth of the length of the keys: a chart of a search can be saved, or keyed to a
/// window, with the documents the search was kept to.
extension CorpusAnalyticsDocuments: Codable {
    public init(from decoder: any Decoder) throws {
        self.init(idsByVolume: try decoder.singleValueContainer().decode([String: Set<String>].self))
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(idsByVolume.mapValues { $0.sorted() })
    }
}

// MARK: - IndexedDocumentDate

/// An indexed document with the date the index stores for it (`IndexingPipeline.allDocumentKeysWithDates()`).
///
/// Version history:
///   1.0 — 2026-12-30: row L194, in place of a tuple, with the front matter's mark
public struct IndexedDocumentDate: Sendable {
    /// The document's volume.
    public let volumeId: String
    /// Its id in the volume.
    public let documentId: String
    /// Its stored day, as `yyyy-MM-dd`, or `nil` for a page with no date.
    public let dateISO: String?
    /// Whether it is front matter that the volume's editors wrote, such as a preface or a list of sources: dated, if at all,
    /// by when they wrote it. A historical text that stands in the front of a volume is not.
    public let isEditorsFrontMatter: Bool

    /// Creates a row.
    public init(volumeId: String, documentId: String, dateISO: String?, isEditorsFrontMatter: Bool) {
        self.volumeId = volumeId
        self.documentId = documentId
        self.dateISO = dateISO
        self.isEditorsFrontMatter = isEditorsFrontMatter
    }
}
