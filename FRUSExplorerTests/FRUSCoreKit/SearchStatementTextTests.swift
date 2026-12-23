// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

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
// SHA-256 is CryptoKit's on Apple platforms; on Linux the web edition supplies swift-crypto's Crypto.
#if canImport(CryptoKit)
import CryptoKit
#else
import Crypto
#endif

// MARK: - SearchStatementTextTests

/// The statements the app's search runs on its user half, held to their text and binds byte for byte.
///
/// FRUS Explorer Light's S17a lets a search read its user half, the notes and summaries its words
/// match, the tags its filter, its rows and its tag counts read, and the texts its exact-word filter
/// reads among them, from a store a host attaches (`SearchUserSource`). The app passes no source, and
/// reads the index's own `user_content` and `document_cache` columns as it did. This suite runs every
/// route to those statements over an index of the app's, through the app's calls, records each
/// statement the pipeline ran as SQLite expanded it with its bound values
/// (`IndexingPipeline.setStatementTraceForTesting(_:)`), and pins the record by SHA-256 and count.
///
/// The pin was taken by running this file, with the trace hook alone copied in, against `v2` at
/// `9fa4375d`, the tree before S17a: so it says the app's statements are the text and binds they were.
/// A change to one of them fails it, by design, as `ReaderPageTests`' pins fail on a change to the
/// page: re-take the pin from the failure, which writes the statements to a file to compare, and say
/// why above it.
///
/// Version history:
///   1.0 — FRUS Explorer Light S17a: initial implementation
///   1.1 — index version 72: the pin re-taken for the rows' stored classification marking
///   1.2 — 2026-12-22 (row L170): the pin re-taken for *Documents only*, which leaves out the editors' own front matter
///   1.3 — 2026-12-23 (row L178): the pin re-taken for the number order of a search with filters and no words, whose own
///         tests are `FilterOnlySearchOrderTests`, below. The rows of a long list, read with no text, are held to
///         these statements by `SearchRowsTests`
@Suite("FRUSCoreKit — the app's search statements on its user half, by their text")
struct SearchStatementTextTests {

    static let volume = "frus1970v01"
    static let tagA = "AAAAAAAA-0000-4000-8000-000000000001"
    static let tagB = "BBBBBBBB-0000-4000-8000-000000000002"

    /// The searches every route runs: each scope of the user half alone and with the corpus, a refusal,
    /// the exact-word filter over each, the tag filter alone and beside a document gate, every other
    /// filter the clause renders, and the filter-only path a person, a rollup or a subject runs.
    static let searches: [SearchParameters] = {
        func search(_ keywords: String?, documents: Bool = true, summaries: Bool = true, notes: Bool = true,
                    _ edit: (inout SearchParameters) -> Void = { _ in }) -> SearchParameters {
            var parameters = SearchParameters(keywords: keywords, includeDocumentText: documents,
                                              includeSummaries: summaries, includeNotes: notes)
            edit(&parameters)
            return parameters
        }
        let key = { (document: String) in "\(volume)/\(document)" }
        return [
            search("telegram"),
            search("telegram", summaries: false, notes: false),
            search("zanzibar", documents: false),
            search("zanzibar", documents: false, summaries: false),
            search("quixotic", documents: false, notes: false),
            search("telegram OR quixotic", notes: false),
            search("=Telegram"),
            search("=Zanzibar", documents: false),
            search("=Zanzibar =cable", summaries: false),
            search("berlin") { $0.userTagIds = [tagA] },
            search("berlin") { $0.userTagIds = [tagA, tagB] },
            search("berlin", documents: false) { $0.userTagIds = [tagA.lowercased()] },
            search("berlin") { $0.documentIds = [key("d2"), key("d6"), key("d9")] },
            search("berlin") { $0.documentIds = [key("d2"), key("d6")]; $0.userTagIds = [tagA] },
            search("=Berlin") { $0.documentIds = [key("d2"), key("d4")] },
            search("berlin") { $0.documentIds = [] },
            search("talks") {
                $0.volumeIds = [volume]
                $0.dateRange = DateRange(earliest: "1960-01-01", latest: "1975-12-31")
                $0.yearKeys = ["1970"]
                $0.documentTypeFilter = .documentsOnly
                $0.includeFrontMatter = false
                $0.excludeDocumentIds = [key("d3")]
            },
            search(nil) { $0.personRef = "p1"; $0.userTagIds = [tagA] },
            search(nil) { $0.personRollupId = 7 },
            search(nil) { $0.subjectRef = "rec_none"; $0.subjectName = "None" },
            search("telegram") { $0.subjectBucketKey = "None/None" },
            search("-telegram"),
        ]
    }()

