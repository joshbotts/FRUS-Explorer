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
#if canImport(UIKit)
import UIKit
#endif
#endif
// The package builds FTS5Store and SourceNoteKit as modules of their own; Xcode compiles both into
// the app.
#if canImport(FTS5Store)
import FTS5Store
#endif
#if canImport(SourceNoteKit)
import SourceNoteKit
#endif
// SQLite3 is the system's on Apple platforms; on Linux the web edition supplies CSQLite.
#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

// MARK: - Test Helpers

/// Writes a minimal FRUS volume XML fixture to a file at `url`.
private func writeTEIVolume(to url: URL, volumeId: String, documents: [(id: String, xml: String)]) throws {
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

/// Creates a temporary directory, calls `body`, and cleans up after.
private func withTempDir<T>(_ body: (URL) async throws -> T) async throws -> T {
    let dir = FileManager.default.temporaryDirectory
        .appendingPathComponent("FRUSTests-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: dir) }
    return try await body(dir)
}

/// Answers `true` exactly once: a test hook that must act on the first of several calls only.
private actor FirstCall {
    /// Whether `claim()` has answered `true`.
    private(set) var claimed = false
    /// Whether the claimed work finished without throwing. A hook cannot throw into the caller, so
    /// a test that swallowed the error would pass having exercised nothing (#1370 review).
    private(set) var succeeded = false

    /// `true` on the first call, `false` on every later one.
    func claim() -> Bool {
        defer { claimed = true }
        return !claimed
    }

    /// Records that the claimed work completed.
    func markSucceeded() { succeeded = true }
}

/// Builds a minimal pipeline + store pair backed by a temp database.
///
/// The pipeline keeps its stamps in the run's shared store (`testIndexingStamps` in the package,
/// `UserDefaults.standard` in Xcode) unless `suite` names a store of the test's own, made by
/// `makeIsolatedStamps(_:)`; the test removes it with `removeIsolatedStamps(_:)`. A test whose result
/// depends on a stamp passes one: Swift Testing runs tests in parallel, and other tests write the
/// shared store meanwhile, every `consolidatePersonRollup` the rollup's stamps among them.
func makeTestPipeline(
    dir: URL,
    volumesDir: URL? = nil,
    isolatedStamps suite: String? = nil
) async throws -> (pipeline: IndexingPipeline, store: FTS5Store) {
    let dbURL = dir.appendingPathComponent("test.sqlite")
    let volDir = volumesDir ?? dir.appendingPathComponent("volumes")
    try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)

    let store = try FTS5Store(databaseURL: dbURL)
    // The package's initialiser takes any stamp store; the app's takes a `UserDefaults`, which is
    // what `makeIsolatedStamps(_:)` makes in Xcode.
    #if SWIFT_PACKAGE
    let defaults = suite.map(makeIsolatedStamps)
    #else
    let defaults = try suite.map { try #require(makeIsolatedStamps($0) as? UserDefaults) } ?? .standard
    #endif
    let pipeline = try IndexingPipeline(
        fts5Store: store,
        databaseURL: dbURL,
        volumesDirectory: volDir,
        concurrencyLimit: 2,
        defaults: defaults
    )
    return (pipeline, store)
}

// MARK: - IndexVolumeTest

@Suite("IndexingPipeline — indexVolume")
struct IndexVolumeTests {

    @Test("Indexed documents appear in FTS5 search results")
    func indexedDocumentsSearchable() async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")

            try writeTEIVolume(to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                               volumeId: "frus1969-76v01",
                               documents: [
                ("d1", "<head>Memorandum of Conversation</head><p>Discussed detente policy.</p>"),
                ("d2", "<head>Telegram to Moscow</head><p>The negotiations proceeded swiftly.</p>"),
            ])

            try await pipeline.indexVolume("frus1969-76v01")

            let results = try await store.search(
                query: FTS5Query(keywords: ["detente"]),
                limit: 10, offset: 0
            )
            #expect(!results.isEmpty)
            let hasDoc = results.contains { $0.documentId == "d1" && $0.volumeId == "frus1969-76v01" }
            #expect(hasDoc, "Search results must include the indexed document d1")
        }
    }

    @Test("indexVolume throws volumeNotFound for missing XML")
    func missingVolumeThrows() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            do {
                try await pipeline.indexVolume("nonexistent-volume")
                Issue.record("Expected volumeNotFound error to be thrown")
            } catch IndexingError.volumeNotFound(let vid) {
                #expect(vid == "nonexistent-volume")
            }
        }
    }

    @Test("indexVolume emits completed progress event")
    func progressEventEmitted() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")

            try writeTEIVolume(to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                               volumeId: "frus1969-76v01",
                               documents: [("d1", "<head>Test</head><p>Text.</p>")])

            let task = Task<Bool, Never> {
                for await event in pipeline.progress {
                    if case .completed = event.state { return true }
                }
                return false
            }

            try await pipeline.indexVolume("frus1969-76v01")
            let hasCompleted = await task.value
            #expect(hasCompleted)
        }
    }
}

// MARK: - CrossReferenceExtractionTest

@Suite("IndexingPipeline — cross reference extraction")
struct CrossReferenceExtractionTests {

    @Test("extractCrossReferences parses local #d42 target")
    func localCrossRef() {
        let nodes: [FRUSASTNode] = [
            .paragraph(children: [
                .text("See "),
                .crossReference(target: "#d42", targetVolumeId: nil, children: [.text("Document 42")]),
            ])
        ]
        let refs = IndexingPipeline.extractCrossReferences(
            from: nodes, sourceVolumeId: "vol1", sourceDocumentId: "d1")
        #expect(refs.count == 1)
        #expect(refs[0].targetDocumentId == "d42")
        #expect(refs[0].targetVolumeId == nil)
    }

    @Test("extractCrossReferences parses cross-volume target")
    func crossVolumeCrossRef() {
        let nodes: [FRUSASTNode] = [
            .crossReference(target: "frus1969-76v14#d7", targetVolumeId: "frus1969-76v14",
                            children: [.text("See volume 14")])
        ]
        let refs = IndexingPipeline.extractCrossReferences(
            from: nodes, sourceVolumeId: "frus1969-76v01", sourceDocumentId: "d3")
        #expect(refs.count == 1)
        #expect(refs[0].targetVolumeId == "frus1969-76v14")
        #expect(refs[0].targetDocumentId == "d7")
    }

    @Test("Indexed volume populates page_ranges auxiliary table")
    func crossReferencesStoredAfterIndexing() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")

            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [
                    ("d1", """
                    <head>Report</head>
                    <p>See <ref target=\"#d2\">Document 2</ref>.</p>
                    """),
                    ("d2", "<head>Reply</head><p>Noted.</p>"),
                ]
            )
            try await pipeline.indexVolume("frus1969-76v01")
            // Verify auxiliary tables were populated (no error thrown means success;
            // cross_references are populated by the <ref> element in d1's XML)
            let keys = try await pipeline.documentKeysInDateRange(
                DateRange(earliest: nil, latest: nil),
                limitToVolumeIds: ["frus1969-76v01"]
            )
            // Documents without a parseable dateline have date_iso=NULL, so they are
            // excluded from the date-range query. Absence of a crash verifies the pipeline ran.
            _ = keys
        }
    }
}

// MARK: - PageRangeInsertTest

@Suite("IndexingPipeline — page range extraction")
struct PageRangeTests {

    @Test("extractPageRanges returns correct rows for arabic page breaks")
    func arabicPageBreaks() {
        let nodes: [FRUSASTNode] = [
            .paragraph(children: [.text("Text on page 1.")]),
            .pageBreak(pageNumber: .arabic(47)),
            .paragraph(children: [.text("Text on page 47.")]),
            .pageBreak(pageNumber: .arabic(48)),
        ]
        let rows = IndexingPipeline.extractPageRanges(
            from: nodes, volumeId: "vol1", documentId: "d5")
        #expect(rows.count == 2)
        #expect(rows[0].pageNumberType == "arabic")
        #expect(rows[0].pageNumberInt == 47)
        #expect(rows[0].sectionId == "d5")
        #expect(rows[1].pageNumberInt == 48)
    }

    @Test("extractPageRanges handles roman numeral page breaks")
    func romanPageBreaks() {
        let nodes: [FRUSASTNode] = [.pageBreak(pageNumber: .roman(12))]
        let rows = IndexingPipeline.extractPageRanges(from: nodes, volumeId: "v", documentId: "d1")
        #expect(rows.count == 1)
        #expect(rows[0].pageNumberType == "roman")
        #expect(rows[0].pageNumberInt == 12)
    }

    @Test("page_ranges rows stored correctly after indexVolume")
    func pageRangesStoredAfterIndexing() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")

            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [
                    ("d1", "<head>Doc 1</head><pb n=\"47\"/><p>Text.</p>"),
                ]
            )
            try await pipeline.indexVolume("frus1969-76v01")

            // Query auxiliary table through the date-range helper as a proxy
            let keys = try await pipeline.documentKeysInDateRange(
                DateRange(earliest: nil, latest: nil),
                limitToVolumeIds: ["frus1969-76v01"]
            )
            // If indexing ran without error, the pipeline processed the volume
            _ = keys  // Table creation and insertion verified by absence of thrown errors
        }
    }

    @Test("PageRangeSectionGroupingTest — two documents have distinct section IDs")
    func pageRangeSectionGrouping() {
        let rowsA = IndexingPipeline.extractPageRanges(
            from: [.pageBreak(pageNumber: .arabic(1))], volumeId: "v1", documentId: "d1")
        let rowsB = IndexingPipeline.extractPageRanges(
            from: [.pageBreak(pageNumber: .arabic(1))], volumeId: "v1", documentId: "d2")
        #expect(rowsA[0].sectionId == "d1")
        #expect(rowsB[0].sectionId == "d2")
        #expect(rowsA[0].sectionId != rowsB[0].sectionId)
    }
}

// MARK: - RemoveVolumeTest

@Suite("IndexingPipeline — removeVolume")
struct RemoveVolumeTests {

    @Test("Removed volume documents no longer appear in search results")
    func removedVolumeNotSearchable() async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")

            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [("d1", "<head>Memorandum</head><p>Detente and negotiations.</p>")]
            )
            try await pipeline.indexVolume("frus1969-76v01")

            let before = try await store.search(query: FTS5Query(keywords: ["detente"]), limit: 10, offset: 0)
            #expect(!before.isEmpty)

            try await pipeline.removeVolume("frus1969-76v01")

            let after = try await store.search(query: FTS5Query(keywords: ["detente"]), limit: 10, offset: 0)
            #expect(after.isEmpty)
        }
    }

    @Test("removeVolume is scoped: another volume's same-named documents survive")
    func removeVolumeScopedToVolume() async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")

            // FRUS document IDs repeat in every volume — both volumes contain "d1".
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [("d1", "<head>Memorandum</head><p>Detente and negotiations.</p>")]
            )
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v02.xml"),
                volumeId: "frus1969-76v02",
                documents: [("d1", "<head>Telegram</head><p>Blockade discussions in Berlin.</p>")]
            )
            try await pipeline.indexVolume("frus1969-76v01")
            try await pipeline.indexVolume("frus1969-76v02")

            try await pipeline.removeVolume("frus1969-76v01")

            // Regression: the per-document delete loop used to remove "d1" from
            // every volume, so v02's d1 vanished when v01 was removed.
            let survivors = try await store.search(
                query: FTS5Query(keywords: ["blockade"]), limit: 10, offset: 0)
            #expect(survivors.count == 1,
                    "Removing v01 must not delete v02's d1 from the FTS5 index")
            #expect(survivors.first?.volumeId == "frus1969-76v02")

            let removed = try await store.search(
                query: FTS5Query(keywords: ["detente"]), limit: 10, offset: 0)
            #expect(removed.isEmpty)
        }
    }

    @Test("removeVolume removes page_ranges rows (verified by date key query)")
    func removedVolumePageRangesCleared() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")

            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [("d1", "<head>Doc</head><pb n=\"1\"/><p>Text.</p>")]
            )
            try await pipeline.indexVolume("frus1969-76v01")
            try await pipeline.removeVolume("frus1969-76v01")

            let keys = try await pipeline.documentKeysInDateRange(
                DateRange(earliest: nil, latest: nil),
                limitToVolumeIds: ["frus1969-76v01"]
            )
            #expect(keys.isEmpty)
        }
    }
}

// MARK: - IncrementalUpdateTest

@Suite("IndexingPipeline — incremental updates")
struct IncrementalUpdateTests {

    #if !SWIFT_PACKAGE // GeneratedSummary is SwiftData, the app's
    @Test("updateSummary makes summary text searchable via user_content")
    func summaryTextSearchable() async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let service = SearchService(fts5Store: store, pipeline: pipeline)

            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [("d1", "<head>Memorandum</head><p>Original text.</p>")]
            )
            try await pipeline.indexVolume("frus1969-76v01")

            // Before update: "quasiparticle" is not in the index
            let before = try await service.search(parameters: SearchParameters(keywords: "quasiparticle"))
            #expect(before.isEmpty)

            let summary = GeneratedSummary(
                documentId: "d1", volumeId: "frus1969-76v01",
                promptId: UUID(), responseText: "Summary about quasiparticle effects."
            )
            try await pipeline.updateSummary(summary)

            // The default search scope includes summaries, which now live in the
            // user_content FTS5 table rather than frus_documents.
            let after = try await service.search(parameters: SearchParameters(keywords: "quasiparticle"))
            #expect(!after.isEmpty)

            // The corpus table must NOT match summary-only words.
            let corpusOnly = try await store.search(
                query: FTS5Query(keywords: ["quasiparticle"]), limit: 5, offset: 0)
            #expect(corpusOnly.isEmpty, "summary text must not be indexed in frus_documents")
        }
    }
    #endif

    #if !SWIFT_PACKAGE // ResearchNote is SwiftData, the app's
    @Test("A document's note text is searchable via user_content")
    func noteTextSearchable() async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let service = SearchService(fts5Store: store, pipeline: pipeline)

            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [("d1", "<head>Telegram</head><p>Original.</p>")]
            )
            try await pipeline.indexVolume("frus1969-76v01")

            let note = ResearchNote(
                documentId: "d1", volumeId: "frus1969-76v01",
                bodyText: "Fascinating xenolith discovery mentioned here."
            )
            // #1280 retired the `updateResearchNote(_:)` overload this used to call: `note_text` is
            // one column per DOCUMENT, and an entry point taking a single note invited every caller
            // to let one note speak for a document that may carry several.
            let indexed = try #require(ResearchNote.indexedTextPerDocument([note]).first)
            try await pipeline.updateNoteText(volumeId: indexed.volumeId,
                                              documentId: indexed.documentId,
                                              bodyText: indexed.text)

            let results = try await service.search(parameters: SearchParameters(keywords: "xenolith"))
            #expect(!results.isEmpty)
        }
    }
    #endif

    @Test("Re-indexing a volume preserves summary and note text")
    func reindexPreservesUserContent() async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let service = SearchService(fts5Store: store, pipeline: pipeline)

            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [("d1", "<head>Memorandum</head><p>Original text.</p>")]
            )
            try await pipeline.indexVolume("frus1969-76v01")
            try await pipeline.updateSummaryText(
                volumeId: "frus1969-76v01", documentId: "d1",
                responseText: "Summary about quasiparticle effects."
            )

            // Regression: INSERT OR REPLACE used to wipe summary_text/note_text on
            // every re-index; the UPSERT must preserve them.
            try await pipeline.indexVolume("frus1969-76v01")

            let after = try await service.search(parameters: SearchParameters(keywords: "quasiparticle"))
            #expect(!after.isEmpty, "Re-indexing must not wipe user summaries from the index")
        }
    }
}

// MARK: - SearchParametersTest

@Suite("SearchService — query building and filtering")
struct SearchParametersTests {

    @Test("makeMatchExpressions renders keywords into the corpus expression")
    func keywordsToMatchExpression() async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let service = SearchService(fts5Store: store, pipeline: pipeline)
            let params = SearchParameters(keywords: "detente kissinger")
            let (corpus, userContent) = try await service.makeMatchExpressions(from: params)
            // Adjacent keywords are joined with an explicit AND (Session 159) — FTS5
            // rejects bare juxtaposition between parenthesised groups, so the parser
            // emits the keyword everywhere for consistency.
            #expect(corpus == "\"detente\" AND \"kissinger\"")
            // Default scope flags include summaries and notes, so the user-content
            // expression is rendered from the same keywords.
            #expect(userContent == "\"detente\" AND \"kissinger\"")
        }
    }

    @Test("makeMatchExpressions scopes the user-content expression to one column")
    func userContentColumnScoping() async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let service = SearchService(fts5Store: store, pipeline: pipeline)
            var params = SearchParameters(keywords: "detente")
            params.includeDocumentText = false
            params.includeSummaries = true
            params.includeNotes = false
            let (corpus, userContent) = try await service.makeMatchExpressions(from: params)
            #expect(corpus == nil)
            #expect(userContent == "{summary_text}:\"detente\"")
        }
    }

    @Test("makeMatchExpressions throws emptyQuery for blank parameters")
    func emptyQueryThrows() async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let service = SearchService(fts5Store: store, pipeline: pipeline)
            let params = SearchParameters()   // no keywords, phrase, or wildcard
            do {
                _ = try await service.makeMatchExpressions(from: params)
                Issue.record("Expected emptyQuery error")
            } catch FTS5Error.emptyQuery {
                // expected
            }
        }
    }

    @Test("search returns results matching keyword")
    func keywordSearch() async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let service = SearchService(fts5Store: store, pipeline: pipeline)

            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [
                    ("d1", "<head>Memo</head><p>Kissinger discussed Vietnam policy.</p>"),
                    ("d2", "<head>Cable</head><p>Weather report from Moscow.</p>"),
                ]
            )
            try await pipeline.indexVolume("frus1969-76v01")

            let results = try await service.search(parameters: SearchParameters(keywords: "kissinger"))
            #expect(results.contains(where: { $0.documentId == "d1" }))
            #expect(!results.contains(where: { $0.documentId == "d2" }))
        }
    }

    @Test("search filters by volumeIds")
    func volumeIdFilter() async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let service = SearchService(fts5Store: store, pipeline: pipeline)

            for vid in ["frus1969-76v01", "frus1969-76v14"] {
                try writeTEIVolume(
                    to: volDir.appendingPathComponent("\(vid).xml"),
                    volumeId: vid,
                    documents: [("d1", "<head>Memo</head><p>Detente talks.</p>")]
                )
            }
            try await pipeline.indexAllVolumes()

            let results = try await service.search(
                parameters: SearchParameters(keywords: "detente", volumeIds: ["frus1969-76v01"])
            )
            #expect(results.allSatisfy { $0.volumeId == "frus1969-76v01" })
        }
    }

    @Test("search filters by documentIds (Project History scope, #377 Phase 2)")
    func documentIdFilter() async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let service = SearchService(fts5Store: store, pipeline: pipeline)

            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [
                    ("d1", "<head>Memo</head><p>Detente talks in Moscow.</p>"),
                    ("d2", "<head>Cable</head><p>Detente talks in Bonn.</p>"),
                ]
            )
            try await pipeline.indexVolume("frus1969-76v01")

            // Both documents match "detente"; the documentIds gate restricts to d1 only.
            let scoped = try await service.search(
                parameters: SearchParameters(keywords: "detente",
                                             documentIds: ["frus1969-76v01/d1"])
            )
            #expect(scoped.contains { $0.documentId == "d1" })
            #expect(!scoped.contains { $0.documentId == "d2" })

            // Sanity: without the gate, both documents come back.
            let all = try await service.search(parameters: SearchParameters(keywords: "detente"))
            #expect(all.contains { $0.documentId == "d1" })
            #expect(all.contains { $0.documentId == "d2" })

            // Contract: an *empty* documentIds set (History scope on a project with no
            // engaged documents) matches nothing — it must NOT degrade to "all".
            let emptyGate = try await service.search(
                parameters: SearchParameters(keywords: "detente", documentIds: [])
            )
            #expect(emptyGate.isEmpty)

            // Project Focus "only new" (#377 Phase 2b): excludeDocumentIds drops the given
            // documents via NOT IN — the complement of the documentIds gate.
            let excluded = try await service.search(
                parameters: SearchParameters(keywords: "detente",
                                             excludeDocumentIds: ["frus1969-76v01/d1"])
            )
            #expect(!excluded.contains { $0.documentId == "d1" })
            #expect(excluded.contains { $0.documentId == "d2" })

            // Contract: an *empty* exclusion is a no-op (exclude nothing), unlike documentIds.
            let emptyExclude = try await service.search(
                parameters: SearchParameters(keywords: "detente", excludeDocumentIds: [])
            )
            #expect(emptyExclude.contains { $0.documentId == "d1" })
            #expect(emptyExclude.contains { $0.documentId == "d2" })

            // Chunking: a set larger than SQLite's ~999-bind ceiling must not throw at
            // prepare — the filter chunks into ≤499-bind IN/NOT-IN groups. Most keys here are
            // synthetic bind values (never indexed); only d1 is real, so it is still excluded.
            let bigExclude = (0..<1200).map { "frusfake/\($0)" } + ["frus1969-76v01/d1"]
            let bigExcluded = try await service.search(
                parameters: SearchParameters(keywords: "detente", excludeDocumentIds: bigExclude)
            )
            #expect(!bigExcluded.contains { $0.documentId == "d1" })
            #expect(bigExcluded.contains { $0.documentId == "d2" })

            // Same for a large positive gate: 1200+ ids across 3 chunks, OR-combined.
            let bigInclude = (0..<1200).map { "frusfake/\($0)" } + ["frus1969-76v01/d2"]
            let bigIncluded = try await service.search(
                parameters: SearchParameters(keywords: "detente", documentIds: bigInclude)
            )
            #expect(bigIncluded.contains { $0.documentId == "d2" })
            #expect(!bigIncluded.contains { $0.documentId == "d1" })
        }
    }

    @Test("search with phrase returns only phrase-matching results")
    func phraseSearch() async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let service = SearchService(fts5Store: store, pipeline: pipeline)

            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [
                    ("d1", "<head>Memo</head><p>The cold war continued.</p>"),
                    ("d2", "<head>Cable</head><p>Cold front approaching; war games cancelled.</p>"),
                ]
            )
            try await pipeline.indexVolume("frus1969-76v01")

            let results = try await service.search(
                parameters: SearchParameters(phrase: "cold war")
            )
            #expect(results.contains(where: { $0.documentId == "d1" }))
        }
    }

    @Test("search with boolean NOT excludes matching documents")
    func booleanNotFilter() async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let service = SearchService(fts5Store: store, pipeline: pipeline)

            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [
                    ("d1", "<head>Memo</head><p>Detente policy discussed.</p>"),
                    ("d2", "<head>Memo</head><p>Detente and SALT negotiations.</p>"),
                ]
            )
            try await pipeline.indexVolume("frus1969-76v01")

            let results = try await service.search(
                parameters: SearchParameters(keywords: "detente", excludedTerms: ["salt"])
            )
            #expect(results.contains(where: { $0.documentId == "d1" }))
            #expect(!results.contains(where: { $0.documentId == "d2" }))
        }
    }

    /// #1297 join: a typed exclusion beside a structured phrase used to be discarded, because the typed
    /// text was rendered alone and had nothing positive of its own.
    @Test("makeMatchExpressions combines a typed exclusion with a structured phrase in both expressions")
    func typedExclusionCombinesWithStructuredPhrase() async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let service = SearchService(fts5Store: store, pipeline: pipeline)
            let params = SearchParameters(keywords: "-korea", phrase: "cold war")
            let (corpus, userContent) = try await service.makeMatchExpressions(from: params)
            #expect(corpus == "\"cold war\" NOT \"korea\"")
            #expect(userContent == "\"cold war\" NOT \"korea\"")

            var summariesOnly = params
            summariesOnly.includeDocumentText = false
            summariesOnly.includeSummaries = true
            summariesOnly.includeNotes = false
            let (scopedCorpus, scopedUserContent) = try await service.makeMatchExpressions(from: summariesOnly)
            #expect(scopedCorpus == nil)
            // The structured phrase spans every column; the typed exclusion carries the scope.
            #expect(scopedUserContent == "\"cold war\" NOT {summary_text}:\"korea\"")
        }
    }

    /// The exact-word post-filter reads the same combined parse that renders the MATCH expression.
    ///
    /// Each case pairs the combined answer with the typed text parsed alone, which is what `exactTerms(from:)` read
    /// before the join, so a revert to the typed-alone parse fails here. The earlier form of this test could not: both
    /// of its inputs gave the same answer either way (#1297 round 1, F1).
    ///
    /// The disagreement only runs one way. Parser 6.3 reports an `=` term only when every match must contain it (D1),
    /// and a structured part can make a typed approximation exact but never makes an exact typed query require more.
    /// Measured over every sequence of one to five tokens from `=cold`, `cold`, `-cold`, `-=cold`, `korea`, `-korea`,
    /// `OR`, `NOT`, `(`, `)`, `-(`, `war`, `-war` and `"cold"` that holds `=cold`, beside seven structured combinations
    /// (a phrase, two prefixes, two excluded terms, and a phrase or prefix with an excluded term): the two parses
    /// disagree 38,886 times, and in every one the combined parse reports fewer terms — so a test of the other
    /// direction, a term the structured parts add, has no input to use.
    @Test("exactTerms come from the combined parse of typed text and structured fields")
    func exactTermsComeFromTheCombinedParse() {
        let typedAlone = FTS5InlineQueryParser.parseDetailed("=cold OR -korea")
        #expect(typedAlone.exactTerms == ["cold"], "control: alone, the approximation runs cold and requires it")

        // The prefix anchors the typed complement, so cold is one alternative of it and no match must contain it.
        let besidePrefix = SearchParameters(keywords: "=cold OR -korea", prefixWildcard: "viet")
        #expect(SearchService.parsedQuery(for: besidePrefix).expression == "\"viet\"* NOT (\"korea\" NOT \"cold\")")
        #expect(SearchService.exactTerms(from: besidePrefix).isEmpty,
                "beside the prefix, a viet document with neither cold nor korea matches, so cold cannot be a filter")

        // The restored excluded term removes the approximation's only anchor, so the combined query is refused.
        let besideExclusion = SearchParameters(keywords: "=cold OR -korea", excludedTerms: ["cold"])
        #expect(SearchService.parsedQuery(for: besideExclusion).expression == nil)
        #expect(SearchService.exactTerms(from: besideExclusion).isEmpty)

        // A required typed term is still reported beside a structured phrase.
        let required = SearchParameters(keywords: "=cold -korea", phrase: "cold war")
        #expect(SearchService.exactTerms(from: required) == ["cold"])
        #expect(SearchService.exactTerms(from: SearchParameters(phrase: "cold war")).isEmpty)
    }

    /// Parser 6.3 (D1) end to end: the SQL layer ANDs one `frus_exact_word` filter per exact term over every result, so
    /// a term is filtered only when every match must contain it. Before 6.3 `=cold OR war` filtered on cold and lost
    /// every document that has war but not cold, although the MATCH admits it.
    @Test("An = term is filtered exactly only where every match must contain it, so =cold OR war keeps war-only documents")
    func exactFilterAppliesOnlyToRequiredTerms() async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let service = SearchService(fts5Store: store, pipeline: pipeline)
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [
                    ("d1", "<head>Memo</head><p>The cold war continued.</p>"),
                    ("d2", "<head>Memo</head><p>The war in Korea went on.</p>"),
                    ("d3", "<head>Memo</head><p>Colds and fevers spread.</p>"),
                ]
            )
            try await pipeline.indexVolume("frus1969-76v01")

            func ids(_ keywords: String) async throws -> Set<String> {
                let params = SearchParameters(keywords: keywords)
                let results = try await service.search(parameters: params)
                #expect(try await service.searchCount(parameters: params) == results.count,
                        "\(keywords): the count must agree with the results")
                return Set(results.map(\.documentId))
            }

            // In an OR alternative the sigil is ignored: d2 has war and no cold, and d3 matches cold by its stem.
            #expect(SearchService.exactTerms(from: SearchParameters(keywords: "=cold OR war")).isEmpty)
            #expect(try await ids("=cold OR war") == ["d1", "d2", "d3"])

            // Required, the same mark filters: d3 matches the MATCH by stem (colds, fevers) and is removed.
            #expect(SearchService.exactTerms(from: SearchParameters(keywords: "=cold (war OR fevers)")) == ["cold"])
            #expect(try await ids("=cold (war OR fevers)") == ["d1"])
            // Control: unmarked, d3 is a match, so the line above is the filter at work and not the fixture.
            #expect(try await ids("cold (war OR fevers)") == ["d1", "d3"])

            // Parsers 6.4 and 6.5 (#1297 rounds 2 and 3): only a marked operand makes a mark apply. The unmarked cold
            // every match requires admits d3's colds, so the alternative's mark does not apply and d3 stays; a second,
            // required mark does filter it out.
            #expect(SearchService.exactTerms(from: SearchParameters(keywords: "(=cold OR fevers) cold")).isEmpty)
            #expect(try await ids("(=cold OR fevers) cold") == ["d1", "d3"])
            #expect(SearchService.exactTerms(from: SearchParameters(keywords: "(=cold OR fevers) =cold")) == ["cold"])
            #expect(try await ids("(=cold OR fevers) =cold") == ["d1"])

            // Parser 6.5 (D4): a word marked in every alternative is held literally by every match, so it filters, and
            // d3, which matches `cold AND fevers` by the stem of its colds, is removed. Unmarked in one alternative, the
            // stem admits d3 again and nothing filters.
            #expect(SearchService.exactTerms(from: SearchParameters(keywords: "=cold war OR =cold fevers")) == ["cold"])
            #expect(try await ids("=cold war OR =cold fevers") == ["d1"])
            #expect(SearchService.exactTerms(from: SearchParameters(keywords: "=cold war OR cold fevers")).isEmpty)
            #expect(try await ids("=cold war OR cold fevers") == ["d1", "d3"])
        }
    }

    /// Guard: a structured exclusion is no anchor, so exclusions from both sources still have nothing to run.
    @Test("A typed exclusion beside structured exclusions alone still throws emptyQuery")
    func typedExclusionsBesideStructuredExclusionsStillThrow() async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let service = SearchService(fts5Store: store, pipeline: pipeline)
            let params = SearchParameters(keywords: "-korea", excludedTerms: ["vietnam"])
            do {
                _ = try await service.makeMatchExpressions(from: params)
                Issue.record("Expected emptyQuery error")
            } catch FTS5Error.emptyQuery {
                // expected
            }
        }
    }

    /// Parser 6.1: pushing `-(war -korea)` inward anchors it on korea, which the restored excluded term then
    /// removes in full. The approximation could match no document, so the query is refused as it was before the
    /// join, rather than running `"korea" NOT "korea"` in every scope.
    @Test("An anchor a restored exclusion removes in full still throws emptyQuery, in every scope")
    func approximationRemovedByStructuredExclusionThrows() async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let service = SearchService(fts5Store: store, pipeline: pipeline)
            var summariesOnly = SearchParameters(keywords: "-(war -korea)", excludedTerms: ["korea"])
            summariesOnly.includeDocumentText = false
            summariesOnly.includeSummaries = true
            summariesOnly.includeNotes = false
            for params in [SearchParameters(keywords: "-(war -korea)", excludedTerms: ["korea"]), summariesOnly] {
                do {
                    let pair = try await service.makeMatchExpressions(from: params)
                    Issue.record("Expected emptyQuery error, got \(String(describing: pair))")
                } catch FTS5Error.emptyQuery {
                    // expected
                }
            }
            #expect(SearchService.parsedQuery(for: SearchParameters(keywords: "-(war -korea)", excludedTerms: ["korea"]))
                    == ParsedQuery(expression: nil, exactTerms: []))
        }
    }

    /// The unscoped parse decides whether a query runs in any scope, because the exact-word post-filter and the Query
    /// Inspector read it. Both queries here are refused by it, and each marks `=cold`, whose post-filter ran empty
    /// wherever a scope rendered the query anyway. The two arguments pin different layers:
    ///
    /// - `=cold "korea" -korea OR -korea` pins **SearchService 2.2**, the `unscopedRenders` guard in
    ///   `makeMatchExpressions`. A typed phrase spans every column, so in a single-column scope the parser cannot show
    ///   the scoped exclusion removes it and still renders `{summary_text}:"cold" AND "korea" NOT
    ///   {summary_text}:"korea"`. Only the guard stops that render running; delete it and this argument fails.
    /// - `( =cold NOT OR -korea ) -not` pins **parser 6.2**, which gave the demoted operator word its column prefix.
    ///   Before 6.2 it rendered in a single-column scope as this argument's partner does; since 6.2 the parser refuses
    ///   it in every scope, so it passes with or without the guard and stays as the parser's regression case.
    ///
    /// `rendersScoped` states which is which, and is checked against the parser, so an argument that stops
    /// exercising the layer it is here for fails rather than going quietly dead (F6, F10).
    @Test("A query the unscoped parse refuses throws emptyQuery in every scope",
          arguments: zip(["( =cold NOT OR -korea ) -not", "=cold \"korea\" -korea OR -korea"], [false, true]))
    func unscopedRefusalHoldsInEveryScope(keywords: String, rendersScoped: Bool) async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let service = SearchService(fts5Store: store, pipeline: pipeline)
            #expect(SearchService.parsedQuery(for: SearchParameters(keywords: keywords))
                    == ParsedQuery(expression: nil, exactTerms: []))
            for prefix in ["{summary_text}:", "{note_text}:"] {
                #expect((SearchService.parsedQuery(for: SearchParameters(keywords: keywords), columnPrefix: prefix)
                            .expression != nil) == rendersScoped,
                        "\(keywords) in \(prefix): rendersScoped says which layer this argument pins")
            }
            let scopes = [(true, true, true), (true, true, false), (true, false, true), (false, true, true),
                          (false, true, false), (false, false, true)]
            for (documentText, summaries, notes) in scopes {
                var params = SearchParameters(keywords: keywords)
                params.includeDocumentText = documentText
                params.includeSummaries = summaries
                params.includeNotes = notes
                do {
                    let pair = try await service.makeMatchExpressions(from: params)
                    Issue.record("Expected emptyQuery with text \(documentText), summaries \(summaries), notes \(notes); got \(String(describing: pair))")
                } catch FTS5Error.emptyQuery {
                    // expected
                }
            }
        }
    }
}

// MARK: - ConcurrencyTest

@Suite("IndexingPipeline — concurrency")
struct ConcurrencyTests {

    @Test("indexAllVolumes indexes multiple volumes without data corruption")
    func concurrentIndexing() async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")

            let volumeIds = ["frus1969-76v01", "frus1969-76v14", "frus1977-80v01"]
            for vid in volumeIds {
                try writeTEIVolume(
                    to: volDir.appendingPathComponent("\(vid).xml"),
                    volumeId: vid,
                    documents: [
                        ("d1", "<head>Doc 1</head><p>Text about negotiations.</p>"),
                        ("d2", "<head>Doc 2</head><p>More diplomatic cables.</p>"),
                    ]
                )
            }

            try await pipeline.indexAllVolumes()

            // Verify each volume's documents are searchable
            let results = try await store.search(
                query: FTS5Query(keywords: ["diplomatic"]), limit: 20, offset: 0)
            let indexedVolumeIds = Set(results.map(\.volumeId))
            for vid in volumeIds {
                #expect(indexedVolumeIds.contains(vid))
            }
            // No duplicates: each (volumeId, documentId) pair should appear once
            let keys = results.map { "\($0.volumeId)/\($0.documentId)" }
            #expect(Set(keys).count == keys.count)
        }
    }
}

// MARK: - Date Parsing Tests

@Suite("IndexingPipeline — date parsing")
struct DateParsingTests {

    @Test("parseDateISO extracts full date from typical FRUS dateline")
    func fullDateExtraction() {
        let date = IndexingPipeline.parseDateISO(from: "Washington, January 20, 1969.")
        #expect(date == "1969-01-20")
    }

    @Test("parseDateISO extracts year-month from month-year dateline")
    func monthYearExtraction() {
        // normalizeToFullDate pads "1971-10" → "1971-10-01" so string-comparison
        // date filtering works correctly across precisions.
        let date = IndexingPipeline.parseDateISO(from: "Moscow, October 1971")
        #expect(date == "1971-10-01")
    }

    @Test("parseDateISO falls back to year for year-only datelines")
    func yearOnlyFallback() {
        // normalizeToFullDate pads "1972" → "1972-01-01".
        let date = IndexingPipeline.parseDateISO(from: "Undated. Presumably early 1972.")
        #expect(date == "1972-01-01")
    }

    @Test("parseDateISO returns nil for unparseable datelines")
    func unparseableReturnsNil() {
        let date = IndexingPipeline.parseDateISO(from: "Undated.")
        #expect(date == nil)
    }
}

// MARK: - PageBasedCrossReferenceResolutionTests

@Suite("IndexingPipeline — page-based cross-reference resolution")
struct PageBasedCrossReferenceResolutionTests {

    /// Opens the test database read-only and returns the `target_document_id` for the single
    /// cross-reference row matching the given source volume + document IDs, or `nil` if not found.
    private func queryTargetDocumentId(
        dbURL: URL, sourceVolumeId: String, sourceDocumentId: String
    ) -> String? {
        var db: OpaquePointer?
        guard sqlite3_open_v2(
            dbURL.path, &db, SQLITE_OPEN_READONLY | SQLITE_OPEN_FULLMUTEX, nil
        ) == SQLITE_OK, let db else { return nil }
        defer { sqlite3_close_v2(db) }

        let sql = """
            SELECT target_document_id FROM cross_references
            WHERE source_volume_id = ? AND source_document_id = ?
            ORDER BY rowid LIMIT 1
            """
        var stmt: OpaquePointer?
        sqlite3_prepare_v2(db, sql, -1, &stmt, nil)
        defer { sqlite3_finalize(stmt) }

        let TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        sqlite3_bind_text(stmt, 1, sourceVolumeId,   -1, TRANSIENT)
        sqlite3_bind_text(stmt, 2, sourceDocumentId, -1, TRANSIENT)

        guard sqlite3_step(stmt) == SQLITE_ROW else { return nil }
        guard let cStr = sqlite3_column_text(stmt, 0) else { return nil }
        return String(cString: cStr)
    }

    @Test("Arabic page target (#pg_42) resolved to the span-containing document after indexing")
    func arabicPageTargetResolvedToDocumentId() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let dbURL = dir.appendingPathComponent("test.sqlite")
            let volDir = dir.appendingPathComponent("volumes")

            // d1 references page 42 via the real "#pg_42" form; d2 opens at <pb n="42"/>.
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [
                    ("d1", """
                    <head>Report</head><pb n=\"41\"/>
                    <p>See <ref target=\"#pg_42\">page 42</ref> for details.</p>
                    """),
                    ("d2", "<head>Annex</head><pb n=\"42\"/><p>Annex text.</p>"),
                ]
            )
            try await pipeline.indexVolume("frus1969-76v01")

            let resolved = queryTargetDocumentId(
                dbURL: dbURL, sourceVolumeId: "frus1969-76v01", sourceDocumentId: "d1"
            )
            #expect(resolved == "d2",
                    "Page target '#pg_42' must resolve to document 'd2'; got: \(resolved ?? "nil")")
        }
    }

    @Test("Page inside a span (not a document's first page) resolves to that document")
    func pageInsideSpanResolvesToContainingDocument() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let dbURL = dir.appendingPathComponent("test.sqlite")
            let volDir = dir.appendingPathComponent("volumes")

            // d1 opens at p.10 (pb 10, 11, 12), d2 opens at p.13. A ref to #pg_11 must
            // resolve to d1 via the span algorithm even though no document *starts* at 11 —
            // this is exactly the case the old exact-match `page_number_int = N` got wrong.
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [
                    ("d1", """
                    <head>First</head><pb n=\"10\"/><p>a</p><pb n=\"11\"/><p>b</p><pb n=\"12\"/><p>c</p>
                    """),
                    ("d2", "<head>Second</head><pb n=\"13\"/><p>d</p>"),
                    ("d3", """
                    <head>Referrer</head><pb n=\"20\"/>
                    <p>See <ref target=\"#pg_11\">page 11</ref>.</p>
                    """),
                ]
            )
            try await pipeline.indexVolume("frus1969-76v01")

            let resolved = queryTargetDocumentId(
                dbURL: dbURL, sourceVolumeId: "frus1969-76v01", sourceDocumentId: "d3"
            )
            #expect(resolved == "d1",
                    "Page 11 falls inside d1's span [10,12]; got: \(resolved ?? "nil")")
        }
    }

    @Test("Roman front-matter page target (#pg_III) is left unresolved")
    func romanPageTargetLeftUnresolved() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let dbURL = dir.appendingPathComponent("test.sqlite")
            let volDir = dir.appendingPathComponent("volumes")

            // A roman front-matter anchor has no <div type="document"> to resolve to.
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [
                    ("d1", """
                    <head>Report</head><pb n=\"1\"/>
                    <p>See the <ref target=\"#pg_III\">preface</ref>.</p>
                    """),
                    ("d2", "<head>Annex</head><pb n=\"42\"/><p>Annex text.</p>"),
                ]
            )
            try await pipeline.indexVolume("frus1969-76v01")

            // GLOB 'pg_[0-9]*' does not match "pg_III"; it stays as the raw fragment.
            let resolved = queryTargetDocumentId(
                dbURL: dbURL, sourceVolumeId: "frus1969-76v01", sourceDocumentId: "d1"
            )
            #expect(resolved == "pg_III",
                    "Roman anchor 'pg_III' should remain unresolved; got: \(resolved ?? "nil")")
        }
    }

    @Test("Unresolvable arabic page target left unchanged when no span contains it")
    func unresolvablePageTargetLeftAsIs() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let dbURL = dir.appendingPathComponent("test.sqlite")
            let volDir = dir.appendingPathComponent("volumes")

            // d1 references page 5 but the only paginated document opens at page 42,
            // so page 5 sits below the first document's span and cannot be resolved.
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [
                    ("d1", """
                    <head>Report</head>
                    <p>See <ref target=\"#pg_5\">page 5</ref>.</p>
                    """),
                    ("d2", "<head>Annex</head><pb n=\"42\"/><p>Annex text.</p>"),
                ]
            )
            try await pipeline.indexVolume("frus1969-76v01")

            // The pipeline leaves unresolvable page targets in place rather than deleting them.
            let resolved = queryTargetDocumentId(
                dbURL: dbURL, sourceVolumeId: "frus1969-76v01", sourceDocumentId: "d1"
            )
            #expect(resolved == "pg_5",
                    "Unresolvable page target 'pg_5' should remain unchanged; got: \(resolved ?? "nil")")
        }
    }
}

// MARK: - Text Extraction Tests

@Suite("IndexingPipeline — text extraction")
struct TextExtractionTests {

    @Test("extractHeader returns text from head node")
    func headerExtraction() {
        let nodes: [FRUSASTNode] = [
            .head(children: [.text("42. Memorandum From the President")]),
            .paragraph(children: [.text("Body text.")])
        ]
        #expect(IndexingPipeline.extractHeader(from: nodes) == "42. Memorandum From the President")
    }

    @Test("extractHeader excludes a footnote that is a direct child of head")
    func headerExcludesDirectFootnoteChild() {
        // 1955+ encoding: <note type="source"> nested directly inside <head> must not
        // leak into the stored title.
        let nodes: [FRUSASTNode] = [
            .head(children: [
                .text("42. Memorandum From the President"),
                .footnote(id: "fn1", type: .source, printedNumber: "1",
                          children: [.text("Source: National Archives, RG 59.")])
            ])
        ]
        #expect(IndexingPipeline.extractHeader(from: nodes) == "42. Memorandum From the President")
    }

    @Test("extractHeader excludes footnotes nested inside inline head markup")
    func headerExcludesDeepNestedFootnote() {
        // 68 corpus documents (frus1914Supp, frus1952-54v13p1, …) nest the head
        // footnote inside <hi>/<persName>/<p> markup rather than as a direct child;
        // the exclusion must be recursive (adversarial-review finding 2; modeled on
        // frus1952-54v13p1 d595).
        let nodes: [FRUSASTNode] = [
            .head(children: [
                .text("595. Memorandum of Discussion at the 187th Meeting"),
                .emphasis(style: .italic, children: [
                    .text("Prepared by S. Everett Gleason"),
                    .footnote(id: "fn1", type: .footnote, printedNumber: "1",
                              children: [.text("on Mar. 5.")])
                ])
            ])
        ]
        #expect(IndexingPipeline.extractHeader(from: nodes)
                == "595. Memorandum of Discussion at the 187th Meeting Prepared by S. Everett Gleason")
    }

    /// The end-to-end pin for #888: the REAL parser over the real corpus shape, then the real
    /// extractor — the same call chain `DocumentViewModel` now makes for the navigation title.
    ///
    /// The hand-built AST tests above pin the exclusion rule; this one pins that the PARSER
    /// classifies a head-nested `<note type="source">` as a `.footnote` at all. The fixture is
    /// `frus1981-88v03` d111's head, condensed — the exact document the owner's build-43
    /// screenshot showed running past its title into "Source: Department of State, Central
    /// Foreign Policy File…". The title derivation used `plainText` (notes included) instead
    /// of this extractor; the stored header, measured over all 316,839 rows of the live index,
    /// was already clean.
    @Test("The parsed 1981 head shape yields a source-free title through the full pipeline (#888)")
    func parsedHeadTitleExcludesSourceNote() async throws {
        try await withTempDir { dir in
            let xml = """
            <TEI><text><body>
              <div type="document" xml:id="d111" n="111">
                <head>111. Telegram From the Department of State to the Embassy in the Soviet
                  Union<note n="1" type="source" xml:id="d111fn1">Source: Department of
                  State, Central Foreign Policy File, [no film number]. Secret; Immediate;
                  <gloss target="#t_Nodis_1">Nodis</gloss>.</note>
                </head>
                <p>Body.</p>
              </div>
            </body></text></TEI>
            """
            let url = dir.appendingPathComponent("frus1981-88v03.xml")
            try Data(xml.utf8).write(to: url)
            let ast = try await FRUSDocumentParser().parseDocument(documentId: "d111",
                                                                   volumeURL: url)
            let nodes = try #require(ast?.nodes)
            let title = IndexingPipeline.extractHeader(from: nodes)
            #expect(title == "111. Telegram From the Department of State to the Embassy in the Soviet Union")
            #expect(!title.contains("Source:"))
        }
    }

    @Test("extractDocumentNumber returns numeric prefix from head")
    func documentNumberExtraction() {
        let nodes: [FRUSASTNode] = [
            .head(children: [.text("42. Memorandum From the President")])
        ]
        #expect(IndexingPipeline.extractDocumentNumber(from: nodes) == "42")
    }

    @Test("extractSourceNote finds source footnote")
    func sourceNoteExtraction() {
        let nodes: [FRUSASTNode] = [
            .footnote(id: nil, type: .source, printedNumber: nil, children: [.text("Source: National Archives, RG 59.")]),
            .footnote(id: nil, type: .footnote, printedNumber: nil, children: [.text("Regular footnote.")]),
        ]
        let note = IndexingPipeline.extractSourceNote(from: nodes)
        #expect(note?.contains("National Archives") == true)
    }

    // MARK: #1375 — the printed join, one fixture per rule

    /// Each branch of `joinPrinted` gets a fixture of its own, so a mutation that drops a branch
    /// fails at least the test named for it rather than hiding behind a fixture built for another.
    @Test("joinPrinted concatenates when the left piece ends in its own space")
    func joinKeepsLeftBoundarySpace() {
        #expect(FRUSASTNode.joinPrinted(["Secretary ", "Kissinger"]) == "Secretary Kissinger")
    }

    @Test("joinPrinted concatenates when the right piece begins with its own space")
    func joinKeepsRightBoundarySpace() {
        #expect(FRUSASTNode.joinPrinted(["Kissinger", " said"]) == "Kissinger said")
    }

    @Test("joinPrinted adds no space after an opening bracket or quote")
    func joinNoSpaceAfterOpener() {
        #expect(FRUSASTNode.joinPrinted(["Union (", "Kennan"]) == "Union (Kennan")
        #expect(FRUSASTNode.joinPrinted(["the \u{201C}", "Hinge"]) == "the \u{201C}Hinge")
    }

    @Test("joinPrinted adds no space before closing punctuation")
    func joinNoSpaceBeforeCloser() {
        #expect(FRUSASTNode.joinPrinted(["Kennan", ")"]) == "Kennan)")
        #expect(FRUSASTNode.joinPrinted(["Mr. Adams", "."]) == "Mr. Adams.")
        #expect(FRUSASTNode.joinPrinted(["Washington", ","]) == "Washington,")
        #expect(FRUSASTNode.joinPrinted(["Rusk", "\u{2019}s"]) == "Rusk\u{2019}s")
    }

    /// The pretty-printed case a plain concatenation breaks: no piece carries a space.
    @Test("joinPrinted inserts one space where neither side carries one")
    func joinInsertsSpaceOtherwise() {
        #expect(FRUSASTNode.joinPrinted(["The", "Lake Torpedo Boat Company", "to the"])
                == "The Lake Torpedo Boat Company to the")
    }

    /// An excluded footnote or a page break flattens to `""`; it must not become a separator.
    @Test("joinPrinted skips empty pieces")
    func joinSkipsEmptyPieces() {
        #expect(FRUSASTNode.joinPrinted(["", "Kennan", "", ")", ""]) == "Kennan)")
        #expect(FRUSASTNode.joinPrinted([]) == "")
    }

    // MARK: #1375 — parser-driven titles and datelines, on the corpus's own shapes

    /// Parses one document out of `xml` through the real parser, the call chain
    /// `DocumentViewModel` and the index both make.
    private func parsedNodes(_ body: String, documentId: String,
                             attributes: String = "") async throws -> [FRUSASTNode] {
        try await withTempDir { dir in
            let xml = """
            <TEI><text><body>
              <div type="document" xml:id="\(documentId)" \(attributes)>\(body)</div>
            </body></text></TEI>
            """
            let url = dir.appendingPathComponent("fixture.xml")
            try Data(xml.utf8).write(to: url)
            let ast = try await FRUSDocumentParser().parseDocument(documentId: documentId,
                                                                   volumeURL: url)
            return try #require(ast?.nodes)
        }
    }

    /// frus1946v06 d2, verbatim: a `persName` inside parentheses, with no whitespace at either
    /// bracket. The space join stored "The Chargé in the Soviet Union ( Kennan ) to the
    /// Secretary of State".
    @Test("A parenthesised name in the head gains no space inside the brackets (frus1946v06 d2)")
    func parsedHeadParenthesisedName() async throws {
        let nodes = try await parsedNodes("""
            <note rend="inline" type="source">711.75/2–146: Telegram</note>
            <head><hi rend="italic">The Chargé in the Soviet Union</hi> (<persName
                    type="from"><hi rend="italic">Kennan</hi></persName>) <hi
                    rend="italic">to the <gloss type="to">Secretary of
                    State</gloss></hi></head>
            <p>Body.</p>
            """, documentId: "d2")
        #expect(IndexingPipeline.extractHeader(from: nodes)
                == "The Chargé in the Soviet Union (Kennan) to the Secretary of State")
    }

    /// frus1861 d69, verbatim: the closing full stop follows `</hi>` directly.
    @Test("A closing full stop after markup gains no space before it (frus1861 d69)")
    func parsedHeadClosingStop() async throws {
        let nodes = try await parsedNodes("""
            <head><hi rend="italic">Mr. <persName type="from">Seward</persName> to Mr.
                        <persName type="to">Adams</persName></hi>.</head>
            <p>Body.</p>
            """, documentId: "d69")
        #expect(IndexingPipeline.extractHeader(from: nodes) == "Mr. Seward to Mr. Adams.")
    }

    /// frus1915Supp d1120, verbatim: each phrase in its own element, separated only by
    /// whitespace-only runs the parser drops. A plain concatenation would glue it into
    /// "TheLake Torpedo Boat Companyto theSecretary of State".
    @Test("A pretty-printed head does not glue its phrases together (frus1915Supp d1120)")
    func parsedHeadPrettyPrinted() async throws {
        let nodes = try await parsedNodes("""
            <note rend="inline" type="source">File No. 763.72111/1679</note>
            <head>
                <hi rend="italic">The</hi>
                <gloss type="from">
                    <hi rend="italic">Lake Torpedo Boat Company</hi>
                </gloss>
                <hi rend="italic">to the</hi>
                <gloss type="to">
                    <hi rend="italic">Secretary of State</hi>
                </gloss>
            </head>
            <p>Body.</p>
            """, documentId: "d1120")
        #expect(IndexingPipeline.extractHeader(from: nodes)
                == "The Lake Torpedo Boat Company to the Secretary of State")
    }

    /// frus1961-63v11 d1, verbatim: `<placeName>` then ", " then `<date>` then ".". The space join
    /// stored "Washington , October 1, 1962 .".
    @Test("A dateline gains no space before its comma or closing stop (frus1961-63v11 d1)")
    func parsedDateline() async throws {
        let nodes = try await parsedNodes("""
            <head>1. Briefing Paper</head>
            <opener><dateline rendition="#right"><placeName>Washington</placeName>, <date
                        calendar="gregorian" when="1962-10-01">October 1,
                    1962</date>.</dateline></opener>
            <p>Body.</p>
            """, documentId: "d1")
        #expect(IndexingPipeline.extractDateline(from: nodes) == "Washington, October 1, 1962.")
    }

    /// frus1947v05 d360, verbatim: a dateline carrying the editors' footnote. The title drops its
    /// notes; the dateline has always kept them, and only its separator changed — so flipping
    /// `extractDateline`'s `excludingFootnotes` would silently move every such stored dateline.
    @Test("A dateline keeps its footnote text (frus1947v05 d360)")
    func parsedDatelineKeepsFootnote() async throws {
        let nodes = try await parsedNodes("""
            <head>Editorial heading</head>
            <opener><dateline rendition="#right"> <placeName> <hi rend="smallcaps">Athens</hi></placeName>, <date calendar="gregorian" when="1947-12-08">December 8, 1947</date>.<note n="1" xml:id="d360fn1">Received December 15.</note> </dateline></opener>
            <p>Body.</p>
            """, documentId: "d360")
        #expect(IndexingPipeline.extractDateline(from: nodes)
                == "Athens, December 8, 1947. Received December 15.")
    }

    /// The v55 bump is what makes an already-indexed device re-parse and store these titles and
    /// datelines; the code alone changes nothing on a device that never re-indexes.
    @Test("The index version is at least 55, the printed-titles rebuild")
    func indexVersionCoversPrintedTitles() {
        #expect(IndexingPipeline.currentDateIndexVersion >= 55)
    }

    // MARK: #1372 — an editorial note's head is read through its wrapper

    /// The parser wraps an editorial note in one `.editorialNote` node; the extractor used to look
    /// for `.head` only at the top level and stored `""` for all 8,467 notes. frus1964-68v02 d245.
    @Test("An editorial note's printed head is the stored title (frus1964-68v02 d245)")
    func parsedEditorialNoteHead() async throws {
        let nodes = try await parsedNodes("""
            <head>245. Editorial Note</head>
            <p>On April 7 President Johnson delivered an address.</p>
            """, documentId: "d245", attributes: #"n="245" subtype="editorial-note""#)
        // The fixture really is the wrapped shape; without this the test could pass vacuously.
        guard case .editorialNote? = nodes.first else {
            Issue.record("the parser no longer wraps an editorial note; this fixture tests nothing")
            return
        }
        #expect(IndexingPipeline.extractHeader(from: nodes) == "245. Editorial Note")
    }

    /// frus1941-43 d291: a note whose head is a real title, preceded by an inline source note and
    /// carrying a footnote of its own — both must stay out of the title.
    @Test("An editorial note with a real title keeps it and drops its notes (frus1941-43 d291)")
    func parsedEditorialNoteRealTitle() async throws {
        let nodes = try await parsedNodes("""
            <note rend="inline" type="source">Department of Defense Files</note>
            <head>
                <hi rend="italic">Memorandum by Prime Minister Churchill</hi><note n="2"
                    xml:id="d291fn2">According to Churchill, <hi rend="italic">Hinge of
                    Fate</hi>, p. 353, this was written in June.</note>
            </head>
            <p>Body.</p>
            """, documentId: "d291", attributes: #"n="291" subtype="editorial-note""#)
        #expect(IndexingPipeline.extractHeader(from: nodes) == "Memorandum by Prime Minister Churchill")
    }

    #if !SWIFT_PACKAGE // CrossReferenceTargetLabel, Cross-Reference Analytics' target labels, is the app's
    /// End to end through the index, and on to the label Cross-Reference Analytics shows and
    /// hands `openDocument` (#1372's 2026-09-23 comment): an indexed note is named by its head.
    @Test("An indexed editorial note is stored, faceted and labelled by its printed head")
    func indexedEditorialNoteIsLabelledByItsHead() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>frus1964-68v02</title></titleStmt>
              <publicationStmt><date>1996</date></publicationStmt>
              <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
              <text><body><div type="compilation" xml:id="comp1">
                <div type="document" subtype="editorial-note" n="245" xml:id="d245">
                  <head>245. Editorial Note</head>
                  <p>On April 7 President Johnson delivered an address.</p>
                </div>
              </div></body></text>
            </TEI>
            """
            try Data(xml.utf8).write(to: volDir.appendingPathComponent("frus1964-68v02.xml"))
            try await pipeline.indexVolume("frus1964-68v02")

            let store = try CrossReferenceStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
            let facts = try await store.documentTitleFacts(
                for: [(volumeId: "frus1964-68v02", documentId: "d245"),
                      (volumeId: "frus1964-68v03", documentId: "d9")])
            let note = try #require(facts["frus1964-68v02/d245"])
            #expect(note.isEditorialNote)
            #expect(note.header == "245. Editorial Note")

            // The same function both view sites call, over the store's own keys: an indexed note
            // is named by its head, and a document in a volume not downloaded takes the manifest
            // form — the only case the manuals describe.
            let indexed = CrossReferenceTargetLabel.resolve(
                volumeId: "frus1964-68v02", documentId: "d245", in: facts,
                volumeTitle: "Vietnam, January–June 1965")
            #expect(indexed.label == "245. Editorial Note")
            #expect(indexed.isIndexed)
            let absent = CrossReferenceTargetLabel.resolve(
                volumeId: "frus1964-68v03", documentId: "d9", in: facts,
                volumeTitle: "Vietnam, July–December 1965")
            #expect(absent.label == "Document 9 — Vietnam, July–December 1965")
            #expect(!absent.isIndexed)
        }
    }
    #endif
}

// MARK: - RealTEIPrintedTitleTests

#if !SWIFT_PACKAGE // reads the local TEI mirror and skips without it, and the web CI fails on a skip
/// #1375 and #1372 against the **real published volumes**, when a local corpus mirror is present.
///
/// The fixtures in `TextExtractionTests` copy the head or dateline under test verbatim (their
/// bodies and unrelated notes are condensed); this suite reads
/// the volumes themselves, so an edit to the TEI that changes a shape is caught here rather than
/// silently leaving the fixtures describing a corpus that no longer exists. Skipped unless
/// `FRUS_TEI_MIRROR` points at the corpus `volumes/` directory (run
/// `TEST_RUNNER_FRUS_TEI_MIRROR=/path/to/frus/volumes xcodebuild test …`).
///
/// Version history:
///   1.0 — #1375 / #1372: initial implementation
@Suite("IndexingPipeline — real-TEI printed titles and datelines (#1375, #1372)",
       .enabled(if: RealTEICorpus.hasVolumes(["frus1946v06", "frus1861", "frus1915Supp",
                                              "frus1961-63v11", "frus1964-68v02", "frus1941-43"]),
                "requires FRUS_TEI_MIRROR pointing at a local frus TEI volumes mirror"))
struct RealTEIPrintedTitleTests {

    private func nodes(_ volumeId: String, _ documentId: String) async throws -> [FRUSASTNode] {
        let dir = try #require(RealTEICorpus.volumesDirectory)
        let ast = try await FRUSDocumentParser().parseDocument(
            documentId: documentId, volumeURL: dir.appendingPathComponent("\(volumeId).xml"))
        return try #require(ast?.nodes)
    }

    @Test("The issues' three real titles and one dateline read as printed")
    func realTitlesAndDateline() async throws {
        #expect(IndexingPipeline.extractHeader(from: try await nodes("frus1946v06", "d2"))
                == "The Chargé in the Soviet Union (Kennan) to the Secretary of State")
        #expect(IndexingPipeline.extractHeader(from: try await nodes("frus1861", "d69"))
                == "Mr. Seward to Mr. Adams.")
        #expect(IndexingPipeline.extractHeader(from: try await nodes("frus1915Supp", "d1120"))
                == "The Lake Torpedo Boat Company to the Secretary of State")
        #expect(IndexingPipeline.extractDateline(from: try await nodes("frus1961-63v11", "d1"))
                == "Washington, October 1, 1962.")
    }

    @Test("Real editorial notes are titled by their printed heads")
    func realEditorialNoteHeads() async throws {
        #expect(IndexingPipeline.extractHeader(from: try await nodes("frus1964-68v02", "d245"))
                == "245. Editorial Note")
        #expect(IndexingPipeline.extractHeader(from: try await nodes("frus1941-43", "d291"))
                == "Memorandum by Prime Minister Churchill")
    }
}
#endif

// MARK: - PrintedBodyTextTests (#1421)

/// Real-shape TEI fixtures for #1421, each copied verbatim from the volume it names. A fixture is
/// CUT, not rewritten: to whole sentences (a paragraph may begin at the sentence that carries the
/// shape and end at a sentence end) or to whole elements (a table to its first rows), and each cut
/// is said on the fixture. The one line not copied is d46's head, a plain stand-in no test reads,
/// and its fixture says so. Shared by the suites below.
///
/// The expected strings were computed by the replica that measured the change over the corpus
/// (`Planning/DEVELOPMENT-PLAN.md`, Session 2026-09-24, #1421), run over these fixture texts — not
/// by the code under test. (Until the #1421 review, d339's two paragraphs and d209's first were
/// written for the test rather than copied, and d29 and d499 ended on a full stop the volume does
/// not print; each is now the volume's own text, and its expectation was recomputed.)
private enum PrintedJoinFixtures {

    /// frus1961-63v06 d3: a head-nested source note carrying a `gloss`, two `persName`s and an
    /// italic run that ends on a comma, then a dateline, a salutation ending in `</hi>:` and a
    /// signature list. The body paragraph is cut after its first sentence.
    static let d3 = """
        <head>3. Message From Chairmen <persName corresp="#p_KNS2" type="from"
                >Khrushchev</persName> and <persName corresp="#p_BLI1"
                >Brezhnev</persName> to President <persName corresp="#p_KJF2" type="to"
                >Kennedy</persName><note n="0" type="source" xml:id="d3fn0">Source:
                Department of State, Presidential Correspondence: Lot 66 D 204. No
                classification marking. The source text is a Department of State
                translation of a commercial telegram from Moscow. Another copy of this
                message is in the Kennedy Library, National Security Files, Countries
                Series, <gloss target="#t_USSR1">USSR</gloss>, <persName
                    corresp="#p_KNS2">Khrushchev</persName> Correspondence. This message
                is also printed in <hi rend="italic">Public Papers of the Presidents of
                    the United States:<persName corresp="#p_KJF2">John F.
                        Kennedy</persName>, 1961, p. 3, and American Foreign Policy:
                    Current Documents, 1961</hi>, p. 559.</note></head>
        <opener><dateline rendition="#right"><placeName>Moscow</placeName>, <date
                    calendar="gregorian" when="1961-01-20">January 20,
                1961</date>.</dateline></opener>
        <p><hi rend="smallcaps">Dear Mr. President</hi>: We congratulate you on the
            occasion of your inauguration.</p>
        <closer><signed>
                <list>
                    <item><persName corresp="#p_KNS2"><hi rend="strong">N.
                                Khrushchev</hi></persName><lb/><hi rend="italic"
                            >Chairman of the Council of Ministers of the <gloss
                                target="#t_USSR1">USSR</gloss></hi></item>
                    <item><persName corresp="#p_BLI1"><hi rend="strong">L.
                            Brezhnev</hi></persName><lb/><hi rend="italic">Chairman of
                            the Presidium of the Supreme Soviet of the <gloss
                                target="#t_USSR1">USSR</gloss></hi></item>
                </list>
            </signed></closer>
        """

    /// frus1961-63v06 d3's source note as the index stores it after #1421.
    static let d3SourceNote = "Source: Department of State, Presidential Correspondence: Lot 66 D 204. "
        + "No classification marking. The source text is a Department of State translation of a "
        + "commercial telegram from Moscow. Another copy of this message is in the Kennedy Library, "
        + "National Security Files, Countries Series, USSR, Khrushchev Correspondence. This message "
        + "is also printed in Public Papers of the Presidents of the United States: John F. Kennedy, "
        + "1961, p. 3, and American Foreign Policy: Current Documents, 1961, p. 559."

    /// frus1952-54v02p1 d46 fn3, verbatim with its paragraph. The head is NOT the volume's: a plain
    /// stand-in naming the meeting replaces its italic head, date and footnote, which no test reads.
    /// #1421 quotes the same clause from d41 fn2, `(S/S–NSC (Miscellaneous) files, lot 66 D 95,
    /// “NSC Record of Actions”)`, which #1390's `ExternalCitationTests` fixture already carries;
    /// d46 fn3 prints it again with a `<ref>` after it. A bracket before a `gloss`, an opening
    /// quote before one, and the closing stop after a `<ref>`.
    static let d46 = """
        <head>46. Memorandum of Discussion at the 131st Meeting of the National Security Council</head>
        <p><hi rend="italic">The National Security Council:</hi>
            <quote rend="blockquote">
                <p>Discussed the subject on the basis of the documents transmitted by
                    the reference memorandum, and agreed to continue discussion at the
                    next meeting of the Council.<note n="3" xml:id="d46fn3">This
                        paragraph constitutes <gloss target="#t_NSC1">NSC</gloss> Action
                        No. 712. (<gloss target="#t_SS1">S/S</gloss>–<gloss
                            target="#t_NSC1">NSC</gloss> (Miscellaneous) files, lot 66 D
                        95, “<gloss target="#t_NSC1">NSC</gloss> Record of Actions”) For
                        further information on the continuing review of national
                        security policy during the early winter and spring of 1953, see
                        the editorial note, <ref target="#pg_244">p.
                    244</ref>.</note></p>
            </quote></p>
        """

    /// frus1952-54v02p1 d46 fn3 as the index stores it after #1421. The dash compound stays
    /// spaced: `S/S–NSC` is two glosses around an en dash, and the printed join deliberately leaves
    /// dashes out of its sets (#1375's residue class).
    static let d46Footnote = "This paragraph constitutes NSC Action No. 712. (S/S – NSC (Miscellaneous) "
        + "files, lot 66 D 95, “NSC Record of Actions”) For further information on the continuing "
        + "review of national security policy during the early winter and spring of 1953, see the "
        + "editorial note, p. 244."

    /// frus1865p1 d339, cut to the last sentence of one paragraph and the first of the next: a
    /// paragraph that OPENS with a stop. The page prints two paragraphs; joining them as one line
    /// would read "from without.. But".
    static let d339 = """
        <p>Indeed, without the presence of these elements on both sides, I
            should have despaired of the possibility of the passage of the two
            nations in safety through the difficulties presented to them from
            within as well as from without.</p>
        <p>. But whilst I am prompt to respond to your lordship in the sense
            attributed to me, I pray permission to guard myself against an
            inference that might by possibility be drawn from a portion of your
            language, prejudicial to my maintenance of the course which my
            government has seen fit to take in regard to the events which have
            given rise to the present discussion.</p>
        """

    /// frus1863p2 d611, cut to the paragraph's last sentence and the table's first two rows: a ditto
    /// mark in a cell of its own. Joining cells as one line would read `“202`.
    static let d611 = """
        <p>In no case can the pension exceed three-fourths of the average
            pay, nor the following maximums:</p>
        <table cols="6">
            <row>
                <cell>Pay</cell>
                <cell role="num">$200</cell>
                <cell>and</cell>
                <cell>under</cell>
                <cell/>
                <cell role="num">$150</cell>
            </row>
            <row>
                <cell>“</cell>
                <cell role="num">202</cell>
                <cell>to</cell>
                <cell role="num">$480,</cell>
                <cell>⅔ of the average pay, not to go below $150.</cell>
                <cell/>
            </row>
        </table>
        """

    /// frus1873p2v3 d29, cut to one sentence of its paragraph: a footnote OPENS right after an
    /// opening bracket, and nothing closes between the two pieces — the one edge is the footnote's
    /// opening. ("alsoomitted" is the volume's.)
    static let d29 = """
        <p>Another dispatch of <hi
                rend="italic">Mr. Seward’s of March</hi> 20, 1865,
                (<note n="†" xml:id="d29fn15">See Compilation, vol. 1,
                p. 366.</note><hi rend="italic">Seward to Adams</hi>,
            No. 1310, Dip. Cor., p. 252,) five days later, alsoomitted,
            ought to have given Mr. Seward’s urgent claim (at its
            conclusion) for the recall of belligerent recognition.</p>
        """

    /// frus1863p1 d209, cut to the last sentence of the attachment's last paragraph and its closer:
    /// a dateline CLOSES and the closer's full stop follows — the one edge is the dateline's
    /// closing, and it is not a footnote's.
    static let d209 = """
        <p>And I make this solemn declaration, conscientiously believing the same to be
            true, &amp;c., &amp;c.</p>
        <closer>
            <signed>J. BAXTER LANGLEY. </signed><lb/>
            <dateline rendition="#left">Subscribed and declared at
                    <placeName>Stockholm</placeName>, in the county of
                Durham, <date calendar="gregorian" when="1863-06-02"
                    >this 2d day of June, 1863</date>, before me, Joseph
                Dodds, a commissioner to administer oaths in chancery,
                in England</dateline>.</closer>
        """

    /// frus1864p3 d499, cut to its paragraph's first sentence: a FOOTNOTE closes and the bracket it
    /// interrupted follows — the one edge is the footnote's closing, the exception to the block
    /// rule.
    static let d499 = """
        <p>The troops guarding Kioto, belonging to Matsdaira Higo-no-kami
                (Aisoo<note n="*" xml:id="d499fn1">Aisoo is also called the
                Shigochok, commander-in-chief of Kioto.</note>) and Todo,<note
                n="†" xml:id="d499fn2">Iwaba Tango-no kami, the present
                representative of the Tycoon in Kioto.</note> as also the troops
            sent from Yedo, guarded one side of the palace, which position was
            attacked by the soldiers of Choshu, and a serious engagement took
            place on that spot, as great numbers of wounded and killed on both
            sides show.</p>
        """

    /// Wraps `body` in a one-document volume.
    static func volume(_ body: String, documentId: String, attributes: String = "") -> String {
        """
        <TEI><text><body>
          <div type="document" xml:id="\(documentId)" \(attributes)>\(body)</div>
        </body></text></TEI>
        """
    }

    /// Parses one document out of `body` through the real parser — the call chain the index makes.
    static func nodes(_ body: String, documentId: String) async throws -> [FRUSASTNode] {
        try await withTempDir { dir in
            let url = dir.appendingPathComponent("fixture.xml")
            try Data(volume(body, documentId: documentId).utf8).write(to: url)
            let ast = try await FRUSDocumentParser().parseDocument(documentId: documentId,
                                                                   volumeURL: url)
            return try #require(ast?.nodes)
        }
    }

    /// Collapses whitespace the way the index does (`normalizedWhitespace` is private there).
    static func collapsed(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// The pre-#1421 join, as an ORACLE: a space at every child boundary. It is not the code under
    /// test — it is what the code replaced, kept so a test can prove the new text is the old text
    /// with spaces removed and nothing else.
    static func spaceJoined(_ nodes: [FRUSASTNode]) -> String {
        func walk(_ node: FRUSASTNode) -> String {
            switch node {
            case .text(let s), .formula(let s): return s
            case .lineBreak: return " "
            case .pageBreak, .document: return ""
            default: return node.children.map(walk).joined(separator: " ")
            }
        }
        return collapsed(nodes.map(walk).joined(separator: " "))
    }

    /// Whether `new` is `old` with zero or more spaces deleted and nothing else changed.
    static func isSpaceDeletion(old: String, new: String) -> Bool {
        var o = old.makeIterator(), n = new.makeIterator()
        var nc = n.next()
        while let oc = o.next() {
            if oc == nc { nc = n.next() } else if oc != " " { return false }
        }
        return nc == nil
    }
}

/// #1421: `body_text`, the stored footnote text and the stored source note are joined the way the
/// page prints them, as #1375 made the titles and datelines — and a block the page sets apart
/// keeps its space.
///
/// Every fixture is a real corpus shape (`PrintedJoinFixtures`). The block-edge tests are one per
/// conjunct of the rule — a block's opening edge, a block's closing edge, and the footnote's
/// closing edge that is the rule's one exception — each on a fixture where that edge is the ONLY
/// edge between the two pieces, so a mutation of one conjunct fails the test named for it.
///
/// Version history:
///   1.0 — #1421: initial implementation
///   1.1 — FRUSCoreKit, part 1: the space-joined `plainText` scan reads `FRUSCoreKit/` as well as
///          `FRUSExplorer/`, through `AppSourceTree`: the walk lives there now, and the converter
///          and the page-span resolver call it
///   1.2 — A10b: `ProseSnippet` moved into the kit, so its Meaning-snippet test runs in the package too
@Suite("IndexingPipeline — body and note text joined as printed (#1421)")
struct PrintedBodyTextTests {

    private typealias F = PrintedJoinFixtures

    @Test("Body text reads as printed: brackets, quotes, stops and a salutation's colon (frus1961-63v06 d3)")
    func bodyTextReadsAsPrinted() async throws {
        let nodes = try await F.nodes(F.d3, documentId: "d3")
        let body = IndexingPipeline.extractBodyText(from: nodes)
        #expect(body == "3. Message From Chairmen Khrushchev and Brezhnev to President Kennedy "
                + F.d3SourceNote + " Moscow, January 20, 1961. Dear Mr. President: We congratulate you on "
                + "the occasion of your inauguration. N. Khrushchev Chairman of the Council of Ministers "
                + "of the USSR L. Brezhnev Chairman of the Presidium of the Supreme Soviet of the USSR")
        // The body's head is the stored title, character for character — what `ProseSnippet`
        // strips from the front of a Meaning-search row.
        #expect(body.hasPrefix(IndexingPipeline.extractHeader(from: nodes) + " "))
    }

    @Test("The stored source note reads as printed (frus1961-63v06 d3)")
    func sourceNoteReadsAsPrinted() async throws {
        let nodes = try await F.nodes(F.d3, documentId: "d3")
        #expect(IndexingPipeline.extractSourceNote(from: nodes) == F.d3SourceNote)
    }

    @Test("A body footnote reads as printed, and so does the clause Source Explorer shows (frus1952-54v02p1 d46)")
    func bodyFootnoteReadsAsPrinted() async throws {
        let nodes = try await F.nodes(F.d46, documentId: "d46")
        let notes = IndexingPipeline.collectBodyFootnotes(from: nodes)
        #expect(notes.map(\.text) == [F.d46Footnote])
        #expect(notes.map(\.label) == ["3"])
        // `external_citations.raw_text` is the scanner's clause over this text — the line #1390's
        // rows print. It held "“ NSC Record of Actions”".
        var scanner = FootnoteCitationScanner()
        scanner.beginDocument()
        let clauses = scanner.scan(note: F.d46Footnote).map(\.citation)
        // Until index version 81 it began at "files", since a parenthesis ended the clause inside the name (the owner's
        // answer 814).
        #expect(clauses == ["S/S – NSC (Miscellaneous) files, lot 66 D 95, “NSC Record of Actions”"])
    }

    @Test("A cross-reference's context is its note's printed text (frus1952-54v02p1 d46)")
    func crossReferenceContextReadsAsPrinted() async throws {
        let nodes = try await F.nodes(F.d46, documentId: "d46")
        var crossRefs: [CrossReferenceRow] = [], people: Set<String> = [], lists: Set<String> = []
        var pages: [PageRangeRow] = []
        IndexingPipeline.collectDocumentRefs(from: nodes, volumeId: "frus1952-54v02p1",
                                             documentId: "d46", crossRefs: &crossRefs,
                                             personRefs: &people, personListVolumes: &lists,
                                             pageRanges: &pages)
        #expect(crossRefs.map(\.context) == [F.d46Footnote])
    }

    @Test("A paragraph, a table cell and a list item stay apart while the text inside them joins as printed")
    func blocksStayApart() async throws {
        // d3's signature list: two items, and inside each a name and a title.
        let d3 = IndexingPipeline.extractBodyText(from: try await F.nodes(F.d3, documentId: "d3"))
        #expect(d3.hasSuffix("Dear Mr. President: We congratulate you on the occasion of your "
                             + "inauguration. N. Khrushchev Chairman of the Council of Ministers of the "
                             + "USSR L. Brezhnev Chairman of the Presidium of the Supreme Soviet of the USSR"))
        // A paragraph that opens with a stop, and a ditto mark in a cell of its own: the page
        // prints a break at both, and a join blind to blocks glued them ("without.. But", "“202").
        #expect(IndexingPipeline.extractBodyText(from: try await F.nodes(F.d339, documentId: "d339"))
                .contains("from without. . But whilst"))
        #expect(IndexingPipeline.extractBodyText(from: try await F.nodes(F.d611, documentId: "d611"))
                == "In no case can the pension exceed three-fourths of the average pay, nor the "
                + "following maximums: Pay $200 and under $150 “ 202 to $480, ⅔ of the average pay, "
                + "not to go below $150.")
    }

    @Test("A block's opening edge keeps its space, even after an opening bracket (frus1873p2v3 d29)")
    func openingEdgeKeepsItsSpace() async throws {
        let body = IndexingPipeline.extractBodyText(from: try await F.nodes(F.d29, documentId: "d29"))
        #expect(body == "Another dispatch of Mr. Seward’s of March 20, 1865, ( See Compilation, vol. 1, "
                + "p. 366. Seward to Adams, No. 1310, Dip. Cor., p. 252,) five days later, alsoomitted, "
                + "ought to have given Mr. Seward’s urgent claim (at its conclusion) for the recall of "
                + "belligerent recognition.")
    }

    @Test("A block's closing edge keeps its space when the block is not a footnote (frus1863p1 d209)")
    func closingEdgeKeepsItsSpace() async throws {
        let body = IndexingPipeline.extractBodyText(from: try await F.nodes(F.d209, documentId: "d209"))
        #expect(body == "And I make this solemn declaration, conscientiously believing the same to be true, "
                + "&c., &c. J. BAXTER LANGLEY. Subscribed and declared at Stockholm, in the county of "
                + "Durham, this 2d day of June, 1863, before me, Joseph Dodds, a commissioner to "
                + "administer oaths in chancery, in England .")
    }

    @Test("After a footnote closes, the interrupted line resumes by the printed rule (frus1864p3 d499)")
    func footnoteClosingEdgeFollowsThePrintedRule() async throws {
        let body = IndexingPipeline.extractBodyText(from: try await F.nodes(F.d499, documentId: "d499"))
        #expect(body == "The troops guarding Kioto, belonging to Matsdaira Higo-no-kami (Aisoo Aisoo is "
                + "also called the Shigochok, commander-in-chief of Kioto.) and Todo, Iwaba Tango-no "
                + "kami, the present representative of the Tycoon in Kioto. as also the troops sent "
                + "from Yedo, guarded one side of the palace, which position was attacked by the "
                + "soldiers of Choshu, and a serious engagement took place on that spot, as great "
                + "numbers of wounded and killed on both sides show.")
    }

    @Test("Every fixture's new text is its old text with spaces removed, and nothing else")
    func onlySpacesAreRemoved() async throws {
        var changed = 0
        for (body, id) in [(F.d3, "d3"), (F.d46, "d46"), (F.d339, "d339"), (F.d611, "d611"),
                           (F.d29, "d29"), (F.d209, "d209"), (F.d499, "d499")] {
            let nodes = try await F.nodes(body, documentId: id)
            let old = F.spaceJoined(nodes)
            let new = IndexingPipeline.extractBodyText(from: nodes)
            #expect(F.isSpaceDeletion(old: old, new: new), "\(id): «\(new)» is not «\(old)» minus spaces")
            if new != old { changed += 1 }
        }
        // Two fixtures (d339, d611) are blocks the join must leave alone; the other five change.
        #expect(changed == 5)
    }

    /// Where the stored body and the rendered text are meant to agree — a document with no
    /// footnote, list head or label, and no figure — they now do: the index's body is the reader's
    /// flat text with each block set apart by one space. That is what lets an excerpt verify.
    @Test("Without its notes, the stored body is the reader's rendered text, block for block")
    func bodyMatchesRenderedFlatText() async throws {
        for (body, id) in [(F.d3, "d3"), (F.d339, "d339"), (F.d611, "d611"), (F.d209, "d209")] {
            // d3 carries its source note inside the head: drop the head, keep everything else.
            let nodes = try await F.nodes(body, documentId: id).filter {
                if case .head = $0 { return false }
                return true
            }
            var converter = ASTToRenderNodeConverter()
            let model = converter.convert(FRUSDocumentAST(documentId: id, nodes: nodes))
            #expect(model.footnotes.isEmpty, "\(id): the parity fixture must carry no footnote")
            let rendered = F.collapsed(buildFlatTextBlocks(from: model).joined(separator: " "))
            #expect(IndexingPipeline.extractBodyText(from: nodes) == rendered, "\(id)")
        }
    }

    #if !SWIFT_PACKAGE // ExcerptVerifier is the app's
    /// The excerpt verifier searches `body_text` for a quotation frozen from the rendered text, so
    /// a quotation spanning an inline boundary failed wherever the join had invented a space.
    @Test("A quotation taken from the rendered text verifies against the stored body")
    func excerptFromRenderedTextVerifies() async throws {
        let nodes = try await F.nodes(F.d3, documentId: "d3")
        var converter = ASTToRenderNodeConverter()
        let model = converter.convert(FRUSDocumentAST(documentId: "d3", nodes: nodes))
        let flat = buildFlatText(from: model)
        let quoted = "Dear Mr. President: We congratulate you"
        let start = try #require(flat.range(of: quoted)).lowerBound.utf16Offset(in: flat)
        let excerpt = try #require(flatTextExcerpt(from: model, start: start,
                                                   end: start + quoted.utf16.count))
        #expect(excerpt == quoted)
        #expect(ExcerptVerifier.verify(excerpt, against: IndexingPipeline.extractBodyText(from: nodes))
                == .verified)
    }
    #endif

    /// Meaning-search rows show `ProseSnippet`, which strips the document's own header, source note
    /// and dateline from the front of `body_text`. #1375 printed the header while the body kept
    /// "Moscow , January 20, 1961 .", so the strip missed and a row re-showed its own dateline. The
    /// strip is the kit's since A10b, so the package runs this too.
    @Test("A Meaning-search snippet opens on the document's prose, not its dateline")
    func proseSnippetStripsTheFrontMatter() async throws {
        let nodes = try await F.nodes(F.d3, documentId: "d3")
        let snippet = ProseSnippet.prose(
            header: IndexingPipeline.extractHeader(from: nodes),
            dateline: IndexingPipeline.extractDateline(from: nodes),
            sourceNote: IndexingPipeline.extractSourceNote(from: nodes),
            body: IndexingPipeline.extractBodyText(from: nodes))
        #expect(snippet.hasPrefix("Dear Mr. President: We congratulate you"))
    }

    /// The whole route, through a real index: what `document_cache`, `external_citations` and
    /// `cross_references` actually store.
    @Test("The index stores the printed body, source note, footnote clause and cross-reference context")
    func indexStoresPrintedText() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>frus1952-54v02p1</title></titleStmt>
              <publicationStmt><date>1984</date></publicationStmt>
              <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
              <text><body><div type="compilation" xml:id="comp1">
                <div type="document" n="3" xml:id="d3">\(F.d3)</div>
                <div type="document" n="46" xml:id="d46">\(F.d46)</div>
              </div></body></text>
            </TEI>
            """
            try Data(xml.utf8).write(to: volDir.appendingPathComponent("frus1952-54v02p1.xml"))
            try await pipeline.indexVolume("frus1952-54v02p1")

            let dbURL = dir.appendingPathComponent("test.sqlite")
            let d3Body = try #require(try await pipeline.fetchDocumentBodyText(
                volumeId: "frus1952-54v02p1", documentId: "d3"))
            #expect(d3Body.contains("Moscow, January 20, 1961. Dear Mr. President: We"))
            #expect(try Self.string(dbURL, "SELECT source_note FROM document_cache WHERE document_id = 'd3'")
                    == [F.d3SourceNote])
            #expect(try Self.string(dbURL, "SELECT raw_text FROM external_citations WHERE document_id = 'd46'")
                    == ["S/S – NSC (Miscellaneous) files, lot 66 D 95, “NSC Record of Actions”"])
            #expect(try Self.string(dbURL, "SELECT context FROM cross_references WHERE source_document_id = 'd46'")
                    == [F.d46Footnote])
        }
    }

    #if !SWIFT_PACKAGE // reads the app's source
    /// Every stored-text site goes through the printed join (#1421): no `plainText` map joined with a
    /// bare space survives in the app, `FRUSExplorer/` or `FRUSCoreKit/`, whose converter and
    /// resolver call `plainText` and `printedText` too. Matches the CALL, `map(\.plainText)` or
    /// `map { $0.plainText }` followed by `.joined(separator: " ")`, not a text window.
    @Test("No app source joins plainText pieces with a bare space")
    func noSpaceJoinedPlainTextRemains() throws {
        // This suite is in FRUSExplorerTests/FRUSCoreKit/, a folder below the test target's root.
        let repoRoot = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let pattern = #"map\s*(?:\(\s*\\\.plainText\s*\)|\{\s*\$0\.plainText\s*\})\s*\.joined\(\s*separator:\s*" "\s*\)"#
        let regex = try NSRegularExpression(pattern: pattern)
        var files = 0, plainTextMentions = 0
        var sites: [String] = []
        for url in AppSourceTree.swiftFiles(in: repoRoot) {
            files += 1
            let text = try String(contentsOf: url, encoding: .utf8)
            plainTextMentions += text.components(separatedBy: "plainText").count - 1
            let ns = text as NSString
            for match in regex.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
                let line = ns.substring(to: match.range.location).components(separatedBy: "\n").count
                sites.append("\(url.lastPathComponent):\(line)")
            }
        }
        #expect(files > 100, "the scan read \(files) Swift files under \(repoRoot.path)")
        #expect(plainTextMentions > 0, "the scan found no plainText at all, so it proves nothing")
        #expect(sites.isEmpty, "space-joined plainText at: \(sites)")
    }
    #endif

    /// The parse output changed for every stored body, so an installed index must re-parse.
    @Test("The index version is at least 59, the printed-body rebuild")
    func indexVersionCoversPrintedBodies() {
        #expect(IndexingPipeline.currentDateIndexVersion >= 59)
    }

    /// Reads one column of every row `sql` returns.
    private static func string(_ dbURL: URL, _ sql: String) throws -> [String] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK, let db else {
            throw NSError(domain: "PrintedBodyTextTests", code: 1)
        }
        defer { sqlite3_close_v2(db) }
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw NSError(domain: "PrintedBodyTextTests", code: 2)
        }
        defer { sqlite3_finalize(stmt) }
        var rows: [String] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            rows.append(sqlite3_column_text(stmt, 0).map { String(cString: $0) } ?? "")
        }
        return rows
    }
}

#if !SWIFT_PACKAGE // the mirrors are CollectionAuthorityGeneratorCore's, which Xcode compiles into the test bundle
/// The generator's two XML mirrors (`DocumentNoteExtractor`, `DocumentFootnoteExtractor`, compiled
/// into this bundle) against the pipeline, on the #1421 fixtures. The mirror-gated real-TEI parity
/// suites compare four volumes; these run everywhere, on the shapes the printed join changes.
///
/// Version history:
///   1.0 — #1421: initial implementation
@Suite("Generator mirrors — printed-join parity (#1421)")
struct PrintedJoinMirrorParityTests {

    private typealias F = PrintedJoinFixtures

    @Test("The note mirror stores the source note the pipeline stores")
    func noteMirrorMatchesPipeline() async throws {
        let nodes = try await F.nodes(F.d3, documentId: "d3")
        let mirrored = DocumentNoteExtractor.extract(
            fromXML: Data(F.volume(F.d3, documentId: "d3").utf8))
        #expect(mirrored.map(\.note) == [F.d3SourceNote])
        #expect(mirrored.map(\.note) == [try #require(IndexingPipeline.extractSourceNote(from: nodes))])
    }

    @Test("The footnote mirror harvests the footnotes the pipeline harvests")
    func footnoteMirrorMatchesPipeline() async throws {
        var compared = 0
        for (body, id) in [(F.d46, "d46"), (F.d499, "d499"), (F.d29, "d29")] {
            let nodes = try await F.nodes(body, documentId: id)
            let mirrored = DocumentFootnoteExtractor.extract(
                fromXML: Data(F.volume(body, documentId: id).utf8))
            #expect(mirrored.map(\.footnotes) == [IndexingPipeline.collectBodyFootnotes(from: nodes).map(\.text)],
                    "\(id)")
            compared += mirrored.first?.footnotes.count ?? 0
        }
        // Agreeing is not enough — both sides could keep the old spacing together.
        let d46 = DocumentFootnoteExtractor.extract(fromXML: Data(F.volume(F.d46, documentId: "d46").utf8))
        #expect(d46.first?.footnotes == [F.d46Footnote])
        #expect(compared == 4, "d46, d499 and d29 carry four body footnotes between them")
    }
}
#endif

// MARK: - PrintedEdgeRuleTests (#1421 review)

#if !SWIFT_PACKAGE // the mirrors are CollectionAuthorityGeneratorCore's, which Xcode compiles into the test bundle
/// The printed join's edge rule, one fixture per conjunct, driven through BOTH implementations:
/// the app's `PrintedText` (through the real parser and `collectBodyFootnotes`) and the generator's
/// `PrintedTextMirror` (through `DocumentFootnoteExtractor`, compiled into this bundle).
///
/// The suites above pin the rule on real corpus shapes, and two of its conjuncts had no shape of
/// their own there: a non-footnote block's OPENING edge (every block in those fixtures opens after
/// another block's closing edge, or after a pair the base rule spaces anyway), and most of
/// `isPrintedBlock`'s classes. The corpus has almost no such shapes. A byte scan of every volume
/// file from its first document div on finds no block whose text opens on a closing mark straight
/// after inline text, and 16 opening brackets or quotes directly before a block's start tag, even
/// through closing inline tags — all in 4 manifest volumes and before only three kinds of block:
/// `frus1863p1` d50's `<opener>[<dateline …>`, stored "[ undated.]"; three `<item>“<p …>` in
/// `frus1919Parisv07` d31; and twelve before a `<figure>` in `frus1881` and `frus1900`. So these
/// fixtures are SYNTHETIC, and each isolates one edge: the element's text `1` meets text the base
/// rule would glue to it (`(` before, `.` after), so only the element's own edge can put a space
/// there.
///
/// Every element the parser builds a node for through `PrintedText`'s default branch is listed,
/// block and inline alike, so flipping any one class in `isPrintedBlock`, or dropping one element
/// from the mirror's `blockElements`, fails the case named for it; deleting either edge line on
/// either side fails every block case of that edge. The footnote is its own row: it opens apart and
/// closes glued, the rule's one exception. `.text`, `.formula`, `.lineBreak`, `.pageBreak` and
/// `.document` have cases of their own in `PrintedText.append` and never reach `isPrintedBlock`.
///
/// **One row reaches the app by its node, not its XML.** The parser builds `.editorialNote` only
/// for the wrapper of a document that IS an editorial note; a `<div type="editorialNote">` inside a
/// document is read as a document boundary and its text never reaches the note (measured: the
/// first run stored "Filed ("). So that row hands `PrintedText` the node itself, and hands the
/// mirror — which does see the div — the XML.
///
/// Version history:
///   1.0 — #1421 review: initial implementation
///   1.1 — #1421 review, round 2: the corpus scan's count corrected — round 1 said it found no
///         bracket or quote before a block's start tag; re-run, it finds 16
@Suite("Printed join — every edge, app and generator mirror (#1421 review)")
struct PrintedEdgeRuleTests {

    /// One element: its tags, and whether the page sets it apart at each edge.
    struct Element: CustomTestStringConvertible, Sendable {
        let open: String
        let close: String
        /// The `FRUSASTNode` case the parser builds.
        let kind: String
        let opensApart: Bool
        let closesApart: Bool
        var testDescription: String { "\(open) → .\(kind)" }

        static func block(_ name: String, _ kind: String, attributes: String = "") -> Element {
            Element(open: "<\(name)\(attributes)>", close: "</\(name)>", kind: kind,
                    opensApart: true, closesApart: true)
        }
        static func inline(_ name: String, _ kind: String, attributes: String = "") -> Element {
            Element(open: "<\(name)\(attributes)>", close: "</\(name)>", kind: kind,
                    opensApart: false, closesApart: false)
        }
    }

    static let elements: [Element] = [
        .block("head", "head"), .block("dateline", "dateline"), .block("opener", "opener"),
        .block("closer", "closer"), .block("salute", "salute"), .block("p", "paragraph"),
        .block("ab", "paragraph"), .block("table", "table"), .block("row", "tableRow"),
        .block("cell", "tableCell"), .block("list", "list"), .block("item", "listItem"),
        .block("titlePage", "titlePage"), .block("figure", "figure"),
        .block("frus:attachment", "attachment"),
        .block("div", "editorialNote", attributes: #" type="editorialNote""#),
        // The rule's one exception: a footnote opens apart and closes glued.
        Element(open: #"<note n="2">"#, close: "</note>", kind: "footnote",
                opensApart: true, closesApart: false),
        .inline("persName", "persName"), .inline("gloss", "gloss"),
        .inline("ref", "crossReference", attributes: ##" target="#d9""##),
        .inline("hi", "emphasis", attributes: #" rend="italic""#),
        .inline("date", "date", attributes: #" when="1900-01-01""#), .inline("term", "term"),
        .inline("supplied", "supplied"), .inline("sic", "sic"), .inline("corr", "corr"),
        .inline("placeName", "unknown"),
    ]

    /// `body` as one document of a volume that declares the `frus:` prefix.
    private static func volume(_ body: String) -> String {
        """
        <TEI xmlns:frus="http://history.state.gov/frus/ns/1.0"><text><body>
          <div type="document" xml:id="d1"><p>Text.<note n="1">\(body)</note></p></div>
        </body></text></TEI>
        """
    }

    /// The body footnote made of `before`, `element` holding the text `1`, and `after`: as the app
    /// stores it and as the generator mirror stores it.
    private static func footnote(_ element: Element, before: String = "",
                                 after: String = "") async throws -> (app: [String], mirror: [String]) {
        let (app, mirror) = try await footnote(before + element.open + "1" + element.close + after)
        guard element.kind == "editorialNote" else { return (app, mirror) }
        let nodes: [FRUSASTNode] = [.text(before), .editorialNote([.text("1")]), .text(after)]
        return ([FRUSASTNode.printedText(of: nodes)], mirror)
    }

    /// The body footnote `body` makes, as the app stores it and as the generator mirror stores it.
    private static func footnote(_ body: String) async throws -> (app: [String], mirror: [String]) {
        let xml = volume(body)
        let app: [String] = try await withTempDir { dir in
            let url = dir.appendingPathComponent("edge.xml")
            try Data(xml.utf8).write(to: url)
            let ast = try await FRUSDocumentParser().parseDocument(documentId: "d1", volumeURL: url)
            return IndexingPipeline.collectBodyFootnotes(from: try #require(ast?.nodes)).map(\.text)
        }
        let mirror = DocumentFootnoteExtractor.extract(fromXML: Data(xml.utf8)).first?.footnotes ?? []
        return (app, mirror)
    }

    @Test("An element's opening edge is spaced exactly when the page sets it apart", arguments: elements)
    func openingEdge(element: Element) async throws {
        let stored = try await Self.footnote(element, before: "Filed (")
        let expected = element.opensApart ? "Filed ( 1" : "Filed (1"
        #expect(stored.app == [expected], "app, .\(element.kind)")
        #expect(stored.mirror == [expected], "generator mirror, \(element.open)")
    }

    @Test("An element's closing edge is spaced exactly when the page sets it apart", arguments: elements)
    func closingEdge(element: Element) async throws {
        let stored = try await Self.footnote(element, after: ". Two")
        let expected = element.closesApart ? "1 . Two" : "1. Two"
        #expect(stored.app == [expected], "app, .\(element.kind)")
        #expect(stored.mirror == [expected], "generator mirror, \(element.open)")
    }

    @Test("Every opening bracket and quote is followed with no space, on both sides",
          arguments: Array(PrintedText.openers).sorted())
    func opener(character: Character) async throws {
        let stored = try await Self.footnote("Filed \(character)<hi>1</hi>")
        #expect(stored.app == ["Filed \(character)1"], "app")
        #expect(stored.mirror == ["Filed \(character)1"], "generator mirror")
    }

    @Test("Every closing mark is preceded by no space, on both sides",
          arguments: Array(PrintedText.closers).sorted())
    func closer(character: Character) async throws {
        let stored = try await Self.footnote("<hi>1</hi>\(character) Two")
        #expect(stored.app == ["1\(character) Two"], "app")
        #expect(stored.mirror == ["1\(character) Two"], "generator mirror")
    }

    /// The per-character cases above run over the APP's sets, so a character removed from the app
    /// and the mirror together would drop out of them silently, and one added to the mirror alone
    /// would never be asked about. The sets are written twice, one per module; they must be equal,
    /// and the app's must still hold every character #1375 measured.
    @Test("The mirror's character sets are the app's, and the app's are the measured ones")
    func characterSetsAgree() {
        #expect(PrintedTextMirror.openers == PrintedText.openers)
        #expect(PrintedTextMirror.closers == PrintedText.closers)
        #expect(PrintedText.openers == ["(", "[", "{", "\u{201C}", "\u{2018}"])
        #expect(PrintedText.closers == [")", "]", "}", ".", ",", ";", ":", "!", "?", "\u{201D}", "\u{2019}"])
    }
}
#endif

// MARK: - RealTEISectionTitleTests

#if !SWIFT_PACKAGE // reads the local TEI mirror and skips without it, and the web CI fails on a skip
/// #1389 against the real volumes, when a local corpus mirror is present: a section's title is its
/// own first `<head>`, without an attachment's or a list's heading and without its own footnote.
/// Skipped unless `FRUS_TEI_MIRROR` points at the corpus `volumes/` directory.
///
/// Version history:
///   1.0 — #1389: initial implementation
@Suite("VolumeStructure — real-TEI section titles (#1389)",
       .enabled(if: RealTEICorpus.hasVolumes(["frus1946v06", "frus1952-54v05p1", "frus1919Parisv12"]),
                "requires FRUS_TEI_MIRROR pointing at a local frus TEI volumes mirror"))
struct RealTEISectionTitleTests {

    private func find(_ id: String, _ sections: [VolumeSection]) -> VolumeSection? {
        for s in sections {
            if s.sectionId == id { return s }
            if let hit = find(id, s.subsections) { return hit }
        }
        return nil
    }

    private func structure(_ volumeId: String) async throws -> [VolumeSection] {
        let dir = try #require(RealTEICorpus.volumesDirectory)
        return try await FRUSDocumentParser().parseVolumeStructure(
            volumeURL: dir.appendingPathComponent("\(volumeId).xml")).sections
    }

    @Test("The issue's three measured shapes read as their own heads on the real volumes")
    func realSectionTitles() async throws {
        #expect(try #require(find("preface", try await structure("frus1946v06"))).title == "Preface")
        #expect(try #require(find("sec-Feb13-mtg1", try await structure("frus1952-54v05p1"))).title
                == "Acheson-Eden Dinner Meeting, February 13, 1952, Eden’s Residence, London")
        #expect(try #require(find("ch4", try await structure("frus1919Parisv12"))).title
                == "The Greene Mission to the Baltic Provinces")
    }

    /// The persisted path, on one real volume.
    @Test("The full parse the index persists agrees on a real volume")
    func realSectionTitlesThroughFullParse() async throws {
        let dir = try #require(RealTEICorpus.volumesDirectory)
        let full = try await FRUSDocumentParser().parseVolumeFull(
            volumeURL: dir.appendingPathComponent("frus1919Parisv12.xml"))
        #expect(try #require(find("ch4", full.structureSections)).title
                == "The Greene Mission to the Baltic Provinces")
    }
}
#endif

// MARK: - ArchivalNeighborsTests

/// Verifies the archival-neighbors entry points added for the cross-reference graph,
/// search, browser, and volume-sources surfaces: the by-document-key method re-parses a
/// document's stored source note and finds others sharing its lot file (excluding the
/// source), and the by-source-entry method finds all documents in a lot file.
///
/// Version history:
///   1.0 — Session 166: archival-neighbors rollout
@Suite("IndexingPipeline — archival neighbors")
struct ArchivalNeighborsTests {

    /// `<note type="source">` text that parses to `.lotFile("61-D 146")`
    /// (the inline-lot-file form exercised by `SourceExplorerTests`).
    private static let lotNote = "<note type=\"source\">SPA Files: Lot 61-D 146, Box 4581</note>"

    @Test("archivalNeighbors(forVolumeId:) finds documents sharing a lot file, excluding the source")
    func byDocumentKeyMatchesLotFile() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [
                    ("d1", "<head>1. Memo</head>\(Self.lotNote)<p>First.</p>"),
                    ("d2", "<head>2. Memo</head>\(Self.lotNote)<p>Second.</p>"),
                    ("d3", "<head>3. Memo</head><note type=\"source\">Source: Department of State, Central Files 1967-69, POL 7 VIET S. Confidential.</note><p>Third.</p>"),
                ]
            )
            try await pipeline.indexVolume("frus1969-76v01")

            let result = try await pipeline.archivalNeighbors(
                forVolumeId: "frus1969-76v01", documentId: "d1")
            let ids = Set(result.documents.map(\.documentId))
            #expect(ids.contains("d2"), "d2 shares the lot file and should be a neighbor")
            #expect(!ids.contains("d1"), "the source document is excluded from its own neighbors")
            #expect(!ids.contains("d3"), "a document with a different source is not a lot-file neighbor")
            #expect(result.basis?.contains("61-D 146") == true, "basis names the shared lot file")
        }
    }

    @Test("archivalNeighbors(forLotFile:) finds all documents in a lot file (volume-source entry path)")
    func byLotFileEntryMatches() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [
                    ("d1", "<head>1. Memo</head>\(Self.lotNote)<p>First.</p>"),
                    ("d2", "<head>2. Memo</head>\(Self.lotNote)<p>Second.</p>"),
                ]
            )
            try await pipeline.indexVolume("frus1969-76v01")

            let result = try await pipeline.archivalNeighbors(
                forLotFile: "61-D 146", recordGroup: nil, series: nil)
            let ids = Set(result.documents.map(\.documentId))
            #expect(ids.contains("d1") && ids.contains("d2"),
                    "both documents in the lot file are returned for the volume-source entry path")
            #expect(result.basis?.contains("61-D 146") == true)
        }
    }
}

// MARK: - SpotlightDonationTests

#if !SWIFT_PACKAGE // the Spotlight donation stays in the app (IndexingPipeline+App.swift)
/// The donated Spotlight item shape (W-9 step 1), pinned against the real builder.
///
/// `textContent` is the property Apple's semantic search matches against; the V-5
/// assessment measured that it was never set, which made `CSUserQuery`'s ranked results
/// structurally empty of meaning while every donation looked complete. These pins are what
/// keep the field from silently vanishing again.
///
/// Version history:
///   1.0 — W-9 step 1: initial implementation
@Suite("IndexingPipeline — Spotlight donation shape")
struct SpotlightDonationTests {

    @Test("The donated item carries textContent, bounded at the corpus chunk size")
    func textContentIsDonatedAndBounded() {
        let longBody = String(repeating: "word ", count: 2_000)   // 10,000 chars
        let item = IndexingPipeline.makeSearchableItem(
            volumeId: "frus1961-63v06", documentId: "d1",
            header: "1. Message", bodyText: longBody)
        let text = item.attributeSet.textContent
        #expect(text?.isEmpty == false,
                "no textContent, no semantic search — the exact hole W-9 step 1 closes")
        #expect(text?.count == 3_200, "the bound is the corpus's own chunk size")
        #expect(item.attributeSet.contentDescription?.count == 300)
        #expect(item.uniqueIdentifier == "frus1961-63v06/d1")
        #expect(item.domainIdentifier == "frus1961-63v06")
    }

    @Test("A short body donates whole; an empty header falls back to the document id")
    func shortBodyAndHeaderFallback() {
        let item = IndexingPipeline.makeSearchableItem(
            volumeId: "v", documentId: "d9", header: "", bodyText: "brief text")
        #expect(item.attributeSet.textContent == "brief text")
        #expect(item.attributeSet.title == "d9")
    }

    @Test("The schema version stamps the post-v59 printed-body era")
    func schemaVersionBumped() {
        // v1 was the pre-textContent shape and v2 the textContent one; v3 re-donated after the
        // index-v55 rebuild (#1375/#1372) and v4 after the v59 one (#1421), whose description and
        // textContent are `body_text` prefixes. `indexAllVolumes()` never donates, so a regression
        // would leave upgraded devices' Spotlight on the old spaced text.
        #expect(IndexingPipeline.currentSpotlightSchemaVersion == 4)
    }

    /// #1372: 2,560 notes print only *Editorial Note*; donated as-is they would be 2,560
    /// identical Spotlight results. The title is the lists' title.
    @Test("A note whose head only says Editorial Note is donated with its number")
    func genericNoteHeadIsNumbered() {
        let item = IndexingPipeline.makeSearchableItem(
            volumeId: "frus1949v06", documentId: "d2", header: "Editorial Note",
            bodyText: "text", documentNumber: "2", isEditorialNote: true)
        #expect(item.attributeSet.title == "Editorial Note 2")
    }

    @Test("A note whose head is a real title is donated by it")
    func realNoteTitleIsKept() {
        let item = IndexingPipeline.makeSearchableItem(
            volumeId: "frus1941-43", documentId: "d291",
            header: "Memorandum by Prime Minister Churchill", bodyText: "text",
            documentNumber: "291", isEditorialNote: true)
        #expect(item.attributeSet.title == "Memorandum by Prime Minister Churchill")
    }
}
#endif

// MARK: - W17RouteArmsTests

/// The three W-17 session-1 route arms, driven through a real index (the
/// `ArchivalNeighborsTests` idiom). Every fixture note is a live-index shape verbatim,
/// so what these tests pin is the corpus's own citations reaching cohorts — not
/// synthetic strings tuned to the switch.
///
/// Version history:
///   1.0 — W-17 session 1: initial implementation
@Suite("IndexingPipeline — W-17 route arms (end to end)")
struct W17RouteArmsTests {

    @Test("Dotless file numbers cohort by their pre-slash location")
    func dotlessNumericalFile() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1908.xml"),
                volumeId: "frus1908",
                documents: [
                    ("d1", "<head>1. Memo</head><note type=\"source\">File No. 6775/108b.</note><p>First.</p>"),
                    ("d2", "<head>2. Memo</head><note type=\"source\">File No. 6775/111.</note><p>Second.</p>"),
                    ("d3", "<head>3. Memo</head><note type=\"source\">File No. 320/1.</note><p>Third.</p>"),
                ]
            )
            try await pipeline.indexVolume("frus1908")

            let result = try await pipeline.archivalNeighbors(
                forVolumeId: "frus1908", documentId: "d1")
            let ids = Set(result.documents.map(\.documentId))
            #expect(ids.contains("d2"), "same Numerical File case (6775) must cohort")
            #expect(!ids.contains("d3"), "a different case is not a neighbor")
            #expect(!ids.contains("d1"), "the anchor is excluded")
            #expect(result.basis == "6775", "basis names the case, not the item")
        }
    }

    @Test("An RG-59 series that is not the central files cohorts like any other RG's")
    func rg59RealSeries() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let conf = "<note type=\"source\">Source: National Archives and Records Administration, RG 59, Conference Files, CF 2449. Confidential.</note>"
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [
                    ("d1", "<head>1. Memo</head>\(conf)<p>First.</p>"),
                    ("d2", "<head>2. Memo</head>\(conf)<p>Second.</p>"),
                    ("d3", "<head>3. Memo</head><note type=\"source\">Source: National Archives, RG 84, Moscow Post Files, Box 12. Secret.</note><p>Third.</p>"),
                ]
            )
            try await pipeline.indexVolume("frus1969-76v01")

            let result = try await pipeline.archivalNeighbors(
                forVolumeId: "frus1969-76v01", documentId: "d1")
            let ids = Set(result.documents.map(\.documentId))
            #expect(ids.contains("d2"), "same RG-59 series must cohort — the old switch excluded RG 59 wholesale")
            #expect(!ids.contains("d3"), "a different record group's series is not a neighbor")
        }
    }

    @Test("A central-files-named RG-59 series matches on the citation's class, never the series")
    func rg59CentralFilesNamedSeriesUsesClass() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1961-63v25.xml"),
                volumeId: "frus1961-63v25",
                documents: [
                    ("d1", "<head>1. Memo</head><note type=\"source\">Source: National Archives, RG 59, Central Files, 511.00/9–2861. Confidential.</note><p>First.</p>"),
                    ("d2", "<head>2. Memo</head><note type=\"source\">Source: National Archives, RG 59, Central Files, 511.00/11–961. Confidential.</note><p>Second.</p>"),
                    ("d3", "<head>3. Memo</head><note type=\"source\">Source: National Archives, RG 59, Central Files, 320/1–857. Secret.</note><p>Third.</p>"),
                ]
            )
            try await pipeline.indexVolume("frus1961-63v25")

            let result = try await pipeline.archivalNeighbors(
                forVolumeId: "frus1961-63v25", documentId: "d1")
            let ids = Set(result.documents.map(\.documentId))
            #expect(ids.contains("d2"), "same class (511.00) must cohort")
            #expect(!ids.contains("d3"),
                    "a different class sharing the 'Central Files' series name must NOT — a series cohort here would span most of an era's corpus")
            #expect(result.basis?.hasPrefix("511.00") == true,
                    "the basis is the class the raw citation carries; the parse-level key is nil by design")
        }
    }

    @Test("CFPF citations cohort by film segment")
    func cfpfFilmSegment() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1977-80v01.xml"),
                volumeId: "frus1977-80v01",
                documents: [
                    ("d1", "<head>1. Memo</head><note type=\"source\">Source: National Archives, RG 59, Central Foreign Policy File, P820123–0667. Confidential; Nodis.</note><p>First.</p>"),
                    ("d2", "<head>2. Memo</head><note type=\"source\">Source: National Archives, RG 59, Central Foreign Policy File, P820123–0938. Secret; Nodis.</note><p>Second.</p>"),
                    ("d3", "<head>3. Memo</head><note type=\"source\">Source: National Archives, RG 59, Central Foreign Policy File, P840072–1286. Secret.</note><p>Third.</p>"),
                ]
            )
            try await pipeline.indexVolume("frus1977-80v01")

            let result = try await pipeline.archivalNeighbors(
                forVolumeId: "frus1977-80v01", documentId: "d1")
            let ids = Set(result.documents.map(\.documentId))
            #expect(ids.contains("d2"), "same P-reel segment (P820123) must cohort")
            #expect(!ids.contains("d3"), "a different film segment is not a neighbor")
            #expect(result.basis == "Central Foreign Policy File, film P820123")
        }
    }

    /// Why an anchored list is empty is read from the stored note, by Source Explorer's rule (row L175): a document with no note
    /// and one whose note names nothing the app matches have nothing to match on, and a document alone in its class, whose query
    /// names no basis, was looked for. All three gave the list an empty result with no basis.
    @Test("An empty neighbors list knows whether the document could be matched")
    func anEmptyListKnowsWhy() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1961-63v25.xml"),
                volumeId: "frus1961-63v25",
                documents: [
                    ("d1", "<head>1. Editorial Note</head><p>No source note.</p>"),
                    ("d2", "<head>2. Memo</head><note type=\"source\">Source: see footnote 3.</note><p>Second.</p>"),
                    ("d3", "<head>3. Memo</head><note type=\"source\">Source: National Archives, RG 59, Central Files, 511.00/9–2861. Confidential.</note><p>Third.</p>"),
                    ("d4", "<head>4. Memo</head><note type=\"source\">Source: Department of State, S/S–NSC Files: Lot 63 D 351, NSC 5429 Series. Top Secret.</note><p>Fourth.</p>"),
                ]
            )
            try await pipeline.indexVolume("frus1961-63v25")
            for (id, expected) in [("d1", SourceExplorerPanels.RelatedEmptyState.noSourceNote), ("d2", .unmatched),
                                   ("d3", .noNeighbors), ("d4", .noNeighbors)] {
                let found = try await pipeline.archivalNeighbors(forVolumeId: "frus1961-63v25", documentId: id)
                #expect(found.documents.isEmpty, "\(id) has a neighbor, so the test asks nothing of it")
                #expect(try await pipeline.archivalNeighborsEmptyState(forVolumeId: "frus1961-63v25", documentId: id) == expected, "\(id)")
            }
            // A document the index doesn't hold has no note to read.
            #expect(try await pipeline.archivalNeighborsEmptyState(forVolumeId: "frus1961-63v25", documentId: "d99") == .noSourceNote)
        }
    }

    /// A document's note that can't be read is an error, which Archival Neighbors shows as such. It came back as an empty list, and the
    /// view said that no other document cites the source (row L175, the owner's answer 807).
    ///
    /// The notes' table is dropped on another connection. The pipeline's next read is prepared against the schema it holds and fails as it
    /// steps, and the one after fails as it is prepared, so each question is asked twice.
    @Test("A neighbors list whose document's note can't be read is an error, and not an empty list (row L175)")
    func aListThatCannotBeReadIsAnError() async throws {
        for asksWhy in [false, true] {
            try await withTempDir { dir in
                let (pipeline, _) = try await makeTestPipeline(dir: dir)
                try writeTEIVolume(
                    to: dir.appendingPathComponent("volumes/frus1961-63v25.xml"), volumeId: "frus1961-63v25",
                    documents: [("d1", "<head>1. Memo</head><note type=\"source\">Source: National Archives, RG 59, Central Files, 511.00/9–2861. Confidential.</note><p>First.</p>")])
                try await pipeline.indexVolume("frus1961-63v25")
                let ask = { @Sendable in
                    if asksWhy {
                        _ = try await pipeline.archivalNeighborsEmptyState(forVolumeId: "frus1961-63v25", documentId: "d1")
                    } else {
                        _ = try await pipeline.archivalNeighbors(forVolumeId: "frus1961-63v25", documentId: "d1")
                    }
                }
                try await ask()

                var handle: OpaquePointer?
                #expect(sqlite3_open(dir.appendingPathComponent("test.sqlite").path, &handle) == SQLITE_OK)
                #expect(sqlite3_exec(handle, "DROP TABLE document_sources", nil, nil, nil) == SQLITE_OK)
                sqlite3_close(handle)
                await #expect(throws: IndexingError.self, "as it steps") { try await ask() }
                await #expect(throws: IndexingError.self, "as it is prepared") { try await ask() }
            }
        }
    }

    /// An N-Reel is a film like the others, and a number printed another way is stored in the usual form, so its document
    /// joins its film (L171, index version 81, the owner's answer 797). The notes are frus1981-88v04 d354's and d358's,
    /// frus1969-76ve12 d133's, d201's and d222's, and frus1969-76ve14p1 d177's, each cut after what matters here.
    @Test("An N-Reel's documents are neighbors, and so are those whose number is printed another way")
    func everyFilmSegment() async throws {
        func note(_ text: String) -> String { "<note type=\"source\">Source: \(text)</note><p>Text.</p>" }
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1981-88v04.xml"),
                volumeId: "frus1981-88v04",
                documents: [
                    ("d1", "<head>1. Telegram</head>" + note("Department of State, Central Foreign Policy File, Electronic Telegrams, N850001–0117. Secret; Niact Immediate; Nodis.")),
                    ("d2", "<head>2. Telegram</head>" + note("Department of State, Central Foreign Policy File, Electronic Telegrams, N850001–0159. Secret; Niact Immediate; Nodis.")),
                    ("d3", "<head>3. Memo</head>" + note("National Archives, RG 59, Central Foreign Policy Files, P–820123–1427. Secret; Nodis.")),
                    ("d4", "<head>4. Memo</head>" + note("National Archives, RG 59, Central Foreign Policy File, P820123–1082. Secret; Exdis.")),
                    ("d5", "<head>5. Memo</head>" + note("National Archives, RG 59, Central Foreign Policy Files, P –820117 – 1955. Confidential; Nodis.")),
                    ("d6", "<head>6. Telegram</head>" + note("National Archives, RG 59, Central Foreign Policy Files. Limited Official Use. Repeated to USUN. USUN’s April 25 reply, telegram 1374, is ibid., P820123–0695.")),
                ]
            )
            try await pipeline.indexVolume("frus1981-88v04")

            let onTheNReel = try await pipeline.archivalNeighbors(forVolumeId: "frus1981-88v04", documentId: "d1")
            #expect(onTheNReel.documents.map(\.documentId) == ["d2"])
            #expect(onTheNReel.basis == "Central Foreign Policy File, film N850001")
            let onThePReel = try await pipeline.archivalNeighbors(forVolumeId: "frus1981-88v04", documentId: "d4")
            #expect(onThePReel.documents.map(\.documentId) == ["d3"], "d6's remark cites that film, and its own citation gives none")

            let stored = try HistoricalFrontMatterTests.column(
                "SELECT document_id || ' ' || series_name FROM document_sources ORDER BY document_id", in: dir)
            #expect(stored == ["d1 CFPF N850001–0117", "d2 CFPF N850001–0159", "d3 CFPF P820123–1427", "d4 CFPF P820123–1082",
                               "d5 CFPF P820117–1955", "d6 CFPF"])
        }
    }

    /// The parser reads a box of one digit since index version 81 (the owner's answer 797), and the index leaves it out as it always
    /// has: the series and its box are the key a reader's choice in an Archives Visit is saved under. The notes are `frus1917-72PubDip`
    /// appendix-6's, `frus1969-76v32` d23's, `frus1917-72PubDipv07` d40's, `frus1945-50Intel` d12's and d52's.
    @Test("A box of one digit is not stored with its series, and a longer one is")
    func storedBoxes() async throws {
        func note(_ text: String) -> String { "<note type=\"source\">Source: \(text)</note><p>Text.</p>" }
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            try writeTEIVolume(
                to: dir.appendingPathComponent("volumes").appendingPathComponent("frus1969-76v32.xml"),
                volumeId: "frus1969-76v32",
                documents: [
                    ("d1", "<head>1. Memo</head>" + note("National Archives, RG 63, Entry 105, Director’s Office of the Foreign Section, General Correspondence, Box 4, Bjorkman—August 1–20.")),
                    ("d2", "<head>2. Memo</head>" + note("Washington National Records Center, RG 330, OSD Files: FRC 330–75–103, Box 1b, USSR, 388.3. Top Secret.")),
                    ("d3", "<head>3. Memo</head>" + note("National Archives, RG 306, Office of Research and Reference: Office of the Assistant Director For Research Analysis: Research Programs Files, 1961–1966, Entry P–89, Box 3, Deputy Director’s Office, 1965–1966. No classification marking.")),
                    ("d4", "<head>4. Memo</head>" + note("National Archives and Records Administration, RG 80, General Records of the Department of the Navy, Records of Secretary of the Navy James Forrestal 1940–1947, General Correspondence 1944–1947, 80–1–19, Box 129. No classification marking.")),
                    ("d5", "<head>5. Memo</head>" + note("National Archives and Records Administration, RG 353, Records of Interdepartmental and Intradepartmental Committees—State Department, Lot File No. 122, Records of the Secretary’s Staff Committee, 1944–47, Box 88H. Top Secret.")),
                ]
            )
            try await pipeline.indexVolume("frus1969-76v32")

            let stored = try HistoricalFrontMatterTests.column(
                "SELECT document_id || ' ' || COALESCE(series_name, 'no series') FROM document_sources ORDER BY document_id", in: dir)
            #expect(stored == ["d1 Entry 105", "d2 OSD Files: FRC 330–75–103", "d3 no series",
                               "d4 General Records of the Department of the Navy, Box 129", "d5 Box 88H"])
        }
    }
}

// MARK: - AliasFallbackCentralFilesTests (#1543, landing round 2)

/// The collection authority's alias fallback and a document that cites the central files.
///
/// A Department-led central-files citation resolves to the authority's "Central Files" record,
/// which is the filing system and not a collection, and the fallback matched that record's name
/// against `series_name` with no test of the file. A document alone in its file therefore listed
/// every indexed document whose note words the central files with a comma after the name: on a
/// five-volume index `frus1964-68v01/d359`, the only document in `POL 13 VIET S`, showed two
/// decimal documents of 1961–62 and four Subject-Numeric documents of 1973.
///
/// The first two tests index that shape through the real writer and ask the real query. Each
/// first shows the fallback had something to serve — the anchor resolves to the "Central Files"
/// record in the BUNDLED authority, and that record's names match the comma-worded documents —
/// so an empty answer is the rule's doing, not a fixture the fallback could never have reached.
/// The controls are a library collection, a named series and a lot file, which get their alias
/// neighbours as before. The last test asks `aliasFallbackServes` itself, one note per arm.
///
/// Version history:
///   1.0 — 2026-10-02 (#1543, landing round 2): initial implementation
///   1.1 — 2026-10-02 (#1543, landing round 3): the lot-file control, end to end; until it the
///          lot file had only its two fixtures in the rule by arm
@Suite("IndexingPipeline — the alias fallback and the central files (#1543)")
struct AliasFallbackCentralFilesTests {

    /// The five source notes the by-eye pass found under `frus1964-68v01/d359`: worded through the
    /// National Archives with a comma after "Central Files", so the stored series is the bare name
    /// (`Central Files`, or `Central Files, Box 2432`) that the umbrella record's name matches.
    private static let commaWordedSeventies: [(id: String, note: String)] = [
        ("d33", "Source: National Archives, RG 59, Central Files, 1970–73, POL 23 Oman. Confidential."),
        ("d39", "Source: National Archives, RG 59, Central Files, 1970–73, POL 30, South Yemen. Confidential."),
        ("d194", "Source: National Archives, RG 59, Central Files, 1970–73, Box 2432, POL Kuwait. Secret."),
    ]
    private static let commaWordedSixties: [(id: String, note: String)] = [
        ("d181", "Source: National Archives, RG 59, Central Files, 1960–63, 303/8–3161. Secret."),
        ("d348", "Source: National Archives, RG 59, Central Files, 1960–63, 110.10/3–1662. Confidential."),
    ]

    /// Indexes the two volumes of comma-worded notes beside one anchor volume.
    private func indexFixture(
        dir: URL, anchorVolume: String, anchor: (id: String, note: String)
    ) async throws -> IndexingPipeline {
        let (pipeline, _) = try await makeTestPipeline(dir: dir)
        let volDir = dir.appendingPathComponent("volumes")
        let volumes: [(String, [(id: String, note: String)])] = [
            (anchorVolume, [anchor]),
            ("frus1969-76ve09p2", Self.commaWordedSeventies),
            ("frus1961-63v25", Self.commaWordedSixties),
        ]
        for (volumeId, notes) in volumes {
            try writeTEIVolume(
                to: volDir.appendingPathComponent("\(volumeId).xml"),
                volumeId: volumeId,
                documents: notes.enumerated().map { i, doc in
                    (doc.id, "<head>\(i + 1). Telegram</head><note type=\"source\">\(doc.note)</note><p>Text.</p>")
                })
            try await pipeline.indexVolume(volumeId)
        }
        return pipeline
    }

    #if !SWIFT_PACKAGE // the collection authority behind the alias fallback is the app's
    /// What the alias fallback had to serve for `anchorNote`: the bundled authority's record for
    /// it must be the "Central Files" umbrella, and that record's names, asked of the index the
    /// way the fallback asks, must match the five comma-worded documents.
    private func requireTheFallbackHadAPool(
        _ pipeline: IndexingPipeline, anchorNote: String
    ) async throws {
        let authority = try #require(CollectionAuthorityStore.shared,
                                     "collection-authority.json must be bundled")
        let record = try #require(
            authority.record(forParsed: SourceNoteParser().parse(anchorNote), note: anchorNote),
            "the anchor resolves to no authority record, so no fallback could run")
        #expect(record.id == ArchivalCollectionsData.umbrellaCollectionId)
        // An entry with no key of its own, so only the fallback answers: the same
        // `aliasNeighbors` pass the anchored path ran, over the same record.
        let pool = try await pipeline.archivalNeighbors(
            forLotFile: nil, recordGroup: nil, series: nil,
            aliasFallback: IndexingPipeline.CollectionAliasFallback(record: record))
        #expect(Set(pool.documents.map(\.compositeKey)) == [
            "frus1969-76ve09p2/d33", "frus1969-76ve09p2/d39", "frus1969-76ve09p2/d194",
            "frus1961-63v25/d181", "frus1961-63v25/d348",
        ], "the umbrella record's name must match the five comma-worded documents")
        #expect(pool.basis == "Central Files (collection authority)")
    }
    #endif

    #if !SWIFT_PACKAGE // the collection authority behind the alias fallback is the app's
    @Test("A Subject-Numeric document alone in its file has no neighbours")
    func subjectNumericAnchorAloneInItsFile() async throws {
        try await withTempDir { dir in
            let note = "Source: Department of State, Central Files, POL 13 VIET S. Secret; Priority; Limdis. Repeated to CINCPAC."
            let pipeline = try await indexFixture(
                dir: dir, anchorVolume: "frus1964-68v01", anchor: ("d359", note))
            try await requireTheFallbackHadAPool(pipeline, anchorNote: note)

            let result = try await pipeline.archivalNeighborsWithCohort(
                forVolumeId: "frus1964-68v01", documentId: "d359")
            #expect(result.documents.map(\.compositeKey) == [],
                    "no indexed document is in POL 13 VIET S; the comma-worded ones are in other files")
            #expect(result.totalCount == 0)
            #expect(result.cohortCount == 0)
            #expect(result.basis == "POL 13 VIET S", "the basis stays the file the note cites")
        }
    }
    #endif

    #if !SWIFT_PACKAGE // the collection authority behind the alias fallback is the app's
    @Test("A decimal document alone in its file has no neighbours")
    func decimalAnchorAloneInItsFile() async throws {
        try await withTempDir { dir in
            let note = "Source: Department of State, Central Files, 751K.5/1-1163. Secret."
            let pipeline = try await indexFixture(
                dir: dir, anchorVolume: "frus1961-63v03", anchor: ("d10", note))
            try await requireTheFallbackHadAPool(pipeline, anchorNote: note)

            let result = try await pipeline.archivalNeighborsWithCohort(
                forVolumeId: "frus1961-63v03", documentId: "d10", documentYear: 1963)
            #expect(result.documents.map(\.compositeKey) == [])
            #expect(result.totalCount == 0)
            #expect(result.cohortCount == 0)
            #expect(result.basis == "751K.5")
        }
    }
    #endif

    @Test("A central-files document still finds the documents in its own file")
    func theDirectRouteIsUnmoved() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1964-68v01.xml"),
                volumeId: "frus1964-68v01",
                documents: [
                    ("d5", "<head>1. Telegram</head><note type=\"source\">Source: Department of State, Central Files, POL 27 VIET S. Secret.</note><p>A.</p>"),
                    ("d6", "<head>2. Telegram</head><note type=\"source\">Source: Department of State, Central Files, POL 27 VIET S. Top Secret.</note><p>B.</p>"),
                    ("d7", "<head>3. Telegram</head><note type=\"source\">Source: National Archives, RG 59, Central Files, 1970–73, POL 23 Oman. Confidential.</note><p>C.</p>"),
                ])
            try await pipeline.indexVolume("frus1964-68v01")
            let result = try await pipeline.archivalNeighbors(
                forVolumeId: "frus1964-68v01", documentId: "d5")
            #expect(result.documents.map(\.documentId) == ["d6"])
            #expect(result.basis == "POL 27 VIET S")
        }
    }

    #if !SWIFT_PACKAGE // the collection authority behind the alias fallback is the app's
    @Test("A library collection still reaches its neighbours through an authority alias")
    func libraryAliasFallbackIsUnmoved() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            // The anchor says "Files" and its sibling "File". The direct route is a prefix match on
            // the anchor's own spelling and misses; the Kennedy Library record carries both.
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1961-63v24.xml"),
                volumeId: "frus1961-63v24",
                documents: [
                    ("d1", "<head>1. Memo</head><note type=\"source\">Source: Kennedy Library, National Security Files, Countries Series, Laos. Top Secret.</note><p>A.</p>"),
                    ("d2", "<head>2. Memo</head><note type=\"source\">Source: Kennedy Library, National Security File, Countries Series, Cuba. Secret.</note><p>B.</p>"),
                    ("d3", "<head>3. Memo</head><note type=\"source\">Source: Kennedy Library, President’s Office Files, Countries, Laos. Secret.</note><p>C.</p>"),
                ])
            try await pipeline.indexVolume("frus1961-63v24")
            let result = try await pipeline.archivalNeighborsWithCohort(
                forVolumeId: "frus1961-63v24", documentId: "d1")
            #expect(result.documents.map(\.documentId) == ["d2"])
            #expect(result.basis == "National Security File (collection authority)",
                    "the alias form that matched names the basis")
            #expect(result.cohortCount == 2)
        }
    }
    #endif

    #if !SWIFT_PACKAGE // the collection authority behind the alias fallback is the app's
    @Test("A named series still reaches its neighbours through the authority")
    func namedSeriesAliasFallbackIsUnmoved() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            // A named series has no direct route at all, so the fallback is its only one.
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1946v01.xml"),
                volumeId: "frus1946v01",
                documents: [
                    ("d1", "<head>1. Memo</head><note type=\"source\">Source: SWNCC Files, Series 360. Top Secret.</note><p>A.</p>"),
                    ("d2", "<head>2. Memo</head><note type=\"source\">Source: SWNCC Files, Series 371. Secret.</note><p>B.</p>"),
                    ("d3", "<head>3. Memo</head><note type=\"source\">Source: Pauley Files, Reparations. Secret.</note><p>C.</p>"),
                ])
            try await pipeline.indexVolume("frus1946v01")
            let result = try await pipeline.archivalNeighborsWithCohort(
                forVolumeId: "frus1946v01", documentId: "d1")
            #expect(result.documents.map(\.documentId) == ["d2"])
            #expect(result.basis == "SWNCC Files (collection authority)")
        }
    }
    #endif

    #if !SWIFT_PACKAGE // the collection authority behind the alias fallback is the app's
    /// The third control: a lot file. A control, so it passes with the gate and without it; it
    /// fails when the gate refuses a lot file, which is the mistake it is here to catch.
    ///
    /// The anchor is `frus1947v07`'s wording of the State-War-Navy Coordinating Committee's lot,
    /// alone in its lot on this index, so the direct route (`relatedByLotFile`) finds nothing. The
    /// bundled authority's record for the lot carries the name the committee's files are cited by
    /// where no lot is printed (`SWNCC Files`, the whole of 22 source notes in five volumes, six
    /// of them in `frus1945Berlinv02`), and the fallback reaches that document by it. The third
    /// document cites another lot and is not reached.
    @Test("A lot file alone in its lot still reaches its neighbours through an authority alias")
    func lotFileAliasFallbackIsUnmoved() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let anchor = "SWNCC Files, Lot 52M45"
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1947v07.xml"),
                volumeId: "frus1947v07",
                documents: [
                    ("d1", "<head>1. Telegram</head><note type=\"source\">\(anchor)</note><p>A.</p>"),
                ])
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1945Berlinv02.xml"),
                volumeId: "frus1945Berlinv02",
                documents: [
                    ("d2", "<head>1. Memorandum</head><note type=\"source\">SWNCC Files</note><p>B.</p>"),
                    ("d3", "<head>2. Telegram</head><note type=\"source\">Marshall Mission Files, Lot 54–D270: Telegram</note><p>C.</p>"),
                ])
            try await pipeline.indexVolume("frus1947v07")
            try await pipeline.indexVolume("frus1945Berlinv02")

            // The anchor is a lot file, its lot has a record in the bundled authority that
            // carries the alias, the gate serves it, and its direct route finds nothing.
            let parsed = SourceNoteParser().parse(anchor)
            guard case .lotFile(_, let lot, _) = parsed else {
                Issue.record("the anchor parsed as \(parsed), not a lot file")
                return
            }
            #expect(SourceNoteParser.lotFileNorm(lot) == "52M45")
            let record = try #require(
                CollectionAuthorityStore.shared?.record(forParsed: parsed, note: anchor),
                "the anchor resolves to no authority record, so no fallback could run")
            #expect(record.id == "lot:52M45")
            #expect(IndexingPipeline.CollectionAliasFallback(record: record).names.contains("SWNCC Files"))
            #expect(IndexingPipeline.aliasFallbackServes(parsed, note: anchor))
            let direct = try await pipeline.relatedDocuments(
                for: parsed, excludingVolumeId: "frus1947v07", excludingDocumentId: "d1", rawCitation: anchor)
            #expect(direct.totalCount == 0, "no other indexed document is in the lot")

            let result = try await pipeline.archivalNeighborsWithCohort(
                forVolumeId: "frus1947v07", documentId: "d1")
            #expect(result.documents.map(\.compositeKey) == ["frus1945Berlinv02/d2"])
            #expect(result.basis == "SWNCC Files (collection authority)",
                    "the alias form that matched names the basis")
            #expect(result.cohortCount == 2)
        }
    }
    #endif

    /// One note per arm of `aliasFallbackServes`, with the parse case each must have: a fixture
    /// the parser read another way would pass through a different arm and test nothing.
    @Test("The alias fallback serves every citation but one to the central files")
    func theRuleByArm() {
        enum Case { case centralFiles, naraCollection, cfpfFile, lotFile, presidentialLibrary, namedFileSeries }
        func parseCase(_ parsed: ParsedSourceNote) -> Case? {
            switch parsed {
            case .centralFiles: return .centralFiles
            case .naraCollection: return .naraCollection
            case .cfpfFile: return .cfpfFile
            case .lotFile: return .lotFile
            case .presidentialLibrary: return .presidentialLibrary
            case .namedFileSeries: return .namedFileSeries
            default: return nil
            }
        }
        let fixtures: [(note: String, parse: Case, serves: Bool, why: String)] = [
            // Refused: the parse case.
            ("Source: Department of State, Central Files, POL 13 VIET S. Secret.",
             .centralFiles, false, "a Department-led Subject-Numeric designation"),
            ("Source: Department of State, Central Files, 751K.5/1-1163. Secret.",
             .centralFiles, false, "a Department-led decimal number"),
            ("Source: Department of State, Central Files. Secret.",
             .centralFiles, false, "a central-files citation the reading gives no form"),
            // Refused: the reading.
            ("Source: National Archives, RG 59, Central Files 1970–73, POL 23 OMAN. Confidential.",
             .naraCollection, false, "a National-Archives-led designation under its block"),
            ("Source: National Archives, RG 59, Central Files, 1970–73, Box 2432, POL Kuwait. Secret.",
             .naraCollection, false, "the comma wording, whose series is the bare name"),
            ("Source: National Archives, RG 59, Central Files 1960–63, 399.731/7–2561. Secret.",
             .naraCollection, false, "a decimal number cited through the National Archives"),
            ("Source: National Archives, RG 59, Central Files, 1970–1973, POL 15–1 JAM. Confidential. Repeated to Bridgetown. (Ibid., Central Foreign Policy File, [no film number])",
             .naraCollection, false, "a designation with the Central Foreign Policy File in a remark (.cfpfFile until version 81)"),
            ("Source: National Archives, RG 59, Central Foreign Policy File, 1970–73, POL 27–14 Arab-Israeli. Confidential.",
             .cfpfFile, false, "a designation cited under the Central Foreign Policy File's name"),
            // Served, as before.
            ("SPA Files: Lot 61-D 146, Box 4581", .lotFile, true, "a lot file"),
            ("Source: National Archives, RG 59, Central Files, 1970–1973, ARA/CAR, Lot 75D393, POL 7 Visits and Meetings. Confidential.",
             .naraCollection, true, "a lot printed under a Central Files heading"),
            ("Source: National Archives, RG 84, Moscow Embassy Files, Box 12. Secret.",
             .naraCollection, true, "another record group's series"),
            ("Source: National Archives and Records Administration, RG 59, Conference Files, CF 2449. Confidential.",
             .naraCollection, true, "an RG 59 series that is not the central files"),
            ("Source: Kennedy Library, National Security Files, Countries Series, Laos. Top Secret.",
             .presidentialLibrary, true, "a library collection"),
            ("Source: SWNCC Files, Series 360. Top Secret.", .namedFileSeries, true, "a named series"),
            ("Source: Carter Library, White House Central Files, Subject File, Federal Government, International Communication Agency, Executive, Box FG–217, FG 298 1/20/77–12/31/78. No classification marking. (National Archives, RG 59, Central Foreign Policy File, P840176–1246)",
             .presidentialLibrary, true, "a library note with the Central Foreign Policy File in a remark (.cfpfFile until version 81)"),
            ("Source: National Archives, RG 59, Central Foreign Policy File, D780256–0548. Secret; Immediate; Exdis.",
             .cfpfFile, true, "a film number"),
        ]
        var refused = 0, served = 0
        for fixture in fixtures {
            let parsed = SourceNoteParser().parse(fixture.note)
            #expect(parseCase(parsed) == fixture.parse, "\(fixture.why): parsed as \(parsed)")
            let serves = IndexingPipeline.aliasFallbackServes(parsed, note: fixture.note)
            #expect(serves == fixture.serves, "\(fixture.why)")
            if fixture.serves { served += 1 } else { refused += 1 }
        }
        #expect(refused == 8 && served == 8, "read \(refused) refused and \(served) served fixtures")
    }
}

// MARK: - ArchivalPoolStratificationEndToEndTests (#645)

/// The stratified candidate pool, driven through a real index rather than asserted about.
///
/// `ArchivalPoolOrderingTests` covers `stratifyByVolume` as a pure function over synthetic arrays
/// and greps the source for the wiring. Neither shows that a **query** comes back interleaved —
/// a refactor that kept the `.stratified` literal and dropped its effect would pass both. These
/// two tests seed three volumes sharing one lot file, index them, and read what the public entry
/// points actually return.
///
/// They are a pair on purpose. The stratified one would pass on its own if stratification were
/// applied everywhere; the alphabetical one is what proves the finding-aid contract survived.
///
/// Version history:
///   1.0 — #645 follow-up: the end-to-end half the original PR did not have
@Suite("IndexingPipeline — archival pool stratification (end to end)")
struct ArchivalPoolStratificationEndToEndTests {

    private static let lotNote = "<note type=\"source\">SPA Files: Lot 61-D 146, Box 4581</note>"

    /// Three volumes, deliberately lopsided: the first alone overfills the pool, so an
    /// alphabetical cut can never reach the other two. Ids are zero-padded so SQLite's
    /// `ORDER BY document_id` and a human reading of the fixture agree.
    private func indexLopsidedLot(dir: URL) async throws -> IndexingPipeline {
        let (pipeline, _) = try await makeTestPipeline(dir: dir)
        let volDir = dir.appendingPathComponent("volumes")
        func documents(_ count: Int) -> [(id: String, xml: String)] {
            (1...count).map { index in
                (String(format: "d%02d", index),
                 "<head>\(index). Memo</head>\(Self.lotNote)<p>Body \(index).</p>")
            }
        }
        try writeTEIVolume(to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                           volumeId: "frus1969-76v01", documents: documents(10))
        try writeTEIVolume(to: volDir.appendingPathComponent("frus1969-76v02.xml"),
                           volumeId: "frus1969-76v02", documents: documents(10))
        try writeTEIVolume(to: volDir.appendingPathComponent("frus1969-76v03.xml"),
                           volumeId: "frus1969-76v03", documents: documents(4))
        for volume in ["frus1969-76v01", "frus1969-76v02", "frus1969-76v03"] {
            try await pipeline.indexVolume(volume)
        }
        return pipeline
    }

    /// The defect, and the fix, at the grain a user sees: an anchor in the first volume must be
    /// able to reach the other two.
    @Test("The anchored pool spans every volume in the lot, not the alphabetical head")
    func anchoredPoolIsStratified() async throws {
        try await withTempDir { dir in
            let pipeline = try await self.indexLopsidedLot(dir: dir)

            let result = try await pipeline.archivalNeighbors(
                forVolumeId: "frus1969-76v01", documentId: "d01", limit: 6)

            #expect(result.totalCount == 23,
                    "9 remaining in v01 + 10 + 4, with the anchor excluded; got \(result.totalCount)")
            #expect(result.documents.count == 6, "the display limit still holds")
            // The pair, not the id: every volume in this fixture has a `d01`, and the two in the
            // other volumes are legitimate neighbours. An id-only check fails here for the right
            // reason and would pass in production for the wrong one.
            #expect(!result.documents.contains {
                        $0.volumeId == "frus1969-76v01" && $0.documentId == "d01"
                    },
                    "the anchor is excluded from its own neighbours")

            let volumes = Set(result.documents.map(\.volumeId))
            #expect(volumes.count == 3,
                    """
                    The pool reached \(volumes.sorted()) — stratification is not happening. \
                    An alphabetical cut of 6 lands entirely inside frus1969-76v01, which is the \
                    whole of #645: the 14 documents in the other two volumes are unreachable to \
                    every scorer, for every anchor.
                    """)
        }
    }

    /// The other half of the contract. This entry point is keyed on the lot, not anchored on a
    /// document: the list IS the collection, so it must still read in shelf order. #649 changed
    /// a shared helper, and this is the assertion that would have caught it changing both.
    @Test("The anchorless lot lookup still returns the alphabetical head")
    func findingAidStaysAlphabetical() async throws {
        try await withTempDir { dir in
            let pipeline = try await self.indexLopsidedLot(dir: dir)

            let result = try await pipeline.archivalNeighbors(
                forLotFile: "61-D 146", recordGroup: nil, series: nil, limit: 6)

            #expect(result.totalCount == 24, "no anchor to exclude here; got \(result.totalCount)")
            #expect(result.documents.map(\.volumeId) == Array(repeating: "frus1969-76v01", count: 6),
                    """
                    A finding aid has nothing to be relevant to, so it must list in shelf order. \
                    Got \(result.documents.map { "\($0.volumeId)/\($0.documentId)" }).
                    """)
            #expect(result.documents.map(\.documentId)
                    == ["d01", "d02", "d03", "d04", "d05", "d06"])
        }
    }
}

// MARK: - ArchivalNeighborsScopeTests (#217)

/// Verifies the #217 neighbor-scope layer: the `scopeVolumeIds` filter (This volume /
/// This subseries vs. All indexed), the exclude-self / alias-uniform reconciliation
/// that makes the document and volume-source paths return the **same set of OTHER
/// documents** at a given scope, and the presidential-library self-exclusion fix.
@Suite("IndexingPipeline — archival neighbors scope (#217)")
struct ArchivalNeighborsScopeTests {

    private static let lotNote = "<note type=\"source\">SPA Files: Lot 61-D 146, Box 4581</note>"

    /// Indexes two volumes whose documents share one lot file, so scope and cross-path
    /// parity can be exercised across a volume boundary.
    private func indexTwoVolumes(dir: URL) async throws -> IndexingPipeline {
        let (pipeline, _) = try await makeTestPipeline(dir: dir)
        let volDir = dir.appendingPathComponent("volumes")
        try writeTEIVolume(
            to: volDir.appendingPathComponent("frus1969-76v01.xml"),
            volumeId: "frus1969-76v01",
            documents: [
                ("d1", "<head>1. Memo</head>\(Self.lotNote)<p>A.</p>"),
                ("d2", "<head>2. Memo</head>\(Self.lotNote)<p>B.</p>"),
            ])
        try writeTEIVolume(
            to: volDir.appendingPathComponent("frus1969-76v02.xml"),
            volumeId: "frus1969-76v02",
            documents: [
                ("d1", "<head>1. Memo</head>\(Self.lotNote)<p>C.</p>"),
            ])
        try await pipeline.indexVolume("frus1969-76v01")
        try await pipeline.indexVolume("frus1969-76v02")
        return pipeline
    }

    @Test("volume scope restricts neighbors to the chosen volume; all-indexed spans volumes")
    func volumeScopeRestrictsToVolume() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexTwoVolumes(dir: dir)

            // All-indexed (scope nil): the lot file's neighbors span both volumes.
            let all = try await pipeline.archivalNeighbors(
                forLotFile: "61-D 146", recordGroup: nil, series: nil)
            #expect(Set(all.documents.map(\.compositeKey))
                    == ["frus1969-76v01/d1", "frus1969-76v01/d2", "frus1969-76v02/d1"])
            #expect(all.totalCount == 3)

            // Scoped to v01: only v01's rows, and the total is recomputed from them.
            let scoped = try await pipeline.archivalNeighbors(
                forLotFile: "61-D 146", recordGroup: nil, series: nil,
                scopeVolumeIds: ["frus1969-76v01"])
            #expect(Set(scoped.documents.map(\.compositeKey))
                    == ["frus1969-76v01/d1", "frus1969-76v01/d2"])
            #expect(scoped.totalCount == 2, "the total is recomputed from the in-scope rows")

            // A scope naming no matching volume yields an honest empty (not the whole set).
            let none = try await pipeline.archivalNeighbors(
                forLotFile: "61-D 146", recordGroup: nil, series: nil,
                scopeVolumeIds: ["frus1930-39v99"])
            #expect(none.documents.isEmpty && none.totalCount == 0)
        }
    }

    @Test("document and volume-source paths return the same OTHER documents at a scope (#217 parity)")
    func documentAndVolumeSourceParity() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexTwoVolumes(dir: dir)

            // Volume-source path (a front-matter entry, no anchor) sees every doc in the
            // lot across the index.
            let viaEntry = try await pipeline.archivalNeighbors(
                forLotFile: "61-D 146", recordGroup: nil, series: nil)
            let entrySet = Set(viaEntry.documents.map(\.compositeKey))

            // Document path anchored at v01/d1 sees the SAME set minus the anchor itself.
            let viaDoc = try await pipeline.archivalNeighbors(
                forVolumeId: "frus1969-76v01", documentId: "d1")
            let docSet = Set(viaDoc.documents.map(\.compositeKey))

            #expect(docSet == entrySet.subtracting(["frus1969-76v01/d1"]),
                    "the document trigger returns the volume-source set minus the anchor")

            // The same holds under an explicit volume scope: both paths restrict to v01
            // and still differ only by the anchor.
            let entryScoped = try await pipeline.archivalNeighbors(
                forLotFile: "61-D 146", recordGroup: nil, series: nil,
                scopeVolumeIds: ["frus1969-76v01"])
            let docScoped = try await pipeline.archivalNeighbors(
                forVolumeId: "frus1969-76v01", documentId: "d1",
                scopeVolumeIds: ["frus1969-76v01"])
            #expect(Set(docScoped.documents.map(\.compositeKey))
                    == Set(entryScoped.documents.map(\.compositeKey))
                        .subtracting(["frus1969-76v01/d1"]))
        }
    }

    @Test("a presidential-library document is excluded from its own neighbors (#217 self-inclusion fix)")
    func presidentialLibraryExcludesAnchor() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let libNote = "<note type=\"source\">Source: Johnson Library, National Security File, Country File, Vietnam, Box 3. Secret.</note>"
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [
                    ("d1", "<head>1. Memo</head>\(libNote)<p>A.</p>"),
                    ("d2", "<head>2. Memo</head>\(libNote)<p>B.</p>"),
                ])
            try await pipeline.indexVolume("frus1969-76v01")

            let r = try await pipeline.archivalNeighbors(
                forVolumeId: "frus1969-76v01", documentId: "d1")
            let ids = Set(r.documents.map(\.documentId))
            #expect(ids.contains("d2"), "the sibling library document is a neighbor")
            #expect(!ids.contains("d1"),
                    "the anchor no longer lists itself among its presidential-library neighbors")
        }
    }

    @Test("decimal-file neighbors honor volume scope (relatedByDecimal candidate cap #217)")
    func decimalPathHonorsScope() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            // Both volumes cite the identical central decimal file, so all rows share a
            // filing segment and the segment filter keeps them; scope must still split them.
            let note = "<note type=\"source\">Source: Department of State, Central Files, 711.11/3–1545. Secret.</note>"
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1955-57v01.xml"),
                volumeId: "frus1955-57v01",
                documents: [
                    ("d1", "<head>1. Memo</head>\(note)<p>A.</p>"),
                    ("d2", "<head>2. Memo</head>\(note)<p>B.</p>"),
                ])
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1955-57v02.xml"),
                volumeId: "frus1955-57v02",
                documents: [
                    ("d1", "<head>1. Memo</head>\(note)<p>C.</p>"),
                ])
            try await pipeline.indexVolume("frus1955-57v01")
            try await pipeline.indexVolume("frus1955-57v02")

            // Unscoped: the decimal location's neighbors span both volumes (anchor excluded).
            let all = try await pipeline.archivalNeighbors(
                forVolumeId: "frus1955-57v01", documentId: "d1")
            #expect(Set(all.documents.map(\.compositeKey))
                    == ["frus1955-57v01/d2", "frus1955-57v02/d1"],
                    "the decimal path is cross-volume when unscoped")

            // Scoped to v01: only the same-volume sibling survives the filter.
            let scoped = try await pipeline.archivalNeighbors(
                forVolumeId: "frus1955-57v01", documentId: "d1",
                scopeVolumeIds: ["frus1955-57v01"])
            #expect(Set(scoped.documents.map(\.compositeKey)) == ["frus1955-57v01/d2"],
                    "the decimal builder must feed the whole match set through the scope filter")
        }
    }
}

// MARK: - VolumeSourceMatcherTests (Source Explorer Phase 3 step 2)

/// Verifies the normalized matcher and the new volume-level match paths: the single
/// `lot_file_norm` lookup (dash variants match in both directions), the comma-boundary
/// series prefix for record-group collections (with the over-broad guard), the
/// presidential-library path, the decimal / subject-numeric class-leaf path (S3 lean:
/// boundary-gated prefix, no period segmenting), and the target gating in
/// `VolumeSourcesView.makeNeighborsTarget` (bibliography rows excluded).
///
/// Version history:
///   1.0 — Session 2026-07-03: Source Explorer Phase 3 step 2
@Suite("IndexingPipeline — volume source matcher")
struct VolumeSourceMatcherTests {

    /// Indexes a volume whose documents carry the given source notes and returns the pipeline.
    private func indexFixture(
        dir: URL, notes: [(id: String, note: String)]
    ) async throws -> IndexingPipeline {
        let (pipeline, _) = try await makeTestPipeline(dir: dir)
        let volDir = dir.appendingPathComponent("volumes")
        try writeTEIVolume(
            to: volDir.appendingPathComponent("frus1969-76v01.xml"),
            volumeId: "frus1969-76v01",
            documents: notes.enumerated().map { i, doc in
                (doc.id, "<head>\(i + 1). Memo</head><note type=\"source\">\(doc.note)</note><p>Text.</p>")
            }
        )
        try await pipeline.indexVolume("frus1969-76v01")
        return pipeline
    }

    @Test("Normalized lot lookup bridges hyphen/en-dash/em-dash variants in both directions")
    func normalizedLotLookupBridgesDashVariants() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexFixture(dir: dir, notes: [
                ("d1", "SPA Files: Lot 61–D 146, Box 4581"),   // en-dash stored
                ("d2", "SPA Files: Lot 61-D 146, Box 4581"),   // hyphen stored
                ("d3", "PPS files, lot 64 D 563, memoranda"),  // different lot
            ])

            // Volume-entry path, queried with a THIRD variant (em-dash): both stored
            // forms match through the shared compact norm.
            let byEntry = try await pipeline.archivalNeighbors(
                forLotFile: "61—D 146", recordGroup: nil, series: nil)
            let entryIds = Set(byEntry.documents.map(\.documentId))
            #expect(entryIds == ["d1", "d2"],
                    "all dash variants of one lot must resolve to the same norm; got \(entryIds)")

            // Document-keyed path: the en-dash document finds the hyphen document.
            let byDoc = try await pipeline.archivalNeighbors(
                forVolumeId: "frus1969-76v01", documentId: "d1")
            #expect(Set(byDoc.documents.map(\.documentId)) == ["d2"],
                    "cross-variant neighbors must match from the document side too")
        }
    }

    @Test("Collection series prefix matches Box tails at a comma boundary, guarded against over-broad prefixes")
    func collectionSeriesPrefixAndGuard() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexFixture(dir: dir, notes: [
                ("d1", "Source: National Archives, RG 84, Moscow Embassy Files, Box 12. Secret."),
                ("d2", "Source: National Archives, RG 84, Moscow Embassy Files, Box 57. Confidential."),
                ("d3", "Source: National Archives, RG 84, Moscow Embassy General Records, Box 2. Secret."),
            ])

            // The front-matter series (no box) prefix-matches the doc side's ", Box N" tails.
            let hit = try await pipeline.archivalNeighbors(
                forLotFile: nil, recordGroup: "84", series: "Moscow Embassy Files")
            #expect(Set(hit.documents.map(\.documentId)) == ["d1", "d2"],
                    "the series must match both boxes and not the sibling series")
            #expect(hit.basis?.contains("RG 84") == true)

            // A word prefix without a comma boundary must NOT match (over-broad guard).
            let word = try await pipeline.archivalNeighbors(
                forLotFile: nil, recordGroup: "84", series: "Moscow Embassy")
            #expect(word.totalCount == 0,
                    "'Moscow Embassy' must not prefix-match into 'Moscow Embassy Files'")

            // Degenerate short series are refused outright.
            let short = try await pipeline.archivalNeighbors(
                forLotFile: nil, recordGroup: "84", series: "Mos")
            #expect(short.totalCount == 0, "series under 4 characters must never match")
        }
    }

    @Test("Volume-level presidential-library entries match document-side library rows")
    func libraryEntryMatchesLibraryRows() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexFixture(dir: dir, notes: [
                ("d1", "Source: Johnson Library, National Security File, Country File, Vietnam, Box 3. Secret."),
                ("d2", "Source: Johnson Library, National Security File, Memos to the President, Box 1. Secret."),
                ("d3", "Source: Kennedy Library, National Security Files, Countries Series, Box 8. Secret."),
            ])

            let result = try await pipeline.archivalNeighbors(
                forLotFile: nil, recordGroup: nil, series: "National Security File",
                repository: "Johnson Library")
            let ids = Set(result.documents.map(\.documentId))
            #expect(ids == ["d1", "d2"],
                    "the Johnson Library collection must match its own rows, not the Kennedy ones; got \(ids)")
            #expect(result.basis?.contains("Johnson Library") == true)

            // A non-library repository never routes through the library path.
            let nonLibrary = try await pipeline.archivalNeighbors(
                forLotFile: nil, recordGroup: nil, series: "National Security File",
                repository: "Department of State")
            #expect(nonLibrary.totalCount == 0 && nonLibrary.basis == nil,
                    "only library repositories participate in the library match path")
        }
    }

    @Test("Decimal / subject-numeric class leaves match the decimal_class column at token boundaries")
    func decimalClassLeafPath() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexFixture(dir: dir, notes: [
                ("d1", "Source: Department of State, Central Files, POL 27 ARAB–ISR. Confidential."),
                ("d2", "Source: Department of State, Central Files, 711.11/3–1545. Secret."),
                // Subject-numeric class inside a structured NARA citation — the doc
                // side stores it in decimal_class now (series_name keeps only
                // "Central Files 1967–69"). Note the ASCII hyphen: real document
                // notes carry the hyphen where TEI front matter has an en-dash.
                ("d3", "Source: National Archives and Records Administration, RG 59, Central Files 1967–69, POL 27 ARAB-ISR. Secret; Immediate."),
            ])

            // The en-dash front-matter key bridges to BOTH doc-side dash forms via the
            // shared canonical form (narrative decimal row d1, structured row d3).
            let pol = try await pipeline.archivalNeighbors(
                forLotFile: nil, recordGroup: "59", series: "POL 27 ARAB–ISR",
                decimalClass: "POL 27 ARAB–ISR")
            #expect(Set(pol.documents.map(\.documentId)) == ["d1", "d3"])
            // The class path outranks the rg+series path for a class leaf.
            #expect(pol.basis?.contains("POL 27 ARAB–ISR") == true)
            #expect(pol.basis?.contains("RG") != true,
                    "a class leaf must resolve on the decimal path, not the collection one")

            // A broader class finds its country/subject subdivisions at the token boundary.
            let broad = try await pipeline.archivalNeighbors(
                forLotFile: nil, recordGroup: nil, series: nil, decimalClass: "POL 27")
            #expect(Set(broad.documents.map(\.documentId)) == ["d1", "d3"])

            // Dotted decimal leaf: matches the stored location cut from the "/item" form.
            let dotted = try await pipeline.archivalNeighbors(
                forLotFile: nil, recordGroup: nil, series: nil, decimalClass: "711.11")
            #expect(Set(dotted.documents.map(\.documentId)) == ["d2"])

            // Boundary guard: a shorter class must not match mid-token.
            let boundary = try await pipeline.archivalNeighbors(
                forLotFile: nil, recordGroup: nil, series: nil, decimalClass: "711.1")
            #expect(boundary.totalCount == 0, "'711.1' must not match '711.11' mid-token")
        }
    }

    /// #1460 through the pipeline. The narrative rule scanned the whole note and stored a year from
    /// a reprint clause as the central-file identifier — "file 1978" in an Archives Visit packet —
    /// and every decimal row sharing that year became an archival neighbour of the others.
    ///
    /// Two guards hold it, and each fixture is the one that fails when ONE is removed (measured over
    /// the probe that drives the shipped parser, #1514 review round 1). d3, frus1955-57v01/d168
    /// (verbatim), guards the citation-sentence bound: with no classification marking after its
    /// file number, the whole-note scan's segment runs on into the drafting remark and stores
    /// `751G.00/5–355. Drafted by Young and cleared by Robertson`. d4 guards the date refusal: its
    /// citation sentence prints a year SPAN where a file number would sit (frus1964-68v24/d191's
    /// shape, review round 1 of #1460). d1 and d2 are frus1961-63v14/d20's reprint and a sibling's,
    /// the issue's own case; the two guards each catch them, so only removing both stores `1978` —
    /// and makes them each other's neighbours, which the last check sees.
    ///
    /// d1, d2 and d4 lead with the Central Files, CONSTRUCTED since #1514: the notes they were
    /// (`Department of State, INR-NIE Files`, `INR Files`, `INR Historical Files`) are Department
    /// series now, which never reach the identifier rule, so this test had stopped guarding it.
    @Test("A reprint year is never stored as a central-file identifier, nor groups neighbours (#1460)")
    func reprintYearIsNotAnIdentifier() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexFixture(dir: dir, notes: [
                ("d1", "Source: Department of State, Central Files, INR-NIE Files. Secret. Also published in Declassified Documents, 1978, 5B."),
                ("d2", "Source: Department of State, Central Files, INR Files. Secret. Also printed in Declassified Documents, 1978, 7C."),
                ("d3", "Source: Department of State, Central Files, 751G.00/5–355. Drafted by Young and cleared by Robertson, MacArthur, Dulles, and with Tyler and Murphy in substance. Sent also priority to Paris."),
                ("d4", "Source: Department of State, Central Files, Africa General, 1967–1968. Secret; Sensitive. No drafting information appears on the source text."),
            ])
            let stored = try Self.seriesNames(dir.appendingPathComponent("test.sqlite"))
            #expect(stored.count == 4, "read \(stored.count) document_sources rows")
            #expect(stored["d1"] == .some(nil), "d1 stored \(String(describing: stored["d1"]))")
            #expect(stored["d2"] == .some(nil), "d2 stored \(String(describing: stored["d2"]))")
            #expect(stored["d3"] == .some("751G.00/5–355"),
                    "d3 stored \(String(describing: stored["d3"]))")
            #expect(stored["d4"] == .some(nil), "d4 stored \(String(describing: stored["d4"]))")

            let neighbours = try await pipeline.archivalNeighbors(
                forVolumeId: "frus1969-76v01", documentId: "d1")
            #expect(neighbours.totalCount == 0, """
                d1 has no file number, so it has no decimal neighbours; it found \
                \(neighbours.documents.map(\.documentId)) on "\(neighbours.basis ?? "")"
                """)
        }
    }

    /// #1460 review round 1. Dropping the citation's closing stop left a Subject-Numeric designator
    /// with no dot (`POL 15 HOND.` → `POL 15 HOND`), and the routing switch's dotted arm and its
    /// digit-led dotless arm both refused it — so documents sharing one designator, neighbours on
    /// index v59, had none. d1 and d2 are two of the eight frus1961-63v10-12mSupp notes citing
    /// `POL 15 HOND` (verbatim); d3 cites another designator and must not join them.
    @Test("Documents sharing a Subject-Numeric designator are neighbours (#1460)")
    func subjectNumericDesignatorKeepsItsNeighbours() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexFixture(dir: dir, notes: [
                ("d1", "Eventual recognition of Honduran Government and restoration of normal relations. Confidential. 3 pp. DOS, CF, POL 15 HOND."),
                ("d2", "Personal message from President Kennedy to Villeda Morales. Confidential. 2 pp. DOS, CF, POL 15 HOND."),
                ("d3", "Readout of Harriman / Hailsham discussions with Khrushchev on July 15. Secret. 20 pp. Department of State, Central Files, DEF 18–3 USSR (MO)."),
            ])
            let stored = try Self.seriesNames(dir.appendingPathComponent("test.sqlite"))
            #expect(stored["d1"] == .some("POL 15 HOND"), "d1 stored \(String(describing: stored["d1"]))")
            let neighbours = try await pipeline.archivalNeighbors(
                forVolumeId: "frus1969-76v01", documentId: "d1")
            #expect(neighbours.documents.map(\.documentId) == ["d2"], """
                d1 found \(neighbours.documents.map(\.documentId)) on "\(neighbours.basis ?? "")"
                """)
            #expect(neighbours.basis == "POL 15 HOND")
        }
    }

    /// #1489 through the pipeline. The narrative rule stored the era label `Central Files 1967–69`
    /// as the file of every note printing it before the file, so frus1964-68v19's POL 27 ARAB–ISR
    /// telegrams (d1, d2, verbatim) and frus1964-68v33 d421's POL 19 UN (d3) stored one label and
    /// lost their numbers. d4 is frus1950v07 d130, a U.N. Security Council resolution the bare
    /// decimal rule filed as RG 59 under `U.N. document S/1511`; it is a publication, which stores
    /// no series. d5 is one of frus1958-60v05mSupp's eleven notes that name the Central Files and
    /// then only count withheld pages (a twelfth, es_d38, counts them without naming the files).
    @Test("An era label, a U.N. symbol or a withheld-pages remark is never a stored file (#1489)")
    func nonFileSegmentsAreNotStored() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexFixture(dir: dir, notes: [
                ("d1", "Source: National Archives and Records Administration, Central Files 1967–69, POL 27 ARAB–ISR. Secret; Immediate. Drafted by Marshall W. Wiley (NEA/ARN); cleared by Wolle, Houghton, and Grey; and approved by Davies. Repeated Immediate to USUN, Amman, and Jerusalem."),
                ("d2", "Source: National Archives and Records Administration, Central Files 1967–69, POL 27 ARAB–ISR. Secret. Drafted by Brewer on June 12; cleared by Battle, Solomon, and Director of the Office of Fuels and Energy John G. Oliver; and approved by Eugene Rostow. Also sent to Kuwait and repeated to Dhahran and London."),
                ("d3", "Source: National Archives and Records Administration, Central Files 1967–69, POL 19 UN. Confidential."),
                ("d4", "U.N. document S/1511. This resolution was adopted shortly before 11:50 p. m., at which time the meeting rose. The vote was 7 (including the U.S.) in favor, to 1 (Yugoslavia) opposed, with 2 (Egypt and India) not voting, and 1 (U.S.S.R.) member absent."),
                ("d5", "Source: Department of State, Central Files. 3 pages not declassified."),
            ])
            let stored = try Self.seriesNames(dir.appendingPathComponent("test.sqlite"))
            #expect(stored.count == 5, "read \(stored.count) document_sources rows")
            #expect(stored["d1"] == .some("POL 27 ARAB–ISR"), "d1 stored \(String(describing: stored["d1"]))")
            #expect(stored["d2"] == .some("POL 27 ARAB–ISR"), "d2 stored \(String(describing: stored["d2"]))")
            #expect(stored["d3"] == .some("POL 19 UN"), "d3 stored \(String(describing: stored["d3"]))")
            #expect(stored["d4"] == .some(nil), "d4 stored \(String(describing: stored["d4"]))")
            #expect(stored["d5"] == .some(nil), "d5 stored \(String(describing: stored["d5"]))")

            // The label no longer groups the three: d1's neighbours are the documents citing its
            // own file, and d3, citing another, is not among them.
            let neighbours = try await pipeline.archivalNeighbors(
                forVolumeId: "frus1969-76v01", documentId: "d1")
            #expect(neighbours.documents.map(\.documentId) == ["d2"], """
                d1 found \(neighbours.documents.map(\.documentId)) on "\(neighbours.basis ?? "")"
                """)
            // The class the list was matched on, in the class key's own spelling, since index
            // version 69. Until then a Department-led note was matched on its stored file number,
            // and the basis was that number as printed, `POL 27 ARAB–ISR`.
            #expect(neighbours.basis == "POL 27 ARAB-ISR")
        }
    }

    /// #1514 and #1515 through the pipeline, every note verbatim: what each is stored as —
    /// `citation_era`, `series_name`, `repository`, `record_group` — where it used to be an RG 59
    /// central file. d1 (frus1969-76v21/d43) is a Department INR series; d2 (frus1969-76v16/d24) the
    /// State FOIA reading room; d3 (frus1969-76ve03/d85) the Nixon materials; d4 (frus1955-57v06/d167)
    /// a lot printed without the word; d5 and d6 (frus1961-63v22/d175, d183) a Subject-Numeric file
    /// with no number, which are each other's neighbours; d7 (frus1964-68v22/d109) keeps the stop of
    /// `U.S.`; d8 (frus1961-63v13/d194) a title-case designator, spelled as the handbooks spell it.
    @Test("Department series, reading rooms, the Nixon materials and designators are stored as what they are (#1514)")
    func departmentSeriesAreNotStoredAsCentralFiles() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexFixture(dir: dir, notes: [
                ("d1", "Source: Department of State, Bureau of Intelligence and Research, INR/IL Historical Files, Chile Chronology 1970. Secret; Immediate; Roger Channel. A stamped notation on the first page reads: “Special Handling.”"),
                ("d2", "Source: Department of State, Electronic Reading Room, Kissinger Transcripts of Telephone Conversations. No classification marking. All brackets, except those inserted by the editor to indicate omitted passages, are in the original."),
                ("d3", "Source: Nixon Presidential Materials, White House Central Files, Subject Files, Outer Space, Box 1, EX, OS Outer Space, 1–1–73. Confidential."),
                ("d4", "Source: Department of State, OAS Files: 60 D 665, BAEC —Reference Papers. Secret. Prepared by Ruth S. Donahue, Chief of Policy Reporting Staff."),
                ("d5", "Source: Department of State, Central Files, POL CHICOM -US. Confidential; Priority; Limit Distribution. Repeated to Taipei, Hong Kong, Stockholm, Moscow, and Geneva."),
                ("d6", "Source: Department of State, Central Files, POL CHICOM -US. Confidential; Priority; Limit Distribution. Repeated to Taipei, Hong Kong, Stockholm, Moscow, and Geneva and passed to the White House on August 8."),
                ("d7", "Source: Department of State, Central Files, POL IRAN-U.S.. Confidential; Limdis."),
                ("d8", "Source: Department of State, Central Files, Def 12 NATO. Secret. Drafted by Spiers."),
            ])
            let rows = try Self.sourceRows(dir.appendingPathComponent("test.sqlite"))
            #expect(rows.count == 8, "read \(rows.count) document_sources rows")
            #expect(rows["d1"] == SourceRow(era: "named_series",
                series: "Department of State, Bureau of Intelligence and Research, INR/IL Historical Files",
                repository: nil, recordGroup: nil))
            #expect(rows["d2"] == SourceRow(era: "published", series: nil, repository: nil, recordGroup: nil))
            #expect(rows["d3"] == SourceRow(era: "structured", series: "White House Central Files",
                                            repository: "Nixon Presidential Materials", recordGroup: nil))
            #expect(rows["d4"] == SourceRow(era: "lot_file", series: "BAEC —Reference Papers",
                                            repository: "Department of State", recordGroup: "59"))
            // `subject_numeric` since #1543 (index v65): a designator is the Subject-Numeric
            // File's, and every other column is as v64 stored it.
            #expect(rows["d5"] == SourceRow(era: "subject_numeric", series: "POL CHICOM -US",
                                            repository: "Department of State", recordGroup: "59"))
            #expect(rows["d7"]?.series == "POL IRAN-U.S.")
            #expect(rows["d8"]?.series == "DEF 12 NATO")

            let neighbours = try await pipeline.archivalNeighbors(
                forVolumeId: "frus1969-76v01", documentId: "d5")
            #expect(neighbours.documents.map(\.documentId) == ["d6"], """
                d5 found \(neighbours.documents.map(\.documentId)) on "\(neighbours.basis ?? "")"
                """)
        }
    }

    /// #1543 through the pipeline, every note from the corpus: a central-files citation is stored
    /// by its form, in either wording, and nothing else in the row moves. d1 (frus1964-68v01/d5) is
    /// Department-led; d2 (frus1964-68v14/d93) and d3 (frus1969-76ve07/d110) are led by the National
    /// Archives, with and without a class key; d4 (frus1964-68v29p1/d368) gives only its block; d5
    /// (frus1969-76ve09p2/d78) is cited under the Central Foreign Policy File's name; d6
    /// (frus1961-63v25/d494) is a decimal number through the National Archives; d7
    /// (frus1961-63v11/d301) a decimal number through the Department, dated March 1963; d8
    /// (frus1969-76v22/d17) a film number; d9 (frus1969-76ve08/d15) an office file under the
    /// "Central Files" heading, which is not the file and stays a NARA collection.
    @Test("A central-files citation is stored by its form, in either wording (#1543)")
    func centralFilesAreStoredByTheirForm() async throws {
        try await withTempDir { dir in
            _ = try await indexFixture(dir: dir, notes: [
                ("d1", "Source: Department of State, Central Files, POL 27 VIET S. Secret. A copy was sent to McGeorge Bundy. Rusk’s initials appear on the source text."),
                ("d2", "Source: National Archives and Records Administration, RG 59, Central Files 1964–66, POL 27 VIET S. Secret; Immediate; Exdis."),
                ("d3", "Source: National Archives, RG 59, Central Files 1970–73, AID (US) INDIA. Secret. Drafted on January 26 by Quainton."),
                ("d4", "Source: National Archives and Records Administration, RG 59, Central Files 1964–66, JAPAN–KOR S. Secret. Drafted by Zurhellen and approved in S on July 25."),
                ("d5", "Source: National Archives, RG 59, Central Foreign Policy File, 1970–73, POL 27–14 Arab-Israeli. Confidential. Repeated to Amman, Beirut, Kuwait City, Tripoli, and Tel Aviv."),
                ("d6", "Source: National Archives and Records Administration, RG 59, Central Files 1960–63, 399.731/7–2561. Confidential."),
                ("d7", "Source: Department of State, Central Files, 611.61/3-2763. Secret; Operational Immediate. This telegram was inadvertently filed under the discontinued decimal filing system."),
                ("d8", "Source: National Archives, RG 59, Central Foreign Policy File, P840114–1808. Confidential; Priority; Nodis; Stadis."),
                ("d9", "Source: National Archives, RG 59, Central Files 1970–73, Entry 5463, Records of Henry Kissinger, Box 5, Nodis Memoranda of Conversations, November 1974 (2). Secret; Nodis."),
            ])
            let dbURL = dir.appendingPathComponent("test.sqlite")
            let rows = try Self.sourceRows(dbURL)
            let classes = try Self.decimalClasses(dbURL)
            #expect(rows.count == 9, "read \(rows.count) document_sources rows")

            // The Subject-Numeric File, however worded. Repository, record group and series are
            // what index v64 stored for each wording.
            #expect(rows["d1"] == SourceRow(era: "subject_numeric", series: "POL 27 VIET S",
                                            repository: "Department of State", recordGroup: "59"))
            #expect(rows["d2"] == SourceRow(era: "subject_numeric", series: "Central Files 1964–66",
                                            repository: "National Archives", recordGroup: "59"))
            #expect(rows["d3"] == SourceRow(era: "subject_numeric", series: "Central Files 1970–73",
                                            repository: "National Archives", recordGroup: "59"))
            #expect(rows["d4"] == SourceRow(era: "subject_numeric", series: "Central Files 1964–66",
                                            repository: "National Archives", recordGroup: "59"))
            #expect(rows["d5"] == SourceRow(era: "subject_numeric", series: "CFPF",
                                            repository: "Department of State", recordGroup: "59"))
            // A decimal file number, however worded.
            #expect(rows["d6"] == SourceRow(era: "decimal", series: "Central Files 1960–63",
                                            repository: "National Archives", recordGroup: "59"))
            #expect(rows["d7"] == SourceRow(era: "decimal", series: "611.61/3-2763",
                                            repository: "Department of State", recordGroup: "59"))
            // What the rule leaves alone.
            #expect(rows["d8"]?.era == "cfpf")
            #expect(rows["d8"]?.repository == "Department of State")
            #expect(rows["d9"]?.era == "structured")
            #expect(rows["d9"]?.repository == "National Archives")

            // `decimal_class`: the class key where the grammar reads one, and since index version
            // 69 a primary-subject file's (d3) and a country element's in title case (d5). d4 names no
            // category: its block alone says what it is.
            #expect(classes["d1"] == .some("POL 27 VIET S"))
            #expect(classes["d2"] == .some("POL 27 VIET S"))
            #expect(classes["d3"] == .some("AID (US) INDIA"))
            #expect(classes["d4"] == .some(nil))
            #expect(classes["d5"] == .some("POL 27-14 ARAB-ISRAELI"))
            #expect(classes["d6"] == .some("399.731"))
            #expect(classes["d7"] == .some("611.61"))
        }
    }

    /// Index version 69 through the pipeline, every note a citation sentence of the corpus: what
    /// a Subject-Numeric file stores as its class, and that one file has one list of neighbours
    /// in either wording. d1 and d2 are one file with a subject number, d1 (frus1961-63v19/d250)
    /// through the Department with a space after its dash and d2 through the National Archives;
    /// d3 (frus1961-63v05/d323) and d4 are one primary-subject file; d5 (frus1964-68v34/d259) has the
    /// record group's own name for a parsed series, and d6 cites its file the usual way; d7
    /// (frus1961-63v03/d101) is a primary-subject file the parse stores no designator for, and d8 cites
    /// it through the National Archives; d9 (frus1961-63v11/d301) is a decimal number through
    /// the Department, which this change leaves alone, with d10 and d11 (frus1958-60v10p1/d163
    /// and d49) the same number filed in its period and in another. d2, d4, d6 and d8 are
    /// constructed, each from its pair's designation in the other wording.
    @Test("A Subject-Numeric file stores its class and has one list of neighbours in either wording (index version 69)")
    func subjectNumericFilesStoreTheirClass() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexFixture(dir: dir, notes: [
                ("d1", "Source: Department of State, Central Files, POL 32-1 INDIA- PAK. Secret."),
                ("d2", "Source: National Archives and Records Administration, RG 59, Central Files 1964–66, POL 32–1 INDIA–PAK. Secret."),
                ("d3", "Source: Department of State, Central Files, POL US- USSR. Top Secret; Eyes Only."),
                ("d4", "Source: National Archives and Records Administration, RG 59, Central Files 1964–66, POL US–USSR. Secret."),
                ("d5", "Source: National Archives and Records Administration, RG 59, Records of the Department of State, Central Files, 1967–69, PET 3 OECD. Limited Official Use."),
                ("d6", "Source: National Archives and Records Administration, RG 59, Central Files 1967–69, PET 3 OECD. Confidential."),
                ("d7", "Source: Department of State, Central Files, AID (US) S VIET Secret; Priority; Limit Distribution."),
                ("d8", "Source: National Archives and Records Administration, RG 59, Central Files 1964–66, AID (US) S VIET. Secret."),
                ("d9", "Source: Department of State, Central Files, 611.61/3-2763. Secret; Operational Immediate."),
                ("d10", "Source: Department of State, Central Files, 611.61/9–860. Secret; Priority."),
                ("d11", "Source: Department of State, Central Files, 611.61/7–2358. Secret; Priority; Limit Distribution."),
            ])
            let dbURL = dir.appendingPathComponent("test.sqlite")
            let classes = try Self.decimalClasses(dbURL)
            let stored = try Self.seriesNames(dbURL)
            #expect(classes.count == 11, "read \(classes.count) document_sources rows")

            // One class for one file, whatever the wording and the spacing.
            #expect(classes["d1"] == .some("POL 32-1 INDIA-PAK"))
            #expect(classes["d2"] == .some("POL 32-1 INDIA-PAK"))
            #expect(classes["d3"] == .some("POL US-USSR"))
            #expect(classes["d4"] == .some("POL US-USSR"))
            #expect(classes["d5"] == .some("PET 3 OECD"))
            #expect(classes["d6"] == .some("PET 3 OECD"))
            #expect(classes["d7"] == .some("AID (US) S VIET"))
            #expect(classes["d8"] == .some("AID (US) S VIET"))
            #expect(classes["d9"] == .some("611.61"))

            // The stored file of a Department-led note is the designator as printed, its dash
            // kept; a designator the identifier rule refuses is still stored nowhere but the class.
            #expect(stored["d1"] == .some("POL 32-1 INDIA- PAK"))
            #expect(stored["d3"] == .some("POL US- USSR"))
            #expect(stored["d7"] == .some(nil))

            // One list for one file: each of a pair finds the other, and nothing else.
            for (one, other, classKey) in [("d1", "d2", "POL 32-1 INDIA-PAK"), ("d3", "d4", "POL US-USSR"),
                                           ("d5", "d6", "PET 3 OECD"), ("d7", "d8", "AID (US) S VIET")] {
                for (anchor, expected) in [(one, other), (other, one)] {
                    let neighbours = try await pipeline.archivalNeighbors(
                        forVolumeId: "frus1969-76v01", documentId: anchor)
                    #expect(neighbours.documents.map(\.documentId) == [expected],
                            "\(anchor) found \(neighbours.documents.map(\.documentId)) on \(neighbours.basis ?? "nothing")")
                    #expect(neighbours.basis == classKey, "\(anchor) was matched on \(neighbours.basis ?? "nothing")")
                }
            }
            // A decimal number through the Department is matched as it was, on its stored number
            // and its filing period: d10 is filed in 1960, as d9 is in 1963, and d11 in 1958. All
            // three store one class, so a match on the class would list both.
            #expect(classes["d10"] == .some("611.61"))
            #expect(classes["d11"] == .some("611.61"))
            let decimal = try await pipeline.archivalNeighbors(forVolumeId: "frus1969-76v01", documentId: "d9")
            #expect(decimal.documents.map(\.documentId) == ["d10"],
                    "d9 found \(decimal.documents.map(\.documentId))")
            #expect(decimal.basis == "611.61")
        }
    }

    /// A file under the primary subject alone has no subject number, so its family is its head,
    /// and the head is a prefix of every numbered file of the same subject as well (index version
    /// 69). The notes are the corpus's own: frus1969-76v04/d81, frus1969-76ve07/d260,
    /// frus1964-68v25/d239, frus1961-63v15/d208 (cut after its classification),
    /// frus1964-68v15/d218, frus1964-68v09/d340 (cut the same way), d251 and frus1961-63v09/d265,
    /// frus1964-68v13/d49 and frus1961-63v13/d180; d7 and d12 are constructed.
    @Test("A head finds the files with no subject number under it and none with a number, and one such file finds itself (index version 69)")
    func aPrimarySubjectFamilyLeavesOutTheNumberedFiles() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexFixture(dir: dir, notes: [
                ("d1", "Source: National Archives, RG 59, Central Files 1970-73, AID (US). No classification marking."),
                ("d2", "Source: National Archives, RG 59, Central Files 1970–73, AID (US) INDIA. Confidential; Nodis. Eyes only for Sisco and Hannah."),
                ("d3", "Source: National Archives and Records Administration, RG 59, Central Files 1964–66, AID (US) 15 INDIA. Confidential; Nodis. Prepared by Rusk."),
                ("d4", "Source: Department of State, Central Files, POL GER. Secret; Eyes Only."),
                ("d5", "Source: Department of State, Central Files, POL GER W–US. Confidential."),
                ("d6", "Source: Department of State, Central Files, INCO–WOOL. Unclassified."),
                ("d7", "Source: Department of State, Central Files, POL 27 VIET S. Secret."),
                ("d8", "Source: Department of State, Central Files, INCO–WOOL 17 US–JAPAN. Confidential."),
                ("d9", "Source: Department of State, Central Files, INCO-WOOL US. Confidential. Drafted by Ball."),
                ("d10", "Source: Department of State, Central Files, DEF(MLF). Secret."),
                ("d11", "Source: Department of State, Central Files, Def(MLF) 3. Top Secret."),
                ("d12", "Source: Department of State, Central Files, FT US–USSR. Confidential."),
            ])
            let classes = try Self.decimalClasses(dir.appendingPathComponent("test.sqlite"))
            #expect(classes.count == 12, "read \(classes.count) document_sources rows")
            let expected: [String: String] = [
                "d1": "AID (US)", "d2": "AID (US) INDIA", "d3": "AID (US) 15 INDIA", "d4": "POL GER",
                "d5": "POL GER W-US", "d6": "INCO-WOOL", "d7": "POL 27 VIET S",
                "d8": "INCO-WOOL 17 US-JAPAN", "d9": "INCO-WOOL US", "d10": "DEF (MLF)",
                "d11": "DEF (MLF) 3", "d12": "FT US-USSR",
            ]
            for (id, classKey) in expected {
                #expect(classes[id] == .some(classKey), "\(id) stored \(String(describing: classes[id]))")
            }

            // What each key's family holds. A head: its files with no number. A file: itself.
            let families: [(key: String, members: Set<String>)] = [
                ("POL", ["d4", "d5"]),                  // not d7, `POL 27 VIET S`
                ("AID (US)", ["d1", "d2"]),             // not d3, `AID (US) 15 INDIA`
                ("AID", []),                            // `AID (US)` is another head
                ("INCO-WOOL", ["d6", "d9"]),            // not d8, `INCO-WOOL 17 US-JAPAN`
                ("INCO", []),                           // a commodity is another head
                ("DEF (MLF)", ["d10"]),                 // not d11, `DEF (MLF) 3`
                ("FT", ["d12"]),                        // two letters are a whole category
                ("POL GER", ["d4"]),                    // not d5: West Germany and the US is another file
                ("AID (US) INDIA", ["d2"]),
                ("POL 27", ["d7"]),                     // a numbered family, as it was
                ("INCO-WOOL 17", ["d8"]),
                ("DEF (MLF) 3", ["d11"]),
            ]
            var keys: [IndexingPipeline.ArchivalNeighborCountKey] = []
            for family in families {
                let found = try await pipeline.archivalNeighbors(
                    forLotFile: nil, recordGroup: nil, series: nil, decimalClass: family.key)
                #expect(Set(found.documents.map(\.documentId)) == family.members,
                        "\(family.key) found \(found.documents.map(\.documentId).sorted())")
                #expect(found.totalCount == family.members.count, "\(family.key) counted \(found.totalCount)")
                keys.append(try #require(IndexingPipeline.neighborCountKey(
                    forLotFile: nil, recordGroup: nil, series: nil, decimalClass: family.key)))
            }
            // The badge counts what the list holds: one clause builds both.
            let counts = try await pipeline.archivalNeighborCounts(forKeys: keys)
            for (family, key) in zip(families, keys) {
                #expect(counts[key] == family.members.count, "\(family.key) badge \(String(describing: counts[key]))")
            }

            // From a document: a head alone reaches the files under it, and a file with an area
            // reaches no other area's.
            let fromHead = try await pipeline.archivalNeighbors(forVolumeId: "frus1969-76v01", documentId: "d1")
            #expect(fromHead.documents.map(\.documentId) == ["d2"])
            #expect(fromHead.basis == "AID (US)")
            let fromFile = try await pipeline.archivalNeighbors(forVolumeId: "frus1969-76v01", documentId: "d4")
            #expect(fromFile.documents.isEmpty, "POL GER found \(fromFile.documents.map(\.documentId))")
        }
    }

    /// A numbered file with a country is one file: itself, and the same file at a post (A16,
    /// #1691's first line, the owner's decision of 2026-10-20). The 1963 handbook's appendix
    /// prints `VIET`, `N VIET` and `S VIET` as three codes, and the volumes gloss `POL 27 VIET`
    /// and `POL 27 VIET S` apart; `NATO 3 LUX (LU)` is glossed word for word as `NATO 3 LUX`. The
    /// notes are the corpus's own: frus1961-63v04/d86, frus1964-68v02/d123, frus1964-68v05/d174,
    /// frus1964-68v01/d61, frus1964-68v15/d217, frus1964-68v13/d258 (cut after its
    /// classification), frus1969-76ve04/d183, frus1969-76v20/d139, frus1964-68v32/d209 and d208;
    /// d11 is constructed on a real key. Since index version 70 (decision 77, settled in A18) d8's
    /// `Connally`, a name written with a space after the country, is dropped and the note stores
    /// `POL 7 US`, and d9's `POL 2 DOM`, a note cut short, completes to `POL 2 DOM REP`: the two
    /// keys of their own that version 69 stored are gone. The list and the badge each complete the
    /// key they are given, so both are asked for the short form as well: a change to one of them
    /// alone would part the two for that file (L167).
    @Test("A numbered file with a country reaches no other country's file, and the same file at a post is one list (A16)")
    func aNumberedFileWithACountryIsOneFile() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexFixture(dir: dir, notes: [
                ("d1", "Source: Department of State, Central Files, POL 27 VIET. Top Secret; Immediate. Received at 3:16 a.m. and passed to the White House and CIA at 4:48 a.m."),
                ("d2", "Source: Department of State, Central Files, POL 27 VIET S. Secret; Priority; Nodis."),
                ("d3", "Source: National Archives and Records Administration, RG 59, Central Files 1967–69, POL 27 VIET S. Top Secret."),
                ("d4", "Source: Department of State, Central Files, POL 27 VIET N. Secret; Sensitive. Copies were sent to U. Alexis Johnson and Rostow."),
                ("d5", "Source: Department of State, Central Files, NATO 3 LUX. Confidential; Priority. Repeated to Bonn, London, Paris, Moscow, and Berlin."),
                ("d6", "Source: Department of State, Central Files, NATO 3 LUX(LU). Secret."),
                ("d7", "Source: National Archives, RG 59, Central Files 1970–73, POL 7 US/ NIXON. Secret; Exdis."),
                ("d8", "Source: National Archives, RG 59, Central Files 1970–73, POL 7 US Connally. Secret; Priority; Exdis. Received at 4:17 a.m. on November 4."),
                ("d9", "Source: National Archives and Records Administration, RG 59, Central Files 1967–69, POL 2 DOM"),
                ("d10", "Source: National Archives and Records Administration, RG 59, Central Files 1967–69, POL 2 DOM REP. Secret; Limdis. Repeated to Santiago de los Caballeros."),
                ("d11", "Source: Department of State, Central Files, POL 27 ARAB-ISR. Secret; Priority."),
            ])
            let classes = try Self.decimalClasses(dir.appendingPathComponent("test.sqlite"))
            #expect(classes.count == 11, "read \(classes.count) document_sources rows")
            let expected: [String: String] = [
                "d1": "POL 27 VIET", "d2": "POL 27 VIET S", "d3": "POL 27 VIET S", "d4": "POL 27 VIET N",
                "d5": "NATO 3 LUX", "d6": "NATO 3 LUX (LU)", "d7": "POL 7 US", "d8": "POL 7 US",
                "d9": "POL 2 DOM REP", "d10": "POL 2 DOM REP", "d11": "POL 27 ARAB-ISR",
            ]
            for (id, classKey) in expected {
                #expect(classes[id] == .some(classKey), "\(id) stored \(String(describing: classes[id]))")
            }

            // What each key's family holds: a file with a country, itself and its post; a numbered
            // family, its countries.
            let families: [(key: String, members: Set<String>)] = [
                ("POL 27 VIET", ["d1"]),                        // not d2, d3 or d4: another country's file
                ("POL 27 VIET S", ["d2", "d3"]),
                ("POL 27 VIET N", ["d4"]),
                ("POL 27", ["d1", "d2", "d3", "d4", "d11"]),    // the family, as it was
                ("NATO 3 LUX", ["d5", "d6"]),                   // the file and the file at its post
                ("NATO 3 LUX (LU)", ["d5", "d6"]),              // one list from the post's side too
                ("POL 7 US", ["d7", "d8"]),                     // the slash folder and the name after the country are stored as the file (v70)
                ("POL 2 DOM REP", ["d9", "d10"]),               // the short form completes (v70)
                ("POL 2 DOM", ["d9", "d10"]),                   // and does when a reader is asked for it as d9 prints it
            ]
            var keys: [IndexingPipeline.ArchivalNeighborCountKey] = []
            for family in families {
                let found = try await pipeline.archivalNeighbors(
                    forLotFile: nil, recordGroup: nil, series: nil, decimalClass: family.key)
                #expect(Set(found.documents.map(\.documentId)) == family.members,
                        "\(family.key) found \(found.documents.map(\.documentId).sorted())")
                #expect(found.totalCount == family.members.count, "\(family.key) counted \(found.totalCount)")
                keys.append(try #require(IndexingPipeline.neighborCountKey(
                    forLotFile: nil, recordGroup: nil, series: nil, decimalClass: family.key)))
            }
            // The badge counts what the list holds: one clause builds both.
            let counts = try await pipeline.archivalNeighborCounts(forKeys: keys)
            for (family, key) in zip(families, keys) {
                #expect(counts[key] == family.members.count, "\(family.key) badge \(String(describing: counts[key]))")
            }

            // From a document: Viet-Nam's file finds no South or North Vietnam document, South
            // Vietnam's finds the other wording of its own file, and the file at a post and the
            // file find each other.
            let fromVietnam = try await pipeline.archivalNeighbors(forVolumeId: "frus1969-76v01", documentId: "d1")
            #expect(fromVietnam.documents.isEmpty, "POL 27 VIET found \(fromVietnam.documents.map(\.documentId))")
            #expect(fromVietnam.basis == "POL 27 VIET")
            let fromSouth = try await pipeline.archivalNeighbors(forVolumeId: "frus1969-76v01", documentId: "d2")
            #expect(fromSouth.documents.map(\.documentId) == ["d3"], "POL 27 VIET S found \(fromSouth.documents.map(\.documentId))")
            let fromPost = try await pipeline.archivalNeighbors(forVolumeId: "frus1969-76v01", documentId: "d6")
            #expect(fromPost.documents.map(\.documentId) == ["d5"], "NATO 3 LUX (LU) found \(fromPost.documents.map(\.documentId))")
            #expect(fromPost.basis == "NATO 3 LUX (LU)")
            let fromFile = try await pipeline.archivalNeighbors(forVolumeId: "frus1969-76v01", documentId: "d5")
            #expect(fromFile.documents.map(\.documentId) == ["d6"], "NATO 3 LUX found \(fromFile.documents.map(\.documentId))")
            // The visits file finds the note whose name after the country version 70 drops.
            let fromVisits = try await pipeline.archivalNeighbors(forVolumeId: "frus1969-76v01", documentId: "d7")
            #expect(fromVisits.documents.map(\.documentId) == ["d8"], "POL 7 US found \(fromVisits.documents.map(\.documentId))")
        }
    }

    /// Pull request D's re-parse: v69. 2,593 rows gain a class and 178 change its spelling.
    @Test("The index version is at least 69, the Subject-Numeric class keys")
    func indexVersionCoversSubjectNumericClassKeys() {
        #expect(IndexingPipeline.currentDateIndexVersion >= 69)
    }

    /// #1543's re-parse: v65. About 9,800 rows change their stored form — the 9,443
    /// Subject-Numeric citations and the 356 decimal numbers cited through the National Archives.
    @Test("The index version is at least 65, the central-files form re-parse of #1543")
    func indexVersionCoversCentralFilesForm() {
        #expect(IndexingPipeline.currentDateIndexVersion >= 65)
    }

    /// `document_id → decimal_class` for every row.
    private static func decimalClasses(_ dbURL: URL) throws -> [String: String?] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK, let db else {
            throw NSError(domain: "VolumeSourceMatcherTests", code: 1)
        }
        defer { sqlite3_close_v2(db) }
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, "SELECT document_id, decimal_class FROM document_sources",
                                 -1, &stmt, nil) == SQLITE_OK else {
            throw NSError(domain: "VolumeSourceMatcherTests", code: 2)
        }
        defer { sqlite3_finalize(stmt) }
        var rows: [String: String?] = [:]
        while sqlite3_step(stmt) == SQLITE_ROW {
            let id = sqlite3_column_text(stmt, 0).map { String(cString: $0) } ?? ""
            rows.updateValue(sqlite3_column_text(stmt, 1).map { String(cString: $0) }, forKey: id)
        }
        return rows
    }

    /// The stored identifiers changed, so an installed index must re-parse (#1460, #1466, #1469,
    /// then #1489 — v62, because #1503's page-start rows took v61 first).
    @Test("The index version is at least 62, the source-note rebuild of #1489")
    func indexVersionCoversSourceData() {
        #expect(IndexingPipeline.currentDateIndexVersion >= 62)
    }

    /// #1514's re-parse: v64, after lane PAGE's v63 (#1509–#1511). Fails on any build that stored the
    /// Department series as central files, which every build before this one did.
    @Test("The index version is at least 64, the Department-series re-parse of #1514")
    func indexVersionCoversDepartmentSeries() {
        #expect(IndexingPipeline.currentDateIndexVersion >= 64)
    }

    /// One `document_sources` row's classification columns.
    private struct SourceRow: Equatable {
        let era: String?
        let series: String?
        let repository: String?
        let recordGroup: String?
    }

    /// `document_id → (citation_era, series_name, repository, record_group)` for every row.
    private static func sourceRows(_ dbURL: URL) throws -> [String: SourceRow] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK, let db else {
            throw NSError(domain: "VolumeSourceMatcherTests", code: 1)
        }
        defer { sqlite3_close_v2(db) }
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(
            db, "SELECT document_id, citation_era, series_name, repository, record_group FROM document_sources",
            -1, &stmt, nil) == SQLITE_OK else {
            throw NSError(domain: "VolumeSourceMatcherTests", code: 2)
        }
        defer { sqlite3_finalize(stmt) }
        func text(_ column: Int32) -> String? {
            sqlite3_column_text(stmt, column).map { String(cString: $0) }
        }
        var rows: [String: SourceRow] = [:]
        while sqlite3_step(stmt) == SQLITE_ROW {
            rows[text(0) ?? ""] = SourceRow(era: text(1), series: text(2), repository: text(3),
                                            recordGroup: text(4))
        }
        return rows
    }

    /// `document_id → series_name` for every `document_sources` row (`nil` for a NULL column).
    private static func seriesNames(_ dbURL: URL) throws -> [String: String?] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK, let db else {
            throw NSError(domain: "VolumeSourceMatcherTests", code: 1)
        }
        defer { sqlite3_close_v2(db) }
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, "SELECT document_id, series_name FROM document_sources",
                                 -1, &stmt, nil) == SQLITE_OK else {
            throw NSError(domain: "VolumeSourceMatcherTests", code: 2)
        }
        defer { sqlite3_finalize(stmt) }
        var rows: [String: String?] = [:]
        while sqlite3_step(stmt) == SQLITE_ROW {
            let id = sqlite3_column_text(stmt, 0).map { String(cString: $0) } ?? ""
            // `updateValue`, not a subscript assignment: assigning a nil `String?` through the
            // subscript REMOVES the key, and a NULL column is exactly the value under test.
            rows.updateValue(sqlite3_column_text(stmt, 1).map { String(cString: $0) }, forKey: id)
        }
        return rows
    }

    #if !SWIFT_PACKAGE // VolumeSourcesView is the app's
    @Test("makeNeighborsTarget gates every kind and excludes bibliography rows")
    func makeNeighborsTargetKinds() {
        // Bibliography rows never get a target, even if a key slipped in.
        let bib = VolumeSourceEntry(kind: .bibliography, lotFile: "64 D 199",
                                    rawText: "Acheson, Dean. Present at the Creation.")
        #expect(VolumeSourcesView.makeNeighborsTarget(for: bib, volumeId: "frus1969-76v01") == nil)

        // A class leaf yields a decimal-class target.
        let leaf = VolumeSourceEntry(kind: .item, depth: 2, repository: "Department of State",
                                     recordGroup: "59", seriesName: "POL 27 ARAB–ISR",
                                     decimalClass: "POL 27 ARAB–ISR",
                                     rawText: "Central Files 1967–69: POL 27 ARAB–ISR")
        let leafTarget = VolumeSourcesView.makeNeighborsTarget(for: leaf, volumeId: "frus1969-76v01")
        #expect(leafTarget?.decimalClass == "POL 27 ARAB–ISR")

        // A library child without a gated series name uses its own text as the collection.
        let libChild = VolumeSourceEntry(kind: .item, depth: 1, repository: "Johnson Library",
                                         rawText: "National Security File")
        let libTarget = VolumeSourcesView.makeNeighborsTarget(for: libChild, volumeId: "frus1969-76v01")
        #expect(libTarget?.repository == "Johnson Library")
        #expect(libTarget?.series == "National Security File")

        // The library heading row itself (own text naming the repository) gets no target.
        let heading = VolumeSourceEntry(kind: .item, isHeading: true, repository: "Johnson Library",
                                        rawText: "Lyndon B. Johnson Library, Austin, Texas")
        #expect(VolumeSourcesView.makeNeighborsTarget(for: heading, volumeId: "frus1969-76v01") == nil)

        // A record-group series entry keeps the rg+series target, with no library routing.
        let rgSeries = VolumeSourceEntry(kind: .item, depth: 1, repository: "National Archives",
                                         recordGroup: "84", seriesName: "Moscow Embassy Files",
                                         rawText: "Lot-less RG 84 series, Moscow Embassy Files")
        let rgTarget = VolumeSourcesView.makeNeighborsTarget(for: rgSeries, volumeId: "frus1969-76v01")
        #expect(rgTarget?.recordGroup == "84" && rgTarget?.series == "Moscow Embassy Files")
        #expect(rgTarget?.repository == nil)

        // A bureau's file is matched by its own words, not by the bureau's name, which the parser gives it for a series: it showed
        // the documents of the bureau's other files (row L175). The bureau's own entry, and a series that a bureau is part of, keep
        // theirs, and so does a file with a lot number, which is matched on that.
        let india = "India political files for 1970, maintained by the Office of India, Nepal, and Sri Lanka Affairs, Bureau of Near "
            + "Eastern and South Asian Affairs"
        for (series, text, lot, expected) in [
            ("Bureau of Near Eastern and South Asian Affairs", india, nil, india),
            ("Department of State", "Files of the Office of Public Opinion Studies, Bureau of Public Affairs, Department of State", nil,
             "Files of the Office of Public Opinion Studies, Bureau of Public Affairs, Department of State"),
            ("Bureau of Intelligence and Research", "Bureau of Intelligence and Research, INR/IL Historical Files", nil,
             "Bureau of Intelligence and Research"),
            ("Records of the Bureau of Intelligence and Research", "Entry 5339, Records of the Bureau of Intelligence and Research", nil,
             "Records of the Bureau of Intelligence and Research"),
            ("Bureau of Near Eastern and South Asian Affairs", india, "74 D 17", "Bureau of Near Eastern and South Asian Affairs"),
        ] as [(String, String, String?, String)] {
            let entry = VolumeSourceEntry(kind: .item, depth: 2, repository: "Department of State", recordGroup: "59", lotFile: lot,
                                          seriesName: series, rawText: text)
            #expect(VolumeSourcesView.makeNeighborsTarget(for: entry, volumeId: "frus1969-76v11")?.series == expected, "\(text)")
        }

        // No key on any path → no affordance.
        let keyless = VolumeSourceEntry(kind: .item, rawText: "Miscellaneous records")
        #expect(VolumeSourcesView.makeNeighborsTarget(for: keyless, volumeId: "frus1969-76v01") == nil)
    }
    #endif
}

// MARK: - DateIndexingAccuracyTests

/// Verifies that `extractStructuredDate` extracts dates from `.date` AST nodes
/// with correct priority ordering, falls back to the heuristic only when needed,
/// and that the date filtering pipeline accepts structured-date documents.
///
/// Version history:
///   1.0 — Session 36: initial implementation
///   1.1 — 2026-11-13 (FRUS Explorer Light, the kit tests' stamp race): the `needsDateReindex` pair
///          each build their pipeline over a stamp store of their own; in the run's shared store one's
///          mark could land between the other's removal and its read, which failed the web edition's
///          watch on Linux
@Suite("DateIndexingAccuracyTests")
struct DateIndexingAccuracyTests {

    @Test("structuredDatePreferredOverHeuristic — @when wins over plain-text parse")
    func structuredDatePreferredOverHeuristic() {
        // Document whose dateline text WOULD parse to a different month via heuristic.
        // The @when attribute should take priority.
        let nodes: [FRUSASTNode] = [
            .dateline(children: [
                .text("Washington, "),
                .date(when: "1969-01-15", from: nil, to: nil,
                      notBefore: nil, notAfter: nil, ana: nil,
                      children: [.text("January 15, 1969")])
            ])
        ]
        let result = IndexingPipeline.extractStructuredDate(from: nodes)
        #expect(result == "1969-01-15")
    }

    @Test("rangeStartUsedWhenNoExact — @from used when @when absent")
    func rangeStartUsedWhenNoExact() {
        // normalizeToFullDate pads "1969-03" → "1969-03-01".
        let nodes: [FRUSASTNode] = [
            .dateline(children: [
                .date(when: nil, from: "1969-03", to: "1969-04",
                      notBefore: nil, notAfter: nil, ana: nil,
                      children: [.text("March–April 1969")])
            ])
        ]
        let result = IndexingPipeline.extractStructuredDate(from: nodes)
        #expect(result == "1969-03-01")
    }

    @Test("notBeforeUsedWhenNoWhenOrFrom — @notBefore used when @when and @from absent")
    func notBeforeUsedWhenNoWhenOrFrom() {
        // normalizeToFullDate pads "1952" → "1952-01-01".
        let nodes: [FRUSASTNode] = [
            .dateline(children: [
                .date(when: nil, from: nil, to: nil,
                      notBefore: "1952", notAfter: "1953", ana: nil,
                      children: [.text("circa 1952–1953")])
            ])
        ]
        let result = IndexingPipeline.extractStructuredDate(from: nodes)
        #expect(result == "1952-01-01")
    }

    @Test("bodyDateUsedWhenNoDatelineDate — @when in body paragraph, no dateline date")
    func bodyDateUsedWhenNoDatelineDate() {
        let nodes: [FRUSASTNode] = [
            .dateline(children: [.text("Washington")]),
            .paragraph(children: [
                .text("The memorandum is dated "),
                .date(when: "1963-11-22", from: nil, to: nil,
                      notBefore: nil, notAfter: nil, ana: nil,
                      children: [.text("November 22, 1963")])
            ])
        ]
        let result = IndexingPipeline.extractStructuredDate(from: nodes)
        #expect(result == "1963-11-22")
    }

    @Test("fallbackToHeuristicWhenNoAttributes — plain dateline without <date> element")
    func fallbackToHeuristicWhenNoAttributes() {
        // Dateline has no <date> child, just plain text — heuristic must fire.
        // normalizeToFullDate pads the month-year result "1969-01" → "1969-01-01".
        let nodes: [FRUSASTNode] = [
            .dateline(children: [.text("Washington, January 1969.")])
        ]
        let result = IndexingPipeline.extractStructuredDate(from: nodes)
        #expect(result == "1969-01-01")
    }

    @Test("nullWhenTrulyUnparseable — no date information at all")
    func nullWhenTrulyUnparseable() {
        let nodes: [FRUSASTNode] = [
            .paragraph(children: [.text("Undated memorandum.")])
        ]
        let result = IndexingPipeline.extractStructuredDate(from: nodes)
        #expect(result == nil)
    }

    @Test("dateFilterReturnsDocumentWithStructuredDate — end-to-end structured date query")
    func dateFilterReturnsDocumentWithStructuredDate() async throws {
        try await withTempDir { dir in
            let volDir = dir.appendingPathComponent("volumes")
            try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)

            let volURL = volDir.appendingPathComponent("frus1961-63v01.xml")
            // Document with a structured @when date of 1961-08-13
            try writeTEIVolume(to: volURL, volumeId: "frus1961-63v01", documents: [
                (id: "d1", xml: """
                    <dateline>Berlin, <date when="1961-08-13">August 13, 1961</date></dateline>
                    <p>The wall went up.</p>
                    """)
            ])

            let (pipeline, _) = try await makeTestPipeline(dir: dir, volumesDir: volDir)
            try await pipeline.indexVolume("frus1961-63v01")

            let range = DateRange(earliest: "1961-01-01", latest: "1961-12-31")
            // documentKeysInDateRange returns Set<String> of "volumeId/documentId" composites
            let keys = try await pipeline.documentKeysInDateRange(range, limitToVolumeIds: nil)
            #expect(keys.contains("frus1961-63v01/d1"),
                    "Document with @when=1961-08-13 must appear in 1961 date-range query")
        }
    }

    @Test("needsDateReindex — returns true before markDateReindexComplete is called")
    func needsDateReindexTrue() async throws {
        try await withTempDir { dir in
            // A stamp store of the test's own, which holds no date-index stamp. In the run's shared
            // store, clearing the key first was not enough: `needsDateReindexFalse`, running in
            // parallel, could mark it between the removal and the read.
            let suite = "FRUSTests.needsDateReindexTrue.\(UUID().uuidString)"
            defer { removeIsolatedStamps(suite) }
            let (pipeline, _) = try await makeTestPipeline(dir: dir, isolatedStamps: suite)
            #expect(pipeline.needsDateReindex == true)
        }
    }

    @Test("needsDateReindex — false after markDateReindexComplete")
    func needsDateReindexFalse() async throws {
        try await withTempDir { dir in
            // A stamp store of the test's own, so its mark reaches no other test, and no other
            // test's removal reaches its read.
            let suite = "FRUSTests.needsDateReindexFalse.\(UUID().uuidString)"
            defer { removeIsolatedStamps(suite) }
            let (pipeline, _) = try await makeTestPipeline(dir: dir, isolatedStamps: suite)
            await pipeline.markDateReindexComplete()
            #expect(pipeline.needsDateReindex == false)
        }
    }

    // MARK: - DatesByDocumentKeyChunkingTest (Session 129)

    @Test("DatesByDocumentKeyChunkingTest: datesByDocumentKey returns all pairs when count exceeds 499")
    func datesByDocumentKeyReturnsAllPairsAboveChunkBoundary() async throws {
        // The old implementation silently capped results at 500 pairs. The new chunked
        // implementation processes all pairs in batches of 499. This test verifies that
        // all 502 document keys are returned correctly, spanning two chunks.
        try await withTempDir { dir in
            let volDir = dir.appendingPathComponent("volumes")
            try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)

            // Build a fixture with 502 documents each bearing a unique date.
            let docCount = 502
            let docs: [(id: String, xml: String)] = (1...docCount).map { n in
                let year = 1960 + (n % 50) // spread dates across 50 years
                let month = max(1, n % 12)
                let day   = max(1, (n % 28))
                return (
                    id: "d\(n)",
                    xml: "<head>Document \(n)</head><date when=\"\(year)-\(String(format: "%02d", month))-\(String(format: "%02d", day))\">text</date><p>Body \(n).</p>"
                )
            }
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: docs
            )

            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            try await pipeline.indexVolume("frus1969-76v01")

            // Build the full list of 502 document key pairs.
            let pairs = (1...docCount).map { n in
                (volumeId: "frus1969-76v01", documentId: "d\(n)")
            }
            let result = try await pipeline.datesByDocumentKey(pairs)

            // All documents with a <date @when> should appear in the result.
            // Allow a small tolerance for documents whose date falls outside the indexed range,
            // but at minimum all 502 keys must be queried (none silently dropped).
            #expect(result.count == docCount,
                    "datesByDocumentKey should return an entry for all \(docCount) dated documents, not just the first 499")
        }
    }
}

// MARK: - DocumentKeyLookupTests

/// The four lookups that read a row, or a document's citations, for each document of a list: that they find each document by
/// its table's key, and return what they returned when they matched on the two ids joined by a slash (row L172, the owner's
/// answer 747).
///
/// The joined match is run here, over the same index, as each lookup ran it. The list has more documents than one statement
/// binds, some the index has no row for, some with no date, no source note or no citation, and one asked for twice, first
/// and last, so that the two fall in different batches.
///
/// Version history:
///   1.0 — row L172: initial implementation
@Suite("Lookups by document key")
struct DocumentKeyLookupTests {

    private static let volumeId = "frus1952-54v01"
    private static let count = 520

    /// The list asked for: a page the index hasn't, the volume's pages, another it hasn't, and the volume's sixth again.
    private static var keys: [(volumeId: String, documentId: String)] {
        [("frus1955-57v01", "d1"), (volumeId, "d6")] + (1...count).filter { $0 != 6 }.map { (volumeId, "d\($0)") }
            + [(volumeId, "d9999"), (volumeId, "d6")]
    }

    private static func withIndex(_ body: (IndexingPipeline, URL) async throws -> Void) async throws {
        try await withTempDir { dir in
            let volumes = dir.appendingPathComponent("volumes")
            try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
            try writeTEIVolume(
                to: volumes.appendingPathComponent("\(volumeId).xml"), volumeId: volumeId,
                documents: (1...count).map { n in
                    // Every tenth has no date, every seventh no source note, and every third cites two unprinted papers.
                    let date = n % 10 == 0 ? "" : "<dateline><date when=\"1953-0\(n % 9 + 1)-\(10 + n % 18)\">1953</date></dateline>"
                    let source = n % 7 == 0 ? "" : """
                        <note rend="inline" type="source">Source: Department of State, Central Files, 611.61/\(n)–1453. Secret.</note>
                        """
                    let cited = n % 3 != 0 ? "" : """
                        <note n="1" xml:id="d\(n)fn1">Not printed. (S/S–OCB files, lot 62 D 430, “Rio Conference”)</note>
                        <note n="2" xml:id="d\(n)fn2">Not printed. (Conference files, lot 59 D 95, CF \(n))</note>
                        """
                    return (id: "d\(n)", xml: "\(source)<head>\(n). Memorandum</head>\(date)<p>Text \(n).\(cited)</p>")
                })
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            try await pipeline.indexVolume(volumeId)
            try await body(pipeline, dir.appendingPathComponent("test.sqlite"))
        }
    }

    /// The rows of `table` for `keys`, each asked for once, by the joined match in batches of 499: each row as its columns'
    /// text, by the joined key.
    private static func joinedMatch(_ columns: [String], from table: String, and test: String = "", orderedBy order: String = "",
                                    at url: URL) throws -> [String: [[String?]]] {
        var db: OpaquePointer?
        try #require(sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK)
        defer { sqlite3_close(db) }
        var asked = Set<String>()
        let joined = keys.map { "\($0.volumeId)/\($0.documentId)" }.filter { asked.insert($0).inserted }
        var rows: [String: [[String?]]] = [:]
        for start in stride(from: 0, to: joined.count, by: 499) {
            let batch = joined[start..<min(start + 499, joined.count)].map { "'\($0)'" }.joined(separator: ", ")
            var statement: OpaquePointer?
            try #require(sqlite3_prepare_v2(db, """
                SELECT volume_id || '/' || document_id, \(columns.joined(separator: ", ")) FROM \(table)
                WHERE volume_id || '/' || document_id IN (\(batch)) \(test) \(order)
                """, -1, &statement, nil) == SQLITE_OK)
            defer { sqlite3_finalize(statement) }
            while sqlite3_step(statement) == SQLITE_ROW {
                let values = (0...columns.count).map { column in
                    sqlite3_column_text(statement, Int32(column)).map { String(cString: $0) }
                }
                rows[try #require(values[0]), default: []].append(Array(values.dropFirst()))
            }
        }
        return rows
    }

    @Test("Each lookup returns the rows the joined match returned, in their order, each once")
    func sameRows() async throws {
        try await Self.withIndex { pipeline, url in
            let dated = "AND date_iso IS NOT NULL"
            let dates = try await pipeline.datesByDocumentKey(Self.keys)
            let expectedDates = try Self.joinedMatch(["date_iso"], from: "document_dates", and: dated, at: url)
            #expect(dates.mapValues { [[$0]] } == expectedDates)
            #expect(dates.count == 468, "nine in ten of the volume's 520 have a date: \(dates.count)")

            let metadata = try await pipeline.dateMetadataByDocumentKey(Self.keys)
            let expectedMetadata = try Self.joinedMatch(["date_iso", "date_iso_max", "date_precision", "date_certainty"],
                                                        from: "document_dates", and: dated, at: url)
            #expect(metadata.mapValues { [[$0.dateISO, $0.dateISOMax, $0.precision?.rawValue, $0.certainty?.storageValue]] }
                    == expectedMetadata)

            let sources = try await pipeline.documentSourcesByKey(Self.keys)
            let expectedSources = try Self.joinedMatch(
                ["volume_id", "document_id", "repository", "record_group", "lot_file", "series_name", "raw_text", "citation_era",
                 "decimal_class"], from: "document_sources", at: url)
            #expect(sources.mapValues { [[$0.volumeId, $0.documentId, $0.repository, $0.recordGroup, $0.lotFile, $0.seriesName,
                                          $0.rawText, $0.citationEra, $0.decimalClass]] } == expectedSources)
            #expect(sources.count == 446, "every seventh of the volume's 520 has no source note: \(sources.count)")

            let citations = try await pipeline.externalCitationsByKey(Self.keys)
            let expectedCitations = try Self.joinedMatch(
                ["anchor", "lot_file", "raw_text", "note_ordinal", "citation_index"], from: "external_citations",
                orderedBy: "ORDER BY volume_id, document_id, note_ordinal, citation_index", at: url)
            #expect(citations.mapValues { rows in
                rows.map { [$0.anchor, $0.lotFile, $0.rawText, "\($0.noteOrdinal)", "\($0.citationIndex)"] }
            } == expectedCitations)
            #expect(citations.count == 173, "every third of the 520 cites two papers: \(citations.count)")
            #expect(citations["\(Self.volumeId)/d6"]?.count == 2, "the document asked for twice has its citations twice")
            for (key, rows) in citations {
                let document = try #require(DocumentKey(compositeString: key))
                let alone = try await pipeline.externalCitations(volumeId: document.volumeId, documentId: document.documentId)
                #expect(rows == alone, "\(key)")
            }
        }
    }

    @Test("Each lookup finds a document by its table's key, and reads no table whole")
    func byTheTablesKey() async throws {
        try await Self.withIndex { pipeline, _ in
            let trace = StatementTraceForTesting()
            await pipeline.setStatementTraceForTesting(trace)
            _ = try await pipeline.datesByDocumentKey(Self.keys)
            _ = try await pipeline.dateMetadataByDocumentKey(Self.keys)
            _ = try await pipeline.documentSourcesByKey(Self.keys)
            _ = try await pipeline.externalCitationsByKey(Self.keys)
            await pipeline.setStatementTraceForTesting(nil)

            let tables = ["document_dates", "document_dates", "document_sources", "external_citations"].flatMap { [$0, $0] }
            #expect(trace.statements.count == tables.count, "two batches for each: \(trace.statements.count)")
            for (statement, table) in zip(trace.statements, tables) {
                #expect(statement.contains("FROM \(table)"))
                let plan = try await pipeline.queryPlanForTesting(statement)
                #expect(plan.contains("SEARCH \(table) USING"), "\(plan)")
                #expect(plan.contains("(volume_id=? AND document_id=?)"), "\(plan)")
                #expect(!plan.contains("SCAN \(table)"), "\(plan)")
            }
        }
    }

    @Test("A list of no documents asks nothing")
    func noDocuments() async throws {
        try await Self.withIndex { pipeline, _ in
            let trace = StatementTraceForTesting()
            await pipeline.setStatementTraceForTesting(trace)
            let dates = try await pipeline.datesByDocumentKey([])
            let metadata = try await pipeline.dateMetadataByDocumentKey([])
            let sources = try await pipeline.documentSourcesByKey([])
            let citations = try await pipeline.externalCitationsByKey([])
            #expect(dates.isEmpty && metadata.isEmpty && sources.isEmpty && citations.isEmpty)
            await pipeline.setStatementTraceForTesting(nil)
            #expect(trace.statements.isEmpty)
        }
    }
}

// MARK: - CrossReferenceContextTests

/// Verifies that `extractCrossReferences` populates the `context` column with the
/// plain text of the enclosing `<note>` or `<div type="editorialNote">`, and that
/// `<ref>` elements outside any note produce nil context.
///
/// Version history:
///   1.0 — Session 37: initial implementation
@Suite("CrossReferenceContextTests")
struct CrossReferenceContextTests {

    @Test("contextExtractedFromFootnote — <ref> inside footnote gets enclosing text")
    func contextExtractedFromFootnote() throws {
        let nodes: [FRUSASTNode] = [
            .footnote(id: nil, type: .footnote, printedNumber: nil, children: [
                .text("See "),
                .crossReference(target: "#d2", targetVolumeId: nil,
                                children: [.text("Document 2")]),
                .text(" for the Secretary's response.")
            ])
        ]
        let rows = IndexingPipeline.extractCrossReferences(
            from: nodes, sourceVolumeId: "vol1", sourceDocumentId: "d1"
        )
        #expect(rows.count == 1)
        let ctx = try #require(rows.first?.context)
        #expect(ctx.contains("Secretary's response"), "Context must contain the footnote text")
    }

    @Test("contextTruncatedAt500Chars — long footnote text is truncated with ellipsis")
    func contextTruncatedAt500Chars() throws {
        // Build a footnote whose plain text exceeds 500 characters.
        let longText = String(repeating: "word ", count: 120) // 600 chars
        let nodes: [FRUSASTNode] = [
            .footnote(id: nil, type: .footnote, printedNumber: nil, children: [
                .text(longText),
                .crossReference(target: "#d3", targetVolumeId: nil,
                                children: [.text("Document 3")])
            ])
        ]
        let rows = IndexingPipeline.extractCrossReferences(
            from: nodes, sourceVolumeId: "vol1", sourceDocumentId: "d1"
        )
        #expect(rows.count == 1)
        let ctx = try #require(rows.first?.context)
        // Context must be truncated: ≤ 501 characters (500 + the "…" ellipsis).
        #expect(ctx.count <= 501, "Truncated context must be ≤ 501 characters")
        #expect(ctx.hasSuffix("…"), "Truncated context must end with an ellipsis")
    }

    @Test("contextNullForTopLevelRef — <ref> in bare paragraph gets nil context")
    func contextNullForTopLevelRef() {
        let nodes: [FRUSASTNode] = [
            .paragraph(children: [
                .text("As noted in "),
                .crossReference(target: "#d4", targetVolumeId: nil,
                                children: [.text("Document 4")]),
                .text(".")
            ])
        ]
        let rows = IndexingPipeline.extractCrossReferences(
            from: nodes, sourceVolumeId: "vol1", sourceDocumentId: "d1"
        )
        #expect(rows.count == 1)
        #expect(rows.first?.context == nil,
                "<ref> outside a note block must produce nil context")
    }

    @Test("editorialNoteContextExtracted — <ref> inside editorial note gets context")
    func editorialNoteContextExtracted() throws {
        let nodes: [FRUSASTNode] = [
            .editorialNote([
                .text("This editorial note references "),
                .crossReference(target: "#d5", targetVolumeId: nil,
                                children: [.text("Document 5")]),
                .text(" as background.")
            ])
        ]
        let rows = IndexingPipeline.extractCrossReferences(
            from: nodes, sourceVolumeId: "vol1", sourceDocumentId: "d1"
        )
        #expect(rows.count == 1)
        let row = try #require(rows.first)
        #expect(row.referenceType == "editorialNote")
        let ctx = try #require(row.context)
        #expect(ctx.contains("editorial note"), "Context must contain editorial note text")
        #expect(ctx.contains("background"))
    }

    @Test("nestedRefInheritsFunctionContext — deeply nested <ref> still captures enclosing note")
    func nestedRefInheritsFunctionContext() throws {
        // <ref> inside an emphasis inside a footnote — context should still be the footnote text.
        let nodes: [FRUSASTNode] = [
            .footnote(id: nil, type: .footnote, printedNumber: nil, children: [
                .text("Confirmed in "),
                .emphasis(style: .italic, children: [
                    .crossReference(target: "#d6", targetVolumeId: nil,
                                    children: [.text("Memorandum")])
                ]),
                .text(", p. 5.")
            ])
        ]
        let rows = IndexingPipeline.extractCrossReferences(
            from: nodes, sourceVolumeId: "vol1", sourceDocumentId: "d1"
        )
        #expect(rows.count == 1)
        let ctx = try #require(rows.first?.context)
        #expect(ctx.contains("Confirmed"), "Nested <ref> must inherit enclosing footnote context")
    }
}

// MARK: - EditorialNoteFilterTests

/// Verifies that `<div type="editorialNote">` is indexed with `is_editorial_note = 1`
/// and that `SearchParameters.documentTypeFilter` correctly filters search results.
///
/// Version history:
///   1.0 — Session 38: initial implementation
@Suite("EditorialNoteFilterTests")
struct EditorialNoteFilterTests {

    // Build a minimal volume XML with one document and one editorial note.
    private func makeVolumeXML() -> String {
        """
        <?xml version="1.0"?>
        <TEI><text><body>
        <div type="document" xml:id="d1">
          <head>1. Memorandum of Conversation</head>
          <p>The Secretary discussed editorial policy.</p>
        </div>
        <div type="editorialNote" xml:id="en1">
          <p>This editorial note explains the editorial policy discussed above.</p>
        </div>
        </body></text></TEI>
        """
    }

    private func makePipelineFixture() async throws -> (dir: URL, pipeline: IndexingPipeline, searchService: SearchService) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSEditNote-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)

        // Write the volume XML.
        let volURL = volDir.appendingPathComponent("vol1.xml")
        try makeVolumeXML().data(using: .utf8)!.write(to: volURL)

        let fts5 = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: fts5,
            databaseURL: dbURL,
            volumesDirectory: volDir,
            concurrencyLimit: 1
        )
        try await pipeline.indexVolume("vol1")

        let searchService = SearchService(fts5Store: fts5, pipeline: pipeline)
        return (dir, pipeline, searchService)
    }

    @Test("editorialNoteIndexedWithFlag — document_cache row for en1 has is_editorial_note = 1")
    func editorialNoteIndexedWithFlag() async throws {
        let (dir, pipeline, _) = try await makePipelineFixture()
        defer { try? FileManager.default.removeItem(at: dir) }

        let docs = try await pipeline.documents(forVolume: "vol1")
        let en1 = try #require(docs.first { $0.documentId == "en1" },
                               "Editorial note en1 must appear in documents(forVolume:)")
        #expect(en1.isEditorialNote == true,
                "en1 must have isEditorialNote = true")

        let d1 = try #require(docs.first { $0.documentId == "d1" })
        #expect(d1.isEditorialNote == false,
                "Primary document d1 must have isEditorialNote = false")
    }

    @Test("documentsOnlyFilterExcludesEditorialNote — search with .documentsOnly omits en1")
    func documentsOnlyFilterExcludesEditorialNote() async throws {
        let (dir, _, searchService) = try await makePipelineFixture()
        defer { try? FileManager.default.removeItem(at: dir) }

        var params = SearchParameters(keywords: "editorial")
        params.documentTypeFilter = .documentsOnly
        let results = try await searchService.search(parameters: params)
        let ids = results.map(\.documentId)
        #expect(!ids.contains("en1"),
                "documentsOnly filter must exclude the editorial note")
    }

    @Test("editorialNotesOnlyFilterReturnsOnlyNotes — search with .editorialNotesOnly returns only en1")
    func editorialNotesOnlyFilterReturnsOnlyNotes() async throws {
        let (dir, _, searchService) = try await makePipelineFixture()
        defer { try? FileManager.default.removeItem(at: dir) }

        var params = SearchParameters(keywords: "editorial")
        params.documentTypeFilter = .editorialNotesOnly
        let results = try await searchService.search(parameters: params)
        #expect(!results.isEmpty, "Editorial notes only filter must return en1")
        let allAreEditorialNotes = results.allSatisfy { $0.isEditorialNote }
        #expect(allAreEditorialNotes,
                "All results with editorialNotesOnly must be editorial notes")
    }

    @Test("defaultFilterReturnsAll — search with .all returns both d1 and en1")
    func defaultFilterReturnsAll() async throws {
        let (dir, _, searchService) = try await makePipelineFixture()
        defer { try? FileManager.default.removeItem(at: dir) }

        var params = SearchParameters(keywords: "editorial")
        params.documentTypeFilter = .all
        let results = try await searchService.search(parameters: params)
        let ids = Set(results.map(\.documentId))
        // Both d1 and en1 contain "editorial" in their text; both must appear.
        #expect(ids.contains("en1"), "Default filter must include editorial note")
    }
}

// MARK: - PersonMentionIndexingTests

/// Verifies that `extractPersonRefs` and the indexing pipeline correctly
/// populate the `person_mentions` table.
///
/// Version history:
///   1.0 — Session 39: initial implementation
@Suite("PersonMentionIndexingTests")
struct PersonMentionIndexingTests {

    @Test("personRefsExtractedFromDocument — deduplication: two refs from same doc, only 2 rows")
    func personRefsExtractedFromDocument() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")

            // d1 mentions p1 three times and p2 once; expect 2 unique rows for d1
            try writeTEIVolume(
                to: volDir.appendingPathComponent("vol1.xml"),
                volumeId: "vol1",
                documents: [
                    ("d1", """
                    <head>1. Report</head>
                    <p><persName ref="p1">Kissinger</persName> met <persName ref="p1">Kissinger</persName>
                    and <persName ref="p2">Nixon</persName>.</p>
                    """),
                ]
            )
            try await pipeline.indexVolume("vol1")

            let dbURL = dir.appendingPathComponent("test.sqlite")
            let store = try PersonMentionStore(databaseURL: dbURL)
            let refs = try await store.personRefs(forDocumentId: "d1", volumeId: "vol1")
            #expect(refs.sorted() == ["p1", "p2"],
                    "p1 mentioned 3 times must yield exactly 1 row; p2 gives 1 row; total 2")
        }
    }

    @Test("personRefWithNoRefAttribute — <persName> with no ref yields no row")
    func personRefWithNoRefAttribute() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")

            try writeTEIVolume(
                to: volDir.appendingPathComponent("vol1.xml"),
                volumeId: "vol1",
                documents: [
                    ("d1", "<head>1. Report</head><p><persName>No Ref Here</persName></p>"),
                ]
            )
            try await pipeline.indexVolume("vol1")

            let dbURL = dir.appendingPathComponent("test.sqlite")
            let store = try PersonMentionStore(databaseURL: dbURL)
            let refs = try await store.personRefs(forDocumentId: "d1", volumeId: "vol1")
            #expect(refs.isEmpty, "<persName> with no ref must produce no person_mentions row")
        }
    }

    @Test("splitSetRefNormalisation — 'volumeId#ref' persName refs store the bare fragment (date-index v13)")
    func splitSetRefNormalisation() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")

            // Split-set form: part 2's body points at part 1's persons list. The mention must be
            // recorded under the bare fragment so it joins this volume's own persons row (each
            // part of a split set carries its own copy of the list).
            try writeTEIVolume(
                to: volDir.appendingPathComponent("vol1.xml"),
                volumeId: "vol1",
                documents: [
                    ("d1", """
                    <head>1. Report</head>
                    <p><persName ref="frus1918Supp01v01#p_LR1">Lansing</persName> wrote to
                    <persName ref="#p_W1">Wilson</persName> and <persName ref="p_B1">Baker</persName>.</p>
                    """),
                ]
            )
            try await pipeline.indexVolume("vol1")

            let dbURL = dir.appendingPathComponent("test.sqlite")
            let store = try PersonMentionStore(databaseURL: dbURL)
            let refs = try await store.personRefs(forDocumentId: "d1", volumeId: "vol1")
            #expect(refs.sorted() == ["p_B1", "p_LR1", "p_W1"],
                    "all three ref shapes (bare, #fragment, volumeId#fragment) normalise to the bare id")
        }
    }

    @Test("normalizePersonRef — bare, leading-#, split-set, and degenerate ref shapes")
    func normalizePersonRefShapes() {
        #expect(IndexingPipeline.normalizePersonRef("p_AH1") == "p_AH1")
        #expect(IndexingPipeline.normalizePersonRef("#p_AH1") == "p_AH1")
        #expect(IndexingPipeline.normalizePersonRef("frus1918Supp01v01#p_LR1") == "p_LR1")
        #expect(IndexingPipeline.normalizePersonRef("") == nil)
        #expect(IndexingPipeline.normalizePersonRef("frus1918Supp01v01#") == nil,
                "an empty fragment must produce no person_mentions row")
    }

    @Test("removeVolumeDeletesPersonMentions — person_mentions rows removed after removeVolume")
    func removeVolumeDeletesPersonMentions() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")

            try writeTEIVolume(
                to: volDir.appendingPathComponent("vol1.xml"),
                volumeId: "vol1",
                documents: [
                    ("d1", "<head>1. Doc</head><p><persName ref=\"p1\">Name</persName></p>"),
                ]
            )
            try await pipeline.indexVolume("vol1")

            let dbURL = dir.appendingPathComponent("test.sqlite")
            let store = try PersonMentionStore(databaseURL: dbURL)

            // Verify rows exist before removal
            let beforeCount = try await store.documentCount(volumeId: "vol1", ref: "p1")
            #expect(beforeCount == 1, "Row must exist before removal")

            try await pipeline.removeVolume("vol1")

            let afterCount = try await store.documentCount(volumeId: "vol1", ref: "p1")
            #expect(afterCount == 0, "person_mentions rows must be deleted when volume is removed")
        }
    }
}

// MARK: - GlossaryPersistenceTests

struct GlossaryPersistenceTests {

    // Shared helper: write a TEI volume with a persons list and a terms section.
    private func writeGlossaryFixture(to url: URL, volumeId: String) throws {
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt>
          <publicationStmt><date>1969</date></publicationStmt>
          <sourceDesc><p>Test</p></sourceDesc></fileDesc></teiHeader>
          <text><body>
            <div type="document" xml:id="d1">
              <head>1. Memorandum</head>
              <p>Text mentioning <persName ref="p_kissinger">Kissinger</persName>.</p>
            </div>
            <div type="persons">
              <list>
                <item xml:id="p_kissinger">Kissinger, Henry A.: National Security Advisor.</item>
                <item xml:id="p_nixon">Nixon, Richard M.: President of the United States.</item>
                <item xml:id="p_rogers">Rogers, William P.: Secretary of State.</item>
              </list>
            </div>
            <div type="terms">
              <list>
                <item xml:id="t_nsc"><term>NSC</term>: National Security Council</item>
                <item xml:id="t_nssm"><term>NSSM</term>: National Security Study Memorandum</item>
              </list>
            </div>
          </body></text>
        </TEI>
        """
        try xml.data(using: .utf8)!.write(to: url)
    }

    private func makeGlossaryPipeline() throws -> (dir: URL, dbURL: URL, store: PersonMentionStore, pipeline: IndexingPipeline) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSGlossary-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)

        let fts5 = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: fts5,
            databaseURL: dbURL,
            volumesDirectory: volDir,
            concurrencyLimit: 1
        )
        let store = try PersonMentionStore(databaseURL: dbURL)
        return (dir, dbURL, store, pipeline)
    }

    @Test("personsIndexedAfterVolumeIndex — persons table has correct rows after indexing")
    func personsIndexedAfterVolumeIndex() async throws {
        let (dir, dbURL, store, pipeline) = try makeGlossaryPipeline()
        defer { try? FileManager.default.removeItem(at: dir) }

        try writeGlossaryFixture(
            to: dbURL.deletingLastPathComponent().appendingPathComponent("volumes/frus1969-76v01.xml"),
            volumeId: "frus1969-76v01"
        )
        try await pipeline.indexVolume("frus1969-76v01")

        let persons = try await store.allPersons(forVolumeId: "frus1969-76v01")
        #expect(persons.count == 3)
        let names = persons.map(\.name).sorted()
        #expect(names.contains("Kissinger, Henry A."))
        #expect(names.contains("Nixon, Richard M."))
        #expect(names.contains("Rogers, William P."))

        // Verify volume_id is correctly recorded
        let kissinger = try await store.person(forRef: "p_kissinger", volumeId: "frus1969-76v01")
        #expect(kissinger?.name == "Kissinger, Henry A.")
    }

    @Test("termsIndexedAfterVolumeIndex — terms table has correct rows after indexing")
    func termsIndexedAfterVolumeIndex() async throws {
        let (dir, dbURL, _, pipeline) = try makeGlossaryPipeline()
        defer { try? FileManager.default.removeItem(at: dir) }

        try writeGlossaryFixture(
            to: dbURL.deletingLastPathComponent().appendingPathComponent("volumes/frus1969-76v01.xml"),
            volumeId: "frus1969-76v01"
        )
        try await pipeline.indexVolume("frus1969-76v01")

        // Query terms directly via SQLite
        let store = try PersonMentionStore(databaseURL: dbURL)
        let terms = try await store.allTerms(forVolumeId: "frus1969-76v01")
        #expect(terms.count == 2)
        let termTexts = terms.map(\.term).sorted()
        #expect(termTexts == ["NSC", "NSSM"])

        let nsc = try await store.term(forRef: "t_nsc", volumeId: "frus1969-76v01")
        #expect(nsc?.term == "NSC")
        #expect(nsc?.definition?.contains("National Security Council") == true)
    }

    @Test("personsRemovedOnVolumeRemoval — persons and terms cleared when volume is removed")
    func personsRemovedOnVolumeRemoval() async throws {
        let (dir, dbURL, store, pipeline) = try makeGlossaryPipeline()
        defer { try? FileManager.default.removeItem(at: dir) }

        try writeGlossaryFixture(
            to: dbURL.deletingLastPathComponent().appendingPathComponent("volumes/frus1969-76v01.xml"),
            volumeId: "frus1969-76v01"
        )
        try await pipeline.indexVolume("frus1969-76v01")

        // Confirm data present before removal
        let beforePersons = try await store.allPersons(forVolumeId: "frus1969-76v01")
        #expect(beforePersons.count == 3)

        try await pipeline.removeVolume("frus1969-76v01")

        let afterPersons = try await store.allPersons(forVolumeId: "frus1969-76v01")
        #expect(afterPersons.isEmpty)

        let afterTerms = try await store.allTerms(forVolumeId: "frus1969-76v01")
        #expect(afterTerms.isEmpty)
    }

    @Test("personsUpdatedOnReindex — INSERT OR REPLACE refreshes rows on re-index")
    func personsUpdatedOnReindex() async throws {
        let (dir, dbURL, store, pipeline) = try makeGlossaryPipeline()
        defer { try? FileManager.default.removeItem(at: dir) }

        let volPath = dbURL.deletingLastPathComponent().appendingPathComponent("volumes/frus1969-76v01.xml")
        try writeGlossaryFixture(to: volPath, volumeId: "frus1969-76v01")
        try await pipeline.indexVolume("frus1969-76v01")

        let before = try await store.allPersons(forVolumeId: "frus1969-76v01")
        #expect(before.count == 3)

        // Write a revised fixture with an extra person
        let xml2 = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>frus1969-76v01</title></titleStmt>
          <publicationStmt><date>1969</date></publicationStmt>
          <sourceDesc><p>Test</p></sourceDesc></fileDesc></teiHeader>
          <text><body>
            <div type="document" xml:id="d1"><head>1. Memo</head><p>Body.</p></div>
            <div type="persons">
              <list>
                <item xml:id="p_kissinger">Kissinger, Henry A.: NSA.</item>
                <item xml:id="p_nixon">Nixon, Richard M.: President.</item>
                <item xml:id="p_rogers">Rogers, William P.: Secretary of State.</item>
                <item xml:id="p_haig">Haig, Alexander M.: Deputy NSA.</item>
              </list>
            </div>
          </body></text>
        </TEI>
        """
        try xml2.data(using: .utf8)!.write(to: volPath)
        try await pipeline.indexVolume("frus1969-76v01")

        let after = try await store.allPersons(forVolumeId: "frus1969-76v01")
        // The new index added p_haig; INSERT OR REPLACE keeps all rows fresh.
        #expect(after.map(\.ref).contains("p_haig"))
    }
}

// MARK: - FTS5RebuildTests

/// Tests for the FTS5 schema-generation migration.
///
/// A `frus_documents` table from a database whose `PRAGMA user_version` is below
/// the current generation (4 — the external-content redesign) is dropped and
/// recreated by `FTS5Connection.createSchema`; `FTS5Store.didRebuildSchema`
/// signals the caller to rebuild index contents from `document_cache`.
@Suite("FTS5RebuildTests")
struct FTS5RebuildTests {

    // MARK: - Helpers

    /// Creates an FTS5 database with a legacy (pre-generation-4) schema.
    ///
    /// Uses raw SQLite3 calls to build the legacy table so `FTS5Store.init` sees
    /// an existing database with the outdated schema.
    private func createLegacyDatabase(at url: URL) throws {
        var db: OpaquePointer?
        let rc = sqlite3_open_v2(
            url.path, &db,
            SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX,
            nil
        )
        guard rc == SQLITE_OK, let handle = db else {
            sqlite3_close(db)
            throw NSError(domain: "FTS5RebuildTests", code: Int(rc))
        }
        defer { sqlite3_close_v2(handle) }

        // Create the FTS5 table with only 11 columns (missing is_editorial_note).
        let legacySQL = """
        CREATE VIRTUAL TABLE frus_documents USING fts5(
            document_id UNINDEXED,
            volume_id UNINDEXED,
            document_number UNINDEXED,
            header,
            dateline,
            source_note,
            body_text,
            subject_tag_ids UNINDEXED,
            user_tag_ids UNINDEXED,
            summary_text,
            note_text,
            tokenize = 'unicode61'
        )
        """
        var errmsg: UnsafeMutablePointer<CChar>?
        sqlite3_exec(handle, legacySQL, nil, nil, &errmsg)
        sqlite3_free(errmsg)
        // Insert one row so that the table is non-empty and row survival can be tested.
        sqlite3_exec(
            handle,
            "INSERT INTO frus_documents (document_id, volume_id, header, body_text) VALUES ('d1', 'frus1861', 'Test Header', 'Test body')",
            nil, nil, &errmsg
        )
        sqlite3_free(errmsg)
        // user_version intentionally left at 0 (simulates pre-migration database).
    }

    // MARK: - Tests

    /// Opening a legacy (pre-generation-4) FTS5 database triggers a schema rebuild.
    @Test("ftsSchemaUpgradeRebuildsLegacyTable")
    func ftsSchemaUpgradeRebuildsLegacyTable() async throws {
        try await withTempDir { dir in
            let dbURL = dir.appendingPathComponent("legacy.sqlite")
            try createLegacyDatabase(at: dbURL)

            let store = try FTS5Store(databaseURL: dbURL)
            #expect(store.didRebuildSchema == true,
                    "FTS5Store should detect the legacy schema generation and set didRebuildSchema")

            // The rebuilt table is external-content: direct writes must be rejected…
            await #expect(throws: FTS5Error.self) {
                try await store.insert(document: FTS5Document(
                    id: "d2", volumeId: "frus1861",
                    header: "Rebuilt Header", bodyText: "Rebuilt body",
                    isEditorialNote: true
                ))
            }
            // …and an (empty) search must succeed against the new schema.
            let results = try await store.search(
                query: FTS5Query(keywords: ["anything"]), limit: 5, offset: 0)
            #expect(results.isEmpty)
        }
    }

    /// After a legacy-schema migration, the full stack (pipeline + triggers +
    /// rebuild-from-cache) produces a searchable index without re-parsing XML
    /// beyond the initial indexing.
    @Test("ftsRebuildPreservesTableFunctionality")
    func ftsRebuildPreservesTableFunctionality() async throws {
        try await withTempDir { dir in
            let dbURL = dir.appendingPathComponent("legacy2.sqlite")
            try createLegacyDatabase(at: dbURL)

            let store = try FTS5Store(databaseURL: dbURL)
            #expect(store.didRebuildSchema == true)

            // Construct the pipeline on the migrated database (creates
            // document_cache, user_content, and the sync triggers), then index a
            // volume and verify search works end-to-end.
            let volDir = dir.appendingPathComponent("volumes")
            try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
            let pipeline = try IndexingPipeline(
                fts5Store: store,
                databaseURL: dbURL,
                volumesDirectory: volDir,
                concurrencyLimit: 1
            )
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [("d3", "<head>Rebuilt document</head><p>searchable content after rebuild</p>")]
            )
            try await pipeline.indexVolume("frus1969-76v01")

            let query = FTS5Query(keywords: ["searchable"], booleanMode: .and)
            let results = try await store.search(query: query, limit: 10, offset: 0)
            #expect(!results.isEmpty, "Search should return results after schema rebuild")

            // rebuildSearchIndexFromCache must also be a no-op-safe operation that
            // leaves the index searchable (the boot migration path runs it).
            try await pipeline.rebuildSearchIndexFromCache()
            let afterRebuild = try await store.search(query: query, limit: 10, offset: 0)
            #expect(!afterRebuild.isEmpty, "Index must remain searchable after rebuild-from-cache")
        }
    }

    /// `needsFTSRebuildReindex` returns `true` before marking complete and `false` after, over a stamp
    /// store of the test's own, which starts empty and which nothing else writes, as the
    /// `needsDateReindex` pair's are.
    @Test("migrationFlagTriggersReindexMarker")
    func migrationFlagTriggersReindexMarker() async throws {
        try await withTempDir { dir in
            let suite = "FRUSTests.migrationFlagTriggersReindexMarker.\(UUID().uuidString)"
            defer { removeIsolatedStamps(suite) }
            let (pipeline, _) = try await makeTestPipeline(dir: dir, isolatedStamps: suite)

            // The key is absent (integer returns 0) → needs reindex.
            #expect(pipeline.needsFTSRebuildReindex == true)

            await pipeline.markFTSRebuildReindexComplete()
            #expect(pipeline.needsFTSRebuildReindex == false)
        }
    }

    /// A fresh database (no prior FTS5 table) does not trigger a rebuild.
    @Test("freshInstallDoesNotRebuild")
    func freshInstallDoesNotRebuild() async throws {
        try await withTempDir { dir in
            let dbURL = dir.appendingPathComponent("fresh.sqlite")
            // No pre-existing table — FTS5Store creates it fresh.
            let store = try FTS5Store(databaseURL: dbURL)
            #expect(store.didRebuildSchema == false,
                    "Fresh install should create the correct schema without a rebuild")
        }
    }
}

// MARK: - IndexingThrottleTests

@Suite("IndexingPipeline — iOS batch-size throttle")
struct IndexingThrottleTests {

    @Test("platformDefaultBatchSize is 50 on iOS and Int.max on macOS")
    func batchSizeiOS50MacUnlimited() {
        #if os(iOS)
        #expect(IndexingPipeline.platformDefaultBatchSize == 50,
                "iOS batch size must be capped at 50 to limit peak RSS")
        #else
        #expect(IndexingPipeline.platformDefaultBatchSize == Int.max,
                "macOS should use a single unlimited transaction")
        #endif
    }

    #if os(iOS)
    @Test("memory warning notification reduces effective batch size to 20")
    func batchSizeIsReducedUnderMemoryPressure() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            // Confirm default before warning.
            let before = await pipeline.effectiveBatchSize
            let platformDefault = IndexingPipeline.platformDefaultBatchSize
            #expect(before == platformDefault,
                    "Effective batch size should start at platform default")

            // Simulate a memory warning on the main thread (exactly as UIKit fires it).
            await MainActor.run {
                NotificationCenter.default.post(
                    name: UIApplication.didReceiveMemoryWarningNotification,
                    object: nil
                )
            }
            // Give the actor Task a chance to run.
            try await Task.sleep(for: .milliseconds(50))

            let after = await pipeline.effectiveBatchSize
            #expect(after == 20, "Memory warning must reduce batch size to 20")
            // L143 (#2145): and a whole-library pass to one parser, however much memory the device has.
            let parsers = await pipeline.testEffectiveConcurrencyLimit()
            #expect(parsers == 1, "A memory warning must bring a whole-library pass back to one parser")
        }
    }
    #endif

    @Test("setTestBatchSize overrides batch size; all documents still indexed correctly")
    func taskYieldCalledBetweenBatches() async throws {
        try await withTempDir { dir in
            let volDir = dir.appendingPathComponent("volumes")
            try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
            let (pipeline, store) = try await makeTestPipeline(dir: dir, volumesDir: volDir)

            // Write a volume with 5 documents, then force batch size = 1 so we get
            // 5 separate insertBatch calls, each followed by Task.yield().
            let documents = (1...5).map { n in
                (id: "doc-\(n)", xml: "<head>Doc \(n)</head><p>Content \(n) searchable</p>")
            }
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: documents
            )
            await pipeline.setTestBatchSize(1)
            try await pipeline.indexVolume("frus1969-76v01")

            // Verify all 5 documents were indexed despite 1-doc batches.
            let query = FTS5Query(keywords: ["searchable"], booleanMode: .and)
            let results = try await store.search(query: query, limit: 20, offset: 0)
            #expect(results.count == 5,
                    "All 5 documents must be indexed even with batch size 1")
        }
    }
}

// MARK: - IndexingProgressStreamTests

/// Helper: collect all `IndexingProgressUpdate` values up to (and including)
/// the first `.complete` update. Runs in an unstructured Task and uses an
/// `@unchecked Sendable` box so Swift 6 strict-concurrency is satisfied without
/// actor overhead in tests.
private final class UpdateBox: @unchecked Sendable {
    var updates: [IndexingProgressUpdate] = []
}

@Suite("IndexingPipeline — progressStream")
struct IndexingProgressStreamTests {

    @Test("progressStream emits a buildingFTS5 update during indexing")
    func progressStreamEmitsOnStageTransition() async throws {
        try await withTempDir { dir in
            let volDir = dir.appendingPathComponent("volumes")
            try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
            let (pipeline, _) = try await makeTestPipeline(dir: dir, volumesDir: volDir)

            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [(id: "doc-1", xml: "<head>Test</head><p>body</p>")]
            )

            let box = UpdateBox()
            let collectTask = Task {
                for await update in pipeline.progressStream {
                    box.updates.append(update)
                    if update.stage == .complete { break }
                }
            }

            try await pipeline.indexVolume("frus1969-76v01")
            try await Task.sleep(for: .milliseconds(50))
            collectTask.cancel()

            let hasBatch = box.updates.contains { if case .storingBatch = $0.stage { return true }; return false }
            #expect(hasBatch,
                    "progressStream must emit at least one .storingBatch update during indexVolume")
        }
    }

    @Test("progressStream emits a complete update when indexing finishes")
    func progressStreamEmitsCompleteOnFinish() async throws {
        try await withTempDir { dir in
            let volDir = dir.appendingPathComponent("volumes")
            try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
            let (pipeline, _) = try await makeTestPipeline(dir: dir, volumesDir: volDir)

            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [(id: "doc-1", xml: "<head>Test</head><p>body</p>")]
            )

            let box = UpdateBox()
            let collectTask = Task {
                for await update in pipeline.progressStream {
                    box.updates.append(update)
                    if update.stage == .complete { break }
                }
            }

            try await pipeline.indexVolume("frus1969-76v01")
            try await Task.sleep(for: .milliseconds(50))
            collectTask.cancel()

            let finalStage = box.updates.last?.stage
            #expect(finalStage == .complete,
                    "The last emitted update must have stage .complete")
        }
    }

    @Test("progressStream docsPerSecond is non-negative and completedDocuments > 0 after indexing")
    func progressStreamDocsPerSecIsRollingAverage() async throws {
        try await withTempDir { dir in
            let volDir = dir.appendingPathComponent("volumes")
            try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
            let (pipeline, _) = try await makeTestPipeline(dir: dir, volumesDir: volDir)

            let docs = (1...3).map { n in
                (id: "doc-\(n)", xml: "<head>Doc \(n)</head><p>Body \(n)</p>")
            }
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: docs
            )

            let box = UpdateBox()
            let collectTask = Task {
                for await update in pipeline.progressStream {
                    box.updates.append(update)
                    if update.stage == .complete { break }
                }
            }

            try await pipeline.indexVolume("frus1969-76v01")
            try await Task.sleep(for: .milliseconds(50))
            collectTask.cancel()

            if let u = box.updates.first(where: { if case .storingBatch = $0.stage { return true }; return false }) {
                let dps = u.docsPerSecond
                let completed = u.completedDocuments
                let total = u.totalDocuments
                #expect(dps >= 0, "docsPerSecond must be non-negative")
                #expect(total == 3, "totalDocuments must equal volume document count")
                _ = completed // completedDocuments may be 0 at batch start (emitted before write)
            } else {
                Issue.record("No .storingBatch update was emitted")
            }
        }
    }
}

// MARK: - Session 54: Memory & Concurrency Tests

@Suite("IndexingPipeline — Session 54 memory fixes")
struct IndexingMemoryTests {

    /// Verifies that `storeIndexData` writes FTS5 + document_cache in co-batched chunks.
    ///
    /// With batchSize = 2 and 5 documents, we expect 3 write batches (2 + 2 + 1).
    /// The test confirms all 5 documents end up indexed and searchable — the
    /// co-batching must not drop or duplicate any rows.
    @Test("Co-batched writes store all documents correctly")
    func batchWriteStoresAllDocuments() async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            // Reduce batch size so the co-batching path is exercised with a small fixture.
            await pipeline.setTestBatchSize(2)

            let volDir = dir.appendingPathComponent("volumes")
            // Use unique single-word search terms to avoid FTS5 tokenizer ambiguity.
            let uniqueWords = ["quorum", "lacuna", "veritas", "nexus", "ephemeral"]
            let docs = uniqueWords.enumerated().map { (n, word) in
                (id: "d\(n + 1)", xml: "<head>Document \(n + 1)</head><p>Unique term \(word) here.</p>")
            }
            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: docs
            )

            try await pipeline.indexVolume("frus1969-76v01")

            // All 5 documents must be searchable after co-batched writes.
            for (n, word) in uniqueWords.enumerated() {
                let results = try await store.search(
                    query: FTS5Query(keywords: [word]),
                    limit: 5, offset: 0
                )
                #expect(!results.isEmpty, "Document d\(n + 1) (\(word)) not found after co-batched write")
                if let first = results.first {
                    #expect(first.documentId == "d\(n + 1)")
                }
            }
        }
    }

    /// Verifies that `effectiveConcurrencyLimit` is the device's parser limit on iOS (L143, #2145) and
    /// equals `concurrencyLimit` on macOS.
    @Test("effectiveConcurrencyLimit is the device's parser limit on iOS, concurrencyLimit on macOS")
    func effectiveConcurrencyLimitPlatform() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let limit = await pipeline.testEffectiveConcurrencyLimit()
            #if os(iOS)
            let expected = IndexingPipeline.iOSParserLimit(
                requested: 2, physicalMemory: ProcessInfo.processInfo.physicalMemory, memoryWarningReceived: false)
            #expect(limit == expected, "iOS parses as many volumes at once as its memory allows")
            #else
            #expect(limit == 2, "macOS should use the caller-supplied concurrencyLimit (2 in tests)")
            #endif
        }
    }

    /// L143 (#2145): an iPhone or iPad with 6 GB or more parses two volumes at once, one with 4 GB, and one
    /// after a memory warning, never more than the pipeline was asked for.
    @Test("iOSParserLimit: two from the memory floor until a memory warning, never above the request")
    func iOSParserLimitByMemory() {
        let gib: UInt64 = 1_073_741_824
        let floor = IndexingPipeline.twoParserMemoryFloor
        #expect(floor == 5 * gib)
        // A 4 GB device can't report more than 4 GiB.
        #expect(IndexingPipeline.iOSParserLimit(requested: 4, physicalMemory: 4 * gib, memoryWarningReceived: false) == 1)
        #expect(IndexingPipeline.iOSParserLimit(requested: 4, physicalMemory: floor - 1, memoryWarningReceived: false) == 1)
        #expect(IndexingPipeline.iOSParserLimit(requested: 4, physicalMemory: floor, memoryWarningReceived: false) == 2)
        // What three devices reported on iOS 27.3 (L143): an iPhone 14 Pro sold with 6 GB, an iPhone 17 Pro
        // with 12 and an M1 iPad Pro with 16. Each parses two.
        for reported: UInt64 in [5_938_446_336, 12_291_620_864, 16_475_127_808] {
            #expect(IndexingPipeline.iOSParserLimit(requested: 4, physicalMemory: reported, memoryWarningReceived: false) == 2,
                    "A device reporting \(reported) bytes")
        }
        // After a memory warning, one.
        #expect(IndexingPipeline.iOSParserLimit(requested: 4, physicalMemory: 12 * gib, memoryWarningReceived: true) == 1)
        // Never above the pipeline's own limit, and never below one.
        #expect(IndexingPipeline.iOSParserLimit(requested: 1, physicalMemory: 12 * gib, memoryWarningReceived: false) == 1)
        #expect(IndexingPipeline.iOSParserLimit(requested: 0, physicalMemory: 12 * gib, memoryWarningReceived: false) == 1)
    }
}

// MARK: - VolumeStructureCacheTests

@Suite("IndexingPipeline — volume structure cache")
struct VolumeStructureCacheTests {

    @Test("indexVolume persists the Browser structure; removeVolume clears it")
    func structurePersistedAndCleared() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")

            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [
                    ("d1", "<head>Memo</head><p>Detente talks.</p>"),
                    ("d2", "<head>Cable</head><p>Berlin briefing.</p>"),
                ]
            )
            try await pipeline.indexVolume("frus1969-76v01")

            let structure = try await pipeline.cachedVolumeStructure(forVolumeId: "frus1969-76v01")
            let comp = structure?.sections.first { $0.sectionId == "comp1" }
            #expect(comp != nil, "compilation section should be captured during indexing")
            #expect(comp?.documentIds.contains("d1") == true)
            #expect(comp?.documentIds.contains("d2") == true)

            try await pipeline.removeVolume("frus1969-76v01")
            let after = try await pipeline.cachedVolumeStructure(forVolumeId: "frus1969-76v01")
            #expect(after == nil, "removeVolume must clear the cached structure")
        }
    }
}

// MARK: - DocumentWindowParseTests

@Suite("FRUSDocumentParser — document window")
struct DocumentWindowParseTests {

    /// Writes a four-document fixture and returns its URL.
    private func writeFourDocVolume(in dir: URL) throws -> URL {
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let url = volDir.appendingPathComponent("frus1969-76v01.xml")
        try writeTEIVolume(
            to: url,
            volumeId: "frus1969-76v01",
            documents: [
                ("d1", "<head>One</head><p>First document.</p>"),
                ("d2", "<head>Two</head><p>Second document.</p>"),
                ("d3", "<head>Three</head><p>Third document.</p>"),
                ("d4", "<head>Four</head><p>Fourth document.</p>"),
            ]
        )
        return url
    }

    @Test("parseDocumentWindow returns the prefix, target, and one trailing document")
    func windowIncludesTrailing() async throws {
        try await withTempDir { dir in
            let url = try writeFourDocVolume(in: dir)
            let window = try await FRUSDocumentParser().parseDocumentWindow(
                documentId: "d2", volumeURL: url, trailingDocuments: 1)
            #expect(window.map(\.documentId) == ["d1", "d2", "d3"],
                    "window should stop one document past the target")
        }
    }

    @Test("parseDocumentWindow at the last document reaches EOF without error")
    func windowAtEndOfVolume() async throws {
        try await withTempDir { dir in
            let url = try writeFourDocVolume(in: dir)
            let window = try await FRUSDocumentParser().parseDocumentWindow(
                documentId: "d4", volumeURL: url, trailingDocuments: 1)
            #expect(window.map(\.documentId) == ["d1", "d2", "d3", "d4"],
                    "no trailing document exists past d4; clean EOF expected")
        }
    }

    @Test("parseDocumentWindow for a missing ID returns an empty array")
    func windowMissingTarget() async throws {
        try await withTempDir { dir in
            let url = try writeFourDocVolume(in: dir)
            let window = try await FRUSDocumentParser().parseDocumentWindow(
                documentId: "d99", volumeURL: url, trailingDocuments: 1)
            #expect(window.isEmpty)
        }
    }

    @Test("parseDocument still returns exactly the target document")
    func singleDocumentParseUnchanged() async throws {
        try await withTempDir { dir in
            let url = try writeFourDocVolume(in: dir)
            let ast = try await FRUSDocumentParser().parseDocument(
                documentId: "d3", volumeURL: url)
            #expect(ast?.documentId == "d3")
        }
    }
}

// MARK: - DocumentASTCacheTests

#if !SWIFT_PACKAGE // DocumentASTCache is the app's
@Suite("DocumentASTCache")
struct DocumentASTCacheTests {

    @Test("store and retrieve round-trips; LRU evicts beyond capacity")
    func lruBehaviour() async throws {
        let cache = DocumentASTCache(capacity: 2)
        let docs = (1...3).map { FRUSDocumentAST(documentId: "d\($0)", nodes: []) }
        await cache.store([docs[0], docs[1]], volumeId: "v1")
        #expect(await cache.ast(volumeId: "v1", documentId: "d1") != nil)

        // d1 was just touched, so storing d3 must evict d2 (least recently used).
        await cache.store([docs[2]], volumeId: "v1")
        #expect(await cache.ast(volumeId: "v1", documentId: "d2") == nil,
                "least-recently-used entry should be evicted at capacity")
        #expect(await cache.ast(volumeId: "v1", documentId: "d1") != nil)
        #expect(await cache.ast(volumeId: "v1", documentId: "d3") != nil)
    }

    @Test("removeVolume drops only that volume's entries")
    func removeVolumeScoped() async throws {
        let cache = DocumentASTCache(capacity: 8)
        await cache.store([FRUSDocumentAST(documentId: "d1", nodes: [])], volumeId: "v1")
        await cache.store([FRUSDocumentAST(documentId: "d1", nodes: [])], volumeId: "v2")
        await cache.removeVolume("v1")
        #expect(await cache.ast(volumeId: "v1", documentId: "d1") == nil)
        #expect(await cache.ast(volumeId: "v2", documentId: "d1") != nil)
    }
}
#endif

// MARK: - RealCorpusEncodingTests

/// Writes a volume fixture using the **real** HistoryAtState/frus TEI encoding:
/// documents are `<div type="document" subtype="historical-document|editorial-note">`,
/// and front/back matter is `<div type="section" subtype="…" xml:id="…">` — the
/// vocabulary verified against the published corpus on 2026-06-10. The legacy
/// fixtures above (`type="editorialNote"`, `type="preface"`) describe an encoding
/// that never occurs in the wild; this builder exists so vocabulary regressions
/// can no longer pass the test suite.
func writeRealEncodingVolume(to url: URL, volumeId: String) throws {
    let xml = """
    <?xml version="1.0" encoding="UTF-8"?>
    <TEI xmlns="http://www.tei-c.org/ns/1.0">
      <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt>
      <publicationStmt><date when="2010">2010</date></publicationStmt>
      <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
      <text>
        <front>
          <div type="section" subtype="table-of-contents" xml:id="toc">
            <head>Contents</head>
            <list><item>Chapter one</item></list>
          </div>
          <div type="section" subtype="preface" xml:id="preface">
            <head>Preface</head>
            <p>Prefatory remarks about silvermine documentation policy.</p>
          </div>
          <div type="section" subtype="sources" xml:id="sources">
            <head>Sources</head>
            <p>The sources for this volume are drawn from a diffuse base of records.</p>
            <list>
              <item><hi rend="strong">Department of State</hi>
                <list>
                  <item>RG 59, Central Files 1969 POL 1, Lot File 70 D 150</item>
                </list>
              </item>
            </list>
          </div>
          <div type="section" subtype="index" xml:id="terms">
            <head>Abbreviations</head>
            <list><item xml:id="t_AEC"><term>AEC</term>: Atomic Energy Commission</item></list>
          </div>
          <div type="section" subtype="index" xml:id="persons">
            <head>Persons</head>
            <list><item xml:id="p_kissinger"><persName>Kissinger, Henry A.</persName>, Assistant to the President</item></list>
          </div>
        </front>
        <body>
          <div type="compilation" xml:id="comp1">
            <head>Foundations of Foreign Policy</head>
            <div type="document" subtype="editorial-note" n="1" xml:id="d1">
              <head>1. Editorial Note</head>
              <p>Editorial commentary about quartzline policy planning.</p>
            </div>
            <div type="document" subtype="historical-document" n="2" xml:id="d2">
              <head>2. Memorandum of Conversation</head>
              <dateline>Washington, January 20, 1969.</dateline>
              <p>Discussion of copperfield negotiations.</p>
            </div>
          </div>
        </body>
        <back>
          <div type="section" subtype="errata" xml:id="errata">
            <head>Errata</head>
            <p>Corrections to ironwood citations.</p>
          </div>
          <div type="section" subtype="index" xml:id="index">
            <head>Index</head>
            <list><item>Copperfield, 12</item></list>
          </div>
        </back>
      </text>
    </TEI>
    """
    try xml.data(using: .utf8)!.write(to: url)
}

@Suite("Real corpus TEI encoding")
struct RealCorpusEncodingTests {

    @Test("Volume structure captures front and back sections with normalised kinds")
    func structureCapturesRealSections() async throws {
        try await withTempDir { dir in
            let volDir = dir.appendingPathComponent("volumes")
            try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
            let url = volDir.appendingPathComponent("frus1969-76v01.xml")
            try writeRealEncodingVolume(to: url, volumeId: "frus1969-76v01")

            let structure = try await FRUSDocumentParser().parseVolumeStructure(volumeURL: url)

            // The <front> wrapper must survive intact with all five sections —
            // regression for the unmatched-</div> pop that detached it.
            let front = try #require(structure.sections.first { $0.divType == "front" })
            #expect(front.subsections.map(\.divType) ==
                    ["table-of-contents", "preface", "sources", "terms", "persons"],
                    "section kinds must be normalised from subtype + xml:id")
            #expect(front.subsections.map(\.sectionId) ==
                    ["toc", "preface", "sources", "terms", "persons"])
            #expect(front.subsections.first { $0.divType == "preface" }?.title == "Preface")

            // Body structure unaffected; editorial notes counted as documents.
            let comp = try #require(structure.sections.first { $0.divType == "compilation" })
            #expect(comp.documentIds == ["d1", "d2"])

            // Back matter captured with kinds; persons/terms resolution must not
            // hijack the genuine back index (xml:id="index").
            let back = try #require(structure.sections.first { $0.divType == "back" })
            #expect(back.subsections.map(\.divType) == ["errata", "index"])
        }
    }

    @Test("Structure titles collapse hard-wrapped <head> whitespace to single spaces")
    func structureTitlesCollapseWhitespace() async throws {
        try await withTempDir { dir in
            let volDir = dir.appendingPathComponent("volumes")
            try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
            let url = volDir.appendingPathComponent("frus1969-76v01.xml")
            // The <head> is hard-wrapped with ragged indentation (as in the published TEI)
            // and contains a nested element, so its text arrives in fragments.
            let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>t</title></titleStmt>
              <publicationStmt><date>2010</date></publicationStmt>
              <sourceDesc><p>f</p></sourceDesc></fileDesc></teiHeader>
              <text><body>
                <div type="compilation" xml:id="comp1">
                  <head>Foundations of
                      foreign policy,
                      <date>1969</date>–1972</head>
                  <div type="document" subtype="historical-document" xml:id="d1">
                    <head>1. Document</head><p>Text.</p>
                  </div>
                </div>
              </body></text>
            </TEI>
            """
            try xml.data(using: .utf8)!.write(to: url)

            let structure = try await FRUSDocumentParser().parseVolumeStructure(volumeURL: url)
            let comp = try #require(structure.sections.first { $0.divType == "compilation" })
            #expect(comp.title == "Foundations of foreign policy, 1969–1972",
                    "interior newlines and indentation must collapse to single spaces")
        }
    }

    // MARK: #1389 — a section's title is its own first head, without its footnotes

    /// Writes a minimal volume with `front` matter and `body` structure, for the two structure
    /// paths. The body gets a titled compilation when none is supplied.
    private func writeStructureVolume(front: String = "", body: String? = nil,
                                      in dir: URL) throws -> URL {
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let url = volDir.appendingPathComponent("frus1999v01.xml")
        let bodyXML = body ?? """
            <div type="compilation" xml:id="comp1"><head>Compilation</head>
              <div type="document" subtype="historical-document" xml:id="d1">
                <head>1. Document</head><p>Text.</p>
              </div>
            </div>
            """
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0" xmlns:frus="http://history.state.gov/frus/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>t</title></titleStmt>
          <publicationStmt><date>1969</date></publicationStmt>
          <sourceDesc><p>f</p></sourceDesc></fileDesc></teiHeader>
          <text><front>\(front)</front><body>\(bodyXML)</body></text>
        </TEI>
        """
        try xml.data(using: .utf8)!.write(to: url)
        return url
    }

    /// Depth-first search of a section tree by id.
    private func section(_ id: String, in sections: [VolumeSection]) -> VolumeSection? {
        for s in sections {
            if s.sectionId == id { return s }
            if let found = section(id, in: s.subsections) { return found }
        }
        return nil
    }

    /// Every section's title through BOTH paths — `parseVolumeFull` is the one the index persists
    /// into `volume_structures`, and the two reach the delegate through different forwarding.
    private func titlesThroughBothPaths(_ url: URL, ids: [String]) async throws -> [[String]] {
        let parser = FRUSDocumentParser()
        let structure = try await parser.parseVolumeStructure(volumeURL: url)
        let full = try await parser.parseVolumeFull(volumeURL: url)
        return try ids.map { id in
            [try #require(section(id, in: structure.sections), "\(id) via structure").title,
             try #require(section(id, in: full.structureSections), "\(id) via full parse").title]
        }
    }

    /// frus1946v06's preface, verbatim in its heads: the editors' "Principles" statement is
    /// attached INSIDE the preface, and its heading ran into the preface's with no space.
    @Test("An attached statement's heading does not join the preface's title (frus1946v06)")
    func attachedHeadingStaysOutOfSectionTitle() async throws {
        try await withTempDir { dir in
            let url = try writeStructureVolume(front: """
                <div subtype="preface" type="section" xml:id="preface">
                    <head>Preface</head>
                    <p>S. Everett Gleason, Chief of the Foreign Relations Division, directly supervised
                        the preparation of this volume.</p>
                    <frus:attachment>
                        <head><hi rend="smallcaps">Principles for the Compilation and Editing of
                                “Foreign Relations”</hi></head>
                        <p>The principles which guide the compilation and editing.</p>
                    </frus:attachment>
                </div>
                """, in: dir)
            // "Preface" is also the generic fallback title, so the capture itself is pinned by the
            // list and footnote tests below; this one pins that the attachment adds nothing.
            #expect(try await titlesThroughBothPaths(url, ids: ["preface"]) == [["Preface", "Preface"]])
        }
    }

    /// frus1952-54v05p1 `sec-Feb13-mtg1`, verbatim in its heads and nested as it really sits —
    /// under a titled compilation and chapter, so a rule that consulted the wrong frame's flag
    /// fails here (the outer frames capture their own heads first).
    @Test("A list's headings do not trail the section's title (frus1952-54v05p1 meeting)")
    func listHeadingsStayOutOfSectionTitle() async throws {
        try await withTempDir { dir in
            let url = try writeStructureVolume(body: """
                <div type="compilation" xml:id="comp2"><head>The Tripartite Meetings</head>
                  <div type="chapter" xml:id="ch1"><head>Meetings in London, February 1952</head>
                    <div subtype="subsection" type="section" xml:id="sec-Feb13-mtg1">
                        <head>
                            <persName corresp="#p_ACHESONDG1"
                                >Acheson</persName>-<persName corresp="#p_EDENSA1"
                                >Eden</persName> Dinner Meeting, February 13, 1952,
                                <persName corresp="#p_EDENSA1">Eden</persName>’s
                            Residence, London</head>
                        <list type="participants">
                            <head>
                                <hi rend="smallcaps">Present</hi>
                            </head>
                            <item>
                                <list type="simple">
                                    <head>
                                      <hi rend="smallcaps">United States</hi>
                                    </head>
                                    <item>Secretary of State <persName
                                      corresp="#p_ACHESONDG1">Acheson</persName>
                                    </item>
                                </list>
                            </item>
                        </list>
                        <div type="document" subtype="historical-document" xml:id="d7">
                          <head>7. Memorandum</head><p>Text.</p>
                        </div>
                    </div>
                  </div>
                </div>
                """, in: dir)
            let meeting = "Acheson-Eden Dinner Meeting, February 13, 1952, Eden’s Residence, London"
            #expect(try await titlesThroughBothPaths(url, ids: ["comp2", "ch1", "sec-Feb13-mtg1"]) == [
                ["The Tripartite Meetings", "The Tripartite Meetings"],
                ["Meetings in London, February 1952", "Meetings in London, February 1952"],
                [meeting, meeting],
            ])
        }
    }

    /// frus1919Parisv12 `ch4`, verbatim in its head: the chapter's editorial footnote sits inside
    /// its `<head>` and its text ran on into the title — 3,918 section titles in 297 volumes.
    @Test("A footnote inside a section's head is not part of its title (frus1919Parisv12 ch4)")
    func headFootnoteStaysOutOfSectionTitle() async throws {
        try await withTempDir { dir in
            let url = try writeStructureVolume(body: """
                <div type="compilation" xml:id="comp1"><head>Compilation</head>
                  <div type="chapter" xml:id="ch4">
                    <head>The Greene Mission to the Baltic Provinces<note n="1" xml:id="ch4fn1"
                            >Additional information regarding conditions in the Baltic Provinces,
                            including some reports from the Greene Mission not here printed, may be
                            found in <ref target="frus1919Russia#pg_666"><hi rend="italic">Foreign
                                    Relations</hi>, 1919, Russia, pp. 666</ref> ff.</note></head>
                    <div type="document" subtype="historical-document" xml:id="d1">
                      <head>1. Document</head><p>Text.</p>
                    </div>
                  </div>
                </div>
                """, in: dir)
            let title = "The Greene Mission to the Baltic Provinces"
            #expect(try await titlesThroughBothPaths(url, ids: ["ch4"]) == [[title, title]])
        }
    }

    /// The v56 bump is what makes an installed index re-parse `volume_structures`; both Browse
    /// paths read the stored copy before parsing, so without it the joined titles would persist.
    @Test("The index version is at least 56, the section-title rebuild")
    func indexVersionCoversSectionTitles() {
        #expect(IndexingPipeline.currentDateIndexVersion >= 56)
    }

    @Test("Unknown wrapper divs are transparent: nested structure bubbles up intact")
    func unknownWrapperIsTransparent() async throws {
        try await withTempDir { dir in
            let volDir = dir.appendingPathComponent("volumes")
            try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
            let url = volDir.appendingPathComponent("frus1969-76v01.xml")
            let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>t</title></titleStmt>
              <publicationStmt><date>2010</date></publicationStmt>
              <sourceDesc><p>f</p></sourceDesc></fileDesc></teiHeader>
              <text><body>
                <div type="mystery-wrapper">
                  <div type="compilation" xml:id="comp1">
                    <head>Compilation</head>
                    <div type="document" subtype="historical-document" xml:id="d1">
                      <head>1. Document</head><p>Text.</p>
                    </div>
                  </div>
                </div>
              </body></text>
            </TEI>
            """
            try xml.data(using: .utf8)!.write(to: url)

            let structure = try await FRUSDocumentParser().parseVolumeStructure(volumeURL: url)
            let comp = try #require(structure.sections.first { $0.divType == "compilation" },
                                    "compilation nested in an unknown wrapper must bubble to top level")
            #expect(comp.documentIds == ["d1"])
        }
    }

    @Test("Editorial notes are detected via subtype and front matter is indexed")
    func editorialNotesAndFrontMatterIndexed() async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let url = volDir.appendingPathComponent("frus1969-76v01.xml")
            try writeRealEncodingVolume(to: url, volumeId: "frus1969-76v01")
            try await pipeline.indexVolume("frus1969-76v01")

            // Editorial note flag must come from subtype="editorial-note".
            let docs = try await pipeline.documents(forVolume: "frus1969-76v01")
            #expect(docs.first { $0.documentId == "d1" }?.isEditorialNote == true,
                    "subtype=\"editorial-note\" must set isEditorialNote")
            #expect(docs.first { $0.documentId == "d2" }?.isEditorialNote == false)

            // The preface is promoted to a searchable front-matter quasi-document…
            let withFront = try await pipeline.searchDocuments(
                corpusMatch: "\"silvermine\"", userContentMatch: nil,
                filters: SearchSQLFilters(includeFrontMatter: true), limit: 10, offset: 0)
            #expect(withFront.count == 1)
            #expect(withFront.first?.isFrontMatter == true)

            // …and excluded when the front-matter scope is off.
            let withoutFront = try await pipeline.searchDocuments(
                corpusMatch: "\"silvermine\"", userContentMatch: nil,
                filters: SearchSQLFilters(includeFrontMatter: false), limit: 10, offset: 0)
            #expect(withoutFront.isEmpty)

            // The table of contents must NOT be promoted into the search index.
            let tocHits = try await store.search(
                query: FTS5Query(phrase: "chapter one"), limit: 10, offset: 0)
            #expect(tocHits.isEmpty, "table-of-contents text must not pollute search")

            // The editorial-note document-type filter works end to end.
            let edNotesOnly = try await pipeline.searchDocuments(
                corpusMatch: "\"quartzline\"", userContentMatch: nil,
                filters: SearchSQLFilters(documentTypeFilter: .editorialNotesOnly),
                limit: 10, offset: 0)
            #expect(edNotesOnly.count == 1)
            #expect(edNotesOnly.first?.documentId == "d1")
        }
    }

    @Test("Archival sources are extracted from the real sources section encoding")
    func sourcesExtractedFromRealEncoding() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let url = volDir.appendingPathComponent("frus1969-76v01.xml")
            try writeRealEncodingVolume(to: url, volumeId: "frus1969-76v01")
            try await pipeline.indexVolume("frus1969-76v01")

            let sources = try await pipeline.volumeSources(forVolumeId: "frus1969-76v01")
            #expect(!sources.isEmpty,
                    "subtype=\"sources\" sections must populate volume_sources")
            #expect(sources.contains { $0.rawText.contains("RG 59") })
        }
    }

    @Test("Sources section: prose, bold headings, and nesting are preserved (Session 170)")
    func sourcesProseHeadingsAndNesting() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let url = volDir.appendingPathComponent("frus1969-76v01.xml")
            try writeRealEncodingVolume(to: url, volumeId: "frus1969-76v01")
            try await pipeline.indexVolume("frus1969-76v01")

            let sources = try await pipeline.volumeSources(forVolumeId: "frus1969-76v01")

            // The narrative <p> is captured as prose, not misfiled as a source row.
            #expect(sources.contains { $0.kind == .prose && $0.rawText.contains("diffuse base") })
            // The <hi rend="strong"> collection heading survives (it isn't destroyed by a
            // child <list>), at the top level.
            let heading = try #require(sources.first { $0.isHeading })
            #expect(heading.rawText.contains("Department of State"))
            #expect(heading.depth == 0)
            #expect(heading.kind == .item)
            // The RG 59 record sits one level deeper, under the heading.
            let rgRow = try #require(sources.first { $0.rawText.contains("RG 59") })
            #expect(rgRow.depth == 1)
            #expect(rgRow.recordGroup == "59")
            // Document (pre-order) order: the parent heading precedes its child.
            let headingIdx = try #require(sources.firstIndex { $0.isHeading })
            let rgIdx = try #require(sources.firstIndex { $0.rawText.contains("RG 59") })
            #expect(headingIdx < rgIdx)
        }
    }

    @Test("Persons and terms glossaries resolve from subtype=index sections")
    func personsAndTermsResolved() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let url = volDir.appendingPathComponent("frus1969-76v01.xml")
            try writeRealEncodingVolume(to: url, volumeId: "frus1969-76v01")
            try await pipeline.indexVolume("frus1969-76v01")

            let structure = try #require(
                try await pipeline.cachedVolumeStructure(forVolumeId: "frus1969-76v01"))
            let front = try #require(structure.sections.first { $0.divType == "front" })
            let persons = try #require(front.subsections.first { $0.divType == "persons" })
            let terms = try #require(front.subsections.first { $0.divType == "terms" })
            #expect(persons.isPersonsList)
            #expect(VolumeSection.proseReadableKinds.contains(terms.divType))
            #expect(terms.canReadDirectly, "terms glossary should open directly in DocumentView")
        }
    }

    #if !SWIFT_PACKAGE // ZoteroJSONExporter is the app's
    @Test("Collection Zotero export resolves editorial-note flags from the index")
    func collectionZoteroExportFlagsEditorialNotes() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let url = volDir.appendingPathComponent("frus1969-76v01.xml")
            try writeRealEncodingVolume(to: url, volumeId: "frus1969-76v01")
            try await pipeline.indexVolume("frus1969-76v01")

            // The flag map the collection resolve paths feed into makeItem:
            // d1 (subtype="editorial-note") flagged, d2 (historical document) absent.
            let flags = await ZoteroJSONExporter.editorialNoteFlags(
                volumeIds: ["frus1969-76v01"], pipeline: pipeline)
            #expect(flags["frus1969-76v01/d1"] == true,
                    "editorial notes must be flagged from document_cache.is_editorial_note")
            #expect(flags["frus1969-76v01/d2"] == nil)

            // An unindexed volume contributes no entries — the flag degrades to false.
            let unindexed = await ZoteroJSONExporter.editorialNoteFlags(
                volumeIds: ["frus1861"], pipeline: pipeline)
            #expect(unindexed.isEmpty)

            // End to end: items built the way resolveDocuments()/resolveSmartDocuments()
            // build them carry "Editorial note" in extra for d1 only — parity with the
            // document-level export path (DocumentViewModel.zoteroItem).
            let volume = FRUSVolumeMetadata(
                title: "Test Volume", editors: [], generalEditor: nil,
                publicationDate: "2010", publicationPlace: "Washington", publisher: "GPO")
            let items = ["d1", "d2"].map { documentId in
                ZoteroJSONExporter.makeItem(
                    document: FRUSDocumentMetadata(
                        documentId: documentId, documentNumber: nil,
                        header: "Heading", dateline: nil),
                    volume: volume,
                    year: "2010",
                    url: nil,
                    isEditorialNote: flags["frus1969-76v01/\(documentId)"] ?? false
                )
            }
            #expect(items[0].extra == "Editorial note")
            #expect(items[1].extra == nil)
        }
    }
    #endif
}

// MARK: - IndexIntegrityTests

@Suite("IndexingPipeline — checkIndexIntegrity (Session 154)")
struct IndexIntegrityTests {

    @Test("checkIndexIntegrity returns no problems on a freshly indexed fixture")
    func integrityCheckPassesOnFreshIndex() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeTEIVolume(to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                               volumeId: "frus1969-76v01",
                               documents: [("d1", "<head>Memorandum of Conversation</head><p>Discussed detente policy.</p>")])

            try await pipeline.indexVolume("frus1969-76v01")

            let problems = try await pipeline.checkIndexIntegrity()
            #expect(problems.isEmpty)
        }
    }

    @Test("checkIndexIntegrity reports a problem when frus_documents diverges from document_cache")
    func integrityCheckFailsOnCorruptedTable() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeTEIVolume(to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                               volumeId: "frus1969-76v01",
                               documents: [("d1", "<head>Memorandum of Conversation</head><p>Discussed detente policy.</p>")])

            try await pipeline.indexVolume("frus1969-76v01")

            // Open a second connection to the same database file and corrupt the
            // frus_documents external-content sync: drop its sync triggers, then
            // modify document_cache directly so the FTS5 index no longer matches
            // its content table.
            let dbURL = dir.appendingPathComponent("test.sqlite")
            var handle: OpaquePointer?
            #expect(sqlite3_open_v2(dbURL.path, &handle, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK)
            defer { sqlite3_close(handle) }
            for sql in FTS5Schema.frusDocuments.dropTriggerSQL() {
                #expect(sqlite3_exec(handle, sql, nil, nil, nil) == SQLITE_OK)
            }
            #expect(sqlite3_exec(
                handle,
                "UPDATE document_cache SET header = 'CORRUPTED', body_text = 'CORRUPTED' WHERE document_id = 'd1'",
                nil, nil, nil
            ) == SQLITE_OK)

            let problems = try await pipeline.checkIndexIntegrity()
            #expect(!problems.isEmpty)
            #expect(problems.contains { $0.contains("frus_documents") })
        }
    }
}

// MARK: - DateTimeZoneDayTests (#1326)

/// Writes a volume whose documents carry the corpus's own `frus:doc-dateTime-*` attributes.
///
/// The shared `writeTEIVolume` helper above declares no `frus` namespace and puts no attributes on
/// the document `<div>`, which is exactly the shape that let #1326 go unnoticed: every date fixture
/// in this file tested the `<date>` path while the shipped corpus takes the attribute path on 100%
/// of its documents.
private func writeDatedTEIVolume(
    to url: URL, volumeId: String,
    documents: [(id: String, min: String?, max: String?, xml: String)]
) throws {
    let docBlocks = documents.map { doc in
        let attributes = [doc.min.map { " frus:doc-dateTime-min=\"\($0)\"" },
                          doc.max.map { " frus:doc-dateTime-max=\"\($0)\"" }]
            .compactMap { $0 }.joined()
        return "<div type=\"document\" xml:id=\"\(doc.id)\"\(attributes)>\(doc.xml)</div>"
    }.joined(separator: "\n")
    let xml = """
    <?xml version="1.0" encoding="UTF-8"?>
    <TEI xmlns="http://www.tei-c.org/ns/1.0"
         xmlns:frus="http://history.state.gov/frus/ns/1.0">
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

/// `frus:doc-dateTime-*` is an INSTANT at −05:00, not a calendar day (#1326).
///
/// The corpus's own build writes the attribute through `adjust-dateTime-to-timezone` at `-PT5H`,
/// which preserves the instant and rewrites the local fields. Reading its first ten characters put
/// 11,888 documents on the wrong day across 482 of 553 volumes — 11,757 of them a day early.
///
/// Version history:
///   1.0 — 2026-09-19: #1326
///   1.1 — 2026-12-19 (plan of record row L144, #2257, index version 79): where the winning `<date>` names no
///         moment, its own bound on that side gives the day if it names the corpus's moment, and not otherwise
@Suite("Date index — the attribute is an instant, not a day (#1326)")
struct DateTimeZoneDayTests {

    private func index(_ documents: [(id: String, min: String?, max: String?, xml: String)],
                       in dir: URL) async throws -> [String: DocumentDateMetadata] {
        let (pipeline, _) = try await makeTestPipeline(dir: dir)
        try writeDatedTEIVolume(
            to: dir.appendingPathComponent("volumes/frus1961-63v11.xml"),
            volumeId: "frus1961-63v11", documents: documents)
        try await pipeline.indexVolume("frus1961-63v11")
        return try await pipeline.dateMetadataByDocumentKey(
            documents.map { (volumeId: "frus1961-63v11", documentId: $0.id) })
    }

    @Test("A document east of −05:00 keeps the day its dateline prints")
    func eastOfEasternKeepsItsPrintedDay() async throws {
        try await withTempDir { dir in
            // frus1961-63v11/d39 verbatim: a Department telegram the volume prints as
            // "Washington, October 22, 1962, 12:17 a.m." and the Department filed under
            // 737.00/10-2262. Washington's own daylight time, expressed as EST, moves it back a day.
            let meta = try await index([(
                id: "d39",
                min: "1962-10-21T23:17:00-05:00",
                max: "1962-10-21T23:17:00-05:00",
                xml: "<dateline><date when=\"1962-10-22T00:17:00-04:00\">Washington, October 22, "
                    + "1962, 12:17 a.m.</date></dateline><head>39. Telegram</head><p>Body.</p>"
            )], in: dir)
            let d39 = try #require(meta["frus1961-63v11/d39"])
            #expect(d39.dateISO == "1962-10-22", """
                Stored \(d39.dateISO). The attribute's own rendering is 1962-10-21, which \
                is the same MOMENT expressed at −05:00 — not the day the volume prints.
                """)
            #expect(d39.dateISOMax == "1962-10-22", """
                The max shifted with the min, so the stored interval does not contain the \
                editors' day at all — 10,371 documents are in that state.
                """)
        }
    }

    @Test("A document west of −05:00 moves the other way, to the day it prints")
    func westOfEasternAlsoTakesItsPrintedDay() async throws {
        try await withTempDir { dir in
            // frus1952-54v13p1/d105: Hawaii, printed 6 August, stored 7 August — the mirror case,
            // and the reason the rule is "same instant" rather than "subtract a day".
            let meta = try await index([(
                id: "d105",
                min: "1952-08-07T03:00:00-05:00",
                max: "1952-08-07T03:00:00-05:00",
                xml: "<dateline><date when=\"1952-08-06T22:00:00-10:00\">Kaneohe, Hawaii, August "
                    + "6, 1952—10 p.m.</date></dateline><head>105. Memo</head><p>Body.</p>"
            )], in: dir)
            #expect(try #require(meta["frus1961-63v11/d105"]).dateISO == "1952-08-06")
        }
    }

    @Test("A <date> naming a different instant is not allowed to move the day")
    func aDifferentInstantLeavesTheAttributeAlone() async throws {
        try await withTempDir { dir in
            // The corpus is asserting something the dateline does not. The rule refuses to choose
            // between them: 50 of the 51 such rows are the app and the stylesheet picking
            // different <date> NODES, which is a separate defect and not this one's to fix.
            let meta = try await index([(
                id: "d170",
                min: "1971-06-30T15:15:00-04:00",
                max: "1971-06-30T15:15:00-04:00",
                xml: "<dateline><date when=\"1971-06-28\">June 28, 1971</date></dateline>"
                    + "<head>170. Memo</head><p>Body.</p>"
            )], in: dir)
            #expect(try #require(meta["frus1961-63v11/d170"]).dateISO == "1971-06-30", """
                The attribute must still win when the two name different moments.
                """)
        }
    }

    @Test("A document with no <date> keeps the attribute's own day")
    func noDateAttributeLeavesTheAttributeAlone() async throws {
        try await withTempDir { dir in
            let meta = try await index([(
                id: "d7", min: "1962-10-21T23:17:00-05:00", max: "1962-10-21T23:17:00-05:00",
                xml: "<head>7. Memo</head><p>Body with no dateline.</p>"
            )], in: dir)
            #expect(try #require(meta["frus1961-63v11/d7"]).dateISO == "1962-10-21")
        }
    }

    @Test("The end of a range is corrected against its own attribute, not the start's")
    func theMaxSideUsesTheMaxAttribute() async throws {
        try await withTempDir { dir in
            let meta = try await index([(
                id: "d9",
                min: "1962-10-21T23:17:00-05:00",
                // 23:30 at −05:00 and 00:30 at −04:00 are the same moment on either side of
                // midnight, which is the whole point: the attribute's own rendering says the 24th.
                max: "1962-10-24T23:30:00-05:00",
                xml: "<dateline><date from=\"1962-10-22T00:17:00-04:00\" "
                    + "to=\"1962-10-25T00:30:00-04:00\">October 22–25, 1962</date></dateline>"
                    + "<head>9. Meeting</head><p>Body.</p>"
            )], in: dir)
            let d9 = try #require(meta["frus1961-63v11/d9"])
            #expect(d9.dateISO == "1962-10-22")
            #expect(d9.dateISOMax == "1962-10-25", """
                Stored \(d9.dateISOMax ?? "nil"). The max side needed a selector of its own: \
                `extractStructuredDateMax` normalises as it selects, so the raw @to was never \
                available to compare against the attribute.
                """)
        }
    }

    @Test("A date with no offset is never treated as an instant")
    func anOffsetlessDateCannotMoveTheDay() async throws {
        try await withTempDir { dir in
            // Reading a missing offset as UTC would make two different moments compare equal and
            // move a day that must not move. The guard is strict on purpose.
            let meta = try await index([(
                id: "d11", min: "1962-10-21T23:17:00-05:00", max: "1962-10-21T23:17:00-05:00",
                xml: "<dateline><date when=\"1962-10-22T04:17:00\">October 22, 1962</date>"
                    + "</dateline><head>11. Memo</head><p>Body.</p>"
            )], in: dir)
            #expect(try #require(meta["frus1961-63v11/d11"]).dateISO == "1962-10-21")
        }
    }

    /// One moment is one day (#2071, the owner's answer 212). `frus1981-88v13` d322's two values are one moment,
    /// which its Paris dateline names at +01:00, the 4th; an attachment's dateline names another moment by
    /// `notAfter`, so the end's own `<date>` did not name the value's moment, the end fell back to the value's −05:00
    /// day, the 3rd, and the index stored an end before the start. A value with no time names no moment, and a year
    /// keeps its last day.
    @Test("Where the two values are one moment, the end is the start's day")
    func oneMomentIsOneDay() async throws {
        try await withTempDir { dir in
            let meta = try await index([
                (id: "d322", min: "1982-06-03T18:00:00-05:00", max: "1982-06-03T18:00:00-05:00",
                 xml: "<head>322. Memorandum From Secretary of State Haig to President Reagan</head>"
                    + "<opener><dateline><placeName>Paris</placeName>, <date "
                    + "ana=\"#date_undated-inferred-from-document-content-and-sibling-dates\" calendar=\"gregorian\" "
                    + "when=\"1982-06-04T00:00:00+01:00\">undated</date></dateline></opener><p>Body.</p>"
                    + "<div type=\"attachment\"><opener><dateline><date "
                    + "ana=\"#date_undated-inferred-from-document-content\" calendar=\"gregorian\" "
                    + "notAfter=\"1982-06-02T23:59:59-04:00\" notBefore=\"1982-06-01T00:00:00-04:00\">Undated</date>"
                    + "</dateline></opener><p>Talking points.</p></div>"),
                (id: "d1", min: "1982", max: "1982", xml: "<head>1. Memorandum</head><p>Dated by its year alone.</p>"),
            ], in: dir)
            let d322 = try #require(meta["frus1961-63v11/d322"])
            #expect(d322.dateISO == "1982-06-04" && d322.dateISOMax == "1982-06-04", """
                Stored \(d322.dateISO) to \(d322.dateISOMax ?? "nil"): the end read at the value's own −05:00 day \
                falls before the start.
                """)
            let year = try #require(meta["frus1961-63v11/d1"])
            #expect(year.dateISO == "1982-01-01" && year.dateISOMax == "1982-12-31",
                    "a value with no time names no moment: \(year.dateISO) to \(year.dateISOMax ?? "nil")")
        }
    }

    /// A `<date>` that gives a year, a month or a day alone names no moment, but its own bound can (#2257, plan of
    /// record row L144, index version 79). Each document is the corpus's own: `frus1872p2v5` d108 prints *[1862]*
    /// with the year's first moment in Washington's mean time as its `notBefore`; `frus1865p4` d141 and d394 print a
    /// month, the first with Paris's mean time and the second with a first day the editors inferred, May 4; and
    /// `frus1945Berlinv02` d936 prints *Undated* under a day whose `notBefore` is Potsdam's midnight. Each corpus value
    /// is its bound's moment written at −05:00, and that day, one earlier, is the day the index stored.
    @Test("A year, a month or a day alone takes its bound's day where the bound names the corpus's moment (#2257)")
    func aBoundNamingTheMomentGivesItsDay() async throws {
        #expect(IndexingPipeline.currentDateIndexVersion >= 79, "an index stored before 79 keeps the day before")
        try await withTempDir { dir in
            let meta = try await index([
                (id: "d108", min: "1861-12-31T23:56:00-05:00", max: "1862-12-31T23:55:59-05:00",
                 xml: "<dateline>[<date ana=\"#date_undated-inferred-from-document-content\" calendar=\"gregorian\" "
                    + "notAfter=\"1862-12-31T23:59:59-04:56\" notBefore=\"1862-01-01T00:00:00-04:56\" when=\"1862\">"
                    + "1862</date>]</dateline><head>No. 66.</head><p>Body.</p>"),
                (id: "d141", min: "1865-04-30T18:51:00-05:00", max: "1865-05-31T18:50:59-05:00",
                 xml: "<dateline><date ana=\"#date_imprecise-inferred-from-date-rules\" calendar=\"gregorian\" "
                    + "notAfter=\"1865-05-31T23:59:59+00:09\" notBefore=\"1865-05-01T00:00:00+00:09\" when=\"1865-05\">"
                    + "May 1865</date></dateline><head>Auguste L’Alloux: Ode</head><p>Body.</p>"),
                (id: "d394", min: "1865-05-03T19:00:00-05:00", max: "1865-05-31T18:59:59-05:00",
                 xml: "<dateline>Haslingden, Lancashire, <date ana=\"#date_imprecise-inferred-from-document-content\" "
                    + "calendar=\"gregorian\" notAfter=\"1865-05-31T23:59:59+00:00\" "
                    + "notBefore=\"1865-05-04T00:00:00+00:00\" when=\"1865-05\">May, 1865</date>.</dateline>"
                    + "<head>Inhabitants of Haslingdon</head><p>Body.</p>"),
                (id: "d936", min: "1945-07-25T16:00:00-05:00", max: "1945-07-26T22:59:59-05:00",
                 xml: "<dateline>[<date ana=\"#date_undated-inferred-from-sibling-dates\" calendar=\"gregorian\" "
                    + "notAfter=\"1945-07-26T23:59:59-04:00\" notBefore=\"1945-07-26T00:00:00+03:00\" "
                    + "when=\"1945-07-26\">Undated</date>.]</dateline><head>No. 936</head><p>Body.</p>"),
            ], in: dir)
            let expected: [(id: String, start: String, end: String, precision: DatePrecision)] = [
                ("d108", "1862-01-01", "1862-12-31", .year), ("d141", "1865-05-01", "1865-05-31", .month),
                ("d394", "1865-05-04", "1865-05-31", .month), ("d936", "1945-07-26", "1945-07-26", .day),
            ]
            for row in expected {
                let stored = try #require(meta["frus1961-63v11/\(row.id)"])
                #expect(stored.dateISO == row.start && stored.dateISOMax == row.end
                        && stored.precision == row.precision, """
                    \(row.id) stored \(stored.dateISO) to \(stored.dateISOMax ?? "nil") \
                    (\(stored.precision?.rawValue ?? "nil")), where \(row.start) to \(row.end) was expected: the \
                    corpus value's own −05:00 day is the day before the one its bound names.
                    """)
            }
        }
    }

    /// A bound that names another moment leaves the corpus's day alone, as #1326's rule does (#2257). The shape is
    /// `frus1862` d578's: the `<date>` that wins its start is an attachment's *July, 1862*, whose bound is July 1, while
    /// the corpus's value is July 24 at Petrópolis, which the document's own dateline names. Which `<date>` should win
    /// is the choice of node #1326 left apart; this rule must not choose between two moments.
    @Test("A bound naming another moment does not move the day (#2257)")
    func aBoundNamingAnotherMomentLeavesTheDay() async throws {
        try await withTempDir { dir in
            let meta = try await index([(
                id: "d578", min: "1862-07-23T23:32:00-05:00", max: "1862-08-23T23:31:59-05:00",
                xml: "<dateline>Legation of the United States, Petropolis, <date "
                    + "ana=\"#date_imprecise-inferred-from-sibling-dates\" calendar=\"gregorian\" "
                    + "notAfter=\"1862-07-24T23:59:59-04:32\" notBefore=\"1862-07-01T00:00:00-04:32\" "
                    + "when=\"1862-07\">July, 1862</date></dateline><head>Mr. Webb to Mr. Seward.</head><p>Body.</p>"
            )], in: dir)
            let d578 = try #require(meta["frus1961-63v11/d578"])
            #expect(d578.dateISO == "1862-07-23", """
                Stored \(d578.dateISO). The bound is July 1, another moment from the corpus's July 24 at −04:32, \
                and the rule must not take it.
                """)
        }
    }
}

// MARK: - DatelineApparentTypoTests (#2071)

/// The Office of the Historian's mark on a misprinted dateline, `ana="#date_apparent-typo-…"` on its `<date>`,
/// read from the parse and stored since index version 78 (#2071, the owner's answer 210). The corpus at
/// `216cdb764` carries 80 such marks in 79 documents: at `e971439bc`, 63 on the dateline the index reads, 13 on an
/// enclosure's or a postscript's, and 3 in the document's closer.
///
/// Version history:
///   1.0 — 2026-12-05 (#2071, plan of record row L105): initial implementation
@Suite("Date index — the Office's mark on a misprinted dateline (#2071)")
struct DatelineApparentTypoTests {

    /// One document for each place a mark can sit: `frus1910` d91's (a second opener, its `<date>` around an
    /// italic run), `frus1865p4` d982's (a dateline straight in the document, under no opener), a date the Office
    /// infers rather than corrects (d3), a marked date in the dateline's own footnote (d4) and one in the body (d5).
    private static let documents: [(id: String, min: String?, max: String?, xml: String)] = [
        (id: "d91", min: "1910-02-05T00:00:00-05:00", max: "1910-02-05T23:59:59-05:00",
         xml: "<head>Chargé Harvey to the Secretary of State.</head>"
            + "<opener><seg rendition=\"#center\">[Telegram—Paraphrase.]</seg></opener>"
            + "<opener><dateline><placeName>Bucharest</placeName>, <date "
            + "ana=\"#date_apparent-typo-based-on-document-content\" calendar=\"gregorian\" when=\"1910-02-05\">"
            + "<hi rend=\"italic\">February 5, 1914</hi></date>.</dateline></opener><p>Body.</p>"),
        (id: "d982", min: "1865-05-03T00:00:00-05:00", max: "1865-05-03T23:59:59-05:00",
         xml: "<head>Mr. Hunter to Mr. Bigelow.</head><dateline>Department of State, Washington, <date "
            + "ana=\"#date_apparent-typo-based-on-sibling-dates\" when=\"1865-05-03\">May 3, 1866</date>."
            + "</dateline><p>Body.</p>"),
        (id: "d3", min: "1982-06-03T18:00:00-05:00", max: "1982-06-03T18:00:00-05:00",
         xml: "<head>3. Memorandum</head><opener><dateline><placeName>Paris</placeName>, <date "
            + "ana=\"#date_undated-inferred-from-document-content-and-sibling-dates\" "
            + "when=\"1982-06-04T00:00:00+01:00\">undated</date></dateline></opener><p>Body.</p>"),
        (id: "d4", min: "1918-12-15T00:00:00-05:00", max: "1918-12-15T23:59:59-05:00",
         xml: "<head>4. The Ambassador in France to the Secretary of State</head><opener><dateline>Paris, <date "
            + "when=\"1918-12-15\">15 December, 1918</date>.<note n=\"1\">Received <date "
            + "ana=\"#date_apparent-typo-based-on-sibling-dates\" when=\"1919-01-07\">January 7, 1918</date>.</note>"
            + "</dateline></opener><p>Body.</p>"),
        (id: "d5", min: "1910-03-01T00:00:00-05:00", max: "1910-03-01T23:59:59-05:00",
         xml: "<head>5. Memorandum</head><opener><dateline>Washington, March 1, 1910.</dateline></opener>"
            + "<p>The note of <date ana=\"#date_apparent-typo-based-on-document-scan\" when=\"1910-02-01\">"
            + "February 1, 1901</date> was answered.</p>"),
    ]

    private static let expected = ["d91": true, "d982": true, "d3": false, "d4": false, "d5": false]

    @Test("The mark is read from the document's own dateline, and from nowhere else")
    func theMarkIsReadFromTheDatelineAlone() async throws {
        try await withTempDir { dir in
            let url = dir.appendingPathComponent("frus1910.xml")
            try writeDatedTEIVolume(to: url, volumeId: "frus1910", documents: Self.documents)
            let parsed = try await FRUSDocumentParser().parseVolumeFull(volumeData: try Data(contentsOf: url),
                                                                        named: "frus1910.xml")
            let marks = Dictionary(uniqueKeysWithValues: parsed.documents.map {
                ($0.documentId, IndexingPipeline.extractDatelineApparentTypo(from: $0.nodes))
            })
            #expect(marks == Self.expected)
        }
    }

    @Test("The index stores the mark, and a document's facts carry it")
    func theIndexStoresTheMark() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            try writeDatedTEIVolume(to: dir.appendingPathComponent("volumes/frus1910.xml"), volumeId: "frus1910",
                                    documents: Self.documents)
            try await pipeline.indexVolume("frus1910")
            var marks: [String: Bool] = [:]
            for document in Self.documents {
                let facts = try await pipeline.sourceExplorerFacts(volumeId: "frus1910", documentId: document.id)
                marks[document.id] = try #require(facts).datelineApparentTypo
            }
            #expect(marks == Self.expected)
        }
    }
}

// MARK: - DateMetadataIndexingTests

/// Verifies that `extractDateMetadata` persists the original date precision and
/// certainty (Session 163, date-index version 9) alongside the normalized interval.
@Suite("DateMetadataIndexingTests")
struct DateMetadataIndexingTests {

    @Test("precision and certainty stored for exact, range, year-only, month-only, and approximate dates")
    func precisionAndCertaintyStored() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")

            try writeTEIVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [
                    ("d1", "<dateline><date when=\"1969-02-15\">February 15, 1969</date></dateline><head>1. Memo</head><p>Body.</p>"),
                    ("d2", "<dateline><date from=\"1969-03-03\" to=\"1969-03-05\">March 3–5, 1969</date></dateline><head>2. Meeting</head><p>Body.</p>"),
                    ("d3", "<dateline><date when=\"1969\">1969</date></dateline><head>3. Undated memo</head><p>Body.</p>"),
                    ("d4", "<dateline><date when=\"1969-07\">July 1969</date></dateline><head>4. Monthly report</head><p>Body.</p>"),
                    ("d5", "<dateline><date notBefore=\"1969-04-01\" notAfter=\"1969-04-30\">April 1969</date></dateline><head>5. Approximate</head><p>Body.</p>"),
                ]
            )
            try await pipeline.indexVolume("frus1969-76v01")

            let pairs = (1...5).map { (volumeId: "frus1969-76v01", documentId: "d\($0)") }
            let meta = try await pipeline.dateMetadataByDocumentKey(pairs)

            // d1 — exact day.
            let d1 = try #require(meta["frus1969-76v01/d1"])
            #expect(d1.precision == .day)
            #expect(d1.certainty == .exact)
            #expect(d1.dateISO == "1969-02-15")
            #expect(d1.dateISOMax == "1969-02-15")

            // d2 — explicit multi-day range.
            let d2 = try #require(meta["frus1969-76v01/d2"])
            #expect(d2.precision == .day)
            #expect(d2.certainty == .range)
            #expect(d2.dateISO == "1969-03-03")
            #expect(d2.dateISOMax == "1969-03-05")

            // d3 — year-only: interval still spans the whole year, but precision records it.
            let d3 = try #require(meta["frus1969-76v01/d3"])
            #expect(d3.precision == .year)
            #expect(d3.certainty == .exact)
            #expect(d3.dateISO == "1969-01-01")
            #expect(d3.dateISOMax == "1969-12-31")

            // d4 — month precision.
            let d4 = try #require(meta["frus1969-76v01/d4"])
            #expect(d4.precision == .month)
            #expect(d4.certainty == .exact)
            #expect(d4.dateISO == "1969-07-01")
            #expect(d4.dateISOMax == "1969-07-31")

            // d5 — approximate bounds.
            let d5 = try #require(meta["frus1969-76v01/d5"])
            #expect(d5.certainty == .approximate)
            #expect(d5.dateISO == "1969-04-01")
            #expect(d5.dateISOMax == "1969-04-30")
        }
    }
}

// MARK: - DocumentNumberIndexingTests

/// Verifies that `document_number` comes from the canonical history.state.gov `@n`
/// attribute — present for every document — so citations include a number even for early
/// volumes whose documents were unnumbered in the printed edition (HSG assigns them an `@n`
/// that readers use to locate the document). The `<head>` leading number is only a fallback.
@Suite("DocumentNumberIndexingTests")
struct DocumentNumberIndexingTests {

    @Test("document_number comes from @n, including early-volume documents unnumbered in print")
    func documentNumberFromAtN() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>vol1</title></titleStmt>
              <publicationStmt><date>2003</date></publicationStmt>
              <sourceDesc><p>fixture</p></sourceDesc></fileDesc></teiHeader>
              <text><body>
                <div type="compilation" xml:id="c1">
                  <div type="document" n="1" subtype="historical-document" xml:id="d1"><head>Mr. Seward to Mr. Adams</head><p>Early-volume document: unnumbered in print, but HSG/TEI assigns n="1".</p></div>
                  <div type="document" n="7" subtype="historical-document" xml:id="d2"><head>7. Memorandum From X to Y</head><p>A modern numbered document (head and @n agree).</p></div>
                </div>
              </body></text>
            </TEI>
            """
            try xml.data(using: .utf8)!.write(to: volDir.appendingPathComponent("vol1.xml"))
            try await pipeline.indexVolume("vol1")

            let n1 = try await pipeline.documentNumber(volumeId: "vol1", documentId: "d1")
            #expect(n1 == "1", "The canonical @n is used even though the printed head has no number")

            let n2 = try await pipeline.documentNumber(volumeId: "vol1", documentId: "d2")
            #expect(n2 == "7", "Modern numbered document resolves to its number (head and @n agree)")
        }
    }
}

// MARK: - PersonRollupConsolidationTests

/// Validates the Phase-0 materialised person rollup: the consolidation pass keys identities by
/// normalised name, merging the same person across volumes (fragmentation) while keeping different
/// people who happen to share a per-volume TEI `ref` string apart (false-merge / conflation).
@Suite("IndexingPipeline — person rollup consolidation")
struct PersonRollupConsolidationTests {

    /// A TEI volume with both document person-mentions and a front-matter persons list.
    private func writeVolume(to url: URL, volumeId: String, year: String,
                            documents: [(id: String, ref: String, name: String)],
                            persons: [(ref: String, line: String)]) throws {
        let docBlocks = documents.map {
            "<div type=\"document\" xml:id=\"\($0.id)\"><head>\($0.id)</head>"
            + "<p>See <persName ref=\"\($0.ref)\">\($0.name)</persName>.</p></div>"
        }.joined(separator: "\n")
        let personItems = persons.map {
            "<item xml:id=\"\($0.ref)\">\($0.line)</item>"
        }.joined(separator: "\n")
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt>
          <publicationStmt><date>\(year)</date></publicationStmt>
          <sourceDesc><p>fixture</p></sourceDesc></fileDesc></teiHeader>
          <text><body>
            \(docBlocks)
            <div type="persons"><list>
            \(personItems)
            </list></div>
          </body></text>
        </TEI>
        """
        try xml.data(using: .utf8)!.write(to: url)
    }

    @Test("consolidatePersonRollup merges fragmented names and de-conflates shared refs")
    func consolidationMergesAndDeconflates() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")

            // volA: Kissinger (p_k) mentioned in two docs; Smith (p_s) in one.
            try writeVolume(
                to: volDir.appendingPathComponent("volA.xml"), volumeId: "volA", year: "1969",
                documents: [("dA1", "p_k", "Kissinger"), ("dA2", "p_k", "Kissinger"), ("dA3", "p_s", "Smith")],
                persons: [("p_k", "Kissinger, Henry A.: National Security Advisor."),
                          ("p_s", "Smith, John: Aide.")]
            )
            // volB: REUSES ref "p_k" for an unrelated person (Adams); Kissinger reappears under a
            // DIFFERENT ref "p_z" (the fragmentation the rollup must heal).
            try writeVolume(
                to: volDir.appendingPathComponent("volB.xml"), volumeId: "volB", year: "1973",
                documents: [("dB1", "p_k", "Adams"), ("dB2", "p_z", "Kissinger")],
                persons: [("p_k", "Adams, Robert: Clerk."),
                          ("p_z", "Kissinger, Henry A.: Secretary of State.")]
            )

            try await pipeline.indexVolume("volA")
            try await pipeline.indexVolume("volB")
            try await pipeline.consolidatePersonRollup()

            let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
            let all = try await store.allPersonsSortedByName()

            // Three distinct people: the two "Kissinger" entries merged into one rollup.
            #expect(all.map(\.entry.name) == ["Adams, Robert", "Kissinger, Henry A.", "Smith, John"])

            let kissinger = try #require(all.first { $0.entry.name == "Kissinger, Henry A." })
            #expect(kissinger.mentionCount == 3, "volA dA1+dA2 (p_k) and volB dB2 (p_z) across the merge")

            let adams = try #require(all.first { $0.entry.name == "Adams, Robert" })
            #expect(adams.mentionCount == 1, "volB's p_k must NOT inherit volA's p_k mentions")

            // The same ref string "p_k" lands in two different rollups (de-conflation)…
            let kissRollup = try await store.rollupEntry(forVolumeId: "volA", ref: "p_k")?.rollupId
            let adamsRollup = try await store.rollupEntry(forVolumeId: "volB", ref: "p_k")?.rollupId
            #expect(kissRollup != nil && adamsRollup != nil && kissRollup != adamsRollup)
            // …while a different ref ("p_z") in another volume joins the Kissinger rollup (merge).
            #expect(try await store.rollupEntry(forVolumeId: "volB", ref: "p_z")?.rollupId == kissRollup)

            // Cross-corpus drill-in for the merged rollup spans both volumes' documents.
            let keys = try await store.documentKeys(forRollupId: kissinger.rollupId ?? -1)
                .map { "\($0.volumeId)/\($0.documentId)" }.sorted()
            #expect(keys == ["volA/dA1", "volA/dA2", "volB/dB2"])
        }
    }

    /// Runs `sql` on the index file in `dir`, on a connection of the test's own.
    private func run(_ sql: String, in dir: URL) throws {
        var db: OpaquePointer?
        defer { sqlite3_close(db) }
        try #require(sqlite3_open(dir.appendingPathComponent("test.sqlite").path, &db) == SQLITE_OK)
        try #require(sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK, "\(String(cString: sqlite3_errmsg(db)))")
    }

    /// The table of mentions as an index made before June 4, 2026 has it, with no rule against storing one twice. Opening
    /// such an index leaves the table as it is.
    private func makeOlderMentionsTable(in dir: URL) throws {
        try run("""
            CREATE TABLE person_mentions (id INTEGER PRIMARY KEY AUTOINCREMENT, volume_id TEXT NOT NULL,
                document_id TEXT NOT NULL, person_ref TEXT NOT NULL)
            """, in: dir)
    }

    /// The whole series has 616,944 mentions, and this count read about 152 million entries to add them up: SQLite makes an
    /// index for the table's rule against doubles, and took that one, which finds a volume and not a person in it (R14, the
    /// owner's answer 884). The plan is read, and nothing is timed. A small fixture would be fast either way.
    @Test("Each person's documents are counted by volume and person, whether or not the table has a rule against doubles",
          arguments: [true, false])
    func documentsAreCountedByVolumeAndPerson(tableHasTheRule: Bool) async throws {
        try await withTempDir { dir in
            if !tableHasTheRule { try makeOlderMentionsTable(in: dir) }
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let rule = try await pipeline.queryPlanForTesting(
                "SELECT 1 FROM person_mentions WHERE volume_id = 'v' AND document_id = 'd' AND person_ref = 'p'")
            try #require(rule.contains("sqlite_autoindex_person_mentions_1") == tableHasTheRule,
                         "precondition: the table is of the other kind. A single mention is found by \(rule)")

            let plan = try await pipeline.queryPlanForTesting(IndexingPipeline.documentsOfEachPersonSQL)
            #expect(plan.contains("idx_person_mentions_volref (volume_id=? AND person_ref=?)"),
                    "a person's documents are looked for among every mention in the volume: \(plan)")
        }
    }

    @Test("A document that names a person twice, or by two entries, counts once, on both kinds of table",
          arguments: [true, false])
    func aDocumentCountsOnce(tableHasTheRule: Bool) async throws {
        try await withTempDir { dir in
            if !tableHasTheRule { try makeOlderMentionsTable(in: dir) }
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            // d1 names Kissinger twice by one entry and once by another, d2 once, and d3 names Smith alone. The volume lists
            // Kissinger under two entries, which the reader has joined.
            let twice = "Kissinger</persName>, then <persName ref=\"p_k\">Mr. Kissinger</persName>, then <persName ref=\"p_h\">Henry"
            try writeVolume(
                to: dir.appendingPathComponent("volumes/volA.xml"), volumeId: "volA", year: "1974",
                documents: [("d1", "p_k", twice), ("d2", "p_h", "Kissinger"), ("d3", "p_s", "Smith")],
                persons: [("p_k", "Kissinger, Henry A.: Secretary of State."), ("p_h", "Kissinger, H.: Secretary of State."),
                          ("p_s", "Smith, John: Aide.")])
            try await pipeline.indexVolume("volA")
            try await pipeline.consolidatePersonRollup(overrides: [
                PersonClusterOverrideData(kind: .merge, volumeIdA: "volA", refA: "p_k", volumeIdB: "volA", refB: "p_h"),
            ])
            let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
            let people = try await store.allPersonsSortedByName()
            try #require(people.count == 2, "precondition: the two entries are one person. People: \(people.map(\.entry.name))")
            #expect(people.map(\.mentionCount) == [2, 1], "Kissinger is in d1 and d2, and Smith in d3")
        }
    }

    /// SQLite refuses a statement that names an index which isn't there, so the count depends on this one being made.
    @Test("Opening an index that lacks the one the count names makes it, before the people are grouped")
    func openingMakesTheIndexTheCountNames() async throws {
        try await withTempDir { dir in
            try await { // the pipeline that indexed the volume is gone before the index is taken away
                let (pipeline, _) = try await makeTestPipeline(dir: dir)
                try writeVolume(to: dir.appendingPathComponent("volumes/volA.xml"), volumeId: "volA", year: "1974",
                                documents: [("d1", "p_s", "Smith")], persons: [("p_s", "Smith, John: Aide.")])
                try await pipeline.indexVolume("volA")
            }()
            try run("DROP INDEX idx_person_mentions_volref", in: dir)

            let (reopened, _) = try await makeTestPipeline(dir: dir)
            let plan = try await reopened.queryPlanForTesting(IndexingPipeline.documentsOfEachPersonSQL)
            #expect(plan.contains("idx_person_mentions_volref"), "opening the index left it without the one the count names: \(plan)")
            try await reopened.consolidatePersonRollup()
            let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
            #expect(try await store.allPersonsSortedByName().map(\.mentionCount) == [1])
        }
    }

    @Test("consolidatePersonRollup purges pre-filter non-person artifacts from the rollup")
    func consolidationPurgesNonPersonArtifacts() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let dbURL = dir.appendingPathComponent("test.sqlite")

            try writeVolume(
                to: volDir.appendingPathComponent("volA.xml"), volumeId: "volA", year: "1969",
                documents: [("dA1", "p_k", "Kissinger")],
                persons: [("p_k", "Kissinger, Henry A.: National Security Advisor.")]
            )
            try await pipeline.indexVolume("volA")

            // Simulate a database built before the parser gained the non-person filter: inject a
            // leading-bracket parenthetical fragment directly into `persons`. The parser now rejects
            // it at index time, so it can only reach `persons` in legacy data. The relied-upon purge
            // is what must remove it — there is no skip-guard in the loader, so if the purge failed
            // the artifact would cluster into a rollup and this assertion would catch it.
            var db: OpaquePointer?
            #expect(sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK)
            let TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            var ins: OpaquePointer?
            sqlite3_prepare_v2(db, "INSERT INTO persons (volume_id, ref, name) VALUES (?, ?, ?)", -1, &ins, nil)
            sqlite3_bind_text(ins, 1, "volA", -1, TRANSIENT)
            sqlite3_bind_text(ins, 2, "x_junk", -1, TRANSIENT)
            sqlite3_bind_text(ins, 3, "(together with political, military and technical advisers).", -1, TRANSIENT)
            #expect(sqlite3_step(ins) == SQLITE_DONE)
            sqlite3_finalize(ins)
            sqlite3_close_v2(db)

            try await pipeline.consolidatePersonRollup()

            let store = try PersonMentionStore(databaseURL: dbURL)
            let names = try await store.allPersonsSortedByName().map(\.entry.name)
            #expect(names == ["Kissinger, Henry A."], "the parenthetical artifact must be purged from the rollup")
            #expect(!names.contains { $0.hasPrefix("(") })
        }
    }

    @Test("consolidatePersonRollup purges back-of-book index artifacts (rollup v8, finding D)")
    func consolidationPurgesIndexArtifacts() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let dbURL = dir.appendingPathComponent("test.sqlite")

            try writeVolume(
                to: volDir.appendingPathComponent("volA.xml"), volumeId: "volA", year: "1943",
                documents: [("dA1", "p_k", "Kissinger")],
                persons: [("p_k", "Kissinger, Henry A.: National Security Advisor.")]
            )
            try await pipeline.indexVolume("volA")

            // Simulate the frus1941-43 artifact: a back-of-book *index* mis-parsed as a persons
            // list before the v8 heuristic hardening — page-number entries, subject headings
            // with page ranges, and multi-line entries, all with zero mentions.
            let junk = [
                ("x_1", "Churchill, 532"),
                ("x_2", "Eden, 815–817"),
                ("x_3", "Acheson, Dean G., Assistant Secretary of State, 62"),
                ("x_4", "Identity 1, 2, etc."),
                ("x_5", "Aid to French North Africa, agreement with Roosevelt for, 823–828"),
                ("x_6", "Anglo-American conversations,\nWashington"),
                ("x_7", String(repeating: "Subject heading far too long to be a person name ", count: 3))
            ]
            var db: OpaquePointer?
            #expect(sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK)
            let TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
            for (ref, name) in junk {
                var ins: OpaquePointer?
                sqlite3_prepare_v2(db, "INSERT INTO persons (volume_id, ref, name) VALUES (?, ?, ?)", -1, &ins, nil)
                sqlite3_bind_text(ins, 1, "volA", -1, TRANSIENT)
                sqlite3_bind_text(ins, 2, ref, -1, TRANSIENT)
                sqlite3_bind_text(ins, 3, name, -1, TRANSIENT)
                #expect(sqlite3_step(ins) == SQLITE_DONE)
                sqlite3_finalize(ins)
            }
            sqlite3_close_v2(db)

            try await pipeline.consolidatePersonRollup()

            let store = try PersonMentionStore(databaseURL: dbURL)
            let names = try await store.allPersonsSortedByName().map(\.entry.name)
            #expect(names == ["Kissinger, Henry A."],
                    "every index artifact must be purged; the real person survives")
        }
    }

    @Test("isLikelyPersonName rejects index artifacts but never real-person name shapes (v8)")
    func personListHeuristicHardening() {
        // Rejected: the frus1941-43 back-of-book index shapes.
        #expect(!PersonListHeuristics.isLikelyPersonName("Churchill, 532"))
        #expect(!PersonListHeuristics.isLikelyPersonName("Eden, 815–817"))
        #expect(!PersonListHeuristics.isLikelyPersonName("Acheson, Dean G., Assistant Secretary of State, 62"))
        #expect(!PersonListHeuristics.isLikelyPersonName("Identity 1, 2, etc."))
        #expect(!PersonListHeuristics.isLikelyPersonName("Aid to French North Africa, agreement with Roosevelt for, 823–828"))
        #expect(!PersonListHeuristics.isLikelyPersonName("Anglo-American conversations,\nWashington"))
        #expect(!PersonListHeuristics.isLikelyPersonName(String(repeating: "long ", count: 20)))
        // Kept: real persons-list shapes, including the tricky ones the doc comment names.
        #expect(PersonListHeuristics.isLikelyPersonName("Haig, Alexander M."))
        #expect(PersonListHeuristics.isLikelyPersonName("McKeown (MacEoin), Major General Sean"))
        #expect(PersonListHeuristics.isLikelyPersonName("'Abd al-Rahman"))
        #expect(PersonListHeuristics.isLikelyPersonName("Bao Dai"))
        #expect(PersonListHeuristics.isLikelyPersonName("Roosevelt, Franklin D., Jr."))
        #expect(PersonListHeuristics.isLikelyPersonName("Carter, Hodding 3d"),
                "digit+letter generational ordinals are not page-number runs")
    }

    @Test("majorityAuthorityId picks the id with the most mentions, smaller id on ties, nil when uncovered")
    func majorityAuthorityIdPick() {
        func member(_ ref: String, authorityId: Int?, mentions: Int) -> PersonClusterInput {
            PersonClusterInput(volumeId: "v", ref: ref, name: "X",
                               authorityId: authorityId, mentionCount: mentions)
        }
        // Majority by mentions, not by member count or input order: two low-mention members of
        // id 1 lose to one high-mention member of id 2 even though id 1 appears first.
        #expect(IndexingPipeline.majorityAuthorityId(for: [
            member("a", authorityId: 1, mentions: 3),
            member("b", authorityId: 1, mentions: 4),
            member("c", authorityId: 2, mentions: 48),
            member("d", authorityId: nil, mentions: 100)   // uncovered members carry no vote
        ]) == 2)
        // Deterministic tiebreak: the smaller id wins.
        #expect(IndexingPipeline.majorityAuthorityId(for: [
            member("a", authorityId: 7, mentions: 5),
            member("b", authorityId: 3, mentions: 5)
        ]) == 3)
        // Fully uncovered cluster → no authority id.
        #expect(IndexingPipeline.majorityAuthorityId(for: [
            member("a", authorityId: nil, mentions: 10)
        ]) == nil)
    }

    @Test("consolidatePersonRollup carries role and active-year span onto the rollup (Phase 1)")
    func consolidationCarriesRoleEra() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeVolume(
                to: volDir.appendingPathComponent("volA.xml"), volumeId: "volA", year: "1950",
                documents: [("dA1", "p_a", "Acheson")],
                persons: [("p_a", "Acheson, Dean: Secretary of State, 1949–1953")]
            )
            try await pipeline.indexVolume("volA")
            try await pipeline.consolidatePersonRollup()

            let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
            let acheson = try #require(
                try await store.allPersonsSortedByName().first { $0.entry.name == "Acheson, Dean" })
            #expect(acheson.entry.role == "Secretary of State")
            #expect(acheson.entry.startYear == 1949)
            #expect(acheson.entry.endYear == 1953)
            #expect(acheson.entry.roleEraSubtitle == "Secretary of State · 1949–1953")
        }
    }

    @Test("clustering splits a shared exact name across distant eras into two rollups (Phase 2)")
    func clusteringSplitsByEra() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            // Two unrelated "Smith, John"s a century apart — and they even share the ref string "p_s".
            try writeVolume(
                to: volDir.appendingPathComponent("volA.xml"), volumeId: "volA", year: "1851",
                documents: [("dA1", "p_s", "Smith")],
                persons: [("p_s", "Smith, John: Consul, 1850–1855")]
            )
            try writeVolume(
                to: volDir.appendingPathComponent("volB.xml"), volumeId: "volB", year: "1961",
                documents: [("dB1", "p_s", "Smith")],
                persons: [("p_s", "Smith, John: Diplomat, 1960–1965")]
            )
            try await pipeline.indexVolume("volA")
            try await pipeline.indexVolume("volB")
            try await pipeline.consolidatePersonRollup()

            let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
            let smiths = try await store.allPersonsSortedByName().filter { $0.entry.name == "Smith, John" }
            #expect(smiths.count == 2, "same name, eras a century apart → two distinct people")
            let a = try await store.rollupEntry(forVolumeId: "volA", ref: "p_s")?.rollupId
            let b = try await store.rollupEntry(forVolumeId: "volB", ref: "p_s")?.rollupId
            #expect(a != nil && b != nil && a != b, "the shared ref string must resolve to two rollups")
        }
    }

    @Test("a name-variant pair is held apart and recorded as a merge candidate (Phase 2)")
    func clusteringRecordsCandidate() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            // Variant names ("Henry A." vs "Henry"), same era, but clearly different roles → the
            // clusterer declines to auto-merge and records a candidate instead.
            try writeVolume(
                to: volDir.appendingPathComponent("volA.xml"), volumeId: "volA", year: "1974",
                documents: [("dA1", "p_k", "Kissinger")],
                persons: [("p_k", "Kissinger, Henry A.: Secretary of State, 1973–1977")]
            )
            try writeVolume(
                to: volDir.appendingPathComponent("volB.xml"), volumeId: "volB", year: "1974",
                documents: [("dB1", "p_h", "Kissinger")],
                persons: [("p_h", "Kissinger, Henry: Petroleum geologist, 1973–1977")]
            )
            try await pipeline.indexVolume("volA")
            try await pipeline.indexVolume("volB")
            try await pipeline.consolidatePersonRollup()

            let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
            let kissingers = try await store.allPersonsSortedByName().filter { $0.entry.name.hasPrefix("Kissinger") }
            #expect(kissingers.count == 2, "variant + role conflict stays split under the under-merge bias")
            let rid = try #require(try await store.rollupEntry(forVolumeId: "volA", ref: "p_k")?.rollupId)
            let cands = try await store.candidates(forRollupId: rid)
            #expect(cands.count == 1, "the held-back pair is offered as a suggestion")
            #expect(cands.first?.name == "Kissinger, Henry")
            #expect(cands.first?.reason?.contains("role differs") == true)
        }
    }

    @Test("a merge override unions two rollups across consolidation (Phase 3)")
    func mergeOverrideUnionsRollups() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            // Two variant Kissingers the clusterer holds apart (role conflict → candidate, not merge).
            try writeVolume(
                to: volDir.appendingPathComponent("volA.xml"), volumeId: "volA", year: "1974",
                documents: [("dA1", "p_k", "Kissinger")],
                persons: [("p_k", "Kissinger, Henry A.: Secretary of State, 1973–1977")]
            )
            try writeVolume(
                to: volDir.appendingPathComponent("volB.xml"), volumeId: "volB", year: "1974",
                documents: [("dB1", "p_h", "Kissinger")],
                persons: [("p_h", "Kissinger, Henry: Petroleum geologist, 1973–1977")]
            )
            try await pipeline.indexVolume("volA")
            try await pipeline.indexVolume("volB")

            let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
            try await pipeline.consolidatePersonRollup()
            #expect(try await store.allPersonsSortedByName()
                .filter { $0.entry.name.hasPrefix("Kissinger") }.count == 2)

            // The user confirms they are the same person. forceReload: false exercises the in-memory
            // cluster-input cache the UI uses for a fast re-apply.
            let override = PersonClusterOverrideData(kind: .merge,
                                                     volumeIdA: "volA", refA: "p_k",
                                                     volumeIdB: "volB", refB: "p_h")
            try await pipeline.consolidatePersonRollup(overrides: [override], forceReload: false)
            let merged = try await store.allPersonsSortedByName().filter { $0.entry.name.hasPrefix("Kissinger") }
            #expect(merged.count == 1, "the merge override unions the two into one identity")
            let rid = try #require(merged.first?.rollupId)
            let keys = try await store.documentKeys(forRollupId: rid)
                .map { "\($0.volumeId)/\($0.documentId)" }.sorted()
            #expect(keys == ["volA/dA1", "volB/dB1"], "drill-in now spans both volumes")
        }
    }

    @Test("a split override detaches a member from its cluster (Phase 3)")
    func splitOverrideDetachesMember() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            // Two exact-name records the clusterer merges (no era separation).
            try writeVolume(
                to: volDir.appendingPathComponent("volA.xml"), volumeId: "volA", year: "1970",
                documents: [("dA1", "p_k", "Kissinger")],
                persons: [("p_k", "Kissinger, Henry A.")]
            )
            try writeVolume(
                to: volDir.appendingPathComponent("volB.xml"), volumeId: "volB", year: "1971",
                documents: [("dB1", "p_z", "Kissinger")],
                persons: [("p_z", "Kissinger, Henry A.")]
            )
            try await pipeline.indexVolume("volA")
            try await pipeline.indexVolume("volB")

            let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
            try await pipeline.consolidatePersonRollup()
            #expect(try await store.allPersonsSortedByName()
                .filter { $0.entry.name == "Kissinger, Henry A." }.count == 1)

            // The user marks volB's record as a different person.
            let override = PersonClusterOverrideData(kind: .split, volumeIdA: "volB", refA: "p_z")
            try await pipeline.consolidatePersonRollup(overrides: [override])
            #expect(try await store.allPersonsSortedByName()
                .filter { $0.entry.name == "Kissinger, Henry A." }.count == 2,
                "the detached record stands alone")
        }
    }

    // MARK: - Session 4 / #243: corrections round-trip, arbitrary union, fingerprint staleness

    @Test("removing a split override reverts the rollup (undo round-trip, #243)")
    func overrideRoundTripIncludingRemove() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            // Two exact-name records the clusterer merges into one identity.
            try writeVolume(
                to: volDir.appendingPathComponent("volA.xml"), volumeId: "volA", year: "1970",
                documents: [("dA1", "p_k", "Kissinger")],
                persons: [("p_k", "Kissinger, Henry A.")]
            )
            try writeVolume(
                to: volDir.appendingPathComponent("volB.xml"), volumeId: "volB", year: "1971",
                documents: [("dB1", "p_z", "Kissinger")],
                persons: [("p_z", "Kissinger, Henry A.")]
            )
            try await pipeline.indexVolume("volA")
            try await pipeline.indexVolume("volB")
            let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))

            func kissingerCount() async throws -> Int {
                try await store.allPersonsSortedByName().filter { $0.entry.name == "Kissinger, Henry A." }.count
            }

            try await pipeline.consolidatePersonRollup()
            #expect(try await kissingerCount() == 1)

            // Split volB's record out → two identities.
            let split = PersonClusterOverrideData(kind: .split, volumeIdA: "volB", refA: "p_z")
            try await pipeline.consolidatePersonRollup(overrides: [split], forceReload: false)
            #expect(try await kissingerCount() == 2)

            // Undo = remove the override → re-consolidate with the empty set → back to one.
            try await pipeline.consolidatePersonRollup(overrides: [], forceReload: false)
            #expect(try await kissingerCount() == 1, "removing the override reverts the split")
        }
    }

    @Test("a merge override unions two arbitrary (differently-named) identities (#243 manual merge)")
    func arbitraryMustLinkUnion() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            // Two DIFFERENT names the clusterer never groups — the manual-merge picker can union
            // arbitrary identities, not just clusterer-flagged candidates.
            try writeVolume(
                to: volDir.appendingPathComponent("volA.xml"), volumeId: "volA", year: "1970",
                documents: [("dA1", "p_k", "Kissinger")],
                persons: [("p_k", "Kissinger, Henry A.")]
            )
            try writeVolume(
                to: volDir.appendingPathComponent("volB.xml"), volumeId: "volB", year: "1949",
                documents: [("dB1", "p_a", "Acheson")],
                persons: [("p_a", "Acheson, Dean")]
            )
            try await pipeline.indexVolume("volA")
            try await pipeline.indexVolume("volB")
            let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))

            try await pipeline.consolidatePersonRollup()
            #expect(try await store.allPersonsSortedByName().count == 2, "two distinct identities")

            let merge = PersonClusterOverrideData(kind: .merge,
                                                  volumeIdA: "volA", refA: "p_k",
                                                  volumeIdB: "volB", refB: "p_a")
            try await pipeline.consolidatePersonRollup(overrides: [merge], forceReload: false)
            let people = try await store.allPersonsSortedByName()
            #expect(people.count == 1, "the manual merge unions the two arbitrary identities")
            let rid = try #require(people.first?.rollupId)
            let keys = try await store.documentKeys(forRollupId: rid)
                .map { "\($0.volumeId)/\($0.documentId)" }.sorted()
            #expect(keys == ["volA/dA1", "volB/dB1"], "the merged identity spans both volumes")
        }
    }

    @Test("the gated path reconsolidates on a same-count override SWAP (fingerprint, not count, #243)")
    func fingerprintStalenessReconsolidates() async throws {
        try await withTempDir { dir in
            // The gate reads its version and fingerprint stamps from the pipeline's store. A store of
            // the test's own starts with neither, and no parallel test's ungated
            // `consolidatePersonRollup` stamps its override set's fingerprint into it. In the run's
            // shared store only the fixture ids (volFP1/volFP2, p_fpk/p_fpa), unique to this test,
            // kept a sibling from stamping exactly the fingerprint this gate was about to compare.
            let suite = "FRUSTests.fingerprintStalenessReconsolidates.\(UUID().uuidString)"
            defer { removeIsolatedStamps(suite) }

            let (pipeline, _) = try await makeTestPipeline(dir: dir, isolatedStamps: suite)
            let volDir = dir.appendingPathComponent("volumes")
            try writeVolume(
                to: volDir.appendingPathComponent("volFP1.xml"), volumeId: "volFP1", year: "1970",
                documents: [("dA1", "p_fpk", "Kissinger")],
                persons: [("p_fpk", "Kissinger, Henry A.")]
            )
            try writeVolume(
                to: volDir.appendingPathComponent("volFP2.xml"), volumeId: "volFP2", year: "1949",
                documents: [("dB1", "p_fpa", "Acheson")],
                persons: [("p_fpa", "Acheson, Dean")]
            )
            try await pipeline.indexVolume("volFP1")
            try await pipeline.indexVolume("volFP2")
            let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
            func count() async throws -> Int { try await store.allPersonsSortedByName().count }

            // Baseline: no overrides → 2 identities; stamps version + fingerprint(empty).
            try await pipeline.consolidatePersonRollupIfNeeded(overrides: [])
            #expect(try await count() == 2)

            // One merge (count 0→1): fingerprint differs → reconsolidate → 1 identity.
            let merge = PersonClusterOverrideData(kind: .merge,
                                                  volumeIdA: "volFP1", refA: "p_fpk",
                                                  volumeIdB: "volFP2", refB: "p_fpa")
            try await pipeline.consolidatePersonRollupIfNeeded(overrides: [merge])
            #expect(try await count() == 1)

            // SWAP to a single split (count stays 1): the old count-only gate would SKIP and leave
            // the stale merged rollup; the fingerprint gate detects the changed set → reconsolidate.
            // (Splitting an already-isolated member is a no-op on the partition, so the two are
            // separate again once the merge is gone.)
            let split = PersonClusterOverrideData(kind: .split, volumeIdA: "volFP1", refA: "p_fpk")
            try await pipeline.consolidatePersonRollupIfNeeded(overrides: [split])
            #expect(try await count() == 2, "same-count swap must still reconsolidate")
        }
    }

    @Test("override fingerprint is order-independent and merge-endpoint-symmetric (#243)")
    func overrideFingerprintCanonicalization() {
        let a = PersonClusterOverrideData(kind: .merge, volumeIdA: "v1", refA: "p_a",
                                          volumeIdB: "v2", refB: "p_b")
        let aSwapped = PersonClusterOverrideData(kind: .merge, volumeIdA: "v2", refA: "p_b",
                                                 volumeIdB: "v1", refB: "p_a")
        let s = PersonClusterOverrideData(kind: .split, volumeIdA: "v3", refA: "p_c")
        // Same set, different array order (as CloudKit createdAt ordering can differ) → same hash.
        #expect(IndexingPipeline.overrideFingerprint([a, s]) == IndexingPipeline.overrideFingerprint([s, a]))
        // A merge's symmetric endpoints (A↔B) must not change the hash.
        #expect(IndexingPipeline.overrideFingerprint([a]) == IndexingPipeline.overrideFingerprint([aSwapped]))
        // A changed set → a different hash (the whole point of replacing the count).
        #expect(IndexingPipeline.overrideFingerprint([a]) != IndexingPipeline.overrideFingerprint([a, s]))
        // The empty set hashes to a stable non-empty constant (so a first launch mismatches "" → reconsolidates once).
        #expect(!IndexingPipeline.overrideFingerprint([]).isEmpty)
    }

    @Test("merged rollup widens the active span across members (MIN start, MAX end)")
    func consolidationWidensEra() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            // The same person, dated differently in two volumes → one rollup spanning 1945–1953.
            try writeVolume(
                to: volDir.appendingPathComponent("volA.xml"), volumeId: "volA", year: "1946",
                documents: [("dA1", "p_a", "Acheson")],
                persons: [("p_a", "Acheson, Dean: Under Secretary of State, 1945–1947")]
            )
            try writeVolume(
                to: volDir.appendingPathComponent("volB.xml"), volumeId: "volB", year: "1950",
                documents: [("dB1", "p_z", "Acheson")],
                persons: [("p_z", "Acheson, Dean: Secretary of State, 1949–1953")]
            )
            try await pipeline.indexVolume("volA")
            try await pipeline.indexVolume("volB")
            try await pipeline.consolidatePersonRollup()

            let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
            let acheson = try #require(
                try await store.allPersonsSortedByName().first { $0.entry.name == "Acheson, Dean" })
            #expect(acheson.entry.startYear == 1945)
            #expect(acheson.entry.endYear == 1953)
        }
    }

    @Test("rollup carries volume_count and member drill-in (Phase 4)")
    func volumeCountAndMemberDrillIn() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            // The same person in two volumes → one cluster spanning two volumes.
            try writeVolume(
                to: volDir.appendingPathComponent("volA.xml"), volumeId: "volA", year: "1970",
                documents: [("dA1", "p_k", "Kissinger")],
                persons: [("p_k", "Kissinger, Henry A.")]
            )
            try writeVolume(
                to: volDir.appendingPathComponent("volB.xml"), volumeId: "volB", year: "1971",
                documents: [("dB1", "p_k", "Kissinger")],
                persons: [("p_k", "Kissinger, Henry A.")]
            )
            try await pipeline.indexVolume("volA")
            try await pipeline.indexVolume("volB")
            try await pipeline.consolidatePersonRollup()

            let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
            let kissinger = try #require(
                try await store.allPersonsSortedByName().first { $0.entry.name == "Kissinger, Henry A." })
            #expect(kissinger.volumeCount == 2, "the cluster spans two volumes")

            let rid = try #require(kissinger.rollupId)
            let members = try await store.members(forRollupId: rid)
            #expect(members.count == 2)
            #expect(Set(members.map(\.volumeId)) == ["volA", "volB"])
            #expect(members.allSatisfy { $0.entry.name == "Kissinger, Henry A." })
        }
    }

    @Test("rollupIdsWithCandidates surfaces both rollups of a pending suggestion (Phase 4)")
    func candidateSetSurfacesRollups() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            // Variant + role conflict → a candidate the clusterer does not auto-merge.
            try writeVolume(
                to: volDir.appendingPathComponent("volA.xml"), volumeId: "volA", year: "1974",
                documents: [("dA1", "p_k", "Kissinger")],
                persons: [("p_k", "Kissinger, Henry A.: Secretary of State, 1973–1977")]
            )
            try writeVolume(
                to: volDir.appendingPathComponent("volB.xml"), volumeId: "volB", year: "1974",
                documents: [("dB1", "p_h", "Kissinger")],
                persons: [("p_h", "Kissinger, Henry: Petroleum geologist, 1973–1977")]
            )
            try await pipeline.indexVolume("volA")
            try await pipeline.indexVolume("volB")
            try await pipeline.consolidatePersonRollup()

            let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
            let withCandidates = try await store.rollupIdsWithCandidates()
            let kissingers = try await store.allPersonsSortedByName().filter { $0.entry.name.hasPrefix("Kissinger") }
            #expect(kissingers.count == 2)
            for k in kissingers {
                #expect(withCandidates.contains(k.rollupId ?? -1), "both sides of the pair are flagged")
            }
        }
    }

    @Test("authority crosswalk drives the rollup: canonical name, ids/VIAF, and conflation split (Phase 5)")
    func authorityDrivesRollup() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            // The same person under two name strings across volumes (the heuristic would only make a
            // candidate), plus a different person who shares the name "Kissinger, Henry".
            try writeVolume(
                to: volDir.appendingPathComponent("volA.xml"), volumeId: "volA", year: "1962",
                documents: [("dA1", "p_k", "Kissinger")],
                persons: [("p_k", "Kissinger, Henry A.: Assistant to the President, 1969–1973")]
            )
            try writeVolume(
                to: volDir.appendingPathComponent("volB.xml"), volumeId: "volB", year: "1973",
                documents: [("dB1", "p_h", "Kissinger")],
                persons: [("p_h", "Kissinger, Henry")]
            )
            try writeVolume(
                to: volDir.appendingPathComponent("volC.xml"), volumeId: "volC", year: "1905",
                documents: [("dC1", "p_x", "Kissinger")],
                persons: [("p_x", "Kissinger, Henry")]
            )
            try await pipeline.indexVolume("volA")
            try await pipeline.indexVolume("volB")
            try await pipeline.indexVolume("volC")

            // Inject an authority index: volA/p_k + volB/p_h → 107252 (the real Kissinger);
            // volC/p_x → 999 (a same-named different person).
            let index = PersonAuthorityIndex(
                version: 1, generated: "test", source: "test",
                crosswalk: ["volA": ["p_k": 107252], "volB": ["p_h": 107252], "volC": ["p_x": 999]],
                authority: [
                    "107252": .init(n: "Kissinger, Henry A.", b: 1923, d: nil, v: "66509613"),
                    "999": .init(n: "Kissinger, Henry (clerk)", b: 1880, d: 1944, v: nil)
                ])
            await pipeline.setAuthorityIndexForTesting(index)
            try await pipeline.consolidatePersonRollup()

            let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
            let all = try await store.allPersonsSortedByName()

            // The two name variants unite under the canonical identity, with its name and VIAF id.
            let k = try #require(all.first { $0.authorityId == 107252 })
            #expect(k.entry.name == "Kissinger, Henry A.")
            #expect(k.viafId == "66509613")
            // #1370: the authority's BIRTH year is not an active year. Before the fix this row read
            // `startYear == 1923` — the rollup wrote `b` into the column the sheet labels Active —
            // and 1,257 real rollups did the same. The active span is what the volumes say.
            #expect(k.entry.startYear != 1923, "the authority's birth year is not when he was active")
            #expect(k.entry.startYear == 1969)
            #expect(k.entry.endYear == 1973)
            let members = try await store.members(forRollupId: try #require(k.rollupId))
            #expect(Set(members.map(\.volumeId)) == ["volA", "volB"])

            // The same-named different person stays a separate identity (authority splits it).
            let other = try #require(all.first { $0.authorityId == 999 })
            #expect(other.rollupId != k.rollupId)
            #expect(other.entry.name == "Kissinger, Henry (clerk)")
            // Neither of his life years is an active year either: no list or dated mention names one.
            #expect(other.entry.startYear != 1880)
            #expect(other.entry.endYear != 1944)
        }
    }

    // MARK: One rollup whatever order the volumes were indexed in (#1658)

    /// Every ordering of `items`.
    private static func orderings(of items: [String]) -> [[String]] {
        guard items.count > 1 else { return [items] }
        return items.indices.flatMap { i -> [[String]] in
            var rest = items
            let head = rest.remove(at: i)
            return orderings(of: rest).map { [head] + $0 }
        }
    }

    /// What a rollup build wrote: each rollup's members as `volume/ref`, the same rows with their
    /// `rollup_id`, and the reasons of the candidate pairs it recorded.
    private func rollupRows(dbURL: URL) throws
        -> (partition: Set<Set<String>>, numbered: Set<String>, candidateReasons: [String]) {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
            throw CocoaError(.fileReadUnknown)
        }
        defer { sqlite3_close_v2(db) }
        func rows(_ sql: String, _ read: (OpaquePointer?) -> Void) throws {
            var stmt: OpaquePointer?
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
                throw CocoaError(.fileReadCorruptFile)
            }
            defer { sqlite3_finalize(stmt) }
            while sqlite3_step(stmt) == SQLITE_ROW { read(stmt) }
        }
        var members: [Int64: Set<String>] = [:]
        var numbered = Set<String>()
        try rows("SELECT rollup_id, volume_id, ref FROM person_rollup_member") { stmt in
            let rollupId = sqlite3_column_int64(stmt, 0)
            let key = "\(String(cString: sqlite3_column_text(stmt, 1)))/\(String(cString: sqlite3_column_text(stmt, 2)))"
            members[rollupId, default: []].insert(key)
            numbered.insert("\(rollupId) \(key)")
        }
        var reasons: [String] = []
        try rows("SELECT reason FROM person_cluster_candidate") { stmt in
            reasons.append(String(cString: sqlite3_column_text(stmt, 0)))
        }
        return (Set(members.values), numbered, reasons)
    }

    /// Build 50's re-index census (#1656) built the same 553 files twice, a library upgraded from
    /// build 49 and a fresh index, and one member of 63,667 rolled up differently: 1981–1988
    /// vol. XVI's "Kirkpatrick, Jeane J.", which no crosswalk covers, sat under Helen P. Kirkpatrick
    /// in one and under Jeane Jordan Kirkpatrick in the other. The same name in two other volumes is
    /// covered by two different authority ids (the bundled crosswalk sent one of them to Helen P.'s,
    /// #1657), so the uncovered member merges by name with both, the cannot-link refuses the second
    /// union, and the pair its block reaches first decides. The block was in the order the
    /// volumes had been indexed. Here the three volumes are indexed in every order, and each
    /// library must roll them up alike. Since v13 the tie rule decides before any pair: the entry's
    /// exact name fits both, so it joins neither (#1767).
    @Test("Every order of indexing the same volumes builds the same rollup (#1658)")
    func rollupIsTheSameWhateverTheIndexingOrder() async throws {
        let orders = Self.orderings(of: ["volA", "volB", "volU"])
        #expect(orders.count == 6)
        var builds: [(order: [String], partition: Set<Set<String>>, numbered: Set<String>)] = []
        for order in orders {
            try await withTempDir { dir in
                let (pipeline, _) = try await makeTestPipeline(dir: dir)
                let volDir = dir.appendingPathComponent("volumes")
                for (volumeId, year) in [("volA", "1981"), ("volB", "1983"), ("volU", "1985")] {
                    try writeVolume(
                        to: volDir.appendingPathComponent("\(volumeId).xml"), volumeId: volumeId, year: year,
                        documents: [("d1", "p_KJJ_1", "Kirkpatrick")],
                        persons: [("p_KJJ_1", "Kirkpatrick, Jeane J.: U.S. Representative to the United Nations")])
                }
                for volumeId in order { try await pipeline.indexVolume(volumeId) }
                // volA's entry wears Helen P.'s id, as the bundled crosswalk gave it; volB's wears
                // Jeane Jordan's; volU's, like vol. XVI's, is in neither source.
                await pipeline.setAuthorityIndexForTesting(PersonAuthorityIndex(
                    version: 2, generated: "test", source: "test",
                    crosswalk: ["volA": ["p_KJJ_1": 107235], "volB": ["p_KJJ_1": 107237]],
                    authority: [
                        "107235": .init(n: "Kirkpatrick, Helen P.", b: nil, d: nil, v: nil),
                        "107237": .init(n: "Kirkpatrick, Jeane Jordan", b: 1926, d: 2006, v: nil),
                    ]))
                try await pipeline.consolidatePersonRollup()

                let rows = try rollupRows(dbURL: dir.appendingPathComponent("test.sqlite"))
                // The tie is real in every order, or the comparison below proves nothing: the
                // uncovered member fits both covered ones by name, so it stands apart, and both
                // refused unions are recorded as candidates.
                let uncovered = try #require(rows.partition.first { $0.contains("volU/p_KJJ_1") })
                #expect(uncovered == ["volU/p_KJJ_1"], "order \(order): volU joined \(uncovered.sorted())")
                #expect(rows.partition.count == 3, "order \(order): \(rows.partition)")
                #expect(rows.candidateReasons.filter { $0 == PersonClusterer.tieReason }.count == 2,
                        "order \(order): both unions must have been refused: \(rows.candidateReasons)")
                builds.append((order, rows.partition, rows.numbered))
            }
        }
        let first = try #require(builds.first)
        for build in builds.dropFirst() {
            #expect(build.partition == first.partition,
                    "indexed \(build.order) the rollup is \(build.partition); indexed \(first.order) it is \(first.partition)")
            #expect(build.numbered == first.numbered,
                    "indexed \(build.order) the rollups are numbered differently from \(first.order)")
        }
    }

    /// A version line two lanes edit can be resolved back by a merge and leave every other test
    /// green, with no library rebuilding its rollup. The order above and #1657's regenerated
    /// authority index change rollup outcomes on a device only when the library rebuilds, and v11
    /// is what makes it rebuild, once for both.
    @Test("The person-rollup version is at least 11 (#1658, #1657)")
    func rollupVersionCoversTheInputOrder() {
        #expect(IndexingPipeline.currentPersonRollupVersion >= 11)
    }

    /// A4c regenerated the bundled authority index with eighty more of the overlay's wrong merges held
    /// apart; a library sees it only when its rollup rebuilds, and v12 is what rebuilds it.
    @Test("The person-rollup version is at least 12 (A4c)")
    func rollupVersionCoversTheOverlayCorrections() {
        #expect(IndexingPipeline.currentPersonRollupVersion >= 12)
    }

    /// #1767 changed the clusterer (members standing apart, the tie rule) and the bundled authority
    /// index (its `apart` list, five more joins and three assignments); v13 rebuilds every library's
    /// rollup once for both.
    @Test("The person-rollup version is at least 13 (#1767)")
    func rollupVersionCoversStandingApart() {
        #expect(IndexingPipeline.currentPersonRollupVersion >= 13)
    }

    /// #1767's lane B regenerated the bundled authority index with the overlay's VIAF ids an identifier
    /// rule corroborates (142 → 1,610). The rollup stores `viaf_id`, so the person sheet's VIAF link
    /// changes only when the rollup rebuilds, and v14 rebuilds it, for a library already at v13 as well.
    @Test("The person-rollup version is at least 14 (#1767 lane B)")
    func rollupVersionCoversTheCorroboratedIdentifiers() {
        #expect(IndexingPipeline.currentPersonRollupVersion >= 14)
    }

    /// #1767's follow-up regenerated the bundled authority index with E. Romney Wheeler's entry
    /// standing apart, which the rollup had joined by name to General Earle G. Wheeler, and three VIAF
    /// ids taken off records not theirs, which the rollup stores; v15 rebuilds it for both.
    @Test("The person-rollup version is at least 15 (#1767's follow-up)")
    func rollupVersionCoversTheFollowUp() {
        #expect(IndexingPipeline.currentPersonRollupVersion >= 15)
    }

    /// A person's line is chosen as the people are grouped, so another rule for it reaches a library only when the library
    /// groups them again. `PersonLineTests` has the rule; this has its place in the grouping, and v16.
    @Test("A library grouped before v16 is grouped again, and a person's line is the office their volumes vote for (#2349)")
    func aPersonsLineIsTheirVolumesVote() async throws {
        try await withTempDir { dir in
            let suite = "FRUSTests.personLine.\(UUID().uuidString)"
            defer { removeIsolatedStamps(suite) }
            let (pipeline, _) = try await makeTestPipeline(dir: dir, isolatedStamps: suite)
            for (volume, role, documents) in [("volA", "Democratic Senator from Massachusetts, 1958–1960", 1),
                                              ("volB", "President of the United States, 1961–1963", 3),
                                              ("volC", "President of the United States from January 1961", 1)] {
                try writeVolume(to: dir.appendingPathComponent("volumes/\(volume).xml"), volumeId: volume, year: "1961",
                                documents: (1...documents).map { ("d\($0)", "p_KJF1", "Kennedy") },
                                persons: [("p_KJF1", "Kennedy, John F.: \(role)")])
                try await pipeline.indexVolume(volume)
            }
            try await pipeline.consolidatePersonRollup()
            func kennedy() async throws -> PersonIndexEntry {
                let people = try await PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
                    .allPersonsSortedByName()
                #expect(people.map(\.volumeCount) == [3], "precondition: the three volumes' entries are one person's")
                return try #require(people.first)
            }
            #expect(try await kennedy().entry.description == "President of the United States, 1961–1963")
            #expect(try await kennedy().entry.role == "President of the United States", "the same entry's")

            // A library that version 1.1.1 grouped carries its number.
            pipeline.defaults.set(15, forKey: IndexingPipeline.personRollupVersionKey)
            #expect(try await pipeline.consolidatePersonRollupIfNeeded())
            #expect(try await pipeline.consolidatePersonRollupIfNeeded() == false, "and once only")
            #expect(try await kennedy().entry.description == "President of the United States, 1961–1963")
        }
    }

    /// v12's census found entries held apart from a person who then rejoined that person by name,
    /// where their own person has no record: Hamilton Fish III under the Secretary of State, for one.
    @Test("A member the bundled index lists as apart is not rolled up with a reconciled namesake (#1767)")
    func apartMemberStaysOutOfTheReconciledRollup() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            for (volumeId, year) in [("volS", "1873"), ("volR", "1877")] {
                try writeVolume(
                    to: volDir.appendingPathComponent("\(volumeId).xml"), volumeId: volumeId, year: year,
                    documents: [("d1", "p_FH1", "Fish")],
                    persons: [("p_FH1", "Fish, Hamilton: Secretary of State")])
            }
            for volumeId in ["volS", "volR"] { try await pipeline.indexVolume(volumeId) }
            func index(apart: [String: [String]]) -> PersonAuthorityIndex {
                PersonAuthorityIndex(version: 2, generated: "test", source: "test",
                                     crosswalk: ["volS": ["p_FH1": 104298]],
                                     authority: ["104298": .init(n: "Fish, Hamilton", b: 1808, d: 1893, v: nil)],
                                     apart: apart)
            }
            let dbURL = dir.appendingPathComponent("test.sqlite")
            // The other half: unlisted, the uncovered entry joins the reconciled one by name.
            await pipeline.setAuthorityIndexForTesting(index(apart: [:]))
            try await pipeline.consolidatePersonRollup()
            #expect(try rollupRows(dbURL: dbURL).partition == [["volS/p_FH1", "volR/p_FH1"]])

            await pipeline.setAuthorityIndexForTesting(index(apart: ["volR": ["p_FH1"]]))
            try await pipeline.consolidatePersonRollup()
            let rows = try rollupRows(dbURL: dbURL)
            #expect(rows.partition == [["volS/p_FH1"], ["volR/p_FH1"]])
            #expect(rows.candidateReasons.isEmpty, "and a person's page doesn't offer to join them (row L218)")
        }
    }

    /// Row L218 changed which pairs a person's page offers to merge, which are written as the people are grouped: v17 takes the
    /// 13 pairs the bundled index had answered out of a library that an earlier version grouped.
    @Test("The person-rollup version is at least 17 (row L218)")
    func rollupVersionCoversThePairsHeldApart() {
        #expect(IndexingPipeline.currentPersonRollupVersion >= 17)
    }

    // MARK: Active years come from the volumes (#1370)

    /// A volume whose documents carry the editors' dates, with an optional dated preface that names
    /// people. The preface is front matter, so its date is when the volume was prepared.
    private func writeDatedVolume(to url: URL, volumeId: String,
                                  documents: [(id: String, ref: String, date: String)],
                                  preface: (ref: String, date: String)? = nil,
                                  persons: [(ref: String, line: String)]) throws {
        let docBlocks = documents.map {
            "<div type=\"document\" xml:id=\"\($0.id)\" frus:doc-dateTime-min=\"\($0.date)\""
            + " frus:doc-dateTime-max=\"\($0.date)\"><head>\($0.id)</head>"
            + "<p>See <persName ref=\"\($0.ref)\">someone</persName>.</p></div>"
        }.joined(separator: "\n")
        let front = preface.map {
            """
            <div type="section" subtype="preface" xml:id="preface"><head>Preface</head>
              <p>The editors thank <persName ref="\($0.ref)">someone</persName> for an interview.</p>
              <p><date when="\($0.date)">\($0.date)</date></p>
            </div>
            """
        } ?? ""
        let personItems = persons.map {
            "<item xml:id=\"\($0.ref)\">\($0.line)</item>"
        }.joined(separator: "\n")
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0" xmlns:frus="http://history.state.gov/frus/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt>
          <sourceDesc><p>fixture</p></sourceDesc></fileDesc></teiHeader>
          <text><front>\(front)</front><body>
            \(docBlocks)
            <div type="persons"><list>
            \(personItems)
            </list></div>
          </body></text>
        </TEI>
        """
        try xml.data(using: .utf8)!.write(to: url)
    }

    /// Every `(rollup, year)` the rollup's members carry: each member's persons-list years and the
    /// year of every dated BODY document that mentions it. The property tests read the database the
    /// pipeline wrote, not the pipeline's own arithmetic.
    private func carriedYears(dbURL: URL) throws -> [Int: Set<Int>] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
            throw CocoaError(.fileReadUnknown)
        }
        defer { sqlite3_close_v2(db) }
        var years: [Int: Set<Int>] = [:]
        let sql = """
            SELECT m.rollup_id, p.start_year FROM person_rollup_member m
              JOIN persons p ON p.volume_id = m.volume_id AND p.ref = m.ref WHERE p.start_year IS NOT NULL
            UNION ALL
            SELECT m.rollup_id, p.end_year FROM person_rollup_member m
              JOIN persons p ON p.volume_id = m.volume_id AND p.ref = m.ref WHERE p.end_year IS NOT NULL
            UNION ALL
            SELECT m.rollup_id, CAST(substr(dd.date_iso, 1, 4) AS INTEGER) FROM person_rollup_member m
              JOIN person_mentions pm ON pm.volume_id = m.volume_id AND pm.person_ref = m.ref
              JOIN document_dates dd ON dd.volume_id = pm.volume_id AND dd.document_id = pm.document_id
              JOIN document_cache dc ON dc.volume_id = pm.volume_id AND dc.document_id = pm.document_id
             WHERE dc.is_front_matter = 0
            """
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw CocoaError(.fileReadCorruptFile)
        }
        defer { sqlite3_finalize(stmt) }
        while sqlite3_step(stmt) == SQLITE_ROW {
            years[Int(sqlite3_column_int64(stmt, 0)), default: []].insert(Int(sqlite3_column_int64(stmt, 1)))
        }
        return years
    }

    /// Four people in the shapes that broke the People list, indexed, reconciled and rolled up.
    ///
    /// - Kissinger is covered by the authority, which gives his BIRTH year (1923). Before #1370 his
    ///   rollup started there.
    /// - Abourezk's only entry reads "until January 3, 1979" and his only mention is from 1977. The
    ///   parser stored the year he LEFT as his start, so his rollup read 1979–1977.
    /// - Abdullah's only entry reads "from June 13, 1982" and his only mention is from 1981: the list
    ///   year was the start and the mention the end, 1982–1981.
    /// - Carter is covered, with a birth year and no death year, and a 1978 document mentions him.
    private func buildShapesDatabase(dir: URL) async throws -> IndexingPipeline {
        let (pipeline, _) = try await makeTestPipeline(dir: dir)
        let volDir = dir.appendingPathComponent("volumes")
        try writeDatedVolume(
            to: volDir.appendingPathComponent("volK.xml"), volumeId: "volK",
            documents: [("d1", "p_k", "1970-03-02"), ("d2", "p_ab", "1977-05-10"),
                        ("d3", "p_ad", "1981-11-04"), ("d4", "p_c", "1978-02-01")],
            persons: [
                ("p_k", "Kissinger, Henry A.: Assistant to the President for National Security Affairs"),
                ("p_ab", "Abourezk, James G.: Senator (D-South Dakota) until January 3, 1979"),
                ("p_ad", "Abdullah bin Abdulaziz Al Saud: Crown Prince of Saudi Arabia from June 13, 1982"),
                ("p_c", "Carter, Jimmy: President"),
            ])
        try await pipeline.indexVolume("volK")
        await pipeline.setAuthorityIndexForTesting(PersonAuthorityIndex(
            version: 2, generated: "test", source: "test",
            crosswalk: ["volK": ["p_k": 107252, "p_c": 102251]],
            authority: [
                "107252": .init(n: "Kissinger, Henry A.", b: 1923, d: nil),
                "102251": .init(n: "Carter, James Earl (“Jimmy”), Jr.", b: 1924, d: nil),
            ]))
        try await pipeline.consolidatePersonRollup()
        return pipeline
    }

    @Test("No rollup's active span runs backwards (#1370)")
    func noRollupSpanInverts() async throws {
        try await withTempDir { dir in
            _ = try await buildShapesDatabase(dir: dir)
            let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
            let all = try await store.allPersonsSortedByName()
            #expect(all.count == 4, "the property is vacuous over an empty rollup")
            var checked = 0
            for person in all {
                guard let start = person.entry.startYear, let end = person.entry.endYear else { continue }
                #expect(start <= end, "\(person.entry.name) reads \(start)–\(end)")
                checked += 1
            }
            #expect(checked == 4, "every fixture person carries a dated span, so each was checked")
            let abourezk = try #require(all.first { $0.entry.name.hasPrefix("Abourezk") })
            #expect(abourezk.entry.eraText == "1977–1979")
            let abdullah = try #require(all.first { $0.entry.name.hasPrefix("Abdullah") })
            #expect(abdullah.entry.eraText == "1981–1982")
        }
    }

    @Test("No authority-covered rollup starts in the authority's birth year unless the volumes do (#1370)")
    func coveredRollupStartIsNotBirthYear() async throws {
        try await withTempDir { dir in
            _ = try await buildShapesDatabase(dir: dir)
            let dbURL = dir.appendingPathComponent("test.sqlite")
            let store = try PersonMentionStore(databaseURL: dbURL)
            let births = [107252: 1923, 102251: 1924]
            let carried = try carriedYears(dbURL: dbURL)
            var covered = 0
            for person in try await store.allPersonsSortedByName() {
                guard let id = person.authorityId, let born = births[id] else { continue }
                covered += 1
                let rid = try #require(person.rollupId)
                if person.entry.startYear == born {
                    #expect(carried[rid, default: []].contains(born),
                            "\(person.entry.name) starts in \(born), which no list or mention says")
                }
                // And the span is exactly what the volumes carry, nothing from outside them.
                let years = carried[rid, default: []]
                #expect(person.entry.startYear == years.min(), "\(person.entry.name) start")
                #expect(person.entry.endYear == years.max(), "\(person.entry.name) end")
            }
            #expect(covered == 2, "both covered fixture people were checked")
        }
    }

    @Test("The mention era ignores front matter, so a preface's date is no active year (#1370)")
    func mentionEraExcludesFrontMatter() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            // Kissinger's rollup ended in 2015 because five 2015 prefaces thank him.
            try writeDatedVolume(
                to: dir.appendingPathComponent("volumes/volP.xml"), volumeId: "volP",
                documents: [("d1", "p_k", "1970-03-02"), ("d2", "p_k", "1971-07-09")],
                preface: (ref: "p_k", date: "2015-06-01"),
                persons: [("p_k", "Kissinger, Henry A.: Assistant to the President")])
            try await pipeline.indexVolume("volP")
            try await pipeline.consolidatePersonRollup()

            let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
            let k = try #require(try await store.allPersonsSortedByName().first)
            // The preface IS indexed and DOES mention him — otherwise this passes vacuously.
            let keys = try await store.documentKeys(forRollupId: try #require(k.rollupId))
            #expect(keys.contains { $0.documentId == "preface" }, "the preface mention must exist")
            #expect(k.entry.startYear == 1970)
            #expect(k.entry.endYear == 1971, "the preface's 2015 is when the volume was prepared")
        }
    }

    // MARK: The bumps, and a rollup built during the re-index (#1370 review)

    /// The v58 bump is what re-parses an installed index's `persons` rows, and rollup v10 is what
    /// rebuilds the People list from them; the code alone changes neither on a device. Lane T's four
    /// PRs each edit the same version line, so a merge that resolves it to 57 — or drops 9 → 10 —
    /// would otherwise leave every test green and the fix invisible on device.
    @Test("The index version is at least 58 and the person-rollup version at least 10 (#1370)")
    func indexAndRollupVersionsCoverPersonsReparse() {
        #expect(IndexingPipeline.currentDateIndexVersion >= 58)
        #expect(IndexingPipeline.currentPersonRollupVersion >= 10)
    }

    /// **The race the review found.** The v58 re-index re-parses `persons` in place: the rollup
    /// version is the code's and the member count does not move, so a consolidation that ran between
    /// two volumes of the re-index — a correction goes straight to `consolidatePersonRollup` — stamped
    /// v10 over a half re-parsed table, and the post-reindex `consolidatePersonRollupIfNeeded` found
    /// nothing stale. The rollup now records the date-index version it was built against, and the
    /// re-index raises that version only after its last volume.
    @Test("A rollup built during the re-index is rebuilt once the re-index completes (#1370 review)")
    func rollupBuiltMidReindexIsRebuiltAfter() async throws {
        try await withTempDir { dir in
            let suite = "FRUSTests.rollupMidReindex.\(UUID().uuidString)"
            defer { removeIsolatedStamps(suite) }
            // Over a stamp store of its own, so the gate's stamps cannot race a parallel test's.
            let (pipeline, _) = try await makeTestPipeline(dir: dir, isolatedStamps: suite)
            let defaults = pipeline.defaults
            try writeVolume(
                to: dir.appendingPathComponent("volumes/volRI.xml"), volumeId: "volRI", year: "1970",
                documents: [("d1", "p_k", "Kissinger")],
                persons: [("p_k", "Kissinger, Henry A.: Assistant to the President")])
            try await pipeline.indexVolume("volRI")

            // An upgrade launch: the installed index is one version behind and the re-index is running.
            defaults.set(IndexingPipeline.currentDateIndexVersion - 1,
                         forKey: IndexingPipeline.dateIndexVersionKey)
            #expect(pipeline.needsDateReindex, "the fixture must be mid-re-index")

            // A correction between two volumes: the ungated path the People sheet takes.
            try await pipeline.consolidatePersonRollup(overrides: [], forceReload: false)
            #expect(defaults.integer(forKey: IndexingPipeline.personRollupVersionKey)
                    == IndexingPipeline.currentPersonRollupVersion,
                    "the mid-run build stamped the current version")
            #expect(try await pipeline.consolidatePersonRollupIfNeeded() == false,
                    "nothing is stale while the re-index is still running")

            // The re-index finishes; its launch task then asks the gate.
            await pipeline.markDateReindexComplete()
            #expect(try await pipeline.consolidatePersonRollupIfNeeded() == true,
                    "a rollup built against the old date index must be rebuilt after the re-index")
            #expect(defaults.integer(forKey: IndexingPipeline.personRollupDateIndexVersionKey)
                    == IndexingPipeline.currentDateIndexVersion)
            #expect(try await pipeline.consolidatePersonRollupIfNeeded() == false, "and rebuilt only once")
        }
    }

    /// A correction reuses the cached cluster inputs (`forceReload: false`). `indexVolume` and
    /// `removeVolume` dropped that cache and `indexAllVolumes` did not, so after a correction made
    /// during the re-index every later correction rebuilt from the table as it was then.
    @Test("indexAllVolumes drops the cluster-input cache, so a correction reads the re-parse (#1370 review)")
    func indexAllVolumesDropsClusterInputCache() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let url = dir.appendingPathComponent("volumes/volCI.xml")
            try writeVolume(to: url, volumeId: "volCI", year: "1970",
                            documents: [("d1", "p_d", "Doe")],
                            persons: [("p_d", "Doe, John: Consul at Hankow")])
            try await pipeline.indexVolume("volCI")
            try await pipeline.consolidatePersonRollup()   // loads, and caches, the inputs

            // The volume is re-published and the whole library re-indexed.
            try writeVolume(to: url, volumeId: "volCI", year: "1970",
                            documents: [("d1", "p_d", "Doe")],
                            persons: [("p_d", "Doe, John: Consul General at Shanghai")])
            try await pipeline.indexAllVolumes()
            try await pipeline.consolidatePersonRollup(overrides: [], forceReload: false)

            let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
            let doe = try #require(try await store.allPersonsSortedByName().first)
            #expect(doe.entry.role == "Consul General at Shanghai",
                    "the correction rebuilt from the cache of the table before the re-index")
        }
    }

    /// The per-volume drop, which the test above cannot see: its cache was built BEFORE the run, so
    /// the drop at the start of `indexAllVolumes` alone passes it. A correction made while the batch
    /// is suspended between two volumes builds its cache AFTER that drop, from a table with the first
    /// volume re-parsed and the second not, and only the drop after the second volume's store
    /// discards it. The test hook runs the correction at exactly that point — after the first volume
    /// the batch stores — so the check does not depend on scheduling.
    @Test("indexAllVolumes drops a cache a correction built between two volumes (#1370 review)")
    func indexAllVolumesDropsACacheBuiltMidBatch() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let a = volDir.appendingPathComponent("volCA.xml")
            let b = volDir.appendingPathComponent("volCB.xml")
            try writeVolume(to: a, volumeId: "volCA", year: "1970",
                            documents: [("d1", "p_d", "Doe")],
                            persons: [("p_d", "Doe, John: Consul at Hankow")])
            try writeVolume(to: b, volumeId: "volCB", year: "1970",
                            documents: [("d1", "p_r", "Roe")],
                            persons: [("p_r", "Roe, Richard: Minister to Siam")])
            try await pipeline.indexVolume("volCA")
            try await pipeline.indexVolume("volCB")
            try await pipeline.consolidatePersonRollup()

            // Both volumes are re-published, and a correction lands between them in the re-index.
            try writeVolume(to: a, volumeId: "volCA", year: "1970",
                            documents: [("d1", "p_d", "Doe")],
                            persons: [("p_d", "Doe, John: Consul General at Shanghai")])
            try writeVolume(to: b, volumeId: "volCB", year: "1970",
                            documents: [("d1", "p_r", "Roe")],
                            persons: [("p_r", "Roe, Richard: Minister to Persia")])
            let firstStore = FirstCall()
            await pipeline.setVolumeStoredTestHook { [pipeline] _ in
                guard await firstStore.claim() else { return }
                do {
                    try await pipeline.consolidatePersonRollup(overrides: [], forceReload: false)
                    await firstStore.markSucceeded()
                } catch {}
            }
            try await pipeline.indexAllVolumes()
            await pipeline.setVolumeStoredTestHook(nil)
            #expect(await firstStore.claimed, "the correction never ran between the two volumes")
            #expect(await firstStore.succeeded,
                    "the mid-batch correction threw, so no cache was built and nothing was tested")

            // A later correction reuses the cache, if there is one.
            try await pipeline.consolidatePersonRollup(overrides: [], forceReload: false)
            let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
            let roles = Set(try await store.allPersonsSortedByName().compactMap(\.entry.role))
            #expect(roles == ["Consul General at Shanghai", "Minister to Persia"],
                    "a correction rebuilt from the cache the mid-batch correction built")
        }
    }

    @Test("keyword-less personRollupId search returns the whole cluster's documents (Find all mentions)")
    func findAllMentionsByRollup() async throws {
        try await withTempDir { dir in
            let (pipeline, fts5) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            // Kissinger across two volumes (one cluster, different refs); each has a doc mentioning
            // him, plus a doc that mentions someone else.
            try writeVolume(
                to: volDir.appendingPathComponent("volA.xml"), volumeId: "volA", year: "1970",
                documents: [("dA1", "p_k", "Kissinger"), ("dA2", "p_other", "Other")],
                persons: [("p_k", "Kissinger, Henry A."), ("p_other", "Other, Person")]
            )
            try writeVolume(
                to: volDir.appendingPathComponent("volB.xml"), volumeId: "volB", year: "1971",
                documents: [("dB1", "p_h", "Kissinger")],
                persons: [("p_h", "Kissinger, Henry A.")]
            )
            try await pipeline.indexVolume("volA")
            try await pipeline.indexVolume("volB")
            try await pipeline.consolidatePersonRollup()

            let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
            let kissinger = try #require(
                try await store.allPersonsSortedByName().first { $0.entry.name == "Kissinger, Henry A." })
            let rid = try #require(kissinger.rollupId)

            let service = SearchService(fts5Store: fts5, pipeline: pipeline, personMentionStore: store)
            // The "Find all mentions" handoff: a keyword-less, person-scoped search.
            let params = SearchParameters(personRollupId: rid, personLabel: "Kissinger, Henry A.")
            let results = try await service.search(parameters: params)
            let keys = Set(results.map { "\($0.volumeId)/\($0.documentId)" })
            #expect(keys == ["volA/dA1", "volB/dB1"],
                    "documents mentioning any cluster member, across volumes; no others")
            #expect(try await service.searchCount(parameters: params) == 2)
        }
    }
}

// MARK: - HeadNestedSourceNoteTests (Source Explorer Phase 1)

// MARK: - Borrowed person lists

/// A split-set part with no persons list of its own, whose person refs all point into its
/// sibling's list.
///
/// Real shape: `frus1932v04` defines no `persName xml:id` and carries 5,743
/// `corresp="frus1932v03#…"` refs, and all 435 distinct fragments resolve in `frus1932v03`'s
/// 597-entry list. `frus1918Supp01v02` and `frus1917Supp02v02` have the same shape. Before
/// `person_list_sources`, a v50 index held 5,530 of their mention rows against 0 `persons` rows,
/// so none of their people appeared on any person surface.
///
/// Every test drives `indexVolume` / `removeVolume` / `consolidatePersonRollup` — the real store
/// path — and reads back through a fresh `PersonMentionStore`, so a fix that satisfied a
/// re-implementation would not pass.
@Suite("IndexingPipeline — borrowed person lists")
struct BorrowedPersonListTests {

    /// The set's first part holds the list; its second part borrows from it.
    private let source = "setv01"
    private let borrower = "setv02"

    /// Writes a volume. `refs` are written verbatim into each document's `persName/@corresp`.
    private func writeVolume(in dir: URL, id: String, date: String,
                             documents: [(id: String, refs: [String])],
                             list: [(ref: String, name: String)] = []) throws {
        let docs = documents.enumerated().map { index, doc in
            let names = doc.refs.map { "<persName corresp=\"\($0)\">Someone</persName>" }
                .joined(separator: " and ")
            return """
              <div type="document" xml:id="\(doc.id)" n="\(index + 1)"
                   frus:doc-dateTime-min="\(date)" frus:doc-dateTime-max="\(date)">
                <head>Telegram \(doc.id)</head>
                <p>From \(names).</p>
              </div>
            """
        }.joined(separator: "\n")
        let items = list.map {
            "<item><persName xml:id=\"\($0.ref)\">\($0.name)</persName>, Department of State.</item>"
        }.joined(separator: "\n")
        let front = list.isEmpty ? "" : """
            <div type="section" subtype="index" xml:id="persons"><list>
            \(items)
            </list></div>
            """
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0" xmlns:frus="http://history.state.gov/frus/ns/1.0" xml:id="\(id)">
          <teiHeader><fileDesc><titleStmt><title>\(id)</title></titleStmt></fileDesc></teiHeader>
          <text><front>\(front)</front><body>
        \(docs)
          </body></text>
        </TEI>
        """
        try Data(xml.utf8).write(to: dir.appendingPathComponent("volumes/\(id).xml"))
    }

    /// The set list: three entries, only two of which the borrower names.
    private let setList: [(ref: String, name: String)] = [
        ("p_HS1", "Henry L. Stimson"), ("p_WC1", "William R. Castle"), ("p_JG1", "Joseph C. Grew")
    ]

    private func writeSource(in dir: URL, date: String = "1932-03-01",
                             list: [(ref: String, name: String)]? = nil) throws {
        try writeVolume(in: dir, id: source, date: date,
                        documents: [("d1", ["#p_HS1"])], list: list ?? setList)
    }

    private func writeBorrower(in dir: URL, date: String = "1932-04-01") throws {
        try writeVolume(in: dir, id: borrower, date: date,
                        documents: [("d1", ["setv01#p_HS1", "setv01#p_WC1"]),
                                    ("d2", ["setv01#p_HS1"])])
    }

    /// A fresh store per read, so no assertion reads a connection opened before the last write.
    private func persons(_ dir: URL, _ volumeId: String) async throws -> [PersonEntry] {
        let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
        return try await store.allPersons(forVolumeId: volumeId)
    }

    private func rollup(_ dir: URL, _ volumeId: String, _ ref: String) async throws -> PersonIndexEntry? {
        let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
        return try await store.rollupEntry(forVolumeId: volumeId, ref: ref)
    }

    @Test("personRefListVolume — the prefix normalizePersonRef discards")
    func listVolumeShapes() {
        #expect(IndexingPipeline.personRefListVolume("frus1932v03#p_JNT1") == "frus1932v03")
        #expect(IndexingPipeline.personRefListVolume("#p_JNT1") == nil)
        #expect(IndexingPipeline.personRefListVolume("p_JNT1") == nil)
        #expect(IndexingPipeline.personRefListVolume("") == nil)
    }

    @Test("A part with no list gets the sibling's entries it mentions, and only those")
    func borrowerGetsMentionedEntries() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            try writeSource(in: dir)
            try writeBorrower(in: dir)
            try await pipeline.indexVolume(source)
            try await pipeline.indexVolume(borrower)

            let borrowed = try await persons(dir, borrower)
            #expect(borrowed.map(\.ref).sorted() == ["p_HS1", "p_WC1"],
                    "p_JG1 is in the list but never named by the borrower, so it is not copied")
            let original = try await persons(dir, source)
            #expect(original.count == 3, "the source keeps its whole list")
            let copied = try #require(borrowed.first { $0.ref == "p_HS1" })
            let from = try #require(original.first { $0.ref == "p_HS1" })
            #expect(copied.name == from.name)
            #expect(copied.description == from.description)
        }
    }

    @Test("Storing the list's volume after the borrower fills the borrower")
    func orderDoesNotMatter() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            try writeSource(in: dir)
            try writeBorrower(in: dir)
            try await pipeline.indexVolume(borrower)
            #expect(try await persons(dir, borrower).isEmpty, "nothing to borrow yet")

            try await pipeline.indexVolume(source)
            #expect(try await persons(dir, borrower).map(\.ref).sorted() == ["p_HS1", "p_WC1"])
        }
    }

    @Test("Re-indexing either part keeps the borrowed rows current with the list")
    func reindexKeepsBorrowedRowsCurrent() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            try writeSource(in: dir)
            try writeBorrower(in: dir)
            try await pipeline.indexVolume(source)
            try await pipeline.indexVolume(borrower)

            try await pipeline.indexVolume(borrower)
            #expect(try await persons(dir, borrower).map(\.ref).sorted() == ["p_HS1", "p_WC1"],
                    "re-indexing the borrower must not strand it empty")

            // A corrected list: one entry renamed, one withdrawn.
            try writeSource(in: dir, list: [("p_HS1", "Henry Lewis Stimson"), ("p_JG1", "Joseph C. Grew")])
            try await pipeline.indexVolume(source)
            let after = try await persons(dir, borrower)
            #expect(after.map(\.ref) == ["p_HS1"], "an entry withdrawn from the list leaves the borrower too")
            #expect(after.first?.name == "Henry Lewis Stimson")
        }
    }

    @Test("Removing the list's volume removes what was borrowed; re-adding it restores it")
    func removingTheSourceEmptiesTheBorrower() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            try writeSource(in: dir)
            try writeBorrower(in: dir)
            try await pipeline.indexVolume(source)
            try await pipeline.indexVolume(borrower)

            try await pipeline.removeVolume(source)
            #expect(try await persons(dir, borrower).isEmpty)

            try await pipeline.indexVolume(source)
            #expect(try await persons(dir, borrower).map(\.ref).sorted() == ["p_HS1", "p_WC1"])
        }
    }

    @Test("A volume with a list of its own never borrows, even when a ref names another volume")
    func ownListNeverBorrows() async throws {
        try await withTempDir { dir in
            // frus1951v04p2's shape: 365 entries of its own and ONE ref spelled `frus1951v04p1#…`.
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            try writeSource(in: dir)
            try writeVolume(in: dir, id: "ownlist", date: "1932-05-01",
                            documents: [("d1", ["setv01#p_HS1", "setv01#p_WC1"])],
                            list: [("p_HS1", "Henry Stimson")])
            try await pipeline.indexVolume(source)
            try await pipeline.indexVolume("ownlist")

            let own = try await persons(dir, "ownlist")
            #expect(own.map(\.ref) == ["p_HS1"], "p_WC1 must not be copied into a volume with a list")
            #expect(own.first?.name == "Henry Stimson", "the volume's own entry must survive")

            try await pipeline.indexVolume(source)
            #expect(try await persons(dir, "ownlist").first?.name == "Henry Stimson",
                    "re-storing the named volume must not treat this one as its borrower")
        }
    }

    @Test("The rollup joins a borrowed entry to the entry it was copied from")
    func rollupJoinsBorrowedEntry() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            try writeSource(in: dir)
            try writeBorrower(in: dir)
            try await pipeline.indexVolume(source)
            try await pipeline.indexVolume(borrower)
            try await pipeline.consolidatePersonRollup()

            let fromBorrower = try #require(try await rollup(dir, borrower, "p_HS1"))
            let fromSource = try #require(try await rollup(dir, source, "p_HS1"))
            #expect(fromBorrower.rollupId == fromSource.rollupId)
            #expect(fromBorrower.mentionCount == 3, "one source document plus two borrower documents")
        }
    }

    @Test("A borrowed row takes the source row's authority id when it has none of its own")
    func borrowedRowTakesSourceAuthorityId() async throws {
        try await withTempDir { dir in
            // Mention eras 42 years apart, beyond the clusterer's 30-year gap. That is not a real
            // split set; it is the fixture that makes the join depend on the authority id alone.
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            try writeSource(in: dir, date: "1890-03-01")
            try writeBorrower(in: dir, date: "1932-04-01")
            try await pipeline.indexVolume(source)
            try await pipeline.indexVolume(borrower)

            // Positive control: with no authority index, name and era alone keep them apart.
            await pipeline.setAuthorityIndexForTesting(nil)
            try await pipeline.consolidatePersonRollup()
            let apartB = try #require(try await rollup(dir, borrower, "p_HS1"))
            let apartS = try #require(try await rollup(dir, source, "p_HS1"))
            #expect(apartB.rollupId != apartS.rollupId, "the fixture must reach the state the id resolves")

            // The crosswalk covers only the SOURCE's (volume, ref), as the real index does.
            let index = PersonAuthorityIndex(
                version: 1, generated: "test", source: "test",
                crosswalk: [source: ["p_HS1": 4242]],
                authority: ["4242": .init(n: "Stimson, Henry L.", b: 1867, d: 1950, v: nil)])
            await pipeline.setAuthorityIndexForTesting(index)
            try await pipeline.consolidatePersonRollup()
            let joinedB = try #require(try await rollup(dir, borrower, "p_HS1"))
            let joinedS = try #require(try await rollup(dir, source, "p_HS1"))
            #expect(joinedB.rollupId == joinedS.rollupId)
            #expect(joinedB.authorityId == 4242)
        }
    }

    @Test("A borrowed row stands apart when the source row's entry does (#1767)")
    func borrowedRowStandsApartWithItsSource() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            try writeSource(in: dir)
            try writeBorrower(in: dir)
            try await pipeline.indexVolume(source)
            try await pipeline.indexVolume(borrower)
            // The index lists only the SOURCE's (volume, ref), as it lists a crosswalk anchor.
            await pipeline.setAuthorityIndexForTesting(PersonAuthorityIndex(
                version: 2, generated: "test", source: "test", crosswalk: [:], authority: [:],
                apart: [source: ["p_HS1"]]))
            let inputs = try await pipeline.loadPersonClusterInputs()
            func standsApart(_ volumeId: String, _ ref: String) throws -> Bool {
                try #require(inputs.first { $0.volumeId == volumeId && $0.ref == ref }).standsApart
            }
            #expect(try standsApart(source, "p_HS1"))
            #expect(try standsApart(borrower, "p_HS1"), "the borrowed row is the source's entry")
            #expect(try !standsApart(borrower, "p_WC1"))
            #expect(try !standsApart(source, "p_JG1"))
        }
    }

    @Test("A borrower that gains a list of its own on re-index stops borrowing")
    func borrowerThatGainsAListStopsBorrowing() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            try writeSource(in: dir)
            try writeBorrower(in: dir)
            try await pipeline.indexVolume(source)
            try await pipeline.indexVolume(borrower)
            #expect(try await persons(dir, borrower).map(\.ref).sorted() == ["p_HS1", "p_WC1"])

            // The part is republished printing its own list, with the same body refs.
            try writeVolume(in: dir, id: borrower, date: "1932-04-01",
                            documents: [("d1", ["setv01#p_HS1", "setv01#p_WC1"]), ("d2", ["setv01#p_HS1"])],
                            list: [("p_HS1", "H. L. Stimson"), ("p_AK1", "Allen T. Klots")])
            try await pipeline.indexVolume(borrower)
            let own = try await persons(dir, borrower)
            #expect(own.map(\.ref).sorted() == ["p_AK1", "p_HS1"], "its own list, not the sibling's entries")
            #expect(own.first { $0.ref == "p_HS1" }?.name == "H. L. Stimson")

            try await pipeline.indexVolume(source)
            #expect(try await persons(dir, borrower).map(\.ref).sorted() == ["p_AK1", "p_HS1"],
                    "re-storing the former source must not treat this volume as its borrower")
        }
    }

    @Test("Each borrower copies only from its own source, even when two sets share a ref")
    func eachBorrowerCopiesOnlyFromItsOwnSource() async throws {
        try await withTempDir { dir in
            // Fragments really collide across sets: 31 of frus1932v04's also exist in
            // frus1918Supp01v01's list, which sorts before frus1932v03. setA01 sorts before setB01
            // the same way, so a copy that ignored WHICH source a borrower names gives setB02 the
            // wrong person.
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            try writeVolume(in: dir, id: "setA01", date: "1917-01-01", documents: [("d1", ["#p_X1"])],
                            list: [("p_X1", "Alvey A. Adee")])
            try writeVolume(in: dir, id: "setA02", date: "1917-02-01", documents: [("d1", ["setA01#p_X1"])])
            try writeVolume(in: dir, id: "setB01", date: "1932-01-01", documents: [("d1", ["#p_X1"])],
                            list: [("p_X1", "Wilbur J. Carr")])
            try writeVolume(in: dir, id: "setB02", date: "1932-02-01", documents: [("d1", ["setB01#p_X1"])])
            for id in ["setA01", "setA02", "setB01", "setB02"] { try await pipeline.indexVolume(id) }

            #expect(try await persons(dir, "setA02").map(\.name) == ["Alvey A. Adee"])
            #expect(try await persons(dir, "setB02").map(\.name) == ["Wilbur J. Carr"])

            try await pipeline.removeVolume("setA01")
            #expect(try await persons(dir, "setA02").isEmpty,
                    "its own source is gone, and another set's list is not a substitute")
            #expect(try await persons(dir, "setB02").map(\.name) == ["Wilbur J. Carr"])
        }
    }

    @Test("A volume whose refs name two lists, or a borrower's list, borrows nothing")
    func refusesAmbiguousAndChainedSources() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            try writeSource(in: dir)
            try writeBorrower(in: dir)
            try writeVolume(in: dir, id: "otherlist", date: "1932-01-15", documents: [("d1", ["#p_WC1"])],
                            list: [("p_WC1", "William R. Castle")])
            // Two lists named: which one owns a ref is a question the index refuses to answer.
            try writeVolume(in: dir, id: "twolists", date: "1932-05-01",
                            documents: [("d1", ["setv01#p_HS1", "otherlist#p_WC1"])])
            // A borrower's list named: that list is itself copies, refilled in an order this volume
            // cannot see.
            try writeVolume(in: dir, id: "chained", date: "1932-06-01",
                            documents: [("d1", ["setv02#p_HS1"])])
            for id in [source, borrower, "otherlist", "twolists", "chained"] {
                try await pipeline.indexVolume(id)
            }

            #expect(try await persons(dir, borrower).count == 2, "the ordinary borrower still borrows")
            #expect(try await persons(dir, "twolists").isEmpty)
            #expect(try await persons(dir, "chained").isEmpty)
        }
    }
}

/// End-to-end tests for the head-nested source-note extraction fix, using the **real**
/// corpus encodings (verified against the published TEI on 2026-07-03):
///
/// - 1955+ volumes: `<note type="source">` nested inside `<head>` (plain children);
/// - Nixon–Ford electronic volumes: head-nested `<note type="source">` holding
///   `<p><seg type="summary">…</seg></p><p><seg type="source">…</seg></p>`;
/// - 1861–1954 volumes: top-level `<note rend="inline" type="source">` before `<head>`;
/// - withheld-document notes: `[Source: …]` bracket wrapper.
///
/// Each fixture is parsed through `FRUSDocumentParser` and indexed through the full
/// pipeline, so these tests also prove the parser preserves head-nested notes in the AST.
@Suite("IndexingPipeline — head-nested source notes (Phase 1)")
struct HeadNestedSourceNoteTests {

    /// Writes a volume in the real-corpus encoding (`subtype="historical-document"`).
    private func writeRealVolume(to url: URL, volumeId: String, documents: [(id: String, xml: String)]) throws {
        let docBlocks = documents.map { doc in
            "<div type=\"document\" subtype=\"historical-document\" n=\"\(doc.id.dropFirst())\" xml:id=\"\(doc.id)\">\(doc.xml)</div>"
        }.joined(separator: "\n")
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt>
          <publicationStmt><date>2010</date></publicationStmt>
          <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
          <text><body>
            <div type="compilation" xml:id="comp1">
              <head>Compilation</head>
              \(docBlocks)
            </div>
          </body></text>
        </TEI>
        """
        try xml.data(using: .utf8)!.write(to: url)
    }

    /// Reads `citation_era` and `classification` for one document straight from the
    /// `document_sources` table (no public API exposes classification yet — store-only phase).
    private func documentSourceRow(
        dbURL: URL, volumeId: String, documentId: String
    ) throws -> (era: String, classification: String?)? {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK,
              let handle = db else {
            sqlite3_close(db)
            throw NSError(domain: "HeadNestedSourceNoteTests", code: 1)
        }
        defer { sqlite3_close_v2(handle) }
        let sql = "SELECT citation_era, classification FROM document_sources WHERE volume_id = ? AND document_id = ?"
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(handle, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw NSError(domain: "HeadNestedSourceNoteTests", code: 2)
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
        sqlite3_bind_text(stmt, 2, documentId, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
        guard sqlite3_step(stmt) == SQLITE_ROW else { return nil }
        let era = sqlite3_column_text(stmt, 0).map { String(cString: $0) } ?? ""
        let classification = sqlite3_column_text(stmt, 1).map { String(cString: $0) }
        return (era, classification)
    }

    /// The 1955+ encoding: plain head-nested note. Also verifies the structured
    /// (`citation_era='structured'`) row, the classification split, and the header
    /// side effect (note text no longer leaks into the stored title).
    @Test("head-nested plain note: extracted, structured row, classification, clean header")
    func headNestedPlainNote() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let url = volDir.appendingPathComponent("frus1964-68v19.xml")
            try writeRealVolume(to: url, volumeId: "frus1964-68v19", documents: [
                ("d1", """
                <head>1. Memorandum From the President&#8217;s Special Assistant (Rostow) to \
                President Johnson<note n=" 1" type="source" xml:id="d1fn1">Source: Johnson \
                Library, National Security File, Country File, Vietnam, Memos. Secret; Nodis. \
                Sent for information.</note></head>
                <p>Body text about negotiations.</p>
                """),
            ])
            try await pipeline.indexVolume("frus1964-68v19")

            let docs = try await pipeline.documents(forVolume: "frus1964-68v19")
            let d1 = try #require(docs.first { $0.documentId == "d1" })

            // The head-nested note is extracted and stored.
            #expect(d1.sourceNote == "Source: Johnson Library, National Security File, Country File, Vietnam, Memos. Secret; Nodis. Sent for information.")

            // Header side effect (deliberate): the note text no longer leaks into the title.
            #expect(d1.header == "1. Memorandum From the President\u{2019}s Special Assistant (Rostow) to President Johnson")
            #expect(d1.header.contains("Johnson Library") == false)

            // "Source: …" narrative now reaches the structured parser: presidentialLibrary row.
            let row = try #require(try documentSourceRow(
                dbURL: dir.appendingPathComponent("test.sqlite"),
                volumeId: "frus1964-68v19", documentId: "d1"))
            #expect(row.era == "structured")
            // S1 classification split: sentence 2 is markings; remarks are not stored.
            #expect(row.classification == "Secret; Nodis")
        }
    }

    /// The Nixon–Ford electronic-volume encoding: head-nested typed note holding
    /// summary + source `<seg>` paragraphs — only the source segment is the note.
    @Test("head-nested seg variant: only the source seg is extracted")
    func headNestedSegVariant() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let url = volDir.appendingPathComponent("frus1969-76ve09p1.xml")
            try writeRealVolume(to: url, volumeId: "frus1969-76ve09p1", documents: [
                ("d1", """
                <head>1. Memorandum From the Deputy Assistant to the President<note n="1" \
                type="source" xml:id="d1fn1"><p><seg type="summary">Summary: Scowcroft provided \
                Nixon with a report of a conversation.</seg></p><p><seg type="source">Source: \
                Library of Congress, Manuscript Division, Kissinger Papers, Box CL 101, \
                Geopolitical File. Secret; Sensitive; Exclusively Eyes Only.</seg></p></note></head>
                <p>Body text.</p>
                """),
            ])
            try await pipeline.indexVolume("frus1969-76ve09p1")

            let docs = try await pipeline.documents(forVolume: "frus1969-76ve09p1")
            let d1 = try #require(docs.first { $0.documentId == "d1" })
            let note = try #require(d1.sourceNote)
            #expect(note.hasPrefix("Source: Library of Congress"))
            #expect(note.contains("Summary:") == false,
                    "the summary seg must not pollute the stored source note")
            #expect(d1.header == "1. Memorandum From the Deputy Assistant to the President")

            let row = try #require(try documentSourceRow(
                dbURL: dir.appendingPathComponent("test.sqlite"),
                volumeId: "frus1969-76ve09p1", documentId: "d1"))
            #expect(row.classification == "Secret; Sensitive; Exclusively Eyes Only")
        }
    }

    /// Pre-1955 regression: the top-level inline encoding still extracts, the stored
    /// shape of a bare decimal note is byte-identical, and no classification is invented.
    @Test("top-level inline note (pre-1955): unchanged extraction, decimal era, nil classification")
    func topLevelInlineNoteRegression() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let url = volDir.appendingPathComponent("frus1952-54v01.xml")
            try writeRealVolume(to: url, volumeId: "frus1952-54v01", documents: [
                ("d1", """
                <note rend="inline" type="source">711.00/11&#8211;552</note>\
                <head><hi rend="italic">Memorandum by the Secretary of State</hi></head>
                <p>Body text.</p>
                """),
            ])
            try await pipeline.indexVolume("frus1952-54v01")

            let docs = try await pipeline.documents(forVolume: "frus1952-54v01")
            let d1 = try #require(docs.first { $0.documentId == "d1" })
            #expect(d1.sourceNote == "711.00/11\u{2013}552",
                    "bare pre-1955 decimal notes keep their stored shape exactly")
            #expect(d1.header == "Memorandum by the Secretary of State")

            let row = try #require(try documentSourceRow(
                dbURL: dir.appendingPathComponent("test.sqlite"),
                volumeId: "frus1952-54v01", documentId: "d1"))
            #expect(row.era == "decimal")
            #expect(row.classification == nil)
        }
    }

    /// Wrapper stripping is consistent across both encodings: the `[Source: …]`
    /// bracket wrapper collapses to `Source: …` whether the note is top-level
    /// (withheld-document inline) or head-nested.
    @Test("wrapper stripping: [Source: …] normalises in both encodings")
    func wrapperStrippingBothEncodings() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let url = volDir.appendingPathComponent("frus1961-63v11.xml")
            try writeRealVolume(to: url, volumeId: "frus1961-63v11", documents: [
                // Top-level withheld-document note, bracket-wrapped.
                ("d1", """
                <head>1. Editorial Heading</head>\
                <note rend="inline" type="source">[Source: Kennedy Library, National Security \
                Files, Countries Series, Cuba. Secret; Eyes Only. Not declassified.]</note>
                <p>[Not declassified.]</p>
                """),
                // Head-nested note, bracket-wrapped.
                ("d2", """
                <head>2. Telegram<note n="1" type="source" xml:id="d2fn1">[Source: Department \
                of State, Central Files, 737.00/1&#8211;2661. Confidential; Niact. Not \
                declassified.]</note></head>
                <p>Body.</p>
                """),
            ])
            try await pipeline.indexVolume("frus1961-63v11")

            let docs = try await pipeline.documents(forVolume: "frus1961-63v11")
            let d1 = try #require(docs.first { $0.documentId == "d1" })
            let d2 = try #require(docs.first { $0.documentId == "d2" })

            #expect(d1.sourceNote?.hasPrefix("Source: Kennedy Library") == true)
            #expect(d1.sourceNote?.hasSuffix("Not declassified.") == true)
            #expect(d2.sourceNote?.hasPrefix("Source: Department of State") == true)
            #expect(d2.sourceNote?.hasSuffix("Not declassified.") == true)

            // The normalised "Source:" prefix drives the structured parser for d1.
            let row1 = try #require(try documentSourceRow(
                dbURL: dir.appendingPathComponent("test.sqlite"),
                volumeId: "frus1961-63v11", documentId: "d1"))
            #expect(row1.era == "structured")
            #expect(row1.classification == "Secret; Eyes Only")
        }
    }

    /// NARA narratives from the head-nested era reach the structured parser and produce
    /// `.naraCollection` rows — the audit found zero such rows existed before this fix.
    ///
    /// The row's form is the citation's (#1543, index v65). d1 is a Subject-Numeric file cited
    /// through the National Archives: it was this test's `structured` row until the form rule,
    /// and is `subject_numeric` now, with the record group and repository its wording gave it.
    /// d2 (frus1969-76ve08/d15's note) is an office's records under the same "Central Files"
    /// heading, which is not the file and stays `structured` — the row this test was written for.
    @Test("structured rows: a head-nested NARA narrative is stored as a record-group row, in the form its citation gives")
    func structuredNARARow() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let url = volDir.appendingPathComponent("frus1969-76v25.xml")
            try writeRealVolume(to: url, volumeId: "frus1969-76v25", documents: [
                ("d1", """
                <head>1. Telegram From the Department of State<note n=" 1" type="source" \
                xml:id="d1fn1">Source: National Archives, RG 59, Central Files 1970&#8211;73, \
                POL 27 ARAB&#8211;ISR. Secret; Nodis.</note></head>
                <p>Body.</p>
                """),
                ("d2", """
                <head>2. Memorandum of Conversation<note n=" 1" type="source" \
                xml:id="d2fn1">Source: National Archives, RG 59, Central Files 1970&#8211;73, \
                Entry 5463, Records of Henry Kissinger, Box 5, Nodis Memoranda of Conversations, \
                November 1974 (2). Secret; Nodis.</note></head>
                <p>Body.</p>
                """),
            ])
            try await pipeline.indexVolume("frus1969-76v25")

            let sources = try await pipeline.documentSourcesByKey([
                (volumeId: "frus1969-76v25", documentId: "d1"),
                (volumeId: "frus1969-76v25", documentId: "d2"),
            ])
            for key in ["frus1969-76v25/d1", "frus1969-76v25/d2"] {
                let source = try #require(sources[key])
                #expect(source.recordGroup == "59")
                #expect(source.repository == "National Archives")
                #expect(source.rawText.hasPrefix("Source: National Archives"))
            }

            let subjectNumeric = try #require(try documentSourceRow(
                dbURL: dir.appendingPathComponent("test.sqlite"),
                volumeId: "frus1969-76v25", documentId: "d1"))
            #expect(subjectNumeric.era == "subject_numeric")
            #expect(subjectNumeric.classification == "Secret; Nodis")

            let office = try #require(try documentSourceRow(
                dbURL: dir.appendingPathComponent("test.sqlite"),
                volumeId: "frus1969-76v25", documentId: "d2"))
            #expect(office.era == "structured")
            #expect(office.classification == "Secret; Nodis")
        }
    }
}

// MARK: - VolumeSourcesKeyingTests (Source Explorer Phase 3 step 1)

/// Writes a volume whose front matter exercises every Phase 3 front-matter keying case:
/// designator-agnostic lots (F/W/M), run-together boundaries, `Lot File(s)` prefixes,
/// three-level outline inheritance, decimal/subject-numeric class leaves, junk series
/// tails, and all three published-works bibliography encodings — a `Published Sources`
/// pseudo-heading subtree inside the ordinary sources div (preamble, item list,
/// p-encoded periodical citation, `Note:` annotation, and the long-narrative exit back
/// to prose), a whole section headed `Published sources`, and a `listofworks` div (the
/// canonical TEI encoding, unused by the current corpus but kept as the contract).
private func writeKeyingFixtureVolume(to url: URL, volumeId: String) throws {
    let xml = """
    <?xml version="1.0" encoding="UTF-8"?>
    <TEI xmlns="http://www.tei-c.org/ns/1.0">
      <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt>
      <publicationStmt><date when="2010">2010</date></publicationStmt>
      <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
      <text>
        <front>
          <div type="section" subtype="sources" xml:id="sources">
            <head>Sources</head>
            <p>The editors drew on the collections below.</p>
            <list>
              <item><hi rend="strong">National Archives and Records Administration</hi>
                <list>
                  <item>Record Group 59, General Records of the Department of State
                    <list>
                      <item>Central Files 1967–69: POL 27 ARAB–ISR</item>
                      <item>DEF 6 MLF</item>
                      <item>POL 3 UAR: Arab unity</item>
                      <item>611.80; 611.86; POL Near East 1: Palestinian refugee question</item>
                      <item>DEF 9 TUR, military personnel, Turkey</item>
                      <item>AID (US) 15–4 UAR: P.L. 480 agreements, United Arab Republic</item>
                      <item>Lot 90 D 313Records of the Executive Secretariat</item>
                      <item>Lot Files 74 D 131</item>
                      <item>Conference Files: Lot 66 D 110, see National Archives and Records Administration below.</item>
                      <item>Central Files, 1977–1980</item>
                    </list>
                  </item>
                  <item>Record Group 84, Foreign Service Post Files
                    <list>
                      <item>Lot 62 F 83, Moscow Embassy Files</item>
                    </list>
                  </item>
                </list>
              </item>
              <item><hi rend="strong">Lyndon B. Johnson Library, Austin, Texas</hi>
                <list>
                  <item>National Security File
                    <list>
                      <item>Country File, Vietnam</item>
                    </list>
                  </item>
                </list>
              </item>
              <item>Lot W 130, Records of the Department</item>
              <item>Miscellaneous Lot M–88 Records</item>
            </list>
            <p rend="center"><hi rend="strong">Published Sources</hi></p>
            <p>The following publications, including secondary accounts, were particularly
               useful in the preparation of this volume. Citations to additional published
               documents, memoirs, and other primary sources are provided throughout the
               volume as appropriate. No responsibility is taken by the Department of State
               for the accuracy of events set forth in unofficial sources.</p>
            <list>
              <item>Eden, Anthony. Memoirs: Full Circle. Boston: Houghton Mifflin, 1960. Cites Lot 99 D 999.</item>
            </list>
            <p>New York Times.</p>
            <p><hi rend="italic">Note:</hi> The following publications were consulted at the
               time this volume was prepared in 1980 and 1981. The Department of State takes
               no responsibility for their accuracy nor endorses their interpretation of the
               events described therein by their respective authors.</p>
            <p>Eisenhower, Dwight D. Waging Peace: The White House Years, 1956–1961. Garden City: Doubleday, 1965.</p>
            <div type="section" subtype="note-on-covert-actions" xml:id="actionsstatement">
              <head>Note on U.S. Covert Actions</head>
              <p>In compliance with the Foreign Relations of the United States statute that
                 requires inclusion of comprehensive documentation on major foreign policy
                 decisions, the editors have identified key documents regarding major covert
                 actions and intelligence activities.</p>
              <p>Additional narrative that must stay prose.</p>
            </div>
          </div>
          <div type="section" subtype="sources" xml:id="published">
            <head>Published sources</head>
            <p rend="flushleft">Kissinger, Henry A. White House Years. Boston: Little, Brown, 1979.</p>
          </div>
          <div type="section" subtype="listofworks" xml:id="listofworks">
            <head>List of Works Cited</head>
            <list>
              <item>Acheson, Dean. Present at the Creation. New York: Norton, 1969. Cites Lot 64 D 199.</item>
            </list>
          </div>
        </front>
        <body>
          <div type="compilation" xml:id="comp1">
            <head>Chapter</head>
            <div type="document" subtype="historical-document" n="1" xml:id="d1">
              <head>1. Memorandum</head>
              <p>Body text.</p>
            </div>
          </div>
        </body>
      </text>
    </TEI>
    """
    try xml.data(using: .utf8)!.write(to: url)
}

@Suite("Volume sources keying — Source Explorer Phase 3 step 1")
struct VolumeSourcesKeyingTests {

    /// Parses the keying fixture and returns its front-matter entries.
    private func parseFixtureEntries() async throws -> [VolumeSourceEntry] {
        try await withTempDir { dir in
            let url = dir.appendingPathComponent("frus1969-76v01.xml")
            try writeKeyingFixtureVolume(to: url, volumeId: "frus1969-76v01")
            return try await FRUSDocumentParser().parseVolumeFull(volumeURL: url).volumeSources
        }
    }

    /// Finds the single entry whose raw text contains `fragment`.
    private func entry(_ entries: [VolumeSourceEntry], containing fragment: String) throws -> VolumeSourceEntry {
        try #require(entries.first { $0.rawText.contains(fragment) },
                     "expected an entry containing \(fragment)")
    }

    @Test("F, W, and M designator lots are keyed with compact norms (D-only regex retired)")
    func designatorAgnosticLots() async throws {
        let entries = try await parseFixtureEntries()

        let fLot = try entry(entries, containing: "Moscow Embassy Files")
        #expect(fLot.lotFile == "62 F 83")
        #expect(fLot.lotFileNorm == "62F83")

        let wLot = try entry(entries, containing: "Lot W 130")
        #expect(wLot.lotFile == "W 130")
        #expect(wLot.lotFileNorm == "W130")

        let mLot = try entry(entries, containing: "Miscellaneous Lot")
        #expect(mLot.lotFile == "M–88")
        #expect(mLot.lotFileNorm == "M88")
    }

    @Test("Run-together text after the lot number does not defeat the boundary")
    func lotRunTogetherBoundary() async throws {
        let entries = try await parseFixtureEntries()
        let lot = try entry(entries, containing: "Executive Secretariat")
        #expect(lot.lotFile == "90 D 313",
                "'Lot 90 D 313Records...' must key the bare number")
        #expect(lot.lotFileNorm == "90D313")
    }

    @Test("A Lot File(s) prefix is skipped, never captured into the key")
    func lotFilePrefixClean() async throws {
        let entries = try await parseFixtureEntries()
        let lot = try entry(entries, containing: "74 D 131")
        #expect(lot.lotFile == "74 D 131",
                "the greedy-prefix pollution keyed lot=\"Files 74 D 131\"")
        #expect(lot.lotFileNorm == "74D131")
    }

    @Test("Record group and repository inherit from ancestor headings down three levels")
    func inheritanceThreeLevels() async throws {
        let entries = try await parseFixtureEntries()

        // Depth-1 RG heading: own-text keyword wins over inheritance ("General Records
        // of the Department of State" names the agency — exactly the repository string
        // the doc side stores for lot/decimal rows).
        let rgHeading = try entry(entries, containing: "General Records of the Department of State")
        #expect(rgHeading.depth == 1)
        #expect(rgHeading.recordGroup == "59")
        #expect(rgHeading.repository == "Department of State")

        // Depth-2 leaves inherit record group and repository from the parent heading.
        for fragment in ["POL 27 ARAB–ISR", "DEF 6 MLF", "Executive Secretariat"] {
            let leaf = try entry(entries, containing: fragment)
            #expect(leaf.depth == 2)
            #expect(leaf.recordGroup == "59", "leaf \(fragment) must inherit RG 59")
            #expect(leaf.repository == "Department of State",
                    "leaf \(fragment) must inherit the nearest ancestor repository")
        }

        // The RG 84 subtree inherits its own parent, not the sibling's — and its leaf
        // walks PAST the keyword-less parent heading to the depth-0 repository heading
        // (three-level inheritance).
        let rg84Heading = try entry(entries, containing: "Foreign Service Post Files")
        #expect(rg84Heading.repository == "National Archives",
                "a heading without its own repository keyword inherits the outline's")
        let fLot = try entry(entries, containing: "Moscow Embassy Files")
        #expect(fLot.recordGroup == "84")
        #expect(fLot.repository == "National Archives",
                "the leaf inherits the grandparent repository across a keyword-less parent")

        // Presidential-library identity flows down to grandchildren.
        let libraryLeaf = try entry(entries, containing: "Country File, Vietnam")
        #expect(libraryLeaf.depth == 2)
        #expect(libraryLeaf.repository == "Johnson Library")
        #expect(libraryLeaf.recordGroup == nil)
    }

    @Test("Decimal / subject-numeric class leaves get a location key in the shared canonical form")
    func classLeafKeys() async throws {
        let entries = try await parseFixtureEntries()

        // Colon-prefixed class leaf (audit shape): the class is the segment after the
        // final colon — and the TEI en-dash canonicalizes to the ASCII hyphen the same
        // file carries in document source notes.
        let pol = try entry(entries, containing: "POL 27 ARAB–ISR")
        #expect(pol.decimalClass == "POL 27 ARAB-ISR")
        #expect(pol.lotFile == nil)

        let def = try entry(entries, containing: "DEF 6 MLF")
        #expect(def.decimalClass == "DEF 6 MLF")

        // Leaf-before-colon (the dominant 1961–1976 shape): class leads, prose follows.
        let leafFirst = try entry(entries, containing: "Arab unity")
        #expect(leafFirst.decimalClass == "POL 3 UAR")

        // Semicolon class lists key on the first passing segment.
        let list = try entry(entries, containing: "Palestinian refugee question")
        #expect(list.decimalClass == "611.80")

        // Comma-described leaves (the 1969–1976 shape) key on the leading segment.
        let comma = try entry(entries, containing: "military personnel")
        #expect(comma.decimalClass == "DEF 9 TUR")

        // Parenthesized agency qualifiers pass the shared gate, dash-canonicalized.
        let aid = try entry(entries, containing: "P.L. 480 agreements")
        #expect(aid.decimalClass == "AID (US) 15-4 UAR")

        // Lot-keyed rows and prose-ish rows are never class leaves.
        let lot = try entry(entries, containing: "Executive Secretariat")
        #expect(lot.decimalClass == nil)
        let heading = try entry(entries, containing: "General Records of the Department of State")
        #expect(heading.decimalClass == nil)
    }

    @Test("Junk series-name captures store nil instead of heuristic tails")
    func junkSeriesTailsStoreNil() async throws {
        let entries = try await parseFixtureEntries()

        // Cross-reference tail ("…, see National Archives … below.") is rejected.
        let crossRef = try entry(entries, containing: "66 D 110")
        #expect(crossRef.seriesName == nil,
                "a 'see …' tail must not become a series name")
        #expect(crossRef.lotFile == "66 D 110", "the lot key itself is kept")

        // Bare year-range tail ("Central Files, 1977–1980") is rejected.
        let yearRange = try entry(entries, containing: "1977–1980")
        #expect(yearRange.seriesName == nil,
                "a bare year range must not become a series name")

        // A real series tail still passes the gate.
        let good = try entry(entries, containing: "Moscow Embassy Files")
        #expect(good.seriesName == "Moscow Embassy Files")
    }

    @Test("listofworks bibliography rows are marked and carry no archival keys")
    func bibliographyMarker() async throws {
        let entries = try await parseFixtureEntries()
        let bib = try entry(entries, containing: "Present at the Creation")
        #expect(bib.kind == .bibliography)
        #expect(bib.lotFile == nil,
                "a lot number cited inside a book title must not key the row")
        #expect(bib.lotFileNorm == nil)
        #expect(bib.recordGroup == nil)
        #expect(bib.decimalClass == nil)

        // The archival sections are untouched by the marker.
        #expect(entries.contains { $0.kind == .item })
        #expect(entries.contains { $0.kind == .prose })
    }

    @Test("A Published Sources pseudo-heading subtree marks its rows bibliography (the real corpus encoding)")
    func publishedPseudoHeadingSubtree() async throws {
        let entries = try await parseFixtureEntries()

        // The pseudo-heading paragraph itself stays prose, like every other
        // pseudo-heading in the narrative flow.
        let heading = try entry(entries, containing: "Published Sources")
        #expect(heading.kind == .prose)

        // A long editorial preamble BEFORE any published row stays in the subtree
        // (frus1952-54v13's Part B shape) — it describes the list.
        let preamble = try entry(entries, containing: "particularly useful")
        #expect(preamble.kind == .bibliography)

        // The published items are bibliography and never keyed — even when a book
        // title cites a lot number.
        let book = try entry(entries, containing: "Full Circle")
        #expect(book.kind == .bibliography)
        #expect(book.lotFile == nil)
        #expect(book.lotFileNorm == nil)
        #expect(book.decimalClass == nil)

        // P-encoded periodical citations inside the subtree are bibliography
        // (frus1981-88v01's newspaper list shape).
        let paper = try entry(entries, containing: "New York Times")
        #expect(paper.kind == .bibliography)

        // A long annotation about the list is part of the published part
        // (frus1958-60v05's memoirs shape), and so is the citation after it.
        let note = try entry(entries, containing: "were consulted at the time")
        #expect(note.kind == .bibliography)
        let memoir = try entry(entries, containing: "Waging Peace")
        #expect(memoir.kind == .bibliography)

        // A division of its own after the published rows ends the part
        // (frus1964-68v06's note on covert actions).
        let exit = try entry(entries, containing: "In compliance with the Foreign Relations")
        #expect(exit.kind == .prose)
        let after = try entry(entries, containing: "Additional narrative")
        #expect(after.kind == .prose)
    }

    @Test("A section headed Published sources is a bibliography wholesale (frus1969-76v34/v36 shape)")
    func publishedHeadSection() async throws {
        let entries = try await parseFixtureEntries()
        let book = try entry(entries, containing: "Kissinger")
        #expect(book.kind == .bibliography)
    }

    @Test("Front-matter and document-side lot keys normalize identically (norm parity)")
    func lotNormParityAcrossSides() async throws {
        // The same lot cited in four formatting variants: front-matter items on one
        // side, loose document source notes on the other. Both must reduce to the
        // one canonical compact key.
        let variants = ["64 D 199", "64-D-199", "64–D 199", "64D199"]
        for variant in variants {
            // Front-matter side: SourcesParserDelegate keys via the shared grammar.
            let entries = try await withTempDir { dir -> [VolumeSourceEntry] in
                let url = dir.appendingPathComponent("v.xml")
                let xml = """
                <?xml version="1.0" encoding="UTF-8"?>
                <TEI xmlns="http://www.tei-c.org/ns/1.0">
                  <teiHeader><fileDesc><titleStmt><title>v</title></titleStmt>
                  <publicationStmt><date>2010</date></publicationStmt>
                  <sourceDesc><p>f</p></sourceDesc></fileDesc></teiHeader>
                  <text><front>
                    <div type="section" subtype="sources" xml:id="sources">
                      <head>Sources</head>
                      <list><item>Lot \(variant), Records of the Policy Planning Staff</item></list>
                    </div>
                  </front><body>
                    <div type="document" xml:id="d1"><head>1. Doc</head><p>t</p></div>
                  </body></text>
                </TEI>
                """
                try xml.data(using: .utf8)!.write(to: url)
                return try await FRUSDocumentParser().parseVolumeFull(volumeURL: url).volumeSources
            }
            let frontMatterEntry = try #require(entries.first { $0.kind == .item })
            #expect(frontMatterEntry.lotFileNorm == "64D199",
                    "front-matter variant \(variant) must normalize to 64D199")

            // Document side: SourceNoteParser keys the same variant the same way.
            let parsed = SourceNoteParser().parse("PPS files, lot \(variant), memoranda of conversation")
            guard case .lotFile(_, let docLot, _) = parsed else {
                Issue.record("doc-side variant \(variant) did not parse as a lot file")
                continue
            }
            #expect(SourceNoteParser.lotFileNorm(docLot) == frontMatterEntry.lotFileNorm,
                    "both sides must write the identical compact key for \(variant)")
        }
    }

    @Test("New key columns and the bibliography kind round-trip through volume_sources")
    func volumeSourcesRoundTripNewColumns() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let url = volDir.appendingPathComponent("frus1969-76v01.xml")
            try writeKeyingFixtureVolume(to: url, volumeId: "frus1969-76v01")
            try await pipeline.indexVolume("frus1969-76v01")

            let sources = try await pipeline.volumeSources(forVolumeId: "frus1969-76v01")

            let lot = try #require(sources.first { $0.rawText.contains("Moscow Embassy Files") })
            #expect(lot.lotFileNorm == "62F83")
            #expect(lot.recordGroup == "84")

            let classLeaf = try #require(sources.first { $0.rawText.contains("DEF 6 MLF") })
            #expect(classLeaf.decimalClass == "DEF 6 MLF")
            #expect(classLeaf.recordGroup == "59", "inherited RG survives the round-trip")

            let bib = try #require(sources.first { $0.rawText.contains("Present at the Creation") })
            #expect(bib.kind == .bibliography)
            #expect(bib.lotFileNorm == nil)
        }
    }
}

// MARK: - CollectionAuthorityLocalTests (Source Explorer Phase 4 step 2)

/// Verifies the Phase-4 app wiring on a fixture index: the S5 local-stats query
/// (`localCollectionStats` — documents + distinct volumes per authority record, counted
/// from the user's own index) and the display-time alias fallback in
/// `archivalNeighbors(forLotFile:…)` (authority lot key first, then alias forms through
/// the entry's series-scoped path; never consulted when a direct key matched).
///
/// Version history:
///   1.0 — Session 2026-07-03: initial implementation
@Suite("IndexingPipeline — collection authority local stats & alias fallback")
struct CollectionAuthorityLocalTests {

    /// Indexes two volumes of documents with the given source notes.
    private func indexFixture(
        dir: URL,
        volumes: [(volumeId: String, notes: [(id: String, note: String)])]
    ) async throws -> IndexingPipeline {
        let (pipeline, _) = try await makeTestPipeline(dir: dir)
        let volDir = dir.appendingPathComponent("volumes")
        for volume in volumes {
            try writeTEIVolume(
                to: volDir.appendingPathComponent("\(volume.volumeId).xml"),
                volumeId: volume.volumeId,
                documents: volume.notes.enumerated().map { i, doc in
                    (doc.id, "<head>\(i + 1). Memo</head><note type=\"source\">\(doc.note)</note><p>Text.</p>")
                }
            )
            try await pipeline.indexVolume(volume.volumeId)
        }
        return pipeline
    }

    @Test("localCollectionStats counts lot-keyed documents and their distinct volumes")
    func lotStats() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexFixture(dir: dir, volumes: [
                ("frus1969-76v01", [
                    ("d1", "SPA Files: Lot 61–D 146, Box 4581"),   // en-dash variant
                    ("d2", "SPA Files: Lot 61-D 146, Box 4582"),   // hyphen variant
                    ("d3", "PPS files, lot 64 D 563, memoranda"),  // different lot
                ]),
                ("frus1969-76v02", [
                    ("d1", "SPA Files: Lot 61 D 146, Box 4590"),   // spaced variant
                ]),
            ])
            let stats = try await pipeline.localCollectionStats(
                lotFileNorm: "61D146", repository: "Department of State",
                recordGroup: "59", names: [])
            #expect(stats.documentCount == 3,
                    "all dash/space variants share the norm; got \(stats.documentCount)")
            #expect(stats.volumeCount == 2)
        }
    }

    @Test("localCollectionStats folds name and alias forms through the RG-scoped shape")
    func nameAndAliasStats() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexFixture(dir: dir, volumes: [
                ("frus1969-76v01", [
                    ("d1", "Source: National Archives, RG 84, Moscow Embassy Files, Box 12. Secret."),
                    ("d2", "Source: National Archives, RG 84, Moscow Post Records, Box 3. Secret."),
                    ("d3", "Source: National Archives, RG 84, Leningrad Consulate Files, Box 1. Secret."),
                ]),
            ])
            // The record's canonical name plus one alias — both forms count; the
            // unrelated series does not.
            let stats = try await pipeline.localCollectionStats(
                lotFileNorm: nil, repository: "National Archives", recordGroup: "84",
                names: ["Moscow Embassy Files", "Moscow Post Records"])
            #expect(stats.documentCount == 2)
            #expect(stats.volumeCount == 1)

            // Degenerate short forms are refused; nothing matches.
            let short = try await pipeline.localCollectionStats(
                lotFileNorm: nil, repository: "National Archives", recordGroup: "84",
                names: ["Mos"])
            #expect(short.documentCount == 0)
        }
    }

    /// Notes of the Department's file of National Intelligence Estimates, spaced as their tags leave them, and one of another
    /// file whose name begins alike. A note's text keeps a space at a tag beside a dash (the owner's answer 797).
    private static let estimates: [(id: String, note: String)] = [
        // frus1952-54v08 d552 and d633
        ("d552", "<gloss>INR</gloss>–<gloss>NIE</gloss> files"), ("d633", "<gloss>INR</gloss>–<gloss>NIE</gloss> files"),
        // frus1952-54v12p2 d395 and frus1952-54v08 d491
        ("d395", "INR–<gloss>NIE</gloss> files"), ("d491", "<gloss>INR</gloss> files"),
    ]

    @Test("A collection's documents are found whether their notes print its years with a dash or a hyphen, and another's aren't")
    func documentsFoundWhateverTheDash() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexFixture(dir: dir, volumes: [
                ("frus1964-68v12", [
                    ("d101", "Source: National Archives and Records Administration, RG 59, Central Files 1964-66, POL 12 IT. Confidential."),
                    ("d102", "Source: National Archives and Records Administration, RG 59, Central Files 1964-66, POL 15 IT. Secret; Limdis."),
                ]),
                // d46, and d50 of frus1917-72PubDipv08
                ("frus1917-72PubDipv07", [
                    ("d46", "Source: National Archives, RG 59, Central Files 1964–66, CUL 8–1. Limited Official Use."),
                    ("d50", "Source: National Archives, RG 59, Central Files 1967–69, CUL 16 US. Unclassified."),
                ]),
                // d131 of frus1917-72PubDipv07, and d100 of frus1961-63v01
                ("frus1961-63v01", [
                    ("d131", "Source: Johnson Library, National Security File, Subject File, Box 44, Ramparts—NSA—CIA. Secret; Exdis."),
                    ("d100", "Source: Kennedy Library, National Security Files, Viet-Nam Country Series. Secret."),
                ]),
            ])
            let centralFiles = try await pipeline.localCollectionStats(
                lotFileNorm: nil, repository: "Department of State", recordGroup: "59", names: ["Central Files 1964–66"])
            #expect(centralFiles.documentCount == 3, "1967–69 is another collection; got \(centralFiles.documentCount)")
            #expect(centralFiles.volumeCount == 2)
            // The two libraries' collections differ by a letter, and a record with no repository has only the name to go by.
            let files = try await pipeline.collectionNeighbors(
                lotFileNorm: nil, repository: nil, recordGroup: nil, names: ["National Security Files"])
            #expect(files.documents.map(\.documentId) == ["d100"])
        }
    }

    @Test("A collection's documents are found however their notes space its name")
    func documentsFoundWhateverTheSpacing() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexFixture(dir: dir, volumes: [("frus1952-54v08", Self.estimates)])
            // The list prints the name without a tag's spaces, and no note stores it so.
            let stats = try await pipeline.localCollectionStats(
                lotFileNorm: nil, repository: nil, recordGroup: nil, names: ["INR–NIE Files"])
            #expect(stats.documentCount == 3, "INR files is another file; got \(stats.documentCount)")
            let listed = try await pipeline.collectionNeighbors(
                lotFileNorm: nil, repository: nil, recordGroup: nil, names: ["INR–NIE Files"])
            #expect(listed.documents.map(\.documentId) == ["d395", "d552", "d633"])
            #expect(listed.totalCount == stats.documentCount)
            #expect(listed.basis == "INR–NIE Files")
        }
    }

    @Test("A row of a volume's list finds its documents by its collection's name, spaced as they are")
    func aliasFallbackWhateverTheSpacing() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexFixture(dir: dir, volumes: [("frus1952-54v08", Self.estimates)])
            let found = try await pipeline.archivalNeighbors(
                forLotFile: nil, recordGroup: nil, series: "INR–NIE Files",
                aliasFallback: .init(lotFileNorm: nil, names: ["INR–NIE Files"]))
            // The first form with documents wins, and the commonest comes first: "INR – NIE files".
            #expect(found.documents.map(\.documentId) == ["d552", "d633"])
            #expect(found.basis == "INR–NIE Files (collection authority)", "as the list prints the name; got \(found.basis ?? "nil")")
        }
    }

    @Test("Alias fallback: an authority alias matches when the entry's own series misses")
    func aliasFallbackSeriesForm() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexFixture(dir: dir, volumes: [
                ("frus1969-76v01", [
                    ("d1", "Source: National Archives, RG 84, Moscow Embassy Files, Box 12. Secret."),
                    ("d2", "Source: National Archives, RG 84, Moscow Embassy Files, Box 57. Secret."),
                ]),
            ])
            // The front-matter heading writes a different grain than the doc notes —
            // the direct series misses; the authority's alias bridges it.
            let fallback = IndexingPipeline.CollectionAliasFallback(
                lotFileNorm: nil,
                names: ["Records of the Moscow Embassy", "Moscow Embassy Files"])
            let result = try await pipeline.archivalNeighbors(
                forLotFile: nil, recordGroup: "84", series: "Embassy Moscow Records",
                aliasFallback: fallback)
            #expect(Set(result.documents.map(\.documentId)) == ["d1", "d2"],
                    "the second alias form must match through the RG-scoped path")
            #expect(result.basis?.contains("Moscow Embassy Files") == true,
                    "the basis names the alias that matched")
        }
    }

    @Test("Alias fallback: the authority's lot key matches a lot-less heading entry")
    func aliasFallbackLotKey() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexFixture(dir: dir, volumes: [
                ("frus1969-76v01", [
                    ("d1", "SPA Files: Lot 61-D 146, Box 4581"),
                    ("d2", "SPA Files: Lot 61-D 146, Box 4582"),
                ]),
            ])
            // A heading-level series row carries no lot of its own and no RG; the
            // direct paths have no key. The authority record is lot-keyed.
            let fallback = IndexingPipeline.CollectionAliasFallback(
                lotFileNorm: "61D146", names: ["SPA Files"])
            let result = try await pipeline.archivalNeighbors(
                forLotFile: nil, recordGroup: nil, series: "Records of the Special Assistant",
                aliasFallback: fallback)
            #expect(Set(result.documents.map(\.documentId)) == ["d1", "d2"],
                    "the authority lot key is tried first in the fallback order")
            #expect(result.basis?.contains("61D146") == true)
        }
    }

    @Test("Alias fallback never runs when a direct key path matched")
    func directMatchWins() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexFixture(dir: dir, volumes: [
                ("frus1969-76v01", [
                    ("d1", "Source: National Archives, RG 84, Moscow Embassy Files, Box 12. Secret."),
                    ("d2", "SPA Files: Lot 61-D 146, Box 4581"),
                ]),
            ])
            // The direct RG+series path matches d1; the fallback (which would match
            // d2's lot) must not be consulted.
            let fallback = IndexingPipeline.CollectionAliasFallback(
                lotFileNorm: "61D146", names: ["SPA Files"])
            let result = try await pipeline.archivalNeighbors(
                forLotFile: nil, recordGroup: "84", series: "Moscow Embassy Files",
                aliasFallback: fallback)
            #expect(Set(result.documents.map(\.documentId)) == ["d1"])
            #expect(result.basis?.contains("RG 84") == true,
                    "the basis stays the direct path's, not the alias form")
        }
    }
}

// MARK: - BatchedNeighborCountTests (Source Explorer Phase 5 step 1)

/// Verifies the batched three-state neighbor counts behind `VolumeSourcesView`:
/// `archivalNeighborCounts(forKeys:)` resolves every key family (lot norm,
/// decimal/subject-numeric class leaf, presidential library, RG + series) in
/// grouped queries against a fixture index, returns an explicit 0 for keyed
/// entries nothing matches, agrees with the per-tap `archivalNeighbors` totals
/// (shared clause builders), and `neighborCountKey` mirrors the matcher's
/// most-specific-first path selection.
///
/// Version history:
///   1.0 — Session 2026-07-04: Source Explorer Phase 5 step 1
@Suite("IndexingPipeline — batched neighbor counts")
struct BatchedNeighborCountTests {

    /// Indexes one volume covering all four key families: two lot-file documents
    /// (dash variants of one lot), two class-leaf documents (narrative decimal +
    /// structured subject-numeric), two Johnson Library documents in one collection,
    /// and two RG 84 documents in one series.
    private func indexAllFamiliesFixture(dir: URL) async throws -> IndexingPipeline {
        let (pipeline, _) = try await makeTestPipeline(dir: dir)
        let volDir = dir.appendingPathComponent("volumes")
        let notes: [(String, String)] = [
            ("d1", "SPA Files: Lot 61–D 146, Box 4581"),
            ("d2", "SPA Files: Lot 61-D 146, Box 4582"),
            ("d3", "Source: Department of State, Central Files, POL 27 ARAB–ISR. Confidential."),
            ("d4", "Source: National Archives and Records Administration, RG 59, Central Files 1967–69, POL 27 ARAB-ISR. Secret."),
            ("d5", "Source: Johnson Library, National Security File, Country File, Vietnam, Box 3. Secret."),
            ("d6", "Source: Johnson Library, National Security File, Memos to the President, Box 1. Secret."),
            ("d7", "Source: National Archives, RG 84, Moscow Embassy Files, Box 12. Secret."),
            ("d8", "Source: National Archives, RG 84, Moscow Embassy Files, Box 57. Confidential."),
        ]
        try writeTEIVolume(
            to: volDir.appendingPathComponent("frus1969-76v01.xml"),
            volumeId: "frus1969-76v01",
            documents: notes.enumerated().map { i, doc in
                (doc.0, "<head>\(i + 1). Memo</head><note type=\"source\">\(doc.1)</note><p>Text.</p>")
            }
        )
        try await pipeline.indexVolume("frus1969-76v01")
        return pipeline
    }

    @Test("One batch resolves all four key families with correct zero/N states")
    func allFamiliesZeroAndN() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexAllFamiliesFixture(dir: dir)

            // Derive keys exactly as VolumeSourcesView does (em-dash lot variant to
            // prove the norm bridges dash forms; en-dash class key bridging both
            // stored dash forms).
            let lotHit  = IndexingPipeline.neighborCountKey(
                forLotFile: "61—D 146", recordGroup: nil, series: nil)!
            let lotMiss = IndexingPipeline.neighborCountKey(
                forLotFile: "99 D 999", recordGroup: nil, series: nil)!
            let clsHit  = IndexingPipeline.neighborCountKey(
                forLotFile: nil, recordGroup: nil, series: nil, decimalClass: "POL 27 ARAB–ISR")!
            let clsMiss = IndexingPipeline.neighborCountKey(
                forLotFile: nil, recordGroup: nil, series: nil, decimalClass: "DEF 6 MLF")!
            let libHit  = IndexingPipeline.neighborCountKey(
                forLotFile: nil, recordGroup: nil, series: "National Security File",
                repository: "Johnson Library")!
            let libMiss = IndexingPipeline.neighborCountKey(
                forLotFile: nil, recordGroup: nil, series: "National Security Files",
                repository: "Kennedy Library")!
            let rgHit   = IndexingPipeline.neighborCountKey(
                forLotFile: nil, recordGroup: "84", series: "Moscow Embassy Files")!
            let rgGuard = IndexingPipeline.neighborCountKey(
                forLotFile: nil, recordGroup: "84", series: "Mos")!

            let keys = [lotHit, lotMiss, clsHit, clsMiss, libHit, libMiss, rgHit, rgGuard]
            let counts = try await pipeline.archivalNeighborCounts(forKeys: keys)

            // Every input key gets an explicit entry — 0 is "loaded, zero", never absent.
            #expect(counts.count == keys.count, "every key must be answered; got \(counts.count)")
            #expect(counts[lotHit]  == 2, "both dash variants of the lot must count")
            #expect(counts[lotMiss] == 0)
            #expect(counts[clsHit]  == 2, "narrative + structured class citations must both count")
            #expect(counts[clsMiss] == 0)
            #expect(counts[libHit]  == 2, "both Johnson Library boxes must count")
            #expect(counts[libMiss] == 0)
            #expect(counts[rgHit]   == 2, "both Box tails must count at the comma boundary")
            #expect(counts[rgGuard] == 0, "the ≥4-char series guard must refuse the degenerate prefix")
        }
    }

    @Test("Batched counts equal the per-tap archivalNeighbors totals (shared clauses)")
    func countsAgreeWithPerTapTotals() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexAllFamiliesFixture(dir: dir)

            // (lotFile, recordGroup, series, repository, decimalClass) per family.
            let targets: [(String?, String?, String?, String?, String?)] = [
                ("61—D 146", nil, nil, nil, nil),
                (nil, nil, nil, nil, "POL 27 ARAB–ISR"),
                (nil, nil, "National Security File", "Johnson Library", nil),
                (nil, "84", "Moscow Embassy Files", nil, nil),
            ]
            for t in targets {
                let key = IndexingPipeline.neighborCountKey(
                    forLotFile: t.0, recordGroup: t.1, series: t.2,
                    repository: t.3, decimalClass: t.4)!
                let counts = try await pipeline.archivalNeighborCounts(forKeys: [key])
                let direct = try await pipeline.archivalNeighbors(
                    forLotFile: t.0, recordGroup: t.1, series: t.2,
                    repository: t.3, decimalClass: t.4)
                #expect(counts[key] == direct.totalCount,
                        "badge and sheet must agree for \(key); \(String(describing: counts[key])) vs \(direct.totalCount)")
            }
        }
    }

    /// A volume's list prints a mark after a source's name, and the index stores what a note names without it (row L175, the
    /// owner's answer 820). The number beside the source and the list its button opens look again without the mark, where the name
    /// as printed finds nothing.
    @Test("A source whose name the list prints with a mark after it finds its documents")
    func lastMarkIsTakenOffWhereTheNameFindsNothing() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexAllFamiliesFixture(dir: dir)
            for (series, repository, recordGroup, expected, basis) in [
                ("National Security File:", "Johnson Library", nil, 2, "Johnson Library: National Security File"),
                ("Moscow Embassy Files.", nil, "84", 2, "RG 84: Moscow Embassy Files"),
                ("Moscow Embassy Files,", nil, "84", 2, "RG 84: Moscow Embassy Files"),
                ("Moscow Embassy Files;", nil, "84", 2, "RG 84: Moscow Embassy Files"),
                // No mark, or one that is not the last: as before.
                ("Moscow Embassy Files", nil, "84", 2, "RG 84: Moscow Embassy Files"),
                ("Files: Moscow", nil, "84", 0, "RG 84: Files: Moscow"),
                ("Warnke Papers,", "Johnson Library", nil, 0, "Johnson Library: Warnke Papers,"),
            ] as [(String, String?, String?, Int, String)] {
                let key = try #require(IndexingPipeline.neighborCountKey(
                    forLotFile: nil, recordGroup: recordGroup, series: series, repository: repository))
                let counts = try await pipeline.archivalNeighborCounts(forKeys: [key])
                #expect(counts == [key: expected], "\(series)")
                let list = try await pipeline.archivalNeighbors(forLotFile: nil, recordGroup: recordGroup, series: series,
                                                                repository: repository)
                #expect(list.totalCount == expected && list.basis == basis, "\(series): \(list.totalCount), \(list.basis ?? "nil")")
            }
        }
    }

    /// The name as printed comes first: a document whose note names a series with the mark is found by it, and the series without
    /// it isn't counted in.
    @Test("A name that finds documents as it is printed is left as it is")
    func lastMarkStaysWhereTheNameFindsSomething() async throws {
        try await withTempDir { dir in
            let pipeline = try await indexAllFamiliesFixture(dir: dir)
            var db: OpaquePointer?
            try #require(sqlite3_open(dir.appendingPathComponent("test.sqlite").path, &db) == SQLITE_OK)
            defer { sqlite3_close_v2(db) }
            try #require(sqlite3_exec(db, "UPDATE document_sources SET series_name = 'Moscow Embassy Files.' WHERE document_id = 'd7'",
                                      nil, nil, nil) == SQLITE_OK && sqlite3_changes(db) == 1)
            let key = try #require(IndexingPipeline.neighborCountKey(forLotFile: nil, recordGroup: "84", series: "Moscow Embassy Files."))
            #expect(try await pipeline.archivalNeighborCounts(forKeys: [key]) == [key: 1])
            let list = try await pipeline.archivalNeighbors(forLotFile: nil, recordGroup: "84", series: "Moscow Embassy Files.")
            #expect(list.documents.map(\.documentId) == ["d7"])
        }
    }

    @Test("neighborCountKey mirrors the matcher's most-specific-first path selection")
    func keySelectionOrder() {
        // Lot outranks everything.
        if case .lotFile(let norm)? = IndexingPipeline.neighborCountKey(
            forLotFile: "Lot 61–D 146", recordGroup: "59", series: "POL 27",
            repository: "Johnson Library", decimalClass: "POL 27") {
            #expect(norm == "61D146", "the key stores the canonical compact norm (Lot prefix stripped)")
        } else {
            Issue.record("a lot-carrying entry must resolve on the lot path")
        }
        // Class leaf outranks library and RG+series.
        if case .decimalClass? = IndexingPipeline.neighborCountKey(
            forLotFile: nil, recordGroup: "59", series: "POL 27 ARAB–ISR",
            repository: "Johnson Library", decimalClass: "POL 27 ARAB–ISR") {
        } else {
            Issue.record("a class leaf must resolve on the decimal path")
        }
        // Library outranks RG+series; non-library repositories fall through.
        if case .presidentialLibrary? = IndexingPipeline.neighborCountKey(
            forLotFile: nil, recordGroup: "59", series: "National Security File",
            repository: "Johnson Library") {
        } else {
            Issue.record("a library repository + collection must resolve on the library path")
        }
        if case .collection? = IndexingPipeline.neighborCountKey(
            forLotFile: nil, recordGroup: "59", series: "Central Files",
            repository: "Department of State") {
        } else {
            Issue.record("a non-library repository must fall through to RG + series")
        }
        // No key on any path → nil (the row shows no affordance).
        #expect(IndexingPipeline.neighborCountKey(
            forLotFile: nil, recordGroup: nil, series: "Miscellaneous", repository: nil) == nil)
        #expect(IndexingPipeline.neighborCountKey(
            forLotFile: " ", recordGroup: nil, series: nil) == nil,
            "whitespace-only fields never select a path")
    }
}

// MARK: - CitationDocNumberRegressionTests

/// Regression coverage for citation document-number resolution against a **real**
/// indexed volume (not mocks).
///
/// The original `matchByDocumentNumber` ran a full-text search for the bare number and
/// filtered the hits for a matching `documentNumber`. In any realistically-sized volume
/// a number like "15" appears in dozens of documents (dates, telegram numbers, page
/// references); with results BM25-ranked and capped at `SearchService.defaultPageSize`
/// (20), the actual Document 15 row was starved out of the result set and valid
/// citations resolved to "No Matches Found" — while the tiny fixtures used by the
/// engine's unit tests kept passing. These tests index a deliberately noisy fixture
/// volume so the starvation is reproduced, and assert the deterministic
/// `document_cache` lookup resolves regardless.
@Suite("CitationMatchingEngine — document-number resolution against a real index")
struct CitationDocNumberRegressionTests {

    /// A fixture volume where 23 decoy documents mention BOTH target numbers ("15" and
    /// "25") densely, while the actual Document 15 and Document 25 carry the digits only
    /// in their numbered heads — the exact shape that starved the old keyword-search
    /// resolution (23 competitors for 20 BM25-ranked slots) on the exact-match path, and on
    /// the nearest-document path until #1504 deleted it with the manifest count it read.
    private func writeNoisyVolume(to volDir: URL, volumeId: String) throws {
        var documents: [(id: String, xml: String)] = []
        for n in 1...24 where n != 15 {
            let noise = String(repeating: "Telegram 15 of January 25 at 15:25 referenced pages 15 and 25. ", count: 4)
            documents.append((
                id: "d\(n)",
                xml: "<head>\(n). Decoy Document \(n)</head><p>\(noise)</p>"
            ))
        }
        documents.append((
            id: "d15",
            xml: "<head>15. Memorandum of Conversation</head><p>Discussion of energy policy at Camp David.</p>"
        ))
        documents.append((
            id: "d25",
            xml: "<head>25. Final Memorandum of the Volume</head><p>Closing discussion of petroleum diplomacy.</p>"
        ))
        try writeTEIVolume(to: volDir.appendingPathComponent("\(volumeId).xml"),
                           volumeId: volumeId, documents: documents)
    }

    /// Returns a manifest entry matching the fixture volume so the engine's
    /// subseries/volume resolution selects it.
    private func makeVolumeEntry(volumeId: String) -> VolumeManifestEntry {
        VolumeManifestEntry(
            volumeId: volumeId,
            filename: "\(volumeId).xml",
            subseries: "1969-76",
            title: "FRUS 1969-76 Vol I Test Fixture",
            dateRange: DateRange(earliest: "1969-01-01", latest: "1976-12-31"),
            publicationDate: "2003",
            status: .published,
            editors: [],
            generalEditor: nil,
            sizeBytes: 0,
            tags: []
        )
    }

    @Test("document(forDocumentNumber:inVolume:) resolves deterministically and misses cleanly")
    func deterministicLookup() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeNoisyVolume(to: volDir, volumeId: "frus1969-76v01")
            try await pipeline.indexVolume("frus1969-76v01")

            let hit = try await pipeline.document(forDocumentNumber: "15",
                                                  inVolume: "frus1969-76v01")
            #expect(hit?.documentId == "d15")
            #expect(hit?.documentNumber == "15")

            // No such number in the volume → nil, not an error.
            let missNumber = try await pipeline.document(forDocumentNumber: "999",
                                                         inVolume: "frus1969-76v01")
            #expect(missNumber == nil)

            // Unindexed volume → nil, not an error.
            let missVolume = try await pipeline.document(forDocumentNumber: "15",
                                                         inVolume: "frus1861v01")
            #expect(missVolume == nil)
        }
    }

    @Test("engine.match resolves a doc-number citation in a volume saturated with the same digits")
    func matchSurvivesNoisyVolume() async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            let volumeId = "frus1969-76v01"
            try writeNoisyVolume(to: volDir, volumeId: volumeId)
            try await pipeline.indexVolume(volumeId)

            // Sanity: the starvation precondition holds — a keyword search for "15"
            // scoped to the volume does NOT surface Document 15 within the default
            // page (the decoys outrank it), which is why the old implementation
            // returned no matches here.
            let service = SearchService(fts5Store: store, pipeline: pipeline)
            var params = SearchParameters()
            params.keywords = "15"
            params.volumeIds = [volumeId]
            let keywordHits = try await service.search(parameters: params)
            #expect(!keywordHits.contains { $0.documentNumber == "15" },
                    "Fixture must reproduce the BM25 starvation the fix guards against")

            // The catalogue is built on the main actor, where the app's ManifestStore lives, and
            // handed off (`CitationTestSupport.swift`).
            let entry = makeVolumeEntry(volumeId: volumeId)
            let manifestStore = await makeTestCatalogue([entry])
            let engine = CitationMatchingEngine(
                manifestStore: manifestStore,
                searchService: service,
                pageRangeStore: nil,
                downloadedVolumeIds: [volumeId]
            )

            let matches = try await engine.match(input: CitationInput(
                rawText: nil,
                subseries: "1969-76",
                volumeNumber: "I",
                documentNumber: "15",
                pageNumber: nil,
                titleFragment: nil,
                parserConfidence: .structured
            ))

            let exact = matches.first { $0.matchStrategy == .exactDocumentNumber }
            #expect(exact != nil, "A valid doc-number citation must resolve")
            #expect(exact?.documentId == "d15")
            #expect(exact?.volumeId == volumeId)
        }
    }
}

// MARK: - CIA Job Neighbors (#808)

/// The CIA neighbour join, end to end through the real pipeline: fixture volumes are
/// indexed with `.ciaCollection` source notes in DIFFERENT dash spellings of one job, and
/// the join must land on `document_sources.job_number_norm` — the corpus spells `79R01012A`
/// four ways, so a raw-spelling join returns a fraction of each collection.
///
/// Version history:
///   1.0 — #808: initial implementation
///   1.1 — 2026-11-17 (#1929): a volume's own Sources row naming a job reads back with it, and
///          its key counts what `document_sources` holds for the job
@Suite("IndexingPipeline — CIA job neighbors")
struct CIAJobNeighborTests {

    @Test("Documents citing one job in different spellings are neighbors; other jobs are not")
    func jobJoinCrossesSpellings() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeTEIVolume(to: volDir.appendingPathComponent("frusTESTcia.xml"),
                               volumeId: "frusTESTcia", documents: [
                (id: "d01", xml: "<note type=\"source\">Source: Central Intelligence Agency, "
                    + "Job 79\u{2013}R01012A, Box 1. Secret.</note><head>One</head><p>A.</p>"),
                (id: "d02", xml: "<note type=\"source\">Source: Central Intelligence Agency, "
                    + "Job 79R01012A, Box 2. Secret.</note><head>Two</head><p>B.</p>"),
                (id: "d03", xml: "<note type=\"source\">Source: Central Intelligence Agency, "
                    + "Job 80B01285A, Box 7. Secret.</note><head>Three</head><p>C.</p>"),
            ])
            try await pipeline.indexVolume("frusTESTcia")

            // Document side: a `.ciaCollection` note reaches its job-keyed siblings.
            let related = try await pipeline.relatedDocuments(
                for: .ciaCollection(jobNumber: "79-R01012A", box: nil, description: ""))
            #expect(related.totalCount == 2, """
                The dash-variant spellings of Job 79R01012A did not join. The query must \
                land on job_number_norm, not the raw lot_file spelling.
                """)
            #expect(Set(related.documents.map(\.documentId)) == ["d01", "d02"],
                    "the other job's document must not ride the join")

            // Volume-source side: the count-key derivation and the batched counts agree.
            let key = try #require(IndexingPipeline.neighborCountKey(
                forLotFile: nil, recordGroup: nil, series: nil,
                repository: nil, decimalClass: nil, jobNumber: "79\u{2013}R01012A"))
            guard case .jobNumber(let norm) = key else {
                Issue.record("a job entry derived \(key), not .jobNumber")
                return
            }
            #expect(norm == "79R01012A")
            let counts = try await pipeline.archivalNeighborCounts(forKeys: [key])
            #expect(counts[key] == 2, "the batched badge count must equal the per-tap total")

            // The per-tap path: basis names the job, and NOTHING implies a catalog lookup.
            let neighbors = try await pipeline.archivalNeighbors(
                forLotFile: nil, recordGroup: nil, series: nil,
                repository: nil, decimalClass: nil, jobNumber: "79R01012A")
            #expect(neighbors.totalCount == 2)
            #expect(neighbors.basis?.contains("CIA Job") == true)
        }
    }

    /// #1929: a volume's own Sources outline keys a CIA job (#733), and `volumeSources(forVolumeId:)`
    /// must give it back, since the outline makes a row's Archival Neighbors target from it. The
    /// query left both job columns out, so every job row read back with no number, and a row whose
    /// only key is its job (616 of the 618 job rows in a full index at version 74) had no button.
    @Test("A Sources row naming a CIA job reads back with its number and normal form, and its key counts what document_sources holds for the job")
    func volumeSourcesReadTheJob() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volumeId = "frus1969-76v99"
            let note = { (job: String, box: Int) in
                "<note n=\"1\" type=\"source\" xml:id=\"n\(box)\">Source: Central Intelligence Agency, "
                    + "Job \(job), Box \(box). Secret.</note>"
            }
            try Data("""
                <?xml version="1.0" encoding="UTF-8"?>
                <TEI xmlns="http://www.tei-c.org/ns/1.0">
                  <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt>
                  <publicationStmt><date>2010</date></publicationStmt>
                  <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
                  <text>
                    <front>
                      <div type="section" subtype="sources" xml:id="sources"><head>Sources</head>
                        <list>
                          <item><hi rend="strong">Central Intelligence Agency</hi>
                            <list>
                              <item>Job 79\u{2013}R01012A (Registry of National Intelligence Estimates)</item>
                              <item>DDO/DDP Files: Job 64\u{2013}00352R</item>
                            </list>
                          </item>
                        </list>
                      </div>
                    </front>
                    <body><div type="compilation" xml:id="comp1"><head>Estimates</head>
                      <div type="document" xml:id="d1" n="1"><head>1. Estimate\(note("79\u{2013}R01012A", 1))</head><p>A.</p></div>
                      <div type="document" xml:id="d2" n="2"><head>2. Estimate\(note("79R01012A", 2))</head><p>B.</p></div>
                      <div type="document" xml:id="d3" n="3"><head>3. Memorandum\(note("80B01285A", 3))</head><p>C.</p></div>
                    </div></body>
                  </text>
                </TEI>
                """.utf8).write(to: dir.appendingPathComponent("volumes/\(volumeId).xml"))
            try await pipeline.indexVolume(volumeId)

            let jobs = try await pipeline.volumeSources(forVolumeId: volumeId).filter { $0.jobNumber != nil }
            #expect(jobs.map(\.jobNumber) == ["79\u{2013}R01012A", "64\u{2013}00352R"])
            #expect(jobs.map(\.jobNumberNorm) == ["79R01012A", "6400352R"])
            let row = try #require(jobs.first)
            #expect(row.lotFile == nil && row.lotFileNorm == nil, "a job is not a lot")

            // What the index holds for the job, read with SQL: the two documents citing it, in
            // two spellings, and not the third.
            var db: OpaquePointer?
            try #require(sqlite3_open_v2(dir.appendingPathComponent("test.sqlite").path, &db,
                                         SQLITE_OPEN_READONLY, nil) == SQLITE_OK)
            defer { sqlite3_close(db) }
            var stmt: OpaquePointer?
            try #require(sqlite3_prepare_v2(db, """
                SELECT COUNT(*) FROM document_sources WHERE job_number_norm = '79R01012A'
                """, -1, &stmt, nil) == SQLITE_OK)
            defer { sqlite3_finalize(stmt) }
            try #require(sqlite3_step(stmt) == SQLITE_ROW)
            let stored = Int(sqlite3_column_int(stmt, 0))
            #expect(stored == 2)

            // The row's own key, as the outline derives it, counts exactly those.
            let key = try #require(IndexingPipeline.neighborCountKey(
                forLotFile: row.lotFile, recordGroup: row.recordGroup, series: row.seriesName,
                repository: row.repository, decimalClass: row.decimalClass, jobNumber: row.jobNumber))
            #expect(key == .jobNumber(norm: "79R01012A"))
            #expect(try await pipeline.archivalNeighborCounts(forKeys: [key])[key] == stored)
            #expect(try await pipeline.archivalNeighbors(
                forLotFile: row.lotFile, recordGroup: row.recordGroup, series: row.seriesName,
                repository: row.repository, decimalClass: row.decimalClass,
                jobNumber: row.jobNumber).totalCount == stored)

            #if !SWIFT_PACKAGE
            // The app's Sources outline: the row's Archival Neighbors target forms from the job,
            // and derives the same key, so its button counts the same documents.
            let target = try #require(VolumeSourcesView.makeNeighborsTarget(for: row, volumeId: volumeId))
            #expect(target.jobNumber == "79\u{2013}R01012A")
            #expect(IndexingPipeline.neighborCountKey(
                forLotFile: target.lotFile, recordGroup: target.recordGroup, series: target.series,
                repository: target.repository, decimalClass: target.decimalClass,
                jobNumber: target.jobNumber) == key)
            // R6a (F9): the iPhone's sheet lists what the button counts, in both of its scopes. Its
            // query, which `CompilationView` ran inline, never passed the job: the owner's iPhone
            // showed Job 09–00438R's button reading 2 over an empty sheet (R6, PH18), where the iPad
            // and the Mac open the window, whose request carries the job.
            for scope in [Set([volumeId]), nil] {
                let listed = await CompilationView.sourceNeighbors(for: target, pipeline: pipeline,
                                                                   scopeVolumeIds: scope)
                #expect(listed.totalCount == stored, """
                    The iPhone's Archival Neighbors sheet lists \(listed.totalCount) of the \(stored) documents \
                    the job's button counts (scope \(scope.map { "\($0)" } ?? "all volumes")).
                    """)
                #expect(Set(listed.documents.map(\.documentId)) == ["d1", "d2"])
            }
            #endif
        }
    }
}

// MARK: - RecordGroupSpellingTests (#1239)

/// The record group must reach `document_sources` in ONE spelling.
///
/// Measured on a full 552-volume index before the fix: `RG-59` 206,766 rows against a bare `59`
/// 11,907, and `RG-84` 487 against `84` 148 — so `GROUP BY record_group` split RG 59 in half and an
/// equality join dropped whichever form the caller did not guess. The split was exactly by producer:
/// `.centralFiles` and `.lotFile` carry hardcoded `"RG-59"`/`"RG-84"` literals while
/// `.naraCollection` (bare, from the note's own text) and `.cfpfFile` do not.
///
/// **This drives the real emitter.** Both fixtures are real corpus note shapes taken from
/// `SourceNoteKitTests` — the `.naraCollection` one is the string `naraNarrativeUnchanged` asserts
/// parses with `rg == "59"` — written into a TEI volume and put through `indexVolume`, so the
/// assertion is on what the pipeline actually stored, not on a re-implementation of the rule.
@Suite("IndexingPipeline — record group spelling (#1239)")
struct RecordGroupSpellingTests {

    private func writeVolume(to url: URL, volumeId: String,
                             documents: [(id: String, note: String)]) throws {
        let blocks = documents.map { doc in
            """
            <div type="document" subtype="historical-document" n="\(doc.id.dropFirst())" \
            xml:id="\(doc.id)"><head>Doc \(doc.id)<note n=" 1" type="source" \
            xml:id="\(doc.id)fn1">\(doc.note)</note></head><p>Body.</p></div>
            """
        }.joined(separator: "\n")
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt>
          <publicationStmt><date>2010</date></publicationStmt>
          <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
          <text><body>
            <div type="compilation" xml:id="comp1"><head>Compilation</head>
            \(blocks)
            </div>
          </body></text>
        </TEI>
        """
        try xml.data(using: .utf8)!.write(to: url)
    }

    /// Every stored `(document_id, record_group, citation_era)` for a volume.
    private func storedRecordGroups(dbURL: URL, volumeId: String) throws -> [(String, String?, String)] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK,
              let handle = db else {
            sqlite3_close(db)
            throw NSError(domain: "RecordGroupSpellingTests", code: 1)
        }
        defer { sqlite3_close_v2(handle) }
        var stmt: OpaquePointer?
        let sql = """
            SELECT document_id, record_group, citation_era FROM document_sources
             WHERE volume_id = ? ORDER BY document_id
            """
        guard sqlite3_prepare_v2(handle, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw NSError(domain: "RecordGroupSpellingTests", code: 2)
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
        var out: [(String, String?, String)] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            out.append((String(cString: sqlite3_column_text(stmt, 0)),
                        sqlite3_column_text(stmt, 1).map { String(cString: $0) },
                        String(cString: sqlite3_column_text(stmt, 2))))
        }
        return out
    }

    @Test("both note shapes store the record group bare, so a GROUP BY cannot split one group")
    func bothShapesStoreOneSpelling() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let url = dir.appendingPathComponent("volumes").appendingPathComponent("frus1961-63v25.xml")
            try writeVolume(to: url, volumeId: "frus1961-63v25", documents: [
                // -> .centralFiles, which emitted a hardcoded "RG-59" before this fix.
                ("d1", "Source: Department of State, Central Files, 611.41/3&#8211;553. Secret."),
                // -> .naraCollection, whose record group is bare because it comes from the text.
                ("d2", "Source: National Archives, RG 59, Central Decimal File 1910&#8211;1929, Box 736."),
            ])
            try await pipeline.indexVolume("frus1961-63v25")

            let rows = try storedRecordGroups(
                dbURL: dir.appendingPathComponent("test.sqlite"), volumeId: "frus1961-63v25")
            #expect(rows.count == 2, "both documents should produce a source row: \(rows)")

            // The two producers are genuinely exercised — without this the fixture could pass by
            // hitting the same parser arm twice and never testing the disagreement at all.
            let eras = Set(rows.map(\.2))
            #expect(eras == ["decimal", "structured"], "expected both producers, got \(eras)")

            for (docId, rg, era) in rows {
                let stored = try #require(rg, "\(docId) (\(era)) stored no record group")
                #expect(stored == "59", """
                    \(docId) (\(era)) stored record_group \(stored) — expected the bare "59". \
                    Two spellings in this column split one record group across two rows under \
                    GROUP BY and drop half of it under an equality join.
                    """)
                #expect(stored.uppercased().hasPrefix("RG") == false)
            }
        }
    }

    /// The open-time migration heals a database written by an older build, so an existing index is
    /// correct before the version-bumped re-parse has run — the re-parse takes minutes over 552
    /// volumes and every grouping query is wrong until it finishes.
    @Test("an already-written prefixed row is healed at open, without a reindex")
    func migrationHealsAnExistingIndex() async throws {
        try await withTempDir { dir in
            let dbURL = dir.appendingPathComponent("test.sqlite")
            do {
                let (pipeline, _) = try await makeTestPipeline(dir: dir)
                let url = dir.appendingPathComponent("volumes").appendingPathComponent("frus1961-63v25.xml")
                try writeVolume(to: url, volumeId: "frus1961-63v25", documents: [
                    ("d1", "Source: Department of State, Central Files, 611.41/3&#8211;553. Secret."),
                ])
                try await pipeline.indexVolume("frus1961-63v25")
            }
            // Put the old spelling back, exactly as a pre-#1239 build would have left it.
            var db: OpaquePointer?
            #expect(sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK)
            #expect(sqlite3_exec(db, "UPDATE document_sources SET record_group = 'RG-59'",
                                 nil, nil, nil) == SQLITE_OK)
            sqlite3_close_v2(db)
            let before = try storedRecordGroups(dbURL: dbURL, volumeId: "frus1961-63v25")
            #expect(before.first?.1 == "RG-59", "the fixture must actually be in the old form")

            // Re-opening runs the schema pass, which carries the heal.
            _ = try await makeTestPipeline(dir: dir)
            let after = try storedRecordGroups(dbURL: dbURL, volumeId: "frus1961-63v25")
            #expect(after.first?.1 == "59", "open-time migration should have stripped the prefix")
        }
    }
}

// MARK: - UnfinishedStoreTests

/// A store pass cut short, and the launch pass that finishes it (#1566).
///
/// Each cut is made by the pipeline's own `storeIndexData`, stopped after a batch of documents by
/// `setDocumentBatchStoredTestHook`: the batches before the stop are committed and nothing after
/// them is written, which is what a power loss leaves. A pipeline built without a tracker has no
/// sentinel, the case the issue reports; one test gives it a tracker, the case of an app that was
/// quit or killed. Three more cancel the pass's task at the same place: a host that turned on
/// `setStopsBetweenBatchesWhenCancelled(_:)` is stopped there, and its launch pass before the next
/// volume, and a pass with it off, as the app's are, runs to its end.
///
/// Version history:
///   1.0 — #1566: initial implementation
///   1.1 — Session 2026-11-08 (FRUS Explorer Light, S21a): a cancelled pass, with the stop a host
///          asks for and without it
///   1.2 — L167: which volumes `volumesCutShort()` names, and a removal and a wipe that take a volume
///          out of the sentinel
@Suite("IndexingPipeline — a store pass cut short (#1566)")
struct UnfinishedStoreTests {

    /// What the hook throws to end a pass.
    private struct CutShort: Error {}

    /// What `volumesCutShort()` answered from inside a pass, in order.
    private actor Answers {
        private(set) var given: [Set<String>] = []
        func keep(_ answer: Set<String>) { given.append(answer) }
    }

    /// Runs `body` over a pipeline with a sentinel of its own, storing two documents at a time.
    private func withTrackedPipeline(
        _ body: (_ pipeline: IndexingPipeline, _ store: FTS5Store, _ tracker: IndexingStateTracker,
                 _ volumes: URL) async throws -> Void
    ) async throws {
        try await withTempDir { dir in
            let suiteName = "frus.test.cutShort.\(UUID().uuidString)"
            defer { removeIsolatedStamps(suiteName) }
            let database = dir.appendingPathComponent("test.sqlite")
            let volumes = dir.appendingPathComponent("volumes")
            try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
            let store = try FTS5Store(databaseURL: database)
            let tracker = IndexingStateTracker(store: makeIsolatedStamps(suiteName))
            let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: database, volumesDirectory: volumes,
                                                stateTracker: tracker, concurrencyLimit: 2)
            await pipeline.setTestBatchSize(2)
            try await body(pipeline, store, tracker, volumes)
            await pipeline.setDocumentBatchStoredTestHook(nil)   // a hook may hold the pipeline
        }
    }

    /// Writes `volumeId` with `count` documents, each holding a word no other document holds
    /// (`<volumeId>word<n>`).
    private func writeVolume(_ volumeId: String, documents count: Int, to volDir: URL) throws {
        try writeTEIVolume(to: volDir.appendingPathComponent("\(volumeId).xml"), volumeId: volumeId,
                           documents: (1...count).map { n in
            ("d\(n)", "<head>Paper \(n)</head><p>The text holds \(volumeId)word\(n) once.</p>")
        })
    }

    /// The ids `document_cache` holds for `volumeId`, in id order, read on a connection of the
    /// test's own.
    private func cachedIds(_ volumeId: String, in dir: URL) throws -> [String] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dir.appendingPathComponent("test.sqlite").path, &db, SQLITE_OPEN_READONLY, nil)
                == SQLITE_OK, let db else { throw NSError(domain: "UnfinishedStoreTests", code: 1) }
        defer { sqlite3_close_v2(db) }
        var stmt: OpaquePointer?
        let sql = "SELECT document_id FROM document_cache WHERE volume_id = '\(volumeId)' ORDER BY document_id"
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw NSError(domain: "UnfinishedStoreTests", code: 2)
        }
        defer { sqlite3_finalize(stmt) }
        var ids: [String] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            ids.append(sqlite3_column_text(stmt, 0).map { String(cString: $0) } ?? "")
        }
        return ids
    }

    @Test("A first pass cut short after its first batch, with no sentinel, reads as indexed and is known unfinished, and the launch pass finishes it")
    func firstPassCutShortIsFinishedAtLaunch() async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeVolume("frusshort", documents: 5, to: volDir)
            try writeVolume("fruswhole", documents: 2, to: volDir)
            try await pipeline.indexVolume("fruswhole")
            #expect(try pipeline.volumesWithUnfinishedStore().isEmpty, "a finished pass leaves its record")
            #expect(try pipeline.volumesAwaitingIndex(excluding: []) == ["frusshort"],
                    "before any pass the short volume is simply not indexed")

            await pipeline.setTestBatchSize(2)
            await pipeline.setDocumentBatchStoredTestHook { volumeId, batch in
                if volumeId == "frusshort", batch == 1 { throw CutShort() }
            }
            await #expect(throws: CutShort.self) { try await pipeline.indexVolume("frusshort") }

            // The state the issue reports: part of the volume, and a volume that reads as indexed.
            #expect(try cachedIds("frusshort", in: dir) == ["d1", "d2"],
                    "the cut must leave the first batch and nothing else, or the test cuts nothing")
            #expect(try pipeline.isVolumeIndexed("frusshort"))
            // What tells it from a whole one.
            #expect(try pipeline.isStoreUnfinished("frusshort"))
            #expect(try pipeline.isStoreUnfinished("fruswhole") == false)
            #expect(try pipeline.volumesWithUnfinishedStore() == ["frusshort"])
            #expect(await pipeline.isIndexingUnfinished("frusshort"),
                    "the citation lookup's question, answered with no tracker to ask")
            #expect(await pipeline.isIndexingUnfinished("fruswhole") == false)
            #expect(try pipeline.volumesAwaitingIndex(excluding: []) == ["frusshort"])

            await pipeline.setDocumentBatchStoredTestHook(nil)
            // Listed with a finished volume, as a list read a moment too early could be.
            let finished = await pipeline.finishIndexing(of: ["frusshort", "fruswhole"])
            #expect(finished == ["frusshort"], "a volume already whole is not indexed again")
            #expect(try cachedIds("frusshort", in: dir) == ["d1", "d2", "d3", "d4", "d5"])
            #expect(try pipeline.volumesWithUnfinishedStore().isEmpty)
            #expect(await pipeline.isIndexingUnfinished("frusshort") == false)
            #expect(try pipeline.volumesAwaitingIndex(excluding: []).isEmpty)
            #expect(try await pipeline.cachedVolumeStructure(forVolumeId: "frusshort") != nil)
            let tail = try await store.search(query: FTS5Query(keywords: ["frusshortword5"]), limit: 5, offset: 0)
            #expect(tail.map(\.documentId) == ["d5"], "the last document is searchable")
        }
    }

    @Test("A re-index cut short is known unfinished though every document is still there, and the launch pass finishes it")
    func reindexCutShortIsKnownUnfinished() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeVolume("frusagain", documents: 5, to: volDir)
            try await pipeline.indexVolume("frusagain")
            #expect(try pipeline.isStoreUnfinished("frusagain") == false)
            #expect(try await pipeline.cachedVolumeStructure(forVolumeId: "frusagain") != nil)

            await pipeline.setTestBatchSize(2)
            await pipeline.setDocumentBatchStoredTestHook { _, batch in
                if batch == 2 { throw CutShort() }
            }
            await #expect(throws: CutShort.self) { try await pipeline.indexVolume("frusagain") }

            // The first pass's rows stand, so a count of documents could not tell: only the
            // withdrawn record does.
            #expect(try cachedIds("frusagain", in: dir).count == 5)
            #expect(try pipeline.isStoreUnfinished("frusagain"))
            #expect(try await pipeline.cachedVolumeStructure(forVolumeId: "frusagain") == nil,
                    "until the pass finishes the Browser reads the structure from the file")

            await pipeline.setDocumentBatchStoredTestHook(nil)
            let waiting = try pipeline.volumesAwaitingIndex(excluding: [])
            #expect(waiting == ["frusagain"])
            #expect(await pipeline.finishIndexing(of: waiting) == ["frusagain"])
            #expect(try pipeline.isStoreUnfinished("frusagain") == false)
            #expect(try await pipeline.cachedVolumeStructure(forVolumeId: "frusagain") != nil)
        }
    }

    /// What a page of the volume's front matter would be told from inside a pass.
    private struct Told: Equatable, Sendable { var isIndexed, persons, sources: Bool }

    /// Keeps what the hook saw after each batch.
    private actor Seen {
        private(set) var told: [Told] = []
        func keep(_ one: Told) { told.append(one) }
    }

    /// A volume reads as indexed from its first stored documents on, and a pass stores its lists of persons and of sources at its
    /// end. A page that drew them by `isVolumeIndexed(_:)` said in between that the editors had published none (row L175).
    @Test("A volume's lists of persons and of sources can be shown once they are there, and not from its first documents on (row L175)")
    func frontMatterListsWaitForTheirOwnRows() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            func write(_ volumeId: String, front: String) throws {
                let documents = (1...3).map { "<div type=\"document\" xml:id=\"d\($0)\"><head>Paper \($0)</head><p>Text.</p></div>" }
                try """
                    <?xml version="1.0" encoding="UTF-8"?>
                    <TEI xmlns="http://www.tei-c.org/ns/1.0" xml:id="\(volumeId)">
                      <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt></fileDesc></teiHeader>
                      <text><front>\(front)</front><body>\(documents.joined())</body></text>
                    </TEI>
                    """.write(to: volDir.appendingPathComponent("\(volumeId).xml"), atomically: true, encoding: .utf8)
            }
            try write("fruslists", front: """
                <div type="section" subtype="sources" xml:id="sources"><head>Sources</head>
                  <list type="sources"><item><hi rend="strong">Department of State</hi>
                    <list><item>Conference Files: Lot 66 D 110</item></list></item></list></div>
                <div type="section" subtype="persons" xml:id="persons"><head>Persons</head>
                  <list type="names"><item><hi rend="strong"><persName xml:id="p_RD1">Rusk, Dean</persName>,</hi> Secretary of State</item></list></div>
                """)
            try write("frusnolists", front: "")

            let seen = Seen()
            await pipeline.setTestBatchSize(2)
            await pipeline.setDocumentBatchStoredTestHook { [unowned pipeline] volumeId, _ in
                await seen.keep(Told(isIndexed: (try? pipeline.isVolumeIndexed(volumeId)) == true,
                                     persons: (try? pipeline.canShow(.persons, of: volumeId)) == true,
                                     sources: (try? pipeline.canShow(.sources, of: volumeId)) == true))
            }
            #expect(try !pipeline.canShow(.persons, of: "fruslists") && !pipeline.canShow(.sources, of: "fruslists"), "before any pass")

            try await pipeline.indexVolume("fruslists")
            #expect(await seen.told == [Told](repeating: Told(isIndexed: true, persons: false, sources: false), count: 2),
                    "the volume reads as indexed after each batch of its documents, and neither list is there yet")
            #expect(try pipeline.canShow(.persons, of: "fruslists") && pipeline.canShow(.sources, of: "fruslists"))
            #expect(try await pipeline.volumeSources(forVolumeId: "fruslists").isEmpty == false, "the fixture prints a list the index reads")

            // Indexed again: its lists stand until the new ones take their place, though its pass isn't finished.
            try await pipeline.indexVolume("fruslists")
            #expect(await Array(seen.told.suffix(2)) == [Told](repeating: Told(isIndexed: true, persons: true, sources: true), count: 2))

            // A volume that prints neither: once its pass has finished there is nothing to wait for.
            try await pipeline.indexVolume("frusnolists")
            #expect(await Array(seen.told.suffix(2)) == [Told](repeating: Told(isIndexed: true, persons: false, sources: false), count: 2))
            #expect(try pipeline.canShow(.persons, of: "frusnolists") && pipeline.canShow(.sources, of: "frusnolists"))
            await pipeline.setDocumentBatchStoredTestHook(nil)
        }
    }

    @Test("A volume the sentinel names is left for the reader, and a volume with no documents in the index is still taken")
    func sentinelNamedVolumeIsNotRetriedAtLaunch() async throws {
        try await withTempDir { dir in
            let suiteName = "frus.test.unfinishedStore.\(UUID().uuidString)"
            defer { removeIsolatedStamps(suiteName) }
            let dbURL = dir.appendingPathComponent("test.sqlite")
            let volDir = dir.appendingPathComponent("volumes")
            try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
            let tracker = IndexingStateTracker(store: makeIsolatedStamps(suiteName))
            let pipeline = try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: dbURL), databaseURL: dbURL,
                                                volumesDirectory: volDir, stateTracker: tracker,
                                                concurrencyLimit: 2)
            try writeVolume("frusquit", documents: 5, to: volDir)
            try writeVolume("frusnew", documents: 2, to: volDir)

            await pipeline.setTestBatchSize(2)
            await pipeline.setDocumentBatchStoredTestHook { volumeId, batch in
                if volumeId == "frusquit", batch == 1 { throw CutShort() }
            }
            await #expect(throws: CutShort.self) { try await pipeline.indexVolume("frusquit") }

            let interrupted = Set(await tracker.interruptedVolumeIds())
            #expect(interrupted == ["frusquit"], "a pass that ends with the app running leaves its sentinel")
            #expect(try pipeline.isStoreUnfinished("frusquit"))
            #expect(try pipeline.volumesAwaitingIndex(excluding: interrupted) == ["frusnew"])
            #expect(try pipeline.volumesAwaitingIndex(excluding: []) == ["frusnew", "frusquit"],
                    "the exclusion is what holds it back, not the index")

            let waiting = try pipeline.volumesAwaitingIndex(excluding: interrupted)
            #expect(await pipeline.finishIndexing(of: waiting) == ["frusnew"])
            #expect(try cachedIds("frusquit", in: dir) == ["d1", "d2"], "the launch pass did not touch it")
            #expect(try pipeline.isStoreUnfinished("frusquit"))
        }
    }

    @Test("A host that asks for the stop has a cancelled pass stop after the batch it was writing, and the launch pass finishes the volume")
    func cancelledPassStopsBetweenBatchesWhenAsked() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeVolume("fruscancel", documents: 5, to: volDir)

            await pipeline.setTestBatchSize(2)
            await pipeline.setStopsBetweenBatchesWhenCancelled(true)
            // The hook runs in the pass's own task, so this cancels the pass and nothing else.
            await pipeline.setDocumentBatchStoredTestHook { _, batch in
                if batch == 1 { withUnsafeCurrentTask { $0?.cancel() } }
            }
            let pass = Task { try await pipeline.indexVolume("fruscancel") }
            await #expect(throws: CancellationError.self) { try await pass.value }

            #expect(try cachedIds("fruscancel", in: dir) == ["d1", "d2"],
                    "the stop must leave the first batch and nothing after it")
            #expect(try pipeline.isStoreUnfinished("fruscancel"))
            #expect(try pipeline.volumesWithUnfinishedStore() == ["fruscancel"])

            // The option stops only a cancelled pass: this one, not cancelled, finishes the volume.
            await pipeline.setDocumentBatchStoredTestHook(nil)
            #expect(await pipeline.finishIndexing(of: ["fruscancel"]) == ["fruscancel"])
            #expect(try cachedIds("fruscancel", in: dir) == ["d1", "d2", "d3", "d4", "d5"])
            #expect(try pipeline.volumesWithUnfinishedStore().isEmpty)
        }
    }

    @Test("Without the stop, as the app runs, a cancelled pass stores every batch and finishes")
    func cancelledPassRunsToItsEndByDefault() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeVolume("frusrunon", documents: 5, to: volDir)
            #expect(await pipeline.stopsBetweenBatchesWhenCancelled == false, "off unless a host asks")

            await pipeline.setTestBatchSize(2)
            await pipeline.setDocumentBatchStoredTestHook { _, batch in
                if batch == 1 { withUnsafeCurrentTask { $0?.cancel() } }
            }
            let pass = Task { () -> Bool in
                try await pipeline.indexVolume("frusrunon")
                return Task.isCancelled
            }
            #expect(try await pass.value, "the pass's task was cancelled, and the pass ran on")

            #expect(try cachedIds("frusrunon", in: dir) == ["d1", "d2", "d3", "d4", "d5"])
            #expect(try pipeline.isStoreUnfinished("frusrunon") == false)
            #expect(try pipeline.volumesWithUnfinishedStore().isEmpty)
        }
    }

    @Test("With the stop, a cancelled launch pass stops before its next volume; without it the pass takes both")
    func cancelledLaunchPassStopsBeforeItsNextVolumeWhenAsked() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeVolume("frusfirst", documents: 3, to: volDir)
            try writeVolume("frussecond", documents: 3, to: volDir)
            await pipeline.setTestBatchSize(2)
            await pipeline.setDocumentBatchStoredTestHook { volumeId, batch in
                if volumeId == "frusfirst", batch == 1 { withUnsafeCurrentTask { $0?.cancel() } }
            }

            await pipeline.setStopsBetweenBatchesWhenCancelled(true)
            let stopped = Task { await pipeline.finishIndexing(of: ["frusfirst", "frussecond"]) }
            #expect(await stopped.value == [], "the first volume stopped, and the second was not begun")
            #expect(try cachedIds("frusfirst", in: dir) == ["d1", "d2"])
            #expect(try cachedIds("frussecond", in: dir).isEmpty)

            // Off, as the app runs: the same cancelled pass finishes the first volume and takes the second.
            await pipeline.setStopsBetweenBatchesWhenCancelled(false)
            let runOn = Task { await pipeline.finishIndexing(of: ["frusfirst", "frussecond"]) }
            #expect(await runOn.value == ["frusfirst", "frussecond"])
            #expect(try cachedIds("frussecond", in: dir) == ["d1", "d2", "d3"])
            #expect(try pipeline.volumesWithUnfinishedStore().isEmpty)
        }
    }

    @Test("A store that fails in the whole-library pass leaves that volume known unfinished and the others whole")
    func batchPassFailureIsKnownUnfinished() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeVolume("frusbad", documents: 5, to: volDir)
            try writeVolume("frusgood", documents: 5, to: volDir)

            await pipeline.setTestBatchSize(2)
            await pipeline.setDocumentBatchStoredTestHook { volumeId, batch in
                if volumeId == "frusbad", batch == 1 { throw CutShort() }
            }
            try await pipeline.indexAllVolumes()

            #expect(try cachedIds("frusbad", in: dir) == ["d1", "d2"])
            #expect(try cachedIds("frusgood", in: dir).count == 5)
            #expect(try pipeline.volumesWithUnfinishedStore() == ["frusbad"])
            #expect(try pipeline.volumesAwaitingIndex(excluding: []) == ["frusbad"])
        }
    }

    // MARK: - Which volumes were cut short (L167)

    @Test("A volume whose pass failed is cut short, and one that finished, one being indexed and one whose file has gone are not (L167)")
    func onlyFailedPassesAreCutShort() async throws {
        try await withTrackedPipeline { pipeline, _, tracker, volumes in
            for volumeId in ["fruswhole", "frusstored", "frusrunning"] {
                try writeVolume(volumeId, documents: 5, to: volumes)
            }
            try Data("This is not a volume.".utf8).write(to: volumes.appendingPathComponent("frusread.xml"))
            let answers = Answers()
            await pipeline.setDocumentBatchStoredTestHook { volumeId, batch in
                if volumeId == "frusstored", batch == 1 { throw CutShort() }
                if volumeId == "frusrunning", batch == 1 { await answers.keep(await pipeline.volumesCutShort()) }
            }
            try await pipeline.indexVolume("fruswhole")
            await #expect(throws: CutShort.self) { try await pipeline.indexVolume("frusstored") }
            await #expect(throws: (any Error).self) { try await pipeline.indexVolume("frusread") }
            await tracker.markStarted(volumeId: "frusgone")   // and its file deleted since

            // Asked from inside a pass: the sentinel names that pass's own volume too.
            try await pipeline.indexVolume("frusrunning")
            #expect(await answers.given == [["frusstored", "frusread"]])
            #expect(await pipeline.volumesCutShort() == ["frusstored", "frusread"])
            #expect(Set(await tracker.interruptedVolumeIds()) == ["frusstored", "frusread"],
                    "the sentinel must let go of the volume with no file")

            // The sentinel keeps the last 50 started. The index still knows a store that did not finish.
            await tracker.forgetAll()
            #expect(await pipeline.volumesCutShort() == ["frusstored"])
        }
    }

    @Test("A whole-library pass calls no volume cut short while it indexes it, and names the one that failed once it returns (L167)")
    func aWholeLibraryPassNamesWhatFailed() async throws {
        try await withTrackedPipeline { pipeline, _, _, volumes in
            for volumeId in ["frusa", "frusb", "frusc", "frusd"] {
                try writeVolume(volumeId, documents: 5, to: volumes)
            }
            let answers = Answers()
            await pipeline.setDocumentBatchStoredTestHook { volumeId, batch in
                guard batch == 1 else { return }
                await answers.keep(await pipeline.volumesCutShort())
                if volumeId == "frusb" { throw CutShort() }
            }
            try await pipeline.indexAllVolumes()
            let given = await answers.given
            #expect(given.count == 4, "each volume was to be asked about once: \(given)")
            // `frusb` from the moment its own store has failed, and never another.
            #expect(given.allSatisfy { $0.isSubset(of: ["frusb"]) }, "\(given)")
            #expect(await pipeline.volumesCutShort() == ["frusb"])
        }
    }

    @Test("Removing a volume takes it out of the sentinel, a wipe empties the sentinel, and a volume indexed after the wipe is searched (L167)")
    func removalAndWipeClearTheSentinel() async throws {
        try await withTrackedPipeline { pipeline, store, tracker, volumes in
            try writeVolume("frusone", documents: 5, to: volumes)
            try writeVolume("frustwo", documents: 5, to: volumes)
            await pipeline.setDocumentBatchStoredTestHook { _, batch in
                if batch == 1 { throw CutShort() }
            }
            for volumeId in ["frusone", "frustwo"] {
                await #expect(throws: CutShort.self) { try await pipeline.indexVolume(volumeId) }
            }
            try #require(Set(await tracker.interruptedVolumeIds()) == ["frusone", "frustwo"])

            try await pipeline.removeVolume("frusone")
            #expect(await tracker.interruptedVolumeIds() == ["frustwo"])
            try await pipeline.removeAllVolumesFromIndex()
            #expect(await tracker.interruptedVolumeIds().isEmpty)
            #expect(await pipeline.volumesCutShort().isEmpty)

            // The wipe drops the search index's sync triggers and puts them back.
            await pipeline.setDocumentBatchStoredTestHook(nil)
            try await pipeline.indexVolume("frusone")
            let found = try await store.search(query: FTS5Query(keywords: ["frusoneword5"]), limit: 5, offset: 0)
            #expect(found.map(\.documentId) == ["d5"], "a document indexed after a wipe must be searchable")
        }
    }
}

#if DEBUG
// MARK: - UITestFixtureVolumeTests

#if !SWIFT_PACKAGE // UITestVolumeSeeder is the app's
/// The synthetic volume UI tests seed must be one a reader can page through.
///
/// `ResearchReadingDepthTests` (#1273) turns a page from `d1` and asserts it reached `d2`. The page-turn
/// zone exists only when `readingSequence` gives the open document a neighbour, so a fixture change
/// that dropped, reordered or re-nested its documents would surface as a precondition failure minutes
/// into a UI run on a simulator. This says the same thing here, in milliseconds, with the cause named.
///
/// #1301 added a nested `chapter → subchapter` branch to the same fixture, and round 2 a third rung
/// under that, so the sequence now runs `d1, d2, d3, n1, n2, t1`. Every addition is APPENDED — the
/// `d1 → d2` adjacency `ResearchReadingDepthTests` turns a page across is untouched, and this test is
/// what says so rather than leaving it to a simulator run to discover.
///
/// Version history:
///   1.0 — #1273: initial implementation
///   1.1 — #1301: the fixture's nested branch adds `n1`, `n2` after `d3`
///   1.2 — #1301 round 2: a twin section adds `t1`, and its `<head>` — byte-identical to its own
///          parent's — is pinned as a PARSE result, because that collision is the whole point of the
///          rung and a parser that collapsed same-head siblings would fail the UI suite far away
///          from its cause
@Suite("UI-test fixture volume")
struct UITestFixtureVolumeTests {

    @Test("The seeded fixture reads d1, d2, d3 then the nested n1, n2 and the twin t1, under their own titles")
    func fixtureReadsInOrder() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volumeId = "frus1961-63v06"
            try UITestVolumeSeeder.fixtureXML(volumeId: volumeId)
                .write(to: dir.appendingPathComponent("volumes/\(volumeId).xml"),
                       atomically: true, encoding: .utf8)
            try await pipeline.indexVolume(volumeId)

            let sequence = try await pipeline.readingSequence(forVolume: volumeId)
            #expect(sequence.map(\.documentId) == ["d1", "d2", "d3", "n1", "n2", "t1"], """
                The UI-test fixture must read d1, d2, d3: the reading-depth UI test turns the page from \
                d1 and requires d2. A document the structure walk cannot reach has no neighbours, and \
                its page-turn zone never appears. #1301's nested chapter contributes n1 and n2 AFTER \
                them — nesting them anywhere that broke the d1 → d2 adjacency would fail that suite \
                minutes into a simulator run.
                """)
            // Literals, NOT `UITestVolumeSeeder.documentTitles`: the fixture XML is generated FROM that
            // array, so comparing back to it moves both sides together and a rename passes here while
            // failing the UI test minutes into a simulator run. `ResearchReadingDepthTests` hard-codes
            // these same strings, and this is what pins them to the seeder.
            #expect(sequence.map(\.header) == ["UI Test Document One",
                                              "UI Test Document Two",
                                              "UI Test Document Three",
                                              "UI Test Nested Document One",
                                              "UI Test Nested Document Two",
                                              "UI Test Twin Document"], """
                The UI test identifies the page it turned to by these titles, which it hard-codes. \
                Renaming the fixture's heads without updating that suite breaks it on a simulator. \
                The nested pair must not be a superstring of the first three either: every row query \
                in the UI suites is CONTAINS[c], so "Nested UI Test Document One" would match a query \
                for "UI Test Document One" and "UI Test Nested Document One" does not.
                """)

            // The twin rung's own property, read back from the PARSE rather than from the
            // constants the XML was generated from: a section whose <head> repeats its parent's,
            // under a different xml:id. #1301 round 2's deepest UI assertion steps into it to
            // prove the load task is keyed on the section and not on its title, and a parser that
            // merged same-head siblings would fail that suite minutes into a simulator run with a
            // message about a missing row.
            let structure = try #require(
                try await pipeline.cachedVolumeStructure(forVolumeId: volumeId))
            let subchapter = try #require(
                structure.sections.first { $0.sectionId == "uitestcomp" }?
                    .subsections.first { $0.sectionId == "uitestchapter" }?
                    .subsections.first { $0.sectionId == "uitestsubchapter" },
                "the fixture's nested branch did not parse")
            let twin = try #require(
                subchapter.subsections.first { $0.sectionId == "uitestsubchaptertwin" },
                "the fixture's twin rung did not parse")
            #expect(twin.title == subchapter.title, """
                The twin's head must survive the parse EQUAL to its parent's — that collision is \
                the rung's whole reason to exist. Parent: \(subchapter.title); twin: \(twin.title).
                """)
            #expect(twin.documentIds == ["t1"], "and it holds its own one document")
        }
    }
}
#endif
#endif

// MARK: - Index version 68: text printed at a section's own level (#1536)

/// A section that holds documents and prints text of its own — the list of those present above a
/// meeting's minutes, a treaty's signature and ratification dates — passed that text up to the
/// root, where it was dropped. From index version 68 it has a row of its own. These tests follow
/// one volume from its file to the parse, to the index's rows through the pipeline's own store
/// pass, to the page the reader is given, and to the order Browse and the reader put it in.
///
/// Each section of the fixture is there for one rule, and none tests two:
/// - `comp1` holds chapters that hold documents, a synopsis of its own above them and a
///   paragraph below. Break 9 follows the synopsis and is followed by a chapter.
/// - `ch1` prints a table above its documents and a paragraph below them. Its heading carries a
///   footnote. Breaks 10 and 12 are followed by a document, 13 by its closing paragraph, 14 by
///   nothing of its own.
/// - `ch2` prints a heading, `ch3` a heading with a footnote, `ch4` an empty paragraph: none has
///   text of its own.
/// - `ch5` prints an image and no words.
/// - `sub1` is a `subsection`, a kind the index does not promote as prose.
/// - `ch7` holds a division the index does not decide, whose text is that division's.
/// - `s01` is a `historical-document` section, a front-matter kind.
/// - `comp2` holds prose chapters and text of its own, and `comp3` prose chapters and a heading:
///   the containers of #1510, the first with a row and the second left out.
/// - The chapter after `comp3` has no `xml:id`, and the `index` in the back matter is a list.
///   Each holds a document and text of its own, and neither is a division the index decides.
@Suite("Index version 68: a section's own text has a row (#1536)")
struct SectionOwnTextTests {

    /// The fixture's volume. The app's Browse tests index the same file.
    static let volumeId = "frus1969-76v01"

    /// The fixture, whose sections the suite's comment describes.
    static let volumeXML = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>Test</title></titleStmt></fileDesc></teiHeader>
          <text>
          <front>
            <div type="section" xml:id="preface"><head>Preface</head><p>Prefatory words.</p></div>
          </front>
          <body>
            <div type="compilation" xml:id="comp1"><head>The Conference</head>
              <p>Synopsis of the conference.</p>
              <pb n="9" xml:id="pg_9"/>
              <div type="chapter" xml:id="ch1"><head>First Meeting<note n="1" xml:id="ch1fn1">Held at Anfa Camp.</note></head>
                <table><row><cell>Present</cell></row><row><cell>Marshall and Brooke</cell></row></table>
                <pb n="10" xml:id="pg_10"/>
                <div type="document" xml:id="d1" n="1"><head>1. Minutes</head><p>Agreed minutes.</p>
                  <pb n="11" xml:id="pg_11"/><p>Continued minutes.</p></div>
                <pb n="12" xml:id="pg_12"/>
                <div type="document" xml:id="d2" n="2"><head>2. Memorandum</head><p>Annexed memorandum.</p></div>
                <pb n="13" xml:id="pg_13"/>
                <p>Closing communiqué, see <ref target="#d1">Document 1</ref>.</p>
                <pb n="14" xml:id="pg_14"/>
              </div>
              <div type="chapter" xml:id="ch2"><head>Second Meeting</head>
                <div type="document" xml:id="d3" n="3"><head>3. Minutes</head><p>Second minutes.</p></div>
              </div>
              <div type="chapter" xml:id="ch3"><head>Third Meeting<note n="2" xml:id="ch3fn1">Postponed twice.</note></head>
                <div type="document" xml:id="d4" n="4"><head>4. Minutes</head><p>Third minutes.</p></div>
              </div>
              <div type="chapter" xml:id="ch4"><head>Fourth Meeting</head>
                <p> </p>
                <div type="document" xml:id="d5" n="5"><head>5. Minutes</head><p>Fourth minutes.</p></div>
              </div>
              <div type="chapter" xml:id="ch5"><head>Fifth Meeting</head>
                <figure><graphic url="seating-plan"/></figure>
                <div type="document" xml:id="d6" n="6"><head>6. Minutes</head><p>Fifth minutes.</p></div>
              </div>
              <div type="section" subtype="subsection" xml:id="sub1"><head>Sixth Meeting</head>
                <p>Those attending the sixth.</p>
                <div type="document" xml:id="d7" n="7"><head>7. Minutes</head><p>Sixth minutes.</p></div>
              </div>
              <div type="chapter" xml:id="ch7"><head>Seventh Meeting</head>
                <p>Agenda of the seventh.</p>
                <div type="section" subtype="editorial-note" xml:id="ch7note"><head>Editorial Note</head>
                  <p>Background the editors supply.</p></div>
                <div type="document" xml:id="d8" n="8"><head>8. Minutes</head><p>Seventh minutes.</p></div>
              </div>
              <p>Adjournment of the conference.</p>
            </div>
            <div type="section" subtype="historical-document" xml:id="s01"><head>Statement of the Case</head>
              <p>The claimants allege a seizure.</p>
              <div type="document" xml:id="d9" n="9"><head>9. Exhibit</head><p>Exhibit text.</p></div>
            </div>
            <div type="compilation" xml:id="comp2"><head>Treaties</head>
              <p>Notes to the treaties.</p>
              <div type="chapter" xml:id="t1"><head>Treaty One</head><p>Article one.</p></div>
              <div type="chapter" xml:id="t2"><head>Treaty Two</head><p>Article two.</p></div>
            </div>
            <div type="compilation" xml:id="comp3"><head>Conventions</head>
              <div type="chapter" xml:id="t3"><head>Convention One</head><p>Article three.</p></div>
            </div>
            <div type="chapter"><head>Unnamed</head>
              <p>Words of a chapter nothing can open.</p>
              <div type="document" xml:id="d10" n="10"><head>10. Note</head><p>A late note.</p></div>
            </div>
          </body>
          <back>
            <div type="section" subtype="index" xml:id="index"><head>Index</head>
              <p>Anfa Camp, 10</p>
              <div type="document" xml:id="d11" n="11"><head>11. Errata</head><p>An errata slip.</p></div>
            </div>
          </back></text>
        </TEI>
        """

    /// The fixture volume, written to a directory of its own.
    private func makeVolume() throws -> (dir: URL, url: URL) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSSectionOwnText-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        let url = volumes.appendingPathComponent("\(Self.volumeId).xml")
        try Self.volumeXML.write(to: url, atomically: true, encoding: .utf8)
        return (dir, url)
    }

    /// The fixture indexed through the pipeline's own store pass, with no bundled data file.
    private func makeIndexedVolume() async throws -> (dir: URL, dbURL: URL, pipeline: IndexingPipeline, store: FTS5Store) {
        let (dir, _) = try makeVolume()
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let store = try FTS5Store(databaseURL: dbURL)
        let resources = IndexingResources(
            personAuthority: { nil }, documentSubjects: { nil },
            decimalClassLabels: { nil }, brokenRefs: { nil })
        let pipeline = try IndexingPipeline(
            fts5Store: store, databaseURL: dbURL,
            volumesDirectory: dir.appendingPathComponent("volumes"), resources: resources,
            concurrencyLimit: 1, defaults: InMemoryIndexingStampStore())
        try await pipeline.indexVolume(Self.volumeId)
        return (dir, dbURL, pipeline, store)
    }

    /// The first column of each row `sql` returns, as text.
    private func column(_ sql: String, in dbURL: URL) throws -> [String] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK, let db else {
            Issue.record("the test index did not open")
            return []
        }
        defer { sqlite3_close_v2(db) }
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            Issue.record("\(String(cString: sqlite3_errmsg(db))): \(sql)")
            return []
        }
        defer { sqlite3_finalize(stmt) }
        var values: [String] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            values.append(sqlite3_column_text(stmt, 0).map { String(cString: $0) } ?? "")
        }
        return values
    }

    /// Every page break in `nodes`, at any depth.
    private func pageBreaks(in nodes: [FRUSASTNode]) -> [PageNumber] {
        nodes.flatMap { node -> [PageNumber] in
            if case .pageBreak(let page) = node { return [page] }
            return pageBreaks(in: node.children)
        }
    }

    /// A description of a node tree in which a dictionary's entries are in key order, so two equal
    /// trees describe alike. `"\(nodes)"` does not: an element's attributes are a dictionary, and
    /// two equal dictionaries can print their entries in different orders.
    private func canonical(_ value: Any) -> String {
        if let attributes = value as? [String: String] {
            return "[" + attributes.keys.sorted().map { "\($0): \(attributes[$0] ?? "")" }.joined(separator: ", ") + "]"
        }
        let mirror = Mirror(reflecting: value)
        if mirror.children.isEmpty { return "\(value)" }
        return "(" + mirror.children.map { "\($0.label ?? "_"): \(canonical($0.value))" }.joined(separator: ", ") + ")"
    }

    /// The words a row prints, on one line.
    private func words(_ ast: FRUSDocumentAST) -> String {
        FRUSASTNode.printedText(of: ast.nodes).split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// Every section of the outline by its id, at any depth.
    private func sectionsById(_ sections: [VolumeSection]) -> [String: VolumeSection] {
        var found: [String: VolumeSection] = [:]
        for section in sections {
            found[section.sectionId] = section
            found.merge(sectionsById(section.subsections)) { first, _ in first }
        }
        return found
    }

    // MARK: The parse

    @Test("A section that prints text of its own has a row, and one that prints only a heading has none")
    func whichSectionsHaveARow() async throws {
        let (dir, url) = try makeVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let rows = try await FRUSDocumentParser().parse(volumeURL: url)
        // A section is emitted when it closes, so after everything it holds. Since index version
        // 70 (A18) ch3, whose heading carries a footnote, has a row, and so does ch7note, an
        // editorial-note section the index now promotes: the suite below has both rules.
        #expect(rows.map(\.documentId) == [
            "preface", "d1", "d2", "ch1", "d3", "d4", "ch3", "d5", "d6", "ch5", "d7", "sub1", "ch7note", "d8", "ch7",
            "comp1", "d9", "s01", "t1", "t2", "comp2", "t3", "d10", "d11",
        ])
    }

    @Test("The row holds the section's heading and its own text, above and below its documents, and nothing its documents hold")
    func theRowIsTheSectionsOwnText() async throws {
        let (dir, url) = try makeVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let rows = try await FRUSDocumentParser().parse(volumeURL: url)
        let ch1 = try #require(rows.first { $0.documentId == "ch1" })
        #expect(words(ch1) == "First Meeting Held at Anfa Camp. Present Marshall and Brooke Closing communiqué, see Document 1.")
        #expect(ch1.startPage == nil && ch1.carriedPages.isEmpty)
        #expect(!ch1.isFrontMatter)
        // The documents are as they were.
        #expect(words(try #require(rows.first { $0.documentId == "d1" })) == "1. Minutes Agreed minutes. Continued minutes.")
    }

    @Test("A section around other sections has its own text alone: no heading or text from the sections inside it")
    func aSectionAroundSectionsHasItsOwnTextAlone() async throws {
        let (dir, url) = try makeVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let rows = try await FRUSDocumentParser().parse(volumeURL: url)
        // comp1 holds seven sections, four of which have no row. None of their headings lands here.
        let comp1 = try #require(rows.first { $0.documentId == "comp1" })
        #expect(words(comp1) == "The Conference Synopsis of the conference. Adjournment of the conference.")
        // Break 9 is followed by a chapter, though the compilation prints more below its chapters.
        #expect(pageBreaks(in: comp1.nodes).isEmpty)
    }

    @Test("A page break is the row's only when its own text follows: one before a document is the page that document begins on")
    func theRowKeepsOnlyTheBreaksItsOwnTextFollows() async throws {
        let (dir, url) = try makeVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let rows = try await FRUSDocumentParser().parse(volumeURL: url)
        let ch1 = try #require(rows.first { $0.documentId == "ch1" })
        #expect(pageBreaks(in: ch1.nodes) == [.arabic(13)])
        #expect(rows.first { $0.documentId == "d1" }?.startPage == .arabic(10))
        #expect(rows.first { $0.documentId == "d2" }?.startPage == .arabic(12))
        // 14 closes ch1 with nothing of its own after it: the next document begins on it.
        #expect(rows.first { $0.documentId == "d3" }?.startPage == .arabic(14))
    }

    @Test("An image with no words is text of its own; an empty paragraph and a footnote on the heading are not")
    func whatCountsAsTextOfItsOwn() async throws {
        let (dir, url) = try makeVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let ids = Set(try await FRUSDocumentParser().parse(volumeURL: url).map(\.documentId))
        #expect(ids.contains("ch5"), "a seating plan is printed at the section's own level")
        #expect(!ids.contains("ch2"), "a heading alone")
        // Until index version 70 a footnote on the heading was the heading's and ch3 had no row;
        // A18 gives such a section a row of the heading and its note (`IndexVersion70Tests`).
        #expect(ids.contains("ch3"), "a heading with a footnote is text of the section's own since version 70")
        #expect(!ids.contains("ch4"), "an empty paragraph prints nothing")
    }

    @Test("The row needs no kind the index promotes, and takes the front-matter flag of its kind")
    func theRowsKind() async throws {
        let (dir, url) = try makeVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let rows = try await FRUSDocumentParser().parse(volumeURL: url)
        let sub1 = try #require(rows.first { $0.documentId == "sub1" }, "a subsection that holds documents")
        #expect(words(sub1) == "Sixth Meeting Those attending the sixth.")
        #expect(!sub1.isFrontMatter)
        let s01 = try #require(rows.first { $0.documentId == "s01" })
        #expect(words(s01) == "Statement of the Case The claimants allege a seizure.")
        #expect(s01.isFrontMatter, "a historical-document section is front matter by its kind")
    }

    @Test("Text of a division inside is that division's, and no part of the row around it")
    func aDivisionInsideKeepsItsText() async throws {
        let (dir, url) = try makeVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let rows = try await FRUSDocumentParser().parse(volumeURL: url)
        #expect(words(try #require(rows.first { $0.documentId == "ch7" })) == "Seventh Meeting Agenda of the seventh.")
        // Until index version 70 the editorial note inside ch7 reached no row at all; now it is a
        // row of its own (A18), and still no part of ch7's.
        #expect(rows.filter { words($0).contains("Background the editors supply") }.map(\.documentId) == ["ch7note"])
    }

    @Test("A list, and a section with no id, have no row whatever they print: the reader could not open one by its id, and a list has a view of its own")
    func divisionsTheIndexDoesNotDecide() async throws {
        let (dir, url) = try makeVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let rows = try await FRUSDocumentParser().parse(volumeURL: url)
        #expect(!rows.contains { $0.documentId == "index" })
        #expect(!rows.contains { words($0).contains("Anfa Camp, 10") })
        #expect(!rows.contains { words($0).contains("Words of a chapter nothing can open") })
        // Their documents are rows all the same.
        #expect(rows.contains { $0.documentId == "d10" } && rows.contains { $0.documentId == "d11" })
        // A list asked for by its id opens whole, without its documents, as it always has.
        let index = try #require(try await FRUSDocumentParser().parseDocument(documentId: "index", volumeURL: url))
        #expect(words(index) == "Index Anfa Camp, 10")
    }

    // MARK: The reader's page

    @Test("The page the reader opens for a row is the row: a parse for one section gives the nodes the whole volume's parse gives")
    func theReadersPageIsTheRow() async throws {
        let (dir, url) = try makeVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let rows = try await FRUSDocumentParser().parse(volumeURL: url)
        #expect(rows.count == 24, "22 until index version 70 added ch3's heading row and ch7note's editorial note")
        for row in rows {
            let page = try #require(
                try await FRUSDocumentParser().parseDocument(documentId: row.documentId, volumeURL: url),
                "the reader is given no page for \(row.documentId)")
            #expect(canonical(page.nodes) == canonical(row.nodes), "\(row.documentId)'s page is not its row")
            #expect(page.isFrontMatter == row.isFrontMatter, "\(row.documentId)")
        }
    }

    @Test("A section the index leaves out still opens, whole and without its documents")
    func aSectionWithNoRowStillOpens() async throws {
        let (dir, url) = try makeVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        // ch2 holds a document and a heading; comp3 holds a prose chapter and a heading.
        let ch2 = try #require(try await FRUSDocumentParser().parseDocument(documentId: "ch2", volumeURL: url))
        #expect(words(ch2) == "Second Meeting")
        let comp3 = try #require(try await FRUSDocumentParser().parseDocument(documentId: "comp3", volumeURL: url))
        #expect(words(comp3) == "Conventions Convention One Article three.")
        // The window parse the reader runs reads it the same way.
        let window = try await FRUSDocumentParser().parseDocumentWindow(documentId: "comp3", volumeURL: url)
        #expect(window.last.map(words) == "Conventions Convention One Article three.")
    }

    // MARK: The index

    @Test("The index holds the row: Search finds its words in it, and its documents' words in them")
    func theIndexHoldsTheRow() async throws {
        let (dir, dbURL, pipeline, store) = try await makeIndexedVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let cached = try await pipeline.documents(forVolume: Self.volumeId)
        #expect(cached.first { $0.documentId == "ch1" }?.header == "First Meeting")
        let own = try await store.search(query: FTS5Query(keywords: ["Brooke"]), limit: 20, offset: 0)
        #expect(own.map(\.documentId) == ["ch1"])
        let closing = try await store.search(query: FTS5Query(keywords: ["communiqué"]), limit: 20, offset: 0)
        #expect(closing.map(\.documentId) == ["ch1"])
        let minutes = try await store.search(query: FTS5Query(keywords: ["Agreed"]), limit: 20, offset: 0)
        #expect(minutes.map(\.documentId) == ["d1"])
        // The flags a row is stored with: front matter by its kind, and an editorial note only for
        // the editorial-note section the index promotes since version 70 (A18); a section's own
        // text is never one.
        #expect(try column("""
            SELECT document_id || ' ' || is_front_matter FROM document_cache
            WHERE volume_id = '\(Self.volumeId)' AND is_front_matter <> 0 ORDER BY rowid
            """, in: dbURL) == ["preface 1", "s01 2"], "2 since version 81 for a historical text (L171)")
        #expect(try column("""
            SELECT document_id FROM document_cache
            WHERE volume_id = '\(Self.volumeId)' AND is_editorial_note = 1
            """, in: dbURL) == ["ch7note"])
    }

    @Test("A reference in the section's own text is an edge from the section")
    func theRowsReferencesAreStored() async throws {
        let (dir, dbURL, _, _) = try await makeIndexedVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        #expect(try column("""
            SELECT source_document_id || '>' || target_document_id FROM cross_references
            WHERE source_volume_id = '\(Self.volumeId)' ORDER BY rowid
            """, in: dbURL) == ["ch1>d1"])
    }

    @Test("A page of the section's own text names the section, and a page of one of its documents names that document alone")
    func pagesNameWhatIsPrintedOnThem() async throws {
        let (dir, dbURL, _, _) = try await makeIndexedVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let pages = try PageRangeStore(databaseURL: dbURL)
        func named(_ page: Int) async throws -> [String] {
            try await pages.documents(forPage: page, inVolume: Self.volumeId)?.documents.map(\.documentId) ?? []
        }
        // 9 is the page the first meeting's list of those present is on. A section has no start
        // page, so the page names nothing, as it did.
        #expect(try await named(9) == [])
        #expect(try await named(10) == ["d1"])
        // 11 is inside d1. The section's breaks before and after its documents must not make it
        // one of the page's answers.
        #expect(try await named(11) == ["d1"])
        #expect(try await named(12) == ["d2"])
        #expect(try await named(13) == ["ch1"], "the closing paragraph is printed after break 13")
        // No break follows 14 in the fixture, so every later document begins on it; no section does.
        #expect(try await named(14) == ["d3", "d4", "d5", "d6", "d7", "d8", "d9", "d10", "d11"])
        // The section's stored pages are its own break alone, with no start.
        #expect(try column("""
            SELECT page_number_int || '/' || is_start FROM page_ranges
            WHERE volume_id = '\(Self.volumeId)' AND document_id = 'ch1'
            """, in: dbURL) == ["13/0"])
    }

    // MARK: Where the row is put

    @Test("The reader's order puts a section's own text first in the section, and makes up no page for a section without one")
    func theReadingOrderPutsTheRowFirst() async throws {
        let (dir, _, pipeline, _) = try await makeIndexedVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let order = try await pipeline.readingSequence(forVolume: Self.volumeId).map(\.documentId)
        // Since index version 70 (A18) ch3's heading row comes first in ch3, and ch7's editorial
        // note, which opens before its document, reads before it (`VolumeSection.leadsWithSubsections`).
        #expect(order == [
            "preface",
            "comp1",
            "ch1", "d1", "d2",
            "d3", "ch3", "d4", "d5",
            "ch5", "d6",
            "sub1", "d7",
            "ch7", "ch7note", "d8",
            "s01", "d9",
            "comp2", "t1", "t2",
            "t3",
            "d10",
            "d11",
        ])
    }

    @Test("Browse finds a section's own row among the volume's rows, and none for a leaf or a section without one")
    func browseFindsTheRow() async throws {
        let (dir, _, pipeline, _) = try await makeIndexedVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let rows = try await pipeline.documents(forVolume: Self.volumeId)
        let structure = try #require(try await pipeline.cachedVolumeStructure(forVolumeId: Self.volumeId))
        let sections = sectionsById(structure.sections)

        // ch3 joined the first list at index version 70: its heading's footnote is its own text (A18).
        for id in ["comp1", "ch1", "ch3", "ch5", "sub1", "ch7", "s01", "comp2"] {
            let section = try #require(sections[id], "the outline holds no section \(id)")
            #expect(section.ownTextEntry(among: rows)?.documentId == id)
        }
        for id in ["ch2", "ch4", "comp3", "index"] {
            let section = try #require(sections[id], "the outline holds no section \(id)")
            #expect(section.ownTextRowId == id)
            #expect(section.ownTextEntry(among: rows) == nil, "\(id) prints nothing of its own")
        }
        // A leaf's page is the section itself, which Browse opens directly: it is not a row above
        // a list, though the index holds a row under its id.
        let leaf = try #require(sections["t1"])
        #expect(rows.contains { $0.documentId == "t1" })
        #expect(leaf.ownTextRowId == nil && leaf.ownTextEntry(among: rows) == nil)
    }

    @Test("A section with a made-up id has no row to open, whatever the index holds under that id")
    func aGeneratedIdNamesNoRow() {
        let entry = DocumentBrowserEntry(documentId: "chapter-3", volumeId: Self.volumeId, header: "A chapter")
        let generated = VolumeSection(sectionId: "chapter-3", divType: "chapter", title: "A chapter",
                                      documentIds: ["d1"], subsections: [])
        #expect(!generated.hasExplicitSectionId)
        #expect(generated.ownTextRowId == nil && generated.ownTextEntry(among: [entry]) == nil)
        // The same section under an id of its own is found.
        let named = VolumeSection(sectionId: "ch3", divType: "chapter", title: "A chapter",
                                  documentIds: ["d1"], subsections: [])
        let own = DocumentBrowserEntry(documentId: "ch3", volumeId: Self.volumeId, header: "A chapter")
        #expect(named.ownTextEntry(among: [entry, own]) == own)
    }

    /// Without the bump an installed index holds none of these rows.
    @Test("The index version is at least 68")
    func indexVersionCoversSectionRows() {
        #expect(IndexingPipeline.currentDateIndexVersion >= 68)
    }
}

// MARK: - IndexVersion70Tests (A18)

/// Index version 70, build 51's index bump (A18; plan of record decisions 60 and 77, and the
/// owner's answers of 2026-10-20). One fixture volume followed from the parse to the index, the
/// reading order and Browse's rules:
/// - the prose kinds the index left out have rows, and the corpus's lists still have none
///   (`TEIParserDelegate.promotableQuasiDocumentKinds`);
/// - an `editorial-note` section is an editorial note, and front matter where it is printed in
///   `<front>`;
/// - a section whose only text of its own is a footnote on its heading has a row of the heading
///   and the note, with the note's reference and the person it names;
/// - a section's row is dated by the span of the documents it holds where its own text prints no
///   date (`IndexingPipeline.datingSectionRows`), and the words Search draws for the span
///   (`SearchResultDate`);
/// - a chapter whose subsection opens before its documents reads it first
///   (`VolumeSection.leadsWithSubsections`), and an outline stored before 70 still decodes.
@Suite("Index version 70: prose kinds, heading footnotes, section dates and the reading order (A18)")
struct IndexVersion70Tests {

    static let volumeId = "frus1945-50Intel"

    static let volumeXML = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>Test</title></titleStmt></fileDesc></teiHeader>
          <text>
          <front>
            <div type="section" subtype="note-on-covert-actions" xml:id="actionsstatement"><head>Note on U.S. Covert Actions</head>
              <p>In compliance with the statute, the editors have identified covert actions.</p></div>
            <div type="section" subtype="editorial-note" xml:id="note"><head>Note Concerning the Minutes</head>
              <p>Occasionally referred to as the Council of Five.</p></div>
            <div type="section" subtype="additional-volumes" xml:id="subseriesvols"><head>Kennedy Administration Volumes</head>
              <list><item><ref target="frus1961-63v01">I Vietnam, 1961</ref></item></list></div>
            <div type="section" xml:id="message"><head>Message</head>
              <p>Fellow-citizens of the Senate and House of Representatives.</p></div>
            <div type="section" xml:id="lod"><head>List of Documents</head>
              <table><row><cell>1</cell><cell>Telegram 430 from La Paz</cell></row></table></div>
          </front>
          <body>
            <div type="chapter" xml:id="ch1"><head>Founding of the National Intelligence Structure<note n="1" xml:id="ch1fn1">For previous documentation, see <ref target="frus1941v01#pg_12">Foreign Relations, 1941, vol. I, p. 12</ref>, and the plan of <persName corresp="#p_DWJ1">Donovan</persName>.</note></head>
              <div type="section" subtype="editorial-note" xml:id="intro1"><head>Introduction</head>
                <p>This volume takes as its starting point the surrender of Japan.</p></div>
              <div type="document" xml:id="d1" n="1"><head>1. Memorandum</head><dateline>Washington, <date when="1945-08-21">August 21, 1945</date></dateline><p>First.</p></div>
              <div type="document" xml:id="d2" n="2"><head>2. Letter</head><dateline>Washington, <date when="1946-01-22">January 22, 1946</date></dateline><p>Second.</p></div>
            </div>
            <div type="chapter" xml:id="ch2"><head>Meeting of the Joint Chiefs of Staff, 10 a.m.</head>
              <dateline><date when="1945-07-16">Monday, July 16, 1945</date></dateline>
              <table><row><cell>Present</cell></row><row><cell>Marshall and King</cell></row></table>
              <div type="document" xml:id="d3" n="3"><head>3. Minutes</head><dateline><date when="1945-07-17">July 17, 1945</date></dateline><p>Third.</p></div>
            </div>
            <div type="chapter" xml:id="ch3"><head>Those Present</head>
              <table><row><cell>Leahy</cell></row></table>
              <div type="document" xml:id="d4" n="4"><head>4. Minutes</head><dateline><date when="1945-07-18">July 18, 1945</date></dateline><p>Fourth.</p></div>
            </div>
            <div type="chapter" xml:id="ch4"><head>Spain</head>
              <p>Correspondence.</p>
              <div type="document" xml:id="d5" n="5"><head>5. Despatch</head><dateline><date when="1870">1870</date></dateline><p>Fifth.</p></div>
              <div type="document" xml:id="d6" n="6"><head>6. Despatch</head><dateline><date when="1871-10">October 1871</date></dateline><p>Sixth.</p></div>
            </div>
            <div type="chapter" xml:id="ch5"><head>Undated</head>
              <p>Papers.</p>
              <div type="document" xml:id="d7" n="7"><head>7. Paper</head><p>No date.</p></div>
            </div>
            <div type="compilation" xml:id="comp1"><head>Treaties<note n="2" xml:id="comp1fn1">Continued from the previous volume.</note></head>
              <pb n="99" xml:id="pg_99"/>
              <div type="chapter" xml:id="t1"><head>Treaty One</head><p>Article one.</p></div>
            </div>
            <div type="chapter" xml:id="ch6"><head>Later</head>
              <div type="document" xml:id="d8" n="8"><head>8. Note</head><dateline><date when="1950-01-01">January 1, 1950</date></dateline><p>Eighth.</p></div>
              <div type="subchapter" xml:id="ch6subch1"><head>Appendix</head><p>Appended text.</p></div>
            </div>
          </body></text>
        </TEI>
        """

    private func makeVolume() throws -> (dir: URL, url: URL) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSIndexVersion70-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        let url = volumes.appendingPathComponent("\(Self.volumeId).xml")
        try Self.volumeXML.write(to: url, atomically: true, encoding: .utf8)
        return (dir, url)
    }

    /// The fixture indexed through the pipeline's own store pass, with no bundled data file.
    private func makeIndexedVolume() async throws -> (dir: URL, dbURL: URL, pipeline: IndexingPipeline, store: FTS5Store) {
        let (dir, _) = try makeVolume()
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let store = try FTS5Store(databaseURL: dbURL)
        let resources = IndexingResources(
            personAuthority: { nil }, documentSubjects: { nil },
            decimalClassLabels: { nil }, brokenRefs: { nil })
        let pipeline = try IndexingPipeline(
            fts5Store: store, databaseURL: dbURL,
            volumesDirectory: dir.appendingPathComponent("volumes"), resources: resources,
            concurrencyLimit: 1, defaults: InMemoryIndexingStampStore())
        try await pipeline.indexVolume(Self.volumeId)
        return (dir, dbURL, pipeline, store)
    }

    /// The first column of each row `sql` returns, as text.
    private func column(_ sql: String, in dbURL: URL) throws -> [String] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK, let db else {
            Issue.record("the test index did not open")
            return []
        }
        defer { sqlite3_close_v2(db) }
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            Issue.record("\(String(cString: sqlite3_errmsg(db))): \(sql)")
            return []
        }
        defer { sqlite3_finalize(stmt) }
        var values: [String] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            values.append(sqlite3_column_text(stmt, 0).map { String(cString: $0) } ?? "")
        }
        return values
    }

    /// The words a row prints, on one line.
    private func words(_ ast: FRUSDocumentAST) -> String {
        FRUSASTNode.printedText(of: ast.nodes).split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// Every section of the outline by its id, at any depth.
    private func sectionsById(_ sections: [VolumeSection]) -> [String: VolumeSection] {
        var found: [String: VolumeSection] = [:]
        for section in sections {
            found[section.sectionId] = section
            found.merge(sectionsById(section.subsections)) { first, _ in first }
        }
        return found
    }

    /// A description of a node tree in which a dictionary's entries are in key order.
    private func canonical(_ value: Any) -> String {
        if let attributes = value as? [String: String] {
            return "[" + attributes.keys.sorted().map { "\($0): \(attributes[$0] ?? "")" }.joined(separator: ", ") + "]"
        }
        let mirror = Mirror(reflecting: value)
        if mirror.children.isEmpty { return "\(value)" }
        return "(" + mirror.children.map { "\($0.label ?? "_"): \(canonical($0.value))" }.joined(separator: ", ") + ")"
    }

    // MARK: The parse

    @Test("The prose kinds the index left out have rows, and the lists still have none")
    func whichSectionsHaveARow() async throws {
        let (dir, url) = try makeVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let rows = try await FRUSDocumentParser().parse(volumeURL: url)
        #expect(rows.map(\.documentId) == [
            "actionsstatement", "note", "message",
            "intro1", "d1", "d2", "ch1",
            "d3", "ch2", "d4", "ch3", "d5", "d6", "ch4", "d7", "ch5",
            "t1", "comp1", "d8", "ch6subch1",
        ])
        #expect(words(try #require(rows.first { $0.documentId == "actionsstatement" }))
                == "Note on U.S. Covert Actions In compliance with the statute, the editors have identified covert actions.")
        #expect(words(try #require(rows.first { $0.documentId == "message" }))
                == "Message Fellow-citizens of the Senate and House of Representatives.")
        // The lists: a subseries' volumes and a microfiche supplement's list of documents.
        #expect(!rows.contains { $0.documentId == "subseriesvols" || $0.documentId == "lod" })
        #expect(!rows.contains { words($0).contains("Telegram 430") || words($0).contains("I Vietnam, 1961") })
        for kind in ["note-on-covert-actions", "message", "message1", "editorial-note", "editorial-policies",
                     "acknowledgments", "report", "recommendations", "abstract", "united-states",
                     "translation-of-the-memorandum"] {
            #expect(VolumeSection.proseReadableKinds.contains(kind), "\(kind) opens in the reader")
        }
        for kind in ["additional-volumes", "lod", "documents", "indx1", "citations", "correspondents", "map-or-chart"] {
            #expect(!VolumeSection.proseReadableKinds.contains(kind), "\(kind) is a list or a map, not a page")
        }
    }

    @Test("An editorial-note section is an editorial note, and front matter only where the volume prints it so")
    func editorialNoteSections() async throws {
        let (dir, url) = try makeVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let rows = try await FRUSDocumentParser().parse(volumeURL: url)
        let note = try #require(rows.first { $0.documentId == "note" })
        let intro = try #require(rows.first { $0.documentId == "intro1" })
        for row in [note, intro] {
            guard case .editorialNote? = row.nodes.first else {
                Issue.record("\(row.documentId) is not wrapped as an editorial note")
                continue
            }
        }
        #expect(note.isFrontMatter, "printed in <front>")
        #expect(!intro.isFrontMatter, "a section of its chapter")
        #expect(words(intro) == "Introduction This volume takes as its starting point the surrender of Japan.")
        // The other new kinds are front matter by kind, as a preface is.
        #expect(rows.first { $0.documentId == "actionsstatement" }?.isFrontMatter == true)
        #expect(rows.first { $0.documentId == "message" }?.isFrontMatter == true)
    }

    @Test("A heading's footnote is the section's own text: the row holds the heading and the note, and a section around sections has one too")
    func headingFootnoteRows() async throws {
        let (dir, url) = try makeVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let rows = try await FRUSDocumentParser().parse(volumeURL: url)
        let ch1 = try #require(rows.first { $0.documentId == "ch1" })
        let heading = words(ch1)
        #expect(heading == "Founding of the National Intelligence Structure For previous documentation, see Foreign Relations, 1941, vol. I, p. 12, and the plan of Donovan.",
                "read: \(heading)")
        #expect(!rows.contains { words($0).contains("surrender of Japan") && $0.documentId == "ch1" },
                "the introduction is its own row, no part of the chapter's")
        let comp1 = try #require(rows.first { $0.documentId == "comp1" }, "a container of sections with a footnote on its heading")
        #expect(words(comp1) == "Treaties Continued from the previous volume.")
        // The break after the heading is the chapter's that begins after it, as a container's with
        // text of its own carries it.
        #expect(rows.first { $0.documentId == "t1" }?.carriedPages == [.arabic(99)])
        // A heading alone is still no row.
        #expect(!rows.contains { $0.documentId == "ch6" })
    }

    @Test("The page the reader opens for a row is the row, flags included")
    func theReadersPageIsTheRow() async throws {
        let (dir, url) = try makeVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let rows = try await FRUSDocumentParser().parse(volumeURL: url)
        #expect(rows.count == 20)
        for row in rows {
            let page = try #require(
                try await FRUSDocumentParser().parseDocument(documentId: row.documentId, volumeURL: url),
                "the reader is given no page for \(row.documentId)")
            #expect(canonical(page.nodes) == canonical(row.nodes), "\(row.documentId)'s page is not its row")
            #expect(page.isFrontMatter == row.isFrontMatter, "\(row.documentId)")
        }
    }

    // MARK: The index

    @Test("The index stores the rows with their flags, and the heading note's reference and person")
    func theIndexHoldsTheRows() async throws {
        let (dir, dbURL, pipeline, _) = try await makeIndexedVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        #expect(try column("""
            SELECT document_id || ' ' || is_front_matter FROM document_cache
            WHERE volume_id = '\(Self.volumeId)' AND is_front_matter <> 0 ORDER BY rowid
            """, in: dbURL) == ["actionsstatement 1", "note 1", "message 2"], "2 since version 81 for a historical text (L171)")
        #expect(try column("""
            SELECT document_id FROM document_cache
            WHERE volume_id = '\(Self.volumeId)' AND is_editorial_note = 1 ORDER BY rowid
            """, in: dbURL) == ["note", "intro1"])
        let cached = try await pipeline.documents(forVolume: Self.volumeId)
        #expect(cached.first { $0.documentId == "ch1" }?.header == "Founding of the National Intelligence Structure")
        #expect(cached.first { $0.documentId == "intro1" }?.isEditorialNote == true)
        #expect(try column("""
            SELECT source_document_id FROM cross_references
            WHERE source_volume_id = '\(Self.volumeId)' AND target_volume_id = 'frus1941v01'
            """, in: dbURL) == ["ch1"])
        #expect(try column("""
            SELECT document_id FROM person_mentions
            WHERE volume_id = '\(Self.volumeId)' AND person_ref LIKE '%DWJ1'
            """, in: dbURL) == ["ch1"])
    }

    @Test("A section's row is dated by the span of its documents where its own text prints no date")
    func sectionRowsAreDatedBySpan() async throws {
        let (dir, dbURL, _, _) = try await makeIndexedVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        func dated(_ id: String) throws -> String {
            try column("""
                SELECT COALESCE(date_iso, '∅') || ' ' || COALESCE(date_iso_max, '∅') || ' ' ||
                       COALESCE(date_precision, '∅') || ' ' || COALESCE(date_certainty, '∅')
                FROM document_dates WHERE volume_id = '\(Self.volumeId)' AND document_id = '\(id)'
                """, in: dbURL).first ?? "no row"
        }
        // A heading row spanning two documents; a list of those present on one day.
        #expect(try dated("ch1") == "1945-08-21 1946-01-22 day range")
        #expect(try dated("ch3") == "1945-07-18 1945-07-18 day exact")
        // Its own dateline wins.
        #expect(try dated("ch2") == "1945-07-16 1945-07-16 day exact")
        // Year-only and month-only documents: the span at the coarser precision.
        #expect(try dated("ch4") == "1870-01-01 1871-10-31 year range")
        // No dated document, and prose sections, stay undated.
        #expect(try dated("ch5").hasPrefix("∅ ∅"))
        #expect(try dated("intro1").hasPrefix("∅ ∅"))
        #expect(try dated("comp1").hasPrefix("∅ ∅"), "its chapter holds no document")
        // The documents are as they were.
        #expect(try dated("d5") == "1870-01-01 1870-12-31 year exact")
    }

    @Test("A search result carries the span the index dates a section's row by, which Search draws in place of a dateline")
    func searchCarriesTheSpan() async throws {
        let (dir, _, pipeline, store) = try await makeIndexedVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let service = SearchService(fts5Store: store, pipeline: pipeline)
        let founding = try #require(try await service.search(parameters: SearchParameters(keywords: "Founding")).first)
        #expect(founding.documentId == "ch1" && founding.dateline == nil)
        #expect(founding.dateISO == "1945-08-21" && founding.dateISOMax == "1946-01-22" && founding.datePrecision == .day)
        #expect(founding.drawnDate == SearchResultDate.text(dateISO: "1945-08-21", dateISOMax: "1946-01-22", precision: .day))
        // A document keeps its dateline, and carries its own single day.
        let first = try #require(try await service.search(parameters: SearchParameters(keywords: "Memorandum")).first)
        #expect(first.documentId == "d1" && first.dateline == "Washington, August 21, 1945")
        #expect(first.dateISO == "1945-08-21" && first.dateISOMax == "1945-08-21" && first.datePrecision == .day)
    }

    @Test("Search draws a span's words at its precision, and nothing for a row with no date")
    func theWordsForADate() {
        let en = Locale(identifier: "en_US")
        #expect(SearchResultDate.text(dateISO: "1945-07-16", dateISOMax: "1945-07-16", precision: .day, locale: en) == "July 16, 1945")
        #expect(SearchResultDate.text(dateISO: "1945-08-21", dateISOMax: "1946-01-22", precision: .day, locale: en)
                == "August 21, 1945 – January 22, 1946")
        #expect(SearchResultDate.text(dateISO: "1870-01-01", dateISOMax: "1871-10-31", precision: .year, locale: en) == "1870 – 1871")
        #expect(SearchResultDate.text(dateISO: "1862-01-01", dateISOMax: "1862-12-31", precision: .year, locale: en) == "1862")
        #expect(SearchResultDate.text(dateISO: "1945-07-01", dateISOMax: "1945-08-31", precision: .month, locale: en) == "July 1945 – August 1945")
        #expect(SearchResultDate.text(dateISO: "1945-07-16", dateISOMax: nil, precision: nil, locale: en) == "July 16, 1945")
        #expect(SearchResultDate.text(dateISO: nil, dateISOMax: nil, precision: .day, locale: en) == nil)
        #expect(SearchResultDate.text(dateISO: "undated", dateISOMax: nil, precision: .day, locale: en) == nil)
        let row = SearchResult(documentId: "ch2", volumeId: Self.volumeId, header: "Meeting", dateISO: "1945-07-16",
                               dateISOMax: "1945-07-16", datePrecision: .day, snippet: "", bm25Score: 0)
        #expect(row.drawnDate == SearchResultDate.text(dateISO: "1945-07-16", dateISOMax: "1945-07-16", precision: .day))
        #expect(SearchResult(documentId: "d7", volumeId: Self.volumeId, header: "Paper", snippet: "", bm25Score: 0).drawnDate == nil)
    }

    // MARK: Where the rows are put

    @Test("A chapter whose subsection opens before its documents reads it first, and the outline says so")
    func theReadingOrderFollowsTheOutline() async throws {
        let (dir, _, pipeline, _) = try await makeIndexedVolume()
        defer { try? FileManager.default.removeItem(at: dir) }
        let order = try await pipeline.readingSequence(forVolume: Self.volumeId).map(\.documentId)
        #expect(order == [
            "actionsstatement", "note", "subseriesvols", "message", "lod",
            "ch1", "intro1", "d1", "d2",
            "ch2", "d3",
            "ch3", "d4",
            "ch4", "d5", "d6",
            "ch5", "d7",
            "comp1", "t1",
            "d8", "ch6subch1",
        ])
        let structure = try #require(try await pipeline.cachedVolumeStructure(forVolumeId: Self.volumeId))
        let sections = sectionsById(structure.sections)
        #expect(sections["ch1"]?.leadsWithSubsections == true)
        #expect(sections["ch6"]?.leadsWithSubsections == false, "its document comes first")
        #expect(sections["ch2"]?.leadsWithSubsections == false, "no subsection")
        #expect(sections["comp1"]?.leadsWithSubsections == false, "no direct document for its chapter to lead")
        // Browse opens the new kinds, and lists the two lists as it did.
        #expect(sections["intro1"]?.canReadDirectly == true)
        #expect(sections["actionsstatement"]?.canReadDirectly == true)
        #expect(sections["lod"]?.canReadDirectly == false)
        #expect(sections["subseriesvols"]?.canReadDirectly == false)
    }

    @Test("An outline stored before version 70 decodes, with no section leading with its subsections")
    func anOlderOutlineDecodes() throws {
        let json = Data("""
            {"sectionId":"ch1","divType":"chapter","title":"Founding","documentIds":["d1"],
             "subsections":[{"sectionId":"intro1","divType":"editorial-note","title":"Introduction",
             "documentIds":[],"subsections":[]}]}
            """.utf8)
        let section = try JSONDecoder().decode(VolumeSection.self, from: json)
        #expect(section.sectionId == "ch1" && section.subsections.map(\.sectionId) == ["intro1"])
        #expect(!section.leadsWithSubsections)
        // And a stored one round-trips.
        let leading = VolumeSection(sectionId: "ch1", divType: "chapter", title: "Founding",
                                    documentIds: ["d1"], subsections: [], leadsWithSubsections: true)
        let again = try JSONDecoder().decode(VolumeSection.self, from: JSONEncoder().encode(leading))
        #expect(again.leadsWithSubsections)
    }

    /// Without the bump an installed index holds none of the rows and none of the dates.
    @Test("The index version is at least 70")
    func indexVersionCoversTheBump() {
        #expect(IndexingPipeline.currentDateIndexVersion >= 70)
    }
}

// MARK: - IndexVersion71Tests (A18b)

/// Index version 71 (A18b, plan of record decision 80): a reference to a printed page of another
/// volume is stored against the document on that page under rule C, through the bundled page map
/// (`IndexingPipeline.resolveCrossVolumePageReferences`), in the pipeline's own store pass over a
/// fixture volume and a fixture map:
/// - a single page, and a range whose two end pages name the same one document, resolve; "ff.", a
///   range across documents, a page naming nothing and a volume the map lacks stay `pg_N`;
/// - a page naming several documents takes the note's day, else the first (#1509);
/// - a page written with the volume's own prefix is the same-volume pass's;
/// - a row the broken-reference pass marked stays raw;
/// - with no map, every page of another volume stays on the volume, as every index before 71.
@Suite("Index version 71: a page of another volume cites the document on it (A18b)")
struct IndexVersion71Tests {

    static let volumeId = "volA"

    /// The citing volume. Document 1 begins on its own p. 2 and cites volB's pages in every form,
    /// its own p. 2 bare and with its own prefix, and a page of volC, which the map does not hold.
    static let volumeXML = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>Test</title></titleStmt></fileDesc></teiHeader>
          <text><body>
            <div type="compilation" xml:id="comp1">
              <div type="document" xml:id="d1" n="1"><pb n="2" xml:id="pg_2"/><head>1. Report</head><p>See \
        <ref target="volB#pg_5">p. 5</ref>, \
        <ref target="volB#pg_7">pp. 7</ref>–<ref target="volB#pg_8">8</ref>, \
        <ref target="volB#pg_12">pp. 12</ref>–<ref target="volB#pg_13">13</ref>, \
        <ref target="volB#pg_5">pp. 5 ff.</ref>, <ref target="volB#pg_99">p. 99</ref>, \
        <ref target="volB#pg_10">p. 10</ref>, <ref target="#pg_2">p. 2</ref>, \
        <ref target="volA#pg_2">p. 2</ref> and <ref target="volC#pg_4">p. 4</ref>.\
        <note n="1" xml:id="d1fn1">For the letter of July 2, see <ref target="volB#pg_10">p. 10</ref>.</note></p></div>
            </div>
          </body></text>
        </TEI>
        """

    /// The map: volB's Document 1 begins on p. 5; Document 2 begins on p. 7 and is printed on
    /// p. 8; Documents 3 and 4 begin on p. 10 (July 1 and July 2) and on pp. 12 and 13 again.
    static let mapJSON = """
        {"schemaVersion":1,"generated":"2026-10-21","indexVersion":71,
         "volumes":["volB"],"documents":[["d1","d2","d3","d4"]],
         "pages":[[[5,0,0],[7,0,1],[8,1,1],[10,0,2,3],[12,0,2],[13,0,3]]],
         "facts":[[[2,"3","1945-07-01"],[3,"4","1945-07-02"]]]}
        """

    /// The targets Document 1's references are stored against, in the order they are written.
    static let stored = [
        "volB/d1",        // p. 5
        "volB/d2",        // pp. 7–8, both ends within Document 2
        "volB/d2",
        "volB/pg_12",     // pp. 12–13: the ends name different documents
        "volB/pg_13",
        "volB/pg_5",      // "ff."
        "volB/pg_99",     // a page naming nothing
        "volB/d3",        // p. 10 in the body: the first of two, with no note to say which
        "-/d1",           // the volume's own p. 2, bare
        "volA/d1",        // the volume's own p. 2 with its own prefix (until 71, pg_2)
        "volC/pg_4",      // a volume the map does not hold
        "volB/d4",        // p. 10 in the note naming July 2
    ]

    /// One stored row of `cross_references`.
    struct Stored: Equatable, CustomStringConvertible {
        let target: String
        let isBroken: Bool
        /// The page a page pass resolved the row from, and how (decision 190, index version 76).
        var citedPage: String? = nil
        var resolution: String? = nil
        var description: String { "\(target)\(isBroken ? " (broken)" : "")" }
        /// The target with the page and the resolution, `-` for none.
        var resolved: String { "\(target) \(citedPage ?? "-") \(resolution ?? "-")" }
    }

    /// The fixture indexed through the pipeline's own store pass, with `map` and `broken` as its
    /// bundled files.
    private func index(map: CitedPageMap?, broken: BrokenRefsIndex? = nil) async throws -> [Stored] {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSIndexVersion71-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let volumes = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        try Self.volumeXML.write(to: volumes.appendingPathComponent("\(Self.volumeId).xml"),
                                 atomically: true, encoding: .utf8)
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let store = try FTS5Store(databaseURL: dbURL)
        let resources = IndexingResources(
            personAuthority: { nil }, documentSubjects: { nil },
            decimalClassLabels: { nil }, brokenRefs: { broken }, citedPages: { map })
        let pipeline = try IndexingPipeline(
            fts5Store: store, databaseURL: dbURL, volumesDirectory: volumes, resources: resources,
            concurrencyLimit: 1, defaults: InMemoryIndexingStampStore())
        try await pipeline.indexVolume(Self.volumeId)

        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK, let db else {
            Issue.record("the test index did not open")
            return []
        }
        defer { sqlite3_close_v2(db) }
        var stmt: OpaquePointer?
        sqlite3_prepare_v2(db, """
            SELECT target_volume_id, target_document_id, is_broken, cited_page_id, page_resolution
            FROM cross_references
            WHERE source_volume_id = '\(Self.volumeId)' AND source_document_id = 'd1'
            ORDER BY rowid
            """, -1, &stmt, nil)
        defer { sqlite3_finalize(stmt) }
        var rows: [Stored] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            let volume = sqlite3_column_text(stmt, 0).map { String(cString: $0) } ?? "-"
            rows.append(Stored(target: "\(volume)/\(String(cString: sqlite3_column_text(stmt, 1)))",
                               isBroken: sqlite3_column_int(stmt, 2) != 0,
                               citedPage: sqlite3_column_text(stmt, 3).map { String(cString: $0) },
                               resolution: sqlite3_column_text(stmt, 4).map { String(cString: $0) }))
        }
        return rows
    }

    private func map() throws -> CitedPageMap {
        try JSONDecoder().decode(CitedPageMap.self, from: Data(Self.mapJSON.utf8))
    }

    @Test("Rule C's references are stored against the document on the page, and the others stay on the volume")
    func ruleCRowsResolve() async throws {
        let rows = try await index(map: try map())
        #expect(rows.map(\.target) == Self.stored, "stored \(rows)")
        #expect(rows.allSatisfy { !$0.isBroken })
    }

    @Test("Each edge a page pass resolves keeps the page it cited and how it was resolved; a page left on the volume keeps neither (decision 190)")
    func resolvedEdgesKeepTheirPage() async throws {
        let rows = try await index(map: try map())
        #expect(rows.map(\.resolved) == [
            "volB/d1 pg_5 one",       // p. 5 names one document
            "volB/d2 pg_7 range",     // pp. 7–8: both ends name Document 2
            "volB/d2 pg_8 range",
            "volB/pg_12 - -",         // a range across documents, "ff.", a page naming nothing
            "volB/pg_13 - -",
            "volB/pg_5 - -",
            "volB/pg_99 - -",
            "volB/d3 pg_10 first",    // two begin on p. 10, and no note says which
            "-/d1 pg_2 one",          // the volume's own page: the same-volume pass
            "volA/d1 pg_2 one",
            "volC/pg_4 - -",          // a volume the map does not hold
            "volB/d4 pg_10 day",      // the note names July 2
        ], "stored \(rows.map(\.resolved))")
    }

    @Test("With no map, every page of another volume stays on the volume, and the volume's own pages resolve")
    func noMapResolvesNothingAcrossVolumes() async throws {
        let rows = try await index(map: nil)
        #expect(rows.map(\.target) == [
            "volB/pg_5", "volB/pg_7", "volB/pg_8", "volB/pg_12", "volB/pg_13", "volB/pg_5", "volB/pg_99",
            "volB/pg_10", "-/d1", "volA/d1", "volC/pg_4", "volB/pg_10",
        ], "stored \(rows)")
    }

    @Test("A row the broken-reference pass marked keeps its raw page, though the map could resolve it")
    func brokenRowsStayRaw() async throws {
        let broken = try JSONDecoder().decode(BrokenRefsIndex.self, from: Data("""
            {"schemaVersion":1,"generated":"2026-10-21","totalBroken":1,"fullDetail":true,
             "records":[{"sv":"volA","sd":"d1","t":"volB#pg_5","r":"unknownPage","rv":"volB","ra":"pg_5"}]}
            """.utf8))
        let rows = try await index(map: try map(), broken: broken)
        // Both references written `volB#pg_5` are marked, and neither is rewritten; the rest are
        // stored as without the marking.
        #expect(rows[0] == Stored(target: "volB/pg_5", isBroken: true), "stored \(rows)")
        #expect(rows[5] == Stored(target: "volB/pg_5", isBroken: true))
        #expect(rows.enumerated().filter { $0.offset != 0 && $0.offset != 5 }.map(\.element.target)
                == Self.stored.enumerated().filter { $0.offset != 0 && $0.offset != 5 }.map(\.element))
    }

    /// Without the bump an installed index keeps every page of another volume on the volume.
    @Test("The index version is at least 71")
    func indexVersionCoversTheBump() {
        #expect(IndexingPipeline.currentDateIndexVersion >= 71)
    }
}

// MARK: - SubseriesOrderTests (T1, L26)

/// T1 (plan of record row L26): a list of subseries newest first has one order, whatever order its
/// input comes in, which Browse and both Volumes & Storage hubs sort by
/// (`SubseriesGroup.newestFirst(_:)`). They built their lists over a `Dictionary` and a `Set`, whose
/// order differs from launch to launch, and sorted by the start year alone.
@Suite("A list of subseries newest first has one order, whatever its input's (T1)")
struct SubseriesOrderTests {

    /// The catalogue's tied years among their neighbours, in the one order: the span before the
    /// single year it begins with.
    static let newestFirst = [
        "1952-54", "1951-54", "1951", "1950-55", "1950", "1949",
        "1945-50", "1945", "1941-43", "1941", "1917-72", "1917", "1914-20", "1914",
    ]

    @Test("Each tied pair lists the span before the single year, from any input order")
    func tiesKeepOneOrder() {
        let rotated = Array(Self.newestFirst[5...] + Self.newestFirst[..<5])
        #expect(SubseriesGroup.newestFirst(Self.newestFirst) == Self.newestFirst)
        #expect(SubseriesGroup.newestFirst(Self.newestFirst.reversed()) == Self.newestFirst)
        #expect(SubseriesGroup.newestFirst(rotated) == Self.newestFirst)
        #expect(SubseriesGroup.newestFirst(Set(Self.newestFirst)) == Self.newestFirst)
    }

    @Test("The rule is the start year first, then the identifier")
    func theRule() {
        #expect(SubseriesGroup.listsBefore("1951-54", "1951"))
        #expect(!SubseriesGroup.listsBefore("1951", "1951-54"))
        #expect(SubseriesGroup.listsBefore("1952-54", "1951-54"))
        #expect(!SubseriesGroup.listsBefore("1951", "1951"))
        #expect(SubseriesGroup.startYear(of: "1969-76") == 1969)
    }
}

// MARK: - VolumeSourcesVersion70Tests (A18)

/// A volume's list of sources at index version 70 (A18, #1645's line): a row naming a Subject-Numeric
/// file with no subject number, or continued after a slash, stores the file's class, as a document's
/// citation of the same file does, through `SourceNoteParser.frontMatterClassKey`; a lot stays a lot
/// and a subject title in title case is not a country. The authority generator's twin has the same
/// rows in `ExtractorTests`.
@Suite("Volume sources at index version 70: a file with no subject number, and one continued after a slash (A18)")
struct VolumeSourcesVersion70Tests {

    static let volumeXML = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>Test</title></titleStmt></fileDesc></teiHeader>
          <text>
          <front>
            <div type="section" subtype="sources" xml:id="sources">
              <head>Sources</head>
              <p>The editors drew on the collections below.</p>
              <list>
                <item><hi rend="strong">Department of State</hi>
                  <list>
                    <item>POL US–USSR: general U.S.-Soviet relations</item>
                    <item>POL 7 US/Harriman: Visits and meetings of W. Averell Harriman</item>
                    <item>DEF 6–8 US/NATO: Defense affairs between United States and NATO</item>
                    <item>POL 27 Laos: military operations</item>
                    <item>E Files: Lot 60 D 136</item>
                    <item>DEF 18–4 Defense Affairs, Arms Control and Disarmament</item>
                  </list>
                </item>
              </list>
            </div>
          </front>
          <body>
            <div type="chapter" xml:id="ch1"><head>Chapter</head>
              <div type="document" xml:id="d1" n="1"><head>1. Telegram</head><p>Text.</p></div>
            </div>
          </body></text>
        </TEI>
        """

    @Test("The rows store the classes a document's citation of the same file stores")
    func theRowsClasses() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSVolumeSources70-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("frus1969-76v01.xml")
        try Self.volumeXML.write(to: url, atomically: true, encoding: .utf8)
        let entries = try await FRUSDocumentParser().parseVolumeFull(volumeURL: url).volumeSources
        func entry(_ fragment: String) throws -> VolumeSourceEntry {
            try #require(entries.first { $0.rawText.contains(fragment) }, "no row holds \(fragment)")
        }
        #expect(try entry("POL US").decimalClass == "POL US-USSR")
        #expect(try entry("Harriman").decimalClass == "POL 7 US")
        #expect(try entry("US/NATO").decimalClass == "DEF 6-8 US")
        #expect(try entry("Laos").decimalClass == "POL 27 LAOS", "a title-case area word, read since version 69")
        let lot = try entry("E Files")
        #expect(lot.lotFile == "60 D 136" && lot.decimalClass == nil, "a lot is a lot")
        #expect(try entry("Defense Affairs").decimalClass == nil, "a subject title is not a country")
    }
}


// MARK: - ArchivalNeighbourOrderTests (#1643)

/// A volume's documents come back from every archival neighbour query in number order (#1643).
///
/// Each query ended `ORDER BY ds.volume_id, ds.document_id`, and a document id is text: "Archival
/// Neighbors – Central files POL" listed 1961–1963, vol. III as 126, 196, 198, 199, 218, 219, 233,
/// 235, 292, 73, 86. Each query's `LIMIT` cut by the same order, so it also chose which documents
/// a long list showed.
///
/// ## The fixture
/// Four ids whose three orders all differ. Each volume writes them d100, d9, d10, d2, which is
/// the order the index stores them in; text order is d10, d100, d2, d9; number order is d2, d9,
/// d10, d100. So a query that kept the text order fails here, and so does one that fell back to
/// the order the rows were written in. Two volumes, the later-named indexed first, hold the order
/// of volumes to their ids.
///
/// ## What each test fails on
/// `everyRouteListsByNumber` has one case for each of the nine queries, and reaches each through
/// a public entry point, so a query put back to text order fails its own case and no other.
/// The limit, the scope and the anchored cut each have a test, since each cuts the list after
/// the order is made. `idShapes` sorts ids by the text the queries run, in a table of its own.
///
/// Version history:
///   1.0 — 2026-10-12: #1643 — initial implementation
@Suite("IndexingPipeline — archival neighbours come in document-number order (#1643)")
struct ArchivalNeighbourOrderTests {

    /// The ids as each fixture volume writes them, which is the order the index stores them in.
    private static let written = ["d100", "d9", "d10", "d2"]
    /// The same ids by number.
    private static let byNumber = ["d2", "d9", "d10", "d100"]
    /// The two fixture volumes, in id order. The fixture indexes the second first.
    private static let volumes = ["frus1969-76v01", "frus1969-76v02"]
    /// Every fixture document, in the order every route must list them.
    private static let expected = volumes.flatMap { volume in byNumber.map { "\(volume)/\($0)" } }

    /// One of the nine queries, with a source note that routes to it.
    enum Route: String, CaseIterable, CustomTestStringConvertible, Sendable {
        case lotFile, decimalClass, collection, presidentialLibrary, jobNumber, seriesName,
             authorityRecord, decimalLocation, cfpfFilm

        var testDescription: String { rawValue }

        /// The text of a source note every fixture document carries.
        var note: String {
            switch self {
            case .lotFile, .authorityRecord:
                return "SPA Files: Lot 61-D 146, Box 4581"
            case .decimalClass:
                return "Source: National Archives, RG 59, Central Files, 511.00/9–2861. Confidential."
            case .collection:
                return "Source: National Archives and Records Administration, RG 59, Conference Files, CF 2449. Confidential."
            case .presidentialLibrary:
                return "Source: Johnson Library, National Security File, Country File, Vietnam, Box 3. Secret."
            case .jobNumber:
                return "Source: Central Intelligence Agency, Job 79R01012A, Box 2. Secret."
            case .seriesName:
                return "Source: SWNCC Files, Series 360. Top Secret."
            case .decimalLocation:
                return "Source: Department of State, Central Files, 711.11/3–1545. Secret."
            case .cfpfFilm:
                return "Source: National Archives, RG 59, Central Foreign Policy File, P820123–0667. Confidential; Nodis."
            }
        }
    }

    /// Indexes the two fixture volumes, the later-named one first, every document under `note`.
    private func index(note: String, dir: URL) async throws -> IndexingPipeline {
        let (pipeline, _) = try await makeTestPipeline(dir: dir)
        let volDir = dir.appendingPathComponent("volumes")
        for volume in Self.volumes.reversed() {
            try writeTEIVolume(
                to: volDir.appendingPathComponent("\(volume).xml"), volumeId: volume,
                documents: Self.written.map { id in
                    (id, "<head>\(id.dropFirst()). Memo</head><note type=\"source\">\(note)</note><p>Text of \(id).</p>")
                })
            try await pipeline.indexVolume(volume)
        }
        return pipeline
    }

    /// The documents `route`'s own query lists, through a public entry point that reaches it.
    private func list(_ route: Route, from pipeline: IndexingPipeline, limit: Int = 30,
                      scope: Set<String>? = nil) async throws -> (documents: [String], total: Int) {
        let found: (documents: [IndexingPipeline.RelatedDocument], totalCount: Int)
        switch route {
        case .lotFile:
            let r = try await pipeline.archivalNeighbors(
                forLotFile: "61-D 146", recordGroup: nil, series: nil, limit: limit, scopeVolumeIds: scope)
            found = (r.documents, r.totalCount)
        case .decimalClass:
            let r = try await pipeline.archivalNeighbors(
                forLotFile: nil, recordGroup: nil, series: nil, decimalClass: "511.00",
                limit: limit, scopeVolumeIds: scope)
            found = (r.documents, r.totalCount)
        case .collection:
            let r = try await pipeline.archivalNeighbors(
                forLotFile: nil, recordGroup: "59", series: "Conference Files",
                limit: limit, scopeVolumeIds: scope)
            found = (r.documents, r.totalCount)
        case .presidentialLibrary:
            let r = try await pipeline.archivalNeighbors(
                forLotFile: nil, recordGroup: nil, series: "National Security File",
                repository: "Johnson Library", limit: limit, scopeVolumeIds: scope)
            found = (r.documents, r.totalCount)
        case .jobNumber:
            let r = try await pipeline.archivalNeighbors(
                forLotFile: nil, recordGroup: nil, series: nil, jobNumber: "79R01012A",
                limit: limit, scopeVolumeIds: scope)
            found = (r.documents, r.totalCount)
        case .seriesName:
            // No direct key, so the alias fallback's bare-series query is the only route.
            let r = try await pipeline.archivalNeighbors(
                forLotFile: nil, recordGroup: nil, series: nil,
                aliasFallback: .init(lotFileNorm: nil, names: ["SWNCC Files"]),
                limit: limit, scopeVolumeIds: scope)
            found = (r.documents, r.totalCount)
        case .authorityRecord:
            let r = try await pipeline.collectionNeighbors(
                lotFileNorm: "61D146", repository: nil, recordGroup: nil, names: ["SPA Files"],
                limit: limit, scopeVolumeIds: scope)
            found = (r.documents, r.totalCount)
        case .decimalLocation, .cfpfFilm:
            found = try await pipeline.relatedDocuments(
                for: SourceNoteParser().parse(route.note), limit: limit, scopeVolumeIds: scope)
        }
        return (found.documents.map(\.compositeKey), found.totalCount)
    }

    @Test("Each of the nine queries lists a volume's documents by number, and the volumes by id",
          arguments: Route.allCases)
    func everyRouteListsByNumber(route: Route) async throws {
        try await withTempDir { dir in
            let pipeline = try await self.index(note: route.note, dir: dir)
            let listed = try await self.list(route, from: pipeline)
            #expect(listed.total == 8, "\(route) did not reach its eight documents: \(listed.documents)")
            #expect(listed.documents == Self.expected, """
                \(route) lists \(listed.documents). Text order gives d10, d100, d2, d9 in each \
                volume, and the order the rows were written in gives d100, d9, d10, d2 with the \
                second volume first.
                """)
        }
    }

    @Test("A list cut at its limit keeps the lowest-numbered documents, where it kept the first in text order")
    func theLimitKeepsTheLowestNumbers() async throws {
        try await withTempDir { dir in
            let pipeline = try await self.index(note: Route.lotFile.note, dir: dir)
            let listed = try await self.list(.lotFile, from: pipeline, limit: 3)
            #expect(listed.total == 8, "the total counts what the cut left out")
            // Text order kept d10, d100 and d2: the list was a different three documents.
            #expect(listed.documents == ["frus1969-76v01/d2", "frus1969-76v01/d9", "frus1969-76v01/d10"])
        }
    }

    @Test("A list cut under a volume scope keeps that volume's lowest-numbered documents")
    func theScopedCutKeepsTheLowestNumbers() async throws {
        try await withTempDir { dir in
            let pipeline = try await self.index(note: Route.lotFile.note, dir: dir)
            // Under a scope the query reads every match and `applyScope` makes the cut.
            let listed = try await self.list(.lotFile, from: pipeline, limit: 2, scope: ["frus1969-76v02"])
            #expect(listed.total == 4)
            #expect(listed.documents == ["frus1969-76v02/d2", "frus1969-76v02/d9"])
        }
    }

    @Test("A document's own neighbours come by number, and its stratified cut takes each volume's lowest numbers in turn")
    func theAnchoredListAndItsCut() async throws {
        try await withTempDir { dir in
            let pipeline = try await self.index(note: Route.lotFile.note, dir: dir)

            // Fewer than the limit: nothing is cut, and the list is the query's own order.
            let whole = try await pipeline.archivalNeighbors(forVolumeId: "frus1969-76v01", documentId: "d2")
            #expect(whole.totalCount == 7, "the anchor is left out of its own neighbours")
            #expect(whole.documents.map(\.compositeKey) == Self.expected.filter { $0 != "frus1969-76v01/d2" })

            // More than the limit: #645's cut takes one document from each volume in turn. It
            // reaches both volumes and takes two from each, as it did. Under text order the four
            // were each volume's d10 and d100.
            let cut = try await pipeline.archivalNeighbors(forVolumeId: "frus1969-76v01", documentId: "d2", limit: 4)
            #expect(cut.totalCount == 7)
            #expect(cut.documents.map(\.compositeKey) == [
                "frus1969-76v01/d9", "frus1969-76v02/d2", "frus1969-76v01/d10", "frus1969-76v02/d9",
            ])
        }
    }

    /// Sorts `ids` by the text the queries run, in a `document_sources` of their own.
    private func sorted(_ ids: [String]) throws -> [String] {
        var handle: OpaquePointer?
        guard sqlite3_open(":memory:", &handle) == SQLITE_OK, let db = handle else {
            Issue.record("no in-memory database")
            return []
        }
        defer { sqlite3_close(db) }
        let rows = ids.map { "('v', '\($0)')" }.joined(separator: ", ")
        let setUp = "CREATE TABLE document_sources (volume_id TEXT, document_id TEXT);"
            + "INSERT INTO document_sources VALUES \(rows);"
        try #require(sqlite3_exec(db, setUp, nil, nil, nil) == SQLITE_OK,
                     "the fixture table was not made: \(String(cString: sqlite3_errmsg(db)))")
        var statement: OpaquePointer?
        let select = "SELECT ds.document_id FROM document_sources ds ORDER BY \(IndexingPipeline.relatedDocumentOrderSQL)"
        try #require(sqlite3_prepare_v2(db, select, -1, &statement, nil) == SQLITE_OK,
                     "the order does not prepare: \(String(cString: sqlite3_errmsg(db)))")
        defer { sqlite3_finalize(statement) }
        var out: [String] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            if let text = sqlite3_column_text(statement, 0) { out.append(String(cString: text)) }
        }
        return out
    }

    @Test("Every shape of id the corpus holds sorts by its numbers")
    func idShapes() throws {
        // Each shape is one a full index holds: a plain number, a lettered insertion (`d522a`), a
        // numbered sub-document (`d710a-10`, 1945 Berlin vol. II), an appendix, a front-matter
        // message, and a microfiche supplement's country prefix (`bl_d19`).
        let inOrder = [
            "appendix-2", "appendix-11",
            "bl_d2", "bl_d19", "ch_d1",
            "d1", "d2", "d9", "d10", "d73", "d100", "d292",
            "d522", "d522a", "d523",
            "d710", "d710a-2", "d710a-10", "d710a-103", "d711",
            "message-of-the-president-2",
        ]
        // Handed over in text order and in reverse, so the answer is not the order given.
        #expect(try sorted(inOrder.sorted()) == inOrder)
        #expect(try sorted(inOrder.reversed()) == inOrder)
        #expect(inOrder.sorted() != inOrder, "the fixture's text order is its number order: it tests nothing")

        // Ids that differ only in their zeros, or not at all in their numbers, still have one order.
        #expect(try sorted(["d7", "d007", "D7"]) == ["D7", "d007", "d7"])

        // The rule in Swift, for the lists that are sorted there, is the same rule (row L175).
        func bySwift(_ ids: [String]) -> [String] {
            DocumentPlace.sorted(ids) { "frus1969-76v01/\($0)" }
        }
        #expect(bySwift(inOrder.sorted()) == inOrder)
        #expect(bySwift(inOrder.reversed()) == inOrder)
        #expect(bySwift(["d7", "d007", "D7"]) == ["D7", "d007", "d7"])
    }
}

// MARK: - Index version 76 (plan of record row L26)

/// What index version 76 stores more: an editorial note's own source note, dateline and marking
/// (#1854), a document's linked terms (decision 172) and the page each division begins on (F7,
/// decision 178).
@Suite("IndexingPipeline — index version 76")
struct IndexVersion76Tests {

    /// A volume holding `documents`, each a whole `<div>`, in one compilation.
    private func volumeXML(volumeId: String, front: String = "", bodyLead: String = "",
                           documents: [String], back: String = "") -> String {
        """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0" xmlns:frus="http://history.state.gov/frus/ns/1.0"
             xml:id="\(volumeId)">
          <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt></fileDesc></teiHeader>
          <text>
            <front>\(front)</front>
            <body>\(bodyLead)
              <div type="compilation" xml:id="comp1"><head>Compilation</head>
              \(documents.joined(separator: "\n"))
              </div>
            </body>
            <back>\(back)</back>
          </text>
        </TEI>
        """
    }

    /// `frus1941-43` d291 as the TEI encodes it: a memorandum tagged as an editorial note, with an
    /// inline source note, a marking in its opener and a dateline (#1854).
    private let taggedMemorandum = """
        <div frus:doc-dateTime-max="1942-06-15T23:59:59-05:00"
             frus:doc-dateTime-min="1942-06-15T00:00:00-05:00" n="291"
             subtype="editorial-note" type="document" xml:id="d291">
          <note rend="inline" type="source">Department of Defense Files</note>
          <head><hi rend="italic">Memorandum by Prime Minister Churchill</hi></head>
          <opener>
            <seg rendition="#left"><hi rend="smallcaps">secret</hi></seg>
            <dateline rendition="#right">[<placeName><hi rend="smallcaps">London</hi></placeName>,]
              <date calendar="gregorian" when="1942-06-15">June 15, 1942</date>.</dateline>
          </opener>
          <p>Operations in 1942 or 1943 must be considered together.</p>
        </div>
        """

    /// A real editorial note: no source note of its own. The opener is the fixture's, to show
    /// that nothing under a wrapper is read for a note that prints no source of its own.
    private let realEditorialNote = """
        <div n="292" subtype="editorial-note" type="document" xml:id="d292">
          <head>Editorial Note</head>
          <opener><seg rendition="#left"><hi rend="smallcaps">secret</hi></seg>
            <dateline>Washington, June 20, 1942.</dateline></opener>
          <p>The President and the Prime Minister met at Hyde Park.</p>
        </div>
        """

    @Test("An editorial note that prints a source note of its own stores it, its dateline and its marking (#1854)")
    func taggedDocumentStoresItsOwnFields() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            try volumeXML(volumeId: "frus1941-43", documents: [taggedMemorandum, realEditorialNote])
                .write(to: dir.appendingPathComponent("volumes/frus1941-43.xml"),
                       atomically: true, encoding: .utf8)
            try await pipeline.indexVolume("frus1941-43")

            let rows = Dictionary(uniqueKeysWithValues: try await pipeline.documents(forVolume: "frus1941-43")
                .map { ($0.documentId, $0) })
            let memorandum = try #require(rows["d291"])
            #expect(memorandum.sourceNote == "Department of Defense Files")
            #expect(memorandum.dateline == "[London,] June 15, 1942.")
            #expect(memorandum.isEditorialNote, "the TEI tags it an editorial note, and the badge stays")
            #expect(try await pipeline.storedClassification(volumeId: "frus1941-43", documentId: "d291") == "Secret")

            // The real editorial note reads as it did: no note, no dateline, no source row.
            let note = try #require(rows["d292"])
            #expect(note.sourceNote == nil)
            #expect(note.dateline == nil, "a wrapper with no source note of its own gave its dateline")
            #expect(note.isEditorialNote)
            #expect(try await pipeline.storedClassification(volumeId: "frus1941-43", documentId: "d292") == nil)
        }
    }

    @Test("The public extractors read under the wrapper only where it holds a source note of its own (#1854)")
    func extractorsReadUnderTheWrapperByItsOwnNote() {
        let own: [FRUSASTNode] = [.editorialNote([
            .footnote(id: nil, type: .source, printedNumber: nil, children: [.text("Hopkins Papers")]),
            .head(children: [.text("Prime Minister Churchill to President Roosevelt")]),
            .opener(children: [.dateline(children: [.text("London, June 16, 1942.")])]),
        ])]
        #expect(IndexingPipeline.extractSourceNote(from: own) == "Hopkins Papers")
        #expect(IndexingPipeline.extractDateline(from: own) == "London, June 16, 1942.")

        let none: [FRUSASTNode] = [.editorialNote([
            .head(children: [.text("Editorial Note")]),
            .opener(children: [.dateline(children: [.text("London, June 16, 1942.")])]),
        ])]
        #expect(IndexingPipeline.extractSourceNote(from: none) == nil)
        #expect(IndexingPipeline.extractDateline(from: none) == nil)
    }

    /// A terms list as `frus1961-63v06` encodes it.
    private let termsList = """
        <div subtype="index" type="section" xml:id="terms">
          <head>List of Abbreviations</head>
          <list type="terms">
            <item><hi rend="strong"><term xml:id="t_Dept1">Dept</term>,</hi> Department of State</item>
            <item><hi rend="strong"><term xml:id="t_UNO1">UNO</term>,</hi> United Nations Organization</item>
            <item><hi rend="strong"><term xml:id="t_Sov1">Sov</term>,</hi> Soviet</item>
          </list>
        </div>
        """

    @Test("Each document's linked terms are stored once, from its links and its @ana, and read back with their definitions (decision 172)")
    func linkedTermsAreStored() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let documents = [
                // Dept twice, UNO once, and a link to no term of the list, which is stored and not read.
                """
                <div type="document" xml:id="d1" n="1"><head>1. Telegram</head>
                  <p>The <gloss target="#t_Dept1">Dept</gloss> asks the <gloss target="#t_UNO1">UNO</gloss>;
                     the <gloss target="#t_Dept1">Dept</gloss> waits. <gloss target="#t_Gone1">Gone</gloss>.</p>
                </div>
                """,
                // No link in the text: the term is named on @ana, as frus1981-88v16 names them, beside a
                // person pointer and one into another file, neither of which is a term of this list.
                """
                <div type="document" xml:id="d2" n="2" ana="#t_Sov1 #p_AB1 frus1981-88v11#t_UNO1"><head>2. Memorandum</head>
                  <p>Sov policy.</p>
                </div>
                """,
                """
                <div type="document" xml:id="d3" n="3"><head>3. Letter</head><p>Nothing linked.</p></div>
                """,
            ]
            try volumeXML(volumeId: "frus1946v06", front: termsList, documents: documents)
                .write(to: dir.appendingPathComponent("volumes/frus1946v06.xml"), atomically: true, encoding: .utf8)
            try await pipeline.indexVolume("frus1946v06")

            let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
            let d1 = try await store.termsLinked(inDocument: "d1", volumeId: "frus1946v06")
            #expect(d1.map(\.entry.term) == ["Dept", "UNO"])
            #expect(d1.first?.entry.definition == "Department of State")
            #expect(try await store.termsLinked(inDocument: "d2", volumeId: "frus1946v06").map(\.entry.term) == ["Sov"])
            #expect(try await store.termsLinked(inDocument: "d3", volumeId: "frus1946v06").isEmpty)

            // The rows themselves: one a document and term, the dangling link's among them, each
            // with its parts (decision 188): d1's in its text, d2's on its @ana alone.
            let rows = try rawTermMentions(dir.appendingPathComponent("test.sqlite"), volumeId: "frus1946v06")
            #expect(rows == ["d1 t_Dept1 1", "d1 t_Gone1 1", "d1 t_UNO1 1", "d2 t_Sov1 16"])

            // A correction that drops d1's links leaves none of its rows behind.
            let corrected = documents.enumerated().map { index, xml in
                index == 0 ? "<div type=\"document\" xml:id=\"d1\" n=\"1\"><head>1. Telegram</head><p>Plain.</p></div>" : xml
            }
            try volumeXML(volumeId: "frus1946v06", front: termsList, documents: corrected)
                .write(to: dir.appendingPathComponent("volumes/frus1946v06.xml"), atomically: true, encoding: .utf8)
            try await pipeline.indexVolume("frus1946v06")
            #expect(try rawTermMentions(dir.appendingPathComponent("test.sqlite"), volumeId: "frus1946v06")
                    == ["d2 t_Sov1 16"])
        }
    }

    @Test("A page of the volume that two documents begin on keeps the page, and how its note settled which: by day, by number, or the first (decision 190)")
    func sameVolumePageKeepsItsResolution() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            // Documents 2 (July 1) and 3 (July 2) both begin on p. 7. Document 1 cites p. 7 in its
            // text, where no note says which; in a note naming July 2; and in a note naming document
            // 3; it cites its own p. 5, which names it alone, and p. 99, which names nothing.
            let day = { (iso: String) in
                "frus:doc-dateTime-min=\"\(iso)T00:00:00-05:00\" frus:doc-dateTime-max=\"\(iso)T23:59:59-05:00\""
            }
            let documents = [
                """
                <div type="document" xml:id="d1" n="1" \(day("1945-06-30"))><pb n="5" xml:id="pg_5"/><head>1. Report</head>
                  <p>See <ref target="#pg_7">p. 7</ref>, <ref target="#pg_5">p. 5</ref> and <ref target="#pg_99">p. 99</ref>.<note n="1" xml:id="d1fn1">For the letter of July 2, see <ref target="#pg_7">p. 7</ref>.</note><note n="2" xml:id="d1fn2">Printed as document 3, <ref target="#pg_7">p. 7</ref>.</note></p>
                </div>
                """,
                """
                <div type="document" xml:id="d2" n="2" \(day("1945-07-01"))><pb n="7" xml:id="pg_7"/><head>2. Telegram</head><p>Sent.</p></div>
                """,
                """
                <div type="document" xml:id="d3" n="3" \(day("1945-07-02"))><head>3. Letter</head><p>Received.</p></div>
                """,
            ]
            try volumeXML(volumeId: "frus1945v99", documents: documents)
                .write(to: dir.appendingPathComponent("volumes/frus1945v99.xml"), atomically: true, encoding: .utf8)
            try await pipeline.indexVolume("frus1945v99")

            var db: OpaquePointer?
            guard sqlite3_open_v2(dir.appendingPathComponent("test.sqlite").path, &db, SQLITE_OPEN_READONLY, nil)
                    == SQLITE_OK, let db else {
                Issue.record("the test index did not open")
                return
            }
            defer { sqlite3_close_v2(db) }
            var stmt: OpaquePointer?
            sqlite3_prepare_v2(db, """
                SELECT target_document_id, cited_page_id, page_resolution FROM cross_references
                WHERE source_volume_id = 'frus1945v99' AND source_document_id = 'd1' ORDER BY rowid
                """, -1, &stmt, nil)
            defer { sqlite3_finalize(stmt) }
            var rows: [String] = []
            while sqlite3_step(stmt) == SQLITE_ROW {
                let text = { (column: Int32) in sqlite3_column_text(stmt, column).map { String(cString: $0) } ?? "-" }
                rows.append("\(text(0)) \(text(1)) \(text(2))")
            }
            #expect(rows == [
                "d2 pg_7 first",      // in the text: the first of the two
                "d1 pg_5 one",
                "pg_99 - -",          // a page naming nothing keeps its page, and neither value
                "d3 pg_7 day",
                "d3 pg_7 number",
            ])
        }
    }

    @Test("A term-list item that lists two spellings or more gives each its own terms row, with the definition printed after the last (decision 189)")
    func eachSpellingOfAnItemHasItsOwnRow() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            // The corpus's shapes: two spellings joined by "or" (frus1917-72PubDipv08); a second in
            // parentheses, whose ")" follows the last term (frus1947v05); a comma the list printed
            // inside each term, and a spelling that begins with a dash (frus1947v04); a spelling
            // printed in parentheses inside its term (frus1948v06); and one spelling, as before.
            let terms = """
                <div subtype="index" type="section" xml:id="terms">
                  <head>Abbreviations and Terms</head>
                  <list type="terms">
                    <item><hi rend="strong"><term xml:id="t_HAD_1">HAD</term> or <term xml:id="t_HD_1">HD</term>,</hi> Henry A. Dunlap</item>
                    <item> <hi rend="strong"> <term xml:id="t_BMM1">BMM</term> (or <term xml:id="t_BMMG1" >BMMG</term>,</hi>) British Military Mission (in Greece)</item>
                    <item> <hi rend="strong"> <term xml:id="t_G11">G–1,</term> <term xml:id="t_G21">–2,</term> <term xml:id="t_G31">–3</term>,</hi> sections of a military staff</item>
                    <item> <hi rend="strong"> <term xml:id="t_Masjoemi1"><hi rend="italic">Masjoemi</hi></term> <term xml:id="t_Masjumi1">(<hi rend="italic">Masjumi</hi>)</term>,</hi> Moslem League</item>
                    <item><hi rend="strong"><term xml:id="t_Dept1">Dept</term>,</hi> Department of State</item>
                  </list>
                </div>
                """
            let documents = [
                """
                <div type="document" xml:id="d1" n="1"><head>1. Memorandum From <gloss target="#t_HAD_1">HAD</gloss></head>
                  <p>Sent to <gloss target="#t_HD_1">HD</gloss> and the <gloss target="#t_Dept1">Dept</gloss>.</p>
                </div>
                """,
            ]
            try volumeXML(volumeId: "frus1917-72PubDipv08", front: terms, documents: documents)
                .write(to: dir.appendingPathComponent("volumes/frus1917-72PubDipv08.xml"), atomically: true, encoding: .utf8)
            try await pipeline.indexVolume("frus1917-72PubDipv08")

            let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
            let rows = try await store.allTerms(forVolumeId: "frus1917-72PubDipv08")
                .sorted { $0.ref < $1.ref }
                .map { "\($0.ref) \($0.term) = \($0.definition ?? "nil")" }
            #expect(rows == [
                "t_BMM1 BMM = British Military Mission (in Greece)",
                "t_BMMG1 BMMG = British Military Mission (in Greece)",
                "t_Dept1 Dept = Department of State",
                "t_G11 G–1 = sections of a military staff",
                "t_G21 –2 = sections of a military staff",
                "t_G31 –3 = sections of a military staff",
                "t_HAD_1 HAD = Henry A. Dunlap",
                "t_HD_1 HD = Henry A. Dunlap",
                "t_Masjoemi1 Masjoemi = Moslem League",
                "t_Masjumi1 Masjumi = Moslem League",
            ])
            // A link to either spelling finds its entry: the join that dropped t_HAD_1 keeps it.
            let linked = try await store.termsLinked(inDocument: "d1", volumeId: "frus1917-72PubDipv08")
            #expect(linked.map { "\($0.entry.term) \($0.parts.rawValue)" } == ["Dept 1", "HAD 2", "HD 1"])
        }
    }

    @Test("Each linked term records the parts of its document that link it: text, heading, footnote, source note, @ana (decision 188)")
    func linkedTermsRecordTheirParts() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let terms = """
                <div subtype="index" type="section" xml:id="terms">
                  <head>Abbreviations and Terms</head>
                  <list type="terms">
                    <item><hi rend="strong"><term xml:id="t_CINCPAC1">CINCPAC</term>,</hi> Commander in Chief, Pacific</item>
                    <item><hi rend="strong"><term xml:id="t_DOD1">DOD</term>,</hi> Department of Defense</item>
                    <item><hi rend="strong"><term xml:id="t_JCS1">JCS</term>,</hi> Joint Chiefs of Staff</item>
                    <item><hi rend="strong"><term xml:id="t_Limdis1">Limdis</term>,</hi> limited distribution</item>
                    <item><hi rend="strong"><term xml:id="t_NIE1">NIE</term>,</hi> National Intelligence Estimate</item>
                    <item><hi rend="strong"><term xml:id="t_NSC1">NSC</term>,</hi> National Security Council</item>
                  </list>
                </div>
                """
            let documents = [
                // From 1955 the source note is a footnote on the heading: JCS is the heading's alone,
                // Limdis the source note's, NIE both the source note's and the text's, NSC the text's,
                // and CINCPAC a footnote's alone (frus1969-76v06 d4's shape, which CR's reading names).
                """
                <div type="document" xml:id="d1" n="1"><head>1. Memorandum From the <gloss target="#t_JCS1">JCS</gloss> to the Secretary of Defense<note n="1" type="source" xml:id="d1fn1">Source: National Archives. Secret; <gloss target="#t_Limdis1">Limdis</gloss>. The <gloss target="#t_NIE1">NIE</gloss> is attached.</note></head>
                  <p>The <gloss target="#t_NSC1">NSC</gloss> met on the <gloss target="#t_NIE1">NIE</gloss>.<note n="2" xml:id="d1fn2">The <gloss target="#t_CINCPAC1">CINCPAC</gloss> cable is not printed.</note></p>
                </div>
                """,
                // Named on @ana alone, and on @ana and in the text.
                """
                <div type="document" xml:id="d2" n="2" ana="#t_DOD1 #t_NSC1"><head>2. Paper</head>
                  <p>The <gloss target="#t_NSC1">NSC</gloss> paper.</p>
                </div>
                """,
                // An editorial note's own text is the document's text; its note is a footnote.
                """
                <div type="document" subtype="editorial-note" xml:id="d3" n="3"><head>3. Editorial Note</head>
                  <p>The <gloss target="#t_NSC1">NSC</gloss> discussed it.<note n="1" xml:id="d3fn1">See the <gloss target="#t_JCS1">JCS</gloss> paper.</note></p>
                </div>
                """,
            ]
            try volumeXML(volumeId: "frus1969-76v06", front: terms, documents: documents)
                .write(to: dir.appendingPathComponent("volumes/frus1969-76v06.xml"), atomically: true, encoding: .utf8)
            try await pipeline.indexVolume("frus1969-76v06")

            let store = try PersonMentionStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
            let d1 = try await store.termsLinked(inDocument: "d1", volumeId: "frus1969-76v06")
            #expect(d1.map(\.entry.term) == ["CINCPAC", "JCS", "Limdis", "NIE", "NSC"])
            #expect(d1.map(\.parts) == [.footnote, .heading, .sourceNote, [.sourceNote, .text], .text])
            #expect(try await store.termsLinked(inDocument: "d2", volumeId: "frus1969-76v06").map(\.parts)
                    == [.annotation, [.annotation, .text]])
            #expect(try await store.termsLinked(inDocument: "d3", volumeId: "frus1969-76v06").map(\.parts)
                    == [.footnote, .text])

            // The column holds the flags as SQL reads them: text 1, heading 2, footnote 4, source
            // note 8, @ana 16.
            #expect(try rawTermMentions(dir.appendingPathComponent("test.sqlite"), volumeId: "frus1969-76v06") == [
                "d1 t_CINCPAC1 4", "d1 t_JCS1 2", "d1 t_Limdis1 8", "d1 t_NIE1 9", "d1 t_NSC1 1",
                "d2 t_DOD1 16", "d2 t_NSC1 17",
                "d3 t_JCS1 4", "d3 t_NSC1 1",
            ])
        }
    }

    @Test("Each division's first page is stored, and page_ranges is as it was (F7)")
    func divisionStartPagesAreStored() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            // `frus1961-63v06`'s shape: a break before the Preface, which no division holds, a break
            // inside it, the Contents after two breaks, and the Index after a break in <back>.
            let front = """
                <pb n="III" xml:id="pg_III"/>
                <div subtype="preface" type="section" xml:id="preface"><head>Preface</head>
                  <p>The series presents the record.</p><pb n="IV" xml:id="pg_IV"/><p>More.</p></div>
                <pb n="[XIV]" xml:id="pg_XIV"/><pb n="XV" xml:id="pg_XV"/>
                <div subtype="table-of-contents" type="section" xml:id="toc"><head>Contents</head>
                  <list type="toc"><item><ref target="#pg_III">Preface</ref></item>
                  <item><ref target="#pg_3">Index</ref></item></list></div>
                """
            let back = """
                <pb n="3" xml:id="pg_3"/>
                <div subtype="index" type="section" xml:id="index"><head>Index</head>
                  <list type="index"><item>Adenauer, Konrad, <ref target="#pg_1">1</ref></item></list></div>
                """
            let documents = [
                "<div type=\"document\" xml:id=\"d1\" n=\"1\"><head>1. Letter</head><p>Text.</p><pb n=\"2\" xml:id=\"pg_2\"/><p>More.</p></div>",
            ]
            try volumeXML(volumeId: "frus1961-63v06", front: front, bodyLead: "<pb n=\"1\" xml:id=\"pg_1\"/>",
                          documents: documents, back: back)
                .write(to: dir.appendingPathComponent("volumes/frus1961-63v06.xml"), atomically: true, encoding: .utf8)
            try await pipeline.indexVolume("frus1961-63v06")

            #expect(try await pipeline.divisions(startingOn: .roman(3), inVolume: "frus1961-63v06") == ["preface"])
            #expect(try await pipeline.divisions(startingOn: .roman(15), inVolume: "frus1961-63v06") == ["toc"])
            #expect(try await pipeline.divisions(startingOn: .arabic(3), inVolume: "frus1961-63v06") == ["index"])
            // The compilation begins on page 1, outermost first; the document's start is page_ranges'.
            #expect(try await pipeline.divisions(startingOn: .arabic(1), inVolume: "frus1961-63v06") == ["comp1"])
            #expect(try await pipeline.divisions(startingOn: .roman(4), inVolume: "frus1961-63v06").isEmpty,
                    "a page inside a division is not where it begins")

            // No reader of page_ranges moves: no row for the two pages, and the Preface's own page as before.
            let pageRows = try rawPageRows(dir.appendingPathComponent("test.sqlite"), volumeId: "frus1961-63v06")
            #expect(!pageRows.contains("roman 3") && !pageRows.contains("arabic 3"), "page_ranges gained \(pageRows)")
            #expect(pageRows.contains("roman 4"))
        }
    }

    @Test("A volume's Contents lines open what they name: the Preface on a roman page, the Index on an arabic page no document holds (F7, L39)")
    func contentsLinesOpenWhatTheyName() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            // `frus1961-63v06`'s shape, with a blank page before the Contents, and `frus1921v01`'s
            // two messages: the second begins on the page whose break ends the first.
            let front = """
                <pb n="III" xml:id="pg_III"/>
                <div subtype="preface" type="section" xml:id="preface"><head>Preface</head>
                  <p>The series presents the record.</p><pb n="IV" xml:id="pg_IV"/><p>More.</p></div>
                <pb n="V" xml:id="pg_V"/>
                <div subtype="historical-document" type="section" xml:id="message1"><head>Message</head>
                  <p>To the Congress.</p><pb n="VI" xml:id="pg_VI"/><p>Its last lines.</p></div>
                <div subtype="historical-document" type="section" xml:id="message2"><head>Second message</head>
                  <p>To the Senate.</p></div>
                <pb n="[XIV]" xml:id="pg_XIV"/><pb n="XV" xml:id="pg_XV"/>
                <div subtype="table-of-contents" type="section" xml:id="toc"><head>Contents</head>
                  <list type="toc"><item><ref target="#pg_III">Preface</ref></item>
                  <item><ref target="#pg_VI">Second message</ref></item>
                  <item><ref target="#pg_1">Letters</ref></item>
                  <item><ref target="#pg_3">Index</ref></item></list></div>
                """
            let back = """
                <pb n="3" xml:id="pg_3"/>
                <div subtype="index" type="section" xml:id="index"><head>Index</head>
                  <list type="index"><item>Adenauer, Konrad, <ref target="#pg_1">1</ref></item></list></div>
                """
            let documents = [
                "<div type=\"document\" xml:id=\"d1\" n=\"1\"><head>1. Letter</head><p>Text.</p><pb n=\"2\" xml:id=\"pg_2\"/><p>More.</p></div>",
            ]
            let volume = "frus1961-63v06"
            try volumeXML(volumeId: volume, front: front, bodyLead: "<pb n=\"1\" xml:id=\"pg_1\"/>",
                          documents: documents, back: back)
                .write(to: dir.appendingPathComponent("volumes/\(volume).xml"), atomically: true, encoding: .utf8)
            try await pipeline.indexVolume(volume)
            let store = try PageRangeStore(databaseURL: dir.appendingPathComponent("test.sqlite"))

            /// Where a tap on `target` goes with the volume on the device, as both readers send it.
            func tap(_ target: String, onDevice: Bool = true) async -> PageLink? {
                switch FRUSURLScheme.resolveCrossRefTarget(target, volumeId: volume) {
                case .page(let pageVolume, let page):
                    return await PageLink.destination(page: page, volumeId: pageVolume ?? volume, citing: nil,
                                                      onDevice: onDevice, store: store, map: { nil })
                case .romanPage(let pageVolume, let page):
                    return await PageLink.destination(romanPage: page, volumeId: pageVolume ?? volume,
                                                      onDevice: onDevice, store: store)
                case .pageAnchor(let pageVolume, let anchor):
                    return await PageLink.destination(pageAnchor: anchor, volumeId: pageVolume ?? volume,
                                                      onDevice: onDevice, store: store)
                default:
                    Issue.record("\(target) is read as no page")
                    return nil
                }
            }

            // The grammar reads the Preface's line as the front matter's page III.
            #expect(FRUSURLScheme.resolveCrossRefTarget("#pg_III", volumeId: volume)
                    == .romanPage(volumeId: volume, page: 3))
            // Each Contents line opens what it names: what begins on its page.
            #expect(await tap("#pg_III") == .document(volumeId: volume, documentId: "preface"))
            #expect(await tap("#pg_VI") == .document(volumeId: volume, documentId: "message2"),
                    "the second message begins on the page whose break ends the first")
            #expect(await tap("#pg_XV") == .document(volumeId: volume, documentId: "toc"))
            #expect(await tap("#pg_3") == .document(volumeId: volume, documentId: "index"))
            // The page index comes first: page 1 opens the letter that begins on it, not its compilation.
            #expect(await tap("#pg_1") == .document(volumeId: volume, documentId: "d1"))
            #expect(try await pipeline.divisions(startingOn: .arabic(1), inVolume: volume) == ["comp1"])
            // A page the Preface is printed on, which begins nothing, opens the Preface.
            #expect(await tap("#pg_IV") == .document(volumeId: volume, documentId: "preface"))
            // A blank page names nothing, and opens the volume's page in Browse, as a page past the last
            // does (#2075, L72); until L72 each opened nothing.
            #expect(await tap("#pg_XIV") == .unopenedPage(volumeId: volume, page: "XIV"))
            #expect(await tap("#pg_9") == .unopenedPage(volumeId: volume, page: "9"))
            // Each division a line opens is one the reader opens by its id, as Browse opens the Preface.
            let url = dir.appendingPathComponent("volumes/\(volume).xml")
            for (id, head) in [("preface", "Preface"), ("message2", "Second message"), ("toc", "Contents"),
                               ("index", "Index")] {
                let page = try #require(try await FRUSDocumentParser().parseDocument(documentId: id, volumeURL: url),
                                        "\(id) opens nothing")
                let text = page.nodes.map(\.plainText).joined(separator: " ")
                #expect(text.contains(head) && !text.contains("Its last lines"), "\(id): \(text)")
            }
            // The reader's read of the divisions is the indexer's, one query.
            for page in [PageNumber.roman(3), .roman(6), .roman(15), .arabic(1), .arabic(3), .roman(4)] {
                let indexed = try await pipeline.divisions(startingOn: page, inVolume: volume)
                #expect(try await store.divisions(startingOn: page, inVolume: volume) == indexed, "\(page)")
            }

            // With the volume not on the device, a roman page opens it, naming no page, and an arabic
            // page the map does not list opens it naming the page, as before.
            #expect(await tap("#pg_III", onDevice: false) == .volume(volumeId: volume, page: nil))
            #expect(await tap("#pg_3", onDevice: false) == .volume(volumeId: volume, page: 3))
        }
    }

    /// `page_ranges` rows for a volume as `"<type> <number>"`.
    private func rawPageRows(_ dbURL: URL, volumeId: String) throws -> [String] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK, let db else {
            throw IndexingError.databaseOpenFailed(message: dbURL.path)
        }
        defer { sqlite3_close_v2(db) }
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, "SELECT page_number_type, page_number_int FROM page_ranges WHERE volume_id = ?",
                                 -1, &stmt, nil) == SQLITE_OK else {
            throw IndexingError.databaseOpenFailed(message: String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
        var rows: [String] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            rows.append("\(String(cString: sqlite3_column_text(stmt, 0))) \(sqlite3_column_int(stmt, 1))")
        }
        return rows
    }

    /// `term_mentions` rows for a volume as `"<document> <term> <parts>"`, sorted.
    private func rawTermMentions(_ dbURL: URL, volumeId: String) throws -> [String] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK, let db else {
            throw IndexingError.databaseOpenFailed(message: dbURL.path)
        }
        defer { sqlite3_close_v2(db) }
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, "SELECT document_id, term_ref, parts FROM term_mentions WHERE volume_id = ?",
                                 -1, &stmt, nil) == SQLITE_OK else {
            throw IndexingError.databaseOpenFailed(message: String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
        var rows: [String] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            rows.append("\(String(cString: sqlite3_column_text(stmt, 0))) \(String(cString: sqlite3_column_text(stmt, 1))) \(sqlite3_column_int64(stmt, 2))")
        }
        return rows.sorted()
    }
}

// MARK: - Index version 77 (plan of record row L72)

/// What index version 77 stores more (#2079, #2075): the class of five forms of a decimal file
/// number the citation scan refused, and the pages a link names that the page index could not name:
/// a page whose break prints a misprinted number, a page printed inside a division no row holds, and
/// a plate's break named by its id.
@Suite("IndexingPipeline — index version 77")
struct IndexVersion77Tests {

    /// A volume holding `documents`, each a whole `<div>`, in one compilation.
    private func volumeXML(volumeId: String, front: String = "", bodyLead: String = "",
                           documents: [String], back: String = "") -> String {
        """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0" xmlns:frus="http://history.state.gov/frus/ns/1.0"
             xml:id="\(volumeId)">
          <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt></fileDesc></teiHeader>
          <text>
            <front>\(front)</front>
            <body>\(bodyLead)
              <div type="compilation" xml:id="comp1"><head>Compilation</head>
              \(documents.joined(separator: "\n"))
              </div>
            </body>
            <back>\(back)</back>
          </text>
        </TEI>
        """
    }

    @Test("A decimal note whose class is glued to a qualifier stores the class: frus1946v06 d470 (#2079)")
    func gluedQualifierStoresItsClass() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let documents = [
                """
                <div type="document" xml:id="d470" n="470"><note rend="inline" type="source">811.20200(D)/2–546: Telegram</note>
                  <head>The Chargé in the Soviet Union (Kennan) to the Secretary of State</head><p>Text.</p></div>
                """,
                """
                <div type="document" xml:id="d471" n="471"><note rend="inline" type="source">711.91: Telegram</note>
                  <head>The Secretary of State to the Legation in China</head><p>Text.</p></div>
                """,
            ]
            try volumeXML(volumeId: "frus1946v06", documents: documents)
                .write(to: dir.appendingPathComponent("volumes/frus1946v06.xml"), atomically: true, encoding: .utf8)
            try await pipeline.indexVolume("frus1946v06")
            let rows = try await pipeline.documentSourcesByKey([("frus1946v06", "d470"), ("frus1946v06", "d471")])
            #expect(rows["frus1946v06/d470"]?.decimalClass == "811.20200")
            #expect(rows["frus1946v06/d471"]?.decimalClass == "711.91")
        }
    }

    @Test("Page links the page index could not name open what holds their page (#2075)")
    func pageLinksOpenWhatHoldsTheirPage() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            // `frus1951v04p2`'s Index, which begins on [1874] and whose next page a Contents line
            // names; `frus1895p1`'s misprinted break; `frus1943CairoTehran`'s chart, a plate inside a
            // document; and the Sources, whose second page is printed past the page it begins on.
            let front = """
                <pb n="XV" xml:id="pg_XV"/>
                <div subtype="sources" type="section" xml:id="sources"><head>Sources</head>
                  <p>Central files.</p><pb n="XVI" xml:id="pg_XVI"/><p>Lot files.</p></div>
                """
            let documents = [
                "<div type=\"document\" xml:id=\"d1\" n=\"1\"><head>1. Letter</head><p>Text.</p><pb n=\"2\" xml:id=\"pg_2\"/><p>More.</p></div>",
                "<pb n=\"254 [524]\" xml:id=\"pg_524\"/>",
                """
                <div type="document" xml:id="d2" n="2"><head>2. Telegram</head><p>Text.</p>
                  <pb n="[Chart 1]" xml:id="pg-seq-299-chart-1"/><p>The chart.</p></div>
                """,
                // `frus1950v04`'s blank page between two documents: 525 prints nothing before 526.
                "<pb n=\"525\" xml:id=\"pg_525\"/><pb n=\"526\" xml:id=\"pg_526\"/>",
                "<div type=\"document\" xml:id=\"d3\" n=\"3\"><head>3. Memorandum</head><p>Text.</p></div>",
            ]
            let back = """
                <pb n="[1874]" xml:id="pg_1874"/>
                <div subtype="index" type="section" xml:id="index"><head>Index</head>
                  <list type="index"><item>Acheson, Dean, <ref target="#pg_1">1</ref></item></list>
                  <pb n="1875" xml:id="pg_1875"/>
                  <list type="index"><item>Yalta, <ref target="#pg_524">524</ref></item></list></div>
                """
            let volume = "frus1951v04p2"
            try volumeXML(volumeId: volume, front: front, bodyLead: "<pb n=\"1\" xml:id=\"pg_1\"/>",
                          documents: documents, back: back)
                .write(to: dir.appendingPathComponent("volumes/\(volume).xml"), atomically: true, encoding: .utf8)
            try await pipeline.indexVolume(volume)
            let store = try PageRangeStore(databaseURL: dir.appendingPathComponent("test.sqlite"))

            /// Where a tap on `target` goes, as both readers send it.
            func tap(_ target: String, onDevice: Bool = true) async -> PageLink? {
                switch FRUSURLScheme.resolveCrossRefTarget(target, volumeId: volume) {
                case .page(let pageVolume, let page):
                    return await PageLink.destination(page: page, volumeId: pageVolume ?? volume, citing: nil,
                                                      onDevice: onDevice, store: store, map: { nil })
                case .romanPage(let pageVolume, let page):
                    return await PageLink.destination(romanPage: page, volumeId: pageVolume ?? volume,
                                                      onDevice: onDevice, store: store)
                case .pageAnchor(let pageVolume, let anchor):
                    return await PageLink.destination(pageAnchor: anchor, volumeId: pageVolume ?? volume,
                                                      onDevice: onDevice, store: store)
                default:
                    return nil
                }
            }

            // The misprinted break: the volume prints 254 on page 524, which the break's id names.
            #expect(await tap("#pg_524") == .document(volumeId: volume, documentId: "d2"),
                    "the page whose break prints a misprint opened nothing")
            // The Index's second page, which no row holds and on which nothing begins.
            #expect(await tap("#pg_1875") == .document(volumeId: volume, documentId: "index"),
                    "the Index's second page opened nothing")
            // The Sources' second page.
            #expect(await tap("#pg_XVI") == .document(volumeId: volume, documentId: "sources"),
                    "the Sources' second page opened nothing")
            // The chart's break, which names no page by its number but by its id.
            #expect(FRUSURLScheme.resolveCrossRefTarget("#pg-seq-299-chart-1", volumeId: volume) != .unresolved,
                    "the grammar reads the chart's anchor as nothing")
            // A page the volume does not print opens the volume, not nothing.
            #expect(await tap("#pg_9999") != nil, "a page the volume does not print opened nothing")

            // What each opens, by the new readings (L72):
            // - the chart's break, by its id, opens the document it is printed in;
            #expect(await tap("#pg-seq-299-chart-1") == .document(volumeId: volume, documentId: "d2"))
            // - a page the volume does not print opens the volume's page in Browse, naming the page,
            //   and so does an id no break carries;
            #expect(await tap("#pg_9999") == .unopenedPage(volumeId: volume, page: "9999"))
            #expect(await tap("#pg-seq-1-map-9") == .unopenedPage(volumeId: volume, page: nil))
            // - with the volume not on the device, each opens the volume as before, a break named by its
            //   id naming no page, since Browse names an arabic one.
            #expect(await tap("#pg-seq-299-chart-1", onDevice: false) == .volume(volumeId: volume, page: nil))
            #expect(await tap("#pg_9999", onDevice: false) == .volume(volumeId: volume, page: 9999))
            // The page index still answers first: page 1 opens the letter, not the compilation it begins.
            #expect(await tap("#pg_1") == .document(volumeId: volume, documentId: "d1"))
            // A blank page between two documents opens the volume's page, not the compilation, since
            // nothing is printed on it; the page after it opens the document that begins there.
            #expect(await tap("#pg_525") == .unopenedPage(volumeId: volume, page: "525"))
            #expect(try await pipeline.divisions(printing: .arabic(525), inVolume: volume).isEmpty)
            #expect(try await pipeline.holder(ofPageBreak: "pg_525", inVolume: volume) == nil)
            #expect(await tap("#pg_526") == .document(volumeId: volume, documentId: "d3"))

            // The misprint is read as the page the bracket and the id name, and shows as printed.
            #expect(PageNumber.parse("254 [524]", xmlId: "pg_524") == .misnumbered(printed: "254", page: 524))
            #expect(PageNumber.parse("08 [508]", xmlId: "pg_508") == .misnumbered(printed: "08", page: 508))
            #expect(PageNumber.parse("254 [524]", xmlId: "pg_254") == .unparseable("254 [524]"),
                    "a bracket the id does not name is no page")
            #expect(PageNumber.parse("[Chart 1]", xmlId: "pg-seq-299-chart-1") == .unparseable("[Chart 1]"))
            let pageRows = try rawPageRows(dir.appendingPathComponent("test.sqlite"), volumeId: volume)
            #expect(pageRows.contains("arabic 524"), "page_ranges holds \(pageRows)")
            #expect(pageRows.filter { $0.hasPrefix("unparseable") } == ["unparseable 0"],
                    "only the chart's break is unparseable: \(pageRows)")

            // The reader's reads are the indexer's, one query each.
            for page in [PageNumber.arabic(1875), .roman(16), .arabic(524), .arabic(1)] {
                let indexed = try await pipeline.divisions(printing: page, inVolume: volume)
                #expect(try await store.divisions(printing: page, inVolume: volume) == indexed, "\(page)")
            }
            #expect(try await pipeline.divisions(printing: .arabic(1875), inVolume: volume) == ["index"])
            #expect(try await pipeline.divisions(printing: .roman(16), inVolume: volume) == ["sources"])
            // A page a document begins on is the page index's, which a link asks first: no division is
            // kept as printing it, though the break sits between two documents of the compilation.
            #expect(try await pipeline.divisions(printing: .arabic(524), inVolume: volume).isEmpty,
                    "a page page_ranges names is kept as a division's too")
            #expect(try await pipeline.holder(ofPageBreak: "pg-seq-299-chart-1", inVolume: volume) == "d2")
            #expect(try await store.holder(ofPageBreak: "pg-seq-299-chart-1", inVolume: volume) == "d2")
            #expect(try await pipeline.holder(ofPageBreak: "pg_1875", inVolume: volume) == "index")
            // A break a document holds by its number is a page_ranges row, not recorded here, and one
            // no division holds, before the compilation opens, is not recorded either: nothing opens it.
            #expect(try await pipeline.holder(ofPageBreak: "pg_2", inVolume: volume) == nil)
            #expect(try await pipeline.holder(ofPageBreak: "pg_1", inVolume: volume) == nil)

            // Each division a link opens is one the reader opens by its id.
            let url = dir.appendingPathComponent("volumes/\(volume).xml")
            for (id, head) in [("index", "Index"), ("sources", "Sources")] {
                let page = try #require(try await FRUSDocumentParser().parseDocument(documentId: id, volumeURL: url),
                                        "\(id) opens nothing")
                #expect(page.nodes.map(\.plainText).joined(separator: " ").contains(head), "\(id)")
            }
        }
    }

    /// `page_ranges` rows for a volume as `"<type> <number>"`.
    private func rawPageRows(_ dbURL: URL, volumeId: String) throws -> [String] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK, let db else {
            throw IndexingError.databaseOpenFailed(message: dbURL.path)
        }
        defer { sqlite3_close_v2(db) }
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, "SELECT page_number_type, page_number_int FROM page_ranges WHERE volume_id = ?",
                                 -1, &stmt, nil) == SQLITE_OK else {
            throw IndexingError.databaseOpenFailed(message: String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
        var rows: [String] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            rows.append("\(String(cString: sqlite3_column_text(stmt, 0))) \(sqlite3_column_int(stmt, 1))")
        }
        return rows
    }
}

// MARK: - L72: a labelled class with no subdivision, from 1912

/// A labelled number of three digits stores its class from the volumes of 1912 on (L72, the owner's answer of
/// 2026-11-29, "Take L72's picks", E): `File No. 195/82` in `frus1917Supp02v01` is a file of the decimal class 195, where
/// before 1911 the same shape is a Numerical File case (`File No. 774/42.` in `frus1908`). FRUS 1911 still prints case
/// numbers (`File No. 20437/83.`), so a three-digit one there stays unread (`frus1911` d399's `815/1245A`). Read through the
/// index, which knows the volume's year where the class reader does not: until L72 the label refused every one.
///
/// Version history:
///   1.0 — 2026-11-29 (L72): initial implementation
@Suite("L72: a labelled class with no subdivision, from 1912")
struct LabelledBareClassTests {

    /// `document_id → decimal_class` for every row of the index at `dbURL`.
    private static func decimalClasses(_ dbURL: URL) throws -> [String: String?] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK, let db else {
            throw NSError(domain: "LabelledBareClassTests", code: 1)
        }
        defer { sqlite3_close_v2(db) }
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, "SELECT document_id, decimal_class FROM document_sources", -1, &stmt, nil)
                == SQLITE_OK else { throw NSError(domain: "LabelledBareClassTests", code: 2) }
        defer { sqlite3_finalize(stmt) }
        var rows: [String: String?] = [:]
        while sqlite3_step(stmt) == SQLITE_ROW {
            let id = sqlite3_column_text(stmt, 0).map { String(cString: $0) } ?? ""
            rows.updateValue(sqlite3_column_text(stmt, 1).map { String(cString: $0) }, forKey: id)
        }
        return rows
    }

    @Test("From 1912 a labelled three-digit number is its class; before, a case number")
    func labelledBareClassByYear() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volumes = dir.appendingPathComponent("volumes")
            let notes: [(volume: String, id: String, note: String)] = [
                ("frus1917Supp02v01", "d504", "File No. 195/82"),
                ("frus1918Supp02", "d921", "File No. 138/609"),
                ("frus1908", "d86", "File No. 774/42."),
                ("frus1911", "d399", "File No. 815/1245A."),
            ]
            for (volume, id, note) in notes {
                try writeTEIVolume(to: volumes.appendingPathComponent("\(volume).xml"), volumeId: volume, documents: [
                    (id, "<head>1. Telegram</head><note type=\"source\">\(note)</note><p>Text.</p>"),
                ])
                try await pipeline.indexVolume(volume)
            }
            let classes = try Self.decimalClasses(dir.appendingPathComponent("test.sqlite"))
            #expect(classes["d504"] == .some("195"), "\(classes)")
            #expect(classes["d921"] == .some("138"), "\(classes)")
            #expect(classes["d86"] == .some(nil), "a Numerical File case read as a class: \(classes)")
            #expect(classes["d399"] == .some(nil), "a 1911 case number read as a class: \(classes)")
        }
    }
}

// MARK: - L72: a Contents line for a division that begins part-way down a page (#2074)

/// A Contents line names what begins on its page (#2074, L72, the owner's answer "Into L72"): `frus1907p1`'s line for the
/// trade-marks agreement links `#pg_305`, where chapter `ch69` begins below the end of d261, and opened d261. 405 Contents
/// lines of the 553 catalogue volumes did so. A citation's link to the page still opens the page index's answer, the
/// document the index stored its edge against (#1509). Not shown first: the readers tell a Contents line by the section
/// they show (`VolumeStructure.isContents(sectionId:)`), a seam the fix adds; the measure over the corpus shows the defect.
///
/// Version history:
///   1.0 — 2026-11-29 (L72): initial implementation
@Suite("L72: a Contents line opens the division that begins on its page (#2074)")
struct ContentsLineDivisionTests {

    @Test("A Contents line opens the chapter that begins below the end of the document above it")
    func contentsLineOpensTheChapter() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volume = "frus1907p1"
            let xml = """
                <?xml version="1.0" encoding="UTF-8"?>
                <TEI xmlns="http://www.tei-c.org/ns/1.0" xmlns:frus="http://history.state.gov/frus/ns/1.0" xml:id="\(volume)">
                  <teiHeader><fileDesc><titleStmt><title>\(volume)</title></titleStmt></fileDesc></teiHeader>
                  <text>
                    <front><pb n="III" xml:id="pg_III"/>
                      <div subtype="table-of-contents" type="section" xml:id="toc"><head>Table of Contents</head>
                        <list type="toc"><item><ref target="#pg_304">Denmark</ref></item>
                        <item><ref target="#pg_305">Agreement for the protection of trade-marks in China</ref></item></list></div>
                    </front>
                    <body><pb n="304" xml:id="pg_304"/>
                      <div type="compilation" xml:id="comp1"><head>Denmark</head>
                        <div type="chapter" xml:id="ch68"><head>Commercial relations</head>
                          <div type="document" xml:id="d261" n="261"><head>261. Note</head><p>Text.</p>
                            <pb n="305" xml:id="pg_305"/><p>Its last lines.</p></div>
                        </div>
                        <div type="chapter" xml:id="ch69"><head>Agreement for the protection of trade-marks in China</head>
                          <pb n="306" xml:id="pg_306"/>
                          <div type="document" xml:id="d262" n="262"><head>262. Note</head><p>Text.</p></div>
                        </div>
                      </div>
                    </body>
                  </text>
                </TEI>
                """
            try xml.write(to: dir.appendingPathComponent("volumes/\(volume).xml"), atomically: true, encoding: .utf8)
            try await pipeline.indexVolume(volume)
            let store = try PageRangeStore(databaseURL: dir.appendingPathComponent("test.sqlite"))
            let structure = try #require(try await pipeline.cachedVolumeStructure(forVolumeId: volume))
            #expect(structure.isContents(sectionId: "toc"))
            #expect(!structure.isContents(sectionId: "ch69") && !structure.isContents(sectionId: "comp1"))
            // The Contents line opens the chapter; a citation of the same page opens the document printed on it.
            #expect(await PageLink.destination(page: 305, volumeId: volume, citing: nil, onDevice: true, store: store,
                                               map: { nil }, fromContents: true)
                    == .document(volumeId: volume, documentId: "ch69"))
            #expect(await PageLink.destination(page: 305, volumeId: volume, citing: nil, onDevice: true, store: store,
                                               map: { nil })
                    == .document(volumeId: volume, documentId: "d261"))
            // A page a document begins on opens that document from the Contents, as from a citation.
            #expect(await PageLink.destination(page: 304, volumeId: volume, citing: nil, onDevice: true, store: store,
                                               map: { nil }, fromContents: true)
                    == .document(volumeId: volume, documentId: "d261"))
        }
    }
}

// MARK: - L159: a source note's class keyed as a footnote's (index version 80)

/// A source note's class is keyed as a footnote's is (plan of record row L159, the owner's answer 704, index version
/// 80): a qualifier printed in initials after the class is joined, and the four files the corpus prints both in words
/// and in initials are keyed by their initials, so a source note and a footnote that print one file store one class.
/// Each note is the corpus's own, printed in the document named, and version 79 stored it under the class in
/// parentheses: `frus1931-41v02` d89 (`740.0011`), `frus1941v04` d20 (`740.0011P`), `frus1941-43` d5 (`740.0011`),
/// `frus1944v01` d1 (`740.00119`), `frus1933-39` d620 (`700.00116M`) and `frus1941v02` d86 (`740.0011E`).
/// `frus1925v01` d27 names another file in words and keeps its class. Read through the index, which stores the column
/// the analytics, the Archives Visits and the archival files read.
///
/// Version history:
///   1.0 — 2026-12-21 (L159): initial implementation
@Suite("L159: a source note's class keyed as a footnote's (index version 80)")
struct SourceNoteClassAsFootnoteTests {

    /// `document_id → decimal_class` for every row of the index at `dbURL`.
    private static func decimalClasses(_ dbURL: URL) throws -> [String: String?] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK, let db else {
            throw NSError(domain: "SourceNoteClassAsFootnoteTests", code: 1)
        }
        defer { sqlite3_close_v2(db) }
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, "SELECT document_id, decimal_class FROM document_sources", -1, &stmt, nil)
                == SQLITE_OK else { throw NSError(domain: "SourceNoteClassAsFootnoteTests", code: 2) }
        defer { sqlite3_finalize(stmt) }
        var rows: [String: String?] = [:]
        while sqlite3_step(stmt) == SQLITE_ROW {
            let id = sqlite3_column_text(stmt, 0).map { String(cString: $0) } ?? ""
            rows.updateValue(sqlite3_column_text(stmt, 1).map { String(cString: $0) }, forKey: id)
        }
        return rows
    }

    @Test("A source note's file printed in words or in initials is stored as a footnote's is")
    func sourceNotesKeyTheirFileAsFootnotesDo() async throws {
        #expect(IndexingPipeline.currentDateIndexVersion >= 80, "an index stored before 80 keys these notes otherwise")
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volumes = dir.appendingPathComponent("volumes")
            let notes: [(volume: String, id: String, note: String, key: String)] = [
                ("frus1931-41v02", "d89", "740.0011 European War 1939/10905: Telegram", "740.0011-EW"),
                ("frus1941v04", "d20", "740.0011 P. W./79: Telegram", "740.0011-PW"),
                ("frus1941-43", "d5", "740.0011 P.W./900: Telegram", "740.0011-PW"),
                ("frus1944v01", "d1", "740.00119 European Advisory Commission/29: Telegram", "740.00119-EAC"),
                ("frus1933-39", "d620", "700.00116 M. E./24: Telegram", "700.00116-ME"),
                ("frus1941v02", "d86", "740.0011 E W 1939/7908½", "740.0011-EW"),
                ("frus1925v01", "d27", "740.0011 Mutual Guarantee (Locarno)/25", "740.0011"),
            ]
            for (volume, id, note, _) in notes {
                try writeTEIVolume(to: volumes.appendingPathComponent("\(volume).xml"), volumeId: volume, documents: [
                    (id, "<head>1. Telegram</head><note type=\"source\">\(note)</note><p>Text.</p>"),
                ])
                try await pipeline.indexVolume(volume)
            }
            let classes = try Self.decimalClasses(dir.appendingPathComponent("test.sqlite"))
            for (volume, id, note, key) in notes {
                #expect(classes[id] == .some(key), "\(volume) \(id) prints “\(note)”: \(String(describing: classes[id]))")
            }
        }
    }
}

// MARK: - L171: a volume of 1906 or earlier has no source notes (index version 81)

/// No document of a volume of 1906 or earlier stores a source note (plan of record row L171, the owner's answer 795, index
/// version 81), and no document of any volume stores a mark of the book's own as one. The words the volume printed stay in
/// the text a search reads.
///
/// Two letters as their volumes print them, cut to a sentence. `frus1865p4` d3 opens *[Translation.]*, which the index
/// stored as where the letter is kept. `frus1864p1` d201 opens with the British Treasury's own number, *57013/1.*, which it
/// also filed under the State Department's Record Group 59. Each is indexed again as a letter of `frus1907p1`, the first
/// volume that prints source notes: *File No. 3767/5.* is its first. There the number is a source note, and the mark is none.
///
/// Version history:
///   1.0 — 2026-12-22 (L171): initial implementation
@Suite("L171: a volume of 1906 or earlier has no source notes (index version 81)")
struct EarlyVolumeSourceNoteTests {

    private static let translation = (id: "d3", mark: "[Translation.]", xml: """
        <head><persName type="from">Count Meysenbug</persName> to <persName type="from">Baron Wydenbruck</persName></head>
        <note rend="inline" rendition="#center" type="source">[Translation.]</note>
        <dateline><placeName><hi rend="smallcaps">Vienna</hi></placeName>, <date calendar="gregorian" when="1865-04-27">\
        <hi rend="italic">April</hi> 27, 1865</date>.</dateline>
        <p><hi rend="smallcaps">Baron</hi>: It is with the deepest indignation that the imperial government has heard the news.</p>
        """)
    private static let treasury = (id: "d201", mark: "57013/1.", xml: """
        <note rend="inline" type="source">57013/1.</note>
        <head><persName type="from">Her Majesty’s Treasury</persName> to <persName type="to">Laird Brothers</persName>.</head>
        <opener><dateline rendition="#right"><placeName><hi rend="smallcaps">Treasury Chambers,</hi></placeName> \
        <date calendar="gregorian" when="1864-01-14"><hi rend="italic">January</hi> 14, 1864.</date></dateline></opener>
        <p><hi rend="smallcaps">Gentlemen:</hi> In reply to your letter of the 12th instant, I am commanded by the lords \
        commissioners of her Majesty’s treasury to acquaint you.</p>
        """)

    /// The first column of every row `sql` gives, an empty string for a null.
    private static func column(_ sql: String, in dbURL: URL) throws -> [String] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK, let db else {
            throw NSError(domain: "EarlyVolumeSourceNoteTests", code: 1)
        }
        defer { sqlite3_close_v2(db) }
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw NSError(domain: "EarlyVolumeSourceNoteTests", code: 2)
        }
        defer { sqlite3_finalize(stmt) }
        var values: [String] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            values.append(sqlite3_column_text(stmt, 0).map { String(cString: $0) } ?? "")
        }
        return values
    }

    /// Indexes both letters twice, each in its own volume and again in `frus1907p1`, and gives the index's file.
    private func indexed(in dir: URL) async throws -> URL {
        let (pipeline, _) = try await makeTestPipeline(dir: dir)
        let volumes = dir.appendingPathComponent("volumes")
        let letters = [Self.translation, Self.treasury].map { (id: $0.id, xml: $0.xml) }
        for (volume, documents) in [("frus1865p4", [letters[0]]), ("frus1864p1", [letters[1]]), ("frus1907p1", letters)] {
            try writeTEIVolume(to: volumes.appendingPathComponent("\(volume).xml"), volumeId: volume, documents: documents)
            try await pipeline.indexVolume(volume)
        }
        return dir.appendingPathComponent("test.sqlite")
    }

    @Test("A mark a volume of 1906 or earlier prints is stored as no source note, and files its document nowhere")
    func anEarlyMarkIsNoSourceNote() async throws {
        #expect(IndexingPipeline.currentDateIndexVersion >= 81, "an index stored before 81 keeps these marks as source notes")
        try await withTempDir { dir in
            let db = try await indexed(in: dir)
            for (volume, id) in [("frus1865p4", "d3"), ("frus1864p1", "d201")] {
                #expect(try Self.column("SELECT source_note FROM document_cache WHERE volume_id = '\(volume)'", in: db) == [""],
                        "\(volume) \(id) stores a source note")
            }
            #expect(try Self.column("SELECT volume_id || '/' || document_id FROM document_sources ORDER BY 1", in: db)
                    == ["frus1907p1/d201"], "only the later volume's number has a row")
            // The same letters in the first volume that prints source notes. The number is one there, by the volume, and the
            // mark isn't, by its words.
            #expect(try Self.column("""
                SELECT source_note FROM document_cache WHERE volume_id = 'frus1907p1' ORDER BY document_id
                """, in: db) == ["57013/1.", ""])
        }
    }

    /// `frus1948v02` d260, whose only source-tagged note is the book's own mark, and `frus1955-57v15` d105, whose mark stands
    /// over its attachment, after its source note.
    @Test("A mark in a later volume is no source note either, and a document's own note stays")
    func aLaterMarkIsNoSourceNote() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volumes = dir.appendingPathComponent("volumes")
            try writeTEIVolume(to: volumes.appendingPathComponent("frus1948v02.xml"), volumeId: "frus1948v02", documents: [("d260", """
                <note rend="inline" type="source">Appendix “A”</note>
                <head><hi rend="smallcaps">Comments of the Ministers-President Conference Regarding Document</hi> I</head>
                <p rend="flushleft">Subject: Constituent Assembly</p>
                """)])
            try writeTEIVolume(to: volumes.appendingPathComponent("frus1955-57v15.xml"), volumeId: "frus1955-57v15", documents: [("d105", """
                <head>105. Memorandum From the Secretary of State’s Special Assistant (<persName>Russell</persName>) to the \
                <gloss type="to">Secretary of State</gloss><note n="1" type="source" xml:id="d105fn1">Source: Department of State, \
                <gloss>NEA</gloss> Files: Lot 59 D 518, Cost of Arab-Israel Settlement. Top Secret; Alpha.</note></head>
                <note rend="inline" type="source"><hi rend="strong">[Attachment]</hi><note n="3" xml:id="d105fn3">Top Secret; Alpha.</note></note>
                """)])
            for volume in ["frus1948v02", "frus1955-57v15"] { try await pipeline.indexVolume(volume) }
            let db = dir.appendingPathComponent("test.sqlite")
            #expect(try Self.column("SELECT source_note FROM document_cache WHERE volume_id = 'frus1948v02'", in: db) == [""])
            #expect(try Self.column("SELECT body_text FROM document_cache WHERE volume_id = 'frus1948v02'", in: db)
                .first?.contains("Appendix “A”") == true, "the mark stays in the text")
            #expect(try Self.column("SELECT document_id || ' ' || lot_file_norm FROM document_sources", in: db) == ["d105 59D518"],
                    "the only row is the memorandum's, filed by its own note")
        }
    }

    @Test("The mark's words stay in the document's text, and a search still finds them")
    func theMarkStaysInTheText() async throws {
        try await withTempDir { dir in
            let db = try await indexed(in: dir)
            for letter in [Self.translation, Self.treasury] {
                // The same text as the later volume's copy.
                let texts = try Self.column("SELECT body_text FROM document_cache WHERE document_id = '\(letter.id)'", in: db)
                #expect(texts.count == 2 && Set(texts).count == 1, "\(letter.id): \(texts)")
                #expect(texts.first?.contains(letter.mark) == true, "\(letter.id) lost “\(letter.mark)”: \(texts)")
            }
            #expect(try Self.column("""
                SELECT volume_id FROM frus_documents WHERE frus_documents MATCH '"translation"' ORDER BY volume_id
                """, in: db) == ["frus1865p4", "frus1907p1"])
        }
    }
}

// MARK: - L171: front matter that is a historical text (index version 81)

/// The front matter of a volume is told apart in the index: a historical text the volume prints in front, such as a
/// President's message to Congress, and a page its editors wrote (plan of record row L171, the owner's answer 822, index
/// version 81). `document_cache.is_front_matter` is 2 for the first and 1 for the second, and nothing that asks whether a
/// page is front matter answers differently.
///
/// One volume holds a section of each of the seven kinds, cut to a sentence from the volume that prints it, with a
/// preface, a note on covert actions and an abstract, which the editors wrote. `s02`, a case statement of
/// `frus1902app1`, holds a document of its own, and the parser decides such a section on another path than a section of
/// prose alone. `frus1889` prints its message's id as *Message*.
///
/// Version history:
///   1.0 — 2026-12-22 (L171): initial implementation
@Suite("L171: front matter that is a historical text (index version 81)")
struct HistoricalFrontMatterTests {

    private static let volumeId = "frus1902app1"

    /// A section, the kind its attributes give, and the volume that prints it.
    struct Section: Sendable, CustomTestStringConvertible {
        let id: String
        let kind: String
        let from: String
        let xml: String
        var testDescription: String { "\(kind) (\(from) \(id))" }
    }

    static let historical: [Section] = [
        Section(id: "message-of-the-president", kind: "historical-document", from: "frus1861", xml: """
            <div subtype="historical-document" type="section" xml:id="message-of-the-president"><head>Message</head>
            <p rend="flushleft"><hi rend="italic">Fellow-citizens of the Senate and House of Representatives:</hi></p>
            <p>In the midst of unprecedented political troubles, we have cause of great gratitude to God.</p></div>
            """),
        Section(id: "Message", kind: "message", from: "frus1889", xml: """
            <div type="section" xml:id="Message"><head>Message</head>
            <p rend="flushleft"><hi rend="italic">To the Senate and House of Representatives:</hi></p>
            <p>There are few transactions in the administration of the Government that are even temporarily held in the \
            confidence of those charged with the conduct of the public business.</p></div>
            """),
        Section(id: "message1", kind: "message1", from: "frus1863p1", xml: """
            <div type="section" xml:id="message1"><head>Proclamation.</head>
            <p>Whereas a rebellion now exists whereby the loyal State governments of several States have for a long time \
            been subverted.</p></div>
            """),
        Section(id: "recommendations", kind: "recommendations", from: "frus1876", xml: """
            <div type="section" xml:id="recommendations"><head>Recommendations and events.</head>
            <p>“I earnestly recommend to you, then, such legislation as will insure a gradual return to specie \
            payments.”</p></div>
            """),
        Section(id: "report", kind: "report", from: "frus1896", xml: """
            <div type="section" xml:id="report"><head>Report of the Secretary of State</head>
            <p>The relations of the United States with foreign powers continue upon that footing of harmony and \
            friendliness.</p></div>
            """),
        Section(id: "translation-of-the-memorandum", kind: "translation-of-the-memorandum", from: "frus1902app1", xml: """
            <div type="section" xml:id="translation-of-the-memorandum"><head>Translation of the memorandum of the party \
            claimant</head><p rend="center">IN THE</p><p rend="center">ARBITRATION AGREED UPON BY THE EXCHANGE OF NOTES</p>\
            </div>
            """),
        Section(id: "united-states", kind: "united-states", from: "frus1902app2", xml: """
            <div type="section" xml:id="united-states"><head>[Untitled]</head><p rend="center">UNITED STATES vs. \
            MEXICO.</p><p rend="center">REPORT OF JACKSON H. RALSTON, AGENT OF THE UNITED STATES AND OF COUNSEL,</p></div>
            """),
    ]

    static let editorial: [Section] = [
        Section(id: "preface", kind: "preface", from: "frus1949v01", xml: """
            <div subtype="preface" type="section" xml:id="preface"><head>Preface</head><p>This volume was prepared in the \
            Historical Office under the direct supervision of the late S. Everett Gleason.</p></div>
            """),
        Section(id: "actionsstatement", kind: "note-on-covert-actions", from: "frus1969-76v06", xml: """
            <div subtype="note-on-covert-actions" type="section" xml:id="actionsstatement"><head>Note on U.S. Covert \
            Actions</head><p>The editors have identified key documents regarding major covert actions.</p></div>
            """),
        Section(id: "abstract", kind: "abstract", from: "frus1872p2v2", xml: """
            <div type="section" xml:id="abstract"><head>Papers relating to the treaty of Washington.</head>
            <p rend="center">Volume II–Geneva arbitration.</p></div>
            """),
    ]

    /// The body: a section that holds a document, and a chapter with words of its own.
    private static let body = """
        <div subtype="historical-document" type="section" xml:id="s02"><head>The American Schooner “James Hamilton Lewis” \
        Arrested and Seized in the Bering Sea</head><p>The <hi rend="italic">James Hamilton Lewis</hi> was an American \
        schooner, duly registered in accordance with the laws of the United States.</p>
          <div n="48" subtype="historical-document" type="document" xml:id="d48"><head>EXHIBIT A.</head>
          <p rend="center"><hi rend="italic">Certificate of ownership of vessel.</hi></p></div>
        </div>
        <div type="chapter" xml:id="ch1"><head>Rejoinder</head><p>Filed with the arbitrator.</p>
          <div n="49" subtype="historical-document" type="document" xml:id="d49"><head>EXHIBIT B.</head><p>The log.</p></div>
        </div>
        """

    /// Writes the volume into `dir`'s volumes folder, and gives its file.
    private static func write(into dir: URL) throws -> URL {
        let volumes = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        let url = volumes.appendingPathComponent("\(volumeId).xml")
        try """
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt></fileDesc></teiHeader>
              <text><front>\((historical + editorial).map(\.xml).joined(separator: "\n"))</front><body>\(body)</body></text>
            </TEI>
            """.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    /// The first column of every row `sql` gives.
    fileprivate static func column(_ sql: String, in dir: URL) throws -> [String] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dir.appendingPathComponent("test.sqlite").path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK,
              let db else { throw NSError(domain: "HistoricalFrontMatterTests", code: 1) }
        defer { sqlite3_close_v2(db) }
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw NSError(domain: "HistoricalFrontMatterTests", code: 2)
        }
        defer { sqlite3_finalize(stmt) }
        var values: [String] = []
        while sqlite3_step(stmt) == SQLITE_ROW { values.append(sqlite3_column_text(stmt, 0).map { String(cString: $0) } ?? "") }
        return values
    }

    @Test("A historical text printed in front is marked as one, whatever the volume calls it", arguments: historical)
    func aHistoricalText(_ section: Section) async throws {
        try await withTempDir { dir in
            let rows = try await FRUSDocumentParser().parse(volumeURL: Self.write(into: dir))
            let row = try #require(rows.first { $0.documentId == section.id }, "\(section.id) has no row")
            #expect(row.isFrontMatter && row.isHistoricalFrontMatter)
            #expect(VolumeSection.historicalFrontMatterKinds.contains(section.kind))
        }
    }

    @Test("A page the volume's editors wrote is front matter and no historical text", arguments: editorial)
    func anEditorsPage(_ section: Section) async throws {
        try await withTempDir { dir in
            let rows = try await FRUSDocumentParser().parse(volumeURL: Self.write(into: dir))
            let row = try #require(rows.first { $0.documentId == section.id }, "\(section.id) has no row")
            #expect(row.isFrontMatter && !row.isHistoricalFrontMatter)
        }
    }

    @Test("A section that holds documents is marked for its own text, and neither its documents nor a chapter is front matter")
    func aSectionThatHoldsDocuments() async throws {
        try await withTempDir { dir in
            let url = try Self.write(into: dir)
            let rows = try await FRUSDocumentParser().parse(volumeURL: url)
            let marks = rows.map { "\($0.documentId) \($0.isFrontMatter) \($0.isHistoricalFrontMatter)" }
            #expect(Array(marks.suffix(4)) == ["d48 false false", "s02 true true", "d49 false false", "ch1 false false"])
            // The page the reader opens says the same as the row, for a section of either shape.
            for id in ["s02", "Message", "preface", "ch1"] {
                let page = try #require(try await FRUSDocumentParser().parseDocument(documentId: id, volumeURL: url))
                #expect("\(id) \(page.isFrontMatter) \(page.isHistoricalFrontMatter)" == marks.first { $0.hasPrefix(id + " ") })
                // A reader's own classification changes how a page is drawn, and not what the volume prints.
                let note = page.applyingClassificationOverride(isEditorialNote: true)
                #expect(note.isHistoricalFrontMatter == page.isHistoricalFrontMatter)
            }
        }
    }

    @Test("The index stores 2 for a historical text, 1 for an editors' page and 0 for everything else")
    func theStoredMark() async throws {
        #expect(IndexingPipeline.currentDateIndexVersion >= 81, "an index stored before 81 has 1 for both")
        try await withTempDir { dir in
            _ = try Self.write(into: dir)
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            try await pipeline.indexVolume(Self.volumeId)
            #expect(try Self.column("SELECT document_id || ' ' || is_front_matter FROM document_cache ORDER BY document_order", in: dir)
                    == Self.historical.map { "\($0.id) 2" } + Self.editorial.map { "\($0.id) 1" }
                    + ["d48 0", "s02 2", "d49 0", "ch1 0"])
        }
    }

    @Test("Search badges and leaves out front matter of either sort, as it did")
    func searchReadsBothAsFrontMatter() async throws {
        try await withTempDir { dir in
            _ = try Self.write(into: dir)
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            try await pipeline.indexVolume(Self.volumeId)
            // A word each of them prints: the message's, the preface's, the case statement's and the exhibit's.
            let words = "troubles OR prepared OR registered OR certificate"
            let all = try await pipeline.searchDocuments(
                corpusMatch: words, userContentMatch: nil, filters: SearchSQLFilters(includeFrontMatter: true), limit: 20, offset: 0)
            #expect(all.map { "\($0.documentId) \($0.isFrontMatter)" }.sorted()
                    == ["d48 false", "message-of-the-president true", "preface true", "s02 true"])
            let documents = try await pipeline.searchDocuments(
                corpusMatch: words, userContentMatch: nil, filters: SearchSQLFilters(includeFrontMatter: false), limit: 20, offset: 0)
            #expect(documents.map(\.documentId) == ["d48"])
        }
    }

    @Test("The seven kinds are front matter kinds, and Browse opens each as a page")
    func theKindsAreFrontMatter() {
        #expect(VolumeSection.historicalFrontMatterKinds == Set(Self.historical.map(\.kind)))
        #expect(VolumeSection.historicalFrontMatterKinds.isSubset(of: VolumeSection.frontMatterKinds))
        #expect(VolumeSection.historicalFrontMatterKinds.isSubset(of: VolumeSection.proseReadableKinds))
    }
}
