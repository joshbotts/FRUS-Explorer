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
// The package builds FTS5Store as a module of its own; Xcode compiles it into the app.
#if canImport(FTS5Store)
import FTS5Store
#endif
// SQLite3 is the system's on Apple platforms; on Linux the web edition supplies CSQLite.
#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

// MARK: - Fixture Helpers

/// Creates a minimal temp directory, SQLite DB, and CrossReferenceStore for test use.
private func makeTempStore() throws -> (dir: URL, dbURL: URL, store: CrossReferenceStore) {
    let dir = FileManager.default.temporaryDirectory
        .appendingPathComponent("FRUSCrossRef-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let dbURL = dir.appendingPathComponent("test.sqlite")

    // Bootstrap table schema via IndexingPipeline (also runs the ALTER TABLE migrations).
    let fts5 = try FTS5Store(databaseURL: dbURL)
    let volDir = dir.appendingPathComponent("volumes")
    try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
    _ = try IndexingPipeline(
        fts5Store: fts5,
        databaseURL: dbURL,
        volumesDirectory: volDir,
        concurrencyLimit: 1
    )

    let store = try CrossReferenceStore(databaseURL: dbURL)
    return (dir, dbURL, store)
}

/// Inserts a raw cross_reference row directly into the DB (bypasses IndexingPipeline).
private func insertEdge(
    dbURL: URL,
    sourceVolumeId: String, sourceDocumentId: String,
    targetVolumeId: String?, targetDocumentId: String,
    referenceType: String = "footnote",
    context: String? = nil
) throws {
    var db: OpaquePointer?
    let rc = sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil)
    guard rc == SQLITE_OK, let db else {
        throw CrossReferenceError.databaseOpenFailed(message: "insertEdge: cannot open")
    }
    defer { sqlite3_close_v2(db) }

    let TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
    let sql = """
        INSERT INTO cross_references
        (source_volume_id, source_document_id, target_volume_id, target_document_id,
         reference_type, context)
        VALUES (?, ?, ?, ?, ?, ?)
        """
    var stmt: OpaquePointer?
    sqlite3_prepare_v2(db, sql, -1, &stmt, nil)
    defer { sqlite3_finalize(stmt) }
    sqlite3_bind_text(stmt, 1, sourceVolumeId,   -1, TRANSIENT)
    sqlite3_bind_text(stmt, 2, sourceDocumentId, -1, TRANSIENT)
    if let tv = targetVolumeId { sqlite3_bind_text(stmt, 3, tv, -1, TRANSIENT) }
    else { sqlite3_bind_null(stmt, 3) }
    sqlite3_bind_text(stmt, 4, targetDocumentId, -1, TRANSIENT)
    sqlite3_bind_text(stmt, 5, referenceType,    -1, TRANSIENT)
    if let ctx = context { sqlite3_bind_text(stmt, 6, ctx, -1, TRANSIENT) }
    else { sqlite3_bind_null(stmt, 6) }
    sqlite3_step(stmt)
}

/// Inserts a document_cache row directly (gives nodes resolvable metadata).
private func insertDocumentCache(
    dbURL: URL,
    volumeId: String, documentId: String,
    documentNumber: String? = nil,
    header: String = "Test Document",
    dateline: String? = nil
) throws {
    var db: OpaquePointer?
    let rc = sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil)
    guard rc == SQLITE_OK, let db else {
        throw CrossReferenceError.databaseOpenFailed(message: "insertDocumentCache: cannot open")
    }
    defer { sqlite3_close_v2(db) }

    let TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
    let sql = """
        INSERT OR REPLACE INTO document_cache
        (volume_id, document_id, document_number, header, dateline, source_note,
         body_text, subject_tag_ids, user_tag_ids, summary_text, note_text)
        VALUES (?, ?, ?, ?, ?, NULL, '', NULL, NULL, NULL, NULL)
        """
    var stmt: OpaquePointer?
    sqlite3_prepare_v2(db, sql, -1, &stmt, nil)
    defer { sqlite3_finalize(stmt) }
    sqlite3_bind_text(stmt, 1, volumeId,    -1, TRANSIENT)
    sqlite3_bind_text(stmt, 2, documentId,  -1, TRANSIENT)
    if let n = documentNumber { sqlite3_bind_text(stmt, 3, n, -1, TRANSIENT) }
    else { sqlite3_bind_null(stmt, 3) }
    sqlite3_bind_text(stmt, 4, header,      -1, TRANSIENT)
    if let d = dateline { sqlite3_bind_text(stmt, 5, d, -1, TRANSIENT) }
    else { sqlite3_bind_null(stmt, 5) }
    sqlite3_step(stmt)
}

/// Inserts a `document_dates` row so an edge's SOURCE (or target) document has a date for the
/// year-range filter. Pass `dateISO: nil` to exercise the undated-drop path.
private func insertDocumentDate(
    dbURL: URL,
    volumeId: String, documentId: String,
    dateISO: String?
) throws {
    var db: OpaquePointer?
    let rc = sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil)
    guard rc == SQLITE_OK, let db else {
        throw CrossReferenceError.databaseOpenFailed(message: "insertDocumentDate: cannot open")
    }
    defer { sqlite3_close_v2(db) }

    let TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
    let sql = """
        INSERT OR REPLACE INTO document_dates
        (volume_id, document_id, date_iso, date_iso_max, date_precision, date_certainty)
        VALUES (?, ?, ?, NULL, NULL, NULL)
        """
    var stmt: OpaquePointer?
    sqlite3_prepare_v2(db, sql, -1, &stmt, nil)
    defer { sqlite3_finalize(stmt) }
    sqlite3_bind_text(stmt, 1, volumeId,   -1, TRANSIENT)
    sqlite3_bind_text(stmt, 2, documentId, -1, TRANSIENT)
    if let d = dateISO { sqlite3_bind_text(stmt, 3, d, -1, TRANSIENT) } else { sqlite3_bind_null(stmt, 3) }
    sqlite3_step(stmt)
}

/// Marks an existing `document_cache` row as an editorial note.
private func setEditorialNote(dbURL: URL, volumeId: String, documentId: String) throws {
    var db: OpaquePointer?
    guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK,
          let db else {
        throw CrossReferenceError.databaseOpenFailed(message: "setEditorialNote: cannot open")
    }
    defer { sqlite3_close_v2(db) }
    let TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
    var stmt: OpaquePointer?
    sqlite3_prepare_v2(db, """
        UPDATE document_cache SET is_editorial_note = 1
         WHERE volume_id = ? AND document_id = ?
        """, -1, &stmt, nil)
    defer { sqlite3_finalize(stmt) }
    sqlite3_bind_text(stmt, 1, volumeId,   -1, TRANSIENT)
    sqlite3_bind_text(stmt, 2, documentId, -1, TRANSIENT)
    sqlite3_step(stmt)
}

// MARK: - CrossReferenceStoreTests

struct CrossReferenceStoreTests {

    // MARK: - Batched document_cache lookups

