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
// SHA-256 is CryptoKit's on Apple platforms; on Linux the web edition supplies swift-crypto's Crypto.
#if canImport(CryptoKit)
import CryptoKit
#else
import Crypto
#endif
// SQLite3 is the system's on Apple platforms; on Linux the web edition supplies CSQLite.
#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

// MARK: - Test Helpers

private func writeChronVolume(
    to url: URL,
    volumeId: String,
    documents: [(id: String, xml: String)]
) throws {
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

private func withChronTempDir<T>(_ body: (URL) async throws -> T) async throws -> T {
    let dir = FileManager.default.temporaryDirectory
        .appendingPathComponent("FRUSChronTests-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: dir) }
    return try await body(dir)
}

private func makeChronPipeline(dir: URL) async throws -> (pipeline: IndexingPipeline, store: FTS5Store) {
    let dbURL = dir.appendingPathComponent("test.sqlite")
    let volDir = dir.appendingPathComponent("volumes")
    try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
    let store = try FTS5Store(databaseURL: dbURL)
    let pipeline = try IndexingPipeline(
        fts5Store: store,
        databaseURL: dbURL,
        volumesDirectory: volDir,
        concurrencyLimit: 2
    )
    return (pipeline, store)
}

/// The four intervals `ChronologyAggregationTests.overflowDirections` classifies against its
/// summer range: one that begins before the range and ends inside it, one that begins inside and
/// ends after, one that encloses the whole range (the January–December interval a year-only date
/// is stored with, though the row itself is built at day precision, which the direction rule never
/// reads), and one squarely inside. `ChronologyOverflowChipTests` counts the same four, so the
/// direction rule and the chip's counts are pinned on one set of fixtures (#1387).
private enum ChronOverflowFixtures {
    /// Inclusive start of the picked range.
    static let startISO = "1962-06-01"
    /// Inclusive end of the picked range.
    static let endISO = "1962-08-31"
    /// Begins before the range, ends inside it.
    static let leading = row("a", iso: "1962-05-20", isoMax: "1962-07-10")
    /// Begins inside the range, ends after it.
    static let trailing = row("b", iso: "1962-07-01", isoMax: "1962-09-15")
    /// Begins before the range and ends after it.
    static let both = row("c", iso: "1962-01-01", isoMax: "1962-12-31")
    /// Wholly inside the range — not an overflow row at all.
    static let inside = row("d", iso: "1962-07-01", isoMax: "1962-07-31")

    /// A day-precision row with the given interval, in volume `v` unless another is named.
    static func row(
        _ doc: String, iso: String, isoMax: String,
        certainty: DateCertainty = .exact, volume: String = "v", editorialNote: Bool = false
    ) -> ChronologyRow {
        ChronologyRow(
            volumeId: volume, documentId: doc, header: "Header", dateline: nil, summary: nil,
            dateISO: iso, dateISOMax: isoMax,
            precision: .day, certainty: certainty,
            isEditorialNote: editorialNote, isFrontMatter: false, documentNumber: nil
        )
    }
}

/// A whole Chronology load — every row the date query returned for one range — and what the
/// overflow chip must say about it. `ChronologyOverflowChipTests.headlineStatesTheListedRows`
/// runs each through `partition` and then `splitOverflow`, the order `ChronologyViewModel.reload()`
/// uses, and counts what `splitOverflow` hands the chip (#1387's review).
struct ChronologyOverflowLoad: Sendable, CustomTestStringConvertible {
    /// Which load this is, for the test report.
    let name: String
    /// Inclusive start of the picked range.
    let startISO: String
    /// Inclusive end of the picked range.
    let endISO: String
    /// Every row the query returned: the in-range, overflow and wide-span ones alike.
    let rows: [ChronologyRow]
    /// Begins before only, ends after only, reaches past both ends.
    let parts: [Int]
    /// The breakdown the chip must print.
    let breakdown: String

    /// The load's name, which the test report prints for each case.
    var testDescription: String { name }

    /// The Chronology's load for May 1–31, 1893 on the iPhone 17 simulator (iOS 26.5, `A9FCCA50`,
    /// 14 indexed volumes): every row `documentsInDateRange` returned, all of them `frus1894app2`,
    /// read from that device's `frus.db` in the query's order. Six reach past the range — two begin
    /// before it only (d310, d368), one ends after it only (d324) and three reach past both ends
    /// (d300, d388, d389) — so every part is non-zero and no two are equal: a part dropped or
    /// counted twice changes the total, and two parts swapped change the split. d270 and d274 are
    /// two-day ranges inside it, so a rule added to `splitOverflow` alone that listed any
    /// multi-day row would hand the chip rows that no part counts. The old chip read
    /// "(5 before · 4 after)" over these six.
    static let may1893 = ChronologyOverflowLoad(
        name: "the index's May 1893 load (2 / 1 / 3)",
        startISO: "1893-05-01", endISO: "1893-05-31",
        rows: ([
            ("d310", "1893-04-03", "1893-05-16", .approximate), ("d300", "1893-04-15", "1893-06-26", .approximate),
            ("d368", "1893-04-25", "1893-05-02", .approximate), ("d388", "1893-04-25", "1893-12-31", .approximate),
            ("d389", "1893-04-25", "1893-12-31", .approximate), ("d313", "1893-05-01", nil, .exact),
            ("d366", "1893-05-01", nil, .exact), ("d324", "1893-05-02", "1893-07-15", .approximate),
            ("d325", "1893-05-02", nil, .exact), ("d338", "1893-05-02", nil, .exact),
            ("d367", "1893-05-02", nil, .exact), ("d270", "1893-05-03", "1893-05-04", .range),
            ("d274", "1893-05-03", "1893-05-04", .range), ("d297", "1893-05-03", nil, .exact),
            ("d335", "1893-05-03", nil, .exact), ("d226", "1893-05-04", nil, .exact),
            ("d255", "1893-05-04", nil, .exact), ("d281", "1893-05-04", nil, .exact),
            ("d304", "1893-05-05", nil, .exact), ("d256", "1893-05-06", nil, .exact),
            ("d273", "1893-05-06", nil, .exact), ("d276", "1893-05-06", nil, .exact),
            ("d279", "1893-05-06", nil, .exact), ("d282", "1893-05-06", nil, .exact),
            ("d278", "1893-05-08", nil, .exact), ("d306", "1893-05-08", nil, .exact),
            ("d257", "1893-05-09", nil, .exact), ("d283", "1893-05-09", nil, .exact),
            ("d294", "1893-05-09", nil, .exact), ("d320", "1893-05-09", nil, .exact),
            ("d370", "1893-05-11", nil, .exact), ("d292", "1893-05-12", nil, .exact),
            ("d307", "1893-05-12", nil, .exact), ("d305", "1893-05-13", nil, .exact),
            ("d339", "1893-05-15", nil, .exact), ("d344", "1893-05-15", nil, .exact),
            ("d347", "1893-05-15", nil, .exact), ("d371", "1893-05-15", nil, .exact),
            ("d311", "1893-05-16", nil, .exact), ("d337", "1893-05-16", nil, .exact),
            ("d227", "1893-05-18", nil, .exact), ("d275", "1893-05-18", nil, .exact),
            ("d443", "1893-05-22", nil, .exact), ("d444", "1893-05-22", nil, .exact),
            ("d228", "1893-05-24", nil, .exact), ("d229", "1893-05-24", nil, .exact),
            ("d258", "1893-05-24", nil, .exact), ("d230", "1893-05-29", nil, .exact),
        ] as [(String, String, String?, DateCertainty)]).map { doc, iso, isoMax, certainty in
            // The index stores a single day's end as its start, never as NULL.
            ChronOverflowFixtures.row(doc, iso: iso, isoMax: isoMax ?? iso,
                                      certainty: certainty, volume: "frus1894app2")
        },
        parts: [2, 1, 3],
        breakdown: "(2 begin before · 1 ends after · 3 reach past both ends)")

    /// The shape of the iOS manual's Chronology capture as build 47 took it
    /// (`Docs/screenshots/ipad/chronology.png` until build 51's retake), Sep 1 – Nov 30, 1962,
    /// which read "26 documents extend beyond this range (26 before · 24 after)". This device does
    /// not hold those volumes, so the rows are built to the capture's own numbers: 26 in total and
    /// 26 before leaves none that ends after only, so 24 enclose the range and 2 only begin before
    /// it. A three-year editorial note, which `partition` sets aside for the spanning chip, and
    /// three documents inside the range complete the load. The file now holds S1's retake on build
    /// 1861 (2026-10-21), over the same months: "25 documents extend beyond this range (1 begins
    /// before · 24 reach past both ends)".
    static let iPadCapture = ChronologyOverflowLoad(
        name: "the iOS manual's capture, Sep 1 – Nov 30, 1962 (2 / 0 / 24)",
        startISO: "1962-09-01", endISO: "1962-11-30",
        rows: [ChronOverflowFixtures.row("note", iso: "1961-01-20", isoMax: "1963-11-22",
                                         certainty: .approximate, editorialNote: true)]
            + (0..<2).map { ChronOverflowFixtures.row("l\($0)", iso: "1962-08-15", isoMax: "1962-09-15",
                                                      certainty: .approximate) }
            + (0..<24).map { ChronOverflowFixtures.row("y\($0)", iso: "1962-01-01", isoMax: "1962-12-31",
                                                       certainty: .approximate) }
            + ["1962-09-01", "1962-10-22", "1962-11-30"].map {
                ChronOverflowFixtures.row("in\($0)", iso: $0, isoMax: $0) },
        parts: [2, 0, 24],
        breakdown: "(2 begin before · 24 reach past both ends)")

    /// The shape of the macOS manual's Chronology capture as build 48 took it
    /// (`Docs/screenshots/macos/chronology.png`, the capture #1355 committed, until build 51's
    /// retake), Oct 14 – Nov 20, 1962, which read "24 documents extend beyond this range (24 before
    /// · 24 after)": 24 before and 24 after out of 24 means every one of them encloses the range.
    /// The file now holds S4's retake on build 1861 (2026-10-21), over the same range: "24 documents
    /// extend beyond this range (24 reach past both ends)", this load's own breakdown.
    static let macCapture = ChronologyOverflowLoad(
        name: "the macOS manual's capture, Oct 14 – Nov 20, 1962 (0 / 0 / 24)",
        startISO: "1962-10-14", endISO: "1962-11-20",
        rows: [ChronOverflowFixtures.row("note", iso: "1961-01-20", isoMax: "1963-11-22",
                                         certainty: .approximate, editorialNote: true)]
            + (0..<24).map { ChronOverflowFixtures.row("y\($0)", iso: "1962-01-01", isoMax: "1962-12-31",
                                                       certainty: .approximate) }
            + ["1962-10-14", "1962-10-28", "1962-11-20"].map {
                ChronOverflowFixtures.row("in\($0)", iso: $0, isoMax: $0) },
        parts: [0, 0, 24],
        breakdown: "(24 reach past both ends)")

    /// All three loads, for the parameterised test.
    static let all = [may1893, iPadCapture, macCapture]
}

// MARK: - ChronologyQueryTests

/// Verifies the corpus-wide date-range queries that back the Chronology browser.
@Suite("ChronologyQueryTests")
struct ChronologyQueryTests {

    /// Indexes documents across two volumes and dates, then exercises the range query
    /// (overlap + ordering + out-of-range exclusion) and the bucket-count query.
    private func seed(_ dir: URL) async throws -> IndexingPipeline {
        let (pipeline, _) = try await makeChronPipeline(dir: dir)
        let volDir = dir.appendingPathComponent("volumes")
        try writeChronVolume(
            to: volDir.appendingPathComponent("frus1969-76v01.xml"),
            volumeId: "frus1969-76v01",
            documents: [
                ("d1", "<dateline><date when=\"1969-02-15\">February 15, 1969</date></dateline><head>1. Memo</head><p>Body.</p>"),
                ("d2", "<dateline><date when=\"1969-02-15\">February 15, 1969</date></dateline><head>2. Memo</head><p>Body.</p>"),
                ("d3", "<dateline><date from=\"1969-03-03\" to=\"1969-03-05\">March 3–5, 1969</date></dateline><head>3. Meeting</head><p>Body.</p>"),
                ("d4", "<dateline><date when=\"1969\">1969</date></dateline><head>4. Year only</head><p>Body.</p>"),
            ]
        )
        try writeChronVolume(
            to: volDir.appendingPathComponent("frus1977-80v01.xml"),
            volumeId: "frus1977-80v01",
            documents: [
                ("d1", "<dateline><date when=\"1978-05-05\">May 5, 1978</date></dateline><head>1. Later memo</head><p>Body.</p>"),
            ]
        )
        try await pipeline.indexVolume("frus1969-76v01")
        try await pipeline.indexVolume("frus1977-80v01")
        return pipeline
    }

    @Test("documentsInDateRange returns in-range docs ordered by date and excludes out-of-range")
    func rangeQueryOrderingAndExclusion() async throws {
        try await withChronTempDir { dir in
            let pipeline = try await seed(dir)

            let rows = try await pipeline.documentsInDateRange(
                DateRange(earliest: "1969-01-01", latest: "1969-12-31"),
                scopeVolumeIds: nil,
                ascending: true,
                limit: 1000
            )
            let ids = rows.map(\.id)
            #expect(rows.count == 4, "All four 1969 documents are in range")
            #expect(!ids.contains("frus1977-80v01/d1"), "The 1978 document is excluded")
            // Ascending by date_iso: d4 (1969-01-01) before the Feb 15 pair before d3 (Mar 3).
            #expect(rows.first?.documentId == "d4")
            #expect(rows.last?.documentId == "d3")
            // Precision carries through.
            let d4 = try #require(rows.first { $0.documentId == "d4" })
            #expect(d4.precision == .year)
        }
    }

    @Test("documentsInDateRange includes a multi-day document via interval overlap")
    func rangeQueryOverlap() async throws {
        try await withChronTempDir { dir in
            let pipeline = try await seed(dir)
            // A single day inside the March 3–5 meeting's range.
            let rows = try await pipeline.documentsInDateRange(
                DateRange(earliest: "1969-03-04", latest: "1969-03-04"),
                scopeVolumeIds: nil,
                ascending: true,
                limit: 1000
            )
            #expect(rows.contains { $0.documentId == "d3" },
                    "The March 3–5 meeting overlaps March 4 and must be included")
        }
    }

    /// Two volumes whose documents are all dated June 1, 1964, but for the first volume's d3, of the day after. Each volume
    /// writes them d100, d9, d10, d2, so its own order, its ids' text and its numbers are three different orders. The first
    /// volume has a map with no number too, which its text would put first.
    private func seedOneDay(_ dir: URL) async throws -> IndexingPipeline {
        let (pipeline, _) = try await makeChronPipeline(dir: dir)
        let volDir = dir.appendingPathComponent("volumes")
        func dated(_ id: String, _ day: String, head: String) -> (id: String, xml: String) {
            (id, "<dateline><date when=\"\(day)\">\(day)</date></dateline><head>\(head)</head><p>Body.</p>")
        }
        for volume in ["frus1964-68v02", "frus1964-68v01"] {
            var documents = ["d100", "d9", "d10", "d2"].map { dated($0, "1964-06-01", head: "\($0.dropFirst()). Memo") }
            if volume == "frus1964-68v01" {
                documents += [dated("appendix", "1964-06-01", head: "A paper with no number"), dated("d3", "1964-06-02", head: "3. Memo")]
            }
            try writeChronVolume(to: volDir.appendingPathComponent("\(volume).xml"), volumeId: volume, documents: documents)
            try await pipeline.indexVolume(volume)
        }
        return pipeline
    }

    /// The documents of `seedOneDay`'s busy day, as Chronology lists them.
    private static let oneDay = ["d2", "d9", "d10", "d100"].map { "frus1964-68v01/\($0)" }
        + ["d2", "d9", "d10", "d100"].map { "frus1964-68v02/\($0)" } + ["frus1964-68v01/appendix"]

    @Test("The documents of one day go by volume and number, 9 before 10, oldest first, newest first and in chosen volumes")
    func oneDaysDocumentsGoByVolumeAndNumber() async throws {
        try await withChronTempDir { dir in
            let pipeline = try await seedOneDay(dir)
            let day = Self.oneDay, after = "frus1964-68v01/d3"
            for range in [DateRange(earliest: "1964-06-01", latest: "1964-06-30"), DateRange(earliest: nil, latest: nil)] {
                let oldest = try await pipeline.documentsInDateRange(range, scopeVolumeIds: nil, ascending: true, limit: 100)
                #expect(oldest.map(\.id) == day + [after], "\(range)")
                // The days turn round; the documents of one day don't.
                let newest = try await pipeline.documentsInDateRange(range, scopeVolumeIds: nil, ascending: false, limit: 100)
                #expect(newest.map(\.id) == [after] + day, "\(range)")
                // Volumes chosen send SQLite to their own rows, which come in the same order.
                let scoped = try await pipeline.documentsInDateRange(range, scopeVolumeIds: ["frus1964-68v02", "frus1964-68v01"],
                                                                     ascending: true, limit: 100)
                #expect(scoped.map(\.id) == day + [after], "\(range)")
                // A list cut at its limit keeps the first of the day by that order.
                let cut = try await pipeline.documentsInDateRange(range, scopeVolumeIds: nil, ascending: true, limit: 3)
                #expect(cut.map(\.id) == Array(day.prefix(3)), "\(range)")
            }
        }
    }

    @Test("Chronology reads the dates by their index and sorts a day at a time, whatever the range")
    func theDatesAreReadInTheirOwnOrder() async throws {
        try await withChronTempDir { dir in
            let pipeline = try await seedOneDay(dir)
            for range in [DateRange(earliest: "1964-06-01", latest: "1964-06-30"), DateRange(earliest: nil, latest: "1964-06-30"),
                          DateRange(earliest: nil, latest: nil)] {
                for ascending in [true, false] {
                    let plan = try await pipeline.documentsInDateRangePlanForTesting(range, scopeVolumeIds: nil, ascending: ascending,
                                                                                     limit: 5000, userSource: .index)
                    #expect(plan.contains("dd USING INDEX idx_doc_dates"), "\(range): \(plan)")
                    // "FOR LAST n TERMS", or "FOR RIGHT PART" in the words of the web edition's SQLite, 3.45.1 (#2433): the
                    // days come in order from the index. A sort of the whole table reads "FOR ORDER BY", and took 1.3
                    // seconds on a full index with no range.
                    #expect(plan.contains("USE TEMP B-TREE FOR LAST") || plan.contains("USE TEMP B-TREE FOR RIGHT PART OF ORDER BY"),
                            "\(range): \(plan)")
                    #expect(!plan.contains("USE TEMP B-TREE FOR ORDER BY"), "\(range): \(plan)")
                }
            }
        }
    }

    @Test("dateBucketCounts groups by month")
    func bucketCountsByMonth() async throws {
        try await withChronTempDir { dir in
            let pipeline = try await seed(dir)
            let buckets = try await pipeline.dateBucketCounts(
                DateRange(earliest: "1969-01-01", latest: "1969-12-31"),
                bucket: .month,
                scopeVolumeIds: nil
            )
            let counts = Dictionary(uniqueKeysWithValues: buckets.map { ($0.key, $0.count) })
            #expect(counts["1969-01"] == 1, "Year-only d4 buckets at its January start")
            #expect(counts["1969-02"] == 2, "The two Feb 15 memos share a month bucket")
            #expect(counts["1969-03"] == 1, "The March meeting buckets at its start month")
        }
    }

    @Test("scopeVolumeIds restricts the range query to a volume")
    func rangeQueryVolumeScope() async throws {
        try await withChronTempDir { dir in
            let pipeline = try await seed(dir)
            let rows = try await pipeline.documentsInDateRange(
                DateRange(earliest: "1900-01-01", latest: "2000-12-31"),
                scopeVolumeIds: ["frus1977-80v01"],
                ascending: true,
                limit: 1000
            )
            #expect(rows.count == 1)
            #expect(rows.first?.volumeId == "frus1977-80v01")
        }
    }

    /// Two volumes with a document of each kind Chronology tells apart (L148), for the summer of 1945 and for November
    /// 1944 to November 1945. `frus1945v01`: inside the summer (July 16), beginning before it (May 20 to June 10),
    /// reaching past both of its ends (May 1 to September 30), and after it (October 1). `frus1945v02`: inside
    /// (Potsdam, July 17 to August 2), ending after it (August 25 to September 5), spanning more than a year (1944 to
    /// mid-1946), and November 11, 1944 to November 13, 1945: 367 days, which a calendar in a zone that went from war
    /// time to standard time between them measured as 366, so the list placed it where the count set it apart.
    private func seedEveryKind(_ dir: URL) async throws -> IndexingPipeline {
        let (pipeline, _) = try await makeChronPipeline(dir: dir)
        let volDir = dir.appendingPathComponent("volumes")
        func dated(_ from: String, _ to: String? = nil) -> String {
            to.map { "<dateline><date from=\"\(from)\" to=\"\($0)\">Dates</date></dateline>" }
                ?? "<dateline><date when=\"\(from)\">Date</date></dateline>"
        }
        try writeChronVolume(
            to: volDir.appendingPathComponent("frus1945v01.xml"),
            volumeId: "frus1945v01",
            documents: [
                ("inside", dated("1945-07-16") + "<head>1. Inside</head><p>Body.</p>"),
                ("before", dated("1945-05-20", "1945-06-10") + "<head>2. Begins before</head><p>Body.</p>"),
                ("both", dated("1945-05-01", "1945-09-30") + "<head>3. Past both ends</head><p>Body.</p>"),
                ("later", dated("1945-10-01") + "<head>4. After</head><p>Body.</p>"),
            ]
        )
        try writeChronVolume(
            to: volDir.appendingPathComponent("frus1945v02.xml"),
            volumeId: "frus1945v02",
            documents: [
                ("potsdam", dated("1945-07-17", "1945-08-02") + "<head>1. Inside</head><p>Body.</p>"),
                ("after", dated("1945-08-25", "1945-09-05") + "<head>2. Ends after</head><p>Body.</p>"),
                ("spanning", dated("1944-01-01", "1946-06-30") + "<head>3. More than a year</head><p>Body.</p>"),
                ("clocks", dated("1944-11-11", "1945-11-13") + "<head>4. 367 days</head><p>Body.</p>"),
            ]
        )
        try await pipeline.indexVolume("frus1945v01")
        try await pipeline.indexVolume("frus1945v02")
        return pipeline
    }

    /// Over the list's cap, the headline, the chart's bars and the card add up `dateBucketVolumeCounts` (L148), so its
    /// counts are the list's own rule run over every document of the range: the ones `documentsInDateRange` loads, less
    /// those `ChronologyGrouping.partition` sets apart for spanning more than a year and those `splitOverflow` finds
    /// reaching past the range, bucket by bucket and volume by volume. Before L148 it counted every document whose dates
    /// overlapped the range, so the summer's counts held the three that begin before it, end after it or reach past
    /// both ends.
    @Test("dateBucketVolumeCounts counts what the list keeps: the documents dated inside the range, by bucket and volume",
          arguments: [DateBucket.year, .month, .day])
    func bucketVolumeCountsAreTheListsDocuments(bucket: DateBucket) async throws {
        try await withChronTempDir { dir in
            let pipeline = try await seedEveryKind(dir)
            for (start, end, kept) in [("1945-06-01", "1945-08-31", 2), ("1944-11-01", "1945-11-30", 6)] {
                let range = DateRange(earliest: start, latest: end)
                let rows = try await pipeline.documentsInDateRange(range, scopeVolumeIds: nil, ascending: true,
                                                                   limit: 1000)
                let inRange = ChronologyGrouping.splitOverflow(ChronologyGrouping.partition(rows).placed,
                                                               startISO: start, endISO: end).inRange
                var listed: [String: Int] = [:]
                for row in inRange {
                    listed["\(row.dateISO.prefix(bucket.prefixLength)) \(row.volumeId)", default: 0] += 1
                }
                var counted: [String: Int] = [:]
                for count in try await pipeline.dateBucketVolumeCounts(range, bucket: bucket, scopeVolumeIds: nil) {
                    counted["\(count.bucketKey) \(count.volumeId)", default: 0] += count.count
                }
                #expect(inRange.count == kept, "\(start) to \(end): the list keeps \(kept) documents")
                #expect(counted == listed, "\(start) to \(end), by \(bucket)")
            }
        }
    }

    /// Over the list's cap Chronology reads each of the two kinds the list sets apart by a query of its own (L148,
    /// answer 623), so that each chip counts, and its section lists, every document of its kind in the range, where
    /// they had held what of their kinds the 5,000 rows the list loads held. A read of one kind takes exactly the
    /// documents of that kind that the list's own rule (`ChronologyGrouping.kind`) finds among the range's rows, in the
    /// same order, in either direction.
    @Test("documentsInDateRange reads one kind of a range's documents: those the list's rule finds of that kind",
          arguments: ChronologyRangeKind.allCases)
    func readsOneKindOfTheRangesDocuments(kind: ChronologyRangeKind) async throws {
        try await withChronTempDir { dir in
            let pipeline = try await seedEveryKind(dir)
            var read = 0
            for (start, end) in [("1945-06-01", "1945-08-31"), ("1944-11-01", "1945-11-30")] {
                let range = DateRange(earliest: start, latest: end)
                for ascending in [true, false] {
                    let rows = try await pipeline.documentsInDateRange(range, scopeVolumeIds: nil, ascending: ascending,
                                                                       limit: 1000)
                    let ofTheKind = rows.filter {
                        ChronologyGrouping.kind(dateISO: $0.dateISO, dateISOMax: $0.dateISOMax,
                                                startISO: start, endISO: end) == kind
                    }
                    let kindRead = try await pipeline.documentsInDateRange(
                        range, scopeVolumeIds: nil, ascending: ascending, limit: .max, kind: kind)
                    #expect(kindRead.map(\.id) == ofTheKind.map(\.id),
                            "\(start) to \(end), \(ascending ? "oldest" : "newest") first")
                    read += kindRead.count
                }
            }
            #expect(read > 0, "the fixture holds documents of the kind")
        }
    }
}

