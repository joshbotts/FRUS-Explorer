// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// MARK: - ChartLineTests

/// The lines of Corpus and Person Analytics (row L176, the owner's answers 836 and 838): at zero where documents exist
/// and none matches, and broken where none exists.
///
/// Version history:
///   1.0 — 2026-12-23: row L176
@Suite("A line over time stands at zero where nothing matched, and breaks where nothing could (L176)")
struct ChartLineTests {

    /// *Sputnik*: 4 documents in 1954, none in 1955 or 1956, 32 in 1957. The line climbed from the 4 to the 32.
    @Test("Between two years with matches, the line comes down to zero in the years without")
    func zeroBetweenMatches() {
        let line = ChartLine.points(counted: [1954: 4, 1957: 32], held: 1953...1958)
        #expect(line.map(\.period) == [1953, 1954, 1955, 1956, 1957, 1958])
        #expect(line.map(\.value) == [0, 4, 0, 0, 32, 0])
        #expect(line.map(\.isCounted) == [false, true, false, false, true, false])
        #expect(Set(line.map(\.run)) == [0], "one stretch: every one of those years has documents")
        #expect(line.allSatisfy { !$0.isAlone })
    }

    /// Stalin: no volume that tags people has a document from 1940, 1941 or 1942, though 18,019 are dated then.
    @Test("Where there was no document to match, the line breaks, and stands at no zero")
    func breaksWithNothingToMatch() {
        let line = ChartLine.points(counted: [1938: 16, 1939: 27, 1943: 175, 1944: 86], held: [1938, 1939, 1943, 1944, 1945])
        #expect(line.map(\.period) == [1938, 1939, 1943, 1944, 1945])
        #expect(line.map(\.run) == [0, 0, 1, 1, 1])
        #expect(line.last?.value == 0, "1945 has documents, and none of them matches")
    }

    @Test("A stretch of zeros is drawn by its two ends")
    func zerosAreDrawnByTheirEnds() {
        let line = ChartLine.points(counted: [1900: 1], held: 1861...1992)
        #expect(line.map(\.period) == [1861, 1899, 1900, 1901, 1992])
        // A term that matches nothing has a flat line, not an absent one.
        #expect(ChartLine.points(counted: [Int: Int](), held: 1861...1992).map(\.period) == [1861, 1992])
        #expect(ChartLine.points(counted: [Int: Int](), held: [Int]()).isEmpty)
    }

    @Test("A period with nothing on either side is a dot, since no line can show it")
    func aLonePeriodIsADot() {
        let line = ChartLine.points(counted: [1865: 3], held: [1865, 1870, 1871])
        #expect(line.map(\.isAlone) == [true, false, false])
        #expect(line.map(\.run) == [0, 1, 1])
        // A counted period is held whether or not the caller's list has it.
        #expect(ChartLine.points(counted: [1880: 2], held: [1879, 1881]).map(\.value) == [0, 2, 0])
        #expect(ChartLine.points(counted: [1880: 2], held: [Int]()).map(\.isAlone) == [true])
    }

    @Test("Decades are neighbors ten years apart, and a share comes down to zero as a count does")
    func decades() {
        let line = ChartLine.points(counted: [1950: 0.25, 1980: 0.5], held: [1950, 1960, 1980, 1990], step: 10)
        #expect(line.map(\.value) == [0.25, 0, 0.5, 0])
        #expect(line.map(\.run) == [0, 0, 1, 1], "the 1970s hold nothing")
    }

    /// By day the whole series holds documents from 41,055 of 48,000 days, in 5,026 stretches. A day is a fortieth of a
    /// point there, so the line crosses it.
    @Test("A line by day crosses days too few to show, and in a chart of four years or less crosses none")
    func bridgesWhatCannotBeSeen() {
        let series = 0...48_000
        #expect(ChartLine.bridgedDays(across: series) == 32)
        #expect(ChartLine.bridgedDays(across: 0...1_460) == 0)
        let held = [10, 11, 13, 80]
        #expect(ChartLine.points(counted: [11: 2], held: held, bridging: 0).map(\.run) == [0, 0, 1, 2])
        #expect(ChartLine.points(counted: [11: 2], held: held, bridging: 1).map(\.run) == [0, 0, 0, 1])
    }

