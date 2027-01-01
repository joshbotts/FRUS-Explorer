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

// MARK: - WorkingCorpusSetSave

/// One of the reader's own sets as *Save as Working Corpus…* keeps it (row L195, the owner's answers 753 and 1025 to 1027): a
/// tag, a collection, a collection that follows a saved search, or a saved search. It says what the corpus holds, where it
/// came from, what it's called, and what the question before the save says.
///
/// **The corpus is the set as it is at that moment,** and no link to it. So the question says that the corpus keeps these
/// documents, whatever becomes of the set.
///
/// ## What each one gives
/// - **A tag:** the documents that carry it. A document whose note alone has the tag isn't among them, as it isn't in Search's
///   filter, on the maps or in the clouds, and the question says how many there are.
/// - **A collection:** each document that its entries name, once, with those it only quotes from. Its headings and note blocks
///   name none.
/// - **A saved search,** or the one that a collection follows: every document it finds in the volumes indexed. Where that is
///   more than a corpus holds, its highest-scoring, and the description says of how many
///   (``SearchService/found(by:limit:resources:locale:)``).
///
/// A tag or a collection can name documents in volumes that aren't indexed. They are kept, and the question says how many of
/// the documents are indexed (``WorkingCorpusCapture/statement(coverage:notes:locale:)``).
///
/// Version history:
///   1.0 — 2026-12-31 (row L195): initial implementation
public enum WorkingCorpusSetSave: Equatable, Sendable {

    /// The documents that carry a tag, and how many more have it only on a note.
    case tag(name: String, documentKeys: [String], onlyOnNotes: Int)
    /// The documents that a collection names.
    case collection(name: String, documentKeys: [String])
    /// What the saved search that a collection follows found.
    case smartCollection(name: String, found: Found)
    /// What a saved search found.
    case savedSearch(name: String, found: Found)

    // MARK: What a search found

    /// What a saved search found, as a corpus keeps it.
    ///
    /// Version history:
    ///   1.0 — 2026-12-31 (row L195): initial implementation
    public struct Found: Equatable, Sendable {
        /// The documents kept, as `"volumeId/documentId"` keys: every one it found, or its highest-scoring where it found more
        /// than a corpus holds.
        public let documentKeys: [String]
        /// How many it found.
        public let total: Int
        /// Its words, or `nil` for a search that only filters.
        public let words: String?
        /// What narrowed it beyond its words, as a corpus saved from Search's results says it
        /// (``ResultSetScope/narrowing(ofRowsSignedBy:route:askedOf:resources:locale:)``).
        public let narrowing: [String]

        /// What a search found.
        ///
        /// - Parameters:
        ///   - documentKeys: The documents kept.
        ///   - total: How many it found.
        ///   - words: Its words, or `nil`.
        ///   - narrowing: What narrowed it beyond its words.
        public init(documentKeys: [String], total: Int, words: String?, narrowing: [String]) {
            self.documentKeys = documentKeys
            self.total = total
            self.words = words
            self.narrowing = narrowing
        }
    }

    // MARK: Why nothing is saved

    /// Why a set leaves nothing to ask about. A search that can't be run is told apart from one that finds nothing, since the
    /// reader would take the second for an answer.
    ///
    /// Version history:
    ///   1.0 — 2026-12-31 (row L195): initial implementation
    public enum Refusal: ReadableError, Equatable, Sendable, CaseIterable {
        /// The saved search ran, and finds nothing.
        case findsNothing
        /// The saved search couldn't be run.
        case searchFailed
        /// The saved search that a collection follows has been deleted.
        case followedSearchGone

        /// What the screen says.
        public var sentence: String {
            switch self {
            case .findsNothing:
                String(localized: "workingCorpus.set.findsNothing",
                       defaultValue: "This saved search finds nothing in the volumes you’ve indexed, so there’s nothing to save.")
            case .searchFailed:
                String(localized: "workingCorpus.set.searchFailed",
                       defaultValue: "The app couldn’t run this saved search. Try again in a moment, or index the volumes again if this keeps happening.")
            case .followedSearchGone:
                String(localized: "workingCorpus.set.followedSearchGone",
                       defaultValue: "The saved search this collection follows has been deleted, so there’s nothing to save.")
            }
        }

        /// ``sentence``.
        public var errorDescription: String? { sentence }
    }

    // MARK: What it holds

