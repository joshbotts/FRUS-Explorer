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

import Testing
import Foundation
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// MARK: - SkippedMidnightDay

/// A day whose midnight a change of clocks skips, in its zone: the clocks there went from the day before to a moment
/// past the day's 00:00, so the day has no 00:00, and a strict `DateFormatter` in the zone reads it as no date (#2033).
///
/// The days are #2033's, measured by L57 on iOS 27.0's Foundation: the first three of each zone in its table of the
/// days from 1861 to 2000, and its four recent days. The app's Search tests read them too
/// (`SearchDateFilterZoneTests`).
///
/// Version history:
///   1.0 — #2033 (L62): initial implementation
struct SkippedMidnightDay: Sendable, CustomTestStringConvertible {
    /// The zone's identifier.
    let zoneID: String
    /// The day, as `yyyy-MM-dd`.
    let day: String

    /// The day and its zone, as a test's argument is named in a run's log.
    var testDescription: String { "\(day) in \(zoneID)" }

    /// The zone, which every identifier here names.
    func zone() throws -> TimeZone {
        try #require(TimeZone(identifier: zoneID), "no zone \(zoneID)")
    }

    /// The day's year, month and day.
    func components() throws -> (year: Int, month: Int, day: Int) {
        let fields = day.split(separator: "-").compactMap { Int($0) }
        try #require(fields.count == 3, "\(day) is not yyyy-MM-dd")
        return (fields[0], fields[1], fields[2])
    }

    /// The day's noon in its zone, a moment the day certainly has.
    func noon() throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try zone()
        let (year, month, dayOfMonth) = try components()
        return try #require(calendar.date(from: DateComponents(year: year, month: month, day: dayOfMonth, hour: 12)))
    }

    /// The day `date` falls on in this day's zone, read by a formatter, as a date picker there shows it, and not by any
    /// function under test.
    func shownDay(_ date: Date) throws -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = try zone()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    /// Every day of the issue's: 21 from its table and four recent ones.
    static let all: [SkippedMidnightDay] = [
        SkippedMidnightDay(zoneID: "America/Sao_Paulo", day: "1914-01-01"),
        SkippedMidnightDay(zoneID: "America/Sao_Paulo", day: "1932-10-03"),
        SkippedMidnightDay(zoneID: "America/Sao_Paulo", day: "1949-12-01"),
        SkippedMidnightDay(zoneID: "America/Havana", day: "1928-06-10"),
        SkippedMidnightDay(zoneID: "America/Havana", day: "1940-06-02"),
        SkippedMidnightDay(zoneID: "America/Havana", day: "1941-06-01"),
        SkippedMidnightDay(zoneID: "Asia/Beirut", day: "1920-03-28"),
        SkippedMidnightDay(zoneID: "Asia/Beirut", day: "1921-04-03"),
        SkippedMidnightDay(zoneID: "Asia/Beirut", day: "1922-03-26"),
        SkippedMidnightDay(zoneID: "America/Santiago", day: "1916-07-01"),
        SkippedMidnightDay(zoneID: "America/Santiago", day: "1918-09-10"),
        SkippedMidnightDay(zoneID: "America/Santiago", day: "1927-09-01"),
        SkippedMidnightDay(zoneID: "Asia/Tehran", day: "1935-06-13"),
        SkippedMidnightDay(zoneID: "Asia/Tehran", day: "1978-03-25"),
        SkippedMidnightDay(zoneID: "Asia/Tehran", day: "1979-05-26"),
        SkippedMidnightDay(zoneID: "Africa/Cairo", day: "1940-07-15"),
        SkippedMidnightDay(zoneID: "Africa/Cairo", day: "1941-04-15"),
        SkippedMidnightDay(zoneID: "Africa/Cairo", day: "1942-04-01"),
        SkippedMidnightDay(zoneID: "Asia/Tokyo", day: "1948-05-02"),
        SkippedMidnightDay(zoneID: "Asia/Tokyo", day: "1949-04-03"),
        SkippedMidnightDay(zoneID: "Asia/Tokyo", day: "1950-05-07"),
        SkippedMidnightDay(zoneID: "America/Sao_Paulo", day: "2018-11-04"),
        SkippedMidnightDay(zoneID: "America/Havana", day: "2024-03-10"),
        SkippedMidnightDay(zoneID: "Asia/Beirut", day: "2024-03-31"),
        SkippedMidnightDay(zoneID: "America/Santiago", day: "2024-09-08"),
    ]

    /// The issue's four recent days, from 2018 to 2024.
    static let recent: [SkippedMidnightDay] = all.filter { $0.day.hasPrefix("20") }
}

