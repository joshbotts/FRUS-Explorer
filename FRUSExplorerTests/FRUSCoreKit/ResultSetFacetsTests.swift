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
// The package builds FTS5Store as a module of its own; Xcode compiles it into the app.
#if canImport(FTS5Store)
import FTS5Store
#endif

/// Facet aggregation over a result set (R-1a).
///
/// ## Two kinds of test here, and the second kind is the unusual one
/// The correctness tests assert counts against a fixture. The **plan** tests assert which
/// query plan SQLite chose, because that is the only thing a small fixture can prove about
/// cost: driven from the match set an aggregate is a rowid seek, and written the natural way
/// the same query becomes a 1.8 GB table scan — measured at 0.001 s versus 11.07 s over the
/// *same* 350 matches. On forty documents both are instant. Only the plan distinguishes them,
/// so `SCAN dc` in a plan is the bug.
///
/// Version history:
///   1.0 — R-1a: initial implementation
///   1.1 — FRUS Explorer Light: the search service's `resultSetFacets(parameters:request:documentKeys:)`
///          equals the pipeline's aggregation by both routes
@Suite("Result-set facets")
struct ResultSetFacetsTests {

    // MARK: - Fixture

    /// Twelve documents with deliberately uneven distributions, so a facet that silently
    /// returned the whole corpus, or lost its ordering, or counted rows instead of
    /// documents, would show up as a wrong number rather than a plausible one.
    ///
    /// - `containment` appears in 8; `europe` in 6; both in 4.
    /// - Dates span 1946–1949, weighted to 1948, with two documents undated.
    /// - Half are editorial notes.
    private func makeVolumeXML(volume: String, ids: Range<Int>) -> String {
        var xml = "<?xml version=\"1.0\"?>\n<TEI><text><body>\n"
        for index in ids {
            let kind = index.isMultiple(of: 2) ? "document" : "editorialNote"
            // Two documents (index 10, 11) get no <dateline>, so they are undated.
            let dated = index < 10
            let year = [1946, 1947, 1948, 1948, 1948, 1949][index % 6]
            let terms = index < 8 ? "containment" : "rollback"
            let extra = index % 2 == 0 && index < 6 ? " and europe" : (index < 8 ? " and europe" : "")
            xml += """
            <div type="\(kind)" xml:id="d\(index)">
              <head>\(index + 1). Item \(index)</head>
            \(dated ? "  <dateline>Washington, \(year)</dateline>\n" : "")  <p>The doctrine of \(terms)\(extra) shaped policy.</p>
            </div>

            """
        }
        xml += "</body></text></TEI>"
        return xml
    }

    private func makeFixture() async throws
        -> (dir: URL, service: SearchService, pipeline: IndexingPipeline) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSFacet-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        // Two volumes, so the volume facet has something to rank.
        try makeVolumeXML(volume: "vol1", ids: 0..<8).data(using: .utf8)!
            .write(to: volDir.appendingPathComponent("vol1.xml"))
        try makeVolumeXML(volume: "vol2", ids: 8..<12).data(using: .utf8)!
            .write(to: volDir.appendingPathComponent("vol2.xml"))