    /// The set's name, as its rows have it.
    public var name: String {
        switch self {
        case .tag(let name, _, _), .collection(let name, _), .smartCollection(let name, _), .savedSearch(let name, _): name
        }
    }

    /// The documents that the corpus keeps.
    public var documentKeys: [String] {
        switch self {
        case .tag(_, let keys, _), .collection(_, let keys): keys
        case .smartCollection(_, let found), .savedSearch(_, let found): found.documentKeys
        }
    }

    /// What its search found, or `nil` for a tag and for a collection that follows none.
    private var found: Found? {
        switch self {
        case .tag, .collection: nil
        case .smartCollection(_, let found), .savedSearch(_, let found): found
        }
    }

    // MARK: Where it came from

    /// Where the set came from, as every list of corpora says it: The tag “Containment”, or The saved search “Berlin” — the
    /// highest-scoring 15,000 of 16,273 matches. What narrowed a search stands in parentheses after its name.
    ///
    /// - Parameter locale: The locale that groups the counts.
    /// - Returns: The description, with no period.
    public func sourceDescription(locale: Locale = .autoupdatingCurrent) -> String {
        let form = switch self {
        case .tag: SourceForm.tag
        case .collection: SourceForm.collection
        case .smartCollection: SourceForm.smartCollection
        case .savedSearch: SourceForm.savedSearch
        }
        let set = String(format: form, name)
        guard let found else { return set }
        let narrowed = ResultSetScope.description(set, narrowedBy: found.narrowing)
        guard found.total > found.documentKeys.count else { return narrowed }
        return narrowed + ResultSetScope.highestScoringClause(kept: found.documentKeys.count, of: found.total, locale: locale)
    }

    /// The four descriptions as formats, each with `%@` where the set's name goes. ``describesASet(_:)`` reads a description's
    /// first words by them.
    private enum SourceForm {
        static var tag: String { String(localized: "workingCorpus.set.source.tag %@", defaultValue: "The tag “%@”") }
        static var collection: String { String(localized: "workingCorpus.set.source.collection %@", defaultValue: "The collection “%@”") }
        static var smartCollection: String {
            String(localized: "workingCorpus.set.source.smartCollection %@", defaultValue: "The smart collection “%@”")
        }
        static var savedSearch: String { String(localized: "workingCorpus.set.source.savedSearch %@", defaultValue: "The saved search “%@”") }
        static var all: [String] { [tag, collection, smartCollection, savedSearch] }
    }

    /// Whether `description` is one that ``sourceDescription(locale:)`` writes, so that its corpus was saved from one of the
    /// reader's sets. The set is named there, so a list of citations doesn't add a saved search's words (`CitationList`).
    ///
    /// - Parameter description: The corpus's `sourceDescription`.
    /// - Returns: `true` for such a corpus.
    static func describesASet(_ description: String) -> Bool {
        SourceForm.all.contains { form in
            form.components(separatedBy: "%").first.map { !$0.isEmpty && description.hasPrefix($0) } ?? false
        }
    }

    /// What the question says after the description and the coverage: how many documents a tag leaves out, and that the corpus
    /// keeps the ones it has, whatever changes later.
    ///
    /// - Parameter locale: The locale that groups the count.
    /// - Returns: The sentences, in order.
    public func notes(locale: Locale = .autoupdatingCurrent) -> [String] {
        let one = documentKeys.count == 1
        switch self {
        case .tag(_, _, let onlyOnNotes):
            let keeps = one
                ? String(localized: "workingCorpus.set.keeps.tag.one",
                         defaultValue: "The corpus keeps this document, whatever you tag later.")
                : String(localized: "workingCorpus.set.keeps.tag",
                         defaultValue: "The corpus keeps these documents, whatever you tag later.")
            guard onlyOnNotes > 0 else { return [keeps] }
            return [CountCopy.phrase(
                onlyOnNotes,
                one: String(localized: "workingCorpus.set.onlyOnNotes.one %@",
                            defaultValue: "This leaves out %@ document that has the tag only on a note."),
                many: String(localized: "workingCorpus.set.onlyOnNotes %@",
                             defaultValue: "This leaves out %@ documents that have the tag only on a note."),
                locale: locale), keeps]
        case .collection:
            return [one
                ? String(localized: "workingCorpus.set.keeps.collection.one",
                         defaultValue: "The corpus keeps this document, however you change the collection later.")
                : String(localized: "workingCorpus.set.keeps.collection",
                         defaultValue: "The corpus keeps these documents, however you change the collection later.")]
        case .smartCollection:
            return [one
                ? String(localized: "workingCorpus.set.keeps.smartCollection.one",
                         defaultValue: "The corpus keeps this document, whatever its saved search finds later.")
                : String(localized: "workingCorpus.set.keeps.smartCollection",
                         defaultValue: "The corpus keeps these documents, whatever its saved search finds later.")]
        case .savedSearch:
            return [one
                ? String(localized: "workingCorpus.set.keeps.savedSearch.one",
                         defaultValue: "The corpus keeps this document, whatever the search finds later.")
                : String(localized: "workingCorpus.set.keeps.savedSearch",
                         defaultValue: "The corpus keeps these documents, whatever the search finds later.")]
        }
    }

