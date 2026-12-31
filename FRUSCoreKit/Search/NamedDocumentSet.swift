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
/// another search looked in, or those that a search was saved with, where no corpus of the reader's holds just them
/// (``savedWithASearch(_:)``).
///
/// Version history:
///   1.0 — 2026-12-30: row L194
///   1.1 — 2026-12-31 (row L195, the owner's answer 1037): the documents that a search was saved with, which have no name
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

    /// The documents that a search was saved with, where no corpus of the reader's holds just them: a corpus deleted since, a
    /// collection as it was that day, or a project's *History* (row L195). No name says what they are, so Search says how many.
    ///
    /// They are all of them, and not only the ones indexed here, as every other set's are. So the count is the same on each
    /// device, and a search saved again from inside them keeps them all. One that isn't indexed finds nothing.
    ///
    /// - Parameter documentKeys: The documents.
    /// - Returns: The set.
    public static func savedWithASearch(_ documentKeys: [String]) -> NamedDocumentSet {
        NamedDocumentSet(record: nil, name: "", documentKeys: documentKeys)
    }

    /// Whether it's the documents that a search was saved with (``savedWithASearch(_:)``), which have no name.
    public var isWhatASearchWasSavedWith: Bool { record == nil && name.isEmpty }
}

// MARK: - ProjectDocumentsLeftOut

/// The documents that a search saved with *Only new to this project* leaves out: the ones its project had that day (row L195, the
/// owner's answer 1037).
///
/// Version history:
///   1.0 — 2026-12-31 (row L195): initial implementation
public struct ProjectDocumentsLeftOut: Equatable, Sendable {
    /// The documents, as `"volumeId/documentId"`.
    public let documentKeys: [String]
    /// When the search was saved, or `nil` where its record doesn't say.
    public let asOf: Date?

    /// Creates the list.
    ///
    /// - Parameters:
    ///   - documentKeys: The documents.
    ///   - asOf: When the search was saved.
    public init(documentKeys: [String], asOf: Date?) {
        self.documentKeys = documentKeys
        self.asOf = asOf
    }
}

// MARK: - SavedSearchGates

/// What kept a saved search to certain documents when it was saved, beside its filters: the set it was inside, and the documents
/// it left out. Search takes both up again when it's opened (row L195, the owner's answer 1037).
///
/// Until then Search dropped them, while the search's word cloud, its maps, its *NEW* and a smart collection that followed it all
/// kept them. A search for *withdraw* saved inside a working corpus of 282 documents gave a cloud of 68, and opened on 26,600.
///
/// **The search's own list of documents says which corpus it was,** so nothing more is stored. A corpus's documents never change
/// once it's saved, so a corpus that holds exactly these is the one, whatever it's called now. Where none does, the search runs
/// inside the documents alone.
///
/// Version history:
///   1.0 — 2026-12-31 (row L195): initial implementation
public struct SavedSearchGates: Equatable, Sendable {
    /// The set it runs inside, or `nil` for a search saved outside any.
    public let set: NamedDocumentSet?
    /// The documents it leaves out, or `nil` for none.
    public let leftOut: ProjectDocumentsLeftOut?

    /// The gates of a saved search.
    ///
    /// - Parameters:
    ///   - parameters: The search, as it was saved.
    ///   - date: When it was saved.
    ///   - corpora: The reader's working corpora, as they are now. Two with the same documents are one set by two names, and the
    ///     first given is the one named.
    ///   - indexedVolumeIds: The volumes this device has indexed, in which a corpus is searched.
    public init(of parameters: SearchParameters, savedOn date: Date?, corpora: [WorkingCorpusSource], indexedVolumeIds: Set<String>) {
        if let saved = parameters.documentIds {
            let documents = Set(saved)
            // Compared as sets: a corpus brought in from a JSON file can hold a document twice. The count only saves making a set of
            // one that's too small.
            let corpus = documents.isEmpty ? nil : corpora.first {
                $0.documentKeys.count >= documents.count && Set($0.documentKeys) == documents
            }
            set = corpus.map {
                NamedDocumentSet(
                    record: ReaderSetRecord(kind: .workingCorpus, id: $0.id), name: $0.name,
                    documentKeys: WorkingCorpusResolver(indexedVolumeIds: indexedVolumeIds).resolve(documentKeys: $0.documentKeys).indexedKeys,
                    capture: $0.truncation)
            } ?? .savedWithASearch(saved)
        } else {
            set = nil
        }
        // An empty list leaves nothing out.
        leftOut = parameters.excludeDocumentIds.flatMap { $0.isEmpty ? nil : ProjectDocumentsLeftOut(documentKeys: $0, asOf: date) }
    }
}

