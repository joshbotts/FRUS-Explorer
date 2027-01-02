// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
import SwiftUI
import SwiftData
@testable import FRUSExplorer

// Row L194: a chart of Corpus Analytics counts one of the reader's tags, collections, working corpora or saved searches, or
// the documents a search looked in (the owner's answers 748, 1015, 1018, 1019 and 1037). The counting is FRUSCoreKit's
// (`CorpusAnalyticsScopeTests.swift`); here are the choice, the reading of the reader's records, and an open chart that
// follows them.
//
// Version history:
//   1.0 — 2026-12-30: row L194

// MARK: - CorpusChartScopeTests

/// The choice as one value (`CorpusChartScope`): what a chart counts, what its button reads and what its links open.
@Suite("L194: what a chart counts is one choice, and its links open the same documents")
struct CorpusChartScopeTests {

    private static let corpus = ReaderSetRecord(kind: .workingCorpus, id: UUID())
    private static let berlin = ["frus1946v01/d1", "frus1946v01/d2", "frus1948v02/d1", "frus9999v01/d1"]

    /// What `keys` come to with the fixture's two volumes indexed.
    private static func outcome(_ keys: [String] = berlin, _ source: SemanticMapScopeReading.Source = .record) -> CorpusAnalyticsSetReader.Outcome {
        .init(reading: CorpusAnalyticsSetReading(kind: .workingCorpus, documentKeys: keys, source: source,
                                                 indexedVolumeIds: ["frus1946v01", "frus1948v02"]))
    }

    @Test("Volumes, a set and every volume each let go of the others, and a set that hasn't been read counts nothing yet")
    func oneChoice() {
        var scope = CorpusChartScope()
        #expect(!scope.isNarrowed && scope.counted == .everything && scope.label == nil)
        scope.choose(volumeIds: ["frus1946v01"], label: "1946, volume I")
        #expect(scope.isNarrowed && scope.counted == .volumes(["frus1946v01"]) && scope.label == "1946, volume I")

        scope.choose(.record(Self.corpus), label: "Berlin airlift")
        #expect(scope.isNarrowed && scope.volumeIds == nil && scope.set?.record == Self.corpus && scope.label == "Berlin airlift")
        #expect(scope.counted == nil && scope.reading == nil, "until it's read, a set isn't every document")
        #expect(scope.destination(term: "embargo", years: nil) == nil && scope.countedSet(resources: .bundled) == nil)

        // Read, with the name it has now; and one that has been deleted since keeps the name it had.
        scope.take(Self.outcome(), name: "Berlin, renamed")
        #expect(scope.counted == .documents(.init(documentKeys: Array(Self.berlin.dropLast()))) && scope.label == "Berlin, renamed")
        scope.take(Self.outcome([], .gone), name: nil)
        #expect(scope.counted == .documents(.none) && scope.label == "Berlin, renamed", "never every document")
        // Chosen again, it's read again.
        scope.choose(.record(Self.corpus), label: "Berlin airlift")
        #expect(scope.outcome == nil)

        // No volume chosen is every volume, and what a set came to means nothing without it.
        scope.choose(volumeIds: [], label: "Nothing")
        #expect(scope == CorpusChartScope())
        scope.take(Self.outcome(), name: "Late")
        #expect(scope == CorpusChartScope())
    }

    @Test("A hand-over and a saved chart name their scope, a set before any volumes")
    func asItWasHandedOver() {
        let search = AnalyticsSearchScope(SearchParameters(yearKeys: ["1948"]), inside: nil)
        #expect(CorpusChartScope(volumeIds: ["v1"], label: "One", record: nil, search: nil).counted == .volumes(["v1"]))
        #expect(CorpusChartScope(volumeIds: [], label: "None", record: nil, search: nil) == CorpusChartScope())
        #expect(CorpusChartScope(volumeIds: ["v1"], label: "Berlin", record: Self.corpus, search: nil).set == .record(Self.corpus))
        let ofASearch = CorpusChartScope(volumeIds: nil, label: "Your search", record: nil, search: search)
        #expect(ofASearch.set == .search(search) && ofASearch.label == "Your search")
        // An open chart follows the set's record, or that of the set its search was inside.
        #expect(CorpusChartSet.record(Self.corpus).followed == Self.corpus)
        #expect(CorpusChartSet.search(search).followed == nil)
        let inside = AnalyticsSearchScope(SearchParameters(yearKeys: ["1948"], documentIds: ["v1/d1"]),
                                          inside: NamedDocumentSet(record: Self.corpus, name: "Berlin", documentKeys: ["v1/d1"]))
        #expect(CorpusChartSet.search(inside).followed == Self.corpus)
    }

