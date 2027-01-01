// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
#if canImport(FTS5Store)
import FTS5Store
#endif

// MARK: - The fixture

/// Two volumes with a word, *embargo*, in some of their documents, a page with no date in each, and a preface dated long
/// after them, over a real index.
///
///     frus1946v01  d1 1945 embargo ×2 · d2 1946 embargo · d3 1946 — · d4 no date, embargo · preface 1971 embargo
///     frus1948v02  d1 1948-03-01 embargo · d2 1948-03-31 — · d3 1949 embargo · d4 1851 embargo
///
/// The app's suites of the chart's scope read it too (`CorpusChartScopeTests.swift`), beside the reader's records.
enum ScopeFixture {
    static let first = "frus1946v01", second = "frus1948v02"
    /// A tag that the index has on two documents: the first volume's second, and the second's third.
    static let tag = "6F3B5E0C-52D7-4B0A-9C55-1B8A2F6E7D41"

    /// A document's XML, which `write(_:front:_:to:)` puts in a volume.
    static func document(_ id: String, _ day: String?, _ body: String) -> String {
        let dateline = day.map { "<dateline><date when=\"\($0)\">\($0)</date></dateline>" } ?? ""
        return "<div type=\"document\" subtype=\"historical-document\" xml:id=\"\(id)\"><head>\(id). Memo</head>\(dateline)<p>\(body)</p></div>"
    }

    /// Writes a volume's file, for a test that wants one more than the fixture's two. It isn't indexed yet.
    static func write(_ volumeId: String, front: String = "", _ documents: [String], to dir: URL) throws {
        try """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt>
          <publicationStmt><date>2003</date></publicationStmt><sourceDesc><p>Fixture</p></sourceDesc></fileDesc></teiHeader>
          <text>\(front.isEmpty ? "" : "<front>\(front)</front>")<body><div type="compilation" xml:id="comp1">
          \(documents.joined(separator: "\n"))
          </div></body></text>
        </TEI>
        """.write(to: dir.appendingPathComponent("volumes/\(volumeId).xml"), atomically: true, encoding: .utf8)
    }

    /// The index, and a service over it whose catalogue says what year each volume begins.
    static func make(in dir: URL) async throws -> (service: CorpusAnalyticsService, search: SearchService) {
        let (pipeline, store) = try await makeAnalyticsPipeline(dir: dir)
        let preface = "<div type=\"section\" subtype=\"preface\" xml:id=\"preface\"><head>Preface</head><p>On the embargo.</p>"
            + "<dateline><date when=\"1971-05-01\">May 1, 1971</date></dateline></div>"
        try write(first, front: preface, [
            document("d1", "1945-12-01", "An embargo on an embargo."), document("d2", "1946-02-01", "The embargo."),
            document("d3", "1946-06-01", "Wheat."), document("d4", nil, "An embargo."),
        ], to: dir)
        try write(second, [
            document("d1", "1948-03-01", "The embargo."), document("d2", "1948-03-31", "Coal."),
            document("d3", "1949-01-01", "The embargo."), document("d4", "1851-01-01", "An old embargo."),
        ], to: dir)
        try await pipeline.indexVolume(first)
        try await pipeline.indexVolume(second)
        for (volume, document) in [(first, "d2"), (second, "d3")] {
            try await pipeline.updateUserTagIds(volumeId: volume, documentId: document, userTagIds: tag)
        }
        let years = [first: 1945, second: 1948]
        return (CorpusAnalyticsService(fts5Store: store, pipeline: pipeline, firstYears: { years }),
                SearchService(fts5Store: store, pipeline: pipeline))
    }

    static func documents(_ keys: String...) -> CorpusAnalyticsScope { .documents(.init(documentKeys: keys)) }
}

// MARK: - CorpusAnalyticsScopeTests

/// Row L194: Corpus Analytics counts a set of documents, and the years a chart of it opens on.
@Suite("L194: Corpus Analytics over a set of documents")
struct CorpusAnalyticsScopeTests {

