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
// SQLite3 is the system's on Apple platforms; on Linux the web edition supplies CSQLite.
#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

// MARK: - PersonMentionStoreTests

/// Tests for `PersonMentionStore`.
///
/// Uses a fresh SQLite database for each test, seeded via
/// `IndexingPipeline` so the schema is guaranteed up-to-date.
///
/// Version history:
///   1.0 — Session 39: initial implementation
///   1.1 — 2026-12-12: L124 (#2210) — the Person filter's suite below, with its fixture, in place of the tests of the
///          read it no longer uses
struct PersonMentionStoreTests {

    // Build a fixture: temp dir + fresh pipeline + PersonMentionStore
    private func makeFixture() throws -> (dir: URL, store: PersonMentionStore) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSPMStore-\(UUID().uuidString)", isDirectory: true)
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
        return (dir, store)
    }

    // Insert person_mentions rows directly via raw SQLite
    private func insertMention(dbURL: URL, volumeId: String, documentId: String, personRef: String) throws {
        var db: OpaquePointer?
        sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil)
        defer { sqlite3_close_v2(db) }
        let TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        var stmt: OpaquePointer?
        sqlite3_prepare_v2(db, "INSERT INTO person_mentions (volume_id, document_id, person_ref) VALUES (?, ?, ?)", -1, &stmt, nil)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, TRANSIENT)
        sqlite3_bind_text(stmt, 2, documentId, -1, TRANSIENT)
        sqlite3_bind_text(stmt, 3, personRef, -1, TRANSIENT)
        sqlite3_step(stmt)
    }

    @Test("documents(volumeId:ref:) — scoped to one volume, never conflates a shared ref")
    func documentsScopedByVolume() async throws {
        let (dir, store) = try makeFixture()
        defer { try? FileManager.default.removeItem(at: dir) }
        let dbURL = dir.appendingPathComponent("test.sqlite")

        try insertMention(dbURL: dbURL, volumeId: "vol1", documentId: "d1", personRef: "p_kissinger")
        try insertMention(dbURL: dbURL, volumeId: "vol1", documentId: "d3", personRef: "p_kissinger")
        // vol2 reuses the same TEI ref string for an unrelated person — must be excluded.
        try insertMention(dbURL: dbURL, volumeId: "vol2", documentId: "d5", personRef: "p_kissinger")
        try insertMention(dbURL: dbURL, volumeId: "vol1", documentId: "d2", personRef: "p_nixon")

        let results = try await store.documents(volumeId: "vol1", ref: "p_kissinger")
        #expect(results.count == 2)
        let keys = results.map { "\($0.volumeId)/\($0.documentId)" }.sorted()
        #expect(keys == ["vol1/d1", "vol1/d3"])
    }

    @Test("personRefsForDocument — returns refs for a given document")
    func personRefsForDocument() async throws {
        let (dir, store) = try makeFixture()
        defer { try? FileManager.default.removeItem(at: dir) }
        let dbURL = dir.appendingPathComponent("test.sqlite")

        try insertMention(dbURL: dbURL, volumeId: "vol1", documentId: "d1", personRef: "p_kissinger")
        try insertMention(dbURL: dbURL, volumeId: "vol1", documentId: "d1", personRef: "p_nixon")
        try insertMention(dbURL: dbURL, volumeId: "vol1", documentId: "d2", personRef: "p_kissinger")

        let refs = try await store.personRefs(forDocumentId: "d1", volumeId: "vol1")
        #expect(refs.sorted() == ["p_kissinger", "p_nixon"])
    }

    @Test("documentCount(volumeId:ref:) — counts only the scoped volume's mentions")
    func documentCountScopedByVolume() async throws {
        let (dir, store) = try makeFixture()
        defer { try? FileManager.default.removeItem(at: dir) }
        let dbURL = dir.appendingPathComponent("test.sqlite")

        try insertMention(dbURL: dbURL, volumeId: "vol1", documentId: "d1", personRef: "p1")
        try insertMention(dbURL: dbURL, volumeId: "vol1", documentId: "d2", personRef: "p1")
        // vol2's "p1" is an unrelated person sharing the ref string — counted separately.
        try insertMention(dbURL: dbURL, volumeId: "vol2", documentId: "d1", personRef: "p1")

        #expect(try await store.documentCount(volumeId: "vol1", ref: "p1") == 2)
        #expect(try await store.documentCount(volumeId: "vol2", ref: "p1") == 1)
    }

    // MARK: - Rollup read API (Phase 0)

    // Insert a person_rollup row plus its members directly via raw SQLite.
    private func insertRollup(
        dbURL: URL, rollupId: Int, namekey: String, canonicalName: String,
        description: String?, mentionCount: Int, members: [(volumeId: String, ref: String)]
    ) throws {
        var db: OpaquePointer?
        sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil)
        defer { sqlite3_close_v2(db) }
        let TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        var s1: OpaquePointer?
        sqlite3_prepare_v2(db, """
            INSERT INTO person_rollup (rollup_id, namekey, canonical_name, description, mention_count)
            VALUES (?, ?, ?, ?, ?)
            """, -1, &s1, nil)
        sqlite3_bind_int64(s1, 1, Int64(rollupId))
        sqlite3_bind_text(s1, 2, namekey, -1, TRANSIENT)
        sqlite3_bind_text(s1, 3, canonicalName, -1, TRANSIENT)
        if let d = description { sqlite3_bind_text(s1, 4, d, -1, TRANSIENT) } else { sqlite3_bind_null(s1, 4) }
        sqlite3_bind_int64(s1, 5, Int64(mentionCount))
        sqlite3_step(s1)
        sqlite3_finalize(s1)
        for m in members {
            var s2: OpaquePointer?
            sqlite3_prepare_v2(db,
                "INSERT INTO person_rollup_member (volume_id, ref, rollup_id) VALUES (?, ?, ?)",
                -1, &s2, nil)
            sqlite3_bind_text(s2, 1, m.volumeId, -1, TRANSIENT)
            sqlite3_bind_text(s2, 2, m.ref, -1, TRANSIENT)
            sqlite3_bind_int64(s2, 3, Int64(rollupId))
            sqlite3_step(s2)
            sqlite3_finalize(s2)
        }
    }

    @Test("rollupEntry(forVolumeId:ref:) — resolves the cross-corpus rollup for a per-volume person")
    func rollupEntryResolution() async throws {
        let (dir, store) = try makeFixture()
        defer { try? FileManager.default.removeItem(at: dir) }
        let dbURL = dir.appendingPathComponent("test.sqlite")

        // Kissinger appears under different per-volume refs in two volumes → one rollup.
        try insertRollup(dbURL: dbURL, rollupId: 1, namekey: "kissinger, henry a.",
                         canonicalName: "Kissinger, Henry A.", description: "Secretary of State",
                         mentionCount: 42, members: [("vol1", "p_KHA1"), ("vol2", "p_HK3")])

        let viaVol1 = try await store.rollupEntry(forVolumeId: "vol1", ref: "p_KHA1")
        #expect(viaVol1?.rollupId == 1)
        #expect(viaVol1?.mentionCount == 42)
        #expect(viaVol1?.entry.name == "Kissinger, Henry A.")
        // A different per-volume ref in another volume resolves to the same rollup.
        #expect(try await store.rollupEntry(forVolumeId: "vol2", ref: "p_HK3")?.rollupId == 1)
        // Unknown (volume, ref) → nil.
        #expect(try await store.rollupEntry(forVolumeId: "vol9", ref: "p_KHA1") == nil)
    }

    @Test("documentKeys(forRollupId:) — DISTINCT cross-corpus mentions across all members")
    func documentKeysForRollup() async throws {
        let (dir, store) = try makeFixture()
        defer { try? FileManager.default.removeItem(at: dir) }
        let dbURL = dir.appendingPathComponent("test.sqlite")

        try insertMention(dbURL: dbURL, volumeId: "vol1", documentId: "d1", personRef: "p_KHA1")
        try insertMention(dbURL: dbURL, volumeId: "vol1", documentId: "d2", personRef: "p_KHA1")
        try insertMention(dbURL: dbURL, volumeId: "vol2", documentId: "d9", personRef: "p_HK3")
        try insertRollup(dbURL: dbURL, rollupId: 1, namekey: "kissinger, henry a.",
                         canonicalName: "Kissinger, Henry A.", description: nil, mentionCount: 3,
                         members: [("vol1", "p_KHA1"), ("vol2", "p_HK3")])

        let keys = try await store.documentKeys(forRollupId: 1)
            .map { "\($0.volumeId)/\($0.documentId)" }.sorted()
        #expect(keys == ["vol1/d1", "vol1/d2", "vol2/d9"])
    }

    @Test("allPersonsSortedByName — reads the materialised rollup, ordered by canonical name")
    func allPersonsReadsRollup() async throws {
        let (dir, store) = try makeFixture()
        defer { try? FileManager.default.removeItem(at: dir) }
        let dbURL = dir.appendingPathComponent("test.sqlite")

        try insertRollup(dbURL: dbURL, rollupId: 2, namekey: "nixon, richard m.",
                         canonicalName: "Nixon, Richard M.", description: nil, mentionCount: 10,
                         members: [("vol1", "p_RN1")])
        try insertRollup(dbURL: dbURL, rollupId: 1, namekey: "kissinger, henry a.",
                         canonicalName: "Kissinger, Henry A.", description: nil, mentionCount: 42,
                         members: [("vol1", "p_KHA1")])

        let all = try await store.allPersonsSortedByName()
        #expect(all.map(\.entry.name) == ["Kissinger, Henry A.", "Nixon, Richard M."])
        #expect(all.first?.rollupId == 1)
        #expect(all.first?.mentionCount == 42)
    }

    @Test("searchFilterByPersonRef — only documents mentioning the ref are returned")
    func searchFilterByPersonRef() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSPMSearch-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let dbURL = dir.appendingPathComponent("test.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)

        // Write a volume XML with two docs; both contain keyword "negotiate"
        let xml = """
        <?xml version="1.0"?>
        <TEI><text><body>
        <div type="document" xml:id="d1">
          <head>1. Memorandum</head>
          <p>Kissinger met to <persName ref="p_kissinger">negotiate</persName> terms.</p>
        </div>
        <div type="document" xml:id="d2">
          <head>2. Cable</head>
          <p>Delegation agreed to negotiate the settlement.</p>
        </div>
        </body></text></TEI>
        """
        try xml.data(using: .utf8)!.write(to: volDir.appendingPathComponent("vol1.xml"))

        let fts5 = try FTS5Store(databaseURL: dbURL)
        let pms = try PersonMentionStore(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(
            fts5Store: fts5,
            databaseURL: dbURL,
            volumesDirectory: volDir,
            concurrencyLimit: 1
        )
        try await pipeline.indexVolume("vol1")

        let searchService = SearchService(fts5Store: fts5, pipeline: pipeline, personMentionStore: pms)

        // Both documents contain "negotiate" but only d1 mentions p_kissinger
        var params = SearchParameters(keywords: "negotiate")
        params.personRef = "p_kissinger"
        let results = try await searchService.search(parameters: params)
        let ids = results.map(\.documentId)
        #expect(ids.contains("d1"), "d1 mentions p_kissinger and must appear")
        #expect(!ids.contains("d2"), "d2 does not mention p_kissinger and must be filtered out")
    }
}

