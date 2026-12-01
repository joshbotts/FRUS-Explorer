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

/// Packs the series maps' bundled files (#2119, row L76) from the data `tools/series-maps/` writes on
/// the run that draws the website's images: each document's days, the series' links and the
/// graph's layout, in the semantic map's row order.
///
/// The tool computes, and this writes, as `SemanticMapPacker` writes the map from
/// `build_layout.py`'s layout: the binary layouts are `SeriesMapArtifacts`', the declarations the
/// device reads through, so the tool and the app cannot disagree about what a byte means.
///
/// **It refuses before it writes anything** (``PackError``):
/// - data the tool keyed in another row order than the bundled `semantic-vectors-index.json`, by
///   the rows' keys digest the tool wrote and this recomputes through the app's own segment
///   decoder: every row would be another document's;
/// - data made for another semantic map than the bundled `semantic-map-index.json`;
/// - a data file that is not the one the tool's metadata describes, by length and SHA-256 (a
///   gitignored file can outlive its metadata);
/// - a record that is not one: a day range that ends before it starts, a link that names a row past
///   the rows, cites its own document or is listed twice, a place outside the grid;
/// - counts that disagree with the tool's own: the days, the links by kind and by volume.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
public enum SeriesMapsPacker {

    /// The tool's metadata file, in its data directory.
    public static let metaFile = "series-data.json"
    /// The tool's dates: two little-endian Int32 days per row.
    public static let datesFile = "dates.i32"
    /// The tool's links: three little-endian UInt32 per link, citing row, cited row, kind.
    public static let linksFile = "links.u32"
    /// The tool's positions: two little-endian Float64 per row, the image's pixels.
    public static let positionsFile = "positions.f64"
    /// The schema of the tool's metadata this packer reads.
    public static let dataSchema = 1

    /// Everything that can stop a pack.
    public enum PackError: Error, CustomStringConvertible, Equatable {
        /// A file the pack reads could not be read or decoded.
        case unreadable(String)
        /// The tool's metadata is of another schema.
        case schema(found: Int)
        /// The data counts other rows than the bundled vector index.
        case rowCount(data: Int, vectors: Int, map: Int)
        /// The bundled vector index's rows are not contiguous from zero.
        case vectorIndexRows
        /// The data was keyed in another row order than the bundled vector index.
        case otherRowOrder(data: String, vectors: String)
        /// The data was made for another semantic map than the bundled one.
        case otherMap(data: String, bundled: String)
        /// A data file is not the one the metadata describes.
        case fileMismatch(file: String, detail: String)
        /// A record is not one.
        case badRecord(String)
        /// A count the data gives disagrees with the tool's.
        case countMismatch(String)

        /// What to do about a refusal that is the tool's data.
        private static let rerun = "Nothing was written. Run tools/series-maps/build_series_maps.py "
            + "again against the bundled map and edge index (the release runbook's step 12a), then "
            + "this packer"

        public var description: String {
            switch self {
            case .unreadable(let detail):
                return "unreadable: \(detail). Nothing was written"
            case .schema(let found):
                return "the tool's \(SeriesMapsPacker.metaFile) is schema \(found), this packer reads "
                    + "\(SeriesMapsPacker.dataSchema). Nothing was written"
            case .rowCount(let data, let vectors, let map):
                return "the tool's data has \(data) rows, semantic-vectors-index.json \(vectors) and "
                    + "semantic-map-index.json \(map): another corpus. " + Self.rerun
            case .vectorIndexRows:
                return "semantic-vectors-index.json's volumes do not cover its rows from zero, one after "
                    + "another, so no file can be in its order. Nothing was written"
            case .otherRowOrder(let data, let vectors):
                return "the tool keyed its rows in another order than semantic-vectors-index.json "
                    + "(rows' keys \(data.prefix(12))…, the index's \(vectors.prefix(12))…): every row "
                    + "would be another document's. " + Self.rerun
            case .otherMap(let data, let bundled):
                return "the tool's data was made for the semantic map \(data), and the bundled map is "
                    + "\(bundled). " + Self.rerun
            case .fileMismatch(let file, let detail):
                return "\(file) is not the file \(SeriesMapsPacker.metaFile) describes (\(detail)): "
                    + "the two come from different runs. " + Self.rerun
            case .badRecord(let detail):
                return "\(detail). Nothing was written"
            case .countMismatch(let detail):
                return "\(detail). " + Self.rerun
            }
        }
    }

