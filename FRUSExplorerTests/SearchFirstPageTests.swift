// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
@testable import FRUSExplorer

// MARK: - The fixture (row L178)

/// One volume of sixty documents that all hold "containment" and are all on one subject, and what holds a search's whole
/// list back while a test looks at its first page.
///
/// A page is twenty-five rows on iPhone and iPad. The fewer times a document says the word the lower it ranks, and the
/// dates run the other way through the ranking, so that no page by date is a page by relevance.
@MainActor
private enum LongListFixture {

    static let volume = "vol1"
    static let count = 60

    /// A view model over the indexed volume, and its folder, which the test removes.
    static func make(listLimit: Int = SearchViewModel.searchHardLimit) async throws -> (dir: URL, vm: SearchViewModel) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSFirstPage-\(UUID().uuidString)", isDirectory: true)
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        var xml = "<?xml version=\"1.0\"?>\n<TEI><text><body>\n"
        for index in 0..<count {
            let year = 1900 + index
            let word = String(repeating: "On containment, again. ", count: 1 + (index * 7) % count)
            xml += "<div type=\"document\" xml:id=\"d\(index)\"><head>\(index + 1). \(index % 10 == 3 ? "Quillon" : "Item")</head>"
                + "<dateline><date when=\"\(year)-05-01\">May 1, \(year)</date></dateline>"
                + "<p>The committee met in \(year). \(word)</p></div>\n"
        }
        xml += "</body></text></TEI>"
        try Data(xml.utf8).write(to: volDir.appendingPathComponent("\(volume).xml"))
        let dbURL = dir.appendingPathComponent("t.sqlite")
        let fts5 = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(fts5Store: fts5, databaseURL: dbURL,
                                            volumesDirectory: volDir, concurrencyLimit: 1)
        try await pipeline.indexVolume(volume)
        let subjectRows: @Sendable (String) -> [(documentId: String, buckets: [Int], subjects: [Int])] = { _ in
            (0..<60).map { (documentId: "d\($0)", buckets: [2], subjects: [10]) }
        }
        _ = try await pipeline.applyDocumentSubjects(rows: subjectRows, digest: "d1", volumeIds: [volume])
        return (dir, SearchViewModel(searchService: SearchService(fts5Store: fts5, pipeline: pipeline), listLimit: listLimit))
    }

    /// The most a test waits for what a search is about to do.
    nonisolated static let patience: TimeInterval = 20

    /// Waits until `condition` holds.
    static func until(_ what: String, _ condition: () -> Bool) async throws {
        let deadline = Date().addingTimeInterval(patience)
        while !condition() {
            try #require(Date() < deadline, "waited \(Int(patience)) s for \(what)")
            try await Task.sleep(for: .milliseconds(2))
        }
    }
}

/// The statements a search prepares, counted, one of them held back until the test lets it go.
private final class StatementHold: @unchecked Sendable {
    private let lock = NSLock()
    private let gate = DispatchSemaphore(value: 0)
    private var prepared = 0

    var statements: Int { lock.withLock { prepared } }

    /// The pipeline's hook, on its actor. The third statement of a search that shows a first page is its whole list's, after
    /// the page's and the count's: held, the list cannot be whole.
    func hook(holding held: Int?) -> @Sendable (SearchStatementMoment) -> Void {
        { moment in
            guard case .prepared = moment else { return }
            let number = self.lock.withLock { self.prepared += 1; return self.prepared }
            if number == held { _ = self.gate.wait(timeout: .now() + LongListFixture.patience) }
        }
    }

    func letGo() { gate.signal() }
}

/// A Meaning engine that returns the volume's last rows, and ranks a held list from its last row to its first.
@MainActor
private final class ReversingMeaningSearch: MeaningSearchRunning {

    private static func disclosure(within count: Int?) -> SemanticSearchBackend.Disclosure {
        SemanticSearchBackend.Disclosure(
            unscoredCandidates: 0, unscoredVolumes: 0, downloadingVolumes: 0, filtersApplied: false, filteredOut: 0,
            beyondUncheckedByFilters: false, rankedWithin: count)
    }

    func run(query: String, parameters: SearchParameters) async throws -> SemanticSearchBackend.Outcome {
        SemanticSearchBackend.Outcome(
            results: (0..<40).map { index in
                SearchResult(documentId: "d\(index)", volumeId: LongListFixture.volume, header: "\(index + 1). Item",
                             snippet: "prose of d\(index)", bm25Score: -(0.9 - Double(index) / 100),
                             semanticScore: 0.9 - Double(index) / 100)
            },
            beyondLibrary: [], disclosure: Self.disclosure(within: nil))
    }