    // MARK: The corpus

    /// The working corpus that the save writes. It's named for the set and the day, “Berlin blockade — Dec 29, 2026” (the
    /// owner's answer 1027), since Search would otherwise say *Inside “Berlin blockade”* for the set and for the corpus alike.
    /// Where a corpus has that name, the time is added, as every screen's capture has it.
    ///
    /// - Parameters:
    ///   - date: When the save is made.
    ///   - locale: The locale that writes the day and groups the counts.
    ///   - timeZone: The time zone the day is read in.
    ///   - isTaken: Whether a corpus has a name already.
    /// - Returns: The capture.
    public func workingCorpus(on date: Date, locale: Locale = .autoupdatingCurrent, timeZone: TimeZone = .autoupdatingCurrent,
                              isTaken: (String) throws -> Bool) rethrows -> WorkingCorpusCapture {
        let day = date.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted, locale: locale, timeZone: timeZone))
        var named = WorkingCorpusCapture.name(subject: name, stamp: day)
        if try isTaken(named) {
            named = WorkingCorpusCapture.name(
                subject: name, stamp: WorkingCorpusCapture.stamp(for: date, locale: locale, timeZone: timeZone))
        }
        // The description says what a search's cut left out, and so do the record's two fields. A tag or a collection is cut
        // by the capture itself, which says so in the question.
        let cut = found.map { $0.total > documentKeys.count } ?? false
        return WorkingCorpusCapture(name: named, keys: documentKeys, sourceDescription: sourceDescription(locale: locale),
                                    truncation: cut ? .truncated(total: found?.total) : .complete, sourceQuery: found?.words)
    }
}

// MARK: - SearchService + a saved search kept as a corpus

extension SearchService {

    /// What a saved search finds, as a working corpus keeps it: every document, or its highest-scoring where there are more than
    /// a corpus holds, with the whole count (row L195).
    ///
    /// The keys are read whole, with no ranking and no text (``matchKeys(parameters:)``), and there are as many as the search
    /// counts. Only a search that finds more than `limit` is then ranked.
    ///
    /// - Parameters:
    ///   - parameters: The search as it was saved, its person found among the index's people.
    ///   - limit: The most that a corpus holds.
    ///   - resources: The host's data files, which name a subject area that narrowed the search.
    ///   - locale: The locale that says what narrowed it.
    /// - Returns: What it found; no documents where it finds none.
    /// - Throws: What the search throws, and `CancellationError` when the calling task is cancelled first.
    public func found(by parameters: SearchParameters, limit: Int = SemanticMapPicking.corpusCaptureLimit,
                      resources: IndexingResources, locale: Locale) async throws -> WorkingCorpusSetSave.Found {
        var keys = try await matchKeys(parameters: parameters)
        var total = keys.count
        if total > limit {
            keys = try await searchRows(parameters: parameters, limit: limit).map { "\($0.volumeId)/\($0.documentId)" }
            // A volume taken out of the index between the two reads can leave a list that is whole after all.
            if keys.count < limit { total = keys.count }
        }
        // Everything the search looks for, the phrase and the prefix of one saved by an early version among them.
        let words = AnalyticsSearchHandoff.words(of: parameters)
        return WorkingCorpusSetSave.Found(
            documentKeys: keys, total: total, words: words.isEmpty ? nil : words,
            narrowing: ResultSetScope.narrowing(ofRowsSignedBy: SearchScopeSignature.signature(for: parameters), route: .keywords,
                                                askedOf: nil, resources: resources, locale: locale))
    }
}