// MARK: - ChronologyUserSourceTests

/// Chronology's rows with a reader's summaries, as a host reads them (FRUS Explorer Light, #1927):
/// `IndexingPipeline.documentsInDateRange(_:scopeVolumeIds:ascending:limit:userSource:)` over the app's own
/// index, which keeps its reader's summaries in `summary_text`, and over a copy stripped of the writing and
/// opened read-only, as such a host serves one, with and without a store of its readers' writing attached
/// (`HostServedIndex`). From the index, the default and the app's call, each statement is the text and binds
/// it was before the function took a source, but for the order of one day's documents (row L178), by the pipeline's
/// statement trace (`SearchStatementTextTests`' hook) and a pin. The suite imports the kit `@testable`, so it cannot show
/// that the parameter is public; a host's own build does.
///
/// The fixture is `ChronologyQueryTests`' two volumes: d4 (1969, a year alone), d1 and d2 (February 15,
/// 1969), d3 (March 3–5, 1969), and the later volume's d1 (May 5, 1978).
///
/// Version history:
///   1.0 — 2026-11-22 (FRUS Explorer Light, #1927): initial implementation
///   1.1 — 2026-12-23 (row L178, the owner's answer 856): the pin is taken again, for one day's documents by volume and number
@Suite("FRUSCoreKit — Chronology's rows with a reader's summaries, as a host reads them")
struct ChronologyUserSourceTests {

    private static let volumeId = "frus1969-76v01"
    private static let laterVolumeId = "frus1977-80v01"

    private static func key(_ documentId: String, in volumeId: String = volumeId) -> String { "\(volumeId)/\(documentId)" }

    /// 1969 in full.
    private static let year1969 = DateRange(earliest: "1969-01-01", latest: "1969-12-31")

    /// The first reader's rows hold the summaries `appIndex(in:)` writes into the app's index, d1's and d4's
    /// empty one, with a note alone on d2 and a summary of d99, which the index lacks. The second reader
    /// summarises d3 and notes d1. No reader has a row for the later volume's d1.
    private static let storeRows = [
        HostStoreRow(user: "reader-a", volumeId: volumeId, documentId: "d1", summary: "The first memo, summarised.", note: "On the memo."),
        HostStoreRow(user: "reader-a", volumeId: volumeId, documentId: "d4", summary: "", note: nil),
        HostStoreRow(user: "reader-a", volumeId: volumeId, documentId: "d2", summary: nil, note: "Only a note."),
        HostStoreRow(user: "reader-a", volumeId: volumeId, documentId: "d99", summary: "A document the index lacks.", note: nil),
        HostStoreRow(user: "reader-b", volumeId: volumeId, documentId: "d3", summary: "The other reader's summary of the meeting.", note: nil),
        HostStoreRow(user: "reader-b", volumeId: volumeId, documentId: "d1", summary: nil, note: "The other reader's note."),
    ]

