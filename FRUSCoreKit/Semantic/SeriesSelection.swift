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
// SemanticVectorsKit is a module of its own in a package; Xcode compiles its sources into the app
// target (project.yml), where its types are already in this module and the import is compiled out.
#if canImport(SemanticVectorsKit)
import SemanticVectorsKit
#endif

/// What the series views' selection cards read (row L79, the owner's request, decision 371): the day
/// a tap picks on the chronology and the documents dated to it, a document's first hop on the graph,
/// and the widest range Analytics' Chronology still draws by day around a date.
///
/// **A tap on the chronology picks a day, not a document** (the owner's answer, 2026-12-01): a
/// column is a count of the documents dated to one day, so the card lists them. The strip gives a
/// day about two thirds of a pixel at its widest, so a tap lands on a neighbourhood of days and
/// takes the nearest one that carries a document (``nearestDay(to:within:in:)``).
///
/// **The Chronology's range is the widest it still groups by day and lists whole.** Analytics'
/// Chronology groups by day while its range spans at most ``ChronologyGrouping/dayGroupingMaxDays``
/// days, and lists at most ``ChronologyGrouping/loadLimit`` rows from the range's start: past that
/// limit it stops before the range's end, and can stop before the day the reader came for. So the
/// window is the whole 366 days around the day when its rows fit, and otherwise the widest window
/// centred on it whose rows do (``chronologyRange(around:overlapping:)``). On a full library 82% of
/// the days a document is dated to keep the whole 366 days, and the narrowest is 119 days, around
/// 23 July 1945 (measured 2026-12-01 over a full index at version 77).
///
/// Version history:
///   1.0 — 2026-12-01 (row L79): initial implementation
public enum SeriesSelection {

    // MARK: - The chronology's day

    /// The day in a decade's column: a strip draws a day a column, from the decade's first day.
    ///
    /// - Parameters:
    ///   - column: The column the tap landed in, `0` for the decade's first day; clamped to the decade.
    ///   - row: The decade.
    /// - Returns: The day, as days since 1970-01-01.
    public static func day(atColumn column: Int, of row: SeriesChronology.DecadeRow) -> Int32 {
        guard row.dayCount > 0 else { return row.firstDay }
        return row.firstDay + Int32(min(max(column, 0), row.dayCount - 1))
    }

    /// The day nearest `day` within `radius` days on which `row` counts a document, the earlier on a
    /// tie, or `nil` when none within the radius does.
    ///
    /// - Parameters:
    ///   - day: Where the tap landed, as days since 1970-01-01.
    ///   - radius: How far the tap may miss, in days.
    ///   - row: The decade the tap landed in; a day outside it is never returned.
    /// - Returns: The day, or `nil`.
    public static func nearestDay(to day: Int32, within radius: Int, in row: SeriesChronology.DecadeRow) -> Int32? {
        let centre = Int(day - row.firstDay)
        guard centre >= 0, centre < row.dayCount else { return nil }
        for distance in 0...max(radius, 0) {
            for offset in distance == 0 ? [centre] : [centre - distance, centre + distance]
            where offset >= 0 && offset < row.dayCount && row.documents(onDay: offset) > 0 {
                return row.firstDay + Int32(offset)
            }
        }
        return nil
    }

    /// The next day after (or before) `day` in `chronology` on which it counts a document, across
    /// decades, or `nil` past the series' last (or first) one.
    ///
    /// - Parameters:
    ///   - day: The day to step from, as days since 1970-01-01.
    ///   - forward: `true` for the next day, `false` for the previous one.
    ///   - chronology: The chronology whose counts say which days carry a document.
    /// - Returns: The day, or `nil`.
    public static func step(from day: Int32, forward: Bool, in chronology: SeriesChronology) -> Int32? {
        if forward {
            for row in chronology.rows {
                // A decade wholly before the day starts past its own end, and is passed over.
                let start = max(Int(day - row.firstDay) + 1, 0)
                guard start < row.dayCount else { continue }
                for offset in start..<row.dayCount where row.documents(onDay: offset) > 0 {
                    return row.firstDay + Int32(offset)
                }
            }
        } else {
            for row in chronology.rows.reversed() {
                // A decade wholly after the day starts before its own first day, and is passed over.
                var offset = min(Int(day - row.firstDay) - 1, row.dayCount - 1)
                while offset >= 0 {
                    if row.documents(onDay: offset) > 0 { return row.firstDay + Int32(offset) }
                    offset -= 1
                }
            }
        }
        return nil
    }

