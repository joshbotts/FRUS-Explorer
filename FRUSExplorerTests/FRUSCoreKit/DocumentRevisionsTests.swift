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
#if canImport(FTS5Store)
import FTS5Store
#endif
#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

// MARK: - DocumentRevisionsTests

/// The `document_revisions` table (Volume-Update-Annotation-Integrity design, P1).
///
/// Every case here indexes a volume through the real `IndexingPipeline.indexVolume`, rewrites the
/// same TEI file, indexes it again, and reads the table back through the pipeline's own
/// `documentRevisions(forVolumeId:)`. Nothing is mocked: the parse, the hashes, the store pass and
/// the SQL `CASE` upsert are the shipped code, because the claim under test — *this document
/// changed, and here is whether your offsets moved* — is one a reader will act on.
///
/// The two hashes are the design's §3: `contentHash` moves for any visible change, footnotes and
/// source notes included; `bodyHash` is `renderingVersion`, the highlight coordinate space, and
/// moves only when offsets can have. The test that pins the second against an independently
/// computed `renderingVersion` is the one that makes "your highlights moved" a true sentence.
///
/// Version history:
///   1.0 — R-5 P1: initial implementation
///   1.1 — Session 2026-11-08 (FRUS Explorer Light, S21a): moved to `FRUSCoreKit/`, so the package
///          runs it too, since what it tests is the kit's indexer. Two pieces stay Xcode's: the test of
///          `updateSummary(_:)`, which takes the app's `GeneratedSummary`, and one assertion about the
///          app's `DocumentChangeBanner`, inside a test the package runs
///   1.2 — 2026-11-17 (#1909): the file also holds `IndexedVolumeFileTests`, the record of the file
///          each volume was indexed from, the per-volume half of what an index records about its TEI
///   1.3 — 2026-12-22 (L173): and `DamagedIndexTests`, what a wipe keeps of an index that is damaged inside
///   1.4 — 2026-12-22 (L173, the owner's answer 830): and `IndexVacuumTests`, what an index takes up once it is made smaller
///   1.5 — 2026-12-28 (L186, #2356): and `UpdateAdditionsTests`, the documents an update adds to a volume, with
///          `ReplacedFileTests`, a volume whose file was replaced with nothing there to index it
@Suite("Document revisions — the change set recorded at index time")
struct DocumentRevisionsTests {

    // MARK: - Fixture

    struct Doc {
        var id: String
        var head: String
        var body: String
        var footnote: String? = nil
        var sourceNote: String? = nil
        /// The document's number, its `@n`; `nil` writes none.
        var number: String? = nil
    }

    /// A temp corpus + a live pipeline, so one test can index, rewrite, and re-index.
    final class Harness {
        let dir: URL
        let volumesDir: URL
        let pipeline: IndexingPipeline
        init() throws {
            dir = FileManager.default.temporaryDirectory
                .appendingPathComponent("document-revisions-\(UUID().uuidString)", isDirectory: true)
            volumesDir = dir.appendingPathComponent("volumes")
            try FileManager.default.createDirectory(at: volumesDir, withIntermediateDirectories: true)
            let dbURL = dir.appendingPathComponent("test.sqlite")
            let store = try FTS5Store(databaseURL: dbURL)
            pipeline = try IndexingPipeline(fts5Store: store, databaseURL: dbURL,
                                            volumesDirectory: volumesDir, concurrencyLimit: 2)
        }
        deinit { try? FileManager.default.removeItem(at: dir) }

