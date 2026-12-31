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

// MARK: - Search Fixture Helper

/// Writes a minimal FRUS volume XML fixture to `url`.
private func writeSearchFixture(
    to url: URL,
    volumeId: String,
    documents: [(id: String, xml: String)]
) throws {
    let docBlocks = documents.map { doc in
        "<div type=\"document\" xml:id=\"\(doc.id)\">\(doc.xml)</div>"
    }.joined(separator: "\n")

    let xml = """
    <?xml version="1.0" encoding="UTF-8"?>
    <TEI xmlns="http://www.tei-c.org/ns/1.0">
      <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt>
      <publicationStmt><date>2003</date></publicationStmt>
      <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
      <text><body>
        <div type="compilation" xml:id="comp1">
          \(docBlocks)
        </div>
      </body></text>
    </TEI>
    """
    try xml.data(using: .utf8)!.write(to: url)
}

// MARK: - SearchViewTests

struct SearchViewTests {

    // MARK: - TotalMatchCountTests

    /// The whole-query count iOS gained in Q-wave step 6, end to end.
    ///
    /// Worth an integration test rather than a unit one: the count is taken *concurrently* with
    /// the search, and the two must land together — an `async let` that was awaited in the wrong
    /// order, or not at all, would leave a total describing the previous query. That is the exact
    /// defect class the surrounding work exists to remove, so it is pinned against a real index.
    @Test("The whole-query total is taken with the search and cleared with it")
    @MainActor
    func totalMatchCountAccompaniesTheSearch() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSTotal-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let dbURL = dir.appendingPathComponent("total.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)

        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: store, databaseURL: dbURL, volumesDirectory: volDir, concurrencyLimit: 1)
        let service = SearchService(fts5Store: store, pipeline: pipeline)

        try writeSearchFixture(
            to: volDir.appendingPathComponent("frus1969-76v01.xml"),
            volumeId: "frus1969-76v01",
            documents: [
                (id: "d1", xml: "<head>Memorandum</head><p>Discussed détente policy at length.</p>"),
                (id: "d2", xml: "<head>Telegram</head><p>A further note on détente.</p>"),
                (id: "d3", xml: "<head>Letter</head><p>Unrelated administrative matter.</p>")
            ]
        )
        try await pipeline.indexVolume("frus1969-76v01")

        let vm = SearchViewModel(searchService: service)
        vm.keywords = "détente"
        await vm.search()

        // Far below the 1,000 ceiling, so the total is exactly what was fetched — which is the
        // case that proves the count RAN, since a count that silently failed would be nil.
        #expect(vm.results.count == 2)
        #expect(vm.totalMatchCount == 2)

        // And it must not outlive the results. A total left behind is a denominator for a set
        // that no longer exists.
        vm.clearAll()
        #expect(vm.results.isEmpty)
        #expect(vm.totalMatchCount == nil)
    }

    // MARK: - KeywordSearchTest

    @Test("Searching for a known keyword returns matching documents")
    @MainActor
    func keywordSearchReturnsResults() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSSearchKW-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let dbURL = dir.appendingPathComponent("kw.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)

        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: store,
            databaseURL: dbURL,
            volumesDirectory: volDir,
            concurrencyLimit: 1
        )
        let service = SearchService(fts5Store: store, pipeline: pipeline)

        try writeSearchFixture(
            to: volDir.appendingPathComponent("frus1969-76v01.xml"),
            volumeId: "frus1969-76v01",
            documents: [
                (id: "d1", xml: "<head>Memorandum of Conversation</head><dateline>Washington, January 20, 1969.</dateline><p>Discussed détente policy with the Soviet delegation.</p>"),
                (id: "d2", xml: "<head>Telegram</head><dateline>Moscow, February 5, 1969.</dateline><p>Routine administrative message about staff assignments.</p>")
            ]
        )
        try await pipeline.indexVolume("frus1969-76v01")

        let vm = SearchViewModel(searchService: service)
        vm.keywords = "détente"
        await vm.search()

        #expect(vm.hasSearched)
        #expect(!vm.results.isEmpty)
        #expect(vm.results.map(\.documentId).contains("d1"))
    }

    // MARK: - PhraseSearchTest

    @Test("Phrase search returns only documents containing the exact phrase")
    @MainActor
    func phraseSearchReturnsExactMatches() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSSearchPhrase-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let dbURL = dir.appendingPathComponent("phrase.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)

        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: store,
            databaseURL: dbURL,
            volumesDirectory: volDir,
            concurrencyLimit: 1
        )
        let service = SearchService(fts5Store: store, pipeline: pipeline)

        try writeSearchFixture(
            to: volDir.appendingPathComponent("frus1969-76v01.xml"),
            volumeId: "frus1969-76v01",
            documents: [
                (id: "d1", xml: "<head>Memorandum</head><dateline>Washington, March 1, 1969.</dateline><p>The national security council met today.</p>"),
                (id: "d2", xml: "<head>Telegram</head><dateline>Paris, March 2, 1969.</dateline><p>Security briefing about national policy goals.</p>")
            ]
        )
        try await pipeline.indexVolume("frus1969-76v01")

        let vm = SearchViewModel(searchService: service)
        vm.phrase = "national security council"
        await vm.search()

        #expect(vm.hasSearched)
        #expect(!vm.results.isEmpty)
        let ids = vm.results.map(\.documentId)
        #expect(ids.contains("d1"))
        #expect(!ids.contains("d2"))
    }

    // MARK: - DateRangeFilterTest

    @Test("Date range filter is included in search parameters when enabled")
    @MainActor
    func dateRangeFilterIncludedInParameters() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSSearchDR-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let dbURL = dir.appendingPathComponent("dr.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: store, databaseURL: dbURL, volumesDirectory: volDir,
            concurrencyLimit: 1
        )
        let service = SearchService(fts5Store: store, pipeline: pipeline)

        let vm = SearchViewModel(searchService: service)
        let start = Calendar.current.date(from: DateComponents(year: 1969, month: 1, day: 1))!
        let end   = Calendar.current.date(from: DateComponents(year: 1972, month: 12, day: 31))!
        vm.dateRangeEnabled = true
        vm.dateRangeStart = start
        vm.dateRangeEnd = end

        let params = vm.searchParameters
        let range = try #require(params.dateRange)
        #expect(range.earliest == "1969-01-01")
        #expect(range.latest   == "1972-12-31")
    }

    // MARK: - ProjectScopeTest (#377 Phase 2a)

    @Test("Project History scope emits documentIds, and applyParameters clears it")
    @MainActor
    func projectHistoryScopeAndReset() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSSearchPS-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let dbURL = dir.appendingPathComponent("ps.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: store, databaseURL: dbURL, volumesDirectory: volDir,
            concurrencyLimit: 1
        )
        let service = SearchService(fts5Store: store, pipeline: pipeline)
        let vm = SearchViewModel(searchService: service)

        // Off by default → no documentIds gate.
        #expect(vm.searchParameters.documentIds == nil)

        // History scope emits the engaged set as documentIds.
        vm.projectEngagedDocumentKeys = ["v1/d1", "v1/d2"]
        vm.projectScope = .history
        #expect(vm.searchParameters.documentIds == ["v1/d1", "v1/d2"])

        // A pending-search / saved-search snapshot resets the live scope, so the gate
        // does not silently carry into an unrelated hand-off search.
        vm.applyParameters(SearchParameters(keywords: "detente"))
        #expect(vm.projectScope == .off)
        #expect(vm.searchParameters.documentIds == nil)
    }

    @Test("Project Focus scope emits the subject-derived volume scope + only-new exclusion")
    @MainActor
    func projectFocusScopeParameters() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSSearchPF-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let dbURL = dir.appendingPathComponent("pf.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: store, databaseURL: dbURL, volumesDirectory: volDir,
            concurrencyLimit: 1
        )
        let vm = SearchViewModel(searchService: SearchService(fts5Store: store, pipeline: pipeline))

        vm.projectFocusVolumeIds = ["frus1969-76v01", "frus1969-76v02"]
        vm.projectEngagedDocumentKeys = ["frus1969-76v01/d5"]

        // Focus with "only new" off: volumeIds is the focus scope; no exclusion.
        vm.projectScope = .focus
        #expect(vm.searchParameters.volumeIds == ["frus1969-76v01", "frus1969-76v02"])
        #expect(vm.searchParameters.excludeDocumentIds == nil)
        #expect(vm.searchParameters.documentIds == nil)

        // "Only new" on: the engaged set becomes the exclusion.
        vm.projectOnlyNew = true
        #expect(vm.searchParameters.excludeDocumentIds == ["frus1969-76v01/d5"])

        // A manual volume selection overrides the subject-derived focus volumes (owner
        // refinement) — the manual pick wins, subjects are ignored.
        vm.selectedVolumeIds = ["frus1952-54v08"]
        #expect(vm.searchParameters.volumeIds == ["frus1952-54v08"])
        // …and clearing it falls back to the subject-derived scope.
        vm.selectedVolumeIds = []
        #expect(vm.searchParameters.volumeIds == ["frus1969-76v01", "frus1969-76v02"])

        // Focus with neither a manual selection nor resolvable subject volumes must match
        // nothing (empty documentIds → SQL 1=0), not silently search the whole corpus.
        vm.projectFocusVolumeIds = []
        #expect(vm.searchParameters.volumeIds == nil)
        #expect(vm.searchParameters.documentIds == [])
    }

    // MARK: - SubjectTagFilterTest

    @Test("Subject tag ids are inert: live parameters always emit an empty list (Session 09)")
    @MainActor
    func subjectTagIdsEmittedEmpty() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSSearchST-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let dbURL = dir.appendingPathComponent("st.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: store, databaseURL: dbURL, volumesDirectory: volDir,
            concurrencyLimit: 1
        )
        let service = SearchService(fts5Store: store, pipeline: pipeline)

        let vm = SearchViewModel(searchService: service)
        // A restored snapshot carrying retired subject ids must neither resurrect the
        // (neutralized) filter nor fake an "active filters" state.
        vm.applyParameters(SearchParameters(
            keywords: "test",
            subjectTagIds: ["kissinger-henry-a", "soviet-union"]
        ))
        #expect(vm.searchParameters.subjectTagIds.isEmpty)
        #expect(!vm.hasActiveFilters)
    }

    // MARK: - ScopeTest

    @Test("includeSummaries and includeNotes flags flow through to search parameters")
    @MainActor
    func scopeFlagsFlowToParameters() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSSearchScope-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let dbURL = dir.appendingPathComponent("scope.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: store, databaseURL: dbURL, volumesDirectory: volDir,
            concurrencyLimit: 1
        )
        let service = SearchService(fts5Store: store, pipeline: pipeline)

        let vm = SearchViewModel(searchService: service)

        // Default: both included
        #expect(vm.searchParameters.includeSummaries)
        #expect(vm.searchParameters.includeNotes)

        // Disable summaries only
        vm.includeSummaries = false
        #expect(!vm.searchParameters.includeSummaries)
        #expect(vm.searchParameters.includeNotes)

        // Disable notes only
        vm.includeSummaries = true
        vm.includeNotes = false
        #expect(vm.searchParameters.includeSummaries)
        #expect(!vm.searchParameters.includeNotes)
    }

    // MARK: - ProjectDefaultsTest

    @Test("applyProjectDefaults pre-populates date range and subject tags from the active project")
    @MainActor
    func projectDefaultsPrePopulateFilters() throws {
        let container = try ModelContainer.makeTestContainer()
        let ctx = container.mainContext

        let project = Project(
            name: "Nixon Doctrine",
            defaultDateRangeStart: Calendar.current.date(from: DateComponents(year: 1969, month: 1, day: 1)),
            defaultDateRangeEnd: Calendar.current.date(from: DateComponents(year: 1974, month: 8, day: 9)),
            defaultSubjectTagIds: ["nixon-richard-m", "foreign-policy"]
        )
        ctx.insert(project)

        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSSearchPD-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let dbURL = dir.appendingPathComponent("pd.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: store, databaseURL: dbURL, volumesDirectory: volDir,
            concurrencyLimit: 1
        )
        let service = SearchService(fts5Store: store, pipeline: pipeline)

        let vm = SearchViewModel(searchService: service)
        vm.applyProjectDefaults(project)

        #expect(vm.dateRangeEnabled)
        // Persisted defaultSubjectTagIds survive on the model but are inert since
        // Session 09: they must NOT surface as live filter state or emitted parameters.
        #expect(vm.searchParameters.subjectTagIds.isEmpty)
    }

    // MARK: - QueryInspectorRefreshKeyTest

    /// #1297 round 1 (F7): `SearchView` refreshes the Query Inspector when this key changes. It was `vm.keywords`, so
    /// Clear Filters could remove a restored phrase and leave the strip describing the search before it — and the
    /// two describe different searches: beside the phrase "cold war", `cold OR -korea` is searched exactly, and
    /// without it the query is narrower than typed. `QueryInspectionTests.iOSInspectorRefreshesOnEveryQueryPart`
    /// pins the view's use of the key; this pins what the key covers.
    @Test("The inspector refresh key moves with a restored phrase, prefix or excluded term, not only the typed text")
    @MainActor
    func inspectorRefreshKeyCoversEveryQueryPart() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSInspectorKey-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let dbURL = dir.appendingPathComponent("key.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: store, databaseURL: dbURL, volumesDirectory: volDir, concurrencyLimit: 1)
        let service = SearchService(fts5Store: store, pipeline: pipeline)
        let inspector = QueryInspector(searchService: service)

        let vm = SearchViewModel(searchService: service)
        vm.applyParameters(SearchParameters(keywords: "cold OR -korea", phrase: "cold war"))
        let restored = vm.queryInspectorRefreshKey
        #expect(restored == QueryInspector.Inputs(vm.searchParameters), "the key is read from the parameters the refresh inspects")
        let beside = await inspector.inspect(parameters: vm.searchParameters, indexedVolumeCount: 0)
        #expect(!beside.isApproximate, "precondition: beside the phrase the query is searched exactly")

        vm.clearFilters()
        #expect(vm.keywords == "cold OR -korea", "precondition: Clear Filters leaves the typed text alone")
        #expect(vm.queryInspectorRefreshKey != restored, "so the key must move, or the strip keeps the phrase")
        let cleared = await inspector.inspect(parameters: vm.searchParameters, indexedVolumeCount: 0)
        #expect(cleared.isApproximate, "and what it refreshes to is the narrower query that now runs")

        // Each structured field moves the key on its own, with the typed text unchanged.
        var before = vm.queryInspectorRefreshKey
        vm.phrase = "détente"
        #expect(vm.queryInspectorRefreshKey != before, "a phrase")
        vm.clearFilters()
        before = vm.queryInspectorRefreshKey
        vm.prefixWildcard = "viet"
        #expect(vm.queryInspectorRefreshKey != before, "a prefix")
        vm.clearFilters()
        before = vm.queryInspectorRefreshKey
        vm.excludedTermsText = "korea"
        #expect(vm.queryInspectorRefreshKey != before, "an excluded term")
    }

    /// #1297 round 2 (A3): the key was the whole `searchParameters`, whose synthesized `==` also compares fields the
    /// inspection never reads. A rollup rebuild captures a person filter's anchor, or relabels it, without changing the
    /// filter and without running a search — and the key still moved, so the refresh replaced the inspection, dropping
    /// the scoped counts the researcher had asked for and the zero-result blame. macOS bumps its counter only when the
    /// filter itself changes.
    @Test("The inspector refresh key ignores a person filter's label and anchor and the boolean mode, and moves with what the inspection reads")
    @MainActor
    func inspectorRefreshKeyIgnoresDisplayOnlyFields() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSInspectorKeyDisplay-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let dbURL = dir.appendingPathComponent("key.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: store, databaseURL: dbURL, volumesDirectory: volDir, concurrencyLimit: 1)
        let service = SearchService(fts5Store: store, pipeline: pipeline)
        let inspector = QueryInspector(searchService: service)

        let vm = SearchViewModel(searchService: service)
        vm.keywords = "cold OR -korea"
        vm.personRollupId = 7
        vm.personLabel = "Acheson"
        let before = vm.queryInspectorRefreshKey
        let inspected = await inspector.inspect(parameters: vm.searchParameters, indexedVolumeCount: 0)

        vm.personLabel = "Dean Acheson"
        #expect(vm.queryInspectorRefreshKey == before, "a relabel changes no filter")
        vm.personAnchor = PersonRollupAnchor(volumeId: "frus1947v01", ref: "p_ADG_1")
        #expect(vm.queryInspectorRefreshKey == before, "an anchor capture changes no filter")
        vm.booleanMode = .or
        #expect(vm.queryInspectorRefreshKey == before, "the boolean mode is not read: the inline parser combines the text")
        #expect(await inspector.inspect(parameters: vm.searchParameters, indexedVolumeCount: 0) == inspected,
                "and what a refresh would inspect is the same inspection")

        // The other direction: each field the inspection reads still moves the key on its own.
        let moves: [(label: String, change: () -> Void)] = [
            ("the typed text", { vm.keywords = "cold" }),
            ("the person filter", { vm.personRollupId = 8 }),
            ("a single person ref", { vm.personRefText = "p_ADG_1" }),
            ("the subject name, the fallback half of a subject filter", { vm.subjectName = "Containment" }),
            ("the subject ref", { vm.subjectRef = "rec00812a40defabcb" }),
            ("the subject bucket", { vm.subjectBucketKey = "A\u{1F}B" }),
            ("a content scope", { vm.includeSummaries.toggle() }),
            ("front matter", { vm.includeFrontMatter.toggle() }),
            ("the document type", { vm.documentTypeFilter = .editorialNotesOnly }),
            ("the year facet", { vm.facetYearKeys = ["1950"] }),
            ("the date range", { vm.dateRangeEnabled.toggle() }),
        ]
        for (label, change) in moves {
            let key = vm.queryInspectorRefreshKey
            change()
            #expect(vm.queryInspectorRefreshKey != key, "\(label) moves the key")
        }
    }
}

