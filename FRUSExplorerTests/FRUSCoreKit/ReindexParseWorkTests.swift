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

// MARK: - ReindexParseWorkTests

/// Two costs of a re-index that L91 took out of a volume's parse (#2118), counted with
/// `ParseWorkTally`: each source note parsed once, and the date rule reading an `xs:dateTime` only
/// where a document's `<date>` names one, through formatters it keeps.
///
/// L82 measured both on `v2` at `911658f9`, profiling a re-index of fifteen volumes with iOS's
/// settings: every note was parsed twice from index version 76 on, once for decision 191's seed and
/// again for `document_sources` (20% of the parse), and `isoInstant` built a new
/// `ISO8601DateFormatter` for every value it read (14%).
///
/// The suite also holds the kept formatters to the answer a formatter built for each read gives,
/// from one task and from eight at once, and the day the rule stores to a table, whichever of its
/// two values it reads first.
///
/// Version history:
///   1.0 — L91 (#2118): initial implementation
///   1.1 — 2026-12-19 (L144, #2257, index version 79): a bound is read only where the winning value names no time
@Suite("Re-index — a volume's parse does each piece of work once (#2118)")
struct ReindexParseWorkTests {

    /// The fixture's volume.
    private static let volumeId = "frus1961-63v05"

    /// A volume of three documents and a preface. `d1` and `d2` print a source note; `d1`'s `<date>`
    /// names a time and `d2`'s a day alone; `d3` prints neither a note nor a `<date>`. The three carry
    /// the corpus's `frus:doc-dateTime-*` instants. The preface, front matter, prints a source note.
    private static let volumeXML = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0" xmlns:frus="http://history.state.gov/frus/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt>
          <publicationStmt><date>1998</date></publicationStmt>
          <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
          <text>
            <front>
              <div type="section" subtype="preface" xml:id="preface">
                <head>Preface</head>
                <note type="source">Source: Department of State, Central Files, 611.61/10–1062.</note>
                <p>The editors' preface.</p>
              </div>
            </front>
            <body>
              <div type="compilation" xml:id="comp1"><head>The Crisis</head>
                <div type="document" xml:id="d1" n="1"
                     frus:doc-dateTime-min="1962-10-21T23:17:00-05:00"
                     frus:doc-dateTime-max="1962-10-21T23:17:00-05:00">
                  <head>1. Telegram From the Department of State to the Embassy in the Soviet Union</head>
                  <note type="source">Source: Department of State, Central Files, 611.61/10–2262. Secret; Niact.</note>
                  <dateline><date when="1962-10-22T00:17:00-04:00">Washington, October 22, 1962, 12:17 a.m.</date></dateline>
                  <p>Body of the telegram.</p>
                </div>
                <div type="document" xml:id="d2" n="2"
                     frus:doc-dateTime-min="1962-10-22T00:00:00-05:00"
                     frus:doc-dateTime-max="1962-10-22T23:59:59-05:00">
                  <head>2. Memorandum for the Record</head>
                  <note type="source">Source: Kennedy Library, National Security Files, Countries Series, USSR. Confidential.</note>
                  <dateline><date when="1962-10-22">Washington, October 22, 1962.</date></dateline>
                  <p>Body of the memorandum.</p>
                </div>
                <div type="document" xml:id="d3" n="3"
                     frus:doc-dateTime-min="1962-10-23T00:00:00-05:00"
                     frus:doc-dateTime-max="1962-10-23T23:59:59-05:00">
                  <head>3. Editorial Note</head>
                  <p>Body of the note.</p>
                </div>
              </div>
            </body>
          </text>
        </TEI>
        """

    /// The fixture indexed into a new database under `dir`, with `tally` bound while it is.
    private func index(in dir: URL, counting tally: ParseWorkTally) async throws -> IndexingPipeline {
        let (pipeline, _) = try await makeTestPipeline(dir: dir)
        try Data(Self.volumeXML.utf8).write(
            to: dir.appendingPathComponent("volumes/\(Self.volumeId).xml"))
        try await ParseWorkTally.$current.withValue(tally) {
            try await pipeline.indexVolume(Self.volumeId)
        }
        return pipeline
    }

    /// A temporary directory for `body`, removed after it.
    private func withTempDir<T>(_ body: (URL) async throws -> T) async throws -> T {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ReindexParseWork-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        return try await body(dir)
    }

    @Test("Each source note is parsed once, and document_sources keeps a row for each")
    func eachSourceNoteIsParsedOnce() async throws {
        try await withTempDir { dir in
            let tally = ParseWorkTally()
            let pipeline = try await index(in: dir, counting: tally)
            #expect(tally.sourceNotesParsed == 3, """
                Parsed \(tally.sourceNotesParsed) notes for 3: d1's and d2's, each for decision 191's \
                seed and for `document_sources`, and the preface's, which seeds nothing, for \
                `document_sources` alone. The seed's parse serves the table.
                """)
            let keys = ["preface", "d1", "d2", "d3"].map { (volumeId: Self.volumeId, documentId: $0) }
            let rows = try await pipeline.documentSourcesByKey(keys)
            #expect(Set(rows.keys) == ["\(Self.volumeId)/preface", "\(Self.volumeId)/d1",
                                       "\(Self.volumeId)/d2"], """
                A row for each document whose note was parsed, front matter's included: \
                \(rows.keys.sorted())
                """)
            #expect(rows["\(Self.volumeId)/d1"]?.decimalClass == "611.61")
            #expect(rows["\(Self.volumeId)/preface"]?.decimalClass == "611.61")
        }
    }

    @Test("The date rule reads an instant only where a <date> names one")
    func anInstantIsReadOnlyWhereADateNamesOne() async throws {
        try await withTempDir { dir in
            let tally = ParseWorkTally()
            let pipeline = try await index(in: dir, counting: tally)
            #expect(tally.instantsRead == 4, """
                Read \(tally.instantsRead) values for 4: d1's `<date>` names a time, which is read on \
                each side with the corpus's instant. d2's names a day alone, so neither of its \
                instants needs reading, and d3 has no `<date>`.
                """)
            // The days the rule stores, unchanged by which value it reads first.
            let dates = try await pipeline.dateMetadataByDocumentKey(
                ["d1", "d2", "d3"].map { (volumeId: Self.volumeId, documentId: $0) })
            #expect(dates["\(Self.volumeId)/d1"]?.dateISO == "1962-10-22")
            #expect(dates["\(Self.volumeId)/d2"]?.dateISO == "1962-10-22")
            #expect(dates["\(Self.volumeId)/d3"]?.dateISO == "1962-10-23")
        }
    }

    @Test("The date rule keeps its formatters rather than building one for each value")
    func theDateRuleKeepsItsFormatters() async throws {
        try await withTempDir { dir in
            let tally = ParseWorkTally()
            _ = try await index(in: dir, counting: tally)
            #expect(tally.instantsRead > 0, "the fixture's d1 names a time on each side")
            #expect(tally.formattersBuilt <= 2, """
                Built \(tally.formattersBuilt) formatters to read \(tally.instantsRead) values. The \
                rule keeps two for the process, and builds them at most once.
                """)
        }
    }

    // MARK: The kept formatters read as the rule always read

    /// A value read as the rule read it before L91: through a formatter built for the read, with
    /// whole seconds, then with fractional seconds by the same formatter's options changed.
    private static func readThroughANewFormatter(_ raw: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        if let date = formatter.date(from: raw) { return date }
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: raw)
    }

    /// The corpus's one dated value padded with spaces, 42 of them, which the rule has always read.
    private static let paddedValue = String(repeating: " ", count: 42) + "1945-12-28T23:59:59-05:00"

    /// The corpus's shapes of `xs:dateTime`, each from its dated attributes, and the edges where a
    /// reader could part from the rule's: no offset, padding, a 60th second, nanoseconds, the basic
    /// format, a day past the month's end and the 24th hour.
    private static let values: [String] = [
        "1962-10-22T00:17:00-04:00", "1962-10-21T23:17:00-05:00", "1962-10-22T05:17:00Z",
        "1962-10-22T05:17:00.250Z", "1962-10-22T00:17:00.250-05:00",
        "1628-03-04T00:00:00-04:56", "1663-03-24T23:59:59-04:56", "1669-05-02T00:00:00",
        paddedValue,
        "1962-10-22T00:00:00-05:00 ", "1962-10-22T00:00:60Z", "1962-10-22T00:00:00.123456789Z",
        "19621022T000000Z", "1962-10-22T05:17-05:00", "1962-02-30T00:00:00-05:00",
        "1962-10-22T24:00:00-05:00", "1962-10-22T00:00:00+14:00", "1962-10-22t00:00:00Z", "T",
    ]

    @Test("The kept formatters read each value as a formatter built for it does")
    func theKeptFormattersReadAsANewOneDoes() {
        for value in Self.values {
            #expect(ISOInstantReader.shared.instant(value) == Self.readThroughANewFormatter(value),
                    "\(value.debugDescription)")
        }
        // The corpus's one padded value is an instant, as it always was, and a value with no offset
        // is none: the rule's own guard (#1326).
        #expect(ISOInstantReader.shared.instant(Self.paddedValue) != nil)
        #expect(ISOInstantReader.shared.instant("1669-05-02T00:00:00") == nil)
    }

    @Test("The kept formatters read from many tasks at once as from one")
    func theKeptFormattersReadFromManyTasksAtOnce() async {
        // The Mac parses four volumes at once, each through the one reader.
        let expected = Self.values.map(Self.readThroughANewFormatter)
        let rounds = 40
        let results = await withTaskGroup(of: [Date?].self) { group in
            for _ in 0..<8 {
                group.addTask {
                    (0..<rounds).flatMap { _ in Self.values.map { ISOInstantReader.shared.instant($0) } }
                }
            }
            var all: [[Date?]] = []
            for await result in group { all.append(result) }
            return all
        }
        #expect(results.count == 8)
        for result in results {
            #expect(result == Array((0..<rounds).map { _ in expected }.joined()))
        }
    }

    // MARK: The day, whichever value is read first

    @Test("The same day is stored whichever of the two values is read first",
          arguments: [
            // The corpus's instant and the `<date>`'s name one moment: the `<date>`'s day.
            ("1962-10-21T23:17:00-05:00", "1962-10-22T00:17:00-04:00", "1962-10-22"),
            ("1962-10-24T23:30:00-05:00", "1962-10-25T00:30:00-04:00", "1962-10-25"),
            ("1952-08-07T03:00:00-05:00", "1952-08-06T22:00:00-10:00", "1952-08-06"),
            ("1962-10-22T05:17:00.250Z", "1962-10-22T00:17:00.250-05:00", "1962-10-22"),
            // Two moments, or a value that is no instant: no day, and the caller's own rule.
            ("1962-10-21T23:17:00-05:00", "1962-10-22T01:17:00-04:00", nil),
            ("1962-10-21T23:17:00-05:00", "1962-10-22", nil),
            ("1962-10-21T23:17:00-05:00", "1962-10-22T04:17:00", nil),
            ("1962-10-21", "1962-10-22T00:17:00-04:00", nil),
            ("1962-10-21T23:17:00", "1962-10-22T00:17:00-04:00", nil),
          ] as [(String, String, String?)])
    func theSameDayWhicheverIsReadFirst(instant: String, attribute: String, day: String?) {
        #expect(IndexingPipeline.sameInstantDay(instant: instant, attribute: attribute) == day)
    }

    @Test("A missing value names no day")
    func aMissingValueNamesNoDay() {
        #expect(IndexingPipeline.sameInstantDay(instant: nil, attribute: "1962-10-22T00:17:00-04:00") == nil)
        #expect(IndexingPipeline.sameInstantDay(instant: "1962-10-21T23:17:00-05:00", attribute: nil) == nil)
    }

    // MARK: A bound's day (#2257, index version 79)

    @Test("A bound is read only where the winning value names no time, and only a bound that names one")
    func aBoundIsReadOnlyWhereTheValueNamesNoTime() {
        // `frus1872p2v5` d108's start: the corpus's value, and its `<date>`'s `notBefore`, one moment.
        let instant = "1861-12-31T23:56:00-05:00"
        let bound = "1862-01-01T00:00:00-04:56"
        let cases: [(attribute: String, bounds: [String?], day: String?, reads: Int)] = [
            // A year whose bound names the corpus's moment: the bound's day, from its value and the corpus's.
            ("1862", [bound, nil], "1862-01-01", 2),
            ("1862", [nil, bound], "1862-01-01", 2),
            // A value that names a time is `sameInstantDay`'s alone, and its bounds are never read.
            ("1862-01-01T00:00:00-04:56", [bound], nil, 0),
            // A bound with no time, or none, names no moment and costs no read.
            ("1862", ["1862-01-01", nil], nil, 0),
            // A bound naming another moment is read, and gives no day.
            ("1862-07", ["1862-07-01T00:00:00-04:32"], nil, 2),
        ]
        for c in cases {
            let tally = ParseWorkTally()
            let day = ParseWorkTally.$current.withValue(tally) {
                IndexingPipeline.sameInstantBoundDay(instant: instant, attribute: c.attribute, bounds: c.bounds)
            }
            #expect(day == c.day && tally.instantsRead == c.reads, """
                \(c.attribute) with \(c.bounds.map { $0 ?? "nil" }): \(day ?? "nil") after \(tally.instantsRead) \
                reads, where \(c.day ?? "nil") after \(c.reads) was expected.
                """)
        }
    }
}