    /// Indexes the two volumes read-write, as the app's index is built, and writes d1's summary and d4's
    /// empty one into it, as the app writes a summary into its index.
    private func appIndex(in dir: URL) async throws -> (pipeline: IndexingPipeline, database: URL, volumes: URL) {
        let database = dir.appendingPathComponent("built.db")
        let volumes = dir.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        try writeChronVolume(
            to: volumes.appendingPathComponent("\(Self.volumeId).xml"), volumeId: Self.volumeId,
            documents: [
                ("d1", "<dateline><date when=\"1969-02-15\">February 15, 1969</date></dateline><head>1. Memo</head><p>Body.</p>"),
                ("d2", "<dateline><date when=\"1969-02-15\">February 15, 1969</date></dateline><head>2. Memo</head><p>Body.</p>"),
                ("d3", "<dateline><date from=\"1969-03-03\" to=\"1969-03-05\">March 3–5, 1969</date></dateline><head>3. Meeting</head><p>Body.</p>"),
                ("d4", "<dateline><date when=\"1969\">1969</date></dateline><head>4. Year only</head><p>Body.</p>"),
            ])
        try writeChronVolume(
            to: volumes.appendingPathComponent("\(Self.laterVolumeId).xml"), volumeId: Self.laterVolumeId,
            documents: [
                ("d1", "<dateline><date when=\"1978-05-05\">May 5, 1978</date></dateline><head>1. Later memo</head><p>Body.</p>"),
            ])
        let pipeline = try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: database), databaseURL: database,
                                            volumesDirectory: volumes, resources: .none,
                                            defaults: InMemoryIndexingStampStore())
        try await pipeline.indexVolume(Self.volumeId)
        try await pipeline.indexVolume(Self.laterVolumeId)
        try await pipeline.updateSummaryText(volumeId: Self.volumeId, documentId: "d1", responseText: "The first memo, summarised.")
        try await pipeline.updateSummaryText(volumeId: Self.volumeId, documentId: "d4", responseText: "")
        return (pipeline, database, volumes)
    }

    /// Every field of each row, in order, so two loads compare row for row.
    private static func fields(_ rows: [ChronologyRow]) -> [String] {
        rows.map { "\(withoutSummary($0)) | summary \($0.summary.map { "\"\($0)\"" } ?? "nil")" }
    }

    /// Every field of each row but its summary, in order: which rows a load returned, in which order, and
    /// all the index gives of each.
    private static func withoutSummaries(_ rows: [ChronologyRow]) -> [String] {
        rows.map(withoutSummary)
    }

    private static func withoutSummary(_ row: ChronologyRow) -> String {
        [row.id, row.header, row.dateline ?? "nil", row.dateISO, row.dateISOMax ?? "nil",
         row.precision.map { "\($0)" } ?? "nil", row.certainty.map { "\($0)" } ?? "nil",
         "\(row.isEditorialNote)", "\(row.isFrontMatter)", row.documentNumber ?? "nil"].joined(separator: " | ")
    }

    /// A load's shape: its range, scope, order and cap.
    private struct RangeLoad: CustomStringConvertible {
        let range: DateRange
        let scope: [String]?
        let ascending: Bool
        let limit: Int
        var description: String {
            "\(range.earliest ?? "open")…\(range.latest ?? "open") in \(scope ?? ["every volume"]), \(ascending ? "oldest" : "newest") first, \(limit) at most"
        }
    }

    @Test("On the app's index a row's summary is its reader's, as the app keeps it there; on a host's copy, stripped of the writing, no row has one")
    func onTheAppsIndexARowsSummaryIsItsReaders() async throws {
        try await withChronTempDir { dir in
            let built = try await appIndex(in: dir)
            let app = try await built.pipeline.documentsInDateRange(Self.year1969, scopeVolumeIds: nil, ascending: true, limit: 100)
            #expect(app.map(\.id) == ["d4", "d1", "d2", "d3"].map { Self.key($0) })
            #expect(app.map(\.summary) == ["", "The first memo, summarised.", nil, nil])

            let served = try HostServedIndex.servedCopy(of: built.database, volumes: built.volumes, in: dir)
            let stripped = try await served.documentsInDateRange(Self.year1969, scopeVolumeIds: nil, ascending: true, limit: 100)
            #expect(Self.withoutSummaries(stripped) == Self.withoutSummaries(app))
            #expect(stripped.map(\.summary) == [nil, nil, nil, nil])
        }
    }

    @Test("With a reader's store attached to a host's copy, a row's summary is that reader's, row for row as on the app's index, and another reader's is never read")
    func withAStoreARowsSummaryIsTheReaders() async throws {
        try await withChronTempDir { dir in
            let built = try await appIndex(in: dir)
            let store = dir.appendingPathComponent("app-data/app.db")
            try HostServedIndex.writeStore(at: store, rows: Self.storeRows)
            let served = try HostServedIndex.servedCopy(of: built.database, volumes: built.volumes, in: dir, userStore: store)
            let app = try await built.pipeline.documentsInDateRange(Self.year1969, scopeVolumeIds: nil, ascending: true, limit: 100)

            // The first reader's summaries are the app's index's, so the rows are the app's, row for row: d1's
            // summary, d4's empty one, none for d2, which they noted, and no row for d99, which the index lacks.
            let reader = try await served.documentsInDateRange(Self.year1969, scopeVolumeIds: nil, ascending: true, limit: 100,
                                                               userSource: .attachedStore(userId: "reader-a"))
            #expect(Self.fields(reader) == Self.fields(app))
            #expect(reader.map(\.summary) == ["", "The first memo, summarised.", nil, nil])

            // The other reader's summary of d3 is its row's, and d1, which they noted, has none.
            let other = try await served.documentsInDateRange(Self.year1969, scopeVolumeIds: nil, ascending: true, limit: 100,
                                                              userSource: .attachedStore(userId: "reader-b"))
            #expect(Self.withoutSummaries(other) == Self.withoutSummaries(app))
            #expect(other.map(\.summary) == [nil, nil, nil, "The other reader's summary of the meeting."])

            // A reader with no rows reads none, as the index does as the source, the default, whose summaries
            // the strip emptied.
            let index = try await served.documentsInDateRange(Self.year1969, scopeVolumeIds: nil, ascending: true, limit: 100)
            #expect(index.map(\.summary) == [nil, nil, nil, nil])
            let none = try await served.documentsInDateRange(Self.year1969, scopeVolumeIds: nil, ascending: true, limit: 100,
                                                             userSource: .attachedStore(userId: "reader-c"))
            #expect(Self.fields(none) == Self.fields(index))
        }
    }

    @Test("Newest first, scoped, open at either end and capped, the rows are the index's, in its order, each with its own volume's summary")
    func everyShapeReadsTheIndexsRowsWithTheReadersSummaries() async throws {
        try await withChronTempDir { dir in
            let built = try await appIndex(in: dir)
            let store = dir.appendingPathComponent("app-data/app.db")
            try HostServedIndex.writeStore(at: store, rows: Self.storeRows)
            let served = try HostServedIndex.servedCopy(of: built.database, volumes: built.volumes, in: dir, userStore: store)
            let wide = DateRange(earliest: "1900-01-01", latest: "2000-12-31")
            // Each shape binds a different set of values after the reader's: both ends and a volume, the later
            // end alone, the earlier end alone, and both ends with two volumes.
            let cases: [(shape: RangeLoad, reader: String, ids: [String], summaries: [String?])] = [
                (RangeLoad(range: wide, scope: [Self.volumeId], ascending: false, limit: 2), "reader-b",
                 [Self.key("d3"), Self.key("d1")], ["The other reader's summary of the meeting.", nil]),
                (RangeLoad(range: DateRange(earliest: nil, latest: "1969-02-15"), scope: nil, ascending: true, limit: 100), "reader-a",
                 [Self.key("d4"), Self.key("d1"), Self.key("d2")], ["", "The first memo, summarised.", nil]),
                // The later volume's d1 shares its id with the first reader's summarised d1, and reads none.
                (RangeLoad(range: DateRange(earliest: "1969-03-04", latest: nil), scope: nil, ascending: false, limit: 100), "reader-a",
                 [Self.key("d1", in: Self.laterVolumeId), Self.key("d3"), Self.key("d4")], [nil, nil, ""]),
                (RangeLoad(range: wide, scope: [Self.laterVolumeId, Self.volumeId], ascending: true, limit: 3), "reader-a",
                 [Self.key("d4"), Self.key("d1"), Self.key("d2")], ["", "The first memo, summarised.", nil]),
            ]
            for (shape, user, ids, summaries) in cases {
                let app = try await built.pipeline.documentsInDateRange(shape.range, scopeVolumeIds: shape.scope,
                                                                        ascending: shape.ascending, limit: shape.limit)
                let reader = try await served.documentsInDateRange(shape.range, scopeVolumeIds: shape.scope,
                                                                   ascending: shape.ascending, limit: shape.limit,
                                                                   userSource: .attachedStore(userId: user))
                #expect(reader.map(\.id) == ids, "\(shape)")
                #expect(reader.map(\.summary) == summaries, "\(shape)")
                #expect(Self.withoutSummaries(reader) == Self.withoutSummaries(app), "\(shape)")
            }
        }
    }

    @Test("The next call reads what the host has written since, and should a store hold several rows of one reader's text for a document, the row reads the greatest of their summaries, whichever row it is")
    func liveWritesAndSeveralRowsOfOneReadersText() async throws {
        try await withChronTempDir { dir in
            let built = try await appIndex(in: dir)
            let store = dir.appendingPathComponent("app-data/app.db")
            // The second reader's three summaries of d4, the greatest written between the others, and of d2 a
            // note alone beside a summary.
            try HostServedIndex.writeStore(at: store, rows: Self.storeRows + [
                HostStoreRow(user: "reader-b", volumeId: Self.volumeId, documentId: "d4", summary: "Alpha summary.", note: nil),
                HostStoreRow(user: "reader-b", volumeId: Self.volumeId, documentId: "d4", summary: "Gamma summary.", note: nil),
                HostStoreRow(user: "reader-b", volumeId: Self.volumeId, documentId: "d4", summary: "Beta summary.", note: nil),
                HostStoreRow(user: "reader-b", volumeId: Self.volumeId, documentId: "d2", summary: nil, note: "A note."),
                HostStoreRow(user: "reader-b", volumeId: Self.volumeId, documentId: "d2", summary: "Delta summary.", note: nil),
            ])
            let served = try HostServedIndex.servedCopy(of: built.database, volumes: built.volumes, in: dir, userStore: store)
            let reader = SearchUserSource.attachedStore(userId: "reader-a")
            let before = try await served.documentsInDateRange(Self.year1969, scopeVolumeIds: nil, ascending: true, limit: 100,
                                                               userSource: reader)
            #expect(before.map(\.summary) == ["", "The first memo, summarised.", nil, nil])

            // The host writes the first reader's summary of d2, which held a note alone, into its row through
            // its own connection, after the store was read; the next call has it.
            try HostServedIndex.setSummary(at: store, user: "reader-a", volumeId: Self.volumeId, documentId: "d2",
                                           summary: "Now summarised.")
            let after = try await served.documentsInDateRange(Self.year1969, scopeVolumeIds: nil, ascending: true, limit: 100,
                                                              userSource: reader)
            #expect(after.map(\.summary) == ["", "The first memo, summarised.", "Now summarised.", nil])

            let other = try await served.documentsInDateRange(Self.year1969, scopeVolumeIds: nil, ascending: true, limit: 100,
                                                              userSource: .attachedStore(userId: "reader-b"))
            #expect(other.map(\.summary) == ["Gamma summary.", nil, "Delta summary.", "The other reader's summary of the meeting."])
        }
    }

    @Test("A store's rows are read once a statement, not once a row: user_search is scanned once, uncorrelated, and the index's rows by every step the statement from the index takes")
    func aStoresRowsAreReadOnceAStatement() async throws {
        try await withChronTempDir { dir in
            let built = try await appIndex(in: dir)
            let store = dir.appendingPathComponent("app-data/app.db")
            try HostServedIndex.writeStore(at: store, rows: Self.storeRows)
            let served = try HostServedIndex.servedCopy(of: built.database, volumes: built.volumes, in: dir, userStore: store)
            // FTS5 indexes none of user_search's unindexed columns, so a lookup of one row's summary scans every
            // reader's rows: once a row would be the rows times the store, here it is once.
            for shape in [RangeLoad(range: Self.year1969, scope: nil, ascending: true, limit: 5000),
                          RangeLoad(range: DateRange(earliest: "1900-01-01", latest: nil), scope: [Self.volumeId],
                                ascending: false, limit: 5000)] {
                let plan = try await served.documentsInDateRangePlanForTesting(
                    shape.range, scopeVolumeIds: shape.scope, ascending: shape.ascending, limit: shape.limit,
                    userSource: .attachedStore(userId: "reader-a"))
                let index = try await served.documentsInDateRangePlanForTesting(
                    shape.range, scopeVolumeIds: shape.scope, ascending: shape.ascending, limit: shape.limit,
                    userSource: .index)
                #expect(!plan.contains("CORRELATED"), "\(shape): \(plan)")
                #expect(plan.components(separatedBy: "SCAN us VIRTUAL TABLE").count == 2, "\(shape): \(plan)")
                // The one scan is the materialised summaries' body, read before the index's rows; a scan joined
                // to each row (`LEFT-JOIN` on the scan's step) would read the store once a row.
                #expect(plan.contains("MATERIALIZE summaries | SCAN us VIRTUAL TABLE"), "\(shape): \(plan)")
                #expect(!plan.components(separatedBy: " | ").contains { $0.hasPrefix("SCAN us") && $0.contains("LEFT-JOIN") },
                        "\(shape): \(plan)")
                // From the index, the default, the statement reads no store; the store's statement takes each
                // of its steps, and its others read the reader's summaries alone.
                #expect(!index.contains("VIRTUAL TABLE") && !index.contains("CORRELATED"), "\(shape): \(index)")
                let indexSteps = index.components(separatedBy: " | ")
                let planSteps = plan.components(separatedBy: " | ")
                for step in indexSteps {
                    #expect(planSteps.contains(step), "\(shape): \(step) is not a step of \(plan)")
                }
                for step in planSteps where !indexSteps.contains(step) {
                    #expect(step.contains("summaries") || step.contains(" us ") || step.contains("GROUP BY"),
                            "\(shape): \(step)")
                }
                #expect(index.contains("dd USING INDEX") && index.contains("dc USING"), "\(shape): \(index)")
            }
        }
    }

    @Test("Asked for a reader's summaries with no store attached, the rows are refused, not read from the index")
    func withNoStoreAReadersRowsAreRefused() async throws {
        try await withChronTempDir { dir in
            let built = try await appIndex(in: dir)
            // The app's own index, whose summary_text holds d1's: it is not read in the reader's place.
            await #expect(throws: IndexingError.self) {
                _ = try await built.pipeline.documentsInDateRange(Self.year1969, scopeVolumeIds: nil, ascending: true,
                                                                  limit: 100, userSource: .attachedStore(userId: "reader-a"))
            }
            let served = try HostServedIndex.servedCopy(of: built.database, volumes: built.volumes, in: dir)
            await #expect(throws: IndexingError.self) {
                _ = try await served.documentsInDateRange(Self.year1969, scopeVolumeIds: nil, ascending: true,
                                                          limit: 100, userSource: .attachedStore(userId: "reader-a"))
            }
        }
    }

    // MARK: From the index, the statement it was

    /// The loads the pin reads: the app's own, 1969 oldest first at its cap of 5,000, then a scope, an end
    /// left open, both ends open with two volumes, and an empty scope, which reads as none.
    private static let pinShapes = [
        RangeLoad(range: year1969, scope: nil, ascending: true, limit: 5000),
        RangeLoad(range: DateRange(earliest: "1900-01-01", latest: "2000-12-31"), scope: [volumeId], ascending: false, limit: 2),
        RangeLoad(range: DateRange(earliest: nil, latest: "1969-02-15"), scope: nil, ascending: true, limit: 100),
        RangeLoad(range: DateRange(earliest: "1969-03-04", latest: nil), scope: nil, ascending: false, limit: 100),
        RangeLoad(range: DateRange(earliest: nil, latest: nil), scope: [laterVolumeId, volumeId], ascending: true, limit: 3),
        RangeLoad(range: year1969, scope: [], ascending: false, limit: 5000),
    ]

    @Test("From the index, the default, every load runs the pinned statement, by its text and binds, and passing the index runs the same")
    func fromTheIndexEveryLoadRunsItsStatement() async throws {
        try await withChronTempDir { dir in
            let built = try await appIndex(in: dir)
            let trace = StatementTraceForTesting()
            await built.pipeline.setStatementTraceForTesting(trace)
            for shape in Self.pinShapes {
                _ = try await built.pipeline.documentsInDateRange(shape.range, scopeVolumeIds: shape.scope,
                                                                  ascending: shape.ascending, limit: shape.limit)
            }
            await built.pipeline.setStatementTraceForTesting(nil)
            let statements = trace.statements
            let text = statements.joined(separator: "\n")
            let digest = SHA256.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined()
            // Taken at `v2` 21c77370, the tree before #1927, by running these loads with the function as it was
            // there: so it says the index's statements are the text and binds they were. Taken again for row L178 (the
            // owner's answer 856): the documents of one day go by volume and number, and the four loads with no volumes name
            // the dates' index. With those two put back the record is the old pin's, 1f41296f…, byte for byte.
            let pinned = (count: 6, sha256: "592822ed09a3599f4310efe9dc852c381264ad6f6e74a8486e18af4494bb5f56")
            if statements.count != pinned.count || digest != pinned.sha256 {
                let record = FileManager.default.temporaryDirectory
                    .appendingPathComponent("ChronologyStatementText-\(digest.prefix(12)).txt")
                try? Data(text.utf8).write(to: record)
                Issue.record("""
                    \(statements.count) statements, SHA-256 \(digest), where the pin is \(pinned.count) and \(pinned.sha256). \
                    They are written to \(record.path), to compare with the same file from the tree the pin was taken at.
                    """)
            }
            #expect(statements.allSatisfy { $0.hasPrefix("SELECT dd.volume_id, dd.document_id, dc.header, dc.dateline, dc.summary_text,") })

            let explicit = StatementTraceForTesting()
            await built.pipeline.setStatementTraceForTesting(explicit)
            for shape in Self.pinShapes {
                _ = try await built.pipeline.documentsInDateRange(shape.range, scopeVolumeIds: shape.scope,
                                                                  ascending: shape.ascending, limit: shape.limit,
                                                                  userSource: .index)
            }
            await built.pipeline.setStatementTraceForTesting(nil)
            #expect(explicit.statements == statements)
        }
    }
}

// MARK: - ChronologyAggregationTests

/// Verifies the in-memory partitioning (wide-span separation) and chart aggregation that
/// back the Chronology distribution chart and "Spans more than a year" section.
@Suite("ChronologyAggregationTests")
struct ChronologyAggregationTests {

    private func row(_ vol: String, _ doc: String, iso: String, isoMax: String? = nil, editorial: Bool = false) -> ChronologyRow {
        ChronologyRow(
            volumeId: vol, documentId: doc, header: "Header", dateline: nil, summary: nil,
            dateISO: iso, dateISOMax: isoMax ?? iso,
            precision: .day, certainty: .exact,
            isEditorialNote: editorial, isFrontMatter: false, documentNumber: nil
        )
    }

    @Test("spanDays and partition separate multi-year documents from day-placeable ones")
    func partitionBySpan() {
        let exact = row("v1", "d1", iso: "1962-09-10")                       // span 0
        let yearOnly = row("v1", "d2", iso: "1962-01-01", isoMax: "1962-12-31") // span 364
        let editorial = row("v2", "d3", iso: "1952-01-11", isoMax: "1975-05-12") // ~23 years

        #expect(exact.spanDays == 0)
        #expect(yearOnly.spanDays <= ChronologyViewModel.maxSpanDaysForPlacement)
        #expect(editorial.spanDays > ChronologyViewModel.maxSpanDaysForPlacement)

        let parts = ChronologyViewModel.partition([exact, yearOnly, editorial])
        #expect(parts.placed.map(\.id) == ["v1/d1", "v1/d2"])
        #expect(parts.spanning.map(\.id) == ["v2/d3"], "The multi-year editorial note is separated out")
    }

    /// A document's span is the days between its two dates as the calendar has them, in whatever zone the device is
    /// (L148). Measured in the device's own zone, a span from summer or war time into standard time lost the hour the
    /// clocks went back, and a day with it: November 11, 1944 to November 13, 1945, 367 days, read as 366 and was placed,
    /// where SQLite's `julianday`, which the capped chart's count uses, set it apart. So the gap shows only on a device
    /// whose zone moved its clocks between the two dates, as this Mac's does; in UTC the two rules already agreed.
    @Test("A span counts whole days in every zone: 367 days across a change of the clocks stays 367")
    func spanDaysIgnoresTheDevicesZone() {
        #expect(ChronologyRow.spanDays(dateISO: "1944-11-11", dateISOMax: "1945-11-13") == 367)
        #expect(ChronologyRow.spanDays(dateISO: "1944-12-16", dateISOMax: "1945-12-18") == 367)
        #expect(ChronologyRow.spanDays(dateISO: "1962-07-01", dateISOMax: "1962-12-01") == 153)
        #expect(ChronologyRow.spanDays(dateISO: "1962-12-01", dateISOMax: "1963-07-01") == 212)
    }

    @Test("makeChart buckets by volume and folds the long tail into Other")
    func chartAggregationFoldsTail() {
        let g = ChronologyDateGroup(
            bucketKey: "1962-10-22", granularity: .day, sortDate: .now, displayLabel: "Oct 22, 1962",
            rows: [
                row("vA", "1", iso: "1962-10-22"), row("vA", "2", iso: "1962-10-22"),
                row("vB", "3", iso: "1962-10-22"),
                row("vC", "4", iso: "1962-10-22")
            ],
            volumeCount: 3, subseriesCount: 1, editorialNoteCount: 0
        )

        // maxSeries 2 → top volume (vA) + Other (vB + vC).
        let folded = ChronologyViewModel.makeChart(from: [g], maxSeries: 2)
        #expect(folded.series.map(\.key) == ["vA", chronologyOtherSeriesKey])
        #expect(folded.series.map(\.total) == [2, 2])
        let seg = Dictionary(uniqueKeysWithValues: folded.buckets[0].segments.map { ($0.seriesKey, $0.count) })
        #expect(seg["vA"] == 2)
        #expect(seg[chronologyOtherSeriesKey] == 2)

        // Within budget → every volume is its own series, no Other.
        let full = ChronologyViewModel.makeChart(from: [g], maxSeries: 8)
        #expect(Set(full.series.map(\.key)) == ["vA", "vB", "vC"])
        #expect(!full.series.contains { $0.key == chronologyOtherSeriesKey })
    }

    @Test("splitOverflow separates boundary-straddling uncertain documents from contained ones")
    func overflowSplit() {
        let yearOnly = row("v1", "d1", iso: "1962-01-01", isoMax: "1962-12-31") // encloses a summer range
        let contained = row("v1", "d2", iso: "1962-07-15")                       // squarely inside
        let split = ChronologyViewModel.splitOverflow(
            [yearOnly, contained], startISO: "1962-06-01", endISO: "1962-08-31")
        #expect(split.inRange.map(\.id) == ["v1/d2"])
        #expect(split.overflow.map(\.id) == ["v1/d1"])
    }

    @Test("overflowDirection flags leading, trailing, enclosing, and contained intervals")
    func overflowDirections() {
        let s = ChronOverflowFixtures.startISO, e = ChronOverflowFixtures.endISO
        let leading = ChronOverflowFixtures.leading
        let trailing = ChronOverflowFixtures.trailing
        let both = ChronOverflowFixtures.both
        let inside = ChronOverflowFixtures.inside

        let l = ChronologyViewModel.overflowDirection(leading, startISO: s, endISO: e)
        #expect(l.leading && !l.trailing)
        let t = ChronologyViewModel.overflowDirection(trailing, startISO: s, endISO: e)
        #expect(!t.leading && t.trailing)
        let b = ChronologyViewModel.overflowDirection(both, startISO: s, endISO: e)
        #expect(b.leading && b.trailing)
        let c = ChronologyViewModel.overflowDirection(inside, startISO: s, endISO: e)
        #expect(!c.leading && !c.trailing)
    }

    @Test("magnifierBreakdown re-buckets a group one granularity finer")
    func magnifierFinerBreakdown() {
        let yearGroup = ChronologyDateGroup(
            bucketKey: "1965", granularity: .year, sortDate: .now, displayLabel: "1965",
            rows: [row("v", "1", iso: "1965-02-10"), row("v", "2", iso: "1965-02-20"), row("v", "3", iso: "1965-08-05")],
            volumeCount: 1, subseriesCount: 1, editorialNoteCount: 0)
        let months = ChronologyViewModel.magnifierBreakdown(for: yearGroup)
        #expect(months.map(\.count) == [2, 1])                 // Feb (2) before Aug (1), ascending key
        #expect(months.allSatisfy { $0.seriesKey == nil })

        let monthGroup = ChronologyDateGroup(
            bucketKey: "1965-03", granularity: .month, sortDate: .now, displayLabel: "March 1965",
            rows: [row("v", "1", iso: "1965-03-04"), row("v", "2", iso: "1965-03-04"), row("v", "3", iso: "1965-03-19")],
            volumeCount: 1, subseriesCount: 1, editorialNoteCount: 0)
        let days = ChronologyViewModel.magnifierBreakdown(for: monthGroup)
        #expect(days.map(\.label) == ["4", "19"])
        #expect(days.map(\.count) == [2, 1])

        let dayGroup = ChronologyDateGroup(
            bucketKey: "1965-03-04", granularity: .day, sortDate: .now, displayLabel: "March 4, 1965",
            rows: [row("vA", "1", iso: "1965-03-04"), row("vA", "2", iso: "1965-03-04"), row("vB", "3", iso: "1965-03-04")],
            volumeCount: 2, subseriesCount: 1, editorialNoteCount: 0)
        let volumes = ChronologyViewModel.magnifierBreakdown(for: dayGroup)
        #expect(volumes.map(\.label) == ["vA", "vB"])          // per-volume, by count desc
        #expect(volumes.map(\.count) == [2, 1])
        #expect(volumes.map(\.seriesKey) == ["vA", "vB"])
    }