// MARK: - FilterSheetDismissalTests (#1918, IPS-1)

/// What closing the iPhone and iPad Filters sheet does to the search on screen (`SearchViewModel.filterSheetClosed()`).
///
/// The sheet edits the search's own fields, so the chips above the list describe a change at once; until the review's
/// IPS-1 nothing ran when the sheet closed. `FilterSheetDoneTests` drives the sheet itself in the UI test target.
@MainActor
struct FilterSheetDismissalTests {

    /// A view model over an empty index: the rule reads the fields, and runs no search.
    private func makeViewModel() throws -> (vm: SearchViewModel, dir: URL) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSFilterSheet-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("filters.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: store, databaseURL: dbURL, volumesDirectory: volDir, concurrencyLimit: 1)
        return (SearchViewModel(searchService: SearchService(fts5Store: store, pipeline: pipeline)), dir)
    }

    @Test("A changed filter runs a search on screen again; an unchanged one runs nothing")
    func changedFilterRunsTheSearchAgain() throws {
        let (vm, dir) = try makeViewModel()
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.keywords = "détente"
        vm.hasSearched = true

        vm.filterSheetOpened()
        #expect(vm.filterSheetClosed() == .nothing, "Opened and closed with no change")

        vm.filterSheetOpened()
        vm.documentTypeFilter = .editorialNotesOnly
        #expect(vm.filterSheetClosed() == .runAgain, "The list under the chips must be the filtered one")

        // A change and its undoing inside one opening leave the list as it was.
        vm.filterSheetOpened()
        vm.dateRangeEnabled = true
        vm.dateRangeEnabled = false
        #expect(vm.filterSheetClosed() == .nothing)

        // The opening's parameters are forgotten on closing: a close with no opening runs nothing.
        vm.documentTypeFilter = .all
        #expect(vm.filterSheetClosed() == .nothing)
    }

    @Test("Filters set before any search wait for it")
    func noSearchOnScreenRunsNothing() throws {
        let (vm, dir) = try makeViewModel()
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.keywords = "détente"
        vm.filterSheetOpened()
        vm.documentTypeFilter = .documentsOnly
        #expect(vm.filterSheetClosed() == .nothing)
    }

    @Test("Clear takes away a facet panel's subject narrowing, which the Mac's signature does not sign, and the list follows")
    func clearedSubjectNarrowingRunsTheSearchAgain() throws {
        let (vm, dir) = try makeViewModel()
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.keywords = "détente"
        vm.subjectBucket = 3
        vm.subjectBucketKey = "bucket-3"
        vm.hasSearched = true

        vm.filterSheetOpened()
        let signature = vm.advancedFilterSignature
        vm.clearFilters()
        #expect(vm.advancedFilterSignature == signature,
                "If the signature saw this change the comparison could read it; the test would then prove less")
        #expect(vm.filterSheetClosed() == .runAgain)
    }

    @Test("A browse whose only term the sheet cleared ends, as a chip's ✕ ends it")
    func clearedBrowseEnds() throws {
        let (vm, dir) = try makeViewModel()
        defer { try? FileManager.default.removeItem(at: dir) }
        // A person's Find all mentions: no words, a person filter as the whole search.
        vm.personRefText = "per_dulles"
        vm.hasSearched = true
        #expect(vm.hasRunnableQuery(in: .keywords))

        vm.filterSheetOpened()
        vm.clearFilters()
        #expect(vm.filterSheetClosed() == .endSearch)
    }
}

// MARK: - SearchDateFilterZoneTests (#2013, L57)

/// Search's date filter, on iPhone and iPad, reads and writes its two days in the zone Filters' two pickers are in (#2013).
///
/// ## The defect
/// `SearchViewModel` turned a day it was handed into a date at midnight GMT, and a date into the day it falls on in GMT,
/// while Filters' pickers show and set the same dates in the device's zone. In New York's zone, on this Mac's iPhone 17
/// simulator, a hand-off of 1 to 31 October 1962 read back as 30 September and 30 October, and a chart of 1961 to 1963
/// followed to Search gave Visualize in Corpus Analytics 1960 (L57's record of the issue's two runs).
///
/// ## Why every test names its zone
/// A test in the device's own zone sees half of it at most. West of UTC a midnight in the device's zone falls on the same
/// day in GMT, so `SearchViewTests.dateRangeFilterIncludedInParameters` passed in New York with the defect in place, and
/// the CI's runner is in UTC, where the two zones are one. So the two conversions take their zone
/// (`SearchViewModel.filterDay(of:in:)`, `filterDate(ofDay:in:)`), and the view model's tests pin
/// `dateRangeTimeZone`, which is the pickers' zone otherwise. A picker's day is read here by a formatter in the zone,
/// not by the functions under test.
///
/// Version history:
///   1.0 — #2013 (L57): initial implementation
///   1.1 — #2033 (L62): three tests over the days whose midnight a change of clocks skips (`SkippedMidnightDay`): the
///          Mac's Filters' read, which failed in all 25 of its cases until L62, and iPhone and iPad's two, which held
///   1.2 — L73: code's sets of the filter's days raise `dateRangeRevision`, which keys Filters' two date pickers, and a
///          reader's edit does not
///   1.3 — #2160 (L99): six tests change the zone under a live view model, as `.autoupdatingCurrent` does when the
///          device's zone changes, which no test here did: a day picked, handed over or given by a facet's year stays
///          that day in the chip, the pickers, the search, a search saved then and the years Visualize reads. Three
///          more with the fix: a change of zone makes the pickers again and moves no day, a day the device's zone
///          skips whole is held and searched, and Filters' pickers are wired to the zone (read from the source)
@Suite("Search's date filter, in the zone its pickers are in (#2013)")
@MainActor
struct SearchDateFilterZoneTests {

    /// Zones on both sides of UTC, and UTC: the six of the issue's two tables, Honolulu, and the two ends of the clock's
    /// range, Pago Pago (UTC−11) and Kiritimati (UTC+14).
    nonisolated static let zones = ["Pacific/Pago_Pago", "Pacific/Honolulu", "America/Los_Angeles", "America/New_York",
                                    "UTC", "Europe/Berlin", "Asia/Tokyo", "Australia/Sydney", "Pacific/Kiritimati"]

