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

#if canImport(CryptoKit)
import CryptoKit
#else
import Crypto
#endif
import Foundation

/// The series maps' bundled data (#2119, row L76): each document's days, the series' links from one
/// printed document to another, and the cross-reference graph's layout, **in the semantic map's row
/// order**, with an index that names the map they were made for.
///
/// `tools/series-maps/` reads the corpus for every document's date and every editorial
/// cross-reference, and lays the whole series' graph out (igraph's DrL for the central web, the
/// smaller groups in a band by date, the unlinked documents on a dated rim). It draws the website's
/// images from that, and on the same run writes the data in row order for `SeriesMapsGenerator`,
/// which packs it through these declarations into four bundled files:
///
/// | file | payload, per record | records |
/// |---|---|---|
/// | `series-dates.bin` | Int32 first day, Int32 last day | one per row |
/// | `series-links.bin` | UInt32 citing row, UInt32 cited row | one per link, footnotes first |
/// | `series-layout.bin` | Int16 x, Int16 y | one per row |
/// | `series-maps-index.json` | the run's provenance and counts (``Index``) | — |
///
/// **Why the map's rows.** The map's scope is a byte per row (`SemanticMapColouring.ScopeMask`),
/// and its colour lens is a byte per row, so files in the same order take the map's scope and lens
/// as they stand: a scope picked once serves the map, the chronology and the graph.
///
/// **Why a day is a number and not a string.** A day is counted from 1 January 1970 in the
/// proleptic Gregorian calendar, as Python's `date.toordinal()` counts and ``civil(_:)`` reads back,
/// so the tool, the packer and the device need no calendar and agree on every day of the series.
///
/// Each binary opens with a 64-byte header, little-endian, as the map's does:
///
/// ```
/// 0   magic               4 B  "FRSD" dates, "FRSL" links, "FRSG" layout
/// 4   version             4 B  UInt32
/// 8   row count           4 B  UInt32, the map's documents
/// 12  record count        4 B  UInt32, rows, or links
/// 16  detail              4 B  UInt32: links, the footnote links that come first; layout, the
///                              grid's half-extent; dates, zero
/// 20  row keys digest    32 B  SHA-256 of the rows' keys in row order (``rowKeysDigest(_:)``)
/// 52  zero padding       12 B
/// 64  records
/// ```
///
/// The row keys digest is what makes a file **in another row order** refusable: the packer computes
/// it from the bundled `semantic-vectors-index.json` through the app's own segment decoder, and
/// refuses data whose rows the tool keyed otherwise; the four files of one pack carry the same
/// digest, and the reader refuses a set that does not.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
public enum SeriesMapArtifacts {

    /// Magic for the dates binary.
    public static let datesMagic = "FRSD"
    /// Magic for the links binary.
    public static let linksMagic = "FRSL"
    /// Magic for the layout binary.
    public static let layoutMagic = "FRSG"
    /// The binaries' layout version.
    public static let binaryVersion: UInt32 = 1
    /// The index's schema version.
    public static let indexSchema = 1
    /// Bytes before the first record, as the map's binary has.
    public static let headerBytes = 64
    /// Bytes per row in the dates binary: Int32 first day, Int32 last day.
    public static let bytesPerDayRange = 8
    /// Bytes per link in the links binary: UInt32 citing row, UInt32 cited row.
    public static let bytesPerLink = 8
    /// Bytes per row in the layout binary: Int16 x, Int16 y.
    public static let bytesPerPosition = 4
    /// The day both fields of an undated row hold.
    public static let undatedDay = Int32.min
    /// The layout grid's half-extent, the map's own (`semantic-map-index.json`'s `gridExtent`): the
    /// graph's outermost ring, the rim of unlinked documents, sits at this radius.
    public static let gridExtent = 30_000

    /// The bundled files' names, without their extensions, as a host's bundle names them.
    public enum Resource {
        /// `series-maps-index.json`.
        public static let index = "series-maps-index"
        /// `series-dates.bin`.
        public static let dates = "series-dates"
        /// `series-links.bin`.
        public static let links = "series-links"
        /// `series-layout.bin`.
        public static let layout = "series-layout"
    }

    // MARK: - Records

    /// Where a link's reference stands in its document.
    public enum LinkKind: UInt8, Sendable, Comparable, CaseIterable {
        /// In a footnote: a `<ref>` inside a `<note>`, as `RefHarvester` reads it.
        case footnote = 0
        /// In an editorial note or other text.
        case text = 1

