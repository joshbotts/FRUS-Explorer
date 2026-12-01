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
@testable import SemanticVectorsKit

/// The series maps' formats (#2119, row L76): the day arithmetic, each binary's round trip through
/// its reader, and the set's refusals.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
@Suite("SemanticVectorsKit — the series maps' files")
struct SeriesMapArtifactsTests {

    /// A rows' keys digest for fixtures.
    private static let digest = Data((0..<32).map { UInt8($0) })

    // MARK: Days

    /// Python's own numbers (`date.fromisoformat(s).toordinal() - date(1970, 1, 1).toordinal()`),
    /// which the tool writes, read back by the kit's arithmetic: a leap day, the century that is
    /// not a leap year, and the days the series' figures name.
    @Test("A day's number is Python's, both ways")
    func daysArePythons() {
        let python: [(String, Int32)] = [
            ("1970-01-01", 0), ("1860-01-01", -40_177), ("1945-07-21", -8_930), ("1945-07-25", -8_926),
            ("1991-11-20", 7_993), ("1900-02-28", -25_509), ("1900-03-01", -25_508),
            ("2000-02-29", 11_016), ("1776-07-04", -70_672),
        ]
        for (iso, number) in python {
            let parts = iso.split(separator: "-").compactMap { Int($0) }
            #expect(SeriesMapArtifacts.day(year: parts[0], month: parts[1], day: parts[2]) == number, "\(iso)")
            #expect(SeriesMapArtifacts.isoDay(number) == iso)
        }
    }

    @Test("Every day from 1700 to 2100 reads back as itself")
    func everyDayRoundTrips() {
        let start = SeriesMapArtifacts.day(year: 1700, month: 1, day: 1)
        let end = SeriesMapArtifacts.day(year: 2100, month: 12, day: 31)
        var previous: (year: Int, month: Int, day: Int)?
        var wrong: [Int32] = []
        for number in start...end {
            let civil = SeriesMapArtifacts.civil(number)
            if SeriesMapArtifacts.day(year: civil.year, month: civil.month, day: civil.day) != number {
                wrong.append(number)
            }
            // A day other than the first follows the day before it in the same month.
            if let previous, civil.day != 1, civil.day != previous.day + 1 || civil.month != previous.month {
                wrong.append(number)
            }
            previous = civil
        }
        #expect(wrong.isEmpty, "days that do not read back: \(wrong.prefix(5))")
        #expect(end - start + 1 == 146_462, "400 years and a year of days, 97 leap days in each 400")
    }

    // MARK: Round trips

    @Test("The dates binary reads back row for row, an undated row included")
    func datesRoundTrip() throws {
        let ranges = [SeriesMapArtifacts.DayRange(first: -8_930, last: -8_930),
                      SeriesMapArtifacts.DayRange(first: -9_000, last: -8_700),
                      .undated]
        let dates = try SeriesDates(data: SeriesMapArtifacts.datesBinary(
            ranges: ranges, rowKeysDigest: Self.digest))
        #expect(dates.rowCount == 3)
        #expect(dates.rowKeysDigest == Self.digest)
        #expect((0..<3).compactMap { dates.range(at: $0) } == ranges)
        #expect(dates.range(at: 3) == nil)
        #expect(dates.range(at: 0)?.isSingleDay == true)
        #expect(dates.range(at: 1)?.isSingleDay == false)
        #expect(dates.range(at: 2)?.isDated == false)
        var seen: [SeriesMapArtifacts.DayRange] = []
        dates.forEachRange { _, range in seen.append(range) }
        #expect(seen == ranges)
    }

    @Test("The links binary reads back in its order, footnotes first, with its counts")
    func linksRoundTrip() throws {
        let links = [SeriesMapArtifacts.Link(source: 0, target: 1, kind: .footnote),
                     SeriesMapArtifacts.Link(source: 2, target: 0, kind: .footnote),
                     SeriesMapArtifacts.Link(source: 1, target: 2, kind: .text)]
        let read = try SeriesLinks(data: SeriesMapArtifacts.linksBinary(
            links: links, rowCount: 3, rowKeysDigest: Self.digest))
        #expect(read.linkCount == 3 && read.footnoteCount == 2 && read.textCount == 1)
        #expect((0..<3).compactMap { read.link(at: $0) } == links)
        let pairs: [UInt32] = read.withPairs { pointer, count in
            (0..<count * 2).map { pointer.loadUnaligned(fromByteOffset: $0 * 4, as: UInt32.self).littleEndian }
        }
        #expect(pairs == [0, 1, 2, 0, 1, 2])
    }

    @Test("The layout binary reads back row for row, with the map's grid extent")
    func layoutRoundTrip() throws {
        let positions = [SeriesMapArtifacts.Position(x: -30_000, y: 30_000),
                         SeriesMapArtifacts.Position(x: 12, y: -7)]
        let layout = try SeriesLayout(data: SeriesMapArtifacts.layoutBinary(
            positions: positions, rowKeysDigest: Self.digest))
        #expect(layout.rowCount == 2 && layout.gridExtent == SeriesMapArtifacts.gridExtent)
        #expect((0..<2).compactMap { layout.position(at: $0) } == positions)
    }

    // MARK: Refusals

