// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif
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
#if canImport(CoreGraphics)
import CoreGraphics
#endif

// MARK: - PersonAnalyticsQueryTests

/// Query-layer tests for the CA-5 person-analytics read path in `PersonMentionStore`:
/// `topPeopleByMentions`, `datedDocumentsInTaggedVolumesByYear`, and `mentioningDocumentTrajectories`.
/// Its fields for a name ask `peopleMatchingName`, which `PersonFilterIndexTests` covers.
///
/// Each test builds a fresh SQLite database (schema seeded via `IndexingPipeline`) and
/// inserts `person_mentions`, `person_rollup(_member)`, and `document_dates` fixtures
/// directly, so the joins are exercised against a real database.
///
/// Version history:
///   1.0 — CA-5 (analytics CA-track): initial implementation
struct PersonAnalyticsQueryTests {

    private func makeFixture() throws -> (dir: URL, dbURL: URL, store: PersonMentionStore) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSPersonAnalytics-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)

        let fts5 = try FTS5Store(databaseURL: dbURL)
        _ = try IndexingPipeline(
            fts5Store: fts5,
            databaseURL: dbURL,
            volumesDirectory: volDir,
            concurrencyLimit: 1
        )
        let store = try PersonMentionStore(databaseURL: dbURL)
        return (dir, dbURL, store)
    }

    /// The entry that a table's last column gives, and an axis tells two people of one name apart by (row L194).
    @Test("A person's main entry is the one that most documents name them by, and the first volume's among equals")
    func mainEntries() async throws {
        let (dir, dbURL, store) = try makeFixture()
        defer { try? FileManager.default.removeItem(at: dir) }
        insertRollup(dbURL, rollupId: 1, canonicalName: "Fish, Hamilton", mentionCount: 3, members: [("v1", "p_A"), ("v2", "p_B")])
        insertRollup(dbURL, rollupId: 2, canonicalName: "Fish, Hamilton", mentionCount: 2, members: [("v4", "p_D"), ("v3", "p_C")])
        insertRollup(dbURL, rollupId: 3, canonicalName: "Nobody", mentionCount: 0, members: [("v5", "p_E")])
        for (volume, document, ref) in [("v1", "d1", "p_A"), ("v2", "d1", "p_B"), ("v2", "d2", "p_B"), ("v3", "d1", "p_C"), ("v4", "d1", "p_D")] {
            insertMention(dbURL, volumeId: volume, documentId: document, ref: ref)
        }
        let entries = try await store.mainEntries(of: [2, 1, 3, 1, 99])
        #expect(entries == [1: PersonRollupAnchor(volumeId: "v2", ref: "p_B"), 2: PersonRollupAnchor(volumeId: "v3", ref: "p_C"),
                            3: PersonRollupAnchor(volumeId: "v5", ref: "p_E")], "a number no one has is left out")
        #expect(try await store.mainEntries(of: []).isEmpty)
        // With no outline to say where a volume prints its list, the address is the volume's.
        let addresses = try await PersonAnalyticsExport.entryAddresses(of: [1, 99], people: store, structures: nil)
        #expect(addresses == [1: "https://history.state.gov/historicaldocuments/v2"])
    }

    // MARK: - Raw insert helpers

    private func withDB(_ dbURL: URL, _ body: (OpaquePointer?) -> Void) {
        var db: OpaquePointer?
        sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil)
        defer { sqlite3_close_v2(db) }
        body(db)
    }

    private let TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    private func insertMention(_ dbURL: URL, volumeId: String, documentId: String, ref: String) {
        withDB(dbURL) { db in
            var stmt: OpaquePointer?
            sqlite3_prepare_v2(db, "INSERT INTO person_mentions (volume_id, document_id, person_ref) VALUES (?, ?, ?)", -1, &stmt, nil)
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_text(stmt, 1, volumeId, -1, TRANSIENT)
            sqlite3_bind_text(stmt, 2, documentId, -1, TRANSIENT)
            sqlite3_bind_text(stmt, 3, ref, -1, TRANSIENT)
            sqlite3_step(stmt)
        }
    }

    private func insertDate(_ dbURL: URL, volumeId: String, documentId: String, dateISO: String?) {
        withDB(dbURL) { db in
            var stmt: OpaquePointer?
            sqlite3_prepare_v2(db, "INSERT OR REPLACE INTO document_dates (volume_id, document_id, date_iso) VALUES (?, ?, ?)", -1, &stmt, nil)
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_text(stmt, 1, volumeId, -1, TRANSIENT)
            sqlite3_bind_text(stmt, 2, documentId, -1, TRANSIENT)
            if let d = dateISO { sqlite3_bind_text(stmt, 3, d, -1, TRANSIENT) } else { sqlite3_bind_null(stmt, 3) }
            sqlite3_step(stmt)
        }
    }

    private func insertRollup(_ dbURL: URL, rollupId: Int, canonicalName: String,
                              mentionCount: Int, members: [(volumeId: String, ref: String)]) {
        withDB(dbURL) { db in
            var s1: OpaquePointer?
            sqlite3_prepare_v2(db, """
                INSERT INTO person_rollup (rollup_id, namekey, canonical_name, mention_count)
                VALUES (?, ?, ?, ?)
                """, -1, &s1, nil)
            sqlite3_bind_int64(s1, 1, Int64(rollupId))
            sqlite3_bind_text(s1, 2, canonicalName.lowercased(), -1, TRANSIENT)
            sqlite3_bind_text(s1, 3, canonicalName, -1, TRANSIENT)
            sqlite3_bind_int64(s1, 4, Int64(mentionCount))
            sqlite3_step(s1)
            sqlite3_finalize(s1)
            for m in members {
                var s2: OpaquePointer?
                sqlite3_prepare_v2(db, "INSERT INTO person_rollup_member (volume_id, ref, rollup_id) VALUES (?, ?, ?)", -1, &s2, nil)
                sqlite3_bind_text(s2, 1, m.volumeId, -1, TRANSIENT)
                sqlite3_bind_text(s2, 2, m.ref, -1, TRANSIENT)
                sqlite3_bind_int64(s2, 3, Int64(rollupId))
                sqlite3_step(s2)
                sqlite3_finalize(s2)
            }
        }
    }

    /// Standard fixture: Kissinger (rollup 1, refs across two volumes) and Nixon (rollup 2),
    /// with dated documents in 1969/1970/1971 plus one UNDATED document.
    private func seedStandard(_ dbURL: URL) {
        insertRollup(dbURL, rollupId: 1, canonicalName: "Kissinger, Henry A.", mentionCount: 5,
                     members: [("v1", "p_KHA"), ("v2", "p_HK")])
        insertRollup(dbURL, rollupId: 2, canonicalName: "Nixon, Richard M.", mentionCount: 2,
                     members: [("v1", "p_RN")])

        // Dated documents.
        insertDate(dbURL, volumeId: "v1", documentId: "d1", dateISO: "1969-02-15")
        insertDate(dbURL, volumeId: "v1", documentId: "d2", dateISO: "1969-06-01")
        insertDate(dbURL, volumeId: "v1", documentId: "d3", dateISO: "1970-03-10")
        insertDate(dbURL, volumeId: "v2", documentId: "d4", dateISO: "1971-01-20")
        // An undated document — its mentions must be excluded from the year axis.
        insertDate(dbURL, volumeId: "v1", documentId: "dU", dateISO: nil)

        // Kissinger mentions: 1969 (d1,d2), 1970 (d3), 1971 (d4 via v2 ref), and undated (dU).
        insertMention(dbURL, volumeId: "v1", documentId: "d1", ref: "p_KHA")
        insertMention(dbURL, volumeId: "v1", documentId: "d2", ref: "p_KHA")
        insertMention(dbURL, volumeId: "v1", documentId: "d3", ref: "p_KHA")
        insertMention(dbURL, volumeId: "v2", documentId: "d4", ref: "p_HK")
        insertMention(dbURL, volumeId: "v1", documentId: "dU", ref: "p_KHA")
        // Nixon mentions: 1969 (d1), 1970 (d3).
        insertMention(dbURL, volumeId: "v1", documentId: "d1", ref: "p_RN")
        insertMention(dbURL, volumeId: "v1", documentId: "d3", ref: "p_RN")
    }

    // MARK: - Tests

    /// A volume can list one person twice, and a document of it can tag both entries. That is one document that names the
    /// person: 693 documents of the series are so, and until row L176 the ranking and the lines counted each twice (the
    /// owner's answer 838).
    @Test("A document that tags two entries of one person counts once, in the ranking and in the lines")
    func twoEntriesOfOnePersonCountOnce() async throws {
        let (dir, dbURL, store) = try makeFixture()
        defer { try? FileManager.default.removeItem(at: dir) }
        insertRollup(dbURL, rollupId: 1, canonicalName: "Johnson, Ural Alexis", mentionCount: 2,
                     members: [("v1", "p_JUA"), ("v1", "p_JUA_1")])
        insertDate(dbURL, volumeId: "v1", documentId: "d1", dateISO: "1969-02-15")
        insertDate(dbURL, volumeId: "v1", documentId: "d2", dateISO: "1969-06-01")
        for ref in ["p_JUA", "p_JUA_1"] { insertMention(dbURL, volumeId: "v1", documentId: "d1", ref: ref) }
        insertMention(dbURL, volumeId: "v1", documentId: "d2", ref: "p_JUA")

        let ranking = try await store.topPeopleByMentions(inYearRange: 1861...1992, limit: 10)
        #expect(ranking.map(\.mentionCount) == [2], "three rows of two documents")
        #expect(try await store.mentioningDocumentTrajectories(rollupIds: [1]) == [1: [1969: 2]])
    }

    @Test("mentioningDocumentTrajectories buckets documents by rollup and year, excluding undated ones")
    func trajectoriesBucketByYear() async throws {
        let (dir, dbURL, store) = try makeFixture()
        defer { try? FileManager.default.removeItem(at: dir) }
        seedStandard(dbURL)

        let traj = try await store.mentioningDocumentTrajectories(rollupIds: [1, 2])

        // Kissinger: 1969 → 2 (d1,d2), 1970 → 1 (d3), 1971 → 1 (d4). Undated dU excluded.
        #expect(traj[1] == [1969: 2, 1970: 1, 1971: 1])
        // Nixon: 1969 → 1 (d1), 1970 → 1 (d3).
        #expect(traj[2] == [1969: 1, 1970: 1])
        // The undated document that names Kissinger must not appear under any year.
        #expect(traj[1]?.values.reduce(0, +) == 4)  // not 5 — one document was undated
    }

    @Test("topPeopleByMentions ranks by count and respects the year range")
    func topPeopleRanksAndRespectsRange() async throws {
        let (dir, dbURL, store) = try makeFixture()
        defer { try? FileManager.default.removeItem(at: dir) }
        seedStandard(dbURL)

        // Full span 1969–1971: Kissinger 4 dated mentions, Nixon 2 → Kissinger first.
        let full = try await store.topPeopleByMentions(inYearRange: 1969...1971, limit: 10)
        #expect(full.map(\.rollupId) == [1, 2])
        #expect(full.first?.mentionCount == 4)
        #expect(full.last?.mentionCount == 2)

        // Narrow to 1971 only: only Kissinger's v2/d4 mention falls inside; Nixon absent.
        let narrow = try await store.topPeopleByMentions(inYearRange: 1971...1971, limit: 10)
        #expect(narrow.map(\.rollupId) == [1])
        #expect(narrow.first?.mentionCount == 1)

        // A range with no dated mentions → empty.
        let empty = try await store.topPeopleByMentions(inYearRange: 1980...1990, limit: 10)
        #expect(empty.isEmpty)
    }

    @Test("topPeopleByMentions honors the volume scope")
    func topPeopleHonorsVolumeScope() async throws {
        let (dir, dbURL, store) = try makeFixture()
        defer { try? FileManager.default.removeItem(at: dir) }
        seedStandard(dbURL)

        // Whole corpus (nil): Kissinger 4 dated mentions, Nixon 2.
        let all = try await store.topPeopleByMentions(inYearRange: 1969...1971, limit: 10, volumeIds: nil)
        #expect(all.map(\.rollupId) == [1, 2])
        #expect(all.first(where: { $0.rollupId == 1 })?.mentionCount == 4)

        // Scoped to v1: Kissinger's v2/d4 (1971) mention drops → 3; Nixon is entirely in v1 → 2.
        let v1 = try await store.topPeopleByMentions(inYearRange: 1969...1971, limit: 10, volumeIds: ["v1"])
        #expect(v1.map(\.rollupId) == [1, 2])
        #expect(v1.first(where: { $0.rollupId == 1 })?.mentionCount == 3)
        #expect(v1.first(where: { $0.rollupId == 2 })?.mentionCount == 2)

        // Scoped to v2: only Kissinger's v2/d4 (1971) remains → 1; Nixon has no v2 mention.
        let v2 = try await store.topPeopleByMentions(inYearRange: 1969...1971, limit: 10, volumeIds: ["v2"])
        #expect(v2.map(\.rollupId) == [1])
        #expect(v2.first?.mentionCount == 1)

        // An empty scope means "no filter" — same as nil (whole corpus).
        let emptyScope = try await store.topPeopleByMentions(inYearRange: 1969...1971, limit: 10, volumeIds: [])
        #expect(emptyScope.map(\.rollupId) == [1, 2])
    }

    @Test("mentioningDocumentTrajectories honors the volume scope")
    func trajectoriesHonorVolumeScope() async throws {
        let (dir, dbURL, store) = try makeFixture()
        defer { try? FileManager.default.removeItem(at: dir) }
        seedStandard(dbURL)

        // Scoped to v1: Kissinger keeps 1969 (d1,d2) and 1970 (d3); 1971 (v2/d4) drops out.
        let v1 = try await store.mentioningDocumentTrajectories(rollupIds: [1], volumeIds: ["v1"])
        #expect(v1[1] == [1969: 2, 1970: 1])

        // Scoped to v2: only the 1971 mention (v2/d4) survives.
        let v2 = try await store.mentioningDocumentTrajectories(rollupIds: [1], volumeIds: ["v2"])
        #expect(v2[1] == [1971: 1])
    }

    @Test("topPeopleByMentions honors the limit")
    func topPeopleHonorsLimit() async throws {
        let (dir, dbURL, store) = try makeFixture()
        defer { try? FileManager.default.removeItem(at: dir) }
        seedStandard(dbURL)

        let limited = try await store.topPeopleByMentions(inYearRange: 1969...1971, limit: 1)
        #expect(limited.count == 1)
        #expect(limited.first?.rollupId == 1)  // the most-mentioned
    }

    /// What a person's share is of (row L206, the owner's answer 954), and where their line may stand at zero (row L176).
    /// The documents of 1941 and one of 1969's are in a volume whose editors tagged no one, so they can't name Kissinger,
    /// and 1941 can't say that no document names him.
    @Test("A share is of the dated documents in volumes whose editors tagged people, and in a scope of the scope's")
    func datedDocumentsInTaggedVolumes() async throws {
        let (dir, dbURL, store) = try makeFixture()
        defer { try? FileManager.default.removeItem(at: dir) }
        seedStandard(dbURL)
        insertDate(dbURL, volumeId: "v3", documentId: "d1", dateISO: "1941-12-08")
        insertDate(dbURL, volumeId: "v3", documentId: "d2", dateISO: "1969-07-20")
        // A dated document that tags no one, in a volume that tags people: its year can be a zero.
        insertDate(dbURL, volumeId: "v2", documentId: "d9", dateISO: "1974-08-09")

        // The undated dU, which is in a volume that tags people, isn't counted either.
        let whole = [1969: 2, 1970: 1, 1971: 1, 1974: 1]
        #expect(try await store.datedDocumentsInTaggedVolumesByYear() == whole)
        #expect(try await store.datedDocumentsInTaggedVolumesByYear(volumeIds: ["v2", "v3"]) == [1971: 1, 1974: 1])
        #expect(try await store.datedDocumentsInTaggedVolumesByYear(volumeIds: ["v3"]).isEmpty)
        #expect(try await store.datedDocumentsInTaggedVolumesByYear(volumeIds: []) == whole, "no scope is every volume")
    }

    @Test("share numerator and denominator are both dated-only, so no share exceeds 100%")
    func shareNeverExceeds100Percent() async throws {
        let (dir, dbURL, store) = try makeFixture()
        defer { try? FileManager.default.removeItem(at: dir) }
        seedStandard(dbURL)

        let numer = try await store.mentioningDocumentTrajectories(rollupIds: [1, 2])
        let denom = try await store.datedDocumentsInTaggedVolumesByYear()

        // For every (rollup, year), the distinct dated documents mentioning the person
        // cannot exceed the documents that could name anyone that year — share is always in 0...1.
        for (_, byYear) in numer {
            for (year, docs) in byYear {
                let total = try #require(denom[year], "every mentioned year must have a dated total")
                #expect(docs <= total, "numerator (\(docs)) must not exceed denominator (\(total)) in \(year)")
            }
        }

        // Concretely: Kissinger in 1969 mentions 2 documents out of 2 dated → exactly 100%.
        #expect(numer[1]?[1969] == 2)
        #expect(denom[1969] == 2)
    }

    @Test("empty rollup list yields empty trajectories")
    func emptyRollupIds() async throws {
        let (dir, dbURL, store) = try makeFixture()
        defer { try? FileManager.default.removeItem(at: dir) }
        seedStandard(dbURL)

        #expect(try await store.mentioningDocumentTrajectories(rollupIds: []).isEmpty)
    }

    // MARK: - Co-Mention Queries (CA-8)

    /// Co-mention fixture: three people (Kissinger 1, Nixon 2, Rogers 3) sharing documents
    /// in various combinations, plus one undated shared document.
    /// - d1 (1969): Kissinger + Nixon + Rogers  → all three pairwise co-mention
    /// - d2 (1969): Kissinger + Nixon           → K-N again (2nd shared doc)
    /// - d3 (1970): Kissinger + Nixon           → K-N again (3rd shared doc)
    /// - d4 (1971): Kissinger + Rogers          → K-R again
    /// - dU (undated): Kissinger + Nixon        → excluded from the timeline, counted for ego
    private func seedCoMention(_ dbURL: URL) {
        insertRollup(dbURL, rollupId: 1, canonicalName: "Kissinger, Henry A.", mentionCount: 9,
                     members: [("v1", "p_KHA")])
        insertRollup(dbURL, rollupId: 2, canonicalName: "Nixon, Richard M.", mentionCount: 6,
                     members: [("v1", "p_RN")])
        insertRollup(dbURL, rollupId: 3, canonicalName: "Rogers, William P.", mentionCount: 4,
                     members: [("v1", "p_WPR")])

        insertDate(dbURL, volumeId: "v1", documentId: "d1", dateISO: "1969-01-01")
        insertDate(dbURL, volumeId: "v1", documentId: "d2", dateISO: "1969-06-01")
        insertDate(dbURL, volumeId: "v1", documentId: "d3", dateISO: "1970-02-01")
        insertDate(dbURL, volumeId: "v1", documentId: "d4", dateISO: "1971-03-01")
        insertDate(dbURL, volumeId: "v1", documentId: "dU", dateISO: nil)

        // d1: all three.
        insertMention(dbURL, volumeId: "v1", documentId: "d1", ref: "p_KHA")
        insertMention(dbURL, volumeId: "v1", documentId: "d1", ref: "p_RN")
        insertMention(dbURL, volumeId: "v1", documentId: "d1", ref: "p_WPR")
        // d2, d3: Kissinger + Nixon.
        insertMention(dbURL, volumeId: "v1", documentId: "d2", ref: "p_KHA")
        insertMention(dbURL, volumeId: "v1", documentId: "d2", ref: "p_RN")
        insertMention(dbURL, volumeId: "v1", documentId: "d3", ref: "p_KHA")
        insertMention(dbURL, volumeId: "v1", documentId: "d3", ref: "p_RN")
        // d4: Kissinger + Rogers.
        insertMention(dbURL, volumeId: "v1", documentId: "d4", ref: "p_KHA")
        insertMention(dbURL, volumeId: "v1", documentId: "d4", ref: "p_WPR")
        // dU (undated): Kissinger + Nixon.
        insertMention(dbURL, volumeId: "v1", documentId: "dU", ref: "p_KHA")
        insertMention(dbURL, volumeId: "v1", documentId: "dU", ref: "p_RN")
    }

    @Test("topCoMentionedPeople counts DISTINCT shared documents, excludes the focus itself, orders and caps")
    func topCoMentionedOrderingAndCap() async throws {
        let (dir, dbURL, store) = try makeFixture()
        defer { try? FileManager.default.removeItem(at: dir) }
        seedCoMention(dbURL)

        // Focus = Kissinger (1). Nixon shares d1,d2,d3,dU = 4 docs; Rogers shares d1,d4 = 2.
        let partners = try await store.topCoMentionedPeople(forRollupId: 1, limit: 10)
        #expect(partners.map(\.rollupId) == [2, 3])            // Nixon (4) before Rogers (2)
        #expect(partners.first?.sharedDocuments == 4)          // distinct docs, incl. undated dU
        #expect(partners.last?.sharedDocuments == 2)
        // The focus person is never listed as their own partner.
        #expect(!partners.contains { $0.rollupId == 1 })

        // Cap: limit 1 returns only the top partner (no silent extra rows).
        let capped = try await store.topCoMentionedPeople(forRollupId: 1, limit: 1)
        #expect(capped.count == 1)
        #expect(capped.first?.rollupId == 2)
    }

    @Test("coMentionEdges returns unordered pairs a<b with distinct-document weights, bounded to the id set")
    func coMentionEdgesDedupAndBound() async throws {
        let (dir, dbURL, store) = try makeFixture()
        defer { try? FileManager.default.removeItem(at: dir) }
        seedCoMention(dbURL)

        let edges = try await store.coMentionEdges(amongRollupIds: [1, 2, 3])
        // Every emitted pair has a < b (each unordered pair once).
        for e in edges { #expect(e.a < e.b) }
        let byPair = Dictionary(uniqueKeysWithValues: edges.map { ("\($0.a)-\($0.b)", $0.sharedDocuments) })
        #expect(byPair["1-2"] == 4)   // K-N: d1,d2,d3,dU
        #expect(byPair["1-3"] == 2)   // K-R: d1,d4
        #expect(byPair["2-3"] == 1)   // N-R: only d1
        #expect(edges.count == 3)

        // Bounding: restricting to {1,3} must NOT surface the 1-2 or 2-3 pairs.
        let subset = try await store.coMentionEdges(amongRollupIds: [1, 3])
        #expect(subset.map { "\($0.a)-\($0.b)" } == ["1-3"])

        // Fewer than two ids → empty (no cartesian).
        #expect(try await store.coMentionEdges(amongRollupIds: [1]).isEmpty)
        #expect(try await store.coMentionEdges(amongRollupIds: []).isEmpty)
    }

    @Test("coMentionTimeline buckets shared documents by dated year, excluding undated docs and self-pairs")
    func coMentionTimelineBucketing() async throws {
        let (dir, dbURL, store) = try makeFixture()
        defer { try? FileManager.default.removeItem(at: dir) }
        seedCoMention(dbURL)

        // Kissinger (1) × Nixon (2): 1969 → d1,d2 = 2; 1970 → d3 = 1. dU (undated) excluded.
        let kn = try await store.coMentionTimeline(rollupA: 1, rollupB: 2)
        #expect(kn == [1969: 2, 1970: 1])
        // The undated shared document must not appear under any year.
        #expect(kn.values.reduce(0, +) == 3)   // not 4 — dU excluded

        // Kissinger (1) × Rogers (3): 1969 → d1 = 1; 1971 → d4 = 1.
        let kr = try await store.coMentionTimeline(rollupA: 1, rollupB: 3)
        #expect(kr == [1969: 1, 1971: 1])

        // A person is not in a relationship with themselves.
        #expect(try await store.coMentionTimeline(rollupA: 1, rollupB: 1).isEmpty)
    }
}

