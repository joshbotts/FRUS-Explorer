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
import Testing
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
// The package builds FTS5Store as a module of its own; Xcode compiles it into the app.
#if canImport(FTS5Store)
import FTS5Store
#endif

// MARK: - WorkingCorpusSetSaveTests

/// Row L195: a tag, a collection or a saved search kept as a working corpus. What it says it came from, what the question
/// says, its name, and the record that is written.
///
/// Version history:
///   1.0 — 2026-12-31 (row L195): initial implementation
@Suite("L195: one of the reader's own sets, kept as a working corpus")
struct WorkingCorpusSetSaveTests {

    private static let english = Locale(identifier: "en_US")
    private static let newYork = TimeZone(identifier: "America/New_York") ?? .gmt

    /// What a search found, of `total` documents: as many keys as it keeps.
    private static func found(_ kept: Int, of total: Int? = nil, words: String? = "berlin", narrowing: [String] = []) -> WorkingCorpusSetSave.Found {
        WorkingCorpusSetSave.Found(documentKeys: (0..<kept).map { "frus1948v02/d\($0 + 1)" }, total: total ?? kept, words: words,
                                   narrowing: narrowing)
    }

    private static let tag = WorkingCorpusSetSave.tag(name: "Containment", documentKeys: ["frus1946v06/d475"], onlyOnNotes: 0)
    private static let collection = WorkingCorpusSetSave.collection(
        name: "The Long Telegram and Its Readers", documentKeys: (470...475).map { "frus1946v06/d\($0)" })

    // MARK: Where it came from

