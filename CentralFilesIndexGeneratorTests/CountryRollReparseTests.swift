// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
@testable import CentralFilesIndexGeneratorCore

/// The `REPARSE_COUNTRY_ROLLS` mode's read (L105, #2070): a country roll's dates read again from its stored title,
/// and its places from its own title or its file unit's (L138, #2258), and nothing else of the index moved. The rolls
/// are real ones from the bundled index, with titles both the grammar of 2026-06 and L105's read alike.
struct CountryRollReparseTests {

    /// Japan's despatches, March–August 1905: an item, placed by its file unit (the golden check frus1905/d544).
    static let japan = CountryRoll(
        naId: "188401761", title: "Mar. 4, 1905-Aug. 31, 1905", geoKeys: ["japan"],
        startISO: "1905-03-04", endISO: "1905-08-31", catalogURL: "https://catalog.archives.gov/id/188401761",
        fileUnitNaId: "177380744", fileUnitTitle: "Despatches from U.S. Ministers to Japan, 1855-1906")

    /// Instructions to Great Britain, 1861–1863: a file unit, placed by its own title (frus1863p1/d229).
    static let britain = CountryRoll(
        naId: "149311973", title: "Volume 18: Great Britain: Aug. 17, 1861 - Sept. 2, 1863", geoKeys: ["great britain"],
        startISO: "1861-08-17", endISO: "1863-09-02", catalogURL: "https://catalog.archives.gov/id/149311973")

    /// An index of the given rolls, one series each, with a Numerical File roll and a lot file the read must keep.
    static func index(despatches: [CountryRoll] = [japan], instructions: [CountryRoll] = [britain],
                      category: String = CountrySeriesCategory.despatches.rawValue) -> CentralFilesIndex {
        CentralFilesIndex(
            generated: "2026-09-10",
            numericalFile: NumericalFileIndex(seriesNaId: "654171", microfilm: "M862", rolls: [
                NumericalFileRoll(naId: "19779414", title: "Numerical File: 7101-7300", caseStart: 7101, caseEnd: 7300,
                                  catalogURL: "https://catalog.archives.gov/id/19779414")]),
            countrySeries: [
                CountrySeriesIndex(category: category, seriesNaId: "603720",
                                   displayName: "Diplomatic Despatches", rolls: despatches),
                CountrySeriesIndex(category: CountrySeriesCategory.instructions.rawValue, seriesNaId: "593313",
                                   displayName: "Diplomatic Instructions", rolls: instructions),
            ],
            lotFiles: [LotFileEntry(lotNumber: "64D199", recordGroup: "59", naId: "602231",
                                    title: "The Secretary's Memorandums of Conversation",
                                    catalogURL: "https://catalog.archives.gov/id/602231")])
    }

    @Test("A roll its title dates as stored stays as it is, and so does the rest of the index")
    func rollsTheirTitlesDateStay() throws {
        let index = Self.index()
        let outcome = try CountryRollReparse.reparse(index)
        #expect(outcome.changes.isEmpty)
        #expect(outcome.datesMoved == 0 && outcome.placesMoved == 0)
        #expect(outcome.index == index)
    }