    @Test("The line beside the link counts the volumes the chart looks in: the index's, the scope's among them, or the set's")
    func volumesLookedIn() {
        let indexed: Set<String> = ["frus1946v01", "frus1948v02", "frus1949v03"]
        var scope = CorpusChartScope()
        #expect(scope.searchedVolumeCount(indexed: indexed) == 3)
        scope.choose(volumeIds: ["frus1946v01", "frus9999v01"], label: "Two")
        #expect(scope.searchedVolumeCount(indexed: indexed) == 1)
        scope.choose(.record(Self.corpus), label: "Berlin")
        #expect(scope.searchedVolumeCount(indexed: indexed) == 0)
        scope.take(Self.outcome(), name: nil)
        #expect(scope.searchedVolumeCount(indexed: indexed) == 2)
    }

    /// A tapped bar of a subseries opened every indexed volume of that subseries, whatever the chart was kept to: with three
    /// volumes of 1969–76 in scope, a bar that counted those three opened all of them (in 1.1.1 too).
    @Test("A tapped bar opens its volumes in the chart's scope and no others, and inside the chart's set")
    func aTappedBarStaysInTheScope() throws {
        let subseries = ["frus1946v01", "frus1946v02", "frus1946v03"]
        var scope = CorpusChartScope()
        #expect(scope.destination(term: "embargo", years: nil, bar: subseries)?.parameters.volumeIds == subseries)
        scope.choose(volumeIds: ["frus1946v02", "frus1948v02"], label: "Two")
        #expect(scope.destination(term: "embargo", years: nil)?.parameters.volumeIds == ["frus1946v02", "frus1948v02"])
        #expect(scope.destination(term: "embargo", years: nil, bar: subseries)?.parameters.volumeIds == ["frus1946v02"])

        scope.choose(.record(Self.corpus), label: "Berlin airlift")
        scope.take(Self.outcome(), name: nil)
        let bar = try #require(scope.destination(term: "embargo", years: nil, bar: subseries))
        #expect(bar.parameters.volumeIds == subseries && bar.parameters.documentIds == nil, "the set goes beside the search")
        #expect(bar.set == NamedDocumentSet(record: Self.corpus, name: "Berlin airlift", documentKeys: Array(Self.berlin.dropLast())))
        #expect(bar.counted.documentIds == Array(Self.berlin.dropLast()))
        let link = try #require(scope.destination(term: "embargo", years: 1946...1948))
        #expect(link.parameters.volumeIds == nil && link.parameters.dateRange == DateRange(earliest: "1946-01-01", latest: "1948-12-31"))
    }

    @Test("A saved file names the set the chart counts, by its name as it stands")
    func theSavedFileNamesTheSet() throws {
        var scope = CorpusChartScope()
        scope.choose(volumeIds: ["frus1946v01"], label: "1946")
        #expect(scope.countedSet(resources: .bundled) == nil)
        scope.choose(.record(Self.corpus), label: "Berlin airlift")
        scope.take(Self.outcome(), name: "Berlin airlift")
        let statement = CorpusAnalyticsExport.provenance(
            terms: ["withdraw"], axis: .byYear, scopeLabel: nil, set: scope.countedSet(resources: .bundled),
            indexedVolumes: .init(indexedVolumeIds: ["frus1946v01", "frus1948v02"], catalog: .init(offeredVolumeIds: [], listing: nil)),
            yearRange: 1946...1948, isNormalized: false, normalizationMode: .raw, unit: .documents, locale: Locale(identifier: "en_US"))
        let sentence = "This figure only counts 3 of the 4 documents in the working corpus “Berlin airlift,” the ones in volumes this device has indexed."
        #expect(statement.plate?.scope == [sentence])
    }
}

// MARK: - SavedChartOfASetQueryTests

/// A chart saved with the star, and one in the list of recent ones, keep their set by its record (row L194).
@Suite("L194: a saved chart keeps its set, and one saved before still opens")
struct SavedChartOfASetQueryTests {

    private static func query(_ record: ReaderSetRecord? = nil, _ search: AnalyticsSearchScope? = nil) -> SavedAnalyticsQuery {
        SavedAnalyticsQuery(id: UUID(), terms: ["withdraw"], axis: .byYear, yearStart: 1946, yearEnd: 1988, scopeVolumeIds: nil,
                            scopeLabel: "Berlin", savedAt: .distantPast, valueUnit: .documents, scopeRecord: record, scopeSearch: search)
    }

