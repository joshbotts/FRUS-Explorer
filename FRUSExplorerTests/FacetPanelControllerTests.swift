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

import Testing
import Foundation
@testable import FRUSExplorer

/// The facet panel's state machine and its narrowing map (R-1b).
///
/// ## What is worth testing in a panel controller
/// Not the layout. Three things that are silently wrong if they break: a section computed for
/// one result set must never be shown beside another; a narrowing must write the same field
/// the filter sheet writes, or the two surfaces disagree; and "narrowed from N" must be the
/// count *before* the narrow, which is the one number the panel cannot recover after the fact.
///
/// Version history:
///   1.0 — R-1b: initial implementation
///   1.1 — FRUS Explorer Light: `load` takes no pipeline, since the search service computes the
///          section, so the fixture returns none; the narrowing map's tests moved to the kit's
///          `FacetNarrowingTests`, beside the narrowing
///   1.2 — #1758: `clearingDiscardsEverything`, the panel cleared when its search leaves the screen
///   1.3 — #1918 (L18, IPH-3): `stagedChoicesCoverEverySection` and `stagedSummaryNamesTheSection`, what the pinned
///          bar's Apply and a host's Done send
///   1.4 — #2224 (L130): `volumeRowsAreNamedByTopicAndTag`, Volumes' rows named from the bundled catalogue
@Suite("Facet panel controller")
@MainActor
struct FacetPanelControllerTests {

    // MARK: - Fixture

    private func makeFixture() async throws
        -> (dir: URL, service: SearchService) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSPanel-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        var xml = "<?xml version=\"1.0\"?>\n<TEI><text><body>\n"
        for index in 0..<10 {
            let kind = index.isMultiple(of: 2) ? "document" : "editorialNote"
            xml += """
            <div type="\(kind)" xml:id="d\(index)">
              <head>\(index + 1). Item</head>
              <dateline>Washington, \(1946 + index % 3)</dateline>
              <p>The doctrine of containment shaped policy toward europe.</p>
            </div>

            """
        }
        xml += "</body></text></TEI>"
        try xml.data(using: .utf8)!.write(to: volDir.appendingPathComponent("vol1.xml"))