// MARK: - PersonLookupTests

/// One entry of a volume's list of persons, by its id.
struct PersonLookupTests {

    private func makeStore() throws -> (dir: URL, dbURL: URL, store: PersonMentionStore) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSByName-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)

        let fts5 = try FTS5Store(databaseURL: dbURL)
        _ = try IndexingPipeline(
            fts5Store: fts5, databaseURL: dbURL, volumesDirectory: volDir,
            concurrencyLimit: 1
        )
        let store = try PersonMentionStore(databaseURL: dbURL)
        return (dir, dbURL, store)
    }

    private func insertPerson(dbURL: URL, volumeId: String, ref: String,
                               name: String, description: String? = nil) throws {
        var db: OpaquePointer?
        sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil)
        defer { sqlite3_close_v2(db) }
        let TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        var stmt: OpaquePointer?
        sqlite3_prepare_v2(db,
            "INSERT OR REPLACE INTO persons (volume_id, ref, name, description) VALUES (?, ?, ?, ?)",
            -1, &stmt, nil)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId,    -1, TRANSIENT)
        sqlite3_bind_text(stmt, 2, ref,         -1, TRANSIENT)
        sqlite3_bind_text(stmt, 3, name,        -1, TRANSIENT)
        if let d = description { sqlite3_bind_text(stmt, 4, d, -1, TRANSIENT) }
        else { sqlite3_bind_null(stmt, 4) }
        sqlite3_step(stmt)
    }

    @Test("personLookupByRefAndVolume — single person retrieved by ref and volumeId")
    func personLookupByRefAndVolume() async throws {
        let (dir, dbURL, store) = try makeStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        try insertPerson(dbURL: dbURL, volumeId: "frus1969-76v01", ref: "p1",
                         name: "Kissinger, Henry A.", description: "National Security Advisor")

        let entry = try await store.person(forRef: "p1", volumeId: "frus1969-76v01")
        let found = try #require(entry)
        #expect(found.name == "Kissinger, Henry A.")
        #expect(found.description == "National Security Advisor")

        // Wrong volume → nil
        let missing = try await store.person(forRef: "p1", volumeId: "other-vol")
        #expect(missing == nil)
    }
}