    @Test("Charts of two sets, of a search and of every volume are different charts, and one of a set comes back whole")
    func setsAreTold() throws {
        let corpus = ReaderSetRecord(kind: .workingCorpus, id: UUID()), other = ReaderSetRecord(kind: .workingCorpus, id: UUID())
        let first = AnalyticsSearchScope(SearchParameters(yearKeys: ["1948"]), inside: nil)
        let second = AnalyticsSearchScope(SearchParameters(yearKeys: ["1949"]), inside: nil)
        let all = [Self.query(), Self.query(corpus), Self.query(other), Self.query(nil, first), Self.query(nil, second)]
        for (i, a) in all.enumerated() {
            for (j, b) in all.enumerated() { #expect(a.matchesQuery(b) == (i == j), "\(i) and \(j)") }
        }
        let kept = try JSONDecoder().decode([SavedAnalyticsQuery].self, from: JSONEncoder().encode(all))
        #expect(kept == all)
        #expect(kept[1].menuLabel == "withdraw · \(AnalyticsChartAxis.byYear.pickerLabel) · Berlin")
    }

    /// The view's own calls are read here: each way that a chart opens, or changes its scope, lets go of the years of the scope
    /// before it (`AnalyticsYearsTests.openedOverAnotherChart`).
    @Test("A saved chart opens on the years it was saved with, whatever scope was on screen, and so does one that's handed over")
    func restoredOverAnotherChart() throws {
        var years = AnalyticsYears(bounds: 1861...1992)
        years.take(scopeYears: 1946...1988)
        years.open(Self.query())
        years.take(scopeYears: nil)
        #expect(years.shown == 1946...1988 && years.areNarrowed, "1946 to 1988, of every volume")

        typealias Scan = NaturalLanguageReadinessScanTests
        let view = Scan.code(try String(contentsOf: Scan.repoRoot.appending(path: "FRUSExplorer/Analytics/AnalyticsView.swift"), encoding: .utf8))
        #expect(view.components(separatedBy: "chartScope = CorpusChartScope(").count - 1 == 3, "none, a saved chart's, and a hand-over's")
        for (declaration, opens) in [("private func restoreQuery(", "years.open(q)"), ("private func applyAnalyticsParameters(", "years.open(params)"),
                                     ("private func changeScope(", "years.leaveScope()")] {
            let start = try #require(view.range(of: declaration), "\(declaration) has gone")
            let body = view[try #require(Scan.braceBody(in: view, after: start.upperBound))]
            #expect(body.contains(opens), "\(declaration) keeps the years of the scope before")
        }
        #expect(!view.contains("chartScope.choose("), "a change of scope that keeps the years of the one before")
    }

    @Test("A chart that 1.1.1 saved decodes, and is one of volumes")
    func anOlderOneDecodes() throws {
        let json = #"[{"id":"7F6B1D0C-6B0E-4B7C-9D55-0A3B6C1E2F40","terms":["Berlin"],"axis":"\#(AnalyticsChartAxis.byYear.rawValue)","yearStart":1861,"yearEnd":1992,"scopeVolumeIds":["frus1948v02"],"scopeLabel":"1948","savedAt":0}]"#
        let kept = try #require(try JSONDecoder().decode([SavedAnalyticsQuery].self, from: Data(json.utf8)).first)
        #expect(kept.scopeRecord == nil && kept.scopeSearch == nil && kept.scopeVolumeIds == ["frus1948v02"])
    }

    /// The lists are kept in the app's settings, and a chart of a held list keeps the list's documents.
    @Test("A chart of the longest list that Search holds is a small file")
    func aHeldListIsSmall() throws {
        let keys = (0..<SearchViewModel.searchHardLimit).map { "frus1961-63v\(String(format: "%02d", $0 % 25))/d\($0 / 25 + 1)" }
        let search = AnalyticsSearchScope(SearchParameters(keywords: "berlin", documentIds: keys), inside: nil)
        #expect(search.documents?.count == keys.count)
        let bytes = try JSONEncoder().encode(Self.query(nil, search)).count
        #expect(bytes < 200_000, "\(bytes) bytes for \(keys.count) documents")
    }
}

// MARK: - CorpusAnalyticsSetReaderTests

/// `CorpusAnalyticsSetReader` over the reader's records and a real index of two volumes (`ScopeFixture`).
@Suite("L194: a chart reads the reader's sets as they stand, and a search whole", .serialized)
@MainActor
struct CorpusAnalyticsSetReaderTests {

    private static let indexed: Set<String> = [ScopeFixture.first, ScopeFixture.second]

    /// The fixture's search, an empty store of the reader's records, and a reader over both.
    private static func with(_ body: @MainActor (SearchService, ModelContext, CorpusAnalyticsSetReader) async throws -> Void) async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("FRUSChartSet-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir.appendingPathComponent("volumes"), withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let (_, search) = try await ScopeFixture.make(in: dir)
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        try await body(search, context, reader(context, search))
        withExtendedLifetime(container) {}
    }

    private static func reader(_ context: ModelContext, _ search: SearchService?) -> CorpusAnalyticsSetReader {
        CorpusAnalyticsSetReader(records: SemanticMapScopeReader(modelContext: context, searchService: search, indexedVolumeCount: indexed.count),
                                 indexedVolumeIds: indexed)
    }

    private static func record(_ kind: ReaderSetRecord.Kind, _ id: UUID) -> CorpusChartSet { .record(ReaderSetRecord(kind: kind, id: id)) }

    @Test("A tag, a collection and a working corpus are read from their records, and the documents that aren't indexed are counted apart")
    func fromTheRecords() async throws {
        try await Self.with { _, context, reader in
            let tag = UserTag(name: "To read next")
            context.insert(tag)
            for (volume, document) in [(ScopeFixture.first, "d1"), (ScopeFixture.first, "d1"), (ScopeFixture.second, "d3"), ("frus9999v01", "d1")] {
                context.insert(DocumentTagAssignment(volumeId: volume, documentId: document, tagId: tag.id))
            }
            let collection = Collection(name: "")
            context.insert(collection)
            for (order, (volume, document)) in [(ScopeFixture.first, "d2"), (ScopeFixture.second, "d1"), ("", "")].enumerated() {
                let entry = CollectionEntry(collectionId: collection.id, documentId: document, volumeId: volume, sortOrder: order)
                entry.collection = collection
                context.insert(entry)
            }
            let corpus = WorkingCorpus(name: "Elsewhere", documentKeys: ["frus9999v01/d1", "frus9999v01/d2"])
            context.insert(corpus)
            try context.save()

            // One document tagged twice, as two devices can, is one document.
            let tagged = try await reader.read(Self.record(.tag, tag.id)).reading
            #expect(tagged.documentKeys.sorted() == ["\(ScopeFixture.first)/d1", "\(ScopeFixture.second)/d3"])
            #expect(tagged.kind == .tag && tagged.total == 3 && tagged.notIndexed == 1 && tagged.source == .record)
            let collected = try await reader.read(Self.record(.collection, collection.id)).reading
            #expect(collected.documentKeys.sorted() == ["\(ScopeFixture.first)/d2", "\(ScopeFixture.second)/d1"] && collected.notIndexed == 0)
            let elsewhere = try await reader.read(Self.record(.workingCorpus, corpus.id)).reading
            #expect(elsewhere.total == 2 && elsewhere.documents.isEmpty)

            #expect(reader.name(of: ReaderSetRecord(kind: .tag, id: tag.id)) == "To read next")
            #expect(reader.name(of: ReaderSetRecord(kind: .collection, id: collection.id)) == "Untitled Collection", "as its rows name it")
            for set in [Self.record(.tag, tag.id), Self.record(.collection, collection.id), Self.record(.workingCorpus, corpus.id)] {
                #expect(!reader.runsASavedSearch(set))
            }
        }
    }

    @Test("A saved search is every document that Search finds for it, inside the corpus it was saved in, and a linked collection follows it")
    func fromTheSearch() async throws {
        try await Self.with { search, context, reader in
            let embargo = SavedSearch(name: "Embargo", parameters: SearchParameters(keywords: "embargo"))
            // The owner's answer 1037: a search saved inside a working corpus stays inside it.
            let inside = SavedSearch(name: "Embargo, inside", parameters: SearchParameters(
                keywords: "embargo", documentIds: ["\(ScopeFixture.first)/d1", "\(ScopeFixture.first)/d3", "frus9999v01/d1"]))
            context.insert(embargo); context.insert(inside)
            let linked = Collection(name: "Follows it")
            linked.savedSearchId = embargo.id
            context.insert(linked)
            let stray = CollectionEntry(collectionId: linked.id, documentId: "d3", volumeId: ScopeFixture.first, sortOrder: 0)
            stray.collection = linked
            context.insert(stray)
            let orphan = Collection(name: "Orphan")
            orphan.savedSearchId = UUID()
            context.insert(orphan)
            try context.save()

            let whole = try await reader.read(Self.record(.savedSearch, embargo.id)).reading
            let found = try await search.search(parameters: embargo.searchParameters, limit: 100)
            #expect(whole.kind == .savedSearch && whole.total == whole.documents.count)
            #expect(Set(whole.documentKeys) == Set(found.map { "\($0.volumeId)/\($0.documentId)" }) && whole.total == 7)
            #expect(whole.source == .search(searchedVolumes: 2, keptFirst: nil))
            let kept = try await reader.read(Self.record(.savedSearch, inside.id)).reading
            #expect(kept.documentKeys == ["\(ScopeFixture.first)/d1"])

            let followed = try await reader.read(Self.record(.collection, linked.id)).reading
            #expect(followed.kind == .collection && Set(followed.documentKeys) == Set(whole.documentKeys), "and not the entry it leaves out")
            #expect(reader.runsASavedSearch(Self.record(.savedSearch, embargo.id)) && reader.runsASavedSearch(Self.record(.collection, linked.id)))
            #expect(try await reader.read(Self.record(.collection, orphan.id)).reading.source == .linkedSearchGone)
            #expect(!reader.runsASavedSearch(Self.record(.collection, orphan.id)))

            // Before this device has a search to run, nothing is found by one, and nothing says the set is empty.
            let early = try await Self.reader(context, nil).read(Self.record(.savedSearch, embargo.id)).reading
            #expect(early.source == .searchFailed && early.documents.isEmpty)
        }
    }

    @Test("A set that has been deleted is nothing, and never every document")
    func deleted() async throws {
        try await Self.with { _, _, reader in
            for kind in ReaderSetRecord.Kind.allCases {
                let reading = try await reader.read(Self.record(kind, UUID())).reading
                #expect(reading.kind == kind && reading.source == .gone && reading.documents.isEmpty && reading.total == 0)
                #expect(reader.name(of: ReaderSetRecord(kind: kind, id: UUID())) == nil)
            }
        }
    }

    /// *Search within this corpus* reads its set again when it's chosen (`CloudWordPlace.handover(of:reader:title:)`). Inside a
    /// set of nothing Search finds nothing, and says only that, as it does of a word that isn't there.
    @Test("A cloud's word is searched inside its set, and where there's nothing to look in the cloud says why and opens no search")
    func aCloudsSearch() async throws {
        try await Self.with { _, context, reader in
            let corpus = WorkingCorpus(name: "Berlin", documentKeys: ["\(ScopeFixture.first)/d1", "frus9999v01/d1"])
            let elsewhere = WorkingCorpus(name: "Elsewhere", documentKeys: ["frus9999v01/d1", "frus9999v01/d2"])
            let embargo = SavedSearch(name: "Embargo", parameters: SearchParameters(keywords: "embargo"))
            let linked = Collection(name: "Follows it"), empty = Collection(name: "Kennan")
            linked.savedSearchId = embargo.id
            for record in [corpus, elsewhere] { context.insert(record) }
            for record in [linked, empty] { context.insert(record) }
            context.insert(embargo)
            try context.save()
            // Taken before the records go: a deleted one can't be asked for its id.
            let corpusId = corpus.id, searchId = embargo.id, linkedId = linked.id
            @MainActor func handover(_ scope: WordCloudScope, by reader: CorpusAnalyticsSetReader) async throws -> CloudWordPlace.Handover {
                let place = CloudWordPlace(scope, volumeIdsOfSubseries: { _ in [] }, in: context, indexedVolumeIds: Self.indexed)
                let comesTo = await place?.handover(of: "say OR said", reader: reader, title: "Its title")
                return try #require(comesTo)
            }

            // Inside the corpus, by its record and its name, in the documents that are indexed here.
            let words = SearchParameters(keywords: "say OR said")
            #expect(try await handover(.workingCorpus(id: corpusId), by: reader) == .search(words, inside: NamedDocumentSet(
                record: ReaderSetRecord(kind: .workingCorpus, id: corpusId), name: "Berlin", documentKeys: ["\(ScopeFixture.first)/d1"])))
            guard case .search(words, let whole?) = try await handover(.savedSearch(id: searchId), by: reader) else {
                Issue.record("no search inside the saved search"); return
            }
            #expect(whole.name == "Embargo" && whole.documentKeys.count == 7)
            // Volumes, days and a tag are among the search's own filters, and there is no set to read.
            #expect(try await handover(.volume(volumeId: ScopeFixture.first), by: reader)
                    == .search(SearchParameters(keywords: "say OR said", volumeIds: [ScopeFixture.first]), inside: nil))

