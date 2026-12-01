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
import FRUSCoreKit
import Foundation
import SemanticVectorsKit
import Testing
@testable import SeriesMapsGeneratorCore

/// The committed series maps' files (#2119, row L76), checked from the repository alone: against the
/// bundled map and vectors they were packed for, against their own records, and against the figures
/// the tool printed on the run that drew the website's images.
///
/// A relayout of the map, a re-harvested volume or a tool run whose files were not all committed
/// fails here, as `SemanticMapCommittedTests` fails for the map.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
@Suite("SeriesMaps — the committed files")
struct SeriesMapsCommittedTests {

    /// The repository's root.
    static let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    /// `FRUSExplorer/Resources`.
    static let resources = root.appendingPathComponent("FRUSExplorer/Resources")

    /// A bundled file's URL.
    static func resource(_ name: String) -> URL { resources.appendingPathComponent(name) }

    /// The committed index.
    static func index() throws -> SeriesMapArtifacts.Index {
        try JSONDecoder().decode(SeriesMapArtifacts.Index.self,
                                 from: Data(contentsOf: resource("series-maps-index.json")))
    }

    /// The committed vector index.
    static func vectorIndex() throws -> SemanticVectorIndex {
        SemanticVectorIndex(file: try JSONDecoder().decode(
            SemanticVectorsArtifacts.Index.self, from: Data(contentsOf: resource("semantic-vectors-index.json"))))
    }

    /// The committed map index.
    static func mapIndex() throws -> SemanticMapArtifacts.MapIndex {
        try JSONDecoder().decode(SemanticMapArtifacts.MapIndex.self,
                                 from: Data(contentsOf: resource("semantic-map-index.json")))
    }

    /// The committed set, loaded as the app loads it.
    static func maps() throws -> SeriesBundledMaps {
        try SeriesBundledMaps(
            indexAt: resource("series-maps-index.json"), datesAt: resource("series-dates.bin"),
            linksAt: resource("series-links.bin"), layoutAt: resource("series-layout.bin"),
            mapIndex: mapIndex())
    }

    /// The tool's figures from the run that drew the images.
    static func figures() throws -> [String: Any] {
        let data = try Data(contentsOf: root.appendingPathComponent("Planning/series-maps/figures.json"))
        return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    @Test("The files are in the bundled vectors' rows and name the bundled map")
    func filesAgreeWithTheMap() throws {
        let index = try Self.index()
        let vectors = try Self.vectorIndex()
        let keys = try #require(SeriesMapArtifacts.rowKeys(of: vectors))
        #expect(index.rowKeysSHA256 == SeriesMapArtifacts.hex(SeriesMapArtifacts.rowKeysDigest(keys)))
        #expect(index.mapLayoutIdentity == (try Self.mapIndex()).layoutIdentity)
        #expect(index.rowCount == vectors.documentCount)
        #expect(index.schema == SeriesMapArtifacts.indexSchema)
        _ = try Self.maps()
    }

    @Test("Each binary is the one the index records, by length and SHA-256: the files of one pack")
    func binariesAreTheIndexs() throws {
        let index = try Self.index()
        #expect(index.files.keys.sorted() == ["series-dates.bin", "series-layout.bin", "series-links.bin"])
        for (name, record) in index.files {
            let data = try Data(contentsOf: Self.resource(name))
            #expect(data.count == record.bytes, "\(name)")
            #expect(SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined() == record.sha256,
                    "\(name)")
        }
    }

    /// The index and `figures.json` come from the same run: the same stamp and the same corpus.
    @Test("The files and the website's images come from one run")
    func oneRun() throws {
        let index = try Self.index()
        let figures = try Self.figures()
        #expect(figures["generated"] as? String == index.generated)
        #expect(figures["corpusCommit"] as? String == index.corpusCommit)
    }

    /// The tool's chronology, decade by decade, made again by the app's rule over the bundled days.
    @Test("The app's chronology of the bundled days is the tool's, decade by decade")
    func chronologyIsTheTools() throws {
        let maps = try Self.maps()
        let tool = try #require(try Self.figures()["chronology"] as? [String: Any])
        let chronology = SeriesChronology(dates: maps.dates, colours: nil, scope: nil)
        #expect(chronology.placed == tool["placedDocuments"] as? Int)
        #expect(chronology.span == tool["spanningDocuments"] as? Int)
        #expect(chronology.beforeFirstDecade == tool["documentsBefore1860"] as? Int)
        #expect(chronology.peakDayDocuments == tool["busiestDayCount"] as? Int)
        #expect(chronology.rows.count == tool["rows"] as? Int)
        let decades = try #require(tool["decades"] as? [[String: Any]])
        #expect(decades.count == chronology.rows.count)
        for (row, decade) in zip(chronology.rows, decades) {
            #expect(row.decade == decade["decade"] as? Int)
            let month = try #require(row.densestMonth, "\(row.decade) has no densest month")
            #expect(String(format: "%04d-%02d", month.year, month.month) == decade["densestMonth"] as? String,
                    "\(row.decade)")
            #expect(month.documents == decade["densestMonthDocuments"] as? Int, "\(row.decade)")
            #expect(row.busiestDays.map(SeriesMapArtifacts.isoDay) == decade["busiestDays"] as? [String],
                    "\(row.decade)")
            #expect(row.busiestDayDocuments == decade["busiestDayDocuments"] as? Int, "\(row.decade)")
        }
    }

    /// The tool's graph figures, made again by the app's rules over the bundled links.
    @Test("The app's count of the bundled links and groups is the tool's")
    func graphIsTheTools() throws {
        let maps = try Self.maps()
        let tool = try #require(try Self.figures()["cross-references"] as? [String: Any])
        let groups = SeriesGraph.groups(links: maps.links)
        let split = SeriesGraph.volumeSplit(links: maps.links, index: try Self.vectorIndex())
        let mine: [String: Int] = [
            "documents": maps.links.rowCount, "links": maps.links.linkCount,
            "footnoteLinks": maps.links.footnoteCount, "textLinks": maps.links.textCount,
            "linksWithinVolumes": split.within, "linksBetweenVolumes": split.between,
            "linkedDocuments": groups.linkedDocuments, "centralWeb": groups.centralWeb,
            "smallerGroups": groups.smallerGroups, "smallerGroupDocuments": groups.smallerGroupDocuments,
            "unlinkedDocuments": groups.unlinked,
        ]
        for (key, value) in mine.sorted(by: { $0.key < $1.key }) {
            #expect(value == tool[key] as? Int, "\(key)")
        }
    }
}