    /// Every method, over one set that takes some documents of each volume and not all of either: a volume read whole would
    /// give more.
    @Test("Every count and both sides of a share read the set's documents alone")
    func countsTheSetAlone() async throws {
        try await withAnalyticsTempDir { dir in
            let (service, _) = try await ScopeFixture.make(in: dir)
            let scope = ScopeFixture.documents("frus1946v01/d1", "frus1946v01/d3", "frus1946v01/d4", "frus1948v02/d1", "frus1948v02/d2")

            // d4 has no date, so it counts in its volume's first year, 1945, as d1 does.
            let years = try await service.termFrequencyByYear(term: "embargo", scope: scope)
            #expect(years.map(\.year) == [1945, 1948]); #expect(years.map(\.count) == [2, 1])
            let segments = try await service.termFrequencyByYearAndVolume(term: "embargo", scope: scope)
            #expect(segments.map(\.id) == ["1945/frus1946v01", "1948/frus1948v02"]); #expect(segments.map(\.count) == [2, 1])
            #expect(try await service.termFrequencyByDecade(term: "embargo", scope: scope).map(\.count) == [3])
            #expect(try await service.termFrequencyByMonth(term: "embargo", scope: scope).map(\.label) == ["1945-12", "1948-03"])
            #expect(try await service.termFrequencyByDay(term: "embargo", scope: scope).map(\.label) == ["1945-12-01", "1948-03-01"])
            #expect(try await service.termFrequencyBySubseries(term: "embargo", scope: scope).map(\.count) == [2, 1])
            #expect(try await service.termFrequencyByVolume(term: "embargo", scope: scope).map(\.count) == [2, 1])
            #expect(try await service.termOccurrencesByYear(term: "embargo", scope: scope).map(\.count) == [3, 1])
            #expect(try await service.documentTotalsByYear(scope: scope) == [1945: 2, 1946: 1, 1948: 2])
            #expect(try await service.documentTotalsByDecade(scope: scope) == [1940: 5])
            let days = try ["1945-12-01", "1946-06-01", "1948-03-01", "1948-03-31"].map { try #require(PeriodNumber.day(of: $0)) }
            #expect(try await service.datedPeriods(scope: scope).days == days)
        }
    }

    /// The fault this type was made for: an empty set of volumes was read as no scope, so the chart of a tag on no document
    /// would have been the whole series'.
    @Test("A scope with nothing in it counts nothing, whichever kind it is")
    func anEmptySetIsNotEverything() async throws {
        try await withAnalyticsTempDir { dir in
            let (service, _) = try await ScopeFixture.make(in: dir)
            for scope in [CorpusAnalyticsScope.documents(.none), .volumes([])] {
                #expect(try await service.termFrequencyByYear(term: "embargo", scope: scope).isEmpty)
                #expect(try await service.termFrequencyByVolume(term: "embargo", scope: scope).isEmpty)
                #expect(try await service.termFrequencyByDay(term: "embargo", scope: scope).isEmpty)
                #expect(try await service.termOccurrencesByYear(term: "embargo", scope: scope).isEmpty)
                #expect(try await service.documentTotalsByYear(scope: scope).isEmpty)
                #expect(try await service.datedPeriods(scope: scope) == .init())
                #expect(try await service.documentYears(scope: scope, within: 1861...1992) == nil)
            }
            // And a choice of no volume is every volume, as the scope's button has it.
            #expect(CorpusAnalyticsScope(volumeIds: Set<String>()) == .everything)
            #expect(CorpusAnalyticsScope(volumeIds: nil) == .everything)
            #expect(CorpusAnalyticsScope(volumeIds: ["frus1946v01"]) == .volumes(["frus1946v01"]))
        }
    }

    /// The caches are keyed by the scope, so a set that gains a document must not be served the count from before it did.
    @Test("A set that gains a document is counted again, and the same set in another order isn't another set")
    func aChangedSetHasAKeyOfItsOwn() async throws {
        try await withAnalyticsTempDir { dir in
            let (service, _) = try await ScopeFixture.make(in: dir)
            let before = ScopeFixture.documents("frus1946v01/d1", "frus1948v02/d1")
            #expect(try await service.termFrequencyByVolume(term: "embargo", scope: before).map(\.count) == [1, 1])
            let after = ScopeFixture.documents("frus1946v01/d1", "frus1948v02/d1", "frus1948v02/d3")
            #expect(try await service.termFrequencyByVolume(term: "embargo", scope: after).map(\.count) == [1, 2])
            // One document changed for another: as many as before, and not the same ones.
            let other = ScopeFixture.documents("frus1946v01/d3", "frus1948v02/d1")
            #expect(try await service.termFrequencyByVolume(term: "embargo", scope: other).map(\.count) == [1])
            // The set, its volumes and the whole series are three scopes.
            #expect(try await service.termFrequencyByVolume(term: "embargo", scope: .volumes(["frus1946v01", "frus1948v02"])).map(\.count) == [4, 3])
            #expect(try await service.termFrequencyByVolume(term: "embargo").map(\.count) == [4, 3])

            let one = CorpusAnalyticsDocuments(documentKeys: ["v1/d1", "v1/d2", "v2/d1", "v1/d1", "no slash"])
            let same = CorpusAnalyticsDocuments(documentKeys: ["v2/d1", "v1/d2", "v1/d1"])
            #expect(one == same); #expect(one.cacheKey == same.cacheKey)
            #expect(one.count == 3); #expect(one.volumeIds == ["v1", "v2"])
            #expect(one.documentKeys == ["v1/d1", "v1/d2", "v2/d1"])
        }
    }

    /// The brief's check of the numbers: the chart's total for a word is Search's count inside the same set.
    @Test("The chart's total for a word is Search's count inside the same set", arguments: ["embargo", "embargo OR coal", "\"old embargo\"", "wheat"])
    func agreesWithSearch(term: String) async throws {
        try await withAnalyticsTempDir { dir in
            let (service, search) = try await ScopeFixture.make(in: dir)
            for keys in [["frus1946v01/d1", "frus1946v01/d4", "frus1948v02/d2", "frus1948v02/d4"], ["frus1946v01/d3"], ["frus1946v01/preface", "frus1948v02/d3"]] {
                let charted = try await service.termFrequencyByVolume(term: term, scope: .documents(.init(documentKeys: keys)))
                let found = try await search.searchCount(parameters: SearchParameters(
                    keywords: term, documentIds: keys, includeSummaries: false, includeNotes: false))
                #expect(charted.reduce(0) { $0 + $1.count } == found, "\(term) in \(keys)")
            }
        }
    }

    // MARK: The years (the owner's answer 1028)

    @Test("A chart opens on the years of the documents it counts: a page with no date by its volume, a preface left out")
    func yearsOfWhatIsCounted() async throws {
        try await withAnalyticsTempDir { dir in
            let (service, _) = try await ScopeFixture.make(in: dir)
            func years(_ scope: CorpusAnalyticsScope) async throws -> ClosedRange<Int>? {
                try await service.documentYears(scope: scope, within: 1861...1992)
            }
            #expect(try await years(.volumes([ScopeFixture.first])) == 1945...1946, "its preface, of 1971, doesn't stretch it")
            // d4 of the second volume is of 1851, before any chart begins.
            #expect(try await years(.volumes([ScopeFixture.second])) == 1948...1949)
            #expect(try await years(.everything) == 1945...1949)
            #expect(try await years(ScopeFixture.documents("frus1946v01/d2")) == 1946...1946, "one year")
            #expect(try await years(ScopeFixture.documents("frus1946v01/d4")) == 1945...1945, "no date: its volume's first year")
            #expect(try await years(ScopeFixture.documents("frus1946v01/d2", "frus1948v02/d3")) == 1946...1949)
            #expect(try await years(ScopeFixture.documents("frus1946v01/preface")) == 1971...1971, "nothing but a preface goes by it")
            #expect(try await years(ScopeFixture.documents("frus1948v02/d4")) == nil, "nothing that a chart can show")
            #expect(try await years(ScopeFixture.documents("frus1999v01/d1")) == nil, "a document the index doesn't hold")
        }
    }
}

// MARK: - AnalyticsYearsTests

/// The owner's answer 1028: a chart opens on the years of what it counts, and years that the reader set stay until *Reset*.
@Suite("L194: the years a chart shows")
struct AnalyticsYearsTests {