        /// Footnotes first, as the binary stores them.
        public static func < (lhs: LinkKind, rhs: LinkKind) -> Bool { lhs.rawValue < rhs.rawValue }
    }

    /// One link: a printed document that cites another, once however often it cites it.
    public struct Link: Equatable, Hashable, Sendable, Comparable {
        /// The citing document's row.
        public let source: UInt32
        /// The cited document's row.
        public let target: UInt32
        /// Where the citation stands. A link is a footnote's when any of its references is.
        public let kind: LinkKind

        /// Creates a link.
        /// - Parameters:
        ///   - source: The citing row.
        ///   - target: The cited row.
        ///   - kind: Footnote or text.
        public init(source: UInt32, target: UInt32, kind: LinkKind) {
            self.source = source
            self.target = target
            self.kind = kind
        }

        /// The binary's order: by kind, footnotes first, then by citing row, then by cited row.
        public static func < (lhs: Link, rhs: Link) -> Bool {
            (lhs.kind, lhs.source, lhs.target) < (rhs.kind, rhs.source, rhs.target)
        }
    }

    /// A document's first and last day, by `IndexingPipeline.extractDateRange` and #1326's
    /// same-instant rule, as days since 1 January 1970.
    public struct DayRange: Equatable, Sendable {
        /// The first day, or ``SeriesMapArtifacts/undatedDay``.
        public let first: Int32
        /// The last day, or ``SeriesMapArtifacts/undatedDay``.
        public let last: Int32

        /// Creates a range.
        /// - Parameters:
        ///   - first: The first day.
        ///   - last: The last day.
        public init(first: Int32, last: Int32) {
            self.first = first
            self.last = last
        }

        /// An undated row's range.
        public static let undated = DayRange(
            first: SeriesMapArtifacts.undatedDay, last: SeriesMapArtifacts.undatedDay)

        /// Whether the row has a date at all.
        public var isDated: Bool { first != SeriesMapArtifacts.undatedDay }

        /// Whether the row is dated to one day, the only rows the chronology draws.
        public var isSingleDay: Bool { isDated && first == last }
    }

    /// A row's place in the graph's layout, in the map's grid: x to the right, y up, the centre at
    /// the origin.
    public struct Position: Equatable, Sendable {
        /// Grid X.
        public let x: Int16
        /// Grid Y.
        public let y: Int16

        /// Creates a position.
        /// - Parameters:
        ///   - x: Grid X.
        ///   - y: Grid Y.
        public init(x: Int16, y: Int16) {
            self.x = x
            self.y = y
        }
    }

    // MARK: - The index

    /// `series-maps-index.json`: what made the three binaries, the map they were made for, and the
    /// counts the tool measured, which a test holds the binaries to.
    public struct Index: Codable, Equatable, Sendable {
        /// The index's schema version.
        public let schema: Int
        /// The run's `yyyy-MM-dd` stamp, the date the images of the same run carry.
        public let generated: String
        /// The corpus clone's commit the run read.
        public let corpusCommit: String
        /// The semantic map these rows are the rows of: its
        /// `SemanticMapArtifacts.MapIndex.layoutIdentity`. A host treats the files as absent
        /// beside another map.
        public let mapLayoutIdentity: String
        /// Rows, the map's documents.
        public let rowCount: Int
        /// The rows' keys digest, hex, which every binary's header carries.
        public let rowKeysSHA256: String
        /// Each binary's length and SHA-256, by file name, so a test can tell the files of one
        /// pack from a mixed set.
        public let files: [String: FileRecord]
        /// What the dates binary holds.
        public let dates: Dates
        /// What the links binary holds.
        public let links: Links
        /// What the layout binary holds.
        public let layout: Layout

        /// Creates the index.
        /// - Parameters:
        ///   - schema: Schema version.
        ///   - generated: The run's stamp.
        ///   - corpusCommit: The corpus commit.
        ///   - mapLayoutIdentity: The map's layout identity.
        ///   - rowCount: Rows.
        ///   - rowKeysSHA256: The rows' keys digest, hex.
        ///   - files: Each binary's record.
        ///   - dates: The dates block.
        ///   - links: The links block.
        ///   - layout: The layout block.
        public init(schema: Int, generated: String, corpusCommit: String, mapLayoutIdentity: String,
                    rowCount: Int, rowKeysSHA256: String, files: [String: FileRecord],
                    dates: Dates, links: Links, layout: Layout) {
            self.schema = schema
            self.generated = generated
            self.corpusCommit = corpusCommit
            self.mapLayoutIdentity = mapLayoutIdentity
            self.rowCount = rowCount
            self.rowKeysSHA256 = rowKeysSHA256
            self.files = files
            self.dates = dates
            self.links = links
            self.layout = layout
        }

