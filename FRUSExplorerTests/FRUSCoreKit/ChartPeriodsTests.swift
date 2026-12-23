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