    private let bounds = 1861...1992

    @Test("The scope's own years are shown until the reader sets others, and those stay through a change of scope")
    func theReadersYearsStay() {
        var years = AnalyticsYears(bounds: bounds)
        #expect(years.shown == bounds); #expect(!years.areNarrowed); #expect(!years.canReset)
        years.take(scopeYears: 1946...1988)
        #expect(years.shown == 1946...1988, "Berlin airlift opens on its own years")
        #expect(!years.areNarrowed, "nothing of the scope's is left out, so a link asks for no dates")
        #expect(!years.canReset)

        years.choose(1948...1949)
        #expect(years.shown == 1948...1949); #expect(years.areNarrowed); #expect(years.canReset)
        years.take(scopeYears: 1969...1976)
        #expect(years.shown == 1948...1949, "the reader's years stay when the scope changes")
        years.reset()
        #expect(years.shown == 1969...1976); #expect(!years.canReset)
    }

    @Test("Years set back to the scope's own are none set, so the next scope brings its own")
    func theScopesOwnYearsAreNoChoice() {
        var years = AnalyticsYears(bounds: bounds)
        years.take(scopeYears: 1946...1988)
        years.choose(first: 1950); #expect(years.shown == 1950...1988)
        years.choose(first: 1946); #expect(!years.canReset)
        // A saved chart of every volume holds 1861–1992, and its years follow a scope chosen after it opens.
        var saved = AnalyticsYears(bounds: bounds)
        saved.open(on: 1861...1992)
        #expect(!saved.canReset, "every year is no choice of years")
        saved.take(scopeYears: nil)
        saved.leaveScope(); saved.take(scopeYears: 1969...1976)
        #expect(saved.shown == 1969...1976)
        // And one of a set is restored before the set is read: the same years are none set once it has been.
        var restored = AnalyticsYears(bounds: bounds)
        restored.open(on: 1946...1988)
        restored.take(scopeYears: 1946...1988)
        #expect(!restored.canReset); #expect(!restored.areNarrowed)
    }

    /// A Mac's window outlives its charts, and so did the years of the scope that the last one had: a search dated 1961 to 1963,
    /// charted over a volume of those very years, was taken for one with no dates.
    @Test("A chart opened over another keeps the years it comes with, though they're those of the scope before")
    func openedOverAnotherChart() {
        var years = AnalyticsYears(bounds: bounds)
        years.take(scopeYears: 1961...1963)
        years.open(AnalyticsParameters(term: "berlin", yearRangeStart: 1961, yearRangeEnd: 1963))
        #expect(years.shown == 1961...1963)
        years.take(scopeYears: nil)
        #expect(years.shown == 1961...1963); #expect(years.areNarrowed); #expect(years.canReset)

        // One with no dates has its scope's years, and nothing of the chart before.
        years.open(AnalyticsParameters(term: "berlin"))
        #expect(years.shown == bounds); #expect(!years.canReset)
        years.take(scopeYears: 1946...1988)
        #expect(years.shown == 1946...1988); #expect(!years.canReset)
        // A search from 1961 on, over Berlin airlift; and a chart of it saved on every year, which the reader had asked for.
        years.open(AnalyticsParameters(term: "berlin", yearRangeStart: 1961))
        years.take(scopeYears: 1946...1988)
        #expect(years.shown == 1961...1992)
        years.open(AnalyticsParameters(term: "berlin", yearRangeEnd: 1949))
        #expect(years.shown == 1861...1949)
        years.open(on: bounds); years.take(scopeYears: 1946...1988)
        #expect(years.shown == bounds); #expect(years.canReset)
    }

