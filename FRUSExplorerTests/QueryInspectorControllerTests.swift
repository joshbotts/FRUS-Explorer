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
///   1.2 — L122, the fix: the view's sentence is read as the hosts now build it, from the decomposition of the search on
///         screen (`zeroResultDecomposition(for:)`), and asserted whole; a count with no inspection is kept, so
///         `decompositionNeedsAnInspection` gives way to a first inspection of other terms clearing it; a second document
///         lets a two-term search find nothing while each term matches, which is told so only once counted
///   1.3 — 2026-12-31 (row L200, #2388): the strip is up in the turn that sends a search, its counts follow, and the blame of a
///         search that found nothing stays right through both; and both hosts put it up where they send one
@Suite("Query inspector controller")
@MainActor
struct QueryInspectorControllerTests {

    /// d1 carries *containment* and *europe*; d2 carries *strait*, so `containment strait` finds nothing though each of
    /// its terms matches on its own. Nothing carries *formosa*.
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
        <div type="document" xml:id="d2">
          <head>2. Telegram</head>
          <p>The strait crisis tested the alliance.</p>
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

    /// Until L122 this was "Decomposition without an inspection leaves no blame behind": the decomposition did nothing
    /// before the first inspection, since the refresh that produced it cleared any blame, and nothing ran it again. That
    /// refresh now keeps a count of the terms it shows (`aCountBeforeTheFirstInspectionIsKept`), and still clears a count
    /// of other terms, which this pins.
    @Test("A first inspection of other terms clears a count that finished before it")
    func aFirstInspectionOfOtherTermsClearsTheCount() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }

        let controller = QueryInspectorController()
        await controller.decomposeZeroResult(parameters: SearchParameters(keywords: "formosa"),
                                             service: service)
        #expect(controller.emptyConjuncts.map(\.text) == ["formosa"], "precondition: counted with no inspection")
        await controller.refresh(parameters: SearchParameters(keywords: "europe"),
                                 service: service, indexedVolumeCount: 1)
        #expect(controller.emptyConjuncts.isEmpty, "the field no longer holds formosa")
    }

    // MARK: - What the zero-result view says (L122)

    /// The sentence the zero-result view shows under its heading for the search `submitted`, as both hosts build it:
    /// `QueryZeroResultView` reads the controller's decomposition of the search on screen, `zeroResultDecomposition(for:)`,
    /// through `ZeroResultCopy.explanation(for:)`.
    ///
    /// At L122's base, where the first five tests below were written to fail, it read the controller's blame and its
    /// inspection's operands, as the view did then, and `submitted` reached nothing.
    private func zeroResultSentence(_ controller: QueryInspectorController, submitted: SearchParameters) -> String? {
        ZeroResultCopy.explanation(for: controller.zeroResultDecomposition(for: submitted))
    }

    /// What the view says of a one-term search whose term matches nothing.
    private let formosaAlone = "“formosa” matches no document in your current scope."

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
        #expect(zeroResultSentence(controller, submitted: search) == formosaAlone)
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
        #expect(zeroResultSentence(controller, submitted: search) == formosaAlone)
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
        #expect(sentence.hasPrefix("“formosa” "), "precondition: the blame names formosa")
        #expect(!sentence.contains("other terms"), "formosa is the whole query")
        #expect(sentence == formosaAlone)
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

        // Once each is counted, each is told of its own terms, and the search before it is no longer told anything.
        let others = " Each of the other terms you searched for matches documents on its own."
        await controller.decomposeZeroResult(parameters: next, service: service)
        #expect(zeroResultSentence(controller, submitted: next) == "“zzzq” matches no document in your current scope." + others)
        #expect(zeroResultSentence(controller, submitted: measured) == nil, "the count held is the new search's")
        await controller.decomposeZeroResult(parameters: narrowed, service: service)
        #expect(zeroResultSentence(controller, submitted: narrowed)
                == "“formosa” matches no document in your current scope." + others)
    }

    /// L122: the combination sentence is a finding, that each term matches documents on its own, so it waits for the
    /// count that finds it, and it is told again after a filter change only once the same words are counted under it.
    /// The filter change's own refresh keeps that count, as #1297 round 2 (A4) keeps a blame.
    @Test("L122: terms that each match but never together are told so once counted, and again after a filter change")
    func aCombinationIsToldOnlyOnceCounted() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }
        let combination = "Each term you searched for matches documents on its own, but no document matches your whole query."
        var search = SearchParameters(keywords: "containment strait")
        #expect(try await service.searchCount(parameters: search) == 0, "precondition: no document holds both")
        let controller = QueryInspectorController()
        await controller.refresh(parameters: search, service: service, indexedVolumeCount: 1)
        #expect(zeroResultSentence(controller, submitted: search) == nil, "not counted yet")
        await controller.decomposeZeroResult(parameters: search, service: service)
        #expect(controller.emptyConjuncts.isEmpty, "precondition: each term matches on its own")
        #expect(zeroResultSentence(controller, submitted: search) == combination)

        search.volumeIds = ["vol1"]
        #expect(zeroResultSentence(controller, submitted: search) == nil, "not counted under the new filter yet")
        await controller.decomposeZeroResult(parameters: search, service: service)
        await controller.refresh(parameters: search, service: service, indexedVolumeCount: 1)
        #expect(zeroResultSentence(controller, submitted: search) == combination,
                "the same words under the new filter, counted, and kept by the refresh that follows")
    }

    // MARK: - A search is sent (row L200, #2388)

    /// The strip came in a third of a second after the last key, over results that were up already, and moved them down. Nothing
    /// here waits before the first look: a strip that needed the index, or a later turn, wouldn't be there.
    @Test("The strip's first line is up in the turn that sends the search, and its counts follow")
    func theStripComesWithTheSearch() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }
        let controller = QueryInspectorController()
        #expect(controller.inspection == nil, "precondition: a first search, with no strip up")

        let search = SearchParameters(keywords: "containment europe")
        let lookup = controller.searchSent(parameters: search, service: service, indexedVolumeCount: 7)
        let first = try #require(controller.inspection, "no strip in the turn that sent the search")
        let runs = try await service.matchExpressions(for: search).corpus
        #expect(first.showsStrip)
        #expect(first.expression?.displayed == runs, "the line is the expression the search runs")
        #expect(first.indexedVolumeCount == 7)
        #expect(first.operands.map(\.operand.text) == ["containment", "europe"])
        #expect(first.operands.allSatisfy { $0.awaitsCount },
                "nothing has looked the terms up yet, and the strip doesn't say that they have no count")

        await lookup?.value
        let whole = try #require(controller.inspection)
        #expect(whole.operands.allSatisfy { !$0.awaitsCount && $0.stem != nil && $0.corpusDocumentFrequency != nil },
                "the counts came with the lookup, with no wait for the typing to settle")
        #expect(whole.expression == first.expression, "under the same line")
    }

    @Test("A search whose strip is up already has nothing to do, and one with no index open does nothing")
    func aStripThatIsUpIsLeftAlone() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }
        let controller = QueryInspectorController()
        let search = SearchParameters(keywords: "europe")
        #expect(controller.searchSent(parameters: search, service: nil, indexedVolumeCount: 1) == nil)
        #expect(controller.inspection == nil, "a strip with no index would wait for its counts for good")

        // The typing settled before Return, as it does for a slow typist.
        await controller.refresh(parameters: search, service: service, indexedVolumeCount: 1)
        await controller.loadScopedCounts(parameters: search, service: service)
        let shown = controller.inspection
        #expect(shown?.operands.first?.scopedCount == 1, "precondition: the reader has asked for the counts in scope")
        #expect(controller.searchSent(parameters: search, service: service, indexedVolumeCount: 1) == nil)
        #expect(controller.inspection == shown, "the counts the reader asked for would have gone")
    }

    /// Two searches in quick succession: the first one's lookup ends after the second's line is up.
    @Test("A lookup that ends after another search was sent leaves the newer one's strip")
    func anOlderLookupIsDropped() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }
        let controller = QueryInspectorController()
        let older = controller.searchSent(parameters: SearchParameters(keywords: "containment"), service: service,
                                          indexedVolumeCount: 1)
        let newer = controller.searchSent(parameters: SearchParameters(keywords: "strait"), service: service,
                                          indexedVolumeCount: 1)
        await older?.value
        #expect(controller.inspection?.operands.map(\.operand.text) == ["strait"], "the older search's words came back over the newer's")
        await newer?.value
        #expect(controller.inspection?.operands.map(\.operand.text) == ["strait"])
        #expect(controller.inspection?.operands.first?.awaitsCount == false)
    }

    /// L122's rule, with the strip now up before the search has run: the page that finds nothing blames the word that search held.
    /// The strip going up holds the new terms from that moment, so the refresh after it sees no edit, and has nothing to clear.
    @Test("A search that's sent takes the last one's blame down, and its own stays through the refresh that follows")
    func theBlameIsTheSentSearchs() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }
        let controller = QueryInspectorController()
        let last = SearchParameters(keywords: "formosa europe")
        controller.searchSent(parameters: last, service: service, indexedVolumeCount: 1)
        await controller.decomposeZeroResult(parameters: last, service: service)
        #expect(controller.emptyConjuncts.map(\.text) == ["formosa"], "precondition: formosa is blamed")

        let next = SearchParameters(keywords: "zzzq")
        let lookup = controller.searchSent(parameters: next, service: service, indexedVolumeCount: 1)
        #expect(controller.emptyConjuncts.isEmpty, "the search that's sent holds no formosa")
        await controller.decomposeZeroResult(parameters: next, service: service)
        await lookup?.value
        await controller.refresh(parameters: next, service: service, indexedVolumeCount: 1)
        #expect(controller.emptyConjuncts.map(\.text) == ["zzzq"], "the refresh wiped what the search had measured")
        #expect(zeroResultSentence(controller, submitted: next) == "“zzzq” matches no document in your current scope.")

        // The same words under a new filter keep the blame until their own count comes, as before.
        var narrowed = next
        narrowed.volumeIds = ["vol1"]
        controller.searchSent(parameters: narrowed, service: service, indexedVolumeCount: 1)
        #expect(controller.emptyConjuncts.map(\.text) == ["zzzq"])
    }

    @Test("Counts in scope wait for the terms to be looked up, so that they're added to what the index said")
    func countsInScopeWaitForTheLookup() async throws {
        let (dir, service) = try await makeFixture()
        defer { cleanUp(dir) }
        let controller = QueryInspectorController()
        let search = SearchParameters(keywords: "containment")
        let lookup = controller.searchSent(parameters: search, service: service, indexedVolumeCount: 1)
        await controller.loadScopedCounts(parameters: search, service: service)
        await lookup?.value
        #expect(controller.inspection?.operands.first?.stem == "contain", "the stem was lost under the counts")
        await controller.loadScopedCounts(parameters: search, service: service)
        #expect(controller.inspection?.operands.first?.scopedCount == 1)
        #expect(controller.inspection?.operands.first?.stem == "contain")
    }

    /// Where each host sends a search: `runSearch()` on iPhone and iPad, which every entry point goes through, and the Mac
    /// window's one search task. The strip has to go up first, before anything there waits.
    @Test("Both hosts put the strip up where they send a search, before they wait for anything")
    func bothHostsPutTheStripUpFirst() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        for (host, opening, runs, parameters) in [
            ("FRUSExplorer/Search/SearchView.swift", "private func runSearch() async {", "vm.search()", "vm.searchParameters"),
            ("FRUSExplorer/App/SearchSheet.swift", ".task(id: searchVM.searchTrigger) {",
             "searchVM.performSearch(service: appState.searchService)", "searchVM.liveSearchParameters")
        ] {
            let source = try String(contentsOf: root.appendingPathComponent(host), encoding: .utf8)
            // What stands between the opening and the first wait after it, for the one place that runs the search.
            let sends = source.components(separatedBy: opening).dropFirst().compactMap { rest -> String? in
                guard let wait = rest.range(of: "await ") else { return nil }
                return rest[wait.upperBound...].hasPrefix(runs) ? String(rest[..<wait.lowerBound]) : nil
            }
            try #require(sends.count == 1, "\(host): \(sends.count) places wait first for «\(runs)» after «\(opening)»")
            let before = sends[0].split(whereSeparator: \.isWhitespace).joined(separator: " ")
            #expect(before.contains("inspectorController.searchSent(parameters: \(parameters), service: appState.searchService,"),
                    "\(host): the strip doesn't go up before the search runs, for the field's words: \(before)")
            #expect(source.components(separatedBy: "inspectorController.searchSent(").count == 2, "\(host): once")
        }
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