    /// The batching rewrite must return exactly what the per-key loop returned.
    ///
    /// `documentHeaders(for:)` and `indexedDocumentKeys(for:)` each ran one query per key — the
    /// same defect class as the `ResearchView` beachball one layer up (#1196), and reached with
    /// the reader's whole Research selection. They now group by volume and chunk the ids.
    @Test("Batched headers: mixed volumes, missing rows, and duplicate keys")
    func batchedHeadersAcrossVolumes() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }
        try insertDocumentCache(dbURL: dbURL, volumeId: "v1", documentId: "d1", header: "First")
        try insertDocumentCache(dbURL: dbURL, volumeId: "v1", documentId: "d2", header: "Second")
        try insertDocumentCache(dbURL: dbURL, volumeId: "v2", documentId: "d1", header: "Other volume")

        let headers = try await store.documentHeaders(for: [
            (volumeId: "v1", documentId: "d1"),
            (volumeId: "v1", documentId: "d2"),
            (volumeId: "v2", documentId: "d1"),
            (volumeId: "v1", documentId: "d1"),        // duplicate — collapses
            (volumeId: "v9", documentId: "missing"),   // no row — omitted
        ])
        #expect(headers == ["v1/d1": "First", "v1/d2": "Second", "v2/d1": "Other volume"])
        // The composite key must not be flattened: v1/d1 and v2/d1 share a document id.
        #expect(headers["v2/d1"] == "Other volume")
        #expect(headers["v9/missing"] == nil)
    }

    /// **The headerless-document guard.** A document with no `<head>` is stored with `header = ''`
    /// (`extractHeader` returns `""` and the column is NOT NULL). `documentHeaders` used to hand
    /// that back as a present, empty value, so the `headers[key] ?? documentId` idiom at six call
    /// sites never took its fallback and rendered a blank row — 8,474 of 316,839 documents on a
    /// full index, almost all editorial notes.
    ///
    /// It must be ABSENT from `documentHeaders` and PRESENT in `indexedDocumentKeys`: the first
    /// asks what a document is called, the second whether it is downloaded, and only now do the
    /// two genuinely differ.
    @Test("A headerless document is absent from headers and present in membership")
    func headerlessDocumentIsOmittedFromHeaders() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }
        try insertDocumentCache(dbURL: dbURL, volumeId: "v1", documentId: "note", header: "")
        try insertDocumentCache(dbURL: dbURL, volumeId: "v1", documentId: "titled", header: "A Title")

        let keys = [(volumeId: "v1", documentId: "note"),
                    (volumeId: "v1", documentId: "titled"),
                    (volumeId: "v1", documentId: "absent")]

        let headers = try await store.documentHeaders(for: keys)
        #expect(headers["v1/note"] == nil, "an empty header must be omitted, not returned as \"\"")
        #expect(headers["v1/titled"] == "A Title")
        #expect(headers["v1/absent"] == nil)

        // Membership is unchanged: the headerless document IS indexed.
        #expect(try await store.indexedDocumentKeys(for: keys) == ["v1/note", "v1/titled"])

        // The caller idiom now reaches its fallback, which is the whole point.
        #expect((headers["v1/note"] ?? "note") == "note")
    }

    /// Nothing in, nothing out — and no query issued.
    @Test("Batched lookups accept an empty key list")
    func batchedLookupsAcceptEmptyInput() async throws {
        let (dir, _, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }
        #expect(try await store.documentHeaders(for: []).isEmpty)
        #expect(try await store.indexedDocumentKeys(for: []).isEmpty)
    }

    /// The round trip over many documents. **This does NOT prove the chunking** — the system
    /// SQLite here allows 500,000 binds, so it passes with chunking disabled (measured). It proves
    /// the batched read is correct at size; `documentChunksPartitionsByVolumeAndSize` proves the
    /// partition.
    @Test("Batched lookups are correct over many documents")
    func batchedLookupsChunk() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }
        let count = 950
        for i in 0..<count {
            try insertDocumentCache(dbURL: dbURL, volumeId: "v1", documentId: "d\(i)", header: "H\(i)")
        }
        let keys = (0..<count).map { (volumeId: "v1", documentId: "d\($0)") }

        let headers = try await store.documentHeaders(for: keys)
        #expect(headers.count == count)
        #expect(headers["v1/d0"] == "H0")
        #expect(headers["v1/d949"] == "H949")
        #expect(try await store.indexedDocumentKeys(for: keys).count == count)
    }

    /// The partition the batched lookups run through, asserted directly.
    ///
    /// Driving it through SQLite cannot prove it: every OS at the app's 26.0 floor permits 500,000
    /// binds, so an unchunked 950-id statement succeeds. What this pins is the part that changes
    /// results — grouping by volume and collapsing duplicates — plus the chunk ceiling itself.
    @Test("documentChunks groups by volume, collapses duplicates, and caps each chunk")
    func documentChunksPartitionsByVolumeAndSize() {
        let keys = (0..<950).map { (volumeId: "v1", documentId: "d\($0)") }
                 + [(volumeId: "v2", documentId: "a"), (volumeId: "v2", documentId: "a")]
        let chunks = CrossReferenceStore.documentChunks(keys)

        // 950 ids at 400 per chunk = 3 chunks for v1, plus one for v2.
        #expect(chunks.count == 4)
        #expect(chunks.allSatisfy { $0.documentIds.count <= 400 })
        #expect(chunks.filter { $0.volumeId == "v1" }.map(\.documentIds.count) == [400, 400, 150])
        // The duplicate collapsed, so v2 contributes one id rather than two.
        #expect(chunks.filter { $0.volumeId == "v2" }.map(\.documentIds) == [["a"]])
        // Every input key survives exactly once.
        #expect(chunks.reduce(0) { $0 + $1.documentIds.count } == 951)
    }

    /// The facts query behind the display title — same batching, three columns.
    @Test("documentTitleFacts reports the head, the number and the note flag")
    func documentTitleFactsRoundTrip() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }
        try insertDocumentCache(dbURL: dbURL, volumeId: "v1", documentId: "d1",
                                documentNumber: "1", header: "A Printed Head")
        try insertDocumentCache(dbURL: dbURL, volumeId: "v1", documentId: "d304",
                                documentNumber: "304", header: "")
        try setEditorialNote(dbURL: dbURL, volumeId: "v1", documentId: "d304")

        let facts = try await store.documentTitleFacts(for: [
            (volumeId: "v1", documentId: "d1"),
            (volumeId: "v1", documentId: "d304"),
            (volumeId: "v1", documentId: "absent"),
        ])
        #expect(facts["v1/d1"]?.header == "A Printed Head")
        #expect(facts["v1/d1"]?.isEditorialNote == false)
        // An empty head is nil here, exactly as `documentHeaders` omits it.
        #expect(facts["v1/d304"]?.header == nil)
        #expect(facts["v1/d304"]?.documentNumber == "304")
        #expect(facts["v1/d304"]?.isEditorialNote == true)
        #expect(facts["v1/absent"] == nil)

        // End to end: the pair a reader actually sees.
        #expect(DocumentDisplayTitle.text(facts["v1/d304"], documentId: "d304") == "Editorial Note 304")
        #expect(DocumentDisplayTitle.text(facts["v1/absent"], documentId: "absent") == "absent")
    }

    // MARK: - InboundEdgeQueryTest

    @Test("Inbound edge query returns edges whose target matches the central document")
    func inboundEdgeQueryReturnsCorrectEdges() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        // d1 in vol1 references d2 in vol1 (same-volume, target_volume_id = NULL)
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "d1",
                       targetVolumeId: nil, targetDocumentId: "d2", referenceType: "footnote")
        // d3 in vol2 references d2 in vol1 (cross-volume)
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol2", sourceDocumentId: "d3",
                       targetVolumeId: "vol1", targetDocumentId: "d2", referenceType: "editorialNote")
        // d4 in vol1 references d5 (unrelated)
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "d4",
                       targetVolumeId: nil, targetDocumentId: "d5")

        let inbound = try await store.inboundEdges(forDocumentId: "d2", volumeId: "vol1")

        #expect(inbound.count == 2)
        let sourceDocIds = inbound.map(\.sourceDocumentId).sorted()
        #expect(sourceDocIds == ["d1", "d3"])

        let d1edge = try #require(inbound.first { $0.sourceDocumentId == "d1" })
        #expect(d1edge.referenceType == .footnote)
        #expect(d1edge.sourceVolumeId == "vol1")
        #expect(d1edge.targetVolumeId == "vol1")

        let d3edge = try #require(inbound.first { $0.sourceDocumentId == "d3" })
        #expect(d3edge.referenceType == .editorialNote)
        #expect(d3edge.sourceVolumeId == "vol2")
    }

    // MARK: - OutboundEdgeQueryTest

    @Test("Outbound edge query returns edges whose source matches the central document")
    func outboundEdgeQueryReturnsCorrectEdges() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        // d1 in vol1 references d2 (same-volume)
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "d1",
                       targetVolumeId: nil, targetDocumentId: "d2")
        // d1 in vol1 references d10 in vol2 (cross-volume)
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "d1",
                       targetVolumeId: "vol2", targetDocumentId: "d10")
        // d9 in vol1 references d2 (unrelated source)
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "d9",
                       targetVolumeId: nil, targetDocumentId: "d2")

        let outbound = try await store.outboundEdges(forDocumentId: "d1", volumeId: "vol1")

        #expect(outbound.count == 2)
        let targetDocIds = outbound.map(\.targetDocumentId).sorted()
        #expect(targetDocIds == ["d10", "d2"])

        let d2edge = try #require(outbound.first { $0.targetDocumentId == "d2" })
        #expect(d2edge.targetVolumeId == "vol1")
    }

    // MARK: - UndownloadedDetectionTest

    @Test("hasUndownloadedSources is true when an inbound edge's source volume is not downloaded")
    func undownloadedSourceDetection() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        // Edge from an "external" volume that we haven't downloaded.
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol-undownloaded", sourceDocumentId: "dx",
                       targetVolumeId: "vol1", targetDocumentId: "d1")
        // Edge from a downloaded volume.
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "d2",
                       targetVolumeId: nil, targetDocumentId: "d1")

        let downloadedVolumeIds: Set<String> = ["vol1"]
        let graph = try await store.graph(
            forDocumentId: "d1", volumeId: "vol1",
            downloadedVolumeIds: downloadedVolumeIds
        )

        #expect(graph.hasUndownloadedSources)
        #expect(graph.inboundEdges.count == 2)
    }

    // MARK: - MetadataResolutionTest

    @Test("Graph node metadata is populated from document_cache for all endpoints")
    func metadataResolutionPopulatesHeaders() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        try insertDocumentCache(dbURL: dbURL, volumeId: "vol1", documentId: "d1",
                                documentNumber: "1", header: "Memorandum of Conversation",
                                dateline: "Washington, January 20, 1969.")
        try insertDocumentCache(dbURL: dbURL, volumeId: "vol1", documentId: "d2",
                                documentNumber: "2", header: "Telegram",
                                dateline: "Moscow, February 5, 1969.")

        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "d1",
                       targetVolumeId: nil, targetDocumentId: "d2")

        let graph = try await store.graph(
            forDocumentId: "d2", volumeId: "vol1",
            downloadedVolumeIds: ["vol1"]
        )

        // Central document metadata
        let centralKey = "vol1/d2"
        let centralMeta = try #require(graph.nodeMetadata[centralKey])
        #expect(centralMeta.header == "Telegram")
        #expect(centralMeta.dateline == "Moscow, February 5, 1969.")
        #expect(centralMeta.documentNumber == "2")

        // Inbound source metadata
        let sourceMeta = try #require(graph.nodeMetadata["vol1/d1"])
        #expect(sourceMeta.header == "Memorandum of Conversation")
        #expect(sourceMeta.documentNumber == "1")

        #expect(!graph.hasUndownloadedSources)
    }

    // MARK: - Context Round-Trip (Session 37)

    @Test("contextSurvivesStoreRoundTrip — context written by IndexingPipeline is returned by CrossReferenceStore")
    func contextSurvivesStoreRoundTrip() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        let expectedContext = "See Document 2 for the Secretary's initial response to the proposal."

        // Insert an edge with a non-nil context directly via the fixture helper.
        try insertEdge(
            dbURL: dbURL,
            sourceVolumeId: "vol1", sourceDocumentId: "d1",
            targetVolumeId: "vol1", targetDocumentId: "d2",
            referenceType: "footnote",
            context: expectedContext
        )

        // Retrieve outbound edges from d1 and verify context survives the round-trip.
        let edges = try await store.outboundEdges(
            forDocumentId: "d1", volumeId: "vol1"
        )
        #expect(edges.count == 1)
        let edge = try #require(edges.first)
        #expect(edge.context == expectedContext,
                "Context must survive the insert → CrossReferenceStore.outboundEdges round-trip")
    }

    @Test("contextNilEdgeSurvivesStoreRoundTrip — nil context is returned as nil")
    func contextNilEdgeSurvivesStoreRoundTrip() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        try insertEdge(
            dbURL: dbURL,
            sourceVolumeId: "vol1", sourceDocumentId: "d1",
            targetVolumeId: "vol1", targetDocumentId: "d2",
            referenceType: "footnote",
            context: nil
        )

        let edges = try await store.outboundEdges(forDocumentId: "d1", volumeId: "vol1")
        #expect(edges.first?.context == nil,
                "nil context must be returned as nil, not an empty string")
    }

    // MARK: - ExpandedGraphDegree2Test

    @Test("expandedGraph degree=2 includes 2nd-degree edges not present in degree-1 graph")
    func expandedGraphDegree2IncludesExtendedEdges() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        // Graph structure:
        //   d1 → d2 (central) → d3
        //           d4 → d3
        //   d1 → d5            (this edge is 2nd-degree from d2's perspective)
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "d1",
                       targetVolumeId: nil, targetDocumentId: "d2")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "d2",
                       targetVolumeId: nil, targetDocumentId: "d3")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "d4",
                       targetVolumeId: nil, targetDocumentId: "d3")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "d1",
                       targetVolumeId: nil, targetDocumentId: "d5")

        // Degree-1 graph centred on d2 has edges: d1→d2 (inbound) + d2→d3 (outbound).
        let deg1 = try await store.expandedGraph(
            forDocumentId: "d2", volumeId: "vol1",
            degree: 1, downloadedVolumeIds: ["vol1"]
        )
        #expect(deg1.inboundEdges.count == 1)
        #expect(deg1.outboundEdges.count == 1)
        #expect(deg1.extendedEdges.isEmpty)
        #expect(deg1.fetchedDegree == 1)

        // Degree-2 graph should pick up edges involving d1 and d3 (the 1st-degree nodes):
        // - d1→d5 (d1 is a 1st-degree inbound node; its outbound edge to d5 is new)
        // - d4→d3 (d3 is a 1st-degree outbound node; this inbound edge to d3 is new)
        let deg2 = try await store.expandedGraph(
            forDocumentId: "d2", volumeId: "vol1",
            degree: 2, downloadedVolumeIds: ["vol1"]
        )
        #expect(deg2.inboundEdges.count == 1,  "degree-1 inbound unchanged")
        #expect(deg2.outboundEdges.count == 1, "degree-1 outbound unchanged")
        #expect(!deg2.extendedEdges.isEmpty,   "degree-2 should have extended edges")
        #expect(deg2.fetchedDegree == 2)

        // The extended edges should include both d1→d5 and d4→d3.
        let extSources = Set(deg2.extendedEdges.map(\.sourceDocumentId))
        let extTargets = Set(deg2.extendedEdges.map(\.targetDocumentId))
        #expect(extSources.contains("d1") || extTargets.contains("d5"),
                "d1→d5 should appear in extended edges")
        #expect(extSources.contains("d4") || extTargets.contains("d3"),
                "d4→d3 should appear in extended edges")

        // Metadata should now include d4 and d5 (new 2nd-degree nodes).
        // (They may not be in document_cache since we didn't insert them, but keys exist.)
        let knownKeys = Set(deg2.nodeMetadata.keys)
        #expect(knownKeys.contains("vol1/d4") || knownKeys.contains("vol1/d5"),
                "nodeMetadata should include at least one 2nd-degree node")
    }

    // MARK: - CA-6 statistical queries

    @Test("topDocumentsByInDegree counts same-volume references, attributed to the source volume")
    func topDocumentsByInDegreeCountsSameVolume() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        try insertDocumentCache(dbURL: dbURL, volumeId: "vol1", documentId: "hub", header: "Hub Document")

        // Two cross-volume inbound citations to vol1/hub.
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol2", sourceDocumentId: "s1",
                       targetVolumeId: "vol1", targetDocumentId: "hub")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol3", sourceDocumentId: "s2",
                       targetVolumeId: "vol1", targetDocumentId: "hub")
        // One SAME-VOLUME inbound citation to hub (NULL target volume, source = vol1). This is
        // how the parser stores a bare `#hub` fragment and a resolved page reference — it must
        // now be attributed to (vol1, hub) and count toward hub's in-degree (#188-B).
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "s3",
                       targetVolumeId: nil, targetDocumentId: "hub")
        // One cross-volume inbound to vol1/minor.
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol2", sourceDocumentId: "s4",
                       targetVolumeId: "vol1", targetDocumentId: "minor")

        let top = try await store.topDocumentsByInDegree(limit: 10)

        #expect(top.count == 2, "Two distinct target documents: vol1/hub and vol1/minor")
        let first = try #require(top.first)
        #expect(first.volumeId == "vol1")
        #expect(first.documentId == "hub")
        #expect(first.inDegree == 3, "2 cross-volume + 1 same-volume citation all count")
        #expect(first.header == "Hub Document", "Header joined from document_cache")
        #expect(top[1].documentId == "minor")
        #expect(top[1].inDegree == 1)
    }

    @Test("Non-document anchors (page, footnote, index, chapter) are excluded from every degree/edge query (#209)")
    func nonDocumentAnchorsExcludedFromDegreeQueries() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        // Real document targets d1 (2 inbound) and d2 (1 inbound) in vol1.
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol2", sourceDocumentId: "s1",
                       targetVolumeId: "vol1", targetDocumentId: "d1")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol2", sourceDocumentId: "s2",
                       targetVolumeId: "vol1", targetDocumentId: "d1")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol3", sourceDocumentId: "s3",
                       targetVolumeId: "vol1", targetDocumentId: "d2")
        // Non-document anchors that ALSO live in target_document_id and used to be crowned as
        // "landmark documents": a roman-numeral page (pg_III), a front-matter fragment (pg_fm12),
        // a footnote (d197fn2 — shares the d-prefix), a back-of-book index item (in5), and a
        // chapter anchor (ch3). Each is the SOLE target of its source, so the source also drops out.
        let anchors = ["pg_III", "pg_fm12", "d197fn2", "in5", "ch3"]
        for (i, anchor) in anchors.enumerated() {
            try insertEdge(dbURL: dbURL, sourceVolumeId: "vol2", sourceDocumentId: "sa\(i)",
                           targetVolumeId: "vol1", targetDocumentId: anchor)
        }

        // (a) In-degree ranking includes only real documents — no page, footnote, index, or
        // chapter anchors.
        let top = try await store.topDocumentsByInDegree(limit: 10)
        #expect(Set(top.map(\.documentId)) == ["d1", "d2"], "Only real documents ranked; no anchors")
        #expect(!top.contains { anchors.contains($0.documentId) })

        // (b) In-degree distribution feeder is filtered identically — so ranking and histogram stay
        // lockstep.
        #expect(try await store.resolvedInDegrees().sorted() == [1, 2])

        // (c) Out-degree feeder drops edges TARGETING an anchor (same edge population as in-degree),
        // so the anchor-only sources (sa0…sa4) disappear entirely; only s1,s2,s3 remain.
        let outDeg = try await store.resolvedOutDegrees()
        #expect(outDeg.count == 3, "Only s1,s2,s3 remain; the anchor-only sources drop out")
        #expect(outDeg.allSatisfy { $0 == 1 })

        // (d) PageRank edge set excludes all anchor targets.
        let edges = try await store.resolvedCitationEdges()
        #expect(edges.count == 3, "Only the 3 real document-target edges feed PageRank")
        #expect(!edges.contains { anchors.contains($0.target.documentId) })
    }

    @Test("resolvedInDegrees returns per-document counts, including same-volume references")
    func resolvedInDegreesPerDocument() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        // vol1/hub: 2 cross-volume inbound; vol1/minor: 1 cross-volume inbound.
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol2", sourceDocumentId: "s1",
                       targetVolumeId: "vol1", targetDocumentId: "hub")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol3", sourceDocumentId: "s2",
                       targetVolumeId: "vol1", targetDocumentId: "hub")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol2", sourceDocumentId: "s3",
                       targetVolumeId: "vol1", targetDocumentId: "minor")
        // A same-volume edge from vol1 → hub (NULL target) is attributed to (vol1, hub),
        // raising hub's in-degree to 3 (#188-B).
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "s4",
                       targetVolumeId: nil, targetDocumentId: "hub")

        let degrees = try await store.resolvedInDegrees().sorted()
        #expect(degrees == [1, 3], "minor: 1; hub: 2 cross-volume + 1 same-volume = 3")

        // Sanity: the pure bucketer turns these into two single-document buckets.
        let buckets = CrossReferenceStats.degreeDistribution(degrees)
        #expect(buckets.map(\.degree) == [1, 3])
        #expect(buckets.allSatisfy { $0.documentCount == 1 })
    }

    @Test("volumeLevelConnections counts cross-volume references and excludes same-volume")
    func volumeConnectionCounts() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        // vol1 → vol2 twice, vol2 → vol1 once, vol1 → vol1 once (same-volume, excluded),
        // vol1 → NULL once (excluded).
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "a",
                       targetVolumeId: "vol2", targetDocumentId: "x")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "b",
                       targetVolumeId: "vol2", targetDocumentId: "y")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol2", sourceDocumentId: "c",
                       targetVolumeId: "vol1", targetDocumentId: "z")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "d",
                       targetVolumeId: "vol1", targetDocumentId: "w")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "e",
                       targetVolumeId: nil, targetDocumentId: "v")

        let edges = try await store.volumeLevelConnections()
        let byPair = Dictionary(uniqueKeysWithValues:
            edges.map { ("\($0.sourceVolumeId)->\($0.targetVolumeId)", $0.count) })
        #expect(byPair["vol1->vol2"] == 2)
        #expect(byPair["vol2->vol1"] == 1)
        #expect(byPair["vol1->vol1"] == nil, "Same-volume edges excluded")

        // Top-N selection over these edges: totals vol1 = 2+1 = 3, vol2 = 2+1 = 3 → both.
        let top = CrossReferenceStats.topVolumesByTotalDegree(edges, limit: 5)
        #expect(Set(top) == ["vol1", "vol2"])
    }

    @Test("resolvedCitationEdges includes same-volume edges (attributed to source) and excludes self-loops")
    func resolvedCitationEdgesForPageRank() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "a",
                       targetVolumeId: "vol1", targetDocumentId: "b")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "b",
                       targetVolumeId: "vol2", targetDocumentId: "c")
        // Same-volume edge (NULL target) — attributed to (vol1, d) and now INCLUDED (#188-B).
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "a",
                       targetVolumeId: nil, targetDocumentId: "d")
        // Self-loop — still excluded (COALESCE resolves target to the source volume + doc).
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "a",
                       targetVolumeId: "vol1", targetDocumentId: "a")

        let edges = try await store.resolvedCitationEdges()
        #expect(edges.count == 3, "a→b, b→c, and the same-volume a→d; self-loop excluded")
        // The same-volume edge resolves its target volume to the source's own volume.
        #expect(edges.contains { $0.source.volumeId == "vol1" && $0.source.documentId == "a"
                                  && $0.target.volumeId == "vol1" && $0.target.documentId == "d" },
                "same-volume a→d attributed to (vol1, d)")

        // Feed PageRank — four nodes (a, b, c, d), mass conserved.
        let scores = PageRank.compute(edges: edges)
        #expect(scores.count == 4)
        let total = scores.reduce(0.0) { $0 + $1.score }
        #expect(abs(total - 1.0) < 1e-6)
        // c and d are cited; a is never cited.
        let byKey = Dictionary(uniqueKeysWithValues:
            scores.map { ("\($0.key.volumeId)/\($0.key.documentId)", $0.score) })
        #expect((byKey["vol2/c"] ?? 0) > (byKey["vol1/a"] ?? 0))
    }

    // MARK: - CA-6 filter tests (#189-B)

    @Test("CA-6 year-range filter is source-anchored: only edges whose source is dated in range count")
    func yearRangeFilterIsSourceAnchored() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        try insertDocumentCache(dbURL: dbURL, volumeId: "vol1", documentId: "hub", header: "Hub")
        // Two documents cite vol1/hub: sA (dated 1970, in range) and sB (dated 1985, out of range).
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol2", sourceDocumentId: "sA",
                       targetVolumeId: "vol1", targetDocumentId: "hub")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol3", sourceDocumentId: "sB",
                       targetVolumeId: "vol1", targetDocumentId: "hub")
        try insertDocumentDate(dbURL: dbURL, volumeId: "vol2", documentId: "sA", dateISO: "1970-05-01")
        try insertDocumentDate(dbURL: dbURL, volumeId: "vol3", documentId: "sB", dateISO: "1985-05-01")

        // Whole corpus (nil): both citations count → hub in-degree 2.
        let all = try await store.topDocumentsByInDegree(limit: 10)
        #expect(all.first(where: { $0.documentId == "hub" })?.inDegree == 2)

        // 1969–1976: only the sA (1970) citation counts → hub in-degree 1.
        let ranged = try await store.topDocumentsByInDegree(limit: 10, yearRange: 1969...1976)
        #expect(ranged.count == 1)
        #expect(ranged.first?.documentId == "hub")
        #expect(ranged.first?.inDegree == 1)

        // Degree distributions + PageRank edges track the SAME source-anchored population.
        #expect(try await store.resolvedInDegrees(yearRange: 1969...1976) == [1])
        #expect(try await store.resolvedOutDegrees(yearRange: 1969...1976) == [1])   // only sA emits
        #expect(try await store.resolvedCitationEdges(yearRange: 1969...1976).count == 1)
        // Unfiltered: hub in-degree 2, two sources each out-degree 1, two edges.
        #expect(try await store.resolvedInDegrees() == [2])
        #expect(try await store.resolvedOutDegrees().sorted() == [1, 1])
        #expect(try await store.resolvedCitationEdges().count == 2)
    }

    @Test("CA-6 year-range filter drops edges whose source document is undated")
    func undatedSourceDroppedUnderYearRange() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        // vol2/sU cites vol1/hub, but sU has NO document_dates row.
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol2", sourceDocumentId: "sU",
                       targetVolumeId: "vol1", targetDocumentId: "hub")

        // No year filter: the undated-source edge is present.
        #expect(try await store.resolvedCitationEdges().count == 1)
        #expect(try await store.resolvedInDegrees() == [1])

        // With a year filter: the INNER JOIN to document_dates drops the undated source entirely.
        #expect(try await store.resolvedCitationEdges(yearRange: 1900...2000).isEmpty)
        #expect(try await store.resolvedInDegrees(yearRange: 1900...2000).isEmpty)
    }

    @Test("CA-6 volume scope is source-anchored: gates the citing (source) volume, not the target")
    func volumeScopeIsSourceAnchored() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        try insertDocumentCache(dbURL: dbURL, volumeId: "vol1", documentId: "hub", header: "Hub")
        // vol2/sA cites vol1/hub: source in vol2, target in vol1.
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol2", sourceDocumentId: "sA",
                       targetVolumeId: "vol1", targetDocumentId: "hub")

        // Scope to the SOURCE volume (vol2): the edge is KEPT — hub surfaces as a foundational
        // out-of-slice target (it lives in vol1, outside the scope).
        let sourceScoped = try await store.topDocumentsByInDegree(limit: 10, volumeIds: ["vol2"])
        #expect(sourceScoped.first?.documentId == "hub")
        #expect(sourceScoped.first?.inDegree == 1)

        // Scope to the TARGET volume (vol1): the edge is DROPPED — its source (vol2) is out of scope.
        let targetScoped = try await store.topDocumentsByInDegree(limit: 10, volumeIds: ["vol1"])
        #expect(targetScoped.isEmpty)
    }

    @Test("volumeLevelConnections honors the source-date filter and its both-endpoints scope")
    func volumeLevelConnectionsHonorsDateAndScope() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        // vol1→vol2 twice (sources a@1970, b@1985), vol2→vol1 once (source c@1970).
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "a", targetVolumeId: "vol2", targetDocumentId: "x")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "b", targetVolumeId: "vol2", targetDocumentId: "y")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol2", sourceDocumentId: "c", targetVolumeId: "vol1", targetDocumentId: "z")
        try insertDocumentDate(dbURL: dbURL, volumeId: "vol1", documentId: "a", dateISO: "1970-01-01")
        try insertDocumentDate(dbURL: dbURL, volumeId: "vol1", documentId: "b", dateISO: "1985-01-01")
        try insertDocumentDate(dbURL: dbURL, volumeId: "vol2", documentId: "c", dateISO: "1970-01-01")

        func pairs(_ edges: [VolumeConnectionEdge]) -> [String: Int] {
            Dictionary(uniqueKeysWithValues: edges.map { ("\($0.sourceVolumeId)->\($0.targetVolumeId)", $0.count) })
        }

        // Unfiltered: vol1->vol2 = 2, vol2->vol1 = 1.
        let all = pairs(try await store.volumeLevelConnections())
        #expect(all["vol1->vol2"] == 2)
        #expect(all["vol2->vol1"] == 1)

        // Year 1969–1976 (source-dated): b@1985 drops → vol1->vol2 = 1, vol2->vol1 = 1.
        let ranged = pairs(try await store.volumeLevelConnections(yearRange: 1969...1976))
        #expect(ranged["vol1->vol2"] == 1)
        #expect(ranged["vol2->vol1"] == 1)

        // Both-endpoints scope to {vol1, vol2}: all three edges qualify (same as unfiltered).
        let scoped = pairs(try await store.volumeLevelConnections(limitToVolumeIds: ["vol1", "vol2"]))
        #expect(scoped["vol1->vol2"] == 2)
        #expect(scoped["vol2->vol1"] == 1)

        // Scope to a single volume {vol1}: both endpoints must be vol1, but these are cross-volume → empty.
        #expect(try await store.volumeLevelConnections(limitToVolumeIds: ["vol1"]).isEmpty)

        // Combined date + scope (exercises the year-then-double-bind offset): 1969–1976 within {vol1,vol2}.
        let combined = pairs(try await store.volumeLevelConnections(limitToVolumeIds: ["vol1", "vol2"], yearRange: 1969...1976))
        #expect(combined["vol1->vol2"] == 1)
        #expect(combined["vol2->vol1"] == 1)
    }

    @Test("topDocumentsByInDegree LIMIT truncates correctly under combined year+volume filters")
    func topDocumentsByInDegreeLimitUnderCombinedFilters() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        // In-scope (vol2), in-range sources: hubA cited twice, hubB cited once.
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol2", sourceDocumentId: "s1", targetVolumeId: "vol1", targetDocumentId: "hubA")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol2", sourceDocumentId: "s2", targetVolumeId: "vol1", targetDocumentId: "hubA")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol2", sourceDocumentId: "s3", targetVolumeId: "vol1", targetDocumentId: "hubB")
        try insertDocumentDate(dbURL: dbURL, volumeId: "vol2", documentId: "s1", dateISO: "1970-01-01")
        try insertDocumentDate(dbURL: dbURL, volumeId: "vol2", documentId: "s2", dateISO: "1971-01-01")
        try insertDocumentDate(dbURL: dbURL, volumeId: "vol2", documentId: "s3", dateISO: "1972-01-01")

        // LIMIT 1 over TWO qualifying targets, with both filters active (year cols 1-2, scope col 3,
        // LIMIT last): must truncate to the top target hubA (in-degree 2) — proves the LIMIT bind
        // lands at the final column, not colliding with the year/scope binds.
        let top1 = try await store.topDocumentsByInDegree(limit: 1, yearRange: 1969...1976, volumeIds: ["vol2"])
        #expect(top1.count == 1)
        #expect(top1.first?.documentId == "hubA")
        #expect(top1.first?.inDegree == 2)

        // LIMIT 10 returns both, ordered by in-degree descending.
        let top10 = try await store.topDocumentsByInDegree(limit: 10, yearRange: 1969...1976, volumeIds: ["vol2"])
        #expect(top10.map(\.documentId) == ["hubA", "hubB"])
    }

    @Test("Document-level queries AND the year and volume predicates (an edge failing either is dropped)")
    func combinedFilterDropsEdgeFailingEitherPredicate() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        // Edge A: in-range (1970) but OUT-of-scope source (vol3).
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol3", sourceDocumentId: "a", targetVolumeId: "vol1", targetDocumentId: "hub")
        try insertDocumentDate(dbURL: dbURL, volumeId: "vol3", documentId: "a", dateISO: "1970-01-01")
        // Edge B: in-scope source (vol2) but OUT-of-range (1985).
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol2", sourceDocumentId: "b", targetVolumeId: "vol1", targetDocumentId: "hub")
        try insertDocumentDate(dbURL: dbURL, volumeId: "vol2", documentId: "b", dateISO: "1985-01-01")

        // scope=vol2 AND year 1969–76: A fails scope, B fails year → nothing survives.
        #expect(try await store.topDocumentsByInDegree(limit: 10, yearRange: 1969...1976, volumeIds: ["vol2"]).isEmpty)
        #expect(try await store.resolvedInDegrees(yearRange: 1969...1976, volumeIds: ["vol2"]).isEmpty)
        #expect(try await store.resolvedCitationEdges(yearRange: 1969...1976, volumeIds: ["vol2"]).isEmpty)

        // Edge C: in-scope AND in-range → the only survivor.
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol2", sourceDocumentId: "c", targetVolumeId: "vol1", targetDocumentId: "hub")
        try insertDocumentDate(dbURL: dbURL, volumeId: "vol2", documentId: "c", dateISO: "1972-01-01")
        let survivor = try await store.topDocumentsByInDegree(limit: 10, yearRange: 1969...1976, volumeIds: ["vol2"])
        #expect(survivor.count == 1)
        #expect(survivor.first?.inDegree == 1)
    }

    @Test("resolvedInDegrees and resolvedOutDegrees honor a volume scope with no year range")
    func degreeQueriesHonorVolumeScopeAlone() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        // Two sources in different volumes cite the same target.
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol2", sourceDocumentId: "s1", targetVolumeId: "vol1", targetDocumentId: "hub")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol3", sourceDocumentId: "s2", targetVolumeId: "vol1", targetDocumentId: "hub")

        // Volume scope ALONE (no year): the scope predicate binds at column 1. Only vol2's source counts.
        #expect(try await store.resolvedOutDegrees(volumeIds: ["vol2"]) == [1])
        #expect(try await store.resolvedInDegrees(volumeIds: ["vol2"]) == [1])
        // Unfiltered: two sources each out-degree 1; hub in-degree 2.
        #expect(try await store.resolvedOutDegrees().sorted() == [1, 1])
        #expect(try await store.resolvedInDegrees() == [2])
    }

    // MARK: - Broken-reference exclusion (#240B)

    @Test("Broken edges are excluded from graph, degree, and count queries")
    func brokenEdgesExcluded() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        // A live edge and a broken edge sharing the same source document.
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "src", targetVolumeId: nil, targetDocumentId: "d5")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "src", targetVolumeId: nil, targetDocumentId: "dX")
        try setBroken(dbURL: dbURL, sourceVolumeId: "vol1", targetDocumentId: "dX")

        // Outbound edges: only the live d5 survives.
        let out = try await store.outboundEdges(forDocumentId: "src", volumeId: "vol1")
        #expect(out.map(\.targetDocumentId) == ["d5"])

        // Inbound to the broken target returns nothing.
        #expect(try await store.inboundEdges(forDocumentId: "dX", volumeId: "vol1").isEmpty)
        // Inbound to the live target still resolves.
        #expect(try await store.inboundEdges(forDocumentId: "d5", volumeId: "vol1").count == 1)

        // edgeCount excludes the broken edge (1 live outbound, not 2).
        #expect(try await store.edgeCount(forDocumentId: "src", volumeId: "vol1") == 1)

        // Degree queries and the disclosure count.
        #expect(try await store.resolvedOutDegrees() == [1])
        #expect(try await store.excludedBrokenCount() == 1)
    }

    @Test("excludedBrokenCount honors the source volume scope")
    func excludedBrokenCountScoped() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "a", targetVolumeId: nil, targetDocumentId: "bad1")
        try setBroken(dbURL: dbURL, sourceVolumeId: "vol1", targetDocumentId: "bad1")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol2", sourceDocumentId: "b", targetVolumeId: nil, targetDocumentId: "bad2")
        try setBroken(dbURL: dbURL, sourceVolumeId: "vol2", targetDocumentId: "bad2")

        #expect(try await store.excludedBrokenCount() == 2)
        #expect(try await store.excludedBrokenCount(volumeIds: ["vol1"]) == 1)
    }

    /// Every reference in a scope is counted once: by the documents' figures, among those that name no one document, or
    /// among those that point to what the corpus doesn't hold (row L176, the owner's answer 838). Cross-Reference
    /// Analytics left the middle ones out, 27,053 of the series' 193,162, and said nothing of them.
    @Test("The references that name no one document are counted, in the years and the scope the figures count")
    func referencesToNoDocument() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }
        // From vol1: two documents, a page, a chapter, an appendix, a whole volume, and one that points nowhere.
        for (volume, target) in [(nil, "d5"), ("vol2", "d7"), ("vol2", "pg_12"), (nil, "ch3"), (nil, "app2"), ("vol2", ""),
                                 (nil, "dX")] as [(String?, String)] {
            try insertEdge(dbURL: dbURL, sourceVolumeId: "vol1", sourceDocumentId: "src", targetVolumeId: volume,
                           targetDocumentId: target)
        }
        try setBroken(dbURL: dbURL, sourceVolumeId: "vol1", targetDocumentId: "dX")
        // From vol2, one page.
        try insertEdge(dbURL: dbURL, sourceVolumeId: "vol2", sourceDocumentId: "b", targetVolumeId: "vol1",
                       targetDocumentId: "pg_3")

        #expect(try await store.referencesToNoDocumentCount() == 5)
        #expect(try await store.referencesToNoDocumentCount(volumeIds: ["vol1"]) == 4)
        #expect(try await store.excludedBrokenCount(volumeIds: ["vol1"]) == 1)
        #expect(try await store.resolvedInDegrees(volumeIds: ["vol1"]).reduce(0, +) == 2)
        // Neither source has a date, so years chosen leave every reference out, as they do the figures'.
        #expect(try await store.referencesToNoDocumentCount(yearRange: 1861...1992) == 0)
        #expect(try await store.resolvedInDegrees(yearRange: 1861...1992).isEmpty)
    }

    // MARK: - relatedByCitation (#308 Phase 2b find-related generator)

    @Test("relatedByCitation unions both ego directions, ranks by citation multiplicity, filters non-document and unindexed targets")
    func relatedByCitationBasic() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        // Candidates need a document_cache row (INNER JOIN → indexed/navigable only).
        try insertDocumentCache(dbURL: dbURL, volumeId: "v1", documentId: "dA", header: "Doc A")
        try insertDocumentCache(dbURL: dbURL, volumeId: "v1", documentId: "dB", header: "Doc B")
        // dC deliberately has NO document_cache row.

        // Anchor v1/d0 cites dA twice (multiplicity 2, outbound); dB cites the anchor once (inbound);
        // anchor cites dC once (unindexed → dropped) and a page anchor pg_5 (non-document → filtered).
        try insertEdge(dbURL: dbURL, sourceVolumeId: "v1", sourceDocumentId: "d0", targetVolumeId: "v1", targetDocumentId: "dA")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "v1", sourceDocumentId: "d0", targetVolumeId: "v1", targetDocumentId: "dA")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "v1", sourceDocumentId: "dB", targetVolumeId: "v1", targetDocumentId: "d0")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "v1", sourceDocumentId: "d0", targetVolumeId: "v1", targetDocumentId: "dC")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "v1", sourceDocumentId: "d0", targetVolumeId: "v1", targetDocumentId: "pg_5")

        let results = try await store.relatedByCitation(forDocumentId: "d0", volumeId: "v1", limit: 30)
        let byId = Dictionary(uniqueKeysWithValues: results.map { ($0.documentId, $0) })
        #expect(results.map(\.documentId) == ["dA", "dB"])  // dA (count 2) ranks above dB (count 1)
        #expect(byId["dA"]?.citationCount == 2)
        #expect(byId["dB"]?.citationCount == 1)
        #expect(byId["dA"]?.header == "Doc A")
        #expect(byId["dC"] == nil)    // unindexed (no document_cache) → excluded by the INNER JOIN
        #expect(byId["pg_5"] == nil)  // page anchor → dropped by documentTargetPredicate
        #expect(byId["d0"] == nil)    // the anchor is never its own candidate
    }

    @Test("relatedByCitation restricts candidates to the scope volume set")
    func relatedByCitationScoped() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        try insertDocumentCache(dbURL: dbURL, volumeId: "v1", documentId: "dA", header: "A")
        try insertDocumentCache(dbURL: dbURL, volumeId: "v2", documentId: "dB", header: "B")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "v1", sourceDocumentId: "d0", targetVolumeId: "v1", targetDocumentId: "dA")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "v1", sourceDocumentId: "d0", targetVolumeId: "v2", targetDocumentId: "dB")

        let unscoped = try await store.relatedByCitation(forDocumentId: "d0", volumeId: "v1", limit: 30)
        #expect(Set(unscoped.map(\.documentId)) == ["dA", "dB"])

        let scoped = try await store.relatedByCitation(
            forDocumentId: "d0", volumeId: "v1", scopeVolumeIds: ["v2"], limit: 30)
        #expect(scoped.map(\.documentId) == ["dB"])   // only the v2 candidate survives the scope
    }

    @Test("relatedByCitation excludes broken edges")
    func relatedByCitationExcludesBroken() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        try insertDocumentCache(dbURL: dbURL, volumeId: "v1", documentId: "dA", header: "A")
        try insertDocumentCache(dbURL: dbURL, volumeId: "v1", documentId: "dB", header: "B")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "v1", sourceDocumentId: "d0", targetVolumeId: "v1", targetDocumentId: "dA")
        try setBroken(dbURL: dbURL, sourceVolumeId: "v1", targetDocumentId: "dA")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "v1", sourceDocumentId: "d0", targetVolumeId: "v1", targetDocumentId: "dB")

        let results = try await store.relatedByCitation(forDocumentId: "d0", volumeId: "v1", limit: 30)
        #expect(results.map(\.documentId) == ["dB"])   // the broken dA edge is excluded
    }

    @Test("relatedByCitation resolves same-volume (NULL target_volume_id) edges on both arms")
    func relatedByCitationSameVolumeNullTarget() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        try insertDocumentCache(dbURL: dbURL, volumeId: "v1", documentId: "dA", header: "A")
        try insertDocumentCache(dbURL: dbURL, volumeId: "v1", documentId: "dB", header: "B")
        // The dominant corpus shape: a same-volume ref stores NULL target_volume_id.
        // Outbound: anchor cites dA (NULL target volume → COALESCE to source v1).
        try insertEdge(dbURL: dbURL, sourceVolumeId: "v1", sourceDocumentId: "d0", targetVolumeId: nil, targetDocumentId: "dA")
        // Inbound: dB cites the anchor (NULL target volume → COALESCE to source v1 == anchor volume).
        try insertEdge(dbURL: dbURL, sourceVolumeId: "v1", sourceDocumentId: "dB", targetVolumeId: nil, targetDocumentId: "d0")

        let results = try await store.relatedByCitation(forDocumentId: "d0", volumeId: "v1", limit: 30)
        let byId = Dictionary(uniqueKeysWithValues: results.map { ($0.documentId, $0) })
        #expect(Set(results.map(\.documentId)) == ["dA", "dB"])
        #expect(byId["dA"]?.volumeId == "v1")       // outbound candidate attributed to the resolved volume
        #expect(byId["dB"]?.volumeId == "v1")       // inbound candidate is the citing source
        #expect(byId["dA"]?.citationCount == 1)
        #expect(byId["dB"]?.citationCount == 1)
    }

    @Test("relatedByCitation counts a bidirectional pair by multiplicity and excludes self-loops")
    func relatedByCitationBidirectionalAndSelfLoop() async throws {
        let (dir, dbURL, store) = try makeTempStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        try insertDocumentCache(dbURL: dbURL, volumeId: "v1", documentId: "d0", header: "Anchor")
        try insertDocumentCache(dbURL: dbURL, volumeId: "v1", documentId: "dC", header: "C")
        // Bidirectional: anchor cites dC and dC cites anchor → multiplicity 2.
        try insertEdge(dbURL: dbURL, sourceVolumeId: "v1", sourceDocumentId: "d0", targetVolumeId: "v1", targetDocumentId: "dC")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "v1", sourceDocumentId: "dC", targetVolumeId: "v1", targetDocumentId: "d0")
        // Self-loop: anchor cites itself (d0 has a document_cache row, so only the exclusion clause
        // — not the INNER JOIN — can drop it).
        try insertEdge(dbURL: dbURL, sourceVolumeId: "v1", sourceDocumentId: "d0", targetVolumeId: "v1", targetDocumentId: "d0")

        let results = try await store.relatedByCitation(forDocumentId: "d0", volumeId: "v1", limit: 30)
        #expect(results.map(\.documentId) == ["dC"])   // the self-loop anchor is excluded
        #expect(results.first?.citationCount == 2)      // cite + cited counted once each
    }
}