    /// Writes a volume of twelve documents: d1, d6 and d11 with "Telegram" in their heads, and d3,
    /// d6, d9 and d12 with "telegrams" in their text; every one on Berlin.
    static func writeVolume(in volumes: URL) throws {
        let documents = (1...12).map { n in
            "<div type=\"document\" xml:id=\"d\(n)\" n=\"\(n)\"><head>\(n). \(n % 5 == 1 ? "Telegram" : "Memorandum")</head>"
                + "<p>Text \(n) on Berlin and \(n % 3 == 0 ? "telegrams" : "talks").</p></div>"
        }.joined(separator: "\n")
        let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>\(volume)</title></titleStmt>
              <publicationStmt><date>1970</date></publicationStmt>
              <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
              <text><body><div type="compilation" xml:id="comp1">\(documents)</div></body></text>
            </TEI>
            """
        try Data(xml.utf8).write(to: volumes.appendingPathComponent("\(volume).xml"))
    }

    @Test("With no source passed, each statement a search, count, key set, facet match or tag count runs on the user half is the text and binds it was before S17a")
    func theAppsStatementsAreTheirText() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSStatementText-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        try Self.writeVolume(in: volumes)
        let database = dir.appendingPathComponent("index.db")
        let store = try FTS5Store(databaseURL: database)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: database, volumesDirectory: volumes,
                                            resources: .none, defaults: InMemoryIndexingStampStore())
        try await pipeline.indexVolume(Self.volume)
        // The user half as the app's writers keep it in the index.
        try await pipeline.updateNoteText(volumeId: Self.volume, documentId: "d2", bodyText: "Zanzibar cable on the Berlin talks")
        try await pipeline.updateSummaryText(volumeId: Self.volume, documentId: "d4", responseText: "A quixotic proposal about Berlin")
        try await pipeline.updateNoteText(volumeId: Self.volume, documentId: "d6", bodyText: "Telegram about Zanzibar")
        try await pipeline.updateUserTagIds(volumeId: Self.volume, documentId: "d2", userTagIds: "\(Self.tagA) \(Self.tagB)")
        try await pipeline.updateUserTagIds(volumeId: Self.volume, documentId: "d6", userTagIds: Self.tagA)
        let service = SearchService(fts5Store: store, pipeline: pipeline)
        let tags = [Self.tagA, Self.tagB, "CCCCCCCC-0000-4000-8000-000000000003"]
        let keys = [(volumeId: Self.volume, documentId: "d2"), (volumeId: Self.volume, documentId: "d6"),
                    (volumeId: Self.volume, documentId: "d40")]

        let trace = StatementTraceForTesting()
        await pipeline.setStatementTraceForTesting(trace)
        for parameters in Self.searches {
            _ = try? await service.searchCount(parameters: parameters)
            _ = try? await service.matchKeys(parameters: parameters)
            _ = try? await service.filterKeySet(parameters: parameters)
            _ = try? await service.resultSetFacets(parameters: parameters, request: FacetRequest(sections: []))
            guard let expressions = try? await service.matchExpressions(for: parameters) else { continue }
            let filters = await service.filtersForTesting(parameters)
            // The search's statement, with the expressions and filters `search(parameters:limit:offset:)`
            // passes it. The search's snippet pass is left out: it asks the vocabulary about each term in
            // the order of a `Set`, which is another in each process, and reads nothing of the user half.
            for (limit, offset) in [(20, 0), (5, 5)] {
                _ = try? await pipeline.searchDocuments(corpusMatch: expressions.corpus, userContentMatch: expressions.userContent,
                                                        filters: filters, limit: limit, offset: offset)
            }
            // The filter sheet's tag counts, by the app's route (`SearchViewModel.loadUserTagCounts`), and
            // the parity shapes the suites keep, which take the same match and filters.
            _ = try? await pipeline.userTagCounts(corpusMatch: expressions.corpus, userContentMatch: expressions.userContent,
                                                  filters: filters, tagIds: tags)
            _ = try? await pipeline.userTagCountsJoinedMaterializationForTesting(
                corpusMatch: expressions.corpus, userContentMatch: expressions.userContent, filters: filters, tagIds: tags)
            _ = try? await pipeline.resultSetFacetsJoinedMaterializationForTesting(
                corpusMatch: expressions.corpus, userContentMatch: expressions.userContent, filters: filters,
                request: FacetRequest(sections: []))
            _ = try? await pipeline.searchDocumentsSinglePhaseForTesting(
                corpusMatch: expressions.corpus, userContentMatch: expressions.userContent, filters: filters, limit: 20, offset: 0)
            _ = try? await pipeline.searchDocumentsGateByKeyForTesting(
                corpusMatch: expressions.corpus, userContentMatch: expressions.userContent, filters: filters, limit: 20, offset: 0)
            _ = try? await pipeline.searchDocumentsCountGateByKeyForTesting(
                corpusMatch: expressions.corpus, userContentMatch: expressions.userContent, filters: filters)
        }
        // A meaning search's routes: its tag counts over its keys, its rows, and the other readers of a
        // document's tags.
        _ = try await pipeline.userTagCounts(corpusMatch: nil, userContentMatch: nil, filters: SearchSQLFilters(),
                                             tagIds: tags, documentKeys: keys)
        _ = try await service.semanticResultRows(forKeys: keys)
        _ = try await pipeline.documentKeys(forUserTagId: Self.tagA)
        _ = try await pipeline.currentUserTagIds(volumeId: Self.volume, documentId: "d2")
        await pipeline.setStatementTraceForTesting(nil)

        let statements = trace.statements
        let text = statements.joined(separator: "\n")
        let digest = SHA256.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined()
        // Taken at `v2` 9fa4375d with the trace hook copied in, and nothing else changed: the property
        // `statementTrace`, `setStatementTraceForTesting(_:)`, the line in `auxPrepare` that notes each
        // statement prepared, and `StatementTraceForTesting`.
        // Re-taken for index version 72, when a search row began carrying the classification marking
        // the index stores (`IndexedSearchRow.classification`): the record at `v2` 7ac8ee00 (365
        // statements, `c80c2976…`) and this one differ in 85 statements, each the rows' select list
        // gaining `ds.classification` and a `LEFT JOIN document_sources ds` on the row's
        // `(volume_id, document_id)`, and in nothing else. The user half reads as it did.
        // Re-taken twice for version 1.1.1. Row L170: *Documents only* began leaving out the front matter that a volume's editors
        // wrote (the owner's answer 822), and its condition stands 12 times in the record, where `dc.is_editorial_note = 0`
        // stood alone. Row L178: a search with filters and no words began to list its documents by number (the owner's answer
        // 856), and twelve statements changed, each of them that search's, in its `ORDER BY` and in the index it names. With
        // both put back, the record's digest is the one it had (`ab7a4ce9…`), so nothing else in it moved. None of these
        // searches asks for a phrase, so L170's rule for one (`PhraseAcrossHeading`) left them as they were.
        let pinned = (count: 365, sha256: "e76d32228b4a82abdb22b426e4f68d58223ccc35a0696e574f7de59931d7891a")
        if statements.count != pinned.count || digest != pinned.sha256 {
            let record = FileManager.default.temporaryDirectory
                .appendingPathComponent("SearchStatementText-\(digest.prefix(12)).txt")
            try? Data(text.utf8).write(to: record)
            Issue.record("""
                \(statements.count) statements, SHA-256 \(digest), where the pin is \(pinned.count) and \(pinned.sha256). \
                They are written to \(record.path), to compare with the same file from the tree the pin was taken at.
                """)
        }
        // Each route ran, so the pin holds what it says it holds.
        #expect(statements.contains { $0.contains("bm25(user_content)") && $0.contains("UNION ALL") })
        #expect(statements.contains { $0.hasPrefix("WITH tv(id) AS (VALUES") })
        #expect(statements.contains { $0.contains("frus_exact_word(dc.note_text,") })
        #expect(statements.contains { $0.contains("LIKE ('% ' || '\(Self.tagA.lowercased())' || ' %')") })
        #expect(statements.contains { $0.contains("WITH wanted(v, d) AS (VALUES") })
        #expect(statements.contains { $0.contains("FROM document_cache\nWHERE (' ' || COALESCE(user_tag_ids, '')") })
    }
}

// MARK: - FilterOnlySearchOrderTests (row L178, the owner's answer 856)

/// A search with filters and no words, such as Find all mentions of a person, lists its documents by volume, and in a
/// volume by number.
///
/// Its statement ended `ORDER BY dc.volume_id, dc.document_id`, and a document's id is text, so a volume's documents came as
/// 1, 10, 100, 2. The search is cut at its limit in the same order, so a list of more documents than that kept 1, 10 and 100
/// of the last volume it reached and left 2 out.
///
/// ## The fixture
/// The four ids whose three orders all differ, as in `ArchivalNeighbourOrderTests`: each volume writes them d100, d9, d10, d2,
/// which is the order the index stores them in; by text they go d10, d100, d2, d9; by number, d2, d9, d10, d100. Two volumes,
/// the later-named indexed first. Each document names one person, and d3, which each volume holds as well, names nobody.
///
/// Version history:
///   1.0 — 2026-12-23 (row L178): initial implementation
@Suite("FRUSCoreKit — a search with filters and no words lists documents by number (row L178)")
struct FilterOnlySearchOrderTests {

    /// Each volume's documents that name the person, as the volume writes them.
    static let written = ["d100", "d9", "d10", "d2"]
    /// The same documents, by number.
    static let byNumber = ["d2", "d9", "d10", "d100"]
    static let volumes = ["frus1969-76v01", "frus1969-76v02"]
    /// Every document that names the person, in the order the search lists them.
    static let expected = volumes.flatMap { volume in byNumber.map { "\(volume)/\($0)" } }

    /// Runs `body` over an index of the two volumes, each document dated 1970.
    private func withIndex(_ body: (IndexingPipeline, SearchService) async throws -> Void) async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSFilterOnlyOrder-\(UUID().uuidString)", isDirectory: true)
        let volumesDirectory = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumesDirectory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let database = dir.appendingPathComponent("index.db")
        let store = try FTS5Store(databaseURL: database)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: database, volumesDirectory: volumesDirectory,
                                            resources: .none, defaults: InMemoryIndexingStampStore())
        for volume in Self.volumes.reversed() {
            let documents = (Self.written + ["d3"]).map { id in
                let person = id == "d3" ? "Nobody" : "<persName corresp=\"#p1\">Acheson</persName>"
                return "<div type=\"document\" xml:id=\"\(id)\" n=\"\(id.dropFirst())\" frus:doc-dateTime-min=\"1970-03-01T00:00:00-05:00\" "
                    + "frus:doc-dateTime-max=\"1970-03-01T00:00:00-05:00\"><head>\(id.dropFirst()). Memorandum</head><p>\(person) spoke.</p></div>"
            }.joined(separator: "\n")
            try Data("""
                <?xml version="1.0" encoding="UTF-8"?>
                <TEI xmlns="http://www.tei-c.org/ns/1.0" xmlns:frus="http://history.state.gov/frus/ns/1.0">
                  <teiHeader><fileDesc><titleStmt><title>\(volume)</title></titleStmt>
                  <publicationStmt><date>1970</date></publicationStmt>
                  <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
                  <text><body><div type="compilation" xml:id="comp1">\(documents)</div></body></text>
                </TEI>
                """.utf8).write(to: volumesDirectory.appendingPathComponent("\(volume).xml"))
            try await pipeline.indexVolume(volume)
        }
        try await body(pipeline, SearchService(fts5Store: store, pipeline: pipeline))
    }

    @Test("A person's documents come by volume and number, and nobody else's come with them")
    func byVolumeAndNumber() async throws {
        try await withIndex { _, service in
            let found = try await service.search(parameters: SearchParameters(personRef: "p1"), limit: 100)
            #expect(found.map(\.id) == Self.expected)
        }
    }

    @Test("A list longer than its limit keeps the lowest numbers, and the next window goes on from there")
    func theLimitKeepsTheLowestNumbers() async throws {
        try await withIndex { _, service in
            let person = SearchParameters(personRef: "p1")
            let first = try await service.search(parameters: person, limit: 3)
            // By the text of the ids these were documents 10, 100 and 2.
            #expect(first.map(\.id) == ["frus1969-76v01/d2", "frus1969-76v01/d9", "frus1969-76v01/d10"])
            let next = try await service.search(parameters: person, limit: 3, offset: 3)
            #expect(next.map(\.id) == ["frus1969-76v01/d100", "frus1969-76v02/d2", "frus1969-76v02/d9"])
            #expect(try await service.searchCount(parameters: person) == 8, "the count is of every match")
        }
    }

    /// Other filters, each beside the person, since each can send SQLite to another index: two volumes, a date range, documents
    /// only, with and without front matter, a set of documents, a document left out, and a year.
    static let filters: [@Sendable (inout SearchParameters) -> Void] = [
        { $0.volumeIds = ["frus1969-76v02", "frus1969-76v01"] },
        { $0.dateRange = DateRange(earliest: "1970-01-01", latest: "1970-12-31") },
        { $0.documentTypeFilter = .documentsOnly },
        { $0.includeFrontMatter = false; $0.documentTypeFilter = .documentsOnly },
        { $0.documentIds = expected.shuffled() + ["frus1969-76v01/d3"] },
        { $0.excludeDocumentIds = ["frus1969-76v01/d3"] },
        { $0.yearKeys = ["1970"] },
    ]

    @Test("Each other filter beside the person leaves the order as it is", arguments: filters.indices)
    func everyFilterKeepsTheOrder(filter: Int) async throws {
        try await withIndex { _, service in
            var parameters = SearchParameters(personRef: "p1")
            Self.filters[filter](&parameters)
            let found = try await service.search(parameters: parameters, limit: 100)
            #expect(found.map(\.id) == Self.expected)
        }
    }

    /// The cost of the order, by the plan. The volumes come in order from the primary key's index, and SQLite sorts one volume
    /// at a time, so a statement with a limit stops at it. Sorted in one piece, every match is read before the first row. Left
    /// to choose, SQLite does that for each of these but the last two.
    @Test("The search sorts one volume at a time")
    func sortsOneVolumeAtATime() async throws {
        try await withIndex { pipeline, _ in
            for filters in [SearchSQLFilters(personRef: "p1"), SearchSQLFilters(personRollupId: 1), SearchSQLFilters(subjectBucket: 1),
                            SearchSQLFilters(subjectRef: 1), SearchSQLFilters(includeFrontMatter: false, personRef: "p1"),
                            SearchSQLFilters(personRef: "p1", documentTypeFilter: .documentsOnly),
                            SearchSQLFilters(includeFrontMatter: false, personRef: "p1", documentTypeFilter: .documentsOnly),
                            SearchSQLFilters(volumeIds: Self.volumes, personRef: "p1")] {
                let plan = try await pipeline.searchDocumentsPlanForTesting(
                    corpusMatch: nil, userContentMatch: nil, filters: filters, limit: 7_500, offset: 0)
                // SQLite has said it in both ways, by its version.
                #expect(plan.contains("LAST 5 TERMS OF ORDER BY") || plan.contains("RIGHT PART OF ORDER BY"), "\(plan)")
            }
        }
    }

    /// A set of documents, such as a working corpus, is looked up by its rows, where the key's index would be read whole for it.
    @Test("Inside a set of documents, the search looks up their rows")
    func looksUpASetOfDocuments() async throws {
        try await withIndex { pipeline, _ in
            let plan = try await pipeline.searchDocumentsPlanForTesting(
                corpusMatch: nil, userContentMatch: nil,
                filters: SearchSQLFilters(documentIds: Self.expected, personRef: "p1"), limit: 7_500, offset: 0)
            #expect(plan.contains("SEARCH dc USING INTEGER PRIMARY KEY (rowid=?)"), "\(plan)")
        }
    }
}
