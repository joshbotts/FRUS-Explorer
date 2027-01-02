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
        let unit = Self.switzerland
        let records = [
            Self.item("189371518", "Jan. 7, 1656-Mar. 10, 1857", fileUnit: unit.naId, fileUnitTitle: unit.title),
            Self.item("189372123", "Mar. 27, 1857-Nov. 30, 1856", fileUnit: unit.naId, fileUnitTitle: unit.title),
            Self.item("189372810", "July 20, 1858; Nov. 13, 1858-July 2, 1861", fileUnit: unit.naId, fileUnitTitle: unit.title),
        ]
        // NARA's 1856 can't be 1858, since that would end the roll months after the next begins: it ends by the next one's start.
        #expect(try Self.dates("189372123", among: records) == ["1857-03-27", "1858-07-20"])
        #expect(try Self.dates("189371518", among: records) == ["1856-01-07", "1857-03-10"],
                "a roll its own title dates stays as it reads")
    }

    static let copenhagen = (naId: "196006847", title: "Despatches from U.S. Consuls in Copenhagen, Denmark, 1792-1906")
    static let hawaii = (naId: "177380751", title: "Despatches from U.S. Ministers to Hawaii, 1843-1900")
    static let sweden = (naId: "177380733", title: "Despatches from U.S. Ministers to Sweden and Norway, 1813-1906")
    static let chile = (naId: "183303931",
                        title: "Notes from the Chilean Legation in the United States to the Department of State, 1811-1906")
    static let caracas = (naId: "177380736", title: "Despatches from U.S. Ministers to Venezuela, 1835-1906")
    /// Venezuela's despatches of 1856 to 1867: two titles in a row run backwards, between two that don't.
    static let caracasRolls = [
        ("188947409", "July 7, 1856-Apr. 18, 1862"), ("188947939", "June 18, 1882-Dec. 15, 1863"),
        ("188948291", "Jan. 4, 1884-July 13, 1868"), ("188948677", "June 18, 1866-Aug. 6, 1867"),
    ].map { item($0.0, $0.1, fileUnit: caracas.naId, fileUnitTitle: caracas.title) }

    /// The catalogue takes a 6 for an 8, and an 8 for a 6 (L187). One title doesn't say which of its years is wrong, and two in a row
    /// say no more, but the rolls on either side of them do. Each of these is dated so in the bundled index.
    @Test("Titles that run backwards have the one reading that puts them in order between the rolls beside them")
    func backwardsTitlesAreReadBetweenTheirNeighbours() throws {
        #expect(try Self.dates("188947939", among: Self.caracasRolls) == ["1862-06-18", "1863-12-15"])
        #expect(try Self.dates("188948291", among: Self.caracasRolls) == ["1864-01-04", "1866-07-13"])
        #expect(try Self.dates("188947409", among: Self.caracasRolls) == ["1856-07-07", "1862-04-18"], "its neighbours keep their own")
        let stockholm = [
            ("188870486", "Apr. 7, 1675--Oct. 10, 1876"), ("188870957", "Oct. 11. 1676-June 24, 1676"),
            ("188871519", "July 29. 1676-Oct. 31. 1863"), ("188872139", "Nov. 3, 1883-July 31, 1886"),
        ].map { Self.item($0.0, $0.1, fileUnit: Self.sweden.naId, fileUnitTitle: Self.sweden.title) }
        #expect(try Self.dates("188870957", among: stockholm) == ["1876-10-11", "1878-06-24"])
        #expect(try Self.dates("188871519", among: stockholm) == ["1878-07-29", "1883-10-31"])
        // Here the first year is the wrong one, 1887 for 1867, and the second roll's last.
        let santiago = [
            ("188233895", "Nov. 12, 1853-Dec. 22, 1866"), ("188234458", "Jan. 26, 1887-May 20, 1881"),
            ("188235142", "June 1. 1881-Dec. 31, 1866"), ("188235852", "Jan. 4, 1887-Apr. 21. 1893"),
        ].map { Self.item($0.0, $0.1, fileUnit: Self.chile.naId, fileUnitTitle: Self.chile.title) }
        #expect(try Self.dates("188234458", among: santiago, category: .notesFrom) == ["1867-01-26", "1881-05-20"])
        #expect(try Self.dates("188235142", among: santiago, category: .notesFrom) == ["1881-06-01", "1886-12-31"])
        // One alone. Its end was the next roll's start until L187, and is its own day now, six weeks before.
        let gibraltar = [
            ("211780152", "Despatches: July 2, 1878 - December 20, 1882"), ("211780826", "Despatches: January 3, 1883 - February 15, 1866"),
            ("211781330", "Despatches: April 3, 1886 - December 31, 1889"),
        ].map { Self.item($0.0, $0.1, fileUnit: Self.gibraltar.naId, fileUnitTitle: Self.gibraltar.title) }
        #expect(try Self.dates("211780826", among: gibraltar, category: .consularDespatches) == ["1883-01-03", "1886-02-15"])
    }

    /// Where two years would do, or none, nothing is proved: the roll keeps the date a neighbour lends, or its own backwards ones.
    @Test("A backwards title with two readings, or with none, isn't read")
    func aBackwardsTitleThatProvesNothingStays() throws {
        // To December 3 of 1886 or of 1888, before a roll that begins in January 1889.
        let copenhagen = [
            ("211732589", "Despatches: April 10, 1882 - September 30, 1885"), ("211733202", "Despatches: October 8, 1885 - December 3, 1868"),
            ("211733778", "Despatches: January 18, 1889 - November 21, 1894"),
        ].map { Self.item($0.0, $0.1, fileUnit: Self.copenhagen.naId, fileUnitTitle: Self.copenhagen.title) }
        #expect(try Self.dates("211733202", among: copenhagen, category: .consularDespatches) == ["1885-10-08", "1889-01-18"])
        // The rolls beside this one overlap it whichever way it's read.
        let honolulu = [
            ("189257951", "Jan. 1-Dec. 6, 1658"), ("189258482", "June 5, 1858-May 25, 1858"), ("189258842", "Mar. 5, 1858-June 17, 1881"),
        ].map { Self.item($0.0, $0.1, fileUnit: Self.hawaii.naId, fileUnitTitle: Self.hawaii.title) }
        #expect(try Self.dates("189258482", among: honolulu) == ["1858-06-05", "1858-05-25"])
        // A roll is wanted on each side: with nothing after them, Venezuela's two could be of any year.
        #expect(try Self.dates("188947939", among: Array(Self.caracasRolls.prefix(3))) == ["1882-06-18", "1863-12-15"])
        #expect(try Self.dates("188948291", among: Array(Self.caracasRolls.dropFirst())) == ["1884-01-04", "1868-07-13"])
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

    /// The roll holds one despatch and the papers of its claim, by its title. The rolls on either side of it have none, so nothing beside
    /// it closes it, and it was offered to every later letter from Nicaragua, Costa Rica and El Salvador (L187).
    @Test("Central America's roll of one despatch ends on its day, though the rolls beside it have no title")
    func aRollOfOneDespatchEndsOnItsDay() throws {
        let unit = (naId: "177380749", title: "Despatches from U.S. Ministers to Central America, 1824-1906")
        let claim = "69/Part 2/Central America/Nicaragua, Costa Rica/and Salvador./Williams L. Merry./December 8, 1900/"
            + "Claim of Salvador/Commercial Co/vs/Salvador/Department of State"
        func dates(as naId: String) throws -> [String?] {
            try Self.dates(naId, among: [("188500518", "No Title"), (naId, claim), ("188501478", "No Title")].map {
                Self.item($0.0, $0.1, fileUnit: unit.naId, fileUnitTitle: unit.title)
            })
        }
        #expect(try dates(as: "188501086") == ["1900-12-08", "1900-12-08"])
        #expect(try dates(as: "188501087") == ["1900-12-08", nil], "the correction is that roll's alone, and no rule for a title of one date")
    }

    static let centralAmerica = (naId: "177380749", title: "Despatches from U.S. Ministers to Central America, 1824-1906")

    /// Twelve of the 93 rolls of our despatches from Central America have no title in the Catalog, so no rule could date them. Their days are the
    /// University of Colorado's (L214, the owner's answer 1106).
    @Test("A roll that the Catalog gives no title has its days from another library's list, and says whose they are")
    func untitledRollsHaveTheirDays() throws {
        let unit = Self.centralAmerica
        let rolls = CountrySeriesIndexBuilder.build(category: .despatches, records: [
            ("188495458", "60/Central America/Nicaragua, Costa Rica/and/Salvador/Lewis Baker/November 1, 1894/December 31, 1895/425-583/Department of State"),
            ("188496204", "No Title"), ("188496757", "No Title"),
            // No roll of the twelve, though it has no title either; and one of the twelve, if the Catalog should give it a title.
            ("188496758", "No Title"), ("188497271", "63/Central America/Nicaragua/November 1, 1897/May 31, 1898/Department of State"),
        ].map { Self.item($0.0, $0.1, fileUnit: unit.naId, fileUnitTitle: unit.title) }).index.rolls
        func roll(_ naId: String) throws -> [String?] {
            let roll = try #require(rolls.first { $0.naId == naId })
            return [roll.startISO, roll.endISO, roll.datesFrom]
        }
        #expect(try roll("188496204") == ["1896-01-04", "1896-10-26", "University of Colorado"])
        #expect(try roll("188496757") == ["1896-11-02", "1897-09-30", "University of Colorado"])
        #expect(try roll("188496758") == [nil, nil, nil], "nothing says what it covers")
        #expect(try roll("188497271") == ["1897-11-01", "1898-05-31", nil], "its own title says it now")
        #expect(try roll("188495458") == ["1894-11-01", "1895-12-31", nil])
    }

    /// The list is of one film, whose rolls the Catalog numbers as they run, in two runs: Guatemala's and Honduras's, then Nicaragua's.
    @Test("The list's days follow one another down the film")
    func theListRunsInOrder() {
        let film = CountrySeriesIndexBuilder.daysByAnotherList.sorted { $0.key < $1.key }.map(\.value)
        #expect(film.count == 12)
        for (earlier, later) in zip(film, film.dropFirst()) where later.first > "1896-01-04" || earlier.first < "1904" {
            #expect(earlier.first <= earlier.last && earlier.first <= later.first, "\(earlier) and \(later)")
        }
        #expect(film.last?.last == "1902-07-30" && film[2].last == "1906-08-14", "each run ends where the next titled roll, or the filing by country, does")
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

    static let greece = (naId: "177380759", title: "Despatches from U.S. Ministers to Greece, 1868-1906")
    static let turkey = (naId: "177380734", title: "Despatches from U.S. Ministers to Turkey, 1818-1906")
    static let austria = (naId: "177380757", title: "Despatches from U.S. Ministers to Austria, 1832-1906")

    @Test("A roll whose title prints the wrong year is in the one year that puts it between the rolls on either side")
    func misprintedYearIsTheNeighboursYear() throws {
        // The title says 1878, where the roll after next begins. It holds General Read's letters of August 3 and 12, 1876 (#2359).
        let athens = [
            Self.item("189246567", "June 18. 1874; Aug. 11, 187r.-Feb. 25. 1876", fileUnit: Self.greece.naId, fileUnitTitle: Self.greece.title),
            Self.item("189247067", "Feb. 26-Aug. 19, 1878", fileUnit: Self.greece.naId, fileUnitTitle: Self.greece.title),
            Self.item("189247578", "Aug. 23, 1876-Feb. 8, 1878", fileUnit: Self.greece.naId, fileUnitTitle: Self.greece.title),
            Self.item("189248060", "Feb. 12, 1878-Dec. 18, 1884", fileUnit: Self.greece.naId, fileUnitTitle: Self.greece.title),
        ]
        #expect(try Self.dates("189247067", among: athens) == ["1876-02-26", "1876-08-19"])
        #expect(try Self.dates("189247578", among: athens) == ["1876-08-23", "1878-02-08"], "its neighbors keep their own")
        // Fifteen of Maynard's letters of February to September 1878.
        let constantinople = [
            Self.item("188891663", "May 24--Dec. 31, 1877", fileUnit: Self.turkey.naId, fileUnitTitle: Self.turkey.title),
            Self.item("188892181", "Jan. 12-Oct. 10, 1876", fileUnit: Self.turkey.naId, fileUnitTitle: Self.turkey.title),
            Self.item("188892638", "Oct. 14, 1878--Aug. 29, 1879", fileUnit: Self.turkey.naId, fileUnitTitle: Self.turkey.title),
        ]
        #expect(try Self.dates("188892181", among: constantinople) == ["1878-01-12", "1878-10-10"])
        // Both years are wrong, by the same twenty: 1865 for 1885, and 1666, which reads as 1866, for 1886.
        let vienna = [
            Self.item("189219725", "July 5, 1884-Mar. 31, 1885", fileUnit: Self.austria.naId, fileUnitTitle: Self.austria.title),
            Self.item("189220198", "Apr. 1, 1865-Sept. 30, 1666", fileUnit: Self.austria.naId, fileUnitTitle: Self.austria.title),
            Self.item("189220780", "Oct. 1, 1686-Mar. 31, 1888", fileUnit: Self.austria.naId, fileUnitTitle: Self.austria.title),
        ]
        #expect(try Self.dates("189220198", among: vienna) == ["1885-04-01", "1886-09-30"])
    }

    /// A page shows a roll by its title, so a title that misprints a year is marked, for the page to give the roll's days (L187). The
    /// rolls are the bundled index's own, with the dates it gives them.
    @Test("A roll whose title misprints a year is marked, and one whose days a neighbour gave is not", arguments: [
        ("Aug. 24-Nov. 20, 1661", "1861-08-24", "1861-11-20", true),
        ("Feb. 26-Aug. 19, 1878", "1876-02-26", "1876-08-19", true),
        ("Apr. 1, 1865-Sept. 30, 1666", "1885-04-01", "1886-09-30", true),
        ("Nov. 1, 1860--0ct. 20, 1881", "1880-11-01", "1881-10-20", true),
        ("Sept. 30, 18611-Apr. 28, 1870", "1868-09-30", "1870-04-28", true),
        ("May 5, 1885-)an. 21, 1688", "1885-05-05", "1886-01-21", true),
        // As printed, with a year that one end lends the other, and with one the OCR broke.
        ("Aug. 17, 1861 - Sept. 2, 1863", "1861-08-17", "1863-09-02", false),
        ("Nov 11-Jun 20, 1890", "1889-11-11", "1890-06-20", false),
        ("Apr. 2, 189&-Aug. 11, 1906", "1896-04-02", "1906-08-11", false),
        // Its end is the next roll's start, so what it covers isn't proved; and an end with no day.
        ("Despatches: October 8, 1885 - December 3, 1868", "1885-10-08", "1889-01-18", false),
        ("Dec. 6, 1695-Aug. 1897", "1895-12-06", "1897-08-31", false),
        // Two dates that run backwards, which no neighbour put right.
        ("June 18, 1882-Dec. 15, 1863", "1882-06-18", "1863-12-15", false),
    ])
    func misprintedTitlesAreMarked(_ title: String, _ start: String, _ end: String, _ misprints: Bool) {
        let roll = CountryRoll(naId: "1", title: title, geoKeys: ["greece"], startISO: start, endISO: end, catalogURL: "u")
        #expect(CountrySeriesIndexBuilder.titleMisprintsYear(roll) == misprints, "\(title)")
    }

    @Test("The build marks the roll and leaves its neighbours alone")
    func buildMarksTheMisprint() throws {
        let rolls = CountrySeriesIndexBuilder.build(category: .despatches, records: [
            Self.item("189246567", "June 18. 1874; Aug. 11, 187r.-Feb. 25. 1876", fileUnit: Self.greece.naId, fileUnitTitle: Self.greece.title),
            Self.item("189247067", "Feb. 26-Aug. 19, 1878", fileUnit: Self.greece.naId, fileUnitTitle: Self.greece.title),
            Self.item("189247578", "Aug. 23, 1876-Feb. 8, 1878", fileUnit: Self.greece.naId, fileUnitTitle: Self.greece.title),
        ]).index.rolls
        #expect(Dictionary(uniqueKeysWithValues: rolls.map { ($0.naId, $0.titleMisprintsYear) })
                == ["189246567": nil, "189247067": true, "189247578": nil])
        // A title read by the rolls beside it is a misprint too, and one that nothing can read has no days to give.
        let caracas = CountrySeriesIndexBuilder.build(category: .despatches, records: Self.caracasRolls).index.rolls
        #expect(caracas.filter { $0.titleMisprintsYear == true }.map(\.naId) == ["188947939", "188948291"])
        let alone = CountrySeriesIndexBuilder.build(category: .despatches, records: Array(Self.caracasRolls.dropFirst().prefix(2)))
        #expect(alone.index.rolls.allSatisfy { $0.titleMisprintsYear == nil })
    }

    /// `1800` for 1890, `1880` for 1860, and the British notes of 1880 and 1881, whose two titles print 1860 one after the other. The
    /// first of these was listed for every letter from Lima since 1861, and the last for every British note since 1861.
    @Test("A title that misprints the year of one end has the year in which it follows on from the roll beside it (#2359)")
    func oneEndsYearIsTheNeighboursYear() throws {
        let peru = (naId: "177380755", title: "Despatches from U.S. Ministers to Peru, 1826-1906")
        let lima = [
            Self.item("189349257", "Feb. 4, 1889-Mar. 31, 1890", fileUnit: peru.naId, fileUnitTitle: peru.title),
            Self.item("189349946", "Apr. 15, 1800-Mar. 31, 1891", fileUnit: peru.naId, fileUnitTitle: peru.title),
            Self.item("189350451", "Apr. 1, 1891-Mar. 31, 1892", fileUnit: peru.naId, fileUnitTitle: peru.title),
        ]
        #expect(try Self.dates("189349946", among: lima) == ["1890-04-15", "1891-03-31"])
        let states = (naId: "183303927", title: "Notes from the Legations of the German States and Germany in the United States to the Department of State, 1817-1906")
        let german = [
            Self.item("188179860", "Oct. 17. 1817-June 21, 1848", fileUnit: states.naId, fileUnitTitle: states.title),
            Self.item("188180236", "Sept. 21, 1848-Dec. 19, 1880", fileUnit: states.naId, fileUnitTitle: states.title),
            Self.item("188180993", "Jan. 2, 1861-Dec. 31, 1863", fileUnit: states.naId, fileUnitTitle: states.title),
        ]
        #expect(try Self.dates("188180236", among: german, category: .notesFrom) == ["1848-09-21", "1860-12-19"])
        let britain = (naId: "183303919", title: "Notes from the British Legation in the United States to the Department of State, 1791-1906")
        let british = [
            Self.item("188076207", "May 1-Dec. 29, 1879", fileUnit: britain.naId, fileUnitTitle: britain.title),
            Self.item("188076705", "Jan. 2-0ct. 30, 1860", fileUnit: britain.naId, fileUnitTitle: britain.title),
            Self.item("188077239", "Nov. 1, 1860--0ct. 20, 1881", fileUnit: britain.naId, fileUnitTitle: britain.title),
            Self.item("188077741", "Oct. 22, 1881-May 31, 1882", fileUnit: britain.naId, fileUnitTitle: britain.title),
        ]
        #expect(try Self.dates("188076705", among: british, category: .notesFrom) == ["1880-01-02", "1880-10-30"])
        #expect(try Self.dates("188077239", among: british, category: .notesFrom) == ["1880-11-01", "1881-10-20"])
    }

    /// One other year puts each of these in order with the rolls beside it, and each has the dates its title prints.
    @Test("A roll that would fit another year, and not meet the roll beside it there, keeps its own (#2359)")
    func aYearThatOnlyFitsIsNoEvidence() throws {
        // Volume 28 holds Corwin's letter of June 29, 1861 (frus1865p3/d520). In 1861 it would start seven months after volume 27 ends.
        let mexico = (naId: "177380741", title: "Despatches from U.S. Ministers to Mexico, 1823-1906")
        let volumes = [
            Self.item("189112633", "Volume 27; December 23, 1860-May 1S, 1861", fileUnit: mexico.naId, fileUnitTitle: mexico.title),
            Self.item("189113067", "Volume 28; December 21, 1859-February 15, 1862", fileUnit: mexico.naId, fileUnitTitle: mexico.title),
            Self.item("189113414", "Volume 29; February 18, 1862-May 1, 1863", fileUnit: mexico.naId, fileUnitTitle: mexico.title),
        ]
        #expect(try Self.dates("189113067", among: volumes) == ["1859-12-21", "1862-02-15"])
        // The next is an annex of one day, inside this one's.
        let denmark = (naId: "177380729", title: "Despatches from U.S. Ministers to Denmark, 1811-1906")
        let copenhagen = [
            Self.item("188764171", "July 7, 1887-Dec. 28, 1888", fileUnit: denmark.naId, fileUnitTitle: denmark.title),
            Self.item("188764623", "Jan. 5, 1889-May 24, 1890", fileUnit: denmark.naId, fileUnitTitle: denmark.title),
            Self.item("188765116", "Sept. 17, 1889", fileUnit: denmark.naId, fileUnitTitle: denmark.title),
        ]
        #expect(try Self.dates("188764623", among: copenhagen) == ["1889-01-05", "1890-05-24"])
        // A title with years alone says no day to meet: this would end on December 19, 1822, and the roll after the next starts in 1826.
        let cuba = (naId: "196006797", title: "Despatches from United States Consuls in Havana, Cuba, 1783-1906")
        let havana = [
            Self.item("211319210", "Despatches: January 11, 1808 - September 12, 1812", fileUnit: cuba.naId, fileUnitTitle: cuba.title),
            Self.item("211319636", "Despatches: July 17, 1813 - December 19, 1825", fileUnit: cuba.naId, fileUnitTitle: cuba.title),
            Self.item("211319966", "Despatches: 1823 - 1824", fileUnit: cuba.naId, fileUnitTitle: cuba.title),
        ]
        #expect(try Self.dates("211319636", among: havana, category: .consularDespatches) == ["1813-07-17", "1825-12-19"])
    }

    @Test("A roll out of its place keeps its title's dates where in no year it would follow on from the roll before it")
    func outOfPlaceWithNoOneYearStays() throws {
        // The first volume from the German Confederation, filed among Prussia's and Germany's: seven days lie between those two.
        let berlin = [
            Self.item("188818036", "Volume 18- Prussia: Nov. 16, 1870-July 21, 1871", fileUnit: Self.germany.naId, fileUnitTitle: Self.germany.title),
            Self.item("188818506", "Volume 1- Federal Government of Germany: July 26, 1848-July 31, 1850",
                      fileUnit: Self.germany.naId, fileUnitTitle: Self.germany.title),
            Self.item("188818816", "Volume 1-Germany: July 28, 1871-Feb. 20, 1872", fileUnit: Self.germany.naId, fileUnitTitle: Self.germany.title),
        ]
        #expect(try Self.dates("188818506", among: berlin) == ["1848-07-26", "1850-07-31"])
        // Nine years of despatches from Monterrey, where the gap between its neighbors is seven.
        let monterrey = (naId: "196006721", title: "Despatches from U.S. Consuls in Monterrey, Mexico, 1849-1906")
        let consuls = [
            Self.item("211105238", "Despatches: Volume 2: January 1, 1870 - September 18, 1873", fileUnit: monterrey.naId, fileUnitTitle: monterrey.title),
            Self.item("211105775", "Despatches: June 6, 1854 - October 5, 1863", fileUnit: monterrey.naId, fileUnitTitle: monterrey.title),
            Self.item("211106415", "Despatches: Volume 4: February 13, 1881 - June 30, 1889", fileUnit: monterrey.naId, fileUnitTitle: monterrey.title),
        ]
        #expect(try Self.dates("211105775", among: consuls, category: .consularDespatches) == ["1854-06-06", "1863-10-05"])
        // Not a real unit: a year's roll with a gap of three years around it could be any of the three.
        let threeYears = [
            Self.item("189247001", "Jan. 1-Dec. 31, 1875", fileUnit: Self.greece.naId, fileUnitTitle: Self.greece.title),
            Self.item("189247002", "Feb. 26-Aug. 19, 1898", fileUnit: Self.greece.naId, fileUnitTitle: Self.greece.title),
            Self.item("189247003", "Jan. 1-Dec. 31, 1879", fileUnit: Self.greece.naId, fileUnitTitle: Self.greece.title),
        ]
        #expect(try Self.dates("189247002", among: threeYears) == ["1898-02-26", "1898-08-19"])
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
