// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
// SemanticVectorsKit is a module of its own in a package; Xcode compiles its sources into the app target (project.yml).
#if canImport(SemanticVectorsKit)
import SemanticVectorsKit
#endif

// MARK: - WholeDecades

/// Years counted in whole decades, as every chart by decade counts them.
///
/// A mark by decade stands for all ten years, whichever of them the reader chose. *Berlin* in 1953–1961 has a bar for the
/// 1950s and one for the 1960s, which count 5,042 documents from 1950 to 1969, where 2,803 are in the years chosen. So a
/// chart whose years cut a decade says so, on screen and in what it saves. Person Analytics cut its decades to the years
/// chosen until row L176, and Khrushchev's line fell from 961 documents in the 1950s to 821 in the 1960s, of which two
/// years counted, where the decades themselves rise from 961 to 1,984.
///
/// Version history:
///   1.0 — 2026-12-23: row L176 (the owner's answers 836 and 838)
public enum WholeDecades {

    /// The whole decades that `years` touch: 1950–1969 for 1953–1961.
    public static func covering(_ years: ClosedRange<Int>) -> ClosedRange<Int> {
        first(years.lowerBound)...(first(years.upperBound) + 9)
    }

    /// Whether `years` start or end partway through a decade, so that whole decades hold years outside them.
    public static func areCut(by years: ClosedRange<Int>) -> Bool { covering(years) != years }

    /// The first year of each decade that `years` touch, where its mark stands and its label goes.
    public static func firstYears(in years: ClosedRange<Int>) -> [Int] {
        Array(stride(from: first(years.lowerBound), through: first(years.upperBound), by: 10))
    }

    /// The x-axis of a chart by decade: half a decade more at each end than the first and the last mark, so that a bar,
    /// which stands on its decade's first year, is drawn inside the plot. An axis of the years chosen began at 1953, with
    /// the 1950s' bar at 1950 to the left of it.
    public static func axis(for years: ClosedRange<Int>) -> ClosedRange<Int> {
        (first(years.lowerBound) - 5)...(first(years.upperBound) + 5)
    }

    /// The years a decade's bar is drawn across: eight, about its first year, where its label is.
    ///
    /// The width is in years because Swift Charts has no other way to give one here. Corpus Analytics asked for
    /// `.ratio(0.8)`, a share of the axis's step, and an axis of plain numbers has no step: on macOS 27.3 no bar was drawn
    /// at all, and a chart of one term by decade was its gray curve alone.
    ///
    /// - Parameter decade: The decade's first year.
    /// - Returns: The span: 1946 up to 1954 for the 1950s.
    public static func bar(_ decade: Int) -> Range<Int> { (decade - 4)..<(decade + 4) }

    /// The years chosen as a sentence names them: "1953–1961", or "1953" for one.
    public static func text(_ years: ClosedRange<Int>) -> String {
        years.lowerBound == years.upperBound ? String(years.lowerBound)
            : "\(String(years.lowerBound))–\(String(years.upperBound))"
    }

    /// The first year of the decade that `year` is in.
    private static func first(_ year: Int) -> Int { year / 10 * 10 }
}

// MARK: - YearAxis

/// The x-axis of Corpus Analytics' charts over years (row L194).
///
/// A bar stands on its year, so an axis of exactly the years shown cut the first bar and the last in half. Over 1861–1992 that
/// was a sliver at each edge. A chart opens on its scope's own years now, and 43 volumes cover a single one: such a chart was
/// a bar with no year under it.
///
/// Version history:
///   1.0 — 2026-12-30: row L194
public enum YearAxis {

    /// The axis: half a year more at each end than the years shown, or, for decades, half a decade more (``WholeDecades/axis(for:)``).
    ///
    /// - Parameters:
    ///   - years: The years the chart shows.
    ///   - byDecade: Whether its marks are decades'.
    public static func domain(for years: ClosedRange<Int>, byDecade: Bool) -> ClosedRange<Double> {
        let ends = byDecade ? WholeDecades.axis(for: years) : years
        let room = byDecade ? 0 : 0.5
        return Double(ends.lowerBound) - room...Double(ends.upperBound) + room
    }