    /// The tool's metadata (`series-data.json`).
    public struct DataMeta: Codable, Equatable, Sendable {
        /// The metadata's schema.
        public let schema: Int
        /// The run's stamp.
        public let generated: String
        /// The corpus commit the run read.
        public let corpusCommit: String
        /// Rows written.
        public let rowCount: Int
        /// SHA-256 of the rows' keys as the tool placed its documents, hex.
        public let rowKeysSHA256: String
        /// The semantic map the tool read.
        public let map: MapRecord
        /// Where the image's centre and the rim's outer edge are, in its pixels.
        public let geometry: Geometry
        /// Each data file's length and SHA-256.
        public let files: [String: SeriesMapArtifacts.Index.FileRecord]
        /// The dates' counts and rule.
        public let dates: SeriesMapArtifacts.Index.Dates
        /// The links' counts and rule.
        public let links: SeriesMapArtifacts.Index.Links
        /// The layout's method and counts.
        public let layout: SeriesMapArtifacts.Index.Layout

        /// The semantic map's identity, as `semantic-map-index.json` gives it.
        public struct MapRecord: Codable, Equatable, Sendable {
            /// The map's provenance digest.
            public let provenanceDigest: String
            /// The map's stamp.
            public let generated: String
            /// The map's documents.
            public let documentCount: Int

            /// The identity it names, as `SemanticMapArtifacts.MapIndex.layoutIdentity` spells it.
            public var layoutIdentity: String { "\(provenanceDigest):\(generated):\(documentCount)" }
        }

        /// The image's geometry.
        public struct Geometry: Codable, Equatable, Sendable {
            /// The centre's x, in pixels.
            public let centreX: Double
            /// The centre's y, in pixels, which grow downward.
            public let centreY: Double
            /// The rim's outer radius, in pixels: the grid's half-extent.
            public let outerRadius: Double
        }
    }

    /// The four files a pack writes, ready to write.
    public struct Output: Sendable {
        /// `series-maps-index.json`'s value.
        public let index: SeriesMapArtifacts.Index
        /// `series-dates.bin`.
        public let dates: Data
        /// `series-links.bin`.
        public let links: Data
        /// `series-layout.bin`.
        public let layout: Data

        /// The index's bytes, as the bundle carries them.
        /// - Returns: Compact JSON with sorted keys.
        /// - Throws: An encoding error.
        public func indexJSON() throws -> Data {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
            return try encoder.encode(index)
        }
    }

