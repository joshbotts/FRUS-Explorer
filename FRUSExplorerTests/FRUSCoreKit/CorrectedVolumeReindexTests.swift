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
#if canImport(FTS5Store)
import FTS5Store
#endif
#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

// MARK: - CorrectedVolumeReindexTests

/// What a **corrected** volume leaves behind in the index (R-1a).
///
/// The Office of the Historian revises published volumes. A correction that REMOVES a document
/// re-indexes in place, and four per-volume tables are written with plain `INSERT OR REPLACE`:
/// `document_dates`, `persons`, `terms`, `document_sources`. `REPLACE` overwrites a row with the
/// same key and does nothing about a key that stopped being produced, so before R-1a the removed
/// document's rows survived forever — while `auxDeleteVolume` scrubbed all four, making
/// *delete-then-re-download* clean and *Update* not.
///
/// **These tests read the raw tables, deliberately.** The public accessors
/// (`documentDates(for:)`, `documentSourcesByKey(_:)`) join `document_cache`, which *is* scrubbed —
/// so a test written through them would pass over an orphan it never saw.
///
/// Version history:
///   1.0 — R-1a: initial implementation
///   1.1 — Session 2026-11-08 (FRUS Explorer Light, S21a): moved to `FRUSCoreKit/`, so the package
///          runs it too, since everything it tests is the kit's indexer; otherwise unchanged
///   1.2 — 2026-12-05 (R10c, decision 513): `frus1917-72PubDip`'s Acknowledgements, which its
///          correction at corpus `e971439bc` spells as the corpus's schema does, keep their row,
///          their place in Front Matter and their page
///   1.3 — 2026-12-06 (R10d): a correction that dates front and back matter by its volume's
///          range, as HistoryAtState/frus pull request #479 does to 16 divisions in 15 volumes,
///          moves no row the index holds for the volume but the record of the file it read
@Suite("Corrected volume re-index (R-1a)")
struct CorrectedVolumeReindexTests {

    private func withTempDir<T>(_ body: (URL) async throws -> T) async throws -> T {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("R1aTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        return try await body(dir)
    }

    private func makePipeline(dir: URL) async throws -> (IndexingPipeline, URL) {
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let volDir = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        let store = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: dbURL,
                                            volumesDirectory: volDir, concurrencyLimit: 2)
        return (pipeline, dbURL)
    }

    /// A volume whose documents each carry a date and a source note.
    private func volumeXML(documentIDs: [String]) -> String {
        let divs = documentIDs.enumerated().map { index, id in
            """
              <div type="document" xml:id="\(id)" n="\(index + 1)"
                   frus:doc-dateTime-min="1951-06-0\(index + 1)"
                   frus:doc-dateTime-max="1951-06-0\(index + 1)">
                <head>Memorandum \(id)
                  <note type="source">Source: Department of State, Central Files, 611.5\(index)/6-151.</note>
                </head>
                <p>Negotiations continued.</p>
              </div>
            """
        }.joined(separator: "\n")
        let ns = "xmlns=\"http://www.tei-c.org/ns/1.0\" "
            + "xmlns:frus=\"http://history.state.gov/frus/ns/1.0\""
        return """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI \(ns) xml:id="frus1951v01">
          <teiHeader><fileDesc><titleStmt><title>frus1951v01</title></titleStmt></fileDesc></teiHeader>
          <text><body>
        \(divs)
          </body></text>
        </TEI>
        """
    }