    @Test("magnifierBarsByBucket builds finer breakdowns from aggregate counts (capped chart)")
    func aggregateMagnifierBars() {
        // Year chart buckets → month bars (volumes summed, chronological key, no series key).
        let monthCounts: [(bucketKey: String, volumeId: String, count: Int)] = [
            ("1972-01", "vA", 3), ("1972-01", "vB", 2), ("1972-03", "vA", 5), ("1973-06", "vA", 4)
        ]
        let byYear = ChronologyViewModel.magnifierBarsByBucket(
            counts: monthCounts, parentPrefix: 4, volumeBreakdown: false)
        #expect(byYear["1972"]?.map(\.count) == [5, 5])        // Jan (3+2) then Mar, ascending key
        #expect(byYear["1972"]?.allSatisfy { $0.seriesKey == nil } == true)
        #expect(byYear["1973"]?.map(\.count) == [4])

        // Day chart bucket → per-volume bars (count desc, carrying the volume series key).
        let dayCounts: [(bucketKey: String, volumeId: String, count: Int)] = [
            ("1972-03-04", "vA", 2), ("1972-03-04", "vB", 5), ("1972-03-05", "vA", 1)
        ]
        let byDay = ChronologyViewModel.magnifierBarsByBucket(
            counts: dayCounts, parentPrefix: 10, volumeBreakdown: true)
        #expect(byDay["1972-03-04"]?.map(\.label) == ["vB", "vA"])
        #expect(byDay["1972-03-04"]?.map(\.count) == [5, 2])
        #expect(byDay["1972-03-04"]?.map(\.seriesKey) == ["vB", "vA"])
    }
}

// MARK: - ChronologyOverflowChipTests

/// #1387: the "extend beyond this range" chip's breakdown must be a split of its headline.
///
/// Before the fix the view counted "before" and "after" separately, so a row that encloses the
/// whole range (a year-only date around a season) was counted on both sides, and the iOS manual's
/// capture read "26 documents extend beyond this range (26 before · 24 after)". These tests drive
/// `ChronologyViewModel.overflowCounts` and the copy on `ChronologyOverflowCounts`, which the
/// view draws; `headlineStatesTheListedRows` runs whole loads through `splitOverflow` first, and
/// the last test pins that the view draws what they check. None depends on the idiom — the chip is
/// shared SwiftUI — so they fail on any destination when the rule regresses. Every count is
/// written in a pinned `en_US`, so the expected "12,067" does not depend on the host's region.
@Suite("ChronologyOverflowChipTests")
struct ChronologyOverflowChipTests {

    private typealias F = ChronOverflowFixtures

    /// The locale every expected count below is written in.
    fileprivate static let enUS = Locale(identifier: "en_US")

    private func counts(_ rows: [ChronologyRow]) -> ChronologyOverflowCounts {
        ChronologyViewModel.overflowCounts(rows, startISO: F.startISO, endISO: F.endISO, locale: Self.enUS)
    }

    private func counts(_ before: Int, _ after: Int, _ both: Int) -> ChronologyOverflowCounts {
        ChronologyOverflowCounts(beginsBeforeOnly: before, endsAfterOnly: after, spansWholeRange: both,
                                 locale: Self.enUS)
    }

    @Test("Each overflow row is counted once: one begins before, one ends after, one reaches past both ends")
    func threeFixturesCountOnceEach() {
        let c = counts([F.leading, F.trailing, F.both])
        #expect(c.beginsBeforeOnly == 1)
        #expect(c.endsAfterOnly == 1)
        #expect(c.spansWholeRange == 1)
        #expect(c.total == 3, "the three parts add up to the three rows")
    }

    @Test("A row inside the range adds to no part")
    func insideRowAddsNothing() {
        // Mixed with one leading and one enclosing row, so a mutation that files the inside row
        // under ANY of the three parts changes the result.
        let c = counts([F.leading, F.inside, F.both])
        #expect(c == counts(1, 0, 1))
        #expect(c.total == 2)
    }

    @Test("The captured shape — 2 begin before, 24 enclose — reads as 26 split into 2 and 24")
    func capturedShapeAddsUp() {
        // The iOS manual's Chronology capture as build 47 took it (`Docs/screenshots/ipad/chronology.png`
        // before its retake, Sep 1 – Nov 30, 1962) printed "26 documents extend beyond this range (26
        // before · 24 after)".
        let leadingOnly = (0..<2).map { F.row("l\($0)", iso: "1962-05-20", isoMax: "1962-07-10") }
        let enclosing = (0..<24).map { F.row("e\($0)", iso: "1962-01-01", isoMax: "1962-12-31") }
        let c = counts(leadingOnly + enclosing)
        #expect(c == counts(2, 0, 24))
        #expect(c.chipTitle == "26 documents extend beyond this range")
        #expect(c.chipBreakdown == "(2 begin before · 24 reach past both ends)")
        #expect(c.chipAccessibilityLabel
                == "26 documents have dates that extend beyond this range: 2 begin before, 24 reach past both ends. Toggle to show them.")
    }

    @Test("The headline states the rows the section lists, over whole loads", arguments: ChronologyOverflowLoad.all)
    func headlineStatesTheListedRows(_ load: ChronologyOverflowLoad) {
        // As `reload()` does: set the wide-span rows aside, then split the rest at the range. The
        // chip counts exactly what `splitOverflow` hands it, so its parts must add up to that list.
        let placed = ChronologyViewModel.partition(load.rows).placed
        let overflow = ChronologyViewModel.splitOverflow(
            placed, startISO: load.startISO, endISO: load.endISO).overflow
        let c = ChronologyViewModel.overflowCounts(
            overflow, startISO: load.startISO, endISO: load.endISO, locale: Self.enUS)

        #expect(overflow.count == load.parts.reduce(0, +),
                "splitOverflow listed \(overflow.count) rows where the load has \(load.parts.reduce(0, +))")
        #expect(c.total == overflow.count,
                "the parts add up to \(c.total), but the section lists \(overflow.count) rows")
        #expect(c.chipTitle == "\(overflow.count) documents extend beyond this range")
        #expect([c.beginsBeforeOnly, c.endsAfterOnly, c.spansWholeRange] == load.parts)
        #expect(c.chipBreakdown == load.breakdown)
    }

    @Test("A part of one is singular")
    func singularParts() {
        let c = counts(1, 1, 1)
        #expect(c.chipBreakdown == "(1 begins before · 1 ends after · 1 reaches past both ends)")
        #expect(c.chipTitle == "3 documents extend beyond this range")
    }

    @Test("Plural parts and the total are grouped, in the locale the counts carry")
    func pluralPartsAreGrouped() {
        let c = counts(2, 3, 12_067)
        #expect(c.chipBreakdown == "(2 begin before · 3 end after · 12,067 reach past both ends)")
        #expect(c.chipTitle == "12,072 documents extend beyond this range")
        #expect(c.chipAccessibilityLabel
                == "12,072 documents have dates that extend beyond this range: 2 begin before, 3 end after, 12,067 reach past both ends. Toggle to show them.")

        // The locale is the one the counts carry, not the host's: German groups with a period.
        let german = ChronologyOverflowCounts(beginsBeforeOnly: 2, endsAfterOnly: 3, spansWholeRange: 12_067,
                                              locale: Locale(identifier: "de_DE"))
        #expect(german.chipTitle == "12.072 documents extend beyond this range")
        #expect(german.chipBreakdown == "(2 begin before · 3 end after · 12.067 reach past both ends)")
    }

    @Test("A part that is zero is left out, each on its own")
    func zeroPartsAreLeftOut() {
        #expect(counts(0, 3, 4).chipBreakdown == "(3 end after · 4 reach past both ends)")
        #expect(counts(5, 0, 6).chipBreakdown == "(5 begin before · 6 reach past both ends)")
        #expect(counts(2, 3, 0).chipBreakdown == "(2 begin before · 3 end after)")
        #expect(counts(0, 0, 0).chipBreakdown == "")
    }

    @Test("One document reads in the singular, on screen and to VoiceOver")
    func oneDocumentIsSingular() {
        let c = counts([F.both])
        #expect(c == counts(0, 0, 1))
        #expect(c.chipTitle == "1 document extends beyond this range")
        #expect(c.chipBreakdown == "(1 reaches past both ends)")
        #expect(c.chipAccessibilityLabel
                == "1 document has dates that extend beyond this range: 1 reaches past both ends. Toggle to show it.")
    }

    @Test("Counts with the same parts are equal, whatever locale each is written in")
    func equalityIgnoresTheLocale() {
        // The locale decides how a count is written, not what was counted. The view's counts carry
        // the reader's `.autoupdatingCurrent`, which is unequal to every pinned locale — `en_US`
        // included — so an `==` that compared it made the same split unequal to itself.
        let german = ChronologyOverflowCounts(beginsBeforeOnly: 2, endsAfterOnly: 3, spansWholeRange: 4,
                                              locale: Locale(identifier: "de_DE"))
        #expect(counts(2, 3, 4) == german)
        let readers = ChronologyViewModel.overflowCounts(
            [F.leading, F.trailing, F.both], startISO: F.startISO, endISO: F.endISO)
        #expect(readers == counts(1, 1, 1))
    }

    /// One pair per part, differing in that part alone, so an `==` that skipped any one part is
    /// caught by that part's case; and one pair that moves a row between parts with the total
    /// unchanged, so an `==` that compared totals is caught too.
    @Test("Counts that differ in their parts are unequal", arguments: zip(
        [[2, 3, 4], [2, 3, 4], [2, 3, 4], [2, 3, 4]],
        [[5, 3, 4], [2, 5, 4], [2, 3, 5], [3, 2, 4]]))
    func differingPartsAreUnequal(_ lhs: [Int], _ rhs: [Int]) {
        #expect(counts(lhs[0], lhs[1], lhs[2]) != counts(rhs[0], rhs[1], rhs[2]))
    }

    #if !SWIFT_PACKAGE // `ChronologyView`'s code, read from the app's folder: these pin what the app's view draws
    // MARK: The view draws these, and counts nowhere else

    /// `ChronologyView.swift`, read from the repository.
    fileprivate static func viewSource() throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Chronology/ChronologyView.swift")
        return try String(contentsOf: url, encoding: .utf8)
    }

    /// The body of the declaration that starts with `header`, from its first `{` to the `}` that
    /// balances it — the function's own text, never a window that runs into the next one.
    fileprivate static func body(of header: String, in source: String) -> String? {
        guard let start = source.range(of: header),
              let open = source[start.upperBound...].firstIndex(of: "{") else { return nil }
        var depth = 0
        var cursor = open
        while cursor < source.endIndex {
            if source[cursor] == "{" { depth += 1 }
            if source[cursor] == "}" {
                depth -= 1
                if depth == 0 { return String(source[start.lowerBound...cursor]) }
            }
            cursor = source.index(after: cursor)
        }
        return nil
    }

    /// Occurrences of `pattern` (a regular expression) in `text`.
    fileprivate static func matches(_ pattern: String, in text: String) throws -> Int {
        try NSRegularExpression(pattern: pattern).numberOfMatches(
            in: text, range: NSRange(text.startIndex..., in: text))
    }

    @Test("The chip draws the shared counts' sentences, and the view counts directions nowhere else")
    func chipDrawsTheSharedCounts() throws {
        let source = try Self.viewSource()
        let chip = try #require(Self.body(of: "private func overflowChip(", in: source),
                                "ChronologyView.overflowChip not found — the scan would read nothing")
        let label = try #require(Self.body(of: "private func overflowDirectionLabel(", in: source),
                                 "ChronologyView.overflowDirectionLabel not found")

        // Counted once, over the rows the section lists, against the range that loaded them.
        #expect(try Self.matches(#"let counts = ChronologyViewModel\.overflowCounts\(\s*displayedOverflowRows,\s*startISO: vm\.loadedStartISO,\s*endISO: vm\.loadedEndISO\s*\)"#, in: chip) == 1,
                "overflowChip must count through ChronologyViewModel.overflowCounts over displayedOverflowRows")
        #expect(try Self.matches(#"Text\(\s*verbatim:\s*counts\.chipTitle\s*\)"#, in: chip) == 1,
                "overflowChip must draw counts.chipTitle")
        #expect(try Self.matches(#"Text\(\s*verbatim:\s*counts\.chipBreakdown\s*\)"#, in: chip) == 1,
                "overflowChip must draw counts.chipBreakdown")
        #expect(try Self.matches(#"\.accessibilityLabel\(\s*Text\(\s*verbatim:\s*counts\.chipAccessibilityLabel\s*\)\s*\)"#, in: chip) == 1,
                "overflowChip must hand counts.chipAccessibilityLabel to VoiceOver")
        #expect(!chip.contains("displayedOverflowRows.count"),
                "the headline's number must be the parts' total, not a second count")

        // A second counter anywhere in the view is how the double count shipped: every direction
        // test left in the file belongs to the per-row label.
        let callsInFile = try Self.matches(#"ChronologyViewModel\.overflowDirection\("#, in: source)
        let callsInLabel = try Self.matches(#"ChronologyViewModel\.overflowDirection\("#, in: label)
        #expect(callsInLabel == 1, "the row label must still read the direction rule")
        #expect(callsInFile == callsInLabel,
                "ChronologyView calls overflowDirection \(callsInFile - callsInLabel) time(s) outside overflowDirectionLabel")
    }
    #endif
}

// MARK: - ChronologySpanningChipTests

/// #1387's review: the spanning chip drawn directly above the overflow chip counts the way its
/// neighbour now does — singular at one and grouped — where it printed "1 editorial notes" and
/// "12067" through a `%lld`. #1422 then changed its words: it counts documents, because 36 of the
/// 7,137 wide-span rows in a 553-volume index are not editorial notes, and it says they "span more
/// than a year", the rule that sorts a row there, because a row loaded by an overlap query need not
/// span "this whole period". These drive `ChronologyViewModel.spanningChipTitle`,
/// `spanningChipAccessibilityLabel` and `spanningSectionHeader`; the scan tests pin that the view
/// draws them.
@Suite("ChronologySpanningChipTests")
struct ChronologySpanningChipTests {

    private typealias Scan = ChronologyOverflowChipTests

    /// The locale every expected count below is written in.
    private static let enUS = ChronologyOverflowChipTests.enUS

    @Test("One document reads in the singular, on screen and to VoiceOver")
    func oneDocumentIsSingular() {
        #expect(ChronologyViewModel.spanningChipTitle(1, locale: Self.enUS)
                == "1 document spans more than a year")
        #expect(ChronologyViewModel.spanningChipAccessibilityLabel(1, locale: Self.enUS)
                == "1 document spans more than a year. Toggle to show it.")
    }

    @Test("Several documents read in the plural, grouped in the locale passed")
    func manyDocumentsAreGrouped() {
        // 714 is the iOS manual's capture; 12,067 is past the first thousands separator.
        #expect(ChronologyViewModel.spanningChipTitle(714, locale: Self.enUS)
                == "714 documents span more than a year")
        #expect(ChronologyViewModel.spanningChipTitle(12_067, locale: Self.enUS)
                == "12,067 documents span more than a year")
        #expect(ChronologyViewModel.spanningChipAccessibilityLabel(12_067, locale: Self.enUS)
                == "12,067 documents span more than a year. Toggle to show them.")
        #expect(ChronologyViewModel.spanningChipTitle(12_067, locale: Locale(identifier: "de_DE"))
                == "12.067 documents span more than a year")
    }

    /// #1422's two false claims, checked over every form the chip and its section can show, so a
    /// later rewording that brings either back fails here rather than on a reader's screen.
    @Test("No form calls every row an editorial note or says it spans the whole period")
    func noFormRepeatsTheOldClaims() {
        let forms = [1, 2, 714, 12_067].flatMap { n in
            [ChronologyViewModel.spanningChipTitle(n, locale: Self.enUS),
             ChronologyViewModel.spanningChipAccessibilityLabel(n, locale: Self.enUS)]
        } + [ChronologyViewModel.spanningSectionHeader]
        for form in forms {
            #expect(!form.localizedCaseInsensitiveContains("editorial"),
                    Comment(rawValue: "\"\(form)\" counts every wide-span row as an editorial note"))
            #expect(!form.localizedCaseInsensitiveContains("period"),
                    Comment(rawValue: "\"\(form)\" claims a span the overlap query does not promise"))
        }
    }

    @Test("The section the chip opens is headed in the chip's words")
    func sectionHeaderNamesTheRule() {
        #expect(ChronologyViewModel.spanningSectionHeader == "Spans more than a year")
    }

    /// "More than a year" has to be true of every row the chip counts, leap years included. A
    /// row is counted when `partition` sends it to `spanning`; a whole leap year (bounds 365 days
    /// apart) must stay on the timeline, and the narrowest counted row (bounds 367 days apart)
    /// covers 368 calendar days, more than any year.
    @Test("Every row the chip counts spans more than any calendar year")
    func countedRowsSpanMoreThanAYear() {
        func row(_ doc: String, _ iso: String, _ isoMax: String) -> ChronologyRow {
            ChronologyRow(volumeId: "v", documentId: doc, header: "Header", dateline: nil,
                          summary: nil, dateISO: iso, dateISOMax: isoMax, precision: .day,
                          certainty: .exact, isEditorialNote: false, isFrontMatter: false,
                          documentNumber: nil)
        }
        let leapYear = row("leap", "1952-01-01", "1952-12-31")
        let narrowestCounted = row("narrow", "1950-01-01", "1951-01-03")
        #expect(leapYear.spanDays == 365)
        #expect(narrowestCounted.spanDays == ChronologyViewModel.maxSpanDaysForPlacement + 1,
                "the fixture must sit one day past the rule, or it does not test the narrowest row")

        let parts = ChronologyViewModel.partition([leapYear, narrowestCounted])
        #expect(parts.placed.map(\.documentId) == ["leap"], "a whole leap year is not more than a year")
        #expect(parts.spanning.map(\.documentId) == ["narrow"])
    }

    #if !SWIFT_PACKAGE // `ChronologyView`'s code, read from the app's folder: these pin what the app's view draws
    @Test("The spanning chip draws those sentences and formats no count of its own")
    func chipDrawsTheSharedSentences() throws {
        let source = try Scan.viewSource()
        let chip = try #require(Scan.body(of: "private func spanningChip(", in: source),
                                "ChronologyView.spanningChip not found — the scan would read nothing")

        #expect(try Scan.matches(#"Text\(\s*verbatim:\s*ChronologyViewModel\.spanningChipTitle\(\s*displayedSpanningRows\.count\s*\)\s*\)"#, in: chip) == 1,
                "spanningChip must draw ChronologyViewModel.spanningChipTitle over displayedSpanningRows")
        #expect(try Scan.matches(#"\.accessibilityLabel\(\s*Text\(\s*verbatim:\s*ChronologyViewModel\.spanningChipAccessibilityLabel\(\s*displayedSpanningRows\.count\s*\)\s*\)\s*\)"#, in: chip) == 1,
                "spanningChip must hand ChronologyViewModel.spanningChipAccessibilityLabel to VoiceOver")
        #expect(try Scan.matches(#"String\(\s*format:"#, in: chip) == 0,
                "spanningChip must not format a count of its own")
    }

    @Test("The spanning section draws the shared header and declares none of its own")
    func sectionDrawsTheSharedHeader() throws {
        let source = try Scan.viewSource()
        let section = try #require(Scan.body(of: "private var spanningSection:", in: source),
                                   "ChronologyView.spanningSection not found — the scan would read nothing")

        #expect(try Scan.matches(#"Text\(\s*verbatim:\s*ChronologyViewModel\.spanningSectionHeader\s*\)"#, in: section) == 1,
                "spanningSection must head itself with ChronologyViewModel.spanningSectionHeader")
        #expect(try Scan.matches(#"chronology\.spanning\.header"#, in: source) == 0,
                "ChronologyView declares the header key again, so the two can drift apart")
    }
    #endif
}