            // Nothing in it, nothing of it indexed here, or a search that can't run.
            #expect(try await handover(.collection(id: empty.id), by: reader) == .nothing("This collection has no documents."))
            #expect(try await handover(.workingCorpus(id: elsewhere.id), by: reader)
                    == .nothing("This working corpus’s 2 documents are in volumes you haven’t indexed."))
            let unanswered = CloudWordPlace.Handover.nothing("The saved search couldn’t run, because the search index didn’t answer.")
            #expect(try await handover(.savedSearch(id: searchId), by: Self.reader(context, nil)) == unanswered)
            #expect(try await handover(.collection(id: linkedId), by: Self.reader(context, nil)) == unanswered)

            // Deleted since the cloud was counted.
            context.delete(corpus); context.delete(embargo)
            try context.save()
            #expect(try await handover(.workingCorpus(id: corpusId), by: reader)
                    == .nothing("This working corpus has been deleted, here or on another device."))
            #expect(try await handover(.savedSearch(id: searchId), by: reader)
                    == .nothing("This saved search has been deleted, here or on another device."))
            #expect(try await handover(.collection(id: linkedId), by: reader)
                    == .nothing("The saved search this collection follows has been deleted."))
        }
    }

    /// The owner's answer 1019: whatever narrowed the search, the chart counts the documents it looked in.
    @Test("A search's scope is the documents its filters let through, whatever it searched them for, inside its set as that stands")
    func whatASearchLookedIn() async throws {
        try await Self.with { search, context, reader in
            func looked(_ parameters: SearchParameters, inside set: NamedDocumentSet? = nil) async throws -> CorpusAnalyticsSetReader.Outcome {
                try await reader.read(.search(AnalyticsSearchScope(parameters, inside: set)))
            }
            let days = SearchParameters(keywords: "coal", dateRange: DateRange(earliest: "1948-03-01", latest: "1948-03-31"),
                                        volumeIds: [ScopeFixture.second])
            let march = try await looked(days)
            #expect(march.reading.documentKeys.sorted() == ["\(ScopeFixture.second)/d1", "\(ScopeFixture.second)/d2"], "with and without the word")
            #expect(march.reading.kind == nil && march.reading.notIndexed == 0 && march.inside == nil)

            // Inside a corpus, by its record: what the corpus holds now, and its name now.
            let corpus = WorkingCorpus(name: "Berlin", documentKeys: ["\(ScopeFixture.second)/d1", "\(ScopeFixture.first)/d1"])
            context.insert(corpus)
            try context.save()
            let record = ReaderSetRecord(kind: .workingCorpus, id: corpus.id)
            var insideTheCorpus = days
            insideTheCorpus.documentIds = corpus.documentKeys
            let set = NamedDocumentSet(record: record, name: "Its old name", documentKeys: corpus.documentKeys)
            let both = try await looked(insideTheCorpus, inside: set)
            #expect(both.reading.documentKeys == ["\(ScopeFixture.second)/d1"])
            #expect(both.inside?.record == record && both.inside?.name == "Berlin")
            #expect(both.inside.map { Set($0.documentKeys) } == Set(corpus.documentKeys))
            // The link goes back to the search: its days, its volume, inside its corpus, and as many documents as Search lists.
            let link = AnalyticsSearchHandoff.destination(term: "embargo", years: nil, volumeIds: nil,
                                                          set: .search(AnalyticsSearchScope(insideTheCorpus, inside: set), inside: both.inside))
            #expect(link.parameters.dateRange == days.dateRange && link.parameters.volumeIds == days.volumeIds && link.set == both.inside)
            #expect(try await AnalyticsSearchHandoff.match(for: link.counted, in: search).count == 1)

            // A held list's documents, which nothing names.
            var held = SearchParameters(keywords: "wheat")
            held.documentIds = ["\(ScopeFixture.first)/d3", "\(ScopeFixture.first)/d4"]
            #expect(try await looked(held).reading.total == 2)

            // The corpus is deleted: that's what is wrong with the chart, and it isn't every document of March 1948.
            context.delete(corpus)
            try context.save()
            let gone = try await looked(insideTheCorpus, inside: set)
            #expect(gone.reading.kind == .workingCorpus && gone.reading.source == .gone && gone.reading.documents.isEmpty && gone.inside == nil)
        }
    }

    /// A search on screen has its person under the number they have now. A chart of it, saved with a star, is opened after the
    /// people have been numbered afresh too, and Search finds them again as it runs.
    @Test("A saved chart of a search for a person counts that person's documents after the people are numbered afresh, and so does its link")
    func thePersonIsFoundAgain() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let container = try ModelContainer.makeTestContainer()
        let khan = try await fixture.person("volD", "p_AK1"), adenauer = try await fixture.person("volB", "p_AK1")
        let stale = SearchParameters(keywords: "berlin", personRollupId: khan.rollupId, personLabel: "Adenauer, Konrad")
        #expect(try await fixture.documents(stale) == ["volD/d1"], "precondition: under the old number it's Ayub Khan's")

        let volumes: Set<String> = ["volA", "volB", "volC", "volD"]
        let reader = CorpusAnalyticsSetReader(
            records: SemanticMapScopeReader(modelContext: container.mainContext, searchService: fixture.service,
                                            indexedVolumeCount: volumes.count, personMentionStore: try fixture.people()),
            indexedVolumeIds: volumes)
        var scope = CorpusChartScope()
        scope.choose(.search(AnalyticsSearchScope(stale, inside: nil)), label: "Your search")
        scope.take(try await reader.read(.search(AnalyticsSearchScope(stale, inside: nil))), name: nil)
        #expect(scope.reading?.documentKeys.sorted() == ["volB/d1", "volB/d2", "volC/d1"])
        let link = try #require(scope.destination(term: "berlin", years: nil))
        #expect(link.counted.personRollupId == adenauer.rollupId)
        #expect(try await AnalyticsSearchHandoff.match(for: link.counted, in: fixture.service).count == 3)
        withExtendedLifetime(container) {}
    }

    /// The maps and the word clouds take a saved search's first 1,000 results; a chart of them would count a set no one can name.
    @Test("A saved search with more results than the maps draw is counted whole")
    func whole() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("FRUSWhole-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let count = SavedSearchCut.limit + 5
        let documents = (1...count).map { "<div type=\"document\" xml:id=\"d\($0)\"><head>\($0). Telegram</head><p>The treaty holds.</p></div>" }
        try Data("<?xml version=\"1.0\"?><TEI><text><body>\(documents.joined())</body></text></TEI>".utf8)
            .write(to: volumes.appendingPathComponent("vol1.xml"))
        let url = dir.appendingPathComponent("t.sqlite")
        let store = try FTS5Store(databaseURL: url)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: url, volumesDirectory: volumes, concurrencyLimit: 1)
        try await pipeline.indexVolume("vol1")
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let saved = SavedSearch(name: "Treaties", parameters: SearchParameters(keywords: "treaty"))
        context.insert(saved)
        try context.save()
        let records = SemanticMapScopeReader(modelContext: context, searchService: SearchService(fts5Store: store, pipeline: pipeline),
                                             indexedVolumeCount: 1)
        let counted = try await CorpusAnalyticsSetReader(records: records, indexedVolumeIds: ["vol1"]).read(Self.record(.savedSearch, saved.id))
        #expect(counted.reading.total == count)
        #expect(await records.read(.savedSearch, id: saved.id).documentKeys.count == SavedSearchCut.limit, "control: the maps' reading")
        withExtendedLifetime(container) {}
    }
}