// MARK: - DateRangeDayTests

/// A day's two conversions, the kit's since #2033 (`DateRange.day(of:in:)`, `firstMoment(ofDay:in:)`): Search's date
/// filter on iPhone, iPad and the Mac, and the word cloud's date range, read and write a day through them.
///
/// Every test names its zone, for the reason `WordCloudDateRangeSkippedMidnightTests` gives. A day is read back here by
/// a formatter in its zone, which never fails to write one, and not by the functions under test.
///
/// Version history:
///   1.0 — #2033 (L62): initial implementation
@Suite("A day's two conversions, on days a change of clocks cuts short (#2033)")
struct DateRangeDayTests {

    @Test("A day whose midnight a change of clocks skips is read as its first moment, and written back as itself",
          arguments: SkippedMidnightDay.all)
    func aSkippedMidnightIsTheDaysFirstMoment(_ skipped: SkippedMidnightDay) throws {
        let zone = try skipped.zone()
        let date = try #require(DateRange.firstMoment(ofDay: skipped.day, in: zone),
                                "\(skipped.testDescription) read as no date")
        #expect(try skipped.shownDay(date) == skipped.day, "read as another day")
        #expect(try skipped.shownDay(date.addingTimeInterval(-1)) != skipped.day, "not the day's first moment")
        #expect(DateRange.day(of: date, in: zone) == skipped.day, "written back as another day")
    }

    /// The issue's four recent days, each a change to summer time at midnight: the clocks went from 23:59 to 01:00.
    @Test("The issue's four recent days begin at one in the morning, where their midnight would have been",
          arguments: SkippedMidnightDay.recent)
    func theRecentDaysBeginAtOne(_ skipped: SkippedMidnightDay) throws {
        let zone = try skipped.zone()
        let date = try #require(DateRange.firstMoment(ofDay: skipped.day, in: zone))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        let time = calendar.dateComponents([.hour, .minute, .second], from: date)
        #expect(time.hour == 1 && time.minute == 0 && time.second == 0,
                "\(skipped.testDescription) begins at \(String(describing: time.hour)):\(String(describing: time.minute))")
    }

    /// Havana left its mean time at noon on 19 July 1925, so that day has no 12:00: the calendar reads the noon forward,
    /// within the day, and the day still begins at its midnight.
    @Test("A day whose noon a change of clocks skips is still read as that day, from its midnight")
    func aSkippedNoon() throws {
        let skipped = SkippedMidnightDay(zoneID: "America/Havana", day: "1925-07-19")
        let zone = try skipped.zone()
        let date = try #require(DateRange.firstMoment(ofDay: skipped.day, in: zone))
        #expect(try skipped.shownDay(date) == "1925-07-19")
        #expect(try skipped.shownDay(date.addingTimeInterval(-1)) == "1925-07-18")
    }

    /// Samoa crossed the date line at the end of 29 December 2011, so its clocks went from that day to 31 December.
    @Test("A day the clocks skip whole is no day, and the days either side of it are days")
    func aDaySkippedWhole() throws {
        let zone = try #require(TimeZone(identifier: "Pacific/Apia"))
        #expect(DateRange.firstMoment(ofDay: "2011-12-30", in: zone) == nil)
        for day in ["2011-12-29", "2011-12-31"] {
            let date = try #require(DateRange.firstMoment(ofDay: day, in: zone), "\(day) read as no date in Apia")
            #expect(DateRange.day(of: date, in: zone) == day)
        }
    }

    @Test("A day whose midnight there is is read as that midnight",
          arguments: ["America/New_York", "UTC", "Asia/Tokyo", "Pacific/Kiritimati"])
    func aMidnightThatIs(_ zoneID: String) throws {
        let zone = try #require(TimeZone(identifier: zoneID))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        for day in ["1962-10-01", "1861-01-01", "1992-12-31", "1948-02-29"] {
            let date = try #require(DateRange.firstMoment(ofDay: day, in: zone), "\(day) read as no date in \(zoneID)")
            let named = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
            #expect(DateRange.day(of: date, in: zone) == day)
            #expect(named.hour == 0 && named.minute == 0 && named.second == 0, "\(day) in \(zoneID) is not its midnight")
        }
    }

    @Test("A string that names no day reads as no date",
          arguments: ["", "1962", "1962-10", "1962-10-1", "62-10-01", "1962-13-01", "1962-00-10", "1962-02-30",
                      "1962-10-01T00:00:00Z", "1962/10/01", "196a-10-01", "+962-10-01", "1962-10-01-"])
    func notADay(_ text: String) throws {
        let zone = try #require(TimeZone(identifier: "America/Sao_Paulo"))
        #expect(DateRange.firstMoment(ofDay: text, in: zone) == nil)
    }
}