    /// The documents dated to exactly one day, the scope's first.
    public struct DayDocuments: Equatable, Sendable {
        /// The rows dated to the day and in scope, in row order: every row when there is no scope.
        public let inScope: [Int]
        /// The rows dated to the day and outside the scope, in row order: none when there is no scope.
        public let others: [Int]
        /// Every row dated to the day.
        public var all: [Int] { inScope + others }
        /// Creates a day's documents.
        /// - Parameters:
        ///   - inScope: The rows in scope.
        ///   - others: The rows outside it.
        public init(inScope: [Int], others: [Int]) {
            self.inScope = inScope
            self.others = others
        }
    }

    /// The documents dated to `day` alone, as the chronology places them: a document dated to a span
    /// is not on any one day, so it is not listed.
    ///
    /// - Parameters:
    ///   - day: The day, as days since 1970-01-01.
    ///   - dates: Each row's days.
    ///   - scope: The map's scope flags, a byte per row, `0` in scope, or `nil` for the whole series.
    ///     Flags of another length than the rows are stale and are ignored.
    /// - Returns: The day's documents.
    public static func documents(onDay day: Int32, dates: SeriesDates, scope: [UInt8]?) -> DayDocuments {
        let flags = scope?.count == dates.rowCount ? scope : nil
        var inScope: [Int] = [], others: [Int] = []
        dates.forEachRange { row, range in
            guard range.isSingleDay, range.first == day else { return }
            if let flags, flags[row] != 0 { others.append(row) } else { inScope.append(row) }
        }
        return DayDocuments(inScope: inScope, others: others)
    }

    // MARK: - The graph's first hop

    /// A document one link away, and where the link stands.
    public struct Neighbour: Equatable, Hashable, Sendable {
        /// Its row.
        public let row: Int
        /// Whether the link stands in a footnote or in an editorial note or the text.
        public let kind: SeriesMapArtifacts.LinkKind
        /// Creates a neighbour.
        /// - Parameters:
        ///   - row: Its row.
        ///   - kind: Where the link stands.
        public init(row: Int, kind: SeriesMapArtifacts.LinkKind) {
            self.row = row
            self.kind = kind
        }
    }

    /// A document's links at the first hop.
    public struct FirstHop: Equatable, Sendable {
        /// The documents it cites, in the file's order: footnotes first, each block by row.
        public let cites: [Neighbour]
        /// The documents that cite it, in the same order.
        public let citedBy: [Neighbour]
        /// Creates a first hop.
        /// - Parameters:
        ///   - cites: The documents it cites.
        ///   - citedBy: The documents that cite it.
        public init(cites: [Neighbour], citedBy: [Neighbour]) {
            self.cites = cites
            self.citedBy = citedBy
        }
    }

    /// The documents `row` cites and the documents that cite it, one pass over the links: the
    /// bundled links name every document of the series, downloaded or not.
    ///
    /// - Parameters:
    ///   - row: The document's row.
    ///   - links: The series' links.
    /// - Returns: Its first hop.
    public static func firstHop(of row: Int, links: SeriesLinks) -> FirstHop {
        var cites: [Neighbour] = [], citedBy: [Neighbour] = []
        links.forEachLink { _, source, target, kind in
            if source == row { cites.append(Neighbour(row: target, kind: kind)) }
            if target == row { citedBy.append(Neighbour(row: source, kind: kind)) }
        }
        return FirstHop(cites: cites, citedBy: citedBy)
    }

    // MARK: - Analytics' Chronology around a day