// MARK: - PersonRelationshipMathTests (CA-8)

/// Tests for the pure `PersonRelationshipMath` transforms (year-range filter + decade sum).
///
/// Version history:
///   1.0 — CA-8 (analytics CA-track): initial implementation
struct PersonRelationshipMathTests {

    @Test("points filters to the year range and sorts by year")
    func pointsFilterAndSort() {
        let timeline = [1971: 1, 1969: 3, 1980: 9]
        let points = PersonRelationshipMath.points(timeline: timeline, range: 1969...1975)
        #expect(points.map(\.year) == [1969, 1971])   // sorted, 1980 filtered out
        #expect(points.first?.coMentions == 3)
    }

    /// Since row L176 a decade counts whole, as the lines above the bars count it: 1961 is before the years chosen here.
    @Test("By decade, a point adds up its ten years, those outside the years chosen among them")
    func decadeSum() {
        let points = PersonRelationshipMath.points(timeline: [1969: 2, 1961: 3, 1972: 4, 1980: 9], range: 1965...1975,
                                                   byDecade: true)
        #expect(points == [PersonRelationshipPoint(year: 1960, coMentions: 5), PersonRelationshipPoint(year: 1970, coMentions: 4)])
    }
}

#if !SWIFT_PACKAGE // the co-mention graph's view model, its layout, labels and viewport, and the host's focus are the app's (SwiftUI, CoreGraphics); the kit's choice of nodes and edges is `PersonCoMentionNetworkTests`'
// MARK: - PersonCoMentionPhysicsTests (CA-8)

/// Determinism + termination checks for the co-mention ego-graph physics.
///
/// Version history:
///   1.0 — CA-8 (analytics CA-track): initial implementation
@MainActor
struct PersonCoMentionPhysicsTests {

    @Test("runPhysics pins the focus at centre and is deterministic for fixed inputs")
    func physicsPinsAndDeterministic() {
        let size = CGSize(width: 400, height: 400)
        let ids = [1, 2, 3]
        let edges = [
            PersonCoMentionEdge(a: 1, b: 2, sharedDocuments: 3),
            PersonCoMentionEdge(a: 1, b: 3, sharedDocuments: 1),
        ]
        let initial: [Int: CGPoint] = [
            1: CGPoint(x: 200, y: 200),
            2: CGPoint(x: 300, y: 200),
            3: CGPoint(x: 100, y: 200),
        ]
        let out1 = PersonCoMentionGraphViewModel.runPhysics(
            ids: ids, centralId: 1, edges: edges, positions: initial, size: size, iterations: 100)
        let out2 = PersonCoMentionGraphViewModel.runPhysics(
            ids: ids, centralId: 1, edges: edges, positions: initial, size: size, iterations: 100)

        // Focus pinned exactly at centre.
        #expect(out1[1] == CGPoint(x: 200, y: 200))
        // Deterministic: same inputs → identical positions.
        #expect(out1 == out2)
        // Partners stay inside the padded canvas bounds (48pt pad).
        for id in [2, 3] {
            let p = try! #require(out1[id])
            #expect(p.x >= 48 && p.x <= size.width - 48)
            #expect(p.y >= 48 && p.y <= size.height - 48)
        }
    }
}

// MARK: - PersonCoMentionHoverSelectionTests (#1383, #1385)

/// The co-mention graph's hover and click rules, driven through the view model methods the view's
/// closures call (#1383), plus the cap footer (#1385).
///
/// On macOS each node's hit area wrote the pointer's hover into `selectedPartnerId`, the property
/// the click writes and the info dock reads, so crossing a node replaced the clicked partner and a
/// click on a node the pointer had just entered cleared it. Each rule the fix states has a fixture
/// of its own: the pinned partner survives a hover elsewhere, a hover followed by a click pins,
/// the dock previews the hovered node and returns to the pinned one, a late exit from an earlier
/// node leaves the later node's preview alone, hover alone pins nothing, a click on the pinned
/// node empties the dock at once, and a reload drops a hover whose node is gone.
///
/// A click drops the hover whatever it names and whichever way the click toggles, and that takes
/// two fixtures more, because each half has a plausible partial version that passes the rest: a
/// click on one node while a stale hover names ANOTHER (clearing only a hover on the clicked node
/// leaves the stale one masking the click — the Session 162 failure), and an unpin after the
/// pointer re-enters the pinned node (clearing only when the click pins leaves the dock on the
/// unpinned node's preview). The unpin fixture above cannot tell: its first click already clears.
///
/// Version history:
///   1.0 — 2026-09-23: #1383 hover separated from the clicked selection; #1385 the cap footer
///   1.1 — 2026-09-24: #1383 review — a click under another node's stale hover, and an unpin
///          after re-entry, one fixture each
///   1.2 — 2026-09-25: #1433 — `makeCoMentionStore(partners:)` is static, for `PersonNetworkFocusTests`
@MainActor
struct PersonCoMentionHoverSelectionTests {

    private let a = 11, b = 12, c = 13

    @Test("A hover over another node and off it leaves the clicked partner pinned")
    func hoverElsewhereKeepsTheClickedPartner() {
        let vm = PersonCoMentionGraphViewModel(focusRollupId: 1, focusName: "Focus")
        vm.toggleSelection(a)
        vm.hoverChanged(b, hovering: true)
        vm.hoverChanged(b, hovering: false)
        #expect(vm.selectedPartnerId == a)
        #expect(vm.displayedPartnerId == a)
    }

    @Test("A click on the node the pointer has just entered pins it, not clears it")
    func clickAfterHoverPins() {
        let vm = PersonCoMentionGraphViewModel(focusRollupId: 1, focusName: "Focus")
        vm.hoverChanged(a, hovering: true)
        vm.toggleSelection(a)
        #expect(vm.selectedPartnerId == a)
        #expect(vm.displayedPartnerId == a)
    }

    @Test("The dock previews the hovered node, then returns to the clicked one")
    func dockPreviewsThenReturns() {
        let vm = PersonCoMentionGraphViewModel(focusRollupId: 1, focusName: "Focus")
        vm.toggleSelection(a)
        vm.hoverChanged(b, hovering: true)
        #expect(vm.displayedPartnerId == b)
        #expect(vm.selectedPartnerId == a)
        vm.hoverChanged(b, hovering: false)
        #expect(vm.displayedPartnerId == a)
    }

    @Test("An exit from an earlier node arriving after the next node's entry keeps that node's preview")
    func lateExitKeepsTheLaterPreview() {
        let vm = PersonCoMentionGraphViewModel(focusRollupId: 1, focusName: "Focus")
        vm.toggleSelection(c)
        vm.hoverChanged(a, hovering: true)
        vm.hoverChanged(b, hovering: true)
        vm.hoverChanged(a, hovering: false)
        #expect(vm.hoveredPartnerId == b)
        #expect(vm.displayedPartnerId == b)
        #expect(vm.selectedPartnerId == c)
    }

    @Test("A hover alone pins nothing: the dock is empty once the pointer leaves")
    func hoverAlonePinsNothing() {
        let vm = PersonCoMentionGraphViewModel(focusRollupId: 1, focusName: "Focus")
        vm.hoverChanged(a, hovering: true)
        vm.hoverChanged(a, hovering: false)
        #expect(vm.selectedPartnerId == nil)
        #expect(vm.displayedPartnerId == nil)
    }

    @Test("A click that unpins the node under the pointer empties the dock at once")
    func unpinUnderThePointerEmptiesTheDock() {
        let vm = PersonCoMentionGraphViewModel(focusRollupId: 1, focusName: "Focus")
        vm.hoverChanged(a, hovering: true)
        vm.toggleSelection(a)
        vm.toggleSelection(a)
        #expect(vm.selectedPartnerId == nil)
        #expect(vm.displayedPartnerId == nil)
    }

    @Test("A click on one node while another is hovered selects the clicked node and drops the hover")
    func clickUnderAnotherNodesHoverSelectsTheClickedNode() {
        let vm = PersonCoMentionGraphViewModel(focusRollupId: 1, focusName: "Focus")
        // A hover on b whose exit never arrived, then a click on a.
        vm.hoverChanged(b, hovering: true)
        vm.toggleSelection(a)
        #expect(vm.selectedPartnerId == a)
        #expect(vm.hoveredPartnerId == nil)
        #expect(vm.displayedPartnerId == a)
    }

    @Test("A click that unpins the node after the pointer re-enters it empties the dock at once")
    func unpinAfterReenteringThePinnedNodeEmptiesTheDock() {
        let vm = PersonCoMentionGraphViewModel(focusRollupId: 1, focusName: "Focus")
        vm.toggleSelection(a)
        // Off the node and back on: the hover is live again when the unpinning click lands.
        vm.hoverChanged(a, hovering: false)
        vm.hoverChanged(a, hovering: true)
        vm.toggleSelection(a)
        #expect(vm.selectedPartnerId == nil)
        #expect(vm.hoveredPartnerId == nil)
        #expect(vm.displayedPartnerId == nil)
    }

    @Test("A reload drops the hover, whose node may be gone")
    func loadDropsTheHover() async throws {
        let (dir, _, store) = try Self.makeCoMentionStore(partners: 2)
        defer { try? FileManager.default.removeItem(at: dir) }
        let vm = PersonCoMentionGraphViewModel(focusRollupId: 1, focusName: "Person 01")
        vm.hoverChanged(a, hovering: true)
        await vm.load(from: store)
        #expect(vm.error == nil)
        #expect(vm.partners.count == 2)
        #expect(vm.hoveredPartnerId == nil)
        #expect(vm.displayedPartnerId == nil)
    }