    @Test("A binary is refused for another magic, another version, a short length or a stray row")
    func binariesRefuseWhatTheyAreNot() throws {
        let dates = SeriesMapArtifacts.datesBinary(ranges: [.undated], rowKeysDigest: Self.digest)
        #expect(throws: SemanticUnavailable.self) { try SeriesLinks(data: dates) }
        var version = dates
        version[4] = 9
        #expect(throws: SemanticUnavailable.self) { try SeriesDates(data: version) }
        #expect(throws: SemanticUnavailable.self) { try SeriesDates(data: dates.dropLast()) }
        // A link to row 5 of three rows would read past a renderer's buffer.
        var stray = SeriesMapArtifacts.linksBinary(
            links: [SeriesMapArtifacts.Link(source: 0, target: 1, kind: .text)], rowCount: 3,
            rowKeysDigest: Self.digest)
        stray[SeriesMapArtifacts.headerBytes + 4] = 5
        #expect(throws: SemanticUnavailable.malformedArtifact(
            "series-links.bin's link 0 names a row past its 3 rows")) { try SeriesLinks(data: stray) }
    }

    /// The map the fixture set was made for.
    private static func mapIndex(generated: String = "2026-10-15", documents: Int = 3)
        -> SemanticMapArtifacts.MapIndex {
        SemanticMapArtifacts.MapIndex(
            schema: 1, generated: generated, provenanceDigest: String(repeating: "a", count: 64),
            documentCount: documents, gridExtent: 30_000,
            layout: SemanticMapArtifacts.MapIndex.Layout(
                method: "fixture", sourceDims: 8, neighbors: 15, minDist: 0.1, seed: 1,
                clustering: "fixture", unclusteredCount: 0, labelSampling: "fixture"),
            clusters: [])
    }

    /// A set of the four files in a folder of its own, made for ``mapIndex(generated:documents:)``.
    private static func set(linksDigest: Data = digest, footnotes: Int = 1) throws -> [URL] {
        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("series-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let links = [SeriesMapArtifacts.Link(source: 0, target: 1, kind: .footnote),
                     SeriesMapArtifacts.Link(source: 1, target: 2, kind: .text)]
        let files: [(String, Data)] = [
            ("series-dates.bin", SeriesMapArtifacts.datesBinary(
                ranges: [.undated, .undated, .undated], rowKeysDigest: digest)),
            ("series-links.bin", SeriesMapArtifacts.linksBinary(
                links: links, rowCount: 3, rowKeysDigest: linksDigest)),
            ("series-layout.bin", SeriesMapArtifacts.layoutBinary(
                positions: Array(repeating: SeriesMapArtifacts.Position(x: 0, y: 0), count: 3),
                rowKeysDigest: digest)),
        ]
        for (name, data) in files { try data.write(to: directory.appendingPathComponent(name)) }
        let index = SeriesMapArtifacts.Index(
            schema: 1, generated: "2026-12-01", corpusCommit: "216cdb76",
            mapLayoutIdentity: mapIndex().layoutIdentity, rowCount: 3,
            rowKeysSHA256: SeriesMapArtifacts.hex(digest), files: [:],
            dates: .init(rule: "fixture", singleDay: 0, span: 0, undated: 3, firstDay: "", lastDay: ""),
            links: .init(rule: "fixture", total: 2, footnotes: footnotes, text: 2 - footnotes,
                         withinVolumes: 2, betweenVolumes: 0, linkedDocuments: 3, funnel: [:]),
            layout: .init(method: "fixture", seed: 1, gridExtent: 30_000, centralWeb: 3,
                          smallerGroups: 0, smallerGroupDocuments: 0, unlinked: 0))
        let indexURL = directory.appendingPathComponent("series-maps-index.json")
        try JSONEncoder().encode(index).write(to: indexURL)
        return [indexURL] + files.map { directory.appendingPathComponent($0.0) }
    }

    /// Loads a set against a map.
    private static func load(_ urls: [URL],
                             map: SemanticMapArtifacts.MapIndex = mapIndex()) throws -> SeriesBundledMaps {
        try SeriesBundledMaps(indexAt: urls[0], datesAt: urls[1], linksAt: urls[2], layoutAt: urls[3],
                              mapIndex: map)
    }

    @Test("The set loads beside the map it was made for")
    func theSetLoads() throws {
        let maps = try Self.load(try Self.set())
        #expect(maps.links.linkCount == 2 && maps.dates.rowCount == 3 && maps.layout.rowCount == 3)
        #expect(maps.index.mapLayoutIdentity == Self.mapIndex().layoutIdentity)
    }

    @Test("A missing file is no artifact")
    func aMissingFileIsNoArtifact() throws {
        for missing in 0..<4 {
            var urls = try Self.set()
            urls[missing] = urls[missing].deletingLastPathComponent().appendingPathComponent("absent")
            #expect(throws: SemanticUnavailable.noArtifact) { try Self.load(urls) }
        }
    }

    /// The map relaid on another day is another map, whose rows the files may not share.
    @Test("Beside another map the set is refused, naming both identities")
    func anotherMapIsRefused() throws {
        let other = Self.mapIndex(generated: "2026-12-24")
        #expect(throws: SemanticUnavailable.provenanceMismatch(
            expected: other.layoutIdentity, found: Self.mapIndex().layoutIdentity)) {
            try Self.load(try Self.set(), map: other)
        }
    }

    @Test("Files of two packs, or counts the index does not give, are refused")
    func mixedSetsAreRefused() throws {
        #expect(throws: SemanticUnavailable.malformedArtifact(
            "series-links.bin was packed against other rows than the index: they come from two packs")) {
            try Self.load(try Self.set(linksDigest: Data(repeating: 7, count: 32)))
        }
        #expect(throws: SemanticUnavailable.self) { try Self.load(try Self.set(footnotes: 2)) }
    }
}