    /// Days the whole window holds before its day: 183 before and 182 after make the 366 days
    /// ``ChronologyGrouping/dayGroupingMaxDays`` allows, the day counted.
    public static let daysBeforeInWholeWindow = Int32(ChronologyGrouping.dayGroupingMaxDays / 2)

    /// The whole window around `day`: the widest the Chronology groups by day.
    /// - Parameter day: The day, as days since 1970-01-01.
    /// - Returns: Its first and last days.
    public static func wholeChronologyWindow(around day: Int32) -> ClosedRange<Int32> {
        let before = daysBeforeInWholeWindow
        return (day - before)...(day + Int32(ChronologyGrouping.dayGroupingMaxDays) - 1 - before)
    }

    /// The widest window centred on `day` that Analytics' Chronology groups by day and lists whole:
    /// the whole window (``wholeChronologyWindow(around:)``) when fewer than
    /// ``ChronologyGrouping/loadLimit`` documents overlap it, and otherwise the widest window of
    /// `2 × h + 1` days around the day whose overlapping documents number fewer than that limit.
    ///
    /// - Parameters:
    ///   - day: The day, as days since 1970-01-01.
    ///   - rows: The first and last days of every document the device's index holds whose dates
    ///     overlap the whole window, as the Chronology counts them (`date_iso`, and `date_iso_max` or
    ///     `date_iso` when it has none). A narrower window's documents are among them.
    /// - Returns: The window's first and last days. At its narrowest it is the day alone.
    public static func chronologyRange(around day: Int32,
                                       overlapping rows: [(first: Int32, last: Int32)]) -> ClosedRange<Int32> {
        let whole = wholeChronologyWindow(around: day)
        let limit = ChronologyGrouping.loadLimit
        guard rows.count >= limit else { return whole }
        let firsts = rows.map { $0.first }.sorted()
        let lasts = rows.map { $0.last }.sorted()
        func overlapping(_ start: Int32, _ end: Int32) -> Int {
            countAtMost(end, in: firsts) - countBelow(start, in: lasts)
        }
        var low: Int32 = 0, high = daysBeforeInWholeWindow - 1
        while low < high {
            let middle = (low + high + 1) / 2
            if overlapping(day - middle, day + middle) < limit { low = middle } else { high = middle - 1 }
        }
        return (day - low)...(day + low)
    }

    /// The window as the ISO days the Chronology's date pickers and its read take.
    /// - Parameter window: The window, as days since 1970-01-01.
    /// - Returns: Its first and last days, `yyyy-MM-dd`.
    public static func isoDays(_ window: ClosedRange<Int32>) -> (start: String, end: String) {
        (SeriesMapArtifacts.isoDay(window.lowerBound), SeriesMapArtifacts.isoDay(window.upperBound))
    }

    /// A `yyyy-MM-dd` day (or the first ten characters of a longer stamp) as days since 1970-01-01,
    /// or `nil` when it is not one.
    /// - Parameter iso: The day.
    /// - Returns: The day's number.
    public static func dayNumber(fromISO iso: String) -> Int32? {
        let parts = iso.prefix(10).split(separator: "-")
        guard parts.count == 3, let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2]),
              (1...12).contains(month), (1...31).contains(day) else { return nil }
        return SeriesMapArtifacts.day(year: year, month: month, day: day)
    }

    /// How many of `sorted` are at most `value`.
    private static func countAtMost(_ value: Int32, in sorted: [Int32]) -> Int {
        var low = 0, high = sorted.count
        while low < high {
            let middle = (low + high) / 2
            if sorted[middle] <= value { low = middle + 1 } else { high = middle }
        }
        return low
    }

    /// How many of `sorted` are below `value`.
    private static func countBelow(_ value: Int32, in sorted: [Int32]) -> Int {
        var low = 0, high = sorted.count
        while low < high {
            let middle = (low + high) / 2
            if sorted[middle] < value { low = middle + 1 } else { high = middle }
        }
        return low
    }
}
