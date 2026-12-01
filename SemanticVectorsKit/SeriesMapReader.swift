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

/// The header every series-maps binary opens with (``SeriesMapArtifacts``), read and checked.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
struct SeriesBinaryHeader: Sendable {
    /// Rows, the map's documents.
    let rows: Int
    /// Records after the header.
    let records: Int
    /// The field at offset 16.
    let detail: UInt32
    /// The rows' keys digest, 32 bytes.
    let rowKeysDigest: Data

    /// Reads a header and holds the file's length to it.
    /// - Parameters:
    ///   - data: The whole file.
    ///   - magic: The magic it must open with.
    ///   - bytesPerRecord: Bytes per record.
    ///   - name: The file's name, for the refusal's text.
    /// - Throws: `SemanticUnavailable.malformedArtifact` naming what is wrong.
    init(_ data: Data, magic: String, bytesPerRecord: Int, name: String) throws(SemanticUnavailable) {
        let headerBytes = SeriesMapArtifacts.headerBytes
        guard data.count >= headerBytes else {
            throw .malformedArtifact("\(name) is shorter than its header")
        }
        guard String(data: data.prefix(4), encoding: .utf8) == magic else {
            throw .malformedArtifact("\(name) does not open with \(magic)")
        }
        let version = data.seriesUInt32(at: 4)
        guard version == SeriesMapArtifacts.binaryVersion else {
            throw .malformedArtifact("\(name) is layout version \(version)")
        }
        let rows = Int(data.seriesUInt32(at: 8))
        let records = Int(data.seriesUInt32(at: 12))
        let expected = headerBytes + records * bytesPerRecord
        guard data.count == expected else {
            throw .malformedArtifact(
                "\(name) should be \(expected) bytes for \(records) records, and is \(data.count)")
        }
        self.rows = rows
        self.records = records
        self.detail = data.seriesUInt32(at: 16)
        self.rowKeysDigest = data.subdata(in: 20..<52)
    }

    /// Maps a file and reads its header.
    /// - Parameters:
    ///   - url: The file.
    ///   - magic: Its magic.
    ///   - bytesPerRecord: Bytes per record.
    /// - Returns: The mapped bytes and the header.
    /// - Throws: `noArtifact` when the file cannot be read, else the header's refusals.
    static func map(_ url: URL, magic: String, bytesPerRecord: Int)
        throws(SemanticUnavailable) -> (Data, SeriesBinaryHeader) {
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe) else {
            throw .noArtifact
        }
        let header = try SeriesBinaryHeader(
            data, magic: magic, bytesPerRecord: bytesPerRecord, name: url.lastPathComponent)
        return (data, header)
    }
}

/// Each row's first and last day (`series-dates.bin`), mapped.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
public struct SeriesDates: Sendable {

    /// The file's bytes.
    private let data: Data
    /// Rows.
    public let rowCount: Int
    /// The rows' keys digest the file was packed against.
    public let rowKeysDigest: Data

    /// Reads a dates binary held in memory.
    /// - Parameter data: The file's bytes.
    /// - Throws: `SemanticUnavailable.malformedArtifact` when they are not a dates binary.
    public init(data: Data) throws(SemanticUnavailable) {
        let header = try SeriesBinaryHeader(
            data, magic: SeriesMapArtifacts.datesMagic,
            bytesPerRecord: SeriesMapArtifacts.bytesPerDayRange, name: "series-dates.bin")
        try self.init(data: data, header: header)
    }

    /// Maps a dates binary.
    /// - Parameter url: The file.
    /// - Throws: `noArtifact`, or `malformedArtifact`.
    public init(contentsOf url: URL) throws(SemanticUnavailable) {
        let (data, header) = try SeriesBinaryHeader.map(
            url, magic: SeriesMapArtifacts.datesMagic,
            bytesPerRecord: SeriesMapArtifacts.bytesPerDayRange)
        try self.init(data: data, header: header)
    }

