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
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
// The package builds SemanticVectorsKit as a module of its own; Xcode compiles it into the app.
#if canImport(SemanticVectorsKit)
import SemanticVectorsKit
#endif
#if canImport(FTS5Store)
import FTS5Store
#endif
#if !SWIFT_PACKAGE
import SwiftData
#endif

// MARK: - Support

/// Records the volumes a search asks to fetch and answers each ask as `AppState` would.
private actor FetchRecorder {
    private(set) var asked: [String] = []
    private let accepts: Bool
    init(accepts: Bool = true) { self.accepts = accepts }
    func record(_ volumeID: String) -> Bool {
        asked.append(volumeID)
        return accepts
    }
}

/// Counts the embed step's calls, so a test can show the encoder was never asked.
private actor EmbedCounter {
    private(set) var calls = 0
    func embed() -> [Double] {
        calls += 1
        return SemanticSetFixture.queryEmbedding
    }
}

/// A new temporary directory. Each test removes its own in a `defer`: a closure-taking helper
/// would have a main-actor test hand its body to a nonisolated function.
private func makeSetDirectory() throws -> URL {
    let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("SemanticSet-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    return directory
}

/// A searcher over artifacts written by ``SemanticSetFixture``, with the embedding injected.
private func makeSetSearcher(
    _ artifacts: SemanticSetFixture.Artifacts,
    recorder: FetchRecorder = FetchRecorder(),
    embed: (@Sendable (String) async throws -> [Double])? = { _ in SemanticSetFixture.queryEmbedding }
) -> SemanticQuerySearcher {
    SemanticSetFixture.searcher(artifacts, embed: embed,
                                requestShardFetch: { volumeID in await recorder.record(volumeID) })
}

private func key(_ hit: SemanticQuerySearcher.Hit) -> String { "\(hit.volumeID)/\(hit.documentID)" }
private func key(_ result: SearchResult) -> String { "\(result.volumeId)/\(result.documentId)" }

// MARK: - The searcher

/// A Meaning search inside a document set (#1577 lane 1), on a synthetic index, corpus tier and
/// shards written with the kit's own writers. The suite has no enabling condition: it needs no
/// model, no bundled artifact and no gitignored file, so it runs on every checkout.
///
/// The fixture's set is one the corpus-wide search never returns: 120 documents of another volume
/// are nearer the query than any member, and they fill the whole candidate pool.
///
/// Since FRUS Explorer Light's S27a (2026-11-24) the searcher is FRUSCoreKit's, and the three suites of this file run
/// in the package's FRUSCoreKitTests too, but for what reads the app's view models, views and history.
@Suite("Meaning search inside a document set")
struct SemanticSetSearchTests {

    // MARK: Ranking

    @Test("A search inside a set returns only its members, in brute-force cosine order")
    func membersInBruteForceOrder() async throws {
        let directory = try makeSetDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let searcher = makeSetSearcher(try SemanticSetFixture.writeArtifacts(in: directory))
        let expected = SemanticSetFixture.bruteForceRanking(of: SemanticSetFixture.documentSet)
        try #require(expected.count == 12, "the fixture plants twelve rankable members")

        let results = try await searcher.search(
            "q", within: SemanticSetFixture.documentSet, limit: 100)

        #expect(results.hits.map(key) == expected.map(\.key), """
            the hits must be the set's rankable members in brute-force cosine order, a tie \
            going to the lower row
            """)
        for (hit, wanted) in zip(results.hits, expected) {
            #expect(abs(hit.score - wanted.score) < 1e-6,
                    "\(wanted.key) scored \(hit.score); its cosine with the query is \(wanted.score)")
        }
        let members = Set(SemanticSetFixture.documentSet)
        #expect(results.hits.allSatisfy { members.contains(key($0)) },
                "a document outside the set was returned")
        // `d11` and `d12` are nearer the query than every member, and are not in the set.
        #expect(!results.hits.contains { $0.volumeID == SemanticSetFixture.held
            && ["d11", "d12"].contains($0.documentID) })
    }

    /// The two ties are planted so that a tie broken by key would order them the other way round:
    /// `"…/d10"` sorts before `"…/d9"`, and the first edition's id sorts before the second's,
    /// while the rows run `d9`, `d10` and second edition, first edition.
    @Test("A tie goes to the lower corpus row, which is not key order")
    func tiesGoToTheLowerRow() async throws {
        let directory = try makeSetDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let searcher = makeSetSearcher(try SemanticSetFixture.writeArtifacts(in: directory))
        let hits = try await searcher.search(
            "q", within: SemanticSetFixture.documentSet, limit: 100).hits
        let keys = hits.map(key)

        let nine = "\(SemanticSetFixture.held)/d9", ten = "\(SemanticSetFixture.held)/d10"
        let nineAt = try #require(keys.firstIndex(of: nine))
        let tenAt = try #require(keys.firstIndex(of: ten))
        #expect(hits[nineAt].score == hits[tenAt].score, "precondition: d9 and d10 tie")
        #expect(ten < nine, "precondition: key order puts d10 first")
        #expect(nineAt + 1 == tenAt, "d9 holds the lower row, so it comes first")

        let second = "\(SemanticSetFixture.twinSecond)/d1", first = "\(SemanticSetFixture.twinFirst)/d1"
        let secondAt = try #require(keys.firstIndex(of: second))
        let firstAt = try #require(keys.firstIndex(of: first))
        #expect(hits[secondAt].score == hits[firstAt].score, "precondition: the twins tie")
        #expect(first < second, "precondition: key order puts the first edition first")
        #expect(secondAt + 1 == firstAt, "the second edition holds the lower rows, so it comes first")
    }

    @Test("Edition twins are both kept: the set is the reader's")
    func twinsAreNotFolded() async throws {
        let directory = try makeSetDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let searcher = makeSetSearcher(try SemanticSetFixture.writeArtifacts(in: directory))
        let hits = try await searcher.search(
            "q", within: SemanticSetFixture.documentSet, limit: 100).hits
        let foldKeys = hits.map {
            SemanticEditionTwins.foldKey(volumeID: $0.volumeID, documentID: $0.documentID)
        }
        #expect(foldKeys.count - Set(foldKeys).count == 1,
                "the set holds one edition pair, and both of its documents must be listed")
    }

    /// The control inside this tree: the same question asked of the whole series returns a hundred
    /// documents, none of them in the set. Filtering that list down to the set, which is what the
    /// Meaning backend did before #1577, leaves nothing.
    @Test("The corpus-wide search returns none of the set, so filtering it down leaves nothing")
    func corpusWideSearchMissesTheSet() async throws {
        let directory = try makeSetDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let searcher = makeSetSearcher(try SemanticSetFixture.writeArtifacts(in: directory))
        let corpusWide = try await searcher.search("q", limit: 100)
        #expect(corpusWide.hits.count == 100)
        #expect(corpusWide.hits.allSatisfy { $0.volumeID == SemanticSetFixture.crowd })
        #expect(corpusWide.rankedWithin == nil)
        #expect(corpusWide.withoutVector == 0)

        let members = Set(SemanticSetFixture.documentSet)
        #expect(corpusWide.hits.filter { members.contains(key($0)) }.isEmpty)
    }

    // MARK: Accounting

    @Test("Every member is ranked, without a vector, or without its match file, and the three sum to the set")
    func everyMemberIsAccountedFor() async throws {
        let directory = try makeSetDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let searcher = makeSetSearcher(try SemanticSetFixture.writeArtifacts(in: directory))
        let results = try await searcher.search(
            "q", within: SemanticSetFixture.documentSet, limit: 100)

        #expect(results.rankedWithin == SemanticSetFixture.documentSetSize,
                "a repeated key counts once")
        #expect(results.withoutVector == SemanticSetFixture.plantedWithoutVector)
        #expect(results.unscoredCandidates == SemanticSetFixture.plantedWithoutShard)
        #expect(results.unscoredVolumes == 1)
        #expect(results.downloadingVolumes == 1, "the one missing file was asked for, and the ask accepted")
        #expect(results.hits.count + results.withoutVector + results.unscoredCandidates
                == results.rankedWithin)
    }

    @Test("The limit cuts the list and leaves the accounting alone")
    func limitCutsTheListOnly() async throws {
        let directory = try makeSetDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let searcher = makeSetSearcher(try SemanticSetFixture.writeArtifacts(in: directory))
        let expected = SemanticSetFixture.bruteForceRanking(of: SemanticSetFixture.documentSet)
        let results = try await searcher.search(
            "q", within: SemanticSetFixture.documentSet, limit: 5)

        #expect(results.hits.map(key) == expected.prefix(5).map(\.key))
        #expect(results.rankedWithin == SemanticSetFixture.documentSetSize)
        #expect(results.withoutVector == SemanticSetFixture.plantedWithoutVector)
        #expect(results.unscoredCandidates == SemanticSetFixture.plantedWithoutShard)
    }

    // MARK: The encoder

    /// Three sets with nothing to score: an empty one, one with no vectors, and one whose every
    /// rankable member is in a volume with no match file here. None reaches the encoder, and the
    /// third still asks for its file.
    @Test("A set with nothing to score never asks the encoder, and still asks for its missing file")
    func nothingToScoreNeverEncodes() async throws {
        let directory = try makeSetDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let counter = EmbedCounter()
        let recorder = FetchRecorder()
        let searcher = makeSetSearcher(
            try SemanticSetFixture.writeArtifacts(in: directory), recorder: recorder,
            embed: { _ in await counter.embed() })

        let empty = try await searcher.search("q", within: [], limit: 100)
        #expect(empty.hits.isEmpty)
        #expect(empty.rankedWithin == 0, "an empty set is a set of none, not no set")

        let vectorless = try await searcher.search(
            "q", within: ["\(SemanticSetFixture.held)/frontmatter", "not-a-key"], limit: 100)
        #expect(vectorless.hits.isEmpty)
        #expect(vectorless.rankedWithin == 2)
        #expect(vectorless.withoutVector == 2)
        #expect(await recorder.asked.isEmpty, "precondition: no file has been asked for yet")

        let fileless = try await searcher.search(
            "q", within: ["\(SemanticSetFixture.absent)/d2", "\(SemanticSetFixture.absent)/d5",
                          "\(SemanticSetFixture.held)/frontmatter"], limit: 100)
        #expect(fileless.hits.isEmpty)
        #expect(fileless.rankedWithin == 3)
        #expect(fileless.unscoredCandidates == 2)
        #expect(fileless.unscoredVolumes == 1)
        #expect(fileless.withoutVector == 1)
        #expect(fileless.downloadingVolumes == 1)
        #expect(await recorder.asked == [SemanticSetFixture.absent],
                "a set that cannot be scored for want of a file must still ask for the file")

        #expect(await counter.calls == 0, "nothing could be scored, so nothing was encoded")

        _ = try await searcher.search("q", within: ["\(SemanticSetFixture.held)/d1"], limit: 100)
        #expect(await counter.calls == 1, "precondition: a rankable member does reach the encoder")
    }

    /// The model's absence is reported only where the model is what stands between the reader
    /// and a ranking. A set with nothing to score is told about the set, not offered 310 MB.
    @Test("With no model, a set that can be ranked names the download and one that cannot does not")
    func modelAbsentIsReportedOnlyWhereItMatters() async throws {
        let directory = try makeSetDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        // No embed override, and a model store over an empty directory: the real door.
        let searcher = makeSetSearcher(
            try SemanticSetFixture.writeArtifacts(in: directory), embed: nil)

        let empty = try await searcher.search("q", within: [], limit: 100)
        #expect(empty.rankedWithin == 0)

        let fileless = try await searcher.search(
            "q", within: ["\(SemanticSetFixture.absent)/d2"], limit: 100)
        #expect(fileless.unscoredCandidates == 1)

        await #expect(throws: SemanticQuerySearcher.SearchUnavailable.modelNotDownloaded) {
            _ = try await searcher.search(
                "q", within: ["\(SemanticSetFixture.held)/d1"], limit: 100)
        }
    }

    // MARK: Missing match files

    /// The plan both fetch tests share: thirty-three volumes with unranked members.
    ///
    /// Two with ten members sort last by id and must be asked for. One with a single member sorts
    /// first by id and must not be. Thirty tie at five, and the bound of 24 leaves room for
    /// twenty-two of them: the twenty-two whose ids sort first. A rule by id alone would ask for
    /// the single-member volume; a tie left to dictionary order would pick the right twenty-two
    /// of thirty about once in six million.
    private static let unrankedPlan: [(id: String, members: Int)] = {
        var plan: [(id: String, members: Int)] = [("frus1900v98", 10), ("frus1900v99", 10)]
        // Listed in descending id order, so that slot order in an index built from this plan is
        // the reverse of id order within the tie.
        for number in (1...30).reversed() {
            plan.append((String(format: "frus1900v%02d", number), 5))
        }
        plan.append(("frus1900v00", 1))
        return plan
    }()

    /// The volumes ``unrankedPlan`` must have asked for, most unranked members first.
    private static let expectedFetches: [String] =
        ["frus1900v98", "frus1900v99"] + (1...22).map { String(format: "frus1900v%02d", $0) }

    @Test("The volumes asked for are those with most unranked members, a tie going to the lower id")
    func volumesWorthFetchingRule() {
        #expect(SemanticQuerySearcher.setFetchVolumeLimit == 24,
                "precondition: the plan is built for a bound of 24")
        let unranked = Dictionary(uniqueKeysWithValues: Self.unrankedPlan.map { ($0.id, $0.members) })
        #expect(SemanticQuerySearcher.volumesWorthFetching(unranked) == Self.expectedFetches)
        #expect(SemanticQuerySearcher.volumesWorthFetching([:]).isEmpty)
        #expect(SemanticQuerySearcher.volumesWorthFetching(["v": 3]) == ["v"])
    }

    /// The same plan through the searcher, with no match file on the device at all. In the index
    /// the tied volumes' slots run opposite to their ids, so a tie broken by slot would ask for
    /// `v30` down to `v09`.
    @Test("A search asks for the bounded choice of missing match files, each once")
    func fetchesAreBoundedAndMostMembersFirst() async throws {
        let directory = try makeSetDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let volumes = Self.unrankedPlan.map { plan in
            SemanticSetFixture.Volume(
                id: plan.id,
                vectors: (0..<plan.members).map { _ in SemanticSetFixture.vector(positives: 8) })
        }
        let set = volumes.flatMap { volume in volume.documentIDs.map { "\(volume.id)/\($0)" } }
        let recorder = FetchRecorder(accepts: true)
        let searcher = makeSetSearcher(
            try SemanticSetFixture.writeArtifacts(in: directory, volumes: volumes, withShards: []),
            recorder: recorder)

        let results = try await searcher.search("q", within: set, limit: 100)

        let asked = await recorder.asked
        #expect(Set(asked) == Set(Self.expectedFetches))
        #expect(asked.count == 24, "each volume is asked for once")
        #expect(results.hits.isEmpty)
        #expect(results.unscoredCandidates == set.count)
        #expect(results.unscoredVolumes == 33)
        #expect(results.downloadingVolumes == 24,
                "only the volumes asked for can be downloading")
    }

    @Test("A declined fetch is not a download")
    func declinedFetchesCountAsNothing() async throws {
        let directory = try makeSetDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let recorder = FetchRecorder(accepts: false)
        let searcher = makeSetSearcher(
            try SemanticSetFixture.writeArtifacts(in: directory), recorder: recorder)
        let results = try await searcher.search(
            "q", within: SemanticSetFixture.documentSet, limit: 100)
        #expect(await recorder.asked == [SemanticSetFixture.absent])
        #expect(results.unscoredVolumes == 1)
        #expect(results.downloadingVolumes == 0)
    }
}

// MARK: - The backend and the view model

/// The Meaning backend with a document set among its parameters, over the synthetic artifacts and
/// a real index of the same documents (#1577 lane 1).
@Suite("Meaning backend inside a document set")
@MainActor
struct SemanticSetBackendTests {

    /// A backend over the fixture: the synthetic vectors, and an index holding every planted
    /// document.
    private func makeBackend(
        in directory: URL,
        indexed: Set<String> = Set(SemanticSetFixture.volumes.map(\.id)),
        omittingFromTheIndex omitted: Set<String> = [],
        embed: @escaping @Sendable (String) async throws -> [Double] = { _ in SemanticSetFixture.queryEmbedding }
    ) async throws -> (backend: SemanticSearchBackend, service: SearchService) {
        let volumesDirectory = directory.appendingPathComponent("volumes", isDirectory: true)
        try SemanticSetFixture.writeTEIVolumes(to: volumesDirectory, omitting: omitted)
        let databaseURL = directory.appendingPathComponent("index.sqlite")
        let store = try FTS5Store(databaseURL: databaseURL)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: databaseURL,
                                            volumesDirectory: volumesDirectory, concurrencyLimit: 1)
        for volume in SemanticSetFixture.volumes { try await pipeline.indexVolume(volume.id) }
        let service = SearchService(fts5Store: store, pipeline: pipeline)
        let searcher = makeSetSearcher(try SemanticSetFixture.writeArtifacts(in: directory), embed: embed)
        // An empty manifest, as `ManifestStore(bundledEntries: [])` was: it lists no volume.
        let backend = SemanticSearchBackend(
            searcher: searcher, searchService: service,
            manifestEntry: { _ in nil },
            indexedVolumeIds: { indexed })
        return (backend, service)
    }

    /// The acceptance test. On the code before #1577 the same call returned no rows and reported
    /// a hundred matches removed by "your filters": the series' closest hundred, all outside the
    /// set. The failure message carries both figures so the control run can be quoted.
    @Test("A document set is ranked inside: the rows are its members, closest first")
    func documentSetIsRankedInside() async throws {
        let directory = try makeSetDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let (backend, _) = try await makeBackend(in: directory)
        let expected = SemanticSetFixture.bruteForceRanking(of: SemanticSetFixture.documentSet)

        let outcome = try await backend.run(
            query: "q", parameters: SearchParameters(documentIds: SemanticSetFixture.documentSet))

        #expect(outcome.results.map(key) == expected.map(\.key), """
            a Meaning search inside a document set must list the set's members, closest first; \
            it listed \(outcome.results.count) row(s), with filteredOut \
            \(outcome.disclosure.filteredOut)
            """)
        #expect(outcome.beyondLibrary.isEmpty)
    }

    @Test("The disclosure carries the set's accounting, and the set is not counted as a filter")
    func disclosureCarriesTheAccounting() async throws {
        let directory = try makeSetDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let (backend, _) = try await makeBackend(in: directory)
        let outcome = try await backend.run(
            query: "q", parameters: SearchParameters(documentIds: SemanticSetFixture.documentSet))
        let disclosure = outcome.disclosure

        #expect(disclosure.rankedWithin == SemanticSetFixture.documentSetSize)
        #expect(disclosure.withoutVector == SemanticSetFixture.plantedWithoutVector)
        #expect(disclosure.unscoredCandidates == SemanticSetFixture.plantedWithoutShard)
        #expect(disclosure.unscoredVolumes == 1)
        #expect(disclosure.rankedCount == 12)
        #expect(!disclosure.filtersApplied, "the set was ranked inside; nothing else constrains")
        #expect(disclosure.filteredOut == 0)
    }

    @Test("Each row carries its cosine for display and its negation for ordering")
    func rowsCarryBothScores() async throws {
        let directory = try makeSetDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let (backend, _) = try await makeBackend(in: directory)
        let expected = SemanticSetFixture.bruteForceRanking(of: SemanticSetFixture.documentSet)
        let outcome = try await backend.run(
            query: "q", parameters: SearchParameters(documentIds: SemanticSetFixture.documentSet))
        try #require(outcome.results.count == expected.count)
        for (row, wanted) in zip(outcome.results, expected) {
            let score = try #require(row.semanticScore)
            #expect(abs(score - wanted.score) < 1e-6)
            #expect(row.bm25Score == -score)
        }
    }

    /// The set is ranked inside; a volume scope is still a filter, applied to the ranked list.
    @Test("Other filters still narrow after ranking")
    func otherFiltersNarrowAfterRanking() async throws {
        let directory = try makeSetDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let (backend, _) = try await makeBackend(in: directory)
        let expected = SemanticSetFixture.bruteForceRanking(of: SemanticSetFixture.documentSet)
            .filter { $0.key.hasPrefix("\(SemanticSetFixture.held)/") }
        try #require(expected.count == 10)

        let outcome = try await backend.run(
            query: "q",
            parameters: SearchParameters(volumeIds: [SemanticSetFixture.held],
                                         documentIds: SemanticSetFixture.documentSet))

        #expect(outcome.results.map(key) == expected.map(\.key))
        #expect(outcome.disclosure.filtersApplied)
        #expect(outcome.disclosure.filteredOut == 2, "the edition pair is outside the volume scope")
        #expect(outcome.disclosure.rankedWithin == SemanticSetFixture.documentSetSize)
    }

    @Test("With no document set the run is the corpus-wide search, unchanged")
    func noSetIsTheCorpusWideSearch() async throws {
        let directory = try makeSetDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let (backend, _) = try await makeBackend(in: directory)
        let outcome = try await backend.run(query: "q", parameters: SearchParameters())
        #expect(outcome.results.count == SemanticSearchBackend.hitLimit)
        #expect(outcome.results.allSatisfy { $0.volumeId == SemanticSetFixture.crowd })
        #expect(outcome.disclosure.rankedWithin == nil)
        #expect(outcome.disclosure.rankedCount == nil)
        #expect(outcome.disclosure.withoutVector == 0)
    }

    /// The log ends a filtered search with "filters applied only to the 100 closest matches" (the owner's answer 833), which
    /// is false of a set of 150 that only 80 of can be ranked: every one that could be was asked.
    @Test("The run says how many matches its filters were applied to, by what it ranked and not by the size of the set")
    func theRunSaysHowFarTheFiltersReached() async throws {
        let directory = try makeSetDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let (backend, _) = try await makeBackend(in: directory)
        /// `ranked` documents that can be ranked, and as many that can't as make the set of `size`.
        func set(of size: Int, ranked: Int) -> [String] {
            (1...ranked).map { "\(SemanticSetFixture.crowd)/d\($0)" }
                + (ranked..<size).map { "\(SemanticSetFixture.crowd)/chapter\($0)" }
        }
        for (documents, ranked, askedOf) in [(nil, nil, 100), (set(of: 150, ranked: 80), 80, nil),
                                             (set(of: 150, ranked: 120), 120, 100)] as [([String]?, Int?, Int?)] {
            let outcome = try await backend.run(query: "q", parameters: SearchParameters(
                volumeIds: [SemanticSetFixture.held], documentIds: documents))
            #expect(outcome.disclosure.rankedCount == ranked)
            #expect(outcome.disclosure.filtersAskedOf == askedOf)
            #expect(outcome.disclosure.filtersApplied && outcome.results.isEmpty, "the volume filter took every row")
        }
    }

    @Test("An empty set lists nothing, says so, and asks nothing of the encoder")
    func emptySetListsNothing() async throws {
        let directory = try makeSetDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let counter = EmbedCounter()
        let (backend, _) = try await makeBackend(in: directory, embed: { _ in await counter.embed() })
        let outcome = try await backend.run(query: "q", parameters: SearchParameters(documentIds: []))
        #expect(outcome.results.isEmpty)
        #expect(outcome.beyondLibrary.isEmpty)
        #expect(outcome.disclosure.rankedWithin == 0)
        #expect(await counter.calls == 0)
    }

    @Test("A member in a volume this device has not indexed is listed beyond the library")
    func unindexedMemberIsBeyondTheLibrary() async throws {
        let directory = try makeSetDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let indexed = Set(SemanticSetFixture.volumes.map(\.id))
            .subtracting([SemanticSetFixture.twinFirst])
        let (backend, _) = try await makeBackend(in: directory, indexed: indexed)
        let outcome = try await backend.run(
            query: "q", parameters: SearchParameters(documentIds: SemanticSetFixture.documentSet))
        #expect(outcome.results.count == 11)
        #expect(outcome.beyondLibrary.map(\.id) == ["\(SemanticSetFixture.twinFirst)/d1"])
    }

    // MARK: Hits the index does not hold

    /// The vectors name two documents the device's copy of the volume does not hold. They are
    /// ranked and cannot be listed. They are counted as that, and with no other filter set
    /// nothing says a filter removed them.
    @Test("Ranked documents the index does not hold are counted, and not blamed on filters")
    func rankedButUnindexedIsCounted() async throws {
        let directory = try makeSetDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let lost: Set<String> = ["\(SemanticSetFixture.held)/d11", "\(SemanticSetFixture.held)/d12"]
        let (backend, _) = try await makeBackend(in: directory, omittingFromTheIndex: lost)

        let outcome = try await backend.run(
            query: "q", parameters: SearchParameters(documentIds: lost.sorted()))

        #expect(outcome.results.isEmpty)
        #expect(outcome.beyondLibrary.isEmpty)
        #expect(outcome.disclosure.rankedCount == 2)
        #expect(outcome.disclosure.notIndexedHere == 2)
        #expect(outcome.disclosure.filteredOut == 0)
        #expect(!outcome.disclosure.filtersApplied)
        let english = Locale(identifier: "en_US")
        let statement = try #require(SemanticModeStripCopy.emptyStatement(
            disclosure: outcome.disclosure, locale: english))
        #expect(statement.contains("is indexed on this device"))
        #expect(!statement.contains("filters"))
        let strip = SemanticModeStripCopy.caption(
            disclosure: outcome.disclosure, beyondCount: 0, locale: english)
        #expect(strip.contains("Of the close matches, 2 aren’t listed"))
        #expect(!strip.contains("Your filters removed"))
    }

    /// The same two, beside one member the index does hold, under a volume scope that removes
    /// that one. The filter removed one match, not three: until #1577 the two the index lacks
    /// were absent from the filter's key set as well, and were counted with it.
    @Test("A filter is charged only with the matches it removed")
    func unindexedHitsAreNotCountedAsFiltered() async throws {
        let directory = try makeSetDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let lost: Set<String> = ["\(SemanticSetFixture.held)/d11", "\(SemanticSetFixture.held)/d12"]
        let (backend, _) = try await makeBackend(in: directory, omittingFromTheIndex: lost)

        let outcome = try await backend.run(
            query: "q",
            parameters: SearchParameters(
                volumeIds: [SemanticSetFixture.twinFirst],
                documentIds: lost.sorted() + ["\(SemanticSetFixture.held)/d1"]))

        #expect(outcome.results.isEmpty)
        #expect(outcome.disclosure.rankedCount == 3)
        #expect(outcome.disclosure.filtersApplied)
        #expect(outcome.disclosure.filteredOut == 1, "the volume scope removed d1 and nothing else")
        #expect(outcome.disclosure.notIndexedHere == 2)
    }

    /// The rule is the backend's, not the set's: a search of the whole series whose closest
    /// hundred include two documents the index lacks lists ninety-eight and says why.
    @Test("Across the series too, a close match the index does not hold is counted and not listed")
    func corpusWideUnindexedHitsAreCounted() async throws {
        let directory = try makeSetDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let lost: Set<String> = ["\(SemanticSetFixture.crowd)/d1", "\(SemanticSetFixture.crowd)/d2"]
        let (backend, _) = try await makeBackend(in: directory, omittingFromTheIndex: lost)

        let outcome = try await backend.run(query: "q", parameters: SearchParameters())

        #expect(outcome.results.count == SemanticSearchBackend.hitLimit - 2)
        #expect(outcome.disclosure.notIndexedHere == 2)
        #expect(outcome.disclosure.filteredOut == 0)
        #expect(outcome.disclosure.rankedWithin == nil)
        let strip = SemanticModeStripCopy.caption(
            disclosure: outcome.disclosure, beyondCount: 0, locale: Locale(identifier: "en_US"))
        #expect(strip.contains("across the whole series"))
        #expect(strip.contains("Of the close matches, 2 aren’t listed"))
    }

    // MARK: Through the view model

    #if !SWIFT_PACKAGE
    // The iPhone and iPad view model is the app's.
    /// The emitter itself: the iPhone and iPad view model with a working corpus applied, running a
    /// Meaning search through the real backend, and recording it.
    @Test("With a working corpus applied, the view model lists its members and signs the set")
    func viewModelRanksInsideAnAppliedCorpus() async throws {
        let directory = try makeSetDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let (backend, service) = try await makeBackend(in: directory)
        let viewModel = SearchViewModel(searchService: service)
        viewModel.semanticBackend = backend
        viewModel.appliedSet = NamedDocumentSet(record: ReaderSetRecord(kind: .workingCorpus, id: UUID()), name: "The set",
                                                documentKeys: SemanticSetFixture.documentSet)
        viewModel.searchMode = .meaning
        viewModel.keywords = "how did the mission report"
        #expect(viewModel.documentSetSize == SemanticSetFixture.documentSet.count)

        await viewModel.search()

        let expected = SemanticSetFixture.bruteForceRanking(of: SemanticSetFixture.documentSet)
        #expect(viewModel.results.map(key) == expected.map(\.key))
        #expect(viewModel.semanticDisclosure?.rankedWithin == SemanticSetFixture.documentSetSize)
        #expect(viewModel.searchError == nil)

        let container = try ModelContainer(
            for: SearchHistoryEntry.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let context = ModelContext(container)
        let defaults = try #require(UserDefaults(suiteName: "semantic-set-\(UUID().uuidString)"))
        defaults.set(true, forKey: AppState.researchLoggingPreferenceKey)
        viewModel.recordSearchHistory(projectId: nil, indexedVolumeCount: 5,
                                      in: context, defaults: defaults)
        let row = try #require(try context.fetch(FetchDescriptor<SearchHistoryEntry>()).first)
        let signature = try #require(row.scopeSignature)
        #expect(signature.hasPrefix("route=semantic;engine=on-device;docs="),
                "the trail row must sign the set; it signed \(signature)")
        #expect(signature == SearchScopeSignature.semanticSignature(
            for: SearchParameters(documentIds: SemanticSetFixture.documentSet), route: .meaning, askedOf: nil))
        #expect(signature.hasSuffix(";filters=none"), "and says that no filter was set; it signed \(signature)")
        _ = container
    }
    #endif

    #if !SWIFT_PACKAGE
    // The iPhone and iPad view model is the app's.
    @Test("The live set's size is nil with no set, zero for an empty one, and the count otherwise")
    func documentSetSizeFollowsTheGate() async throws {
        let directory = try makeSetDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let (_, service) = try await makeBackend(in: directory)
        let viewModel = SearchViewModel(searchService: service)
        #expect(viewModel.documentSetSize == nil)
        viewModel.appliedSet = NamedDocumentSet(record: nil, name: "Your search", documentKeys: [])
        #expect(viewModel.documentSetSize == 0)
        viewModel.appliedSet = NamedDocumentSet(record: nil, name: "Your search", documentKeys: ["v/d1", "v/d2", "v/d3"])
        #expect(viewModel.documentSetSize == 3)
        viewModel.leaveAppliedSet()
        #expect(viewModel.documentSetSize == nil)
    }
    #endif
}

// MARK: - The record, the copy and the wiring

/// What a Meaning search inside a document set records and says (#1577 lane 1).
@Suite("Meaning search inside a document set: the record and the copy")
struct SemanticSetRecordAndCopyTests {

    private static let enUS = Locale(identifier: "en_US")

    private static func source(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    /// `text` with every run of whitespace removed, so a scan matches a call however it is wrapped.
    private static func squeezed(_ text: String) -> String {
        text.filter { !$0.isWhitespace }
    }

    // MARK: The signature

    /// Until 1.1.1 this was the route signature alone, whatever the filters, so a row of 1.0 or 1.1 can't be told from a
    /// search with none. Since the owner's answer 833 every row says which it is (`SearchLogFiltersTests`).
    @Test("With no set and no filter, the Meaning signature is the route signature, and says that there was no filter")
    func ungatedSignatureSaysThereIsNoFilter() {
        #expect(SearchScopeSignature.semanticSignature(for: SearchParameters(keywords: "q"), route: .meaning, askedOf: 100)
                == SearchScopeSignature.semanticRouteSignature + ";filters=none")
        #expect(SearchScopeSignature.semanticRouteSignature == "route=semantic;engine=on-device")
    }

    @Test("Inside a set the signature names the set, whatever order its keys came in")
    func gatedSignatureNamesTheSet() throws {
        let one = Self.signature(inside: ["v1/d1", "v2/d7"])
        let permuted = Self.signature(inside: ["v2/d7", "v1/d1"])
        let other = Self.signature(inside: ["v1/d1", "v2/d8"])

        let shape = #/route=semantic;engine=on-device;docs=2/[0-9a-f]{12};filters=none/#
        #expect(one.wholeMatch(of: shape) != nil, "unexpected signature: \(one)")
        #expect(one == permuted, "member order carries no scope meaning")
        #expect(one != other, "two different sets of one size must not sign alike")
        #expect(Self.signature(inside: []) == "route=semantic;engine=on-device;docs=empty;filters=none")
    }

    /// The signature of a Meaning search inside `keys`, with no filter.
    private static func signature(inside keys: [String]) -> String {
        SearchScopeSignature.semanticSignature(for: SearchParameters(documentIds: keys), route: .meaning, askedOf: nil)
    }

    /// The set's part is the keyword grammar's own, so one set signs the same way on both routes.
    @Test("The set is signed as a keyword search signs it")
    func setIsSignedAsTheKeywordGrammarSignsIt() throws {
        let parameters = SearchParameters(keywords: "q", documentIds: ["v1/d1", "v2/d7"])
        let keyword = SearchScopeSignature.signature(for: parameters)
        let part = try #require(keyword.split(separator: ";").first { $0.hasPrefix("docs=") })
        #expect(SearchScopeSignature.semanticSignature(for: parameters, route: .meaning, askedOf: nil)
            .contains(";\(part);"))
    }

    #if !SWIFT_PACKAGE
    // The appendix's one-argument `describe(_:)` reads the app's bundled data files.
    @Test("The appendix says a Meaning search ran inside a set, and how large")
    func describeNamesTheSet() throws {
        let ungated = try #require(SearchScopeSignature.describe(
            SearchScopeSignature.semanticSignature(for: SearchParameters(), route: .meaning, askedOf: 100)))
        #expect(ungated.count == 1, "a corpus-wide Meaning row with no filter reads as it always has")

        let gated = try #require(SearchScopeSignature.describe(Self.signature(inside: ["v1/d1", "v2/d7"])))
        #expect(gated.count == 2)
        #expect(gated[0] == ungated[0], "the method sentence is the same one")
        #expect(gated[1].contains("2 documents"))
        #expect(gated[1].contains("inside"))

        let empty = try #require(SearchScopeSignature.describe(Self.signature(inside: [])))
        #expect(empty.count == 2)
        #expect(empty[1].contains("no documents"))
    }
    #endif

    #if !SWIFT_PACKAGE
    // `SearchHistoryEntry` is the app's SwiftData model.
    @Test("A Meaning search inside a set that found nothing is never read as a term's absence")
    func gatedZeroIsNotATermAbsence() {
        let gatedZero = SearchHistoryEntry(
            queryText: "why did the talks fail", resultCount: 0,
            executedAt: Date(timeIntervalSince1970: 20),
            loadedCount: 0, matchCount: nil, fetchLimit: 100, indexedVolumeCount: 12,
            scopeSignature: Self.signature(inside: ["v1/d1", "v2/d7"]))
        let appendix = QueryMethodAppendix.make(
            searches: [gatedZero], corpusNames: [:], projectName: nil, researchQuestion: nil,
            generatedAt: Date(timeIntervalSince1970: 1_000))
        #expect(appendix.keywordZeroResultRowCount == 0)
        #expect(appendix.semanticRowCount == 1)
        #expect(!appendix.markdown.contains("the term is absent"))
        #expect(appendix.markdown.contains("2 documents"), "the appendix names the set's size")
    }
    #endif

    #if !SWIFT_PACKAGE
    // It reads the app's view models.
    /// A Meaning run's signature is made as its rows arrive, from the parameters it ran with, which are read before the
    /// run: since the owner's answer 833 it names the run's filters, and a filter can change while a question is answered.
    /// `MeaningRowViewModelTests` drives the iPhone and iPad half.
    @Test("Both view models sign a Meaning run with the set and the filters of the parameters it ran with")
    func bothViewModelsSignTheRun() throws {
        // Both hand the signature to `SearchScopeSignature.layered(_:parameters:base:)`, which adds a held list's
        // `base=` part to a layer's row and returns any other row's signature as it is (#1577 lanes 4 and 5). A ranking of
        // a list's whole match brings its own (`WholeMatchViewModelTests` drives it, lane 6).
        let lines = ["""
            signatureOverride: SearchScopeSignature.layered(
                lastRunWasSemantic ? meaningSignature : nil,
            """, """
            meaningSignature = SearchScopeSignature.semanticSignature(for: ran, route: .meaning,
                                                                      askedOf: outcome.disclosure.filtersAskedOf)
            """,
            "meaningSignature = SearchScopeSignature.semanticSignature(for: ran, route: executedRoute, askedOf: nil)",
            "meaningSignature = whole.setSignature"]
        for (path, reads) in [
            ("FRUSExplorer/Search/SearchViewModel.swift", [("let ran = searchParameters", 2)]),
            ("FRUSExplorer/App/MacSearchViewModel.swift",
             [("let ran = parameters", 1), ("let ran = LayeredResultComposer.gating(parameters, inside: base)", 1)]),
        ] {
            let source = Self.squeezed(try Self.source(path))
            for (line, times) in lines.map({ ($0, 1) }) + reads {
                #expect(source.components(separatedBy: Self.squeezed(line)).count - 1 == times, "\(path): `\(line)`")
            }
        }
    }
    #endif

    // MARK: The strip

    private static func disclosure(
        unscored: Int = 0, volumes: Int = 0, downloading: Int = 0,
        rankedWithin: Int? = nil, withoutVector: Int = 0, filteredOut: Int = 0,
        notIndexedHere: Int = 0, filtersApplied: Bool? = nil
    ) -> SemanticSearchBackend.Disclosure {
        SemanticSearchBackend.Disclosure(
            unscoredCandidates: unscored, unscoredVolumes: volumes, downloadingVolumes: downloading,
            filtersApplied: filtersApplied ?? (filteredOut > 0), filteredOut: filteredOut,
            beyondUncheckedByFilters: false,
            rankedWithin: rankedWithin, withoutVector: withoutVector,
            notIndexedHere: notIndexedHere)
    }

    @Test("The strip says where the ranking ran: the whole series, or the set and its size")
    @MainActor
    func stripSaysWhereTheRankingRan() {
        let series = SemanticModeStripCopy.caption(disclosure: nil, beyondCount: 0, locale: Self.enUS)
        #expect(series.contains("across the whole series"))

        let pending = SemanticModeStripCopy.caption(
            disclosure: nil, beyondCount: 0, pendingSetSize: 212, locale: Self.enUS)
        #expect(pending.contains("inside the 212 documents you’re searching within"))
        #expect(!pending.contains("across the whole series"))

        let one = SemanticModeStripCopy.caption(
            disclosure: Self.disclosure(rankedWithin: 1), beyondCount: 0, locale: Self.enUS)
        #expect(one.contains("inside the 1 document you’re searching within"))

        let grouped = SemanticModeStripCopy.caption(
            disclosure: Self.disclosure(rankedWithin: 1_204), beyondCount: 0, locale: Self.enUS)
        #expect(grouped.contains("inside the 1,204 documents you’re searching within"))

        let none = SemanticModeStripCopy.caption(
            disclosure: Self.disclosure(rankedWithin: 0), beyondCount: 0, locale: Self.enUS)
        #expect(none.contains("holds no documents"))
        #expect(!none.contains("0 documents"))
    }

    /// A run's own record outranks the live set: rows ranked across the series stay described so
    /// after a corpus is applied, until the next run, and the other way round.
    @Test("Once a run has rows, the strip describes that run and not the set applied since")
    @MainActor
    func stripDescribesTheRunThatProducedTheRows() {
        let seriesRun = SemanticModeStripCopy.caption(
            disclosure: Self.disclosure(), beyondCount: 0, pendingSetSize: 212, locale: Self.enUS)
        #expect(seriesRun.contains("across the whole series"))
        #expect(!seriesRun.contains("212"))

        let setRun = SemanticModeStripCopy.caption(
            disclosure: Self.disclosure(rankedWithin: 40), beyondCount: 0, pendingSetSize: nil,
            locale: Self.enUS)
        #expect(setRun.contains("inside the 40 documents"))
    }

    @Test("Inside a set the strip counts the members with no vector, in the singular at one")
    @MainActor
    func stripCountsMembersWithoutAVector() {
        let clean = SemanticModeStripCopy.caption(
            disclosure: Self.disclosure(rankedWithin: 40), beyondCount: 0, locale: Self.enUS)
        #expect(!clean.contains("can’t be ranked"))

        let one = SemanticModeStripCopy.caption(
            disclosure: Self.disclosure(rankedWithin: 40, withoutVector: 1), beyondCount: 0,
            locale: Self.enUS)
        #expect(one.contains("Of the documents in the set, 1 has no match data and can’t be ranked."))

        let many = SemanticModeStripCopy.caption(
            disclosure: Self.disclosure(rankedWithin: 4_000, withoutVector: 1_015), beyondCount: 0,
            locale: Self.enUS)
        #expect(many.contains("Of the documents in the set, 1,015 have no match data and can’t be ranked."))
    }

    @Test("The strip counts close matches the index does not hold, in either kind of search")
    @MainActor
    func stripCountsMatchesTheIndexLacks() {
        let none = SemanticModeStripCopy.caption(
            disclosure: Self.disclosure(rankedWithin: 40), beyondCount: 0, locale: Self.enUS)
        #expect(!none.contains("not listed"))

        let one = SemanticModeStripCopy.caption(
            disclosure: Self.disclosure(notIndexedHere: 1), beyondCount: 0, locale: Self.enUS)
        #expect(one.contains("Of the close matches, 1 isn’t listed: this device’s index doesn’t hold that document."))

        let many = SemanticModeStripCopy.caption(
            disclosure: Self.disclosure(rankedWithin: 4_000, notIndexedHere: 1_047),
            beyondCount: 0, locale: Self.enUS)
        #expect(many.contains(
            "Of the close matches, 1,047 aren’t listed: this device’s index doesn’t hold those documents."))
    }

    /// The same counts, worded for the run they describe. Inside a set the files wanted are for the
    /// reader's own volumes, so the sentence names Download Missing Match Files; across the series it
    /// keeps the #1527 sentence, which names Download Match Files for Every Volume.
    @Test("The unranked sentence names Download Missing Match Files inside a set, and only there")
    @MainActor
    func unrankedSentenceNamesTheRightControl() {
        let inSet = SemanticModeStripCopy.caption(
            disclosure: Self.disclosure(unscored: 12, volumes: 3, rankedWithin: 40),
            beyondCount: 0, locale: Self.enUS)
        #expect(inSet.contains("The app couldn’t rank 12 documents in 3 volumes"))
        #expect(inSet.contains("Download Missing Match Files"))
        #expect(!inSet.contains("Download Match Files for Every Volume"))
        #expect(!inSet.contains("possible match"))

        let series = SemanticModeStripCopy.caption(
            disclosure: Self.disclosure(unscored: 12, volumes: 3), beyondCount: 0, locale: Self.enUS)
        #expect(series.contains("12 possible matches in 3 volumes"))
        #expect(series.contains("Download Match Files for Every Volume"))
        #expect(!series.contains("Download Missing Match Files"))
    }

    @Test("Inside a set the strip says downloading only when every unranked volume is")
    @MainActor
    func unrankedSentenceClaimsADownloadOnlyWhenTrue() {
        let some = SemanticUnscoredCopy.unranked(members: 12, volumes: 3, downloading: 2, locale: Self.enUS)
        #expect(!some.contains("downloading"))
        let all = SemanticUnscoredCopy.unranked(members: 12, volumes: 3, downloading: 3, locale: Self.enUS)
        #expect(all == "The app couldn’t rank 12 documents in 3 volumes yet; their match files are downloading.")
        let single = SemanticUnscoredCopy.unranked(members: 1, volumes: 1, downloading: 1, locale: Self.enUS)
        #expect(single.contains("couldn’t rank 1 document in 1 volume yet"))
    }

    // MARK: The empty state

    /// One cause of an empty list inside a set, and words its sentence must hold.
    struct EmptyCase: Sendable, CustomTestStringConvertible {
        let name: String
        let setSize: Int
        let ranked: Int
        var filteredOut = 0
        let volumes: Int
        let downloading: Int
        let expected: String
        var testDescription: String { name }
    }

    /// One fixture per branch of `SemanticUnscoredCopy.emptyInsideSet`. The two "ranked" fixtures
    /// differ in the filtered count alone, and both carry unranked volumes, which must not win.
    /// The fixtures that rank nothing carry a filtered count, which must not win either.
    static let emptyCases: [EmptyCase] = [
        EmptyCase(name: "the set is empty on this device",
                  setSize: 0, ranked: 0, filteredOut: 4, volumes: 0, downloading: 0,
                  expected: "holds no documents"),
        EmptyCase(name: "members were ranked and the other filters removed some",
                  setSize: 40, ranked: 12, filteredOut: 1, volumes: 3, downloading: 0,
                  expected: "passes your other filters"),
        EmptyCase(name: "members were ranked, no filter removed any, and none is indexed here",
                  setSize: 40, ranked: 12, volumes: 3, downloading: 0,
                  expected: "is indexed on this device"),
        EmptyCase(name: "no member has a vector",
                  setSize: 40, ranked: 0, filteredOut: 4, volumes: 0, downloading: 0,
                  expected: "the app has no match data for them"),
        EmptyCase(name: "every missing match file is downloading",
                  setSize: 40, ranked: 0, volumes: 3, downloading: 3, expected: "still downloading"),
        EmptyCase(name: "match files are missing and not all are downloading",
                  setSize: 40, ranked: 0, filteredOut: 4, volumes: 3, downloading: 2,
                  expected: "Download Missing Match Files"),
    ]

    @Test("The empty state inside a set names what became of the set", arguments: emptyCases)
    func emptyStateInsideASet(_ fixture: EmptyCase) {
        let text = SemanticUnscoredCopy.emptyInsideSet(
            setSize: fixture.setSize, ranked: fixture.ranked, filteredOut: fixture.filteredOut,
            volumes: fixture.volumes, downloading: fixture.downloading, locale: Self.enUS)
        #expect(text.contains(fixture.expected), "\(fixture.name) read: \(text)")
        // Each sentence is its branch's own: no other fixture's words appear in it.
        for other in Self.emptyCases where other.expected != fixture.expected {
            #expect(!text.contains(other.expected), "\(fixture.name) also read as \(other.name): \(text)")
        }
    }

    /// Why a search of the whole series listed nothing, and what the page says (L174, the owner's answer 800). Until then it
    /// blamed the series, "Nothing in the scorable corpus reads close to this search.", for matches the filters removed.
    struct SeriesCase: Sendable, CustomTestStringConvertible {
        let name: String
        let disclosure: SemanticSearchBackend.Disclosure
        let heading: String
        let sentence: String?
        var testDescription: String { name }
    }

    static let filtered = "None of the matches the app found passes all of your filters. Try changing or removing one."
    static let notIndexed = "None of the matches the app found is in this device’s index."
    static let missing = "Match files for 187 volumes are required. Use Download Match Files for Every Volume in Settings to get the data needed to run this search."

    static let seriesCases: [SeriesCase] = [
        SeriesCase(name: "the filters removed every match", disclosure: disclosure(filteredOut: 14),
                   heading: "No Results", sentence: filtered),
        SeriesCase(name: "the filters removed every match the app could rank, and match files are missing for others",
                   disclosure: disclosure(unscored: 600, volumes: 187, filteredOut: 14),
                   heading: "No Results", sentence: filtered),
        // A volume filter drops matches in volumes that aren't on the device, and the run doesn't count those.
        SeriesCase(name: "a filter removed matches that aren't counted", disclosure: disclosure(filtersApplied: true),
                   heading: "No Results", sentence: filtered),
        SeriesCase(name: "nothing could be ranked, and match files are missing",
                   disclosure: disclosure(unscored: 800, volumes: 187),
                   heading: "No semantic matches yet", sentence: missing),
        SeriesCase(name: "nothing could be ranked under a filter that removed nothing, and match files are missing",
                   disclosure: disclosure(unscored: 800, volumes: 187, filtersApplied: true),
                   heading: "No semantic matches yet", sentence: missing),
        SeriesCase(name: "this device's index holds none of the matches", disclosure: disclosure(notIndexedHere: 3),
                   heading: "No Results", sentence: notIndexed),
        SeriesCase(name: "the filters removed some, and the index holds none of the rest",
                   disclosure: disclosure(filteredOut: 2, notIndexedHere: 3), heading: "No Results", sentence: filtered),
        SeriesCase(name: "the run leaves no reason", disclosure: disclosure(), heading: "No Results", sentence: nil),
    ]

    @Test("A search of the series that lists nothing says why, and blames the filters where they are why (L174)",
          arguments: seriesCases)
    func emptyStateOfTheSeries(_ fixture: SeriesCase) {
        #expect(SemanticModeStripCopy.emptyTitle(disclosure: fixture.disclosure) == fixture.heading)
        #expect(SemanticModeStripCopy.emptyStatement(disclosure: fixture.disclosure, locale: Self.enUS) == fixture.sentence)
    }

    @Test("The empty state reads the set's sentence for a run inside a set, and its heading waits only for match files")
    @MainActor
    func emptyStateFollowsTheRun() throws {
        #expect(SemanticModeStripCopy.emptyStatement(disclosure: nil, locale: Self.enUS) == nil)
        #expect(SemanticModeStripCopy.emptyTitle(disclosure: nil) == "No Results")

        // Forty in the set, thirty with no vector, ten without their file: none ranked, and the
        // files are what can be fetched.
        let withoutFiles = Self.disclosure(unscored: 10, volumes: 2, rankedWithin: 40, withoutVector: 30)
        #expect(SemanticModeStripCopy.emptyTitle(disclosure: withoutFiles) == "No semantic matches yet")
        let missingFiles = try #require(SemanticModeStripCopy.emptyStatement(disclosure: withoutFiles, locale: Self.enUS))
        #expect(missingFiles.contains("match files for 2 volumes are not on this device"))

        // Forty in the set, five with no vector, the rest ranked: the list is empty because the
        // other filters removed the closest of them. Where no filter removed any, the app does
        // not blame one.
        let filteredRun = Self.disclosure(rankedWithin: 40, withoutVector: 5, filteredOut: 35)
        #expect(SemanticModeStripCopy.emptyTitle(disclosure: filteredRun) == "No Results")
        let filtered = try #require(SemanticModeStripCopy.emptyStatement(disclosure: filteredRun, locale: Self.enUS))
        #expect(filtered.contains("passes your other filters"))
        let unfiltered = try #require(SemanticModeStripCopy.emptyStatement(
            disclosure: Self.disclosure(rankedWithin: 40, withoutVector: 5, notIndexedHere: 35),
            locale: Self.enUS))
        #expect(!unfiltered.contains("filters"))
        #expect(unfiltered.contains("is indexed on this device"))
        // Some ranked and some without their file: the list isn't empty for want of files.
        #expect(SemanticModeStripCopy.emptyTitle(
            disclosure: Self.disclosure(unscored: 10, volumes: 2, rankedWithin: 40, filteredOut: 30)) == "No Results")
    }

    // MARK: The prompt

    #if !SWIFT_PACKAGE
    // `SearchMode` is the app's.
    @Test("The pre-search prompt names the set in both modes, and stands aside without one")
    func promptNamesTheSet() {
        // #1688's fourth line: Keywords read "Enter keywords to search the FRUS corpus." inside a set.
        #expect(SearchMode.keywords.documentSetPrompt(size: 212)
                == "Enter keywords to search the 212 documents you are searching within.")
        #expect(SearchMode.keywords.documentSetPrompt(size: 1_204)?.contains(1_204.formatted()) == true,
                "the count is grouped")
        #expect(SearchMode.keywords.documentSetPrompt(size: 1)
                == "Enter keywords to search the 1 document you are searching within.")
        #expect(SearchMode.keywords.documentSetPrompt(size: nil) == nil, "with no set, the volume prompt stands")
        #expect(SearchMode.meaning.documentSetPrompt(size: nil) == nil)
        let prompt = SearchMode.meaning.documentSetPrompt(size: 212)
        #expect(prompt?.contains("212 documents you are searching within") == true)
        #expect(SearchMode.meaning.documentSetPrompt(size: 1)?.contains("1 document you") == true)
        #expect(SearchMode.meaning.documentSetPrompt(size: 0)?.contains("holds no documents") == true)
    }
    #endif

    // MARK: The wiring

    #if !SWIFT_PACKAGE
    // It reads the app's views.
    @Test("Both hosts hand the strip the live set's size, and the iPhone prompt reads it first")
    func hostsPassTheLiveSet() throws {
        let iOS = Self.squeezed(try Self.source("FRUSExplorer/Search/SearchView.swift"))
        let mac = Self.squeezed(try Self.source("FRUSExplorer/App/SearchSheet.swift"))
        #expect(iOS.contains(Self.squeezed("""
            SemanticModeStrip(disclosure: vm.semanticDisclosure,
                              beyondCount: vm.beyondLibraryHits.count,
                              pendingSetSize: vm.documentSetSize, scoreNote: vm.scoreNote)
            """)))
        #expect(mac.contains(Self.squeezed("""
            SemanticModeStrip(disclosure: searchVM.semanticDisclosure,
                              beyondCount: searchVM.beyondLibraryHits.count,
                              pendingSetSize: searchVM.documentSetSize)
            """)))
        #expect(iOS.contains(Self.squeezed("""
            Text(vm.searchMode.documentSetPrompt(size: vm.documentSetSize)
                 ?? vm.searchMode.initialPrompt(scoped: !vm.effectiveVolumeIds.isEmpty))
            """)))
    }
    #endif

    #if !SWIFT_PACKAGE
    // It reads the app's view models.
    /// The strip's live size and the engine's set are read from one value on each platform: the
    /// parameters the Meaning run is handed. Were the run given other parameters, the strip would
    /// name a set the search does not rank inside.
    @Test("Each view model hands the engine the parameters whose set the strip counts")
    func engineIsHandedTheParametersTheStripCounts() throws {
        let iOS = Self.squeezed(try Self.source("FRUSExplorer/Search/SearchViewModel.swift"))
        let mac = Self.squeezed(try Self.source("FRUSExplorer/App/MacSearchViewModel.swift"))
        #expect(iOS.contains(Self.squeezed("let ran = searchParameters")))
        #expect(iOS.contains(Self.squeezed(
            "let outcome = try await backend.run(query: submittedQuery, parameters: ran)")))
        // While a list cut at its ceiling is held a question ranks its whole match, not the parameters' set, and the
        // strip counts that match where it is known (#1577 lane 6; `WholeMatchRulesTests.theSetSizeAhead`).
        #expect(iOS.contains(Self.squeezed("""
            var documentSetSize: Int? {
                if let base = pinnedBase, base.ranksWholeMatch { return base.wholeMatchSetSize(for: parametersOutsideBase) }
                return searchParameters.documentIds?.count
            }
            """)))
        #expect(mac.contains(Self.squeezed("let ran = parameters")))
        #expect(mac.contains(Self.squeezed(
            "let outcome = try await backend.run(query: query, parameters: ran)")))
        // A plain Meaning run holds no list, so its parameters are the window's; while a list is held a question
        // ranks it, with the list joined to the gate, and the strip counts that set (#1577 lane 5), or its whole match
        // (lane 6).
        #expect(mac.contains(Self.squeezed("""
            var documentSetSize: Int? {
                if let base = pinnedBase, base.ranksWholeMatch { return base.wholeMatchSetSize(for: parameters) }
                return LayeredResultComposer.gating(parameters, inside: pinnedBase).documentIds?.count
            }
            """)))
    }
    #endif

    #if !SWIFT_PACKAGE
    // It reads the app's views.
    /// The emptied field's block in `SearchView`'s keywords handler, from its condition to its close.
    private static func emptiedFieldBlock() throws -> Substring {
        let iOS = try source("FRUSExplorer/Search/SearchView.swift")
        let handler = try #require(iOS.range(of: ".onChange(of: vm.keywords) { _, newValue in"))
        let afterHandler = iOS[handler.upperBound...]
        let block = try #require(afterHandler.range(of: "if newValue.isEmpty {"))
        let blockEnd = try #require(afterHandler[block.upperBound...].range(of: "\n                    }\n"))
        return afterHandler[block.upperBound..<blockEnd.lowerBound]
    }
    #endif

    #if !SWIFT_PACKAGE
    // It reads the app's views.
    /// What the emptied field does to the rows (#1758): its block calls `SearchView.endSearch()`, which closes the
    /// facet panel and asks the view model's `endSearchOnScreen()`, whose body this is.
    private static func endSearchOnScreenBody() throws -> Substring {
        let view = try source("FRUSExplorer/Search/SearchView.swift")
        let endSearch = try #require(view.range(of: "    private func endSearch() {"))
        let endSearchEnd = try #require(view[endSearch.upperBound...].range(of: "\n    }\n"))
        #expect(view[endSearch.upperBound..<endSearchEnd.lowerBound].contains("vm.endSearchOnScreen()"),
                "`SearchView.endSearch()` no longer asks the view model to clear the rows")
        let model = try source("FRUSExplorer/Search/SearchViewModel.swift")
        let function = try #require(model.range(of: "    func endSearchOnScreen() {"))
        let functionEnd = try #require(model[function.upperBound...].range(of: "\n    }\n"))
        return model[function.upperBound..<functionEnd.lowerBound]
    }
    #endif

    #if !SWIFT_PACKAGE
    // It reads the app's views and view models.
    /// Two places clear a search's rows without running one: the emptied field on iPhone and
    /// iPad, and a rebuilt index on the Mac. Each must clear the Meaning disclosure with the
    /// rows, or the strip goes on describing a run whose rows are gone. Matched on the handler's
    /// own block, from its condition to the statement; since #1758 the emptied field's block ends
    /// the search through `SearchView.endSearch()`, and the clear is the view model's.
    @Test("Where rows are cleared without a run, the last Meaning run's disclosure goes with them")
    func clearedRowsTakeTheDisclosureWithThem() throws {
        #expect(try Self.emptiedFieldBlock().contains("endSearch()"), "precondition: this is the block that clears the rows")
        let body = try Self.endSearchOnScreenBody()
        #expect(body.contains("results    = []"), "precondition: this is the function that clears the rows")
        #expect(body.contains("semanticDisclosure = nil"))

        let mac = try Self.source("FRUSExplorer/App/SearchSheet.swift")
        let rebuilt = try #require(mac.range(of: ".onChange(of: appState.indexGeneration) { _, _ in"))
        let afterRebuilt = mac[rebuilt.upperBound...]
        let rebuiltEnd = try #require(afterRebuilt.range(of: "\n        }\n"))
        let rebuiltBody = afterRebuilt[..<rebuiltEnd.lowerBound]
        #expect(rebuiltBody.contains("searchVM.results = []"), "precondition: this is the block that clears the rows")
        #expect(rebuiltBody.contains("searchVM.semanticDisclosure = nil"))
    }
    #endif

    #if !SWIFT_PACKAGE
    // It reads the app's views and view models.
    /// The same two places replace the search under way (#1648). Neither runs a search, so nothing else would: a run
    /// still out when the rows are cleared put them back, under the emptied field or over the rebuilt index.
    /// `HybridSearchModeTests.clearingTheListReplacesTheRunUnderWay` drives what the call does.
    ///
    /// The emptied field first lets a search with no words stand (the review's finding). A hand-off or a recalled
    /// search with no words empties the field itself, and the search it starts can be under way before the field's
    /// handler runs; replaced there, a person's Find all mentions came back as the empty prompt.
    /// `HybridSearchModeTests.aSearchWithNoWordsUnderWayIsNotTheFields` drives the property it asks.
    @Test("Where rows are cleared without a run, the search under way is replaced, unless it has no words (#1648)")
    func clearedRowsReplaceTheSearchUnderWay() throws {
        // Since #1758 the emptied field's block ends the search through `SearchView.endSearch()`, and the replace
        // and the clear are the view model's `endSearchOnScreen()`.
        let body = try Self.emptiedFieldBlock()
        let stands = try #require(body.range(of: "guard !vm.isSearchingWithNoWords else { return }"),
                                  "the emptied field replaces the search a keyword-less hand-off has just started")
        let ended = try #require(body.range(of: "endSearch()"), "precondition: this is the block that clears the rows")
        #expect(stands.upperBound < ended.lowerBound,
                "the field's handler replaces or clears before it asks whether the search under way has words")
        let clear = try Self.endSearchOnScreenBody()
        let replaced = try #require(clear.range(of: "replaceSearchesUnderWay()"))
        let cleared = try #require(clear.range(of: "results    = []"))
        #expect(replaced.lowerBound < cleared.lowerBound, "the rows are cleared before the search under way is replaced")

        let mac = try Self.source("FRUSExplorer/App/SearchSheet.swift")
        let rebuilt = try #require(mac.range(of: ".onChange(of: appState.indexGeneration) { _, _ in"))
        let afterRebuilt = mac[rebuilt.upperBound...]
        let rebuiltEnd = try #require(afterRebuilt.range(of: "\n        }\n"))
        let rebuiltBody = afterRebuilt[..<rebuiltEnd.lowerBound]
        #expect(rebuiltBody.contains("searchVM.results = []"), "precondition: this is the block that clears the rows")
        #expect(rebuiltBody.contains("searchVM.replaceSearchesUnderWay()"))
    }
    #endif

    // MARK: The timing lines

    @Test("The Meaning line carries the set's counts and four stage times, in milliseconds")
    func meaningLine() {
        let line = SearchTimingLog.line(SearchTimingLog.MeaningInSet(
            setSize: 1_000, withVector: 987, volumes: 14, ranked: 950,
            encode: .microseconds(412_340), resolve: .microseconds(1_210),
            shards: .milliseconds(38), score: .microseconds(940)))
        #expect(line == "meaning-in-set docs=1000 vectors=987 volumes=14 ranked=950"
                + " encode_ms=412.3 resolve_ms=1.2 shards_ms=38.0 score_ms=0.9")
    }

    @Test("The keyword line carries the set's size, the rows, and the two waits")
    func keywordLine() {
        let line = SearchTimingLog.line(SearchTimingLog.GatedKeyword(
            setSize: 100, rowCount: 37, rows: .microseconds(812_500), total: .seconds(2)))
        #expect(line == "gated-keyword docs=100 rows=37 rows_ms=812.5 total_ms=2000.0")
    }

    #if !SWIFT_PACKAGE
    // It reads the app's view models.
    /// Matched on the call inside the condition, not on a window of text: each view model records
    /// the keyword line where the executed parameters carry a set, and nowhere else.
    ///
    /// The rows' time and the total's are the fetch's own, taken as each comes back (`SearchListFetch`, since row L178), and
    /// the rows counted are the ones it brought, whatever a held list leaves of them.
    @Test("Both view models time a keyword search only where it ran inside a set")
    func bothViewModelsTimeAGatedKeywordSearch() throws {
        let iOS = Self.squeezed(try Self.source("FRUSExplorer/Search/SearchViewModel.swift"))
        let mac = Self.squeezed(try Self.source("FRUSExplorer/App/MacSearchViewModel.swift"))
        #expect(iOS.contains(Self.squeezed("""
            if let documentSet = params.documentIds {
                SearchTimingLog.record(SearchTimingLog.GatedKeyword(
                    setSize: documentSet.count, rowCount: fetched.rows.count,
                    rows: fetched.rowsTime, total: fetched.totalTime))
            }
            """)))
        #expect(mac.contains(Self.squeezed("""
            if let documentSet = frozenParams.documentIds {
                SearchTimingLog.record(SearchTimingLog.GatedKeyword(
                    setSize: documentSet.count, rowCount: fetched.rows.count,
                    rows: fetched.rowsTime, total: fetched.totalTime))
            }
            """)))
        // The total's time is taken as the count comes back, for both: beside the rows, and where there's a first page
        // before the rest of them.
        let fetch = Self.squeezed(try Self.source("FRUSCoreKit/Search/SearchListFetch.swift"))
        #expect(fetch.contains(Self.squeezed("""
            return SearchListFetch(rows: rows, total: await counted, rowsTime: rowsTime, totalTime: clock.now - sent)
            """)))
        #expect(fetch.contains(Self.squeezed("""
            let page = SearchFirstPage(rows: first, total: await total(of: parameters))
            let totalTime = clock.now - sent
            """)))
        for source in [iOS, mac] {
            #expect(source.components(separatedBy: "SearchTimingLog.record(").count == 2,
                    "one timing call in each view model")
        }
    }
    #endif

    /// The Meaning line is written on the path that scored something, with the stage times that
    /// path took. Matched on the call and its arguments.
    @Test("The searcher writes the Meaning line from the stages it timed")
    func searcherWritesTheMeaningLine() throws {
        let searcher = Self.squeezed(try Self.source("FRUSCoreKit/Search/SemanticQuerySearcher.swift"))
        #expect(searcher.contains(Self.squeezed("""
            SearchTimingLog.record(SearchTimingLog.MeaningInSet(
                setSize: distinct.count,
                withVector: members.count,
                volumes: volumesAsked,
                ranked: ranked.count,
                encode: encodeTime,
                resolve: resolveTime,
                shards: shardTime,
                score: scoreTime))
            """)))
        #expect(searcher.components(separatedBy: "SearchTimingLog.record(").count == 2)
    }
}