// MARK: - Volume Label Distillation

@Suite("ChronologyVolumeLabelTests")
struct ChronologyVolumeLabelTests {

    private func label(_ vid: String, _ sub: String, _ title: String) -> String {
        ChronologyViewModel.distilledVolumeLabel(volumeId: vid, subseries: sub, title: title)
    }

    @Test("Modern volume distills to topic + period/volume tag")
    func modernTopicTag() {
        #expect(label("frus1969-76v20", "1969-76",
                      "Foreign Relations of the United States, 1969–1976, Volume XX, Southeast Asia, 1969–1972")
                == "Southeast Asia · 1969-76 v20")
        #expect(label("frus1981-88v06", "1981-88",
                      "Foreign Relations of the United States, 1981–1988, Volume VI, Soviet Union, October 1986–January 1989")
                == "Soviet Union · 1981-88 v6")
    }

    @Test("Topic before the volume number is still extracted, with Part")
    func topicBeforeVolumeAndPart() {
        #expect(label("frus1945v06", "1945",
                      "Foreign Relations of the United States, Diplomatic Papers, 1945, The British Commonwealth, The Far East, Volume VI")
                == "The British Commonwealth, The Far East · 1945 v6")
        #expect(label("frus1952-54v02p1", "1952-54",
                      "Foreign Relations of the United States, 1952–1954, National Security Affairs, Volume II, Part 1")
                == "National Security Affairs · 1952-54 v2 pt.1")
    }

    @Test("Early annual volumes with no topic reduce to the period/part tag")
    func earlyAnnualNoTopic() {
        #expect(label("frus1864p1", "1864",
                      "Papers Relating to Foreign Affairs, Accompanying the Annual Message of the President to the Second Session Thirty-eighth Congress, Part I")
                == "1864 pt.1")
        #expect(label("frus1870", "1870",
                      "Papers Relating to the Foreign Relations of the United States, Transmitted to Congress with the Annual Message of the President, December 5, 1870")
                == "1870")
        #expect(label("frus1861", "1861",
                      "Message of the President of the United States to the Two Houses of Congress, at the Commencement of the Second Session of the Thirty-seventh Congress")
                == "1861")
    }

    @Test("Same topic in different subseries stays distinct via the tag")
    func distinctAcrossSubseries() {
        let a = label("frus1969-76v01", "1969-76",
                      "Foreign Relations of the United States, 1969–1976, Volume I, Foundations of Foreign Policy, 1969–1972")
        let b = label("frus1977-80v01", "1977-80",
                      "Foreign Relations of the United States, 1977–1980, Volume I, Foundations of Foreign Policy")
        #expect(a == "Foundations of Foreign Policy · 1969-76 v1")
        #expect(b == "Foundations of Foreign Policy · 1977-80 v1")
        #expect(a != b)
    }

    /// The real Appendix I volume. This fixture used to pair that title with `frus1894p1`, an id
    /// the manifest does not have, and pin "· 1894 pt.1" — the Appendix-as-Part misreading #1388
    /// corrected — so it now carries the real id and the reading the tag gives it.
    @Test("Long topics are truncated but the distinct tag is preserved")
    func longTopicTruncated() {
        let result = label("frus1894app1", "1894",
                           "Foreign Relations of the United States, 1894, Appendix I, Chinese-Japanese War, Enforcement of Regulation Respective to Fur Seals, Mosquito Territory, Affairs at Bluefields, Claim of Antonio Maximo Mora, Import Duties on Certain Products of Colombia, Haiti, and Venezuela, Affairs in the Samoan Islands")
        #expect(result.hasSuffix("· 1894 app.1"))
        #expect(result.contains("…"))
        #expect(result.count < 60)
    }

    // MARK: The tag reads the whole id suffix (#1388)

    /// The label's tag half: the text after its last `" · "`. It is the half a unique tag makes
    /// sufficient on its own — which only matters on a surface that KEEPS it when it cuts: the
    /// Cross-Reference matrix's rows (since #1379) and the Mac hover magnifier render the halves
    /// apart (`distilledVolumeLabelParts`). The one-line surfaces that tail-truncate the joined label
    /// drop this half first.
    private func tag(_ label: String) -> String {
        label.components(separatedBy: " · ").last ?? label
    }

    @Test("A microfiche supplement's tag keeps its volume range and says fiche (#1388)")
    func microficheSupplementTag() {
        let volumeX = label("frus1961-63v10", "1961-63",
                            "Foreign Relations of the United States, 1961–1963, Volume X, Cuba, January 1961–September 1962")
        let supplement = label("frus1961-63v10-12mSupp", "1961-63",
                               "Foreign Relations of the United States, 1961–1963, Volumes X/XI/XII, Microfiche Supplement, American Republics; Cuba 1961–1962; Cuban Missile Crisis and Aftermath")
        // Both TAGS read "1961-63 v10" before #1388: the tag kept the first v-number and dropped
        // "-12mSupp". The labels still differed — "Cuba · …" against "Microfiche Supplement,
        // American… · …" — but only in the topic half, which a tail-truncating surface cuts
        // first; the 40-character cut had already removed "Republics; Cuba 1961–1962; …".
        #expect(volumeX == "Cuba · 1961-63 v10")
        #expect(supplement == "Microfiche Supplement, American… · 1961-63 v10–12 fiche")
        #expect(tag(volumeX) != tag(supplement))
        // This supplement's title never says "Microfiche Supplement", so only its tag can: before
        // #1388 it read "… · 1961-63 v7", beside Volume VII's own "… · 1961-63 v7".
        let armsSupplement = label("frus1961-63v07-09mSupp", "1961-63",
                                   "Foreign Relations of the United States, 1961–1963, Volumes VII, VIII, IX, Arms Control; National Security Policy; Foreign Economic Policy")
        let volumeVII = label("frus1961-63v07", "1961-63",
                              "Foreign Relations of the United States, 1961–1963, Volume VII, Arms Control and Disarmament")
        #expect(tag(armsSupplement) == "1961-63 v7–9 fiche")
        #expect(tag(volumeVII) == "1961-63 v7")
    }

    @Test("An E-volume's tag keeps its E, and a second edition says so (#1388)")
    func eVolumeAndEditionTags() {
        let first = label("frus1969-76ve15p2", "1969-76",
                          "Foreign Relations of the United States, 1969–1976, Volume E–15, Part 2, Documents on Western Europe, 1973–1976")
        let second = label("frus1969-76ve15p2Ed2", "1969-76",
                           "Foreign Relations of the United States, 1969–1976, Volume E–15, Part 2, Documents on Western Europe, 1973–1976, Second, Revised Edition")
        // Before #1388 both tags were "1969-76 pt.2" — the `(E-)?` branch never matched the ids'
        // lower-case `ve15` — and the two labels differed only in where the topic cut fell.
        #expect(tag(first) == "1969-76 vE-15 pt.2")
        #expect(tag(second) == "1969-76 vE-15 pt.2 ed.2")
        #expect(tag(first) != tag(second))
        // …and every E-volume's first part read "1969-76 pt.1".
        #expect(tag(label("frus1969-76ve05p1", "1969-76", "")) == "1969-76 vE-5 pt.1")
        #expect(tag(label("frus1969-76ve14p1", "1969-76", "")) == "1969-76 vE-14 pt.1")
    }

    /// The topic kept "Volume E–13" before #1472 — the removal matched only a Roman numeral — so
    /// every E-volume's label said its number twice, in the topic and in the tag.
    @Test("An E-volume's topic does not repeat its number, which the tag already gives (#1472)")
    func eVolumeTopicDropsItsNumber() {
        #expect(label("frus1969-76ve13", "1969-76",
                      "Foreign Relations of the United States, 1969–1976, Volume E–13, Documents on China, 1969–1972")
                == "Documents on China · 1969-76 vE-13")
        // The manifest's own title holds a raw newline after "Volume"; the two parts of one volume.
        #expect(label("frus1969-76ve05p1", "1969-76",
                      "Foreign Relations of the United States, 1969–1976, Volume\n                    E–5, Part 1, Documents on Sub-Saharan Africa, 1969–1972")
                == "Documents on Sub-Saharan Africa · 1969-76 vE-5 pt.1")
        // A hyphen where the manifest prints an en dash.
        #expect(label("frus1969-76ve13", "1969-76",
                      "Foreign Relations of the United States, 1969–1976, Volume E-13, Documents on China, 1969–1972")
                == "Documents on China · 1969-76 vE-13")
    }

    @Test("No bundled volume's topic begins with its volume number (#1472)")
    @MainActor
    func noBundledTopicBeginsWithItsNumber() throws {
        let entries = try testManifestEntries()
        try #require(entries.count > 500, "the bundled manifest must load — an empty one makes this vacuous")
        var eVolumes = 0
        var offenders: [String] = []
        for entry in entries {
            if entry.title.range(of: "Volume\\s+E[–-][0-9]", options: .regularExpression) != nil { eVolumes += 1 }
            let topic = ChronologyViewModel.distilledVolumeLabelParts(
                volumeId: entry.volumeId, subseries: entry.subseries, title: entry.displayTitle).topic
            if topic.range(of: "^Volumes?\\b", options: .regularExpression) != nil {
                offenders.append("\(entry.volumeId): '\(topic)'")
            }
        }
        #expect(eVolumes > 0, "the sweep visited no E-volume, so it says nothing about them")
        #expect(offenders.isEmpty, "\(offenders.count) topics begin with their volume number: \(offenders)")
    }

    /// frus1961-63v23 prints "Volume XXIII: Southeast Asia". With the number and the years removed, the colon after
    /// the number was left at the topic's head, and the Cross-Reference matrix labelled the volume's row ": Southeast
    /// Asia · 1961-63 v23" (#1761).
    @Test("A colon after the volume number is not left at the head of the topic (#1761)")
    func colonAfterTheNumberIsTrimmed() {
        // The manifest's own title, with its raw newline after "Volume".
        #expect(label("frus1961-63v23", "1961-63",
                      "Foreign Relations of the United States, 1961–1963, Volume\n                    XXIII: Southeast Asia")
                == "Southeast Asia · 1961-63 v23")
        #expect(ChronologyViewModel.distilledVolumeLabelParts(
            volumeId: "frus1961-63v23", subseries: "1961-63",
            title: "Foreign Relations of the United States, 1961–1963, Volume XXIII: Southeast Asia").topic
                == "Southeast Asia")
    }

    /// Measured over the bundled manifest on 2026-10-21 by a mirror of the rule: 442 volumes have a topic, and only
    /// frus1961-63v23's began with anything but a letter or a digit.
    @Test("Every bundled volume's topic begins with a letter or a digit (#1761)")
    @MainActor
    func everyBundledTopicBeginsWithALetterOrDigit() throws {
        let entries = try testManifestEntries()
        try #require(entries.count > 500, "the bundled manifest must load — an empty one makes this vacuous")
        var topics = 0
        var offenders: [String] = []
        for entry in entries {
            let topic = ChronologyViewModel.distilledVolumeLabelParts(
                volumeId: entry.volumeId, subseries: entry.subseries, title: entry.displayTitle).topic
            guard let first = topic.first else { continue }
            topics += 1
            if !(first.isLetter || first.isNumber) { offenders.append("\(entry.volumeId): '\(topic)'") }
        }
        #expect(topics > 400, "the sweep read \(topics) topics, so it says little about the manifest")
        #expect(offenders.isEmpty, "\(offenders.count) topics begin with punctuation: \(offenders)")
    }

    /// The two of the manifest's titles whose dates are a range of days (#2221): the trailing date was removed from the
    /// range's second date, the first that a year follows, so the topic kept the first date and its dash, and Series
    /// Maps labelled a landmark "Arab-Israeli Dispute, January 1– · 1955-57 v15". The manifest's own titles.
    @Test("A range of days leaves the topic whole, not ending in its first date and a dash (#2221)")
    func dayRangeLeavesNoHalf() {
        #expect(label("frus1955-57v15", "1955-57",
                      "Foreign Relations of the United States, 1955–1957, Arab-Israeli Dispute, January 1–July 26, 1956, Volume XV")
                == "Arab-Israeli Dispute · 1955-57 v15")
        #expect(label("frus1955-57v16", "1955-57",
                      "Foreign Relations of the United States, 1955–1957, Suez Crisis, July 26–December 31, 1956, Volume XVI")
                == "Suez Crisis · 1955-57 v16")
    }

    /// The seven volumes whose topic keeps a range of months (#2221's count): six Vietnam volumes, each holding part of a
    /// year, which the range alone tells apart before the tag ("Vietnam, January–August · 1961-63 v3"), and the second
    /// edition of 1977–1980 vol. IX, whose range ("August 1978–December 1980") stands before its edition.
    private static let monthRangeVolumes = ["frus1961-63v03", "frus1961-63v04", "frus1964-68v02", "frus1964-68v03",
                                            "frus1964-68v06", "frus1969-76v08", "frus1977-80v09Ed2"]

    /// Over every title of the bundled manifest (#2221): no topic ends in a dash or in a day of a month, which only a
    /// range of days cut in two leaves, and the ranges of months stay whole ("Vietnam, January–August").
    @Test("No bundled volume's topic ends in half a date range, and the ranges of months stay whole (#2221)")
    @MainActor
    func noBundledTopicEndsInHalfARange() throws {
        let entries = try testManifestEntries()
        try #require(entries.count > 500, "the bundled manifest must load — an empty one makes this vacuous")
        let month = "(?:January|February|March|April|May|June|July|August|September|October|November|December)"
        var offenders: [String] = []
        var monthRanges: [String] = []
        for entry in entries {
            let topic = ChronologyViewModel.distilledVolumeLabelParts(
                volumeId: entry.volumeId, subseries: entry.subseries, title: entry.displayTitle).topic
            if topic.range(of: "(?:[–-]|\\b\(month) [0-9]{1,2})\\s*$", options: .regularExpression) != nil {
                offenders.append("\(entry.volumeId): '\(topic)'")
            }
            if topic.range(of: "\\b\(month)(?: [0-9]{4})?[–-]\(month)\\b", options: .regularExpression) != nil {
                monthRanges.append(entry.volumeId)
            }
        }
        #expect(offenders.isEmpty, "\(offenders.count) topics end in half a date range: \(offenders)")
        #expect(monthRanges.sorted() == Self.monthRangeVolumes, "the ranges of months kept whole")
    }

    /// The shape table below reads only bundled ids, whose subseries always prefixes the id, so
    /// no row of it reaches `volumeTag`'s verbatim fallback. The app does: ChronologyView and the
    /// Cross-Reference matrix pass `entry?.subseries ?? ""` for a volume the manifest lacks.
    /// Measured: a `break` in place of the fallback passed every earlier test in this suite and in
    /// `CorpusAnalyticsServiceTests`, and failed all three assertions here — the first label came
    /// back empty and the `x` was dropped from the second.
    @Test("An id shape the grammar does not know is kept verbatim, not dropped (#1388)")
    func unknownSuffixKeptVerbatim() {
        // No subseries: nothing after `frus` is a token the grammar reads, so all of it is kept.
        #expect(label("frus1969-76v20", "", "") == "1969-76v20")
        // An unknown token after a known one ends the scan and is kept as it stands.
        #expect(label("frus1969-76v20x", "1969-76", "") == "1969-76 v20 x")
        // A subseries that does not prefix the id still drops `frus`; the rest is kept verbatim.
        #expect(label("frus1969-76v20", "1970", "") == "1970 1969-76v20")
    }

    /// `distilledVolumeLabelParts` is what lets a surface truncate the topic and never the tag —
    /// the Mac hover magnifier, which #1388 found cutting the supplement's label to "Microfiche
    /// Supplement, American… ·…", and the Cross-Reference matrix's rows (#1379, whose own test of
    /// the two Potsdam volumes is `HeatMatrixRowAxisTests`). The topic must come back WHOLE: a surface
    /// fitting it to its own width has no use for the joined label's 40-character pre-cut, and a
    /// topic that arrives already ending in "…" would show two ellipses once the surface cuts it.
    @Test("The label's halves come apart: the whole topic, and the whole tag (#1388)")
    func labelPartsKeepWholeTopicAndTag() {
        let title = "Foreign Relations of the United States, 1961–1963, Volumes X/XI/XII, Microfiche Supplement, American Republics; Cuba 1961–1962; Cuban Missile Crisis and Aftermath"
        let parts = ChronologyViewModel.distilledVolumeLabelParts(
            volumeId: "frus1961-63v10-12mSupp", subseries: "1961-63", title: title)
        #expect(parts.tag == "1961-63 v10–12 fiche")
        #expect(parts.topic == "Microfiche Supplement, American Republics; Cuba 1961–1962; Cuban Missile Crisis and Aftermath")
        #expect(!parts.topic.contains("…"))
        // The joined label is the same two halves, with only the topic cut.
        let joined = label("frus1961-63v10-12mSupp", "1961-63", title)
        #expect(joined == "Microfiche Supplement, American… · 1961-63 v10–12 fiche")
        #expect(tag(joined) == parts.tag)
        #expect(parts.topic.hasPrefix(String(joined.prefix { $0 != "…" })))
        // A topic-less early annual has an empty topic and its whole tag, as the joined label does.
        let annual = ChronologyViewModel.distilledVolumeLabelParts(
            volumeId: "frus1864p1", subseries: "1864",
            title: "Papers Relating to Foreign Affairs, Accompanying the Annual Message of the President to the Second Session Thirty-eighth Congress, Part I")
        #expect(annual == VolumeLabelParts(topic: "", tag: "1864 pt.1"))
    }

    /// One real volume per id-suffix SHAPE the bundled manifest uses (the suffix after
    /// `frus<subseries>`, digit runs written `N`), with the tag it must read as. An empty title
    /// yields no topic, so the label IS the tag.
    private static let pinnedTags: [(volumeId: String, subseries: String, tag: String)] = [
        ("frus1969-76v20", "1969-76", "1969-76 v20"),                  // vN
        ("frus1952-54v02p1", "1952-54", "1952-54 v2 pt.1"),            // vNpN
        ("frus1870", "1870", "1870"),                                  // (none)
        ("frus1864p1", "1864", "1864 pt.1"),                           // pN
        ("frus1919Parisv01", "1919", "1919 Paris v1"),                 // ParisvN — was "1919 v1", the 1919 annual's tag
        ("frus1969-76ve01", "1969-76", "1969-76 vE-1"),                // veN — was "1969-76 ve01"
        ("frus1969-76ve05p1", "1969-76", "1969-76 vE-5 pt.1"),         // veNpN — was "1969-76 pt.1"
        ("frus1872p2v1", "1872", "1872 pt.2 v1"),                      // pNvN — printed "Part II, Volume I"
        ("frus1917Supp01v01", "1917", "1917 Supp.1 v1"),               // SuppNvN — was "1917 v1 pt.1"
        ("frus1894app1", "1894", "1894 app.1"),                        // appN — Appendix I, was "1894 pt.1"
        ("frus1901China", "1901", "1901 China"),                       // China
        ("frus1914Supp", "1914", "1914 Supp"),                         // Supp
        ("frus1917-72PubDipv06", "1917-72", "1917-72 PubDip v6"),      // PubDipvN
        ("frus1918Russiav01", "1918", "1918 Russia v1"),               // RussiavN
        ("frus1955-57v03mSupp", "1955-57", "1955-57 v3 fiche"),        // vNmSupp — was "1955-57 v3", Volume III's tag
        ("frus1945-50Intel", "1945-50", "1945-50 Intel"),              // Intel
        ("frus1945Berlinv01", "1945", "1945 Berlin v1"),               // BerlinvN — was "1945 v1", the 1945 annual's tag
        ("frus1961-63v07-09mSupp", "1961-63", "1961-63 v7–9 fiche"),   // vN-NmSupp
        ("frus1877app", "1877", "1877 app"),                           // app
        ("frus1894Nicaragua", "1894", "1894 Nicaragua"),               // Nicaragua
        ("frus1917-72PubDip", "1917-72", "1917-72 PubDip"),            // PubDip
        ("frus1918Supp02", "1918", "1918 Supp.2"),                     // SuppN — was "1918 pt.2"
        ("frus1919Russia", "1919", "1919 Russia"),                     // Russia
        ("frus1943CairoTehran", "1943", "1943 CairoTehran"),           // CairoTehran
        ("frus1944Quebec", "1944", "1944 Quebec"),                     // Quebec
        ("frus1945Malta", "1945", "1945 Malta"),                       // Malta
        ("frus1951-54Iran", "1951-54", "1951-54 Iran"),                // Iran
        ("frus1951-54IranEd2", "1951-54", "1951-54 Iran ed.2"),        // IranEdN
        ("frus1952-54Guat", "1952-54", "1952-54 Guat"),                // Guat
        ("frus1969-76ve15p2Ed2", "1969-76", "1969-76 vE-15 pt.2 ed.2"), // veNpNEdN
        ("frus1977-80v09Ed2", "1977-80", "1977-80 v9 ed.2"),           // vNEdN — was "1977-80 v9"
    ]

    /// A volume id's suffix shape: what follows `frus<subseries>`, with every digit run as `N`.
    private static func suffixShape(volumeId: String, subseries: String) -> String {
        let prefix = "frus" + subseries
        let suffix = volumeId.hasPrefix(prefix) ? String(volumeId.dropFirst(prefix.count)) : "!" + volumeId
        return suffix.replacingOccurrences(of: "[0-9]+", with: "N", options: .regularExpression)
    }

    /// Pins the tag GRAMMAR, which the corpus uniqueness test cannot: a tag can be unique and
    /// still misread its volume (`frus1917Supp01v01` was "1917 v1 pt.1" — the `Supp01` read as a
    /// Part). And it fails naming any suffix shape a new volume brings that nobody has pinned,
    /// which is how a volume-id shape broke the analytics subseries derivation once (#208).
    @Test("Every id-suffix shape in the bundled manifest reads as its pinned tag (#1388)")
    @MainActor
    func everySuffixShapeReadsAsItsPinnedTag() throws {
        let entries = try testManifestEntries()
        try #require(entries.count > 500, "the bundled manifest must load — an empty one makes this vacuous")
        let manifestIds = Set(entries.map(\.volumeId))
        let pinnedShapes = Set(Self.pinnedTags.map { Self.suffixShape(volumeId: $0.volumeId, subseries: $0.subseries) })
        #expect(pinnedShapes.count == Self.pinnedTags.count, "each pinned row must stand for a different shape")
        for row in Self.pinnedTags {
            #expect(manifestIds.contains(row.volumeId), "\(row.volumeId) is not a bundled volume")
            #expect(label(row.volumeId, row.subseries, "") == row.tag, "\(row.volumeId)")
        }
        var unpinned: [String: [String]] = [:]
        for entry in entries {
            let shape = Self.suffixShape(volumeId: entry.volumeId, subseries: entry.subseries)
            if !pinnedShapes.contains(shape) { unpinned[shape, default: []].append(entry.volumeId) }
        }
        for (shape, volumeIds) in unpinned.sorted(by: { $0.key < $1.key }) {
            Issue.record("Id-suffix shape '\(shape)' has no pinned tag: \(volumeIds.joined(separator: ", "))")
        }
    }
}