    /// The day a date picker in `zone` shows `date` on.
    static func shownDay(_ date: Date, in zone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = zone
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    /// The date at `hour`:`minute` on the day `year`-`month`-`day` in `zone`.
    static func date(_ year: Int, _ month: Int, _ day: Int, at hour: Int = 0, _ minute: Int = 0,
                     in zone: TimeZone) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return try #require(calendar.date(from: DateComponents(year: year, month: month, day: day,
                                                               hour: hour, minute: minute)))
    }

    /// A view model over an empty index, reading and writing its days in `zone`.
    private func makeViewModel(in zone: TimeZone) throws -> (dir: URL, vm: SearchViewModel) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSDateZone-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("zone.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: dbURL, volumesDirectory: volDir,
                                            concurrencyLimit: 1)
        let vm = SearchViewModel(searchService: SearchService(fts5Store: store, pipeline: pipeline))
        vm.dateRangeTimeZone = zone
        return (dir, vm)
    }

    /// The years that *Visualize in Corpus Analytics* opens its chart on, for a search under the date filter as it stands. The
    /// chart takes them from the search since row L194 (`AnalyticsSearchHandoff.chart(of:inside:tagName:volumesName:)`).
    private func chartsYears(_ vm: SearchViewModel) -> (start: Int?, end: Int?) {
        var search = vm.searchParameters
        search.keywords = "missile"
        let chart = AnalyticsSearchHandoff.chart(of: search, inside: nil, tagName: { _ in nil }, volumesName: { "\($0.count)" })
        return (chart?.yearRangeStart, chart?.yearRangeEnd)
    }

    /// The *Narrowed by* chip's label for the date filter, or `nil` when it is off.
    private func dateChip(_ vm: SearchViewModel) -> String? {
        vm.activeNarrowings.first { $0.id == "date" }?.label
    }

    /// What the chip reads for the days from `first` to `last`: each in words, in the test host's region.
    private static func chip(_ first: String, _ last: String) -> String {
        WordCloudScope.dateRangeTitle(startISO: first, endISO: last)
    }

    // MARK: The chip's words (row L170, the owner's answer 849)

    /// The chip printed the days as they are stored, "1962-10-16 to 1962-10-28", and one day twice. The words themselves
    /// are `DateRangeTitleTests`', in the kit.
    @Test("The date chip names its days in words, and one day once")
    func theChipReadsAsDates() throws {
        let (dir, vm) = try makeViewModel(in: .current)
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.applyParameters(SearchParameters(dateRange: DateRange(earliest: "1962-10-16", latest: "1962-10-28")))
        let range = try #require(dateChip(vm))
        #expect(range == Self.chip("1962-10-16", "1962-10-28") && !range.contains("1962-10"), "\(range)")
        vm.applyParameters(SearchParameters(dateRange: DateRange(earliest: "1962-10-22", latest: "1962-10-22")))
        let day = try #require(dateChip(vm))
        #expect(day == Self.chip("1962-10-22", "1962-10-22") && !day.contains("–") && !day.contains("1962-10"), "\(day)")
    }

    /// Read in the source, since this target runs no Mac code: the Mac's filter joined the stored days with a dash.
    @Test("The Mac's date filter is written by the same function")
    func theMacsFilterReadsTheSame() throws {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/App/MacSearchViewModel.swift")
        let source = try String(contentsOf: url, encoding: .utf8)
        let start = try #require(source.range(of: "var dateRangeLabel: String? {"), "the Mac's label has moved")
        let end = try #require(source.range(of: "\n    }\n", range: start.upperBound..<source.endIndex))
        let body = source[start.upperBound..<end.lowerBound]
        #expect(body.contains("return WordCloudScope.dateRangeTitle(startISO: first, endISO: last)"), "\(body)")
    }

    // MARK: The two conversions

    @Test("A day read in a zone is the day a picker there shows, and is written back as itself", arguments: zones)
    func aDayReadIsTheDayAPickerShows(_ zoneID: String) throws {
        let zone = try #require(TimeZone(identifier: zoneID))
        for day in ["1962-10-01", "1962-10-31", "1961-01-01", "1963-12-31", "1948-02-29", "1861-01-01", "1992-12-31"] {
            let date = try #require(SearchViewModel.filterDate(ofDay: day, in: zone), "\(day) read as no date in \(zoneID)")
            #expect(Self.shownDay(date, in: zone) == day, "\(day) shows as another day in \(zoneID)")
            #expect(SearchViewModel.filterDay(of: date, in: zone) == day, "\(day) is written as another day in \(zoneID)")
            #expect(Self.shownDay(date.addingTimeInterval(-1), in: zone) != day, "\(day) is not its day's first moment")
        }
    }

    /// The issue's second table, with a minute before midnight added: 1 October 1962 at five times of day.
    @Test("A date is written as the day it falls on in its zone, whatever its time of day", arguments: zones)
    func aDateIsWrittenAsItsDay(_ zoneID: String) throws {
        let zone = try #require(TimeZone(identifier: zoneID))
        for (hour, minute) in [(0, 0), (8, 30), (12, 0), (20, 30), (23, 59)] {
            let date = try Self.date(1962, 10, 1, at: hour, minute, in: zone)
            #expect(SearchViewModel.filterDay(of: date, in: zone) == "1962-10-01",
                    "1 October 1962 at \(hour):\(minute) in \(zoneID) is written as another day")
        }
    }

    @Test("A day whose midnight a change of clocks skips starts at its first hour, and is still that day")
    func aSkippedMidnight() throws {
        // São Paulo moved its clocks from midnight to 01:00 on 4 November 2018.
        let zone = try #require(TimeZone(identifier: "America/Sao_Paulo"))
        let date = try #require(SearchViewModel.filterDate(ofDay: "2018-11-04", in: zone),
                                "a strict DateFormatter reads this day as no date; the filter must not")
        let firstHour = try Self.date(2018, 11, 4, at: 1, in: zone)
        #expect(date == firstHour)
        #expect(Self.shownDay(date, in: zone) == "2018-11-04")
        #expect(SearchViewModel.filterDay(of: date, in: zone) == "2018-11-04")
    }

    @Test("A string that names no day reads as no date",
          arguments: ["", "1962", "1962-10", "1962-10-1", "62-10-01", "1962-13-01", "1962-00-10", "1962-02-30",
                      "1962-10-01T00:00:00Z", "1962/10/01", "196a-10-01", "+962-10-01", "1962-10-01-"])
    func notADay(_ text: String) throws {
        let zone = try #require(TimeZone(identifier: "America/New_York"))
        #expect(SearchViewModel.filterDate(ofDay: text, in: zone) == nil)
    }

    // MARK: The view model, its zone pinned

    @Test("After a hand-off the pickers show its two days, and the search and its chip name them", arguments: zones)
    func aHandOff(_ zoneID: String) throws {
        let zone = try #require(TimeZone(identifier: zoneID))
        let (dir, vm) = try makeViewModel(in: zone)
        defer { try? FileManager.default.removeItem(at: dir) }
        let handed = DateRange(earliest: "1962-10-01", latest: "1962-10-31")
        vm.applyParameters(SearchParameters(dateRange: handed))
        #expect(vm.dateRangeEnabled)
        #expect(Self.shownDay(vm.dateRangeStart, in: zone) == "1962-10-01", "From shows another day in \(zoneID)")
        #expect(Self.shownDay(vm.dateRangeEnd, in: zone) == "1962-10-31", "To shows another day in \(zoneID)")
        #expect(vm.searchParameters.dateRange == handed)
        #expect(dateChip(vm) == Self.chip("1962-10-01", "1962-10-31"))
    }

    @Test("A saved search's two days come back to the pickers as they were saved", arguments: zones)
    func aSavedSearch(_ zoneID: String) throws {
        let zone = try #require(TimeZone(identifier: zoneID))
        let (dir, vm) = try makeViewModel(in: zone)
        defer { try? FileManager.default.removeItem(at: dir) }
        let range = DateRange(earliest: "1962-10-16", latest: "1962-10-28")
        // The record converts its own two dates in GMT both ways, so its days come back the same in any zone.
        let saved = SavedSearch(name: "Cuba", parameters: SearchParameters(keywords: "missile", dateRange: range))
        vm.applyParameters(saved.searchParameters)
        #expect(Self.shownDay(vm.dateRangeStart, in: zone) == "1962-10-16", "From shows another day in \(zoneID)")
        #expect(Self.shownDay(vm.dateRangeEnd, in: zone) == "1962-10-28", "To shows another day in \(zoneID)")
        #expect(vm.searchParameters.dateRange == range)
    }

    /// The issue's third symptom: Corpus Analytics hands Search the first and last days of its years.
    @Test("A chart's years, followed to Search, are the years Visualize in Corpus Analytics opens on", arguments: zones)
    func aChartsYears(_ zoneID: String) throws {
        let zone = try #require(TimeZone(identifier: zoneID))
        let (dir, vm) = try makeViewModel(in: zone)
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.applyParameters(AnalyticsSearchHandoff.parameters(term: "missile", axis: .byYear, startYear: 1961,
                                                             endYear: 1963, yearsNarrowed: true, scopeVolumeIds: nil))
        let start = chartsYears(vm).start
        let end = chartsYears(vm).end
        #expect(start == 1961, "the chart comes back from \(String(describing: start)) in \(zoneID)")
        #expect(end == 1963, "the chart comes back to \(String(describing: end)) in \(zoneID)")
        #expect(vm.searchParameters.dateRange == DateRange(earliest: "1961-01-01", latest: "1963-12-31"))
    }

    @Test("A day picked after a hand-off is written as the day the picker shows, at any time of day", arguments: zones)
    func aPickAfterAHandOff(_ zoneID: String) throws {
        let zone = try #require(TimeZone(identifier: zoneID))
        let (dir, vm) = try makeViewModel(in: zone)
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.applyParameters(SearchParameters(dateRange: DateRange(earliest: "1962-10-01", latest: "1962-10-31")))
        for (hour, minute) in [(0, 0), (8, 30), (20, 30), (23, 59)] {
            vm.dateRangeStart = try Self.date(1962, 10, 5, at: hour, minute, in: zone)
            #expect(vm.searchParameters.dateRange?.earliest == "1962-10-05",
                    "5 October at \(hour):\(minute) in \(zoneID) is searched as another day")
            #expect(dateChip(vm) == Self.chip("1962-10-05", "1962-10-31"))
        }
    }

    @Test("A facet's year is that year's first and last day in the pickers", arguments: zones)
    func aFacetsYear(_ zoneID: String) throws {
        let zone = try #require(TimeZone(identifier: zoneID))
        let (dir, vm) = try makeViewModel(in: zone)
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.applyFacetNarrowing(.year("1948"))
        #expect(Self.shownDay(vm.dateRangeStart, in: zone) == "1948-01-01", "From shows another day in \(zoneID)")
        #expect(Self.shownDay(vm.dateRangeEnd, in: zone) == "1948-12-31", "To shows another day in \(zoneID)")
        #expect(vm.searchParameters.dateRange == DateRange(earliest: "1948-01-01", latest: "1948-12-31"))
        #expect(chartsYears(vm).start == 1948)
        #expect(chartsYears(vm).end == 1948)
    }

    /// Onboarding makes a project's range in the device's zone (`ManifestStore.corpusYearStart(_:)` and
    /// `corpusYearEnd(_:)`), so here in the pinned one.
    @Test("A project's range, made in the device's zone, is the days the search runs on", arguments: zones)
    func aProjectsRange(_ zoneID: String) throws {
        let zone = try #require(TimeZone(identifier: zoneID))
        let (dir, vm) = try makeViewModel(in: zone)
        defer { try? FileManager.default.removeItem(at: dir) }
        // The container outlives the project: a test container dropped early is a silent crash.
        let container = try ModelContainer.makeTestContainer()
        try withExtendedLifetime(container) {
            let project = Project(name: "Corpus",
                                  defaultDateRangeStart: try Self.date(1861, 1, 1, in: zone),
                                  defaultDateRangeEnd: try Self.date(1992, 12, 31, in: zone))
            container.mainContext.insert(project)
            vm.applyProjectDefaults(project)
        }
        #expect(vm.searchParameters.dateRange == DateRange(earliest: "1861-01-01", latest: "1992-12-31"))
        #expect(dateChip(vm) == Self.chip("1861-01-01", "1992-12-31"))
    }

    // MARK: Code's sets of the days make the pickers again (L73)

    /// Filters' two pickers are keyed by `dateRangeRevision` (`SearchFilterView`): on the Mac a picker bounded by its
    /// partner's day drew the day clamped to the partner's old one when code moved both at once with the popover open,
    /// *10/31/1962* for a hand-off of November 1963 after one of October 1962.
    @Test("Code's sets of the filter's days raise its revision where a day moves, and a reader's edit does not (L73)")
    func codesSetsOfTheDaysRaiseTheRevision() throws {
        let zone = try #require(TimeZone(identifier: "America/New_York"))
        let (dir, vm) = try makeViewModel(in: zone)
        defer { try? FileManager.default.removeItem(at: dir) }
        let first = vm.dateRangeRevision
        // A reader's edit, through the picker's binding.
        vm.dateRangeStart = try Self.date(1962, 10, 5, in: zone)
        #expect(vm.dateRangeRevision == first, "a reader's edit raised the revision")
        // A hand-off's or a recalled search's days, which the Mac's Search window mirrors through this.
        vm.applyDateRange(DateRange(earliest: "1963-11-01", latest: "1963-11-30"))
        #expect(vm.dateRangeRevision == first + 1)
        // The same days again move nothing, so the pickers are left as they are.
        vm.applyDateRange(DateRange(earliest: "1963-11-01", latest: "1963-11-30"))
        #expect(vm.dateRangeRevision == first + 1, "the same days raised the revision")
        // The filter turned off sets no day.
        vm.applyDateRange(nil)
        #expect(vm.dateRangeRevision == first + 1)
        // A facet's year.
        vm.applyFacetNarrowing(.year("1948"))
        #expect(vm.dateRangeRevision == first + 2)
        // iPhone and iPad's read of a hand-off's parameters.
        vm.applyParameters(SearchParameters(dateRange: DateRange(earliest: "1962-10-01", latest: "1962-10-31")))
        #expect(vm.dateRangeRevision == first + 3)
        #expect(Self.shownDay(vm.dateRangeStart, in: zone) == "1962-10-01")
        #expect(Self.shownDay(vm.dateRangeEnd, in: zone) == "1962-10-31")
        // A project's defaults. The container outlives the project: a test container dropped early is a silent crash.
        let container = try ModelContainer.makeTestContainer()
        try withExtendedLifetime(container) {
            let project = Project(name: "Corpus",
                                  defaultDateRangeStart: try Self.date(1861, 1, 1, in: zone),
                                  defaultDateRangeEnd: try Self.date(1992, 12, 31, in: zone))
            container.mainContext.insert(project)
            vm.applyProjectDefaults(project)
        }
        #expect(vm.dateRangeRevision == first + 4)
    }

    // MARK: A day whose midnight a change of clocks skips (#2033, L62)

    /// The Mac's Search window mirrors a hand-off's or a recalled search's days into Filters' view model
    /// (`MacSearchViewModel.mirrorParameters(into:)`, which calls `applyDateRange(_:)`), and the unit target runs on iOS,
    /// so it reads the Mac's read here.
    @Test("The Mac's Filters read a day whose midnight a change of clocks skips as that day",
          arguments: SkippedMidnightDay.all)
    func theMacsFiltersReadASkippedMidnight(_ skipped: SkippedMidnightDay) throws {
        let zone = try skipped.zone()
        let (dir, vm) = try makeViewModel(in: zone)
        defer { try? FileManager.default.removeItem(at: dir) }
        // The dates the popover held before: a day of another year, so a date kept is a date seen.
        vm.dateRangeStart = try Self.date(1990, 6, 15, in: zone)
        vm.dateRangeEnd = try Self.date(1990, 6, 15, in: zone)
        vm.applyDateRange(DateRange(earliest: skipped.day, latest: skipped.day))
        #expect(vm.dateRangeEnabled)
        #expect(Self.shownDay(vm.dateRangeStart, in: zone) == skipped.day,
                "From kept \(Self.shownDay(vm.dateRangeStart, in: zone)) for \(skipped.testDescription)")
        #expect(Self.shownDay(vm.dateRangeEnd, in: zone) == skipped.day,
                "To kept \(Self.shownDay(vm.dateRangeEnd, in: zone)) for \(skipped.testDescription)")
        #expect(vm.searchParameters.dateRange == DateRange(earliest: skipped.day, latest: skipped.day))
    }

    /// iPhone and iPad read a hand-off's and a saved search's days with `filterDate(ofDay:in:)` since #2013, which takes
    /// the day's noon back to its start: L62's check that they do not meet #2033.
    @Test("On iPhone and iPad a hand-off's or a saved search's day whose midnight is skipped is that day",
          arguments: SkippedMidnightDay.all)
    func aHandOffOrASavedSearchOnASkippedMidnight(_ skipped: SkippedMidnightDay) throws {
        let zone = try skipped.zone()
        let (dir, vm) = try makeViewModel(in: zone)
        defer { try? FileManager.default.removeItem(at: dir) }
        let range = DateRange(earliest: skipped.day, latest: skipped.day)
        vm.applyParameters(SearchParameters(dateRange: range))
        #expect(Self.shownDay(vm.dateRangeStart, in: zone) == skipped.day, "a hand-off's From shows another day")
        #expect(Self.shownDay(vm.dateRangeEnd, in: zone) == skipped.day, "a hand-off's To shows another day")
        #expect(vm.searchParameters.dateRange == range)
        let saved = SavedSearch(name: "Skipped", parameters: SearchParameters(keywords: "treaty", dateRange: range))
        vm.applyParameters(saved.searchParameters)
        #expect(Self.shownDay(vm.dateRangeStart, in: zone) == skipped.day, "a saved search's From shows another day")
        #expect(vm.searchParameters.dateRange == range)
    }

    /// 1 January 1914 began at 00:06:28 in São Paulo, when the zone left its local mean time: a facet's year starts on it.
    @Test("On iPhone and iPad a facet's year whose first midnight is skipped starts on its first day")
    func aFacetsYearWhoseFirstMidnightIsSkipped() throws {
        let zone = try #require(TimeZone(identifier: "America/Sao_Paulo"))
        let (dir, vm) = try makeViewModel(in: zone)
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.applyFacetNarrowing(.year("1914"))
        #expect(Self.shownDay(vm.dateRangeStart, in: zone) == "1914-01-01")
        #expect(vm.searchParameters.dateRange == DateRange(earliest: "1914-01-01", latest: "1914-12-31"))
        #expect(chartsYears(vm).start == 1914)
    }

    // MARK: A change of the device's zone under a live view model (#2160, L99)

    /// The changes of zone the tests below make under a live view model, each from the first zone to the second: R9c's,
    /// Tokyo to New York, and back; the clock's two ends today, Kiritimati (UTC+14) and Pago Pago (UTC−11), both ways;
    /// UTC, the CI runner's zone, to Los Angeles; and Sydney to Berlin. The two ends are 25 hours apart today, but not
    /// in 1962, when Kiritimati kept UTC−10:40 (until 1979; it crossed the date line at the end of 1994): twenty minutes
    /// from Pago Pago, so a day of 1962 picked there moves only at the first or last twenty minutes of the day, which
    /// 00:00 and 23:59 below reach.
    nonisolated static let zoneChanges: [(String, String)] = [
        ("Asia/Tokyo", "America/New_York"), ("America/New_York", "Asia/Tokyo"),
        ("Pacific/Kiritimati", "Pacific/Pago_Pago"), ("Pacific/Pago_Pago", "Pacific/Kiritimati"),
        ("UTC", "America/Los_Angeles"), ("Australia/Sydney", "Europe/Berlin")]

    /// The times of day a pick may keep, since a pick keeps the time of day of the date the picker held (L57). R9c's pick
    /// in Tokyo held about 02:40, by its guide's reading.
    nonisolated static let timesOfDay = [(0, 0), (2, 40), (12, 0), (20, 30), (23, 59)]

    /// R9c's §6a, at five times of day: on Tokyo's time 22 October 1962 picked as From read *1962-10-22* in the chip, and
    /// back on New York's time *1962-10-21*. The view model held a moment and read its day in the device's zone at the
    /// time of the read, so a day that the new zone puts that moment on was the day the chip, the pickers and the search
    /// named (#2160).
    @Test("A day picked stays the day picked when the device's zone changes: the chip, the pickers and the search",
          arguments: zoneChanges)
    func aPickedDayAcrossAChangeOfZone(_ fromID: String, _ toID: String) throws {
        let from = try #require(TimeZone(identifier: fromID))
        let to = try #require(TimeZone(identifier: toID))
        let (dir, vm) = try makeViewModel(in: from)
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.dateRangeEnabled = true
        for (hour, minute) in Self.timesOfDay {
            vm.dateRangeTimeZone = from
            vm.dateRangeStart = try Self.date(1962, 10, 22, at: hour, minute, in: from)
            vm.dateRangeEnd = try Self.date(1962, 10, 31, at: hour, minute, in: from)
            // What `.autoupdatingCurrent` does when the device's zone changes: the same view model reads in the new one.
            vm.dateRangeTimeZone = to
            let pick = "picked at \(hour):\(minute) in \(fromID), read in \(toID)"
            #expect(dateChip(vm) == Self.chip("1962-10-22", "1962-10-31"), "the chip, \(pick)")
            #expect(vm.searchParameters.dateRange == DateRange(earliest: "1962-10-22", latest: "1962-10-31"),
                    "the search, \(pick)")
            #expect(vm.dateRangeDays == DateRange(earliest: "1962-10-22", latest: "1962-10-31"),
                    "the days the Mac's Search window writes back, \(pick)")
            #expect(Self.shownDay(vm.dateRangeStart, in: to) == "1962-10-22", "From, \(pick)")
            #expect(Self.shownDay(vm.dateRangeEnd, in: to) == "1962-10-31", "To, \(pick)")
            // A pick in the new zone is written as the day the picker there shows.
            vm.dateRangeStart = try Self.date(1962, 10, 5, at: hour, minute, in: to)
            #expect(dateChip(vm) == Self.chip("1962-10-05", "1962-10-31"), "a pick after the change, at \(hour):\(minute) in \(toID)")
        }
    }

    @Test("A hand-off's days and a facet's year stay those days when the device's zone changes", arguments: zoneChanges)
    func handedDaysAcrossAChangeOfZone(_ fromID: String, _ toID: String) throws {
        let from = try #require(TimeZone(identifier: fromID))
        let to = try #require(TimeZone(identifier: toID))
        let (dir, vm) = try makeViewModel(in: from)
        defer { try? FileManager.default.removeItem(at: dir) }
        let handed = DateRange(earliest: "1962-10-01", latest: "1962-10-31")
        vm.applyParameters(SearchParameters(dateRange: handed))
        vm.dateRangeTimeZone = to
        #expect(dateChip(vm) == Self.chip("1962-10-01", "1962-10-31"), "a hand-off in \(fromID), read in \(toID)")
        #expect(vm.searchParameters.dateRange == handed, "a hand-off in \(fromID), searched in \(toID)")
        #expect(Self.shownDay(vm.dateRangeStart, in: to) == "1962-10-01", "From, a hand-off in \(fromID), in \(toID)")
        #expect(Self.shownDay(vm.dateRangeEnd, in: to) == "1962-10-31", "To, a hand-off in \(fromID), in \(toID)")
        vm.dateRangeTimeZone = from
        vm.applyFacetNarrowing(.year("1961"))
        vm.dateRangeTimeZone = to
        #expect(vm.searchParameters.dateRange == DateRange(earliest: "1961-01-01", latest: "1961-12-31"),
                "a facet's year in \(fromID), searched in \(toID)")
        #expect(chartsYears(vm).start == 1961, "a facet's year in \(fromID), Visualize's years in \(toID)")
        #expect(chartsYears(vm).end == 1961, "a facet's year in \(fromID), Visualize's years in \(toID)")
    }

    /// The issue's other symptom: a From of 1 January read as 31 December moves the years Visualize in Corpus Analytics
    /// opens on (`SearchView.openSearchInAnalytics()`).
    @Test("The years Visualize in Corpus Analytics opens on stay the years picked when the device's zone changes",
          arguments: zoneChanges)
    func yearsAcrossAChangeOfZone(_ fromID: String, _ toID: String) throws {
        let from = try #require(TimeZone(identifier: fromID))
        let to = try #require(TimeZone(identifier: toID))
        let (dir, vm) = try makeViewModel(in: from)
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.dateRangeEnabled = true
        for (hour, minute) in Self.timesOfDay {
            vm.dateRangeTimeZone = from
            vm.dateRangeStart = try Self.date(1961, 1, 1, at: hour, minute, in: from)
            vm.dateRangeEnd = try Self.date(1963, 12, 31, at: hour, minute, in: from)
            vm.dateRangeTimeZone = to
            let pick = "picked at \(hour):\(minute) in \(fromID), read in \(toID)"
            #expect(chartsYears(vm).start == 1961, "From's year, \(pick)")
            #expect(chartsYears(vm).end == 1963, "To's year, \(pick)")
        }
    }

    @Test("A search saved after the device's zone changes keeps the days picked, and recalls them", arguments: zoneChanges)
    func aSearchSavedAfterAChangeOfZone(_ fromID: String, _ toID: String) throws {
        let from = try #require(TimeZone(identifier: fromID))
        let to = try #require(TimeZone(identifier: toID))
        let (dir, vm) = try makeViewModel(in: from)
        defer { try? FileManager.default.removeItem(at: dir) }
        let (recallDir, recalled) = try makeViewModel(in: to)
        defer { try? FileManager.default.removeItem(at: recallDir) }
        let picked = DateRange(earliest: "1962-10-22", latest: "1962-10-31")
        vm.dateRangeEnabled = true
        for (hour, minute) in Self.timesOfDay {
            vm.dateRangeTimeZone = from
            vm.dateRangeStart = try Self.date(1962, 10, 22, at: hour, minute, in: from)
            vm.dateRangeEnd = try Self.date(1962, 10, 31, at: hour, minute, in: from)
            vm.dateRangeTimeZone = to
            let pick = "picked at \(hour):\(minute) in \(fromID), saved in \(toID)"
            // What More ▸ Save this search saves (`SearchView`'s `SaveSearchRequest`).
            let saved = SavedSearch(name: "Cuba", parameters: vm.searchParameters)
            #expect(saved.searchParameters.dateRange == picked, "the saved search, \(pick)")
            recalled.applyParameters(saved.searchParameters)
            #expect(dateChip(recalled) == Self.chip("1962-10-22", "1962-10-31"), "the recalled search's chip, \(pick)")
            #expect(Self.shownDay(recalled.dateRangeStart, in: to) == "1962-10-22", "the recalled From, \(pick)")
        }
    }

    /// The filter's first two days are made with the view model: eighty years before that moment, and that moment. Each
    /// was read in the device's zone at the time of the read, so the chip's To followed the device to another zone's
    /// today (#2160). Today Kiritimati is 25 hours ahead of Pago Pago, so their days are never the same, and the test
    /// does not depend on when it runs.
    @Test("The filter's first two days stay the days they were when the device's zone changes")
    func theFirstDaysAcrossAChangeOfZone() throws {
        let from = try #require(TimeZone(identifier: "Pacific/Kiritimati"))
        let to = try #require(TimeZone(identifier: "Pacific/Pago_Pago"))
        let (dir, vm) = try makeViewModel(in: from)
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.dateRangeEnabled = true
        let first = try #require(vm.dateRangeDays)
        let chip = dateChip(vm)
        vm.dateRangeTimeZone = to
        #expect(vm.dateRangeDays == first, "the first days moved from \(first) in Kiritimati")
        #expect(dateChip(vm) == chip)
        vm.dateRangeTimeZone = from
        #expect(vm.dateRangeDays == first)
    }

    /// The Mac's Search window applies Filters again whenever `advancedFilterSignature` changes (UI audit C4), so a
    /// change of zone that changed it would run the search again with nothing changed by the reader.
    @Test("A change of the device's zone alone gives the Mac's Search window nothing to apply again",
          arguments: zoneChanges)
    func aChangeOfZoneAloneChangesNoFilter(_ fromID: String, _ toID: String) throws {
        let from = try #require(TimeZone(identifier: fromID))
        let to = try #require(TimeZone(identifier: toID))
        let (dir, vm) = try makeViewModel(in: from)
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.dateRangeEnabled = true
        vm.dateRangeStart = try Self.date(1962, 10, 22, at: 2, 40, in: from)
        let signature = vm.advancedFilterSignature
        vm.dateRangeTimeZone = to
        #expect(vm.advancedFilterSignature == signature, "\(fromID) to \(toID)")
    }

    /// `SearchFilterView` calls it when the system's zone changes: Filters' pickers are keyed by the revision, so they are
    /// made again with the dates that stand for the days held in the new zone, where a picker made before the change
    /// showed its old date, the day before or after the day held.
    @Test("A change of the device's zone makes Filters' pickers again, and moves no day")
    func aChangeOfZoneMakesThePickersAgain() throws {
        let from = try #require(TimeZone(identifier: "Asia/Tokyo"))
        let to = try #require(TimeZone(identifier: "America/New_York"))
        let (dir, vm) = try makeViewModel(in: from)
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.dateRangeEnabled = true
        vm.dateRangeStart = try Self.date(1962, 10, 22, at: 2, 40, in: from)
        vm.dateRangeEnd = try Self.date(1962, 10, 31, at: 2, 40, in: from)
        let revision = vm.dateRangeRevision
        let signature = vm.advancedFilterSignature
        vm.dateRangeTimeZone = to
        vm.deviceTimeZoneChanged()
        #expect(vm.dateRangeRevision == revision + 1, "the pickers are not made again")
        #expect(vm.dateRangeDays == DateRange(earliest: "1962-10-22", latest: "1962-10-31"))
        #expect(dateChip(vm) == Self.chip("1962-10-22", "1962-10-31"))
        #expect(vm.advancedFilterSignature == signature, "a change of zone gave the Mac's Search window a filter to apply")
        #expect(Self.shownDay(vm.dateRangeStart, in: to) == "1962-10-22")
        #expect(Self.shownDay(vm.dateRangeEnd, in: to) == "1962-10-31")
    }

    /// Samoa's clocks skipped 30 December 2011 whole, from the 29th to the 31st. A day held is a day in every zone, so the
    /// filter holds it, and searches on it, in a zone that has no moment of it; its pickers stand at its first moment in
    /// GMT, which skips no day. Until #2160 a hand-off of it in Samoa was refused and the filter kept the day it held.
    @Test("A day the device's zone skips whole is held, and searched, as any other")
    func aDayTheZoneSkipsWhole() throws {
        let apia = try #require(TimeZone(identifier: "Pacific/Apia"))
        let newYork = try #require(TimeZone(identifier: "America/New_York"))
        #expect(SearchViewModel.filterDate(ofDay: "2011-12-30", in: apia) == nil, "Samoa has a moment of the day it skipped")
        let firstMomentInGMT = try #require(SearchViewModel.filterDate(ofDay: "2011-12-30", in: .gmt))
        let skipped = DateRange(earliest: "2011-12-30", latest: "2011-12-30")
        // A hand-off of the day, in Samoa.
        let (dir, vm) = try makeViewModel(in: apia)
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.applyParameters(SearchParameters(dateRange: skipped))
        #expect(vm.searchParameters.dateRange == skipped, "a hand-off in Samoa")
        #expect(dateChip(vm) == Self.chip("2011-12-30", "2011-12-30"))
        #expect(vm.dateRangeStart == firstMomentInGMT)
        #expect(vm.dateRangeEnd == firstMomentInGMT)
        // The day picked in New York, where it has its moments, and read in Samoa.
        let (pickDir, picked) = try makeViewModel(in: newYork)
        defer { try? FileManager.default.removeItem(at: pickDir) }
        picked.dateRangeEnabled = true
        picked.dateRangeStart = try Self.date(2011, 12, 30, at: 12, 0, in: newYork)
        picked.dateRangeEnd = try Self.date(2011, 12, 30, at: 12, 0, in: newYork)
        picked.dateRangeTimeZone = apia
        #expect(picked.searchParameters.dateRange == skipped, "a pick in New York, read in Samoa")
        #expect(picked.dateRangeStart == firstMomentInGMT)
    }

    /// Filters' pickers are views no unit test makes, so their wiring is read from the source: they show and set their
    /// days in the zone the view model makes their dates in, and a change of the system's zone makes them again (#2160).
    @Test("Filters' pickers are in the view model's zone, and a change of the system's zone makes them again")
    func thePickersFollowTheDevicesZone() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: root.appending(path: "FRUSExplorer/Search/SearchFilterView.swift"),
                                encoding: .utf8)
        let start = try #require(source.range(of: "private var dateRangeSection"), "the date section moved")
        let end = try #require(source.range(of: "// MARK: - Document Type", range: start.upperBound..<source.endIndex))
        let section = source[start.upperBound..<end.lowerBound]
        #expect(section.contains(".environment(\\.timeZone, vm.dateRangeTimeZone)"),
                "the pickers show their days in a zone the view model does not make their dates in")
        #expect(section.contains("publisher(for: .NSSystemTimeZoneDidChange)"), "nothing hears a change of the system's zone")
        #expect(section.contains("vm.deviceTimeZoneChanged()"), "a change of the system's zone leaves the pickers as they were")
        #expect(section.contains(".id(\"from \\(vm.dateRangeRevision)\")"), "From is not keyed by the revision")
        #expect(section.contains(".id(\"to \\(vm.dateRangeRevision)\")"), "To is not keyed by the revision")
    }
}