// MARK: - PersonIndexFixture

/// An index of four small volumes whose lists of persons have the series' three difficulties (#2210): a name that two
/// people share, a person with two ids, and an id that two people share.
///
/// | Volume | Its list | Its documents |
/// |---|---|---|
/// | `volA` | Brown, George (1901–1903) `p_BG1` | d1 names him |
/// | `volB` | Adenauer `p_AK1` | d1 and d2 name him |
/// | `volC` | Adenauer `p_AK3`, Brown, George (1964–1966) `p_BG1` | d1 names Adenauer, d2 and d3 Brown |
/// | `volD` | Ayub Khan `p_AK1` | d1 names him |
///
/// The volumes go through the pipeline, so the entries, the people and their numbers are the index's own.
/// ``replacePeople(_:)`` then puts other people in their place, for a test of what small volumes do not give.
struct PersonIndexFixture {
    let directory: URL
    let pipeline: IndexingPipeline
    let service: SearchService

    private var databaseURL: URL { directory.appendingPathComponent("test.sqlite") }

    /// A small volume: its list of persons, and for each of its documents the id that the document names someone by.
    typealias Volume = (volumeId: String, persons: [(ref: String, entry: String)], named: [String])

    /// The four volumes of the table above.
    static let fourVolumes: [Volume] = [
        ("volA", [("p_BG1", "Brown, George</persName>, Minister to Siam, 1901–1903")], ["p_BG1"]),
        ("volB", [("p_AK1", "Adenauer, Konrad</persName>, Chancellor of the Federal Republic of Germany, 1949–1963")],
         ["p_AK1", "p_AK1"]),
        ("volC", [("p_AK3", "Adenauer, Konrad</persName>, Chancellor of the Federal Republic of Germany, 1949–1963"),
                  ("p_BG1", "Brown, George</persName>, British Deputy Prime Minister, 1964–1966")],
         ["p_AK3", "p_BG1", "p_BG1"]),
        ("volD", [("p_AK1", "Ayub Khan, Mohammad</persName>, President of Pakistan, 1958–1969")], ["p_AK1"]),
    ]

    /// One person in three volumes (#2429). The first in order names him in one document, where a search kept his entry until
    /// version 1.1.1, and the other two in three each.
    static let ruskInThree: [Volume] = [
        ("volA", [("p_RD1", "Rusk, Dean</persName>, Secretary of State, 1961–1969")], ["p_RD1"]),
        ("volB", [("p_RD1", "Rusk, Dean</persName>, Secretary of State, 1961–1969")], ["p_RD1", "p_RD1", "p_RD1"]),
        ("volC", [("p_RD9", "Rusk, Dean</persName>, Secretary of State, 1961–1969")], ["p_RD9", "p_RD9", "p_RD9"]),
    ]