    @Test("The cap footer says that there are more people, and gives no count of them")
    func capFooterSaysThereAreMore() async throws {
        // Thirty partners: more than the probe can see, so the footer can give no total.
        let (dir, _, store) = try Self.makeCoMentionStore(partners: 30)
        defer { try? FileManager.default.removeItem(at: dir) }
        let vm = PersonCoMentionGraphViewModel(focusRollupId: 1, focusName: "Person 01")
        await vm.load(from: store)
        #expect(vm.error == nil)
        #expect(vm.partners.count == PersonCoMentionGraphViewModel.partnerLimit)
        #expect(vm.totalPartnerCount == PersonCoMentionGraphViewModel.partnerLimit + 1)
        #expect(vm.capApplied)
        #expect(vm.capDisclosure
                == "These are the 24 people who share the most documents with the focus person. There are more. A thicker line "
                + "means more documents that name both people.")
    }

    // MARK: - Fixture

    /// A fixture that could not be built — the database would not open or an insert failed.
    private struct FixtureError: Error {
        /// What failed, with SQLite's own message where there is one.
        let message: String
    }

    /// A store holding one document that mentions the focus person (rollup 1) and `partners`
    /// others (rollups 2…), so every partner shares exactly one document with the focus — and, the
    /// document being one, with every other partner. People are named `Person 01`, `Person 02`, ….
    /// Static so `PersonNetworkFocusTests` (#1433) builds its graphs over the same store.
    static func makeCoMentionStore(partners: Int) throws -> (dir: URL, dbURL: URL, store: PersonMentionStore) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSCoMentionHover-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let fts5 = try FTS5Store(databaseURL: dbURL)
        _ = try IndexingPipeline(fts5Store: fts5, databaseURL: dbURL,
                                 volumesDirectory: volDir, concurrencyLimit: 1)

        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK,
              let db else {
            throw FixtureError(message: "co-mention fixture: cannot open")
        }
        defer { sqlite3_close_v2(db) }
        var statements: [String] = []
        for rollup in 1...(partners + 1) {
            let name = String(format: "Person %02d", rollup)
            statements.append("INSERT INTO person_rollup (rollup_id, namekey, canonical_name, mention_count) VALUES (\(rollup), '\(name.lowercased())', '\(name)', 1)")
            statements.append("INSERT INTO person_rollup_member (volume_id, ref, rollup_id) VALUES ('v1', 'p_\(rollup)', \(rollup))")
            statements.append("INSERT INTO person_mentions (volume_id, document_id, person_ref) VALUES ('v1', 'd1', 'p_\(rollup)')")
        }
        for sql in statements {
            guard sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK else {
                throw FixtureError(message: "co-mention fixture: \(String(cString: sqlite3_errmsg(db)))")
            }
        }
        return (dir, dbURL, try PersonMentionStore(databaseURL: dbURL))
    }
}

// MARK: - PersonNetworkFocusTests (#1433)

/// Person Analytics' Network "Focus:" bar names the person the graph is centred on (#1433), driven
/// through the real graph view model and the host's ``PersonNetworkFocus``.
///
/// Explore connections (the info dock's button and a node's context menu) and the graph's Back
/// moved the graph's own view model — the graph view's private `@State` — and nothing else, so the
/// host's bar went on naming the person the graph was seeded with while the discs and the "N shared
/// documents" figures belonged to someone else. The host now keeps that view model in
/// `PersonNetworkFocus` and the bar reads its `focusName`. So the first fixture loads a real graph
/// over a real store, navigates it with the two methods those controls call, and reads the bar's
/// name after every step; a second does the same from a graph the reader PICKED, since a bar that
/// preferred the pick's name to the graph's focus would pass every fixture that explores without
/// one.
///
/// The rest pin when the graph is REPLACED, one fixture per branch of `pick` and `follow`, because a
/// fix that re-seeded on every ranking reload would keep the bar right by throwing the reader's
/// Explore history away: the same seed keeps the explored graph; re-picking the person the graph was
/// seeded with re-centres it (before the fix the graph's identity did not change, so it stayed on
/// the explored person under a bar naming the pick); the `.onChange` that follows a pick keeps the
/// picked graph; a new top person re-seeds while nothing is picked, and so does a new NAME for the
/// same top person; a pick outlasts a new top person; a reindex re-seeds; and no one to centre on
/// drops the graph, after which a top person seeds it again.
///
/// `theHostReadsOneFocus` reads `PersonAnalyticsView` and `PersonCoMentionGraphView` themselves,
/// with comments and string literals blanked, because the wiring cannot be driven from a unit test:
/// the bar reads `networkFocus.focusName`, the graph view is handed `networkFocus.graph` and keyed
/// on its serial, holds that view model rather than a private copy, the search picks through the
/// model, and the ranking reaches it through one `.onChange(… initial: true)`, with the stores
/// generation passed at all three calls. Every fixture reads source or drives models, so each fails
/// the same way on any destination, iPhone or iPad; that the bar redraws on screen is the owner's
/// by-eye check.
///
/// Version history:
///   1.0 — 2026-09-25: #1433
///   1.1 — 2026-09-25: #1433 review, round 1 — Explore and Back after a pick, with the `.onChange`
///          that follows it (`exploreAfterAPickMovesTheFocusBar`); a renamed top person
///          (`aRenamedTopPersonReseeds`); the stores generation at the host's three calls
@MainActor
struct PersonNetworkFocusTests {

    /// The fixture store's rollup 1, the person a graph is seeded with.
    private let top = PersonMentionRanking(rollupId: 1, canonicalName: "Person 01", mentionCount: 4)
    /// The fixture store's rollup 3, a second person to seed or pick.
    private let other = PersonMentionRanking(rollupId: 3, canonicalName: "Person 03", mentionCount: 4)

    /// A focus following `top` in stores generation 0, with its graph loaded from a store of four
    /// people who share one document (so each is every other's partner).
    private func loadedFocus() async throws
        -> (focus: PersonNetworkFocus, graph: PersonCoMentionGraphViewModel, store: PersonMentionStore, dir: URL) {
        let (dir, _, store) = try PersonCoMentionHoverSelectionTests.makeCoMentionStore(partners: 3)
        let focus = PersonNetworkFocus()
        focus.follow(topRanked: top, storesGeneration: 0)
        let graph = try #require(focus.graph, "following a top person made no graph")
        await graph.load(from: store)
        try #require(graph.error == nil && graph.partners.count == 3,
                     "fixture: \(graph.error ?? "no error"), \(graph.partners.count) partners, expected 3")
        return (focus, graph, store, dir)
    }

    @Test("Explore connections moves the Focus bar to the new centre, and Back moves it back")
    func exploreAndBackMoveTheFocusBar() async throws {
        let (focus, graph, store, dir) = try await loadedFocus()
        defer { try? FileManager.default.removeItem(at: dir) }
        #expect(focus.focusName == "Person 01")

        // Explore connections: the dock's button and the node's context menu both call this.
        graph.recenterOn(rollupId: 2)
        #expect(graph.focusName == "Person 02", "fixture: the graph did not re-centre")
        #expect(focus.focusName == "Person 02",
                "after Explore the Focus bar names \(focus.focusName ?? "nobody"), the graph Person 02")
        // The graph view's `.task(id:)` reloads on the new focus; a second Explore goes one further.
        await graph.load(from: store)
        graph.recenterOn(rollupId: 4)
        #expect(focus.focusName == "Person 04",
                "after a second Explore the Focus bar names \(focus.focusName ?? "nobody"), the graph Person 04")

        // Back, twice.
        graph.navigateBack()
        #expect(focus.focusName == "Person 02",
                "after Back the Focus bar names \(focus.focusName ?? "nobody"), the graph \(graph.focusName)")
        graph.navigateBack()
        #expect(focus.focusName == "Person 01",
                "after the second Back the Focus bar names \(focus.focusName ?? "nobody"), the graph \(graph.focusName)")
        #expect(!graph.canNavigateBack)
        // One graph throughout: Explore and Back are the graph's own navigation, never a re-seed.
        #expect(focus.graph === graph)
        #expect(focus.graphSerial == 1)
    }

    @Test("A ranking reload that keeps the same top person keeps the explored graph, and the bar on it")
    func theSameSeedKeepsTheExploredGraph() async throws {
        let (focus, graph, _, dir) = try await loadedFocus()
        defer { try? FileManager.default.removeItem(at: dir) }
        graph.recenterOn(rollupId: 2)
        // `follow`'s own contract, called directly. In the app a scope or year-range reload that
        // keeps the top person leaves the seed EQUAL, so the host's `.onChange(of:)` does not fire
        // and never calls `follow`: the explored graph survives there by `.onChange`'s equality
        // check, not by this guard. The app's call that does reach the guard is the `.onChange`
        // right after a pick, which `aPickOutlastsANewTopPerson` and
        // `exploreAfterAPickMovesTheFocusBar` drive.
        focus.follow(topRanked: top, storesGeneration: 0)
        #expect(focus.graph === graph, "the reload replaced the explored graph")
        #expect(focus.graphSerial == 1)
        #expect(graph.canNavigateBack, "the reload dropped the Explore history")
        #expect(focus.focusName == "Person 02",
                "after the reload the Focus bar names \(focus.focusName ?? "nobody"), the graph \(graph.focusName)")
    }

    @Test("Picking, in the focus search, the person the graph was seeded with re-centres it on them")
    func repickingTheSeedRecentres() async throws {
        let (focus, graph, _, dir) = try await loadedFocus()
        defer { try? FileManager.default.removeItem(at: dir) }
        graph.recenterOn(rollupId: 2)
        focus.pick(ChosenPerson(top), storesGeneration: 0)
        let fresh = try #require(focus.graph, "the pick left no graph")
        #expect(fresh !== graph, "the pick kept the explored graph, which stays on \(graph.focusName)")
        #expect(fresh.focusName == "Person 01", "the graph is on \(fresh.focusName) after picking Person 01")
        #expect(!fresh.canNavigateBack, "a picked graph starts with no Back")
        #expect(focus.focusName == "Person 01")
        #expect(focus.graphSerial == 2, "the graph view's identity did not move, so its load would not run")
        #expect(focus.picked?.rollupId == 1)
    }

    @Test("After a pick in the focus search, Explore connections and Back move the Focus bar too")
    func exploreAfterAPickMovesTheFocusBar() async throws {
        // The reader's commonest path: pick someone, then explore from them. The first fixture
        // explores a graph seeded from the top person with nothing picked, so a bar that preferred
        // the PICK's name to the graph's focus passed it, and every other fixture here, while staying
        // on the pick after an Explore — #1433 on the picked path.
        let (dir, _, store) = try PersonCoMentionHoverSelectionTests.makeCoMentionStore(partners: 3)
        defer { try? FileManager.default.removeItem(at: dir) }
        let focus = PersonNetworkFocus()
        focus.follow(topRanked: top, storesGeneration: 0)
        focus.pick(ChosenPerson(other), storesGeneration: 0)
        let graph = try #require(focus.graph, "the pick left no graph")
        // What the host's `.onChange` runs right after the pick: the seed changed because `picked`
        // did, and the pick has already applied it, so the same-seed guard keeps this graph.
        focus.follow(topRanked: top, storesGeneration: 0)
        #expect(focus.graph === graph, "the onChange after the pick re-seeded the picked graph a second time")
        #expect(focus.graphSerial == 2)
        await graph.load(from: store)
        try #require(graph.error == nil && graph.partners.count == 3,
                     "fixture: \(graph.error ?? "no error"), \(graph.partners.count) partners, expected 3")
        #expect(focus.focusName == "Person 03")

        graph.recenterOn(rollupId: 2)
        #expect(graph.focusName == "Person 02", "fixture: the graph did not re-centre")
        #expect(focus.focusName == "Person 02",
                "after Explore from the pick the Focus bar names \(focus.focusName ?? "nobody"), the graph Person 02")
        graph.navigateBack()
        #expect(focus.focusName == "Person 03",
                "after Back the Focus bar names \(focus.focusName ?? "nobody"), the graph \(graph.focusName)")
        #expect(focus.picked?.rollupId == 3)
        #expect(focus.graph === graph)
    }

    @Test("A new top person re-seeds the graph while nothing is picked")
    func aNewTopPersonReseeds() throws {
        let focus = PersonNetworkFocus()
        focus.follow(topRanked: top, storesGeneration: 0)
        let first = try #require(focus.graph)
        focus.follow(topRanked: other, storesGeneration: 0)
        let second = try #require(focus.graph)
        #expect(second !== first)
        #expect(second.focusRollupId == 3)
        #expect(focus.focusName == "Person 03")
        #expect(focus.graphSerial == 2)
        #expect(focus.picked == nil)
    }

    @Test("A correction that renames the top person, keeping their rollup id, re-seeds the graph on the new name")
    func aRenamedTopPersonReseeds() throws {
        // The name is part of the seed. `v2`'s `.id` keyed the graph on the rollup id and the stores
        // generation alone, so a rename kept the graph, and an unexplored graph's centre label stayed
        // on the old name; here the rename is a new seed, which costs any Explore history instead.
        let focus = PersonNetworkFocus()
        focus.follow(topRanked: top, storesGeneration: 0)
        let first = try #require(focus.graph)
        let renamed = PersonMentionRanking(rollupId: 1, canonicalName: "Person 01, renamed", mentionCount: 4)
        focus.follow(topRanked: renamed, storesGeneration: 0)
        let second = try #require(focus.graph)
        #expect(second !== first, "the rename kept the graph seeded with the old name")
        #expect(second.focusRollupId == 1)
        #expect(focus.focusName == "Person 01, renamed",
                "after the rename the Focus bar names \(focus.focusName ?? "nobody")")
        #expect(focus.graphSerial == 2)
    }

    @Test("A person picked in the focus search outlasts a new top person")
    func aPickOutlastsANewTopPerson() throws {
        let focus = PersonNetworkFocus()
        focus.pick(ChosenPerson(other), storesGeneration: 0)
        let picked = try #require(focus.graph)
        focus.follow(topRanked: top, storesGeneration: 0)
        #expect(focus.graph === picked)
        #expect(focus.focusName == "Person 03")
        #expect(focus.graphSerial == 1)
    }

    @Test("A reindex (a new stores generation) re-seeds the graph on its seed, dropping the Explore history")
    func aNewStoresGenerationReseeds() async throws {
        // #275: a graph must reload against the reopened store, and the rollup ids it explored may
        // have been renumbered by the rebuild, so it starts again from its seed.
        let (focus, graph, _, dir) = try await loadedFocus()
        defer { try? FileManager.default.removeItem(at: dir) }
        graph.recenterOn(rollupId: 2)
        focus.follow(topRanked: top, storesGeneration: 1)
        let fresh = try #require(focus.graph)
        #expect(fresh !== graph)
        #expect(fresh.focusName == "Person 01")
        #expect(!fresh.canNavigateBack)
        #expect(focus.focusName == "Person 01")
        #expect(focus.seededFrom?.storesGeneration == 1)
    }

    @Test("With no one to centre on, the graph is dropped and the bar names nobody; a top person seeds it again")
    func noOneToCentreOnDropsTheGraph() throws {
        let focus = PersonNetworkFocus()
        focus.follow(topRanked: top, storesGeneration: 0)
        try #require(focus.graph != nil)
        focus.follow(topRanked: nil, storesGeneration: 0)
        #expect(focus.graph == nil)
        #expect(focus.focusName == nil)
        #expect(focus.seededFrom == nil)
        // The same person again is a new seed now, not the one the dropped graph had.
        focus.follow(topRanked: top, storesGeneration: 0)
        #expect(focus.graph?.focusName == "Person 01")
        #expect(focus.graphSerial == 2)
    }

    // MARK: - The host's wiring, read from source

    @Test("The Focus bar reads the graph's focus, and the graph view draws that same graph")
    func theHostReadsOneFocus() throws {
        let host = try Self.masked(Self.source("FRUSExplorer/Analytics/PersonAnalyticsView.swift"))
        let hostType = try Self.declaration("struct PersonAnalyticsView: View {", in: host)

        // The bar: the name it shows is the graph's, and a search result picks through the model.
        let bar = try Self.declaration("private var networkFocusBar: some View {", in: hostType)
        #expect(Self.count("networkFocus.focusName", in: bar) == 1,
                "networkFocusBar reads networkFocus.focusName \(Self.count("networkFocus.focusName", in: bar)) times, not once")
        #expect(Self.count("networkFocus.pick(", in: bar) == 1,
                "networkFocusBar's search result calls networkFocus.pick( \(Self.count("networkFocus.pick(", in: bar)) times, not once")
        #expect(Self.count("canonicalName", in: bar) == 0,
                "networkFocusBar reads canonicalName \(Self.count("canonicalName", in: bar)) times; a search result's row is foundPerson(_:)'s")

        // The graph: the host's own view model, and a new view whenever it is replaced.
        let content = try Self.declaration("private var networkContent: some View {", in: hostType)
        #expect(Self.count("let graph = networkFocus.graph", in: content) == 1,
                "networkContent does not bind the model's graph")
        let graphCall = try Self.arguments(of: "PersonCoMentionGraphView(", in: content)
        #expect(graphCall.filter { !$0.isWhitespace }.hasPrefix("(vm:graph,"),
                "PersonCoMentionGraphView is not handed the model's graph first: \(graphCall.prefix(80))")
        #expect(Self.count(".id(networkFocus.graphSerial)", in: content) == 1,
                "the graph view is not keyed on the model's graph serial")
        #expect(Self.count("PersonCoMentionGraphViewModel(", in: host) == 0,
                "the host makes a graph view model of its own")
        #expect(Self.count("effectiveNetworkFocus", in: host) == 0,
                "PersonAnalyticsView still reads effectiveNetworkFocus, the focus #1433's bar went stale on")

        // The ranking reaches the model through one `.onChange(of: networkFocus.seed(…), initial: true)`.
        let body = try Self.declaration("var body: some View {", in: hostType)
        #expect(Self.count("networkFocus.follow(", in: hostType) == 1,
                "networkFocus.follow( is called \(Self.count("networkFocus.follow(", in: hostType)) times in PersonAnalyticsView, not once")
        let onChange = try Self.arguments(of: ".onChange(of: networkFocus.seed(", in: body)
        #expect(onChange.contains("initial: true"), "the seed's onChange does not run on appear: \(onChange)")
        let action = try Self.declaration(".onChange(of: networkFocus.seed(", in: body)
        #expect(Self.count("networkFocus.follow(topRanked: ranking.first,", in: action) == 1,
                "the seed's onChange does not follow the ranking's top person")

        // …in the stores generation the app is in, at all three calls. With a constant in the seed
        // the `.onChange` watches and in the `follow` it runs, a reindex no longer replaces the
        // graph, whose view model stays on the stale store — #275's empty state, and the reason the
        // generation is in the seed; `aNewStoresGenerationReseeds` calls the model directly and
        // cannot see it. With a constant in the search's `pick`, the `.onChange` that follows every
        // pick after a reindex re-seeds the picked graph a second time.
        let generation = "storesGeneration: appState.readOnlyStoresGeneration"
        #expect(Self.count(generation, in: onChange) == 1,
                "the seed's onChange does not watch the stores generation: \(onChange)")
        let closure = try #require(action.range(of: onChange).map { String(action[$0.upperBound...]) },
                                   "the seed's onChange action does not follow its argument list")
        #expect(Self.count(generation, in: closure) == 1,
                "the seed's onChange follows outside the stores generation: \(closure)")
        #expect(Self.count(generation, in: bar) == 1,
                "the focus search picks outside the stores generation")

        // The graph view holds the host's view model, not a private copy of its own.
        let graphFile = try Self.masked(Self.source("FRUSExplorer/Analytics/PersonCoMentionGraphView.swift"))
        let graphView = try Self.declaration("struct PersonCoMentionGraphView: View {", in: graphFile)
        #expect(Self.count("let vm: PersonCoMentionGraphViewModel", in: graphView) == 1,
                "PersonCoMentionGraphView does not hold the view model it is handed")
        #expect(Self.count("PersonCoMentionGraphViewModel(", in: graphView) == 0,
                "PersonCoMentionGraphView makes a view model of its own, which the host's bar cannot read")
    }

    // MARK: - Source reading

    /// The file at `relativePath` under the repository root.
    private static func source(_ relativePath: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appending(path: relativePath), encoding: .utf8)
    }

    /// `source` with every comment and every string literal — interpolations included — blanked to
    /// spaces, line breaks kept, so a brace or a name inside one is not read as code.
    static func masked(_ source: String) -> String {
        var characters = Array(source)
        var index = 0
        /// Blanks `range`, keeping line breaks.
        func blank(_ range: Range<Int>) {
            for position in range where characters[position] != "\n" { characters[position] = " " }
        }
        while index < characters.count {
            let next: Character? = index + 1 < characters.count ? characters[index + 1] : nil
            if characters[index] == "/", next == "/" {
                let end = characters[index...].firstIndex(of: "\n") ?? characters.count
                blank(index..<end)
                index = end
            } else if characters[index] == "/", next == "*" {
                var end = index + 2
                while end + 1 < characters.count, !(characters[end] == "*" && characters[end + 1] == "/") { end += 1 }
                end = min(end + 2, characters.count)
                blank(index..<end)
                index = end
            } else if characters[index] == "\"" {
                let end = endOfString(characters, from: index)
                blank(index..<end)
                index = end
            } else {
                index += 1
            }
        }
        return String(characters)
    }

    /// The index just past the string literal whose opening quote is at `start`, stepping over
    /// escapes and over each `\( … )` interpolation, strings inside it included.
    private static func endOfString(_ characters: [Character], from start: Int) -> Int {
        let multiline = start + 2 < characters.count && characters[start + 1] == "\"" && characters[start + 2] == "\""
        var index = start + (multiline ? 3 : 1)
        while index < characters.count {
            if characters[index] == "\\" {
                if index + 1 < characters.count, characters[index + 1] == "(" {
                    index = endOfInterpolation(characters, from: index + 2)
                } else {
                    index += 2
                }
                continue
            }
            if characters[index] == "\"" {
                if !multiline { return index + 1 }
                if index + 2 < characters.count, characters[index + 1] == "\"", characters[index + 2] == "\"" {
                    return index + 3
                }
            }
            index += 1
        }
        return characters.count
    }

    /// The index just past the `)` closing an interpolation whose contents begin at `start`.
    private static func endOfInterpolation(_ characters: [Character], from start: Int) -> Int {
        var depth = 1
        var index = start
        while index < characters.count {
            switch characters[index] {
            case "\"":
                index = endOfString(characters, from: index)
                continue
            case "(":
                depth += 1
            case ")":
                depth -= 1
                if depth == 0 { return index + 1 }
            default:
                break
            }
            index += 1
        }
        return characters.count
    }

    /// The declaration or block beginning at the one occurrence of `header` in `scope`, through the
    /// brace that closes the first `{` after `header` begins. Fails when `header` is absent or occurs
    /// more than once, since the first of two would be a guess.
    private static func declaration(_ header: String, in scope: String) throws -> String {
        let start = try #require(scope.range(of: header), "no \(header)")
        try #require(count(header, in: scope) == 1, "\(header) occurs \(count(header, in: scope)) times")
        let open = try #require(scope[start.lowerBound...].firstIndex(of: "{"), "no brace after \(header)")
        let close = try closing(open, "{", "}", in: scope)
        return String(scope[start.lowerBound...close])
    }

    /// The argument list of the one call `call` begins (`Name(` or `.modifier(of: …`), from the
    /// call's first `(` to the `)` that closes it.
    private static func arguments(of call: String, in scope: String) throws -> String {
        let start = try #require(scope.range(of: call), "no \(call)")
        try #require(count(call, in: scope) == 1, "\(call) occurs \(count(call, in: scope)) times")
        let open = try #require(scope[start].firstIndex(of: "("), "\(call) opens no argument list")
        let close = try closing(open, "(", ")", in: scope)
        return String(scope[open...close])
    }

    /// The index of the `close` that balances the `open` at `start`.
    private static func closing(_ start: String.Index, _ open: Character, _ close: Character,
                                in scope: String) throws -> String.Index {
        var depth = 0
        var index = start
        while index < scope.endIndex {
            if scope[index] == open { depth += 1 }
            if scope[index] == close {
                depth -= 1
                if depth == 0 { return index }
            }
            index = scope.index(after: index)
        }
        throw SourceShapeError(message: "no \(close) balances the \(open) at offset \(scope.distance(from: scope.startIndex, to: start))")
    }

    /// How many times `needle` occurs in `scope`, without overlaps.
    private static func count(_ needle: String, in scope: String) -> Int {
        scope.components(separatedBy: needle).count - 1
    }

    /// A declaration whose braces or parentheses do not balance.
    private struct SourceShapeError: Error {
        /// Where the balance failed.
        let message: String
    }
}
#endif

