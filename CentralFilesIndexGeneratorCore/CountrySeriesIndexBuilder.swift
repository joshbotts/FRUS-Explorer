// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - CountrySeriesHarvestResult

/// The built series index plus survey diagnostics from the harvest pass.
public struct CountrySeriesHarvestResult: Sendable, Equatable {
    public let index: CountrySeriesIndex
    /// Total descendant records returned for the series.
    public let totalRecords: Int
    /// Records at the series' resolution level (the candidate rolls).
    public let resolutionRecords: Int
    /// Rolls whose geographic key could not be determined.
    public let rollsWithoutGeo: Int
    /// Rolls whose date range could not be parsed.
    public let rollsWithoutDate: Int
    /// Rolls whose title gives one date, two inverted, or a year that isn't theirs, dated by the rolls beside them in
    /// their file unit (`CountrySeriesIndexBuilder.boundedByNeighbours`, L105 and L187).
    public let rollsBoundedByNeighbours: Int
    /// Sample titles whose geo did not resolve (capped).
    public let sampleNoGeo: [String]
    /// Sample titles whose date did not parse (capped).
    public let sampleNoDate: [String]

    public var rollCount: Int { index.rolls.count }
}

// MARK: - CountrySeriesIndexBuilder

/// Builds a `CountrySeriesIndex` from harvested catalog records for one diplomatic series.
///
/// Pure (no I/O): all logic is testable without the network.
///
/// Version history:
///   1.0 — Session 2026-06-15: Phase 2
///   1.1 — 2026-12-05 (L105, #2070): a roll whose title gives one date, or two inverted, dated by its neighbours
///   1.2 — 2026-12-22 (L163, the owner's answer 732): a start whose year's last digit can't be read, dated by the roll
///         before
///   1.3 — 2026-12-28 (L187, #2359): a title that prints a wrong year, dated by the roll it follows on from: 46 rolls,
///         Greece's of 1876 and Great Britain's notes of 1880 among them
///   1.4 — 2026-12-28 (L187): a roll whose title misprints a year is marked, for its page to say which days it covers; and titles
///         that run backwards are read with a 6 for an 8, or an 8 for a 6, where the rolls beside them leave one way: 30 rolls
///   1.5 — 2026-12-29 (L187): `69, Part 2` of the despatches from Central America ends on the one day its title gives
///   1.6 — 2026-12-31 (L214, the owner's answer 1106): twelve of those despatches' rolls, which the Catalog gives no title, have their
///         days from the University of Colorado's list of the film
public enum CountrySeriesIndexBuilder {

    public static func build(
        category: CountrySeriesCategory,
        records: [CatalogRecord],
        maxSamples: Int = 25
    ) -> CountrySeriesHarvestResult {
        var rolls: [CountryRoll] = []
        var startDecades: [Int?] = []
        var seenNaIds = Set<String>()
        var resolutionRecords = 0
        var noGeo: [String] = []
        var noDate: [String] = []

        for record in records {
            guard let parsed = CountrySeriesParser.parse(record, category: category) else { continue }
            guard seenNaIds.insert(record.naId).inserted else { continue }
            resolutionRecords += 1

            // Drop an OCR-mangled bound (a stray case number in the title parsed as an implausible
            // year — measured 8 such rolls: "…August 31, 139" → 1596, "Nov. 1, 11186 -" → 1318).
            // The country series are all pre-1906, so a year outside 1780–1911 is untrustworthy;
            // dropping it keeps the valid bound instead of producing an inverted range that would
            // silently exclude the roll from every date-filtered query (mirrors `CountryRoll.matches`).
            let startISO = Self.plausibleDate(parsed.dateRange?.startISO)
            let endISO = Self.plausibleDate(parsed.dateRange?.endISO)

            if parsed.geoKeys.isEmpty { noGeo.append(record.title) }
            if startISO == nil && endISO == nil {
                noDate.append(record.title)
            }

            rolls.append(CountryRoll(
                naId: record.naId,
                title: record.title,
                geoKeys: parsed.geoKeys,
                startISO: startISO,
                endISO: endISO,
                catalogURL: NARACatalogHarvestClient.catalogIDBase + record.naId,
                fileUnitNaId: record.parentFileUnitNaId,
                fileUnitTitle: record.parentFileUnitTitle))
            startDecades.append(parsed.dateRange?.startDecade)
        }

        let bounded = Self.boundedByNeighbours(rolls, startDecades: startDecades)
        let index = CountrySeriesIndex(
            category: category.rawValue,
            seriesNaId: category.seriesNaId,
            displayName: category.displayName,
            rolls: bounded.rolls.map { roll in
                var roll = roll
                if roll.endISO == nil, Self.oneDespatch.contains(roll.naId) { roll.endISO = roll.startISO }
                if roll.title == Self.noTitle, let days = Self.daysByAnotherList[roll.naId] {
                    (roll.startISO, roll.endISO, roll.datesFrom) = (days.first, days.last, "University of Colorado")
                }
                roll.titleMisprintsYear = Self.titleMisprintsYear(roll) ? true : nil
                return roll
            })

        return CountrySeriesHarvestResult(
            index: index,
            totalRecords: records.count,
            resolutionRecords: resolutionRecords,
            rollsWithoutGeo: noGeo.count,
            rollsWithoutDate: noDate.count,
            rollsBoundedByNeighbours: bounded.count,
            sampleNoGeo: Array(noGeo.prefix(maxSamples)),
            sampleNoDate: Array(noDate.prefix(maxSamples)))
    }