// MARK: - Broken-flag helper

/// Sets `is_broken = 1` on cross_reference rows matching `(sourceVolumeId, targetDocumentId)`.
private func setBroken(dbURL: URL, sourceVolumeId: String, targetDocumentId: String) throws {
    var db: OpaquePointer?
    guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK,
          let db else {
        throw CrossReferenceError.databaseOpenFailed(message: "setBroken: cannot open")
    }
    defer { sqlite3_close_v2(db) }
    let TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
    var stmt: OpaquePointer?
    sqlite3_prepare_v2(db, "UPDATE cross_references SET is_broken = 1 WHERE source_volume_id = ? AND target_document_id = ?", -1, &stmt, nil)
    defer { sqlite3_finalize(stmt) }
    sqlite3_bind_text(stmt, 1, sourceVolumeId, -1, TRANSIENT)
    sqlite3_bind_text(stmt, 2, targetDocumentId, -1, TRANSIENT)
    sqlite3_step(stmt)
}

// MARK: - A reference to a whole volume (#1613, index version 66)

/// From index version 66 a `<ref>` to a whole volume is a row with the volume as its target and an
/// empty `target_document_id`. It is a link between two volumes and no edge of any document, so
/// the volume-to-volume queries count it and every document-level query leaves it out.
///
/// One document of `volA` cites: a document of its own volume twice (once through a footnote,
/// stored as that document), a document of `volB`, and `volB` as a whole twice.
@Suite("A reference to a whole volume is a volume's edge and no document's (#1613)")
struct WholeVolumeReferenceRowTests {