    /// Whether each year has a line and a label of its own: on a chart of ten years or fewer, where the marks that Swift Charts
    /// chooses can fall between two years.
    public static func marksEachYear(_ years: ClosedRange<Int>) -> Bool { years.count <= ChartStop.yearsApart }
}

// MARK: - ChartStop

/// One stop that VoiceOver makes along a chart over years: a decade, the years of one that the chart shows, or a single year
/// where it shows few.
///
/// Swift Charts makes stops of its own, and over plain numbers they don't serve. It writes a year as it would a count
/// ("1,940 to 1,960", #2401), reads none of the names and values that the marks are given once it groups them, and puts
/// every line of a chart in one stop, so that two people's documents are heard as one person's. So each chart over years
/// gives its own, which say what the chart shows for the decade, in the words of its marks. The years one by one are in the
/// chart's table, and are stops themselves on a chart of ten years or fewer (``yearsApart``).
///
/// Version history:
///   1.0 — 2026-12-29: row L188
public struct ChartStop: Equatable, Sendable {
    /// The most years that are each a stop. The whole series is fourteen decades, so a chart cut to a few years has no more stops
    /// than one of them all, where a decade to a stop would leave 1961–1963 as a single one.
    public static let yearsApart = 10

    /// The years, or the whole decade where a mark stands for one.
    public let years: ClosedRange<Int>
    /// What VoiceOver calls it: "1950s", "1953 to 1959", or "Berlin, 1950s" where the chart has several lines.
    public let name: String
    /// What the chart shows there: "339 documents".
    public let value: String

    /// The stops along one line or one row of bars, from the first year shown to the last: one to a decade, or one to a year on a
    /// chart by year that shows ``yearsApart`` or fewer.
    ///
    /// - Parameters:
    ///   - years: The years the chart shows.
    ///   - byDecade: Whether a mark stands for a decade, and so for its years outside `years` too (``WholeDecades``).
    ///   - series: The line's name, where the chart has several.
    ///   - value: What the chart shows for some of its years, or `nil` where it shows nothing, which is no stop.
    /// - Returns: The stops, in order.
    public static func stops(over years: ClosedRange<Int>, byDecade: Bool, series: String? = nil,
                             value: (ClosedRange<Int>) -> String?) -> [ChartStop] {
        let apart = !byDecade && years.count <= yearsApart
        let each = apart ? years.map { $0...$0 } : WholeDecades.firstYears(in: years).map { first in
            byDecade ? first...(first + 9) : (first...(first + 9)).clamped(to: years)
        }
        return each.compactMap { shown in
            value(shown).map {
                ChartStop(years: shown, name: [series, name(of: shown)].compactMap { $0 }.joined(separator: ", "), value: $0)
            }
        }
    }

    /// Some years by name: "1950s" for a whole decade, "1953 to 1959" for a part of one, and "1953" for one year.
    public static func name(of years: ClosedRange<Int>) -> String {
        let first = String(years.lowerBound), last = String(years.upperBound)
        if years.lowerBound % 10 == 0, years.count == 10 {
            return String(format: String(localized: "analytics.chart.stop.decade %@", defaultValue: "%@s"), first)
        }
        guard years.count > 1 else { return first }
        return joined(first, last)
    }

    /// Two years by name, or two months (``DatedStop``): "1953 to 1959", "January to March 1961".
    static func joined(_ first: String, _ last: String) -> String {
        String(format: String(localized: "analytics.chart.stop.years %@ %@", defaultValue: "%1$@ to %2$@"), first, last)
    }
}

// MARK: - DatedStop