#if os(iOS)
// MARK: - CountedSetLineTests

/// The line on the set a chart counts, over a chart that has the rest of the screen. It took its own height whatever was left,
/// and at the largest text size the chart of a set had 13 points of an iPhone SE's screen.
@Suite("L194: the line on a chart's set is whole where there's room, and never takes the chart's")
@MainActor
struct CountedSetLineTests {

    @Test("The line is whole in the room it needs, and in less it takes no more than it's offered", arguments: DynamicTypeSize.allCases)
    func theLineGivesWayToTheChart(_ size: DynamicTypeSize) throws {
        let reading = CorpusAnalyticsSetReading(kind: .tag, documentKeys: ["v1/d1", "v1/d2", "v2/d1", "v2/d2"], source: .record,
                                                indexedVolumeIds: ["v1"])
        let text = try #require(CorpusAnalyticsCopy.countedSet(reading))
        func height(offered: CGFloat) -> CGFloat {
            UIHostingController(rootView: CountedSetLine(text: text, isWarning: true).environment(\.dynamicTypeSize, size))
                .sizeThatFits(in: CGSize(width: 343, height: offered)).height
        }
        let whole = height(offered: 10_000)
        #expect(height(offered: whole) == whole, "\(size): it scrolls where it fits")
        // Within a point: a size is rounded up to a whole pixel. The line that took its own height was over by at least that.
        for offered in [whole / 2, whole - 1] {
            #expect(height(offered: offered) < offered + 1, "\(size): offered \(offered), it took \(height(offered: offered))")
        }
        if size == .accessibility5 {
            #expect(whole > 200, "the line is short at the largest size, so this test is vacuous: \(whole)")
            #expect(height(offered: whole - 1) == PrintedFormsNote.scrollingHeight, "the strip is two rows tall")
        }
    }
}