// MARK: - WordCloudDateRangeSkippedMidnightTests

/// The word cloud's date range on a day whose midnight a change of clocks skips (#2033).
///
/// ## The defect
/// `WordCloudScope.day(fromISO:)` read a range's two days with a strict `DateFormatter` in the device's zone, which
/// reads such a day as no date. The range's two pickers then fell back to the year 1 (`.distantPast`) and to now
/// (`WordCloudView.swift`), its title printed the day's string, and *View in Chronology* handed Chronology no day.
///
/// ## Why every test names its zone
/// A unit test's process runs in the Mac's zone, New York's, which skips no midnight from 1861 to 2000, and the CI's
/// runner is in UTC, which skips none. So the conversions take their zone, and the tests pass the day's own.
///
/// Version history:
///   1.0 — #2033 (L62): initial implementation
@Suite("The word cloud's date range, on a day whose midnight a change of clocks skips (#2033)")
struct WordCloudDateRangeSkippedMidnightTests {

    @Test("A range's day is read as the day's first moment there, and written back as itself",
          arguments: SkippedMidnightDay.all)
    func aDayIsReadAsItsFirstMoment(_ skipped: SkippedMidnightDay) throws {
        let zone = try skipped.zone()
        let date = try #require(WordCloudScope.day(fromISO: skipped.day, in: zone),
                                "\(skipped.testDescription) read as no date: the pickers fall back to year 1 and now")
        #expect(try skipped.shownDay(date) == skipped.day, "the picker shows another day")
        #expect(try skipped.shownDay(date.addingTimeInterval(-1)) != skipped.day, "not the day's first moment")
        #expect(WordCloudScope.isoDay(from: date, in: zone) == skipped.day, "written back as another day")
    }

    @Test("A range's title names its days in words, as on any other day", arguments: SkippedMidnightDay.all)
    func theTitleNamesTheDays(_ skipped: SkippedMidnightDay) throws {
        let zone = try skipped.zone()
        let title = WordCloudScope.dateRangeTitle(startISO: skipped.day, endISO: skipped.day, in: zone)
        // The title's own template and locale, over a moment the day certainly has.
        let display = DateFormatter()
        display.locale = .autoupdatingCurrent
        display.timeZone = zone
        display.setLocalizedDateFormatFromTemplate("MMM d, yyyy")
        let words = try display.string(from: skipped.noon())
        #expect(!title.contains(skipped.day), "the title prints the day's string: \(title)")
        #expect(title.contains(words), "the title does not name \(words): \(title)")
    }
}

// MARK: - DateRangeTitleTests

