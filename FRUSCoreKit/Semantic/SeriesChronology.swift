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

/// The series' chronology, counted under a scope (#2119, row L76): every document dated to a single
/// day, on its day, a row a decade, by the colour lens's slot.
///
/// `tools/series-maps/maps_chronology.py` draws the whole series this way for the website, and this
/// counts as it does, so a view of the whole series and the website's image say the same thing:
/// - **a document is drawn only when it is dated to one day**, from 1 January 1860; one dated to a
///   span, one dated before 1860 and one with no date are counted and not placed;
/// - **a decade's densest month** is the month with the most documents, the later of two that tie;
/// - **its busiest day** is every day with the most documents, earliest first.
///
/// **A scope counts the days again**, in one pass over the rows: the map's scope mask is a byte per
/// row, in the order the dates are in, so a row out of scope is skipped and nothing else changes.
/// The decades stay the whole series' (1860 to the decade of its last day) under any scope, so a
/// scope is read against the frame the series fills.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
public struct SeriesChronology: Equatable, Sendable {

    /// The first decade drawn, as the tool draws it: before it the series prints a handful of
    /// documents a year.
    public static let firstDecade = 1860

    /// Slots per day: the colour lens's palette (`SemanticMapColouring.paletteSize`).
    public static let slots = 16

    /// One decade's row.
    public struct DecadeRow: Equatable, Sendable {
        /// The decade's first year.
        public let decade: Int
        /// The number of the decade's first day (``SeriesMapArtifacts/day(year:month:day:)``).
        public let firstDay: Int32
        /// Days in the decade: 3,652 or 3,653.
        public let dayCount: Int
        /// Documents per day and slot: `counts[day * slots + slot]`, a day counted from ``firstDay``.
        public let counts: [UInt16]
        /// Documents placed in the decade.
        public let documents: Int
        /// The month with the most documents, or `nil` for a decade with none.
        public let densestMonth: Month?
        /// Every day with the most documents, earliest first; empty for a decade with none.
        public let busiestDays: [Int32]
        /// The documents on each of ``busiestDays``.
        public let busiestDayDocuments: Int

        /// The documents dated to one day of the decade.
        /// - Parameter offset: Days from ``firstDay``.
        /// - Returns: The day's documents, every slot together.
        public func documents(onDay offset: Int) -> Int {
            guard offset >= 0, offset < dayCount else { return 0 }
            var total = 0
            for slot in 0..<SeriesChronology.slots { total += Int(counts[offset * SeriesChronology.slots + slot]) }
            return total
        }
    }

    /// A month and its documents.
    public struct Month: Equatable, Sendable {
        /// Year.
        public let year: Int
        /// Month, 1 to 12.
        public let month: Int
        /// Documents dated to a day of it.
        public let documents: Int
    }

    /// The decades, from ``firstDecade`` to the decade of the series' last single day.
    public let rows: [DecadeRow]
    /// Documents in scope that are drawn: dated to one day, on or after 1 January 1860.
    public let placed: Int
    /// Documents in scope dated to a span of days, months or years.
    public let span: Int
    /// Documents in scope dated to one day before 1860.
    public let beforeFirstDecade: Int
    /// Documents in scope with no date.
    public let undated: Int
    /// The most documents on any one day in scope: the top of the chart's scale.
    public let peakDayDocuments: Int