/// One stop that VoiceOver makes along a chart over days: a day, a week, a month, three months, a year or a decade, the shortest
/// that leaves the chart ``most`` stops or fewer.
///
/// Swift Charts makes stops over dates too, of a length of its own, and names each by its moments. Along three months of days it
/// read "Apr 9, 1961 at 12 AM to Apr 23, 1961 at 12 AM, varies between 1 and" so many, where no bar is two weeks long, the hour
/// means nothing, and nothing says how many documents the two weeks have. And it puts every line of a chart in one stop, as it does
/// over years (``ChartStop``).
///
/// Version history:
///   1.0 — 2026-12-31: row L217
public struct DatedStop: Equatable, Sendable {
    /// The most stops a chart has: as many as the whole series has decades. Only a range of more decades than that has more.
    public static let most = 14

    /// How long a stop is.
    public enum Length: Int, CaseIterable, Sendable {
        case day, week, month, quarter, year, decade

        /// The last day of the piece of this length that begins at `first`. A week is any seven days, and the others end where the
        /// calendar's do.
        fileprivate func end(from first: Int) -> Int {
            let day = SeriesMapArtifacts.civil(Int32(first))
            /// The day before a month begins, the thirteenth being next year's first.
            func before(_ month: Int, of year: Int) -> Int {
                Int(SeriesMapArtifacts.day(year: month > 12 ? year + 1 : year, month: month > 12 ? month - 12 : month, day: 1)) - 1
            }
            switch self {
            case .day: return first
            case .week: return first + 6
            case .month: return before(day.month + 1, of: day.year)
            case .quarter: return before((day.month - 1) / 3 * 3 + 4, of: day.year)
            case .year: return before(1, of: day.year + 1)
            case .decade: return before(1, of: day.year / 10 * 10 + 10)
            }
        }

        /// `days` in pieces of this length, or `nil` where there are more than `limit`.
        fileprivate func pieces(of days: ClosedRange<Int>, limit: Int) -> [ClosedRange<Int>]? {
            var pieces: [ClosedRange<Int>] = [], first = days.lowerBound
            while first <= days.upperBound {
                guard pieces.count < limit else { return nil }
                let last = min(end(from: first), days.upperBound)
                pieces.append(first...last)
                first = last + 1
            }
            return pieces
        }
    }

    /// The days, counted from January 1, 1970, as ``PeriodNumber/day(of:)`` counts them.
    public let days: ClosedRange<Int>
    /// What VoiceOver calls it: "April 2 to 8, 1961", "April 1961", or "Berlin, April 1961" where the chart has several lines.
    public let name: String
    /// What the chart shows there: "31 documents".
    public let value: String

    /// The stops along one line or one row of bars, from the first day shown to the last.
    ///
    /// - Parameters:
    ///   - days: The days the chart shows, counted from January 1, 1970.
    ///   - marks: What one mark stands for. No stop is shorter.
    ///   - series: The line's name, where the chart has several.
    ///   - locale: The locale that names the days.
    ///   - value: What the chart shows for some of its days, or `nil` where it shows nothing, which is no stop.
    /// - Returns: The stops, in order.
    public static func stops(over days: ClosedRange<Int>, marks: Length = .day, series: String? = nil,
                             locale: Locale = .autoupdatingCurrent, value: (ClosedRange<Int>) -> String?) -> [DatedStop] {
        let lengths = Length.allCases.drop { $0.rawValue < marks.rawValue }
        let pieces = lengths.lazy.compactMap { $0.pieces(of: days, limit: most) }.first ?? Length.decade.pieces(of: days, limit: .max) ?? []
        return pieces.compactMap { shown in
            value(shown).map {
                DatedStop(days: shown, name: [series, name(of: shown, locale: locale)].compactMap { $0 }.joined(separator: ", "), value: $0)
            }
        }
    }