// MARK: - ChronologyLabelLocaleTests

/// Chronology's section and chart labels in the locale a caller passes (FRUS Explorer Light, #1912):
/// `ChronologyGrouping.group(_:viewBucket:ascending:locale:)` and
/// `makeChart(fromCounts:viewBucket:maxSeries:locale:)` write a year, a month and a day in it, as the
/// counts' calls already group their numbers in theirs, and with no locale passed they write what they
/// wrote before, in the reader's own. A host whose process's locale is not its readers', as a Linux
/// server's World English (`en_001`) is not the United States', pins theirs.
///
/// Version history:
///   1.0 — 2026-11-22 (FRUS Explorer Light, #1912): initial implementation
@Suite("FRUSCoreKit — Chronology's labels, in the locale a caller passes")
struct ChronologyLabelLocaleTests {

    private static let unitedStates = Locale(identifier: "en_US")
    private static let britain = Locale(identifier: "en_GB")
    private static let germany = Locale(identifier: "de_DE")

    /// One row at `iso`, whose stored precision is `precision`, ending at `isoMax`.
    private static func row(_ doc: String, _ iso: String, _ isoMax: String, _ precision: DatePrecision,
                            volume: String = "frus1969-76v01") -> ChronologyRow {
        ChronologyRow(volumeId: volume, documentId: doc, header: "Header \(doc)", dateline: nil, summary: nil,
                      dateISO: iso, dateISOMax: isoMax, precision: precision, certainty: .exact,
                      isEditorialNote: false, isFrontMatter: false, documentNumber: nil)
    }

    /// Two days in February 1969, a document dated to March 1969 alone, a day in July 1970, and one
    /// dated to 1971 alone, which keep the coarser of the view's granularity and their own.
    private static let rows = [
        row("a", "1969-02-15", "1969-02-15", .day),
        row("b", "1969-02-20", "1969-02-20", .day),
        row("e", "1969-03-01", "1969-03-31", .month),
        row("c", "1970-07-04", "1970-07-04", .day, volume: "frus1969-76v02"),
        row("d", "1971-01-01", "1971-12-31", .year),
    ]

    @Test("At each granularity a section is labelled in the locale passed: a day in the United States, Britain and Germany, then a month, then a year")
    func eachGranularityIsLabelledInTheLocalePassed() {
        func labels(_ view: DateBucket, _ locale: Locale) -> [String] {
            ChronologyGrouping.group(Self.rows, viewBucket: view, ascending: true, locale: locale).map(\.displayLabel)
        }
        #expect(labels(.day, Self.unitedStates) == ["February 15, 1969", "February 20, 1969", "March 1969", "July 4, 1970", "1971"])
        #expect(labels(.day, Self.britain) == ["15 February 1969", "20 February 1969", "March 1969", "4 July 1970", "1971"])
        #expect(labels(.day, Self.germany) == ["15. Februar 1969", "20. Februar 1969", "März 1969", "4. Juli 1970", "1971"])
        #expect(labels(.month, Self.unitedStates) == ["February 1969", "March 1969", "July 1970", "1971"])
        #expect(labels(.month, Self.britain) == ["February 1969", "March 1969", "July 1970", "1971"])
        #expect(labels(.month, Self.germany) == ["Februar 1969", "März 1969", "Juli 1970", "1971"])
        for locale in [Self.unitedStates, Self.britain, Self.germany] {
            #expect(labels(.year, locale) == ["1969", "1970", "1971"], "\(locale.identifier)")
        }
    }

    @Test("The locale changes the labels alone: each section's key, granularity, date, order and rows are the same in every locale, newest first too")
    func theLocaleChangesTheLabelsAlone() {
        func sections(_ view: DateBucket, _ ascending: Bool, _ locale: Locale) -> [String] {
            ChronologyGrouping.group(Self.rows, viewBucket: view, ascending: ascending, locale: locale).map {
                "\($0.bucketKey) \($0.granularity) \($0.sortDate.timeIntervalSinceReferenceDate) \($0.rows.map(\.id)) \($0.volumeCount)"
            }
        }
        for view in [DateBucket.day, .month, .year] {
            for ascending in [true, false] {
                let american = sections(view, ascending, Self.unitedStates)
                #expect(sections(view, ascending, Self.britain) == american, "\(view), ascending \(ascending)")
                #expect(sections(view, ascending, Self.germany) == american, "\(view), ascending \(ascending)")
                #expect(sections(view, ascending, .autoupdatingCurrent) == american, "\(view), ascending \(ascending)")
            }
        }
        #expect(ChronologyGrouping.group(Self.rows, viewBucket: .day, ascending: false, locale: Self.britain).map(\.displayLabel)
                == ["1971", "4 July 1970", "March 1969", "20 February 1969", "15 February 1969"])
    }

    @Test("The capped chart's buckets are labelled in the locale passed, and the uncapped chart's take their sections' labels")
    func theChartsLabelsFollowTheLocale() {
        let counts: [(bucketKey: String, volumeId: String, count: Int)] = [
            ("1969-02-15", "frus1969-76v01", 2), ("1970-07-04", "frus1969-76v02", 1), ("1969-02-15", "frus1969-76v02", 1),
        ]
        let british = ChronologyGrouping.makeChart(fromCounts: counts, viewBucket: .day, maxSeries: 5, locale: Self.britain)
        #expect(british.buckets.map(\.label) == ["15 February 1969", "4 July 1970"])
        let american = ChronologyGrouping.makeChart(fromCounts: counts, viewBucket: .day, maxSeries: 5, locale: Self.unitedStates)
        #expect(american.buckets.map(\.label) == ["February 15, 1969", "July 4, 1970"])
        #expect(ChronologyGrouping.makeChart(fromCounts: counts, viewBucket: .month, maxSeries: 5, locale: Self.germany)
                    .buckets.map(\.label) == ["Februar 1969", "Juli 1970"])
        // Only the labels differ.
        #expect(british.buckets.map(\.bucketKey) == american.buckets.map(\.bucketKey))
        #expect(british.buckets.map(\.total) == american.buckets.map(\.total))
        #expect(british.series.map(\.key) == american.series.map(\.key))

        let groups = ChronologyGrouping.group(Self.rows, viewBucket: .day, ascending: true, locale: Self.britain)
        #expect(ChronologyGrouping.makeChart(from: groups, maxSeries: 5).buckets.map(\.label) == groups.map(\.displayLabel))
    }

    /// The labels as the kit wrote them before it took a locale: a formatter in the reader's own,
    /// `.autoupdatingCurrent`, over the bucket's first day in the Gregorian calendar.
    private static func readersOwnLabel(_ key: String, _ granularity: DateBucket) -> String {
        let parts = key.split(separator: "-").map { Int($0) ?? 0 }
        var components = DateComponents()
        components.year = parts[0]
        components.month = parts.count > 1 ? parts[1] : 1
        components.day = parts.count > 2 ? parts[2] : 1
        let date = Calendar(identifier: .gregorian).date(from: components)!
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        switch granularity {
        case .year: formatter.dateFormat = "yyyy"
        case .month: formatter.setLocalizedDateFormatFromTemplate("MMMM yyyy")
        case .day: formatter.dateStyle = .long
        }
        return formatter.string(from: date)
    }

    @Test("With no locale passed, as the app calls them, the labels are the reader's own, as they were")
    func withNoLocaleTheLabelsAreTheReadersOwn() {
        for view in [DateBucket.day, .month, .year] {
            let groups = ChronologyGrouping.group(Self.rows, viewBucket: view, ascending: true)
            #expect(groups.map(\.displayLabel) == groups.map { Self.readersOwnLabel($0.bucketKey, $0.granularity) }, "\(view)")
            #expect(groups.map(\.displayLabel)
                    == ChronologyGrouping.group(Self.rows, viewBucket: view, ascending: true, locale: .autoupdatingCurrent).map(\.displayLabel))
        }
        let counts: [(bucketKey: String, volumeId: String, count: Int)] = [("1969-02", "frus1969-76v01", 3), ("1970-07", "frus1969-76v02", 1)]
        let chart = ChronologyGrouping.makeChart(fromCounts: counts, viewBucket: .month, maxSeries: 5)
        #expect(chart.buckets.map(\.label) == ["1969-02", "1970-07"].map { Self.readersOwnLabel($0, .month) })
    }
}

// MARK: - ChronologyBucketZoneTests

/// Chronology's sections and bars stand at their bucket's first moment in the zone a caller passes (L106).
/// `ChronologyGrouping.group(_:viewBucket:ascending:locale:timeZone:)` and
/// `makeChart(fromCounts:viewBucket:maxSeries:locale:timeZone:)` make each section's and bar's date there, through
/// `bucketStart(forKey:in:)`, and `ChronologyDateGroup.redated(in:)` and `ChronologyChartBucket.redated(in:)` make it again
/// in another, as the app does when the device's zone changes under a chart already drawn. Until L106 the dates were made
/// in the process's zone alone, and a chart drawn in a zone west of it binned each bar a bucket early. With no zone passed
/// they are made in the process's zone, as they were, and in every zone a label names its key's day.
///
/// The expected moments are written from each zone's offset on the day, read from the time zone database by a probe on
/// macOS 27.2 for L106: Kiritimati −10:40 (until 1979), Pago Pago −11, New York −5 in January and −4 until 28 October
/// 1962, Berlin +1 and Sydney +10 (neither kept summer time then), Tokyo +9.
///
/// Version history:
///   1.0 — L106: initial implementation
@Suite("FRUSCoreKit — Chronology's sections and bars, in the zone a caller passes (L106)")
struct ChronologyBucketZoneTests {

    /// A zone and its offset from GMT, in seconds, on 1 January, 1 October and 22 October 1962.
    struct ZoneOffsets: Sendable, CustomStringConvertible {
        let identifier: String
        let january: Int
        let october: Int
        var zone: TimeZone { TimeZone(identifier: identifier)! }
        var description: String { identifier }
    }

    static let zones = [
        ZoneOffsets(identifier: "Pacific/Kiritimati", january: -38_400, october: -38_400),
        ZoneOffsets(identifier: "Pacific/Pago_Pago", january: -39_600, october: -39_600),
        ZoneOffsets(identifier: "America/New_York", january: -18_000, october: -14_400),
        ZoneOffsets(identifier: "Europe/Berlin", january: 3_600, october: 3_600),
        ZoneOffsets(identifier: "Asia/Tokyo", january: 32_400, october: 32_400),
        ZoneOffsets(identifier: "Australia/Sydney", january: 36_000, october: 36_000),
    ]

    private static let gmt = TimeZone(secondsFromGMT: 0)!
    private static let unitedStates = Locale(identifier: "en_US")

    /// Midnight at the start of `year`-`month`-`day` in GMT.
    private static func gmtMidnight(_ year: Int, _ month: Int, _ day: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = gmt
        return calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }

    /// One row on `iso`, of `precision`, in `volume`.
    private static func row(_ doc: String, _ iso: String, _ isoMax: String, _ precision: DatePrecision,
                            volume: String = "frus1961-63v10") -> ChronologyRow {
        ChronologyRow(volumeId: volume, documentId: doc, header: "Header \(doc)", dateline: nil, summary: nil,
                      dateISO: iso, dateISOMax: isoMax, precision: precision, certainty: .exact,
                      isEditorialNote: false, isFrontMatter: false, documentNumber: nil)
    }

    /// Three days of October 1962, the last on the day New York left summer time, a document dated to November alone
    /// and one dated to 1963 alone.
    private static let rows = [
        row("a", "1962-10-01", "1962-10-01", .day),
        row("b", "1962-10-22", "1962-10-22", .day),
        row("c", "1962-10-28", "1962-10-28", .day, volume: "frus1961-63v11"),
        row("d", "1962-11-01", "1962-11-30", .month),
        row("e", "1963-01-01", "1963-12-31", .year),
    ]

    /// A section, every field of it, so that two can be compared whole.
    private static func describe(_ group: ChronologyDateGroup) -> String {
        "\(group.bucketKey) \(group.granularity) \(group.sortDate.timeIntervalSinceReferenceDate) \(group.displayLabel) "
            + "\(group.rows.map(\.id)) \(group.volumeCount) \(group.subseriesCount) \(group.editorialNoteCount)"
    }

    /// A bar, every field of it.
    private static func describe(_ bucket: ChronologyChartBucket) -> String {
        "\(bucket.bucketKey) \(bucket.label) \(bucket.date.timeIntervalSinceReferenceDate) "
            + "\(bucket.segments.map { "\($0.seriesKey)=\($0.count)" })"
    }

    @Test("A year's, a month's and a day's key stand at the first moment of their first day in the zone passed",
          arguments: ChronologyBucketZoneTests.zones)
    func aKeyStandsAtItsFirstMomentThere(_ offsets: ZoneOffsets) {
        let zone = offsets.zone
        let january = TimeInterval(-offsets.january), october = TimeInterval(-offsets.october)
        #expect(ChronologyGrouping.bucketStart(forKey: "1962", in: zone) == Self.gmtMidnight(1962, 1, 1) + january)
        #expect(ChronologyGrouping.bucketStart(forKey: "1962-10", in: zone) == Self.gmtMidnight(1962, 10, 1) + october)
        #expect(ChronologyGrouping.bucketStart(forKey: "1962-10-22", in: zone) == Self.gmtMidnight(1962, 10, 22) + october)
        #expect(ChronologyGrouping.bucketStart(forKey: "", in: zone) == nil)
        #expect(ChronologyGrouping.bucketStart(forKey: "undated", in: zone) == nil)
    }