// MARK: - DocumentSetCopy

/// What Search says of the set it runs inside: over the results, on the button that leaves it, and in Filters.
///
/// Version history:
///   1.0 — 2026-12-30: row L194, the owner's answer 1023; the words for a working corpus are the ones it had
///   1.1 — 2026-12-31 (row L195, the owner's answer 1042): the documents that a search was saved with, and the ones it leaves out
public enum DocumentSetCopy {

    /// Over the results, and in Filters: Inside “Berlin airlift”.
    public static func banner(_ name: String) -> String {
        String(format: String(localized: "search.corpusScope.label %@", defaultValue: "Inside “%@”"), name)
    }

    /// The same of a set: by its name, or by its count where it's what a search was saved with: Inside 282 documents saved with
    /// this search.
    ///
    /// - Parameters:
    ///   - set: The set.
    ///   - locale: The locale that groups the count.
    /// - Returns: The line.
    public static func banner(_ set: NamedDocumentSet, locale: Locale = .autoupdatingCurrent) -> String {
        guard set.isWhatASearchWasSavedWith else { return banner(set.name) }
        return CountCopy.phrase(
            set.documentKeys.count,
            one: String(localized: "search.setScope.savedWith.one %@", defaultValue: "Inside %@ document saved with this search"),
            many: String(localized: "search.setScope.savedWith %@", defaultValue: "Inside %@ documents saved with this search"),
            locale: locale)
    }

    /// The button that leaves a set, in Filters, and what VoiceOver says of the ✕.
    public static func leave(_ set: NamedDocumentSet) -> String {
        set.isWhatASearchWasSavedWith
            ? String(localized: "search.setScope.leave.savedWith", defaultValue: "Leave these documents")
            : leave(set.record?.kind)
    }

    /// The Mac's help on the ✕ of a set.
    public static func leaveHelp(_ set: NamedDocumentSet) -> String {
        set.isWhatASearchWasSavedWith
            ? String(localized: "search.setScope.leave.savedWith.help",
                     defaultValue: "Leave these documents and search the full scope again")
            : leaveHelp(set.record?.kind)
    }

    /// Over the results of a search saved with *Only new to this project*, and in Filters: Only new to your project as of Dec 29,
    /// 2026.
    ///
    /// - Parameters:
    ///   - leftOut: The documents it leaves out.
    ///   - locale: The locale that writes the day.
    ///   - timeZone: The time zone the day is read in.
    /// - Returns: The line.
    public static func onlyNew(_ leftOut: ProjectDocumentsLeftOut, locale: Locale = .autoupdatingCurrent,
                               timeZone: TimeZone = .autoupdatingCurrent) -> String {
        guard let day = leftOut.asOf else {
            return String(localized: "search.leftOut.label.undated", defaultValue: "Only new to your project")
        }
        return String(format: String(localized: "search.leftOut.label %@", defaultValue: "Only new to your project as of %@"),
                      day.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted, locale: locale, timeZone: timeZone)))
    }

    /// The button that puts those documents back, in Filters, and what VoiceOver says of the ✕.
    public static var includeLeftOut: String {
        String(localized: "search.leftOut.include", defaultValue: "Include your project’s documents")
    }

    /// The Mac's help on that ✕.
    public static var includeLeftOutHelp: String {
        String(localized: "search.leftOut.include.help", defaultValue: "Include your project’s documents and search again")
    }

    /// What Filters says of a volume scope or a working corpus with no volume indexed here, and *No Results* of a search saved
    /// inside such a corpus.
    ///
    /// - Parameter name: The scope's name, or the corpus's.
    /// - Returns: The sentence.
    public static func noneIndexed(_ name: String) -> String {
        String(format: String(localized: "search.scope.custom.noneIndexed %@",
                              defaultValue: "No volumes of “%@” are indexed yet — download and index its volumes first."), name)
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
