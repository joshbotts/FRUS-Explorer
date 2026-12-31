// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import Foundation
import Testing
@testable import FRUSExplorer

/// The days the Research rail opens Chronology on for a document (row L147, #2276):
/// `ChronologyAroundDocument`, over its two days and over a real index.
///
/// Version history:
///   1.0 — 2026-12-18 (row L147, #2276): initial suite
@Suite("The rail's Chronology: a document's days and a week either side (row L147)")
struct ChronologyAroundDocumentTests {

    /// The range a document's days give, as Chronology's two days.
    private func range(_ first: String, _ last: String?) -> [String?]? {
        ChronologyAroundDocument.parameters(firstISO: first, lastISO: last).map { [$0.startDay, $0.endDay] }
    }

    @Test("A document dated to one day opens a week before it to a week after it")
    func oneDay() {
        // frus1961-63v06/d1, Khrushchev's message to the President-elect, as the index dates it.
        #expect(range("1960-11-09", "1960-11-09") == ["1960-11-02", "1960-11-16"])
        // A document with no last day is dated to its first.
        #expect(range("1960-11-09", nil) == ["1960-11-02", "1960-11-16"])
    }

    @Test("The week crosses a month's and a year's end, and a leap day")
    func calendarEdges() {
        #expect(range("1962-01-01", nil) == ["1961-12-25", "1962-01-08"])
        #expect(range("1964-03-03", nil) == ["1964-02-25", "1964-03-10"])
        #expect(range("1963-03-03", nil) == ["1963-02-24", "1963-03-10"])
    }

    @Test("A document dated to a span keeps the whole span, with a week either side (decision 1049)")
    func span() {
        // An editorial note of the Cuban missile crisis's volume, which the corpus dates by the volume's years.
        #expect(range("1962-10-01", "1963-12-20") == ["1962-09-24", "1963-12-27"])
        // A span's days given in the wrong order are read in order.
        #expect(range("1962-10-28", "1962-10-22") == ["1962-10-15", "1962-11-04"])
    }

    @Test("A first day that is not a day gives no range; a last day that is not one is read as the first")
    func notADay() {
        #expect(range("", nil) == nil)
        #expect(range("1962-13-01", nil) == nil)
        #expect(range("undated", "1962-01-01") == nil)
        #expect(range("1962-01-01", "") == ["1961-12-25", "1962-01-08"])
        // A longer stamp is read to its tenth character, as Chronology reads one.
        #expect(range("1962-01-01T12:00:00-05:00", nil) == ["1961-12-25", "1962-01-08"])
    }

    @Test("Read from an index: a dated document has its week, an undated one and an unindexed one have none")
    func fromTheIndex() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ChronologyAroundDocumentTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let (pipeline, _) = try await makeTestPipeline(dir: dir)
        // Dated as the browse fixture's first document is, by its dateline alone; and one with no date at all.
        try Self.volumeXML(documents: [
            ("d1", "<head>Telegram</head><dateline>Washington, January 1, 1962</dateline><p>Text.</p>"),
            ("d2", "<head>Memorandum</head><p>No date anywhere in it.</p>")
        ]).write(to: dir.appendingPathComponent("volumes/frus1961-63v06.xml"), atomically: true, encoding: .utf8)
        try await pipeline.indexVolume("frus1961-63v06")

        let dated = try await ChronologyAroundDocument.parameters(volumeID: "frus1961-63v06", documentID: "d1",
                                                                  in: pipeline)
        #expect(dated == ChronologyParameters(startDay: "1961-12-25", endDay: "1962-01-08"))
        #expect(try await ChronologyAroundDocument.parameters(volumeID: "frus1961-63v06", documentID: "d2",
                                                              in: pipeline) == nil)
        #expect(try await ChronologyAroundDocument.parameters(volumeID: "frus1964-68v01", documentID: "d1",
                                                              in: pipeline) == nil)

        // Row L210: and one whose date can't be read has no answer, which isn't the same as having no date.
        let damaged = dir.appendingPathComponent("damaged.sqlite")
        try DamagedIndexFile.make(from: dir.appendingPathComponent("test.sqlite"), at: damaged, ruining: "document_dates", withItsIndexes: true)
        let failing = try IndexingPipeline(readingIndexAt: damaged, fts5Store: try FTS5Store(readingDatabaseAt: damaged), resources: .none,
                                           volumesDirectory: dir.appendingPathComponent("volumes"))
        await #expect(throws: IndexingError.self) {
            try await ChronologyAroundDocument.parameters(volumeID: "frus1961-63v06", documentID: "d1", in: failing)
        }
    }

    /// A volume of the given documents, in one compilation.
    private static func volumeXML(documents: [(id: String, body: String)]) -> String {
        let blocks = documents.map { "<div type=\"document\" xml:id=\"\($0.id)\">\($0.body)</div>" }
            .joined(separator: "\n")
        return """
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0" xmlns:frus="http://history.state.gov/frus/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>frus1961-63v06</title></titleStmt>
              <publicationStmt><date>1996</date></publicationStmt>
              <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
              <text><body><div type="compilation" xml:id="comp1">
              \(blocks)
              </div></body></text>
            </TEI>
            """
    }
}
