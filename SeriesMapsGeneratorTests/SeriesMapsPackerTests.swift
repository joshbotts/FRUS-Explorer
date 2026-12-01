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

import CryptoKit
import Foundation
import SemanticVectorsKit
import Testing
@testable import SeriesMapsGeneratorCore

/// The tool's data for a fixture corpus, written as `tools/series-maps/maps_export.py` writes it.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
struct ToolDataFixture {

    /// Twelve rows in three volumes, a run of ids, a lettered id and a volume of other ids.
    static let vectorIndex: SemanticVectorIndex = {
        let volumes = [
            SemanticVectorsArtifacts.VolumeEntry(
                volumeID: "volA", rowOffset: 0, documentCount: 4,
                idSegments: DocumentIDSegments.encode(["d1", "d2", "d3", "d4"])),
            SemanticVectorsArtifacts.VolumeEntry(
                volumeID: "volB", rowOffset: 4, documentCount: 5,
                idSegments: DocumentIDSegments.encode(["d372", "d373", "d373a", "d374", "d375"])),
            SemanticVectorsArtifacts.VolumeEntry(
                volumeID: "volC", rowOffset: 9, documentCount: 3,
                idSegments: DocumentIDSegments.encode(["appA", "s05sub04", "d1"])),
        ]
        return SemanticVectorIndex(file: SemanticVectorsArtifacts.Index(
            schema: 1, generated: "2026-10-15", provenance: ToolDataFixture.provenance,
            harvestGenerated: "2026-10-15T06:55:14", harvestScriptSHA256: "abc",
            documentCount: 12, volumes: volumes, subseries: ["s1"],
            retrieval: SemanticVectorsArtifacts.Index.Retrieval(
                rerankPool: 800, measuredRecallAt10: 0.7, measuredBy: "fixture")))
    }()

    /// The fixture's vector provenance.
    static let provenance = SemanticVectorsArtifacts.Provenance(
        model: "fixture-model", modelFileSHA256: String(repeating: "b", count: 64),
        nativeDims: 16, shippingDims: 8, chunkChars: 3200, overlapChars: 480,
        prefix: "title: none | text: ", pooling: "fixture", quantization: "fixture")

    /// The map the fixture's data was made for.
    static func mapIndex(generated: String = "2026-10-15") -> SemanticMapArtifacts.MapIndex {
        SemanticMapArtifacts.MapIndex(
            schema: 1, generated: generated, provenanceDigest: provenance.digestHex, documentCount: 12,
            gridExtent: 30_000,
            layout: SemanticMapArtifacts.MapIndex.Layout(
                method: "fixture", sourceDims: 8, neighbors: 15, minDist: 0.1, seed: 1,
                clustering: "fixture", unclusteredCount: 0, labelSampling: "fixture"),
            clusters: [])
    }

    /// The rows' keys as the index decodes them.
    static var keys: [(volumeID: String, documentID: String)] {
        SeriesMapArtifacts.rowKeys(of: vectorIndex) ?? []
    }

    /// Each row's first and last day: a single day, a span, one before 1860 and one undated.
    var dates: [(Int32, Int32)] = (0..<12).map { row in
        switch row {
        case 3: return (-9_000, -8_700)                                    // a span
        case 7: return (SeriesMapArtifacts.undatedDay, SeriesMapArtifacts.undatedDay)
        case 10: return (-45_000, -45_000)                                 // 1846
        default: return (-8_930 + Int32(row), -8_930 + Int32(row))
        }
    }
    /// The links as the tool writes them, in its own order: citing row, cited row, kind.
    var links: [(UInt32, UInt32, UInt32)] = [
        (5, 0, 1), (0, 1, 0), (1, 2, 0), (4, 6, 0), (9, 0, 0), (2, 1, 1),
    ]
    /// Each row's place in the image's pixels.
    var positions: [(Double, Double)] = (0..<12).map { row in
        (1_920 + Double(row) * 70, 1_118 - Double(row) * 70)
    }
    /// The keys the tool believed each row had.
    var toolKeys: [(volumeID: String, documentID: String)] = ToolDataFixture.keys
    /// The map the tool read.
    var mapGenerated = "2026-10-15"
    /// A change to the metadata after the counts are taken.
    var editMeta: (inout [String: Any]) -> Void = { _ in }

