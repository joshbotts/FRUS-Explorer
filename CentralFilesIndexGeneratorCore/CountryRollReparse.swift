// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - CountryRollReparse

/// Reads the dates and places of every country-series roll an index holds again from the titles it stores, offline:
/// no NARA call and no key (L105, #2070; places since L138, #2258).
///
/// A roll's dates come from its title, and its places from its own title or its file unit's (`CountrySeriesParser`,
/// through `CountrySeriesIndexBuilder`), and the index stores each roll's title, its file unit's NAID and its file
/// unit's title: everything the keyed harvest handed the builder for a country roll. So a change to the grammar
/// reaches the shipped index without a harvest, as `REPARSE_COUNTRY_ROLLS=1` (`CentralFilesIndexGeneratorRunner`).
/// Each series is built again from its stored rolls through the same builder the harvest and `TailSeriesFromHarvest`
/// use, and the dates and places are taken from the build: a roll keeps its NAID, title, catalogue link and file unit
/// as stored, and the lot files and the Numerical File are not read at all.
///
/// It refuses, writing nothing, when the build does not give back every stored roll, when a roll the index dated
/// would lose both its dates, since a dateless roll leaves every date-filtered lookup, or when a roll the index
/// placed would lose all its places, since a placeless roll leaves every lookup of its series by place.
///
/// Version history:
///   1.0 — 2026-12-05 (L105, #2070): initial implementation
///   1.1 — 2026-12-17 (L138, #2258): the read takes each roll's places from the build too, where it kept them as
///         stored, so Argentina's 40 despatch rolls are keyed `argentina` by the parser's widened lead
///   1.2 — 2026-12-28 (L187): the read takes each roll's mark for a misprinted year from the build, and counts them
///   1.3 — 2026-12-31 (L214): and whose list gives its days, for a roll that the Catalog gives no title
public enum CountryRollReparse {

    /// One roll whose dates or places the new read moved.
    public struct Change: Sendable, Equatable {
        /// The series' category key (`diplomaticDespatches`).
        public let category: String
        /// The roll's NAID.
        public let naId: String
        /// The roll's title, which both reads parse.
        public let title: String
        /// The stored start, `yyyy-MM-dd`, or nil.
        public let oldStart: String?
        /// The stored end, `yyyy-MM-dd`, or nil.
        public let oldEnd: String?
        /// The new start, `yyyy-MM-dd`, or nil.
        public let newStart: String?
        /// The new end, `yyyy-MM-dd`, or nil.
        public let newEnd: String?
        /// The stored places.
        public let oldGeoKeys: [String]
        /// The new places.
        public let newGeoKeys: [String]

        /// Whether the read moved the roll's dates.
        public var datesMoved: Bool { oldStart != newStart || oldEnd != newEnd }
        /// Whether the read moved the roll's places.
        public var placesMoved: Bool { oldGeoKeys != newGeoKeys }
    }

    /// What a read gives: the index with the new dates and places, and what moved.
    public struct Outcome: Sendable, Equatable {
        /// The index, each series' rolls dated and placed by the new read and ordered as the builder orders them.
        public let index: CentralFilesIndex
        /// Every roll whose dates or places moved, in the order the index stores them.
        public let changes: [Change]
        /// How many rolls the build dated by the rolls beside them in their file unit
        /// (`CountrySeriesIndexBuilder.boundedByNeighbours`), whether or not their dates moved.
        public let boundedByNeighbours: Int

        /// How many rolls' titles misprint a year (`CountryRoll.titleMisprintsYear`).
        public var misprintedTitles: Int {
            index.countrySeries.reduce(0) { $0 + $1.rolls.filter { $0.titleMisprintsYear == true }.count }
        }
        /// How many rolls' dates moved.
        public var datesMoved: Int { changes.filter(\.datesMoved).count }
        /// How many rolls' places moved.
        public var placesMoved: Int { changes.filter(\.placesMoved).count }
    }