        /// One binary's length and digest.
        public struct FileRecord: Codable, Equatable, Sendable {
            /// The file's length.
            public let bytes: Int
            /// The file's SHA-256, hex.
            public let sha256: String

            /// Creates a record.
            /// - Parameters:
            ///   - bytes: Length.
            ///   - sha256: Digest, hex.
            public init(bytes: Int, sha256: String) {
                self.bytes = bytes
                self.sha256 = sha256
            }
        }

        /// The dates binary's counts.
        public struct Dates: Codable, Equatable, Sendable {
            /// How a row's days were read.
            public let rule: String
            /// Rows dated to a single day.
            public let singleDay: Int
            /// Rows dated to a span of days, months or years.
            public let span: Int
            /// Rows with no date.
            public let undated: Int
            /// The earliest single day, `yyyy-MM-dd`.
            public let firstDay: String
            /// The latest single day, `yyyy-MM-dd`.
            public let lastDay: String

            /// Creates the block.
            /// - Parameters:
            ///   - rule: The dating rule.
            ///   - singleDay: Rows dated to one day.
            ///   - span: Rows dated to a span.
            ///   - undated: Rows with no date.
            ///   - firstDay: The earliest single day.
            ///   - lastDay: The latest single day.
            public init(rule: String, singleDay: Int, span: Int, undated: Int,
                        firstDay: String, lastDay: String) {
                self.rule = rule
                self.singleDay = singleDay
                self.span = span
                self.undated = undated
                self.firstDay = firstDay
                self.lastDay = lastDay
            }
        }

        /// The links binary's counts.
        public struct Links: Codable, Equatable, Sendable {
            /// What a link is, and where its pairs came from.
            public let rule: String
            /// Links in all.
            public let total: Int
            /// Links whose reference stands in a footnote; they come first in the binary.
            public let footnotes: Int
            /// Links in an editorial note or other text.
            public let text: Int
            /// Links between two documents of one volume.
            public let withinVolumes: Int
            /// Links from one volume to another.
            public let betweenVolumes: Int
            /// Documents with at least one link, cited or citing.
            public let linkedDocuments: Int
            /// The reference funnel the tool counted, which `resolved-edge-index.json`'s `coverage`
            /// counts too.
            public let funnel: [String: Int]

            /// Creates the block.
            /// - Parameters:
            ///   - rule: What a link is.
            ///   - total: Links.
            ///   - footnotes: Footnote links.
            ///   - text: Text links.
            ///   - withinVolumes: Links within a volume.
            ///   - betweenVolumes: Links between volumes.
            ///   - linkedDocuments: Documents with a link.
            ///   - funnel: The reference funnel.
            public init(rule: String, total: Int, footnotes: Int, text: Int, withinVolumes: Int,
                        betweenVolumes: Int, linkedDocuments: Int, funnel: [String: Int]) {
                self.rule = rule
                self.total = total
                self.footnotes = footnotes
                self.text = text
                self.withinVolumes = withinVolumes
                self.betweenVolumes = betweenVolumes
                self.linkedDocuments = linkedDocuments
                self.funnel = funnel
            }
        }

        /// The layout binary's method and counts.
        public struct Layout: Codable, Equatable, Sendable {
            /// How the positions were made.
            public let method: String
            /// The seed every stage of the layout drew from.
            public let seed: Int
            /// The grid's half-extent, the rim's outer radius.
            public let gridExtent: Int
            /// Documents in the largest connected web.
            public let centralWeb: Int
            /// Connected groups of two or more documents besides the central web.
            public let smallerGroups: Int
            /// Documents in those groups.
            public let smallerGroupDocuments: Int
            /// Documents with no link, around the rim.
            public let unlinked: Int