// MARK: - GraphNodeLabelTests (#1384)

/// The shared node-label rules (`GraphNodeLabels`) the co-mention, volume connection and archival
/// network graphs draw through (#1384), one fixture per rule.
///
/// The Mac capture that filed #1384 showed both failures at once: every name was its first 14
/// characters with nothing marking the cut ("Bohlen, Charle"), and nothing kept labels apart, so
/// "Bruce, David K" and "Truman, Harry" were drawn end to end as one string and "Kennan, George"
/// over "Bohlen, Charle". So the cut has three fixtures (a name that fits, a cut at a word
/// boundary, and the hard cut when no boundary falls within the limit), and the placement has one
/// per rule: of two labels that overlap the higher-ranked keeps its place under its node and the
/// other goes above its own (#1438), or is not drawn when that place is taken too; two that merely
/// touch count as overlapping, while two a few points apart do not; a label that would cover
/// another node's disc yields even to a lower-ranked node; the first label — the centre's — is
/// placed over a disc, on the one plate, which no partner label overlaps; a square node is kept
/// clear of its corners, which a disc of its radius leaves out; a label is never blocked by its own
/// node, even where the arithmetic that measures the gap rounds it inside the clearance; and a
/// label keeps clear of an obstacle, under its node and above it (#1438).
///
/// The fixtures here are hand-made so each isolates one rule. The claim over a real layout is in
/// `PersonCoMentionLabelTests`, `VolumeConnectionLabelTests` and `ArchivalNetworkLabelTests`, which
/// lay the graphs out through their own code and check every placed label with
/// `clearanceViolations(placed:requests:)` and `plateOverlaps(placed:requests:)`.
///
/// Version history:
///   1.0 — 2026-09-24: #1384
///   1.1 — 2026-09-24: #1384 review — the first label is held to the disc rule (the fixture that
///          placed it across a disc now drops it), `.square` nodes, and the helper checks both
///   1.2 — 2026-09-24: #1384 review round 2 — by the owner's decision the first label is placed
///          over a disc again, on a plate: its fixture, `discsUnder(_:of:requests:)`,
///          `plateOverlaps(placed:requests:)`, and a helper that exempts the first label from
///          the disc rule only
///   1.3 — 2026-10-01: #1434 — while the layout settles only the first label is placed
///   1.4 — 2026-10-01: #1438 — a label falls back to a place above its node (owner decision D10),
///          and keeps clear of obstacles: the fixtures that pinned "skipped, not moved" now pin
///          the place above, and drop a label only when both places are taken
///   1.5 — 2026-11-12 (FRUS Explorer Light, S24c): in FRUSCoreKit's package too, where the rules now are;
///          `plateOverlaps(placed:requests:)` reads a touching edge as no overlap on Linux too
struct GraphNodeLabelTests {

    /// A label's size as the canvas would measure it, estimated at 0.55 em a character and 1.25 em
    /// a line, which is close to the system font at the graphs' 8–9 pt. The rules under test hold
    /// for any size; the estimate only has to be realistic enough that a laid-out graph collides.
    static func estimatedSize(_ label: String, fontSize: CGFloat = 8) -> CGSize {
        CGSize(width: CGFloat(label.count) * fontSize * 0.55, height: fontSize * 1.25)
    }

    /// A request for a node at `x`, `y` with a disc of `radius` and a label `width` wide.
    private func request(_ id: String, x: CGFloat, y: CGFloat, radius: CGFloat = 12,
                         width: CGFloat = 80) -> GraphLabelRequest<String> {
        GraphLabelRequest(id: id, center: CGPoint(x: x, y: y), radius: radius,
                          size: CGSize(width: width, height: 10))
    }

    /// Every way a set of placed labels breaks the placement's promise, described: two placed rects
    /// closer than `GraphNodeLabels.clearance` (overlapping included), the first request's among
    /// them; or a partner's placed rect closer than that to the outline of a node other than its
    /// own (`discsUnder(_:of:requests:)`). The first request's label — the centre's — is exempt
    /// from the disc rule only: by the owner's decision (2026-09-24) it is drawn on a plate over
    /// whatever lies under it. Empty when the placement is clean.
    static func clearanceViolations<ID: Hashable>(placed: [ID: CGRect],
                                                  requests: [GraphLabelRequest<ID>]) -> [String] {
        let c = GraphNodeLabels.clearance
        var violations: [String] = []
        let rects = Array(placed)
        for i in rects.indices {
            for j in rects.indices where j > i {
                let a = rects[i].value, b = rects[j].value
                if a.intersects(b) || (a.minX < b.maxX + c && b.minX < a.maxX + c
                                       && a.minY < b.maxY + c && b.minY < a.maxY + c) {
                    violations.append("labels \(rects[i].key) and \(rects[j].key) at \(a) and \(b)")
                }
            }
            if rects[i].key != requests.first?.id {
                violations += discsUnder(rects[i].value, of: rects[i].key, requests: requests)
            }
        }
        return violations
    }

    /// Each node other than `id` whose outline comes within `GraphNodeLabels.clearance` of `rect` —
    /// its disc, or a `.square` node's whole square — described. For a partner's label that is a
    /// violation; for the centre's it is what its plate is drawn over.
    static func discsUnder<ID: Hashable>(_ rect: CGRect, of id: ID,
                                         requests: [GraphLabelRequest<ID>]) -> [String] {
        let c = GraphNodeLabels.clearance
        return requests.filter { other in
            guard other.id != id else { return false }
            let dx = max(rect.minX - other.center.x, 0, other.center.x - rect.maxX)
            let dy = max(rect.minY - other.center.y, 0, other.center.y - rect.maxY)
            return other.shape == .square
                ? hypot(max(dx - other.radius, 0), max(dy - other.radius, 0)) < c
                : hypot(dx, dy) < other.radius + c
        }.map { "label \(id) at \(rect) and node \($0.id)" }
    }

    /// Every placed partner label that overlaps the plate the canvas draws
    /// (`GraphNodeLabels.plate(for:placed:)`), described; the owner's rule is that none does. Empty
    /// too when there is no plate, so a caller that needs one asserts it separately.
    static func plateOverlaps<ID: Hashable>(placed: [ID: CGRect],
                                            requests: [GraphLabelRequest<ID>]) -> [String] {
        guard let plate = GraphNodeLabels.plate(for: requests, placed: placed) else { return [] }
        // Open intervals, as `CGRect.intersects` has them on Apple platforms: Linux's Foundation counts a
        // shared edge as an intersection, which the label that touches the plate's side would fail.
        return placed.filter { label in
            label.key != requests.first?.id
                && label.value.minX < plate.maxX && plate.minX < label.value.maxX
                && label.value.minY < plate.maxY && plate.minY < label.value.maxY
        }
            .map { "label \($0.key) at \($0.value) and the plate at \(plate)" }
    }

    // MARK: shortLabel

    @Test("A name that fits the limit is drawn whole, with no mark")
    func aNameThatFitsIsWhole() {
        #expect(GraphNodeLabels.shortLabel("Kennan, George", limit: 14) == "Kennan, George")
        #expect(GraphNodeLabels.shortLabel("Rusk, Dean", limit: 14) == "Rusk, Dean")
    }

    @Test("A longer name is cut at the last word boundary within the limit and ends in an ellipsis")
    func aCutEndsAtAWordBoundaryWithAnEllipsis() {
        // Fourteen characters leave thirteen before the "…": "Bohlen, Charl" ends inside a word,
        // so the cut backs up to the boundary after "Bohlen," and drops the comma it leaves hanging.
        #expect(GraphNodeLabels.shortLabel("Bohlen, Charles E.", limit: 14) == "Bohlen…")
        // The boundary can fall exactly at the limit: "Truman, Harry" is thirteen whole characters.
        #expect(GraphNodeLabels.shortLabel("Truman, Harry S.", limit: 14) == "Truman, Harry…")
        // A period ends an initial rather than hanging, so it stays.
        #expect(GraphNodeLabels.shortLabel("Johnson, U. Alexis", limit: 14) == "Johnson, U.…")
    }

    @Test("A name with no word boundary within the limit is cut hard, and still marked")
    func aCutWithNoBoundaryIsHardAndMarked() {
        #expect(GraphNodeLabels.shortLabel("frus1961-63v07-09mSupp", limit: 12) == "frus1961-63…")
        // A space AFTER the limit is no boundary within it.
        #expect(GraphNodeLabels.shortLabel("Vissarionovich, Iosif", limit: 12) == "Vissarionov…")
        // A boundary that would leave nothing but a comma before it is no boundary either: the
        // label is never the mark alone.
        #expect(GraphNodeLabels.shortLabel(", Vissarionovich Iosif", limit: 12) == ", Vissarion…")
    }

    // MARK: place

    /// The row above both nodes of the same-height fixtures, as an obstacle: it takes the place
    /// above each node (y 75…85), so only the places under them compete.
    private static let rowAbove = CGRect(x: 0, y: 60, width: 400, height: 20)

    @Test("Of two nodes at the same height closer than their labels are wide, the higher-ranked label goes under its node and the other above its own")
    func sameHeightNeighboursSplitUnderAndAbove() {
        // Labels 80 pt wide under nodes 50 pt apart: 60…140 against 110…190.
        let a = request("a", x: 100, y: 100), b = request("b", x: 150, y: 100)
        let ab = GraphNodeLabels.place([a, b])
        #expect(ab["a"] == GraphNodeLabels.labelRect(for: a))
        #expect(ab["b"] == GraphNodeLabels.labelRectAbove(for: b), "\(ab)")
        let ba = GraphNodeLabels.place([b, a])
        #expect(ba["b"] == GraphNodeLabels.labelRect(for: b))
        #expect(ba["a"] == GraphNodeLabels.labelRectAbove(for: a), "\(ba)")
        // The same pair ranked behind a far first label: the order still decides between two
        // partners, not only between the first label and the rest.
        let first = request("first", x: 600, y: 600)
        #expect(GraphNodeLabels.place([first, a, b])["b"] == GraphNodeLabels.labelRectAbove(for: b))
        #expect(GraphNodeLabels.place([first, b, a])["a"] == GraphNodeLabels.labelRectAbove(for: a))
        // With the place above taken too, the lower-ranked label is not drawn.
        #expect(Set(GraphNodeLabels.place([a, b], avoiding: [Self.rowAbove]).keys) == ["a"])
        #expect(Set(GraphNodeLabels.place([first, b, a], avoiding: [Self.rowAbove]).keys) == ["first", "b"])
        // The control: the same two nodes 200 pt apart keep both labels under their nodes.
        let far = request("b", x: 300, y: 100)
        #expect(GraphNodeLabels.place([a, far])["b"] == GraphNodeLabels.labelRect(for: far))
    }