    @Test("Years set while the next scope is being read are kept, though they're those of the scope before")
    func setBeforeTheScopeIsRead() {
        var years = AnalyticsYears(bounds: bounds)
        years.take(scopeYears: 1961...1963)
        years.leaveScope()
        #expect(years.shown == bounds, "nothing is known of the next one's yet")
        // Kennedy's, from the menu of administrations, which sets one end and then the other.
        years.choose(first: 1961); years.choose(last: 1963)
        years.take(scopeYears: nil)
        #expect(years.shown == 1961...1963); #expect(years.areNarrowed)
        // And those set before it stay through a change of scope, as they do once it's read.
        years.leaveScope()
        #expect(years.shown == 1961...1963)
        years.take(scopeYears: 1946...1988)
        #expect(years.shown == 1961...1963); #expect(years.canReset)
    }

    @Test("A saved chart keeps its years where its set has grown past them, and says that it leaves some out")
    func aSavedChartKeepsItsYears() {
        var years = AnalyticsYears(bounds: bounds)
        years.open(on: 1946...1988)
        years.take(scopeYears: 1946...1990)
        #expect(years.shown == 1946...1988); #expect(years.areNarrowed); #expect(years.canReset)
    }

    @Test("Years wider than the scope's leave nothing out, and each end moves the other only where it must")
    func theEnds() {
        var years = AnalyticsYears(bounds: bounds)
        years.take(scopeYears: 1946...1988)
        years.choose(1861...1992)
        #expect(!years.areNarrowed); #expect(years.canReset, "Reset goes back to the scope's own")
        years.choose(first: 1970); #expect(years.shown == 1970...1992)
        years.choose(last: 1960); #expect(years.shown == 1960...1960)
        years.reset(); years.take(scopeYears: nil)
        #expect(years.shown == bounds, "a scope with no document a chart can show has no years of its own")
    }
}

// MARK: - ChartOfASearchTests

/// The owner's answer 1019: *Visualize in Corpus Analytics* charts the documents that the search looked in.
@Suite("L194: the chart that a search opens")
struct ChartOfASearchTests {

    private static let corpus = NamedDocumentSet(record: .init(kind: .workingCorpus, id: UUID()), name: "Berlin airlift",
                                                 documentKeys: ["v1/d1", "v1/d2", "v2/d1"])
    private static let tag = UUID()

    private func chart(_ parameters: SearchParameters, inside set: NamedDocumentSet? = nil) -> AnalyticsParameters? {
        AnalyticsSearchHandoff.chart(of: parameters, inside: set, tagName: { $0 == Self.tag ? "Containment" : nil },
                                     volumesName: { "\($0.count) volumes" })
    }

    @Test("A search with nothing narrowing it opens every indexed volume, whatever text it read")
    func everything() throws {
        for parameters in [SearchParameters(keywords: "withdraw"), .init(keywords: "withdraw", volumeIds: []),
                           .init(keywords: "withdraw", includeSummaries: false, includeNotes: false), .init(keywords: "withdraw", projectId: UUID())] {
            #expect(chart(parameters) == AnalyticsParameters(term: "withdraw"))
        }
        #expect(chart(SearchParameters(personRollupId: 4)) == nil, "no words, no chart")
    }