    /// The points left out sit on the line drawn, whatever the counts: at every period held, the line between the two
    /// drawn points about it is at that period's own count.
    @Test("Leaving out the middle of a stretch of zeros moves the line nowhere")
    func theLineIsTheWholeSeries() {
        var seed: UInt64 = 176
        func next(_ bound: Int) -> Int {
            seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Int(seed >> 33) % bound
        }
        for _ in 0..<200 {
            let held = (0..<60).filter { _ in next(4) > 0 }
            let counted = Dictionary(uniqueKeysWithValues: held.filter { _ in next(5) == 0 }.map { ($0, 1 + next(9)) })
            let line = ChartLine.points(counted: counted, held: held)
            for period in held {
                let before = line.last { $0.period <= period }, after = line.first { $0.period >= period }
                guard let before, let after, before.run == after.run else {
                    Issue.record("\(period) is held and stands on no stretch: \(held)")
                    continue
                }
                let share = before.period == after.period ? 0
                    : Double(period - before.period) / Double(after.period - before.period)
                let height = Double(before.value) + share * Double(after.value - before.value)
                #expect(height == Double(counted[period] ?? 0), "\(period) of \(held)")
            }
            // No stretch crosses a period with nothing in it.
            for (a, b) in zip(line, line.dropFirst()) where a.run == b.run {
                #expect((a.period...b.period).allSatisfy(held.contains), "\(a.period)–\(b.period) of \(held)")
            }
        }
    }
}

// MARK: - WholeDecadesTests

/// A chart by decade counts whole decades, and says so when the reader's years cut one (row L176).
///
/// Version history:
///   1.0 — 2026-12-23: row L176
@Suite("By decade, a chart counts whole decades, and its bars stand inside its axis (L176)")
struct WholeDecadesTests {

    @Test("Eisenhower's years cut two decades, and every year from 1950 to 1969 is counted")
    func covering() {
        #expect(WholeDecades.covering(1953...1961) == 1950...1969)
        #expect(WholeDecades.areCut(by: 1953...1961))
        #expect(WholeDecades.areCut(by: 1950...1961) && WholeDecades.areCut(by: 1953...1969))
        #expect(!WholeDecades.areCut(by: 1950...1969))
        #expect(WholeDecades.covering(1955...1955) == 1950...1959)
        #expect(WholeDecades.text(1953...1961) == "1953–1961")
        #expect(WholeDecades.text(1955...1955) == "1955")
    }

    @Test("Each decade's bar and label stand inside the axis, and no bar meets the next")
    func barsStandInsideTheAxis() {
        for years in [1953...1961, 1861...1992, 1955...1955, 1950...1959] {
            let axis = WholeDecades.axis(for: years), decades = WholeDecades.firstYears(in: years)
            #expect(decades.first == WholeDecades.covering(years).lowerBound)
            #expect(decades.last.map { $0 + 9 } == WholeDecades.covering(years).upperBound)
            for decade in decades {
                let bar = WholeDecades.bar(decade)
                #expect(axis.contains(bar.lowerBound) && axis.contains(bar.upperBound), "\(decade) in \(axis)")
                #expect(bar.contains(decade) && bar.count == 8, "a bar has a width of its own: \(bar)")
            }
            for (a, b) in zip(decades, decades.dropFirst()) {
                #expect(WholeDecades.bar(a).upperBound < WholeDecades.bar(b).lowerBound)
            }
        }
        #expect(WholeDecades.axis(for: 1953...1961) == 1945...1965, "it began at 1953, with the 1950s' bar at 1950")
    }
}

// MARK: - YearAxisTests

/// A chart over years has half a year of room at each end, and a place for each year when it has few (row L194).
///
/// Version history:
///   1.0 — 2026-12-30: row L194
@Suite("A chart over years has room for the whole of its first bar and its last (L194)")
struct YearAxisTests {