    @Test("The place above a node is the mirror of the place under it")
    func thePlaceAboveMirrorsThePlaceUnder() {
        let node = GraphLabelRequest(id: "n", center: CGPoint(x: 100, y: 200), radius: 20,
                                     size: CGSize(width: 60, height: 10))
        #expect(GraphNodeLabels.labelRect(for: node)
                == CGRect(x: 70, y: 200 + 20 + GraphNodeLabels.spacing, width: 60, height: 10))
        #expect(GraphNodeLabels.labelRectAbove(for: node)
                == CGRect(x: 70, y: 200 - 20 - GraphNodeLabels.spacing - 10, width: 60, height: 10))
    }

    @Test("A partner label keeps clear of an obstacle under its node and above it, and is not drawn when both are taken")
    func aLabelKeepsClearOfObstacles() {
        let first = request("first", x: 600, y: 600)
        let node = request("n", x: 100, y: 100)                  // under: y 115…125; above: y 75…85
        let under = CGRect(x: 90, y: 127, width: 20, height: 5)   // 2 pt below the place under
        let above = CGRect(x: 90, y: 68, width: 20, height: 5)    // 2 pt above the place above
        #expect(GraphNodeLabels.place([first, node])["n"] == GraphNodeLabels.labelRect(for: node))
        #expect(GraphNodeLabels.place([first, node], avoiding: [under])["n"]
                == GraphNodeLabels.labelRectAbove(for: node))
        #expect(GraphNodeLabels.place([first, node], avoiding: [under, above])["n"] == nil)
        // 4 pt away is clear.
        let clearUnder = under.offsetBy(dx: 0, dy: 2)
        #expect(GraphNodeLabels.place([first, node], avoiding: [clearUnder])["n"]
                == GraphNodeLabels.labelRect(for: node))
        // The first label is placed whatever lies under it, an obstacle included.
        let focusUnder = CGRect(x: 590, y: 615, width: 20, height: 5)
        #expect(GraphNodeLabels.place([first, node], avoiding: [focusUnder])["first"]
                == GraphNodeLabels.labelRect(for: first))
    }

    @Test("A border passed as thin rects keeps a label from crossing it, not from sitting inside it")
    func aBorderIsCrossedByNoLabel() {
        let first = request("first", x: 600, y: 600)
        // A box from y 50 to 122, whose bottom edge runs through the place under the node (y 115…125).
        let box = CGRect(x: 40, y: 50, width: 120, height: 72)
        let border = [CGRect(x: box.minX, y: box.minY - 0.5, width: box.width, height: 1),
                      CGRect(x: box.minX, y: box.maxY - 0.5, width: box.width, height: 1),
                      CGRect(x: box.minX - 0.5, y: box.minY, width: 1, height: box.height),
                      CGRect(x: box.maxX - 0.5, y: box.minY, width: 1, height: box.height)]
        let node = request("n", x: 100, y: 100)
        // Across the bottom edge under the node; wholly inside the box above it.
        #expect(GraphNodeLabels.place([first, node], avoiding: border)["n"]
                == GraphNodeLabels.labelRectAbove(for: node))
        // A box whose bottom edge clears the place under leaves the label there.
        let roomy = CGRect(x: 40, y: 50, width: 120, height: 90)
        let roomyBottom = [CGRect(x: roomy.minX, y: roomy.maxY - 0.5, width: roomy.width, height: 1)]
        #expect(GraphNodeLabels.place([first, node], avoiding: roomyBottom)["n"]
                == GraphNodeLabels.labelRect(for: node))
    }

    /// Two labels side by side, `gap` points apart, and how many the placement keeps.
    struct GapCase: CustomTestStringConvertible, Sendable {
        /// The space between the two labels' rects.
        let gap: CGFloat
        /// How many of the two labels are placed.
        let placed: Int
        /// The case name Swift Testing shows.
        var testDescription: String { "labels \(gap) pt apart place \(placed)" }
    }

    @Test("Labels that touch end to end count as overlapping; labels a few points apart do not",
          arguments: [GapCase(gap: 0, placed: 1), GapCase(gap: 2, placed: 1), GapCase(gap: 4, placed: 2)])
    func touchingLabelsCountAsOverlapping(_ gapCase: GapCase) {
        // "Bruce, David KTruman, Harry": two labels drawn end to end read as one string. The row
        // above is taken, so only the places under the nodes decide.
        let a = request("a", x: 100, y: 100)                         // label 60…140
        let b = request("b", x: 180 + gapCase.gap, y: 100)           // label 140+gap…
        #expect(GraphNodeLabels.place([a, b], avoiding: [Self.rowAbove]).count == gapCase.placed)
    }

    /// A node under another's label, `gap` points below it, and whether the upper label is kept.
    struct DiscCase: CustomTestStringConvertible, Sendable {
        /// The space between the upper label's bottom edge and the lower node's disc.
        let gap: CGFloat
        /// Whether the upper node's label is placed.
        let upperPlaced: Bool
        /// The case name Swift Testing shows.
        var testDescription: String { "a disc \(gap) pt under a label \(upperPlaced ? "keeps" : "drops") it" }
    }

    @Test("A partner's label that would cover another node's disc goes above its own node, even when that node ranks lower",
          arguments: [DiscCase(gap: -5, upperPlaced: false), DiscCase(gap: 2, upperPlaced: false),
                      DiscCase(gap: 4, upperPlaced: true)])
    func aLabelYieldsToAnotherNodesDisc(_ discCase: DiscCase) {
        // The upper label spans y 115…125 under its node; the lower node's 12 pt disc sits `gap`
        // below it. The two labels are far apart vertically, so only the disc can decide. A first
        // label far away takes the focus's rank, so `upper` is a partner that outranks the node it
        // yields to. `upperPlaced` is whether it keeps the place under its node.
        let first = request("first", x: 600, y: 600)
        let upper = request("upper", x: 100, y: 100)
        let lower = request("lower", x: 100, y: 125 + 12 + discCase.gap)
        let placed = GraphNodeLabels.place([first, upper, lower])
        #expect(placed["upper"] == (discCase.upperPlaced ? GraphNodeLabels.labelRect(for: upper)
                                                         : GraphNodeLabels.labelRectAbove(for: upper)))
        #expect(placed["lower"] != nil)
        #expect(placed["first"] != nil)
        // With the place above taken, a label that would cover the disc is not drawn at all.
        let blocked = GraphNodeLabels.place([first, upper, lower], avoiding: [Self.rowAbove])
        #expect((blocked["upper"] != nil) == discCase.upperPlaced)
    }

    @Test("The first label is placed over another node's disc, on the one plate, which no partner label overlaps")
    func theFirstLabelIsPlacedOverADiscOnItsPlate() {
        // The focus's label spans x 260…340, y 129…140 under its 26 pt disc; a partner's 20 pt disc
        // sits 50 pt below the centre, across it — the shape the iPad capture and both laid-out
        // co-mention graphs produce. #1384 and plan §3 A5 hold every label to the disc rule; by the
        // owner's decision of 2026-09-24 the centre's is placed anyway, on a plate.
        let focus = GraphLabelRequest(id: "focus", center: CGPoint(x: 300, y: 100), radius: 26,
                                      size: CGSize(width: 80, height: 11))
        let below = request("below", x: 300, y: 150, radius: 20)
        #expect(!Self.discsUnder(GraphNodeLabels.labelRect(for: focus), of: "focus",
                                 requests: [focus, below]).isEmpty)
        let placed = GraphNodeLabels.place([focus, below])
        #expect(placed["focus"] == CGRect(x: 260, y: 100 + 26 + GraphNodeLabels.spacing, width: 80, height: 11))
        // Its plate is 3 pt wider at each side and 1 pt taller above and below.
        #expect(GraphNodeLabels.plate(for: [focus, below], placed: placed)
                == CGRect(x: 257, y: 128, width: 86, height: 13))
        // There is one plate, the first request's — which every graph's priority order makes the
        // centre's — and none without a first label.
        #expect(GraphNodeLabels.plate(for: [below, focus], placed: GraphNodeLabels.place([below, focus]))
                == GraphNodeLabels.plateRect(behind: GraphNodeLabels.labelRect(for: below)))
        #expect(GraphNodeLabels.plate(for: [GraphLabelRequest<String>](), placed: [:]) == nil)
        // The partner's own label, under its own disc, keeps clear of the focus's and is placed.
        #expect(placed["below"] != nil)
        // A partner whose label would come within 1 pt of the focus's, over the plate, is not drawn
        // there, however high it ranks: it goes above its node, clear of the plate (#1438); with
        // that place taken it is not drawn. 2 pt further right its label touches the plate's side
        // without overlapping it, and keeps the place under its node.
        let beside = request("beside", x: 381, y: 114)          // label x 341…421, y 129…139
        #expect(GraphNodeLabels.place([focus, beside, below])["beside"]
                == GraphNodeLabels.labelRectAbove(for: beside))
        #expect(GraphNodeLabels.place([focus, beside, below],
                                      avoiding: [CGRect(x: 330, y: 80, width: 100, height: 22)])["beside"] == nil)
        let touching = request("beside", x: 383, y: 114)        // label x 343…423
        let kept = GraphNodeLabels.place([focus, touching, below])
        #expect(kept["beside"] == GraphNodeLabels.labelRect(for: touching))
        #expect(Self.plateOverlaps(placed: kept, requests: [focus, touching, below]).isEmpty)
        #expect(Self.clearanceViolations(placed: kept, requests: [focus, touching, below]).isEmpty)
    }

    @Test("A square node is kept clear of its corners, which a disc of its radius would leave out")
    func aSquareNodeIsClearedCornerToCorner() {
        // The archival network draws a class as a rounded square inside the square `radius` out
        // from its centre. A 20 pt square at (100, 100) has its corner at (120, 120); the label under
        // a 12 pt disc at (162, 107) spans x 122…202 and y 122…132, 2 pt right of and 2 pt below
        // that corner — 2.8 pt away, inside the clearance. A 20 pt disc at the same centre is
        // 31 pt from the label's corner, well clear, so only the square's corner decides.
        let first = request("first", x: 600, y: 600)
        let upper = request("upper", x: 162, y: 107)
        let square = GraphLabelRequest(id: "square", center: CGPoint(x: 100, y: 100), radius: 20,
                                       shape: .square, size: CGSize(width: 40, height: 10))
        #expect(GraphLabelRequest<String>.Shape.disc == request("x", x: 0, y: 0).shape,
                "a request is a disc unless it says otherwise")
        #expect(GraphNodeLabels.place([first, upper, square])["upper"] == nil)
        let disc = GraphLabelRequest(id: "disc", center: CGPoint(x: 100, y: 100), radius: 20,
                                     size: CGSize(width: 40, height: 10))
        #expect(GraphNodeLabels.place([first, upper, disc])["upper"] != nil)
    }

    @Test("A label is never blocked by its own node's disc, and sits spacing points under it")
    func aLabelIsNotBlockedByItsOwnDisc() {
        // Each is ranked behind a far first label, so the disc rule applies to it.
        let first = request("first", x: 700, y: 50)
        let partner = GraphLabelRequest(id: "partner", center: CGPoint(x: 100, y: 100), radius: 22,
                                        size: CGSize(width: 120, height: 30))
        #expect(GraphNodeLabels.place([first, partner])["partner"]
                == CGRect(x: 40, y: 100 + 22 + GraphNodeLabels.spacing, width: 120, height: 30))
        // The label starts exactly `radius + clearance` below its node, and measured back from a
        // centre at y = 483.3 that distance rounds to 28.999999999999943 for a 26 pt disc —
        // inside the clearance. Only the rule that a node's own disc is not "another" keeps it.
        let rounded = GraphLabelRequest(id: "rounded", center: CGPoint(x: 350, y: 483.3), radius: 26,
                                        size: CGSize(width: 60, height: 11))
        #expect(GraphNodeLabels.place([first, rounded])["rounded"] != nil)
    }

    @Test("The helpers that check a real layout report an overlap, a touch, a covered disc and a plate overlapped")
    func theClearanceCheckSeesEachViolation() {
        // The laid-out tests trust this helper to find what the placement must avoid, so each kind
        // of violation it looks for is shown to it once, over labels placed by hand.
        let a = request("a", x: 100, y: 100), b = request("b", x: 150, y: 100)
        let overlapping = [a, b].reduce(into: [String: CGRect]()) { $0[$1.id] = GraphNodeLabels.labelRect(for: $1) }
        #expect(Self.clearanceViolations(placed: overlapping, requests: [a, b]).count == 1)
        let touching = request("b", x: 180, y: 100)
        let touchingRects = [a, touching].reduce(into: [String: CGRect]()) { $0[$1.id] = GraphNodeLabels.labelRect(for: $1) }
        #expect(Self.clearanceViolations(placed: touchingRects, requests: [a, touching]).count == 1)
        // A disc under a partner's label is a violation. Under the first label, which is drawn on
        // its plate, it is not — `discsUnder` still reports it.
        let first = request("first", x: 600, y: 600)
        let disc = request("disc", x: 100, y: 130)
        let covered = ["a": GraphNodeLabels.labelRect(for: a)]
        #expect(Self.clearanceViolations(placed: covered, requests: [first, a, disc]).count == 1)
        #expect(Self.clearanceViolations(placed: covered, requests: [a, disc]).isEmpty)
        #expect(Self.discsUnder(GraphNodeLabels.labelRect(for: a), of: "a", requests: [a, disc]).count == 1)
        #expect(Self.clearanceViolations(placed: covered, requests: [first, a]).isEmpty)
        // A partner label over the first label's plate is reported; one clear of it is not.
        let over = ["a": GraphNodeLabels.labelRect(for: a), "c": CGRect(x: 141, y: 115, width: 40, height: 10)]
        let clear = ["a": GraphNodeLabels.labelRect(for: a), "c": CGRect(x: 144, y: 115, width: 40, height: 10)]
        let pair = [a, request("c", x: 161, y: 100)]
        #expect(Self.plateOverlaps(placed: over, requests: pair).count == 1)
        #expect(Self.plateOverlaps(placed: clear, requests: pair).isEmpty)
        // A square's corner is a violation where a disc of the same radius would not be.
        let corner = ["a": CGRect(x: 121, y: 121, width: 40, height: 10)]
        let square = GraphLabelRequest(id: "square", center: CGPoint(x: 100, y: 100), radius: 20,
                                       shape: .square, size: CGSize(width: 40, height: 10))
        let round = GraphLabelRequest(id: "round", center: CGPoint(x: 100, y: 100), radius: 20,
                                      size: CGSize(width: 40, height: 10))
        #expect(Self.clearanceViolations(placed: corner, requests: [square]).count == 1)
        #expect(Self.clearanceViolations(placed: corner, requests: [round]).isEmpty)
    }

    @Test("While the layout settles only the first label is placed, over a disc as ever; settled, every label that fits (#1434)")
    func whileTheLayoutSettlesOnlyTheFirstLabelIsPlaced() {
        // Four labels, each clear of every other label and of every other disc but one: the disc of
        // `under` lies under the first label, which is placed over it either way — the centre's
        // exemption holds while the layout settles too. A settled layout places all four.
        let first = request("first", x: 100, y: 100)            // label x 60…140, y 115…125
        let under = request("under", x: 100, y: 130)            // disc y 118…142, label y 145…155
        let a = request("a", x: 400, y: 300)
        let b = request("b", x: 700, y: 500)
        let requests = [first, a, b, under]
        let settled = GraphNodeLabels.place(requests)
        #expect(Set(settled.keys) == ["first", "a", "b", "under"],
                "the fixture's labels no longer all fit: \(settled.keys.sorted())")
        #expect(!Self.discsUnder(GraphNodeLabels.labelRect(for: first), of: "first", requests: requests).isEmpty,
                "no disc lies under the first label any more")
        // The default is a settled layout: the archival network, whose layout never animates,
        // passes nothing.
        #expect(GraphNodeLabels.place(requests, settling: false) == settled)
        let settling = GraphNodeLabels.place(requests, settling: true)
        #expect(Array(settling.keys) == ["first"], "placed while settling: \(settling.keys.sorted())")
        #expect(settling["first"] == GraphNodeLabels.labelRect(for: first))
        // The one plate is still the first label's.
        #expect(GraphNodeLabels.plate(for: requests, placed: settling)
                == GraphNodeLabels.plateRect(behind: GraphNodeLabels.labelRect(for: first)))
        // Nothing to place is nothing placed.
        #expect(GraphNodeLabels.place([GraphLabelRequest<String>](), settling: true).isEmpty)
    }
}

#if !SWIFT_PACKAGE // the co-mention graph's settling layout, and its labels as its canvas places them, are the app's (SwiftUI)
// MARK: - GraphLayoutFrames (#1434)

/// Watches an animated graph layout from the moment it starts until it settles (#1434), the way the
/// canvas sees it: every 2 ms it reads the view model's positions and asks what the canvas would
/// label on a frame drawn then, and once the view model says the layout has settled it watches
/// 300 ms more for any pass published after that.
///
/// The co-mention and volume graphs' label suites drive their real view models through it; the
/// layout runs on the main actor, so each 2 ms sleep is a turn for its task.
///
/// Version history:
///   1.0 — 2026-10-01: #1434
@MainActor
enum GraphLayoutFrames {