    @Test("Volumes, one set or one tag alone are the chart's scope, and dates of whole years its years")
    func oneScope() throws {
        let years = DateRange(earliest: "1948-01-01", latest: "1949-12-31")
        for range in [nil, years] {
            let first = range == nil ? nil : 1948, last = range == nil ? nil : 1949
            #expect(chart(.init(keywords: "withdraw", dateRange: range))
                    == AnalyticsParameters(term: "withdraw", yearRangeStart: first, yearRangeEnd: last))
            #expect(chart(.init(keywords: "withdraw", dateRange: range, volumeIds: ["v1", "v2"]))
                    == AnalyticsParameters(term: "withdraw", yearRangeStart: first, yearRangeEnd: last, scopeVolumeIds: ["v1", "v2"], scopeLabel: "2 volumes"))
            #expect(chart(.init(keywords: "withdraw", dateRange: range, documentIds: Self.corpus.documentKeys), inside: Self.corpus)
                    == AnalyticsParameters(term: "withdraw", yearRangeStart: first, yearRangeEnd: last, scopeLabel: "Berlin airlift", scopeRecord: Self.corpus.record))
            #expect(chart(.init(keywords: "withdraw", dateRange: range, userTagIds: [Self.tag.uuidString]))
                    == AnalyticsParameters(term: "withdraw", yearRangeStart: first, yearRangeEnd: last, scopeLabel: "Containment",
                                           scopeRecord: .init(kind: .tag, id: Self.tag)))
        }
    }

    /// One filter at a time, each of which the chart has no scope for, so that none can be left out of the rule unnoticed.
    static let otherFilters: [(String, SearchParameters)] = {
        func with(_ change: (inout SearchParameters) -> Void) -> SearchParameters {
            var parameters = SearchParameters(keywords: "withdraw"); change(&parameters); return parameters
        }
        return [
            ("two days", with { $0.dateRange = DateRange(earliest: "1948-06-24", latest: "1949-05-12") }),
            ("the Years facet", with { $0.yearKeys = ["1948"] }),
            ("no year of the facet's", with { $0.yearKeys = [] }),
            ("two tags", with { $0.userTagIds = [tag.uuidString, UUID().uuidString] }),
            ("a tag that has been deleted", with { $0.userTagIds = [UUID().uuidString] }),
            ("a held list or a project's history", with { $0.documentIds = ["v1/d1"] }),
            ("a gate that holds nothing", with { $0.documentIds = [] }),
            ("only new to the project", with { $0.excludeDocumentIds = ["v1/d1"] }),
            ("a subject area", with { $0.subjectBucketKey = "Arms/Talks" }), ("a subject area by its place", with { $0.subjectBucket = 3 }),
            ("a subject", with { $0.subjectRef = "rec1" }),
            ("a person", with { $0.personRollupId = 4 }), ("a person's code", with { $0.personRef = "p_KHA_1" }),
            ("a kind of document", with { $0.documentTypeFilter = .documentsOnly }), ("no front matter", with { $0.includeFrontMatter = false }),
        ]
    }()

    @Test("Any other filter makes the search itself the scope, with every filter in it", arguments: otherFilters)
    func otherFilter(name: String, parameters: SearchParameters) throws {
        let chart = try #require(chart(parameters), "\(name)")
        #expect(chart.scopeLabel == "Your search", "\(name)")
        #expect(chart.scopeVolumeIds == nil); #expect(chart.scopeRecord == nil)
        #expect(chart.yearRangeStart == nil, "\(name): its dates are in the scope")
        let scope = try #require(chart.scopeSearch, "\(name)")
        // Asked again, the search looks in the same documents: its filters are all there, less its words.
        var asked = parameters
        asked.keywords = nil; asked.includeSummaries = false; asked.includeNotes = false
        #expect(scope.parameters(insideSet: nil) == asked, "\(name)")
    }

    @Test("Two scopes at once make the search the scope, and a set among them is kept by its record")
    func twoAtOnce() throws {
        let both = try #require(chart(.init(keywords: "withdraw", dateRange: DateRange(earliest: "1948-01-01", latest: "1949-12-31"),
                                            volumeIds: ["v1"], documentIds: Self.corpus.documentKeys), inside: Self.corpus))
        let scope = try #require(both.scopeSearch)
        #expect(scope.set == Self.corpus.record); #expect(scope.setName == "Berlin airlift"); #expect(scope.documents == nil)
        #expect(scope.filters.volumeIds == ["v1"])
        #expect(scope.filters.dateRange?.earliest == "1948-01-01", "the documents counted are exactly those the search looked in")
        #expect(scope.parameters(insideSet: ["v1/d1"]).documentIds == ["v1/d1"], "as the set stands when the chart is drawn")
        // Inside the corpus and a held list at once, what was looked in is what both allow, which no record names.
        let held = try #require(chart(.init(keywords: "withdraw", documentIds: ["v1/d2"]), inside: Self.corpus)?.scopeSearch)
        #expect(held.set == nil); #expect(held.documents?.documentKeys == ["v1/d2"])
        #expect(held.parameters(insideSet: nil).documentIds == ["v1/d2"])
    }

    @Test("The words of a search saved by an early version are all charted", arguments: [
        (SearchParameters(keywords: "berlin", phrase: "cold war"), "berlin \"cold war\""),
        (SearchParameters(keywords: "berlin OR vienna", excludedTerms: ["korea", "far east"], prefixWildcard: "negoti"),
         "(berlin OR vienna) negoti* -korea -\"far east\""),
        (SearchParameters(phrase: "cold war"), "\"cold war\""), (SearchParameters(keywords: " say OR said "), "say OR said"),
    ])
    func earlierWords(parameters: SearchParameters, term: String) {
        #expect(chart(parameters)?.term == term)
    }

    /// A chart keys an iPad's window and is saved with a star, so what an earlier version wrote must open.
    @Test("A chart of a search is read back as it was written, and one written before there were sets still opens")
    func writtenAndRead() throws {
        let charts = Self.otherFilters.compactMap { chart($0.1) } + [
            try #require(chart(.init(keywords: "withdraw", documentIds: Self.corpus.documentKeys), inside: Self.corpus)),
            try #require(chart(.init(keywords: "withdraw", volumeIds: ["v1"], documentIds: Self.corpus.documentKeys), inside: Self.corpus)),
        ]
        for chart in charts {
            let back = try JSONDecoder().decode(AnalyticsParameters.self, from: JSONEncoder().encode(chart))
            #expect(back == chart); #expect(back.hashValue == chart.hashValue)
        }
        let earlier = try JSONDecoder().decode(AnalyticsParameters.self, from: Data(#"{"term":"treaty","scopeVolumeIds":["v1"],"scopeLabel":"1948"}"#.utf8))
        #expect(earlier == AnalyticsParameters(term: "treaty", scopeVolumeIds: ["v1"], scopeLabel: "1948"))
    }
}

// MARK: - ChartsLinkTests

/// What *View N documents* and a tapped bar open: the chart's own documents, inside the same set.
@Suite("L194: a chart's link opens Search inside the chart's set")
struct ChartsLinkTests {

    private let reading = CorpusAnalyticsSetReading(kind: .collection, documentKeys: ["v1/d1", "v1/d2", "v2/d1"], source: .record,
                                                    indexedVolumeIds: ["v1", "v2"])

    private func record(_ kind: ReaderSetRecord.Kind) -> (ReaderSetRecord, AnalyticsSearchHandoff.ChartedSet) {
        let record = ReaderSetRecord(kind: kind, id: UUID())
        return (record, .record(record, name: "Kennan", reading: reading))
    }

    @Test("A collection, a corpus and a saved search go as the set, by name; a tag goes as Search's own filter")
    func theSetGoesWithIt() {
        for kind in [ReaderSetRecord.Kind.collection, .workingCorpus, .savedSearch] {
            let (record, set) = record(kind)
            let link = AnalyticsSearchHandoff.destination(term: "embargo", years: 1948...1949, volumeIds: ["v1"], set: set)
            #expect(link.set == NamedDocumentSet(record: record, name: "Kennan", documentKeys: reading.documentKeys))
            #expect(link.set?.workingCorpusId == (kind == .workingCorpus ? record.id : nil))
            #expect(link.parameters.documentIds == nil, "an iPhone drops a gate that's among the filters")
            #expect(link.parameters.volumeIds == ["v1"]); #expect(link.parameters.dateRange?.earliest == "1948-01-01")
            #expect(!link.parameters.includeNotes)
            // The link counts what Search will run: the same filters, inside the set.
            #expect(link.counted == link.parameters.runningInside(workingCorpus: reading.documentKeys))
        }
        let (tag, set) = record(.tag)
        let link = AnalyticsSearchHandoff.destination(term: "embargo", years: nil, volumeIds: nil, set: set)
        #expect(link.set == nil); #expect(link.parameters.userTagIds == [tag.id.uuidString])
        #expect(link.counted.documentIds == reading.documentKeys, "counted in the documents the chart counted")
        #expect(link.counted.userTagIds.isEmpty)
    }

    @Test("A chart of a search goes back to that search, with the chart's word, and narrower where the reader made it so")
    func backToTheSearch() {
        let corpus = NamedDocumentSet(record: .init(kind: .workingCorpus, id: UUID()), name: "Berlin airlift", documentKeys: ["v1/d1", "v2/d1"])
        let search = SearchParameters(keywords: "berlin", dateRange: DateRange(earliest: "1948-06-24", latest: "1949-05-12"),
                                      volumeIds: ["v1", "v2"], documentIds: corpus.documentKeys)
        let scope = AnalyticsSearchScope(search, inside: corpus)
        let link = AnalyticsSearchHandoff.destination(term: "withdraw", years: nil, volumeIds: nil, set: .search(scope, inside: corpus))
        #expect(link.set == corpus); #expect(link.parameters.keywords == "withdraw")
        #expect(link.parameters.dateRange == search.dateRange); #expect(link.parameters.volumeIds == ["v1", "v2"])
        #expect(link.counted.documentIds == corpus.documentKeys)
        // With a tag among its filters too, the count is narrowed by it, as Search's list is.
        var tagged = search
        tagged.userTagIds = [UUID().uuidString]
        let both = AnalyticsSearchHandoff.destination(term: "withdraw", years: nil, volumeIds: nil,
                                                      set: .search(AnalyticsSearchScope(tagged, inside: corpus), inside: corpus))
        #expect(both.parameters.userTagIds == tagged.userTagIds); #expect(both.counted.userTagIds == tagged.userTagIds)
        #expect(both.counted.documentIds == corpus.documentKeys)
        // One bar, in one year: what the search looked in, and the bar's share of it.
        let bar = AnalyticsSearchHandoff.destination(term: "withdraw", years: 1949...1949, volumeIds: ["v2"], set: .search(scope, inside: corpus))
        #expect(bar.parameters.volumeIds == ["v2"])
        #expect(bar.parameters.dateRange == DateRange(earliest: "1949-01-01", latest: "1949-05-12"))
        // A held list has no record: its documents go alone, under the scope's own name.
        let held = AnalyticsSearchScope(SearchParameters(keywords: "berlin", documentIds: ["v1/d1"]), inside: nil)
        let back = AnalyticsSearchHandoff.destination(term: "withdraw", years: nil, volumeIds: nil, set: .search(held, inside: nil))
        #expect(back.set == NamedDocumentSet(record: nil, name: "Your search", documentKeys: ["v1/d1"]))
        #expect(back.counted.documentIds == ["v1/d1"])
    }

    @Test("A set counts the documents of the volumes this device has indexed, and says how many it leaves out")
    func partlyIndexed() {
        let reading = CorpusAnalyticsSetReading(kind: .workingCorpus, documentKeys: ["v1/d1", "v2/d1", "v2/d2", "v1/d1"], source: .record,
                                                indexedVolumeIds: ["v1"])
        #expect(reading.total == 3); #expect(reading.documents.count == 1); #expect(reading.notIndexed == 2)
        #expect(reading.documentKeys == ["v1/d1"]); #expect(reading.scope == .documents(.init(documentKeys: ["v1/d1"])))
        let gone = CorpusAnalyticsSetReading(SemanticMapScopeReading(kind: .tag, documentKeys: [], source: .gone), indexedVolumeIds: ["v1"])
        #expect(gone.scope == .documents(.none), "a deleted tag is a scope of nothing, and never everything")
    }

    /// Over a real index: the search's filters are asked again, and give the documents that the search looked in.
    @Test("A chart of a search counts what the search would find for its word")
    func overAnIndex() async throws {
        try await withAnalyticsTempDir { dir in
            let (service, search) = try await ScopeFixture.make(in: dir)
            for parameters in [SearchParameters(keywords: "wheat", dateRange: DateRange(earliest: "1945-06-01", latest: "1946-03-01")),
                               .init(keywords: "coal", includeFrontMatter: false), .init(keywords: "coal", yearKeys: ["1948", "1949"]),
                               .init(keywords: "coal", documentIds: ["frus1946v01/d1", "frus1946v01/preface"]),
                               .init(keywords: "coal", userTagIds: [ScopeFixture.tag], documentIds: ["frus1946v01/d1", "frus1946v01/d2", "frus1948v02/d3"]),
                               .init(keywords: "coal", volumeIds: ["frus1948v02"], excludeDocumentIds: ["frus1948v02/d3"])] {
                let scope = AnalyticsSearchScope(parameters, inside: nil)
                let keys = try await search.documentKeysAllowed(by: scope.parameters(insideSet: nil))
                let reading = CorpusAnalyticsSetReading(kind: nil, documentKeys: keys, source: .record, indexedVolumeIds: ["frus1946v01", "frus1948v02"])
                let charted = try await service.termFrequencyByVolume(term: "embargo", scope: reading.scope).reduce(0) { $0 + $1.count }
                var again = parameters
                again.keywords = "embargo"; again.includeSummaries = false; again.includeNotes = false
                #expect(try await search.searchCount(parameters: again) == charted); #expect(charted > 0)
                let link = AnalyticsSearchHandoff.destination(term: "embargo", years: nil, volumeIds: nil, set: .search(scope, inside: nil))
                #expect(try await AnalyticsSearchHandoff.match(for: link.counted, in: search).count == charted)
            }
            #expect(try await search.documentKeysAllowed(by: SearchParameters(keywords: "wheat")).count == 9, "no filter lets every page through")
        }
    }
}

// MARK: - SavedChartOfASetTests

/// The words of a saved figure and table over a set (the owner's answer 1023), read whole.
/// The owner's answer 1023: what Search says of the set it runs inside. A working corpus keeps the words it had.
@Suite("L194: Search names the set it searches inside, by its kind")
struct DocumentSetCopyTests {

    @Test("Each kind has its words over the results, on the ✕ and in the Mac's help, and another search's documents have a held list's")
    func words() {
        #expect(DocumentSetCopy.banner("Berlin airlift") == "Inside “Berlin airlift”")
        let expected: [(ReaderSetRecord.Kind?, String, String)] = [
            (.workingCorpus, "Leave this working corpus", "Leave this working corpus and search the full scope again"),
            (.collection, "Leave this collection", "Leave this collection and search the full scope again"),
            (.savedSearch, "Leave this saved search", "Leave this saved search and search the full scope again"),
            (nil, "Stop searching within these results", "Stop searching within these results"),
        ]
        for (kind, leave, help) in expected {
            #expect(DocumentSetCopy.leave(kind) == leave); #expect(DocumentSetCopy.leaveHelp(kind) == help)
        }
        #expect(ZeroResultCopy.denominator(for: .collection(name: "Who Lost China?"), hasTextTerms: true, indexedVolumeCount: 553)
                == "No results here means none in what you searched: the collection “Who Lost China?”")
        #expect(ZeroResultCopy.denominator(for: .savedSearch(name: "Berlin blockade"), hasTextTerms: true, indexedVolumeCount: 553)
                == "No results here means none in what you searched: the saved search “Berlin blockade.”")
    }
}