    /// Holds the header to a dates binary's shape.
    /// - Parameters:
    ///   - data: The bytes.
    ///   - header: Their header.
    /// - Throws: `malformedArtifact` when the records are not one per row.
    private init(data: Data, header: SeriesBinaryHeader) throws(SemanticUnavailable) {
        guard header.records == header.rows else {
            throw .malformedArtifact(
                "series-dates.bin holds \(header.records) records for \(header.rows) rows")
        }
        self.data = data
        self.rowCount = header.rows
        self.rowKeysDigest = header.rowKeysDigest
    }

    /// One row's days.
    /// - Parameter row: A row.
    /// - Returns: Its range, or `nil` out of range.
    public func range(at row: Int) -> SeriesMapArtifacts.DayRange? {
        guard row >= 0, row < rowCount else { return nil }
        let base = SeriesMapArtifacts.headerBytes + row * SeriesMapArtifacts.bytesPerDayRange
        return SeriesMapArtifacts.DayRange(
            first: Int32(bitPattern: data.seriesUInt32(at: base)),
            last: Int32(bitPattern: data.seriesUInt32(at: base + 4)))
    }

    /// Runs `body` over every row's days, in row order, without copying them.
    /// - Parameter body: Receives the row and its range.
    public func forEachRange(_ body: (Int, SeriesMapArtifacts.DayRange) throws -> Void) rethrows {
        try data.withUnsafeBytes { raw in
            var offset = SeriesMapArtifacts.headerBytes
            for row in 0..<rowCount {
                let first = Int32(bitPattern: raw.loadUnaligned(
                    fromByteOffset: offset, as: UInt32.self).littleEndian)
                let last = Int32(bitPattern: raw.loadUnaligned(
                    fromByteOffset: offset + 4, as: UInt32.self).littleEndian)
                try body(row, SeriesMapArtifacts.DayRange(first: first, last: last))
                offset += SeriesMapArtifacts.bytesPerDayRange
            }
        }
    }
}

/// The series' links (`series-links.bin`), mapped: footnotes first, each block by citing row, then
/// cited row.
///
/// The pairs are one block of `UInt32`, two per link, which a renderer can hand to the GPU as it is:
/// link `i`'s ends are entries `2i` and `2i + 1`, and the footnotes are the first ``footnoteCount``.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
public struct SeriesLinks: Sendable {

    /// The file's bytes.
    private let data: Data
    /// Rows, the map's documents.
    public let rowCount: Int
    /// Links.
    public let linkCount: Int
    /// Links whose reference stands in a footnote, which come first.
    public let footnoteCount: Int
    /// The rows' keys digest the file was packed against.
    public let rowKeysDigest: Data

    /// Links in an editorial note or other text, which follow the footnotes.
    public var textCount: Int { linkCount - footnoteCount }

    /// Reads a links binary held in memory.
    /// - Parameter data: The file's bytes.
    /// - Throws: `SemanticUnavailable.malformedArtifact` when they are not a links binary.
    public init(data: Data) throws(SemanticUnavailable) {
        let header = try SeriesBinaryHeader(
            data, magic: SeriesMapArtifacts.linksMagic,
            bytesPerRecord: SeriesMapArtifacts.bytesPerLink, name: "series-links.bin")
        try self.init(data: data, header: header)
    }

    /// Maps a links binary.
    /// - Parameter url: The file.
    /// - Throws: `noArtifact`, or `malformedArtifact`.
    public init(contentsOf url: URL) throws(SemanticUnavailable) {
        let (data, header) = try SeriesBinaryHeader.map(
            url, magic: SeriesMapArtifacts.linksMagic, bytesPerRecord: SeriesMapArtifacts.bytesPerLink)
        try self.init(data: data, header: header)
    }