    /// Writes the four files into a new folder, the metadata last, as the tool does.
    /// - Returns: The folder.
    func write() throws -> URL {
        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("series-data-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var datesData = Data(), linksData = Data(), positionsData = Data()
        for (first, last) in dates {
            withUnsafeBytes(of: first.littleEndian) { datesData.append(contentsOf: $0) }
            withUnsafeBytes(of: last.littleEndian) { datesData.append(contentsOf: $0) }
        }
        for (source, target, kind) in links {
            for value in [source, target, kind] {
                withUnsafeBytes(of: value.littleEndian) { linksData.append(contentsOf: $0) }
            }
        }
        for (x, y) in positions {
            withUnsafeBytes(of: x.bitPattern.littleEndian) { positionsData.append(contentsOf: $0) }
            withUnsafeBytes(of: y.bitPattern.littleEndian) { positionsData.append(contentsOf: $0) }
        }
        var files: [String: Any] = [:]
        for (name, data) in [("dates.i32", datesData), ("links.u32", linksData), ("positions.f64", positionsData)] {
            try data.write(to: directory.appendingPathComponent(name))
            files[name] = ["bytes": data.count,
                           "sha256": SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()]
                as [String: Any]
        }
        let single = dates.filter { $0.0 != SeriesMapArtifacts.undatedDay && $0.0 == $0.1 }
        let keys = Self.keys
        let within = links.filter {
            Int($0.0) < keys.count && Int($0.1) < keys.count && keys[Int($0.0)].volumeID == keys[Int($0.1)].volumeID
        }.count
        let linked = Set(links.flatMap { [$0.0, $0.1] }).count
        let footnotes = links.filter { $0.2 == 0 }.count
        var meta: [String: Any] = [
            "schema": 1, "generated": "2026-12-01", "corpusCommit": "216cdb76", "rowCount": 12,
            "rowKeysSHA256": SeriesMapArtifacts.hex(SeriesMapArtifacts.rowKeysDigest(toolKeys)),
            "map": ["provenanceDigest": Self.provenance.digestHex, "generated": mapGenerated,
                    "documentCount": 12] as [String: Any],
            "geometry": ["centreX": 1_920.0, "centreY": 1_118.0, "outerRadius": 934.0],
            "files": files,
            "dates": ["rule": "fixture", "singleDay": single.count,
                      "span": dates.filter { $0.0 != $0.1 }.count,
                      "undated": dates.filter { $0.0 == SeriesMapArtifacts.undatedDay }.count,
                      "firstDay": SeriesMapArtifacts.isoDay(single.map(\.0).min() ?? 0),
                      "lastDay": SeriesMapArtifacts.isoDay(single.map(\.0).max() ?? 0)] as [String: Any],
            "links": ["rule": "fixture", "total": links.count, "footnotes": footnotes,
                      "text": links.count - footnotes, "withinVolumes": within,
                      "betweenVolumes": links.count - within, "linkedDocuments": linked,
                      "funnel": ["documentEdges": 4]] as [String: Any],
            "layout": ["method": "fixture", "seed": 18_610_810, "gridExtent": 30_000,
                       // Rows 0, 1, 2, 5 and 9 are one web; rows 4 and 6 a group of two.
                       "centralWeb": 5, "smallerGroups": 1, "smallerGroupDocuments": linked - 5,
                       "unlinked": 12 - linked] as [String: Any],
        ]
        editMeta(&meta)
        try JSONSerialization.data(withJSONObject: meta)
            .write(to: directory.appendingPathComponent(SeriesMapsPacker.metaFile))
        return directory
    }

    /// Packs the data against the fixture's index and a map.
    func pack(map: SemanticMapArtifacts.MapIndex = ToolDataFixture.mapIndex()) throws -> SeriesMapsPacker.Output {
        try SeriesMapsPacker.pack(dataDir: write(), vectorIndex: Self.vectorIndex, mapIndex: map)
    }
}

/// The packer (#2119, row L76): its round trip through the kit's readers, and its refusals.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
@Suite("SeriesMapsPacker")
struct SeriesMapsPackerTests {

