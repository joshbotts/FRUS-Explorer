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

/// The Query Inspector's controller: what it refreshes, and what it refuses to (Q-2b).
///
/// The interesting behaviour here is *restraint*. The cheap pass may run on typing; the
/// expensive one must not. A controller that quietly ran a query per operand on every
/// keystroke would look fine in a fixture and make the app unusable at 314k documents.
///
/// Version history:
///   1.0 — Q-2b: initial implementation
///   1.1 — L122: what the zero-result view may say, shown first: nothing about a term before its count finishes, a blame
///         that survives the refresh of the text it measured and a count that lands before the first inspection, no
///         "rest of your query" beside a one-term search's blame, and a blame shown only for the search it measured
@Suite("Query inspector controller")
@MainActor
struct QueryInspectorControllerTests {

    private func makeFixture() async throws -> (dir: URL, service: SearchService) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSCtl-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        try """
        <?xml version="1.0"?>
        <TEI><text><body>
        <div type="document" xml:id="d1">
          <head>1. Memorandum</head>
          <p>The doctrine of containment shaped policy toward europe.</p>
        </div>
        </body></text></TEI>
        """.data(using: .utf8)!.write(to: volDir.appendingPathComponent("vol1.xml"))

        let fts5 = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: fts5, databaseURL: dbURL, volumesDirectory: volDir, concurrencyLimit: 1)
        try await pipeline.indexVolume("vol1")
        return (dir, SearchService(fts5Store: fts5, pipeline: pipeline))
    }

    private func cleanUp(_ dir: URL) { try? FileManager.default.removeItem(at: dir) }

    // MARK: - The cheap pass

    @Test("A refresh populates the inspection but runs no search")
    func refreshIsCheap() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }

        let controller = QueryInspectorController()
        await controller.refresh(parameters: SearchParameters(keywords: "containment europe"),
                                 service: service, indexedVolumeCount: 1)

        let inspection = try #require(controller.inspection)
        #expect(inspection.operands.count == 2)
        #expect(inspection.operands.allSatisfy { $0.scopedCount == nil },
                "the cheap pass must not have run a per-operand search")
        #expect(inspection.operands.allSatisfy { $0.corpusDocumentFrequency != nil },
                "but it must have done the free vocabulary lookups")
    }

    @Test("Refreshing with no service is a no-op rather than a crash")
    func noServiceIsSafe() async {
        let controller = QueryInspectorController()
        await controller.refresh(parameters: SearchParameters(keywords: "x"),
                                 service: nil, indexedVolumeCount: 0)
        #expect(controller.inspection == nil)
    }

    /// A stale decomposition would blame a term the researcher has since edited away.
    @Test("A new refresh clears the previous decomposition")
    func refreshClearsStaleBlame() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }

        let controller = QueryInspectorController()
        let empty = SearchParameters(keywords: "europe formosa")
        await controller.refresh(parameters: empty, service: service, indexedVolumeCount: 1)
        await controller.decomposeZeroResult(parameters: empty, service: service)
        #expect(!controller.emptyConjuncts.isEmpty, "formosa should be blamed")

        await controller.refresh(parameters: SearchParameters(keywords: "europe"),
                                 service: service, indexedVolumeCount: 1)
        #expect(controller.emptyConjuncts.isEmpty,
                "the blame must not survive into a query that no longer contains the term")
    }

    // MARK: - The expensive pass

    @Test("Scoped counts fill in on demand, preserving the rest of the inspection")
    func scopedCountsFillIn() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }

        let controller = QueryInspectorController()
        let params = SearchParameters(keywords: "containment europe")
        await controller.refresh(parameters: params, service: service, indexedVolumeCount: 7)
        await controller.loadScopedCounts(parameters: params, service: service)

        let inspection = try #require(controller.inspection)
        #expect(inspection.operands.allSatisfy { $0.scopedCount != nil })
        #expect(inspection.indexedVolumeCount == 7, "the denominator must survive the update")
        #expect(inspection.expression != nil, "so must the expression")
        #expect(inspection.operands.allSatisfy { $0.stem != nil },
                "and the stems, which the expensive pass does not recompute")
    }

    @Test("Loading scoped counts before any inspection exists is a no-op")
    func scopedCountsNeedAnInspection() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }

        let controller = QueryInspectorController()
        await controller.loadScopedCounts(parameters: SearchParameters(keywords: "x"),
                                          service: service)
        #expect(controller.inspection == nil)
        #expect(!controller.isCountingScoped)
    }

    @Test("The counting flag is cleared even when the pass finishes")
    func countingFlagIsCleared() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }

        let controller = QueryInspectorController()
        let params = SearchParameters(keywords: "containment")
        await controller.refresh(parameters: params, service: service, indexedVolumeCount: 1)
        await controller.loadScopedCounts(parameters: params, service: service)
        #expect(!controller.isCountingScoped, "a stuck flag hides the button forever")
    }

    // MARK: - Decomposition

    @Test("Decomposition names the empty conjunct")
    func decompositionNamesTheCulprit() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }

        let controller = QueryInspectorController()
        let params = SearchParameters(keywords: "europe formosa")
        await controller.refresh(parameters: params, service: service, indexedVolumeCount: 1)
        await controller.decomposeZeroResult(parameters: params, service: service)
        #expect(controller.emptyConjuncts.map(\.text) == ["formosa"])
    }

    @Test("Decomposition without an inspection leaves no blame behind")
    func decompositionNeedsAnInspection() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }

        let controller = QueryInspectorController()
        await controller.decomposeZeroResult(parameters: SearchParameters(keywords: "formosa"),
                                             service: service)
        #expect(controller.emptyConjuncts.isEmpty)
    }

    // MARK: - What the zero-result view says (L122)

    /// The sentence the zero-result view shows under its heading for the search `submitted`, as both hosts build it:
    /// `QueryZeroResultView` 1.2 reads the controller's blame and its inspection's operands, and `submitted` reaches
    /// nothing.
    private func zeroResultSentence(_ controller: QueryInspectorController, submitted: SearchParameters) -> String? {
        ZeroResultCopy.explanation(emptyTerms: controller.emptyConjuncts.map(\.text),
                                   hasOperands: controller.inspection?.hasOperands ?? false)
    }

    /// L122, shown first: the zero-result view said "Each of your terms matches documents on its own, but no single
    /// document matches their combination." whenever the controller held no blame, which is also its state before the
    /// decomposition of the search that found nothing has finished. Nothing has counted the term yet, and a one-term
    /// search can't be a combination.
    @Test("L122: before its count finishes, a one-term search that found nothing is told nothing about its term")
    func aSearchNotYetCountedClaimsNothing() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }
        let search = SearchParameters(keywords: "formosa")
        #expect(try await service.searchCount(parameters: search) == 0, "precondition: the search finds nothing")

        let controller = QueryInspectorController()
        await controller.refresh(parameters: search, service: service, indexedVolumeCount: 1)
        #expect(controller.inspection?.operands.count == 1, "precondition: the field holds one term")
        #expect(zeroResultSentence(controller, submitted: search) == nil,
                "nothing has counted formosa on its own yet, so the view says nothing about it")
    }

    /// L122, shown first, Copy-6m's census: after a search that found something, a one-term search that finds nothing.
    /// Its decomposition finishes first, and the inspector's refresh for the text that was searched lands after it,
    /// because that refresh waits for typing to settle. The refresh cleared the blame whenever the field's terms had moved
    /// since its previous inspection, so it wiped a blame measured for the very terms the field now holds, and the view
    /// fell back to the combination sentence. On the census's small index the count always won that race.
    @Test("L122: a blame measured for the terms the field now holds survives the field's refresh")
    func theRefreshOfTheSearchedTextKeepsItsBlame() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }
        let controller = QueryInspectorController()
        await controller.refresh(parameters: SearchParameters(keywords: "containment"),
                                 service: service, indexedVolumeCount: 1)

        let search = SearchParameters(keywords: "formosa")
        await controller.decomposeZeroResult(parameters: search, service: service)
        await controller.refresh(parameters: search, service: service, indexedVolumeCount: 1)
        #expect(controller.emptyConjuncts.map(\.text) == ["formosa"],
                "the refresh shows the terms the blame was measured for, so the blame stands")
    }

    /// L122, shown first: the decomposition waited for an inspection and did nothing without one, and nothing ran it
    /// again when the inspection arrived. So a search that found nothing before the first refresh settled, such as a
    /// window opened with its search, was never counted, and its view said every term matches on its own.
    @Test("L122: a count that finishes before the first inspection is kept by that inspection")
    func aCountBeforeTheFirstInspectionIsKept() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }
        let controller = QueryInspectorController()
        let search = SearchParameters(keywords: "formosa")
        await controller.decomposeZeroResult(parameters: search, service: service)
        await controller.refresh(parameters: search, service: service, indexedVolumeCount: 1)
        #expect(controller.emptyConjuncts.map(\.text) == ["formosa"],
                "the first inspection shows the terms the count measured")
    }

    /// L122, shown first: a one-term search's blame ended "The rest of your query isn’t the problem.", where the term is
    /// the whole query.
    @Test("L122: a one-term search's blame names no rest of the query")
    func aOneTermBlameNamesNoRest() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }
        let controller = QueryInspectorController()
        let search = SearchParameters(keywords: "formosa")
        await controller.refresh(parameters: search, service: service, indexedVolumeCount: 1)
        await controller.decomposeZeroResult(parameters: search, service: service)
        let sentence = try #require(zeroResultSentence(controller, submitted: search))
        #expect(sentence.hasPrefix("formosa "), "precondition: the blame names formosa")
        #expect(!sentence.contains("rest of your query"), "formosa is the whole query")
    }

    /// L122, shown first: the view showed whatever blame the controller held, for whatever search was on screen. A new
    /// search submitted before the field's refresh settled was given the last search's blame, a term it never held
    /// (#1297's rule), and a filter change the blame measured under the filter before it, until the new count finished.
    @Test("L122: a blame is shown only for the search it measured")
    func aBlameIsShownOnlyForTheSearchItMeasured() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }
        let controller = QueryInspectorController()
        let measured = SearchParameters(keywords: "formosa europe")
        await controller.refresh(parameters: measured, service: service, indexedVolumeCount: 1)
        await controller.decomposeZeroResult(parameters: measured, service: service)
        #expect(controller.emptyConjuncts.map(\.text) == ["formosa"], "precondition: formosa is blamed")
        #expect(zeroResultSentence(controller, submitted: measured) != nil, "precondition: the search it measured is told")

        let next = SearchParameters(keywords: "zzzq europe")
        #expect(try await service.searchCount(parameters: next) == 0, "precondition: the new search finds nothing")
        #expect(zeroResultSentence(controller, submitted: next) == nil,
                "the new search holds no formosa, and nothing has counted its own terms yet")

        var narrowed = measured
        narrowed.volumeIds = ["vol1"]
        #expect(zeroResultSentence(controller, submitted: narrowed) == nil,
                "nothing has counted formosa under the new filter yet")
    }

    // MARK: - The debounce

    /// Not a timing test — those are flaky. This pins the constant against the band the
    /// design asks for, so a careless edit to "0" (making every keystroke a query burst)
    /// or to something long enough to feel broken fails here.
    @Test("The debounce is in the band the design specifies")
    func debounceIsInBand() {
        #expect(QueryInspectorController.debounce >= .milliseconds(150),
                "shorter and a fast typist triggers a lookup per character")
        #expect(QueryInspectorController.debounce <= .milliseconds(600),
                "longer and the expression stops feeling connected to the typing")
    }
}