// MARK: - YearsNoteTests

/// The line in the years' box that says that the chart takes the years too (row L218). The box took its height from the line and got it a
/// hair short, so on an iPhone 17 the line wasn't drawn at three of six text sizes, and its room stood empty.
@Suite("L218: the line in the years' box is there where it has room, to a hair, and gives way whole where it hasn't")
@MainActor
struct YearsNoteTests {

    /// The size that a view takes at a text size, in the room it's offered.
    private static func size(_ view: some View, at text: DynamicTypeSize, width: CGFloat = 228, height: CGFloat = 10_000) -> CGSize {
        UIHostingController(rootView: view.environment(\.dynamicTypeSize, text)).sizeThatFits(in: CGSize(width: width, height: height))
    }

    @Test("It is there when the box comes back a hair short, and where it doesn't fit it takes no room", arguments: DynamicTypeSize.allCases)
    func theLineIsThereOrGone(_ text: DynamicTypeSize) {
        // Under something, as in the box, since it's the column that shares out the height.
        let box = VStack(spacing: 12) { Color.blue.frame(width: 228, height: 100); YearsNote(note: CorpusAnalyticsCopy.yearsOnTheChart) }
        let asked = Self.size(box, at: text).height
        #expect(asked > 100 + 12 + 24, "two lines at least, or this test says nothing: \(asked)")
        for short in [asked.ulp, 0.01, 0.5] {
            #expect(Self.size(box, at: text, height: asked - short).height > asked - 1, "\(text): \(short) short, and the line is gone")
        }
        #expect(Self.size(box, at: text, height: asked - 3).height < 100 + 12 + 2, "\(text): it doesn't fit, and it still takes room")
    }