    /// Packs the tool's data.
    ///
    /// - Parameters:
    ///   - dataDir: The tool's data directory, holding ``metaFile`` and the three data files.
    ///   - vectorIndex: The bundled `semantic-vectors-index.json`, whose rows the files are in.
    ///   - mapIndex: The bundled `semantic-map-index.json`, which the files name.
    /// - Returns: The four files.
    /// - Throws: ``PackError``, before anything is written.
    public static func pack(
        dataDir: URL, vectorIndex: SemanticVectorIndex, mapIndex: SemanticMapArtifacts.MapIndex
    ) throws -> Output {
        let meta: DataMeta
        do {
            meta = try JSONDecoder().decode(
                DataMeta.self, from: Data(contentsOf: dataDir.appendingPathComponent(metaFile)))
        } catch {
            throw PackError.unreadable("\(metaFile): \(error)")
        }
        guard meta.schema == dataSchema else { throw PackError.schema(found: meta.schema) }
        let rows = vectorIndex.documentCount
        guard meta.rowCount == rows, mapIndex.documentCount == rows else {
            throw PackError.rowCount(data: meta.rowCount, vectors: rows, map: mapIndex.documentCount)
        }
        guard meta.map.layoutIdentity == mapIndex.layoutIdentity else {
            throw PackError.otherMap(data: meta.map.layoutIdentity, bundled: mapIndex.layoutIdentity)
        }
        guard let keys = SeriesMapArtifacts.rowKeys(of: vectorIndex) else {
            throw PackError.vectorIndexRows
        }
        let digest = SeriesMapArtifacts.rowKeysDigest(keys)
        let digestHex = SeriesMapArtifacts.hex(digest)
        guard meta.rowKeysSHA256.lowercased() == digestHex else {
            throw PackError.otherRowOrder(data: meta.rowKeysSHA256, vectors: digestHex)
        }

        let datesData = try read(datesFile, in: dataDir, meta: meta, bytes: rows * 8)
        let linksData = try read(linksFile, in: dataDir, meta: meta, bytes: nil)
        let positionsData = try read(positionsFile, in: dataDir, meta: meta, bytes: rows * 16)

        let ranges = try dayRanges(datesData, rows: rows)
        let links = try sortedLinks(linksData, rows: rows)
        let positions = try gridPositions(positionsData, rows: rows, geometry: meta.geometry)
        try checkCounts(meta: meta, ranges: ranges, links: links, keys: keys)

        let datesBinary = SeriesMapArtifacts.datesBinary(ranges: ranges, rowKeysDigest: digest)
        let linksBinary = SeriesMapArtifacts.linksBinary(links: links, rowCount: rows, rowKeysDigest: digest)
        let layoutBinary = SeriesMapArtifacts.layoutBinary(positions: positions, rowKeysDigest: digest)
        func record(_ data: Data) -> SeriesMapArtifacts.Index.FileRecord {
            .init(bytes: data.count, sha256: SeriesMapArtifacts.hex(Data(SHA256.hash(data: data))))
        }
        let index = SeriesMapArtifacts.Index(
            schema: SeriesMapArtifacts.indexSchema, generated: meta.generated,
            corpusCommit: meta.corpusCommit, mapLayoutIdentity: mapIndex.layoutIdentity,
            rowCount: rows, rowKeysSHA256: digestHex,
            files: [SeriesMapArtifacts.Resource.dates + ".bin": record(datesBinary),
                    SeriesMapArtifacts.Resource.links + ".bin": record(linksBinary),
                    SeriesMapArtifacts.Resource.layout + ".bin": record(layoutBinary)],
            dates: meta.dates, links: meta.links,
            layout: SeriesMapArtifacts.Index.Layout(
                method: meta.layout.method, seed: meta.layout.seed,
                gridExtent: SeriesMapArtifacts.gridExtent, centralWeb: meta.layout.centralWeb,
                smallerGroups: meta.layout.smallerGroups,
                smallerGroupDocuments: meta.layout.smallerGroupDocuments,
                unlinked: meta.layout.unlinked))
        return Output(index: index, dates: datesBinary, links: linksBinary, layout: layoutBinary)
    }

    /// Reads one data file and holds it to the metadata's record of it.
    /// - Parameters:
    ///   - name: The file's name.
    ///   - dataDir: The data directory.
    ///   - meta: The tool's metadata.
    ///   - bytes: The length the rows give it, or `nil` when the count of records decides.
    /// - Returns: The file's bytes.
    /// - Throws: `unreadable` or `fileMismatch`.
    private static func read(_ name: String, in dataDir: URL, meta: DataMeta, bytes: Int?) throws -> Data {
        guard let recorded = meta.files[name] else {
            throw PackError.unreadable("\(metaFile) records no \(name)")
        }
        guard let data = try? Data(contentsOf: dataDir.appendingPathComponent(name)) else {
            throw PackError.unreadable(dataDir.appendingPathComponent(name).path)
        }
        guard data.count == recorded.bytes else {
            throw PackError.fileMismatch(file: name, detail: "\(data.count) bytes, recorded \(recorded.bytes)")
        }
        let sha = SeriesMapArtifacts.hex(Data(SHA256.hash(data: data)))
        guard sha == recorded.sha256.lowercased() else {
            throw PackError.fileMismatch(
                file: name, detail: "SHA-256 \(sha.prefix(12))…, recorded \(recorded.sha256.prefix(12))…")
        }
        if let bytes, data.count != bytes {
            throw PackError.fileMismatch(
                file: name, detail: "\(data.count) bytes, where \(meta.rowCount) rows take \(bytes)")
        }
        return data
    }

