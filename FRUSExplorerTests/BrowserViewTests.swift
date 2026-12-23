// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
import Observation
import SwiftUI
@testable import FRUSExplorer

/// Tests for BrowserViewModel navigation, grouping, filtering, and tag display helpers.
///
/// Version history:
///   1.0 — Session 11: initial implementation
///   1.1 — Wave R / R-9: coverage for the `indexingPipeline` back-fill and for
///          `indexVolume`'s missing-pipeline guard, which used to return silently
///   1.2 — #1363: `BrowseLevelMemoryTests`, below, for the per-level memory
///   1.3 — L162 (the owner's answer 790): which filter an empty subseries blames
@MainActor
struct BrowserViewTests {

    // MARK: - Helpers

    private func makeEntry(
        volumeId: String,
        subseries: String,
        title: String = "Test Volume",
        tags: [String] = [],
        status: VolumeStatus = .published
    ) -> VolumeManifestEntry {
        VolumeManifestEntry(
            volumeId: volumeId,
            filename: "\(volumeId).xml",
            subseries: subseries,
            title: title,
            dateRange: DateRange(earliest: "1969-01-01", latest: "1972-12-31"),
            publicationDate: "2003",
            status: status,
            editors: [],
            generalEditor: nil,
            sizeBytes: 1_000_000,
            tags: tags
        )
    }

    private func makeViewModel(volumes: [VolumeManifestEntry] = []) -> BrowserViewModel {
        let store = ManifestStore(bundledEntries: volumes)
        let tagStore = VolumeLevelTagStore()
        return BrowserViewModel(
            manifestStore: store,
            tagStore: tagStore,
            downloadManager: nil,
            indexingPipeline: nil
        )
    }

    // MARK: - Initialisation

    @Test("BrowserViewModel initialises with empty navigation path")
    func initEmptyNavigationPath() {
        let vm = makeViewModel()
        #expect(vm.navigationPath.isEmpty)
    }

    @Test("BrowserViewModel initialises with no tag filters")
    func initNoTagFilters() {
        let vm = makeViewModel()
        #expect(vm.tagFilters.isEmpty)
    }

    // MARK: - Indexing-Pipeline Back-Fill (R-9)