// MARK: - EmptyLibraryNoticeTests (#1918, HCD-4 and A11Y-2)

/// When a search names the library as the reason it found nothing, and what VoiceOver hears then.
struct EmptyLibraryNoticeTests {

    @Test("The library is the reason only while no volume is indexed, and preparing while volumes are on their way")
    func reasonFollowsTheIndexedCount() {
        #expect(EmptyLibraryNotice.reason(indexedVolumeCount: 0, isPreparing: false) == .noVolumes)
        #expect(EmptyLibraryNotice.reason(indexedVolumeCount: 0, isPreparing: true) == .preparing)
        #expect(EmptyLibraryNotice.reason(indexedVolumeCount: 1, isPreparing: false) == nil)
        #expect(EmptyLibraryNotice.reason(indexedVolumeCount: 552, isPreparing: true) == nil)
    }

    @Test("A finished search says what the screen shows at its head")
    func announcementSaysWhatTheScreenSays() {
        func said(_ header: String, rows: Int, beyond: Int = 0, needsModel: Bool = false,
                  emptyLibrary: EmptyLibraryNotice.Reason? = nil) -> String {
            SearchFinishAnnouncement.text(header: header, rowsFound: rows, beyondLibrary: beyond,
                                          needsModel: needsModel, emptyLibrary: emptyLibrary)
        }
        #expect(said("3 results", rows: 3) == "3 results")
        #expect(said("No results", rows: 0) == "No results")
        // HCD-4's notice, in place of the zero-result state.
        #expect(said("No results", rows: 0, emptyLibrary: .noVolumes) == "No volumes on this device yet")
        #expect(said("No results", rows: 0, emptyLibrary: .preparing) == "No volumes ready yet")
        // A Meaning search's own empty states: its matches beyond the library, and its model's offer.
        // Copy-6m reworded this text to the voice guide (decision 9): a contraction on screen.
        #expect(said("No results", rows: 0, beyond: 5) == "In volumes you haven’t downloaded (5)")
        #expect(said("No results", rows: 0, needsModel: true)
                == SemanticModelOfferCard.offerText(followsKeywordSearch: false))
        // Rows found say the header, whatever lies beyond the library.
        #expect(said("12 closest matches", rows: 12, beyond: 5) == "12 closest matches")
    }

    /// The two hosts' wiring, read where it is written: the Mac's window compiles for the Mac only, and this target
    /// runs on iOS. Until A11Y-2 each announced a finish behind `executedRoute.isLayer`, so only a search inside a held
    /// list was spoken. `SearchResultVoiceOverTests.testAFinishedSearchSaysWhatItFound` hears it in the simulator.
    @Test("Both search screens announce every finished search, and neither only a layer's (A11Y-2)")
    func bothHostsAnnounceEveryFinishedSearch() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        for path in ["FRUSExplorer/Search/SearchView.swift", "FRUSExplorer/App/SearchSheet.swift"] {
            let source = try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
            #expect(source.contains(".modifier(SearchFinishAnnouncer("),
                    "\(path) no longer observes each finished search through SearchFinishAnnouncer")
            let header = "private func announceFinishedSearch() {"
            let start = try #require(source.range(of: header), "\(path) no longer declares announceFinishedSearch()")
            let end = try #require(source.range(of: "\n    }\n", range: start.upperBound..<source.endIndex))
            let body = source[start.upperBound..<end.lowerBound]
            #expect(!body.contains("isLayer"), "\(path) announces only a layer's finish again")
            #expect(body.contains("SearchFinishAnnouncement.text("),
                    "\(path) says something other than what its screen shows")
        }
    }

    /// The Mac draws the notice where no test runs, and L18's walk in the check copy found two faults there. The Search
    /// window centred its content on the notice, a blank band above the search row, until the notice took the results
    /// area's height as `searchErrorView` does. The Corpus Browser's Subseries row cut its title and sentence to one
    /// line each ("No volumes on this M…") until the row lifted the sidebar's line limit.
    @Test("The Mac's notice fills the Search window's results area and wraps in the Corpus Browser's sidebar (HCD-4)")
    func macNoticeFillsAndWraps() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let search = try String(contentsOf: root.appendingPathComponent("FRUSExplorer/App/SearchSheet.swift"),
                                encoding: .utf8)
        let notice = "EmptyLibraryNotice(reason: reason, context: .search, onDownloadVolumes: openVolumesAndStorage)"
        let call = try #require(search.range(of: notice), "the Mac Search window no longer shows the notice")
        let branch = try #require(search.range(of: "} else if", range: call.upperBound..<search.endIndex))
        let modifiers = search[call.upperBound..<branch.lowerBound]
        #expect(modifiers.contains(".frame(maxWidth: .infinity, maxHeight: .infinity)"),
                "the Mac's notice no longer fills the results area, and the window centres its content on it")

        let browserPath = "FRUSExplorer/App/MacCorpusBrowserWindow.swift"
        let browser = try String(contentsOf: root.appendingPathComponent(browserPath), encoding: .utf8)
        let header = "private var emptyDownloadedSubseriesRow: some View {"
        let start = try #require(browser.range(of: header), "the Corpus Browser no longer declares the empty row")
        let end = try #require(browser.range(of: "\n    }\n", range: start.upperBound..<browser.endIndex))
        #expect(browser[start.upperBound..<end.lowerBound].contains(".lineLimit(nil)"),
                "the Subseries row's title and sentence are cut to one line each again")
    }
}

// MARK: - MacMatchedWordTests (#1918, A11Y-1)

/// How the Mac's Search window draws a snippet's matched words: as the reader draws a highlight, and black on a
/// selected row.
///
/// L18's walk in the check copy measured a selected row, where the wash lies over the selection's fill: in dark mode
/// white text was 3.5:1 on the accent fill and 4.0:1 on the grey one, and black 5.9:1 and 5.3:1. Nothing on the Mac
/// runs a test of its own, so the rule is read from the source.
struct MacMatchedWordTests {

    @Test("A selected row's matched words are black; the rest are drawn as the reader draws a highlight")
    func selectedRowsDrawMatchedWordsInBlack() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: root.appendingPathComponent("FRUSExplorer/App/SearchSheet.swift"),
                                encoding: .utf8)
        let row = "SearchResultRow(result: result, userTags: allUserTags, isHighlighted: selectedResultId == result.id)"
        #expect(source.contains(row), "the list no longer tells a row whether it is on the highlight")
        #expect(source.contains("SnippetView(snippet: result.snippet, isOnHighlight: isHighlighted)"),
                "the row no longer tells its snippet whether it is on the highlight")
        #expect(source.contains("span.swiftUI.foregroundColor = isOnHighlight ? .black : FRUSTheme.searchMatchText"),
                "a selected row's matched words are no longer black, which white text over the fill is not readable at")
        #expect(source.contains("span.swiftUI.backgroundColor = FRUSTheme.searchMatchBackground"),
                "the matched words have lost the reader's wash")
    }
}

// MARK: - PersonFilterTests

@MainActor
struct PersonFilterTests {

    // MARK: - PersonRefFlowsToParameters

    @Test("personRefText flows into SearchParameters.personRef")
    func personRefFlowsToParameters() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSSearchPR-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let dbURL = dir.appendingPathComponent("pr.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: store, databaseURL: dbURL, volumesDirectory: volDir,
            concurrencyLimit: 1
        )
        let service = SearchService(fts5Store: store, pipeline: pipeline)

        let vm = SearchViewModel(searchService: service)
        vm.personRefText = "kissinger-henry-a"
        vm.keywords = "détente"