    /// Holds the header and every link to a links binary's shape.
    ///
    /// Every row is checked against the row count once, here, because a renderer reads positions by
    /// these rows and a row past the end would read past a buffer.
    /// - Parameters:
    ///   - data: The bytes.
    ///   - header: Their header.
    /// - Throws: `malformedArtifact` for a footnote count past the links or a row past the rows.
    private init(data: Data, header: SeriesBinaryHeader) throws(SemanticUnavailable) {
        guard Int(header.detail) <= header.records else {
            throw .malformedArtifact(
                "series-links.bin counts \(header.detail) footnote links of \(header.records)")
        }
        let rows = UInt32(clamping: header.rows)
        let outOfRange: Int? = data.withUnsafeBytes { raw in
            var offset = SeriesMapArtifacts.headerBytes
            for link in 0..<header.records {
                let source = raw.loadUnaligned(fromByteOffset: offset, as: UInt32.self).littleEndian
                let target = raw.loadUnaligned(fromByteOffset: offset + 4, as: UInt32.self).littleEndian
                if source >= rows || target >= rows { return link }
                offset += SeriesMapArtifacts.bytesPerLink
            }
            return nil
        }
        if let outOfRange {
            throw .malformedArtifact(
                "series-links.bin's link \(outOfRange) names a row past its \(header.rows) rows")
        }
        self.data = data
        self.rowCount = header.rows
        self.linkCount = header.records
        self.footnoteCount = Int(header.detail)
        self.rowKeysDigest = header.rowKeysDigest
    }

    /// One link.
    /// - Parameter index: The link's place in the file.
    /// - Returns: The link, or `nil` out of range.
    public func link(at index: Int) -> SeriesMapArtifacts.Link? {
        guard index >= 0, index < linkCount else { return nil }
        let base = SeriesMapArtifacts.headerBytes + index * SeriesMapArtifacts.bytesPerLink
        return SeriesMapArtifacts.Link(
            source: data.seriesUInt32(at: base), target: data.seriesUInt32(at: base + 4),
            kind: index < footnoteCount ? .footnote : .text)
    }

    /// Runs `body` over every link, in the file's order, without copying them.
    /// - Parameter body: Receives the link's place, its citing row, its cited row and its kind.
    public func forEachLink(
        _ body: (Int, Int, Int, SeriesMapArtifacts.LinkKind) throws -> Void
    ) rethrows {
        try data.withUnsafeBytes { raw in
            var offset = SeriesMapArtifacts.headerBytes
            for index in 0..<linkCount {
                let source = raw.loadUnaligned(fromByteOffset: offset, as: UInt32.self).littleEndian
                let target = raw.loadUnaligned(fromByteOffset: offset + 4, as: UInt32.self).littleEndian
                try body(index, Int(source), Int(target), index < footnoteCount ? .footnote : .text)
                offset += SeriesMapArtifacts.bytesPerLink
            }
        }
    }

    /// Runs `body` over the raw pairs, two little-endian `UInt32` rows per link, for a GPU buffer.
    /// - Parameter body: Receives a pointer to the first pair and the number of links.
    /// - Returns: Whatever `body` returns.
    public func withPairs<T>(_ body: (UnsafeRawPointer, Int) throws -> T) rethrows -> T {
        try data.withUnsafeBytes { raw in
            try body(raw.baseAddress!.advanced(by: SeriesMapArtifacts.headerBytes), linkCount)
        }
    }
}

/// Each row's place in the graph's layout (`series-layout.bin`), mapped.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
public struct SeriesLayout: Sendable {

    /// The file's bytes.
    private let data: Data
    /// Rows.
    public let rowCount: Int
    /// The grid's half-extent: the rim's outer radius.
    public let gridExtent: Int
    /// The rows' keys digest the file was packed against.
    public let rowKeysDigest: Data

    /// Reads a layout binary held in memory.
    /// - Parameter data: The file's bytes.
    /// - Throws: `SemanticUnavailable.malformedArtifact` when they are not a layout binary.
    public init(data: Data) throws(SemanticUnavailable) {
        let header = try SeriesBinaryHeader(
            data, magic: SeriesMapArtifacts.layoutMagic,
            bytesPerRecord: SeriesMapArtifacts.bytesPerPosition, name: "series-layout.bin")
        try self.init(data: data, header: header)
    }