    /// A bar stands on its year, a year wide. On an axis of the years alone, half of the first bar and of the last fell
    /// outside it, and a chart of one year had no width at all.
    @Test("Each year has a whole year of the axis, one year shown alone included")
    func halfAYearAtEachEnd() {
        #expect(YearAxis.domain(for: 1946...1988, byDecade: false) == 1945.5...1988.5)
        #expect(YearAxis.domain(for: 1862...1862, byDecade: false) == 1861.5...1862.5)
        #expect(YearAxis.domain(for: 1861...1992, byDecade: false) == 1860.5...1992.5)
        // By decade it had its room already.
        #expect(YearAxis.domain(for: 1953...1961, byDecade: true) == 1945...1965)
    }

    @Test("Ten years or fewer have a line and a label each, as VoiceOver has a stop at each")
    func aLabelForEachYear() {
        #expect(YearAxis.marksEachYear(1948...1948) && YearAxis.marksEachYear(1948...1957))
        #expect(!YearAxis.marksEachYear(1948...1958) && !YearAxis.marksEachYear(1861...1992))
    }
}

// MARK: - PeriodNumberTests

/// A month and a day as numbers (row L176), against the calendar's own.
///
/// Version history:
///   1.0 — 2026-12-23: row L176
@Suite("A month or a day is one more than the one before it (L176)")
struct PeriodNumberTests {