    @Test("A stored date the title does not give is read again from the title")
    func storedDatesFollowTheTitle() throws {
        var stale = Self.japan
        stale.startISO = nil
        let outcome = try CountryRollReparse.reparse(Self.index(despatches: [stale]))
        #expect(outcome.changes == [CountryRollReparse.Change(
            category: "diplomaticDespatches", naId: "188401761", title: "Mar. 4, 1905-Aug. 31, 1905",
            oldStart: nil, oldEnd: "1905-08-31", newStart: "1905-03-04", newEnd: "1905-08-31",
            oldGeoKeys: ["japan"], newGeoKeys: ["japan"])])
        #expect(outcome.datesMoved == 1 && outcome.placesMoved == 0)
        #expect(outcome.index.countrySeries[0].rolls == [Self.japan], "the dates move and nothing else")
        #expect(outcome.index.countrySeries[1].rolls == [Self.britain])
    }

    /// The mark for a misprinted year (L187) comes from the build, as the dates do, and isn't counted as a roll that moved.
    @Test("A roll whose title misprints a year takes its mark, and hasn't moved")
    func misprintedTitleIsMarkedAgain() throws {
        // Lord Lyons's notes of the autumn of 1861, whose title reads 1661.
        let lyons = CountryRoll(
            naId: "188052974", title: "Aug. 24-Nov. 20, 1661", geoKeys: ["great britain"],
            startISO: "1861-08-24", endISO: "1861-11-20", catalogURL: "https://catalog.archives.gov/id/188052974",
            fileUnitNaId: "183303919", fileUnitTitle: "Notes from the British Legation in the United States to the Department of State, 1791-1906")
        let outcome = try CountryRollReparse.reparse(
            Self.index(despatches: [lyons], category: CountrySeriesCategory.notesFrom.rawValue))
        #expect(outcome.changes.isEmpty)
        #expect(outcome.misprintedTitles == 1)
        #expect(outcome.index.countrySeries[0].rolls.map(\.titleMisprintsYear) == [true])
        #expect(outcome.index.countrySeries[1].rolls.map(\.titleMisprintsYear) == [nil], "Great Britain's instructions, rightly titled")
        // And a second read leaves it as it is.
        #expect(try CountryRollReparse.reparse(outcome.index).index == outcome.index)
    }

    /// The days of a roll with no title come from the build too, with whose list gives them (L214).
    @Test("A roll that the Catalog gives no title takes the days of another library's list, and keeps them at the next read")
    func untitledRollTakesItsDays() throws {
        let untitled = CountryRoll(
            naId: "188496204", title: "No Title", geoKeys: ["central america"], startISO: nil, endISO: nil,
            catalogURL: "https://catalog.archives.gov/id/188496204",
            fileUnitNaId: "177380749", fileUnitTitle: "Despatches from U.S. Ministers to Central America, 1824-1906")
        let outcome = try CountryRollReparse.reparse(Self.index(despatches: [untitled]))
        #expect(outcome.changes.map { [$0.naId, $0.newStart, $0.newEnd] } == [["188496204", "1896-01-04", "1896-10-26"]])
        #expect(outcome.index.countrySeries[0].rolls.map(\.datesFrom) == ["University of Colorado"])
        #expect(outcome.index.countrySeries[1].rolls.map(\.datesFrom) == [nil], "Great Britain's instructions have their own title")
        #expect(try CountryRollReparse.reparse(outcome.index).index == outcome.index)
    }

    /// Argentina's despatches, January 1864 to May 1866, as the bundled index stored them until L138 (#2258): keyed
    /// by their file unit's whole title, whose spelled-out *United States* the parser's lead did not strip.
    static let argentina = CountryRoll(
        naId: "188924704", title: "Volume 15 January 2, 1864 - May 16, 1866",
        geoKeys: ["despatches from united states ministers to argentina"],
        startISO: "1864-01-02", endISO: "1866-05-16", catalogURL: "https://catalog.archives.gov/id/188924704",
        fileUnitNaId: "177380735", fileUnitTitle: "Despatches from United States Ministers to Argentina, 1817-1906")

    @Test("A roll's places are read again, and it keeps its link and its file unit (#2258)")
    func placesAreReadAgain() throws {
        var renamed = Self.japan
        renamed.geoKeys = ["nippon"]
        let outcome = try CountryRollReparse.reparse(Self.index(despatches: [renamed]))
        #expect(outcome.changes.map(\.naId) == ["188401761"], "the build reads Japan from the file unit's title")
        #expect(outcome.index.countrySeries[0].rolls == [Self.japan], "the places move and nothing else")
        #expect(outcome.changes.first?.oldGeoKeys == ["nippon"] && outcome.changes.first?.newGeoKeys == ["japan"])
        #expect(outcome.datesMoved == 0 && outcome.placesMoved == 1)
    }

    @Test("Argentina's rolls are keyed by the country, read from their file unit's title (#2258)")
    func argentinasPlacesFollowTheFileUnitsTitle() throws {
        let outcome = try CountryRollReparse.reparse(Self.index(despatches: [Self.japan, Self.argentina]))
        var read = Self.argentina
        read.geoKeys = ["argentina"]
        // The builder orders a series' rolls by their start, so Argentina's 1864 roll comes first.
        #expect(outcome.index.countrySeries[0].rolls == [read, Self.japan])
        #expect(outcome.changes.map(\.naId) == ["188924704"])
        #expect(outcome.changes == [CountryRollReparse.Change(
            category: "diplomaticDespatches", naId: "188924704", title: "Volume 15 January 2, 1864 - May 16, 1866",
            oldStart: "1864-01-02", oldEnd: "1866-05-16", newStart: "1864-01-02", newEnd: "1866-05-16",
            oldGeoKeys: ["despatches from united states ministers to argentina"], newGeoKeys: ["argentina"])])
    }

    @Test("A placed roll the read would leave without a place refuses the write")
    func placedRollThatLosesItsPlacesRefuses() {
        var unplaced = Self.japan
        unplaced.fileUnitTitle = nil
        #expect(throws: CountryRollReparse.Refusal.placedRollLosesPlaces(
            category: "diplomaticDespatches", naId: "188401761", title: "Mar. 4, 1905-Aug. 31, 1905")) {
            try CountryRollReparse.reparse(Self.index(despatches: [unplaced]))
        }
    }

    @Test("The Numerical File and the lot files are written as read")
    func numericalFileAndLotsAreKept() throws {
        var stale = Self.britain
        stale.endISO = "1863-01-01"
        let index = Self.index(instructions: [stale])
        let outcome = try CountryRollReparse.reparse(index)
        #expect(outcome.changes.map(\.naId) == ["149311973"])
        #expect(outcome.index.numericalFile == index.numericalFile)
        #expect(outcome.index.lotFiles == index.lotFiles)
        #expect(outcome.index.generated == index.generated, "the runner stamps the file, not the read")
    }

    @Test("A dated roll the read would leave without a date refuses the write")
    func datedRollThatLosesItsDatesRefuses() {
        var undatable = Self.japan
        undatable.title = "No Title"
        #expect(throws: CountryRollReparse.Refusal.datedRollLosesDates(
            category: "diplomaticDespatches", naId: "188401761", title: "No Title")) {
            try CountryRollReparse.reparse(Self.index(despatches: [undatable]))
        }
    }

    @Test("A series the generator does not build refuses the write")
    func unknownSeriesRefuses() {
        #expect(throws: CountryRollReparse.Refusal.unknownCategory("diplomaticTelegrams")) {
            try CountryRollReparse.reparse(Self.index(category: "diplomaticTelegrams"))
        }
    }
}