    /// Some days by name: "April 5, 1961" or "April 2 to 8, 1961". Whole months and whole years have their own names, "April 1961",
    /// "January to March 1961", "1961" and "1960s".
    public static func name(of days: ClosedRange<Int>, locale: Locale = .autoupdatingCurrent) -> String {
        let first = SeriesMapArtifacts.civil(Int32(days.lowerBound)), last = SeriesMapArtifacts.civil(Int32(days.upperBound))
        let next = SeriesMapArtifacts.civil(Int32(days.upperBound + 1))
        guard first.day == 1, next.day == 1 else {
            return SemanticMapDateRange(Int32(days.lowerBound), Int32(days.upperBound)).name(locale: locale)
        }
        if first.month == 1, next.month == 1 { return ChartStop.name(of: first.year...last.year) }
        let ending = SeriesMapsExport.monthName(year: last.year, month: last.month, locale: locale)
        guard (first.year, first.month) != (last.year, last.month) else { return ending }
        return ChartStop.joined(first.year == last.year ? SeriesMapsExport.monthName(first.month, locale: locale)
                                    : SeriesMapsExport.monthName(year: first.year, month: first.month, locale: locale), ending)
    }
}

// MARK: - ChartLine

/// One point of a line over time.
///
/// Version history:
///   1.0 — 2026-12-23: row L176
public struct ChartLinePoint<Value: Equatable & Sendable>: Equatable, Sendable {
    /// The period: a year, a decade's first year, or a month or a day as a number (``PeriodNumber``).
    public let period: Int
    /// What was counted in it, or zero for a period that held documents and no match.
    public let value: Value
    /// Which unbroken stretch of the line it is in, from 0. A chart joins the points of one stretch and no others.
    public let run: Int
    /// Whether the period had a match, rather than being here to bring the line down to zero.
    public let isCounted: Bool
    /// Whether it is the only point of its stretch, which a line cannot draw: the chart draws a dot.
    public var isAlone = false
}

/// The line through a count over time, with nothing hidden between its points: it drops to zero in a period that held
/// documents of which none matched, and breaks where there was no document to match.
///
/// The charts joined each period with a match to the next one that had any. *Sputnik* is in 4 documents from 1954, in
/// none from 1955 or 1956, and in 32 from 1957, and its line climbed across 1955 and 1956 as though it had matches
/// there. For people the zeros need more: a document in a volume whose editors tagged people. No document from 1941
/// names Stalin, because the editors of those volumes tagged no one, so his line breaks there.
///
/// **A stretch of zeros is drawn by its two ends.** The points between them would sit on the line and add nothing, and
/// by day there can be 48,000 of them. So a line has at most two points more for each gap between its matches.
///
/// Corpus and Person Analytics both draw their lines from here, so that the two can't part again.
///
/// Version history:
///   1.0 — 2026-12-23: row L176 (the owner's answers 836 and 838)
public enum ChartLine {