    init(_ lists: [Volume] = fourVolumes) async throws {
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSPeople-\(UUID().uuidString)", isDirectory: true)
        let volumes = directory.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        let database = directory.appendingPathComponent("test.sqlite")
        let fts5 = try FTS5Store(databaseURL: database)
        pipeline = try IndexingPipeline(
            fts5Store: fts5, databaseURL: database, volumesDirectory: volumes, concurrencyLimit: 1)
        service = SearchService(fts5Store: fts5, pipeline: pipeline)

        for list in lists {
            let items = list.persons.map { "<item><persName xml:id=\"\($0.ref)\">\($0.entry).</item>" }.joined()
            let documents = list.named.enumerated().map { index, ref in
                """
                <div type="document" xml:id="d\(index + 1)" n="\(index + 1)"><head>Telegram \(index + 1)</head>
                <p>The question of Berlin was put to <persName corresp="#\(ref)">him</persName>.</p></div>
                """
            }.joined()
            let xml = """
                <?xml version="1.0" encoding="UTF-8"?>
                <TEI xmlns="http://www.tei-c.org/ns/1.0" xml:id="\(list.volumeId)">
                <teiHeader><fileDesc><titleStmt><title>\(list.volumeId)</title></titleStmt></fileDesc></teiHeader>
                <text><front><div type="section" subtype="index" xml:id="persons"><list>\(items)</list></div></front>
                <body>\(documents)</body></text></TEI>
                """
            try Data(xml.utf8).write(to: volumes.appendingPathComponent("\(list.volumeId).xml"))
            try await pipeline.indexVolume(list.volumeId)
        }
        try await pipeline.consolidatePersonRollup()
    }

    /// Takes the index off the disk.
    func remove() { try? FileManager.default.removeItem(at: directory) }

    /// A new connection to the index's people.
    func people() throws -> PersonMentionStore { try PersonMentionStore(databaseURL: databaseURL) }

    /// The person one volume lists under an id.
    func person(_ volumeId: String, _ ref: String) async throws -> PersonIndexEntry {
        try #require(try await people().rollupEntry(forVolumeId: volumeId, ref: ref))
    }

    /// The documents a search with these filters and no words finds, as `volC/d1`.
    func documents(_ parameters: SearchParameters) async throws -> [String] {
        try await service.search(parameters: parameters).map { "\($0.volumeId)/\($0.documentId)" }.sorted()
    }

    /// A person to put in the index: their number, name and documents, and the volumes' entries for them.
    struct Person {
        var id: Int
        var name: String
        var documents = 0
        var entries: [(volumeId: String, ref: String, name: String)]
    }

    /// Puts `people` in the index in place of everyone in it.
    ///
    /// - Parameter gathered: Whether the index has gathered them, or only its volumes list them, as while it indexes.
    func replacePeople(_ people: [Person], gathered: Bool = true) throws {
        func quoted(_ text: String) -> String { "'" + text.replacingOccurrences(of: "'", with: "''") + "'" }
        var statements = ["BEGIN", "DELETE FROM persons", "DELETE FROM person_rollup", "DELETE FROM person_rollup_member"]
        for person in people {
            if gathered { statements.append("""
                INSERT INTO person_rollup (rollup_id, namekey, canonical_name, mention_count, volume_count)
                VALUES (\(person.id), \(quoted(person.name)), \(quoted(person.name)), \(person.documents), \(person.entries.count))
                """) }
            for entry in person.entries {
                statements.append("""
                    INSERT INTO persons (volume_id, ref, name)
                    VALUES (\(quoted(entry.volumeId)), \(quoted(entry.ref)), \(quoted(entry.name)))
                    """)
                if gathered { statements.append("""
                    INSERT INTO person_rollup_member (volume_id, ref, rollup_id)
                    VALUES (\(quoted(entry.volumeId)), \(quoted(entry.ref)), \(person.id))
                    """) }
            }
        }
        var handle: OpaquePointer?
        defer { sqlite3_close_v2(handle) }
        let opened = sqlite3_open_v2(databaseURL.path, &handle, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil)
        try #require(opened == SQLITE_OK)
        for statement in statements + ["COMMIT"] {
            let code = sqlite3_exec(handle, statement, nil, nil, nil)
            try #require(code == SQLITE_OK, "\(String(cString: sqlite3_errmsg(handle))): \(statement)")
        }
    }
}

// MARK: - PersonFilterIndexTests

/// The people Search's Person filter offers for a typed name, and the person a stored filter names (#2210).
///
/// Until #2210 the filter offered each volume's own entry for the name, and filtered by that entry's id in every volume.
///
/// Version history:
///   1.0 — 2026-12-12: L124 (#2210)
@Suite("The person filter")
struct PersonFilterIndexTests {

    // MARK: - The three cases