    /// Writes a pack's four files and loads them through the kit, as the app does.
    private static func load(_ output: SeriesMapsPacker.Output) throws -> SeriesBundledMaps {
        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("series-pack-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let urls = ["series-maps-index.json", "series-dates.bin", "series-links.bin", "series-layout.bin"]
            .map { directory.appendingPathComponent($0) }
        try output.indexJSON().write(to: urls[0])
        try output.dates.write(to: urls[1])
        try output.links.write(to: urls[2])
        try output.layout.write(to: urls[3])
        return try SeriesBundledMaps(indexAt: urls[0], datesAt: urls[1], linksAt: urls[2],
                                     layoutAt: urls[3], mapIndex: ToolDataFixture.mapIndex())
    }

    @Test("A pack reads back through the kit: every day, every link in order, every place")
    func roundTrip() throws {
        let fixture = ToolDataFixture()
        let output = try fixture.pack()
        let maps = try Self.load(output)

        #expect((0..<12).compactMap { maps.dates.range(at: $0) }
                == fixture.dates.map { SeriesMapArtifacts.DayRange(first: $0.0, last: $0.1) })
        // Footnotes first, each block by citing row, then cited row.
        #expect((0..<maps.links.linkCount).compactMap { maps.links.link(at: $0) } == [
            SeriesMapArtifacts.Link(source: 0, target: 1, kind: .footnote),
            SeriesMapArtifacts.Link(source: 1, target: 2, kind: .footnote),
            SeriesMapArtifacts.Link(source: 4, target: 6, kind: .footnote),
            SeriesMapArtifacts.Link(source: 9, target: 0, kind: .footnote),
            SeriesMapArtifacts.Link(source: 2, target: 1, kind: .text),
            SeriesMapArtifacts.Link(source: 5, target: 0, kind: .text),
        ])
        #expect(maps.links.footnoteCount == 4)
        // The image's centre is the grid's origin, its rim the grid's extent, and up is up.
        let step = 70 * 30_000 / 934.0
        for row in 0..<12 {
            let expected = SeriesMapArtifacts.Position(
                x: Int16((Double(row) * step).rounded()), y: Int16((Double(row) * step).rounded()))
            #expect(maps.layout.position(at: row) == expected, "row \(row)")
        }
        #expect(maps.index.mapLayoutIdentity == ToolDataFixture.mapIndex().layoutIdentity)
        #expect(maps.index.rowKeysSHA256
                == SeriesMapArtifacts.hex(SeriesMapArtifacts.rowKeysDigest(ToolDataFixture.keys)))
        #expect(maps.index.files["series-links.bin"]?.bytes == output.links.count)
        #expect(maps.index.dates.singleDay == 10 && maps.index.dates.span == 1 && maps.index.dates.undated == 1)
    }

    @Test("A pack is the same bytes every time")
    func packsAreReproducible() throws {
        let first = try ToolDataFixture().pack()
        let second = try ToolDataFixture().pack()
        #expect(first.dates == second.dates && first.links == second.links && first.layout == second.layout)
        #expect(try first.indexJSON() == second.indexJSON())
    }

    /// Packs a fixture that must be refused, and returns what it threw.
    private static func refusal(_ fixture: ToolDataFixture) -> SeriesMapsPacker.PackError? {
        #expect(throws: SeriesMapsPacker.PackError.self) { try fixture.pack() }
    }

    /// The tool placed row 1's and row 2's documents the other way round: its digest of the keys it
    /// placed is not the index's, and every day, link and place of the two would be the other's.
    @Test("Data keyed in another row order is refused")
    func anotherRowOrderIsRefused() {
        var fixture = ToolDataFixture()
        fixture.toolKeys.swapAt(1, 2)
        guard case .otherRowOrder? = Self.refusal(fixture) else {
            Issue.record("expected otherRowOrder")
            return
        }
    }

    @Test("Data made for another map is refused, naming both")
    func anotherMapIsRefused() {
        var fixture = ToolDataFixture()
        fixture.mapGenerated = "2026-09-09"
        let digest = ToolDataFixture.provenance.digestHex
        #expect(Self.refusal(fixture) == .otherMap(data: "\(digest):2026-09-09:12",
                                                   bundled: "\(digest):2026-10-15:12"))
    }

    @Test("A data file that is not the one the metadata describes is refused")
    func aChangedFileIsRefused() throws {
        let directory = try ToolDataFixture().write()
        let url = directory.appendingPathComponent("dates.i32")
        var data = try Data(contentsOf: url)
        data[0] ^= 1
        try data.write(to: url)
        let thrown = #expect(throws: SeriesMapsPacker.PackError.self) {
            try SeriesMapsPacker.pack(dataDir: directory, vectorIndex: ToolDataFixture.vectorIndex,
                                      mapIndex: ToolDataFixture.mapIndex())
        }
        guard case .fileMismatch("dates.i32", _)? = thrown else {
            Issue.record("expected fileMismatch on dates.i32, got \(String(describing: thrown))")
            return
        }
    }

    @Test("A record that is not one is refused: a self-citation, a pair twice, a backward range, a stray row")
    func badRecordsAreRefused() {
        var selfCitation = ToolDataFixture()
        selfCitation.links.append((3, 3, 0))
        var twice = ToolDataFixture()
        twice.links.append((0, 1, 1))                 // a footnote's link listed again as the text's
        var backward = ToolDataFixture()
        backward.dates[0] = (-8_000, -8_001)
        var stray = ToolDataFixture()
        stray.links.append((12, 0, 0))
        var outside = ToolDataFixture()
        outside.positions[0] = (1_920 + 1_100, 1_118)  // past the rim, past the grid
        for (name, fixture) in [("self-citation", selfCitation), ("twice", twice), ("backward", backward),
                                ("stray", stray), ("outside", outside)] {
            guard case .badRecord? = Self.refusal(fixture) else {
                Issue.record("expected badRecord for \(name)")
                continue
            }
        }
    }

    @Test("Counts that disagree with the tool's are refused")
    func countsAreHeldToTheTools() {
        var fixture = ToolDataFixture()
        fixture.editMeta = { meta in
            var links = meta["links"] as? [String: Any] ?? [:]
            links["footnotes"] = 5
            links["text"] = 1
            meta["links"] = links
        }
        #expect(Self.refusal(fixture) == .countMismatch("the data gives 4 footnote links, the tool counted 5"))
    }
}