    /// The rolls that hold one despatch and its papers, by their own titles, where nothing beside them can say so: each ends on the day
    /// its title gives (L187).
    ///
    /// `69/Part 2/Central America/Nicaragua, Costa Rica/and Salvador./Williams L. Merry./December 8, 1900/Claim of
    /// Salvador/Commercial Co/vs/Salvador/…` is one despatch, with its papers on the claim. ``boundedByNeighbours(_:startDecades:)``
    /// closes such a roll on its day where the day lies in a neighbour's span, but this one's neighbours are two of the twelve that the
    /// Catalog calls `No Title`. With no last day it was offered to every later letter from the three states, 79 of them in *FRUS*.
    private static let oneDespatch: Set = ["188501086"]

    /// What the Catalog calls a roll it gives no title.
    static let noTitle = "No Title"

    /// The first and the last day of each roll that the Catalog calls ``noTitle``, by NAID: twelve of the 93 of M219, our despatches
    /// from Central America (L214).
    ///
    /// They are the University of Colorado Libraries' (`m219.xlsx`, from libguides.colorado.edu/naramicro/m219, downloaded on
    /// 2026-12-31 with the owner's yes, answer 1106), which the Catalog's titles bear out. The Catalog has the film's rolls in order,
    /// and the list's numbers run one ahead of them, with its first `(missing)` and its last without one. Paired so, of the 81
    /// rolls that have titles:
    ///
    /// - 35 have the title's own days in the list, and 38 have days that fall inside the title's by a month or less, since the list
    ///   gives the first and last letters and most titles whole months;
    /// - seven differ at one end or both: by a day (`188479118`), five days (`188461345`, whose title opens on August 29, 1861), two
    ///   weeks (`188463066`), a month (`188453378`, `188457778`), four months (`188491625`, whose last day the list gives to two
    ///   rolls), and a year (`188454862`, two volumes on one roll);
    /// - and `69/Part 2`, one claim's papers, has no days in the list.
    ///
    /// Each of the twelve lies between the titled rolls on either side of it. The roll before `69/Part 2` holds papers of the same
    /// day, December 8, 1900. The National Archives' own roll lists are in print alone (*Diplomatic Records*, 1986).
    static let daysByAnotherList: [String: (first: String, last: String)] = [
        // Guatemala and Honduras.
        "188489737": ("1904-10-05", "1905-07-26"),
        "188490639": ("1905-08-12", "1906-04-09"),
        "188491111": ("1906-04-09", "1906-08-14"),
        // Nicaragua, Costa Rica, and El Salvador.
        "188496204": ("1896-01-04", "1896-10-26"),
        "188496757": ("1896-11-02", "1897-09-30"),
        "188497271": ("1897-10-01", "1898-05-28"),
        "188497917": ("1898-06-05", "1899-03-31"),
        "188498593": ("1899-04-01", "1899-12-29"),
        "188499267": ("1900-01-04", "1900-11-24"),
        "188499873": ("1900-12-01", "1901-11-30"),
        "188500518": ("1900-12-08", "1900-12-08"),
        "188501478": ("1901-12-01", "1902-07-30"),
    ]

