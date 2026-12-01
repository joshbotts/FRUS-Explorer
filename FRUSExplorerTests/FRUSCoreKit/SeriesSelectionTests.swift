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
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
#if canImport(SemanticVectorsKit)
import SemanticVectorsKit
#endif

/// The series views' selection rules (row L79): the day a tap picks on the chronology and the
/// documents dated to it, a document's first hop, and the widest range Analytics' Chronology still
/// groups by day and lists whole.
///
/// Version history:
///   1.0 — 2026-12-01 (row L79): initial implementation
@Suite("Series maps — what a tap selects, and the Chronology's range around a day")
struct SeriesSelectionTests {

    /// A rows' keys digest for fixtures.
    private static let digest = Data(repeating: 2, count: 32)

    /// A day's number.
    private static func day(_ year: Int, _ month: Int, _ day: Int) -> Int32 {
        SeriesMapArtifacts.day(year: year, month: month, day: day)
    }

    /// One day's range.
    private static func single(_ year: Int, _ month: Int, _ day: Int) -> SeriesMapArtifacts.DayRange {
        let number = Self.day(year, month, day)
        return SeriesMapArtifacts.DayRange(first: number, last: number)
    }

    /// Eight rows: three on 21 July 1945, one on 25 July and one on 2 August, a span over 1945, one
    /// in 1951 and one undated.
    private static func dates() throws -> SeriesDates {
        let ranges: [SeriesMapArtifacts.DayRange] = [
            single(1945, 7, 21), single(1945, 7, 25), single(1945, 7, 21),
            SeriesMapArtifacts.DayRange(first: day(1945, 1, 1), last: day(1945, 12, 31)),
            single(1945, 8, 2), single(1951, 3, 1), .undated, single(1945, 7, 21),
        ]
        return try SeriesDates(data: SeriesMapArtifacts.datesBinary(ranges: ranges, rowKeysDigest: digest))
    }