    /// The points to draw.
    ///
    /// - Parameters:
    ///   - counted: What was counted in each period with a match.
    ///   - held: The periods with a document that could have matched. One with a match is taken as held.
    ///   - step: How far apart neighboring periods are: 10 for decades known by their first year.
    ///   - bridging: The longest gap, in periods, that the line crosses without breaking (``bridgedDays(across:)``).
    /// - Returns: The points in order of time.
    public static func points<Value: AdditiveArithmetic & Sendable>(
        counted: [Int: Value], held: some Sequence<Int>, step: Int = 1, bridging: Int = 0
    ) -> [ChartLinePoint<Value>] {
        // The two in order, each period once, with whether it had a match. `held` comes sorted, which costs one pass.
        let matched = counted.keys.sorted()
        var periods: [(period: Int, isCounted: Bool)] = []
        var next = matched.startIndex
        for period in held.sorted() where periods.last?.period != period {
            while next < matched.endIndex, matched[next] < period {
                periods.append((matched[next], true))
                next += 1
            }
            let isCounted = next < matched.endIndex && matched[next] == period
            periods.append((period, isCounted))
            if isCounted { next += 1 }
        }
        periods.append(contentsOf: matched[next...].map { ($0, true) })

        let reach = step * (1 + bridging)
        var points: [ChartLinePoint<Value>] = []
        var run = 0
        for (index, entry) in periods.enumerated() {
            let before = index > 0 && entry.period - periods[index - 1].period <= reach ? periods[index - 1] : nil
            let after = index + 1 < periods.count && periods[index + 1].period - entry.period <= reach ? periods[index + 1] : nil
            if before == nil, index > 0 { run += 1 }
            // A zero is drawn where the line reaches it: beside a match, or at either end of the stretch.
            guard entry.isCounted || before?.isCounted ?? true || after?.isCounted ?? true else { continue }
            points.append(ChartLinePoint(period: entry.period, value: entry.isCounted ? counted[entry.period] ?? .zero : .zero,
                                         run: run, isCounted: entry.isCounted, isAlone: before == nil && after == nil))
        }
        return points
    }

    /// How many days without a document a line by day crosses without breaking: those too few to show. A chart of the
    /// whole series is 48,000 days wide, and a gap of a day in it is a fortieth of a point; without this, *sputnik*'s 106
    /// days would be joined by some 9,000 marks. In a chart of four years or less every gap breaks the line.
    ///
    /// - Parameter days: The first and the last day of the chart (``PeriodNumber/day(of:)``).
    /// - Returns: The number of days: one for each point of a chart 1,500 points wide.
    public static func bridgedDays(across days: ClosedRange<Int>) -> Int {
        (days.upperBound - days.lowerBound) / 1_500
    }
}

// MARK: - PeriodNumber

/// A month or a day as a whole number, one more than the month or the day before it, so that a line can tell a neighbor
/// from a gap (``ChartLine``).
///
/// The numbers come from a stored day's text, and no time zone is asked, so none can move a day across midnight (#1327). A
/// day is the count of days from January 1, 1970, in the Gregorian calendar.
///
/// Version history:
///   1.0 — 2026-12-23: row L176
///   1.1 — 2026-12-31: row L217 — a day by its number, to place a stop on a chart (``components(ofDay:)``)
public enum PeriodNumber {

    /// A month's number from `yyyy-MM`, or from a day in it; `nil` for a text that names no month.
    public static func month(of text: String) -> Int? {
        let parts = text.split(separator: "-", maxSplits: 2)
        guard parts.count >= 2, let year = Int(parts[0]), let month = Int(parts[1]), (1...12).contains(month)
        else { return nil }
        return year * 12 + month - 1
    }

    /// A day's number from `yyyy-MM-dd`; `nil` for a text that names no day.
    public static func day(of text: String) -> Int? {
        let parts = text.split(separator: "-")
        guard parts.count == 3, let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2]),
              (1...12).contains(month), (1...31).contains(day) else { return nil }
        // Years that begin in March put February's leap day last, so a month's place in the year is one sum.
        let y = month > 2 ? year : year - 1
        let era = (y >= 0 ? y : y - 399) / 400, yearOfEra = y - era * 400
        let dayOfYear = (153 * (month > 2 ? month - 3 : month + 9) + 2) / 5 + day - 1
        return era * 146_097 + yearOfEra * 365 + yearOfEra / 4 - yearOfEra / 100 + dayOfYear - 719_468
    }

    /// The first day of a month, to place it on a chart.
    public static func components(ofMonth month: Int) -> DateComponents {
        DateComponents(year: month / 12, month: month % 12 + 1, day: 1)
    }

    /// A day by its number, to place it on a chart.
    public static func components(ofDay day: Int) -> DateComponents {
        let day = SeriesMapArtifacts.civil(Int32(day))
        return DateComponents(year: day.year, month: day.month, day: day.day)
    }
}