    @Test("A corpus says which of the reader's sets it came from, by its kind and its name")
    func descriptions() {
        #expect(Self.tag.sourceDescription(locale: Self.english) == "The tag “Containment”")
        #expect(Self.collection.sourceDescription(locale: Self.english) == "The collection “The Long Telegram and Its Readers”")
        #expect(WorkingCorpusSetSave.smartCollection(name: "Berlin blockade", found: Self.found(900))
            .sourceDescription(locale: Self.english) == "The smart collection “Berlin blockade”")
        #expect(WorkingCorpusSetSave.savedSearch(name: "Berlin blockade", found: Self.found(900))
            .sourceDescription(locale: Self.english) == "The saved search “Berlin blockade”")
    }

    /// The words are Search's own for its results, so a corpus saved from a search and one saved from its saved search say the
    /// same of what narrowed it, and of what was left out.
    @Test("A search's filters and its cut are said as they are of Search's results")
    func narrowedAndCut() {
        #expect(WorkingCorpusSetSave.savedSearch(name: "Berlin blockade", found: Self.found(3, narrowing: ["year 1948"]))
            .sourceDescription(locale: Self.english) == "The saved search “Berlin blockade” (year 1948)")
        let limit = SemanticMapPicking.corpusCaptureLimit
        let berlin = WorkingCorpusSetSave.savedSearch(name: "Berlin", found: Self.found(limit, of: 16_273))
        #expect(berlin.sourceDescription(locale: Self.english)
                == "The saved search “Berlin” — the highest-scoring 15,000 of 16,273 matches")
        let both = WorkingCorpusSetSave.smartCollection(
            name: "Berlin", found: Self.found(limit, of: 16_273, narrowing: ["documents only", "within a set of 20,000 documents"]))
        #expect(both.sourceDescription(locale: Self.english) == "The smart collection “Berlin” (documents only; within a set of 20,000 documents)"
                + " — the highest-scoring 15,000 of 16,273 matches")
        // Search's own sentence for the same rows ends in the same words.
        let results = ResultSetScope(loaded: limit, shown: limit, fetchLimit: limit, totalMatchCount: 16_273,
                                     documentsOnPage: 25, pageCount: 600, locale: Self.english)
        #expect(results.captureProvenanceDescription == "Search results — the highest-scoring 15,000 of 16,273 matches")
    }

    /// A list says of a corpus made from others that it was, and of a question's closest matches what they are. Both are read
    /// from the description's first words.
    @Test("No set's description reads as a corpus made from others, nor as a question's closest matches")
    func isNeither() {
        let sets: [WorkingCorpusSetSave] = [
            Self.tag, Self.collection, .smartCollection(name: "Combined from 2", found: Self.found(1)),
            .savedSearch(name: "Meaning search", found: Self.found(1)),
        ]
        for set in sets {
            let description = set.sourceDescription(locale: Self.english)
            #expect(!WorkingCorpusDerivation.isDerivation(description) && !WorkingCorpusProvenance.isMeaningCapture(description))
        }
    }

    // MARK: The question

    @Test("The question says where the documents come from, how many are indexed, and that the corpus keeps them")
    func question() {
        func asked(_ set: WorkingCorpusSetSave, indexed: Set<String>) -> [String] {
            let capture = set.workingCorpus(on: Date(), locale: Self.english, isTaken: { _ in false })
            let coverage = WorkingCorpusResolver(indexedVolumeIds: indexed).resolve(documentKeys: capture.documentKeys)
            return capture.statement(coverage: coverage, notes: set.notes(locale: Self.english), locale: Self.english)
                .components(separatedBy: "\n")
        }
        // The period is inside the quotation marks, and the record's own description has none.
        #expect(asked(Self.collection, indexed: ["frus1946v06"]) == [
            "The collection “The Long Telegram and Its Readers.”", "6 of 6 documents indexed on this device.",
            "The corpus keeps these documents, however you change the collection later.",
        ])
        #expect(asked(Self.tag, indexed: ["frus1946v06"]) == [
            "The tag “Containment.”", "1 of 1 document indexed on this device.",
            "The corpus keeps this document, whatever you tag later.",
        ])
        #expect(asked(Self.tag, indexed: [])[1] == "0 of 1 document indexed on this device.", "a volume that isn't indexed keeps its document")
        #expect(asked(.savedSearch(name: "Berlin blockade", found: Self.found(900)), indexed: ["frus1948v02"]) == [
            "The saved search “Berlin blockade.”", "900 of 900 documents indexed on this device.",
            "The corpus keeps these documents, whatever the search finds later.",
        ])
        #expect(asked(.smartCollection(name: "Berlin blockade", found: Self.found(900)), indexed: ["frus1948v02"]).last
                == "The corpus keeps these documents, whatever its saved search finds later.")
        // The description says what was left out, so no second line does.
        #expect(asked(.savedSearch(name: "Berlin", found: Self.found(SemanticMapPicking.corpusCaptureLimit, of: 16_273)), indexed: ["frus1948v02"]) == [
            "The saved search “Berlin” — the highest-scoring 15,000 of 16,273 matches.",
            "15,000 of 15,000 documents indexed on this device.",
            "The corpus keeps these documents, whatever the search finds later.",
        ])
    }

    @Test("A tag says how many documents it leaves out, since a tag on a note isn't one on its document, and says nothing where it leaves out none")
    func onlyOnNotes() {
        func notes(_ kept: Int, _ left: Int) -> [String] {
            WorkingCorpusSetSave.tag(name: "T", documentKeys: (0..<kept).map { "v/d\($0)" }, onlyOnNotes: left).notes(locale: Self.english)
        }
        #expect(notes(2, 0) == ["The corpus keeps these documents, whatever you tag later."])
        #expect(notes(2, 1) == ["This leaves out 1 document that has the tag only on a note.",
                                "The corpus keeps these documents, whatever you tag later."])
        #expect(notes(1, 1_204) == ["This leaves out 1,204 documents that have the tag only on a note.",
                                    "The corpus keeps this document, whatever you tag later."])
    }

    @Test("One document is this document, for every kind of set")
    func one() {
        let sets: [WorkingCorpusSetSave] = [
            .tag(name: "T", documentKeys: ["v/d1"], onlyOnNotes: 0), .collection(name: "C", documentKeys: ["v/d1"]),
            .smartCollection(name: "S", found: Self.found(1)), .savedSearch(name: "Q", found: Self.found(1)),
        ]
        for set in sets {
            let notes = set.notes(locale: Self.english)
            #expect(notes.count == 1 && notes[0].hasPrefix("The corpus keeps this document, "), "\(notes)")
        }
    }

    @Test("A search that can't run isn't said to find nothing, nor is one that's been deleted")
    func refusals() {
        #expect(WorkingCorpusSetSave.Refusal.findsNothing.sentence
                == "This saved search finds nothing in the volumes you’ve indexed, so there’s nothing to save.")
        #expect(WorkingCorpusSetSave.Refusal.searchFailed.sentence
                == "The app couldn’t run this saved search. Try again in a moment, or index the volumes again if this keeps happening.")
        #expect(WorkingCorpusSetSave.Refusal.followedSearchGone.sentence
                == "The saved search this collection follows has been deleted, so there’s nothing to save.")
        #expect(Set(WorkingCorpusSetSave.Refusal.allCases.map(\.sentence)).count == 3)
    }

    // MARK: The name and the record

    @Test("A corpus is named for its set and the reader's own day, and a second one that day gets the time")
    func names() throws {
        // Half past nine in the evening of December 29 in New York is the 30th in UTC.
        let evening = try Date("2026-12-30T02:30:00Z", strategy: .iso8601)
        func name(taken: [String]) -> String {
            Self.collection.workingCorpus(on: evening, locale: Self.english, timeZone: Self.newYork, isTaken: taken.contains).name
        }
        let first = name(taken: ["The Long Telegram and Its Readers"])
        #expect(first == "The Long Telegram and Its Readers — Dec 29, 2026")
        let second = name(taken: [first])
        #expect(second.hasPrefix("The Long Telegram and Its Readers — Dec 29, 2026 at 9:30") && second.hasSuffix("PM"))
        #expect(second == WorkingCorpusCapture.name(
            subject: "The Long Telegram and Its Readers",
            stamp: WorkingCorpusCapture.stamp(for: evening, locale: Self.english, timeZone: Self.newYork)))
        // A store that can't say whether a name is taken stops the save, and no name is guessed.
        struct Unread: Error {}
        #expect(throws: Unread.self) { try Self.tag.workingCorpus(on: evening, isTaken: { _ in throw Unread() }) }
    }

    @Test("The record keeps every document, a search's words, and whether the search found more")
    func record() {
        func capture(_ set: WorkingCorpusSetSave) -> WorkingCorpusCapture { set.workingCorpus(on: Date(), locale: Self.english, isTaken: { _ in false }) }
        let collection = capture(Self.collection)
        #expect(collection.documentKeys == Self.collection.documentKeys && collection.sourceQuery == nil)
        #expect(collection.recordedWasTruncated == false && collection.recordedTotalMatchCount == 6)
        #expect(collection.sourceDescription == "The collection “The Long Telegram and Its Readers”")
        let whole = capture(.savedSearch(name: "Berlin blockade", found: Self.found(900, words: "berlin blockade")))
        #expect(whole.sourceQuery == "berlin blockade" && whole.recordedWasTruncated == false && whole.recordedTotalMatchCount == 900)
        #expect(capture(.savedSearch(name: "1948", found: Self.found(2, words: nil))).sourceQuery == nil, "a search that only filters has no words")
        let cut = capture(.smartCollection(name: "Berlin", found: Self.found(SemanticMapPicking.corpusCaptureLimit, of: 16_273)))
        #expect(cut.documentKeys.count == 15_000 && cut.recordedWasTruncated == true && cut.recordedTotalMatchCount == 16_273)
        #expect(!cut.isTruncated && cut.truncationLine(locale: Self.english) == nil, "its description says it")
        // A tag on more documents than a corpus holds is cut by the capture, which says so in the question.
        let many = capture(.tag(name: "All", documentKeys: (0...SemanticMapPicking.corpusCaptureLimit).map { "v/d\($0)" }, onlyOnNotes: 0))
        #expect(many.truncationLine(locale: Self.english) == "Saving the first 15,000 of 15,001.")
        #expect(many.recordedWasTruncated == true && many.recordedTotalMatchCount == 15_001)
    }

    // MARK: A saved search

    @Test("A saved search gives every document that Search finds for it, under its own filters and inside its own set")
    func everyDocument() async throws {
        try await withAnalyticsTempDir { dir in
            let (_, search) = try await ScopeFixture.make(in: dir)
            func found(_ parameters: SearchParameters, limit: Int = SemanticMapPicking.corpusCaptureLimit) async throws -> WorkingCorpusSetSave.Found {
                try await search.found(by: parameters, limit: limit, resources: .none, locale: Self.english)
            }
            func keys(_ parameters: SearchParameters, limit: Int = 100) async throws -> [String] {
                try await search.search(parameters: parameters, limit: limit).map { "\($0.volumeId)/\($0.documentId)" }
            }
            let embargo = SearchParameters(keywords: " embargo ")
            let whole = try await found(embargo)
            let listed = try await keys(embargo)
            #expect(Set(whole.documentKeys) == Set(listed) && whole.documentKeys.count == listed.count && whole.total == 7)
            #expect(whole.words == "embargo" && whole.narrowing.isEmpty)
            // As many as a corpus holds is whole, and one more is not: then the first of Search's own list, in its order.
            let seven = try await found(embargo, limit: 7)
            #expect(seven.total == 7 && seven.documentKeys.count == 7)
            let three = try await found(embargo, limit: 3)
            let best = try await keys(embargo, limit: 3)
            #expect(three.documentKeys == best && three.total == 7)

            let narrowed = try await found(SearchParameters(keywords: "embargo", yearKeys: ["1948"]))
            #expect(narrowed.documentKeys == ["\(ScopeFixture.second)/d1"] && narrowed.narrowing == ["year 1948"])
            let inside = try await found(SearchParameters(keywords: "embargo", documentIds: ["\(ScopeFixture.first)/d1", "\(ScopeFixture.first)/d3"]))
            #expect(inside.documentKeys == ["\(ScopeFixture.first)/d1"] && inside.narrowing == ["within a set of 2 documents"])
            // A person alone is a search, and has no words. Years alone aren't one, here as in Search.
            try ScopeFixture.write("frus1950v03", [
                ScopeFixture.document("d1", "1950-01-12", "<persName corresp=\"#p_AD1\">Acheson</persName> spoke."),
                ScopeFixture.document("d2", "1951-01-12", "<persName corresp=\"#p_AD1\">Acheson</persName> replied."),
                ScopeFixture.document("d3", "1950-02-01", "Nobody spoke."),
            ], to: dir)
            try await search.pipeline.indexVolume("frus1950v03")
            let person = SearchParameters(personRef: "p_AD1")
            let people = try await found(person), rows = try await keys(person)
            #expect(people.words == nil && people.total == 2 && Set(people.documentKeys) == Set(rows) && rows.count == 2)
            let then = try await found(SearchParameters(yearKeys: ["1950"], personRef: "p_AD1"))
            #expect(then.words == nil && then.documentKeys == ["frus1950v03/d1"] && then.narrowing.contains("year 1950"))
            await #expect(throws: FTS5Error.self) { try await found(SearchParameters(yearKeys: ["1948", "1949"])) }
            let none = try await found(SearchParameters(keywords: "zircaloy"))
            #expect(none.documentKeys.isEmpty && none.total == 0)
        }
    }
}