    private func makeStore() throws -> (dir: URL, store: CrossReferenceStore) {
        let (dir, dbURL, store) = try makeTempStore()
        try insertDocumentCache(dbURL: dbURL, volumeId: "volA", documentId: "d1")
        try insertDocumentCache(dbURL: dbURL, volumeId: "volA", documentId: "d2")
        try insertDocumentCache(dbURL: dbURL, volumeId: "volB", documentId: "d7")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "volA", sourceDocumentId: "d1",
                       targetVolumeId: nil, targetDocumentId: "d2")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "volA", sourceDocumentId: "d1",
                       targetVolumeId: nil, targetDocumentId: "d2")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "volA", sourceDocumentId: "d1",
                       targetVolumeId: "volB", targetDocumentId: "d7")
        for _ in 0..<2 {
            try insertEdge(dbURL: dbURL, sourceVolumeId: "volA", sourceDocumentId: "d1",
                           targetVolumeId: "volB", targetDocumentId: "")
        }
        return (dir, store)
    }

    @Test("A document's outbound edges are its three references to documents")
    func outboundEdgesNameDocuments() async throws {
        let (dir, store) = try makeStore()
        defer { try? FileManager.default.removeItem(at: dir) }
        let edges = try await store.outboundEdges(forDocumentId: "d1", volumeId: "volA")
        #expect(edges.map(\.targetDocumentId).sorted() == ["d2", "d2", "d7"])
        #expect(edges.allSatisfy { !$0.targetDocumentId.isEmpty })
    }

    @Test("A document's edge count leaves the whole-volume references out")
    func edgeCountNamesDocuments() async throws {
        let (dir, store) = try makeStore()
        defer { try? FileManager.default.removeItem(at: dir) }
        #expect(try await store.edgeCount(forDocumentId: "d1", volumeId: "volA") == 3)
        // The cited documents count what cites them, the footnote's reference among them.
        #expect(try await store.edgeCount(forDocumentId: "d2", volumeId: "volA") == 2)
        #expect(try await store.inboundEdges(forDocumentId: "d2", volumeId: "volA").count == 2)
    }

    @Test("The ranking crowns no document with an empty id")
    func rankingNamesDocuments() async throws {
        let (dir, store) = try makeStore()
        defer { try? FileManager.default.removeItem(at: dir) }
        let top = try await store.topDocumentsByInDegree(limit: 10)
        #expect(top.map { "\($0.volumeId)/\($0.documentId)=\($0.inDegree)" }
                == ["volA/d2=2", "volB/d7=1"])
    }

    @Test("Between the two volumes, all three references count")
    func volumeQueriesCountThem() async throws {
        let (dir, store) = try makeStore()
        defer { try? FileManager.default.removeItem(at: dir) }
        let connections = try await store.volumeLevelConnections()
        #expect(connections.map { "\($0.sourceVolumeId)>\($0.targetVolumeId)=\($0.count)" }
                == ["volA>volB=3"])
        let ego = try await store.volumeEgoGraph(forVolumeId: "volA")
        #expect(ego.outboundEdges.map { "\($0.targetVolumeId)=\($0.count)" } == ["volB=3"])
        let cited = try await store.volumeEgoGraph(forVolumeId: "volB")
        #expect(cited.inboundEdges.map { "\($0.sourceVolumeId)=\($0.count)" } == ["volA=3"])
    }
}

