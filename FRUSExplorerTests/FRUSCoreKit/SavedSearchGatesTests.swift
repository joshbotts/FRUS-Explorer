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

// MARK: - SavedSearchGatesTests

/// Row L195, the owner's answer 1037: a search saved inside a working corpus runs inside it again, and which corpus that was is
/// read from the search's own list of documents.
///
/// Version history:
///   1.0 — 2026-12-31 (row L195): initial implementation
@Suite("L195: what kept a saved search to certain documents, read again as it's opened")
struct SavedSearchGatesTests {

    private static let english = Locale(identifier: "en_US")
    private static let indexed: Set<String> = ["frus1948v02", "frus1949v03"]
    /// Three documents, one of them in a volume that isn't indexed.
    private static let airlift = ["frus1948v02/d1", "frus1949v03/d2", "frus1950v04/d3"]

    private static func corpus(_ name: String, _ keys: [String], id: UUID = UUID(), truncation: CorpusCaptureTruncation = .complete) -> WorkingCorpusSource {
        WorkingCorpusSource(id: id, name: name, documentKeys: keys, capturedAt: nil, sourceQuery: nil, sourceDescription: nil, truncation: truncation)
    }

    private static func gates(_ documents: [String]?, leavingOut: [String]? = nil, savedOn date: Date? = nil,
                              corpora: [WorkingCorpusSource] = []) -> SavedSearchGates {
        SavedSearchGates(of: SearchParameters(keywords: "withdraw", documentIds: documents, excludeDocumentIds: leavingOut),
                         savedOn: date, corpora: corpora, indexedVolumeIds: indexed)
    }

    // MARK: The set

    @Test("A corpus that holds just the search's documents is the one it was saved in, whatever it's called now")
    func theCorpus() {
        let id = UUID()
        let others = [Self.corpus("Fewer", Array(Self.airlift.prefix(2))), Self.corpus("As many", ["frus1948v02/d1", "frus1949v03/d2", "frus1950v04/d4"]),
                      Self.corpus("More", Self.airlift + ["frus1948v02/d9"])]
        for name in ["Berlin airlift", "Its new name"] {
            let set = Self.gates(Self.airlift.reversed(), corpora: others + [Self.corpus(name, Self.airlift, id: id, truncation: .truncated(total: 900))]).set
            #expect(set?.record == ReaderSetRecord(kind: .workingCorpus, id: id) && set?.name == name)
            // As Filters applies it: the documents that can be searched here, and whether it was cut short when it was saved.
            #expect(set?.documentKeys == ["frus1948v02/d1", "frus1949v03/d2"] && set?.capture == .truncated(total: 900))
            #expect(set?.isWhatASearchWasSavedWith == false)
        }
        // Two corpora of the same documents are one set by two names. The first given is named.
        #expect(Self.gates(Self.airlift, corpora: [Self.corpus("Newer", Self.airlift), Self.corpus("Older", Self.airlift)]).set?.name == "Newer")
        // Import from JSON keeps a corpus's list as the file has it, so one can hold a document twice, and the search saved in it does.
        let twice = Self.airlift + ["frus1948v02/d1"]
        for saved in [Self.airlift, twice] { #expect(Self.gates(saved, corpora: others + [Self.corpus("Twice", twice)]).set?.name == "Twice") }
        #expect(Self.gates(twice, corpora: [Self.corpus("Once", Self.airlift)]).set?.name == "Once")
        // None of it indexed here is a set that finds nothing, and still the corpus.
        let elsewhere = Self.gates(["frus1950v04/d3"], corpora: [Self.corpus("Elsewhere", ["frus1950v04/d3"])]).set
        #expect(elsewhere?.name == "Elsewhere" && elsewhere?.documentKeys == [])
    }

    /// A corpus deleted since, a collection, a project's *History*, and a search saved by an earlier version, which kept only the
    /// documents indexed that day.
    @Test("Where no corpus holds just those documents, the search runs inside them alone, all of them")
    func theDocumentsAlone() {
        for corpora in [[], [Self.corpus("Berlin airlift", Self.airlift + ["frus1948v02/d9"])]] {
            let set = Self.gates(Self.airlift, corpora: corpora).set
            #expect(set == .savedWithASearch(Self.airlift) && set?.isWhatASearchWasSavedWith == true)
            #expect(set?.documentKeys == Self.airlift && set?.record == nil && set?.workingCorpusId == nil)
        }
        // Another search's documents have a name, and a corpus has a record whatever its name.
        #expect(!NamedDocumentSet(record: nil, name: "Your search", documentKeys: []).isWhatASearchWasSavedWith)
        #expect(!NamedDocumentSet(record: ReaderSetRecord(kind: .workingCorpus, id: UUID()), name: "", documentKeys: []).isWhatASearchWasSavedWith)
    }

    @Test("A search saved outside any set has none, and one saved in a set of nothing has that")
    func noSet() {
        #expect(Self.gates(nil, corpora: [Self.corpus("Berlin airlift", Self.airlift)]).set == nil)
        // A project's History with nothing in it yet. No corpus is taken for it, and it's never everything.
        let nothing = Self.gates([], corpora: [Self.corpus("Empty", [])]).set
        #expect(nothing == .savedWithASearch([]))
    }

    @Test("Only new to this project is the documents its project had, as of the day it was saved")
    func leftOut() throws {
        let day = try Date("2026-12-30T02:30:00Z", strategy: .iso8601)
        let gates = Self.gates(nil, leavingOut: ["frus1948v02/d1"], savedOn: day)
        #expect(gates.set == nil && gates.leftOut == ProjectDocumentsLeftOut(documentKeys: ["frus1948v02/d1"], asOf: day))
        #expect(Self.gates(nil, leavingOut: [], savedOn: day).leftOut == nil, "an empty list leaves nothing out")
        #expect(Self.gates(Self.airlift, savedOn: day).leftOut == nil)
        let both = Self.gates(Self.airlift, leavingOut: ["frus1948v02/d1"], savedOn: day)
        #expect(both.set?.documentKeys == Self.airlift && both.leftOut?.documentKeys == ["frus1948v02/d1"])
    }

    // MARK: What Search says

    @Test("The line over the results names the corpus, or counts the documents, and the ✕ and its help go with it")
    func words() throws {
        let corpus = NamedDocumentSet(record: ReaderSetRecord(kind: .workingCorpus, id: UUID()), name: "Berlin airlift", documentKeys: Self.airlift)
        #expect(DocumentSetCopy.banner(corpus, locale: Self.english) == "Inside “Berlin airlift”")
        #expect(DocumentSetCopy.leave(corpus) == DocumentSetCopy.leave(.workingCorpus) && DocumentSetCopy.leaveHelp(corpus) == DocumentSetCopy.leaveHelp(.workingCorpus))
        func saved(_ count: Int) -> NamedDocumentSet { .savedWithASearch((0..<count).map { "v/d\($0)" }) }
        #expect(DocumentSetCopy.banner(saved(282), locale: Self.english) == "Inside 282 documents saved with this search")
        #expect(DocumentSetCopy.banner(saved(15_000), locale: Self.english) == "Inside 15,000 documents saved with this search")
        #expect(DocumentSetCopy.banner(saved(1), locale: Self.english) == "Inside 1 document saved with this search")
        #expect(DocumentSetCopy.leave(saved(2)) == "Leave these documents")
        #expect(DocumentSetCopy.leaveHelp(saved(2)) == "Leave these documents and search the full scope again")

        // Half past nine in the evening of December 29 in New York is the 30th in UTC.
        let evening = try Date("2026-12-30T02:30:00Z", strategy: .iso8601)
        let newYork = try #require(TimeZone(identifier: "America/New_York"))
        #expect(DocumentSetCopy.onlyNew(ProjectDocumentsLeftOut(documentKeys: ["v/d1"], asOf: evening), locale: Self.english, timeZone: newYork)
                == "Only new to your project as of Dec 29, 2026")
        #expect(DocumentSetCopy.onlyNew(ProjectDocumentsLeftOut(documentKeys: ["v/d1"], asOf: nil), locale: Self.english) == "Only new to your project")
        #expect(DocumentSetCopy.includeLeftOut == "Include your project’s documents")
        #expect(DocumentSetCopy.includeLeftOutHelp == "Include your project’s documents and search again")
    }