    @Test("Two people of one name are offered apart, each with a role, years and documents of their own")
    func twoPeopleOfOneName() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let found = try await fixture.people().peopleMatchingName("brown, george")
        #expect(found.total == 2)
        #expect(found.people.map(\.person.entry.name) == ["Brown, George", "Brown, George"])
        #expect(found.people.map(\.person.entry.eraText) == ["1964–1966", "1901–1903"], "the more mentioned first")
        #expect(found.people.map { $0.person.entry.role?.prefix(8) } == ["British ", "Minister"])
        #expect(found.people.map(\.person.mentionCount) == [2, 1])
        #expect(found.people.map(\.anchor) == [PersonRollupAnchor(volumeId: "volC", ref: "p_BG1"),
                                               PersonRollupAnchor(volumeId: "volA", ref: "p_BG1")])

        // Each finds his own documents, where their one id finds both men's.
        #expect(try await fixture.documents(.init(personRollupId: found.people[0].person.rollupId)) == ["volC/d2", "volC/d3"])
        #expect(try await fixture.documents(.init(personRollupId: found.people[1].person.rollupId)) == ["volA/d1"])
        #expect(try await fixture.documents(.init(personRef: "p_BG1")) == ["volA/d1", "volC/d2", "volC/d3"])
    }

    @Test("One person whom two volumes give two ids is offered once, and found whole")
    func onePersonWithTwoIds() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let found = try await fixture.people().peopleMatchingName("Adenauer")
        #expect(found.people.map(\.person.entry.name) == ["Adenauer, Konrad"])
        #expect(found.people.first?.person.mentionCount == 3)
        #expect(try await fixture.documents(.init(personRollupId: found.people.first?.person.rollupId))
                == ["volB/d1", "volB/d2", "volC/d1"])
        // What the filter found before: the documents that use the one id it took.
        #expect(try await fixture.documents(.init(personRef: "p_AK3")) == ["volC/d1"])
    }

    @Test("An id that two people share finds only the one picked")
    func oneIdForTwoPeople() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let shared = try await fixture.documents(.init(personRef: "p_AK1"))
        #expect(shared == ["volB/d1", "volB/d2", "volD/d1"], "precondition: the id alone finds both men's documents")
        let khan = try #require(try await fixture.people().peopleMatchingName("ayub").people.first)
        #expect(try await fixture.documents(.init(personRollupId: khan.person.rollupId)) == ["volD/d1"])
    }

    // MARK: - The typed name

    /// People whose names the series prints in more ways than one.
    private static let spellings: [PersonIndexFixture.Person] = [
        .init(id: 1, name: "Zhou Enlai", documents: 1_026,
              entries: [("volA", "p_CEL1", "Chou En-lai"), ("volB", "p_ZE1", "Zhou Enlai"), ("volC", "p_CE1", "Chou En–lai")]),
        .init(id: 2, name: "Schröder, Gerhard", documents: 245, entries: [("volA", "p_SG1", "Schröder, Gerhard")]),
        .init(id: 3, name: "O’Brien, Lawrence F.", documents: 12, entries: [("volA", "p_OBL1", "O‘Brien, Lawrence F.")]),
        .init(id: 4, name: "Wałęsa, Lech", documents: 7, entries: [("volB", "p_WL1", "Walesa, Lech")]),
        .init(id: 5, name: "Kennedy, John F.", documents: 4_147,
              entries: [("volA", "p_KJF1", "Kennedy, John F."), ("volB", "p_JFK1", "Kennedy, President John Fitzgerald")]),
        .init(id: 6, name: "Kenney, W. John", documents: 29, entries: [("volA", "p_KWJ1", "Kennedy, W. John")]),
    ]

    @Test("A typed name finds its person in any order of words, letter case, accents and apostrophes", arguments: [
        ("Kennedy, John F", "Kennedy, John F."), ("john kennedy", "Kennedy, John F."), ("KENNEDY", "Kennedy, John F."),
        ("Schroder", "Schröder, Gerhard"), ("schröder", "Schröder, Gerhard"), ("SCHRÖDER", "Schröder, Gerhard"),
        ("O'Brien", "O’Brien, Lawrence F."), ("o’brien", "O’Brien, Lawrence F."), ("walesa", "Wałęsa, Lech"),
        ("Wałęsa", "Wałęsa, Lech"), ("chou en-lai", "Zhou Enlai"), ("Chou  En-lai ", "Zhou Enlai"), ("enlai", "Zhou Enlai"),
    ])
    func typedName(typed: String, person: String) async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        try fixture.replacePeople(Self.spellings)
        #expect(try await fixture.people().peopleMatchingName(typed).people.first?.person.entry.name == person)
    }

    @Test("A match says which printed spelling it was found by, and only where the person's own name lacks the words")
    func printedSpelling() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        try fixture.replacePeople(Self.spellings)
        let people = try fixture.people()
        #expect(try await people.peopleMatchingName("Chou").people.map(\.printedSpelling) == ["Chou En-lai"])
        #expect(try await people.peopleMatchingName("Zhou").people.map(\.printedSpelling) == [nil])
        #expect(try await people.peopleMatchingName("Fitzgerald").people.map(\.printedSpelling)
                == ["Kennedy, President John Fitzgerald"])
        // The second is William John Kenney, whose name one volume prints as Kennedy.
        #expect(try await people.peopleMatchingName("Kennedy, John").people.map(\.printedSpelling)
                == [nil, "Kennedy, W. John"])
    }

    @Test("Names that begin with the typed words come first, then the most mentioned, and the total counts the rest")
    func orderAndTotal() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        var people = (1...30).map {
            PersonIndexFixture.Person(id: $0, name: "Smith, Person \($0)", documents: $0,
                                      entries: [("volA", "p_S\($0)", "Smith, Person \($0)")])
        }
        people.append(.init(id: 31, name: "Arrowsmith, Aaron", documents: 900, entries: [("volA", "p_A1", "Arrowsmith, Aaron")]))
        try fixture.replacePeople(people)
        let found = try await fixture.people().peopleMatchingName("smith")
        #expect(found.people.count == 20)
        #expect(found.total == 31)
        #expect(found.isCut)
        #expect(found.people.first?.person.entry.name == "Smith, Person 30")
        #expect(!found.people.contains { $0.person.entry.name == "Arrowsmith, Aaron" })
        let one = try await fixture.people().peopleMatchingName("arrow")
        #expect(one.total == 1)
        #expect(!one.isCut)
    }

    @Test("Blank text, commas and a pattern's own signs find no one", arguments: ["", "  ", " , ", "%", "_", "\\", "Ken%dy", "nobody"])
    func findsNoOne(typed: String) async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        try fixture.replacePeople(Self.spellings)
        let found = try await fixture.people().peopleMatchingName(typed)
        #expect(found.people.isEmpty)
        #expect(found.total == 0)
    }

    // MARK: - The person a stored filter names

    /// Rusk and Bundy, as they were numbered when a search was saved.
    private static let rusk = PersonIndexFixture.Person(
        id: 12, name: "Rusk, Dean", documents: 500,
        entries: [("volA", "p_RD1", "Rusk, Dean"), ("volB", "p_RD2", "Rusk, David Dean")])
    private static let bundy = PersonIndexFixture.Person(
        id: 13, name: "Bundy, McGeorge", documents: 400, entries: [("volA", "p_BM1", "Bundy, McGeorge")])
    private static let ruskEntry = PersonRollupAnchor(volumeId: "volA", ref: "p_RD1")
    private static let bundyEntry = PersonRollupAnchor(volumeId: "volA", ref: "p_BM1")

    /// The fixture with Bundy in the number that Rusk had, as a rebuild of the people leaves them.
    private func renumbered() async throws -> PersonIndexFixture {
        let fixture = try await PersonIndexFixture()
        var rusk = Self.rusk, bundy = Self.bundy
        rusk.id = 40
        bundy.id = 12
        try fixture.replacePeople([rusk, bundy])
        return fixture
    }

    @Test("A person is found by name or entry after the people are numbered afresh, not by the number")
    func renumberedPerson() async throws {
        let fixture = try await renumbered()
        defer { fixture.remove() }
        let people = try fixture.people()
        for (name, anchor) in [("Rusk, Dean", Self.ruskEntry), ("Rusk, Dean", nil), ("Rusk, David Dean", nil),
                               (nil, Self.ruskEntry)] as [(String?, PersonRollupAnchor?)] {
            let found = try #require(try await people.person(rollupId: 12, name: name, anchor: anchor))
            #expect(found.person.entry.name == "Rusk, Dean", "name \(name ?? "none"), entry \(String(describing: anchor))")
            #expect(found.person.rollupId == 40)
            #expect(found.anchor == Self.ruskEntry)
        }
    }

    @Test("Where the name and the entry disagree, the name is followed: 1.0 and 1.1 could keep the wrong entry")
    func wrongEntryUnderTheRightName() async throws {
        let fixture = try await renumbered()
        defer { fixture.remove() }
        let found = try #require(
            try await fixture.people().person(rollupId: 12, name: "Rusk, Dean", anchor: Self.bundyEntry))
        #expect(found.person.entry.name == "Rusk, Dean")
        #expect(found.anchor == Self.ruskEntry, "the wrong entry is not kept")
    }

    @Test("An entry finds its person where no volume here prints the name, and stays the filter's own")
    func nameFromAnotherVolume() async throws {
        let fixture = try await renumbered()
        defer { fixture.remove() }
        let second = PersonRollupAnchor(volumeId: "volB", ref: "p_RD2")
        let found = try #require(
            try await fixture.people().person(rollupId: 12, name: "Rusk, D.", anchor: second))
        #expect(found.person.entry.name == "Rusk, Dean")
        #expect(found.anchor == second)
    }

    @Test("Two people of one name are told apart by the entry, the number, whose own name it is, then the nearest number")
    func namesakes() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        try fixture.replacePeople([
            .init(id: 10, name: "Fish, Hamilton", documents: 475, entries: [("volA", "p_FH1", "Fish, Hamilton")]),
            .init(id: 30, name: "Fish, Hamilton", documents: 1, entries: [("volD", "p_FH1", "Fish, Hamilton")]),
            .init(id: 32, name: "Fish, Hamilton, Jr.", documents: 900, entries: [("volB", "p_FH2", "Fish, Hamilton")]),
        ])
        let people = try fixture.people()
        func number(_ rollupId: Int, _ anchor: PersonRollupAnchor?) async throws -> Int? {
            try await people.person(rollupId: rollupId, name: "Fish, Hamilton", anchor: anchor)?.person.rollupId
        }
        #expect(try await number(10, PersonRollupAnchor(volumeId: "volD", ref: "p_FH1")) == 30, "the entry decides")
        #expect(try await number(32, nil) == 32, "then who holds the number, by whichever name")
        #expect(try await number(33, nil) == 30, "then whose own name it is, though another is nearer")
        #expect(try await number(12, nil) == 10, "and of those the nearer, as a volume's coming or going moves them")
        #expect(try await number(28, nil) == 30)
    }

    @Test("A filter that names no one here finds no one, and only one with neither name nor entry goes by number")
    func namesNoOne() async throws {
        let fixture = try await renumbered()
        defer { fixture.remove() }
        let people = try fixture.people()
        let gone = PersonRollupAnchor(volumeId: "volZ", ref: "p_RD1")
        #expect(try await people.person(rollupId: 12, name: "Acheson, Dean", anchor: gone) == nil)
        #expect(try await people.person(rollupId: 12, name: "Acheson, Dean", anchor: nil) == nil)
        #expect(try await people.person(rollupId: 12, name: nil, anchor: gone) == nil)
        #expect(try await people.person(rollupId: 12, name: nil, anchor: nil)?.person.entry.name == "Bundy, McGeorge")
        #expect(try await people.person(rollupId: 12, name: " ", anchor: nil)?.person.entry.name == "Bundy, McGeorge")
    }

    // MARK: - The entry a search keeps (#2429)

    @Test("A search keeps the entry that most documents name its person by, and of equals the first in order of volume")
    func mainEntry() async throws {
        let fixture = try await PersonIndexFixture(PersonIndexFixture.ruskInThree)
        defer { fixture.remove() }
        let people = try fixture.people()
        let main = PersonRollupAnchor(volumeId: "volB", ref: "p_RD1")
        let picked = try #require(try await people.peopleMatchingName("rusk").people.first)
        #expect(picked.person.volumeCount == 3, "precondition: the three entries are one person's")
        #expect(picked.anchor == main)
        let number = try #require(picked.person.rollupId)
        #expect(try await people.person(rollupId: number, name: "Rusk, Dean", anchor: nil)?.anchor == main)
        #expect(try await people.people(withEntry: "p_RD9").map(\.anchor) == [main])
        // One it keeps already stays, whichever it is.
        let first = PersonRollupAnchor(volumeId: "volA", ref: "p_RD1")
        #expect(try await people.person(rollupId: number, name: "Rusk, Dean", anchor: first)?.anchor == first)
    }

    /// *Separate*, in People, takes a record out of a person when it is someone else's. The record has the person's name too,
    /// so a search that kept it goes with it, and lists the other's documents under the name.
    @Test("A search stays with its person when the first of their records is separated")
    func separatedFirstEntry() async throws {
        let fixture = try await PersonIndexFixture(PersonIndexFixture.ruskInThree)
        defer { fixture.remove() }
        let kept = try #require(try await fixture.people().peopleMatchingName("rusk").people.first)
        try await fixture.pipeline.consolidatePersonRollup(
            overrides: [PersonClusterOverrideData(kind: .split, volumeIdA: "volA", refA: "p_RD1")])
        let people = try fixture.people()
        #expect(try await people.peopleMatchingName("rusk").people.map(\.person.entry.name) == ["Rusk, Dean", "Rusk, Dean"],
                "precondition: the separated record has the name as well")
        let number = try #require(kept.person.rollupId)
        let found = try #require(try await people.person(rollupId: number, name: "Rusk, Dean", anchor: kept.anchor))
        #expect(try await fixture.documents(.init(personRollupId: found.person.rollupId))
                == ["volB/d1", "volB/d2", "volB/d3", "volC/d1", "volC/d2", "volC/d3"])
    }

    // MARK: - The people one volume's id could stand for

    @Test("An id stands for everyone a volume lists under it, the most mentioned first")
    func peopleWithOneId() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let people = try fixture.people()
        func names(_ ref: String, in volumeId: String? = nil, named name: String? = nil) async throws -> [String] {
            try await people.people(withEntry: ref, in: volumeId, named: name).map(\.person.entry.name)
        }
        #expect(try await names("p_AK1") == ["Adenauer, Konrad", "Ayub Khan, Mohammad"])
        #expect(try await names("p_AK3") == ["Adenauer, Konrad"])
        #expect(try await names("p_NONE").isEmpty)
        // A name that one of them has leaves the others out, and one that none of them has leaves no one out.
        #expect(try await names("p_AK1", named: "Ayub Khan, Mohammad") == ["Ayub Khan, Mohammad"])
        #expect(try await names("p_AK1", named: "Kissinger, Henry A.") == ["Adenauer, Konrad", "Ayub Khan, Mohammad"])
        // The volume the id is from says who it is, or that they are not here.
        #expect(try await names("p_AK1", in: "volD") == ["Ayub Khan, Mohammad"])
        #expect(try await names("p_AK1", in: "volE").isEmpty)
        // Two people of one name are two people here too.
        #expect(try await people.people(withEntry: "p_BG1").map(\.anchor.volumeId) == ["volC", "volA"])
    }

    @Test("An index that holds no people says so, where one that lacks the person answers that there is no one")
    func noPeople() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        try fixture.replacePeople([])
        let error = await #expect(throws: PersonMentionError.self) {
            try await fixture.people().person(rollupId: 12, name: "Rusk, Dean", anchor: Self.ruskEntry)
        }
        #expect(Self.saysNoPeople(error))
        #expect(try await fixture.people().peopleMatchingName("Rusk").total == 0)
    }

    @Test("While the index has yet to gather the people its volumes list, no name is said to find no one")
    func peopleNotGathered() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        try fixture.replacePeople([.init(id: 1, name: "Rusk, Dean", entries: [("volA", "p_RD1", "Rusk, Dean")])],
                                  gathered: false)
        let error = await #expect(throws: PersonMentionError.self) {
            try await fixture.people().peopleMatchingName("Rusk")
        }
        #expect(Self.saysNoPeople(error))
    }

    /// Row L176 (the owner's answer 838). The network of people drew what Foundation says of an error with no words of
    /// its own, "The operation couldn’t be completed. (FRUSExplorer.PersonMentionError error 1.)".
    @Test("An index that can't be read is said in the reader's words, and the log keeps SQLite's",
          arguments: [PersonMentionError.databaseOpenFailed(message: "unable to open database file"),
                      .sqliteError(code: 5, message: "database is locked")])
    func errorsAreInTheReadersWords(error: PersonMentionError) {
        #expect(error.localizedDescription
                == "The app couldn’t read the people in this device’s index. Try again in a moment, or index the volumes again if this keeps happening.")
        #expect("\(error)".contains("database"))
    }

    /// Whether `error` is the index's answer that it holds no people, and not a read that failed.
    private static func saysNoPeople(_ error: PersonMentionError?) -> Bool {
        if case .noPeople = error { true } else { false }
    }
}