    /// Dates by the rolls beside it a roll whose title the grammar cannot date in full: one date, or two that run
    /// backwards (L105, #2070). Either matched a lookup far outside the roll's span (`CountryRoll.matchesDates`). So
    /// did a title whose dates run in order and misprint a year (L187, #2359), and some hid the roll's own letters.
    ///
    /// An item-level series numbers its rolls in each file unit as they run: of the pairs of adjacent rolls whose own
    /// dates read in order, 98% start in order. So the rolls on either side of a roll in its file unit, ordered by
    /// NAID, say where it lies. Only a neighbour its own title dates in order is evidence, so two broken rolls side by
    /// side stay as they read, and so does a roll without a good neighbour on the side a rule needs.
    ///
    /// - A roll whose start's year has lost its last digit starts in the first year of its decade that follows the
    ///   previous roll (`Apr. 2, 189&-Aug. 11, 1906` after one that ends on 28 March 1896: in 1896, L163). With no good
    ///   roll before, it starts in the decade's first year, as its title was read.
    /// - A roll with one date, whose title holds one month and day (`HistoricalDateParser.monthDayCount(in:)`) that
    ///   lies in a neighbour's span, is that one day: an annex or a single item (`Volume 82-Germany: Annex Dec. 9,
    ///   1904`, read as an end).
    /// - Any other roll with one date, with a good neighbour on each side, runs from the earlier of its date and the
    ///   previous roll's end to the later of its date and the next roll's start (`Volume 129: December 1, 1905 -
    ///   February`).
    /// - A roll with two dates inverted, with a good neighbour on each side, keeps the date that lies in order with
    ///   them, and the other is theirs: the next roll's start for an end, the previous roll's end for a start
    ///   (`Despatches: January 3, 1883 - February 15, 1866` ends by 3 April 1886). Where both dates or neither lie in
    ///   order, it stays.
    /// - A roll with two dates in order, of which one or both run over a roll beside it, has the year in which it follows
    ///   on from that roll within a month (``followingOn(_:from:to:)``). The roll before counts as this rule left it, so
    ///   two in a row can be put right.
    /// - Last, one roll whose two dates are inverted, or several in a row, have the one reading of their years that puts them
    ///   in order between the roll before and the roll after, a 6 for an 8 or an 8 for a 6 (``onlyReading(of:from:to:)``,
    ///   L187). It takes the place of the date that a neighbour lent, since it's the roll's own.
    ///
    /// The rolls it leaves (9 with one date, of which ``oneDespatch`` closes one, and 13 inverted of 6,654, measured
    /// 2026-12-29) stay in the hands of the guards the app reads them through. A file-unit roll has no file unit above it
    /// and is never bounded.
    ///
    /// - Parameters:
    ///   - rolls: A series' rolls, dated by their titles alone.
    ///   - startDecades: For each roll, its `DateRangeISO.startDecade`.
    /// - Returns: The rolls in the same order, and how many the rule dated.
    static func boundedByNeighbours(_ rolls: [CountryRoll],
                                    startDecades: [Int?]) -> (rolls: [CountryRoll], count: Int) {
        /// The dates of the roll at `position`, where its title gives both, in full and in order.
        func span(_ position: Int) -> (start: String, end: String)? {
            guard startDecades[position] == nil, let start = rolls[position].startISO,
                  let end = rolls[position].endISO, start <= end else { return nil }
            return (start, end)
        }
        /// The dates of the roll at `position`, where its title gives both and the first of them is the later.
        func backwards(_ position: Int) -> (start: String, end: String)? {
            guard startDecades[position] == nil, let start = rolls[position].startISO,
                  let end = rolls[position].endISO, start > end else { return nil }
            return (start, end)
        }
        var result = rolls
        /// The dates that the roll at `position` has been given so far, where they are in order.
        func inOrder(_ position: Int) -> (start: String, end: String)? {
            guard let start = result[position].startISO, let end = result[position].endISO, start <= end else { return nil }
            return (start, end)
        }
        var dated: Set<Int> = []
        var units: [String: [Int]] = [:]
        for (position, roll) in rolls.enumerated() {
            guard let unit = roll.fileUnitNaId, !unit.isEmpty else { continue }
            units[unit, default: []].append(position)
        }
        /// What the last rule may take for evidence: a roll dated in order whose title names a month and a day.
        func evidence(_ position: Int) -> (start: String, end: String)? {
            HistoricalDateParser.monthDayCount(in: rolls[position].title) > 0 ? span(position) : nil
        }
        for members in units.values {
            var corrected: [Int: (start: String, end: String)] = [:]
            let ordered = members.sorted {
                (Int(rolls[$0].naId) ?? .max, rolls[$0].naId) < (Int(rolls[$1].naId) ?? .max, rolls[$1].naId)
            }
            for (place, position) in ordered.enumerated() {
                let roll = rolls[position]
                guard roll.startISO != nil || roll.endISO != nil else { continue }
                let previous = place > 0 ? span(ordered[place - 1]) : nil
                let next = place + 1 < ordered.count ? span(ordered[place + 1]) : nil
                let bounds: (start: String, end: String)?
                if let own = span(position) {
                    guard place > 0, place + 1 < ordered.count else { continue }
                    let before = ordered[place - 1], after = ordered[place + 1]
                    bounds = Self.followingOn(own, from: corrected[before] ?? evidence(before), to: evidence(after))
                    corrected[position] = bounds
                } else if let decade = startDecades[position], let start = roll.startISO, let end = roll.endISO {
                    // The start's month and day in each year of its decade: the first that follows the roll before.
                    guard let previous else { continue }
                    let starts = (0...9).map { "\(decade)\($0)\(start.dropFirst(4))" }
                    bounds = starts.first { previous.end <= $0 && $0 <= end }.map { (start: $0, end: end) }
                } else if let start = roll.startISO, let end = roll.endISO {
                    // Inverted: keep the date in order with the neighbours, when exactly one is.
                    guard let previous, let next else { continue }
                    let startInOrder = previous.start <= start && start <= next.start
                    let endInOrder = previous.end <= end && end <= next.end
                    guard startInOrder != endInOrder else { continue }
                    let candidate = startInOrder ? (start: start, end: next.start) : (start: previous.end, end: end)
                    bounds = candidate.start <= candidate.end ? candidate : nil
                } else if let date = roll.startISO ?? roll.endISO {
                    let inSpan = [previous, next].contains { neighbour in
                        neighbour.map { $0.start <= date && date <= $0.end } ?? false
                    }
                    if inSpan && HistoricalDateParser.monthDayCount(in: roll.title) == 1 {
                        bounds = (start: date, end: date)
                    } else if let previous, let next {
                        bounds = (start: min(date, previous.end), end: max(date, next.start))
                    } else {
                        bounds = nil
                    }
                } else {
                    bounds = nil
                }
                guard let bounds else { continue }
                result[position].startISO = bounds.start
                result[position].endISO = bounds.end
                dated.insert(position)
            }
            var place = 0
            while place < ordered.count {
                let first = place
                while place < ordered.count, backwards(ordered[place]) != nil { place += 1 }
                guard place > first else {
                    place += 1
                    continue
                }
                let run = ordered[first..<place]
                guard first > 0, place < ordered.count, let before = inOrder(ordered[first - 1]),
                      let after = inOrder(ordered[place]),
                      let read = Self.onlyReading(of: run.compactMap(backwards), from: before.end, to: after.start) else { continue }
                for (position, dates) in zip(run, read) {
                    result[position].startISO = dates.start
                    result[position].endISO = dates.end
                    dated.insert(position)
                }
            }
        }
        return (result, dated.count)
    }