    /// Decodes the tool's dates and holds each to a range.
    /// - Parameters:
    ///   - data: `dates.i32`.
    ///   - rows: Rows.
    /// - Returns: One range per row.
    /// - Throws: `badRecord` for a range that ends before it starts, or half undated.
    static func dayRanges(_ data: Data, rows: Int) throws -> [SeriesMapArtifacts.DayRange] {
        var ranges: [SeriesMapArtifacts.DayRange] = []
        ranges.reserveCapacity(rows)
        try data.withUnsafeBytes { raw in
            for row in 0..<rows {
                let first = Int32(bitPattern: raw.loadUnaligned(fromByteOffset: row * 8, as: UInt32.self).littleEndian)
                let last = Int32(bitPattern: raw.loadUnaligned(fromByteOffset: row * 8 + 4, as: UInt32.self).littleEndian)
                let undated = SeriesMapArtifacts.undatedDay
                guard (first == undated) == (last == undated) else {
                    throw PackError.badRecord("row \(row) is dated at one end only")
                }
                guard first <= last else {
                    throw PackError.badRecord(
                        "row \(row) ends on \(SeriesMapArtifacts.isoDay(last)), before it starts on "
                            + SeriesMapArtifacts.isoDay(first))
                }
                ranges.append(SeriesMapArtifacts.DayRange(first: first, last: last))
            }
        }
        return ranges
    }

    /// Decodes the tool's links, holds each to a link, and sorts them into the binary's order.
    /// - Parameters:
    ///   - data: `links.u32`.
    ///   - rows: Rows.
    /// - Returns: The links, footnotes first, each block by citing row, then cited row.
    /// - Throws: `fileMismatch` for a length that is not whole links, `badRecord` for a bad link.
    static func sortedLinks(_ data: Data, rows: Int) throws -> [SeriesMapArtifacts.Link] {
        guard data.count % 12 == 0 else {
            throw PackError.fileMismatch(file: linksFile, detail: "\(data.count) bytes is not whole links")
        }
        let count = data.count / 12
        var links: [SeriesMapArtifacts.Link] = []
        links.reserveCapacity(count)
        try data.withUnsafeBytes { raw in
            for index in 0..<count {
                let source = raw.loadUnaligned(fromByteOffset: index * 12, as: UInt32.self).littleEndian
                let target = raw.loadUnaligned(fromByteOffset: index * 12 + 4, as: UInt32.self).littleEndian
                let kindValue = raw.loadUnaligned(fromByteOffset: index * 12 + 8, as: UInt32.self).littleEndian
                guard Int(source) < rows, Int(target) < rows else {
                    throw PackError.badRecord("link \(index) names a row past the \(rows) rows")
                }
                guard source != target else {
                    throw PackError.badRecord("link \(index) cites its own document, row \(source)")
                }
                guard kindValue <= 1, let kind = SeriesMapArtifacts.LinkKind(rawValue: UInt8(kindValue)) else {
                    throw PackError.badRecord("link \(index) is of kind \(kindValue)")
                }
                links.append(SeriesMapArtifacts.Link(source: source, target: target, kind: kind))
            }
        }
        links.sort()
        // A pair is one link whatever its kind, so a pair listed as a footnote's and as the text's is
        // listed twice; the two would not sit side by side in the sorted order, so a set finds them.
        var seen = Set<UInt64>()
        seen.reserveCapacity(links.count)
        for link in links {
            let (inserted, _) = seen.insert(UInt64(link.source) << 32 | UInt64(link.target))
            if !inserted { throw PackError.badRecord("row \(link.source) cites row \(link.target) twice") }
        }
        return links
    }