    /// Builds a real `IndexingPipeline` over a temp database. `BrowserViewModel` only stores and
    /// nil-checks the pipeline, so nothing here needs a volume on disk.
    private func makePipeline() throws -> (IndexingPipeline, URL) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("BrowserViewTests-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: store, databaseURL: dbURL, volumesDirectory: volumes
        )
        return (pipeline, dir)
    }

    @Test("R-9: attachIndexingPipelineIfNeeded back-fills a nil pipeline")
    func attachIndexingPipelineBackFills() throws {
        let vm = makeViewModel()
        #expect(vm.indexingPipeline == nil,
                "Precondition: the view model boots with no pipeline, exactly as BrowserView's onAppear bootstrap does when AppState has not assigned one yet")
        let (pipeline, dir) = try makePipeline()
        defer { try? FileManager.default.removeItem(at: dir) }

        vm.attachIndexingPipelineIfNeeded(pipeline)
        #expect(vm.indexingPipeline != nil,
                "The pipeline must be back-filled — without it isIndexed() answers false for every volume for the rest of the session (R-9)")
    }

    @Test("R-9: attachIndexingPipelineIfNeeded never replaces a live pipeline")
    func attachIndexingPipelineIsIdempotent() throws {
        let (first, firstDir) = try makePipeline()
        let (second, secondDir) = try makePipeline()
        defer {
            try? FileManager.default.removeItem(at: firstDir)
            try? FileManager.default.removeItem(at: secondDir)
        }
        let store = ManifestStore(bundledEntries: [])
        let vm = BrowserViewModel(
            manifestStore: store,
            tagStore: VolumeLevelTagStore(),
            downloadManager: nil,
            indexingPipeline: first
        )

        vm.attachIndexingPipelineIfNeeded(second)
        #expect(vm.indexingPipeline === first,
                "Back-filling must be a no-op once a pipeline is attached — the onChange observer can fire more than once and must never swap a live pipeline out")
    }

    @Test("R-9: attachIndexingPipelineIfNeeded(nil) is a no-op")
    func attachIndexingPipelineIgnoresNil() {
        let vm = makeViewModel()
        vm.attachIndexingPipelineIfNeeded(nil)
        #expect(vm.indexingPipeline == nil)
    }

    @Test("R-9: indexVolume with no pipeline records an error instead of failing mutely")
    func indexVolumeWithoutPipelineSetsError() async {
        let entry = makeEntry(volumeId: "frus1969-76v01", subseries: "1969-76")
        let vm = makeViewModel(volumes: [entry])
        #expect(vm.indexingError == nil, "Precondition: no error before the call")

        await vm.indexVolume(entry)

        // The whole point: CompilationView renders `indexingError`, so a nil here is a button
        // that does nothing and explains nothing — the part of R-9 that cost the most to
        // diagnose.
        #expect(vm.indexingError as? BrowserIndexingError == .pipelineUnavailable,
                "indexVolume must publish BrowserIndexingError.pipelineUnavailable when it has no pipeline, so the UI can say why nothing happened")
        #expect(vm.isIndexing == false,
                "A refused index must not leave the view in its indexing state")
        let message = BrowserIndexingError.pipelineUnavailable.errorDescription ?? ""
        #expect(!message.isEmpty, "The error must carry a user-readable message")
        #expect(!message.lowercased().contains("try again"),
                "The message must not promise that retrying helps — when the index would not open at boot, no number of taps here can change that. Opening the app again may, and Rebuild From Scratch does (L173)")
    }

    @Test("R-9: isIndexed answers false with no pipeline, which is why the banner could lie")
    func isIndexedWithoutPipelineIsFalse() {
        let vm = makeViewModel()
        #expect(vm.isIndexed("frus1969-76v01") == false,
                "Pins the ambiguity the fix works around: a nil pipeline is indistinguishable from an unindexed volume at this call site, so CompilationView must ask about the pipeline separately rather than trusting this answer")
    }

    // MARK: - Subseries Grouping

    @Test("allSubseriesGroups groups volumes by subseries identifier")
    func groupsBySubseries() {
        let entries = [
            makeEntry(volumeId: "frus1969-76v01", subseries: "1969-76"),
            makeEntry(volumeId: "frus1969-76v02", subseries: "1969-76"),
            makeEntry(volumeId: "frus1977-80v01", subseries: "1977-80"),
        ]
        let vm = makeViewModel(volumes: entries)
        #expect(vm.allSubseriesGroups.count == 2)
        let group6976 = vm.allSubseriesGroups.first { $0.subseries == "1969-76" }
        #expect(group6976?.volumes.count == 2)
        let group7780 = vm.allSubseriesGroups.first { $0.subseries == "1977-80" }
        #expect(group7780?.volumes.count == 1)
    }

    @Test("allSubseriesGroups sorts groups chronologically by start year (most recent first)")
    func groupsSortedByStartYear() {
        let entries = [
            makeEntry(volumeId: "frus1977-80v01", subseries: "1977-80"),
            makeEntry(volumeId: "frus1961-63v01", subseries: "1961-63"),
            makeEntry(volumeId: "frus1969-76v01", subseries: "1969-76"),
        ]
        let vm = makeViewModel(volumes: entries)
        let years = vm.allSubseriesGroups.map(\.startYear)
        #expect(years == years.sorted(by: >))
    }

    /// T1's finding (plan of record row L26): the start year alone leaves two subseries that begin
    /// in the same year in the order they were handed over, which `allSubseriesGroups` takes from a
    /// `Dictionary` and so from launch to launch. Both orders of the tie must give one answer.
    @Test("Two subseries that begin in the same year keep one order, the span first")
    func tiedStartYearsKeepOneOrder() {
        let single = SubseriesGroup(subseries: "1945", volumes: [makeEntry(volumeId: "frus1945v01", subseries: "1945")])
        let span = SubseriesGroup(subseries: "1945-50",
                                  volumes: [makeEntry(volumeId: "frus1945-50Intel", subseries: "1945-50")])
        let later = SubseriesGroup(subseries: "1946", volumes: [makeEntry(volumeId: "frus1946v01", subseries: "1946")])
        let expected = ["1946", "1945-50", "1945"]
        #expect(BrowserViewModel.newestFirst([single, span, later]).map(\.subseries) == expected)
        #expect(BrowserViewModel.newestFirst([span, later, single]).map(\.subseries) == expected)
    }

    // MARK: - Filtered Volumes

    @Test("filteredVolumes with no active filter returns all volumes in subseries")
    func filteredVolumesNoFilter() {
        let entries = [
            makeEntry(volumeId: "frus1969-76v01", subseries: "1969-76"),
            makeEntry(volumeId: "frus1969-76v02", subseries: "1969-76"),
        ]
        let vm = makeViewModel(volumes: entries)
        let result = vm.filteredVolumes(for: "1969-76")
        #expect(result.count == 2)
    }

    @Test("filteredVolumes with unknown subseries returns empty array")
    func filteredVolumesUnknownSubseries() {
        let vm = makeViewModel()
        let result = vm.filteredVolumes(for: "nonexistent")
        #expect(result.isEmpty)
    }

    // MARK: - Tag Filter Actions

    @Test("activateTagFilter inserts slug into tagFilters for subseries")
    func activateTagFilterInsertsSlug() {
        let vm = makeViewModel()
        vm.activateTagFilter(slug: "iran", forSubseries: "1969-76")
        #expect(vm.tagFilters["1969-76"]?.contains("iran") == true)
    }

    @Test("activateTagFilter with navigation deeper than subseries pops to subseries level")
    func activateTagFilterPopsNavigation() {
        let entry = makeEntry(volumeId: "frus1969-76v01", subseries: "1969-76")
        let vm = makeViewModel(volumes: [entry])
        let group = vm.allSubseriesGroups.first { $0.subseries == "1969-76" }!
        vm.navigationPath = [.subseries(group), .volume(entry)]
        vm.activateTagFilter(slug: "iran", forSubseries: "1969-76")
        #expect(vm.navigationPath.count == 1)
        if case .subseries(let g) = vm.navigationPath[0] {
            #expect(g.subseries == "1969-76")
        } else {
            Issue.record("Expected .subseries at index 0")
        }
    }

    @Test("removeTagFilter removes a single slug from the active set")
    func removeTagFilterRemovesSlug() {
        let vm = makeViewModel()
        vm.tagFilters["1969-76"] = ["iran", "kissinger-henry-a"]
        vm.removeTagFilter(slug: "iran", forSubseries: "1969-76")
        #expect(vm.tagFilters["1969-76"]?.contains("iran") == false)
        #expect(vm.tagFilters["1969-76"]?.contains("kissinger-henry-a") == true)
    }

    @Test("clearTagFilters removes all filters for a subseries")
    func clearTagFiltersRemovesAll() {
        let vm = makeViewModel()
        vm.tagFilters["1969-76"] = ["iran", "kissinger-henry-a"]
        vm.clearTagFilters(forSubseries: "1969-76")
        #expect(vm.tagFilters["1969-76"] == nil)
    }

    // MARK: - SubseriesGroup Derived Statistics

    @Test("SubseriesGroup.publishedCount counts only published volumes")
    func subseriesGroupPublishedCount() {
        let entries = [
            makeEntry(volumeId: "v1", subseries: "1969-76", status: .published),
            makeEntry(volumeId: "v2", subseries: "1969-76", status: .partiallyPublished),
            makeEntry(volumeId: "v3", subseries: "1969-76", status: .planned),
        ]
        let vm = makeViewModel(volumes: entries)
        let group = vm.allSubseriesGroups.first { $0.subseries == "1969-76" }!
        #expect(group.publishedCount == 1)
        #expect(group.partiallyPublishedCount == 1)
        #expect(group.plannedCount == 1)
    }

    @Test("SubseriesGroup.startYear parses first four characters of subseries identifier")
    func subseriesGroupStartYear() {
        let entries = [makeEntry(volumeId: "v1", subseries: "1969-76")]
        let vm = makeViewModel(volumes: entries)
        let group = vm.allSubseriesGroups.first!
        #expect(group.startYear == 1969)
    }

    // MARK: - BrowserFilterTests

    @Test("BrowserFilterTest: filterDownloadedOnly=true hides non-downloaded volumes")
    func filterToggleHidesNonDownloadedVolumes() {
        // makeViewModel passes downloadManager: nil, so isDownloaded always returns false.
        let entries = [
            makeEntry(volumeId: "frus1969-76v01", subseries: "1969-76"),
            makeEntry(volumeId: "frus1969-76v02", subseries: "1969-76"),
        ]
        let vm = makeViewModel(volumes: entries)
        vm.filterDownloadedOnly = true
        let result = vm.filteredVolumes(for: "1969-76")
        #expect(result.isEmpty,
                "With no downloads and filterDownloadedOnly=true, filteredVolumes must be empty")
    }

    @Test("BrowserFilterTest: filterDownloadedOnly=false shows all volumes")
    func filterOffShowsAllVolumes() {
        let entries = [
            makeEntry(volumeId: "frus1969-76v01", subseries: "1969-76"),
            makeEntry(volumeId: "frus1969-76v02", subseries: "1969-76"),
        ]
        let vm = makeViewModel(volumes: entries)
        vm.filterDownloadedOnly = false
        let result = vm.filteredVolumes(for: "1969-76")
        #expect(result.count == 2,
                "With filterDownloadedOnly=false, all volumes must be returned")
    }

    @Test("BrowserFilterTest: filterDownloadedOnly=true hides subseries with no downloads")
    func filterToggleHidesSubseriesWithNoDownloads() {
        let entries = [
            makeEntry(volumeId: "frus1969-76v01", subseries: "1969-76"),
            makeEntry(volumeId: "frus1977-80v01", subseries: "1977-80"),
        ]
        let vm = makeViewModel(volumes: entries)
        vm.filterDownloadedOnly = true
        // downloadManager is nil → no volumes downloaded → all subseries filtered out
        #expect(vm.allSubseriesGroups.isEmpty,
                "With no downloads, allSubseriesGroups must be empty when filterDownloadedOnly=true")
    }

    /// The page's own two calls, over each filter alone and with the others: the list is empty, and the reason is the
    /// downloaded-only filter's exactly where turning it off would list a volume.
    @Test("An empty subseries blames the downloaded-only filter only where turning it off lists a volume (answer 790)")
    func emptySubseriesBlamesTheRightFilter() throws {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("BrowserViewTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let manager = DownloadManager(
            volumesDirectory: folder, downloadTask: { _ in throw URLError(.cancelled) }, onStateChanged: { _ in },
            preferences: try #require(UserDefaults(suiteName: "frus.test.emptySubseries.\(UUID().uuidString)")))

        // Of 1969-76's two volumes the second is downloaded, and 1977-80's one is not.
        let away = "frus1969-76v01", here = "frus1969-76v02", other = "frus1977-80v01"
        let entries = [makeEntry(volumeId: away, subseries: "1969-76", tags: ["iran"]),
                       makeEntry(volumeId: here, subseries: "1969-76", tags: ["cuba"]),
                       makeEntry(volumeId: other, subseries: "1977-80", tags: ["peru"])]
        try Data("<TEI/>".utf8).write(to: manager.volumeURL(for: here))
        func viewModel(booted: Bool = true) -> BrowserViewModel {
            BrowserViewModel(manifestStore: ManifestStore(bundledEntries: entries),
                             tagStore: VolumeLevelTagStore(taxonomyEntries: [], manifestEntries: entries),
                             downloadManager: booted ? manager : nil, indexingPipeline: nil)
        }
        func scope(_ volumeId: String) -> BrowseScopeFilterState { .active(name: "Scope", allowed: [volumeId]) }

        struct Case {
            let name: String, reason: EmptySubseriesReason
            var subseries = "1969-76", downloadedOnly = true, booted = true
            var tags: Set<String> = [], scope = BrowseScopeFilterState.inactive
        }
        let cases = [
            Case(name: "the filter alone", reason: .noneDownloaded, subseries: "1977-80"),
            Case(name: "a tag on a volume that isn't downloaded", reason: .noneDownloaded, tags: ["iran"]),
            Case(name: "a scope with a volume that isn't downloaded", reason: .noneDownloaded, scope: scope(away)),
            Case(name: "a tag that no volume here carries", reason: .noMatch, tags: ["peru"]),
            Case(name: "a scope with no volume here", reason: .noMatch, scope: scope(other)),
            Case(name: "a tag and a scope that share no volume", reason: .noMatch, tags: ["iran"], scope: scope(here)),
            Case(name: "a scope with no volume the catalogue lists", reason: .noMatch, scope: .empty(name: "Scope")),
            Case(name: "a scope that was deleted", reason: .noMatch, scope: .unavailable),
            Case(name: "a tag alone", reason: .noMatch, downloadedOnly: false, tags: ["peru"]),
            Case(name: "a scope alone", reason: .noMatch, downloadedOnly: false, scope: scope(other)),
            Case(name: "the filter before the download manager has booted", reason: .noMatch, subseries: "1977-80",
                 booted: false),
        ]
        for each in cases {
            let vm = viewModel(booted: each.booted)
            vm.filterDownloadedOnly = each.downloadedOnly
            vm.tagFilters[each.subseries] = each.tags
            #expect(ScopeAxis.scopedVolumes(vm.filteredVolumes(for: each.subseries), state: each.scope).isEmpty,
                    "precondition: with \(each.name), the page lists nothing")
            #expect(vm.emptyReason(for: each.subseries, within: each.scope) == each.reason, "\(each.name)")
        }

        let vm = viewModel()
        #expect(vm.emptyReason(for: "1969-76", within: .inactive) == .noMatch, "a filter that is off is blamed")
        vm.filterDownloadedOnly = true
        #expect(vm.filteredVolumes(for: "1969-76").map(\.volumeId) == [here], "the downloaded volume is listed")
        #expect(EmptySubseriesReason.noneDownloaded.sentence
                == "This list shows downloaded volumes only, and none of these is downloaded.")
        #expect(EmptySubseriesReason.noMatch.sentence == "No volumes match the current filters.")
    }

    @Test("BrowserFilterTest: filterDownloadedOnly is persisted via AppState to UserDefaults")
    func filterTogglePersistedToUserDefaults() {
        let key = "frus.filterDownloadedOnly"
        let appState = AppState()
        appState.filterDownloadedOnly = true
        #expect(UserDefaults.standard.bool(forKey: key) == true)
        // Restore
        appState.filterDownloadedOnly = false
        #expect(UserDefaults.standard.bool(forKey: key) == false)
    }

    // MARK: - BreadcrumbLayoutTests

    @Test("BreadcrumbLayoutTest: single item is assigned to row 0")
    func singleCrumbFitsOnOneLine() {
        let assignments = BreadcrumbFlowLayout.computeRowAssignments(
            itemWidths: [80],
            containerWidth: 300,
            horizontalSpacing: 4
        )
        #expect(assignments == [0], "A single item must be on row 0")
    }

    @Test("BreadcrumbLayoutTest: items that overflow container width wrap to new rows")
    func longPathWrapsToMultipleLines() {
        // Five items each 120pt wide, 4pt spacing, 300pt container.
        // Row 0: item 0 (120) + 4 + item 1 (120) = 244 ≤ 300 ✓
        //         244 + 4 + 120 = 368 > 300 → item 2 wraps
        // Row 1: item 2 (120) + 4 + item 3 (120) = 244 ≤ 300 ✓
        //         244 + 4 + 120 = 368 > 300 → item 4 wraps
        // Row 2: item 4 (120)
        let assignments = BreadcrumbFlowLayout.computeRowAssignments(
            itemWidths: [120, 120, 120, 120, 120],
            containerWidth: 300,
            horizontalSpacing: 4
        )
        #expect(assignments == [0, 0, 1, 1, 2],
                "Expected row assignments [0,0,1,1,2], got \(assignments)")
    }

    // MARK: - MacAboutMenuTests
    //
    // `aboutCommandGroupPresentsAboutView` was deleted here, and it is worth recording why, because
    // its presence is the reason nobody noticed the About window had no environment. It asserted on
    // `appState.showAbout` — a property removed in Session 61 when About became a `Window` scene
    // (see the note at AppState.swift:71). It kept compiling only because it sat inside
    // `#if os(macOS)` while this bundle is `platform: iOS` (project.yml:362), so the block was never
    // compiled by anything. A test naming the exact menu item that crashed, asserting on a property
    // that no longer exists, in code no compiler had read for months.
    //
    // `SceneEnvironmentAuditTests` replaces it with something that can actually fail.

    // MARK: - #777: side-loaded volumes in the counts

    /// A side-loaded entry mints `status: .published` (its TEI header carries no status), and
    /// `publishedCount` counting it is the shipped "553 of 552": a subseries claiming one more
    /// published volume than the series has. Published means published BY THE CATALOGUE;
    /// side-loaded files are counted separately, and both numbers stay honest.
    @Test("A side-loaded volume is not counted as published")
    func sideloadedVolumeCountsSeparately() {
        var side = makeEntry(volumeId: "frusSIDE", subseries: "1969-1976",
                              title: "Side-loaded volume", status: .published)
        side.provenance = .sideloaded
        let group = SubseriesGroup(subseries: "1969-1976", volumes: [
            makeEntry(volumeId: "frus1969-76v01", subseries: "1969-1976",
                       title: "Published volume", status: .published),
            side,
        ])
        #expect(group.publishedCount == 1, """
            The side-loaded entry inflated the published count — the catalogue has one \
            published volume here, and the pill must say one.
            """)
        #expect(group.sideloadedCount == 1)
        #expect(group.totalVolumes == 2, "the volume is still real and still counted as itself")
    }
}

// MARK: - BrowseLevelMemoryTests (#1363)

/// #1363 — what a reader set on a Browse level lives exactly as long as that level is on the path:
/// through a push above it and the pop back, and no longer once the path shrinks past it or
/// `select(_:)` replaces it.
///
/// ## Why the model and not the view
/// The iPad two-pane draws only the path's last level, so Back from a level pushed above Archives
/// mounts a NEW `ArchivesIndexView`, and crossing the two-pane gate swaps the whole layout and
/// mounts every level on the path again. State the view held died with it: the issue's
/// reproduction came back on Provenance Types with its search gone. `BrowserViewModel` outlives
/// every one of those mounts, and these tests drive the calls the level mounts make —
/// `memoryBinding(for:_:)`, and the `memory(for:)` / `updateMemory(for:_:)` pair it reads and
/// writes through. The device checks are in `BrowseNestedSectionTests`:
/// `testLevelStateSurvivesBackInTwoPane`, which can fail only on an iPad at two-pane width, and
/// `testLevelStateSurvivesTheTwoPaneGate`, which rotates across the gate and needs an iPad mini.
///
/// Every test that reads the model first writes a memory and checks that it reads back, so none of
/// them can pass by finding the empty memory a store that kept nothing would also return. One is
/// pure: `ArchivesIndexView.ReaderState.show(_:)`, the rule that keeps the collection search's
/// lifetime within a visit what it was — and since round 1 the device walk also switches the lens,
/// because this test cannot see whether the picker goes through that rule.
///
/// Version history:
///   1.0 — #1363: initial implementation
///   1.1 — #1363 review round 1: a collection's expanded lists (`LevelMemory.collectionDetail`) and
///          the root's search (`rootSearch`); the closed era in the fixture is spelled as the app
///          spells an era id (`decimal:1910-1949`, not `decimal-1910-1949`)
///   1.2 — #1363, on merging #1364: Browse Within This Scope keeps the root's search, and its filter,
///          which is `AppState`'s rather than a level's, outlives every change of path
///   1.3 — #1363, on merging #1431: the two-pane's Back leaves the open door on the door the detail
///          was opened from, beside the state it restores
@MainActor
struct BrowseLevelMemoryTests {

    /// A collection pushed above Archives, as a collection row does.
    private static let collection =
        BrowserViewModel.BrowserLevel.archivalCollection(id: "clifford", name: "Clark Clifford Papers")
    /// Another collection, for the replacement step.
    private static let otherCollection =
        BrowserViewModel.BrowserLevel.archivalCollection(id: "rusk", name: "Rusk Appointment Books")

    /// The Archives state the issue's reproduction leaves behind — the Collections lens and a
    /// search — plus one closed era and one closed group, so both collapse sets are pinned too.
    private static var narrowed: ArchivesIndexView.ReaderState {
        var state = ArchivesIndexView.ReaderState()
        state.lens = .collections
        state.collectionSearch = "Clark Clifford"
        state.collapsedEras = ["decimal:1910-1949"]
        state.collapsedCollectionGroups = ["repository:National Archives"]
        return state
    }

    /// A citing volume, opened in place above a collection as its Cited Across the Series rows do.
    private static let citingVolume = BrowserViewModel.BrowserLevel.volume(VolumeManifestEntry(
        volumeId: "frus1964-68v33", filename: "frus1964-68v33.xml", subseries: "1964-68",
        title: "Organization and Management of Foreign Policy; United Nations",
        dateRange: DateRange(earliest: "1964-01-01", latest: "1968-12-31"),
        publicationDate: "2004", status: .published, editors: [], generalEditor: nil,
        sizeBytes: 1_000_000, tags: []))

    private func makeViewModel() -> BrowserViewModel {
        BrowserViewModel(manifestStore: ManifestStore(bundledEntries: []),
                         tagStore: VolumeLevelTagStore(),
                         downloadManager: nil,
                         indexingPipeline: nil)
    }

    /// Opens Archives from the root and narrows it, checking that the write was kept.
    private func openNarrowedArchives(_ vm: BrowserViewModel) {
        vm.select(.archives)
        vm.updateMemory(for: .archives) { $0.archives = Self.narrowed }
        #expect(vm.memory(for: .archives).archives == Self.narrowed,
                "Precondition: a write from the level on screen must be kept")
    }

    /// Pushes the collection above Archives and gives it a memory of its own, checking the write.
    private func pushCollectionWithMemory(_ vm: BrowserViewModel) {
        vm.navigationPath.append(Self.collection)
        vm.updateMemory(for: Self.collection) { $0.catalogueSearch = "collection's own" }
        #expect(vm.memory(for: Self.collection).catalogueSearch == "collection's own",
                "Precondition: the pushed level's write must be kept")
    }

    @Test("A level's memory survives a push above it and the pop back — the two-pane's Back")
    func memorySurvivesAPushAndPopAboveIt() {
        let vm = makeViewModel()
        openNarrowedArchives(vm)

        vm.navigationPath.append(Self.collection)
        #expect(vm.memory(for: .archives).archives == Self.narrowed,
                "Pushing a collection above Archives dropped the Archives memory")

        // The two-pane's Back.
        vm.navigationPath.removeLast()
        #expect(vm.memory(for: .archives).archives == Self.narrowed, """
            Back from the collection returned to Archives without the lens and search the reader \
            left — the issue's reproduction (#1363)
            """)

        // The stack's pop, which assigns the shorter path whole through its binding.
        vm.navigationPath.append(Self.collection)
        vm.navigationPath = Array(vm.navigationPath.prefix(1))
        #expect(vm.memory(for: .archives).archives == Self.narrowed,
                "A pop that assigns the shorter path whole dropped the memory of the level it kept")
    }

    @Test("select(_:) replaces the path and every level's memory, and leaves the Topic index alone")
    func selectForgetsTheLevelsItReplaces() {
        let vm = makeViewModel()
        openNarrowedArchives(vm)
        pushCollectionWithMemory(vm)
        vm.topicIndex.post(.all)

        vm.select(.catalogue)
        #expect(vm.levelMemorySlots.isEmpty, "select(_:) kept \(vm.levelMemorySlots)")

        // Archives chosen again from the root opens anew, as a phone's stack opens it.
        vm.select(.archives)
        #expect(vm.memory(for: .archives) == BrowserViewModel.LevelMemory(), """
            Archives chosen again from the root came back narrowed: select(_:) must forget the \
            levels it replaces
            """)
        #expect(vm.topicIndex.pending != nil, """
            select(_:) emptied the Topic index's waiting hand-off, which a hand-off posts BEFORE it \
            selects the index (#1365) — the index would open whole instead of where it was sent
            """)
    }

    @Test("select(_:) of the level already on screen opens it anew — the two-pane's list pane")
    func selectingTheLevelOnScreenForgetsIt() {
        let vm = makeViewModel()
        openNarrowedArchives(vm)

        // The iPad two-pane keeps the root beside the level, so its Archives tile can be tapped
        // with Archives on screen: the path is assigned an EQUAL value, and the view stays.
        vm.select(.archives)
        #expect(vm.memory(for: .archives) == BrowserViewModel.LevelMemory(),
                "The Archives tile, tapped beside a narrowed Archives, left it narrowed")
    }

    @Test("A memory is gone once the path shrinks past its level")
    func shrinkingPastALevelForgetsIt() {
        let vm = makeViewModel()
        openNarrowedArchives(vm)
        pushCollectionWithMemory(vm)

        vm.navigationPath.removeLast()
        vm.navigationPath.append(Self.collection)
        #expect(vm.memory(for: Self.collection) == BrowserViewModel.LevelMemory(),
                "A collection popped and pushed again kept what its earlier visit set")
        #expect(vm.memory(for: .archives).archives == Self.narrowed,
                "Popping the collection took the memory of the level beneath it too")

        // Back to the empty path — the breadcrumb's root, or the two-pane's Back at depth one —
        // and Archives put back WITHOUT select(_:), so only the shrink can have cleared it.
        vm.navigationPath = []
        #expect(vm.levelMemorySlots.isEmpty, "The emptied path kept \(vm.levelMemorySlots)")
        vm.navigationPath = [.archives]
        #expect(vm.memory(for: .archives) == BrowserViewModel.LevelMemory(),
                "Archives came back narrowed after the path had shrunk past it")
    }

    @Test("A level replaced at its position does not inherit the memory of the one it replaced")
    func aReplacedLevelStartsFresh() {
        let vm = makeViewModel()
        openNarrowedArchives(vm)
        pushCollectionWithMemory(vm)

        // The same depth, another level — the shape of a page turn's `.replace`. The path's length
        // does not change, so a rule that compared lengths alone would keep the memory.
        vm.navigationPath[1] = Self.otherCollection
        #expect(vm.memory(for: Self.otherCollection) == BrowserViewModel.LevelMemory(),
                "The level put in the collection's place inherited its memory")
        vm.navigationPath[1] = Self.collection
        #expect(vm.memory(for: Self.collection) == BrowserViewModel.LevelMemory(),
                "The collection's memory outlived its replacement")
        #expect(vm.memory(for: .archives).archives == Self.narrowed,
                "Replacing the level above Archives took the Archives memory too")
    }

    @Test("Only the level on screen writes: not one under a push, not one off the path, not on an empty path")
    func onlyTheLevelOnScreenWrites() {
        let vm = makeViewModel()
        openNarrowedArchives(vm)

        // A level under a push. The two-pane REMOVES it, and whatever a torn-down view writes on
        // the way out — a search field emptied as it goes — must not reach the memory Back reads.
        vm.navigationPath.append(Self.collection)
        vm.updateMemory(for: .archives) { $0.archives = ArchivesIndexView.ReaderState() }
        vm.navigationPath.removeLast()
        #expect(vm.memory(for: .archives).archives == Self.narrowed,
                "A write from Archives while a collection sat above it replaced the memory Back reads")

        // A level not on the path at all.
        vm.updateMemory(for: .catalogue) { $0.catalogueSearch = "Malta" }
        #expect(vm.memory(for: .catalogue) == BrowserViewModel.LevelMemory())
        #expect(vm.levelMemorySlots.count == 1, "A level off the path wrote: \(vm.levelMemorySlots)")

        // The empty path, which has no level on screen.
        vm.navigationPath = []
        vm.updateMemory(for: .archives) { $0.archives = Self.narrowed }
        #expect(vm.levelMemorySlots.isEmpty, "The empty path took a write: \(vm.levelMemorySlots)")
    }

    @Test("A write that leaves a memory as it was tells no observer it changed")
    func anUnchangedWriteDoesNotNotify() {
        let vm = makeViewModel()
        openNarrowedArchives(vm)

        let unchanged = ObservationFlag()
        withObservationTracking { _ = vm.levelMemorySlots } onChange: { unchanged.fire() }
        vm.updateMemory(for: .archives) { $0.archives = Self.narrowed }
        #expect(!unchanged.fired, """
            Setting the Archives memory to the value it held notified its observers — a binding that \
            writes back what it read would redraw every view reading the memory, for nothing
            """)

        // The control: a real change notifies, so the silence above is not a tracker that never fires.
        let changed = ObservationFlag()
        withObservationTracking { _ = vm.levelMemorySlots } onChange: { changed.fire() }
        vm.updateMemory(for: .archives) { $0.archives.collectionSearch = "Clifford" }
        #expect(changed.fired, "Precondition: a changed memory must notify its observers")
    }

    @Test("Leaving the Collections lens empties its search, as tearing the list down always did")
    func aLensSwitchEmptiesTheCollectionSearch() {
        var state = Self.narrowed
        state.show(.types)
        #expect(state.lens == .types)
        #expect(state.collectionSearch.isEmpty, """
            The collection search outlived a switch to Provenance Types; before #1363 the list held \
            it and the switch tore it down, on every platform
            """)
        #expect(state.collapsedCollectionGroups == Self.narrowed.collapsedCollectionGroups,
                "The closed groups are held on the axis so that a lens switch keeps them")
        #expect(state.collapsedEras == Self.narrowed.collapsedEras)

        // Choosing the lens already on screen is not leaving it.
        var stays = Self.narrowed
        stays.show(.collections)
        #expect(stays == Self.narrowed, "Re-choosing Collections emptied its search")
    }

    @Test("A collection's expanded lists survive a citing volume opened above it — the two-pane's Back")
    func aCollectionsExpansionsSurviveAVolumeAboveIt() {
        let vm = makeViewModel()
        vm.select(.archives)
        vm.navigationPath.append(Self.collection)
        // The binding `BrowseArchivalCollectionLevel` hands the detail, built as that mount builds
        // it: the level's name plays no part in finding it.
        let expansions = { vm.memoryBinding(
            for: .archivalCollection(id: "clifford", name: ""), \.collectionDetail) }
        var expanded = CollectionDetailView.Expansions()
        expanded.related = true
        expanded.volumes = true
        expanded.pointerVolumes = true
        expansions().wrappedValue = expanded
        #expect(vm.memory(for: Self.collection).collectionDetail == expanded,
                "Precondition: the detail's write must reach the memory")

        // The citing volume opened in place, then the two-pane's Back.
        vm.navigationPath.append(Self.citingVolume)
        vm.navigationPath.removeLast()
        #expect(expansions().wrappedValue == expanded, """
            Back from a citing volume rebuilt the collection's detail with its lists collapsed, \
            hiding the volume the reader came from (#1363)
            """)

        // Back to Archives and the same collection opened again: a new visit, as on a phone.
        vm.navigationPath.removeLast()
        vm.navigationPath.append(Self.collection)
        #expect(expansions().wrappedValue == CollectionDetailView.Expansions(),
                "A collection opened again from Archives kept the lists its last visit expanded")
    }

    @Test("The root's search outlives every path change and select(_:) — the root is under every path")
    func theRootSearchOutlivesThePath() {
        let vm = makeViewModel()
        vm.rootSearch = "Kennedy-Khrushchev"
        #expect(vm.rootSearch == "Kennedy-Khrushchev", "Precondition: the root search must keep a query")

        // A result chosen from the root's search goes through select(_:), as the phone's stack
        // pushes it over a root that keeps its field.
        vm.select(Self.citingVolume)
        vm.navigationPath.append(Self.collection)
        vm.navigationPath.removeLast()
        vm.navigationPath = []
        vm.select(.archives)
        vm.updateMemory(for: .archives) { $0.archives = Self.narrowed }
        vm.select(.catalogue)
        #expect(vm.rootSearch == "Kennedy-Khrushchev", """
            The root's search did not outlive the path: the iPad two-pane, which takes the list pane \
            down beside a document and across its gate, would bring the root back with its field \
            empty, where the phone's stack never takes it down (#1363)
            """)
        #expect(vm.levelMemorySlots.isEmpty,
                "select(_:) forgot no level: the root's search sits beside the memory, not in it")
    }

    #if os(iOS)
    /// Browse Within This Scope (#1364) meets the per-level memory at `select(_:)`: it narrows the
    /// subseries hierarchy and then opens the Subseries list by the same call the root's tile makes,
    /// which empties every level's memory. So the filter is `AppState`'s, never a level's — kept
    /// there it would be gone the moment it was chosen — and the root's search, which sits beside the
    /// memory, must come through the call as the filter does. The filter must also outlive every
    /// later change of path, as it outlives a relaunch: the root's tile and the subseries list read
    /// it whatever the path is.
    @Test("Browse Within keeps the root's search, and no path change or select(_:) clears its filter")
    func browseWithinKeepsTheRootSearchAndItsFilterOutlivesThePath() {
        let appState = AppState()
        // `browseScopeFilterId` writes UserDefaults, and this runs inside the app host.
        let before = appState.browseScopeFilterId
        defer { appState.browseScopeFilterId = before }
        appState.browseScopeFilterId = nil

        let vm = makeViewModel()
        vm.rootSearch = "Berlin"
        vm.select(.scopes)
        vm.updateMemory(for: .scopes) { $0.catalogueSearch = "My Scopes' own" }
        #expect(vm.memory(for: .scopes).catalogueSearch == "My Scopes' own",
                "Precondition: a write from the level on screen must be kept")
        let scopeId = UUID()

        BrowseScopesLevel.browseWithin(scopeId, vm: vm, appState: appState)

        #expect(appState.browseScopeFilterId == scopeId)
        #expect(vm.navigationPath == [.subseriesIndex], "path \(vm.navigationPath)")
        #expect(vm.levelMemorySlots.isEmpty,
                "Browse Within opens the list afresh, as the root's tile does; kept \(vm.levelMemorySlots)")
        #expect(vm.rootSearch == "Berlin",
                "Browse Within emptied the root's search, which no select(_:) may touch (#1363)")

        // A volume opened from the narrowed list and Back, then another root choice, then the root.
        vm.navigationPath.append(Self.citingVolume)
        vm.navigationPath.removeLast()
        vm.select(.archives)
        vm.updateMemory(for: .archives) { $0.archives = Self.narrowed }
        vm.navigationPath = []
        #expect(appState.browseScopeFilterId == scopeId, """
            A change of path cleared the browse-within filter: it holds until the reader clears it, \
            and the root's Subseries tile reports it whatever the path is (#1364)
            """)
        #expect(vm.rootSearch == "Berlin")
    }
    #endif

    /// #1431 marks, in the iPad two-pane's list pane, the door whose level is the path's root
    /// (`BrowseOpenDoor`); this memory restores the level the two-pane's Back builds anew. The two
    /// meet at Back and must agree there: the mark still on the door the detail was opened from, the
    /// level holding what the reader set, and the list pane still drawing that door. `CorpusView`
    /// draws the doors or the search's result rows by `rootSearch` alone, so a list pane rebuilt beside
    /// the level draws what it drew before exactly when the search survived; for a root-search result,
    /// that decides whether the marked door is drawn at all.
    ///
    /// The open door is read as `BrowserView.twoPaneLayout` hands it, `vm.navigationPath.first`
    /// (`BrowseRootOpenMarkSourceTests` pins that argument), and the Continue reading row's through
    /// the two rules the row calls. It is not a field of the memory — `LevelMemory`'s doc says why —
    /// so the test also writes the memory of the level Back returned to and requires the path, and
    /// with it the mark, not to move.
    @Test("Back leaves the open door marked beside the state it restores — #1431 meets #1363")
    func backKeepsTheOpenDoorBesideTheStateItRestores() {
        let vm = makeViewModel()

        // An always-drawn door: Archives, narrowed, with a collection and a citing volume above it.
        openNarrowedArchives(vm)
        pushCollectionWithMemory(vm)
        vm.navigationPath.append(Self.citingVolume)
        #expect(vm.navigationPath.first == .archives, "Precondition: the Archives tile must be the open door")
        vm.navigationPath.removeLast()
        vm.navigationPath.removeLast()
        #expect(vm.navigationPath.first == .archives, "Back took the open door off the Archives tile")
        #expect(vm.memory(for: .archives).archives == Self.narrowed,
                "Back returned to Archives, still the open door, without what the reader set on it")
        vm.updateMemory(for: .archives) { $0.archives.collectionSearch = "Rusk" }
        #expect(vm.memory(for: .archives).archives.collectionSearch == "Rusk",
                "Precondition: the level Back returned to must be able to write its memory")
        #expect(vm.navigationPath == [.archives],
                "A memory write moved the path, and the open door with it: \(vm.navigationPath)")

        // The open door tapped again beside its level: still the open door, and the level opens anew.
        vm.select(.archives)
        #expect(vm.navigationPath.first == .archives, "Tapping the open Archives tile moved the mark")
        #expect(vm.memory(for: .archives) == BrowserViewModel.LevelMemory(),
                "Tapping the open Archives tile left Archives narrowed")

        // A root-search result: a door only the search draws. The result row selects its volume, and a
        // document opened in it takes the list pane down on a window without room for three columns.
        let query = "1964-68v33"
        vm.rootSearch = query
        vm.select(Self.citingVolume)
        let document = BrowserViewModel.BrowserLevel.document(
            DocumentBrowserEntry(documentId: "d12", volumeId: "frus1964-68v33", header: "Twelve"))
        vm.navigationPath.append(document)
        vm.navigationPath.removeLast()
        #expect(vm.navigationPath.first == Self.citingVolume, "Back took the open door off the search result")
        #expect(vm.rootSearch == query, """
            Back from a document brought the list pane back without the search that drew the open \
            volume's result row, so the door the mark names is not drawn (#1363 × #1431)
            """)
        // Across the two-pane gate: the stack's pop, which assigns the shorter path whole.
        vm.navigationPath.append(document)
        vm.navigationPath = Array(vm.navigationPath.prefix(1))
        #expect(vm.navigationPath.first == Self.citingVolume && vm.rootSearch == query,
                "A pop across the gate lost the open search result or the search that draws it")

        // The Continue reading row: its document at the root, a reference followed from it, and Back.
        let resumed = DocumentBrowserEntry(documentId: "d5", volumeId: "frus1969-76v17", header: "Five")
        let followed = DocumentBrowserEntry(documentId: "d9", volumeId: "frus1969-76v17", header: "Nine")
        vm.select(.document(resumed))
        vm.navigationPath.append(.document(followed))
        vm.navigationPath.removeLast()
        // Newest first: the followed reference was read last.
        let offered = BrowseOpenDoor.resumeEntry(in: [followed, resumed], root: vm.navigationPath.first,
                                                 ids: { ($0.volumeId, $0.documentId) }, isIndexed: { _ in true })
        #expect(offered?.documentId == resumed.documentId,
                "After Back the Continue reading row offers \(String(describing: offered?.documentId)), not its document")
        #expect(BrowseOpenDoor.opensDocument(volumeId: resumed.volumeId, documentId: resumed.documentId,
                                             root: vm.navigationPath.first),
                "After Back the Continue reading row is not marked on the document it opened")
    }

    /// A belt beside the device walk, which only an iPad runs: the tests above drive the memory, and
    /// nothing in this target renders a view, so a view that ignored what its mount handed it — or a
    /// picker that went round ``ArchivesIndexView/ReaderState/show(_:)`` — would leave every one of
    /// them green. Each expectation below was seen to fail on a mutant of the code it reads (the
    /// #1363 entry in `Planning/DEVELOPMENT-PLAN.md` lists them). Comments are stripped so a note naming a
    /// call is not mistaken for the call.
    @Test("Each view reads the memory its mount hands it, and the lens picker goes through its rule")
    func theViewsReadWhatTheirMountsHandThem() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent()
        func code(_ path: String) throws -> String {
            try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
                .split(separator: "\n", omittingEmptySubsequences: false)
                .map { line in line.range(of: "//").map { String(line[..<$0.lowerBound]) } ?? String(line) }
                .joined(separator: "\n")
        }
        let archives = try code("FRUSExplorer/Browser/ArchivesBrowseView.swift")
        #expect(archives.contains("selection: lensSelection)"),
                "The lens picker no longer goes through ReaderState.show(_:), so a lens switch keeps the search")
        #expect(archives.contains("set: { state.wrappedValue.show($0) }"),
                "The lens picker's binding no longer calls ReaderState.show(_:)")
        #expect(archives.contains("collapsed: state.collapsedEras,"),
                "The closed eras are not the reader state Browse keeps, so Back reopens them")
        #expect(!archives.contains("private var collapsedEras"),
                "The closed eras are held by the view again, so Back reopens them")
        #expect(archives.contains("for: .archivalCollection(id: collectionId, name: record.name), \\.collectionDetail))"),
                "The collection mount no longer hands the detail its expansions")

        let list = try code("FRUSExplorer/SourceExplorer/CollectionBrowserView.swift")
        #expect(list.contains("private var searchBinding: Binding<String> { hostSearch ?? $ownSearch }"),
                "The collection list ignores the search its host keeps")
        #expect(list.contains(".searchable(text: searchBinding,"))

        let detail = try code("FRUSExplorer/SourceExplorer/CollectionDetailView.swift")
        #expect(detail.contains("private var expansionState: Binding<Expansions> { expansions ?? $ownExpansions }"),
                "The collection detail ignores the expansions its host keeps")

        let corpus = try code("FRUSExplorer/Browser/CorpusView.swift")
        #expect(corpus.contains("Binding(get: { vm.rootSearch }, set: { vm.rootSearch = $0 })"),
                "The root's field is not the view model's rootSearch")
        #expect(corpus.contains("text: searchBinding"))
        #expect(!corpus.contains("@State private var searchText"),
                "The root's search is the view's own state again, which the two-pane takes down")
    }

    @Test("The mounts' binding reads and writes each level's memory")
    func theMountBindingDrivesTheMemory() {
        let vm = makeViewModel()
        vm.select(.archives)
        vm.memoryBinding(for: .archives, \.archives.lens).wrappedValue = .collections
        vm.memoryBinding(for: .archives, \.archives.collectionSearch).wrappedValue = "Clark Clifford"
        #expect(vm.memory(for: .archives).archives.lens == .collections,
                "Precondition: the binding's write must reach the memory")

        vm.navigationPath.append(Self.collection)
        vm.navigationPath.removeLast()
        // New bindings, as a re-mounted view makes.
        #expect(vm.memoryBinding(for: .archives, \.archives.lens).wrappedValue == .collections)
        #expect(vm.memoryBinding(for: .archives, \.archives.collectionSearch).wrappedValue
                == "Clark Clifford")

        vm.select(.catalogue)
        vm.memoryBinding(for: .catalogue, \.catalogueSearch).wrappedValue = "Malta"
        vm.navigationPath.append(.volumeList(VolumeListSpec(
            axisKey: "archives:category:lotFile", title: "Lot Files", volumeIds: [])))
        vm.navigationPath.removeLast()
        #expect(vm.memoryBinding(for: .catalogue, \.catalogueSearch).wrappedValue == "Malta")

        vm.select(.editors)
        vm.memoryBinding(for: .editors, \.editorsSearch).wrappedValue = "Humphrey"
        vm.navigationPath.append(.volumeList(VolumeListSpec(
            axisKey: "editor:David C. Humphrey", title: "David C. Humphrey", volumeIds: [])))
        vm.navigationPath.removeLast()
        #expect(vm.memoryBinding(for: .editors, \.editorsSearch).wrappedValue == "Humphrey")
    }
}

/// Records that an observation's `onChange` fired. `withObservationTracking` hands `onChange` a
/// `@Sendable` closure, which cannot capture a `var`; the change it reports is delivered on the
/// thread that made it — here, the main actor that runs these tests.
private final class ObservationFlag: @unchecked Sendable {
    /// Whether `onChange` fired.
    private(set) var fired = false

    /// Records the firing.
    func fire() { fired = true }
}

// MARK: - BrowsePathWentBackTests (L109, #2043)

/// Whether Browse's path last went back (`BrowserViewModel.pathWentBack`), which the two-pane layout hands the reader it
/// draws the path's last document in (`DocumentView.arrivedByBack`): Back there gives that reader the document beneath
/// in place, as a link gives it a new one, and the owner's answer of 2026-12-05 keeps the rail through Back. Each test
/// drives the path through the call its Browse site makes: the detail pane's Back (`removeLast()`), a jump's
/// `DocumentJump.apply(to:appending:)`, the breadcrumb's truncation and the stack binding's write.
///
/// Version history:
///   1.0 — L109 (#2043): initial implementation
@Suite("Browse's path says when it went back (L109, #2043)")
@MainActor
struct BrowsePathWentBackTests {

    /// A level a document is opened from. A collection stands in for a compilation: the rule reads only the path.
    private static let parent = BrowserViewModel.BrowserLevel.archivalCollection(id: "clifford", name: "Clark Clifford Papers")

    /// The fixture volume's document `id`, as a document level.
    private static func document(_ id: String) -> BrowserViewModel.BrowserLevel {
        .document(DocumentBrowserEntry(documentId: id, volumeId: "frus1961-63v06", header: id))
    }

    private func makeViewModel() -> BrowserViewModel {
        BrowserViewModel(manifestStore: ManifestStore(bundledEntries: []), tagStore: VolumeLevelTagStore(),
                         downloadManager: nil, indexingPipeline: nil)
    }

    @Test("Back from a document to the one beneath went back, and an open after it did not")
    func backWentBackAndAnOpenDidNot() {
        let vm = makeViewModel()
        vm.navigationPath = [Self.parent]
        DocumentJump.push.apply(to: &vm.navigationPath, appending: Self.document("d1"))
        #expect(!vm.pathWentBack, "a document opened from the level above it")
        DocumentJump.push.apply(to: &vm.navigationPath, appending: Self.document("d2"))
        #expect(!vm.pathWentBack, "a link followed from d1")
        vm.navigationPath.removeLast()
        #expect(vm.pathWentBack, "Back from d2 to d1")
        #expect(vm.navigationPath.last == Self.document("d1"))
        DocumentJump.push.apply(to: &vm.navigationPath, appending: Self.document("d3"))
        #expect(!vm.pathWentBack, "a link followed from d1 after Back")
    }

    @Test("A page turn did not go back: it replaces the document in place")
    func aPageTurnDidNotGoBack() {
        let vm = makeViewModel()
        vm.navigationPath = [Self.parent, Self.document("d1"), Self.document("d2")]
        vm.navigationPath.removeLast()
        #expect(vm.pathWentBack, "precondition: Back to d1")
        DocumentJump.replace.apply(to: &vm.navigationPath, appending: Self.document("d2"))
        #expect(!vm.pathWentBack, "a page turn from d1 to d2")
        #expect(vm.navigationPath == [Self.parent, Self.document("d2")])
    }

    @Test("The breadcrumb's truncation went back, as several Backs do")
    func aTruncationWentBack() {
        let vm = makeViewModel()
        vm.navigationPath = [Self.parent, Self.document("d1"), Self.document("d2"), Self.document("d3")]
        #expect(!vm.pathWentBack)
        vm.navigationPath = Array(vm.navigationPath.prefix(2))
        #expect(vm.pathWentBack)
    }

    @Test("A write of the path it already holds leaves the flag as it was")
    func aWriteOfTheSamePathChangesNothing() {
        let vm = makeViewModel()
        vm.navigationPath = [Self.parent, Self.document("d1"), Self.document("d2")]
        vm.navigationPath.removeLast()
        vm.navigationPath = vm.navigationPath
        #expect(vm.pathWentBack, "a stack binding's write of the same path after Back")
        vm.navigationPath.append(Self.document("d4"))
        vm.navigationPath = vm.navigationPath
        #expect(!vm.pathWentBack, "a stack binding's write of the same path after an open")
    }

    @Test("A path made another, shorter but not a cut of it, did not go back")
    func anotherShorterPathDidNotGoBack() {
        let vm = makeViewModel()
        vm.navigationPath = [Self.parent, Self.document("d1"), Self.document("d2")]
        vm.navigationPath = [Self.document("d5")]
        #expect(!vm.pathWentBack)
    }
}