        let params = vm.searchParameters
        #expect(params.personRef == "kissinger-henry-a")
    }

    // MARK: - ApplyParametersTest

    @Test("applyParameters populates all fields from a SearchParameters snapshot")
    func applyParametersPopulatesFields() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSSearchAP-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let dbURL = dir.appendingPathComponent("ap.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: store, databaseURL: dbURL, volumesDirectory: volDir,
            concurrencyLimit: 1
        )
        let service = SearchService(fts5Store: store, pipeline: pipeline)

        let vm = SearchViewModel(searchService: service)
        let params = SearchParameters(
            keywords: "détente",
            volumeIds: ["frus1969-76v01"],
            personRef: "kissinger-henry-a"
        )
        vm.applyParameters(params)

        #expect(vm.keywords == "détente")
        #expect(vm.personRefText == "kissinger-henry-a")
        #expect(vm.selectedVolumeIds == ["frus1969-76v01"])
        #expect(vm.searchParameters.personRef == "kissinger-henry-a")
        #expect(vm.searchParameters.volumeIds == ["frus1969-76v01"])
    }


    // MARK: - VolumeScopeTest

    /// Verifies the "Search this volume" handoff round-trips through the view model:
    /// `applyParameters` stores the volume scope, `searchParameters` forwards it to
    /// `SearchService`, `hasActiveFilters` reflects it, and `clearFilters` resets it.
    ///
    /// Regression guard for the Session 162 gap where the iOS view model had no
    /// volume concept at all, so the volume-only handoff was silently dropped at
    /// `applyParameters` and never reached the search query.
    @Test("Volume scope round-trips through applyParameters / searchParameters and clears")
    func volumeScopeRoundTripsAndClears() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSVolScope-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let dbURL = dir.appendingPathComponent("vs.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: store, databaseURL: dbURL, volumesDirectory: volDir,
            concurrencyLimit: 1
        )
        let service = SearchService(fts5Store: store, pipeline: pipeline)

        let vm = SearchViewModel(searchService: service)

        // A baseline keyword search carries no volume filter.
        vm.keywords = "détente"
        #expect(vm.searchParameters.volumeIds == nil)
        #expect(vm.hasActiveFilters == false)

        // The volume-only handoff applies the scope without an executable term.
        vm.applyParameters(SearchParameters(volumeIds: ["frus1969-76v01"]))
        #expect(vm.selectedVolumeIds == ["frus1969-76v01"])
        #expect(vm.hasActiveFilters == true)

        // A query typed afterward is forwarded to the service scoped to the volume.
        vm.keywords = "détente"
        #expect(vm.searchParameters.keywords == "détente")
        #expect(vm.searchParameters.volumeIds == ["frus1969-76v01"])

        // Clearing filters resets the scope back to the whole corpus.
        vm.clearFilters()
        #expect(vm.selectedVolumeIds.isEmpty)
        #expect(vm.searchParameters.volumeIds == nil)
    }

    // MARK: - UnstemmedHeaderDisplayTest

    /// Verifies that `SearchResult.header` and `SearchResult.dateline` contain the
    /// original document text.
    ///
    /// Historical context: before the external-content redesign, the FTS5 table
    /// stored application-stemmed text ("Memorandum of Conversation" became
    /// "memorandum of convers") and SearchService had to repair display values from
    /// `document_cache`. The combined search query now reads display fields straight
    /// from `document_cache`, so this guards against any regression that reintroduces
    /// stemmed tokens into result rows.
    @Test("Search results show unstemmed header and dateline from document_cache")
    @MainActor
    func searchResultsShowUnstemmedHeaderAndDateline() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSUnstemmedHeader-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let dbURL  = dir.appendingPathComponent("unstemmed.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)

        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: store,
            databaseURL: dbURL,
            volumesDirectory: volDir,
            concurrencyLimit: 1
        )
        let service = SearchService(fts5Store: store, pipeline: pipeline)

        // The header contains words that Porter-stem differently:
        // "Memorandum" → "memorandum", "Conversation" → "convers", "Assistant" → "assist".
        // The dateline has a full proper name and ordinal date that would be mangled.
        let originalHeader   = "Memorandum of Conversation"
        let originalDateline = "Washington, January 20, 1969."

        try writeSearchFixture(
            to: volDir.appendingPathComponent("frus1969-76v01.xml"),
            volumeId: "frus1969-76v01",
            documents: [
                (id: "d1", xml: "<head>\(originalHeader)</head><dateline>\(originalDateline)</dateline><p>Discussed détente policy.</p>")
            ]
        )
        try await pipeline.indexVolume("frus1969-76v01")

        let vm = SearchViewModel(searchService: service)
        vm.keywords = "détente"
        await vm.search()

        let result = try #require(vm.results.first { $0.documentId == "d1" })
        #expect(result.header == originalHeader,
                "header should be the original text from document_cache, not a stemmed FTS5 token")
        #expect(result.dateline == originalDateline,
                "dateline should be the original text from document_cache, not a stemmed FTS5 token")
    }
}

// MARK: - SearchChecklistModeTests

/// Display-time checklist-mode filtering (#189-D) — pure `SearchViewModel` logic over
/// directly-assigned `results` (no indexing).
struct SearchChecklistModeTests {

    /// Builds a minimal `SearchViewModel` backed by an empty store (no indexing) for exercising
    /// the display-time checklist filter over directly-assigned `results`.
    @MainActor
    private func makeChecklistVM() throws -> (vm: SearchViewModel, dir: URL) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSChecklist-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("c.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: store, databaseURL: dbURL, volumesDirectory: volDir,
            concurrencyLimit: 1
        )
        let service = SearchService(fts5Store: store, pipeline: pipeline)
        return (SearchViewModel(searchService: service), dir)
    }

    /// `n` throwaway results in volume `v1`, documents `d1…dn`.
    private func sampleResults(_ n: Int) -> [SearchResult] {
        (1...n).map { SearchResult(documentId: "d\($0)", volumeId: "v1", header: "Doc \($0)", snippet: "", bm25Score: 0) }
    }

    @Test("Checklist mode hides reviewed results and pages over the filtered set")
    @MainActor
    func checklistHidesAndPagesOverFiltered() throws {
        let (vm, dir) = try makeChecklistVM()
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.results = sampleResults(30)

        // Off: 30 results, 2 pages, page 0 shows the first 25.
        #expect(vm.displayedResults.count == 30)
        #expect(vm.totalPages == 2)
        #expect(vm.pagedResults.count == 25)

        // On + mark 6 reviewed: 24 shown, one page, all fit; the reviewed docs are gone.
        vm.setChecklistMode(true)
        for i in 1...6 { vm.markReviewed(volumeId: "v1", documentId: "d\(i)") }
        #expect(vm.displayedResults.count == 24)
        #expect(vm.resultCount == 24)
        #expect(vm.totalPages == 1)
        #expect(vm.pagedResults.count == 24)
        #expect(!vm.pagedResults.contains { $0.documentId == "d1" })
        #expect(!vm.pagedResults.contains { $0.documentId == "d6" })
        // The raw fetch count (used by the cap indicator) is unchanged.
        #expect(vm.results.count == 30)
    }

    @Test("Marking the last page's results reviewed re-clamps the current page")
    @MainActor
    func checklistPaginationClampsWhenPageEmpties() throws {
        let (vm, dir) = try makeChecklistVM()
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.results = sampleResults(30)
        vm.currentPage = 1            // second page: d26…d30
        #expect(vm.pagedResults.map(\.documentId) == ["d26", "d27", "d28", "d29", "d30"])

        vm.setChecklistMode(true)     // resets currentPage to 0 on enable
        #expect(vm.currentPage == 0)
        vm.currentPage = 1            // back to page 2 under checklist (still 2 pages: 30 shown)
        // Mark all of page 2 reviewed → 25 shown, 1 page → the stale page index clamps to 0.
        for i in 26...30 { vm.markReviewed(volumeId: "v1", documentId: "d\(i)") }
        #expect(vm.totalPages == 1)
        #expect(vm.currentPage == 0)
        #expect(vm.pagedResults.count == 25)
        #expect(!vm.pagedResults.contains { $0.documentId == "d26" })
    }

    @Test("Disabling checklist mode restores the full unfiltered result set")
    @MainActor
    func checklistDisableRestoresAll() throws {
        let (vm, dir) = try makeChecklistVM()
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.results = sampleResults(10)
        vm.setChecklistMode(true)
        vm.markReviewed(volumeId: "v1", documentId: "d1")
        vm.readSinceEnabledKeys = [SearchViewModel.reviewedKey(volumeId: "v1", documentId: "d2")]
        #expect(vm.displayedResults.count == 8)

        vm.setChecklistMode(false)
        #expect(vm.displayedResults.count == 10)
        #expect(vm.markedReviewedKeys.isEmpty)
        #expect(vm.readSinceEnabledKeys.isEmpty)
        #expect(vm.checklistEnabledAt == nil)
    }

    @Test("readSinceEnabledKeys and markedReviewedKeys union without double-hiding")
    @MainActor
    func checklistUnionOfReadAndMarked() throws {
        let (vm, dir) = try makeChecklistVM()
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.results = sampleResults(5)
        vm.setChecklistMode(true)
        // d1 is both opened AND marked; d2 only opened; d3 only marked.
        vm.readSinceEnabledKeys = [
            SearchViewModel.reviewedKey(volumeId: "v1", documentId: "d1"),
            SearchViewModel.reviewedKey(volumeId: "v1", documentId: "d2"),
        ]
        vm.markReviewed(volumeId: "v1", documentId: "d1")
        vm.markReviewed(volumeId: "v1", documentId: "d3")
        #expect(vm.displayedResults.map(\.documentId) == ["d4", "d5"])
        #expect(vm.results.count - vm.displayedResults.count == 3)   // d1, d2, d3 — no double count
    }

    @Test("A new search resets checklist reviewed state so a prior query's reviews don't leak")
    @MainActor
    func checklistResetsOnNewSearch() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSChecklistReset-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let dbURL = dir.appendingPathComponent("r.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: store, databaseURL: dbURL, volumesDirectory: volDir,
            concurrencyLimit: 1
        )
        let service = SearchService(fts5Store: store, pipeline: pipeline)
        // Two documents, both containing "alpha" and "beta" so they match either query.
        try writeSearchFixture(
            to: volDir.appendingPathComponent("frus1969-76v01.xml"),
            volumeId: "frus1969-76v01",
            documents: [
                (id: "d1", xml: "<head>One</head><p>alpha beta discussion of policy.</p>"),
                (id: "d2", xml: "<head>Two</head><p>alpha and beta notes on strategy.</p>"),
            ]
        )
        try await pipeline.indexVolume("frus1969-76v01")

        let vm = SearchViewModel(searchService: service)
        vm.keywords = "alpha"
        await vm.search()
        #expect(vm.results.count == 2)

        vm.setChecklistMode(true)
        let anchorA = try #require(vm.checklistEnabledAt)
        let first = vm.results[0]
        vm.markReviewed(volumeId: first.volumeId, documentId: first.documentId)
        #expect(vm.displayedResults.count == 1)   // one hidden under query A

        // A different query whose results include the same documents.
        vm.keywords = "beta"
        await vm.search()
        #expect(vm.results.count == 2)
        #expect(vm.checklistMode)                                // mode persists across searches
        #expect(vm.markedReviewedKeys.isEmpty)                   // marks cleared for the new query
        #expect(vm.readSinceEnabledKeys.isEmpty)
        #expect(vm.checklistEnabledAt != anchorA)                // re-anchored to the new search
        #expect(vm.displayedResults.count == 2)                  // no cross-query hiding leaks in
    }

    // MARK: Mark Page Reviewed, and Undo (#1576 lane 1)

    /// Sixty results are three pages of 25, 25 and 10. Marking page 1 hides `d1`…`d25`; the page
    /// index stays 0, so the rows that follow move up into it.
    @Test("Mark Page Reviewed hides the page and leaves the next one in its place; Undo brings it back")
    @MainActor
    func markPageHidesThePageAndUndoRestoresIt() throws {
        let (vm, dir) = try makeChecklistVM()
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.results = sampleResults(60)
        vm.setChecklistMode(true)
        #expect(!vm.canUndoBulkMark)

        let hidden = vm.markReviewed(vm.pagedResults)

        #expect(hidden == 25)
        #expect(vm.displayedResults.count == 35)
        #expect(vm.currentPage == 0)
        #expect(vm.pagedResults.first?.documentId == "d26")
        #expect(vm.pagedResults.count == 25)
        #expect(vm.canUndoBulkMark)
        #expect(vm.results.count == 60, "the loaded results are untouched; the mark only hides")

        let restored = vm.undoLastBulkMark()

        #expect(restored == 25)
        #expect(vm.displayedResults.count == 60)
        #expect(vm.pagedResults.first?.documentId == "d1")
        #expect(!vm.canUndoBulkMark)
        #expect(vm.markedReviewedKeys.isEmpty)
    }

    @Test("Undo takes back the page mark and leaves a mark made on one row")
    @MainActor
    func undoLeavesAHandMark() throws {
        let (vm, dir) = try makeChecklistVM()
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.results = sampleResults(60)
        vm.setChecklistMode(true)
        vm.markReviewed(volumeId: "v1", documentId: "d3")
        #expect(vm.pagedResults.count == 25)
        #expect(!vm.pagedResults.contains { $0.documentId == "d3" })

        // The page is now d1, d2, d4…d26: twenty-five rows, none of them the hand-marked one.
        #expect(vm.markReviewed(vm.pagedResults) == 25)
        #expect(vm.displayedResults.count == 34)

        #expect(vm.undoLastBulkMark() == 25)
        #expect(vm.displayedResults.count == 59)
        #expect(vm.markedReviewedKeys == [SearchViewModel.reviewedKey(volumeId: "v1", documentId: "d3")])
    }

    /// Marking the last page empties it, and the index must come back inside the pages that are
    /// left, as it does for a hand mark.
    @Test("Marking the last page reviewed re-clamps the page, and Undo keeps the index valid")
    @MainActor
    func markingTheLastPageClamps() throws {
        let (vm, dir) = try makeChecklistVM()
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.results = sampleResults(60)
        vm.setChecklistMode(true)
        vm.currentPage = 2
        #expect(vm.pagedResults.map(\.documentId).first == "d51")

        #expect(vm.markReviewed(vm.pagedResults) == 10)
        #expect(vm.totalPages == 2)
        #expect(vm.currentPage == 0)

        #expect(vm.undoLastBulkMark() == 10)
        #expect(vm.totalPages == 3)
        #expect(vm.displayedResults.count == 60)
    }

    @Test("Turning Checklist Mode off, or on again, leaves nothing to undo")
    @MainActor
    func modeChangeClearsTheUndo() throws {
        let (vm, dir) = try makeChecklistVM()
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.results = sampleResults(30)
        vm.setChecklistMode(true)
        vm.markReviewed(vm.pagedResults)
        #expect(vm.canUndoBulkMark)

        vm.setChecklistMode(false)
        #expect(!vm.canUndoBulkMark)
        #expect(vm.checklistAnchor == nil)
        #expect(vm.undoLastBulkMark() == 0)
        #expect(vm.displayedResults.count == 30)

        vm.setChecklistMode(true)
        #expect(!vm.canUndoBulkMark)
        #expect(vm.checklistAnchor != nil)
    }

    /// A marked page outlives a re-run of its search, and the re-run may load fewer of its results.
    /// Sixty results, page 1 marked; then the list is the ten a narrower filter left, of which
    /// `d21`…`d25` were on the marked page. Undo brings back five rows, and says five.
    @Test("Undo reports the rows that came back, which a re-run can make fewer than the mark hid")
    @MainActor
    func undoCountsTheRowsThatComeBack() throws {
        let (vm, dir) = try makeChecklistVM()
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.results = sampleResults(60)
        vm.setChecklistMode(true)
        #expect(vm.markReviewed(vm.pagedResults) == 25)

        vm.results = Array(sampleResults(30).suffix(10))        // d21…d30
        #expect(vm.displayedResults.map(\.documentId) == ["d26", "d27", "d28", "d29", "d30"])
        #expect(vm.canUndoBulkMark)

        #expect(vm.undoLastBulkMark() == 5, "five of the marked page are in this list; twenty are not")
        #expect(vm.displayedResults.count == 10)
        #expect(vm.markedReviewedKeys.isEmpty, "the whole mark is taken back, whatever the list holds of it")
    }

    /// The same, with none of the marked page in the list: pressing Undo would change nothing on
    /// screen, so it is not offered. The mark stands, and is offered again when its rows are back.
    @Test("Undo is not offered while none of the marked page is in the list")
    @MainActor
    func undoIsNotOfferedWithNothingToBringBack() throws {
        let (vm, dir) = try makeChecklistVM()
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.results = sampleResults(60)
        vm.setChecklistMode(true)
        vm.markReviewed(vm.pagedResults)

        vm.results = Array(sampleResults(60).suffix(10))        // d51…d60: none of d1…d25
        #expect(!vm.canUndoBulkMark)
        #expect(vm.markedReviewedKeys.count == 25, "the mark is kept")

        vm.results = sampleResults(60)
        #expect(vm.canUndoBulkMark, "and can be undone once its rows are in the list again")
        #expect(vm.undoLastBulkMark() == 25)
    }

    /// `d2` and `d3` are opened after the page is marked, which hides them whatever their mark.
    @Test("A marked result opened since stays hidden after Undo, and is not counted as back")
    @MainActor
    func undoDoesNotCountWhatAnOpeningStillHides() throws {
        let (vm, dir) = try makeChecklistVM()
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.results = sampleResults(60)
        vm.setChecklistMode(true)
        vm.markReviewed(vm.pagedResults)
        vm.readSinceEnabledKeys = [SearchViewModel.reviewedKey(volumeId: "v1", documentId: "d2"),
                                   SearchViewModel.reviewedKey(volumeId: "v1", documentId: "d3")]

        #expect(vm.undoLastBulkMark() == 23)
        #expect(vm.displayedResults.count == 58)
    }

    /// A page mark answers with the rows that left the list. A result of the page that an opening
    /// already hid cannot be on the page, so this is the page's rows; the test hands the function
    /// such a result directly to pin the count's meaning.
    @Test("Mark Page Reviewed reports the rows that left the list")
    @MainActor
    func markCountsTheRowsThatLeft() throws {
        let (vm, dir) = try makeChecklistVM()
        defer { try? FileManager.default.removeItem(at: dir) }
        let all = sampleResults(4)
        vm.results = all
        vm.setChecklistMode(true)
        vm.readSinceEnabledKeys = [SearchViewModel.reviewedKey(volumeId: "v1", documentId: "d4")]
        #expect(vm.displayedResults.count == 3)

        #expect(vm.markReviewed(all) == 3, "d4 was hidden already, so three rows left the list")
        #expect(vm.displayedResults.isEmpty)
    }

    /// The result list is identified by this counter with the page index, so it stands at its top
    /// after a page is marked or brought back. A mark on one row must leave it where it is.
    @Test("A bulk mark and its undo count as a change of page; a mark on one row does not")
    @MainActor
    func bulkMarksMoveTheListGeneration() throws {
        let (vm, dir) = try makeChecklistVM()
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.results = sampleResults(60)
        vm.setChecklistMode(true)
        let start = vm.bulkMarkGeneration

        vm.markReviewed(volumeId: "v1", documentId: "d1")
        #expect(vm.bulkMarkGeneration == start, "a hand mark leaves the reader in mid-list")

        vm.markReviewed(vm.pagedResults)
        #expect(vm.bulkMarkGeneration == start + 1)

        vm.markReviewed([SearchResult]())
        #expect(vm.bulkMarkGeneration == start + 1, "a bulk mark that hid nothing changed no row")

        vm.undoLastBulkMark()
        #expect(vm.bulkMarkGeneration == start + 2)

        vm.undoLastBulkMark()
        #expect(vm.bulkMarkGeneration == start + 2, "an undo with nothing to bring back changed no row")
    }

    /// A view model over an index of two documents that both hold "alpha" and "beta".
    @MainActor
    private func makeIndexedChecklistVM() async throws -> (vm: SearchViewModel, dir: URL) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSChecklistSame-\(UUID().uuidString)", isDirectory: true)
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("s.sqlite")
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: store, databaseURL: dbURL, volumesDirectory: volDir,
            concurrencyLimit: 1
        )
        try writeSearchFixture(
            to: volDir.appendingPathComponent("frus1969-76v01.xml"),
            volumeId: "frus1969-76v01",
            documents: [
                (id: "d1", xml: "<head>One</head><p>alpha beta discussion of policy.</p>"),
                (id: "d2", xml: "<head>Two</head><p>alpha and beta notes on strategy.</p>"),
            ]
        )
        try await pipeline.indexVolume("frus1969-76v01")
        return (SearchViewModel(searchService: SearchService(fts5Store: store, pipeline: pipeline)), dir)
    }

    /// The owner's decision 4: on iPhone and iPad a re-run of the same search keeps the marks, as
    /// on the Mac. Until #1576 every completed search cleared them, so a tap on a tag chip, which
    /// re-runs the search on screen, undid every mark.
    @Test("A re-run of the same search keeps the marks, the undo and the anchor time")
    @MainActor
    func sameSearchRerunKeepsTheMarks() async throws {
        let (vm, dir) = try await makeIndexedChecklistVM()
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.keywords = "alpha"
        await vm.search()
        try #require(vm.results.count == 2)
        vm.setChecklistMode(true)
        let anchorTime = try #require(vm.checklistEnabledAt)
        let opened = SearchViewModel.reviewedKey(volumeId: "frus1969-76v01", documentId: "d2")
        vm.readSinceEnabledKeys = [opened]
        #expect(vm.markReviewed(vm.pagedResults) == 1)
        #expect(vm.displayedResults.isEmpty)

        // The same words again, as a tag-chip tap or a facet runs them.
        await vm.search()
        #expect(vm.results.count == 2)
        #expect(vm.displayedResults.isEmpty, "the marks must survive a re-run of the same search")
        #expect(vm.canUndoBulkMark, "and so must the undo")
        #expect(vm.readSinceEnabledKeys == [opened], "and the documents opened since the mode came on")
        #expect(vm.checklistEnabledAt == anchorTime, "the anchor time is not moved by a re-run")

        // The same words under a changed filter: still the same search.
        vm.includeFrontMatter = false
        await vm.search()
        #expect(vm.searchError == nil)
        #expect(vm.results.count == 2, "the re-run loaded both documents, so an empty list is the marks' doing")
        #expect(vm.displayedResults.isEmpty)
        #expect(vm.checklistEnabledAt == anchorTime)

        // Other words: a new checklist, with nothing to undo.
        vm.keywords = "beta"
        await vm.search()
        #expect(vm.markedReviewedKeys.isEmpty)
        #expect(vm.readSinceEnabledKeys.isEmpty)
        #expect(!vm.canUndoBulkMark)
        #expect(vm.checklistEnabledAt != anchorTime)
        #expect(vm.displayedResults.count == 2)
    }

    /// The other half of decision 4. A browse has no words, so "the same query" cannot tell one
    /// person's mentions from another's: marks made in the first hid documents in the second.
    @Test("A browse of another person is another search: its marks are cleared")
    @MainActor
    func anotherPersonsBrowseClearsTheMarks() async throws {
        let (vm, dir) = try await makeIndexedChecklistVM()
        defer { try? FileManager.default.removeItem(at: dir) }
        let mark = SearchViewModel.reviewedKey(volumeId: "frus1969-76v01", documentId: "d1")

        vm.personRefText = "p_KHA1"
        await vm.search()
        #expect(vm.searchError == nil, "precondition: a browse with no words runs")
        vm.setChecklistMode(true)
        let anchorTime = try #require(vm.checklistEnabledAt)
        vm.markReviewed(volumeId: "frus1969-76v01", documentId: "d1")

        // The same person under a changed filter: the same browse.
        vm.includeFrontMatter = false
        await vm.search()
        #expect(vm.searchError == nil, "the re-run completed, so the marks were kept by a search that settled")
        #expect(vm.markedReviewedKeys == [mark])
        #expect(vm.checklistEnabledAt == anchorTime)

        // Another person: another browse.
        vm.personRefText = "p_RWP1"
        await vm.search()
        #expect(vm.searchError == nil)
        #expect(vm.markedReviewedKeys.isEmpty, "marks made in one person's mentions leaked into another's")
        #expect(vm.checklistEnabledAt != anchorTime)
    }

    /// On iPhone and iPad a Filters field can be edited without a run. The rows on screen are
    /// then still the first person's, and marks made in them belong to that browse: the mode
    /// must anchor to the search that ran, not to the field as it stands when it is turned on.
    @Test("Checklist Mode turned on after a filter was edited and not run anchors to the search that ran")
    @MainActor
    func modeAnchorsToTheSearchThatRanNotTheEditedFilter() async throws {
        let (vm, dir) = try await makeIndexedChecklistVM()
        defer { try? FileManager.default.removeItem(at: dir) }

        vm.personRefText = "p_KHA1"
        await vm.search()
        #expect(vm.searchError == nil, "precondition: a browse with no words runs")
        let ran = try #require(ChecklistAnchor(query: "", parameters: vm.searchParameters).browse)

        // The field is edited, and the search is not run.
        vm.personRefText = "p_RWP1"
        vm.setChecklistMode(true)
        #expect(vm.checklistAnchor?.browse == ran, "the anchor is the browse whose rows are on screen")
        vm.markReviewed(volumeId: "frus1969-76v01", documentId: "d1")

        // Now it runs: another person's mentions, and the mark was made in the first's list.
        await vm.search()
        #expect(vm.searchError == nil)
        #expect(vm.markedReviewedKeys.isEmpty, "a mark made in one person's list hid a document in another's")
    }

    /// The Meaning path settles the checklist by the same rule, with the question as its words.
    @Test("In Meaning mode the same question keeps the marks and another question clears them")
    @MainActor
    func meaningSearchSettlesTheChecklist() async throws {
        let (vm, dir) = try makeChecklistVM()
        defer { try? FileManager.default.removeItem(at: dir) }
        vm.semanticBackend = ChecklistMeaningStub()
        vm.searchMode = .meaning
        vm.keywords = "why did the talks fail"
        await vm.search()
        try #require(vm.results.count == 3)
        vm.setChecklistMode(true)
        let anchorTime = try #require(vm.checklistEnabledAt)
        #expect(vm.markReviewed(vm.pagedResults) == 3)

        await vm.search()
        #expect(vm.displayedResults.isEmpty, "the same question is the same search")
        #expect(vm.canUndoBulkMark)
        #expect(vm.checklistEnabledAt == anchorTime)

        vm.keywords = "who opposed the treaty"
        await vm.search()
        #expect(vm.displayedResults.count == 3, "another question is another search")
        #expect(!vm.canUndoBulkMark)
        #expect(vm.checklistEnabledAt != anchorTime)
    }
}