    @Test("It asks for the height that it needs in the narrowest box, and takes all the width of a wider one", arguments: DynamicTypeSize.allCases)
    func aWiderBoxNeedsLess(_ text: DynamicTypeSize) {
        let line = YearsNote(note: CorpusAnalyticsCopy.yearsOnTheChart)
        let asked = Self.size(line.fixedSize(), at: text)
        #expect(asked.width == 228 && asked.height == Self.size(line, at: text).height, "\(text): \(asked)")
        // An iPhone SE's box at the largest size has 323 points inside, and 10 points too few for the line at 228.
        let wide = Self.size(line, at: text, width: 323).height
        #expect(text.isAccessibilitySize ? wide < asked.height - 20 : wide <= asked.height, "\(text): \(wide) in 323 points, \(asked.height) in 228")
        #expect(Self.size(line, at: text).height <= Self.size(line, at: .accessibility1).height, "\(text): it grows past the first accessibility size")
    }

    /// A Mac's popover takes the least height that its content allows, so a line that may give way is never drawn there. Nothing here
    /// runs the Mac's view, so this reads it.
    @Test("On the Mac the line is by itself, with nothing to give way to")
    func onTheMacItStandsAlone() throws {
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Analytics/AnalyticsChartChrome.swift")
        let view = try #require(try String(contentsOf: file, encoding: .utf8).components(separatedBy: "struct YearsNote: View {").dropFirst().first)
        let mac = try #require(view.components(separatedBy: "#if os(macOS)").dropFirst().first?.components(separatedBy: "#else").first)
        #expect(mac.trimmingCharacters(in: .whitespacesAndNewlines) == "line", "\(mac)")
    }
}

