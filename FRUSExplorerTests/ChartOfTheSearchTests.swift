// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
import SwiftData
@testable import FRUSExplorer

/// *Visualize in Corpus Analytics*, from a search on screen to the documents that its chart counts (row L194, the owner's answer
/// 1019: "Whatever narrowed the search, the chart counts the same documents").
///
/// ## What it stops
/// Until row L194 the chart took the search's words and the years of its dates, and dropped every other filter without a word. A
/// search inside a working corpus found *withdraw* in 68 documents and its chart counted 26,600.
///
/// ## What it measures
/// iPhone and iPad's view model over a real index of two volumes (`ScopeFixture`), and the set reader over the reader's records:
/// for each way that a search can be narrowed, what the chart counts for the term is what Search found. The Mac's view model is
/// the Mac's alone, and is read for the same rule.
///
/// Version history:
///   1.0 — 2026-12-30: row L194
@Suite("L194: the chart of a search counts what the search found", .serialized)
@MainActor
struct ChartOfTheSearchTests {

    private static let first = ScopeFixture.first, second = ScopeFixture.second

    /// Search, the chart's service and the reader's records, over the fixture.
    private struct Screen {
        let vm: SearchViewModel
        let service: CorpusAnalyticsService
        let search: SearchService
        let context: ModelContext

        /// The chart that Search opens now, as both hosts ask for it.
        @MainActor
        func chart() -> AnalyticsParameters? {
            let tags = (try? context.fetch(FetchDescriptor<UserTag>())) ?? []
            return vm.chartOfTheSearch(tagName: { id in tags.first { $0.id == id }?.name }, volumesName: { "\($0.count) volumes" })
        }

        /// How many documents the chart counts for its term, over every year of its scope.
        @MainActor
        func counted(_ chart: AnalyticsParameters) async throws -> Int {
            var scope = CorpusChartScope(volumeIds: chart.scopeVolumeIds, label: chart.scopeLabel, record: chart.scopeRecord, search: chart.scopeSearch)
            if let set = scope.set {
                let records = SemanticMapScopeReader(modelContext: context, searchService: search, indexedVolumeCount: 2)
                scope.take(try await CorpusAnalyticsSetReader(records: records, indexedVolumeIds: [first, second]).read(set), name: nil)
            }
            let years = (chart.yearRangeStart ?? .min)...(chart.yearRangeEnd ?? .max)
            return try await service.termFrequencyByYear(term: chart.term, scope: try #require(scope.counted))
                .filter { years.contains($0.year) }.reduce(0) { $0 + $1.count }
        }
    }

    private func with(_ body: @MainActor (Screen) async throws -> Void) async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("FRUSChartOfASearch-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir.appendingPathComponent("volumes"), withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let (service, search) = try await ScopeFixture.make(in: dir)
        let container = try ModelContainer.makeTestContainer()
        let vm = SearchViewModel(searchService: search)
        vm.documentTypeFilter = .all
        try await body(Screen(vm: vm, service: service, search: search, context: container.mainContext))
        withExtendedLifetime(container) {}
    }

    @Test("For each way a search can be narrowed, its chart counts as many documents as the search found")
    func theChartCountsWhatTheSearchFound() async throws {
        try await with { screen in
            let vm = screen.vm
            let corpus = WorkingCorpus(name: "Berlin", documentKeys: ["\(Self.first)/d1", "\(Self.first)/d3", "\(Self.second)/d1"])
            let tag = UserTag(name: "To read")
            screen.context.insert(corpus); screen.context.insert(tag)
            for (volume, document) in [(Self.first, "d2"), (Self.second, "d3")] {
                screen.context.insert(DocumentTagAssignment(volumeId: volume, documentId: document, tagId: tag.id))
                try await screen.search.pipeline.updateUserTagIds(volumeId: volume, documentId: document, userTagIds: tag.id.uuidString)
            }
            try screen.context.save()
            let indexed: Set<String> = [Self.first, Self.second]

            let cases: [(name: String, narrow: () -> Void, label: String?, found: Int)] = [
                ("nothing", {}, nil, 7),
                ("a volume", { vm.selectedVolumeIds = [Self.second] }, "1 volumes", 3),
                ("a working corpus", { _ = vm.apply(corpus, indexedVolumeIds: indexed) }, "Berlin", 2),
                ("a tag", { vm.selectedUserTagIds = [tag.id] }, "To read", 2),
                ("two days", { vm.applyFacetNarrowing(.year("1948")); vm.dateRangeEnd = vm.dateRangeStart.addingTimeInterval(70 * 86_400) }, "Your search", 1),
                ("a corpus and a volume", { _ = vm.apply(corpus, indexedVolumeIds: indexed); vm.selectedVolumeIds = [Self.first] }, "Your search", 1),
                ("no front matter", { vm.includeFrontMatter = false }, "Your search", 6),
                ("a set that nothing names", { vm.appliedSet = NamedDocumentSet(record: nil, name: "Your search", documentKeys: ["\(Self.first)/d1", "\(Self.first)/d4"]) }, "Your search", 2),
            ]
            for (name, narrow, label, found) in cases {
                vm.clearFilters()
                vm.documentTypeFilter = .all
                vm.keywords = "embargo"
                narrow()
                await vm.search()
                #expect(vm.results.count == found, "\(name): precondition, what the search finds")
                let chart = try #require(screen.chart(), "\(name)")
                #expect(chart.term == "embargo" && chart.scopeLabel == label, "\(name): \(chart.scopeLabel ?? "every volume")")
                #expect(try await screen.counted(chart) == found, "\(name): the chart counts other documents")
            }

            // Whole years are the chart's years. Search takes a document by its own dates, and leaves out the one with none.
            vm.clearFilters()
            vm.documentTypeFilter = .all
            vm.applyFacetNarrowing(.year("1948"))
            await vm.search()
            let year = try #require(screen.chart())
            #expect(year.yearRangeStart == 1948 && year.yearRangeEnd == 1948 && year.scopeLabel == nil)
            #expect(try await screen.counted(year) == vm.results.count)
        }
    }