// MARK: - An edition the catalogue leaves out (#2439)

/// Volume Connections draws an edition the catalogue leaves out as the later one it lists (row L190). The catalogue lists the second
/// edition of 1977–1980, volume IX, and not the first (the owner's rule on second editions, #1845), and eight volumes cite the first,
/// twelve times, each as a whole volume: two circles, and both would read "1977–1980, vol. IX".
///
/// Version history:
///   1.0 — 2026-12-29 (row L190): initial implementation
@Suite("A volume's graph counts an edition the catalogue leaves out with the one it lists (#2439)")
@MainActor
struct LeftOutEditionTests {

    private let first = "frus1977-80v09", second = "frus1977-80v09Ed2", other = "frus1977-80v08", citing = "frus1977-80v01"

    /// `other` cites the first edition twice and a document of the second once; `citing` the first once; and the second edition cites
    /// the first once and `other` once.
    private func makeStore(holdingTheFirst: Bool = false) throws -> (dir: URL, store: CrossReferenceStore) {
        let (dir, dbURL, _) = try makeTempStore()
        for volume in [second, other, citing] + (holdingTheFirst ? [first] : []) {
            try insertDocumentCache(dbURL: dbURL, volumeId: volume, documentId: "d1")
        }
        for (source, target, document) in [(other, first, ""), (other, first, ""), (other, second, "d1"), (citing, first, ""), (second, first, ""),
                                           (second, other, "d1")] {
            try insertEdge(dbURL: dbURL, sourceVolumeId: source, sourceDocumentId: "d1", targetVolumeId: target, targetDocumentId: document)
        }
        return (dir, try CrossReferenceStore(databaseURL: dbURL, volumes: crossReferenceTestCatalogue()))
    }