// MARK: - ReaderSetObserverTests

/// An open chart follows its set (the owner's answer 1018). The observer is hosted behind nothing, over a store of its own.
@Suite("L194: an open chart hears of a change to its set, and of no other", .serialized)
@MainActor
struct ReaderSetObserverTests {

    /// Counts the changes heard.
    private final class Heard { var changes = 0 }

    /// Hosts an observer of `record` and runs `body`, which changes the store and waits for what it expects.
    private static func observe(_ record: ReaderSetRecord, in container: ModelContainer,
                                _ body: @MainActor (Heard) async throws -> Void) async throws {
        let heard = Heard()
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 100, height: 100)
        window.rootViewController = UIHostingController(rootView: ReaderSetObserver(record) { heard.changes += 1 }.modelContainer(container))
        window.isHidden = false
        window.layoutIfNeeded()
        defer {
            window.isHidden = true
            window.rootViewController = nil
        }
        try await Task.sleep(for: .milliseconds(200))
        #expect(heard.changes == 0, "it speaks of changes, and not of how it finds the set")
        try await body(heard)
    }

    /// Waits until `count` changes have been heard, and then a little for one too many.
    private static func expect(_ heard: Heard, _ count: Int, _ what: String) async throws {
        let deadline = ContinuousClock.now.advanced(by: .seconds(20))
        while heard.changes < count, ContinuousClock.now < deadline { try await Task.sleep(for: .milliseconds(20)) }
        try await Task.sleep(for: .milliseconds(200))
        #expect(heard.changes == count, "\(what)")
    }

    @Test("A tag: a document tagged, one no longer tagged, and the tag deleted; another tag's documents and a new color aren't its")
    func aTag() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let tag = UserTag(name: "To read"), other = UserTag(name: "Read")
        context.insert(tag); context.insert(other)
        let assignment = DocumentTagAssignment(volumeId: "v1", documentId: "d1", tagId: tag.id)
        context.insert(assignment)
        try context.save()
        try await Self.observe(ReaderSetRecord(kind: .tag, id: tag.id), in: container) { heard in
            context.insert(DocumentTagAssignment(volumeId: "v1", documentId: "d2", tagId: other.id))
            tag.name = "To read next"
            try context.save()
            try await Self.expect(heard, 0, "another tag's document, or the tag's name")
            context.insert(DocumentTagAssignment(volumeId: "v1", documentId: "d2", tagId: tag.id))
            try context.save()
            try await Self.expect(heard, 1, "a document tagged")
            context.delete(assignment)
            try context.save()
            try await Self.expect(heard, 2, "a document no longer tagged")
            context.delete(tag)
            try context.save()
            try await Self.expect(heard, 3, "the tag deleted")
        }
        withExtendedLifetime(container) {}
    }

    @Test("A collection: a document added, a search it's linked to; and a corpus and a saved search deleted")
    func theOthers() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = Collection(name: "Kennan"), corpus = WorkingCorpus(name: "Berlin", documentKeys: ["v1/d1"])
        let search = SavedSearch(name: "Embargo", parameters: SearchParameters(keywords: "embargo"))
        context.insert(collection); context.insert(corpus); context.insert(search)
        try context.save()
        try await Self.observe(ReaderSetRecord(kind: .collection, id: collection.id), in: container) { heard in
            let entry = CollectionEntry(collectionId: collection.id, documentId: "d1", volumeId: "v1", sortOrder: 0)
            entry.collection = collection
            context.insert(entry)
            try context.save()
            try await Self.expect(heard, 1, "a document added")
            collection.savedSearchId = search.id
            try context.save()
            try await Self.expect(heard, 2, "linked to a search")
        }
        try await Self.observe(ReaderSetRecord(kind: .workingCorpus, id: corpus.id), in: container) { heard in
            context.delete(corpus)
            try context.save()
            try await Self.expect(heard, 1, "a corpus deleted")
        }
        try await Self.observe(ReaderSetRecord(kind: .savedSearch, id: search.id), in: container) { heard in
            context.delete(search)
            try context.save()
            try await Self.expect(heard, 1, "a saved search deleted")
        }
        withExtendedLifetime(container) {}
    }
}
#endif