    @Test("A day whose midnight the clocks skip begins at the first moment it has: São Paulo's 4 November 2018, at 01:00")
    func aSkippedMidnightBeginsAtTheDaysFirstMoment() throws {
        let saoPaulo = try #require(TimeZone(identifier: "America/Sao_Paulo"))
        // 01:00 at −2, the zone's summer time, which began at that midnight: 03:00 in GMT.
        #expect(ChronologyGrouping.bucketStart(forKey: "2018-11-04", in: saoPaulo) == Self.gmtMidnight(2018, 11, 4) + 3 * 3_600)
        #expect(ChronologyGrouping.bucketStart(forKey: "2018-11", in: saoPaulo) == Self.gmtMidnight(2018, 11, 1) + 3 * 3_600)
    }

    @Test("Each section and each capped bar stands at its key's first moment in the zone passed, and its label is the same in every zone",
          arguments: ChronologyBucketZoneTests.zones)
    func sectionsAndBarsStandThere(_ offsets: ZoneOffsets) {
        let zone = offsets.zone
        for view in [DateBucket.day, .month, .year] {
            let groups = ChronologyGrouping.group(Self.rows, viewBucket: view, ascending: true,
                                                  locale: Self.unitedStates, timeZone: zone)
            for group in groups {
                #expect(group.sortDate == ChronologyGrouping.bucketStart(forKey: group.bucketKey, in: zone),
                        "\(group.bucketKey) at \(view)")
            }
            let inGMT = ChronologyGrouping.group(Self.rows, viewBucket: view, ascending: true,
                                                 locale: Self.unitedStates, timeZone: Self.gmt)
            #expect(groups.map(\.displayLabel) == inGMT.map(\.displayLabel), "\(view)")
            #expect(groups.map(\.bucketKey) == inGMT.map(\.bucketKey), "\(view)")
        }
        #expect(ChronologyGrouping.group(Self.rows, viewBucket: .day, ascending: true, locale: Self.unitedStates,
                                         timeZone: zone).map(\.displayLabel)
                == ["October 1, 1962", "October 22, 1962", "October 28, 1962", "November 1962", "1963"])

        let counts: [(bucketKey: String, volumeId: String, count: Int)] = [
            ("1962-10", "frus1961-63v10", 2), ("1962-11", "frus1961-63v11", 1), ("1963-01", "frus1961-63v10", 4),
        ]
        let chart = ChronologyGrouping.makeChart(fromCounts: counts, viewBucket: .month, maxSeries: 5,
                                                 locale: Self.unitedStates, timeZone: zone)
        #expect(chart.buckets.map(\.label) == ["October 1962", "November 1962", "January 1963"])
        #expect(chart.buckets.first?.date == Self.gmtMidnight(1962, 10, 1) + TimeInterval(-offsets.october))
        for bucket in chart.buckets {
            #expect(bucket.date == ChronologyGrouping.bucketStart(forKey: bucket.bucketKey, in: zone), "\(bucket.bucketKey)")
        }
    }

    @Test("A section and a bar made again in another zone are what that zone would have made, and keep their order",
          arguments: ChronologyBucketZoneTests.zones)
    func redatingMakesWhatTheOtherZoneWould(_ offsets: ZoneOffsets) throws {
        let tokyo = try #require(TimeZone(identifier: "Asia/Tokyo"))
        for view in [DateBucket.day, .month, .year] {
            for ascending in [true, false] {
                let made = ChronologyGrouping.group(Self.rows, viewBucket: view, ascending: ascending, timeZone: tokyo)
                let there = ChronologyGrouping.group(Self.rows, viewBucket: view, ascending: ascending, timeZone: offsets.zone)
                #expect(made.map { Self.describe($0.redated(in: offsets.zone)) } == there.map(Self.describe),
                        "\(view), ascending \(ascending)")
                let bars = ChronologyGrouping.makeChart(from: made, maxSeries: 5).buckets
                #expect(bars.map { Self.describe($0.redated(in: offsets.zone)) }
                        == ChronologyGrouping.makeChart(from: there, maxSeries: 5).buckets.map(Self.describe),
                        "\(view), ascending \(ascending)")
            }
        }
    }

    @Test("With no zone passed, sections and bars stand where they stood, in the process's zone")
    func withNoZoneTheyStandInTheProcesssZone() {
        for view in [DateBucket.day, .month, .year] {
            let groups = ChronologyGrouping.group(Self.rows, viewBucket: view, ascending: true)
            #expect(groups.map(Self.describe)
                    == ChronologyGrouping.group(Self.rows, viewBucket: view, ascending: true, timeZone: .current).map(Self.describe))
            for group in groups {
                // The rule the kit read the date by before L106: a Gregorian calendar's date for the key, in the process's zone.
                let parts = group.bucketKey.split(separator: "-").map { Int($0)! }
                let before = Calendar(identifier: .gregorian).date(from: DateComponents(
                    year: parts[0], month: parts.count > 1 ? parts[1] : 1, day: parts.count > 2 ? parts[2] : 1))
                #expect(group.sortDate == before, "\(group.bucketKey)")
            }
        }
    }
}

// MARK: - ChronologyMagnifierLabelTests

/// The Mac's hover magnifier names a year's months in a locale (#1971). `ChronologyGrouping`'s month label read
/// `Calendar(identifier: .gregorian).shortStandaloneMonthSymbols`, and a calendar made with `init(identifier:)`
/// holds the root locale, whose names are "M01" to "M12" whatever the process's locale: a probe on macOS 27.2.1
/// printed "M02" and "M10" under en_US, de_DE and en_GB alike. Both of the magnifier's calls read that label for
/// a year's months, the loaded group's (`magnifierBreakdown(for:locale:)`) and the capped chart's
/// (`magnifierBarsByBucket(counts:parentPrefix:volumeBreakdown:locale:)`).
///
/// Version history:
///   1.0 — 2026-11-26 (#1971): initial implementation
@Suite("FRUSCoreKit — Chronology's magnifier names its months, in the locale a caller passes (#1971)")
struct ChronologyMagnifierLabelTests {

    /// A document dated to the day `iso`.
    private static func row(_ doc: String, _ iso: String, volume: String = "frus1961-63v10") -> ChronologyRow {
        ChronologyRow(volumeId: volume, documentId: doc, header: "Header \(doc)", dateline: nil, summary: nil,
                      dateISO: iso, dateISOMax: iso, precision: .day, certainty: .exact,
                      isEditorialNote: false, isFrontMatter: false, documentNumber: nil)
    }

    /// 1962: two documents in February and three in October.
    private static let year = ChronologyDateGroup(
        bucketKey: "1962", granularity: .year, sortDate: .distantPast, displayLabel: "1962",
        rows: [row("d1", "1962-02-05"), row("d2", "1962-02-26"),
               row("d3", "1962-10-16"), row("d4", "1962-10-22"), row("d5", "1962-10-28", volume: "frus1961-63v11")],
        volumeCount: 2, subseriesCount: 1, editorialNoteCount: 0)

    /// The same months as the capped chart's aggregate counts give them.
    private static let monthCounts: [(bucketKey: String, volumeId: String, count: Int)] = [
        ("1962-02", "frus1961-63v10", 2), ("1962-10", "frus1961-63v10", 2), ("1962-10", "frus1961-63v11", 1),
    ]

    /// A month's short name as the reader's own calendar writes it: the Gregorian calendar in `.autoupdatingCurrent`.
    private static func readersOwnMonth(_ month: Int) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = .autoupdatingCurrent
        return calendar.shortStandaloneMonthSymbols[month - 1]
    }

    @Test("With no locale passed, as the app calls them, a year's months are named in the reader's own locale, by both of the magnifier's calls")
    func withNoLocaleTheMonthsAreTheReadersOwn() {
        let months = ChronologyGrouping.magnifierBreakdown(for: Self.year)
        #expect(months.map(\.label) == [Self.readersOwnMonth(2), Self.readersOwnMonth(10)])
        #expect(months.map(\.count) == [2, 3])
        let bars = ChronologyGrouping.magnifierBarsByBucket(counts: Self.monthCounts, parentPrefix: 4,
                                                            volumeBreakdown: false)
        #expect(bars["1962"]?.map(\.label) == [Self.readersOwnMonth(2), Self.readersOwnMonth(10)])
        #expect(bars["1962"]?.map(\.count) == [2, 3])
        #expect(months.map(\.label) == ChronologyGrouping.magnifierBreakdown(for: Self.year, locale: .autoupdatingCurrent).map(\.label))
    }

    @Test("A year's months are named in the locale passed: Feb and Oct in the United States, Feb and Okt in Germany, by both calls")
    func aYearsMonthsAreNamedInTheLocalePassed() {
        for (identifier, names) in [("en_US", ["Feb", "Oct"]), ("de_DE", ["Feb", "Okt"])] {
            let locale = Locale(identifier: identifier)
            let months = ChronologyGrouping.magnifierBreakdown(for: Self.year, locale: locale)
            #expect(months.map(\.label) == names, "\(identifier)")
            #expect(months.map(\.count) == [2, 3], "\(identifier)")
            #expect(months.allSatisfy { $0.seriesKey == nil }, "\(identifier)")
            let bars = ChronologyGrouping.magnifierBarsByBucket(counts: Self.monthCounts, parentPrefix: 4,
                                                                volumeBreakdown: false, locale: locale)
            #expect(bars["1962"]?.map(\.label) == names, "\(identifier)")
            #expect(bars["1962"]?.map(\.count) == [2, 3], "\(identifier)")
        }
    }

    @Test("A month's bars are its days' numbers and a day's its volumes, whatever the locale")
    func finerBarsAreTheSameInEveryLocale() {
        let october = ChronologyDateGroup(
            bucketKey: "1962-10", granularity: .month, sortDate: .distantPast, displayLabel: "October 1962",
            rows: Self.year.rows.filter { $0.dateISO.hasPrefix("1962-10") },
            volumeCount: 2, subseriesCount: 1, editorialNoteCount: 0)
        let day = ChronologyDateGroup(
            bucketKey: "1962-10-22", granularity: .day, sortDate: .distantPast, displayLabel: "October 22, 1962",
            rows: [Self.row("d6", "1962-10-22"), Self.row("d7", "1962-10-22"),
                   Self.row("d8", "1962-10-22", volume: "frus1961-63v11")],
            volumeCount: 2, subseriesCount: 1, editorialNoteCount: 0)
        let dayCounts: [(bucketKey: String, volumeId: String, count: Int)] = [
            ("1962-10-16", "frus1961-63v10", 1), ("1962-10-22", "frus1961-63v10", 1), ("1962-10-28", "frus1961-63v11", 1),
        ]
        for locale in [Locale(identifier: "en_US"), Locale(identifier: "de_DE"), .autoupdatingCurrent] {
            #expect(ChronologyGrouping.magnifierBreakdown(for: october, locale: locale).map(\.label) == ["16", "22", "28"])
            let volumes = ChronologyGrouping.magnifierBreakdown(for: day, locale: locale)
            #expect(volumes.map(\.label) == ["frus1961-63v10", "frus1961-63v11"])
            #expect(volumes.map(\.seriesKey) == ["frus1961-63v10", "frus1961-63v11"])
            #expect(ChronologyGrouping.magnifierBarsByBucket(counts: dayCounts, parentPrefix: 7, volumeBreakdown: false,
                                                             locale: locale)["1962-10"]?.map(\.label) == ["16", "22", "28"])
            #expect(ChronologyGrouping.magnifierBarsByBucket(counts: dayCounts, parentPrefix: 10, volumeBreakdown: true,
                                                             locale: locale)["1962-10-22"]?.map(\.label) == ["frus1961-63v10"])
        }
    }
}

// MARK: - ChronologyRangeSaveTests (L56)

/// Chronology's save of a range as a working corpus (decisions 184 and 185, L56): which documents it holds and of which
/// kind, by the screen's own rules; the range it names over the record's budget, cut at the last whole day that fits;
/// and what it says before the save and the name it saves under.
///
/// Version history:
///   1.0 — 2026-11-27 (L56): initial implementation
@Suite("FRUSCoreKit — Chronology's save of a range as a working corpus (L56)")
struct ChronologyRangeSaveTests {

    /// The locale the words are pinned in.
    private static let english = Locale(identifier: "en_US")

    /// A document dated from `iso` to `isoMax`, in volume `v` unless another is named. The index stores a single day's
    /// end as its start, as `ChronologyOverflowLoad.may1893` records.
    private static func entry(_ doc: String, _ iso: String, _ isoMax: String? = nil,
                              volume: String = "v") -> ChronologyRangeEntry {
        ChronologyRangeEntry(volumeId: volume, documentId: doc, dateISO: iso, dateISOMax: isoMax ?? iso)
    }

    /// A load's rows as the save's read gives them: their keys and dates, in the load's order.
    private static func entries(_ rows: [ChronologyRow]) -> [ChronologyRangeEntry] {
        rows.map { ChronologyRangeEntry(volumeId: $0.volumeId, documentId: $0.documentId, dateISO: $0.dateISO,
                                        dateISOMax: $0.dateISOMax) }
    }

    /// A save's three counts, inside, beyond and spanning, typed: an array literal compared inside `#expect` is
    /// ambiguous, since `IndexPath` and `IndexSet` are written as one too.
    private static func kinds(_ save: ChronologyRangeSave) -> [Int] {
        [save.datedInside, save.extendingBeyond, save.spanning]
    }

    /// The save `plan` makes, or `nil` with the plan recorded as an issue.
    private static func saved(_ plan: ChronologyRangeSave.Plan,
                              sourceLocation: SourceLocation = #_sourceLocation) -> ChronologyRangeSave? {
        guard case .saves(let save) = plan else {
            Issue.record("The plan saves nothing: \(plan)", sourceLocation: sourceLocation)
            return nil
        }
        return save
    }

    /// The first week of October 1962, both days included.
    private static let weekStart = "1962-10-01"
    private static let weekEnd = "1962-10-07"

    /// Ten documents of the week: one that begins before it and ends inside it, a year-only one that reaches past both
    /// ends, one that begins inside it and ends after it, a three-year editorial note, and six dated inside it on four
    /// days. Their first days, in order: 1961-01-20, 1962-01-01, 1962-09-25, then the 1st twice, the 2nd, the 4th three
    /// times and the 5th.
    private static let week: [ChronologyRangeEntry] = [
        entry("early", "1962-09-25", "1962-10-02"),
        entry("year", "1962-01-01", "1962-12-31"),
        entry("a1", "1962-10-01"), entry("a2", "1962-10-01"),
        entry("b1", "1962-10-02"),
        entry("c1", "1962-10-04"), entry("c2", "1962-10-04"), entry("c3", "1962-10-04"),
        entry("late", "1962-10-05", "1962-10-09"),
        entry("note", "1961-01-20", "1963-11-22"),
    ]

    // MARK: Kinds

    @Test("Each document's kind is the one the screen's two rules give it, partition and then splitOverflow, over whole loads")
    func eachKindIsTheScreens() {
        var seen: [ChronologyRangeKind: Int] = [:]
        for load in ChronologyOverflowLoad.all {
            let (placed, spanning) = ChronologyGrouping.partition(load.rows)
            let (inRange, overflow) = ChronologyGrouping.splitOverflow(placed, startISO: load.startISO, endISO: load.endISO)
            for (rows, expected) in [(inRange, ChronologyRangeKind.datedInside), (overflow, .extendsBeyond),
                                     (spanning, .spansMoreThanAYear)] {
                for row in rows {
                    let kind = ChronologyGrouping.kind(dateISO: row.dateISO, dateISOMax: row.dateISOMax,
                                                       startISO: load.startISO, endISO: load.endISO)
                    #expect(kind == expected, "\(load.name): \(row.id)")
                    seen[kind, default: 0] += 1
                }
            }
        }
        #expect(ChronologyRangeKind.allCases.allSatisfy { (seen[$0] ?? 0) > 0 }, "the loads hold every kind: \(seen)")
    }