    /// Maps a layout binary.
    /// - Parameter url: The file.
    /// - Throws: `noArtifact`, or `malformedArtifact`.
    public init(contentsOf url: URL) throws(SemanticUnavailable) {
        let (data, header) = try SeriesBinaryHeader.map(
            url, magic: SeriesMapArtifacts.layoutMagic,
            bytesPerRecord: SeriesMapArtifacts.bytesPerPosition)
        try self.init(data: data, header: header)
    }

    /// Holds the header to a layout binary's shape.
    /// - Parameters:
    ///   - data: The bytes.
    ///   - header: Their header.
    /// - Throws: `malformedArtifact` when the records are not one per row or the extent is zero.
    private init(data: Data, header: SeriesBinaryHeader) throws(SemanticUnavailable) {
        guard header.records == header.rows else {
            throw .malformedArtifact(
                "series-layout.bin holds \(header.records) records for \(header.rows) rows")
        }
        guard header.detail > 0, header.detail <= UInt32(Int16.max) else {
            throw .malformedArtifact("series-layout.bin's grid extent is \(header.detail)")
        }
        self.data = data
        self.rowCount = header.rows
        self.gridExtent = Int(header.detail)
        self.rowKeysDigest = header.rowKeysDigest
    }

    /// One row's position.
    /// - Parameter row: A row.
    /// - Returns: Its position, or `nil` out of range.
    public func position(at row: Int) -> SeriesMapArtifacts.Position? {
        guard row >= 0, row < rowCount else { return nil }
        let base = SeriesMapArtifacts.headerBytes + row * SeriesMapArtifacts.bytesPerPosition
        return data.withUnsafeBytes { raw in
            SeriesMapArtifacts.Position(
                x: Int16(bitPattern: raw.loadUnaligned(fromByteOffset: base, as: UInt16.self).littleEndian),
                y: Int16(bitPattern: raw.loadUnaligned(
                    fromByteOffset: base + 2, as: UInt16.self).littleEndian))
        }
    }

    /// Runs `body` over the raw positions, two little-endian `Int16` per row, for a GPU buffer.
    /// - Parameter body: Receives a pointer to the first position and the number of rows.
    /// - Returns: Whatever `body` returns.
    public func withPositions<T>(_ body: (UnsafeRawPointer, Int) throws -> T) rethrows -> T {
        try data.withUnsafeBytes { raw in
            try body(raw.baseAddress!.advanced(by: SeriesMapArtifacts.headerBytes), rowCount)
        }
    }
}

/// The bundled series maps, the index and its three binaries, loaded by URL and held to the semantic
/// map they were made for.
///
/// The files are in the map's row order, so beside another map every row would be another
/// document's: a day, a link or a place drawn on the wrong document, in a way no reader could see.
/// The four load **as a set or not at all**, and every failure is a ``SemanticUnavailable``:
/// - `noArtifact` when a file is missing;
/// - `malformedArtifact("series maps index: …")` for an index that cannot be read or decoded, or of
///   another schema;
/// - `provenanceMismatch` for an index made for another map, whose expected value is the map's
///   layout identity and found value the index's;
/// - `malformedArtifact` for a binary whose header is not its kind's, whose rows are not the map's,
///   whose rows' keys digest is not the index's (files of two packs), or whose counts are not the
///   index's.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
public struct SeriesBundledMaps: Sendable {

    /// The run's provenance and counts.
    public let index: SeriesMapArtifacts.Index
    /// Each row's days.
    public let dates: SeriesDates
    /// The series' links.
    public let links: SeriesLinks
    /// The graph's layout.
    public let layout: SeriesLayout