// MARK: - PersonSpellingsTests

/// The names that a list of everyone looks through as its reader types (#2350): People, and the list a person is merged from.
///
/// Both looked at the name in each row alone, so *Chou En-lai* found no one, though Search's Person filter found Zhou Enlai by
/// it. They answer each letter from names read once, and here that answer is held to the filter's.
///
/// Version history:
///   1.0 — 2026-12-28: L183 (#2350)
@Suite("The names a list of people looks through")
struct PersonSpellingsTests {

    /// One person whom six volumes print in four ways, one with accents, one whose name another shares, and one with no
    /// spelling but their own.
    private static let people: [PersonIndexFixture.Person] = [
        .init(id: 4, name: "Zhou Enlai", documents: 1_026, entries: [
            ("volA", "p_1", "Chou En-lai"), ("volB", "p_1", "Chou En-lai"), ("volC", "p_1", "Premier Chou En-lai"),
            ("volD", "p_1", "Premier Chou En-lai"), ("volE", "p_1", "Premier Chou En-lai"), ("volF", "p_1", "Chou, En-lai"),
            ("volG", "p_1", "Zhou Enlai")]),
        .init(id: 9, name: "Gromyko, Andreĭ Andreevich", documents: 3_327, entries: [
            ("volA", "p_2", "Gromyko, Andrei A."), ("volB", "p_2", "Gromyko, Andrei Andreyevich")]),
        .init(id: 12, name: "Enlai, Peter", documents: 2, entries: [("volC", "p_3", "Enlai, Peter")]),
        .init(id: 15, name: "O’Brien, Lawrence F.", documents: 12, entries: [("volA", "p_4", "O‘Brien, Lawrence F.")]),
    ]