    /// What one animated layout looked like while it ran and after it settled.
    struct Tracked<ID: Hashable> {
        /// How many times the positions changed while the view model said the layout was settling —
        /// the passes the sample saw. A sample that saw none watched no animation.
        var framesWhileSettling = 0
        /// Each distinct set of labels the canvas would have drawn while the layout was settling, in
        /// the order first seen.
        var labelsWhileSettling: [Set<ID>] = []
        /// Whether any node moved in the 300 ms after the view model said the layout had settled.
        var movedAfterSettling = false
    }

    /// The layout did not settle within the time allowed.
    struct NeverSettled: Error, CustomStringConvertible {
        /// The time allowed.
        let timeout: Duration
        /// Says how long it waited.
        var description: String { "the layout was still settling after \(timeout)" }
    }

    /// Samples an animated layout until it settles, then watches it 300 ms more.
    /// - Parameters:
    ///   - settling: The view model's `isLayoutSettling`.
    ///   - positions: The view model's `nodePositions`.
    ///   - drawn: The ids the canvas would label on a frame drawn now.
    ///   - timeout: How long the layout may take to settle before the sample gives up.
    /// - Returns: What the sample saw.
    /// - Throws: `NeverSettled` when the layout is still settling after `timeout`.
    static func track<ID: Hashable, Positions: Equatable>(
        settling: () -> Bool,
        positions: () -> Positions,
        drawn: () -> Set<ID>,
        timeout: Duration = .seconds(10)
    ) async throws -> Tracked<ID> {
        var tracked = Tracked<ID>()
        let clock = ContinuousClock()
        let deadline = clock.now + timeout
        var last = positions()
        while settling() {
            guard clock.now < deadline else { throw NeverSettled(timeout: timeout) }
            let now = positions()
            if now != last {
                tracked.framesWhileSettling += 1
                last = now
            }
            let labels = drawn()
            if !tracked.labelsWhileSettling.contains(labels) {
                tracked.labelsWhileSettling.append(labels)
            }
            try await Task.sleep(for: .milliseconds(2))
        }
        let settled = positions()
        try await Task.sleep(for: .milliseconds(300))
        tracked.movedAfterSettling = positions() != settled
        return tracked
    }
}

// MARK: - PersonCoMentionLabelTests (#1384)

/// The co-mention graph's side of #1384: which label is placed first, how long a name may run, how
/// big each disc is drawn, and that over a layout the graph really produces the focus is labelled,
/// on its plate, over the disc under it, while no partner label touches another label, overlaps the
/// plate or covers a disc.
///
/// Version history:
///   1.0 — 2026-09-24: #1384
///   1.1 — 2026-09-24: #1384 review — names as the authority index stores them, the disc radius
///          pinned, and the laid-out graphs' focus label held to the disc rule with their counts
///   1.2 — 2026-09-24: #1384 review round 2 — by the owner's decision the laid-out graphs' focus is
///          labelled over the disc under it, on the one plate, which no partner label overlaps
///   1.3 — 2026-10-01: #1434 — an animated layout labels only the focus until its last pass, and a
///          layout settled at once (Reduce Motion) never holds the labels back. These run the view
///          model's real layout task, so they fail the same way on any destination
@MainActor
struct PersonCoMentionLabelTests {

    /// The focus's name as the bundled person authority stores it (`person-authority-index.json`'s
    /// `n`), which is what the rollup builder names a person by wherever it has an authority id.
    private static let focusName = "Acheson, Dean Gooderham"

    /// Twenty-four partners' names as the authority stores them — the names the graph draws for
    /// these people (13 to 32 characters) — so a laid-out graph cuts some and collides.
    private static let partnerNames = [
        "Truman, Harry S.", "Marshall, George Catlett", "Bohlen, Charles Eustis (“Chip”)",
        "Kennan, George Frost", "Bruce, David Kirkpatrick Este", "Harriman, William Averell",
        "Byrnes, James Francis", "Forrestal, James V.", "Lovett, Robert Abercrombie",
        "Vandenberg, Arthur H.", "Dulles, John Foster", "Nitze, Paul Henry", "Rusk, David Dean",
        "Eisenhower, Dwight D.", "Stalin, Joseph", "Molotov, Vyacheslav Mikhailovich",
        "Bevin, Ernest", "Attlee, Clement R.", "Bidault, Georges P.", "Clay, Lucius DuBignon",
        "MacArthur, Douglas", "Hickerson, John Dewey", "Jessup, Philip Caryl", "Webb, James Edwin",
    ]

    @Test("At the shipped limit the capture's four names keep surname and given name, and every cut is marked")
    func theShippedLimitKeepsTheCapturesGivenNames() {
        let limit = PersonCoMentionGraphViewModel.labelLimit
        // The four people #1384's capture cut or overlapped ("Bruce, David K", "Truman, Harry",
        // "Kennan, George", "Bohlen, Charle"), named as the authority stores them. A word-boundary
        // cut at fourteen would draw two of them as "Kennan…" and "Bohlen…", and Truman's as
        // "Truman, Harry…".
        let drawn = ["Bruce, David Kirkpatrick Este", "Truman, Harry S.", "Kennan, George Frost",
                     "Bohlen, Charles Eustis (“Chip”)"]
            .map { GraphNodeLabels.shortLabel($0, limit: limit) }
        #expect(drawn == ["Bruce, David…", "Truman, Harry S.", "Kennan, George…", "Bohlen, Charles…"])
        #expect(drawn.allSatisfy { $0.count <= limit })
    }

    @Test("A partner's disc is 12 pt plus up to 10 pt by shared documents, 3 pt more while the dock shows it")
    func aPartnersDiscScalesWithSharedDocumentsAndGrowsWhenShown() {
        // The placement keeps every label clear of these radii, and the canvas draws its discs at
        // them, so a change here moves both — the audit claims pin that the canvas reads
        // `nodeRadius(for:)`; this pins what it returns.
        let vm = PersonCoMentionGraphViewModel(focusRollupId: 1, focusName: "Focus")
        vm.nodes = [PersonCoMentionNode(rollupId: 1, name: "Focus", sharedWithFocus: 0),
                    PersonCoMentionNode(rollupId: 2, name: "Two", sharedWithFocus: 4),
                    PersonCoMentionNode(rollupId: 3, name: "Three", sharedWithFocus: 2),
                    PersonCoMentionNode(rollupId: 4, name: "Four", sharedWithFocus: 1)]
        let radii = { [1, 2, 3, 4].map { vm.nodeRadius(for: $0) } }
        // The focus is fixed; a partner is 12 + 10 × its share of the largest partner's documents.
        #expect(radii() == [PersonCoMentionGraphViewModel.focusRadius, 22, 17, 14.5])
        // A pinned partner is emphasised, 3 pt larger.
        vm.toggleSelection(3)
        #expect(radii() == [PersonCoMentionGraphViewModel.focusRadius, 22, 20, 14.5])
        // A hovered one is the displayed partner instead (#1383), and only it is emphasised.
        vm.hoverChanged(4, hovering: true)
        #expect(radii() == [PersonCoMentionGraphViewModel.focusRadius, 22, 17, 17.5])
    }

    @Test("Labels are ranked: the focus, the partner the dock shows, then partners by shared documents")
    func labelsAreRankedFocusDisplayedThenShared() async throws {
        let (dir, store) = try makeLayoutStore(names: Array(Self.partnerNames.prefix(4)))
        defer { try? FileManager.default.removeItem(at: dir) }
        let vm = PersonCoMentionGraphViewModel(focusRollupId: 1, focusName: Self.focusName)
        await vm.load(from: store)
        #expect(vm.error == nil)
        // Rollups 2…5 share 24, 23, 22, 21 documents with the focus.
        #expect(vm.labelPriority == [1, 2, 3, 4, 5])
        // A click pins the lowest-ranked partner: its label goes second, and only once.
        vm.toggleSelection(5)
        #expect(vm.labelPriority == [1, 5, 2, 3, 4])
        // A hover shows another partner in the dock (#1383), and its label outranks the pinned one's.
        vm.hoverChanged(4, hovering: true)
        #expect(vm.labelPriority == [1, 4, 2, 3, 5])
        vm.hoverChanged(4, hovering: false)
        #expect(vm.labelPriority == [1, 5, 2, 3, 4])
    }

    @Test("A node with no position or no measured size asks for no label")
    func aNodeWithNoPositionOrSizeAsksForNoLabel() {
        let vm = PersonCoMentionGraphViewModel(focusRollupId: 1, focusName: "Focus")
        vm.nodes = [PersonCoMentionNode(rollupId: 1, name: "Focus", sharedWithFocus: 0),
                    PersonCoMentionNode(rollupId: 2, name: "Two", sharedWithFocus: 2),
                    PersonCoMentionNode(rollupId: 3, name: "Three", sharedWithFocus: 1)]
        vm.nodePositions = [1: CGPoint(x: 200, y: 200), 2: CGPoint(x: 300, y: 200)]
        let size = CGSize(width: 40, height: 10)
        // Rollup 3 has a size and no position.
        #expect(vm.labelRequests(sizes: [1: size, 2: size, 3: size]).map(\.id) == [1, 2])
        // Rollup 2 has a position and no size.
        #expect(vm.labelRequests(sizes: [1: size, 3: size]).map(\.id) == [1])
        // Each request carries the radius the canvas draws the disc at.
        #expect(vm.labelRequests(sizes: [1: size, 2: size]).map(\.radius)
                == [PersonCoMentionGraphViewModel.focusRadius, 22])
    }

    /// One laid-out case: a canvas and how many of the 25 labels fit on it.
    struct LayoutCase: CustomTestStringConvertible, Sendable {
        /// The canvas.
        let canvas: CGSize
        /// Labels placed there, the focus's counted.
        let placed: Int
        /// The case name Swift Testing shows.
        var testDescription: String { "\(Int(canvas.width)) × \(Int(canvas.height)) places \(placed)" }
    }

    @Test("Over a layout the graph produces, the focus is labelled over the disc under it, and no partner label touches a label, the plate or a disc",
          arguments: [LayoutCase(canvas: CGSize(width: 700, height: 520), placed: 21),
                      LayoutCase(canvas: CGSize(width: 360, height: 420), placed: 19)])
    func aLaidOutGraphPlacesClearLabels(_ layoutCase: LayoutCase) async throws {
        let (dir, store) = try makeLayoutStore(names: Self.partnerNames)
        defer { try? FileManager.default.removeItem(at: dir) }
        let vm = PersonCoMentionGraphViewModel(focusRollupId: 1, focusName: Self.focusName)
        await vm.load(from: store)
        #expect(vm.error == nil)
        #expect(vm.partners.count == 24)
        // Reduce Motion settles the layout synchronously through the same `runPhysics` the view runs.
        vm.onCanvasSizeChanged(layoutCase.canvas, reduceMotion: true)
        #expect(vm.nodePositions.count == 25)

        var sizes: [Int: CGSize] = [:]
        for id in vm.allRollupIds {
            sizes[id] = GraphNodeLabelTests.estimatedSize(vm.label(for: id),
                                                          fontSize: id == 1 ? 9 : 8)
        }
        let requests = vm.labelRequests(sizes: sizes)
        let placed = GraphNodeLabels.place(requests)

        #expect(requests.count == 25)
        // Measured: in both layouts rollup 5's disc sits under the focus's label, which #1384's
        // rule would drop. By the owner's decision the focus is labelled anyway, on its plate.
        let focusRect = GraphNodeLabels.labelRect(for: requests[0])
        let under = GraphNodeLabelTests.discsUnder(focusRect, of: 1, requests: requests)
        #expect(!under.isEmpty, "no disc lies under the focus's label in this layout any more")
        #expect(placed[1] == focusRect, "the focus is labelled under its node whatever lies there")
        // One plate, the focus's, and no partner label overlaps it.
        #expect(GraphNodeLabels.plate(for: requests, placed: placed)
                == GraphNodeLabels.plateRect(behind: focusRect))
        let overlaps = GraphNodeLabelTests.plateOverlaps(placed: placed, requests: requests)
        #expect(overlaps.isEmpty, "\(overlaps)")
        // Pinned, so the counts `labelLimit`'s comment states cannot drift unnoticed; the sizes are
        // `estimatedSize`'s, not a font's.
        #expect(placed.count == layoutCase.placed, "placed \(placed.count) of \(requests.count)")
        let violations = GraphNodeLabelTests.clearanceViolations(placed: placed, requests: requests)
        #expect(violations.isEmpty, "\(violations.count) violation(s): \(violations.prefix(5))")
    }

    @Test("While the layout animates only the focus is labelled; its last pass places the settled labels (#1434)")
    func anAnimatedLayoutLabelsOnlyTheFocusUntilItSettles() async throws {
        let (dir, store) = try makeLayoutStore(names: Self.partnerNames)
        defer { try? FileManager.default.removeItem(at: dir) }
        let vm = PersonCoMentionGraphViewModel(focusRollupId: 1, focusName: Self.focusName)
        await vm.load(from: store)
        #expect(vm.partners.count == 24)
        var sizes: [Int: CGSize] = [:]
        for id in vm.allRollupIds {
            sizes[id] = GraphNodeLabelTests.estimatedSize(vm.label(for: id), fontSize: id == 1 ? 9 : 8)
        }
        // What the canvas places on a frame drawn now: its own call, with the flag it reads.
        func drawn() -> [Int: CGRect] {
            GraphNodeLabels.place(vm.labelRequests(sizes: sizes), settling: vm.isLayoutSettling)
        }

        // Reduce Motion off and 25 nodes: the layout animates, as it does after a load, a re-centre
        // or a resize.
        vm.onCanvasSizeChanged(CGSize(width: 700, height: 520), reduceMotion: false)
        let tracked = try await GraphLayoutFrames.track(settling: { vm.isLayoutSettling },
                                                        positions: { vm.nodePositions },
                                                        drawn: { Set(drawn().keys) })
        // Every frame drawn while it moved — the layout's own published passes, sampled every 2 ms —
        // labelled the focus alone, so no partner label came and went.
        #expect(tracked.framesWhileSettling >= 3,
                "saw \(tracked.framesWhileSettling) layout pass(es) while settling: the sample missed the animation")
        #expect(tracked.labelsWhileSettling == [[1]], "labelled while settling: \(tracked.labelsWhileSettling)")
        // The flag clears on the last pass, not before: nothing moves after it.
        #expect(tracked.movedAfterSettling == false, "the layout kept moving after it said it had settled")
        // Settled, the canvas places what a layout that never animated places from the same positions.
        let settled = drawn()
        #expect(settled == GraphNodeLabels.place(vm.labelRequests(sizes: sizes)))
        #expect(settled.count > 1, "only \(settled.count) label(s) placed on the settled layout")
    }

    @Test("A layout settled at once never holds the labels back, and it ends an animated one (#1434)")
    func aLayoutSettledAtOnceIsNeverSettling() async throws {
        let (dir, store) = try makeLayoutStore(names: Self.partnerNames)
        defer { try? FileManager.default.removeItem(at: dir) }
        let vm = PersonCoMentionGraphViewModel(focusRollupId: 1, focusName: Self.focusName)
        await vm.load(from: store)
        // Reduce Motion: settled at once.
        vm.onCanvasSizeChanged(CGSize(width: 700, height: 520), reduceMotion: true)
        #expect(!vm.isLayoutSettling)
        // An animated layout, then a Reduce Motion one before it rests (a resize under Reduce
        // Motion, say): the second is settled at once, and the first, cancelled, neither moves a
        // node nor sets the flag again.
        vm.onCanvasSizeChanged(CGSize(width: 640, height: 480), reduceMotion: false)
        #expect(vm.isLayoutSettling)
        vm.onCanvasSizeChanged(CGSize(width: 700, height: 520), reduceMotion: true)
        #expect(!vm.isLayoutSettling)
        let resting = vm.nodePositions
        try await Task.sleep(for: .milliseconds(400))
        #expect(!vm.isLayoutSettling)
        #expect(vm.nodePositions == resting, "the cancelled layout went on publishing")
    }

    // MARK: - Fixture

    /// A fixture that could not be built.
    private struct FixtureError: Error {
        /// What failed, with SQLite's own message where there is one.
        let message: String
    }

    /// A store whose focus (rollup 1) shares 24, 23, 22 … documents with the partners named, in
    /// order (rollups 2…): document `dJ` mentions the focus and every partner `k` with `k + J ≤ 25`,
    /// so partners also co-occur with one another, as they do in a real ego graph.
    private func makeLayoutStore(names: [String]) throws -> (dir: URL, store: PersonMentionStore) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSCoMentionLabels-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let fts5 = try FTS5Store(databaseURL: dbURL)
        _ = try IndexingPipeline(fts5Store: fts5, databaseURL: dbURL,
                                 volumesDirectory: volDir, concurrencyLimit: 1)

        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK,
              let db else {
            throw FixtureError(message: "label fixture: cannot open")
        }
        defer { sqlite3_close_v2(db) }
        let everyone = [Self.focusName] + names
        var statements: [String] = []
        for (index, name) in everyone.enumerated() {
            let rollup = index + 1
            let quoted = name.replacingOccurrences(of: "'", with: "''")
            statements.append("INSERT INTO person_rollup (rollup_id, namekey, canonical_name, mention_count) VALUES (\(rollup), '\(quoted.lowercased())', '\(quoted)', 1)")
            statements.append("INSERT INTO person_rollup_member (volume_id, ref, rollup_id) VALUES ('v1', 'p_\(rollup)', \(rollup))")
        }
        for document in 1...24 {
            statements.append("INSERT INTO person_mentions (volume_id, document_id, person_ref) VALUES ('v1', 'd\(document)', 'p_1')")
            for partner in 1...names.count where partner + document <= 25 {
                statements.append("INSERT INTO person_mentions (volume_id, document_id, person_ref) VALUES ('v1', 'd\(document)', 'p_\(partner + 1)')")
            }
        }
        for sql in statements {
            guard sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK else {
                throw FixtureError(message: "label fixture: \(String(cString: sqlite3_errmsg(db)))")
            }
        }
        return (dir, try PersonMentionStore(databaseURL: dbURL))
    }
}
#endif