            /// Creates the block.
            /// - Parameters:
            ///   - method: The layout's method.
            ///   - seed: Its seed.
            ///   - gridExtent: The grid's half-extent.
            ///   - centralWeb: Documents in the central web.
            ///   - smallerGroups: Smaller groups.
            ///   - smallerGroupDocuments: Documents in them.
            ///   - unlinked: Unlinked documents.
            public init(method: String, seed: Int, gridExtent: Int, centralWeb: Int,
                        smallerGroups: Int, smallerGroupDocuments: Int, unlinked: Int) {
                self.method = method
                self.seed = seed
                self.gridExtent = gridExtent
                self.centralWeb = centralWeb
                self.smallerGroups = smallerGroups
                self.smallerGroupDocuments = smallerGroupDocuments
                self.unlinked = unlinked
            }
        }
    }

    // MARK: - Rows' keys

    /// A row's key as the digest reads it: the volume, a tab, the document, a newline.
    ///
    /// The tool hashes the same bytes for the documents it placed (`tools/series-maps/maps_export.py`),
    /// so a row the two key differently gives another digest.
    /// - Parameters:
    ///   - volumeID: The row's volume.
    ///   - documentID: The row's document.
    /// - Returns: The key's text.
    public static func rowKey(volumeID: String, documentID: String) -> String {
        "\(volumeID)\t\(documentID)\n"
    }

    /// The rows' keys digest: SHA-256 over every row's ``rowKey(volumeID:documentID:)``, in row order.
    ///
    /// - Parameter keys: Each row's volume and document, in row order.
    /// - Returns: The 32-byte digest.
    public static func rowKeysDigest<Keys: Sequence>(_ keys: Keys) -> Data
    where Keys.Element == (volumeID: String, documentID: String) {
        var hasher = SHA256()
        for key in keys {
            hasher.update(data: Data(rowKey(volumeID: key.volumeID, documentID: key.documentID).utf8))
        }
        return Data(hasher.finalize())
    }

    /// Each row's key, in row order, from a vector index's segments: the app's own decoding, the one
    /// `SemanticMapColouring.scopeMask` keys a scope by.
    ///
    /// - Parameter index: The bundled vector index.
    /// - Returns: The keys, or `nil` when the volumes' rows are not contiguous from zero or a volume's
    ///   segments do not decode to its count, an index no file can be in the order of.
    public static func rowKeys(
        of index: SemanticVectorIndex
    ) -> [(volumeID: String, documentID: String)]? {
        var keys: [(volumeID: String, documentID: String)] = []
        keys.reserveCapacity(index.documentCount)
        for volume in index.volumes.sorted(by: { $0.rowOffset < $1.rowOffset }) {
            guard volume.rowOffset == keys.count,
                  let ids = DocumentIDSegments.decode(volume.idSegments),
                  ids.count == volume.documentCount
            else { return nil }
            for id in ids { keys.append((volumeID: volume.volumeID, documentID: id)) }
        }
        return keys.count == index.documentCount ? keys : nil
    }

    /// Lower-case hex of a digest.
    /// - Parameter digest: Bytes.
    /// - Returns: Hex text.
    public static func hex(_ digest: Data) -> String {
        digest.map { String(format: "%02x", $0) }.joined()
    }

    // MARK: - Days

    /// A day's number: days since 1 January 1970 in the proleptic Gregorian calendar.
    ///
    /// Howard Hinnant's `days_from_civil`, exact for every Gregorian date, so no calendar object
    /// stands between a stored day and the one the TEI printed.
    /// - Parameters:
    ///   - year: Year.
    ///   - month: Month, 1 to 12.
    ///   - day: Day of the month.
    /// - Returns: The day's number.
    public static func day(year: Int, month: Int, day: Int) -> Int32 {
        let y = month <= 2 ? year - 1 : year
        let era = (y >= 0 ? y : y - 399) / 400
        let yearOfEra = y - era * 400
        let dayOfYear = (153 * (month > 2 ? month - 3 : month + 9) + 2) / 5 + day - 1
        let dayOfEra = yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear
        return Int32(era * 146_097 + dayOfEra - 719_468)
    }