    @Test("A typed name finds in the list whom it finds in the index, by the same spelling", arguments: [
        "Chou En-lai", "chou", "CHOU  en-lai ", "En-lai, Chou", "en-lai", "enlai", "zhou", "premier", "Chou,", "ch lai",
        "Gromyko, Andrei", "gromyko andreĭ", "Andreevich", "andreyevich", "a", "e", "o'brien", "O’Brien", "Lawrence",
        "nobody", "%", "_", "\\", "chou nobody", "1 2 3 4 5 6 7 8 9",
    ])
    func sameAsTheIndex(typed: String) async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        try fixture.replacePeople(Self.people)
        let people = try fixture.people()
        let listed = try await people.allPersonsSortedByName()
        #expect(listed.count == 4)
        let found = try await people.spellings().matching(typed)
        let index = try await people.peopleMatchingName(typed, limit: .max).people
        let shown = listed.filter(found.includes)
        #expect(Set(shown.map(\.rollupId)) == Set(index.map(\.person.rollupId)))
        for match in index {
            #expect(found.printedSpelling(of: match.person) == match.printedSpelling, "\(match.person.entry.name)")
        }
    }

    @Test("The spelling shown begins with what was typed, and else is the one that most volumes print")
    func whichSpelling() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        try fixture.replacePeople(Self.people)
        let people = try fixture.people()
        let zhou = try #require(try await people.allPersonsSortedByName().first { $0.entry.name == "Zhou Enlai" })
        let names = try await people.spellings()
        func spelling(_ typed: String) -> String? { names.matching(typed).printedSpelling(of: zhou) }
        #expect(spelling("chou") == "Chou En-lai", "two volumes' print, where three print one that doesn't begin so")
        #expect(spelling("en-lai") == "Premier Chou En-lai", "none begins so")
        #expect(spelling("Chou, E") == "Chou, En-lai")
        #expect(spelling("zhou") == nil, "his own name, which the row shows")
        #expect(names.matching("nobody").printedSpelling(of: zhou) == nil)
    }

    @Test("With nothing typed, the list shows everyone and no spelling", arguments: ["", "  ", " , "])
    func nothingTyped(text: String) async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        let people = try fixture.people()
        let listed = try await people.allPersonsSortedByName()
        let found = try await people.spellings().matching(text)
        #expect(found == .everyone)
        #expect(listed.count == 4)
        #expect(listed.allSatisfy(found.includes))
        #expect(listed.allSatisfy { found.printedSpelling(of: $0) == nil })
    }

    /// A read that fails leaves the field as good as it was before #2350, and no worse.
    @Test("Where the volumes' names can't be read, the list looks at the names in its rows, without their accents")
    func ownNamesAlone() async throws {
        let fixture = try await PersonIndexFixture()
        defer { fixture.remove() }
        try fixture.replacePeople(Self.people)
        let listed = try await fixture.people().allPersonsSortedByName()
        let names = PersonSpellings(of: listed)
        #expect(listed.filter(names.matching("gromyko, andrei").includes).map(\.entry.name) == ["Gromyko, Andreĭ Andreevich"])
        #expect(listed.filter(names.matching("chou").includes).isEmpty)
        // Before a list is read there is no one to find.
        #expect(PersonSpellings().matching("gromyko") == .found([:]))
    }
}