// MARK: - PersonAnalyticsMathTests

/// Tests for the pure `PersonAnalyticsMath` transforms (flatten / normalize / decade bucket).
///
/// Version history:
///   1.0 — CA-5 (analytics CA-track): initial implementation
///   1.1 — 2026-12-29 (row L206, the owner's answers 954 and 960): a period with too few documents has no share. The
///          fixture's numbers are larger than they were, since a year of 5 or 10 documents has none now
struct PersonAnalyticsMathTests {

    /// Kissinger's documents and the ones that could name anyone, by year.
    private static let documents = [1: [1961: 6, 1969: 4, 1970: 50, 1980: 90]]
    private static let totals = [1961: 60, 1965: 120, 1969: 20, 1970: 50]

    /// Robert Lansing's, read from an index of the whole series on 2026-12-28: more documents from before 1952 name him than
    /// anyone else. 3 of the 13 of the 1920s do, and 1 of the 3 of 1911.
    private static let lansing = [1911: 1, 1914: 180, 1915: 263, 1916: 339, 1917: 746, 1918: 1_034, 1919: 153, 1920: 3]
    private static let early = [1911: 3, 1913: 2, 1914: 1_368, 1915: 1_553, 1916: 1_307, 1917: 3_078, 1918: 4_472, 1919: 1_013,
                                1920: 7, 1928: 2, 1929: 4]

    private func points(_ documents: [Int: [Int: Int]] = documents, totals: [Int: Int] = totals, range: ClosedRange<Int>,
                        byDecade: Bool, isShare: Bool) -> [Int: Double] {
        let points = PersonAnalyticsMath.points(documents: documents, datedTotals: totals, names: [1: "Kissinger"],
                                                range: range, byDecade: byDecade, isShare: isShare)
        #expect(points.allSatisfy { $0.rollupId == 1 && $0.name == "Kissinger" })
        #expect(points.map(\.year) == points.map(\.year).sorted())
        return Dictionary(uniqueKeysWithValues: points.map { ($0.year, $0.value) })
    }

    @Test("By year, a point is the year's documents, or their share of its dated documents, inside the chart's years")
    func byYear() {
        #expect(points(range: 1969...1975, byDecade: false, isShare: false) == [1969: 4, 1970: 50])
        #expect(points(range: 1969...1975, byDecade: false, isShare: true) == [1969: 0.2, 1970: 1])
        // 1980 has no dated document to be a share of, so it has a count and no share.
        #expect(points(range: 1961...1980, byDecade: false, isShare: false)[1980] == 90)
        #expect(points(range: 1961...1980, byDecade: false, isShare: true)[1980] == nil)
        #expect(points(totals: [1969: 0], range: 1861...1992, byDecade: false, isShare: true).isEmpty)
        // Several people, in one order.
        let two = PersonAnalyticsMath.points(documents: [2: [1970: 1], 1: [1971: 1, 1970: 4]], datedTotals: [:],
                                             names: [:], range: 1861...1992, byDecade: false, isShare: false)
        #expect(two.map(\.id) == ["1/1970", "1/1971", "2/1970"])
    }

    /// The owner's answer 838. A decade's share was the average of the yearly shares, over only the years that named the
    /// person: Gorbachev stood at 23.8% of the 1980s, where 762 of the decade's 6,212 dated documents name him, 12.3%.
    @Test("By decade, a share is the decade's documents that name the person over all of its dated documents")
    func byDecade() {
        #expect(points(range: 1861...1992, byDecade: true, isShare: false) == [1960: 10, 1970: 50, 1980: 90])
        // 1965 names no one and is in the decade all the same: 10 of 200, where the yearly shares average 15%.
        #expect(points(range: 1861...1992, byDecade: true, isShare: true) == [1960: 0.05, 1970: 1])
        // One document in one year of ten: 1%, and not the 10% of that year. Each year is too thin for a share of its own,
        // and the decade isn't.
        let years = Dictionary(uniqueKeysWithValues: (1980...1989).map { ($0, 10) })
        #expect(points([1: [1985: 1]], totals: years, range: 1861...1992, byDecade: true, isShare: true) == [1980: 0.01])
        #expect(points([1: [1985: 1]], totals: years, range: 1861...1992, byDecade: false, isShare: true).isEmpty)
    }

    /// The table gives both sides of a share, so what the chart draws can be worked out from the file, by decade too. A
    /// decade's two columns once gave its first year's numbers beside the whole decade's share.
    @Test("What a decade draws is what its two columns give, and both are of all ten years")
    func theColumnsGiveThePlottedShare() throws {
        let rows = PersonAnalyticsMath.periods(documents: [1961: 6, 1969: 4], datedTotals: Self.totals, range: 1861...1992,
                                               byDecade: true, isShare: true)
        let sixties = try #require(rows.first)
        #expect(rows.count == 1 && sixties.period == 1960)
        #expect(sixties.documents == 10 && sixties.datedTotal == 200)
        #expect(sixties.plotted == Double(sixties.documents) / 200)
        // In a chart of counts the row gives the same two numbers, and draws the first.
        let counts = PersonAnalyticsMath.periods(documents: [1961: 6, 1969: 4], datedTotals: Self.totals, range: 1861...1992,
                                                 byDecade: true, isShare: false)
        let count = try #require(counts.first)
        #expect(counts.count == 1 && count.documents == 10 && count.datedTotal == 200 && count.plotted == 10)
        // A year is its own, and one with no document that could name anyone has no second number.
        let years = PersonAnalyticsMath.periods(documents: [1969: 4, 1980: 90], datedTotals: Self.totals, range: 1962...1992,
                                                byDecade: false, isShare: false)
        #expect(years.map { $0.period } == [1969, 1980] && years.map { $0.datedTotal } == [20, nil])
    }

    /// The owner's answer 838. With the years set to 1953–1961, two years of the 1960s counted, and Khrushchev's line fell
    /// from 961 documents in the 1950s to 821 in the 1960s. In the whole decades it rises to 1,984.
    @Test("By decade, a decade that the years chosen cut counts whole, in a count and in both sides of a share")
    func aCutDecadeCountsWhole() {
        #expect(points(range: 1969...1975, byDecade: true, isShare: false) == [1960: 10, 1970: 50], "1961 is in the 1960s")
        #expect(points(range: 1969...1975, byDecade: true, isShare: true) == [1960: 0.05, 1970: 1])
        // By year the years chosen are the years counted.
        #expect(points(range: 1969...1975, byDecade: false, isShare: false) == [1969: 4, 1970: 50])
    }

    /// The owner's answer 960. With every year drawn, Lansing's highest would be 1920, at 42.9%: 3 of 7 documents.
    @Test("A year or a decade with fewer than 15 documents in volumes that tag people has no share, and keeps its count")
    func thinPeriodsHaveNoShare() throws {
        let shares = points([1: Self.lansing], totals: Self.early, range: 1861...1992, byDecade: false, isShare: true)
        #expect(shares.keys.sorted() == Array(1914...1919), "1911 and 1920 are left out")
        let highest = try #require(shares.max { $0.value < $1.value })
        #expect(highest.key == 1916 && highest.value == 339.0 / 1_307)
        #expect(points([1: Self.lansing], totals: Self.early, range: 1861...1992, byDecade: false, isShare: false)
            == Self.lansing.mapValues(Double.init), "a chart of counts keeps every year")
        // The 1920s have 13 of them in all.
        #expect(points([1: Self.lansing], totals: Self.early, range: 1861...1992, byDecade: true, isShare: true)
            == [1910: 2_716.0 / 12_796])
        // At the number itself, and one under it.
        #expect(points([1: [1950: 3]], totals: [1950: 15], range: 1861...1992, byDecade: false, isShare: true) == [1950: 0.2])
        #expect(points([1: [1950: 3]], totals: [1950: 14], range: 1861...1992, byDecade: false, isShare: true).isEmpty)
    }

    @Test("The saved table keeps a year with too few documents for a share, with both counts and nothing plotted")
    func theTableKeepsAThinYear() throws {
        let rows = PersonAnalyticsMath.periods(documents: Self.lansing, datedTotals: Self.early, range: 1861...1992,
                                               byDecade: false, isShare: true)
        #expect(rows.map { $0.period } == Self.lansing.keys.sorted())
        #expect(rows.filter { $0.plotted == nil }.map { $0.period } == [1911, 1920])
        let us = Locale(identifier: "en_US")
        let table = AnalyticsChartTables.personTrajectoryTable(
            title: "T", periodColumn: "Year", series: [(rollupId: 185, name: "Lansing, Robert", points: rows)],
            isNormalized: true, locale: us)
        #expect(table.columns[3] == "Dated documents in volumes that tag people")
        #expect(table.rows.first?.cells == ["Lansing, Robert", "1911", "1", "3", "", ""])
        #expect(table.rows[3].cells == ["Lansing, Robert", "1916", "339", "1307", "25.9", ""])
        #expect(table.rows.last?.cells == ["Lansing, Robert", "1920", "3", "7", "", ""])
        // VoiceOver's graph plays what the chart draws.
        #expect(table.audioGraph?.series.first?.points.compactMap(\.x) == (1914...1919).map(Double.init))
    }

    /// Stalin, from 1938 to 1946: named in every year but the three whose volumes tag no one.
    @Test("A person's line stands at zero in a year of volumes that tag people, and breaks in one of those that don't")
    func theLine() {
        let stalin = PersonAnalyticsMath.points(documents: [7: [1938: 16, 1939: 27, 1943: 175, 1945: 426]], datedTotals: [:],
                                                names: [7: "Stalin"], range: 1938...1946, byDecade: false, isShare: false)
        let tagged = Dictionary(uniqueKeysWithValues: [1937, 1938, 1939, 1943, 1944, 1945, 1946, 1947].map { ($0, 1) })
        let line = PersonAnalyticsMath.line(through: stalin, datedTotals: tagged, range: 1938...1946, byDecade: false,
                                            isShare: false)
        #expect(line.map(\.period) == [1938, 1939, 1943, 1944, 1945, 1946], "the years chosen, and no other")
        #expect(line.map(\.value) == [16, 27, 175, 0, 426, 0])
        #expect(line.map(\.run) == [0, 0, 1, 1, 1, 1])
        #expect(line.filter(\.isCounted).map(\.period) == stalin.map(\.year), "the points are the chart's own")
        // By decade a decade is held when any of its years is, the years outside those chosen among them.
        let decades = PersonAnalyticsMath.points(documents: [7: [1938: 16]], datedTotals: [:], names: [:], range: 1938...1946,
                                                 byDecade: true, isShare: false)
        #expect(PersonAnalyticsMath.line(through: decades, datedTotals: [1931: 1, 1949: 1], range: 1938...1946, byDecade: true,
                                         isShare: false)
            .map(\.value) == [16, 0])
    }

    /// A zero there would say that none of 1920's documents names him, where 3 of its 7 do.
    @Test("A line of shares breaks at a year with too few documents, where the same line of counts goes on")
    func aLineOfSharesBreaksAtAThinYear() {
        func line(isShare: Bool) -> [ChartLinePoint<Double>] {
            let points = PersonAnalyticsMath.points(documents: [1: Self.lansing], datedTotals: Self.early, names: [:],
                                                    range: 1861...1992, byDecade: false, isShare: isShare)
            return PersonAnalyticsMath.line(through: points, datedTotals: Self.early, range: 1861...1992, byDecade: false,
                                            isShare: isShare)
        }
        #expect(line(isShare: true).map(\.period) == Array(1914...1919))
        #expect(Set(line(isShare: true).map(\.run)).count == 1 && line(isShare: true).allSatisfy(\.isCounted))
        // In counts 1911 and 1920 have their points, and the few documents of 1913, 1928 and 1929 bring the line to zero.
        #expect(line(isShare: false).map(\.period) == [1911, 1913] + Array(1914...1920) + [1928, 1929])
        #expect(line(isShare: false).filter { !$0.isCounted }.map(\.period) == [1913, 1928, 1929])
        // A thin year that names no one is no zero either.
        let one = PersonAnalyticsMath.points(documents: [1: [1919: 153]], datedTotals: Self.early, names: [:], range: 1914...1920,
                                             byDecade: false, isShare: true)
        #expect(PersonAnalyticsMath.line(through: one, datedTotals: Self.early, range: 1914...1920, byDecade: false, isShare: true)
            .map(\.period) == [1914, 1918, 1919])
    }

    @Test("A chart of shares knows when it leaves one out, by the years and the period it draws")
    func whetherAShareIsLeftOut() {
        func leavesOut(_ documents: [Int: Int], _ range: ClosedRange<Int>, byDecade: Bool) -> Bool {
            PersonAnalyticsMath.leavesOutShares(documents: [1: documents], datedTotals: Self.early, range: range,
                                                byDecade: byDecade)
        }
        #expect(leavesOut(Self.lansing, 1861...1992, byDecade: false))
        #expect(!leavesOut(Self.lansing, 1914...1919, byDecade: false), "neither thin year is drawn")
        #expect(leavesOut(Self.lansing, 1861...1992, byDecade: true), "the 1920s")
        #expect(!leavesOut(Self.lansing, 1914...1919, byDecade: true), "1911 counts in a decade that has a share")
        // 1913 has two documents and names no one here, so there was no share to leave out.
        #expect(!leavesOut([1914: 180], 1861...1992, byDecade: false))
        // One person of several is enough.
        #expect(PersonAnalyticsMath.leavesOutShares(documents: [1: [1916: 339], 2: [1929: 1]], datedTotals: Self.early,
                                                    range: 1861...1992, byDecade: false))
        #expect(!PersonAnalyticsMath.leavesOutShares(documents: [:], datedTotals: Self.early, range: 1861...1992,
                                                     byDecade: false))
    }
}

// MARK: - PersonTaggingTests

/// That few volumes tag people for the years before 1952, which Person Analytics says under both charts, in its ⓘ and in
/// every file it saves (the owner's answer 838), held to the shipped count of what each volume's editors annotated; and
/// what it says of a share (row L206, the owner's answers 954, 960 and 961), in the owner's words.
///
/// Version history:
///   1.0 — 2026-12-23 (row L176): initial implementation
///   1.1 — 2026-12-29 (row L206): the sentences on shares
/// The owner's answer 1022: what stands in the two saved tables of people, and on the ranking's axis, where the index's
/// number for a person did.
@Suite("L194: a person in a saved table is an entry in a volume's list of persons")
struct PersonEntryTests {

    private func section(_ id: String, _ kind: String, _ inner: [VolumeSection] = []) -> VolumeSection {
        VolumeSection(sectionId: id, divType: kind, title: "", documentIds: [], subsections: inner)
    }

    @Test("The list of persons is the section the parser marks so, whatever its id and however deep, but in three volumes")
    func theSection() {
        func found(_ volumeId: String, _ sections: [VolumeSection]) -> String? {
            VolumeStructure(volumeId: volumeId, sections: sections).personsSectionId
        }
        #expect(found("frus1969-76v25", [section("front", "front", [section("sources", "sources"), section("persons", "persons")])]) == "persons")
        #expect(found("frus1958-60v01", [section("ch1", "chapter"), section("index", "persons")]) == "index")
        #expect(found("frus1861", [section("index", "index")]) == nil)
        #expect(found("frus1873p1v1", [section("correspondents", "correspondents")]) == "correspondents")
        #expect(found("frus1945Berlinv02", [section("persons", "persons"), section("persons-mentioned", "index")]) == "persons-mentioned")
    }