    /// A day's year, month and day of the month: the inverse of ``day(year:month:day:)``.
    /// - Parameter number: Days since 1 January 1970.
    /// - Returns: The civil date.
    public static func civil(_ number: Int32) -> (year: Int, month: Int, day: Int) {
        let z = Int(number) + 719_468
        let era = (z >= 0 ? z : z - 146_096) / 146_097
        let dayOfEra = z - era * 146_097
        let yearOfEra = (dayOfEra - dayOfEra / 1460 + dayOfEra / 36_524 - dayOfEra / 146_096) / 365
        let dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100)
        let shifted = (5 * dayOfYear + 2) / 153
        let dayOfMonth = dayOfYear - (153 * shifted + 2) / 5 + 1
        let month = shifted < 10 ? shifted + 3 : shifted - 9
        return (year: yearOfEra + era * 400 + (month <= 2 ? 1 : 0), month: month, day: dayOfMonth)
    }

    /// A day as `yyyy-MM-dd`.
    /// - Parameter number: Days since 1 January 1970.
    /// - Returns: The ISO date.
    public static func isoDay(_ number: Int32) -> String {
        let date = civil(number)
        return String(format: "%04d-%02d-%02d", date.year, date.month, date.day)
    }

    // MARK: - Writers

    /// The dates binary.
    /// - Parameters:
    ///   - ranges: One per row, in row order.
    ///   - rowKeysDigest: The rows' keys digest.
    /// - Returns: The file's bytes.
    public static func datesBinary(ranges: [DayRange], rowKeysDigest: Data) -> Data {
        var data = header(magic: datesMagic, rows: ranges.count, records: ranges.count, detail: 0,
                          rowKeysDigest: rowKeysDigest, payload: ranges.count * bytesPerDayRange)
        for range in ranges {
            append(&data, UInt32(bitPattern: range.first))
            append(&data, UInt32(bitPattern: range.last))
        }
        return data
    }

    /// The links binary, in its order (``Link/<(_:_:)``): footnotes first, each block by citing row,
    /// then cited row.
    ///
    /// The links are sorted here whatever order they come in, because a reader knows a link's kind
    /// only by its place: the first `detail` are footnotes.
    /// - Parameters:
    ///   - links: The links.
    ///   - rowCount: Rows, the map's documents.
    ///   - rowKeysDigest: The rows' keys digest.
    /// - Returns: The file's bytes.
    public static func linksBinary(links: [Link], rowCount: Int, rowKeysDigest: Data) -> Data {
        let ordered = links.sorted()
        let footnotes = ordered.filter { $0.kind == .footnote }.count
        var data = header(magic: linksMagic, rows: rowCount, records: ordered.count,
                          detail: UInt32(footnotes), rowKeysDigest: rowKeysDigest,
                          payload: ordered.count * bytesPerLink)
        for link in ordered {
            append(&data, link.source)
            append(&data, link.target)
        }
        return data
    }

    /// The layout binary.
    /// - Parameters:
    ///   - positions: One per row, in row order.
    ///   - rowKeysDigest: The rows' keys digest.
    /// - Returns: The file's bytes.
    public static func layoutBinary(positions: [Position], rowKeysDigest: Data) -> Data {
        var data = header(magic: layoutMagic, rows: positions.count, records: positions.count,
                          detail: UInt32(gridExtent), rowKeysDigest: rowKeysDigest,
                          payload: positions.count * bytesPerPosition)
        for position in positions {
            append(&data, UInt16(bitPattern: position.x))
            append(&data, UInt16(bitPattern: position.y))
        }
        return data
    }

    /// A binary's header, with room reserved for its records.
    /// - Parameters:
    ///   - magic: The four-byte magic.
    ///   - rows: Rows.
    ///   - records: Records.
    ///   - detail: The field at offset 16.
    ///   - rowKeysDigest: The rows' keys digest, 32 bytes.
    ///   - payload: The records' bytes, reserved.
    /// - Returns: The header's 64 bytes.
    private static func header(magic: String, rows: Int, records: Int, detail: UInt32,
                               rowKeysDigest: Data, payload: Int) -> Data {
        precondition(rowKeysDigest.count == 32, "the rows' keys digest is a SHA-256")
        var data = Data()
        data.reserveCapacity(headerBytes + payload)
        data.append(contentsOf: Array(magic.utf8))
        append(&data, binaryVersion)
        append(&data, UInt32(rows))
        append(&data, UInt32(records))
        append(&data, detail)
        data.append(rowKeysDigest)
        data.append(Data(repeating: 0, count: headerBytes - data.count))
        return data
    }

    /// Appends a 32-bit value little-endian.
    /// - Parameters:
    ///   - data: Buffer.
    ///   - value: Value.
    private static func append(_ data: inout Data, _ value: UInt32) {
        withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
    }

    /// Appends a 16-bit value little-endian.
    /// - Parameters:
    ///   - data: Buffer.
    ///   - value: Value.
    private static func append(_ data: inout Data, _ value: UInt16) {
        withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
    }
}