    /// The dates of a run of rolls whose titles all run backwards, where just one way of reading their years puts the run in order
    /// between the roll before it and the roll after it, and `nil` where none does, or more than one (L187).
    ///
    /// The catalogue's titles take a 6 for an 8, and an 8 for a 6. `June 18, 1882-Dec. 15, 1863` doesn't say which of its years is
    /// wrong, and the next roll's title, `Jan. 4, 1884-July 13, 1868`, is no better. But the one before them ends on 18 April 1862
    /// and the one after begins on 18 June 1866, so they are of 1862 to 1863 and of 1864 to 1866: Venezuela's despatches, which
    /// every letter from Caracas of 1861 to 1894 was offered.
    ///
    /// 52 titles run backwards, and 30 of them have one reading (measured 2026-12-28). Nothing here asks that a roll meet the one
    /// beside it, and 28 of the 30 do, within a month. 21 of them had a date that a neighbour lent, and 9 none that was in order.
    /// Of the letters of *FRUS* that were given rolls, 421 were given one of the 30 for a day it doesn't hold, and three, of 1867
    /// and 1868 from the legation of Chile, found another's roll in place of their own. No letter loses a roll that holds its day.
    ///
    /// - Parameters:
    ///   - run: The rolls' dates, as their titles give them, in the order of the file unit.
    ///   - previousEnd: The last day of the roll before the run.
    ///   - nextStart: The first day of the roll after it.
    private static func onlyReading(of run: [(start: String, end: String)], from previousEnd: String,
                                    to nextStart: String) -> [(start: String, end: String)]? {
        var found: [[(start: String, end: String)]] = []
        func extend(_ read: [(start: String, end: String)], after earlier: String) {
            guard found.count < 2 else { return }
            guard read.count < run.count else {
                if Self.isInPlace(nextStart, after: earlier) { found.append(read) }
                return
            }
            for start in Self.readings(of: run[read.count].start) where Self.isInPlace(start, after: earlier) {
                for end in Self.readings(of: run[read.count].end) where start <= end {
                    extend(read + [(start: start, end: end)], after: end)
                }
            }
        }
        extend([], after: previousEnd)
        return found.count == 1 ? found[0] : nil
    }