/// A range of days in words, as a word cloud's title and Search's date filter write it (row L170, the owner's answer
/// 849).
///
/// Until then Search's filter printed the days as they are stored, "1962-10-16 to 1962-10-28" on iPhone and iPad and
/// "1962-10-16 – 1962-10-28" on the Mac, and a range of one day was said twice there and in a word cloud's title.
///
/// Version history:
///   1.0 — row L170 (2026-12-23): initial implementation
@Suite("A range of days in words, and one day once (row L170)")
struct DateRangeTitleTests {

    /// A range, the region that writes it, and what it reads.
    struct Example: Sendable, CustomTestStringConvertible {
        let region: String
        let first: String
        let last: String
        let title: String
        var testDescription: String { "\(first) to \(last) in \(region)" }
    }

    static let examples: [Example] = [
        Example(region: "en_US", first: "1962-10-16", last: "1962-10-28", title: "Oct 16, 1962 – Oct 28, 1962"),
        Example(region: "en_US", first: "1962-10-22", last: "1962-10-22", title: "Oct 22, 1962"),
        Example(region: "en_US", first: "1861-01-01", last: "1992-12-31", title: "Jan 1, 1861 – Dec 31, 1992"),
        // A region that writes the day first.
        Example(region: "en_GB", first: "1962-10-16", last: "1962-10-28", title: "16 Oct 1962 – 28 Oct 1962"),
        Example(region: "en_GB", first: "1962-10-22", last: "1962-10-22", title: "22 Oct 1962"),
    ]

    @Test("The two days as the region writes them, one day once, and the same days in every zone", arguments: examples)
    func theDaysInWords(_ example: Example) throws {
        for zoneID in ["America/New_York", "UTC", "Asia/Tokyo", "Pacific/Kiritimati"] {
            let zone = try #require(TimeZone(identifier: zoneID))
            #expect(WordCloudScope.dateRangeTitle(startISO: example.first, endISO: example.last, in: zone,
                                                  locale: Locale(identifier: example.region)) == example.title, "\(zoneID)")
        }
    }
}

// MARK: - VolumeRangeLabelSkippedMidnightTests

/// A volume's date range in words, on a day whose midnight a change of clocks skips (#2046).
///
/// ## The defect
/// The indexing summary card and the Mac's Corpus Browser read a range's two days with a strict `DateFormatter` in the
/// device's zone, which reads such a day as no date, and then printed the day's string, `1914-01-01`, where they print
/// *Jan 1914* on any other day. Both print through `DateRange.monthLabel(ofDay:in:locale:)` since L72.
///
/// Every test names its zone, for the reason `WordCloudDateRangeSkippedMidnightTests` gives.
///
/// Version history:
///   1.0 — #2046 (L72): initial implementation
@Suite("A volume's date range in words, on a day whose midnight a change of clocks skips (#2046)")
struct VolumeRangeLabelSkippedMidnightTests {

    @Test("A range's day is named by its month and year, as on any other day", arguments: SkippedMidnightDay.all)
    func theLabelNamesTheMonth(_ skipped: SkippedMidnightDay) throws {
        let zone = try skipped.zone()
        let locale = Locale(identifier: "en_US")
        let label = DateRange.monthLabel(ofDay: skipped.day, in: zone, locale: locale)
        // The label's own format and locale, over a moment the day certainly has.
        let display = DateFormatter()
        display.locale = locale
        display.timeZone = zone
        display.dateFormat = "MMM yyyy"
        #expect(label == display.string(from: try skipped.noon()),
                "\(skipped.testDescription) is named \(label ?? "by no month"): the label prints \(skipped.day)")
    }

    @Test("A day whose midnight there is is named as before, and a string that names no day is not")
    func aMidnightThatIs() throws {
        let zone = try #require(TimeZone(identifier: "America/New_York"))
        let locale = Locale(identifier: "en_US")
        #expect(DateRange.monthLabel(ofDay: "1914-01-01", in: zone, locale: locale) == "Jan 1914")
        #expect(DateRange.monthLabel(ofDay: "1962-10-22", in: zone, locale: locale) == "Oct 1962")
        #expect(DateRange.monthLabel(ofDay: "1962-13-01", in: zone, locale: locale) == nil)
    }
}