    /// Raw row count for one document, bypassing every join.
    private func rawCount(_ dbURL: URL, table: String,
                          volumeID: String, documentID: String) -> Int {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db,
                              SQLITE_OPEN_READONLY | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK,
              let db else { return -1 }
        defer { sqlite3_close_v2(db) }
        var stmt: OpaquePointer?
        let sql = "SELECT COUNT(*) FROM \(table) WHERE volume_id = ? AND document_id = ?"
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return -1 }
        defer { sqlite3_finalize(stmt) }
        let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        sqlite3_bind_text(stmt, 1, volumeID, -1, transient)
        sqlite3_bind_text(stmt, 2, documentID, -1, transient)
        guard sqlite3_step(stmt) == SQLITE_ROW else { return -1 }
        return Int(sqlite3_column_int(stmt, 0))
    }

    /// A correction that drops a document must leave none of its per-volume rows behind.
    ///
    /// This is the test that fails where a volume's old rows aren't taken out first (R-1a; since row L199,
    /// `IndexingPipeline.replacingRows(of:inVolume:with:)`). Both halves matter: the
    /// first re-index proves the fixture really produced the rows, so the second assertion cannot
    /// pass vacuously over a document that never had any.
    @Test("A correction that removes a document leaves no dates or source rows behind")
    func removedDocumentLeavesNoOrphans() async throws {
        try await withTempDir { dir in
            let (pipeline, dbURL) = try await makePipeline(dir: dir)
            let file = dir.appendingPathComponent("volumes/frus1951v01.xml")

            try volumeXML(documentIDs: ["d1", "d2"]).write(to: file, atomically: true, encoding: .utf8)
            try await pipeline.indexVolume("frus1951v01")

            // The fixture must actually populate both tables, or the removal assertion is vacuous.
            let datesBefore = rawCount(dbURL, table: "document_dates",
                                       volumeID: "frus1951v01", documentID: "d2")
            let sourcesBefore = rawCount(dbURL, table: "document_sources",
                                         volumeID: "frus1951v01", documentID: "d2")
            #expect(datesBefore == 1, "fixture produced \(datesBefore) date rows for d2")
            #expect(sourcesBefore == 1, "fixture produced \(sourcesBefore) source rows for d2")

            // The correction: d2 is gone.
            try volumeXML(documentIDs: ["d1"]).write(to: file, atomically: true, encoding: .utf8)
            try await pipeline.indexVolume("frus1951v01")

            #expect(rawCount(dbURL, table: "document_dates",
                             volumeID: "frus1951v01", documentID: "d2") == 0,
                    "a removed document kept its document_dates row")
            #expect(rawCount(dbURL, table: "document_sources",
                             volumeID: "frus1951v01", documentID: "d2") == 0,
                    "a removed document kept its document_sources row")

            // The surviving document must still be there — a scrub that took everything would
            // satisfy the assertions above and break the index.
            #expect(rawCount(dbURL, table: "document_dates",
                             volumeID: "frus1951v01", documentID: "d1") == 1,
                    "the surviving document lost its date row")
            #expect(rawCount(dbURL, table: "document_sources",
                             volumeID: "frus1951v01", documentID: "d1") == 1,
                    "the surviving document lost its source row")
        }
    }

    /// The scrub must be per volume, never global.
    @Test("Re-indexing one volume does not scrub another's rows")
    func scrubIsScopedToTheVolume() async throws {
        try await withTempDir { dir in
            let (pipeline, dbURL) = try await makePipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")

            try volumeXML(documentIDs: ["d1"]).write(
                to: volDir.appendingPathComponent("frus1951v01.xml"), atomically: true, encoding: .utf8)
            let other = volumeXML(documentIDs: ["d1"])
                .replacingOccurrences(of: "frus1951v01", with: "frus1952v01")
            try other.write(to: volDir.appendingPathComponent("frus1952v01.xml"),
                            atomically: true, encoding: .utf8)
            try await pipeline.indexVolume("frus1951v01")
            try await pipeline.indexVolume("frus1952v01")
            #expect(rawCount(dbURL, table: "document_dates",
                             volumeID: "frus1952v01", documentID: "d1") == 1)

            // Re-index the FIRST volume; the second must be untouched.
            try await pipeline.indexVolume("frus1951v01")
            #expect(rawCount(dbURL, table: "document_dates",
                             volumeID: "frus1952v01", documentID: "d1") == 1,
                    "re-indexing one volume scrubbed another's rows")
            #expect(rawCount(dbURL, table: "document_sources",
                             volumeID: "frus1952v01", documentID: "d1") == 1,
                    "re-indexing one volume scrubbed another's source rows")
        }
    }

    // MARK: - A document a correction adds (#1978)

    /// A volume whose documents each print one word of their own, so a search finds each alone.
    private func orderedVolumeXML(_ documents: [(id: String, word: String)]) -> String {
        let divs = documents.enumerated().map { index, document in
            """
              <div type="document" xml:id="\(document.id)" n="\(index + 1)">
                <head>Memorandum \(document.id)</head>
                <p>The \(document.word) was discussed.</p>
              </div>
            """
        }.joined(separator: "\n")
        return """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0" xml:id="frus1951v01">
          <teiHeader><fileDesc><titleStmt><title>frus1951v01</title></titleStmt></fileDesc></teiHeader>
          <text><body>
            <div type="compilation" xml:id="ch1">
        \(divs)
            </div>
          </body></text>
        </TEI>
        """
    }

    /// Each document's rowid in `document_cache`, read raw.
    private func rawRowids(_ dbURL: URL, volumeID: String) -> [String: Int64] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db,
                              SQLITE_OPEN_READONLY | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK,
              let db else { return [:] }
        defer { sqlite3_close_v2(db) }
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, "SELECT document_id, rowid FROM document_cache WHERE volume_id = ?",
                                 -1, &stmt, nil) == SQLITE_OK else { return [:] }
        defer { sqlite3_finalize(stmt) }
        let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        sqlite3_bind_text(stmt, 1, volumeID, -1, transient)
        var rowids: [String: Int64] = [:]
        while sqlite3_step(stmt) == SQLITE_ROW {
            guard let id = sqlite3_column_text(stmt, 0) else { continue }
            rowids[String(cString: id)] = sqlite3_column_int64(stmt, 1)
        }
        return rowids
    }

    /// A correction that adds a document lists it where its file prints it, not last (#1978).
    ///
    /// The store pass's upsert keeps a row's rowid, which the FTS5 tables key on, so a document
    /// the second pass adds gets a rowid after every other row of the volume. Until index version
    /// 76 `documents(forVolume:)` listed by rowid, and the added document came last. The test also
    /// holds what the fix must not move: the rowids of the documents already held, and search.
    @Test("A document a correction adds lists in its file's place, and the rowids already held stand")
    func addedDocumentListsInItsFilesOrder() async throws {
        try await withTempDir { dir in
            let dbURL = dir.appendingPathComponent("test.sqlite")
            let volDir = dir.appendingPathComponent("volumes")
            try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
            let store = try FTS5Store(databaseURL: dbURL)
            let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: dbURL,
                                                volumesDirectory: volDir, concurrencyLimit: 2)
            let file = volDir.appendingPathComponent("frus1951v01.xml")

            try orderedVolumeXML([("d1", "armistice"), ("d2", "blockade"), ("d3", "communique")])
                .write(to: file, atomically: true, encoding: .utf8)
            try await pipeline.indexVolume("frus1951v01")
            let before = rawRowids(dbURL, volumeID: "frus1951v01")
            #expect(before.count == 3, "the fixture indexed \(before.count) documents")

            // The correction: d2a is printed between d2 and the last document.
            try orderedVolumeXML([("d1", "armistice"), ("d2", "blockade"), ("d2a", "demarche"),
                                  ("d3", "communique")])
                .write(to: file, atomically: true, encoding: .utf8)
            try await pipeline.indexVolume("frus1951v01")

            let listed = try await pipeline.documents(forVolume: "frus1951v01").map(\.documentId)
            #expect(listed == ["d1", "d2", "d2a", "d3"], "the volume listed \(listed)")

            // The added row's rowid is the volume's largest — what made it list last.
            let after = rawRowids(dbURL, volumeID: "frus1951v01")
            for id in ["d1", "d2", "d3"] {
                #expect(after[id] == before[id], "\(id)'s rowid moved from \(before[id] ?? -1) to \(after[id] ?? -1)")
            }
            #expect((after["d2a"] ?? 0) > (after.values.filter { $0 != after["d2a"] }.max() ?? .max),
                    "the fixture no longer gives the added document the last rowid")

            // The FTS5 tables still answer for the documents already held and for the new one.
            for (id, word) in [("d3", "communique"), ("d2a", "demarche")] {
                let hits = try await store.search(query: FTS5Query(keywords: [word]), limit: 10, offset: 0)
                #expect(hits.contains { $0.documentId == id && $0.volumeId == "frus1951v01" },
                        "a search for \(word) did not find \(id)")
            }
        }
    }

    // MARK: - frus1917-72PubDip's Acknowledgements under the schema's spelling (R10c)

    /// `frus1917-72PubDip` as far as its Acknowledgements: the `div` is the corrected file's lines
    /// 1343–1366 at corpus `e971439bc` (HistoryAtState/frus pull request #477), verbatim but for
    /// indentation and the subtype, which `subtype` gives. That correction spelled it as the
    /// corpus's schema does (`schema/frus.odd`), `acknowledgements`, where the file had printed
    /// `acknowledgments`, as `frus1917-72PubDipv06` still does; the two are the corpus's only
    /// Acknowledgements. The document is the fixture's own, so the volume has one.
    private func pubDipXML(subtype: String) -> String {
        let ns = "xmlns=\"http://www.tei-c.org/ns/1.0\" "
            + "xmlns:frus=\"http://history.state.gov/frus/ns/1.0\""
        return """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI \(ns) xml:id="frus1917-72PubDip">
          <teiHeader><fileDesc><titleStmt><title>frus1917-72PubDip</title></titleStmt></fileDesc></teiHeader>
          <text>
            <front>
              <div frus:doc-dateTime-max="1919-06-01T17:59:59-05:00"
                  frus:doc-dateTime-min="1917-08-13T00:00:00-05:00" subtype="\(subtype)"
                  type="section" xml:id="acknowledge">
                  <head>Acknowledgements</head>
                  <p>The editor wishes to thank the staff at the Library of Congress and the National
                      Archives and Records Administration facility in College Park, Maryland, for
                      their valuable assistance.</p>
                  <p>Aaron W. Marrs collected, selected, and edited the documentation for this
                      compilation under the supervision of Adam Howard, General Editor of the <hi
                          rend="italic">Foreign Relations</hi> series. The compilation was reviewed by
                      Kathleen B. Rasmussen, Chief of the Global Issues and General Division.
                      Stephanie Eckroth, Rita Baker, and Thomas Faith performed the copy and technical
                      editing, and Kerry Hite coordinated the final declassification review under Carl
                      Ashley, Chief of the Declassification Division. Joe Wicentowski provided
                      technical assistance in creating the multimedia portion of this volume.</p>
                  <closer>
                      <signed>
                          <hi rend="strong">Aaron W. Marrs, Ph.D.</hi>
                      </signed><lb/>
                      <affiliation>
                          <hi rend="italic">Historian</hi>
                      </affiliation>
                  </closer>
              </div>
            </front>
            <body>
              <div type="document" xml:id="d1" n="1"
                   frus:doc-dateTime-min="1917-08-13T00:00:00-05:00"
                   frus:doc-dateTime-max="1917-08-13T23:59:59-05:00">
                <head>Memorandum</head>
                <p>The committee met.</p>
              </div>
            </body>
          </text>
        </TEI>
        """
    }

    /// `document_cache.is_front_matter` of each row the index holds under one id, read raw: none
    /// when it holds no row, `[-1]` when the database cannot be read.
    private func rawFrontMatterFlags(_ dbURL: URL, volumeID: String, documentID: String) -> [Int] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db,
                              SQLITE_OPEN_READONLY | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK,
              let db else { return [-1] }
        defer { sqlite3_close_v2(db) }
        var stmt: OpaquePointer?
        let sql = "SELECT is_front_matter FROM document_cache WHERE volume_id = ? AND document_id = ?"
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return [-1] }
        defer { sqlite3_finalize(stmt) }
        let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        sqlite3_bind_text(stmt, 1, volumeID, -1, transient)
        sqlite3_bind_text(stmt, 2, documentID, -1, transient)
        var flags: [Int] = []
        while sqlite3_step(stmt) == SQLITE_ROW { flags.append(Int(sqlite3_column_int(stmt, 0))) }
        return flags
    }

    /// A reader who updates `frus1917-72PubDip` re-indexes it in place, and the corrected file
    /// keeps its Acknowledgements: a row Search finds, flagged front matter, and a section in
    /// Browse's Front Matter that opens as a page (R10c, decision 513).
    ///
    /// Shown first, on the parser and `VolumeSection` as they were: the index promoted only
    /// `acknowledgments`, so the re-index dropped the row, and Browse, which lists the section
    /// under Front Matter because `<front>` holds it, said "No documents in this section." The
    /// first index proves the fixture gives the row under the old spelling, so the checks after
    /// the correction cannot pass over a fixture that never had one.
    @Test("A correction that spells Acknowledgements as the schema does keeps its row, in Front Matter, as a page")
    func acknowledgementsUnderTheSchemasSpelling() async throws {
        try await withTempDir { dir in
            let dbURL = dir.appendingPathComponent("test.sqlite")
            let volDir = dir.appendingPathComponent("volumes")
            try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
            let store = try FTS5Store(databaseURL: dbURL)
            let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: dbURL,
                                                volumesDirectory: volDir, concurrencyLimit: 2)
            let volume = "frus1917-72PubDip"
            let file = volDir.appendingPathComponent("\(volume).xml")

            try pubDipXML(subtype: "acknowledgments").write(to: file, atomically: true, encoding: .utf8)
            try await pipeline.indexVolume(volume)
            let before = rawFrontMatterFlags(dbURL, volumeID: volume, documentID: "acknowledge")
            #expect(before == [1], "the fixture's old spelling gave rows \(before), not one front-matter row")

            // The correction: the schema's spelling.
            try pubDipXML(subtype: "acknowledgements").write(to: file, atomically: true, encoding: .utf8)
            try await pipeline.indexVolume(volume)

            let after = rawFrontMatterFlags(dbURL, volumeID: volume, documentID: "acknowledge")
            #expect(after == [1], "the corrected Acknowledgements has rows \(after), not one front-matter row")
            let hits = try await store.search(query: FTS5Query(keywords: ["multimedia"]), limit: 10, offset: 0)
            #expect(hits.contains { $0.documentId == "acknowledge" && $0.volumeId == volume },
                    "a search for a word of the Acknowledgements did not find them")

            let structure = try #require(try await pipeline.cachedVolumeStructure(forVolumeId: volume))
            let front = try #require(structure.sections.first { $0.divType == "front" })
            let section = try #require(front.subsections.first { $0.sectionId == "acknowledge" },
                                       "Browse's Front Matter lists what <front> holds, and the outline's has no Acknowledgements")
            #expect(section.divType == "acknowledgements")
            #expect(section.isFrontMatterKind, "the kind the row's front-matter flag is read from")
            #expect(section.canReadDirectly, "Browse would say \"No documents in this section.\"")
        }
    }

    // MARK: - Front and back matter dated by their volume's range (R10d)

    /// A 1981–88 volume as far as HistoryAtState/frus pull request #479 touches it: a press release
    /// and the lists of terms and persons in `<front>`, an errata list and an index in `<back>`, and
    /// one dated document. Before #479 none of the five carried `frus:doc-dateTime-min` or `-max`;
    /// #479 gives each its volume's `content-date` range, written first on the start tag, as its own
    /// lines do (`dated`). Each division is shortened from the corpus at #479's head, `fc893c3cf`:
    /// `frus1981-88v38`'s press release, whose own day is a line of text and no `<date>`,
    /// `frus1977-80v27`'s two lists, `frus1977-80v01`'s errata and `frus1981-88v41`'s index.
    private func datedByVolumeXML(dated: Bool) -> String {
        let range = dated
            ? "frus:doc-dateTime-max=\"1988-12-12T23:59:59-05:00\" "
                + "frus:doc-dateTime-min=\"1981-01-26T00:00:00-05:00\" "
            : ""
        let ns = "xmlns=\"http://www.tei-c.org/ns/1.0\" "
            + "xmlns:frus=\"http://history.state.gov/frus/ns/1.0\""
        return """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI \(ns) xml:id="frus1981-88v38">
          <teiHeader><fileDesc><titleStmt><title>frus1981-88v38</title></titleStmt></fileDesc></teiHeader>
          <text>
            <front>
              <div \(range)subtype="press-release" type="section" xml:id="pressrelease">
                <head>Press Release</head>
                <p rend="right"><hi rend="strong">Office of the Historian <lb/> Foreign Service
                    Institute <lb/> United States Department of State <lb/> September 3, 2024</hi></p>
                <p>The Department of State released today <hi rend="italic">Foreign Relations of the
                    United States</hi>, 1981–1988, Volume XXXVIII, International Economic
                    Development; International Debt; Foreign Assistance.</p>
              </div>
              <div \(range)type="section" xml:id="terms">
                <head>Abbreviations and Terms</head>
                <list type="terms">
                  <item><hi rend="strong"><term xml:id="t_ACDA_1">ACDA</term>,</hi> Arms Control and
                      Disarmament Agency</item>
                </list>
              </div>
              <div \(range)type="section" xml:id="persons">
                <head>Persons</head>
                <list type="names">
                  <item><hi rend="strong"><persName xml:id="p_AD_1">Aaron, David</persName>,</hi>
                      Deputy Assistant to the President for National Security Affairs</item>
                </list>
              </div>
            </front>
            <body>
              <div type="document" xml:id="d1" n="1"
                   frus:doc-dateTime-min="1983-01-19T00:00:00-05:00"
                   frus:doc-dateTime-max="1983-01-19T23:59:59-05:00">
                <head>Memorandum From the Deputy Assistant to the President</head>
                <dateline><placeName>Washington</placeName>, <date when="1983-01-19">January 19,
                    1983</date></dateline>
                <p>The <gloss target="#t_ACDA_1">ACDA</gloss> review was discussed with <persName
                    corresp="#p_AD_1">Aaron</persName>.</p>
              </div>
            </body>
            <back>
              <div \(range)subtype="errata" type="section" xml:id="errata">
                <head>Errata</head>
                <p>The following change has been made to <hi rend="italic">Foreign Relations</hi>,
                    1977–1980, Volume I, Foundations of Foreign Policy. Please be aware that printed
                    volumes have not been revised.</p>
              </div>
              <div \(range)subtype="index" type="section" xml:id="index">
                <head>Index</head>
                <p><hi rend="strong">References are to document numbers.</hi></p>
                <list><item>Aaron, David, 1</item></list>
              </div>
            </back>
          </text>
        </TEI>
        """
    }

    /// `json` with its keys sorted. The outline's encoder writes an object's keys in an order that
    /// changes from one process to the next (two parses of the same file at #479's base did), so
    /// the outline is compared as JSON, as `New-Volume-Release-Plan.md`'s D-c0 note reads it.
    private static func sortedJSON(_ json: String) -> String {
        guard let object = try? JSONSerialization.jsonObject(with: Data(json.utf8)),
              let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
        else { return json }
        return String(decoding: data, as: UTF8.self)
    }

    /// Every row the index holds for `volumeID`, read raw, by table: each table with a `volume_id`
    /// column, or a `source_volume_id` where it has none, each row its values joined in column
    /// order, `∅` for `NULL`, the outline's JSON with its keys sorted (``sortedJSON(_:)``), the
    /// rows sorted. An `id` column, which a re-index's fresh insert renumbers, is left out, and so
    /// is the record of the file the volume was read from (`volume_structures`' `file_blob_sha1`
    /// and `file_size_bytes`), which the caller reads apart. Empty when the database cannot be read.
    private func rawVolumeRows(_ dbURL: URL, volumeID: String) -> [String: [String]] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbURL.path, &db,
                              SQLITE_OPEN_READONLY | SQLITE_OPEN_FULLMUTEX, nil) == SQLITE_OK,
              let db else { return [:] }
        defer { sqlite3_close_v2(db) }
        func rows(_ sql: String, binding value: String?) -> [[String]] {
            var stmt: OpaquePointer?
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return [] }
            defer { sqlite3_finalize(stmt) }
            if let value {
                sqlite3_bind_text(stmt, 1, value, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
            }
            var result: [[String]] = []
            while sqlite3_step(stmt) == SQLITE_ROW {
                result.append((0..<sqlite3_column_count(stmt)).map { column in
                    sqlite3_column_type(stmt, column) == SQLITE_NULL
                        ? "∅" : String(cString: sqlite3_column_text(stmt, column))
                })
            }
            return result
        }
        var byTable: [String: [String]] = [:]
        let left = ["id", "file_blob_sha1", "file_size_bytes"]
        for table in rows("SELECT name FROM sqlite_master WHERE type = 'table'", binding: nil).map({ $0[0] }) {
            let columns = rows("PRAGMA table_info(\"\(table)\")", binding: nil).map { $0[1] }
            guard let key = ["volume_id", "source_volume_id"].first(where: columns.contains) else { continue }
            let names = columns.filter { !left.contains($0) }
            let read = names.map { "\"\($0)\"" }.joined(separator: ", ")
            byTable[table] = rows("SELECT \(read) FROM \"\(table)\" WHERE \"\(key)\" = ?", binding: volumeID)
                .map { values in
                    zip(names, values).map { name, value in
                        name == "structure_json" ? Self.sortedJSON(value) : value
                    }.joined(separator: " | ")
                }.sorted()
        }
        return byTable
    }

    /// A correction that gives a volume's undated front and back matter its `content-date` range
    /// moves nothing the index holds for the volume but the record of the file it read (R10d).
    ///
    /// HistoryAtState/frus pull request #479 dates 16 such divisions in 15 volumes, nine indexes,
    /// four press releases, an errata list and `frus1977-80v27`'s lists of terms and persons, as
    /// the corpus's other front and back matter is dated. The index reads no division's
    /// `frus:doc-dateTime-*`, only a document's: a section's row is dated by a date its text prints
    /// or by the documents it holds (`datingSectionRows`). A press release or an index dated by its
    /// volume's years would stand in Chronology and under Search's date filter across those years,
    /// which is not when it was written. Of the 421 press releases, errata lists and lists of terms
    /// that carried the attributes at corpus `e971439bc`, the full index at version 78 holds 419
    /// undated, one dated by the day its text prints, and one with no row.
    ///
    /// So a reader who takes #479's update gets the same rows, hashes and outline, the same five
    /// pages, and the file's new record (#1909). The first index shows the fixture gives the three
    /// rows a promoted section has, undated, and the two lists the index keeps in tables of their
    /// own, so a comparison after the correction cannot pass over rows the fixture never had.
    @Test("A correction that dates front and back matter by its volume's range moves only the file's record")
    func frontAndBackMatterDatedByTheirVolume() async throws {
        try await withTempDir { dir in
            let (pipeline, dbURL) = try await makePipeline(dir: dir)
            let volume = "frus1981-88v38"
            let file = dir.appendingPathComponent("volumes/\(volume).xml")

            let undatedFile = Data(datedByVolumeXML(dated: false).utf8)
            try undatedFile.write(to: file)
            try await pipeline.indexVolume(volume)
            let before = rawVolumeRows(dbURL, volumeID: volume)
            let dates = before["document_dates"] ?? []
            #expect(dates == ["\(volume) | d1 | 1983-01-19 | 1983-01-19 | day | exact",
                              "\(volume) | errata | ∅ | ∅ | ∅ | ∅",
                              "\(volume) | pressrelease | ∅ | ∅ | ∅ | ∅",
                              "\(volume) | terms | ∅ | ∅ | ∅ | ∅"],
                    "the fixture's rows are dated \(dates)")
            let fronts = before["document_cache"]?.filter { $0.contains(" | errata | ") || $0.contains(" | pressrelease | ")
                || $0.contains(" | terms | ") }.count
            #expect(fronts == 3, "the press release, the terms list and the errata have \(fronts ?? 0) rows")
            #expect(before["persons"]?.count == 1 && before["terms"]?.count == 1,
                    "the lists the index keeps apart: \(before["persons"] ?? []) \(before["terms"] ?? [])")
            #expect(before["document_revisions"]?.count == 4 && before["volume_structures"]?.count == 1)
            let firstRecord = try pipeline.indexedVolumeFiles()
            #expect(firstRecord == [IndexedVolumeFile(volumeId: volume,
                                                      blobSHA1: VolumeUpdateChecker.gitBlobSHA1(for: undatedFile),
                                                      sizeBytes: undatedFile.count)])

            // The correction: the five divisions dated by the volume's range.
            let datedFile = Data(datedByVolumeXML(dated: true).utf8)
            #expect(datedFile.count == undatedFile.count + 5 * 100, "two attributes of 50 bytes on each of five")
            try datedFile.write(to: file)
            try await pipeline.indexVolume(volume)

            let after = rawVolumeRows(dbURL, volumeID: volume)
            #expect(after.keys.sorted() == before.keys.sorted())
            for table in before.keys.sorted() {
                #expect(after[table] == before[table],
                        "\(table) moved: \(Set(before[table] ?? []).symmetricDifference(after[table] ?? []).sorted())")
            }
            let record = try pipeline.indexedVolumeFiles()
            #expect(record == [IndexedVolumeFile(volumeId: volume,
                                                 blobSHA1: VolumeUpdateChecker.gitBlobSHA1(for: datedFile),
                                                 sizeBytes: datedFile.count)],
                    "the record names the file the re-index read")

            // The page the reader opens for each of the five, which a parse of the file gives, not
            // a row: the index and the persons list are opened whole, by id. Each is the same from
            // either file, its AST's dates included.
            let undatedCopy = dir.appendingPathComponent("undated.xml")
            try undatedFile.write(to: undatedCopy)
            for id in ["pressrelease", "terms", "persons", "errata", "index"] {
                let old = try #require(try await FRUSDocumentParser().parseDocument(documentId: id, volumeURL: undatedCopy),
                                       "the reader is given no page for \(id)")
                let new = try #require(try await FRUSDocumentParser().parseDocument(documentId: id, volumeURL: file),
                                       "the reader is given no page for the corrected \(id)")
                #expect(canonical(new) == canonical(old), "\(id)'s page moved")
                #expect(new.dateTimeMin == nil && new.dateTimeMax == nil, "\(id)'s page is dated")
            }
        }
    }

    /// `value` written out field by field through `Mirror`, a dictionary's keys sorted, so two
    /// parses compare by what they hold (the AST is not `Equatable`): `IndexingPipelineTests`' rule.
    private func canonical(_ value: Any) -> String {
        if let attributes = value as? [String: String] {
            return "[" + attributes.keys.sorted().map { "\($0): \(attributes[$0] ?? "")" }.joined(separator: ", ") + "]"
        }
        let mirror = Mirror(reflecting: value)
        if mirror.children.isEmpty { return "\(value)" }
        return "(" + mirror.children.map { "\($0.label ?? "_"): \(canonical($0.value))" }.joined(separator: ", ") + ")"
    }
}