@Suite("L194: a saved chart names the set it counts")
struct SavedChartOfASetTests {

    private let locale = Locale(identifier: "en_US"), utc = TimeZone(identifier: "UTC")!

    private func reading(_ kind: ReaderSetRecord.Kind?, named: Int, indexed: Int) -> CorpusAnalyticsSetReading {
        CorpusAnalyticsSetReading(kind: kind, documentKeys: (1...named).map { $0 <= indexed ? "v1/d\($0)" : "v2/d\($0)" },
                                  source: .record, indexedVolumeIds: ["v1"])
    }

    private func statement(_ set: CorpusAnalyticsExport.CountedSet, axis: AnalyticsChartAxis = .byYear) -> AnalyticsProvenance {
        CorpusAnalyticsExport.provenance(
            terms: ["withdraw"], axis: axis, scopeLabel: nil, set: set,
            indexedVolumes: .init(indexedVolumeIds: ["v1"], catalog: .init(offeredVolumeIds: ["v1"], listing: nil)),
            yearRange: 1946...1988, isNormalized: axis == .byYear, normalizationMode: .percentOfDocuments, unit: .documents,
            locale: locale, timeZone: utc)
    }

    /// The method's lines that a set changes: its scope, what the counts cover, and what a share is of.
    private func lines(_ statement: AnalyticsProvenance) -> [String] {
        let host = AnalyticsProvenance.Host(appVersion: "1.2", locale: locale, calendar: Calendar(identifier: .gregorian), timeZone: utc)
        return statement.methodText(for: host).components(separatedBy: "\n").filter { $0.hasPrefix("Scope:") || $0.hasPrefix("Corpus:") }
    }