    /// Decodes the tool's positions and quantizes them into the grid.
    ///
    /// The image's centre goes to the origin, its rim's outer edge to ``SeriesMapArtifacts/gridExtent``,
    /// and its y, which grows downward, is turned to grow upward, as the map's grid does.
    /// - Parameters:
    ///   - data: `positions.f64`.
    ///   - rows: Rows.
    ///   - geometry: The image's centre and rim.
    /// - Returns: One position per row.
    /// - Throws: `badRecord` for a place that is not a number or lies outside the grid.
    static func gridPositions(_ data: Data, rows: Int,
                              geometry: DataMeta.Geometry) throws -> [SeriesMapArtifacts.Position] {
        guard geometry.outerRadius > 0 else {
            throw PackError.badRecord("the rim's outer radius is \(geometry.outerRadius)")
        }
        let scale = Double(SeriesMapArtifacts.gridExtent) / geometry.outerRadius
        var positions: [SeriesMapArtifacts.Position] = []
        positions.reserveCapacity(rows)
        try data.withUnsafeBytes { raw in
            for row in 0..<rows {
                let x = Double(bitPattern: raw.loadUnaligned(fromByteOffset: row * 16, as: UInt64.self).littleEndian)
                let y = Double(bitPattern: raw.loadUnaligned(fromByteOffset: row * 16 + 8, as: UInt64.self).littleEndian)
                let gx = ((x - geometry.centreX) * scale).rounded()
                let gy = (-(y - geometry.centreY) * scale).rounded()
                guard gx.isFinite, gy.isFinite, abs(gx) <= Double(Int16.max), abs(gy) <= Double(Int16.max) else {
                    throw PackError.badRecord("row \(row) is placed at (\(x), \(y)), outside the grid")
                }
                positions.append(SeriesMapArtifacts.Position(x: Int16(gx), y: Int16(gy)))
            }
        }
        return positions
    }

    /// Holds the counts the data gives to the tool's.
    /// - Parameters:
    ///   - meta: The tool's metadata.
    ///   - ranges: The rows' days.
    ///   - links: The links.
    ///   - keys: The rows' keys, for each row's volume.
    /// - Throws: `countMismatch` naming the first that differs.
    static func checkCounts(meta: DataMeta, ranges: [SeriesMapArtifacts.DayRange],
                            links: [SeriesMapArtifacts.Link],
                            keys: [(volumeID: String, documentID: String)]) throws {
        var single = 0, span = 0, undated = 0
        var firstDay = Int32.max, lastDay = Int32.min
        for range in ranges {
            if !range.isDated {
                undated += 1
            } else if range.isSingleDay {
                single += 1
                firstDay = min(firstDay, range.first)
                lastDay = max(lastDay, range.first)
            } else {
                span += 1
            }
        }
        let footnotes = links.filter { $0.kind == .footnote }.count
        let within = links.filter { keys[Int($0.source)].volumeID == keys[Int($0.target)].volumeID }.count
        var linked = [Bool](repeating: false, count: ranges.count)
        for link in links {
            linked[Int(link.source)] = true
            linked[Int(link.target)] = true
        }
        let linkedDocuments = linked.filter { $0 }.count
        let checks: [(String, Int, Int)] = [
            ("documents dated to one day", single, meta.dates.singleDay),
            ("documents dated to a span", span, meta.dates.span),
            ("undated documents", undated, meta.dates.undated),
            ("links", links.count, meta.links.total),
            ("footnote links", footnotes, meta.links.footnotes),
            ("links in other text", links.count - footnotes, meta.links.text),
            ("links within a volume", within, meta.links.withinVolumes),
            ("links between volumes", links.count - within, meta.links.betweenVolumes),
            ("linked documents", linkedDocuments, meta.links.linkedDocuments),
            ("unlinked documents", ranges.count - linkedDocuments, meta.layout.unlinked),
            ("documents in the web and the groups", linkedDocuments,
             meta.layout.centralWeb + meta.layout.smallerGroupDocuments),
        ]
        for (name, data, tool) in checks where data != tool {
            throw PackError.countMismatch("the data gives \(data) \(name), the tool counted \(tool)")
        }
        if single > 0 {
            for (name, data, tool) in [("first", firstDay, meta.dates.firstDay), ("last", lastDay, meta.dates.lastDay)]
            where SeriesMapArtifacts.isoDay(data) != tool {
                throw PackError.countMismatch(
                    "the data's \(name) single day is \(SeriesMapArtifacts.isoDay(data)), the tool's \(tool)")
            }
        }
    }
}