    /// The Filters sheet changes the filters while the last search's results stand behind it, and the field is typed in over them.
    @Test("The chart is of the search on screen, whatever Filters and the field hold since")
    func theSearchThatRan() async throws {
        try await with { screen in
            let vm = screen.vm
            vm.keywords = "embargo"
            vm.selectedVolumeIds = [Self.second]
            await vm.search()
            #expect(vm.offersAChart)
            vm.selectedVolumeIds = [Self.first]
            vm.appliedSet = NamedDocumentSet(record: ReaderSetRecord(kind: .collection, id: UUID()), name: "Later", documentKeys: [])
            vm.keywords = "wheat"
            let chart = try #require(screen.chart())
            #expect(chart.term == "embargo" && chart.scopeVolumeIds == [Self.second] && chart.scopeRecord == nil)
        }
    }

    @Test("A browse has no words to chart, and a question's words aren't terms")
    func whereThereIsNone() async throws {
        try await with { screen in
            let vm = screen.vm
            #expect(!vm.offersAChart && screen.chart() == nil, "before any search")
            vm.semanticBackend = Closest(rows: [SearchResult(documentId: "d1", volumeId: Self.first, header: "1.", snippet: "", bm25Score: -1, semanticScore: 0.9)])
            vm.searchMode = .meaning
            vm.keywords = "how did the embargo end"
            await vm.search()
            #expect(vm.results.count == 1 && !vm.offersAChart && screen.chart() == nil)
        }
    }

    /// A Meaning engine with one list for every question.
    private struct Closest: MeaningSearchRunning {
        let rows: [SearchResult]
        func run(query: String, parameters: SearchParameters) async throws -> SemanticSearchBackend.Outcome {
            SemanticSearchBackend.Outcome(results: rows, beyondLibrary: [], disclosure: SemanticSearchBackend.Disclosure(
                unscoredCandidates: 0, unscoredVolumes: 0, downloadingVolumes: 0, filtersApplied: false, filteredOut: 0, beyondUncheckedByFilters: false))
        }
    }

    @Test("Both hosts open that chart, and no other, over a list of words' results")
    func theHosts() throws {
        typealias Scan = NaturalLanguageReadinessScanTests
        func code(_ path: String) throws -> String {
            Scan.code(try String(contentsOf: Scan.repoRoot.appending(path: path), encoding: .utf8))
        }
        for (path, model) in [("FRUSExplorer/Search/SearchView.swift", "vm"), ("FRUSExplorer/App/SearchSheet.swift", "searchVM")] {
            let source = try code(path)
            #expect(source.contains("guard let params = \(model).chartOfTheSearch("), "\(path)")
            #expect(source.contains("\(model).offersAChart {"), "\(path)")
            #expect(!source.contains("AnalyticsParameters("), "\(path) builds a chart of its own, which left out the filters")
        }
        // The Mac's window holds its filters as they ran, so its rule is the same over what it holds.
        let mac = try code("FRUSExplorer/App/MacSearchViewModel.swift")
        #expect(mac.contains("AnalyticsSearchHandoff.chart(of: submittedSearchParameters, inside: appliedSet, tagName: tagName, volumesName: volumesName)"))
        #expect(mac.contains("var offersAChart: Bool { executedRoute.offersReadings && submittedSearchParameters.hasTextTerms }"))
    }
}
