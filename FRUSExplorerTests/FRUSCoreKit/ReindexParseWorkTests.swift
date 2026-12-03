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
/// Version history:
///   1.0 — L91 (#2118): initial implementation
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
}