    @Test("Under the budget the save holds every document of the range, in the order read, counted by kind as the screen counts them")
    func underTheBudgetTheWholeRange() throws {
        for load in ChronologyOverflowLoad.all {
            let save = try #require(Self.saved(ChronologyRangeSave.plan(
                entries: Self.entries(load.rows), startISO: load.startISO, endISO: load.endISO)))
            let (placed, spanning) = ChronologyGrouping.partition(load.rows)
            let (inRange, overflow) = ChronologyGrouping.splitOverflow(placed, startISO: load.startISO, endISO: load.endISO)
            #expect(save.startISO == load.startISO && save.endISO == load.endISO && !save.isCut, "\(load.name)")
            #expect(save.documentKeys == load.rows.map { $0.id }, "\(load.name)")
            #expect(save.loadedCount == load.rows.count, "\(load.name)")
            let screens: [Int] = [inRange.count, overflow.count, spanning.count]
            #expect(Self.kinds(save) == screens, "\(load.name)")
            #expect(save.extendingBeyond == ChronologyGrouping.overflowCounts(overflow, startISO: load.startISO,
                                                                              endISO: load.endISO).total,
                    "the overflow chip's headline is the save's count of its kind: \(load.name)")
            let corpus = save.workingCorpus(stamp: "Nov 27, 2026 at 10:41 AM", locale: Self.english)
            #expect(!corpus.isTruncated && corpus.total == load.rows.count, "\(load.name)")
        }
    }

    // MARK: Over the budget

    @Test("Over the budget the save ends on the last whole day that fits, holds every document of that range, and counts each kind by it",
          arguments: [
              // (limit, the day the save ends on, what it keeps, inside, beyond, spanning)
              (9, "1962-10-04", ["early", "year", "a1", "a2", "b1", "c1", "c2", "c3", "note"], 6, 2, 1),
              (8, "1962-10-03", ["early", "year", "a1", "a2", "b1", "note"], 3, 2, 1),
              (6, "1962-10-03", ["early", "year", "a1", "a2", "b1", "note"], 3, 2, 1),
              (5, "1962-10-01", ["early", "year", "a1", "a2", "note"], 2, 2, 1),
          ])
    func overTheBudgetTheLastWholeDay(limit: Int, end: String, kept: [String],
                                      inside: Int, beyond: Int, spanning: Int) throws {
        let save = try #require(Self.saved(ChronologyRangeSave.plan(
            entries: Self.week, startISO: Self.weekStart, endISO: Self.weekEnd, limit: limit)))
        #expect(save.endISO == end && save.isCut && save.loadedEndISO == Self.weekEnd)
        #expect(save.documentKeys == Self.week.filter { kept.contains($0.documentId) }.map { $0.key },
                "every document that begins on or before the last day, in the order read, and none after it")
        #expect(save.count <= limit && save.loadedCount == Self.week.count)
        let expected: [Int] = [inside, beyond, spanning]
        #expect(Self.kinds(save) == expected)
        let corpus = save.workingCorpus(stamp: "S", locale: Self.english)
        #expect(!corpus.isTruncated && corpus.total == kept.count, "nothing is recorded as cut short")
    }

    @Test("At ten, the week's whole count, nothing is cut; the day a budget is crossed on is never split")
    func aDayIsNeverSplit() throws {
        let whole = try #require(Self.saved(ChronologyRangeSave.plan(
            entries: Self.week, startISO: Self.weekStart, endISO: Self.weekEnd, limit: 10)))
        #expect(!whole.isCut && whole.count == 10)
        // Seven fit through the 4th's first document, but the 4th holds three: the save stops on the 3rd with six.
        let seven = try #require(Self.saved(ChronologyRangeSave.plan(
            entries: Self.week, startISO: Self.weekStart, endISO: Self.weekEnd, limit: 7)))
        #expect(seven.endISO == "1962-10-03" && seven.count == 6)
        #expect(!seven.documentKeys.contains { $0.hasPrefix("v/c") })
    }

    @Test("The cut is the same whatever order the documents are read in")
    func theCutIgnoresTheOrderRead() throws {
        let forward = try #require(Self.saved(ChronologyRangeSave.plan(
            entries: Self.week, startISO: Self.weekStart, endISO: Self.weekEnd, limit: 6)))
        let backward = try #require(Self.saved(ChronologyRangeSave.plan(
            entries: Self.week.reversed(), startISO: Self.weekStart, endISO: Self.weekEnd, limit: 6)))
        #expect(backward.endISO == forward.endISO)
        #expect(backward.documentKeys == forward.documentKeys.reversed())
        #expect(Self.kinds(backward) == Self.kinds(forward))
    }

    @Test("A range whose first day with documents is already over the budget is not saved, and the plan says which day and how many")
    func aCrowdedFirstDayIsRefused() {
        // Documents that begin before the range count toward its first day: five overlap the 1st.
        #expect(ChronologyRangeSave.plan(entries: Self.week, startISO: Self.weekStart, endISO: Self.weekEnd, limit: 4)
                == .firstDayOverLimit(day: "1962-10-01", count: 5))
        #expect(ChronologyRangeSave.plan(entries: Self.week, startISO: Self.weekStart, endISO: Self.weekEnd, limit: 2)
                == .firstDayOverLimit(day: "1962-10-01", count: 5))
        // Where no document begins before the 3rd, the first day with documents is the 3rd.
        let crowd = (1...4).map { Self.entry("x\($0)", "1962-10-03") } + [Self.entry("y", "1962-10-06")]
        #expect(ChronologyRangeSave.plan(entries: crowd, startISO: Self.weekStart, endISO: Self.weekEnd, limit: 3)
                == .firstDayOverLimit(day: "1962-10-03", count: 4))
        #expect(ChronologyRangeSave.plan(entries: [], startISO: Self.weekStart, endISO: Self.weekEnd) == .empty)
    }

    @Test("The days either side of a day cross months, years and a leap day")
    func daysEitherSide() {
        #expect(ChronologyRangeSave.dayBefore("1945-08-15") == "1945-08-14")
        #expect(ChronologyRangeSave.dayBefore("1945-03-01") == "1945-02-28")
        #expect(ChronologyRangeSave.dayBefore("1944-03-01") == "1944-02-29")
        #expect(ChronologyRangeSave.dayBefore("1946-01-01") == "1945-12-31")
        #expect(ChronologyRangeSave.dayAfter("1945-12-31") == "1946-01-01")
        #expect(ChronologyRangeSave.dayAfter("1900-02-28") == "1900-03-01", "1900 was not a leap year")
        #expect(ChronologyRangeSave.dayBefore("1962-10") == nil)
    }

    // MARK: Words

    @Test("The corpus is named for the range's two days with the capture's stamp, and described by Chronology and its rule")
    func namesAndDescribesTheCorpus() throws {
        let save = try #require(Self.saved(ChronologyRangeSave.plan(
            entries: Self.week, startISO: Self.weekStart, endISO: Self.weekEnd, limit: 6)))
        let phrase = ChronologyRangeSave.rangePhrase(startISO: "1962-10-01", endISO: "1962-10-03", locale: Self.english)
        #expect(phrase.contains("Oct 1") && phrase.hasSuffix("3, 1962"), "\(phrase)")
        let corpus = save.workingCorpus(stamp: "Nov 27, 2026 at 10:41 AM", locale: Self.english)
        #expect(corpus.name == "Chronology, \(phrase) — Nov 27, 2026 at 10:41 AM")
        #expect(corpus.sourceDescription == "Chronology, \(phrase): every document whose dates overlap the range")
        #expect(corpus.documentKeys == save.documentKeys)
        #expect(ChronologyRangeSave.dayPhrase("1945-08-14", locale: Self.english) == "Aug 14, 1945")
        let years = ChronologyRangeSave.rangePhrase(startISO: "1945-01-01", endISO: "1945-12-31", locale: Self.english)
        #expect(years.contains("Jan 1") && years.contains("Dec 31") && years.hasSuffix("1945"), "\(years)")
    }

    @Test("The kinds are counted in one sentence, singular at one and grouped, a kind it holds none of left out")
    func countsTheKinds() {
        func save(_ inside: Int, _ beyond: Int, _ spanning: Int) -> ChronologyRangeSave {
            ChronologyRangeSave(startISO: Self.weekStart, endISO: Self.weekEnd, loadedEndISO: Self.weekEnd,
                                loadedCount: inside + beyond + spanning, documentKeys: [], datedInside: inside,
                                extendingBeyond: beyond, spanning: spanning, limit: 7_500)
        }
        #expect(save(1, 0, 0).kindsSentence(locale: Self.english) == "1 is dated inside the range.")
        #expect(save(6, 0, 0).kindsSentence(locale: Self.english) == "6 are dated inside the range.")
        #expect(save(500, 25, 670).kindsSentence(locale: Self.english)
                == "500 are dated inside the range, 25 extend beyond the range, and 670 span more than a year.")
        #expect(save(0, 1, 1).kindsSentence(locale: Self.english)
                == "1 extends beyond the range and 1 spans more than a year.")
        #expect(save(7_183, 0, 281).kindsSentence(locale: Self.english)
                == "7,183 are dated inside the range and 281 span more than a year.")
    }

    @Test("Before the save the question says, in order, where the budget cut the range, the kinds, and that the legend's filter does not narrow it")
    func saysWhatTheSaveHolds() throws {
        let cut = try #require(Self.saved(ChronologyRangeSave.plan(
            entries: Self.week, startISO: Self.weekStart, endISO: Self.weekEnd, limit: 6)))
        let week = ChronologyRangeSave.rangePhrase(startISO: Self.weekStart, endISO: Self.weekEnd, locale: Self.english)
        let cutLine = try #require(cut.cutSentence(locale: Self.english))
        #expect(cutLine == "\(week) holds 10 documents, more than the 6 a working corpus keeps, so the save ends on "
                + "Oct 3, 1962, the last whole day that fits. To save the rest, save again from Oct 4, 1962.")
        #expect(cut.notes(legendFiltered: false, locale: Self.english)
                == [cutLine, "3 are dated inside the range, 2 extend beyond the range, and 1 spans more than a year."])
        // L95: the owner’s words from the EditableContent review of 2026-12-03 (decision 9).
        #expect(cut.notes(legendFiltered: true, locale: Self.english).last
                == "This saves every volume’s documents in the range, not just the ones you’re showing.")
        let whole = try #require(Self.saved(ChronologyRangeSave.plan(
            entries: Self.week, startISO: Self.weekStart, endISO: Self.weekEnd)))
        #expect(whole.cutSentence(locale: Self.english) == nil)
        // Through L42's statement: the description and the coverage first, then these sentences.
        let corpus = whole.workingCorpus(stamp: "S", locale: Self.english)
        let coverage = WorkingCorpusResolver(indexedVolumeIds: ["v"]).resolve(documentKeys: corpus.documentKeys)
        #expect(corpus.statement(coverage: coverage, notes: whole.notes(legendFiltered: false, locale: Self.english),
                                 locale: Self.english)
                == "Chronology, \(week): every document whose dates overlap the range.\n"
                + "10 of 10 documents indexed on this device.\n"
                + "6 are dated inside the range, 3 extend beyond the range, and 1 spans more than a year.")
    }

    @Test("What the screen says when there is nothing to ask about")
    func saysWhyNothingIsSaved() {
        #expect(ChronologyRangeSave.firstDayOverLimitSentence(day: "1953-01-01", count: 15_642, locale: Self.english)
                == "The range cannot be saved: its first day with documents, Jan 1, 1953, holds 15,642 of them, more "
                + "than the 15,000 a working corpus keeps.")
        #expect(ChronologyRangeSave.nothingToSave == "The range holds no document, so there is nothing to save.")
    }
}

// MARK: - ChronologyRangeReadTests (L56)

/// The index's read of a range for Chronology's save (L56), `IndexingPipeline.documentDatesInDateRange(_:)`: every
/// document the list's query takes, by its own conditions and its join, in date order, with no limit.
///
/// Version history:
///   1.0 — 2026-11-27 (L56): initial implementation
@Suite("FRUSCoreKit — Chronology's read of a range for its save (L56)")
struct ChronologyRangeReadTests {

    /// Two volumes: a day, a day shared by two documents, three days, a year, and a document of 1978.
    private func seed(_ dir: URL) async throws -> IndexingPipeline {
        let (pipeline, _) = try await makeChronPipeline(dir: dir)
        let volDir = dir.appendingPathComponent("volumes")
        try writeChronVolume(
            to: volDir.appendingPathComponent("frus1969-76v01.xml"), volumeId: "frus1969-76v01",
            documents: [
                ("d1", "<dateline><date when=\"1969-02-15\">February 15, 1969</date></dateline><head>1. Memo</head><p>Body.</p>"),
                ("d2", "<dateline><date when=\"1969-02-15\">February 15, 1969</date></dateline><head>2. Memo</head><p>Body.</p>"),
                ("d3", "<dateline><date from=\"1969-03-03\" to=\"1969-03-05\">March 3–5, 1969</date></dateline><head>3. Meeting</head><p>Body.</p>"),
                ("d4", "<dateline><date when=\"1969\">1969</date></dateline><head>4. Year only</head><p>Body.</p>"),
            ])
        try writeChronVolume(
            to: volDir.appendingPathComponent("frus1977-80v01.xml"), volumeId: "frus1977-80v01",
            documents: [
                ("d1", "<dateline><date when=\"1978-05-05\">May 5, 1978</date></dateline><head>1. Later memo</head><p>Body.</p>"),
            ])
        try await pipeline.indexVolume("frus1969-76v01")
        try await pipeline.indexVolume("frus1977-80v01")
        return pipeline
    }

    /// Ranges that take each shape in: a year, a day inside the three days, a month, an open end at each side, and none.
    private static let ranges = [
        DateRange(earliest: "1969-01-01", latest: "1969-12-31"),
        DateRange(earliest: "1969-03-04", latest: "1969-03-04"),
        DateRange(earliest: "1969-02-01", latest: "1969-02-28"),
        DateRange(earliest: nil, latest: "1969-02-15"),
        DateRange(earliest: "1969-03-04", latest: nil),
        DateRange(earliest: "1979-01-01", latest: "1979-12-31"),
    ]

    @Test("For each range it reads the documents the list's query lists, each with its dates, by first day")
    func readsTheListsDocuments() async throws {
        try await withChronTempDir { dir in
            let pipeline = try await seed(dir)
            for range in Self.ranges {
                let listed = try await pipeline.documentsInDateRange(range, scopeVolumeIds: nil, ascending: true,
                                                                     limit: 100_000)
                let read = try await pipeline.documentDatesInDateRange(range)
                #expect(read.count == listed.count, "\(range)")
                #expect(Set(read.map { $0.key }) == Set(listed.map { $0.id }), "\(range)")
                let listedDates = Dictionary(uniqueKeysWithValues: listed.map { ($0.id, [$0.dateISO, $0.dateISOMax]) })
                #expect(read.allSatisfy { listedDates[$0.key] == [$0.dateISO, $0.dateISOMax] }, "\(range)")
                #expect(zip(read, read.dropFirst()).allSatisfy { $0.dateISO <= $1.dateISO }, "by first day: \(range)")
            }
            let year = try await pipeline.documentDatesInDateRange(Self.ranges[0])
            let firstDays: [String] = ["1969-01-01", "1969-02-15", "1969-02-15", "1969-03-03"]
            #expect(year.map { $0.dateISO } == firstDays)
            #expect(year.first?.key == "frus1969-76v01/d4" && year.last?.key == "frus1969-76v01/d3")
        }
    }

    @Test("Its conditions and their binds are the list's, word for word")
    func runsTheListsConditions() async throws {
        try await withChronTempDir { dir in
            let pipeline = try await seed(dir)
            for range in Self.ranges {
                let trace = StatementTraceForTesting()
                await pipeline.setStatementTraceForTesting(trace)
                _ = try await pipeline.documentsInDateRange(range, scopeVolumeIds: nil, ascending: true, limit: 5_000)
                _ = try await pipeline.documentDatesInDateRange(range)
                await pipeline.setStatementTraceForTesting(nil)
                let statements = trace.statements
                try #require(statements.count == 2, "\(statements)")
                // The conditions, binds and all, since the trace records each statement as SQLite expands it. Both
                // statements are multi-line literals, so ORDER BY begins a line.
                func conditions(_ statement: String) -> String? {
                    guard let whereClause = statement.range(of: "WHERE "),
                          let order = statement.range(of: "ORDER BY") else { return nil }
                    return statement[whereClause.upperBound..<order.lowerBound]
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                }
                #expect(conditions(statements[0]) != nil)
                #expect(conditions(statements[0]) == conditions(statements[1]), "\(range)")
            }
        }
    }

    @Test("A dated row whose document the index does not hold is not read, as the list does not list it; the keys-only read takes it")
    func takesNoRowWithoutItsDocument() async throws {
        try await withChronTempDir { dir in
            let pipeline = try await seed(dir)
            var db: OpaquePointer?
            try #require(sqlite3_open(dir.appendingPathComponent("test.sqlite").path, &db) == SQLITE_OK)
            defer { sqlite3_close(db) }
            try #require(sqlite3_exec(db, """
                INSERT INTO document_dates (volume_id, document_id, date_iso, date_iso_max)
                VALUES ('frus1969-76v01', 'ghost', '1969-06-01', '1969-06-01')
                """, nil, nil, nil) == SQLITE_OK)
            let year = Self.ranges[0]
            let keys = try await pipeline.documentKeysInDateRange(year, limitToVolumeIds: nil)
            #expect(keys.contains("frus1969-76v01/ghost"), "the row is there to be read")
            let read = try await pipeline.documentDatesInDateRange(year).map { $0.key }
            #expect(!read.contains("frus1969-76v01/ghost"))
            let listed = try await pipeline.documentsInDateRange(year, scopeVolumeIds: nil, ascending: true, limit: 5_000)
            #expect(read == listed.map { $0.id })
        }
    }
}

// MARK: - ChronologyParametersTests (L102)

/// L102: the value that hands Chronology a range names two days, `yyyy-MM-dd`, which are the same days in every zone. It
/// held two dates until then, and on the iPad it keys Chronology's window, whose value the system keeps and decodes again
/// when it makes the window again, so a window rebuilt west of where its value was made opened on the day before.
///
/// Version history:
///   1.0 — L102: initial implementation
@Suite("FRUSCoreKit — Chronology's hand-off value names two days (L102)")
struct ChronologyParametersTests {

    /// The value as a build before L102 stored it: two dates, under the keys its synthesised conformance wrote.
    private struct StoredBeforeL102: Codable {
        var rangeStart: Date?
        var rangeEnd: Date?
    }

    /// The first moment of `day` in the zone the device is in, as a build before L102 made the value's dates.
    private func firstMoment(_ day: String) throws -> Date {
        try #require(DateRange.firstMoment(ofDay: day, in: .current))
    }

    @Test("A value's two days survive both coders, under their own keys")
    func theDaysRoundTrip() throws {
        let value = ChronologyParameters(startDay: "1962-10-22", endDay: "1962-10-31")
        let json = try JSONEncoder().encode(value)
        #expect(try JSONDecoder().decode(ChronologyParameters.self, from: json) == value)
        let plist = try PropertyListEncoder().encode(value)
        #expect(try PropertyListDecoder().decode(ChronologyParameters.self, from: plist) == value)
        // The days themselves are what is kept: no date, which a zone would read.
        #expect(try JSONDecoder().decode([String: String].self, from: json)
                == ["startDay": "1962-10-22", "endDay": "1962-10-31"])
        // A value that leaves a day to the view keeps it left.
        let one = ChronologyParameters(endDay: "1962-10-31")
        #expect(try JSONDecoder().decode(ChronologyParameters.self, from: JSONEncoder().encode(one)) == one)
        let none = ChronologyParameters()
        #expect(try JSONDecoder().decode(ChronologyParameters.self, from: JSONEncoder().encode(none)) == none)
    }

    @Test("A value stored as two dates, as a window left open under an earlier build keeps it, decodes as their days")
    func aValueStoredAsDatesDecodesAsItsDays() throws {
        let stored = StoredBeforeL102(rangeStart: try firstMoment("1962-10-22"), rangeEnd: try firstMoment("1962-10-31"))
        let expected = ChronologyParameters(startDay: "1962-10-22", endDay: "1962-10-31")
        #expect(try JSONDecoder().decode(ChronologyParameters.self, from: JSONEncoder().encode(stored)) == expected)
        #expect(try PropertyListDecoder().decode(ChronologyParameters.self,
                                                 from: PropertyListEncoder().encode(stored)) == expected)
        // One date stored, and none: the day left to the view stays left.
        let oneStored = StoredBeforeL102(rangeStart: try firstMoment("1962-10-22"))
        #expect(try JSONDecoder().decode(ChronologyParameters.self, from: JSONEncoder().encode(oneStored))
                == ChronologyParameters(startDay: "1962-10-22"))
        #expect(try JSONDecoder().decode(ChronologyParameters.self, from: JSONEncoder().encode(StoredBeforeL102()))
                == ChronologyParameters())
    }

    @Test("Two values that name the same days are one value, and two that name others are two")
    func equalityIsByDay() {
        let a = ChronologyParameters(startDay: "1962-10-22", endDay: "1962-10-31")
        let b = ChronologyParameters(startDay: "1962-10-22", endDay: "1962-10-31")
        #expect(a == b)
        #expect(a.hashValue == b.hashValue)
        #expect(a != ChronologyParameters(startDay: "1962-10-21", endDay: "1962-10-31"))
        #expect(a != ChronologyParameters(startDay: "1962-10-22"))
    }
}