    @Test("A working corpus, whole and in part, one of its documents left out, and a set of one document")
    func aWorkingCorpus() throws {
        let whole = statement(.init(reading(.workingCorpus, named: 282, indexed: 282), name: "Berlin airlift"))
        #expect(lines(whole) == [
            "Scope: the working corpus “Berlin airlift”",
            "Corpus: counts cover the 282 documents in the working corpus “Berlin airlift” and nothing else. All of them are in volumes indexed on this device.",
        ])
        #expect(whole.plate?.scope == ["This figure only counts the 282 documents in the working corpus “Berlin airlift.”"])
        #expect(whole.scopeDescription == "Berlin airlift", "the facts line has the bare name, as the maps' has")

        let part = statement(.init(reading(.workingCorpus, named: 282, indexed: 119), name: "Berlin airlift"))
        #expect(lines(part).last == "Corpus: counts cover 119 of the 282 documents in the working corpus “Berlin airlift.” The others are in volumes this device has not indexed.")
        #expect(part.plate?.scope == ["This figure only counts 119 of the 282 documents in the working corpus “Berlin airlift,” the ones in volumes this device has indexed."])

        let allButOne = statement(.init(reading(.collection, named: 6, indexed: 5), name: "The Long Telegram and Its Readers"))
        #expect(lines(allButOne) == [
            "Scope: the collection “The Long Telegram and Its Readers”",
            "Corpus: counts cover 5 of the 6 documents in the collection “The Long Telegram and Its Readers.” The other one is in a volume this device has not indexed.",
        ])
        let one = statement(.init(reading(.tag, named: 1, indexed: 1), name: "Containment"))
        #expect(lines(one) == ["Scope: the tag “Containment”",
                               "Corpus: counts cover the 1 document tagged “Containment” and nothing else. It is in a volume indexed on this device."])
        #expect(one.plate?.scope == ["This figure only counts the 1 document tagged “Containment.”"])
    }

    @Test("A saved search, by the volumes it ran over, and the documents a search looked in, by what narrowed it")
    func searches() throws {
        let saved = statement(.init(CorpusAnalyticsSetReading(kind: .savedSearch, documentKeys: (1...900).map { "v1/d\($0)" },
                                                              source: .search(searchedVolumes: 1, keptFirst: nil), indexedVolumeIds: ["v1"]),
                                    name: "Berlin blockade"))
        #expect(lines(saved) == ["Scope: the saved search “Berlin blockade”",
                                 "Corpus: counts cover the 900 documents found by the saved search “Berlin blockade” in the 1 volume indexed on this device."])

        let corpus = NamedDocumentSet(record: .init(kind: .workingCorpus, id: UUID()), name: "Berlin airlift", documentKeys: ["v1/d1"])
        func searched(_ parameters: SearchParameters, inside set: NamedDocumentSet? = nil) -> AnalyticsProvenance {
            statement(.init(search: AnalyticsSearchScope(parameters, inside: set), reading: reading(nil, named: 35, indexed: 35),
                            resources: .none, locale: locale))
        }
        let days = DateRange(earliest: "1948-06-24", latest: "1949-05-12")
        let blockade = searched(.init(keywords: "withdraw", dateRange: days, documentIds: corpus.documentKeys), inside: corpus)
        #expect(lines(blockade) == [
            "Scope: the documents a search looked in",
            "Corpus: counts cover the 35 documents that a search looked in: inside the working corpus “Berlin airlift,” dated June 24, 1948, to May 12, 1949.",
        ])
        #expect(blockade.plate?.scope == ["This figure only counts the 35 documents that a search looked in: inside the working corpus “Berlin airlift,” dated June 24, 1948, to May 12, 1949."])
        #expect(blockade.scopeDescription == "The documents a search looked in")
        // A held list has no name of its own, and a set alone ends its sentence inside its marks.
        #expect(lines(searched(.init(keywords: "withdraw", documentIds: ["v1/d1", "v1/d2"], includeFrontMatter: false))).last
                == "Corpus: counts cover the 35 documents that a search looked in: inside a set of 2 documents, leaving out all front matter.")
        #expect(lines(searched(.init(keywords: "withdraw", documentIds: corpus.documentKeys), inside: corpus)).last
                == "Corpus: counts cover the 35 documents that a search looked in: inside the working corpus “Berlin airlift.”")
    }

    /// Every filter that can make a search the chart's scope is named, so a table never says less than was left out.
    @Test("Each filter that narrowed the search is named", arguments: ChartOfASearchTests.otherFilters)
    func everyFilterIsNamed(name: String, parameters: SearchParameters) {
        let set = CorpusAnalyticsExport.CountedSet(search: AnalyticsSearchScope(parameters, inside: nil),
                                                   reading: reading(nil, named: 35, indexed: 35), resources: .none, locale: locale)
        #expect(set.narrowedBy.count == 1, "\(name): \(set.narrowedBy)")
        #expect(lines(statement(set)).last?.contains(": ") == true)
    }

    @Test("A share is of the scope's documents, and a chart of volumes says what it said")
    func shares() throws {
        let set = statement(.init(reading(.workingCorpus, named: 2, indexed: 2), name: "Berlin airlift"))
        #expect(set.valueModeCaveat?.contains("all of its documents in this scope") == true)
        let volumes = CorpusAnalyticsExport.provenance(
            terms: ["withdraw"], axis: .byYear, scopeLabel: "1948",
            indexedVolumes: .init(indexedVolumeIds: ["v1"], catalog: .init(offeredVolumeIds: ["v1", "v2"], listing: nil)),
            yearRange: 1946...1988, isNormalized: true, normalizationMode: .percentOfDocuments, unit: .documents, locale: locale, timeZone: utc)
        #expect(volumes.valueModeCaveat?.contains("in the volumes counted") == true)
        #expect(lines(volumes) == ["Scope: 1948", "Corpus: counts cover only the 1 volume indexed on this device, not the entire FRUS series."])
        #expect(volumes.plate?.scope == ["This figure only counts the documents in “1948.”"])
    }
}
