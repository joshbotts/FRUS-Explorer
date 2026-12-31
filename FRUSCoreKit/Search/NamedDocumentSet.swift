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

// MARK: - ReaderSetRecord

/// One of the reader's own sets, by its record's kind and id: a tag, a collection, a working corpus or a saved search. The
/// maps name a set so (row L77), and since row L194 so do Corpus Analytics and Search.
public typealias ReaderSetRecord = SemanticMapScopeRecord

// MARK: - NamedDocumentSet

/// A set of documents that a search runs inside, with the name that Search gives it over its results.
///
/// Until row L194 the one set Search could name was a working corpus, chosen in Filters. A chart or a word cloud of a
/// collection, or of a saved search, opens Search inside it too, and Search has to say so.
///
/// **It holds the documents and not only the record**, so that the set stays as it was while the search is on screen, as an
/// applied working corpus does, whatever becomes of the record. A set with no ``record`` is the documents alone: those that
/// another search looked in, or a set whose record has been deleted.
///
/// Version history:
///   1.0 — 2026-12-30: row L194
public struct NamedDocumentSet: Equatable, Sendable {
    /// The reader's set it is, or `nil` for documents that no record of theirs names.
    public let record: ReaderSetRecord?
    /// Its name, which stands in quotation marks over the results.
    public let name: String
    /// Its documents, as `"volumeId/documentId"`: those that this device has indexed. None is a set that holds nothing, and
    /// a search inside it finds nothing.
    public let documentKeys: [String]
    /// What is known of whether a working corpus was cut short when it was saved, which the results' header says. `nil` for
    /// any other set.
    public var capture: CorpusCaptureTruncation?

    /// Creates a set.
    ///
    /// - Parameters:
    ///   - record: The reader's set it is, or `nil`.
    ///   - name: Its name.
    ///   - documentKeys: Its documents.
    ///   - capture: For a working corpus, whether it was cut short when it was saved.
    public init(record: ReaderSetRecord?, name: String, documentKeys: [String], capture: CorpusCaptureTruncation? = nil) {
        self.record = record
        self.name = name
        self.documentKeys = documentKeys
        self.capture = capture
    }

    /// The working corpus's id, where the set is one, which the search log records.
    public var workingCorpusId: UUID? { record?.kind == .workingCorpus ? record?.id : nil }
}

// MARK: - DocumentSetCopy

/// What Search says of the set it runs inside: over the results, on the button that leaves it, and in Filters.
///
/// Version history:
///   1.0 — 2026-12-30: row L194, the owner's answer 1023; the words for a working corpus are the ones it had
public enum DocumentSetCopy {

    /// Over the results, and in Filters: Inside “Berlin airlift”.
    public static func banner(_ name: String) -> String {
        String(format: String(localized: "search.corpusScope.label %@", defaultValue: "Inside “%@”"), name)
    }

    /// The button that leaves the set, in Filters, and what VoiceOver says of the ✕.
    ///
    /// - Parameter kind: The kind of set, or `nil` for the documents another search looked in, which is left as a held list is.
    /// - Returns: The words.
    public static func leave(_ kind: ReaderSetRecord.Kind?) -> String {
        switch kind {
        case .workingCorpus:
            String(localized: "search.corpusScope.clear.a11y", defaultValue: "Leave this working corpus")
        case .collection:
            String(localized: "search.setScope.leave.collection", defaultValue: "Leave this collection")
        case .savedSearch:
            String(localized: "search.setScope.leave.savedSearch", defaultValue: "Leave this saved search")
        case .tag, nil:
            stopSearching
        }
    }

    /// The Mac's help on the ✕.
    ///
    /// - Parameter kind: The kind of set, or `nil` for the documents another search looked in.
    /// - Returns: The words.
    public static func leaveHelp(_ kind: ReaderSetRecord.Kind?) -> String {
        switch kind {
        case .workingCorpus:
            String(localized: "search.corpusScope.clear.help",
                   defaultValue: "Leave this working corpus and search the full scope again")
        case .collection:
            String(localized: "search.setScope.leave.collection.help",
                   defaultValue: "Leave this collection and search the full scope again")
        case .savedSearch:
            String(localized: "search.setScope.leave.savedSearch.help",
                   defaultValue: "Leave this saved search and search the full scope again")
        case .tag, nil:
            stopSearching
        }
    }

    /// A held list's own words for leaving it, which suit a set that is another search's documents. (A tag is never such a
    /// set: Search has a filter for it.)
    private static var stopSearching: String {
        String(localized: "search.layer.leave.a11y", defaultValue: "Stop searching within these results")
    }
}