        let fts5 = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: fts5, databaseURL: dbURL, volumesDirectory: volDir, concurrencyLimit: 1)
        try await pipeline.indexVolume("vol1")
        return (dir, SearchService(fts5Store: fts5, pipeline: pipeline))
    }

    private func cleanUp(_ dir: URL) { try? FileManager.default.removeItem(at: dir) }

    // MARK: - Lazy loading

    @Test("Nothing is computed until a section is asked for")
    func nothingComputedUpFront() async throws {
        let controller = FacetPanelController()
        controller.invalidate(signature: "q1")
        #expect(controller.facets == nil)
        #expect(controller.loadedSections.isEmpty)
    }

    @Test("Loading a section computes only that section")
    func loadingOneSectionComputesOnlyIt() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }

        let controller = FacetPanelController()
        controller.invalidate(signature: "q1")
        await controller.load(.volumes, parameters: SearchParameters(keywords: "containment"),
                              service: service)

        let facets = try #require(controller.facets)
        #expect(!facets.volumes.isEmpty)
        #expect(facets.years.isEmpty, "an unrequested section must not be computed")
        #expect(controller.loadedSections == [.volumes])
    }

    @Test("Loading a second section keeps the first")
    func sectionsAccumulate() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }

        let controller = FacetPanelController()
        controller.invalidate(signature: "q1")
        let params = SearchParameters(keywords: "containment")
        await controller.load(.volumes, parameters: params, service: service)
        await controller.load(.years, parameters: params, service: service)

        let facets = try #require(controller.facets)
        #expect(!facets.volumes.isEmpty, "the first section must survive the second's merge")
        #expect(!facets.years.isEmpty)
        #expect(controller.loadedSections == [.volumes, .years])
    }

    // MARK: - Staged choices (#1918, IPH-3)

    /// What the pinned bar's Apply and a host's Done send: every staged section, in the panel's order, each
    /// resolved over its whole row list.
    @Test("Staged choices are every staged section, in the panel's order, resolved over its rows")
    func stagedChoicesCoverEverySection() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }

        let controller = FacetPanelController()
        controller.invalidate(signature: "q1")
        let params = SearchParameters(keywords: "containment")
        await controller.load(.volumes, parameters: params, service: service)
        await controller.load(.years, parameters: params, service: service)
        let facets = try #require(controller.facets)
        let year = try #require(facets.years.first?.key)
        let volume = try #require(facets.volumes.first?.key)
        #expect(controller.stagedChoices.isEmpty, "nothing is staged until a row is chosen")

        // Volumes first, then Years: the choices still come in the panel's order.
        controller.cycleSelection(volume, in: .volumes)
        controller.cycleSelection(volume, in: .volumes)
        controller.cycleSelection(year, in: .years)
        #expect(controller.stagedSelections.map(\.section) == [.years, .volumes])
        #expect(controller.stagedChoices == [
            FacetStagedChoice(section: .years, keys: [year]),
            // An exclusion alone: every other volume the section lists — none in this one-volume fixture, an empty
            // set, which the applier reads as clearing the volume gate.
            FacetStagedChoice(section: .volumes, keys: facets.volumes.map(\.key).filter { $0 != volume }),
        ])

        controller.clearAllSelections()
        #expect(controller.stagedChoices.isEmpty)
        #expect(controller.stagedSelections.isEmpty)
    }

    @Test("A staged line names its section and counts both halves")
    func stagedSummaryNamesTheSection() {
        #expect(FacetPanelView.stagedSummary(section: .years,
                                             selection: FacetSelection(included: ["1948", "1949"]))
                == "Years: 2 included")
        #expect(FacetPanelView.stagedSummary(section: .volumes,
                                             selection: FacetSelection(included: ["a"], excluded: ["b"]))
                == "Volumes: 1 included · 1 excluded")
    }

    /// Volumes' rows were the index's ids (`frus1948v02`) until #2224. Read over the bundled catalogue, so a title the
    /// distilling misreads fails here and not only on screen.
    @Test("Volumes' rows are named by each volume's topic and tag, never by its id (#2224)")
    func volumeRowsAreNamedByTopicAndTag() throws {
        let entries = ManifestStore().bundledEntries
        try #require(entries.count > 500, "the bundled manifest must load — an empty one makes this vacuous")
        func entry(_ id: String) throws -> VolumeManifestEntry {
            try #require(entries.first { $0.volumeId == id }, "\(id) is not in the bundled manifest")
        }
        // The issue's own row, and a topic past the joined label's 40-character cut, which the row keeps whole and
        // cuts only to its width.
        #expect(FacetPanelView.volumeLabel("frus1948v02", entry: try entry("frus1948v02"))
                == "Germany and Austria · 1948 v2")
        #expect(FacetPanelView.volumeLabel("frus1955-57v09", entry: try entry("frus1955-57v09"))
                == "Foreign Economic Policy; Foreign Information Program · 1955-57 v9")
        // An early annual's title is all boilerplate, so its tag names it.
        #expect(FacetPanelView.volumeLabel("frus1864p1", entry: try entry("frus1864p1")) == "1864 pt.1")
        // A volume the catalogue doesn't hold, such as one loaded from a file, keeps its id.
        #expect(FacetPanelView.volumeLabel("frus2099v01", entry: nil) == "frus2099v01")
        // Over the whole catalogue: no row is an id, and no two read alike.
        let labels = entries.map { FacetPanelView.volumeLabel($0.volumeId, entry: $0) }
        #expect(labels.filter { $0.hasPrefix("frus") }.isEmpty, "rows named by an id: \(labels.filter { $0.hasPrefix("frus") })")
        #expect(Set(labels).count == entries.count, "two volumes' rows read alike")
    }

    /// Archival provenance's one long name has a short form, for the narrowest iPhone at the largest text sizes (row L175). No other
    /// row has one: a volume or a person named "Libraries" is not shortened.
    @Test("One type of source has a short name in the panel")
    func oneRowHasAShortName() {
        for category in SourceProvenanceCategory.allCases {
            let bucket = FacetBucket(key: category.rawValue, label: category.displayName, count: 1)
            #expect(FacetPanelView.shortLabel(for: bucket, in: .provenance) == (category == .presidentialLibrary ? "Libraries" : nil))
            #expect(FacetPanelView.shortLabel(for: bucket, in: .people) == nil)
        }
    }

    @Test("Re-loading a computed section is a no-op")
    func reloadingIsANoOp() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }

        let controller = FacetPanelController()
        controller.invalidate(signature: "q1")
        let params = SearchParameters(keywords: "containment")
        await controller.load(.volumes, parameters: params, service: service)
        let first = controller.facets
        await controller.load(.volumes, parameters: params, service: service)
        #expect(controller.facets == first)
    }

    @Test("No service is safe rather than a crash")
    func missingDependenciesAreSafe() async {
        let controller = FacetPanelController()
        controller.invalidate(signature: "q1")
        await controller.load(.volumes, parameters: SearchParameters(keywords: "x"),
                              service: nil)
        #expect(controller.facets == nil)
        #expect(!controller.failed, "an absent dependency is not an error to paint")
    }

    // MARK: - Invalidation

    /// The failure this guards against is the plausible-looking one: a facet from the
    /// previous result set shown beside the current one.
    @Test("A new search discards every computed section")
    func newSearchDiscardsEverything() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }

        let controller = FacetPanelController()
        controller.invalidate(signature: "q1")
        await controller.load(.volumes, parameters: SearchParameters(keywords: "containment"),
                              service: service)
        #expect(controller.facets != nil)

        controller.invalidate(signature: "q2")
        #expect(controller.facets == nil)
        #expect(controller.loadedSections.isEmpty)
    }

    /// #1758: the field emptied, with no search in its place. Nothing narrowed, so a pre-count
    /// recorded for a narrowing that never landed does not survive either.
    @Test("A search taken off the screen discards every computed section and any pending pre-count")
    func clearingDiscardsEverything() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }

        let controller = FacetPanelController()
        controller.invalidate(signature: "q1")
        await controller.load(.volumes, parameters: SearchParameters(keywords: "containment"),
                              service: service)
        controller.recordNarrowing(from: 5)
        #expect(controller.facets != nil)

        controller.clear()
        #expect(controller.facets == nil)
        #expect(controller.loadedSections.isEmpty)
        #expect(controller.narrowedFrom == nil, "nothing was narrowed")
        // The next search is a new one, whose signature takes the panel over as usual.
        controller.invalidate(signature: "q1")
        #expect(controller.narrowedFrom == nil, "the cleared pre-count does not come back with the next search")
    }

    // MARK: - #850 · an open section that lost its data

    @Test("After a new search, a section still open on screen is asked for again")
    func openSectionIsReRequestedAfterANewSearch() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }

        let controller = FacetPanelController()
        controller.invalidate(signature: "q1")
        await controller.load(.volumes, parameters: SearchParameters(keywords: "containment"),
                              service: service)

        // The reader has Volumes open and it has rows: nothing to request.
        #expect(controller.sectionsNeedingLoad(expanded: [.volumes]).isEmpty)

        // A new search. The data is correctly discarded — but on macOS the panel is a long-lived
        // `.inspector`, so the section is STILL OPEN on screen with nothing in it.
        controller.invalidate(signature: "q2")
        #expect(controller.sectionsNeedingLoad(expanded: [.volumes]) == [.volumes], """
            An expanded section whose data was just discarded was not reported as needing a \
            reload. That is #850: header visible, body blank, indefinitely, recoverable only by \
            collapsing and re-opening the section.
            """)
    }

    @Test("A section the reader never opened is still never computed")
    func closedSectionsAreNeverRequested() async throws {
        let controller = FacetPanelController()
        controller.invalidate(signature: "q1")

        // Decision R-1-1, which the #850 fix must not trade away: laziness comes from the fact
        // that the answer is derived from what is OPEN, not from what exists.
        #expect(controller.sectionsNeedingLoad(expanded: []).isEmpty)
        #expect(controller.sectionsNeedingLoad(expanded: [.people]) == [.people])
    }

    @Test("An open Provenance section asks for the volume breakdown its door is built from")
    func provenancePullsVolumes() async throws {
        let controller = FacetPanelController()
        controller.invalidate(signature: "q1")

        // #833: Provenance's archival door is built from the volume breakdown, so Provenance being
        // open implies Volumes must be computed even though Volumes itself is shut. Deriving this
        // in ONE place is what keeps first-disclosure and post-search recovery from disagreeing —
        // before #850 the companion request lived only in the disclosure closure, so after a new
        // search the door came back only for a reader who had also opened Volumes by hand.
        let needed = controller.sectionsNeedingLoad(expanded: [.provenance])
        #expect(needed.contains(.volumes))
        #expect(needed.contains(.provenance))
        // …and opening Volumes is not implied in reverse.
        #expect(controller.sectionsNeedingLoad(expanded: [.volumes]) == [.volumes])
    }

    @Test("A section already in flight is not asked for twice")
    func inFlightSectionsAreNotRerequested() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }

        let controller = FacetPanelController()
        controller.invalidate(signature: "q1")
        // Drive a real load and check the settled state: once loaded, the section stops being
        // requested. The in-flight half is covered by `load`'s own guard, which this mirrors.
        await controller.load(.people, parameters: SearchParameters(keywords: "containment"),
                              service: service)
        #expect(controller.loadedSections.contains(.people))
        #expect(controller.sectionsNeedingLoad(expanded: [.people]).isEmpty,
                "a loaded section was requested again, which would re-run a full aggregation on every body evaluation")
    }

    @Test("Re-invalidating with the same signature keeps the cache")
    func sameSignatureKeepsTheCache() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }

        let controller = FacetPanelController()
        controller.invalidate(signature: "q1")
        await controller.load(.volumes, parameters: SearchParameters(keywords: "containment"),
                              service: service)
        controller.invalidate(signature: "q1")
        #expect(controller.facets != nil, "the same search must not discard its own sections")
    }

    // MARK: - "narrowed from"

    /// The figure only exists at the moment of the click, because the narrow re-runs the
    /// search and the recomputed panel describes the narrowed set. This is the test that
    /// catches reading it off `facets` after the fact.
    @Test("A narrow's pre-count survives exactly one invalidation")
    func narrowedFromSurvivesTheNarrow() {
        let controller = FacetPanelController()
        controller.invalidate(signature: "q1")
        #expect(controller.narrowedFrom == nil)

        controller.recordNarrowing(from: 412)
        // Still pending — it is promoted by the invalidation the narrow causes.
        #expect(controller.narrowedFrom == nil)

        controller.invalidate(signature: "q1-narrowed")
        #expect(controller.narrowedFrom == 412)
    }

    @Test("An unrelated new search clears the pre-count")
    func narrowedFromDoesNotOutliveItsQuery() {
        let controller = FacetPanelController()
        controller.invalidate(signature: "q1")
        controller.recordNarrowing(from: 412)
        controller.invalidate(signature: "q1-narrowed")
        #expect(controller.narrowedFrom == 412)

        // A different query: "narrowed from 412" would now be a claim about nothing.
        controller.invalidate(signature: "q2")
        #expect(controller.narrowedFrom == nil)
    }

    @Test("An unavailable pre-count is carried as unavailable, not as zero")
    func narrowedFromCopesWithAnUnknownTotal() {
        let controller = FacetPanelController()
        controller.invalidate(signature: "q1")
        controller.recordNarrowing(from: nil)
        controller.invalidate(signature: "q1-narrowed")
        #expect(controller.narrowedFrom == nil)
    }

    // MARK: - Merge

    @Test("Merging a section preserves the others and updates the bound")
    func mergePreservesOtherSections() {
        let first = ResultSetFacets(
            matchCount: 10,
            years: [FacetBucket(key: "1948", label: "1948", count: 4)], undatedCount: 1,
            volumes: [], people: [], documentTypes: [], editorsFrontMatterCount: 0, provenance: [],
            provenanceCoverage: ProvenanceCoverage(parsed: 0, withRecordGroup: 0, matchCount: 10),
            subjects: [], subjectCoverage: 0, subjectsPrepared: true, bounds: [.years: FacetBound(shown: 1, total: 3)])
        let second = ResultSetFacets(
            matchCount: 10,
            years: [], undatedCount: 0,
            volumes: [FacetBucket(key: "v1", label: "v1", count: 10)], people: [],
            documentTypes: [], editorsFrontMatterCount: 0, provenance: [],
            provenanceCoverage: ProvenanceCoverage(parsed: 0, withRecordGroup: 0, matchCount: 10),
            subjects: [], subjectCoverage: 0, subjectsPrepared: true, bounds: [.volumes: FacetBound(shown: 1, total: 1)])

        let merged = FacetPanelController.merge(second, into: first, section: .volumes)
        #expect(merged.years.count == 1, "the earlier section must survive")
        #expect(merged.undatedCount == 1, "and its undated count with it")
        #expect(merged.volumes.count == 1)
        #expect(merged.bounds[.years] == FacetBound(shown: 1, total: 3))
        #expect(merged.bounds[.volumes] == FacetBound(shown: 1, total: 1))
    }

    /// The line under Document type counts the matches in neither of its rows (the owner's answer 822). It is drawn from the
    /// panel's joined facets, so it would go as soon as another section loaded, and leave two rows that add up to too few.
    @Test("The matches in neither of Document type's rows stay counted while other sections load, and are counted again with the rows")
    func theMatchesInNoRowStayWithTheRows() {
        func facets(_ types: [String: Int], inNoRow: Int) -> ResultSetFacets {
            ResultSetFacets(
                matchCount: 10, years: [], undatedCount: 0, volumes: [], people: [],
                documentTypes: types.map { FacetBucket(key: $0.key, label: $0.key, count: $0.value) },
                editorsFrontMatterCount: inNoRow, provenance: [],
                provenanceCoverage: ProvenanceCoverage(parsed: 0, withRecordGroup: 0, matchCount: 10),
                subjects: [], subjectCoverage: 0, subjectsPrepared: true, bounds: [:])
        }
        let opened = FacetPanelController.merge(facets(["0": 4], inNoRow: 6), into: nil, section: .documentType)
        #expect(opened.editorsFrontMatterCount == 6)
        let years = FacetPanelController.merge(facets([:], inNoRow: 0), into: opened, section: .years)
        #expect(years.documentTypes == opened.documentTypes && years.editorsFrontMatterCount == 6)
        let again = FacetPanelController.merge(facets(["0": 10], inNoRow: 0), into: years, section: .documentType)
        #expect(again.documentTypes.map(\.count) == [10] && again.editorsFrontMatterCount == 0)
    }
}

/// The iOS half of the facet panel (R-1c).
///
/// iOS holds filter state as individual fields rather than macOS's single `SearchParameters`,
/// so its narrowing applier is a separate implementation of the same contract — which means
/// it needs its own tests rather than inheriting macOS's confidence.
///
/// Version history:
///   1.0 — R-1c: initial implementation
///   1.1 — #1686: a Volumes selection outlasts a change of project, as the Mac's facet choice now does
///   1.2 — #1758: a search taken off the screen takes the facet panel's narrowings with it, each while it is as the
///          panel made it, and a chip's ✕ with nothing left to search runs nothing
///   1.3 — #1758: the scope's narrowing, which a working corpus records, is the filters the rows were found under
///   1.4 — #2013 (L57): the reader's own range end is a day in the device's zone, as its picker sets it, where it was a
///          midnight in UTC
@Suite("iOS facet narrowing")
@MainActor
struct IOSFacetNarrowingTests {

    private func makeViewModel() async throws -> (dir: URL, vm: SearchViewModel) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSiOSFacet-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let fts5 = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: fts5, databaseURL: dbURL, volumesDirectory: volDir, concurrencyLimit: 1)
        return (dir, SearchViewModel(searchService: SearchService(fts5Store: fts5, pipeline: pipeline)))
    }

    private func cleanUp(_ dir: URL) { try? FileManager.default.removeItem(at: dir) }

    // MARK: - The applier writes the same fields the filter sheet owns

    @Test("A year narrowing sets an enabled, correctly-bounded date range")
    func yearNarrowing() async throws {
        let (dir, vm) = try await makeViewModel()
        defer { cleanUp(dir) }

        vm.applyFacetNarrowing(.year("1948"))
        #expect(vm.dateRangeEnabled)
        // The bounds must reach the whole year, and must survive the round-trip into the
        // parameters the search actually uses.
        let range = try #require(vm.searchParameters.dateRange)
        #expect(range.earliest == "1948-01-01")
        #expect(range.latest == "1948-12-31")
    }

    @Test("A volume narrowing replaces rather than adds")
    func volumeNarrowingReplaces() async throws {
        let (dir, vm) = try await makeViewModel()
        defer { cleanUp(dir) }

        vm.selectedVolumeIds = ["frus1945v01", "frus1946v02"]
        vm.selectedSubseriesIds = ["1945"]
        vm.applyFacetNarrowing(.volume("frus1948v03"))
        // Unioning would return more documents than the facet row's own count promised.
        #expect(vm.selectedVolumeIds == ["frus1948v03"])
        #expect(vm.selectedSubseriesIds.isEmpty, "a stale subseries would widen the gate back out")
    }

    /// The Mac keeps a Volumes facet's choice across a change of project since #1686 (`FacetVolumeChoiceTests`), as
    /// iPhone and iPad did already: here a facet's volumes are the filter fields' own selection, which a change of
    /// project leaves. `SearchView.applyActiveProject()` sets the scope off and "only new" off, as below; the view is
    /// not driven here, its two assignments are.
    @Test("A Volumes selection outlasts a change of project, and stands over Focus (#1686's iPhone and iPad half)")
    func volumeSelectionOutlastsAProjectChange() async throws {
        let (dir, vm) = try await makeViewModel()
        defer { cleanUp(dir) }

        vm.projectFocusVolumeIds = ["frus1948v01", "frus1948v02", "frus1948v03", "frus1948v04"]
        vm.projectScope = .focus
        #expect(vm.searchParameters.volumeIds == ["frus1948v01", "frus1948v02", "frus1948v03", "frus1948v04"])
        vm.applyFacetSelection(.volumes, keys: ["frus1948v03", "frus1948v02"])
        #expect(vm.searchParameters.volumeIds == ["frus1948v02", "frus1948v03"],
                "a facet's volumes stand over the project's Focus volumes, as a selection in Filters does")

        vm.projectScope = .off
        vm.projectOnlyNew = false
        #expect(vm.searchParameters.volumeIds == ["frus1948v02", "frus1948v03"],
                "a change of project's reset of the scope dropped the facet's volumes")
    }

    @Test("A person narrowing clears the typed ref that would AND with it")
    func personNarrowingClearsTheRefText() async throws {
        let (dir, vm) = try await makeViewModel()
        defer { cleanUp(dir) }

        vm.personRefText = "acheson"
        vm.applyFacetNarrowing(.person(77, label: "Acheson, Dean"))
        #expect(vm.personRollupId == 77)
        #expect(vm.personRefText.isEmpty, "a stale ref would silently undercount")
    }

    /// #1092: the chip must say WHO is filtered, not which slot number holds them.
    @Test("The person chip shows the tapped bucket's name, never the rollup id")
    func personChipShowsName() async throws {
        let (dir, vm) = try await makeViewModel()
        defer { cleanUp(dir) }

        vm.applyFacetNarrowing(.person(77, label: "Acheson, Dean"))
        let chip = try #require(vm.activeNarrowings.first { $0.id == "person" })
        #expect(chip.label == "Acheson, Dean", """
            A chip reading "person #77" names a slot that is renumbered on every rollup \
            rebuild — it means nothing to the reader and stops being the same person after \
            one merge.
            """)
        #expect(!chip.label.contains("77"))
    }

    /// The mapping from a tapped bucket carries the display name into the narrowing.
    @Test("A people bucket's narrowing carries its label")
    func peopleBucketCarriesLabel() {
        let bucket = FacetBucket(key: "77", label: "Acheson, Dean", count: 3)
        #expect(FacetNarrowing.forBucket(bucket, in: .people)
                == .person(77, label: "Acheson, Dean"))
    }

    @Test("A document-type narrowing sets the shared filter field")
    func documentTypeNarrowing() async throws {
        let (dir, vm) = try await makeViewModel()
        defer { cleanUp(dir) }

        vm.applyFacetNarrowing(.documentType(.editorialNotesOnly))
        #expect(vm.documentTypeFilter == .editorialNotesOnly)
        #expect(vm.searchParameters.documentTypeFilter == .editorialNotesOnly)
    }

    // MARK: - The narrowed-by row

    @Test("Every narrowing becomes a visible, clearable chip")
    func narrowingsAreVisibleAndClearable() async throws {
        let (dir, vm) = try await makeViewModel()
        defer { cleanUp(dir) }

        #expect(vm.activeNarrowings.isEmpty)

        vm.applyFacetNarrowing(.year("1948"))
        vm.applyFacetNarrowing(.volume("frus1948v03"))
        vm.applyFacetNarrowing(.person(77, label: "Acheson, Dean"))
        vm.applyFacetNarrowing(.documentType(.documentsOnly))

        let ids = Set(vm.activeNarrowings.map(\.id))
        #expect(ids == ["date", "volume", "person", "type"],
                "a narrowing with no chip is a filter the user cannot see or undo")

        for id in ids { vm.clearNarrowing(id) }
        #expect(vm.activeNarrowings.isEmpty, "every chip must actually clear its filter")
    }

    @Test("Clearing one narrowing leaves the others alone")
    func clearingIsScoped() async throws {
        let (dir, vm) = try await makeViewModel()
        defer { cleanUp(dir) }

        vm.applyFacetNarrowing(.year("1948"))
        vm.applyFacetNarrowing(.volume("frus1948v03"))
        vm.clearNarrowing("date")
        #expect(!vm.dateRangeEnabled)
        #expect(vm.selectedVolumeIds == ["frus1948v03"])
    }

    @Test("The row also reflects filters set in the sheet, not only from facets")
    func rowReflectsSheetFilters() async throws {
        let (dir, vm) = try await makeViewModel()
        defer { cleanUp(dir) }

        // Set the fields directly, as the filter sheet does. The row is derived from live
        // state precisely so it cannot drift from what is actually filtering.
        vm.dateRangeEnabled = true
        vm.documentTypeFilter = .editorialNotesOnly
        #expect(Set(vm.activeNarrowings.map(\.id)) == ["date", "type"])
    }

    /// Row L200: *Include front matter*, turned off in Filters, lit the filter glyph and had no chip, so with Filters closed nothing
    /// on the screen said what was left out or took it back.
    @Test("Front matter left out has a chip, which brings it back, wherever the list can hold front matter")
    func frontMatterLeftOutHasAChip() async throws {
        let (dir, vm) = try await makeViewModel()
        defer { cleanUp(dir) }

        vm.includeFrontMatter = false
        vm.documentTypeFilter = .documentsOnly
        #expect(vm.activeNarrowings.map(\.label) == ["Documents only", "No front matter"])
        // A question to the series finds none, so there it narrows nothing, and the glyph isn't lit for it either.
        vm.searchMode = .meaning
        #expect(vm.activeNarrowings.map(\.id) == ["type"])
        vm.searchMode = .keywords

        vm.clearNarrowing("frontMatter")
        #expect(vm.includeFrontMatter && vm.searchParameters.includeFrontMatter, "the chip's ✕ left front matter out")
        #expect(vm.activeNarrowings.map(\.id) == ["type"], "and took nothing else with it")
        vm.documentTypeFilter = .all
        #expect(!vm.hasActiveFilters)
    }

    /// Who says on the screen what lights the filter glyph (row L218).
    private enum Said {
        /// A chip in *Narrowed by*, by its id.
        case chip(String)
        /// The strip that shows what's searched for, by what it shows.
        case strip(String)
        /// The line over the results that names a set of documents, or the ones left out.
        case line
    }

    /// Until row L218 a project's scope and three switches of *Search Scope* lit the glyph with nothing on the screen to say what
    /// narrowed the search. A filter that is added has its row here, with who says it.
    @Test("Whatever lights the filter glyph is said on the screen, and a chip's ✕ puts it out")
    func whateverLightsTheGlyphIsSaid() async throws {
        let (dir, vm) = try await makeViewModel()
        defer { cleanUp(dir) }
        let documents = ["frus1961-63v05/d87"]
        let causes: [(name: String, set: () -> Void, said: Said)] = [
            ("a project's history", { vm.projectScope = .history }, .chip("project")),
            ("a project's focus", { vm.projectScope = .focus }, .chip("project")),
            ("a range of dates", { vm.dateRangeEnabled = true }, .chip("date")),
            ("years", { vm.facetYearKeys = ["1948"] }, .chip("years")),
            ("a volume", { vm.selectedVolumeIds = ["frus1948v03"] }, .chip("volume")),
            ("a subseries", { vm.selectedSubseriesIds = ["1948"] }, .chip("subseries")),
            ("a person", { vm.personRollupId = 7; vm.personLabel = "Acheson, Dean" }, .chip("person")),
            ("a person's entry in one volume", { vm.personRefText = "p_ADG1" }, .chip("person")),
            ("a tag", { vm.selectedUserTagIds = [UUID()] }, .chip("tag")),
            ("a document type", { vm.documentTypeFilter = .documentsOnly }, .chip("type")),
            ("no document text", { vm.includeDocumentText = false }, .chip("documentText")),
            ("no summaries", { vm.includeSummaries = false }, .chip("summaries")),
            ("no research notes", { vm.includeNotes = false }, .chip("notes")),
            ("no front matter", { vm.includeFrontMatter = false }, .chip("frontMatter")),
            ("a subject area", { vm.subjectBucket = 3 }, .chip("subject")),
            ("a subject", { vm.subjectRef = "t-12"; vm.subjectName = "Containment" }, .chip("subjectRef")),
            ("a saved search's phrase", { vm.phrase = "cold war" }, .strip("cold war")),
            ("a saved search's word's beginning", { vm.prefixWildcard = "contain" }, .strip("contain")),
            ("a saved search's excluded word", { vm.excludedTermsText = "korea" }, .strip("korea")),
            ("a set of documents", { vm.take(handedOver: NamedDocumentSet(record: nil, name: "Berlin", documentKeys: documents)) }, .line),
            ("the documents left out", {
                vm.take(handedOver: nil, leavingOut: ProjectDocumentsLeftOut(documentKeys: documents, asOf: nil))
            }, .line),
        ]
        for cause in causes {
            vm.clearFilters()
            // Clear goes back to what Settings has, and another test may be changing that.
            (vm.includeDocumentText, vm.includeSummaries, vm.includeNotes, vm.documentTypeFilter) = (true, true, true, .all)
            vm.keywords = "berlin"
            try #require(!vm.hasActiveFilters && vm.activeNarrowings.isEmpty, "precondition: nothing narrows the search")
            cause.set()
            #expect(vm.hasActiveFilters, "\(cause.name) doesn't light the glyph")
            switch cause.said {
            case .chip(let id):
                #expect(vm.activeNarrowings.map(\.id) == [id], "\(cause.name): nothing on the screen says what narrows the search")
                vm.clearNarrowing(id)
                #expect(!vm.hasActiveFilters && vm.activeNarrowings.isEmpty, "\(cause.name): the chip's ✕ left the glyph lit")
            case .strip(let words):
                let line = QueryInspector.firstLine(of: vm.searchParameters, indexedVolumeCount: 1)
                #expect(line.showsStrip && line.expression?.displayed?.contains(words) == true, "\(cause.name): the strip doesn't say it")
            case .line:
                #expect(vm.appliedSet != nil || vm.leftOut != nil, "\(cause.name): no line over the results names it")
            }
        }
    }

    @Test("What no search reads doesn't light the glyph: any of these words, and in a question a saved search's words")
    func whatNoSearchReadsIsNotAFilter() async throws {
        let (dir, vm) = try await makeViewModel()
        defer { cleanUp(dir) }
        (vm.includeDocumentText, vm.includeSummaries, vm.includeNotes, vm.documentTypeFilter) = (true, true, true, .all)
        vm.booleanMode = .or
        #expect(!vm.hasActiveFilters, "no search has read it since June 2026")

        (vm.phrase, vm.prefixWildcard, vm.excludedTermsText) = ("cold war", "contain", "korea")
        #expect(vm.hasActiveFilters)
        vm.searchMode = .meaning
        #expect(!vm.hasActiveFilters && vm.activeNarrowings.isEmpty, "a question reads none of the three, and there is no strip to say them")
        vm.projectScope = .history
        #expect(vm.hasActiveFilters && vm.activeNarrowings.map(\.label) == ["Project history"], "a project's scope narrows either search")
    }

    @Test("A chip says which of a project's scopes narrows the search, and whether it leaves out what the project has")
    func aProjectsScopeIsNamed() async throws {
        let (dir, vm) = try await makeViewModel()
        defer { cleanUp(dir) }
        (vm.includeDocumentText, vm.includeSummaries, vm.includeNotes, vm.documentTypeFilter) = (true, true, true, .all)
        vm.projectScope = .focus
        #expect(vm.activeNarrowings.map(\.label) == ["Project focus"])
        vm.projectOnlyNew = true
        #expect(vm.activeNarrowings.map(\.label) == ["Project focus, only new"])
        vm.clearNarrowing("project")
        #expect(vm.projectScope == .off && !vm.projectOnlyNew)
    }

    @Test("An unknown identifier is ignored rather than clearing something else")
    func unknownClearIsANoOp() async throws {
        let (dir, vm) = try await makeViewModel()
        defer { cleanUp(dir) }

        vm.applyFacetNarrowing(.year("1948"))
        vm.clearNarrowing("not-a-dimension")
        #expect(vm.dateRangeEnabled)
    }

    // MARK: - The search's end (#1758)

    /// S1's sitting on an iPad Pro: *"long telegram"* narrowed by the Years facet to 1945, then the
    /// field's ✕. The *Narrowed by 1945* chip stayed over the prompt, and taking it away ran a search
    /// with nothing to search.
    @Test("A search taken off the screen takes the facet panel's narrowings with it, and leaves the sheet's")
    func endingTheSearchTakesTheFacetsNarrowings() async throws {
        let (dir, vm) = try await makeViewModel()
        defer { cleanUp(dir) }

        vm.applyFacetSelection(.years, keys: ["1945"])
        vm.applyFacetNarrowing(.documentType(.documentsOnly))
        // Set as the filter sheet sets it.
        vm.selectedVolumeIds = ["frus1945v05"]
        #expect(Set(vm.activeNarrowings.map(\.id)) == ["years", "type", "volume"])

        vm.endSearchOnScreen()
        #expect(vm.facetYearKeys == nil, "the 1945 chip outlived the search it narrowed")
        #expect(vm.documentTypeFilter == .all)
        #expect(vm.selectedVolumeIds == ["frus1945v05"], "a filter set in the sheet stays between searches")
        #expect(vm.activeNarrowings.map(\.id) == ["volume"])
    }

    @Test("A field the reader changed in the sheet since the facet panel set it is the reader's, and stays")
    func aFieldChangedSinceStays() async throws {
        let (dir, vm) = try await makeViewModel()
        defer { cleanUp(dir) }

        vm.applyFacetNarrowing(.year("1948"))
        vm.applyFacetNarrowing(.volume("frus1948v03"))
        // The sheet moves the date range's end, on a day in the device's zone as its picker sets it (#2013); the volume
        // is left as the panel set it.
        vm.dateRangeEnd = try #require(Calendar.current.date(from: DateComponents(year: 1950, month: 6, day: 30)))
        vm.endSearchOnScreen()
        #expect(vm.dateRangeEnabled, "the reader's own range was taken away with the search")
        #expect(vm.selectedVolumeIds.isEmpty)
    }

    @Test("A chip taken away and then set again in the sheet is the reader's")
    func aChipSetAgainInTheSheetStays() async throws {
        let (dir, vm) = try await makeViewModel()
        defer { cleanUp(dir) }

        vm.applyFacetNarrowing(.volume("frus1948v03"))
        vm.clearNarrowing("volume")
        vm.selectedVolumeIds = ["frus1948v03"]
        vm.endSearchOnScreen()
        #expect(vm.selectedVolumeIds == ["frus1948v03"])
    }

    @Test("Clear Filters and a restored search forget the facet panel's narrowings")
    func clearAndRestoreForgetTheRecord() async throws {
        let (dir, vm) = try await makeViewModel()
        defer { cleanUp(dir) }

        vm.applyFacetNarrowing(.volume("frus1948v03"))
        vm.clearFilters()
        vm.selectedVolumeIds = ["frus1948v03"]
        vm.endSearchOnScreen()
        #expect(vm.selectedVolumeIds == ["frus1948v03"], "Clear Filters left the panel's record behind")

        vm.applyFacetSelection(.years, keys: ["1945"])
        vm.applyParameters(SearchParameters(keywords: "telegram", yearKeys: ["1945"]))
        vm.endSearchOnScreen()
        #expect(vm.facetYearKeys == ["1945"], "a restored search's years are its own")
    }

    @Test("A search taken off the screen empties it back to the prompt")
    func endingTheSearchEmptiesTheScreen() async throws {
        let (dir, vm) = try await makeViewModel()
        defer { cleanUp(dir) }

        vm.keywords = "containment"
        _ = await vm.search()
        #expect(vm.hasSearched)
        vm.searchError = "stale"
        vm.endSearchOnScreen()
        #expect(!vm.hasSearched)
        #expect(vm.results.isEmpty)
        #expect(vm.searchError == nil)
        #expect(vm.userTagCountScope == nil)
    }

    /// With the chip's narrowing gone and nothing else to search, `SearchView.removeNarrowing(_:)`
    /// runs no search: run, it failed with "Enter a keyword, phrase, or prefix to search."
    @Test("With no words and only a year left, there is nothing to run")
    func nothingToRunWithAYearAlone() async throws {
        let (dir, vm) = try await makeViewModel()
        defer { cleanUp(dir) }

        vm.applyFacetSelection(.years, keys: ["1945"])
        #expect(!vm.hasRunnableQuery(in: .keywords))
        vm.applyFacetNarrowing(.person(77, label: "Acheson, Dean"))
        #expect(vm.hasRunnableQuery(in: .keywords), "a person runs on its own")
        vm.clearNarrowing("person")
        #expect(!vm.hasRunnableQuery(in: .keywords))
    }

    // MARK: - What a capture records (#1758)

    /// A working corpus records what narrowed the rows it holds, read from the filters they were
    /// found under: a filter set in the sheet since, which waits for the next search, is not theirs.
    @Test("The scope's narrowing is the filters the rows were found under, not the sheet's since")
    func narrowingIsTheRowsOwn() async throws {
        let (dir, vm) = try await makeViewModel()
        defer { cleanUp(dir) }

        #expect(vm.resultSetScope.narrowing.isEmpty, "no rows, nothing narrowed")
        // Every field searched and every type, whatever the test host's search defaults say.
        vm.includeDocumentText = true
        vm.includeSummaries = true
        vm.includeNotes = true
        vm.includeFrontMatter = true
        vm.documentTypeFilter = .all
        vm.keywords = "long telegram"
        vm.applyFacetSelection(.years, keys: ["1945"])
        _ = await vm.search()
        #expect(vm.resultSetScope.narrowing == ["year 1945"])
        #expect(vm.resultSetScope.captureProvenanceDescription == "Search results (year 1945)")

        vm.documentTypeFilter = .editorialNotesOnly
        #expect(vm.resultSetScope.narrowing == ["year 1945"], "a filter not yet run is not the rows'")
        _ = await vm.search()
        #expect(vm.resultSetScope.narrowing == ["year 1945", "editorial notes only"])
    }

    // MARK: - The honest total

    /// iOS has never held a whole-query count. Reporting the fetched count as the total at
    /// the cap would be the same lie the Q-M2 work removed from macOS.
    @Test("At the fetch cap the facet total is unavailable, not the cap")
    func totalIsUnavailableAtTheCap() async throws {
        let (dir, vm) = try await makeViewModel()
        defer { cleanUp(dir) }

        #expect(vm.totalMatchCountForFacets == 0, "an empty result set is a known zero")

        // The rule itself, at the boundary. Asserting only the empty case — or only the cap
        // constant — cannot tell the rule from "just return the fetched count": a mutation
        // doing exactly that passed until this was added.
        #expect(SearchViewModel.facetTotal(fetched: 0, cap: 1_000) == 0)
        #expect(SearchViewModel.facetTotal(fetched: 999, cap: 1_000) == 999)
        #expect(SearchViewModel.facetTotal(fetched: 1_000, cap: 1_000) == nil,
                "at the cap the real total is unknown — reporting 1,000 as the total is the lie")
        #expect(SearchViewModel.facetTotal(fetched: 1_001, cap: 1_000) == nil)
    }
}

/// A Volumes facet's choice across a change of project on the Mac (#1686).
///
/// A facet writes the Mac window's parameters alone, and a change of project derived the volume gate from the filter
/// view model again, so the search ran over the volumes chosen in Filters, or every volume, and the facet's choice was
/// gone. `MacSearchViewModel.applyProjectScope()` now asks `FacetVolumeChoice.volumeGate(_:choice:derived:)`, driven
/// here. The view model is compiled for the Mac alone and this target runs on iOS, so its calls are read in
/// `SearchResultRouteTests.macProjectChangeKeepsAFacetsVolumes`, and the window was walked in the check copy.
///
/// Version history:
///   1.0 — #1686: initial implementation
@Suite("A Volumes facet's choice across a change of project (#1686)")
struct FacetVolumeChoiceTests {

    /// Two volumes a reader chose in the Volumes facet of a search in the 1961–63 volumes.
    private let chosen = ["frus1961-63v05", "frus1961-63v11"]

    /// A project's Focus volumes, of which the facet's two are a part.
    private let focus = ["frus1961-63v01", "frus1961-63v05", "frus1961-63v11", "frus1961-63v14"]

    @Test("A change of project keeps a facet's volumes while the gate still holds them")
    func aChangeOfProjectKeepsTheChoice() {
        let choice = FacetVolumeChoice(volumeIds: chosen)
        #expect(FacetVolumeChoice.volumeGate(chosen, choice: choice, derived: nil) == chosen,
                "every volume, the filter view model's scope, replaced the facet's choice")
        #expect(FacetVolumeChoice.volumeGate(chosen, choice: choice, derived: ["frus1961-63v07"]) == chosen,
                "the volume chosen in Filters before the facet replaced the facet's choice")
    }

    @Test("A facet's volumes stand over a project's Focus volumes, as a selection in Filters does")
    func theChoiceStandsOverFocus() {
        #expect(FacetVolumeChoice.volumeGate(chosen, choice: FacetVolumeChoice(volumeIds: chosen),
                                             derived: focus) == chosen)
    }

    @Test("A gate something else has written since is derived again")
    func anotherWriterEndsTheChoice() {
        // The facet chose two volumes; an edit in Filters then cleared them, under Focus, so the gate is the
        // Focus volumes. A change of project sets the scope off, and the Focus volumes go with it.
        #expect(FacetVolumeChoice.volumeGate(focus, choice: FacetVolumeChoice(volumeIds: chosen), derived: nil) == nil,
                "a facet's choice that is no longer the gate was put back")
    }

    @Test("With no choice remembered, the gate is the derived one")
    func noChoiceDerivesTheGate() {
        #expect(FacetVolumeChoice.volumeGate(focus, choice: nil, derived: nil) == nil,
                "leaving Focus kept its volumes")
        #expect(FacetVolumeChoice.volumeGate(nil, choice: nil, derived: focus) == focus)
    }

    @Test("A facet that cleared the volume gate keeps it clear")
    func aClearedGateStaysClear() {
        // A Volumes selection that excludes every volume listed clears the gate (`FacetSelectionApplier`).
        #expect(FacetVolumeChoice.volumeGate(nil, choice: FacetVolumeChoice(volumeIds: nil),
                                             derived: ["frus1961-63v07"]) == nil)
    }
}