    /// Loads the set.
    ///
    /// Not free: the index is a few kilobytes of JSON, the three binaries, about 5 MB, are mapped,
    /// and every link's rows are checked once. A host loads it once, off the main actor, after the
    /// map has loaded.
    ///
    /// - Parameters:
    ///   - indexURL: `series-maps-index.json`.
    ///   - datesURL: `series-dates.bin`.
    ///   - linksURL: `series-links.bin`.
    ///   - layoutURL: `series-layout.bin`.
    ///   - mapIndex: The loaded semantic map's index, whose identity and rows the set must share.
    /// - Throws: `SemanticUnavailable`, as the type's note lists.
    public init(indexAt indexURL: URL, datesAt datesURL: URL, linksAt linksURL: URL,
                layoutAt layoutURL: URL,
                mapIndex: SemanticMapArtifacts.MapIndex) throws(SemanticUnavailable) {
        let manager = FileManager.default
        guard [indexURL, datesURL, linksURL, layoutURL].allSatisfy({ manager.fileExists(atPath: $0.path) })
        else { throw .noArtifact }
        let index: SeriesMapArtifacts.Index
        do {
            index = try JSONDecoder().decode(
                SeriesMapArtifacts.Index.self, from: Data(contentsOf: indexURL))
        } catch {
            throw .malformedArtifact("series maps index: \(error)")
        }
        guard index.schema == SeriesMapArtifacts.indexSchema else {
            throw .malformedArtifact("series maps index: schema \(index.schema)")
        }
        guard index.mapLayoutIdentity == mapIndex.layoutIdentity else {
            throw .provenanceMismatch(expected: mapIndex.layoutIdentity, found: index.mapLayoutIdentity)
        }
        guard index.rowCount == mapIndex.documentCount else {
            throw .malformedArtifact(
                "series maps index counts \(index.rowCount) rows, the map \(mapIndex.documentCount)")
        }
        let dates = try SeriesDates(contentsOf: datesURL)
        let links = try SeriesLinks(contentsOf: linksURL)
        let layout = try SeriesLayout(contentsOf: layoutURL)
        try Self.check(rows: dates.rowCount, digest: dates.rowKeysDigest, file: "series-dates.bin",
                       against: index)
        try Self.check(rows: links.rowCount, digest: links.rowKeysDigest, file: "series-links.bin",
                       against: index)
        try Self.check(rows: layout.rowCount, digest: layout.rowKeysDigest, file: "series-layout.bin",
                       against: index)
        guard links.linkCount == index.links.total, links.footnoteCount == index.links.footnotes else {
            throw .malformedArtifact(
                "series-links.bin holds \(links.linkCount) links, \(links.footnoteCount) of them "
                    + "footnotes; the index counts \(index.links.total) and \(index.links.footnotes)")
        }
        self.index = index
        self.dates = dates
        self.links = links
        self.layout = layout
    }

    /// Holds one binary's rows and rows' keys digest to the index's.
    /// - Parameters:
    ///   - rows: The binary's rows.
    ///   - digest: Its rows' keys digest.
    ///   - file: Its name.
    ///   - index: The index.
    /// - Throws: `malformedArtifact` when either differs.
    private static func check(rows: Int, digest: Data, file: String,
                              against index: SeriesMapArtifacts.Index) throws(SemanticUnavailable) {
        guard rows == index.rowCount else {
            throw .malformedArtifact("\(file) has \(rows) rows, the index \(index.rowCount)")
        }
        guard SeriesMapArtifacts.hex(digest) == index.rowKeysSHA256 else {
            throw .malformedArtifact(
                "\(file) was packed against other rows than the index: they come from two packs")
        }
    }
}

extension Data {
    /// Reads a little-endian `UInt32` at a byte offset.
    /// - Parameter offset: Byte offset.
    /// - Returns: The value.
    fileprivate func seriesUInt32(at offset: Int) -> UInt32 {
        withUnsafeBytes { $0.loadUnaligned(fromByteOffset: offset, as: UInt32.self) }.littleEndian
    }
}
