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

/// A roll whose title the grammar cannot date in full is dated by the rolls beside it in its file unit (L105, #2070).
///
/// An item-level series' rolls are numbered in their file unit as they run: of the pairs of adjacent rolls whose own
/// dates read in order, 98% start in order. So where a roll has one date, or two inverted, the rolls on either side
/// say where it lies. Every record below is a roll of the bundled index, with its NAID, title and file unit.
struct CountrySeriesIndexBuilderTests {

    /// An item of the file unit `fileUnit` titled `fileUnitTitle`.
    static func item(_ naId: String, _ title: String, fileUnit: String, fileUnitTitle: String) -> CatalogRecord {
        CatalogRecord(naId: naId, title: title, levelOfDescription: "item",
                      parentFileUnitNaId: fileUnit, parentFileUnitTitle: fileUnitTitle)
    }

    /// The dates the builder gives the roll `naId`: `[start, end]`.
    static func dates(_ naId: String, among records: [CatalogRecord],
                      category: CountrySeriesCategory = .despatches) throws -> [String?] {
        let roll = try #require(CountrySeriesIndexBuilder.build(category: category, records: records)
            .index.rolls.first { $0.naId == naId })
        return [roll.startISO, roll.endISO]
    }

    static let gibraltar = (naId: "196006857", title: "Despatches from U.S. Consuls in Gibraltar, Spain, 1791-1906")
    static let germany = (naId: "177380732",
                          title: "Despatches from U.S. Ministers to the German States and Germany, 1799-1801, 1835-1906, 1799-1906")
    static let china = (naId: "177380739", title: "Despatches from U.S. Ministers to China, 1843-1906")
    static let switzerland = (naId: "177380756", title: "Despatches from U.S. Ministers to Switzerland, 1853-1906")
    static let colombia = (naId: "177380752", title: "Despatches from U.S. Ministers to Colombia, 1820-1906")
    static let venezuela = (naId: "183303942",
                            title: "T93 - Notes from the Venezuelan Legation in the United States to the Department of State, 1835-1906")

    @Test("Of two inverted dates, the one in order with the neighbours stays and the other is theirs")
    func invertedRollBetweenGoodNeighbours() throws {
        let unit = Self.gibraltar
        let records = [
            Self.item("211780152", "Despatches: July 2, 1878 - December 20, 1882", fileUnit: unit.naId, fileUnitTitle: unit.title),
            Self.item("211780826", "Despatches: January 3, 1883 - February 15, 1866", fileUnit: unit.naId, fileUnitTitle: unit.title),
            Self.item("211781330", "Despatches: April 3, 1886 - December 31, 1889", fileUnit: unit.naId, fileUnitTitle: unit.title),
        ]
        // NARA's 1866 is 1886: the roll ends by the next one's start.
        #expect(try Self.dates("211780826", among: records, category: .consularDespatches) == ["1883-01-03", "1886-04-03"])
        #expect(try Self.dates("211780152", among: records, category: .consularDespatches) == ["1878-07-02", "1882-12-20"],
                "a roll its own title dates stays as it reads")
    }

    @Test("A title with one date inside a neighbour's span is that one day: an annex or a single item")
    func annexClosesOnItsDay() throws {
        let unit = Self.germany
        let records = [
            Self.item("188860546", "Volume 82-Germany: Oct. 1, 1904-Jan. 28, 1905", fileUnit: unit.naId, fileUnitTitle: unit.title),
            Self.item("188860980", "Volume 82-Germany: Annex Dec. 9, 1904", fileUnit: unit.naId, fileUnitTitle: unit.title),
            Self.item("188861591", "Volume 83-Germany: Feb. 1-May 31, 1905", fileUnit: unit.naId, fileUnitTitle: unit.title),
        ]
        // It was read as an end, so it matched every day before 9 December 1904.
        #expect(try Self.dates("188860980", among: records) == ["1904-12-09", "1904-12-09"])
    }

    @Test("A roll with one date otherwise runs from the previous roll's end to the next one's start")
    func oneDateTakesTheGapBetweenItsNeighbours() throws {
        let china = Self.china
        let truncated = [
            Self.item("189087677", "Volume 128: August 1 - November 28, 1905", fileUnit: china.naId, fileUnitTitle: china.title),
            Self.item("189088328", "Volume 129: December 1, 1905 - February", fileUnit: china.naId, fileUnitTitle: china.title),
            Self.item("189088978", "Volume 130: March 2 - August 14, 1906", fileUnit: china.naId, fileUnitTitle: china.title),
        ]
        #expect(try Self.dates("189088328", among: truncated) == ["1905-11-28", "1906-03-02"])
        // The dash between the dates is missing, so the one date read is the end: the gap holds it either way.
        let swiss = Self.switzerland
        let unsplit = [
            Self.item("189382021", "Mar. 8, 1883-Feb. 20, 1884", fileUnit: swiss.naId, fileUnitTitle: swiss.title),
            Self.item("189382532", "Mar. 1, 18Mar. 31, 1685", fileUnit: swiss.naId, fileUnitTitle: swiss.title),
            Self.item("189383038", "Apr. 6, 1885-June 30, 1886", fileUnit: swiss.naId, fileUnitTitle: swiss.title),
        ]
        #expect(try Self.dates("189382532", among: unsplit) == ["1884-02-20", "1885-04-06"])
    }

    @Test("A start whose year has lost its last digit is in the first year of its decade that follows the roll before")
    func unreadableLastDigitFollowsTheRollBefore() throws {
        let unit = Self.venezuela
        let notes = [
            Self.item("188287901", "Apr. 19, 1893-Mar. 28, 1896", fileUnit: unit.naId, fileUnitTitle: unit.title),
            Self.item("188288899", "Apr. 2, 189&-Aug. 11, 1906", fileUnit: unit.naId, fileUnitTitle: unit.title),
        ]
        // It had borrowed the end's year, so a lookup of 1896 to March 1906 found no roll of Venezuela's notes.
        #expect(try Self.dates("188288899", among: notes, category: .notesFrom) == ["1896-04-02", "1906-08-11"])
        #expect(try Self.dates("188288899", among: [notes[1]], category: .notesFrom) == ["1890-04-02", "1906-08-11"],
                "with no roll before, the decade's first year")
        let bogota = Self.colombia
        let despatches = [
            Self.item("189294570", "Aug. 1-Nov. 26, 1890", fileUnit: bogota.naId, fileUnitTitle: bogota.title),
            Self.item("189295035", "Dec. 2. 189Cl-June 30, 1891", fileUnit: bogota.naId, fileUnitTitle: bogota.title),
            Self.item("189295550", "July 3, 1891-Jan. 31, 1892", fileUnit: bogota.naId, fileUnitTitle: bogota.title),
        ]
        #expect(try Self.dates("189295035", among: despatches) == ["1890-12-02", "1891-06-30"])
    }

    @Test("A roll without a good neighbour on each side keeps the dates its title gives")
    func noNeighbourNoBound() throws {
        // The first roll of Guatemala City's despatches: nothing before it.
        let unit = (naId: "196006912", title: "Despatches from U.S. Consuls in Guatemala City, Guatemala, 1824-1906")
        let records = [
            Self.item("212016783", "Despatches: July 15, 1824 - February 17, 1489", fileUnit: unit.naId, fileUnitTitle: unit.title),
            Self.item("212017210", "Despatches: August 24, 1850 - July 5, 1868", fileUnit: unit.naId, fileUnitTitle: unit.title),
        ]
        #expect(try Self.dates("212016783", among: records, category: .consularDespatches) == ["1824-07-15", nil])
        // Two broken rolls side by side: neither is the other's evidence.
        let sweden = (naId: "177380733", title: "Despatches from U.S. Ministers to Sweden and Norway, 1813-1906")
        let chain = [
            Self.item("188870486", "Apr. 7, 1675--Oct. 10, 1876", fileUnit: sweden.naId, fileUnitTitle: sweden.title),
            Self.item("188870957", "Oct. 11. 1676-June 24, 1676", fileUnit: sweden.naId, fileUnitTitle: sweden.title),
            Self.item("188871519", "July 29. 1676-Oct. 31. 1863", fileUnit: sweden.naId, fileUnitTitle: sweden.title),
            Self.item("188872139", "Nov. 3, 1883-July 31, 1886", fileUnit: sweden.naId, fileUnitTitle: sweden.title),
        ]
        #expect(try Self.dates("188870957", among: chain) == ["1876-10-11", "1876-06-24"])
        #expect(try Self.dates("188871519", among: chain) == ["1876-07-29", "1863-10-31"])
    }

    @Test("Rolls of another file unit are not neighbours, however close their NAIDs")
    func neighboursShareTheFileUnit() throws {
        let unit = Self.germany
        let records = [
            Self.item("188860546", "Volume 82-Germany: Oct. 1, 1904-Jan. 28, 1905", fileUnit: "1", fileUnitTitle: unit.title),
            Self.item("188860980", "Volume 82-Germany: Annex Dec. 9, 1904", fileUnit: unit.naId, fileUnitTitle: unit.title),
            Self.item("188861591", "Volume 83-Germany: Feb. 1-May 31, 1905", fileUnit: "2", fileUnitTitle: unit.title),
        ]
        #expect(try Self.dates("188860980", among: records) == [nil, "1904-12-09"])
    }
}