/// A Meaning engine that answers every question with the same three rows, so a view-model test
/// can run the Meaning path with no model and no vectors.
@MainActor
private struct ChecklistMeaningStub: MeaningSearchRunning {
    func run(query: String, parameters: SearchParameters) async throws -> SemanticSearchBackend.Outcome {
        SemanticSearchBackend.Outcome(
            results: (1...3).map {
                SearchResult(documentId: "d\($0)", volumeId: "v1", header: "Doc \($0)", snippet: "",
                             bm25Score: -0.5, semanticScore: 0.5)
            },
            beyondLibrary: [],
            disclosure: SemanticSearchBackend.Disclosure(
                unscoredCandidates: 0, unscoredVolumes: 0, downloadingVolumes: 0,
                filtersApplied: false, filteredOut: 0, beyondUncheckedByFilters: false))
    }
}

#if os(macOS)

// MARK: - MacSearchViewModelTests

/// Tests for the submit-only search contract introduced in Session 129.
///
/// `MacSearchViewModel` must never fire a search while the user is merely typing.
/// A search fires only when `submitSearch()` is called (bound to `.onSubmit` / Return),
/// which commits `queryText` to `submittedQuery`. `searchTrigger` derives exclusively
/// from `submittedQuery` and `parametersVersion`.
///
/// The unit target runs on iOS and compiles none of this. It runs on a Mac, by hand.
///
/// Version history:
///   1.0 — Session 129: initial tests for submit-only constraint
///   1.1 — 2026-12-31 (row L199): Return on the words already searched searches them again
@MainActor
struct MacSearchViewModelTests {

    // MARK: - SubmitOnlyTest