    func rerank(query: String, base: [SearchResult],
                parameters: SearchParameters) async throws -> SemanticSearchBackend.Outcome {
        SemanticSearchBackend.Outcome(
            results: base.reversed().enumerated().map { index, row in
                row.replacingScores(bm25: -(0.9 - Double(index) / 100), semantic: 0.9 - Double(index) / 100)
            },
            beyondLibrary: [], disclosure: Self.disclosure(within: base.count))
    }
}

// MARK: - SearchFirstPageTests (row L178)

/// A search lists up to 15,000 results, and shows its first page while the rest is read. Until the list is whole nothing on
/// the screen may say what isn't so yet: no count, no page turner, no save, no reading, no list to hold.
///
/// ## How the wait is made
/// The pipeline's statement hook holds the third statement of a search, its whole list's, so the list can't be whole until
/// the test lets it go. The page shows a tenth of a second after it's found.
///
/// Version history:
///   1.0 — 2026-12-23 (row L178, the owner's answer 862): initial implementation
///   1.1 — 2026-12-31 (row L199): Return on the words whose search is under way
@Suite("A long list's first page, and what the screen says until the list is whole (row L178)", .serialized)
@MainActor
struct SearchFirstPageTests {

    /// The view model with the search for "containment" under way and its first page up, over the last search's list, what
    /// holds the rest of the list back, and the search.
    private func firstPageUp(listLimit: Int = SearchViewModel.searchHardLimit) async throws
        -> (dir: URL, vm: SearchViewModel, hold: StatementHold, search: Task<Bool, Never>) {
        let (dir, vm) = try await LongListFixture.make(listLimit: listLimit)
        vm.keywords = "quillon"
        await vm.search()
        try #require(vm.results.count == 6 && vm.totalMatchCount == 6, "precondition: another search's list on screen")
        let hold = StatementHold()
        await vm.searchServiceForTesting.pipeline.setSearchStatementTestHook(hold.hook(holding: 3))
        vm.keywords = "containment"
        let search = Task { await vm.search() }
        try await LongListFixture.until("the first page") { vm.firstPage != nil }
        return (dir, vm, hold, search)
    }

    @Test("Until the list is whole, its first page stands alone: no count, nothing of the last list, nothing to save, hold or select")
    func theFirstPageStandsAlone() async throws {
        let (dir, vm, hold, search) = try await firstPageUp()
        defer { try? FileManager.default.removeItem(at: dir) }

        #expect(vm.isShowingFirstPage && vm.isSearching, "the header reads Searching…, which is so")
        let page = vm.pagedResults
        #expect(page.count == SearchViewModel.pageSize)
        #expect(page.allSatisfy { !$0.awaitsSnippet && $0.snippet.contains("<b>containment</b>") }, "its rows are whole")

        // The count, and the sums made from it.
        #expect(vm.totalMatchCount == nil && vm.facetMatchCount == nil, "the last search's count is over this one's rows")
        #expect(vm.totalPages == 1 && vm.currentPage == 0, "there is no page to turn to yet")
        #expect(vm.resultSetScope.overCapGuidance == nil && vm.resultSetScope.timelineBiasCaption == nil)
        // The last list: Timeline, Concordance, Collocates, Facets, Checklist Mode and Save as Working Corpus… each act on
        // it, and are dimmed when there is none.
        #expect(vm.results.isEmpty && vm.displayedResults.isEmpty)
        #expect(vm.userTagCountScope == nil && vm.lastRenderedExpression == nil)
        // Choosing all, or one.
        vm.beginSelecting()
        vm.beginSelecting(with: page[0])
        vm.selectAllShown()
        #expect(!vm.resultSelection.isSelecting && vm.selectedResults.isEmpty)
        // A held list.
        #expect(vm.layerDirection(meaningAvailable: true) == nil)
        #expect(vm.holdBase(meaningAvailable: true) == nil && vm.pinnedBase == nil)

        hold.letGo()
        #expect(await search.value)
        #expect(vm.firstPage == nil && !vm.isSearching)
        #expect(vm.results.count == LongListFixture.count && vm.totalMatchCount == LongListFixture.count)
        #expect(vm.resultSetScope.headerDescription == "60 results" && vm.totalPages == 3)
        #expect(vm.pagedResults.map(\.id) == page.map(\.id), "a row moved when the rest arrived")
        #expect(vm.pagedResults.map(\.snippet) == page.map(\.snippet))
        #expect(vm.layerDirection(meaningAvailable: true) == .rankByMeaning)
    }