    /// The forties' row of the fixture's chronology.
    private static func forties() throws -> (SeriesChronology, SeriesChronology.DecadeRow) {
        let chronology = SeriesChronology(dates: try dates(), colours: nil, scope: nil)
        return (chronology, try #require(chronology.rows.first { $0.decade == 1940 }))
    }

    // MARK: - The chronology's day

    @Test("A column is a day from the decade's first, clamped to the decade")
    func dayAtColumn() throws {
        let (_, row) = try Self.forties()
        #expect(SeriesSelection.day(atColumn: 0, of: row) == Self.day(1940, 1, 1))
        #expect(SeriesSelection.day(atColumn: -5, of: row) == Self.day(1940, 1, 1))
        let potsdam = Int(Self.day(1945, 7, 21) - row.firstDay)
        #expect(SeriesSelection.day(atColumn: potsdam, of: row) == Self.day(1945, 7, 21))
        #expect(SeriesSelection.day(atColumn: 99_999, of: row) == Self.day(1949, 12, 31))
    }

    @Test("A tap takes the nearest day with a document within its reach, the earlier on a tie, never another decade's")
    func nearestDay() throws {
        let (_, row) = try Self.forties()
        #expect(SeriesSelection.nearestDay(to: Self.day(1945, 7, 21), within: 0, in: row) == Self.day(1945, 7, 21))
        // 23 July is two days from the 21st and two from the 25th: the earlier wins.
        #expect(SeriesSelection.nearestDay(to: Self.day(1945, 7, 23), within: 5, in: row) == Self.day(1945, 7, 21))
        #expect(SeriesSelection.nearestDay(to: Self.day(1945, 7, 24), within: 5, in: row) == Self.day(1945, 7, 25))
        #expect(SeriesSelection.nearestDay(to: Self.day(1945, 7, 23), within: 1, in: row) == nil)
        // A day in another decade is not this row's to answer.
        #expect(SeriesSelection.nearestDay(to: Self.day(1951, 3, 1), within: 10, in: row) == nil)
        // The reach is exact: the decade's first document is 2,027 days from 2 January 1940.
        let distance = Int(Self.day(1945, 7, 21) - Self.day(1940, 1, 2))
        #expect(distance == 2_027)
        #expect(SeriesSelection.nearestDay(to: Self.day(1940, 1, 2), within: distance, in: row) == Self.day(1945, 7, 21))
        #expect(SeriesSelection.nearestDay(to: Self.day(1940, 1, 2), within: distance - 1, in: row) == nil)
    }

    @Test("The card steps to the next and the previous day with a document, across decades, and stops at the ends")
    func step() throws {
        let (chronology, _) = try Self.forties()
        #expect(SeriesSelection.step(from: Self.day(1945, 7, 21), forward: true, in: chronology) == Self.day(1945, 7, 25))
        #expect(SeriesSelection.step(from: Self.day(1945, 8, 2), forward: true, in: chronology) == Self.day(1951, 3, 1))
        #expect(SeriesSelection.step(from: Self.day(1951, 3, 1), forward: false, in: chronology) == Self.day(1945, 8, 2))
        #expect(SeriesSelection.step(from: Self.day(1945, 7, 21), forward: false, in: chronology) == nil)
        #expect(SeriesSelection.step(from: Self.day(1951, 3, 1), forward: true, in: chronology) == nil)
    }

    @Test("A day's documents are those dated to it alone, the scope's first, and a stale scope is ignored")
    func documentsOnDay() throws {
        let dates = try Self.dates()
        let whole = SeriesSelection.documents(onDay: Self.day(1945, 7, 21), dates: dates, scope: nil)
        #expect(whole.inScope == [0, 2, 7] && whole.others.isEmpty)
        // Row 3's span covers the day and is not on it; row 2 is outside the scope.
        let scope: [UInt8] = [0, 0, 1, 0, 0, 0, 0, 0]
        let scoped = SeriesSelection.documents(onDay: Self.day(1945, 7, 21), dates: dates, scope: scope)
        #expect(scoped.inScope == [0, 7] && scoped.others == [2] && scoped.all == [0, 7, 2])
        let stale = SeriesSelection.documents(onDay: Self.day(1945, 7, 21), dates: dates, scope: [1, 1])
        #expect(stale.inScope == [0, 2, 7] && stale.others.isEmpty)
        #expect(SeriesSelection.documents(onDay: Self.day(1945, 7, 22), dates: dates, scope: nil).all.isEmpty)
    }

    // MARK: - The graph's first hop

    @Test("A document's first hop: what it cites and what cites it, footnotes first, each with its kind")
    func firstHop() throws {
        let links = try SeriesLinks(data: SeriesMapArtifacts.linksBinary(
            links: [
                .init(source: 0, target: 2, kind: .text),
                .init(source: 0, target: 1, kind: .footnote),
                .init(source: 3, target: 0, kind: .footnote),
                .init(source: 4, target: 0, kind: .text),
                .init(source: 1, target: 2, kind: .footnote),
            ],
            rowCount: 5, rowKeysDigest: Self.digest))
        let hop = SeriesSelection.firstHop(of: 0, links: links)
        #expect(hop.cites == [.init(row: 1, kind: .footnote), .init(row: 2, kind: .text)])
        #expect(hop.citedBy == [.init(row: 3, kind: .footnote), .init(row: 4, kind: .text)])
        let leaf = SeriesSelection.firstHop(of: 4, links: links)
        #expect(leaf.cites == [.init(row: 0, kind: .text)] && leaf.citedBy.isEmpty)
    }

    // MARK: - Analytics' Chronology around a day

    /// How many of `rows` overlap a window, as the Chronology counts them.
    private static func overlapping(_ rows: [(first: Int32, last: Int32)], _ window: ClosedRange<Int32>) -> Int {
        rows.filter { $0.first <= window.upperBound && $0.last >= window.lowerBound }.count
    }

    @Test("Under the list's limit the whole 366 days: 183 before the day and 182 after")
    func wholeWindow() throws {
        let centre = Self.day(1962, 10, 22)
        let whole = SeriesSelection.wholeChronologyWindow(around: centre)
        #expect(whole.lowerBound == centre - 183 && whole.upperBound == centre + 182)
        #expect(whole.count == ChronologyGrouping.dayGroupingMaxDays)
        let rows = (0..<4_999).map { k -> (first: Int32, last: Int32) in
            let number = centre - 183 + Int32(k % 366)
            return (number, number)
        }
        #expect(SeriesSelection.chronologyRange(around: centre, overlapping: rows) == whole)
    }

    @Test("Past the limit, the widest window centred on the day whose documents stay under it")
    func narrowedWindow() throws {
        let centre = Self.day(1945, 7, 21)
        // 16 to 17 documents a day across the whole window: 6,000 in all.
        let rows = (0..<6_000).map { k -> (first: Int32, last: Int32) in
            let number = centre - 183 + Int32(k % 366)
            return (number, number)
        }
        let window = SeriesSelection.chronologyRange(around: centre, overlapping: rows)
        #expect(window.contains(centre))
        #expect(centre - window.lowerBound == window.upperBound - centre)
        #expect(window.count < ChronologyGrouping.dayGroupingMaxDays)
        #expect(Self.overlapping(rows, window) < ChronologyGrouping.loadLimit)
        // The widest: a day more on each side reaches the limit.
        let wider = (window.lowerBound - 1)...(window.upperBound + 1)
        #expect(Self.overlapping(rows, wider) >= ChronologyGrouping.loadLimit)
    }

    @Test("When the day alone overlaps the limit, the window is the day")
    func dayAlone() throws {
        let centre = Self.day(1945, 7, 21)
        let spans = Array(repeating: (first: centre - 400, last: centre + 400), count: 5_000)
        #expect(SeriesSelection.chronologyRange(around: centre, overlapping: spans) == centre...centre)
    }

    @Test("ISO days to numbers and back, and a malformed day refused")
    func isoDays() throws {
        let number = try #require(SeriesSelection.dayNumber(fromISO: "1982-06-04"))
        #expect(number == Self.day(1982, 6, 4))
        #expect(SeriesSelection.dayNumber(fromISO: "1982-06-04T00:00:00+01:00") == number)
        let iso = SeriesSelection.isoDays(number...(number + 1))
        #expect(iso.start == "1982-06-04" && iso.end == "1982-06-05")
        #expect(SeriesSelection.dayNumber(fromISO: "1982-13-04") == nil)
        #expect(SeriesSelection.dayNumber(fromISO: "June 4") == nil)
    }
}