    @Test("SubmitOnlyTest: typing in queryText does not change searchTrigger")
    func queryTextDoesNotChangeTrigger() {
        let vm = MacSearchViewModel()
        let triggerBefore = vm.searchTrigger
        vm.queryText = "détente"
        #expect(vm.searchTrigger == triggerBefore,
                "searchTrigger must not change when queryText is typed — only submitSearch() should trigger a search")
    }

    @Test("SubmitOnlyTest: submitSearch() commits queryText to submittedQuery and changes searchTrigger")
    func submitSearchUpdatesTrigger() {
        let vm = MacSearchViewModel()
        let triggerBefore = vm.searchTrigger
        vm.queryText = "détente"
        vm.submitSearch()
        #expect(vm.submittedQuery == "détente",
                "submitSearch must commit queryText to submittedQuery")
        #expect(vm.searchTrigger != triggerBefore,
                "searchTrigger must change after submitSearch() so .task(id:) fires a search")
    }

    /// The macOS half of #1306's follow-up. This view model applies the scope through its
    /// `scopeNotes`/`scopeSummaries` didSets rather than by direct assignment, so the two flags
    /// have to be checked here as well as on iOS — one receiver could apply them and the other not.
    @Test("applyParameters carries a narrowed search scope onto the Mac view model")
    func applyParametersCarriesScopeOnMac() {
        let vm = MacSearchViewModel()
        vm.scopeSummaries = true
        vm.scopeNotes = true
        vm.applyParameters(SearchParameters(keywords: "d\u{00E9}tente",
                                            includeSummaries: false, includeNotes: false))
        #expect(vm.scopeSummaries == false, """
            The hand-off's narrowed scope did not reach the Mac view model, so Search still reads \
            the reader's own summaries and the chart's count cannot match it.
            """)
        #expect(vm.scopeNotes == false)
    }

    @Test("SubmitOnlyTest: submittedQuery is still empty after typing but before submit")
    func submittedQueryRemainsEmptyBeforeSubmit() {
        let vm = MacSearchViewModel()
        vm.queryText = "kennedy"
        #expect(vm.submittedQuery.isEmpty,
                "submittedQuery must stay empty until submitSearch() is explicitly called")
    }

    @Test("SubmitOnlyTest: scope toggle after submit re-fires search against submitted query")
    func scopeToggleAfterSubmitRetriggersSearch() {
        let vm = MacSearchViewModel()
        vm.queryText = "détente"
        vm.submitSearch()
        let triggerAfterSubmit = vm.searchTrigger
        vm.scopeNotes = false
        #expect(vm.searchTrigger != triggerAfterSubmit,
                "Scope toggle should change searchTrigger when a query has already been submitted")
    }

    /// The window's task runs when its trigger changes, and submitting the words already submitted changed nothing, so Return
    /// did nothing (row L199).
    @Test("SubmitOnlyTest: Return on the words already searched searches them again, each time")
    func returnOnTheSameWordsSearchesAgain() {
        let vm = MacSearchViewModel()
        vm.queryText = "détente"
        var triggers: Set<String> = [vm.searchTrigger]
        for _ in 0..<3 {
            vm.submitSearch()
            triggers.insert(vm.searchTrigger)
        }
        #expect(triggers.count == 4, "a Return left the search trigger as it was: \(triggers.sorted())")
        #expect(vm.submittedQuery == "détente")
    }

    /// A field sends Return again for as long as the key is held, and one search can take a minute.
    @Test("SubmitOnlyTest: Return on words whose search is under way leaves it alone, and other words replace it")
    func returnLeavesASearchUnderWayAlone() {
        let vm = MacSearchViewModel()
        vm.queryText = "=government"
        vm.submitSearch()
        vm.isSearching = true
        let underWay = vm.searchTrigger
        for _ in 0..<3 { vm.submitSearch() }
        #expect(vm.searchTrigger == underWay, "the search is sent back to its beginning")
        vm.queryText = "treaty"
        vm.submitSearch()
        #expect(vm.searchTrigger != underWay, "the reader's new words wait for the old ones' search")
    }

    /// *Search Error* says to try again, and has no button for it.
    @Test("Return under Search Error runs the search again, and one that can read the index takes the error away")
    func returnUnderSearchErrorTriesAgain() async throws {
        let (service, dir) = try await makeAlphaBetaService()
        defer { try? FileManager.default.removeItem(at: dir) }
        let damaged = dir.appendingPathComponent("damaged.sqlite")
        try DamagedIndexFile.make(from: dir.appendingPathComponent("r.sqlite"), at: damaged, ruining: "document_cache",
                                  withItsIndexes: true)
        let store = try FTS5Store(readingDatabaseAt: damaged)
        let unread = SearchService(fts5Store: store, pipeline: try IndexingPipeline(readingIndexAt: damaged, fts5Store: store,
                                                                                    resources: .none))
        let vm = MacSearchViewModel()
        vm.queryText = "alpha"
        vm.submitSearch()
        await vm.performSearch(service: unread)
        #expect(vm.searchError != nil && vm.results.isEmpty && !vm.isSearching, "precondition: the index can't be searched")

        let failed = vm.searchTrigger
        vm.submitSearch()
        try #require(vm.searchTrigger != failed, "Return leaves the window on Search Error")
        await vm.performSearch(service: service)
        #expect(vm.searchError == nil && vm.results.count == 2)
    }

    // MARK: - ApplyParametersTest

    @Test("ApplyParametersTest: applyParameters sets both queryText and submittedQuery")
    func applyParametersSetsSubmittedQuery() {
        let vm = MacSearchViewModel()
        let params = SearchParameters(keywords: "détente")
        vm.applyParameters(params)
        #expect(vm.queryText == "détente",
                "applyParameters must populate the text field")
        #expect(vm.submittedQuery == "détente",
                "applyParameters must set submittedQuery so the programmatic search fires immediately")
    }

    // MARK: - A saved search's own set (row L195, the owner's answer 1037)

    /// The window has no filter view model until Filters is first opened, and holds what a search came with until then.
    @Test("A saved search opens inside the set it was saved in and leaves out what it left out, before Filters is first opened and after")
    func aSavedSearchOpensInsideItsSet() throws {
        let corpus = NamedDocumentSet(record: ReaderSetRecord(kind: .workingCorpus, id: UUID()), name: "Berlin airlift", documentKeys: ["v1/d1", "v1/d2"])
        let leftOut = ProjectDocumentsLeftOut(documentKeys: ["v1/d2"], asOf: .now)
        // The saved search's own lists are longer: a document that isn't indexed here is among them.
        let saved = SearchParameters(keywords: "withdraw", documentIds: ["v1/d1", "v1/d2", "v9/d1"], excludeDocumentIds: ["v1/d2"])
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("FRUSMacSet-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("t.sqlite")
        let store = try FTS5Store(databaseURL: url)
        let service = SearchService(fts5Store: store, pipeline: try IndexingPipeline(
            fts5Store: store, databaseURL: url, volumesDirectory: dir, concurrencyLimit: 1))

        for hasOpenedFilters in [false, true] {
            let vm = MacSearchViewModel()
            if hasOpenedFilters { vm.syncToFilterVM(searchService: service) }
            let before = vm.searchTrigger
            vm.applyParameters(saved, savedSearch: UUID(), inside: corpus, leavingOut: leftOut)
            #expect(vm.appliedSet == corpus && vm.leftOut == leftOut && vm.searchTrigger != before)
            #expect(vm.parameters.documentIds == corpus.documentKeys && vm.parameters.excludeDocumentIds == ["v1/d2"])
            // Opening Filters loses neither.
            vm.syncToFilterVM(searchService: service)
            #expect(vm.appliedSet == corpus && vm.leftOut == leftOut && vm.filterVM?.leftOut == leftOut)

            // Each line's ✕ takes off its own.
            vm.applyParameters(saved, savedSearch: UUID(), inside: corpus, leavingOut: leftOut)
            vm.includeLeftOut()
            #expect(vm.leftOut == nil && vm.parameters.excludeDocumentIds == nil && vm.parameters.documentIds == corpus.documentKeys)
            vm.applyParameters(saved, savedSearch: UUID(), inside: corpus, leavingOut: leftOut)
            vm.leaveAppliedSet()
            #expect(vm.appliedSet == nil && vm.parameters.documentIds == nil && vm.parameters.excludeDocumentIds == ["v1/d2"])
            // The next search handed over ends what's left.
            vm.applyHandoff(SearchParameters(keywords: "coal"))
            #expect(vm.leftOut == nil && vm.parameters.excludeDocumentIds == nil)
        }

        // A project's scope chosen in Filters takes the place of what's left out.
        let vm = MacSearchViewModel()
        vm.syncToFilterVM(searchService: service)
        vm.applyParameters(saved, savedSearch: UUID(), inside: nil, leavingOut: leftOut)
        vm.filterVM?.projectEngagedDocumentKeys = ["v1/d1"]
        vm.filterVM?.projectScope = .history
        vm.applyProjectScope()
        #expect(vm.leftOut == nil && vm.parameters.excludeDocumentIds == nil && vm.parameters.documentIds == ["v1/d1"])
    }

    /// The same before Filters is first opened, with no index at all: the ✕ of one line leaves the other's gate standing.
    @Test("Before Filters is first opened, putting a project's documents back leaves the search inside its set")
    func theGatesBeforeFilters() {
        let vm = MacSearchViewModel()
        let set = NamedDocumentSet.savedWithASearch(["v1/d1", "v1/d2"])
        vm.applyParameters(SearchParameters(keywords: "withdraw"), savedSearch: UUID(), inside: set,
                           leavingOut: ProjectDocumentsLeftOut(documentKeys: ["v1/d2"], asOf: nil))
        #expect(vm.appliedSetAlone == set)
        vm.includeLeftOut()
        #expect(vm.filterVM == nil && vm.appliedSet == set && vm.parameters.documentIds == set.documentKeys && vm.parameters.excludeDocumentIds == nil)
    }

    // MARK: - Checklist Mode parity (#189-D)

    /// Builds `n` throwaway results (d1…dn, volume "v1") for exercising the checklist
    /// filtering/pagination math without a live index.
    private func sampleResults(_ n: Int) -> [SearchResult] {
        (1...n).map { SearchResult(documentId: "d\($0)", volumeId: "v1", header: "Doc \($0)", snippet: "", bm25Score: 0) }
    }

    @Test("Checklist mode hides reviewed results from displayedResults without double-counting")
    func checklistFiltersDisplayedResults() {
        let vm = MacSearchViewModel()
        vm.results = sampleResults(5)
        vm.setChecklistMode(true)
        // d1 is both opened AND marked; d2 only opened; d3 only marked.
        vm.readSinceEnabledKeys = [
            MacSearchViewModel.reviewedKey(volumeId: "v1", documentId: "d1"),
            MacSearchViewModel.reviewedKey(volumeId: "v1", documentId: "d2"),
        ]
        vm.markReviewed(volumeId: "v1", documentId: "d1")
        vm.markReviewed(volumeId: "v1", documentId: "d3")
        #expect(vm.displayedResults.map(\.documentId) == ["d4", "d5"])
        #expect(vm.results.count - vm.displayedResults.count == 3)   // d1,d2,d3 — union, no double count
    }

    @Test("Disabling checklist mode restores the full unfiltered result set")
    func checklistDisableRestoresAll() {
        let vm = MacSearchViewModel()
        vm.results = sampleResults(10)
        vm.setChecklistMode(true)
        vm.markReviewed(volumeId: "v1", documentId: "d1")
        vm.readSinceEnabledKeys = [MacSearchViewModel.reviewedKey(volumeId: "v1", documentId: "d2")]
        #expect(vm.displayedResults.count == 8)

        vm.setChecklistMode(false)
        #expect(vm.displayedResults.count == 10)
        #expect(vm.markedReviewedKeys.isEmpty)
        #expect(vm.readSinceEnabledKeys.isEmpty)
        #expect(vm.checklistEnabledAt == nil)
    }

    @Test("Marking the last page's results reviewed re-clamps the current page")
    func checklistPaginationClampsWhenPageEmpties() {
        let vm = MacSearchViewModel()
        vm.results = sampleResults(30)          // pageSize 20 → 2 pages
        vm.currentPage = 1                       // page 2: d21…d30
        #expect(vm.pagedResults.map(\.documentId) == (21...30).map { "d\($0)" })

        vm.setChecklistMode(true)                // resets currentPage to 0 on enable
        #expect(vm.currentPage == 0)
        vm.currentPage = 1                       // back to page 2 (still 2 pages: 30 shown)
        // Mark all of page 2 reviewed → 20 shown, 1 page → the stale page index clamps to 0.
        for i in 21...30 { vm.markReviewed(volumeId: "v1", documentId: "d\(i)") }
        #expect(vm.totalPages == 1)
        #expect(vm.currentPage == 0)
        #expect(vm.pagedResults.count == 20)
        #expect(!vm.pagedResults.contains { $0.documentId == "d21" })
    }

    /// Builds a `SearchService` over a one-volume index (d1/d2, both matching "alpha" and
    /// "beta") for exercising the query-change vs filter-rerun re-anchor contract. Returns the
    /// temp dir so the caller can remove it.
    private func makeAlphaBetaService() async throws -> (service: SearchService, dir: URL) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSMacChecklist-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("r.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: store, databaseURL: dbURL, volumesDirectory: volDir,
            concurrencyLimit: 1
        )
        let service = SearchService(fts5Store: store, pipeline: pipeline)
        try writeSearchFixture(
            to: volDir.appendingPathComponent("frus1969-76v01.xml"),
            volumeId: "frus1969-76v01",
            documents: [
                (id: "d1", xml: "<head>One</head><p>alpha beta discussion of policy.</p>"),
                (id: "d2", xml: "<head>Two</head><p>alpha and beta notes on strategy.</p>"),
            ]
        )
        try await pipeline.indexVolume("frus1969-76v01")
        return (service, dir)
    }

    @Test("A new *query* re-anchors checklist state so a prior query's reviews don't leak")
    func checklistReAnchorsOnNewSearch() async throws {
        let (service, dir) = try await makeAlphaBetaService()
        defer { try? FileManager.default.removeItem(at: dir) }

        let vm = MacSearchViewModel()
        vm.queryText = "alpha"
        vm.submitSearch()
        await vm.performSearch(service: service)
        #expect(vm.results.count == 2)

        vm.setChecklistMode(true)
        let anchorA = try #require(vm.checklistEnabledAt)
        let first = vm.results[0]
        vm.markReviewed(volumeId: first.volumeId, documentId: first.documentId)
        #expect(vm.displayedResults.count == 1)   // one hidden under query A

        // A genuinely new query re-runs performSearch past its guards, re-anchoring.
        vm.queryText = "beta"
        vm.submitSearch()
        await vm.performSearch(service: service)
        #expect(vm.results.count == 2)
        #expect(vm.checklistMode)                                // mode persists across searches
        #expect(vm.markedReviewedKeys.isEmpty)                   // marks cleared for the new query
        #expect(vm.readSinceEnabledKeys.isEmpty)
        #expect(vm.checklistEnabledAt != anchorA)                // re-anchored to the new search
        #expect(vm.displayedResults.count == 2)                  // no cross-query hiding leaks in
    }

    @Test("A filter re-run of the SAME query preserves checklist reviewed marks")
    func checklistSurvivesFilterRerun() async throws {
        // Regression guard for the parity-review finding: macOS `performSearch` re-runs on every
        // filter/scope change (parametersVersion → searchTrigger), so the re-anchor must be gated
        // on the query actually changing — a filter re-run of the same query must NOT wipe marks.
        let (service, dir) = try await makeAlphaBetaService()
        defer { try? FileManager.default.removeItem(at: dir) }

        let vm = MacSearchViewModel()
        vm.queryText = "alpha"
        vm.submitSearch()
        await vm.performSearch(service: service)
        #expect(vm.results.count == 2)

        vm.setChecklistMode(true)
        let anchor = try #require(vm.checklistEnabledAt)
        let first = vm.results[0]
        let key = MacSearchViewModel.reviewedKey(volumeId: first.volumeId, documentId: first.documentId)
        vm.markReviewed(volumeId: first.volumeId, documentId: first.documentId)
        #expect(vm.displayedResults.count == 1)

        // A filter re-run: same submitted query, but parametersVersion bumps and performSearch
        // re-fires. Reviewed marks and the anchor must survive.
        vm.scopeSummaries = false
        await vm.performSearch(service: service)
        #expect(vm.checklistMode)
        #expect(vm.checklistEnabledAt == anchor)                 // anchor NOT moved by a filter re-run
        #expect(vm.markedReviewedKeys.contains(key))             // mark preserved
        #expect(vm.displayedResults.count == 1)                  // still hidden
    }

    // MARK: - Live user-tag filter (188-D parity, #212)

    @Test("MacSearchViewModel round-trips user tags through the shared filter VM (#212)")
    func macUserTagFilterRoundTrip() async throws {
        let (service, dir) = try await makeAlphaBetaService()
        defer { try? FileManager.default.removeItem(at: dir) }

        let tagA = UserTag(name: "Backchannel")
        let tagB = UserTag(name: "Détente")

        let vm = MacSearchViewModel()
        // An incoming filter carrying tagA must open the popover with tagA pre-checked.
        vm.parameters.userTagIds = [tagA.id.uuidString]
        vm.syncToFilterVM(searchService: service, userTags: [tagA, tagB])

        // Feed step: both tags available so the shared userTagsSection renders on macOS.
        #expect(vm.filterVM?.availableUserTags.count == 2)
        // Round-trip in: the active selection is reconstructed from parameters.
        #expect(vm.filterVM?.selectedUserTagIds == [tagA.id])

        // Toggle tagB on and apply.
        let versionBefore = vm.parametersVersion
        vm.filterVM?.selectedUserTagIds.insert(tagB.id)
        vm.applyAdvancedFilters()

        // Round-trip out: the selection is written back to parameters and a re-search fires.
        #expect(Set(vm.parameters.userTagIds) == Set([tagA.id.uuidString, tagB.id.uuidString]))
        #expect(vm.parametersVersion > versionBefore)

        // Clearing the selection removes the filter on the next apply.
        vm.filterVM?.selectedUserTagIds.removeAll()
        vm.applyAdvancedFilters()
        #expect(vm.parameters.userTagIds.isEmpty)
    }
}

#endif // os(macOS)

// MARK: - SearchDefaultsWiringTests

/// Verifies the Settings "Search Defaults" pane is actually consumed — the
/// `frus.search.*` keys were written by the pane but never read until
/// Session 2026-06-10 wired them into the search view models.
@MainActor
struct SearchDefaultsWiringTests {

    /// Builds a minimal SearchService for view-model construction.
    private func makeService(dir: URL) throws -> SearchService {
        let dbURL = dir.appendingPathComponent("defaults-test.sqlite")
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: store,
            databaseURL: dbURL,
            volumesDirectory: dir,
            concurrencyLimit: 1
        )
        return SearchService(fts5Store: store, pipeline: pipeline)
    }

    /// #1306 follow-up: the Corpus Analytics hand-off is the one place the app invites a reader to
    /// compare a chart's count against Search's, so it sends the two scope flags OFF. This is the
    /// receiving half — that `applyParameters` APPLIES them rather than keeping the view model's
    /// own scope, which is what makes two added arguments at the emitting end sufficient.
    ///
    /// It lives here rather than beside `applyParametersPopulatesFields` because that one sits in
    /// `PersonFilterTests`, and a scope guard buried in a person-filter suite is a guard nobody
    /// runs when they change scope.
    @Test("applyParameters carries a narrowed search scope onto the view model")
    func applyParametersCarriesScope() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSSearchScope-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let vm = SearchViewModel(searchService: try makeService(dir: dir))
        vm.includeSummaries = true
        vm.includeNotes = true
        vm.applyParameters(SearchParameters(keywords: "d\u{00E9}tente",
                                            includeSummaries: false, includeNotes: false))

        #expect(vm.includeSummaries == false, """
            The hand-off's narrowed scope did not reach the view model, so Search still reads the \
            reader's own summaries and the chart's count cannot match it.
            """)
        #expect(vm.includeNotes == false)
        #expect(vm.searchParameters.includeSummaries == false)
        #expect(vm.searchParameters.includeNotes == false)
    }

    @Test("SearchViewModel seeds scope and type filter from SearchDefaults and resets to them")
    func viewModelSeedsFromDefaults() async throws {
        let defaults = UserDefaults.standard
        let savedScope = defaults.object(forKey: SearchDefaults.scopeSummariesKey)
        let savedType  = defaults.object(forKey: SearchDefaults.typeFilterKey)
        defer {
            defaults.set(savedScope, forKey: SearchDefaults.scopeSummariesKey)
            defaults.set(savedType, forKey: SearchDefaults.typeFilterKey)
        }
        defaults.set(false, forKey: SearchDefaults.scopeSummariesKey)
        defaults.set("documentsOnly", forKey: SearchDefaults.typeFilterKey)

        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSSearchDefaults-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let vm = SearchViewModel(searchService: try makeService(dir: dir))
        #expect(vm.includeSummaries == false,
                "scope toggles must seed from the persisted Search Defaults")
        #expect(vm.includeDocumentText == true)
        #expect(vm.documentTypeFilter == .documentsOnly)

        // A per-session override followed by Clear Filters returns to the
        // configured defaults, not the hardcoded ones.
        vm.includeSummaries = true
        vm.documentTypeFilter = .all
        vm.clearFilters()
        #expect(vm.includeSummaries == false)
        #expect(vm.documentTypeFilter == .documentsOnly)
    }

    @Test("advancedFilterSignature changes on applied filter edits, ignores legacy fields")
    func advancedFilterSignatureTracksAppliedFields() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSSearchSig-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let vm = SearchViewModel(searchService: try makeService(dir: dir))

        // Stable across repeated reads with no edits.
        let base = vm.advancedFilterSignature
        #expect(vm.advancedFilterSignature == base)

        // Every field applyAdvancedFilters() copies must perturb the signature —
        // this is what makes the macOS live filter popover (UI audit C4) apply edits.
        vm.documentTypeFilter = .editorialNotesOnly
        let afterType = vm.advancedFilterSignature
        #expect(afterType != base)

        vm.selectedSubseriesIds.insert("1969-76")
        let afterScope = vm.advancedFilterSignature
        #expect(afterScope != afterType)

        vm.dateRangeEnabled = true
        let afterDate = vm.advancedFilterSignature
        #expect(afterDate != afterScope)

        vm.personRefText = "p_N1"
        let afterPerson = vm.advancedFilterSignature
        #expect(afterPerson != afterDate)

        // User-tag selection (188-D / #212) must perturb the signature so the macOS live
        // popover re-applies a tag toggle, and it must be order-independent (sorted) so set
        // iteration order can't cause a spurious re-search.
        let idA = UUID(), idB = UUID()
        vm.selectedUserTagIds = [idA]
        let afterTagA = vm.advancedFilterSignature
        #expect(afterTagA != afterPerson)
        vm.selectedUserTagIds = [idA, idB]
        let afterTagAB = vm.advancedFilterSignature
        #expect(afterTagAB != afterTagA)
        vm.selectedUserTagIds = [idB, idA]  // same set, different insertion order
        #expect(vm.advancedFilterSignature == afterTagAB)

        // Legacy non-editable fields are deliberately excluded (cannot change while
        // the popover is open; excluding them avoids spurious re-searches).
        vm.phrase = "détente"
        vm.excludedTermsText = "telegram"
        #expect(vm.advancedFilterSignature == afterTagAB)
    }
}

// MARK: - FilterVolumeListReloadTests

/// The two checks #1647 asked for before it closes, now that #1676 reads Filters' volume list when the Search tab
/// appears, when the panel opens and whenever the indexed set changes. Both passed on the code #1676 left, so these
/// are guards and not fixes: they drive the view model's own calls, `loadAvailableVolumes(allEntries:indexedIds:)` and
/// `applyParameters(_:)`, which `SearchView.reloadAvailableVolumes()` and the tab's first task make.
///
/// Version history:
///   1.0 — #1647: initial implementation
@Suite("Filters' volume list, read again")
@MainActor
struct FilterVolumeListReloadTests {

    /// Builds a minimal SearchService for view-model construction.
    private func makeService(dir: URL) throws -> SearchService {
        let dbURL = dir.appendingPathComponent("reload-test.sqlite")
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: dbURL,
                                            volumesDirectory: dir, concurrencyLimit: 1)
        return SearchService(fts5Store: store, pipeline: pipeline)
    }

    private func entry(_ volumeId: String, subseries: String) -> VolumeManifestEntry {
        VolumeManifestEntry(
            volumeId: volumeId, filename: "\(volumeId).xml", subseries: subseries,
            title: "Fixture \(volumeId)",
            dateRange: DateRange(earliest: nil, latest: nil),
            publicationDate: "2000", status: .published,
            editors: [], generalEditor: nil,
            sizeBytes: 0, tags: [])
    }

    private var entries: [VolumeManifestEntry] {
        [entry("frus1969-76v01", subseries: "1969-76"), entry("frus1969-76v02", subseries: "1969-76"),
         entry("frus1969-76v03", subseries: "1969-76"), entry("frus1977-80v01", subseries: "1977-80")]
    }

    /// The first check: the list is read again after the reader may have chosen in Filters, and a read keeps every
    /// choice, the volumes and subseries picked and the corpus applied. A subseries takes in a volume indexed since, as
    /// a subseries choice always has (`effectiveVolumeIds`).
    @Test("Reading the volume list again keeps the reader's Filters choices (#1647)")
    func readingTheListAgainKeepsTheChoices() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSVolumeReload-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let vm = SearchViewModel(searchService: try makeService(dir: dir))
        vm.loadAvailableVolumes(allEntries: entries,
                                indexedIds: ["frus1969-76v01", "frus1969-76v02", "frus1977-80v01"])
        vm.selectedSubseriesIds = ["1969-76"]
        vm.selectedVolumeIds = ["frus1977-80v01"]
        let corpus = NamedDocumentSet(record: ReaderSetRecord(kind: .workingCorpus, id: UUID()), name: "One",
                                      documentKeys: ["frus1977-80v01/d1"])
        vm.appliedSet = corpus
        #expect(vm.effectiveVolumeIds == ["frus1969-76v01", "frus1969-76v02", "frus1977-80v01"])

        // A volume finishes indexing, and the list is read again.
        vm.loadAvailableVolumes(allEntries: entries,
                                indexedIds: ["frus1969-76v01", "frus1969-76v02", "frus1969-76v03", "frus1977-80v01"])
        #expect(vm.availableVolumes.count == 4, "precondition: the list was read again")
        #expect(vm.selectedSubseriesIds == ["1969-76"])
        #expect(vm.selectedVolumeIds == ["frus1977-80v01"])
        #expect(vm.appliedSet == corpus)
        #expect(vm.effectiveVolumeIds == ["frus1969-76v01", "frus1969-76v02", "frus1969-76v03", "frus1977-80v01"],
                "the subseries takes in the volume indexed since")
    }

    /// The second check: the tab's first task reads the list and then applies a hand-off, and a hand-off can arrive
    /// before boot's read of the index has landed, while the list is still empty. `reconstructScope(from:available:)`
    /// then keeps each volume as a single choice where the list would have let it group a whole subseries. The volumes
    /// searched, and the banner's count of them, are the same either way, and the list's arrival changes neither. What
    /// differs is Filters' grouping, and with it one thing more: a volume of that subseries indexed later joins a
    /// subseries choice (`readingTheListAgainKeepsTheChoices`) and not single ones. So a hand-off applied early goes on
    /// searching the volumes it named, and one applied late takes in the subseries' next volume.
    @Test("A hand-off applied before the volume list arrives searches the volumes one applied after does (#1647)")
    func aHandOffBeforeTheListSearchesTheSameVolumes() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSVolumeReload-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let service = try makeService(dir: dir)
        let indexed: Set<String> = ["frus1969-76v01", "frus1969-76v02", "frus1977-80v01"]
        let handOff = SearchParameters(keywords: "berlin", volumeIds: ["frus1969-76v01", "frus1969-76v02"])

        let early = SearchViewModel(searchService: service)
        #expect(early.availableVolumes.isEmpty, "precondition: boot's read has not landed")
        early.applyParameters(handOff)
        #expect(early.selectedSubseriesIds.isEmpty)
        #expect(early.selectedVolumeIds == ["frus1969-76v01", "frus1969-76v02"])
        early.loadAvailableVolumes(allEntries: entries, indexedIds: indexed)

        let late = SearchViewModel(searchService: service)
        late.loadAvailableVolumes(allEntries: entries, indexedIds: indexed)
        late.applyParameters(handOff)
        #expect(late.selectedSubseriesIds == ["1969-76"], "precondition: with the list, the whole subseries is grouped")

        #expect(early.effectiveVolumeIds == late.effectiveVolumeIds)
        #expect(early.searchParameters.volumeIds == ["frus1969-76v01", "frus1969-76v02"])
        #expect(early.searchParameters.volumeIds == late.searchParameters.volumeIds)
    }
}

// MARK: - AnalyticsHandoffCountTests

/// Corpus Analytics' "View N documents ↗" prints the count of the search it opens (#1756).
///
/// The link printed the chart's own sum: the documents its bars place in the chosen years, each at
/// the year it begins and an undated one at its volume's first year. The search it opened read the
/// years by Search's rule, a document whose dates overlap them and nothing undated, so *Berlin*
/// over Eisenhower's years read 2,803 on the link and 2,833 in Search on a full index. The fixture
/// holds one document of each kind that parts the two rules: one that begins before the years and
/// runs into them, one that runs across all of them from before, and one undated in a volume that
/// begins inside them.
///
/// These run the real count (`AnalyticsSearchHandoff.match`, Search's own `matchKeys`) and hand the
/// same parameters to the real iPhone and iPad view model, then count what that view model would
/// run: the number on the link is the number in Search. `HandoffVisibilityTests` pins that the
/// view prints this count and opens these parameters.
///
/// Version history:
///   1.0 — #1756: initial implementation
@Suite("Corpus Analytics hand-off count")
@MainActor
struct AnalyticsHandoffCountTests {

    /// A volume beginning in 1953: one document inside 1953–1954, one beginning in December 1952
    /// and ending in January 1953, one undated, one after the years, and one that never says
    /// Berlin.
    private let volume1953 = """
        <TEI xmlns:frus="http://history.state.gov/frus/ns/1.0"><text><body>
          <div type="document" xml:id="d1" n="1"
               frus:doc-dateTime-min="1953-06-01" frus:doc-dateTime-max="1953-06-01">
            <head>Inside the years</head>
            <p>The status of Berlin was discussed.</p>
          </div>
          <div type="document" xml:id="d2" n="2"
               frus:doc-dateTime-min="1952-12-20" frus:doc-dateTime-max="1953-01-10">
            <head>Beginning before the years and running into them</head>
            <p>The status of Berlin was discussed.</p>
          </div>
          <div type="document" xml:id="d3" n="3">
            <head>Undated</head>
            <p>The status of Berlin was discussed.</p>
          </div>
          <div type="document" xml:id="d4" n="4"
               frus:doc-dateTime-min="1955-02-01" frus:doc-dateTime-max="1955-02-01">
            <head>After the years</head>
            <p>The status of Berlin was discussed.</p>
          </div>
          <div type="document" xml:id="d5" n="5"
               frus:doc-dateTime-min="1953-03-01" frus:doc-dateTime-max="1953-03-01">
            <head>Another city</head>
            <p>The status of Bonn was discussed.</p>
          </div>
        </body></text></TEI>
        """

    /// A volume beginning in 1950: one document running from 1951 through 1953, and one before the
    /// years.
    private let volume1950 = """
        <TEI xmlns:frus="http://history.state.gov/frus/ns/1.0"><text><body>
          <div type="document" xml:id="d1" n="1"
               frus:doc-dateTime-min="1951-01-01" frus:doc-dateTime-max="1953-12-31">
            <head>Running across the years from before them</head>
            <p>The status of Berlin was discussed.</p>
          </div>
          <div type="document" xml:id="d2" n="2"
               frus:doc-dateTime-min="1950-05-05" frus:doc-dateTime-max="1950-05-05">
            <head>Before the years</head>
            <p>The status of Berlin was discussed.</p>
          </div>
        </body></text></TEI>
        """

    private struct Fixture {
        let dir: URL
        let search: SearchService
        let analytics: CorpusAnalyticsService
    }

    private func makeFixture() async throws -> Fixture {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSAnalyticsHandoff-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        try Data(volume1953.utf8).write(to: volumes.appendingPathComponent("frus1953-54v91.xml"))
        try Data(volume1950.utf8).write(to: volumes.appendingPathComponent("frus1950-52v92.xml"))
        let dbURL = dir.appendingPathComponent("handoff.sqlite")
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: dbURL,
                                            volumesDirectory: volumes, concurrencyLimit: 1)
        try await pipeline.indexVolume("frus1953-54v91")
        try await pipeline.indexVolume("frus1950-52v92")
        return Fixture(dir: dir, search: SearchService(fts5Store: store, pipeline: pipeline),
                       analytics: CorpusAnalyticsService(fts5Store: store, pipeline: pipeline))
    }

    /// What iPhone and iPad's Search counts once it is handed `parameters`: the view model applies
    /// them, as `SearchView` does, and its total is `searchCount` of the parameters it then runs.
    private func searchTotal(handedOff parameters: SearchParameters, in fixture: Fixture) async throws -> Int {
        let vm = SearchViewModel(searchService: fixture.search)
        #expect(vm.applyHandoff(parameters), "the hand-off names a search, so Search runs it")
        return try await fixture.search.searchCount(parameters: vm.searchParameters)
    }

    @Test("With the years narrowed, the link counts what Search lists, not what the chart plots")
    func narrowedYearsCountAsSearchDoes() async throws {
        let fixture = try await makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.dir) }

        let parameters = AnalyticsSearchHandoff.parameters(
            term: "Berlin", axis: .byYear, startYear: 1953, endYear: 1954,
            yearsNarrowed: true, scopeVolumeIds: nil)
        #expect(parameters.dateRange == DateRange(earliest: "1953-01-01", latest: "1954-12-31"))
        #expect(parameters.includeSummaries == false && parameters.includeNotes == false)

        let match = try await AnalyticsSearchHandoff.match(for: parameters, in: fixture.search)
        // Inside the years, beginning before them, and running across them from 1951; not the
        // undated one, not the one after, not the one before.
        #expect(match.count == 3)
        #expect(match.volumeCounts == [2, 1])
        #expect(match.parameters == parameters)
        #expect(try await searchTotal(handedOff: parameters, in: fixture) == match.count, """
            The link would print \(match.count) and Search, handed the same parameters, list another \
            number.
            """)

        // The chart's own sum over the same years, which the link printed until #1756: the document
        // inside them and the undated one, placed at its volume's first year. If this ever equals
        // Search's count the fixture no longer parts the two rules and proves nothing.
        let chart = try await fixture.analytics.termFrequencyByYear(term: "Berlin")
        let plotted = chart.filter { (1953...1954).contains($0.year) }.reduce(0) { $0 + $1.count }
        #expect(plotted == 2)
        #expect(plotted != match.count)
    }

    @Test("At the default years the link opens every match, undated ones included")
    func defaultYearsPassNoDateRange() async throws {
        let fixture = try await makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.dir) }

        let parameters = AnalyticsSearchHandoff.parameters(
            term: "Berlin", axis: .byYear, startYear: 1861, endYear: 1992,
            yearsNarrowed: false, scopeVolumeIds: nil)
        #expect(parameters.dateRange == nil, """
            A range the reader did not narrow went to Search, which drops every undated match under a \
            date range.
            """)
        let match = try await AnalyticsSearchHandoff.match(for: parameters, in: fixture.search)
        #expect(match.count == 6)
        #expect(match.volumeCounts == [4, 2])
        #expect(try await searchTotal(handedOff: parameters, in: fixture) == match.count)
    }

    @Test("A categorical axis passes no years, and a volume scope narrows the count as it narrows Search")
    func categoricalAxisAndScope() async throws {
        let fixture = try await makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.dir) }

        let byVolume = AnalyticsSearchHandoff.parameters(
            term: "Berlin", axis: .byVolume, startYear: 1953, endYear: 1954,
            yearsNarrowed: true, scopeVolumeIds: nil)
        #expect(byVolume.dateRange == nil, "By Volume ignores the year range, so its link must too")

        let scoped = AnalyticsSearchHandoff.parameters(
            term: "Berlin", axis: .byYear, startYear: 1953, endYear: 1954,
            yearsNarrowed: true, scopeVolumeIds: ["frus1950-52v92"])
        let match = try await AnalyticsSearchHandoff.match(for: scoped, in: fixture.search)
        #expect(match.count == 1)
        #expect(match.volumeCounts == [1])
        #expect(try await searchTotal(handedOff: scoped, in: fixture) == match.count)
    }
}