    /// A volume's connections, each way, as `volume=count`.
    private func connections(of volumeId: String, in store: CrossReferenceStore) async throws -> (citing: Set<String>, cited: Set<String>) {
        let ego = try await store.volumeEgoGraph(forVolumeId: volumeId)
        #expect(ego.inboundEdges.allSatisfy { $0.targetVolumeId == volumeId } && ego.outboundEdges.allSatisfy { $0.sourceVolumeId == volumeId })
        return (Set(ego.inboundEdges.map { "\($0.sourceVolumeId)=\($0.count)" }), Set(ego.outboundEdges.map { "\($0.targetVolumeId)=\($0.count)" }))
    }

    @Test("Its references count with the second edition's on both sides, and the second's to the first are its own")
    func countsWithTheSecond() async throws {
        let (dir, store) = try makeStore()
        defer { try? FileManager.default.removeItem(at: dir) }
        let ofSecond = try await connections(of: second, in: store)
        #expect(ofSecond.citing == ["\(other)=3", "\(citing)=1"] && ofSecond.cited == ["\(other)=1"], "\(ofSecond)")
        let ofOther = try await connections(of: other, in: store)
        #expect(ofOther.citing == ["\(second)=1"] && ofOther.cited == ["\(second)=3"], "\(ofOther)")
        #expect(try await connections(of: citing, in: store).cited == ["\(second)=1"])
    }

    @Test("A first edition on this device, from a reader's own file, stays a volume of its own")
    func aFirstEditionHereStaysApart() async throws {
        let (dir, store) = try makeStore(holdingTheFirst: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let ofSecond = try await connections(of: second, in: store)
        #expect(ofSecond.citing == ["\(other)=1"] && ofSecond.cited == ["\(other)=1", "\(first)=1"], "\(ofSecond)")
        #expect(try await connections(of: other, in: store).cited == ["\(first)=2", "\(second)=1"])
        #expect(try await connections(of: first, in: store).citing == ["\(other)=2", "\(citing)=1", "\(second)=1"])
    }

    @Test("The rule reads the catalogue: one edition is left out for a later one, and the two with both stay as they are")
    func theCatalogueLeavesOutOne() throws {
        let ids = Set(try crossReferenceTestCatalogue().map(\.volumeId))
        #expect(CrossReferenceStore.listedEditions(among: ids) == [first: second])
        #expect(ids.filter { $0.hasSuffix("Ed2") }.count == 3)
        // The latest of two it lists, and none where the first is listed.
        #expect(CrossReferenceStore.listedEditions(among: ["aEd2", "aEd3", "b", "bEd2", "Ed2", "cEdition2"]) == ["a": "aEd3"])
    }
}

// MARK: - Graph nodes the device holds no row for (#1799)

/// A graph node the device holds no row for is dated by what the app does hold, and a page is titled.
///
/// The screenshot on #1799 is the Long Telegram, `frus1946v06` d475 of 22 February 1946. Its note 45
/// cites 1943 vol. III, pp. 531–532 and 542–543: two ranges across documents of 19 May to 11 June
/// 1943, which the index leaves on the volume as four pages. The graph drew each as an outbound node
/// with no title and no date, and the timeline parked all four in its Undated column, so its axis ran
/// from the telegram to the last document citing it. The fixture is that note: the four pages, the
/// documents the device's page index puts on them with their dates (read from a full index of build
/// 1776), and one document citing the telegram.
///
/// Version history:
///   1.0 — #1799: initial implementation
@Suite("Graph nodes the device holds no row for are dated, and a page is titled (#1799)")
@MainActor
struct UndatedEndpointTests {

    /// The telegram's volume and 1943 vol. III, from the bundled catalogue.
    private var volumes: [VolumeManifestEntry] {
        get throws {
            let entries = try crossReferenceTestCatalogue().filter { ["frus1946v06", "frus1943v03"].contains($0.volumeId) }
            try #require(entries.count == 2, "the bundled catalogue must hold both fixture volumes")
            return entries
        }
    }

    /// The pages note 45 cites, and the documents on each with their days (`page_ranges` and
    /// `document_dates` of build 1776's index).
    private let pages: [(page: Int, documents: [(id: String, date: String)])] = [
        (531, [("d398", "1943-05-19"), ("d399", "1943-05-23")]),
        (532, [("d399", "1943-05-23"), ("d400", "1943-05-24")]),
        (542, [("d408", "1943-06-09"), ("d409", "1943-06-11")]),
        (543, [("d409", "1943-06-11"), ("d410", "1943-06-11")]),
    ]