    /// An ISO date as it is, and with a 6 for an 8 or an 8 for a 6 in the last two figures of its year, one or both, in the years of
    /// the series.
    private static func readings(of date: String) -> [String] {
        let year = Array(date.prefix(4))
        func either(_ figure: Character) -> [Character] { figure == "6" || figure == "8" ? ["6", "8"] : [figure] }
        var readings: [String] = []
        for tens in either(year[2]) {
            for units in either(year[3]) {
                readings.append(String([year[0], year[1], tens, units]) + String(date.dropFirst(4)))
            }
        }
        return readings.filter { plausibleDate($0) != nil }
    }

    /// A roll's dates with the year put right that its title misprints, or `nil` where the rolls beside it don't show one
    /// (L187, #2359).
    ///
    /// The rolls of a file unit follow on from one another, most of them within days. So where a roll's date runs over the
    /// roll beside it, and in another year it would meet that roll within a month, the title has the year wrong:
    /// - **Its start:** `Apr. 15, 1800-Mar. 31, 1891`, after one that ends on 31 March 1890, starts in 1890.
    /// - **Its end:** `Sept. 21, 1848-Dec. 19, 1880`, before one that starts on 2 January 1861, ends in 1860.
    /// - **Both,** by the same number of years, where it lies wholly outside the rolls on either side: `Feb. 26-Aug. 19,
    ///   1878`, after one that ends on 25 February 1876, is of 1876.
    ///
    /// Nothing in such a title shows the misprint: the years are clear ones, and years of the series.
    ///
    /// **A year that would only fit is no evidence.** Mexico's `December 21, 1859-February 15, 1862`, after one that ends in
    /// May 1861, fits in 1861 alone, but holds Corwin's letter of June 1861 (frus1865p3/d520), and Denmark's `Jan. 5,
    /// 1889-May 24, 1890` has an annex after it, of 17 September 1889. Neither would meet the roll beside it, and both stay.
    ///
    /// Read against their neighbours one by one, 46 rolls of the 6,654 have such a title: 26 at the start, 15 at the end and
    /// 5 at both. Of the letters of *FRUS* that were given rolls, 1,398 were given one of these for a day it doesn't hold, 554
    /// of them Great Britain's `Nov. 1, 1860--0ct. 20, 1881`, and 54 found none, or not theirs, for want of one.
    ///
    /// - Parameters:
    ///   - own: The roll's dates, as its title gives them.
    ///   - previous: The dates of the roll before it, where they are evidence.
    ///   - next: The dates of the roll after it, likewise.
    private static func followingOn(_ own: (start: String, end: String), from previous: (start: String, end: String)?,
                                    to next: (start: String, end: String)?) -> (start: String, end: String)? {
        guard let previous, let next, let first = Int(own.start.prefix(4)), let last = Int(own.end.prefix(4)) else { return nil }
        let years = (1780...1911).lazy
        if own.end < previous.start || own.start > next.end {
            return years.map { (start: "\($0)\(own.start.dropFirst(4))", end: "\($0 + last - first)\(own.end.dropFirst(4))") }
                .first { isWithinAMonth($0.start, after: previous.end) && $0.end <= next.end }
        }
        if own.start < previous.start, previous.end <= own.end, own.end <= next.start {
            return years.map { (start: "\($0)\(own.start.dropFirst(4))", end: own.end) }
                .first { isWithinAMonth($0.start, after: previous.end) && $0.start <= $0.end }
        }
        if own.end > next.end, previous.end <= own.start, own.start <= next.start {
            return years.map { (start: own.start, end: "\($0)\(own.end.dropFirst(4))") }
                .first { isWithinAMonth(next.start, after: $0.end) && $0.start <= $0.end }
        }
        return nil
    }