    /// Why a read writes nothing.
    public enum Refusal: Error, Sendable, Equatable, CustomStringConvertible {
        /// A series whose category the generator does not know.
        case unknownCategory(String)
        /// A stored roll the build did not give back.
        case rollNotRebuilt(category: String, naId: String)
        /// A stored roll with a date that the new read leaves without one.
        case datedRollLosesDates(category: String, naId: String, title: String)
        /// A stored roll with a place that the new read leaves without one.
        case placedRollLosesPlaces(category: String, naId: String, title: String)

        /// The refusal, as the runner prints it.
        public var description: String {
            switch self {
            case .unknownCategory(let category):
                return "series \(category) is not a category the generator builds"
            case let .rollNotRebuilt(category, naId):
                return "\(category) roll \(naId) did not come back from the build"
            case let .datedRollLosesDates(category, naId, title):
                return "\(category) roll \(naId) “\(title)” would lose both its dates"
            case let .placedRollLosesPlaces(category, naId, title):
                return "\(category) roll \(naId) “\(title)” would lose all its places"
            }
        }
    }

    /// Reads every country roll's dates and places again from the titles the index stores.
    ///
    /// - Parameter index: The index to read, as the generator wrote it.
    /// - Returns: The index with the new dates and places, and the rolls that moved.
    /// - Throws: ``Refusal`` when the build does not give back every roll, a dated roll would lose its dates, or a
    ///   placed roll its places.
    public static func reparse(_ index: CentralFilesIndex) throws -> Outcome {
        var result = index
        var changes: [Change] = []
        var boundedByNeighbours = 0
        for (position, series) in index.countrySeries.enumerated() {
            guard let category = CountrySeriesCategory(rawValue: series.category) else {
                throw Refusal.unknownCategory(series.category)
            }
            // The record the harvest handed the builder for this roll: its own title, and its file unit's NAID and
            // title, which give an item its places.
            let records = series.rolls.map { roll in
                CatalogRecord(naId: roll.naId, title: roll.title, levelOfDescription: category.resolutionLevel,
                              parentFileUnitNaId: roll.fileUnitNaId, parentFileUnitTitle: roll.fileUnitTitle)
            }
            let built = CountrySeriesIndexBuilder.build(category: category, records: records)
            boundedByNeighbours += built.rollsBoundedByNeighbours
            let rebuilt = Dictionary(built.index.rolls.map { ($0.naId, $0) }, uniquingKeysWith: { first, _ in first })
            var rolls: [CountryRoll] = []
            for stored in series.rolls {
                guard let read = rebuilt[stored.naId] else {
                    throw Refusal.rollNotRebuilt(category: series.category, naId: stored.naId)
                }
                if (stored.startISO != nil || stored.endISO != nil) && read.startISO == nil && read.endISO == nil {
                    throw Refusal.datedRollLosesDates(category: series.category, naId: stored.naId,
                                                      title: stored.title)
                }
                if !stored.geoKeys.isEmpty && read.geoKeys.isEmpty {
                    throw Refusal.placedRollLosesPlaces(category: series.category, naId: stored.naId,
                                                        title: stored.title)
                }
                var roll = stored
                roll.startISO = read.startISO
                roll.endISO = read.endISO
                roll.geoKeys = read.geoKeys
                roll.titleMisprintsYear = read.titleMisprintsYear
                roll.datesFrom = read.datesFrom
                if (roll.startISO, roll.endISO) != (stored.startISO, stored.endISO) || roll.geoKeys != stored.geoKeys {
                    changes.append(Change(category: series.category, naId: stored.naId, title: stored.title,
                                          oldStart: stored.startISO, oldEnd: stored.endISO,
                                          newStart: read.startISO, newEnd: read.endISO,
                                          oldGeoKeys: stored.geoKeys, newGeoKeys: read.geoKeys))
                }
                rolls.append(roll)
            }
            result.countrySeries[position] = CountrySeriesIndex(category: series.category,
                                                                seriesNaId: series.seriesNaId,
                                                                displayName: series.displayName,
                                                                rolls: rolls)
        }
        return Outcome(index: result, changes: changes, boundedByNeighbours: boundedByNeighbours)
    }
}