    /// A store holding the telegram, the document citing it, and note 45's four page references,
    /// with 1943 vol. III's page index when `withCitedVolume`.
    private func makeStore(withCitedVolume: Bool) throws -> (dir: URL, store: CrossReferenceStore) {
        let (dir, dbURL, _) = try makeTempStore()
        try insertDocumentCache(dbURL: dbURL, volumeId: "frus1946v06", documentId: "d475",
                                documentNumber: "475", header: "The Chargé in the Soviet Union (Kennan) to the Secretary of State")
        try insertDocumentDate(dbURL: dbURL, volumeId: "frus1946v06", documentId: "d475", dateISO: "1946-02-22")
        try insertDocumentCache(dbURL: dbURL, volumeId: "frus1946v06", documentId: "d710", documentNumber: "710")
        try insertDocumentDate(dbURL: dbURL, volumeId: "frus1946v06", documentId: "d710", dateISO: "1946-03-01")
        try insertEdge(dbURL: dbURL, sourceVolumeId: "frus1946v06", sourceDocumentId: "d710",
                       targetVolumeId: nil, targetDocumentId: "d475")
        for (page, _) in pages {
            try insertEdge(dbURL: dbURL, sourceVolumeId: "frus1946v06", sourceDocumentId: "d475",
                           targetVolumeId: "frus1943v03", targetDocumentId: "pg_\(page)",
                           context: "see Foreign Relations, 1943, vol. III, pp. 531–532 and 542–543.")
        }
        if withCitedVolume {
            var db: OpaquePointer?
            try #require(sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK)
            defer { sqlite3_close_v2(db) }
            for (page, documents) in pages {
                for (index, document) in documents.enumerated() {
                    let sql = """
                        INSERT INTO page_ranges (volume_id, document_id, section_id, page_number_type,
                                                 page_number_int, page_number_raw, is_start)
                        VALUES ('frus1943v03', '\(document.id)', '\(document.id)', 'arabic', \(page), '\(page)', \(index))
                        """
                    try #require(sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK,
                                 "fixture: \(String(cString: sqlite3_errmsg(db)))")
                    try insertDocumentDate(dbURL: dbURL, volumeId: "frus1943v03", documentId: document.id,
                                           dateISO: document.date)
                }
            }
        }
        // The whole catalogue, as the app passes it: the bundled edge index adds the telegram's
        // citations from volumes the fixture does not hold, and each is dated by its volume.
        return (dir, try CrossReferenceStore(databaseURL: dbURL, volumes: crossReferenceTestCatalogue()))
    }

    /// The nodes the layout parked as Undated: those with no date to place.
    private func parked(_ nodes: [DisplayNode]) -> [String] {
        let dated = CrossReferenceGraphDisplay.buildDateValues(for: nodes)
        return nodes.map(\.id).filter { dated[$0] == nil }.sorted()
    }

    /// The graph's display nodes and their timeline layout, as the view model builds them.
    private func timeline(of graph: CrossReferenceGraph)
        -> (nodes: [DisplayNode], layout: (positions: [String: GraphPoint], ticks: [TimelineTick], axisY: Double,
                                           axisEndX: Double, hasParkedNodes: Bool)) {
        let centralKey = "frus1946v06/d475"
        let (nodes, edges) = CrossReferenceGraphDisplay.buildDisplayNodesAndEdges(
            graph: graph, centralKey: centralKey, downloadedVolumeIds: ["frus1946v06", "frus1943v03"])
        let layout = CrossReferenceGraphDisplay.timelineLayout(
            nodes: nodes, edges: edges, dateValues: CrossReferenceGraphDisplay.buildDateValues(for: nodes),
            centralKey: centralKey, canvasWidth: 800, canvasHeight: 600)
        return (nodes, layout)
    }