    /// Whether a roll's title misprints a year: it prints two days, they are the first and the last that the roll covers, and
    /// one of them or both are in another year (L187).
    ///
    /// Three rules move a year and leave its day. A year before the series begins is the OCR's or the typist's (`Aug. 24-Nov.
    /// 20, 1661` is of 1861, `HistoricalDateParser.correctYear(_:)`); a year in which the roll follows on from the one beside it
    /// takes the place of one in which it doesn't (``followingOn(_:from:to:)``); and a title that runs backwards is read by the
    /// rolls beside it (``onlyReading(of:from:to:)``). So the roll's days are proved where its title has them both, and a page
    /// can give them. A title with a day that isn't the roll's is left out, since a neighbour gave the date: `Despatches: October
    /// 8, 1885 - December 3, 1868` ends where the next roll starts. So is one whose dates still run backwards, one that names a
    /// month alone (`Dec. 6, 1695-Aug. 1897`), and a year that the OCR broke, which is no misprint (`189&`, `l858`).
    ///
    /// 165 of the 6,654 rolls have such a title (measured 2026-12-28): 94 of the despatches, 53 of the consuls' and 18 of the
    /// notes from foreign missions. 1,003 letters of *FRUS* are offered one, and 832 of them no other roll.
    ///
    /// - Parameter roll: A roll with the dates it will have in the index.
    static func titleMisprintsYear(_ roll: CountryRoll) -> Bool {
        guard let start = roll.startISO, let end = roll.endISO, start <= end else { return false }
        let printed = HistoricalDateParser.printedDays(in: roll.title)
        guard printed.count == 2, printed[0].monthDay == start.suffix(5), printed[1].monthDay == end.suffix(5) else {
            return false
        }
        return zip(printed, [start, end]).contains { day, date in
            day.year.map { $0 != Int(date.prefix(4)) } ?? false
        }
    }

    /// Whether an ISO date is another's day or follows it by a month at most, counting every month as 31 days.
    private static func isWithinAMonth(_ later: String, after earlier: String) -> Bool {
        daysBetween(earlier, later).map { (0...31).contains($0) } ?? false
    }

    /// Whether a roll that begins on `start` can stand after one that ends on `end`: rolls side by side overlap by a month at most.
    private static func isInPlace(_ start: String, after end: String) -> Bool {
        daysBetween(end, start).map { $0 >= -31 } ?? false
    }

    /// The days from one ISO date to another, counting every month as 31 days.
    private static func daysBetween(_ earlier: String, _ later: String) -> Int? {
        func day(_ date: String) -> Int? {
            let parts = date.split(separator: "-").compactMap { Int($0) }
            return parts.count == 3 ? (parts[0] * 12 + parts[1]) * 31 + parts[2] : nil
        }
        guard let first = day(earlier), let last = day(later) else { return nil }
        return last - first
    }

    /// An ISO date whose year falls in the plausible pre-1906 country-series window (1780–1911),
    /// else `nil`. Filters an OCR-mangled bound out of a roll's date range at build time; the app's
    /// `CountryRoll.matches` applies the identical guard when reading a bundle built before this.
    static func plausibleDate(_ iso: String?) -> String? {
        guard let iso, let year = Int(iso.prefix(4)), (1780...1911).contains(year) else { return nil }
        return iso
    }
}
