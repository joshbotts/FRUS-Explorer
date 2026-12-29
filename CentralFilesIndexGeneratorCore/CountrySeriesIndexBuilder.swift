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
            rolls: bounded.rolls)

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
    /// The rolls it leaves (9 with one date and 13 inverted of 6,654, measured 2026-12-28) stay in the hands of the
    /// guards the app reads them through. A file-unit roll has no file unit above it and is never bounded.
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
        return (result, count)
    }

    /// An ISO date whose year falls in the plausible pre-1906 country-series window (1780–1911),
    /// else `nil`. Filters an OCR-mangled bound out of a roll's date range at build time; the app's
    /// `CountryRoll.matches` applies the identical guard when reading a bundle built before this.
    static func plausibleDate(_ iso: String?) -> String? {
        guard let iso, let year = Int(iso.prefix(4)), (1780...1911).contains(year) else { return nil }
        return iso
    }
}