    @Test("A day's number is the calendar's count of days, over every year of the series and its leap days")
    func daysMatchTheCalendar() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let stamp = Date.ISO8601FormatStyle(timeZone: .gmt).year().month().day()
        var day = try #require(PeriodNumber.day(of: "1861-01-01"))
        let last = try #require(PeriodNumber.day(of: "1992-12-31"))
        #expect(last - day == 48_211)
        #expect(PeriodNumber.day(of: "1970-01-01") == 0 && PeriodNumber.day(of: "1969-12-31") == -1)
        while day <= last {
            let text = Date(timeIntervalSince1970: Double(day) * 86_400).formatted(stamp)
            #expect(PeriodNumber.day(of: text) == day, "\(text)")
            day += 1
        }
    }

    @Test("A month's number goes up by one from December to January, and back to the month's first day")
    func months() throws {
        let december = try #require(PeriodNumber.month(of: "1899-12")), january = try #require(PeriodNumber.month(of: "1900-01"))
        #expect(january - december == 1)
        #expect(PeriodNumber.month(of: "1900-01-17") == january, "a day names its month")
        #expect(PeriodNumber.components(ofMonth: december) == DateComponents(year: 1899, month: 12, day: 1))
        #expect(PeriodNumber.components(ofMonth: january) == DateComponents(year: 1900, month: 1, day: 1))
    }

    @Test("A text that names no month or no day has no number")
    func noNumber() {
        for text in ["", "1969", "1969-13", "1969-00", "undated"] { #expect(PeriodNumber.month(of: text) == nil, "\(text)") }
        for text in ["", "1969", "1969-02", "1969-02-32", "1969-13-01"] { #expect(PeriodNumber.day(of: text) == nil, "\(text)") }
    }
}

// MARK: - ChartStopTests

/// What VoiceOver reads along a chart over years (row L188, #2401): the app's own stops, a decade each, where Swift Charts
/// wrote "1,940 to 1,960" and read every line of a chart as one.
///
/// Version history:
///   1.0 — 2026-12-29: row L188
@Suite("VoiceOver stops at each decade of a chart over years, and a year has no comma (L188, #2401)")
struct ChartStopTests {

    @Test("A whole decade, a part of one and one year each have a name, with no comma in a year")
    func names() {
        #expect(ChartStop.name(of: 1950...1959) == "1950s")
        #expect(ChartStop.name(of: 1953...1959) == "1953 to 1959")
        #expect(ChartStop.name(of: 1950...1958) == "1950 to 1958", "nine years aren't the decade")
        #expect(ChartStop.name(of: 1955...1964) == "1955 to 1964", "nor are ten that begin in the middle of one")
        #expect(ChartStop.name(of: 1953...1953) == "1953")
    }

    @Test("By year, the first and the last stop hold the years shown and no others")
    func byYear() {
        let counts = [1952: 100, 1953: 4, 1959: 6, 1960: 1, 1971: 3, 1972: 100]
        let stops = ChartStop.stops(over: 1953...1971, byDecade: false) { years in
            let count = counts.filter { years.contains($0.key) }.values.reduce(0, +)
            return count == 0 ? nil : "\(count)"
        }
        #expect(stops.map(\.name) == ["1953 to 1959", "1960s", "1970 to 1971"])
        #expect(stops.map(\.value) == ["10", "1", "3"], "1952 and 1972 aren't in the chart")
    }

    @Test("A chart by year stops at each year where it shows ten or fewer, and at each decade where it shows more")
    func fewYears() {
        func names(_ years: ClosedRange<Int>, byDecade: Bool = false) -> [String] {
            ChartStop.stops(over: years, byDecade: byDecade) { _ in "9 documents" }.map(\.name)
        }
        #expect(names(1961...1963) == ["1961", "1962", "1963"], "one stop for three bars would tell less than they do")
        #expect(names(1953...1953) == ["1953"])
        #expect(names(1958...1967).count == ChartStop.yearsApart)
        #expect(names(1958...1968) == ["1958 to 1959", "1960 to 1968"])
        #expect(names(1961...1963, byDecade: true) == ["1960s"], "its bar is the decade's, however few the years chosen")
        // A year with nothing in it is no stop, as a decade with nothing isn't.
        let counts = [1961: 14, 1963: 3]
        let stops = ChartStop.stops(over: 1961...1963, byDecade: false, series: "Berlin") { years in
            let count = counts.filter { years.contains($0.key) }.values.reduce(0, +)
            return count == 0 ? nil : "\(count)"
        }
        #expect(stops.map { "\($0.name): \($0.value)" } == ["Berlin, 1961: 14", "Berlin, 1963: 3"])
    }

    @Test("By decade, a stop is the whole decade, as its bar is")
    func byDecade() {
        let counts = [1950: 40, 1960: 7]
        let stops = ChartStop.stops(over: 1953...1961, byDecade: true) { years in
            counts.first { years.contains($0.key) }.map { "\($0.value)" }
        }
        #expect(stops.map(\.name) == ["1950s", "1960s"])
        #expect(stops.map(\.value) == ["40", "7"])
        #expect(stops.map(\.years) == [1950...1959, 1960...1969])
    }

    @Test("A decade with nothing in it is no stop, and each line's stops carry its name")
    func linesAndGaps() {
        let berlin = ChartStop.stops(over: 1950...1979, byDecade: false, series: "Berlin") { $0.contains(1965) ? nil : "9 documents" }
        #expect(berlin.map(\.name) == ["Berlin, 1950s", "Berlin, 1970s"])
        #expect(ChartStop.stops(over: 1950...1979, byDecade: false) { _ in nil }.isEmpty)
    }
}

// MARK: - DatedStopTests

/// What VoiceOver reads along a chart over days (row L217). Swift Charts read "Apr 9, 1961 at 12 AM to Apr 23, 1961 at 12 AM" there,
/// and one stop for all the terms compared.
///
/// Version history:
///   1.0 — 2026-12-31: row L217
@Suite("VoiceOver stops at the days, weeks, months or years of a chart over dates, by how much it shows (L217)")
struct DatedStopTests {

    /// The names of the stops from one day to another, on a chart whose every day has something.
    private static func names(_ first: String, _ last: String, marks: DatedStop.Length = .day) throws -> [String] {
        try stops(first, last, marks: marks) { _ in "9 documents" }.map(\.name)
    }

    /// The stops from one day to another, named as an American reader has them.
    private static func stops(_ first: String, _ last: String, marks: DatedStop.Length = .day, series: String? = nil,
                              value: (ClosedRange<Int>) -> String?) throws -> [DatedStop] {
        let start = try #require(PeriodNumber.day(of: first)), end = try #require(PeriodNumber.day(of: last))
        return DatedStop.stops(over: start...end, marks: marks, series: series, locale: Locale(identifier: "en_US"), value: value)
    }

    @Test("Two weeks or fewer have a stop to each day, and three months one to each week")
    func daysAndWeeks() throws {
        #expect(try Self.names("1962-10-22", "1962-10-22") == ["October 22, 1962"])
        let crisis = try Self.names("1962-10-16", "1962-10-29")
        #expect(crisis.count == DatedStop.most && crisis.first == "October 16, 1962" && crisis.last == "October 29, 1962")
        #expect(try Self.names("1962-10-16", "1962-10-30") == ["October 16 to 22, 1962", "October 23 to 29, 1962", "October 30, 1962"])
        let spring = try Self.names("1961-04-01", "1961-06-30")
        #expect(spring.count == 13 && spring.first == "April 1 to 7, 1961" && spring.last == "June 24 to 30, 1961")
        #expect(spring[4] == "April 29 to May 5, 1961")
    }

    @Test("A year has a stop to each month, three years one to each three months, and more a year or a decade")
    func monthsAndYears() throws {
        let year = try Self.names("1961-01-01", "1961-12-31")
        #expect(year.count == 12 && year.first == "January 1961" && year.last == "December 1961")
        let three = try Self.names("1961-01-01", "1963-12-31")
        #expect(three.count == 12 && three.first == "January to March 1961" && three.last == "October to December 1963")
        #expect(try Self.names("1958-01-01", "1963-12-31") == ["1958", "1959", "1960", "1961", "1962", "1963"])
        #expect(try Self.names("1945-01-01", "1960-12-31") == ["1945 to 1949", "1950s", "1960"])
        #expect(try Self.names("1861-01-01", "1992-12-31").count == DatedStop.most, "the whole series, a decade to a stop")
        #expect(try Self.names("1620-11-03", "1991-11-20").count == 38, "a document of 1620 leaves no decade out")
    }

    @Test("A month or a year that the chart cuts goes by the days it shows")
    func cutPeriods() throws {
        let names = try Self.names("1961-03-10", "1962-02-20")
        #expect(names.count == 12 && names[0] == "March 10 to 31, 1961" && names[1] == "April 1961" && names[11] == "February 1 to 20, 1962")
        let start = try #require(PeriodNumber.day(of: "1961-11-01")), end = try #require(PeriodNumber.day(of: "1962-01-31"))
        #expect(DatedStop.name(of: start...end, locale: Locale(identifier: "en_US")) == "November 1961 to January 1962")
    }

    @Test("No stop is shorter than what one mark stands for")
    func marks() throws {
        #expect(try Self.names("1962-10-01", "1962-10-31", marks: .month) == ["October 1962"])
        #expect(try Self.names("1961-01-01", "1963-12-31", marks: .year) == ["1961", "1962", "1963"])
    }

    @Test("A week with nothing in it is no stop, each line's stops carry its name, and every day is in one")
    func linesAndGaps() throws {
        let counts = [try #require(PeriodNumber.day(of: "1961-04-03")): 14, try #require(PeriodNumber.day(of: "1961-04-07")): 3,
                      try #require(PeriodNumber.day(of: "1961-04-15")): 5]
        let berlin = try Self.stops("1961-04-01", "1961-04-30", series: "Berlin") { days in
            let count = counts.filter { days.contains($0.key) }.values.reduce(0, +)
            return count == 0 ? nil : "\(count)"
        }
        #expect(berlin.map { "\($0.name): \($0.value)" } == ["Berlin, April 1 to 7, 1961: 17", "Berlin, April 15 to 21, 1961: 5"])
        for (first, last) in [("1962-10-16", "1962-10-30"), ("1960-02-01", "1960-03-31"), ("1899-12-20", "1901-01-10"), ("1861-04-01", "1992-10-31")] {
            let pieces = try Self.stops(first, last) { _ in "9 documents" }.map(\.days)
            #expect(pieces.first?.lowerBound == PeriodNumber.day(of: first) && pieces.last?.upperBound == PeriodNumber.day(of: last))
            #expect(zip(pieces, pieces.dropFirst()).allSatisfy { $0.upperBound + 1 == $1.lowerBound }, "\(first) to \(last)")
        }
    }

    @Test("A day's number and its place on a chart are one day")
    func places() throws {
        for text in ["1620-11-03", "1861-04-12", "1900-02-28", "1960-02-29", "1970-01-01", "1991-12-31"] {
            let day = PeriodNumber.components(ofDay: try #require(PeriodNumber.day(of: text)))
            #expect(String(format: "%04d-%02d-%02d", day.year ?? 0, day.month ?? 0, day.day ?? 0) == text)
        }
    }
}