        let fts5 = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: fts5, databaseURL: dbURL, volumesDirectory: volDir, concurrencyLimit: 1)
        try await pipeline.indexVolume("vol1")
        try await pipeline.indexVolume("vol2")
        return (dir, SearchService(fts5Store: fts5, pipeline: pipeline), pipeline)
    }

    private func cleanUp(_ dir: URL) { try? FileManager.default.removeItem(at: dir) }

    private func facets(
        _ pipeline: IndexingPipeline, _ service: SearchService,
        query: String, request: FacetRequest = .all,
        configure: (inout SearchParameters) -> Void = { _ in }
    ) async throws -> ResultSetFacets {
        var params = SearchParameters(keywords: query)
        configure(&params)
        let expressions = try await service.matchExpressions(for: params)
        return try await pipeline.resultSetFacets(
            corpusMatch: expressions.corpus, userContentMatch: expressions.userContent,
            filters: await service.filtersForTesting(params), request: request)
    }

    /// Facets over an explicit key set — the meaning-search route, which has no MATCH.
    private func facets(
        _ pipeline: IndexingPipeline, keys: [(volumeId: String, documentId: String)],
        request: FacetRequest = .all
    ) async throws -> ResultSetFacets {
        try await pipeline.resultSetFacets(
            corpusMatch: nil, userContentMatch: nil, filters: SearchSQLFilters(),
            request: request, documentKeys: keys)
    }

    // MARK: - Facets over a key set (the meaning-search route)

    /// **The property the whole feature rests on: one emitter, two ways in.**
    ///
    /// A meaning search has no FTS expression, so its facets are computed from the keys it
    /// returned. If that path aggregated differently from the match path, the panel would be
    /// trading one wrong set of numbers for another. Here the same documents are described both
    /// ways — by MATCH, and by handing over exactly the keys that match produced — and every
    /// bucket must agree.
    @Test("Facets over a key set equal facets over the match that produced those keys")
    func keySetFacetsEqualMatchFacets() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        for query in ["containment", "europe", "containment europe"] {
            let viaMatch = try await facets(pipeline, service, query: query)
            let results = try await service.search(parameters: SearchParameters(keywords: query))
            let keys = results.map { (volumeId: $0.volumeId, documentId: $0.documentId) }
            #expect(!keys.isEmpty, "the fixture must match something for \(query) to prove anything")

            let viaKeys = try await facets(pipeline, keys: keys)
            #expect(viaKeys.matchCount == viaMatch.matchCount, "match count differs for \(query)")
            #expect(viaKeys.years == viaMatch.years, "year buckets differ for \(query)")
            #expect(viaKeys.undatedCount == viaMatch.undatedCount, "undated differs for \(query)")
            #expect(viaKeys.volumes == viaMatch.volumes, "volume buckets differ for \(query)")
            #expect(viaKeys.documentTypes == viaMatch.documentTypes,
                    "document-type buckets differ for \(query)")
        }
    }

    /// The counts describe the keys handed over, not the corpus — so a subset is a smaller answer.
    ///
    /// This is what makes a facet row actionable in meaning mode: the backend takes the global
    /// top-N and filters afterwards, so narrowing to a bucket returns exactly that bucket's
    /// documents. A count over anything wider than the results would break that promise.
    @Test("A key subset is described as itself, not as the corpus")
    func keySubsetIsDescribedAsItself() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let all = try await service.search(parameters: SearchParameters(keywords: "containment"))
        let keys = all.map { (volumeId: $0.volumeId, documentId: $0.documentId) }
        #expect(keys.count >= 4, "precondition: the fixture matches enough to halve")

        let half = Array(keys.prefix(keys.count / 2))
        let facetsForHalf = try await facets(pipeline, keys: half)
        #expect(facetsForHalf.matchCount == half.count)
        #expect(facetsForHalf.volumes.reduce(0) { $0 + $1.count } == half.count,
                "the volume buckets must sum to the set they describe")
    }

    /// A key the index does not hold is not a document the facets describe.
    ///
    /// The count comes from the materialised table rather than `keys.count`, so a volume removed
    /// between the search and the panel shrinks the denominator instead of inflating it.
    @Test("Unknown keys are not counted")
    func unknownKeysAreNotCounted() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let real = try await service.search(parameters: SearchParameters(keywords: "containment"))
        let keys = real.map { (volumeId: $0.volumeId, documentId: $0.documentId) }
        let padded = keys + [(volumeId: "volMissing", documentId: "d999"),
                             (volumeId: "vol1", documentId: "nosuchdocument")]
        #expect(try await facets(pipeline, keys: padded).matchCount == keys.count)
    }

    /// Repeats must not inflate the denominator — `INSERT OR IGNORE` over a rowid primary key.
    @Test("A repeated key is one document")
    func repeatedKeysAreCountedOnce() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let real = try await service.search(parameters: SearchParameters(keywords: "containment"))
        let keys = real.map { (volumeId: $0.volumeId, documentId: $0.documentId) }
        #expect(try await facets(pipeline, keys: keys + keys).matchCount == keys.count)
    }

    /// No keys is an empty result set, not the whole corpus — the failure mode a filter-only
    /// search already guards against on the match path.
    @Test("An empty key set describes nothing")
    func emptyKeySetDescribesNothing() async throws {
        let (dir, _, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }
        let empty = try await facets(pipeline, keys: [])
        #expect(empty.matchCount == 0)
        #expect(empty.volumes.isEmpty)
    }

    // MARK: - The search service's entry point

    /// The facet panel and the web edition ask the search service, which builds the match and the
    /// filters the search runs. Its answer must be the pipeline's over those, section by section.
    @Test("The search service's facets equal the pipeline's over the search's match and filters")
    func serviceFacetsEqualPipelineFacets() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let searches: [(query: String, volumeIds: [String]?)] = [
            ("containment", nil), ("europe", ["vol1"]), ("containment europe", nil),
        ]
        for (query, volumeIds) in searches {
            var params = SearchParameters(keywords: query)
            params.volumeIds = volumeIds
            let viaService = try await service.resultSetFacets(parameters: params, request: .all)
            let viaPipeline = try await facets(pipeline, service, query: query) { $0.volumeIds = volumeIds }
            #expect(viaService == viaPipeline, "the service's facets differ from the pipeline's for \(query)")
            let count = try await service.searchCount(parameters: params)
            #expect(viaService.matchCount == count, "\(query): facets=\(viaService.matchCount) search=\(count)")
        }
    }

    /// With keys, the service describes them and builds no expression: text that matches nothing,
    /// or nothing at all, does not change the answer, and does not throw.
    @Test("Given keys, the search service describes exactly them, whatever the text")
    func serviceFacetsDescribeTheKeys() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let results = try await service.search(parameters: SearchParameters(keywords: "europe"))
        let keys = results.map { (volumeId: $0.volumeId, documentId: $0.documentId) }
        #expect(!keys.isEmpty, "the fixture must match something to prove anything")
        let viaPipeline = try await facets(pipeline, keys: keys)
        for params in [SearchParameters(keywords: "zzznothingatall"), SearchParameters()] {
            let viaService = try await service.resultSetFacets(parameters: params, request: .all, documentKeys: keys)
            #expect(viaService == viaPipeline, "the typed text changed the facets of a key set")
        }
    }

    /// Without keys, a search with nothing to match is refused as the search refuses it, which the
    /// panel reads as no facets rather than a failure.
    @Test("A keyword search with nothing to match is refused as emptyQuery")
    func serviceFacetsRefuseAnEmptySearch() async throws {
        let (dir, service, _) = try await makeFixture()
        defer { cleanUp(dir) }
        do {
            _ = try await service.resultSetFacets(parameters: SearchParameters(), request: .all)
            Issue.record("Expected emptyQuery error")
        } catch FTS5Error.emptyQuery {
            // Expected.
        }
    }

    // MARK: - The match count is the denominator

    @Test("The facet match count equals the search's own count")
    func matchCountAgreesWithSearch() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        for query in ["containment", "europe", "containment europe", "rollback"] {
            let expected = try await service.searchCount(parameters: SearchParameters(keywords: query))
            let computed = try await facets(pipeline, service, query: query).matchCount
            #expect(computed == expected, "\(query): facets=\(computed) search=\(expected)")
        }
    }

    @Test("A query with no matches yields an empty breakdown, not a crash")
    func emptyMatchIsEmpty() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let result = try await facets(pipeline, service, query: "zzznothingatall")
        #expect(result.matchCount == 0)
        #expect(result.years.isEmpty && result.volumes.isEmpty && result.people.isEmpty)
    }

    // MARK: - Sections

    @Test("Volume buckets sum to the match and are ordered by count")
    func volumeBucketsSumAndOrder() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let result = try await facets(pipeline, service, query: "containment")
        #expect(!result.volumes.isEmpty)
        // Every matched document lives in exactly one volume, so the buckets must partition
        // the match exactly. A facet that counted join rows instead of documents would
        // overshoot here.
        #expect(result.volumes.reduce(0) { $0 + $1.count } == result.matchCount)
        let counts = result.volumes.map(\.count)
        #expect(counts == counts.sorted(by: >), "volumes must be ordered by count descending")
    }

    @Test("Document-type buckets partition the match exactly")
    func documentTypePartitions() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let result = try await facets(pipeline, service, query: "containment")
        #expect(result.documentTypes.reduce(0) { $0 + $1.count } == result.matchCount)
        #expect(result.documentTypes.count <= 2)
    }

    @Test("Year buckets plus undated documents account for the whole match")
    func yearsPlusUndatedAccountForTheMatch() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let result = try await facets(pipeline, service, query: "containment")
        let dated = result.years.reduce(0) { $0 + $1.count }
        // The reason `undatedCount` exists: without it the bars would sum to less than the
        // match and nothing would explain the difference.
        #expect(dated + result.undatedCount == result.matchCount,
                "years=\(dated) undated=\(result.undatedCount) match=\(result.matchCount)")
    }

    @Test("Year buckets are ordered newest first and look like years")
    func yearsAreOrderedAndWellFormed() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let result = try await facets(pipeline, service, query: "containment")
        let keys = result.years.map(\.key)
        #expect(keys == keys.sorted(by: >))
        #expect(keys.allSatisfy { $0.count == 4 && Int($0) != nil }, "got \(keys)")
    }

    /// A document may mention several refs that roll up to one person; the facet counts
    /// **documents**, so it must not double-count.
    @Test("People counts never exceed the match size")
    func peopleCountDocumentsNotMentions() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let result = try await facets(pipeline, service, query: "containment")
        for bucket in result.people {
            #expect(bucket.count <= result.matchCount,
                    "\(bucket.label) counted \(bucket.count) of \(result.matchCount) — mentions, not documents")
        }
    }

    // MARK: - Filters

    /// Facets describe the set the researcher is looking at, so the filters belong in the
    /// match-set phase. A facet computed over the unfiltered match would silently disagree
    /// with the result list.
    @Test("Facets respect the active filters")
    func facetsRespectFilters() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let unfiltered = try await facets(pipeline, service, query: "containment")
        let notesOnly = try await facets(pipeline, service, query: "containment") {
            $0.documentTypeFilter = .editorialNotesOnly
        }
        #expect(notesOnly.matchCount < unfiltered.matchCount)
        #expect(notesOnly.documentTypes.count == 1, "only one type can survive that filter")
        // And the filtered count must agree with what a filtered search would return.
        var params = SearchParameters(keywords: "containment")
        params.documentTypeFilter = .editorialNotesOnly
        let filteredCount = try await service.searchCount(parameters: params)
        #expect(notesOnly.matchCount == filteredCount)
    }

    @Test("A volume filter narrows the volume facet to that volume")
    func volumeFilterNarrowsTheFacet() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let all = try await facets(pipeline, service, query: "containment")
        let target = try #require(all.volumes.first?.key)
        let scoped = try await facets(pipeline, service, query: "containment") {
            $0.volumeIds = [target]
        }
        #expect(scoped.volumes.map(\.key) == [target])
        #expect(scoped.matchCount < all.matchCount || all.volumes.count == 1)
    }

    // MARK: - Bounds

    @Test("A truncated section reports how much it is hiding")
    func boundsReportTruncation() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        // Force truncation with a limit of one.
        let result = try await facets(pipeline, service, query: "containment",
                                     request: FacetRequest(sections: [.volumes], limitPerSection: 1))
        let bound = try #require(result.bounds[.volumes])
        #expect(bound.shown == 1)
        #expect(bound.total >= 1)
        if bound.total > 1 {
            #expect(bound.isTruncated, "the house rule is no silent truncation")
        }
    }

    /// The bound's `total` must be the real distinct cardinality, not the number of rows
    /// returned — that is the difference between "top 4 of 47" and the truth, which on the
    /// real store is 552 volumes and 14,615 person rollups.
    @Test("The bound total is the real cardinality, not the row count")
    func boundTotalIsRealCardinality() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let full = try await facets(pipeline, service, query: "containment",
                                   request: FacetRequest(sections: [.volumes], limitPerSection: 50))
        let clipped = try await facets(pipeline, service, query: "containment",
                                      request: FacetRequest(sections: [.volumes], limitPerSection: 1))
        #expect(clipped.bounds[.volumes]?.total == full.volumes.count,
                "the total must not shrink just because fewer rows were returned")
    }

    @Test("An untruncated section still reports a bound, with shown == total")
    func untruncatedSectionStillReportsABound() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let result = try await facets(pipeline, service, query: "containment")
        let bound = try #require(result.bounds[.documentType])
        #expect(!bound.isTruncated)
        #expect(bound.shown == bound.total)
    }

    // MARK: - Laziness

    @Test("Only the requested sections are computed")
    func onlyRequestedSectionsAreComputed() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let result = try await facets(pipeline, service, query: "containment",
                                     request: .one(.volumes))
        #expect(!result.volumes.isEmpty)
        #expect(result.years.isEmpty && result.people.isEmpty && result.provenance.isEmpty)
        #expect(result.bounds[.years] == nil, "an uncomputed section has no bound")
        #expect(result.matchCount > 0, "but the denominator is always available")
    }

    @Test("Undated documents are only counted when years are requested")
    func undatedIsScopedToTheYearsSection() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let volumesOnly = try await facets(pipeline, service, query: "containment",
                                           request: .one(.volumes))
        let yearsOnly = try await facets(pipeline, service, query: "containment",
                                        request: .one(.years))
        #expect(volumesOnly.undatedCount == 0)
        #expect(yearsOnly.undatedCount > 0)
    }

    // MARK: - Archival provenance's names (#2224)

    /// One volume whose six documents all say "treaty" and carry a source note each: two decimal files, a lot file, and
    /// three notes of the one stored form `structured` that only their repositories tell apart (a presidential library,
    /// the CIA and the National Archives).
    private func makeProvenanceFixture() async throws -> (dir: URL, service: SearchService, pipeline: IndexingPipeline) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSFacetProvenance-\(UUID().uuidString)", isDirectory: true)
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let notes = [
            "Source: Department of State, Central Files, 611.51/1-1558. Secret.",
            "Source: Department of State, Central Files, 611.51/2-1758. Confidential.",
            "Source: Department of State, Conference Files: Lot 60 D 627, CF 1. Secret.",
            "Source: Eisenhower Library, Whitman File, Dulles-Herter Series. Secret.",
            "Source: Central Intelligence Agency, Job 79R01012A, Box 2. Secret.",
            "Source: National Archives, RG 273, Records of the National Security Council, NSC 68. Top Secret.",
        ]
        let divs = notes.enumerated().map { index, note in
            """
            <div type="document" xml:id="d\(index + 1)"><head>\(index + 1). Item \(index + 1)</head>
            <note type="source">\(note)</note>
            <p>The treaty was discussed.</p></div>
            """
        }.joined(separator: "\n")
        let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>frus1958-60v01</title></titleStmt>
              <publicationStmt><date>2003</date></publicationStmt>
              <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
              <text><body><div type="compilation" xml:id="comp1">
            \(divs)
              </div></body></text>
            </TEI>
            """
        try Data(xml.utf8).write(to: volDir.appendingPathComponent("frus1958-60v01.xml"))
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let fts5 = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: fts5, databaseURL: dbURL, volumesDirectory: volDir, concurrencyLimit: 1)
        try await pipeline.indexVolume("frus1958-60v01")
        return (dir, SearchService(fts5Store: fts5, pipeline: pipeline), pipeline)
    }

    /// The panel's Archival provenance rows are the categories Browse ▸ Archives names, each a stored citation form read
    /// with its repository (`SourceProvenanceCategory.from(citationEra:repository:)`), and never the form itself (#2224).
    ///
    /// Until #2224 the rows grouped the stored form alone and were labelled by it, so the panel listed `decimal`,
    /// `lot_file` and `structured`, and a presidential library, the CIA and the National Archives were one row. The
    /// counts are checked against the rule over the same index (`archivalLibraryGroups()`, Your Library's grain), so a
    /// fixture note the parser reads another way moves both sides at once.
    @Test("Archival provenance's rows are named categories of form and repository, never a stored code (#2224)")
    func provenanceRowsAreNamedCategories() async throws {
        let (dir, service, pipeline) = try await makeProvenanceFixture()
        defer { cleanUp(dir) }

        let groups = try await pipeline.archivalLibraryGroups()
        let structuredRepositories = Set(groups.filter { $0.citationEra == "structured" }.map(\.repository))
        #expect(structuredRepositories.count >= 2,
                "precondition: the fixture splits one stored form by repository; it gave \(structuredRepositories)")
        let expected = Dictionary(grouping: groups) {
            SourceProvenanceCategory.from(citationEra: $0.citationEra, repository: $0.repository)
        }.mapValues { $0.reduce(0) { $0 + $1.documentCount } }
        #expect(expected.count >= 4, "precondition: the fixture's notes fall in at least four categories: \(expected)")

        let result = try await facets(pipeline, service, query: "treaty", request: .one(.provenance))
        #expect(result.matchCount == 6)
        let shown = Dictionary(uniqueKeysWithValues: result.provenance.map { ($0.key, $0) })
        #expect(result.provenance.count == expected.count, """
            The panel listed \(result.provenance.map(\.label)), where the six notes fall in \(expected.count) categories.
            """)
        for (category, count) in expected {
            let bucket = try #require(shown[category.rawValue], "no row for \(category.displayName)")
            #expect(bucket.label == category.displayName)
            #expect(bucket.count == count, "\(category.displayName) counted \(bucket.count), not \(count)")
        }
        // A key is a category's raw value, which for `unrecognized` is also the stored form's spelling; a label never is.
        let storedForms: Set<String> = ["decimal", "subject_numeric", "cfpf", "lot_file", "foreign", "published",
                                        "named_series", "structured", "unrecognized"]
        #expect(result.provenance.allSatisfy { SourceProvenanceCategory(rawValue: $0.key) != nil },
                "a row is keyed by something other than a category: \(result.provenance.map(\.key))")
        #expect(result.provenance.allSatisfy { !storedForms.contains($0.label) },
                "a row still shows a stored form: \(result.provenance.map(\.label))")
        #expect(result.bounds[.provenance] == FacetBound(shown: expected.count, total: expected.count))

        // Most documents first; a tie goes in the order the series' own charts give the categories.
        let order = result.provenance.compactMap { SourceProvenanceCategory(rawValue: $0.key) }
        let rank = { (c: SourceProvenanceCategory) in SourceProvenanceCategory.ordered.firstIndex(of: c) ?? .max }
        #expect(order == order.sorted { (expected[$0] ?? 0, -rank($0)) > (expected[$1] ?? 0, -rank($1)) })
    }

    // MARK: - Coverage

    @Test("Provenance coverage reports two denominators, not one")
    func provenanceCoverageHasTwoDenominators() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let result = try await facets(pipeline, service, query: "containment",
                                     request: .one(.provenance))
        let coverage = result.provenanceCoverage
        #expect(coverage.matchCount == result.matchCount)
        // Parsed is a superset of record-group-bearing, and both are bounded by the match.
        #expect(coverage.withRecordGroup <= coverage.parsed)
        #expect(coverage.parsed <= coverage.matchCount)
    }

    // MARK: - The insight line

    @Test("The top-volume share is computed, and is nil when there is nothing to divide")
    func topVolumeShareIsComputed() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let result = try await facets(pipeline, service, query: "containment")
        let share = try #require(result.topVolumeShare(3))
        #expect(share > 0 && share <= 1.0)
        // With two volumes in the fixture, the top three hold everything.
        #expect(abs(share - 1.0) < 0.0001)
        #expect(ResultSetFacets.empty().topVolumeShare() == nil)
    }

    // MARK: - Query plans (the cost acceptance criterion)

    /// The test that actually protects the performance work.
    ///
    /// Each aggregate must drive `FROM temp.facet_mset` and seek into `document_cache` by
    /// rowid. If a plan ever says `SCAN document_cache`, the aggregate has been rewritten
    /// into the shape that costs 11 s instead of 0.001 s on the real store — and no timing
    /// test on a twelve-document fixture would notice.
    @Test("Every facet aggregate drives from the match set, never scanning document_cache")
    func facetPlansNeverScanDocumentCache() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let params = SearchParameters(keywords: "containment")
        let expressions = try await service.matchExpressions(for: params)
        let plans = try await pipeline.facetQueryPlansForTesting(
            corpusMatch: expressions.corpus, userContentMatch: expressions.userContent,
            filters: await service.filtersForTesting(params))

        #expect(plans.count == FacetSection.allCases.count)
        for (section, plan) in plans {
            // SQLite writes the *alias*, so these assertions are against `ms` and `dc`, not
            // the table names. An earlier version of this test looked for
            // "SCAN document_cache" and could therefore never have fired — the plan says
            // "SCAN dc". Worth stating: that vacuity is what let the wrong join order
            // through in the first place.
            #expect(plan.hasPrefix("SCAN ms") || plan.contains("SCAN ms "),
                    "\(section.rawValue) must DRIVE from the match set, not seek into it. Plan: \(plan)")
            #expect(plan.contains("SEARCH dc USING INTEGER PRIMARY KEY"),
                    "\(section.rawValue) must reach document_cache by rowid seek. Plan: \(plan)")
            // A bare `SCAN dc` reads the 1.8 GB table. A covering-index scan is cheap, but
            // driving from `ms` means neither should appear at all.
            #expect(!plan.contains("SCAN dc\n") && !plan.contains("SCAN dc |") && !plan.hasSuffix("SCAN dc"),
                    "\(section.rawValue) scans document_cache. Plan: \(plan)")
        }
    }

    @Test("The match set is a rowid table, so joins back are integer-primary-key seeks")
    func matchSetIsARowidTable() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let params = SearchParameters(keywords: "containment")
        let expressions = try await service.matchExpressions(for: params)
        let plans = try await pipeline.facetQueryPlansForTesting(
            corpusMatch: expressions.corpus, userContentMatch: expressions.userContent,
            filters: await service.filtersForTesting(params))
        let volumes = try #require(plans[.volumes])
        #expect(volumes.contains("SCAN ms"), "plan: \(volumes)")
        #expect(volumes.contains("SEARCH dc USING INTEGER PRIMARY KEY"),
                "the volume aggregate must seek document_cache by rowid. Plan: \(volumes)")
    }

    // MARK: - The temp table does not leak

    /// The match set is dropped on every exit path. A leaked one would make the *next*
    /// search's facets describe the previous search's results — a wrong answer that looks
    /// entirely plausible.
    @Test("Consecutive facet computations do not contaminate each other")
    func matchSetDoesNotLeak() async throws {
        let (dir, service, pipeline) = try await makeFixture()
        defer { cleanUp(dir) }

        let first = try await facets(pipeline, service, query: "containment")
        let second = try await facets(pipeline, service, query: "rollback")
        let third = try await facets(pipeline, service, query: "containment")

        #expect(first.matchCount == third.matchCount, "the same query must give the same answer")
        #expect(second.matchCount != first.matchCount, "and a different query a different one")
        let rollbackCount = try await service.searchCount(
            parameters: SearchParameters(keywords: "rollback"))
        #expect(second.matchCount == rollbackCount)
    }
}