    /// Counts the chronology.
    ///
    /// - Parameters:
    ///   - dates: Each row's days.
    ///   - colours: Each row's palette slot under the colour lens, in row order, or `nil` to count
    ///     every document in slot 0. A slot past the palette counts in slot 0.
    ///   - scope: The map's scope flags, a byte per row, `0` in scope, or `nil` for the whole series.
    public init(dates: SeriesDates, colours: [UInt8]?, scope: [UInt8]?) {
        let first = Self.firstDecade
        let firstDay = SeriesMapArtifacts.day(year: first, month: 1, day: 1)
        // The frame is the series', so it is found over every row, in scope or not: a first pass.
        var lastSeriesDay = Int32.min
        dates.forEachRange { _, range in
            if range.isSingleDay, range.first >= firstDay { lastSeriesDay = max(lastSeriesDay, range.first) }
        }
        let lastDecade = lastSeriesDay == .min
            ? first : SeriesMapArtifacts.civil(lastSeriesDay).year / 10 * 10
        let decades = Array(stride(from: first, through: lastDecade, by: 10))
        let decadeStarts = decades.map { SeriesMapArtifacts.day(year: $0, month: 1, day: 1) }

        var counts = decades.map { decade -> [UInt16] in
            let start = SeriesMapArtifacts.day(year: decade, month: 1, day: 1)
            let end = SeriesMapArtifacts.day(year: decade + 10, month: 1, day: 1)
            return [UInt16](repeating: 0, count: Int(end - start) * Self.slots)
        }
        var months = [[Int: Int]](repeating: [:], count: decades.count)
        var placed = 0, span = 0, early = 0, undated = 0
        // The second pass counts the rows in scope.
        dates.forEachRange { row, range in
            guard Self.inScope(row, scope) else { return }
            guard range.isDated else { undated += 1; return }
            guard range.isSingleDay else { span += 1; return }
            guard range.first >= firstDay else { early += 1; return }
            let civil = SeriesMapArtifacts.civil(range.first)
            let decadeIndex = (civil.year - first) / 10
            var slot = Int(colours.map { row < $0.count ? $0[row] : 0 } ?? 0)
            if slot >= Self.slots { slot = 0 }
            counts[decadeIndex][Int(range.first - decadeStarts[decadeIndex]) * Self.slots + slot] &+= 1
            months[decadeIndex][civil.year * 100 + civil.month, default: 0] += 1
            placed += 1
        }

        var rows: [DecadeRow] = []
        var peak = 0
        for (index, decade) in decades.enumerated() {
            let start = SeriesMapArtifacts.day(year: decade, month: 1, day: 1)
            let dayCount = counts[index].count / Self.slots
            var documents = 0, busiest = 0
            var busiestDays: [Int32] = []
            for offset in 0..<dayCount {
                var total = 0
                for slot in 0..<Self.slots { total += Int(counts[index][offset * Self.slots + slot]) }
                guard total > 0 else { continue }
                documents += total
                if total > busiest {
                    busiest = total
                    busiestDays = [start + Int32(offset)]
                } else if total == busiest {
                    busiestDays.append(start + Int32(offset))
                }
            }
            peak = max(peak, busiest)
            // The later of two months that tie, as the tool's `max` over (count, (year, month)) has it.
            let densest = months[index].max { lhs, rhs in
                (lhs.value, lhs.key) < (rhs.value, rhs.key)
            }
            rows.append(DecadeRow(
                decade: decade, firstDay: start, dayCount: dayCount, counts: counts[index],
                documents: documents,
                densestMonth: densest.map { Month(year: $0.key / 100, month: $0.key % 100, documents: $0.value) },
                busiestDays: busiestDays, busiestDayDocuments: busiest))
        }
        self.rows = rows
        self.placed = placed
        self.span = span
        self.beforeFirstDecade = early
        self.undated = undated
        self.peakDayDocuments = peak
    }

    /// A day's column height as a fraction of its row's, on the square-root scale the tool draws by:
    /// the busiest day fills the row, and a quiet decade's days still show.
    /// - Parameters:
    ///   - documents: The day's documents.
    ///   - peak: The most documents on any one day, the top of the scale.
    /// - Returns: A fraction from 0 to 1.
    public static func barFraction(documents: Int, peak: Int) -> Double {
        guard documents > 0, peak > 0 else { return 0 }
        return min(1, (Double(documents) / Double(peak)).squareRoot())
    }

    /// Whether a row is in scope.
    /// - Parameters:
    ///   - row: The row.
    ///   - scope: The flags, or `nil` for the whole series.
    /// - Returns: `true` when there is no scope or the row's flag is `0`.
    private static func inScope(_ row: Int, _ scope: [UInt8]?) -> Bool {
        guard let scope else { return true }
        return row < scope.count && scope[row] == 0
    }

    /// The busiest days of the whole chronology, earliest first, and their documents.
    public var busiestDays: (days: [Int32], documents: Int) {
        let days = rows.filter { $0.busiestDayDocuments == peakDayDocuments && peakDayDocuments > 0 }
            .flatMap(\.busiestDays)
        return (days: days.sorted(), documents: peakDayDocuments)
    }
}