        /// A raw read of one `document_cache` column, for pinning what the pipeline wrote.
        func cacheColumn(_ column: String, _ volumeId: String, _ documentId: String) -> String? {
            var db: OpaquePointer?
            guard sqlite3_open(dir.appendingPathComponent("test.sqlite").path, &db) == SQLITE_OK else { return nil }
            defer { sqlite3_close(db) }
            var stmt: OpaquePointer?
            let sql = "SELECT \(column) FROM document_cache WHERE volume_id = ? AND document_id = ?"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return nil }
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_text(stmt, 1, volumeId, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
            sqlite3_bind_text(stmt, 2, documentId, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
            guard sqlite3_step(stmt) == SQLITE_ROW, let c = sqlite3_column_text(stmt, 0) else { return nil }
            return String(cString: c)
        }

        /// A raw read of one `document_revisions` column, for pinning the migration itself —
        /// `DocumentRevision` does not surface `index_version` and should not.
        func revisionColumn(_ column: String, _ volumeId: String, _ documentId: String) -> String? {
            var db: OpaquePointer?
            guard sqlite3_open(dir.appendingPathComponent("test.sqlite").path, &db) == SQLITE_OK
            else { return nil }
            defer { sqlite3_close(db) }
            var stmt: OpaquePointer?
            let sql = "SELECT \(column) FROM document_revisions WHERE volume_id = ? AND document_id = ?"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return nil }
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_text(stmt, 1, volumeId, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
            sqlite3_bind_text(stmt, 2, documentId, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
            guard sqlite3_step(stmt) == SQLITE_ROW, let c = sqlite3_column_text(stmt, 0) else { return nil }
            return String(cString: c)
        }

        /// Runs one raw statement against the database — to plant a fixture the pipeline would never
        /// write. Returns SQLite's result code, so a test can assert the plant itself took (the
        /// first version swallowed a NOT NULL violation and then "failed" on the read).
        @discardableResult
        func raw(_ sql: String) -> Int32 {
            var db: OpaquePointer?
            guard sqlite3_open(dir.appendingPathComponent("test.sqlite").path, &db) == SQLITE_OK else { return -1 }
            defer { sqlite3_close(db) }
            return sqlite3_exec(db, sql, nil, nil, nil)
        }

        /// A second pipeline on the same database — what a relaunch does, `setupDatabase` included.
        func reopen() throws -> IndexingPipeline {
            let dbURL = dir.appendingPathComponent("test.sqlite")
            let store = try FTS5Store(databaseURL: dbURL)
            return try IndexingPipeline(fts5Store: store, databaseURL: dbURL,
                                        volumesDirectory: volumesDir, concurrencyLimit: 2)
        }

        func write(_ volumeId: String, _ docs: [Doc]) throws {
            let divs = docs.map { d in
                let note = d.sourceNote.map { "<note type=\"source\">\($0)</note>" } ?? ""
                let fn = d.footnote.map { "<note xml:id=\"\(d.id)fn1\" type=\"footnote\">\($0)</note>" } ?? ""
                let number = d.number.map { " n=\"\($0)\"" } ?? ""
                return """
                <div type="document" xml:id="\(d.id)"\(number)><head>\(d.head)</head>
                \(note)
                <p>\(d.body)\(fn)</p></div>
                """
            }.joined(separator: "\n")
            let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt>
              <publicationStmt><date>2003</date></publicationStmt>
              <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
              <text><body><div type="compilation" xml:id="comp1">
            \(divs)
              </div></body></text>
            </TEI>
            """
            try Data(xml.utf8).write(to: volumesDir.appendingPathComponent("\(volumeId).xml"))
        }

        /// Index (or re-index) and read the table back, keyed by document id.
        func index(_ volumeId: String) async throws -> [String: IndexingPipeline.DocumentRevision] {
            try await pipeline.indexVolume(volumeId)
            let rows = try await pipeline.documentRevisions(forVolumeId: volumeId)
            return Dictionary(uniqueKeysWithValues: rows.map { ($0.documentId, $0) })
        }

        /// `renderingVersion` computed the way `DocumentView` computes it, from the file on disk.
        func independentBodyHash(_ volumeId: String, _ documentId: String) async throws -> String {
            let url = volumesDir.appendingPathComponent("\(volumeId).xml")
            let ast = try #require(try await FRUSDocumentParser().parse(volumeURL: url)
                .first { $0.documentId == documentId })
            var converter = ASTToRenderNodeConverter()
            return ASTToRenderNodeConverter.renderingVersion(for: converter.convert(ast))
        }
    }

    private let vol = "frus1958-60v01"
    private var base: [Doc] {
        [Doc(id: "d1", head: "Memorandum of Conversation", body: "The Ambassador called at noon.",
             footnote: "See Document 4.", sourceNote: "Department of State, Central Files, 611.51/1-1558."),
         Doc(id: "d2", head: "Telegram From the Embassy", body: "Nothing to report from Paris."),
         Doc(id: "d3", head: "Editorial Note", body: "The conference adjourned without result.")]
    }

    // MARK: - First index

    /// A document cannot have changed before the reader had it.
    @Test("The first index writes hashes and stamps no change")
    func firstIndexStampsNothing() async throws {
        let h = try Harness()
        try h.write(vol, base)
        let rows = try await h.index(vol)
        #expect(rows.count == 3)
        for (id, row) in rows {
            #expect(row.changedAt == nil, "\(id) was stamped on first index")
            #expect(row.changeKind == nil, "\(id) has a kind on first index")
            #expect(row.contentHash.count == 64, "\(id) content hash is not SHA-256 hex")
            #expect(row.bodyHash.count == 16, "\(id) body hash is not a renderingVersion")
        }
    }

    /// **The hash highlights carry.** `body_hash` must be the exact `renderingVersion` a highlight
    /// on this document would store, or "your offsets moved" is wrong in both directions.
    @Test("body_hash IS renderingVersion, computed independently")
    func bodyHashIsRenderingVersion() async throws {
        let h = try Harness()
        try h.write(vol, base)
        let rows = try await h.index(vol)
        for id in ["d1", "d2", "d3"] {
            let expected = try await h.independentBodyHash(vol, id)
            #expect(rows[id]?.bodyHash == expected, "\(id): \(rows[id]?.bodyHash ?? "nil") vs \(expected)")
        }
    }

    // MARK: - Re-index

    /// Nothing changed, nothing recorded — a re-index that moved no characters leaves no trace,
    /// which is what lets a reader's disposition survive the next update.
    @Test("An identical re-index changes no row")
    func identicalReindexIsSilent() async throws {
        let h = try Harness()
        try h.write(vol, base)
        let first = try await h.index(vol)
        try h.write(vol, base)
        let second = try await h.index(vol)
        #expect(second == first)
        #expect(second.values.allSatisfy { $0.changedAt == nil })
    }

    /// **The §3 case.** A footnote correction moves the content hash and not the body hash: the
    /// document changed, the offsets did not, and the kind says which.
    @Test("A footnote-only change is 'apparatus': content moves, body does not")
    func footnoteChangeIsApparatus() async throws {
        let h = try Harness()
        try h.write(vol, base)
        let first = try await h.index(vol)
        var edited = base
        edited[0].footnote = "See Document 5, not 4."
        try h.write(vol, edited)
        let second = try await h.index(vol)
        let d1 = try #require(second["d1"])
        #expect(d1.contentHash != first["d1"]?.contentHash, "a footnote change must move content_hash")
        #expect(d1.bodyHash == first["d1"]?.bodyHash, "a footnote change must NOT move body_hash")
        #expect(d1.changeKind == "apparatus")
        #expect(d1.changedAt != nil)
        // The untouched neighbours are untouched.
        #expect(second["d2"] == first["d2"])
        #expect(second["d3"] == first["d3"])
    }

    /// A source-note correction is the other apparatus case, and the one an archive visit is
    /// built on.
    @Test("A source-note change is 'apparatus'")
    func sourceNoteChangeIsApparatus() async throws {
        let h = try Harness()
        try h.write(vol, base)
        let first = try await h.index(vol)
        var edited = base
        edited[0].sourceNote = "Department of State, Central Files, 611.51/1-1658."
        try h.write(vol, edited)
        let second = try await h.index(vol)
        #expect(second["d1"]?.changeKind == "apparatus")
        #expect(second["d1"]?.bodyHash == first["d1"]?.bodyHash)
    }

    /// A body edit moves both hashes, is 'body', and the new body hash is again the exact
    /// `renderingVersion` — so the amber highlight and this row agree.
    @Test("A body change is 'body', and the new body_hash is still renderingVersion")
    func bodyChangeIsBody() async throws {
        let h = try Harness()
        try h.write(vol, base)
        let first = try await h.index(vol)
        var edited = base
        edited[1].body = "Nothing to report from Paris, except the rain."
        try h.write(vol, edited)
        let second = try await h.index(vol)
        let d2 = try #require(second["d2"])
        #expect(d2.changeKind == "body")
        #expect(d2.bodyHash != first["d2"]?.bodyHash)
        #expect(d2.contentHash != first["d2"]?.contentHash)
        #expect(d2.bodyHash == (try await h.independentBodyHash(vol, "d2")))
    }

    /// **§4's last row: whitespace moves no characters and must not warn.** Extra spaces and a
    /// line break inside the body are folded by the stored text's normalisation and by the
    /// render conversion alike.

    /// **R-5 §8.2 Q-9 — a volume removed and re-downloaded across a parse change is rebaselined,
    /// not stamped.**
    ///
    /// `.rebaseline` is passed from exactly one site, `indexAllVolumes`, so a SINGLE-volume
    /// re-download always took the `.stamp` path. If the parse version had moved while the volume
    /// was off the device, every document in it came back as "changed by an update" — hashes
    /// computed by a different parser, compared against hashes the old one wrote.
    ///
    /// The fixture plants a stale `index_version` rather than editing the document, because that
    /// is the whole claim: the CONTENT is what a different parser produced, and only the version
    /// column can tell that apart from an editorial correction.
    @Test("A row written by a different parse version is rebaselined, not stamped as changed")
    func staleIndexVersionRebaselines() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)

        // The row now carries the current version. Age it, and change the text underneath it —
        // exactly the state a re-download after a parse bump produces.
        #expect(h.raw("UPDATE document_revisions SET index_version = -1") == SQLITE_OK)
        var edited = base
        edited[1].body = "Nothing to report from Paris, except the rain."
        try h.write(vol, edited)
        let second = try await h.index(vol)

        let d2 = try #require(second["d2"])
        #expect(d2.changeKind == nil, """
            A parse-version change must rebaseline: the hashes are overwritten and nothing is \
            stamped. Got changeKind=\(d2.changeKind ?? "nil").
            """)
        #expect(d2.changedAt == nil)
        // And the rebaseline really did take the new hashes, or the next index would stamp it.
        #expect(d2.bodyHash == (try await h.independentBodyHash(vol, "d2")))
    }

    /// The guard is on the VERSION, not on any change: a normal edit at the current version still
    /// stamps. Without this the test above passes against a writer that never stamps at all.
    @Test("At an unchanged parse version a body change still stamps")
    func currentVersionStillStamps() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        var edited = base
        edited[1].body = "Nothing to report from Paris, except the rain."
        try h.write(vol, edited)
        let second = try await h.index(vol)
        #expect(try #require(second["d2"]).changeKind == "body")
    }

    @Test("A whitespace-only change is not a change")
    func whitespaceIsNotAChange() async throws {
        let h = try Harness()
        try h.write(vol, base)
        let first = try await h.index(vol)
        var edited = base
        edited[2].body = "The conference   adjourned\n   without result."
        try h.write(vol, edited)
        let second = try await h.index(vol)
        #expect(second["d3"] == first["d3"], "whitespace re-serialisation was flagged as a change")
    }

    // MARK: - Vanished

    /// **The worst case, recorded before the delete.** A document the new TEI no longer contains
    /// keeps its row, stamped 'vanished' — the only record that it ever existed on this device,
    /// and the anchor every annotation on it now lacks.
    @Test("A removed document's row survives as 'vanished'")
    func removedDocumentIsVanished() async throws {
        let h = try Harness()
        try h.write(vol, base)
        let first = try await h.index(vol)
        try h.write(vol, Array(base.dropLast()))        // d3 is gone
        let second = try await h.index(vol)
        let d3 = try #require(second["d3"], "the vanished document's row was deleted with its cache row")
        #expect(d3.changeKind == "vanished")
        #expect(d3.changedAt != nil)
        #expect(d3.contentHash == first["d3"]?.contentHash, "the last-known hashes are kept")
        #expect(second["d1"] == first["d1"])
        #expect(second["d2"] == first["d2"])
    }

    /// A document that vanishes and then returns under the same id is a change again, not a
    /// silent restoration: the update put it in the volume, so it's one of those the update added
    /// (L186). It was `'apparatus'`, which says that its footnotes changed.
    @Test("A vanished document that reappears is stamped again, as one the update added")
    func reappearingDocumentIsRestamped() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        try h.write(vol, Array(base.dropLast()))
        let gone = try await h.index(vol)
        #expect(gone["d3"]?.changeKind == "vanished")
        try h.write(vol, base)                           // d3 is back, identical
        let back = try await h.index(vol)
        let d3 = try #require(back["d3"])
        #expect(d3.changeKind == "added", "a document that is back is one the update put there")
        #expect(d3.changedAt != nil, "its return is itself a change the reader should see")
        #expect(d3.reviewedAt == nil)
        #expect(d3.recordsAddition && !d3.recordsRemoval)
    }


    /// **Presence is a fact, not a hash comparison, so the version guard must not suppress it.**
    ///
    /// A first cut of the Q-9 guard sat above the `'vanished'` clause in all three CASE
    /// expressions, so a document that came back under a different parse version stayed marked
    /// vanished — the reader told a document was missing while looking at it.
    @Test("A vanished document that returns under a different parse version is still un-vanished")
    func reappearingUnderANewVersionIsNotVanished() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        try h.write(vol, Array(base.dropLast()))
        #expect(try await h.index(vol)["d3"]?.changeKind == "vanished")

        // The parse version moves while d3 is away — the re-download case, on a vanished row.
        #expect(h.raw("UPDATE document_revisions SET index_version = -1") == SQLITE_OK)
        try h.write(vol, base)
        let back = try await h.index(vol)

        let d3 = try #require(back["d3"])
        #expect(d3.changeKind == "added", """
            A returning document is present whatever parser last wrote its row. Got \
            \(d3.changeKind ?? "nil").
            """)
        #expect(d3.changedAt != nil, "its return is itself a change the reader should see")
        #expect(d3.reviewedAt == nil)
    }

    /// The migration and its backfill, which the fresh-database harness would otherwise never
    /// exercise — every test above starts from a `CREATE TABLE` that already has the column.
    ///
    /// Without the backfill every pre-migration row reads as a version mismatch, so the first
    /// re-index of every volume on every existing install would rebaseline and swallow whatever
    /// the editors had actually changed.
    @Test("The migration backfills existing rows to the current version, so nothing rebaselines once")
    func migrationBackfillsExistingRows() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)

        // The state a pre-migration database is in the instant the column is added.
        #expect(h.raw("UPDATE document_revisions SET index_version = NULL") == SQLITE_OK)
        #expect(h.revisionColumn("index_version", vol, "d2") == nil)

        // A relaunch runs setupDatabase, hence the migration and its backfill.
        _ = try h.reopen()
        #expect(h.revisionColumn("index_version", vol, "d2")
                == String(IndexingPipeline.currentDateIndexVersion), """
            A NULL row must be claimed for the CURRENT version, or the next stamp reads it as a \
            mismatch and rebaselines a change the reader should have seen.
            """)

        // And with the row backfilled, an ordinary edit still stamps.
        var edited = base
        edited[1].body = "Nothing to report from Paris, except the rain."
        try h.write(vol, edited)
        #expect(try await h.index(vol)["d2"]?.changeKind == "body")
    }

    // MARK: - The P2 read APIs

    /// `unreviewedDocumentRevisions()` is what the Research filter and the hub summary read: every
    /// stamped, unreviewed row across ALL volumes, each carrying its volume id. Two volumes are
    /// indexed and one document in each is changed differently, so the set has to hold both ids.
    @Test("unreviewedDocumentRevisions lists stamped rows across volumes, with their volume ids")
    func unreviewedAcrossVolumes() async throws {
        let h = try Harness()
        let vol2 = "frus1958-60v02"
        try h.write(vol, base)
        try h.write(vol2, base)
        _ = try await h.index(vol)
        _ = try await h.index(vol2)
        // Nothing has changed yet: the first index stamps nothing.
        #expect(try await h.pipeline.unreviewedDocumentRevisions().isEmpty)

        var edited = base
        edited[1].body = "Nothing to report from Paris, except the rain."
        try h.write(vol, edited)
        _ = try await h.index(vol)
        var edited2 = base
        edited2[0].footnote = "See Document 5."
        try h.write(vol2, edited2)
        _ = try await h.index(vol2)

        let rows = try await h.pipeline.unreviewedDocumentRevisions()
        let keyed = Set(rows.map { "\($0.volumeId)/\($0.documentId):\($0.changeKind ?? "nil")" })
        #expect(keyed == ["\(vol)/d2:body", "\(vol2)/d1:apparatus"])
        #expect(rows.allSatisfy { $0.changedAt != nil && $0.reviewedAt == nil })
    }

    @Test("documentRevision(volumeId:documentId:) returns the row, nil for an unknown document")
    func singleRowRead() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        let first = try #require(try await h.pipeline.documentRevision(volumeId: vol, documentId: "d2"))
        #expect(first.volumeId == vol)
        #expect(first.documentId == "d2")
        #expect(first.changedAt == nil)
        #expect(try await h.pipeline.documentRevision(volumeId: vol, documentId: "d99") == nil)
        #expect(try await h.pipeline.documentRevision(volumeId: "frus-none", documentId: "d2") == nil)

        var edited = base
        edited[1].body = "Nothing to report from Paris, except the rain."
        try h.write(vol, edited)
        _ = try await h.index(vol)
        let changed = try #require(try await h.pipeline.documentRevision(volumeId: vol, documentId: "d2"))
        #expect(changed.changeKind == "body")
        #expect(changed.changedAt != nil)
        #expect(changed.bodyHash != first.bodyHash)
    }

    // MARK: - The P3 review writes

    /// The first write to `reviewed_at` the app has ever made. Stamping once drops the row from
    /// the unreviewed set, keeps it readable with its kind, survives an identical re-index, and is
    /// re-opened by the next real change — the `CASE` branch P1 wrote and never exercised.
    @Test("markDocumentRevisionReviewed: stamps once, survives an identical re-index, re-opens on change")
    func markReviewed() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        #expect(try await h.pipeline.markDocumentRevisionReviewed(volumeId: vol, documentId: "d2") == false)

        var edited = base
        edited[1].body = "Nothing to report from Paris, except the rain."
        try h.write(vol, edited)
        _ = try await h.index(vol)
        #expect(try await h.pipeline.unreviewedDocumentRevisions().map(\.documentId) == ["d2"])

        #expect(try await h.pipeline.markDocumentRevisionReviewed(volumeId: vol, documentId: "d2") == true)
        #expect(try await h.pipeline.markDocumentRevisionReviewed(volumeId: vol, documentId: "d2") == false)
        #expect(try await h.pipeline.unreviewedDocumentRevisions().isEmpty)
        let reviewed = try #require(try await h.pipeline.documentRevision(volumeId: vol, documentId: "d2"))
        #expect(reviewed.reviewedAt != nil)
        #expect(reviewed.changeKind == "body")
        #expect(reviewed.changedAt != nil)

        // An identical re-index keeps the disposition.
        let again = try await h.index(vol)
        #expect(again["d2"]?.reviewedAt == reviewed.reviewedAt)

        // The next real change re-opens the row.
        edited[1].footnote = "See Document 9."
        try h.write(vol, edited)
        let reopened = try await h.index(vol)
        #expect(reopened["d2"]?.reviewedAt == nil)
        #expect(try await h.pipeline.unreviewedDocumentRevisions().map(\.documentId) == ["d2"])
    }

    @Test("markVolumeRevisionsReviewed stamps every unreviewed row in the volume, and only that volume")
    func markVolumeReviewed() async throws {
        let h = try Harness()
        let vol2 = "frus1958-60v02"
        try h.write(vol, base)
        try h.write(vol2, base)
        _ = try await h.index(vol)
        _ = try await h.index(vol2)
        var edited = base
        edited[0].footnote = "See Document 5."
        edited[1].body = "Nothing to report from Paris, except the rain."
        try h.write(vol, edited)
        try h.write(vol2, edited)
        _ = try await h.index(vol)
        _ = try await h.index(vol2)
        #expect(try await h.pipeline.unreviewedDocumentRevisions().count == 4)

        #expect(try await h.pipeline.markVolumeRevisionsReviewed(volumeId: vol) == 2)
        #expect(try await h.pipeline.markVolumeRevisionsReviewed(volumeId: vol) == 0)
        let left = try await h.pipeline.unreviewedDocumentRevisions()
        #expect(Set(left.map(\.volumeId)) == [vol2])
        #expect(left.count == 2)
    }

    /// Q-5's escalation, now real: an apparatus-only correction landing on an unreviewed body
    /// change keeps the row `'body'`, because the highlight space DID move since the reader last
    /// looked. Once reviewed, the same correction reads as what it is.
    @Test("An apparatus change after an unreviewed body change keeps 'body'; after review it is 'apparatus'")
    func bodyWinsUntilReviewed() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        var edited = base
        edited[1].body = "Nothing to report from Paris, except the rain."
        try h.write(vol, edited)
        #expect(try await h.index(vol)["d2"]?.changeKind == "body")

        edited[1].footnote = "See Document 9."
        try h.write(vol, edited)
        let stacked = try await h.index(vol)
        #expect(stacked["d2"]?.changeKind == "body")
        #expect(stacked["d2"]?.reviewedAt == nil)

        _ = try await h.pipeline.markDocumentRevisionReviewed(volumeId: vol, documentId: "d2")
        edited[1].footnote = "See Document 10."
        try h.write(vol, edited)
        let afterReview = try await h.index(vol)
        #expect(afterReview["d2"]?.changeKind == "apparatus")
        #expect(afterReview["d2"]?.reviewedAt == nil)
    }

    /// A whole-index pass follows no file change, so hashes that move there moved because the
    /// parse did. `indexAllVolumes` re-baselines: the new hashes are written, nothing is stamped,
    /// an earlier stamp is untouched — and the NEXT per-volume index stamps against the new baseline.
    @Test("indexAllVolumes rebaselines: hashes move, nothing is stamped, earlier stamps survive")
    func rebaseline() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        var edited = base
        edited[1].body = "Nothing to report from Paris, except the rain."
        try h.write(vol, edited)
        let stamped = try await h.index(vol)
        #expect(stamped["d2"]?.changeKind == "body")

        // Simulate a parse change: d3's text differs on disk, but the pass is a whole-index one.
        edited[2].body = "The conference adjourned without result, twice."
        try h.write(vol, edited)
        try await h.pipeline.indexAllVolumes()
        let rows = Dictionary(uniqueKeysWithValues:
            try await h.pipeline.documentRevisions(forVolumeId: vol).map { ($0.documentId, $0) })
        #expect(rows["d3"]?.changedAt == nil)
        #expect(rows["d3"]?.changeKind == nil)
        #expect(rows["d3"]?.bodyHash != stamped["d3"]?.bodyHash)
        #expect(rows["d3"]?.bodyHash == (try await h.independentBodyHash(vol, "d3")))
        #expect(rows["d2"]?.changeKind == "body")
        #expect(rows["d2"]?.changedAt == stamped["d2"]?.changedAt)

        // The baseline moved: a further change to d3 is now measured against it.
        edited[2].body = "The conference adjourned without result, thrice."
        try h.write(vol, edited)
        #expect(try await h.index(vol)["d3"]?.changeKind == "body")
    }

    /// A whole-index pass that stops emitting a document records that it left the index and stamps
    /// no change, as it stamps no hash change (#1510 review round 1). Such a pass follows no file
    /// change, so the document is still in its volume's file and still opens by id: index v63
    /// leaves 162 heading-only containers out of unchanged files, and each one stamped as an
    /// unreviewed `'vanished'` made both storage hubs say "Updates changed documents … in N updated
    /// volumes", and an opened container say it was "no longer in the volume" over its own text.
    /// The row keeps its kind, which `ExcerptVerifier` reads, and its hashes. A per-volume index that
    /// removes a document still stamps and raises it.
    @Test("A document a whole-index pass stops emitting is 'vanished' with no change stamped, and nothing raises it")
    func reParseLeavingADocumentOutStampsNoChange() async throws {
        let h = try Harness()
        try h.write(vol, base)
        let first = try await h.index(vol)
        // A parse change that stops emitting d3: the pass is a whole-index one, as after a version bump.
        try h.write(vol, Array(base.dropLast()))
        try await h.pipeline.indexAllVolumes()
        let rows = Dictionary(uniqueKeysWithValues:
            try await h.pipeline.documentRevisions(forVolumeId: vol).map { ($0.documentId, $0) })
        let d3 = try #require(rows["d3"], "the row is kept")
        #expect(d3.changeKind == "vanished", "it left the index")
        #expect(d3.changedAt == nil, "no update removed it")
        #expect(d3.reviewedAt == nil)
        #expect(d3.contentHash == first["d3"]?.contentHash, "the last-known hashes are kept")
        #expect(try await h.pipeline.unreviewedDocumentRevisions().isEmpty, "the update review counts it")
        #expect(try await h.pipeline.vanishedDocumentKeys().isEmpty, "Research routes it as removed")
        #if !SWIFT_PACKAGE // DocumentChangeBanner is the app's view
        let banner = await MainActor.run { DocumentChangeBanner.line(revision: d3, highlightsStale: false) }
        #expect(banner == nil, "the banner says it is no longer in the volume")
        #endif
        #expect(!d3.recordsRemoval, "the review sheet treats it as removed (review round 2)")
        #expect(try await h.pipeline.markVolumeRevisionsReviewed(volumeId: vol) == 0, "there is nothing to review")

        // A per-volume index — a volume update — that removes d2 stamps it and raises it as before,
        // and leaves d3's row as it was.
        try h.write(vol, Array(base.prefix(1)))
        let updated = try await h.index(vol)
        #expect(updated["d2"]?.changeKind == "vanished")
        #expect(updated["d2"]?.changedAt != nil)
        #expect(updated["d2"]?.recordsRemoval == true)
        #expect(updated["d3"] == d3)
        #expect(try await h.pipeline.unreviewedDocumentRevisions().map(\.documentId) == ["d2"])
        #expect(try await h.pipeline.vanishedDocumentKeys() == ["\(vol)/d2"])
    }

    /// The same, down the Q-9 path: a volume removed before a parse change and downloaded again
    /// after it is indexed alone, as a `.stamp` pass, and its rows still carry the old parse's
    /// version. The upsert rebaselines such a row rather than stamp a change a different parser
    /// produced (`staleIndexVersionRebaselines`), and a document that parser stops emitting is no
    /// different: `frus1919Parisv13` freed before index v63 and fetched again after it would
    /// otherwise raise its 17 heading-only containers as removed by an update (#1510 review round 1).
    @Test("A document gone from a row written by a different parse version is 'vanished' with no change stamped")
    func vanishingAcrossAParseVersionStampsNoChange() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        #expect(h.raw("UPDATE document_revisions SET index_version = -1 WHERE document_id = 'd3'") == SQLITE_OK)
        try h.write(vol, Array(base.dropLast()))
        let back = try await h.index(vol)
        let d3 = try #require(back["d3"])
        #expect(d3.changeKind == "vanished")
        #expect(d3.changedAt == nil, "a different parser's row records no change")
        #expect(try await h.pipeline.unreviewedDocumentRevisions().isEmpty)
        #expect(try await h.pipeline.vanishedDocumentKeys().isEmpty)
        // The control, `removedDocumentIsVanished`: at the current version the same removal stamps.
    }

    // MARK: - P3b-1: removed volumes, the erase clear, the vanished source row

    /// Design Q-9 (c): a removed volume's rows leave the unreviewed read but are KEPT, and return
    /// intact — pending review included — when the volume is indexed again; a document dropped
    /// while the volume was gone reads as vanished on return.
    @Test("A removed volume's rows hide from the unreviewed read and return intact on re-index")
    func removedVolumeRowsHideAndReturn() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        var edited = base
        edited[1].body = "Nothing to report from Paris, except the rain."
        try h.write(vol, edited)
        _ = try await h.index(vol)
        #expect(try await h.pipeline.unreviewedDocumentRevisions().map(\.documentId) == ["d2"])

        try await h.pipeline.removeVolume(vol)
        #expect(try await h.pipeline.unreviewedDocumentRevisions().isEmpty)
        #expect(try await h.pipeline.documentRevisions(forVolumeId: vol).count == 3, "the rows are kept")

        _ = try await h.index(vol)     // identical re-index: the pending review is back
        #expect(try await h.pipeline.unreviewedDocumentRevisions().map(\.documentId) == ["d2"])

        try await h.pipeline.removeVolume(vol)
        edited.remove(at: 2)           // d3 disappears while the volume is off the device
        try h.write(vol, edited)
        let back = try await h.index(vol)
        #expect(back["d3"]?.changeKind == "vanished")
        #expect(Set(try await h.pipeline.unreviewedDocumentRevisions().map(\.documentId)) == ["d2", "d3"])
    }

    /// Design Q-9 (d): the clear is for Erase Everything alone; the rebuild wipe must leave the
    /// table, because `indexAllVolumes` then rebaselines to keep stamps and dispositions.
    @Test("clearDocumentRevisions empties the table; removeAllVolumesFromIndex leaves it intact")
    func clearIsNotTheRebuildWipe() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        var edited = base
        edited[1].body = "Nothing to report from Paris, except the rain."
        try h.write(vol, edited)
        _ = try await h.index(vol)
        try await h.pipeline.removeAllVolumesFromIndex()
        let kept = try await h.pipeline.documentRevisions(forVolumeId: vol)
        #expect(kept.count == 3)
        #expect(kept.first { $0.documentId == "d2" }?.changeKind == "body")
        try await h.pipeline.clearDocumentRevisions()
        #expect(try await h.pipeline.documentRevisions(forVolumeId: vol).isEmpty)
    }

    /// Design Q-11 (f): the vanished document's source row goes with its cache row, so an
    /// archive-visit plan stops deriving a target from a document that no longer exists.
    @Test("A vanished document's document_sources row is deleted with its cache row")
    func vanishedDocumentLosesItsSourceRow() async throws {
        let h = try Harness()
        try h.write(vol, base)     // d1 carries a source note
        _ = try await h.index(vol)
        #expect(!(try await h.pipeline.documentSourcesByKey([(volumeId: vol, documentId: "d1")])).isEmpty)
        try h.write(vol, Array(base.dropFirst()))
        let after = try await h.index(vol)
        #expect(after["d1"]?.changeKind == "vanished")
        #expect((try await h.pipeline.documentSourcesByKey([(volumeId: vol, documentId: "d1")])).isEmpty)
    }

    // MARK: - P3b-1 review fixes

    /// The EXISTS must be CORRELATED: with two volumes indexed, removing one must hide only its
    /// rows — an uncorrelated EXISTS survived the single-volume test because the cache was either
    /// wholly empty or wholly present.
    @Test("Removing one of two volumes hides only its rows, and re-indexing it brings them back")
    func removalIsPerVolume() async throws {
        let h = try Harness()
        let vol2 = "frus1958-60v02"
        try h.write(vol, base); try h.write(vol2, base)
        _ = try await h.index(vol); _ = try await h.index(vol2)
        var edited = base
        edited[1].body = "Nothing to report from Paris, except the rain."
        try h.write(vol, edited); try h.write(vol2, edited)
        _ = try await h.index(vol); _ = try await h.index(vol2)
        #expect(Set(try await h.pipeline.unreviewedDocumentRevisions().map(\.volumeId)) == [vol, vol2])
        try await h.pipeline.removeVolume(vol)
        #expect(Set(try await h.pipeline.unreviewedDocumentRevisions().map(\.volumeId)) == [vol2])
        _ = try await h.index(vol)
        #expect(Set(try await h.pipeline.unreviewedDocumentRevisions().map(\.volumeId)) == [vol, vol2])
    }

    /// Design Q-11 (h): vanished-ness outlives review. The keys survive a Mark Reviewed and
    /// follow the same volume-grain rule as the unreviewed read.
    @Test("vanishedDocumentKeys survives a review stamp and hides with its volume")
    func vanishedKeysOutliveReview() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        try h.write(vol, Array(base.dropLast()))
        _ = try await h.index(vol)
        #expect(try await h.pipeline.vanishedDocumentKeys() == ["\(vol)/d3"])
        #expect(try await h.pipeline.markDocumentRevisionReviewed(volumeId: vol, documentId: "d3") == true)
        #expect(try await h.pipeline.unreviewedDocumentRevisions().isEmpty)
        #expect(try await h.pipeline.vanishedDocumentKeys() == ["\(vol)/d3"], "reviewed, but still gone")
        try await h.pipeline.removeVolume(vol)
        #expect(try await h.pipeline.vanishedDocumentKeys().isEmpty)
        _ = try await h.index(vol)
        #expect(try await h.pipeline.vanishedDocumentKeys() == ["\(vol)/d3"])
    }

    /// Design Q-8 (g): the column can be emptied, and a NULL column stays NULL.
    @Test("clearSummaryText empties summary_text; updateSummaryText refills it")
    func clearSummaryText() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        try await h.pipeline.updateSummaryText(volumeId: vol, documentId: "d1", responseText: "draft words")
        #expect(h.cacheColumn("summary_text", vol, "d1") == "draft words")
        try await h.pipeline.clearSummaryText(volumeId: vol, documentId: "d1")
        #expect(h.cacheColumn("summary_text", vol, "d1") == nil)
        try await h.pipeline.clearSummaryText(volumeId: vol, documentId: "d1")   // idempotent
        #expect(h.cacheColumn("summary_text", vol, "d1") == nil)
        try await h.pipeline.updateSummaryText(volumeId: vol, documentId: "d1", responseText: "fresh")
        #expect(h.cacheColumn("summary_text", vol, "d1") == "fresh")
    }

    #if !SWIFT_PACKAGE // `updateSummary(_:)` takes `GeneratedSummary`, the app's SwiftData model (IndexingPipeline+App.swift)
    /// 2026-10-31: the column holds what the reader reads. A structured summary's JSON put its keys in
    /// the index, so a search over summaries matched `KeyParticipants`, and Related Documents' rows and
    /// Suggested Next's lines showed the braces.
    @Test("updateSummary writes a structured summary's fields as plain text, and a prose summary as it is")
    func updateSummaryWritesFields() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        let schema = StructuredSummarySchema(fields: [.init(name: "KeyParticipants", description: ""),
                                                      .init(name: "Topics", description: "")])
        let structured = GeneratedSummary(documentId: "d1", volumeId: vol, promptId: UUID(),
                                          responseText: #"{"Topics": "Tariffs.", "KeyParticipants": "The Minister."}"#,
                                          responseFormat: .structured(schema: schema))
        try await h.pipeline.updateSummary(structured)
        #expect(h.cacheColumn("summary_text", vol, "d1") == "Key Participants: The Minister.\n\nTopics: Tariffs.")
        let prose = GeneratedSummary(documentId: "d1", volumeId: vol, promptId: UUID(),
                                     responseText: "The Minister discussed tariffs.")
        try await h.pipeline.updateSummary(prose)
        #expect(h.cacheColumn("summary_text", vol, "d1") == "The Minister discussed tariffs.")
    }
    #endif

    /// Design Q-11 (f), for indexes built before the vanished-row delete reached this table: a
    /// source row with no cache row is swept on the next open, and a legitimate row is not.
    @Test("A ghost document_sources row is swept when the database is reopened")
    func ghostSourceRowSweptOnOpen() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        let rc = h.raw("INSERT INTO document_sources (volume_id, document_id, citation_era, raw_text) VALUES ('\(vol)', 'ghost', 'unrecognized', 'Ghost source note.')")
        #expect(rc == SQLITE_OK, "the plant must take")
        #expect(!(try await h.pipeline.documentSourcesByKey([(volumeId: vol, documentId: "ghost")])).isEmpty, "planted")
        let reopened = try h.reopen()
        #expect((try await reopened.documentSourcesByKey([(volumeId: vol, documentId: "ghost")])).isEmpty, "swept")
        #expect(!(try await reopened.documentSourcesByKey([(volumeId: vol, documentId: "d1")])).isEmpty, "the real row stays")
    }
}

// MARK: - UpdateAdditionsTests

/// The documents an update adds to a volume (L186, #2356): which passes name them, and what counts them.
///
/// Settings names what arrived from `newDocuments()`, so each case indexes a volume through the real pipeline, gives its
/// file a document it lacked, indexes it again, and reads that list. The rule has four halves, and each has a case where it
/// alone keeps a document from being called new: `auxRecordAdditions(_:toVolume:mode:)` states them.
///
/// Version history:
///   1.0 — 2026-12-28 (L186, #2356): initial implementation
@Suite("The documents an update adds to a volume (#2356)")
struct UpdateAdditionsTests {

    typealias Doc = DocumentRevisionsTests.Doc
    typealias Harness = DocumentRevisionsTests.Harness

    private let vol = "frus1952-54v09p1"
    /// Three documents, numbered as a volume prints them.
    private var base: [Doc] {
        [Doc(id: "d1", head: "No. 1. The Chargé in Israel to the Department of State", body: "The Chargé called at noon.",
             footnote: "See Document 2.", number: "1"),
         Doc(id: "d2", head: "No. 2. The Secretary of State to the Embassy in Egypt", body: "Nothing to report.", number: "2"),
         Doc(id: "d3", head: "No. 3. Editorial Note", body: "The talks adjourned.", number: "3")]
    }
    /// What the update adds: one document in the middle of the volume, and one at its end.
    private let middle = Doc(id: "d1a", head: "No. 1a. Memorandum of Conversation", body: "A new conversation.", number: "1a")
    private let last = Doc(id: "d4", head: "No. 4. The Ambassador in Egypt to the Department of State", body: "A new telegram.",
                           number: "4")
    /// The volume with both in their places.
    private var grown: [Doc] { [base[0], middle, base[1], base[2], last] }

    /// The new documents' ids, by volume.
    private func new(_ pipeline: IndexingPipeline) async throws -> [String: [String]] {
        Dictionary(uniqueKeysWithValues: try await pipeline.newDocuments().map { ($0.volumeId, $0.documents.map(\.documentId)) })
    }

    @Test("An update names the documents it adds, in the volume's order, and calls none of them changed")
    func anUpdateNamesWhatItAdds() async throws {
        let h = try Harness()
        try h.write(vol, base)
        let first = try await h.index(vol)
        #expect(try await h.pipeline.newDocuments().isEmpty, "to a first index every document is new, so it names none")

        try h.write(vol, grown)
        let second = try await h.index(vol)
        let found = try await h.pipeline.newDocuments()
        #expect(found.map(\.volumeId) == [vol])
        #expect(found.first?.documents.map(\.documentId) == ["d1a", "d4"])
        #expect(found.first?.documents.map(\.documentNumber) == ["1a", "4"])
        #expect(found.first?.documents.map(\.header) == [middle.head, last.head])
        #expect(second["d4"]?.changeKind == "added")
        #expect(second["d4"]?.recordsAddition == true)
        #expect(found.first?.addedAt == second["d4"]?.changedAt)
        #expect(found.first?.updates == 1, "both came with one update")
        for id in ["d1", "d2", "d3"] { #expect(second[id] == first[id], "\(id) didn't change") }

        // Nothing about them changed, so what counts changes leaves them out, however it is handed the rows.
        #expect(try await h.pipeline.unreviewedDocumentRevisions().isEmpty)
        #expect(VolumeUpdateReview.summaries(revisions: Array(second.values), annotatedKeys: ["\(vol)/d4"]).isEmpty)
        #expect(try await h.pipeline.vanishedDocumentKeys().isEmpty)
    }

    @Test("Indexing the volume again names them still, and once")
    func anIdenticalPassKeepsThem() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        try h.write(vol, grown)
        let updated = try await h.index(vol)
        let again = try await h.index(vol)
        #expect(again == updated)
        #expect(try await new(h.pipeline) == [vol: ["d1a", "d4"]])
    }

    @Test("Documents that two updates added wait together, and the list knows there were two")
    func twoUpdatesAreCounted() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        try h.write(vol, Array(grown.dropLast()))
        _ = try await h.index(vol)
        // An update is known by its time, to the second, so the first is put back to the day before.
        #expect(h.raw("UPDATE document_revisions SET changed_at = '2026-10-08T12:00:00Z' WHERE document_id = 'd1a'") == SQLITE_OK)
        try h.write(vol, grown)
        let rows = try await h.index(vol)
        let found = try #require(try await h.pipeline.newDocuments().first)
        #expect(found.documents.map(\.documentId) == ["d1a", "d4"])
        #expect(found.updates == 2)
        #expect(found.addedAt == rows["d4"]?.changedAt, "the later of the two")
    }

    /// The rule's fourth half. A first pass stopped half way leaves the rows of its first documents and no record that it
    /// finished, and by the rows alone the pass that completes it looks like an update that adds the rest. The rows are
    /// taken away by hand, since that is what every version before L186 left: its passes wrote a batch's rows with the batch.
    @Test("The pass that finishes a first index cut short names nothing, and the same rows in a whole volume are named")
    func aFirstPassCutShortIsNoUpdate() async throws {
        for wasWhole in [false, true] {
            let h = try Harness()
            try h.write(vol, base)
            _ = try await h.index(vol)
            for table in ["document_revisions", "document_cache"] {
                #expect(h.raw("DELETE FROM \(table) WHERE document_id IN ('d2', 'd3')") == SQLITE_OK)
            }
            if !wasWhole { #expect(h.raw("DELETE FROM volume_structures") == SQLITE_OK) }
            #expect(try h.pipeline.isStoreUnfinished(vol) == !wasWhole)
            _ = try await h.index(vol)
            #expect(try await new(h.pipeline) == (wasWhole ? [vol: ["d2", "d3"]] : [:]))
        }
    }

    /// Batches of one document, and the pass stopped after its first: what a quit in the middle of an iPhone's pass
    /// leaves, whose batches hold 50.
    @Test("An update cut short has named everything it adds, and the pass that finishes it takes nothing back")
    func anUpdateCutShortNamesAllOfThem() async throws {
        struct Stop: Error {}
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        await h.pipeline.setTestBatchSize(1)
        await h.pipeline.setDocumentBatchStoredTestHook { _, _ in throw Stop() }
        try h.write(vol, grown)
        await #expect(throws: Stop.self) { try await h.pipeline.indexVolume(vol) }
        #expect(try h.pipeline.isStoreUnfinished(vol))
        let cut = Dictionary(uniqueKeysWithValues:
            try await h.pipeline.documentRevisions(forVolumeId: vol).map { ($0.documentId, $0) })
        #expect(cut["d1a"]?.changeKind == "added" && cut["d4"]?.changeKind == "added", "neither batch was reached")
        #expect(try await h.pipeline.newDocuments().isEmpty, "neither can be listed until it's stored")

        await h.pipeline.setDocumentBatchStoredTestHook(nil)
        let finished = try await h.index(vol)
        #expect(try await new(h.pipeline) == [vol: ["d1a", "d4"]])
        #expect(finished["d4"]?.changedAt == cut["d4"]?.changedAt)
    }

    @Test("A first index cut short leaves every document on record, so removing it and starting again names nothing")
    func aFirstPassCutShortThenRemovedNamesNothing() async throws {
        struct Stop: Error {}
        let h = try Harness()
        try h.write(vol, grown)
        await h.pipeline.setTestBatchSize(1)
        await h.pipeline.setDocumentBatchStoredTestHook { _, _ in throw Stop() }
        await #expect(throws: Stop.self) { try await h.pipeline.indexVolume(vol) }
        #expect(try await h.pipeline.documentRevisions(forVolumeId: vol).count == grown.count)
        await h.pipeline.setDocumentBatchStoredTestHook(nil)
        try await h.pipeline.removeVolume(vol)
        let rows = try await h.index(vol)
        #expect(rows.values.allSatisfy { $0.changedAt == nil && $0.changeKind == nil })
        #expect(try await h.pipeline.newDocuments().isEmpty)
    }

    /// The rule's first half. Nor does the next pass over the volume name them: they're on record by then.
    @Test("A whole-index pass names nothing, and nor does the volume's next pass")
    func aWholeIndexPassNamesNothing() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        try h.write(vol, grown)
        try await h.pipeline.indexAllVolumes()
        #expect(try await h.pipeline.newDocuments().isEmpty)
        let next = try await h.index(vol)
        #expect(next["d4"] != nil && next["d4"]?.changedAt == nil)
        #expect(try await h.pipeline.newDocuments().isEmpty)
    }

    /// The rule's third half. The control beside it is the same volume whose one row from another parser is a document
    /// that has gone, which no pass has written since.
    @Test("A document that another version of the parser may have missed isn't new", arguments: [true, false])
    func anotherParsersVolumeNamesNothing(isGone: Bool) async throws {
        let h = try Harness()
        try h.write(vol, base + [last])
        _ = try await h.index(vol)
        try h.write(vol, base)
        _ = try await h.index(vol)
        let row = isGone ? "d4" : "d2"
        #expect(h.raw("UPDATE document_revisions SET index_version = -1 WHERE document_id = '\(row)'") == SQLITE_OK)
        try h.write(vol, [base[0], middle, base[1], base[2]])
        _ = try await h.index(vol)
        #expect(try await new(h.pipeline) == (isGone ? [vol: ["d1a"]] : [:]))
    }

    /// The rows are kept when a volume is removed, so what changed while it was away is told on its return
    /// (`removedVolumeRowsHideAndReturn`), and so is what came.
    @Test("A volume removed and downloaded again names what it gained while it was away")
    func aVolumeDownloadedAgainNamesWhatItGained() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        try await h.pipeline.removeVolume(vol)
        _ = try await h.index(vol)
        #expect(try await h.pipeline.newDocuments().isEmpty, "the same file has gained nothing")

        try await h.pipeline.removeVolume(vol)
        try h.write(vol, grown)
        _ = try await h.index(vol)
        #expect(try await new(h.pipeline) == [vol: ["d1a", "d4"]])
        try await h.pipeline.removeVolume(vol)
        #expect(try await h.pipeline.newDocuments().isEmpty, "a volume that isn't here has nothing to open")
        _ = try await h.index(vol)
        #expect(try await new(h.pipeline) == [vol: ["d1a", "d4"]], "they wait for the reader, as a changed one does")
    }

    @Test("With the record of a volume's documents gone, an update names nothing")
    func aVolumeWithNoRecordNamesNothing() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        try await h.pipeline.clearDocumentRevisions()
        try h.write(vol, grown)
        _ = try await h.index(vol)
        #expect(try await h.pipeline.newDocuments().isEmpty)
    }

    @Test("A document that comes back is named with the others, though its text has changed too")
    func aDocumentThatComesBackIsNamed() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        try h.write(vol, Array(base.dropLast()))
        #expect(try await h.index(vol)["d3"]?.changeKind == "vanished")
        #expect(try await h.pipeline.unreviewedDocumentRevisions().map(\.documentId) == ["d3"])

        var back = base
        back[2].body = "The talks adjourned without result."
        try h.write(vol, back + [last])
        _ = try await h.index(vol)
        #expect(try await new(h.pipeline) == [vol: ["d3", "d4"]])
        #expect(try await h.pipeline.unreviewedDocumentRevisions().isEmpty)
        #expect(try await h.pipeline.vanishedDocumentKeys().isEmpty)
    }

    /// A whole-index pass marks what a parser no longer finds, and stamps nothing. When a later one finds it again, the
    /// mark went with the next change to the volume's file, as a change that never was: the document had been in the
    /// index all along.
    @Test("A mark left on a document the index holds is taken off, and nothing is named for it")
    func aStaleMarkIsTakenOff() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        try h.write(vol, Array(base.dropLast()))
        try await h.pipeline.indexAllVolumes()
        #expect(try await h.pipeline.documentRevision(volumeId: vol, documentId: "d3")?.changeKind == "vanished")
        try h.write(vol, base)
        try await h.pipeline.indexAllVolumes()
        let found = try #require(try await h.pipeline.documentRevision(volumeId: vol, documentId: "d3"))
        #expect(found.changeKind == nil && found.changedAt == nil, "the pass that found it takes the mark off")

        // An index from before L186 kept the mark: the next pass over the volume takes it off, and stamps nothing.
        #expect(h.raw("UPDATE document_revisions SET change_kind = 'vanished' WHERE document_id = 'd3'") == SQLITE_OK)
        let next = try await h.index(vol)
        #expect(next["d3"]?.changeKind == nil && next["d3"]?.changedAt == nil)
        #expect(try await h.pipeline.newDocuments().isEmpty)
        #expect(try await h.pipeline.unreviewedDocumentRevisions().isEmpty)
    }

    @Test("A new document that a later update changes is a changed one from then on")
    func aNewDocumentThatChangesIsChanged() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        try h.write(vol, grown)
        _ = try await h.index(vol)
        var corrected = grown
        corrected[4].body = "A new telegram, corrected."
        try h.write(vol, corrected)
        _ = try await h.index(vol)
        #expect(try await new(h.pipeline) == [vol: ["d1a"]])
        #expect(try await h.pipeline.unreviewedDocumentRevisions().map(\.documentId) == ["d4"])
        #expect(try await h.pipeline.documentRevision(volumeId: vol, documentId: "d4")?.changeKind == "body")
    }

    @Test("Marking the new documents reviewed puts them away and leaves the changed ones, and the other way about")
    func eachIsMarkedApart() async throws {
        let h = try Harness()
        let other = "frus1981-88v16"
        for volume in [vol, other] { try h.write(volume, base); _ = try await h.index(volume) }
        var updated = grown
        updated[0].footnote = "See Document 3."
        for volume in [vol, other] { try h.write(volume, updated); _ = try await h.index(volume) }
        #expect(try await new(h.pipeline) == [vol: ["d1a", "d4"], other: ["d1a", "d4"]])
        #expect(try await h.pipeline.unreviewedDocumentRevisions().map(\.documentId) == ["d1", "d1"])

        #expect(try await h.pipeline.markVolumeRevisionsReviewed(volumeId: vol) == 1)
        #expect(try await new(h.pipeline) == [vol: ["d1a", "d4"], other: ["d1a", "d4"]])
        #expect(try await h.pipeline.markNewDocumentsReviewed(volumeId: vol) == 2)
        #expect(try await h.pipeline.markNewDocumentsReviewed(volumeId: vol) == 0)
        #expect(try await new(h.pipeline) == [other: ["d1a", "d4"]])
        #expect(try await h.pipeline.unreviewedDocumentRevisions().map(\.volumeId) == [other])
        _ = try await h.index(vol)
        #expect(try await new(h.pipeline) == [other: ["d1a", "d4"]], "the same file again brings none of them back")
        // The ledger carries it to the reader's other devices, as it does a changed document's (`AnnotationReviewStore`).
        let reviewed = try await h.pipeline.reviewedDocumentRevisions()
        #expect(reviewed.filter { $0.changeKind == "added" }.map(\.documentId).sorted() == ["d1a", "d4"])
    }

    /// The chapter that comes with its documents has text of its own, and so a row (#1536), and the update adds a page of
    /// front matter as well. Neither is a document the volume prints.
    @Test("A chapter's own text and a page of front matter are no documents, so neither is named, and the outline heads the rest")
    func onlyDocumentsAreNamed() async throws {
        let h = try Harness()
        func volume(front: String, chapter: String) -> String {
            """
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0"><text><front>\(front)</front><body>
            <div type="compilation" xml:id="comp1"><head>South America</head>
            <div type="chapter" xml:id="ch1"><head>Chile</head>
            <div type="document" xml:id="d1" n="1"><head>1. Telegram</head><p>From Santiago.</p></div></div>
            \(chapter)</div></body></text></TEI>
            """
        }
        let file = h.volumesDir.appendingPathComponent("\(vol).xml")
        try Data(volume(front: "", chapter: "").utf8).write(to: file, options: .atomic)
        _ = try await h.index(vol)
        let preface = "<div type=\"section\" subtype=\"preface\" xml:id=\"preface\"><head>Preface</head><p>About this volume.</p></div>"
        let argentina = """
            <div type="chapter" xml:id="ch2"><head>Argentina</head><p>The records of the Embassy.</p>
            <div type="document" xml:id="d2" n="2"><head>2. Telegram</head><p>From Buenos Aires.</p></div>
            <div type="document" xml:id="d3" n="3"><head>3. Telegram</head><p>Again.</p></div></div>
            """
        try Data(volume(front: preface, chapter: argentina).utf8).write(to: file, options: .atomic)
        let rows = try await h.index(vol)
        #expect(rows["ch2"]?.changeKind == "added" && rows["preface"]?.changeKind == "added", "the pass did find both pages")
        let found = try #require(try await h.pipeline.newDocuments().first)
        #expect(found.documents.map(\.documentId) == ["d2", "d3"])

        let outline = try #require(try await h.pipeline.cachedVolumeStructure(forVolumeId: vol))
        let sections = VolumeUpdateReview.sections(of: found.documents, in: outline.sections)
        #expect(sections.map(\.title) == ["Argentina"])
        #expect(sections.map(\.id) == ["ch2"])
        #expect(sections.first?.documents == found.documents)
    }

    @Test("New documents go under the innermost heading that holds each, and one with no place in the outline comes last")
    func theOutlineHeadsThem() {
        func entry(_ id: String) -> DocumentBrowserEntry { DocumentBrowserEntry(documentId: id, volumeId: vol, header: id) }
        let chapter = VolumeSection(sectionId: "ch2", divType: "chapter", title: "Argentina", documentIds: ["d3", "d4"], subsections: [])
        let outline = [VolumeSection(sectionId: "comp1", divType: "compilation", title: "South America",
                                     documentIds: ["d1", "d5"], subsections: [chapter])]
        let sections = VolumeUpdateReview.sections(of: ["d1", "d9", "d3", "d4", "d5"].map(entry), in: outline)
        #expect(sections.map(\.title) == ["South America", "Argentina", nil])
        #expect(sections.map { $0.documents.map(\.documentId) } == [["d1", "d5"], ["d3", "d4"], ["d9"]])
        #expect(Set(sections.map(\.id)).count == 3)
        #expect(VolumeUpdateReview.sections(of: [], in: outline).isEmpty)
    }
}

// MARK: - ReplacedFileTests

/// A volume whose file is replaced with nothing there to index it (L186): an update that finishes downloading while the app is
/// closed, or that is waiting for its turn when it closes.
///
/// The index holds the volume's documents and its last pass finished, so nothing that `volumesAwaitingIndex(excluding:)` went
/// by before could tell that it described another file. Each case puts a file in place without indexing it, as such a
/// process does, and then asks the pipeline what a launch asks it.
///
/// Version history:
///   1.0 — 2026-12-28 (L186): initial implementation
@Suite("A volume whose file was replaced while nothing was there to index it (L186)")
struct ReplacedFileTests {

    typealias Doc = DocumentRevisionsTests.Doc
    typealias Harness = DocumentRevisionsTests.Harness

    private let vol = "frus1952-54v09p1"
    private var base: [Doc] {
        [Doc(id: "d1", head: "No. 1. Telegram", body: "The Chargé called at noon.", number: "1"),
         Doc(id: "d2", head: "No. 2. Telegram", body: "The talks adjourned.", number: "2")]
    }
    private var grown: [Doc] { base + [Doc(id: "d3", head: "No. 3. Telegram", body: "A new telegram.", number: "3")] }
    /// The base with one word for another as long, so that the file keeps its length, as one correction in twenty does.
    private var respelled: [Doc] { [base[0], Doc(id: "d2", head: "No. 2. Telegram", body: "The talks continued.", number: "2")] }

    /// The volumes marked beside the harness's own.
    private func marks(_ h: Harness) -> [String] {
        (try? FileManager.default.contentsOfDirectory(atPath: h.volumesDir.appendingPathComponent(".awaiting-index").path)) ?? []
    }

    @Test("The next launch indexes it, and what the update added is named")
    func theNextLaunchIndexesIt() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        #expect(try h.pipeline.volumesAwaitingIndex(excluding: []).isEmpty)
        #expect(await h.pipeline.finishIndexing(of: [vol]).isEmpty, "the index has this file")

        try h.write(vol, grown)
        #expect(try h.pipeline.isVolumeIndexed(vol) && !h.pipeline.isStoreUnfinished(vol), "by its rows the volume is whole")
        #expect(try h.pipeline.volumesAwaitingIndex(excluding: [vol]).isEmpty, "one that a pass was cut short in is the reader's")
        let waiting = try h.pipeline.volumesAwaitingIndex(excluding: [])
        #expect(waiting == [vol])
        #expect(await h.pipeline.finishIndexing(of: waiting) == [vol])
        #expect(try await h.pipeline.newDocuments().first?.documents.map(\.documentId) == ["d3"])
        #expect(try h.pipeline.volumesAwaitingIndex(excluding: []).isEmpty, "and once is enough")
    }

    @Test("A correction that leaves the file as long as it was is known by its mark, and the pass takes the mark away")
    func aFileOfTheSameLengthIsKnownByItsMark() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        let file = h.volumesDir.appendingPathComponent("\(vol).xml"), before = try Data(contentsOf: file)
        IndexingPipeline.markFileReplaced(vol, in: h.volumesDir)
        try h.write(vol, respelled)
        #expect(try Data(contentsOf: file).count == before.count && Data(contentsOf: file) != before, "precondition: the length says nothing")

        let waiting = try h.pipeline.volumesAwaitingIndex(excluding: [])
        #expect(waiting == [vol])
        #expect(await h.pipeline.finishIndexing(of: waiting) == [vol])
        #expect(try await h.pipeline.unreviewedDocumentRevisions().map(\.documentId) == ["d2"])
        #expect(marks(h).isEmpty)
        #expect(try h.pipeline.volumesAwaitingIndex(excluding: []).isEmpty)
    }

    /// Someone who keeps the volumes elsewhere links them into the folder, and so can a server (row L199).
    @Test("A volume whose file is a link is known by the file it leads to: once is enough, and another file is indexed")
    func aLinkedFileIsKnownByWhatItLeadsTo() async throws {
        let h = try Harness()
        let link = h.volumesDir.appendingPathComponent("\(vol).xml"), elsewhere = h.dir.appendingPathComponent("elsewhere.xml")
        /// Writes the volume's file elsewhere, and links it into the folder.
        func put(_ documents: [Doc]) throws {
            for old in [link, elsewhere] { try? FileManager.default.removeItem(at: old) }
            try h.write(vol, documents)
            try FileManager.default.moveItem(at: link, to: elsewhere)
            try FileManager.default.createSymbolicLink(at: link, withDestinationURL: elsewhere)
        }
        try put(base)
        _ = try await h.index(vol)
        #expect(try h.pipeline.volumesAwaitingIndex(excluding: []).isEmpty, "it's indexed again at every launch")

        // The pass that reads a file takes its mark away, by the file's length.
        IndexingPipeline.markFileReplaced(vol, in: h.volumesDir)
        #expect(await h.pipeline.finishIndexing(of: [vol]) == [vol])
        #expect(marks(h).isEmpty, "the mark stays, and the volume waits again")

        try put(grown)
        #expect(try h.pipeline.volumesAwaitingIndex(excluding: []) == [vol], "another file is where the link leads")
        #expect(await h.pipeline.finishIndexing(of: [vol]) == [vol])
        #expect(try h.pipeline.volumesAwaitingIndex(excluding: []).isEmpty)
    }

    /// The mark is made first, so this is what an app closed between the two leaves.
    @Test("A mark with no new file behind it costs one pass, which changes nothing")
    func aMarkAloneChangesNothing() async throws {
        let h = try Harness()
        try h.write(vol, base)
        let first = try await h.index(vol)
        IndexingPipeline.markFileReplaced(vol, in: h.volumesDir)
        #expect(await h.pipeline.finishIndexing(of: try h.pipeline.volumesAwaitingIndex(excluding: [])) == [vol])
        #expect(Dictionary(uniqueKeysWithValues: try await h.pipeline.documentRevisions(forVolumeId: vol).map { ($0.documentId, $0) }) == first)
        #expect(marks(h).isEmpty)
    }

    @Test("A file replaced again while a pass reads the one before it is still to be indexed")
    func aFileReplacedDuringAPassKeepsItsMark() async throws {
        let h = try Harness()
        let file = h.volumesDir.appendingPathComponent("\(vol).xml")
        try h.write(vol, grown)
        let later = try Data(contentsOf: file)
        try h.write(vol, base)
        IndexingPipeline.markFileReplaced(vol, in: h.volumesDir)
        await h.pipeline.setDocumentBatchStoredTestHook { _, _ in try later.write(to: file, options: .atomic) }
        _ = try await h.index(vol)
        await h.pipeline.setDocumentBatchStoredTestHook(nil)
        #expect(marks(h) == [vol])
        let waiting = try h.pipeline.volumesAwaitingIndex(excluding: [])
        #expect(await h.pipeline.finishIndexing(of: waiting) == [vol])
        #expect(try await h.pipeline.documentRevisions(forVolumeId: vol).count == 3)
        #expect(marks(h).isEmpty)
    }

    /// With the sentinel, as the app has it: what fails is named there, and a launch leaves what it names to the reader.
    @Test("A file that can't be parsed leaves the volume as it was, and a launch tries it once")
    func aFileThatCannotBeParsed() async throws {
        let h = try Harness()
        let stamps = "frus.test.replaced.\(UUID().uuidString)"
        defer { removeIsolatedStamps(stamps) }
        let tracker = IndexingStateTracker(store: makeIsolatedStamps(stamps))
        let database = h.dir.appendingPathComponent("test.sqlite")
        let pipeline = try IndexingPipeline(fts5Store: FTS5Store(databaseURL: database), databaseURL: database,
                                            volumesDirectory: h.volumesDir, stateTracker: tracker, concurrencyLimit: 2)
        try h.write(vol, base)
        try await pipeline.indexVolume(vol)
        let first = try await pipeline.documentRevisions(forVolumeId: vol)

        IndexingPipeline.markFileReplaced(vol, in: h.volumesDir)
        try Data("<html>Not a volume".utf8).write(to: h.volumesDir.appendingPathComponent("\(vol).xml"), options: .atomic)
        let waiting = try pipeline.volumesAwaitingIndex(excluding: Set(await tracker.interruptedVolumeIds()))
        #expect(waiting == [vol])
        #expect(await pipeline.finishIndexing(of: waiting).isEmpty)
        #expect(try await pipeline.documentRevisions(forVolumeId: vol) == first)
        #expect(try !pipeline.isStoreUnfinished(vol), "it stopped before it stored anything")

        let named = Set(await tracker.interruptedVolumeIds())
        #expect(named == [vol], "it needs the reader's attention, and says so in Volumes & Storage")
        #expect(try pipeline.volumesAwaitingIndex(excluding: named).isEmpty)

        try h.write(vol, grown)
        try await pipeline.indexVolume(vol)
        #expect(marks(h).isEmpty)
        #expect(await tracker.interruptedVolumeIds().isEmpty)
    }

    /// An index from before version 75 keeps no file for a volume until a pass writes one.
    @Test("A volume with no record of its file isn't taken for one whose file changed, unless it's marked")
    func aVolumeWithNoRecordOfItsFile() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        #expect(h.raw("UPDATE volume_structures SET file_blob_sha1 = NULL, file_size_bytes = NULL") == SQLITE_OK)
        try h.write(vol, grown)
        #expect(try h.pipeline.volumesAwaitingIndex(excluding: []).isEmpty)
        #expect(await h.pipeline.finishIndexing(of: [vol]).isEmpty)
        IndexingPipeline.markFileReplaced(vol, in: h.volumesDir)
        #expect(await h.pipeline.finishIndexing(of: try h.pipeline.volumesAwaitingIndex(excluding: [])) == [vol])
    }

    @Test("A volume that's removed takes its mark with it")
    func aRemovedVolumeTakesItsMark() async throws {
        let h = try Harness()
        try h.write(vol, base)
        _ = try await h.index(vol)
        for volume in [vol, "frus1981-88v16"] { IndexingPipeline.markFileReplaced(volume, in: h.volumesDir) }
        try await h.pipeline.removeVolume(vol)
        #expect(marks(h) == ["frus1981-88v16"])
    }
}

// MARK: - IndexedVolumeFileTests

/// The file each volume was indexed from (#1909, index version 75): the git blob SHA-1 of the
/// bytes its store pass parsed and their length, on the `volume_structures` row that records the
/// pass finished (#1566).
///
/// Every case indexes through the real `indexVolume(_:)` or `indexAllVolumes()` and reads the
/// record back through the pipeline's own `indexedVolumeFiles()`, or through a read-only open of a
/// copy made as an export's is, which is how FRUS Explorer Light reads it. The expected hashes are
/// git's (`git hash-object` of the fixture's bytes), not the kit's function run a second time, so
/// they also pin that the record is the hash GitHub reports for the same file.
///
/// Version history:
///   1.0 — 2026-11-17 (#1909): initial implementation
@Suite("FRUSCoreKit — the file each volume was indexed from (#1909)")
struct IndexedVolumeFileTests {

    /// The volume most cases index.
    private static let volumeId = "frus1970v01"

    /// A volume of `documents` documents, each holding `text`. One line after the XML
    /// declaration, so the bytes, and the hashes pinned below, are the same on every platform.
    private static func volumeBytes(_ text: String, documents: Int = 1) -> Data {
        let divs = (1...documents).map { n in
            "<div type=\"document\" xml:id=\"d\(n)\" n=\"\(n)\"><head>\(n). Telegram</head><p>\(text)</p></div>"
        }.joined()
        return Data(("<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
                     + "<TEI xmlns=\"http://www.tei-c.org/ns/1.0\"><text><body>"
                     + "<div type=\"compilation\" xml:id=\"comp1\">\(divs)</div></body></text></TEI>\n").utf8)
    }

    /// `git hash-object` of `volumeBytes("First text.")`, 245 bytes.
    private static let firstSHA = "a5f54507456b6fbca376afab4af69a1ba4e64604"
    /// `git hash-object` of `volumeBytes("Second text, a little longer.")`, 263 bytes.
    private static let secondSHA = "b66b8c9132b9c652c4b9f53bcc30e98996d1640a"

    /// The record of `firstSHA`'s bytes as `volumeId`, or another volume.
    private static func first(_ volumeId: String = volumeId) -> IndexedVolumeFile {
        IndexedVolumeFile(volumeId: volumeId, blobSHA1: firstSHA, sizeBytes: 245)
    }

    /// The record of `secondSHA`'s bytes as `volumeId`, or another volume.
    private static func second(_ volumeId: String = volumeId) -> IndexedVolumeFile {
        IndexedVolumeFile(volumeId: volumeId, blobSHA1: secondSHA, sizeBytes: 263)
    }

    /// A folder holding a `volumes` folder and an index, with a read-write pipeline over them.
    private struct Harness {
        let volumes: URL
        let database: URL
        let pipeline: IndexingPipeline

        init(dir: URL) throws {
            volumes = dir.appendingPathComponent("volumes", isDirectory: true)
            try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
            database = dir.appendingPathComponent("built.db")
            pipeline = try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: database),
                                            databaseURL: database, volumesDirectory: volumes,
                                            resources: .none, defaults: InMemoryIndexingStampStore())
        }

        /// Writes `bytes` as `volumeId`'s file, replacing it as a download or an update does.
        func write(_ bytes: Data, as volumeId: String = IndexedVolumeFileTests.volumeId) throws {
            try bytes.write(to: volumes.appendingPathComponent("\(volumeId).xml"), options: .atomic)
        }
    }

    /// A temporary directory for `body`, removed after it.
    private func withTempDir<T>(_ body: (URL) async throws -> T) async throws -> T {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSIndexedFile-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        return try await body(dir)
    }

    /// Copies the index at `built` page for page with SQLite's backup API, out of write-ahead-log
    /// mode, into a folder of its own, as Export Research Database… makes its copy before any strip.
    private func exportCopy(of built: URL, in dir: URL) throws -> URL {
        let folder = dir.appendingPathComponent("export", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let copy = folder.appendingPathComponent("frus.db")
        var source: OpaquePointer?, target: OpaquePointer?
        try #require(sqlite3_open_v2(built.path, &source, SQLITE_OPEN_READONLY, nil) == SQLITE_OK)
        try #require(sqlite3_open_v2(copy.path, &target, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE, nil) == SQLITE_OK)
        let backup = try #require(sqlite3_backup_init(target, "main", source, "main"))
        #expect(sqlite3_backup_step(backup, -1) == SQLITE_DONE)
        sqlite3_backup_finish(backup)
        #expect(sqlite3_exec(target, "PRAGMA journal_mode=DELETE", nil, nil, nil) == SQLITE_OK)
        #expect(sqlite3_close(target) == SQLITE_OK && sqlite3_close(source) == SQLITE_OK)
        try? FileManager.default.removeItem(at: folder.appendingPathComponent("frus.db-shm"))
        return copy
    }

    /// Runs `sql` on its own connection to `database`.
    private func exec(_ database: URL, _ sql: String) throws {
        var db: OpaquePointer?
        try #require(sqlite3_open_v2(database.path, &db, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK)
        defer { sqlite3_close(db) }
        var message: UnsafeMutablePointer<CChar>?
        let rc = sqlite3_exec(db, sql, nil, nil, &message)
        let text = message.map { String(cString: $0) } ?? ""
        sqlite3_free(message)
        try #require(rc == SQLITE_OK, "\(text)")
    }

    @Test("A volume's record is git's blob SHA-1 of the file indexed and its size, which the corrections check computes too")
    func theRecordIsTheGitBlobOfTheFileIndexed() async throws {
        try await withTempDir { dir in
            let h = try Harness(dir: dir)
            let bytes = Self.volumeBytes("First text.")
            try h.write(bytes)
            #expect(try h.pipeline.indexedVolumeFile(forVolumeId: Self.volumeId) == nil, "nothing is indexed yet")
            try await h.pipeline.indexVolume(Self.volumeId)

            #expect(try h.pipeline.indexedVolumeFile(forVolumeId: Self.volumeId) == Self.first())
            #expect(try h.pipeline.indexedVolumeFiles() == [Self.first()])
            // The corrections check's own function over the file on disk gives the same hash, so
            // the app may read the index for it, and a host hashing a mounted file compares the two.
            let onDisk = try Data(contentsOf: h.volumes.appendingPathComponent("\(Self.volumeId).xml"))
            #expect(onDisk == bytes)
            #expect(VolumeUpdateChecker.gitBlobSHA1(for: onDisk) == Self.firstSHA)
            #expect(try await h.pipeline.document(forDocumentId: "d1", inVolume: Self.volumeId)?.header
                    == "1. Telegram", "the bytes hashed were parsed and stored")
            #expect(try h.pipeline.indexedVolumeFile(forVolumeId: "frus1970v99") == nil)
        }
    }

    @Test("A changed file indexed again replaces its record, by one volume's pass or the whole index's")
    func aChangedFileIndexedAgainReplacesItsRecord() async throws {
        try await withTempDir { dir in
            let h = try Harness(dir: dir)
            try h.write(Self.volumeBytes("First text."))
            try await h.pipeline.indexVolume(Self.volumeId)
            #expect(try h.pipeline.indexedVolumeFile(forVolumeId: Self.volumeId) == Self.first())

            try h.write(Self.volumeBytes("Second text, a little longer."))
            try await h.pipeline.indexVolume(Self.volumeId)
            #expect(try h.pipeline.indexedVolumeFiles() == [Self.second()], "one record a volume, the last pass's")

            // The batch pass, the launch's re-index at a new version, records each volume it stores.
            try h.write(Self.volumeBytes("First text."))
            try h.write(Self.volumeBytes("Second text, a little longer."), as: "frus1970v02")
            try await h.pipeline.indexAllVolumes()
            #expect(try h.pipeline.indexedVolumeFiles() == [Self.first(), Self.second("frus1970v02")])
        }
    }

    @Test("Removing a volume removes its record, and removing every volume removes every record")
    func removingAVolumeRemovesItsRecord() async throws {
        try await withTempDir { dir in
            let h = try Harness(dir: dir)
            try h.write(Self.volumeBytes("First text."))
            try h.write(Self.volumeBytes("Second text, a little longer."), as: "frus1970v02")
            try await h.pipeline.indexAllVolumes()
            #expect(try h.pipeline.indexedVolumeFiles().count == 2)

            try await h.pipeline.removeVolume(Self.volumeId)
            #expect(try h.pipeline.indexedVolumeFile(forVolumeId: Self.volumeId) == nil)
            #expect(try h.pipeline.indexedVolumeFiles() == [Self.second("frus1970v02")])

            try await h.pipeline.removeAllVolumesFromIndex()
            #expect(try h.pipeline.indexedVolumeFiles().isEmpty)
        }
    }

    @Test("A pass cut short leaves no record, not the last pass's, and the pass that finishes it records the file")
    func aPassCutShortLeavesNoRecord() async throws {
        try await withTempDir { dir in
            let h = try Harness(dir: dir)
            try h.write(Self.volumeBytes("First text."))
            try await h.pipeline.indexVolume(Self.volumeId)
            #expect(try h.pipeline.indexedVolumeFile(forVolumeId: Self.volumeId) == Self.first())

            // A corrected file of three documents, whose pass stops after its first batch, as a
            // quit leaves one (#1566). The old record would name a file the index no longer holds
            // whole, so it must go with the row that says the pass finished.
            let corrected = Self.volumeBytes("Corrected text.", documents: 3)
            try h.write(corrected)
            await h.pipeline.setTestBatchSize(1)
            await h.pipeline.setStopsBetweenBatchesWhenCancelled(true)
            await h.pipeline.setDocumentBatchStoredTestHook { _, batch in
                if batch == 1 { withUnsafeCurrentTask { $0?.cancel() } }
            }
            let pipeline = h.pipeline
            let pass = Task { try await pipeline.indexVolume(Self.volumeId) }
            await #expect(throws: CancellationError.self) { try await pass.value }
            #expect(try h.pipeline.isStoreUnfinished(Self.volumeId))
            #expect(try h.pipeline.indexedVolumeFile(forVolumeId: Self.volumeId) == nil)
            #expect(try h.pipeline.indexedVolumeFiles().isEmpty)

            await h.pipeline.setDocumentBatchStoredTestHook(nil)
            #expect(await h.pipeline.finishIndexing(of: [Self.volumeId]) == [Self.volumeId])
            #expect(try h.pipeline.indexedVolumeFile(forVolumeId: Self.volumeId)
                    == IndexedVolumeFile(volumeId: Self.volumeId,
                                         blobSHA1: VolumeUpdateChecker.gitBlobSHA1(for: corrected),
                                         sizeBytes: corrected.count))
        }
    }

    @Test("Both read-only opens read the records the index holds: an export's copy, immutable, and the live index beside its writer")
    func theReadOnlyOpensReadTheRecords() async throws {
        try await withTempDir { dir in
            let h = try Harness(dir: dir)
            try h.write(Self.volumeBytes("First text."))
            try h.write(Self.volumeBytes("Second text, a little longer."), as: "frus1970v02")
            try await h.pipeline.indexAllVolumes()
            let written = try h.pipeline.indexedVolumeFiles()
            #expect(written == [Self.first(), Self.second("frus1970v02")])

            // FRUS Explorer Light's server, serving an export.
            let copy = try exportCopy(of: h.database, in: dir)
            let exported = try IndexingPipeline(readingIndexAt: copy, fts5Store: try FTS5Store(readingDatabaseAt: copy),
                                                resources: .none)
            #expect(exported.isReadOnly)
            #expect(try exported.indexedVolumeFiles() == written)
            #expect(try exported.indexedVolumeFile(forVolumeId: "frus1970v02") == Self.second("frus1970v02"))

            // Its Standalone server, reading the index its indexing job writes.
            let live = try IndexingPipeline(readingLiveIndexAt: h.database,
                                            fts5Store: try FTS5Store(readingLiveDatabaseAt: h.database),
                                            resources: .none)
            #expect(try live.indexedVolumeFiles() == written)
            try h.write(Self.volumeBytes("Second text, a little longer."))
            try await h.pipeline.indexVolume(Self.volumeId)
            #expect(try live.indexedVolumeFile(forVolumeId: Self.volumeId) == Self.second(),
                    "the live open reads what the writer committed after it opened")
        }
    }

    @Test("An index from before version 75 holds no record: read-only it answers with none, and a read-write open adds the columns empty")
    func anIndexFromBeforeVersion75HoldsNoRecord() async throws {
        try await withTempDir { dir in
            let h = try Harness(dir: dir)
            try h.write(Self.volumeBytes("First text."))
            try await h.pipeline.indexVolume(Self.volumeId)
            // The table as version 74 and earlier wrote it.
            try exec(h.database, """
                CREATE TABLE volume_structures_74 (volume_id TEXT PRIMARY KEY, structure_json TEXT NOT NULL);
                INSERT INTO volume_structures_74 SELECT volume_id, structure_json FROM volume_structures;
                DROP TABLE volume_structures;
                ALTER TABLE volume_structures_74 RENAME TO volume_structures;
                """)

            // An export from before 75, opened read-only, where no migration runs: no record, and
            // no error, so a host compares every volume as it did before.
            let copy = try exportCopy(of: h.database, in: dir)
            let exported = try IndexingPipeline(readingIndexAt: copy, fts5Store: try FTS5Store(readingDatabaseAt: copy),
                                                resources: .none)
            #expect(try exported.indexedVolumeFiles().isEmpty)
            #expect(try exported.indexedVolumeFile(forVolumeId: Self.volumeId) == nil)
            #expect(try !exported.isStoreUnfinished(Self.volumeId), "the volume's pass still reads as finished")

            // The app's own open migrates the table: the columns are there, empty until the
            // version's re-index writes the row again.
            let reopened = try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: h.database),
                                                databaseURL: h.database, volumesDirectory: h.volumes,
                                                resources: .none, defaults: InMemoryIndexingStampStore())
            #expect(try reopened.indexedVolumeFiles().isEmpty)
            try await reopened.indexVolume(Self.volumeId)
            #expect(try reopened.indexedVolumeFiles() == [Self.first()])
        }
    }

    @Test("A volume's bytes parse as its file does: the same documents, text, hashes, people, terms, sources and outline")
    func theBytesParseAsTheFileDoes() async throws {
        try await withTempDir { dir in
            let url = dir.appendingPathComponent("frus1969-76v99.xml")
            try Data("""
                <?xml version="1.0" encoding="UTF-8"?>
                <TEI xmlns="http://www.tei-c.org/ns/1.0">
                  <teiHeader><fileDesc><titleStmt><title>Fixture</title></titleStmt>
                  <publicationStmt><date type="publication-date">2010</date></publicationStmt>
                  <sourceDesc><p>Fixture</p></sourceDesc></fileDesc></teiHeader>
                  <text>
                    <front>
                      <div type="section" subtype="sources" xml:id="sources"><head>Sources</head>
                        <list><item><hi rend="strong">Central Intelligence Agency</hi>
                          <list><item>Job 79–R01012A (Registry of National Intelligence Estimates)</item></list>
                        </item></list>
                      </div>
                      <div type="section" subtype="terms" xml:id="terms"><head>Abbreviations and Terms</head>
                        <list><item><term xml:id="t_NSC1">NSC</term>, National Security Council</item></list>
                      </div>
                      <div type="section" subtype="persons" xml:id="persons"><head>Persons</head>
                        <list><item><persName xml:id="p_KHA1">Kissinger, Henry A.</persName>, Assistant to the President</item></list>
                      </div>
                    </front>
                    <body><div type="compilation" xml:id="comp1"><head>Arms Control</head>
                      <pb n="1" xml:id="pg_1"/>
                      <div type="document" xml:id="d1" n="1"><head>1. Memorandum From <persName corresp="#p_KHA1">Kissinger</persName><note n="1" type="source" xml:id="d1fn1">Source: Central Intelligence Agency, Job 79–R01012A, Box 1. Secret.</note></head>
                        <dateline><placeName>Washington</placeName>, <date when="1970-03-02">March 2, 1970</date>.</dateline>
                        <p>The <gloss target="#t_NSC1">NSC</gloss> met; see <ref target="#d2">Document 2</ref>.<note n="2" xml:id="d1fn2">A footnote, “quoted” &amp; escaped.</note></p>
                        <pb n="2" xml:id="pg_2"/>
                        <p>Text continues on page 2.</p></div>
                      <div type="document" xml:id="d2" n="2"><head>2. Telegram</head><p>Short.</p></div>
                    </div></body>
                  </text>
                </TEI>
                """.utf8).write(to: url)
            let parser = FRUSDocumentParser()
            let fromFile = try await parser.parseVolumeFull(volumeURL: url)
            let fromBytes = try await parser.parseVolumeFull(volumeData: try Data(contentsOf: url),
                                                             named: url.lastPathComponent)

            func documents(_ result: VolumeFullParseResult) -> [String] {
                result.documents.map { doc in
                    [doc.documentId, doc.printedNumber ?? "-", doc.startPage.map(String.init(describing:)) ?? "-",
                     doc.isFrontMatter ? "front" : "body",
                     IndexingPipeline.extractHeader(from: doc.nodes),
                     IndexingPipeline.extractDateline(from: doc.nodes) ?? "-",
                     IndexingPipeline.extractSourceNote(from: doc.nodes) ?? "-",
                     IndexingPipeline.extractBodyText(from: doc.nodes),
                     IndexingPipeline.bodyHash(for: doc)].joined(separator: " | ")
                }
            }
            // The two documents, and the front matter's sections the parse keeps as rows of their own.
            #expect(Set(["d1", "d2"]).isSubset(of: fromFile.documents.map(\.documentId)),
                    "\(fromFile.documents.map(\.documentId))")
            #expect(documents(fromBytes) == documents(fromFile))
            #expect(String(describing: fromBytes.persons) == String(describing: fromFile.persons))
            #expect(String(describing: fromBytes.terms) == String(describing: fromFile.terms))
            #expect(String(describing: fromBytes.volumeSources) == String(describing: fromFile.volumeSources))
            #expect(fromFile.volumeSources.contains { $0.jobNumber != nil }, "the fixture's Sources hold a job")
            #expect(fromBytes.structureSections == fromFile.structureSections)
        }
    }
}

// MARK: - DamagedIndexFile

/// Damages an index as a failing disk does, for a test: one page in its middle, so that the index still opens (L173).
enum DamagedIndexFile {

    /// Copies the index at `index` to `copy`, and writes over the first page of `table` in the copy, and over those of its
    /// indexes where `withItsIndexes` says to (L210): a read that an index answers by itself never comes to the table's own.
    ///
    /// What is still in the write-ahead log goes into the file first, so nothing may be in the middle of reading the index.
    /// With no `table` the copy is sound.
    static func make(from index: URL, at copy: URL, ruining table: String?, withItsIndexes: Bool = false) throws {
        var db: OpaquePointer?
        defer { sqlite3_close(db) }
        let opened = sqlite3_open(index.path, &db)
        try #require(opened == SQLITE_OK)
        /// The numbers `sql` answers with, at least one.
        func numbers(_ sql: String) throws -> [Int] {
            var statement: OpaquePointer?
            defer { sqlite3_finalize(statement) }
            try #require(sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK)
            var numbers: [Int] = []
            while sqlite3_step(statement) == SQLITE_ROW { numbers.append(Int(sqlite3_column_int64(statement, 0))) }
            try #require(!numbers.isEmpty, "\(sql) answers nothing")
            return numbers
        }
        try #require(try numbers("PRAGMA wal_checkpoint(TRUNCATE)") == [0], "something is reading the index")
        let pages = try table.map {
            try numbers("SELECT rootpage FROM sqlite_master WHERE \(withItsIndexes ? "tbl_name" : "name") = '\($0)' AND rootpage > 0")
        } ?? []
        let size = try numbers("PRAGMA page_size")[0]
        try FileManager.default.copyItem(at: index, to: copy)
        let file = try FileHandle(forWritingTo: copy)
        defer { try? file.close() }
        for page in pages {
            try file.seek(toOffset: UInt64((page - 1) * size))
            try file.write(contentsOf: Data(repeating: 0xA5, count: size))
        }
    }

    /// Whether SQLite finds the index at `url` sound.
    ///
    /// A check that SQLite won't prepare counts as damage (#2433). With the first page of `frus_documents_data` ruined, the
    /// web edition's SQLite, 3.45.1, can't open the text index and won't prepare one; the Mac's prepares it, and the check
    /// names the damage.
    static func isSound(_ url: URL) throws -> Bool {
        var db: OpaquePointer?, statement: OpaquePointer?
        defer { sqlite3_finalize(statement); sqlite3_close(db) }
        try #require(sqlite3_open(url.path, &db) == SQLITE_OK)
        guard sqlite3_prepare_v2(db, "PRAGMA quick_check(1)", -1, &statement, nil) == SQLITE_OK,
              sqlite3_step(statement) == SQLITE_ROW else { return false }
        return sqlite3_column_text(statement, 0).map { String(cString: $0) } == "ok"
    }

    /// The first column of every row `sql` gives over the index at `url`, through a connection of its own.
    @discardableResult
    static func rows(_ sql: String, in url: URL) throws -> [String] {
        var db: OpaquePointer?, statement: OpaquePointer?
        defer { sqlite3_finalize(statement); sqlite3_close(db) }
        try #require(sqlite3_open(url.path, &db) == SQLITE_OK)
        try #require(sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK, "\(String(cString: sqlite3_errmsg(db)))")
        var rows: [String] = []
        while sqlite3_step(statement) == SQLITE_ROW {
            rows.append(sqlite3_column_text(statement, 0).map { String(cString: $0) } ?? "NULL")
        }
        return rows
    }
}

// MARK: - DamagedIndexTests

/// The wipe Rebuild From Scratch and Erase Everything share, over an index that opens but is damaged inside (L173).
///
/// ## What broke
/// `removeAllVolumesFromIndex()` reads each page it frees, so a ruined page in a table it empties stopped it: the
/// reader was told that none of their volumes could be indexed, however often they tried. A ruined page in a table it
/// leaves alone let it finish, and then stopped the writes after it.
///
/// ## What these drive
/// An index of two volumes made by the pipeline, a copy of it with one page overwritten, the wipe, and the pass over
/// the volumes that follows it. The store is open from before the wipe to the end, as the app's is.
///
/// Version history:
///   1.0 — 2026-12-22 (L173): initial implementation
///   1.1 — 2026-12-26 (#2433): a check that SQLite won't prepare counts as damage, since the web edition's older SQLite
///         prepares none where the page is `frus_documents_data`'s
@Suite("FRUSCoreKit — wiping an index that is damaged inside (L173)")
struct DamagedIndexTests {

    /// The volumes in the index.
    private static let volumeIds = ["frus1958-60v01", "frus1958-60v02"]

    /// A folder with two volumes and their index, which holds what a wipe keeps too: the names of two tags, and a
    /// document that an update changed and the reader has looked at since.
    private final class Library {
        let folder: URL
        let volumes: URL
        let index: URL
        /// The people browser's stamps and the rest, which outlive an index as the app's settings do.
        let stamps = InMemoryIndexingStampStore()

        init() async throws {
            folder = FileManager.default.temporaryDirectory
                .appendingPathComponent("damaged-index-\(UUID().uuidString)", isDirectory: true)
            volumes = folder.appendingPathComponent("volumes", isDirectory: true)
            index = folder.appendingPathComponent("frus.db")
            try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
            for volumeId in DamagedIndexTests.volumeIds { try write(volumeId, saying: "Nothing to report.") }
            let pipeline = try open(index).pipeline
            try await pipeline.indexAllVolumes()
            try write(DamagedIndexTests.volumeIds[0], saying: "Much to report.")
            try await pipeline.indexVolume(DamagedIndexTests.volumeIds[0])
            try #require(try await pipeline.markDocumentRevisionReviewed(volumeId: DamagedIndexTests.volumeIds[0],
                                                                         documentId: "d2"))
            try await pipeline.replaceUserTagNames([(id: "t1", name: "Escalation"), (id: "t2", name: "Back channels")])
            try #require(try await pipeline.consolidatePersonRollupIfNeeded())
        }

        deinit { try? FileManager.default.removeItem(at: folder) }

        /// Writes a volume of two documents and two people, whose second document says `words`.
        private func write(_ volumeId: String, saying words: String) throws {
            let xml = """
                <?xml version="1.0" encoding="UTF-8"?>
                <TEI xmlns="http://www.tei-c.org/ns/1.0">
                  <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt>
                  <publicationStmt><date>1990</date></publicationStmt>
                  <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
                  <text>
                    <front><div type="section" subtype="index" xml:id="persons"><head>Persons</head><list>
                      <item><persName xml:id="p_HCA1">Herter, Christian A.</persName>, Secretary of State</item>
                      <item><persName xml:id="p_DCD1">Dillon, C. Douglas</persName>, Under Secretary of State</item>
                    </list></div></front>
                    <body><div type="compilation" xml:id="comp1">
                      <div type="document" xml:id="d1" n="1"><head>1. Telegram</head>
                        <p><persName corresp="#p_HCA1">Herter</persName> saw the ambassador. See <ref target="#d2">Document 2</ref>.</p></div>
                      <div type="document" xml:id="d2" n="2"><head>2. Letter</head>
                        <p>\(words) <persName corresp="#p_DCD1">Dillon</persName></p></div>
                    </div></body>
                  </text>
                </TEI>
                """
            try Data(xml.utf8).write(to: volumes.appendingPathComponent("\(volumeId).xml"))
        }

        /// Opens the index at `url` as a launch does.
        func open(_ url: URL) throws -> (store: FTS5Store, pipeline: IndexingPipeline) {
            let store = try FTS5Store(databaseURL: url)
            return (store, try IndexingPipeline(fts5Store: store, databaseURL: url, volumesDirectory: volumes,
                                                resources: .none, defaults: stamps))
        }
    }

    /// Tables the wipe empties, the text indexes' own among them, and the four it leaves alone.
    @Test("The wipe leaves a sound index with what no volume's file can give back in it, and the volumes fill it again",
          arguments: ["document_cache", "cross_references", "persons", "volume_structures", "frus_documents_data",
                      "user_content_idx", "document_revisions", "user_tags", "person_rollup", "person_rollup_member"])
    func theWipeMendsTheIndex(ruined table: String) async throws {
        let library = try await Library()
        let changed = try await library.open(library.index).pipeline
            .documentRevision(volumeId: Self.volumeIds[0], documentId: "d2")
        try #require(changed?.changeKind == "body" && changed?.reviewedAt != nil)
        let damaged = library.folder.appendingPathComponent("damaged.db")
        try DamagedIndexFile.make(from: library.index, at: damaged, ruining: table)
        try #require(try !DamagedIndexFile.isSound(damaged), "the page isn't ruined")

        // It opens, which sets it apart from an index damaged at its start. A search before the wipe has the store
        // hold what it read of the old text index.
        let (store, pipeline) = try library.open(damaged)
        let ambassador = FTS5Query(keywords: ["ambassador"])
        _ = try? await store.searchCount(query: ambassador)

        try await pipeline.removeAllVolumesFromIndex()
        #expect(try DamagedIndexFile.rows("PRAGMA integrity_check", in: damaged) == ["ok"], "the wipe left the index damaged")
        #expect(try pipeline.allIndexedVolumeIds().isEmpty)
        #expect(try await store.searchCount(query: ambassador) == 0, "the store goes on finding what was wiped")

        try await pipeline.indexAllVolumes()
        #expect(try pipeline.allIndexedVolumeIds() == Set(Self.volumeIds), "not every volume could be indexed")
        #expect(try await store.searchCount(query: ambassador) == 2)

        let kept = try await pipeline.documentRevision(volumeId: Self.volumeIds[0], documentId: "d2")
        if table == "document_revisions" {
            #expect(kept != nil && kept?.changeKind == nil, "a list that can't be read starts over")
        } else {
            #expect(kept == changed, "the list of documents that an update changed is lost")
        }
        #expect(try DamagedIndexFile.rows("SELECT name FROM user_tags ORDER BY name", in: damaged)
                == (table == "user_tags" ? [] : ["Back channels", "Escalation"]))

        #expect(try await pipeline.consolidatePersonRollupIfNeeded(), "nothing makes the people browser's list again")
        #expect(try DamagedIndexFile.rows("SELECT COUNT(*) FROM person_rollup_member", in: damaged) == ["4"])
        #expect(try DamagedIndexFile.rows("PRAGMA integrity_check", in: damaged) == ["ok"])
    }

    @Test("A sound index is emptied where it is, and no new one is written over it")
    func aSoundIndexIsNotWrittenOver() async throws {
        let library = try await Library()
        let (_, pipeline) = try library.open(library.index)
        // A new index would not have it.
        try DamagedIndexFile.rows("CREATE TABLE mark (a)", in: library.index)
        try await pipeline.removeAllVolumesFromIndex()
        #expect(try pipeline.allIndexedVolumeIds().isEmpty)
        #expect(try DamagedIndexFile.rows("SELECT name FROM sqlite_master WHERE name = 'mark'", in: library.index) == ["mark"])
    }

    /// As a full disk stops one.
    @Test("A wipe that something other than damage stops says so, and the index is not written over")
    func whatIsNotDamageStopsTheWipe() async throws {
        let library = try await Library()
        let (_, pipeline) = try library.open(library.index)
        try DamagedIndexFile.rows("""
            CREATE TRIGGER stop BEFORE DELETE ON document_cache BEGIN SELECT RAISE(ABORT, 'Stopped.'); END
            """, in: library.index)
        let error = await #expect(throws: IndexingError.self) { try await pipeline.removeAllVolumesFromIndex() }
        if case .sqliteError(let code, _)? = error {
            #expect(code & 0xFF == SQLITE_CONSTRAINT)
        } else {
            Issue.record("the wipe was stopped by \(String(describing: error))")
        }
        #expect(try pipeline.allIndexedVolumeIds() == Set(Self.volumeIds))
        #expect(try DamagedIndexFile.rows("SELECT name FROM sqlite_master WHERE name = 'stop'", in: library.index) == ["stop"])
    }

    @Test("Damage is what SQLite calls damage, and nothing that passes or that a new index would not mend", arguments: [
        (SQLITE_CORRUPT, true), (SQLITE_CORRUPT | (1 << 8), true), (SQLITE_NOTADB, true),
        (SQLITE_BUSY, false), (SQLITE_BUSY | (2 << 8), false), (SQLITE_LOCKED, false), (SQLITE_NOMEM, false),
        (SQLITE_READONLY, false), (SQLITE_IOERR, false), (SQLITE_IOERR | (1 << 8), false), (SQLITE_FULL, false),
        (SQLITE_CANTOPEN, false), (SQLITE_CONSTRAINT, false),
    ])
    func whatIsDamage(_ code: Int32, _ isDamage: Bool) {
        #expect(IndexingPipeline.isDamage(IndexingError.sqliteError(code: code, message: "")) == isDamage)
        #expect(!IndexingPipeline.isDamage(IndexingError.volumeNotFound(volumeId: Self.volumeIds[0])))
    }
}

// MARK: - IndexVacuumTests

/// An index made smaller while it is open, as Compact Database, the removal of several volumes and a reset do it (L173).
///
/// ## What broke
/// The smaller index is written to the write-ahead log, which SQLite copies into the file by itself only past a thousand
/// pages. After a reset the file kept its size, and in it the words of the reader's notes. After Compact Database a large
/// index had a log as big as itself beside it, and took up more room than before.
///
/// Version history:
///   1.0 — 2026-12-22 (L173, the owner's answer 830): initial implementation
@Suite("FRUSCoreKit — an index made smaller while it is open (L173)")
struct IndexVacuumTests {

    @Test("The index and its log take up no more room than what is left in it", arguments: [0, 6])
    func theRoomIsGivenBack(megabytesLeft: Int) async throws {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("vacuumed-index-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let index = folder.appendingPathComponent("frus.db")
        let store = try FTS5Store(databaseURL: index)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: index, volumesDirectory: folder,
                                            resources: .none, defaults: InMemoryIndexingStampStore())
        /// The index's file and its log, as they are on the disk.
        func onDisk() throws -> [Data] {
            try ["", "-wal"].map { try Data(contentsOf: URL(fileURLWithPath: index.path + $0)) }
        }

        // Ten megabytes in ten rows, of which some are deleted.
        try DamagedIndexFile.rows("CREATE TABLE notes (words TEXT)", in: index)
        try DamagedIndexFile.rows("""
            INSERT INTO notes WITH RECURSIVE n (i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n WHERE i < 10)
            SELECT replace(hex(zeroblob(50000)), '00', 'a quixotic proposal ') FROM n
            """, in: index)
        try DamagedIndexFile.rows("DELETE FROM notes WHERE rowid > \(megabytesLeft)", in: index)
        try #require(try onDisk().map(\.count).reduce(0, +) > 10_000_000)

        #expect(try await pipeline.vacuumIndex())
        let left = try onDisk(), size = left.map(\.count).reduce(0, +)
        #expect(size < (megabytesLeft + 1) * 1_000_000, "the file has \(left[0].count) bytes, and the log \(left[1].count)")
        if megabytesLeft == 0 {
            #expect(left.allSatisfy { $0.range(of: Data("quixotic".utf8)) == nil }, "what was deleted is still on the disk")
        }
        #expect(try DamagedIndexFile.rows("SELECT COUNT(*) FROM notes", in: index) == ["\(megabytesLeft)"])
    }

    /// The log can't be written back over pages that something is still reading, and SQLite says so in an answer and not as an
    /// error. A reset that took it for done would leave what it deleted in the file, and say nothing (row L198, issue 2357).
    @Test("While something reads the index, what was deleted stays in its file, and the call says so")
    func aReaderKeepsWhatWasDeleted() async throws {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("vacuumed-index-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let index = folder.appendingPathComponent("frus.db")
        let store = try FTS5Store(databaseURL: index)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: index, volumesDirectory: folder,
                                            resources: .none, defaults: InMemoryIndexingStampStore())
        func holdsTheWord() throws -> Bool { try Data(contentsOf: index).range(of: Data("quixotic".utf8)) != nil }
        try DamagedIndexFile.rows("CREATE TABLE notes (words TEXT)", in: index)
        try DamagedIndexFile.rows("INSERT INTO notes VALUES (replace(hex(zeroblob(50000)), '00', 'a quixotic proposal '))", in: index)
        try await pipeline.vacuumIndex()
        try #require(try holdsTheWord())
        try DamagedIndexFile.rows("DELETE FROM notes", in: index)

        var reader: OpaquePointer?
        defer { sqlite3_close(reader) }
        try #require(sqlite3_open(index.path, &reader) == SQLITE_OK)
        try #require(sqlite3_exec(reader, "BEGIN; SELECT COUNT(*) FROM notes", nil, nil, nil) == SQLITE_OK)
        #expect(!(try await pipeline.vacuumIndex()), "the reset would say that the index was cleared")
        #expect(try holdsTheWord(), "precondition: the reader kept the log from being written back")

        try #require(sqlite3_exec(reader, "COMMIT", nil, nil, nil) == SQLITE_OK)
        #expect(try await pipeline.vacuumIndex())
        #expect(!(try holdsTheWord()))
    }
}