    /// Return sends what the field and the filters ask for. While that very search was under way it was sent back to its
    /// beginning, and its first page went (row L199). The Mac has the same rule (`MacSearchViewModel.submitSearch()`).
    @Test("Return leaves a search for the same words and filters to go on, and searches for anything else, or again once it has ended")
    func returnLeavesASearchUnderWayAlone() async throws {
        let (dir, vm, hold, search) = try await firstPageUp()
        defer { try? FileManager.default.removeItem(at: dir) }

        #expect(vm.isSearchingForTheSame)
        vm.keywords = " containment\n"
        #expect(vm.isSearchingForTheSame, "a space beside the word is no other search")
        vm.keywords = "quillon"
        #expect(!vm.isSearchingForTheSame, "other words wait for the old ones' search")
        vm.keywords = "containment"
        vm.includeNotes.toggle()
        #expect(!vm.isSearchingForTheSame, "a filter that has changed isn't sent")
        vm.includeNotes.toggle()
        vm.appliedSet = NamedDocumentSet(record: nil, name: "Berlin airlift", documentKeys: ["frus1948v02/d52"])
        #expect(!vm.isSearchingForTheSame, "a set of documents chosen since isn't searched inside")
        vm.leaveAppliedSet()
        vm.searchMode = .meaning
        #expect(!vm.isSearchingForTheSame, "a question waits for the search for its words")
        vm.searchMode = .keywords
        #expect(vm.isSearchingForTheSame && vm.isShowingFirstPage, "asking stopped it")

        hold.letGo()
        #expect(await search.value)
        #expect(vm.results.count == LongListFixture.count && !vm.isSearchingForTheSame, "Return does nothing after it either")

        // Return itself is the view's, so what it asks is read from the source.
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let view = try String(contentsOf: root.appendingPathComponent("FRUSExplorer/Search/SearchView.swift"), encoding: .utf8)
        let submit = try #require(view.range(of: ".onSubmit(of: .search) {"), "the field's Return moved")
        #expect(view[submit.upperBound...].prefix(120).split(separator: "\n").first?.trimmingCharacters(in: .whitespaces)
                == "if !vm.isSearchingForTheSame { Task { await runSearch() } }")
    }

    /// A list that was cut says more than *Searching…* when it comes: a longer count, and advice on a line of its own, or in a
    /// banner on the Mac. The screens lay that out over the first page and draw none of it, so that no row moves.
    @Test("What the header will say is known over a first page, so that its place is kept, and said by nothing yet",
          arguments: [40, 60, SearchViewModel.searchHardLimit])
    func theHeadersPlaceIsKept(limit: Int) async throws {
        let (dir, vm, hold, search) = try await firstPageUp(listLimit: limit)
        defer { try? FileManager.default.removeItem(at: dir) }

        let coming = try #require(vm.scopeWhenWhole)
        #expect(vm.totalMatchCount == nil && vm.resultSetScope.overCapGuidance == nil, "none of it is said")
        vm.sortOrder = .dateAscending
        #expect(vm.scopeWhenWhole == nil, "with the page put away there is no place to keep")
        vm.sortOrder = .relevance

        hold.letGo()
        #expect(await search.value)
        #expect(vm.scopeWhenWhole == nil, "the header says it now")
        #expect(coming.headerDescription == vm.resultSetScope.headerDescription)
        #expect(coming.overCapGuidance == vm.resultSetScope.overCapGuidance && (coming.overCapGuidance != nil) == (limit < 60))
        #expect(coming.loaded == vm.results.count && coming.totalMatchCount == vm.totalMatchCount)
        #expect(coming.didHitFetchLimit == vm.resultSetScope.didHitFetchLimit && coming.pageCount == vm.totalPages)
    }

    @Test("A date order chosen over a first page puts it away, and the whole list comes in that order", arguments: [
        SearchSortOrder.dateAscending, .dateDescending])
    func aDateOrderPutsItAway(order: SearchSortOrder) async throws {
        let (dir, vm, hold, search) = try await firstPageUp()
        defer { try? FileManager.default.removeItem(at: dir) }

        vm.sortOrder = order
        #expect(!vm.isShowingFirstPage && vm.isSearching, "the screen waits, as for any search by date")
        #expect(vm.results.isEmpty, "and the last search's list does not come back meanwhile")
        vm.sortOrder = .relevance
        #expect(vm.isShowingFirstPage, "back in order of relevance, the page is the list's first again")
        vm.sortOrder = order

        hold.letGo()
        #expect(await search.value)
        let years = vm.results.compactMap { $0.dateISO.map { String($0.prefix(4)) } }.sorted()
        try #require(years.count == LongListFixture.count, "precondition: every document is dated")
        let page = order == .dateAscending ? Array(years.prefix(25)) : Array(years.reversed().prefix(25))
        #expect(vm.pagedResults.compactMap { $0.dateISO.map { String($0.prefix(4)) } } == page,
                "the page is the earliest or the latest of every result, not of the best matches")
        #expect(vm.pagedResults.allSatisfy { !$0.awaitsSnippet && $0.snippet.contains("<b>containment</b>") },
                "the page it opens on is drawn whole")
    }

    /// What can take a search's place while its first page stands.
    enum Ending: CaseIterable, CustomTestStringConvertible {
        case anotherSearch, theFieldEmptied, theEnginePicked, aHandoffsReplacement
        var testDescription: String {
            switch self {
            case .anotherSearch: "another search"
            case .theFieldEmptied: "the field emptied"
            case .theEnginePicked: "Meaning picked"
            case .aHandoffsReplacement: "the searches under way replaced"
            }
        }
    }

    @Test("A first page goes with its search, whatever takes the search's place, and the rest of its list never lands",
          arguments: Ending.allCases)
    func whateverReplacesTheSearchEndsIt(ending: Ending) async throws {
        let (dir, vm, hold, search) = try await firstPageUp()
        defer { try? FileManager.default.removeItem(at: dir) }

        switch ending {
        case .anotherSearch:
            vm.keywords = "quillon"
            let next = Task { await vm.search() }
            try await LongListFixture.until("the next search") { vm.firstPage == nil }
            #expect(vm.isSearching && !vm.isShowingFirstPage)
            hold.letGo()
            #expect(await next.value)
            #expect(vm.results.count == 6 && vm.totalMatchCount == 6)
        case .theFieldEmptied:
            vm.keywords = ""
            vm.endSearchOnScreen()
            #expect(!vm.hasSearched, "the prompt shows, and not that nothing was found")
            hold.letGo()
        case .theEnginePicked:
            vm.semanticBackend = ReversingMeaningSearch()
            #expect(vm.switchSearchMode(to: .meaning), "the caller runs the question now")
            #expect(vm.firstPage == nil)
            hold.letGo()
            #expect(await vm.search())
            #expect(vm.executedRoute == .meaning && vm.results.count == 40)
        case .aHandoffsReplacement:
            vm.replaceSearchesUnderWay()
            hold.letGo()
        }
        #expect(await search.value == false, "the search it belonged to was replaced")
        #expect(vm.firstPage == nil && !vm.isShowingFirstPage && !vm.isSearching)
        #expect(vm.results.count != LongListFixture.count, "the replaced search's list landed")
    }

    /// Where a list shows no first page, by the statements the search prepares: its page, its rows and its count where it
    /// asks for one, and its rows and its count alone where it doesn't.
    @Test("By date, in Checklist Mode, while selecting, in a timeline or a concordance, in a browse and in a short list, none is shown")
    func whereNoneIsShown() async throws {
        let (dir, vm) = try await LongListFixture.make()
        defer { try? FileManager.default.removeItem(at: dir) }
        func statements(_ keywords: String) async -> Int {
            let hold = StatementHold()
            await vm.searchServiceForTesting.pipeline.setSearchStatementTestHook(hold.hook(holding: nil))
            vm.keywords = keywords
            #expect(await vm.search())
            await vm.searchServiceForTesting.pipeline.setSearchStatementTestHook(nil)
            return hold.statements
        }
        #expect(await statements("containment") == 3, "the control: a page, the rows and the count")
        #expect(await statements("quillon") == 1, "six results are a page that isn't full, so nothing more is asked")
        #expect(vm.results.count == 6 && vm.totalMatchCount == 6)

        vm.sortOrder = .dateAscending
        #expect(await statements("containment") == 2)
        vm.sortOrder = .relevance
        vm.setChecklistMode(true)
        #expect(await statements("containment") == 2)
        vm.setChecklistMode(false)
        vm.beginSelecting()
        #expect(await statements("containment") == 2)
        #expect(vm.resultSelection.isSelecting, "the same search again keeps its selection")
        vm.endSelecting()
        vm.readsAsAList = false
        #expect(await statements("containment") == 2)
        vm.readsAsAList = true
        vm.subjectBucket = 2
        #expect(await statements("") == 2, "a browse")
        #expect(vm.results.count == LongListFixture.count)
        vm.subjectBucket = nil
        #expect(await statements("containment") == 3, "the control again")
    }

    // MARK: The lines under a row

    /// The lines `SearchService.search` cuts for every document of a search, by id: what each row should show.
    private func lines(_ vm: SearchViewModel, _ keywords: String) async throws -> [String: String] {
        let whole = try await vm.searchServiceForTesting.search(parameters: SearchParameters(keywords: keywords), limit: 100)
        return Dictionary(whole.map { ($0.id, $0.snippet) }, uniquingKeysWith: { first, _ in first })
    }

    @Test("A page's lines are cut when it's shown and the next page's after them, each the lines the search cuts")
    func linesComeAPageAtATime() async throws {
        let (dir, vm) = try await LongListFixture.make()
        defer { try? FileManager.default.removeItem(at: dir) }
        let expected = try await lines(vm, "containment")
        vm.keywords = "containment"
        await vm.search()
        #expect(vm.pagedResults.allSatisfy { $0.snippet == expected[$0.id] }, "the first page is drawn whole")
        #expect(vm.results.dropFirst(25).allSatisfy { $0.awaitsSnippet && $0.snippet.isEmpty }, "the rest wait")

        vm.currentPage = 1
        #expect(vm.pagedResults.count == 25 && vm.pagedResults.allSatisfy { $0.awaitsSnippet })
        let shown = vm.pageOnScreen
        await vm.cutLines()
        #expect(vm.pagedResults.allSatisfy { !$0.awaitsSnippet && $0.snippet == expected[$0.id] })
        #expect(vm.pageOnScreen == shown, "lines that arrive are no new page, or the view would cut them again")
        vm.currentPage = 2
        #expect(vm.pagedResults.count == 10)
        #expect(vm.pagedResults.allSatisfy { !$0.awaitsSnippet && $0.snippet == expected[$0.id] },
                "the page after was cut with it, so it's drawn whole when it's turned to")

        // Another order opens on other rows, whose lines wait for their page; the ones already cut are kept.
        vm.sortOrder = .dateDescending
        await vm.cutLines()
        #expect(vm.pagedResults.allSatisfy { $0.snippet == expected[$0.id] })

        // The same documents under another word have other lines.
        vm.sortOrder = .relevance
        let other = try await lines(vm, "committee")
        vm.keywords = "committee"
        await vm.search()
        for page in 0..<3 {
            vm.currentPage = page
            await vm.cutLines()
            #expect(vm.pagedResults.allSatisfy { $0.snippet == other[$0.id] && $0.snippet.contains("<b>committee</b>") })
        }
    }

    @Test("A list ranked by a question keeps its own words' lines, and so does the list put back")
    func aHeldListKeepsItsWordsLines() async throws {
        let (dir, vm) = try await LongListFixture.make()
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.semanticBackend = ReversingMeaningSearch()
        let expected = try await lines(vm, "containment")
        vm.keywords = "containment"
        await vm.search()
        let firstPage = vm.pagedResults.map(\.id)
        try #require(vm.holdBase(meaningAvailable: true) != nil)
        #expect(vm.pagedResults.allSatisfy { $0.snippet == expected[$0.id] }, "holding a list keeps the lines on screen")

        vm.keywords = "how was it argued"
        await vm.search()
        #expect(vm.executedRoute == .rankedByMeaning(unranked: 0) && vm.pagedResults.map(\.id) != firstPage)
        #expect(vm.pagedResults.allSatisfy { $0.semanticScore != nil && $0.snippet == expected[$0.id] },
                "rows the reader had not come to are cut by the list's words, not by the question's")
        vm.currentPage = 1
        await vm.cutLines()
        #expect(vm.pagedResults.allSatisfy { $0.snippet == expected[$0.id] })

        vm.leaveBase()
        #expect(vm.pagedResults.map(\.id) == firstPage)
        #expect(vm.pagedResults.allSatisfy { $0.snippet == expected[$0.id] }, "put back with no search, and whole")
        vm.currentPage = 1
        await vm.cutLines()
        #expect(vm.pagedResults.allSatisfy { $0.snippet == expected[$0.id] })
    }

    @Test("Words found in a Meaning list bring their own lines, and the Meaning list's prose comes back with it")
    func wordsInAMeaningListBringTheirLines() async throws {
        let (dir, vm) = try await LongListFixture.make()
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.semanticBackend = ReversingMeaningSearch()
        vm.searchMode = .meaning
        vm.keywords = "how was it argued"
        await vm.search()
        #expect(vm.results.count == 40 && vm.results.allSatisfy { $0.snippet.hasPrefix("prose of ") && !$0.awaitsSnippet })
        try #require(vm.holdBase(meaningAvailable: true) != nil)
        let expected = try await lines(vm, "containment")
        vm.keywords = "containment"
        await vm.search()
        #expect(vm.executedRoute == .wordsInMatches(base: 40) && vm.results.count == 40)
        #expect(vm.pagedResults.allSatisfy { $0.snippet == expected[$0.id] && $0.semanticScore != nil })
        vm.currentPage = 1
        await vm.cutLines()
        #expect(vm.pagedResults.count == 15 && vm.pagedResults.allSatisfy { $0.snippet == expected[$0.id] })
        vm.leaveBase()
        #expect(vm.pagedResults.allSatisfy { $0.snippet.hasPrefix("prose of ") })
    }

    // MARK: The list as shown is kept

    @Test("The list as shown is made again by everything that changes it")
    func theListAsShownFollowsItsParts() async throws {
        let (dir, vm) = try await LongListFixture.make()
        defer { try? FileManager.default.removeItem(at: dir) }
        func check(_ after: String) {
            let hidden = vm.hiddenReviewedKeys
            let fresh = vm.sortOrder.sorted(vm.results).filter {
                !hidden.contains(SearchViewModel.reviewedKey(volumeId: $0.volumeId, documentId: $0.documentId))
            }
            #expect(vm.displayedResults.map(\.id) == fresh.map(\.id), "after \(after)")
        }
        vm.keywords = "containment"
        await vm.search()
        check("a search")
        vm.sortOrder = .dateAscending
        check("a date order")
        vm.setChecklistMode(true)
        check("Checklist Mode")
        vm.markReviewed(vm.pagedResults)
        #expect(vm.displayedResults.count == 35)
        check("a page marked reviewed")
        vm.undoLastBulkMark()
        #expect(vm.displayedResults.count == 60)
        check("an Undo")
        vm.readSinceEnabledKeys = [SearchViewModel.reviewedKey(volumeId: "vol1", documentId: "d5")]
        #expect(vm.displayedResults.count == 59)
        check("a document opened")
        vm.sortOrder = .dateDescending
        check("another order")
        vm.setChecklistMode(false)
        #expect(vm.displayedResults.count == 60)
        check("Checklist Mode turned off")
        vm.refreshUserTags(["vol1/d5": [UUID()]])
        #expect(vm.displayedResults.first { $0.documentId == "d5" }?.userTagIds.count == 1)
        check("a tag given")
        vm.results = []
        #expect(vm.displayedResults.isEmpty)
    }

    // MARK: The limit

    @Test("A list holds up to its limit, and is whole when that is every result", arguments: [59, 60, 61])
    func aListAtItsLimit(limit: Int) async throws {
        let (dir, vm) = try await LongListFixture.make(listLimit: limit)
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.keywords = "containment"
        await vm.search()
        #expect(vm.results.count == min(limit, 60) && vm.totalMatchCount == 60)
        #expect(vm.resultSetScope.headerDescription == (limit < 60 ? "59 loaded · 60 total" : "60 results"))
        #expect(vm.resultSetScope.isCapturePartial == (limit < 60))
        // By date, a whole list begins with the earliest document found, and a cut one with the earliest of its best matches:
        // here the document left out is the earliest of all, which says the word once.
        vm.sortOrder = .dateAscending
        #expect(vm.pagedResults.first?.documentId == (limit < 60 ? "d1" : "d0"))
    }
}