#if !SWIFT_PACKAGE // the suite sets the process's time zone, which the package's parallel run shares with every other suite: ChronologyQueryTests' locale tests read it there and failed at random (#2193)
// MARK: - LegacyDatelineZoneTests

/// Indexing's legacy dateline read in the zone of a device whose clocks skip the dateline's midnight (#2046).
///
/// ## The defect
/// `IndexingPipeline.parseDateISO(from:)`, step 5 of `extractStructuredDate(from:)`, for a document with no
/// machine-readable date, read a dateline with a strict `DateFormatter` in the device's zone. On a day whose midnight a
/// change of clocks skips there, its day forms read nothing, and its month-and-year form then read the dateline's
/// "January 1" as January of the year 1: `Washington, January 1, 1914.` stored `0001-01-01` in São Paulo's zone, and
/// `1914-01-01` in New York's. The read keeps no moment, only the day's string, so it reads in GMT since L72.
///
/// ## Why the process's zone is pinned
/// The read takes no zone: it is the device's zone that changed what it stored, so each test sets the process's zone,
/// as `ByDayTimeZoneTests` does, checks it is the one in force, and restores it. Serialized for that reason.
///
/// Xcode's unit target alone runs it, as it runs `ByDayTimeZoneTests` (#2193). `.serialized` orders the tests inside
/// the suite and not across suites, so in `swift test` a suite that read the current zone while this one had set it
/// saw the borrowed zone: at L113's landing the sections of `ChronologyQueryTests`' two locale tests fell at
/// São Paulo's midnight and New York's, and one label, "March 1969", was read back as "February 1969".
///
/// Version history:
///   1.0 — #2046 (L72): initial implementation
///   1.1 — L142 (#2193): Xcode's alone, as `ByDayTimeZoneTests` has been since S24a
@Suite("Indexing's legacy dateline read, in a zone whose clocks skip the day's midnight (#2046)", .serialized)
struct LegacyDatelineZoneTests {

    /// Runs `body` with the process's time zone set to `identifier`, then restores it.
    private func inZone<T>(_ identifier: String, _ body: () throws -> T) throws -> T {
        let original = getenv("TZ").map { String(cString: $0) }
        setenv("TZ", identifier, 1)
        NSTimeZone.resetSystemTimeZone()
        defer {
            if let original { setenv("TZ", original, 1) } else { unsetenv("TZ") }
            NSTimeZone.resetSystemTimeZone()
        }
        #expect(TimeZone.current.identifier == identifier, "the process's zone did not follow TZ")
        return try body()
    }

    /// The dateline a document of `skipped`'s day prints: "Washington, January 1, 1914."
    private func dateline(_ skipped: SkippedMidnightDay) throws -> String {
        let (year, month, day) = try skipped.components()
        let months = ["January", "February", "March", "April", "May", "June", "July", "August", "September",
                      "October", "November", "December"]
        return "Washington, \(months[month - 1]) \(day), \(year)."
    }

    @Test("A dateline is read as its own day, on a device whose clocks skip that day's midnight",
          arguments: SkippedMidnightDay.all)
    func readAsItsDay(_ skipped: SkippedMidnightDay) throws {
        let line = try dateline(skipped)
        let read = try inZone(skipped.zoneID) { IndexingPipeline.parseDateISO(from: line) }
        #expect(read == skipped.day, "\(line) read as \(read ?? "no date") in \(skipped.zoneID)")
    }

    @Test("The issue's two datelines, and one in a zone that skips no midnight")
    func theIssuesDatelines() throws {
        #expect(try inZone("America/Sao_Paulo") { IndexingPipeline.parseDateISO(from: "Washington, January 1, 1914.") }
                == "1914-01-01")
        #expect(try inZone("Asia/Tokyo") { IndexingPipeline.parseDateISO(from: "Tokyo, May 2, 1948.") } == "1948-05-02")
        #expect(try inZone("America/New_York") { IndexingPipeline.parseDateISO(from: "Washington, January 1, 1914.") }
                == "1914-01-01")
    }
}
#endif