    @Test("No Results says how many documents were searched, and of a corpus with none indexed what to do about it")
    func noResults() {
        func scope(_ parameters: SearchParameters, _ set: NamedDocumentSet) -> ZeroResultScope {
            ZeroResultScope(parameters: parameters, indexedVolumeIds: Self.indexed, set: set)
        }
        func line(_ scope: ZeroResultScope) -> String? {
            ZeroResultCopy.denominator(for: scope, hasTextTerms: true, indexedVolumeCount: 2, locale: Self.english)
        }
        let inside = SearchParameters(keywords: "zog", documentIds: Self.airlift)
        let saved = scope(inside, .savedWithASearch(Self.airlift))
        #expect(saved == .savedDocuments(count: 3))
        #expect(line(saved) == "No results here means none in what you searched: the 3 documents saved with this search.")
        #expect(line(.savedDocuments(count: 1)) == "No results here means none in what you searched: the 1 document saved with this search.")

        let record = ReaderSetRecord(kind: .workingCorpus, id: UUID())
        let nowhere = scope(SearchParameters(keywords: "zog", documentIds: []), NamedDocumentSet(record: record, name: "Berlin airlift", documentKeys: []))
        #expect(nowhere == .workingCorpusNotIndexed(name: "Berlin airlift"))
        #expect(line(nowhere) == "No volumes of “Berlin airlift” are indexed yet — download and index its volumes first.")
        #expect(scope(inside, NamedDocumentSet(record: record, name: "Berlin airlift", documentKeys: Self.airlift)) == .workingCorpus(name: "Berlin airlift"))

        // With another filter, what was searched is what passes both.
        #expect(scope(SearchParameters(keywords: "zog", yearKeys: ["1948"], documentIds: Self.airlift), .savedWithASearch(Self.airlift)) == .filters)
        #expect(scope(SearchParameters(keywords: "zog", documentIds: Self.airlift, excludeDocumentIds: ["v/d1"]), .savedWithASearch(Self.airlift)) == .filters)
    }
}