    @Test("With 1943 vol. III on the device, each page is dated by its documents, titled, and placed on the axis before the telegram")
    func pagesOnTheDeviceAreDatedByTheirDocuments() async throws {
        let (dir, store) = try makeStore(withCitedVolume: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let graph = try await store.graph(forDocumentId: "d475", volumeId: "frus1946v06",
                                          downloadedVolumeIds: ["frus1946v06", "frus1943v03"])
        for (page, documents) in pages {
            let node = try #require(graph.nodeMetadata["frus1943v03/pg_\(page)"])
            #expect(node.header == "1943, vol. III, p. \(page)")
            #expect(node.citedPage == page)
            #expect(node.dating == .pageIndex)
            #expect(node.dateISO == documents.map(\.date).min())
            let last = documents.map(\.date).max()
            #expect(node.dateISOMax == (last == node.dateISO ? nil : last))
        }
        let (nodes, layout) = timeline(of: graph)
        #expect(!layout.hasParkedNodes, "these park as Undated: \(parked(nodes))")
        #expect(layout.positions.count == nodes.count, "the timeline placed \(layout.positions.count) of \(nodes.count) nodes")
        let central = try #require(layout.positions["frus1946v06/d475"]?.x)
        for (page, _) in pages {
            let x = try #require(layout.positions["frus1943v03/pg_\(page)"]?.x)
            #expect(x < central, "p. \(page) of 1943 must sit left of the telegram of 1946")
        }
    }

    @Test("With 1943 vol. III off the device, each page is dated by its volume's span, 30 May 1942 to 24 March 1944")
    func pagesOffTheDeviceAreDatedByTheirVolume() async throws {
        let (dir, store) = try makeStore(withCitedVolume: false)
        defer { try? FileManager.default.removeItem(at: dir) }
        let graph = try await store.graph(forDocumentId: "d475", volumeId: "frus1946v06",
                                          downloadedVolumeIds: ["frus1946v06"])
        for (page, _) in pages {
            let node = try #require(graph.nodeMetadata["frus1943v03/pg_\(page)"])
            #expect(node.header == "1943, vol. III, p. \(page)")
            // The bundled map lists none of the four: each is an end of a range across documents.
            #expect(node.dating == .volume)
            #expect(node.dateISO == "1942-05-30")
            #expect(node.dateISOMax == "1944-03-24")
        }
        let (nodes, layout) = timeline(of: graph)
        #expect(!layout.hasParkedNodes, "these park as Undated: \(parked(nodes))")
        #expect(layout.positions.count == nodes.count, "the timeline placed \(layout.positions.count) of \(nodes.count) nodes")
    }

    #if !SWIFT_PACKAGE // `makeEntry(for:)`, the entry a node opens, is the app's view model's
    @Test("A page node opens nothing: its id names a page, not a document")
    func pageNodeHasNoEntry() async throws {
        let (dir, store) = try makeStore(withCitedVolume: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let vm = CrossReferenceGraphViewModel(centralDocumentId: "d475", centralVolumeId: "frus1946v06",
                                              downloadedVolumeIds: ["frus1946v06", "frus1943v03"])
        vm.graph = try await store.graph(forDocumentId: "d475", volumeId: "frus1946v06",
                                         downloadedVolumeIds: ["frus1946v06", "frus1943v03"])
        #expect(vm.makeEntry(for: "frus1943v03/pg_531") == nil)
        #expect(vm.makeEntry(for: "frus1946v06/d710") != nil)
    }
    #endif

    @Test("The page map dates a page by its documents' days and a document by its own; with neither, the volume")
    func pageMapAndVolumeFallbacks() throws {
        let map = try CitedPageMap(
            schemaVersion: 1, generated: "2026-10-26", indexVersion: 71, volumes: ["frus1943v03"],
            documents: [["d1", "d2", "d3"]], pages: [[[10, 0, 0, 1]]],
            facts: [[.init(document: 0, printedNumber: "1", day: "1943-01-02"),
                     .init(document: 1, printedNumber: "2", day: "1943-01-05")]])
        let volume = try #require(try volumes.first { $0.volumeId == "frus1943v03" })

        let page = CrossReferenceStore.undatedEndpoint(volumeId: "frus1943v03", documentId: "pg_10",
                                                       pageSpan: nil, map: map, volume: volume)
        #expect(page.dating == .pageMap && page.dateISO == "1943-01-02" && page.dateISOMax == "1943-01-05")
        #expect(page.header == "1943, vol. III, p. 10")

        // The device's page index is nearer than the map, and wins over it.
        let indexed = CrossReferenceStore.undatedEndpoint(volumeId: "frus1943v03", documentId: "pg_10",
                                                          pageSpan: "1943-02-01"..."1943-02-01", map: map, volume: volume)
        #expect(indexed.dating == .pageIndex && indexed.dateISO == "1943-02-01" && indexed.dateISOMax == nil)

        let document = CrossReferenceStore.undatedEndpoint(volumeId: "frus1943v03", documentId: "d2",
                                                           pageSpan: nil, map: map, volume: volume)
        #expect(document.dating == .pageMap && document.dateISO == "1943-01-05" && document.dateISOMax == nil)
        #expect(document.header == nil && document.citedPage == nil)

        let unlisted = CrossReferenceStore.undatedEndpoint(volumeId: "frus1943v03", documentId: "d3",
                                                           pageSpan: nil, map: map, volume: volume)
        #expect(unlisted.dating == .volume && unlisted.dateISO == "1942-05-30" && unlisted.dateISOMax == "1944-03-24")

        // Outside the catalogue nothing dates it, and it stays undated.
        let sideloaded = CrossReferenceStore.undatedEndpoint(volumeId: "sideloaded", documentId: "pg_4",
                                                             pageSpan: nil, map: map, volume: nil)
        #expect(sideloaded.dating == nil && sideloaded.dateISO == nil)
        #expect(sideloaded.header == "sideloaded, p. 4")
    }

    /// It went by its id in the list, in a panel and in what VoiceOver says: "FRUS, 1917, pg_IX".
    @Test("A page of the front matter is titled by the numeral its volume prints on it, as any other page by its number (L209)")
    func romanPageTitles() throws {
        let volume = try #require(try volumes.first { $0.volumeId == "frus1943v03" })
        func node(_ id: String) -> CrossReferenceNodeMetadata {
            CrossReferenceStore.undatedEndpoint(volumeId: "frus1943v03", documentId: id, pageSpan: nil, map: nil, volume: volume)
        }
        let preface = node("pg_IX")
        #expect(preface.header == "1943, vol. III, p. IX")
        #expect(preface.citedPage == nil && preface.dating == .volume, "no page index and no page map has such a page")
        #expect(node("pg_xiii").header == "1943, vol. III, p. XIII", "a few volumes write the id in small letters")
        for id in ["pg_fm12", "pg-seq-299-chart-1", "pg_313a", "pg_", "d4"] { #expect(node(id).header == nil, "\(id) names no page") }

        let drawn = DisplayNode(id: "frus1943v03/pg_IX", kind: .inbound, metadata: preface, isDownloaded: false, volumeName: "FRUS, 1943, vol. III")
        #expect(drawn.isPageNode && drawn.title == "1943, vol. III, p. IX")
        #expect(drawn.accessibilityLabel == "Inbound: 1943, vol. III, p. IX")
    }

    @Test("A page is cited as a footnote cites it, and a volume a citation's form would blur reads as its tag")
    func pageTitles() throws {
        let catalogue = Dictionary(uniqueKeysWithValues: try crossReferenceTestCatalogue().map { ($0.volumeId, $0.subseries) })
        let expected = [
            "frus1943v03": "1943, vol. III",
            "frus1952-54v02p1": "1952–54, vol. II, pt. 1",
            "frus1969-76ve05p1": "1969–76, vol. E–5, pt. 1",
            "frus1864p1": "1864, pt. 1",
            "frus1919Parisv01": "1919 Paris v1",
            "frus1961-63v10-12mSupp": "1961-63 v10–12 fiche",
        ]
        for (volumeId, citation) in expected {
            let subseries = try #require(catalogue[volumeId], "\(volumeId) is not bundled")
            #expect(CrossReferenceStore.volumeCitation(volumeId: volumeId, subseries: subseries) == citation)
        }
        #expect(CrossReferenceStore.pageTitle(volumeId: "frus1943v03", subseries: "1943", page: 531)
                == "1943, vol. III, p. 531")
        #expect(CrossReferenceStore.citedPage(in: "pg_531") == 531)
        for notAPage in ["d531", "pg_III", "pg_fm12", "pg_", "pg_5a"] {
            #expect(CrossReferenceStore.citedPage(in: notAPage) == nil, "\(notAPage)")
        }
    }

    /// At its span's start, a node dated by its volume sat at the volume's first day: the Mac check
    /// copy drew the Long Telegram's two citers from volumes it lacked in 1945, months before the
    /// telegram they cite. The middle is the nearest the app can say.
    @Test("A node dated by a span sits at its middle; a document the index dates, at its date")
    func spanNodesSitAtTheirMiddle() throws {
        let calendar = Calendar(identifier: .gregorian)
        func t(_ iso: String) throws -> TimeInterval {
            try #require(CrossReferenceGraphDisplay.date(fromISO: iso, calendar: calendar)).timeIntervalSinceReferenceDate
        }
        let spanned = DisplayNode(id: "volume", kind: .inbound,
                                  metadata: CrossReferenceNodeMetadata(documentId: "d591", volumeId: "v", documentNumber: nil,
                                                                       header: nil, dateline: nil, dateISO: "1945-06-01",
                                                                       dateISOMax: "1946-12-31", dating: .volume),
                                  isDownloaded: false)
        let indexed = DisplayNode(id: "indexed", kind: .inbound,
                                  metadata: CrossReferenceNodeMetadata(documentId: "d710", volumeId: "v", documentNumber: "710",
                                                                       header: "Kennan", dateline: nil, dateISO: "1946-03-01"),
                                  isDownloaded: true)
        let values = CrossReferenceGraphDisplay.buildDateValues(for: [spanned, indexed])
        #expect(values["volume"] == (try t("1945-06-01") + t("1946-12-31")) / 2)
        #expect(values["indexed"] == (try t("1946-03-01")))
    }

    @Test("A span is labelled at its precision: a page's documents by the day, a volume's span by the year")
    func spanLabels() {
        func node(_ id: String, _ start: String, _ end: String?, _ dating: CrossReferenceNodeMetadata.Dating) -> DisplayNode {
            DisplayNode(id: id, kind: .outbound,
                        metadata: CrossReferenceNodeMetadata(documentId: id, volumeId: "v", documentNumber: nil,
                                                             header: nil, dateline: nil, dateISO: start,
                                                             dateISOMax: end, dating: dating),
                        isDownloaded: false)
        }
        let labels = CrossReferenceGraphDisplay.buildDateLabels(for: [
            node("page", "1943-05-19", "1943-05-23", .pageIndex),
            node("volume", "1942-05-30", "1944-03-24", .volume),
            node("day", "1943-06-11", nil, .pageMap),
        ])
        let page = labels["page"] ?? "", volume = labels["volume"] ?? "", day = labels["day"] ?? ""
        #expect(page.contains("19") && page.contains("23") && page.contains("1943"), "\(page)")
        #expect(volume.contains("1942") && volume.contains("1944") && !volume.contains("30"), "\(volume)")
        #expect(day.contains("11") && day.contains("1943") && !day.contains("–"), "\(day)")
    }
}

// MARK: - A step that fails (#2083)

/// A read whose step fails is reported, and not handed back short (#2083).
///
/// The store's reads stepped `while sqlite3_step(stmt) == SQLITE_ROW`, so a step that failed ended a
/// read as its last row would, and the read returned what it had so far with no error: a database
/// locked for longer than the store's five-second wait read as no rows, and a page that could not be
/// read partway through a scan as the rows before it. Each fixture is a database of its own, in
/// rollback-journal mode so that a second connection can lock the store out, with `document_cache`
/// holding the columns the two reads select.
///
/// Version history:
///   1.0 — 2026-12-05 (#2083, L114): initial implementation
@Suite("A read whose step fails throws, and returns nothing short (#2083)")
struct CrossReferenceStoreFailedStepTests {

    /// `rows` documents of volume `v`, each with a user tag and `padding` bytes besides, in a file of
    /// 4,096-byte pages with no index, so every page after the first two is a leaf of the table.
    private func makeDatabase(rows: Int, padding: Int) throws -> (dir: URL, url: URL) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSCrossRefStep-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("step.sqlite")
        var db: OpaquePointer?
        try #require(sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE, nil) == SQLITE_OK)
        defer { sqlite3_close_v2(db) }
        var sql = """
            PRAGMA page_size = 4096;
            PRAGMA journal_mode = DELETE;
            CREATE TABLE document_cache (volume_id TEXT NOT NULL, document_id TEXT NOT NULL,
                                         header TEXT NOT NULL, user_tag_ids TEXT, padding TEXT);
            BEGIN;

            """
        let pad = String(repeating: "x", count: padding)
        for i in 0..<rows {
            sql += "INSERT INTO document_cache VALUES ('v', 'd\(i)', 'Document \(i)', '\(UUID().uuidString)', '\(pad)');\n"
        }
        sql += "COMMIT;"
        try #require(sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK, "fixture: \(String(cString: sqlite3_errmsg(db)))")
        return (dir, url)
    }

    /// The rows a plain scan of `document_cache` reads, and the code of the step that ended it.
    private func scan(_ url: URL) throws -> (rows: Int, end: Int32) {
        var db: OpaquePointer?
        try #require(sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK)
        defer { sqlite3_close_v2(db) }
        var stmt: OpaquePointer?
        try #require(sqlite3_prepare_v2(db, "SELECT rowid FROM document_cache", -1, &stmt, nil) == SQLITE_OK)
        defer { sqlite3_finalize(stmt) }
        var rows = 0
        var rc = sqlite3_step(stmt)
        while rc == SQLITE_ROW {
            rows += 1
            rc = sqlite3_step(stmt)
        }
        return (rows, rc)
    }

    @Test("A page that cannot be read partway through a scan is an error, not the rows read before it")
    func unreadablePageIsAnError() async throws {
        let total = 120
        // About three rows to a page: forty-odd leaves.
        let (dir, url) = try makeDatabase(rows: total, padding: 1_200)
        defer { try? FileManager.default.removeItem(at: dir) }
        let whole = try scan(url)
        try #require(whole.rows == total && whole.end == SQLITE_DONE, "the fixture reads whole: \(whole)")

        // Zero the page in the middle of the file, a leaf, with no lock and no reader open.
        let pageCount = try Data(contentsOf: url).count / 4_096
        let page = pageCount / 2 + 1
        let handle = try FileHandle(forWritingTo: url)
        try handle.seek(toOffset: UInt64((page - 1) * 4_096))
        try handle.write(contentsOf: Data(count: 4_096))
        try handle.close()
        let broken = try scan(url)
        try #require(broken.rows > 0 && broken.rows < total && broken.end == SQLITE_CORRUPT,
                     "SQLite alone reads some rows of page \(page) of \(pageCount), then fails: \(broken)")

        let store = try CrossReferenceStore(databaseURL: url, volumes: [], resolvedEdgeIndex: nil, citedPageMap: nil)
        do {
            let tagged = try await store.documentsWithUserTags()
            Issue.record("a scan that failed at page \(page) came back with \(tagged.count) of \(total) rows and no error")
        } catch let CrossReferenceError.queryFailed(message) {
            #expect(message.contains("malformed"), "the error is SQLite's own: \(message)")
        }
    }

    @Test("A database locked for longer than the store waits is an error, not an empty read")
    func lockedDatabaseIsAnError() async throws {
        let (dir, url) = try makeDatabase(rows: 3, padding: 0)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = try CrossReferenceStore(databaseURL: url, volumes: [], resolvedEdgeIndex: nil, citedPageMap: nil)
        let keys = (0..<3).map { (volumeId: "v", documentId: "d\($0)") }
        let unlocked = try await store.documentHeaders(for: keys)
        #expect(unlocked.count == 3, "the fixture reads whole before the lock: \(unlocked)")

        // A second connection holds the file exclusively, so the store's next step waits its five
        // seconds and is refused.
        var writer: OpaquePointer?
        try #require(sqlite3_open_v2(url.path, &writer, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK)
        defer { sqlite3_close_v2(writer) }
        try #require(sqlite3_exec(writer, "BEGIN EXCLUSIVE", nil, nil, nil) == SQLITE_OK)
        defer { sqlite3_exec(writer, "ROLLBACK", nil, nil, nil) }
        do {
            let headers = try await store.documentHeaders(for: keys)
            Issue.record("a read locked out for the store's five seconds came back with \(headers.count) of 3 headers and no error")
        } catch let CrossReferenceError.queryFailed(message) {
            #expect(message.contains("locked"), "the error is SQLite's own: \(message)")
        }
    }

    @Test("Every read in the store steps through the one call that reports a failed step")
    func everyReadStepsThroughOneCall() throws {
        let file = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSCoreKit/CrossReference/CrossReferenceStore.swift")
        let code = try String(contentsOf: file, encoding: .utf8)
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map { line in line.range(of: "//").map { String(line[..<$0.lowerBound]) } ?? String(line) }
        let calls = code.indices.filter { code[$0].contains("sqlite3_step(") }.map { $0 + 1 }
        #expect(calls.count == 1, "one call steps a statement, the one that reports a failed step; SQLite's own is called at lines \(calls)")
    }
}