    @Test("An entry's address is its place in the list on history.state.gov, or the volume's where that can't be told")
    func theAddress() {
        let kissinger = PersonRollupAnchor(volumeId: "frus1969-76v25", ref: "p_KHA_1")
        #expect(FRUSCanonicalURL.personEntry(kissinger, inSection: "persons")
                == "https://history.state.gov/historicaldocuments/frus1969-76v25/persons#p_KHA_1")
        #expect(FRUSCanonicalURL.personEntry(kissinger, inSection: nil) == "https://history.state.gov/historicaldocuments/frus1969-76v25")
    }

    @Test("Both tables end with the address, and neither has the index's number")
    func theTables() throws {
        let entries = [1261: "https://example.org/persons#p_KHA_1"]
        let ranking = AnalyticsChartTables.personRankingTable(
            title: "T", rows: [(rollupId: 1261, name: "Kissinger, Henry A.", axisLabel: "Kissinger, Henry A.", documents: 9)], entries: entries)
        #expect(ranking.columns == ["Rank", "Person", "Chart label", "Dated documents that name the person", "Entry in a list of persons"])
        #expect(ranking.rows.map(\.cells) == [["1", "Kissinger, Henry A.", "Kissinger, Henry A.", "9", "https://example.org/persons#p_KHA_1"]])
        let lines = AnalyticsChartTables.personTrajectoryTable(
            title: "T", periodColumn: "Year",
            series: [(rollupId: 1261, name: "Kissinger, Henry A.", points: [(period: 1972, documents: 1_810, datedTotal: 2_800, plotted: 1_810)])],
            entries: entries, isNormalized: false)
        #expect(lines.columns.first == "Person"); #expect(lines.columns.last == "Entry in a list of persons")
        #expect(lines.rows.map(\.cells) == [["Kissinger, Henry A.", "1972", "1810", "2800", "1810", "https://example.org/persons#p_KHA_1"]])
        #expect(!(ranking.columns + lines.columns).contains("Person id"))
    }

    @Test("Two people of one name are told apart on the ranking by the volume that names each most")
    func twoOfOneName() throws {
        let ranking = [PersonMentionRanking(rollupId: 7, canonicalName: "Fish, Hamilton", mentionCount: 9),
                       PersonMentionRanking(rollupId: 8, canonicalName: "Fish, Hamilton", mentionCount: 3),
                       PersonMentionRanking(rollupId: 9, canonicalName: "Rusk, Dean", mentionCount: 1)]
        let labels = PersonAnalyticsMath.rankingLabels(ranking, volumes: [7: "1873, pt. 1, vol. I", 8: "1977–1980, vol. XI, pt. 1"])
        #expect(labels == ["7": "Fish, Hamilton · 1873, pt. 1, vol. I", "8": "Fish, Hamilton · 1977–1980, vol. XI, pt. 1", "9": "Rusk, Dean"])
        // Until the volumes are read, and where both are in one volume, no two bars share a name.
        #expect(Set(PersonAnalyticsMath.rankingLabels(ranking, volumes: [:]).values).count == 3)
        #expect(Set(PersonAnalyticsMath.rankingLabels(ranking, volumes: [7: "1873", 8: "1873"]).values).count == 3)
        // The volume as the axis names it: the short citation, without the series that every one of them is of.
        let short = FRUSShortCitation(volumeId: "frus1977-80v11p1", subseries: "1977-80",
                                      title: "Foreign Relations of the United States, 1977–1980, Volume XI, Part 1, Iran: Hostage Crisis, November 1979–September 1980")
        #expect(short.volume(in: .historyAtState, namesSeries: false) == "1977–1980, vol. XI, pt. 1")
        #expect(short.volume(in: .historyAtState) == "_FRUS_, 1977–1980, vol. XI, pt. 1")
    }

    @Test("The method says what the last column gives, for the two tables that have it")
    func theStatement() {
        func identity(_ figure: PersonAnalyticsExport.Figure?) -> String? {
            PersonAnalyticsExport.provenance(
                figureTitle: "T", periodGrain: nil, valueMode: nil, scopeLabel: nil,
                indexedVolumes: .init(indexedVolumeIds: ["v1"], catalog: .init(offeredVolumeIds: ["v1"], listing: nil)),
                yearRange: 1952...1992, figure: figure).extraCaveats.first { $0.hasPrefix("Identity:") }
        }
        let column = "The last column gives the address of the person’s entry in one volume’s list of persons on history.state.gov, the entry that most documents name the person by."
        #expect(identity(.ranking)?.hasSuffix(" count as one person. " + column) == true)
        #expect(identity(.trajectories(byDecade: false, isNormalized: false, leavesOutShares: false))?.hasSuffix(column) == true)
        #expect(identity(nil)?.hasSuffix(" count as one person.") == true, "the relationship's table has no such column")
    }
}

@Suite("The years before 1952 have few volumes that tag people")
struct PersonTaggingTests {

    @Test("Nearly every volume from 1952 on tags people, and about one in seven of those before")
    func theShippedVolumes() throws {
        let url = try #require(appBundledURL(forResource: "volume-annotations-index", withExtension: "json"))
        let index = try JSONDecoder().decode(VolumeAnnotationsIndex.self, from: Data(contentsOf: url))
        let years = Dictionary(uniqueKeysWithValues: try testManifestEntries().compactMap { entry in
            entry.coveredYears.map { (entry.volumeId, $0.first) }
        })
        var tagging = (before: 0, from: 0), all = (before: 0, from: 0)
        for (id, volume) in index.volumes {
            let year = try #require(years[id], "\(id) is not in the manifest")
            let tags = volume.carries(.people)
            if year < PersonTagging.commonFrom {
                all.before += 1; tagging.before += tags ? 1 : 0
            } else {
                all.from += 1; tagging.from += tags ? 1 : 0
            }
        }
        #expect(all.before + all.from > 500, "read only \(all.before + all.from) volumes")
        // "in nearly every volume for 1952 and later"
        #expect(Double(tagging.from) / Double(all.from) > 0.95, "\(tagging.from) of \(all.from)")
        // "in only about one in seven of the earlier volumes"
        let one = Double(all.before) / Double(tagging.before)
        #expect(one > 6.5 && one < 7.5, "\(tagging.before) of \(all.before): one in \(one)")
    }

    @Test("Years that reach back before 1952 are said to be thin, and later years aren't")
    func whichYearsAreSaidToBeThin() {
        #expect(PersonTagging.isSparse(in: 1861...1992))
        #expect(PersonTagging.isSparse(in: 1951...1951))
        #expect(!PersonTagging.isSparse(in: 1952...1992))
        func statement(_ years: ClosedRange<Int>) -> AnalyticsProvenance {
            PersonAnalyticsExport.provenance(figureTitle: "F", periodGrain: nil, valueMode: nil, scopeLabel: nil,
                                             indexedVolumes: .device(indexed: 3, of: 553), yearRange: years,
                                             figure: .ranking, locale: Locale(identifier: "en_US"), timeZone: .gmt)
        }
        let sentence = "FRUS editors tagged people in few volumes for the years before 1952, so people from those years are "
            + "missing from these counts, or undercounted."
        #expect(statement(1938...1946).extraCaveats.contains(sentence))
        #expect(statement(1938...1946).plate?.paragraphs.last?.hasSuffix(sentence) == true)
        #expect(!statement(1952...1960).extraCaveats.contains(sentence))
        #expect(statement(1952...1960).plate?.paragraphs.last?.contains("before 1952") == false)
    }

    /// What the trajectories' picture and table say, in one locale.
    private func trajectories(_ years: ClosedRange<Int>, byDecade: Bool = false, isNormalized: Bool = true,
                              leavesOutShares: Bool = false) -> AnalyticsProvenance {
        PersonAnalyticsExport.provenance(
            figureTitle: "Mention Trajectories", periodGrain: byDecade ? "Decade" : "Year",
            valueMode: isNormalized ? "% of documents" : "Raw count", scopeLabel: nil,
            indexedVolumes: .device(indexed: 3, of: 553), yearRange: years,
            figure: .trajectories(byDecade: byDecade, isNormalized: isNormalized, leavesOutShares: leavesOutShares),
            locale: Locale(identifier: "en_US"), timeZone: .gmt)
    }

    @Test("A saved table says what a person's share is of, in either value mode, and Corpus Analytics keeps its own sentence")
    func theTableSaysWhatAShareIsOf() {
        let share = "A share is the period’s dated documents that name the person, divided by all of its dated documents in volumes "
            + "whose editors tagged people. So a person does not seem to rise only because there are more documents."
        let host = AnalyticsProvenance.Host(appVersion: "1.1", locale: Locale(identifier: "en_US"), timeZone: .gmt)
        for (statement, mode) in [(trajectories(1861...1992), "% of documents"),
                                  (trajectories(1861...1992, isNormalized: false), "Raw count")] {
            #expect(statement.valueModeCaveat == "Values: \(mode). " + share)
            #expect(statement.allCaveats(for: host).filter { $0.hasPrefix("Values: ") } == ["Values: \(mode). " + share])
        }
        let corpus = CorpusAnalyticsExport.provenance(terms: ["Berlin"], axis: .byYear, scopeLabel: nil,
                                                      indexedVolumes: .device(indexed: 3, of: 553), yearRange: 1861...1992,
                                                      isNormalized: true, normalizationMode: .percentOfDocuments, unit: .documents)
        #expect(corpus.valueModeCaveat?.hasSuffix("A share is the period’s matching documents divided by all of its documents in the "
            + "volumes counted, so a term does not seem to rise only because there are more documents.") == true)
        // A caller that doesn't name the chart gets the sentence all the same, and never Corpus Analytics'.
        #expect(PersonAnalyticsExport.provenance(figureTitle: "F", periodGrain: "Year", valueMode: "% of documents", scopeLabel: nil,
                                                 indexedVolumes: .device(indexed: 3, of: 553), yearRange: 1861...1992)
            .valueModeCaveat == "Values: % of documents. " + share)
        // The relationship's table has no share in it, and says nothing of one.
        #expect(PersonAnalyticsExport.provenance(figureTitle: "F", periodGrain: "Year", valueMode: nil, scopeLabel: nil,
                                                 indexedVolumes: .device(indexed: 3, of: 553), yearRange: 1861...1992)
            .valueModeCaveat == nil)
    }

    /// Counts of the years before 1952 leave people out. Shares don't, but can rest on a volume or two.
    @Test("For the years before 1952 a chart of shares says that one can rest on a volume or two, in the table and the picture")
    func whatASavedShareSaysOfTheEarlyYears() {
        let few = "FRUS editors tagged people in few volumes for the years before 1952, so "
        let year = few + "a year’s share can rest on one or two of them.", decade = few + "a decade’s share can rest on one or two of them."
        let said: [(AnalyticsProvenance, String)] = [
            (trajectories(1861...1992), year),
            (trajectories(1861...1992, byDecade: true), decade),
            (trajectories(1861...1992, leavesOutShares: true),
             year + " A year with fewer than 15 dated documents in such volumes has no share."),
            (trajectories(1861...1992, byDecade: true, leavesOutShares: true),
             decade + " A decade with fewer than 15 dated documents in such volumes has no share."),
            // Counts leave none out, whatever they're told.
            (trajectories(1861...1992, isNormalized: false, leavesOutShares: true),
             few + "people from those years are missing from these counts, or undercounted."),
        ]
        for (statement, sentence) in said {
            #expect(statement.extraCaveats.filter { $0.hasPrefix(few) } == [sentence])
            #expect(statement.plate?.paragraphs.last?.hasSuffix(" " + sentence) == true)
            #expect(statement.plate?.paragraphs.first?.contains("has no share") == false)
        }
    }

    /// A scope of one small volume can have years with too few documents, and all of them after 1952. "Such volumes" are named
    /// in the sentence on what a share is of, so it stands there.
    @Test("For years from 1952 on, a share left out is said beside what a share is of")
    func aShareLeftOutInALaterScope() {
        let none = " A year with fewer than 15 dated documents in such volumes has no share."
        let statement = trajectories(1981...1988, leavesOutShares: true)
        #expect(statement.valueModeCaveat?.hasSuffix("only because there are more documents." + none) == true)
        #expect(statement.plate?.paragraphs.first?.hasSuffix("counting only the volumes whose editors tagged people." + none) == true)
        #expect(!statement.extraCaveats.contains { $0.contains("has no share") || $0.contains("before 1952") })
        #expect(statement.plate?.paragraphs.last?.contains("has no share") == false)
        // With nothing left out, neither says anything of it.
        #expect(trajectories(1981...1988).valueModeCaveat?.contains("has no share") == false)
        #expect(trajectories(1981...1988).plate?.paragraphs.joined().contains("has no share") == false)
    }

    /// The number is written in each sentence, so that the owner reads and edits whole sentences.
    @Test("Every sentence that gives the fewest documents a share can be of gives the number the app goes by")
    func theSentencesGiveTheNumber() {
        let few = "fewer than \(PersonTagging.leastForAShare) "
        let saved = [false, true].compactMap { trajectories(1861...1992, byDecade: $0, leavesOutShares: true).extraCaveats.last }
        #if SWIFT_PACKAGE
        let shown: [String] = []
        #else
        let shown = [false, true].flatMap {
            [PersonAnalyticsCopy.shareNote(1861...1992, byDecade: $0, leavesOutShares: true),
             PersonAnalyticsCopy.noShares(byDecade: $0).detail]
        }
        #expect(shown.count == 4)
        #endif
        #expect(saved.count == 2 && (saved + shown).allSatisfy { $0.contains(few) }, "\(saved + shown)")
        #expect(PersonTagging.hasShare(of: 15) && !PersonTagging.hasShare(of: 14))
    }

    #if !SWIFT_PACKAGE
    @Test("The line under a chart of shares, in the owner's words")
    func theLineUnderAChartOfShares() {
        let of = "Each share is of the dated documents in volumes whose editors tagged people."
        func note(_ years: ClosedRange<Int>, byDecade: Bool, leavesOut: Bool = false) -> String {
            PersonAnalyticsCopy.shareNote(years, byDecade: byDecade, leavesOutShares: leavesOut)
        }
        #expect(note(1861...1992, byDecade: false)
            == of + " There are few such volumes for the years before 1952, so a year’s share can rest on one or two of them.")
        #expect(note(1861...1992, byDecade: true)
            == of + " There are few such volumes for the years before 1952, so a decade’s share can rest on one or two of them.")
        #expect(note(1952...1992, byDecade: false) == of && note(1952...1992, byDecade: true) == of)
        #expect(note(1861...1992, byDecade: false, leavesOut: true)
            == note(1861...1992, byDecade: false) + " A year with fewer than 15 such documents has no share.")
        #expect(note(1861...1992, byDecade: true, leavesOut: true)
            == note(1861...1992, byDecade: true) + " A decade with fewer than 15 such documents has no share.")
        #expect(note(1981...1988, byDecade: false, leavesOut: true)
            == of + " A year with fewer than 15 such documents has no share.")
    }

    @Test("A chart with no share to draw says why, by year and by decade")
    func aChartWithNoShareToDraw() {
        let year = PersonAnalyticsCopy.noShares(byDecade: false), decade = PersonAnalyticsCopy.noShares(byDecade: true)
        #expect(year.title == "No Shares for These Years" && decade.title == "No Shares for These Decades")
        #expect(year.detail == "The people you chose are named only in years with fewer than 15 dated documents in volumes whose "
            + "editors tagged people. Choose Raw count to see how many documents name them.")
        #expect(decade.detail == year.detail.replacingOccurrences(of: "only in years", with: "only in decades"))
        // The choice it names is the control's own.
        #expect(year.detail.contains("Choose \(PersonTrajectoryNormalization.raw.pickerLabel) to"))
    }

    /// The view asks the store for one count, and gives its picture and its table one account of the chart. Its own arithmetic
    /// is gone: a table's rows and a chart's points come from the kit.
    @Test("The trajectories' chart, line, table and picture read one count and one rule")
    func theViewReadsOneCount() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: root.appending(path: "FRUSExplorer/Analytics/PersonAnalyticsView.swift"), encoding: .utf8)
        let view = source.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        #expect(view.contains("store.datedDocumentsInTaggedVolumesByYear(volumeIds: volumeIds)"))
        #expect(view.contains("datedTotals: datedTotals, range: yearRange, byDecade: byDecade, isShare: isNormalized) .map {"), "the line")
        #expect(view.contains("points: PersonAnalyticsMath.periods(documents: line.documents, datedTotals: datedTotals, range: range, byDecade: byDecade, isShare: isShare)"), "the table")
        #expect(view.components(separatedBy: "figure: trajectoryFigure)").count - 1 == 2, "the table and the picture")
        #expect(view.contains("if isNormalized { shareNote } else { sparseTaggingNote }"))
        #expect(view.contains("} else if trajectoryPoints.isEmpty, leavesOutShares {"))
    }
    #endif
}

// MARK: - PeopleTogetherTests

/// What VoiceOver hears of a person over a decade of their chart (row L188, #2401).
///
/// Version history:
///   1.0 — 2026-12-29: row L188
@Suite("A person's years taken together, as VoiceOver hears them (L188, #2401)")
struct PeopleTogetherTests {

    private let documents = [1914: 100, 1916: 339, 1920: 3], dated = [1914: 900, 1915: 400, 1916: 1_309, 1920: 7]

    @Test("A decade's documents are its years' added up, and its share is of all its documents")
    func together() throws {
        #expect(PersonAnalyticsMath.together(documents: documents, datedTotals: dated, years: 1910...1919, isShare: false) == 439)
        let share = try #require(PersonAnalyticsMath.together(documents: documents, datedTotals: dated, years: 1910...1919, isShare: true))
        #expect(abs(share - 439.0 / 2_609) < 1e-12, "1915 has documents, none of which name him, and they count too")
        #expect(PersonAnalyticsMath.together(documents: documents, datedTotals: dated, years: 1915...1919, isShare: false) == 339)
    }

    @Test("Too few documents for a share give none, though they give a count, and no document gives neither")
    func tooFew() {
        #expect(PersonAnalyticsMath.together(documents: documents, datedTotals: dated, years: 1920...1929, isShare: false) == 3)
        #expect(PersonAnalyticsMath.together(documents: documents, datedTotals: dated, years: 1920...1929, isShare: true) == nil)
        #expect(PersonAnalyticsMath.together(documents: documents, datedTotals: dated, years: 1930...1939, isShare: false) == nil)
    }
}
