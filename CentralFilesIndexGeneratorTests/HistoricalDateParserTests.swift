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

/// Tests for parsing the human date ranges in NARA diplomatic-series titles, using the
/// real roll titles from the reference data (Docs 1–5).
struct HistoricalDateParserTests {

    @Test("Parses the reference-data roll date ranges")
    func parsesReferenceRanges() throws {
        // Doc 1: Diplomatic Instructions, Great Britain.
        let d1 = try #require(HistoricalDateParser.parse("Aug. 17, 1861 - Sept. 2, 1863"))
        #expect(d1.startISO == "1861-08-17")
        #expect(d1.endISO == "1863-09-02")
        #expect(d1.plausible)

        // Doc 2: Notes from Foreign Missions, Venezuela (no spaces around dash).
        let d2 = try #require(HistoricalDateParser.parse("Apr. 19, 1893-Mar. 28, 1896"))
        #expect(d2.startISO == "1893-04-19")
        #expect(d2.endISO == "1896-03-28")

        // Doc 3: Notes to Foreign Missions, Uruguay and Paraguay (full month names).
        let d3 = try #require(HistoricalDateParser.parse("July 7, 1834 - June 26, 1906"))
        #expect(d3.startISO == "1834-07-07")
        #expect(d3.endISO == "1906-06-26")

        // Doc 4: Diplomatic Despatches, Japan.
        let d4 = try #require(HistoricalDateParser.parse("Mar. 4, 1905-Aug. 31, 1905"))
        #expect(d4.startISO == "1905-03-04")
        #expect(d4.endISO == "1905-08-31")
    }

    @Test("Corrects the dominant 16xx→18xx OCR year error")
    func correctsOCRYear() throws {
        // Doc 5: Switzerland — NARA title OCR'd "1675" for "1875"; corrected by +200.
        let d5 = try #require(HistoricalDateParser.parse("July 2, 1675-Dec. 18, 1876"))
        #expect(d5.startISO == "1875-07-02")
        #expect(d5.endISO == "1876-12-18")
        #expect(d5.plausible)
        // Other real Switzerland OCR years.
        #expect(HistoricalDateParser.parse("Jan. 7, 1656-Mar. 10, 1857")?.startISO == "1856-01-07")
        #expect(HistoricalDateParser.parse("July 2, 1661-Oct. 16, 1865")?.startISO == "1861-07-02")
        #expect(HistoricalDateParser.correctYear(1695) == 1895)
        #expect(HistoricalDateParser.correctYear(1881) == 1881)  // already plausible
    }

    @Test("Shares a year across a day-range roll")
    func sharesYearAcrossRange() throws {
        // "Apr. 16-Aug. 23, 1881": start has no year — borrow 1881 from the end.
        let r = try #require(HistoricalDateParser.parse("Apr. 16-Aug. 23, 1881"))
        #expect(r.startISO == "1881-04-16")
        #expect(r.endISO == "1881-08-23")
    }

    @Test("Parses a month-year side with no day")
    func parsesMonthYear() throws {
        // "Dec. 6, 1695-Aug. 1897" → corrected; the end has no day, so it is the month's last (L105, #2070: it was the
        // 1st, which left the rest of August out of the roll).
        let r = try #require(HistoricalDateParser.parse("Dec. 6, 1695-Aug. 1897"))
        #expect(r.startISO == "1895-12-06")
        #expect(r.endISO == "1897-08-31")
    }

    @Test("Parses a single date and a bare year")
    func parsesSingleAndYear() throws {
        let single = try #require(HistoricalDateParser.parse("September 28, 1875"))
        #expect(single.startISO == "1875-09-28")
        #expect(single.endISO == nil)

        let year = try #require(HistoricalDateParser.parse("1906"))
        #expect(year.startISO == "1906-01-01")
        #expect(year.endISO == nil)
    }

    @Test("Maps full and abbreviated month names including Sept")
    func mapsMonths() {
        #expect(HistoricalDateParser.monthNumber("Jan.") == 1)
        #expect(HistoricalDateParser.monthNumber("Sept") == 9)
        #expect(HistoricalDateParser.monthNumber("September") == 9)
        #expect(HistoricalDateParser.monthNumber("Dec.") == 12)
        #expect(HistoricalDateParser.monthNumber("frobuary") == nil)
    }

    @Test("Returns nil when no date is present")
    func nilWhenNoDate() {
        #expect(HistoricalDateParser.parse("Despatches") == nil)
        #expect(HistoricalDateParser.parse("") == nil)
    }

    // MARK: - Titles the grammar read wrong until L105 (#2070)
    //
    // Each read left a roll with one date, or two inverted, so a dated lookup listed it far outside its span: Mexico's
    // despatches on 15 July 1865 listed 50 rolls. Every title below is a roll's own, from the bundled index.

    /// The range is read in full: `[start, end]`.
    static func range(_ title: String) -> [String?] {
        let parsed = HistoricalDateParser.parse(title)
        return [parsed?.startISO, parsed?.endISO]
    }

    @Test("A label before the first date does not hide it: every month-and-day is tried")
    func labelBeforeTheFirstDate() {
        // "Volume 64" matched the month-and-day pattern first and, not being a month, ended the start's read.
        #expect(Self.range("Volume 64: February 1 - March 31, 1883") == ["1883-02-01", "1883-03-31"])
    }

    @Test("A full stop or a comma where the title's punctuation wavers")
    func punctuationAfterMonthAndDay() {
        #expect(Self.range("Mar. 7. 1889-Feb. 27, 1890") == ["1889-03-07", "1890-02-27"])
        #expect(Self.range("June 7, 1837 - Feb. 28. 1871") == ["1837-06-07", "1871-02-28"])
        #expect(Self.range("Mar. 22, 1845-Nov, 12, 1846") == ["1845-03-22", "1846-11-12"])
        #expect(Self.range("Apr, 6, 1846-Aug. 8, 1850") == ["1846-04-06", "1850-08-08"])
        #expect(Self.range("Jan, 11-Dec. 27, 1859") == ["1859-01-11", "1859-12-27"])
    }

    @Test("A month run into its day is read with the day")
    func monthRunIntoItsDay() {
        // Read as its year alone, the first roll began on 1 January 1857 and ended on 31 December 1861.
        #expect(Self.range("Volume 4 Mar.9, 1857-Sept.2, 1861") == ["1857-03-09", "1861-09-02"])
        #expect(Self.range("June 25, 1889-Apr.11, 1890") == ["1889-06-25", "1890-04-11"])
    }

    @Test("An end that gives its day alone takes the start's month")
    func dayOnlyEnd() {
        // It was read as 1 January, inverting the roll.
        #expect(Self.range("Dec. 6-31, 1864") == ["1864-12-06", "1864-12-31"])
    }

    @Test("A year the catalogue's OCR misread is read as the year it was")
    func misreadYears() {
        #expect(Self.range("Volume 15: May 16, 1857 - February 4, l858") == ["1857-05-16", "1858-02-04"])
        #expect(Self.range("Volume 24-Germany: Aug. 1, 1878-May 19, 1.879") == ["1878-08-01", "1879-05-19"])
        // A letter for the 1 of a dotted year: the roll had no date, so no dated lookup listed it.
        #expect(Self.range("Volume 11 Jan.6, l.892-Dec. 26,l.899") == ["1892-01-06", "1899-12-26"])
        #expect(Self.range("Volume 12- Prussia: May 1, 186l-Dec. 28, 1863") == ["1861-05-01", "1863-12-28"])
        // S and B for 8: the file unit's other rolls run 1843, 1845, 1846, 1849, and 1882 to 1884.
        #expect(Self.range("May 3, 1S45-Jan. 11, 1850") == ["1845-05-03", "1850-01-11"])
        #expect(Self.range("Dec. 10, 1BB2-June 30, 18S4") == ["1882-12-10", "1884-06-30"])
        // A volume's number with a letter is not a year.
        #expect(Self.range("Volume 113 and 113A: June 1 - July 31, 1901") == ["1901-06-01", "1901-07-31"])
    }

    @Test("A month the catalogue's OCR misread is read as the month it was")
    func misreadMonths() {
        #expect(Self.range("]an. 12, 1884-Mar. 31, 1885") == ["1884-01-12", "1885-03-31"])
        #expect(Self.range("Volume . 70: March 29 - 1uly 15, 1884") == ["1884-03-29", "1884-07-15"])
        #expect(Self.range("J uly 14, 1867-Sept. 14, 1868") == ["1867-07-14", "1868-09-14"])
        #expect(Self.range("Volume 72: September 10 - Novem ber 25, 1884") == ["1884-09-10", "1884-11-25"])
        #expect(Self.range("Jan. 8-0ec. 10, 1655") == ["1855-01-08", "1855-12-10"])
        #expect(Self.range("Feb. 1-0ct. 30, 1869") == ["1869-02-01", "1869-10-30"])
        // A bracket or a parenthesis for the J, and a letter dropped, doubled or swapped: each of these sides read as
        // its year alone, so the roll ran to the year's last day or from its first.
        #expect(Self.range("Dec. 8, 1870-]une 29. 1871") == ["1870-12-08", "1871-06-29"])
        #expect(Self.range("Nov. 23, 1870--]uly 5, 1871") == ["1870-11-23", "1871-07-05"])
        #expect(Self.range("Apr. 1, 1894--)une 22, 1895") == ["1894-04-01", "1895-06-22"])
        #expect(Self.range("Volume 46: August 10 - Decem ber 18, 1877") == ["1877-08-10", "1877-12-18"])
        #expect(Self.range("Despatches: Feburary 17, 1864 - April 4, 1866") == ["1864-02-17", "1866-04-04"])
        #expect(Self.range("Volume 102- February 15-Apr.il 5, 1870") == ["1870-02-15", "1870-04-05"])
        #expect(Self.range("Despatches: Otober 24, 1820 - December 21, 1838") == ["1820-10-24", "1838-12-21"])
        #expect(Self.range("Volume 106: January 1 - Iuly 28, 1899") == ["1899-01-01", "1899-07-28"])
        #expect(Self.range("Despatches: Volume 6: anuary 10, 1858 - November 4, 1859") == ["1858-01-10", "1859-11-04"])
        #expect(Self.range("Despatches: Jnauary 8, 1864 - December 6, 1867") == ["1864-01-08", "1867-12-06"])
        #expect(Self.range("Despatches: Janauary 20, 1842 - October 30, 1850") == ["1842-01-20", "1850-10-30"])
        #expect(Self.range("Despatches: October 14, 1881 - Septemer 30, 1884") == ["1881-10-14", "1884-09-30"])
        #expect(Self.range("38/Central America/Guatemala/and/Honduras/Pierce M. B. young/D. Lynch Pringle/Macgrane Coxe/January 1, 1896/Februaury 28, 1897/257-321, 1- 68/Department of State")
                == ["1896-01-01", "1897-02-28"])
        #expect(Self.range("39/Central America/Guatemala/and/Honduras/Macgrane Coxe/d. Lynch Pringle/March 1, 1897/Ocober 31, 1897/690195/Department of State")
                == ["1897-03-01", "1897-10-31"])
        // Each of these three ends in June, where the next volume begins: 17 June 1861, 24 June 1899 and 7 June 1902.
        #expect(Self.range("Volume 15: France: Apr. 12, 1844 - Jw1e 17, 1861") == ["1844-04-12", "1861-06-17"])
        #expect(Self.range("Volume 5: China: June 5, 1893 - Jtme 23, 1899") == ["1893-06-05", "1899-06-23"])
        #expect(Self.range("Volume 7: Turkey: Dec. 23, 1896 - Jillle 5, 1902") == ["1896-12-23", "1902-06-05"])
        // `)an.` is January. Its year, 1688, reads as 1888 by the century rule, though the next roll begins on
        // 1 February 1886, so 1886 was printed: no rule of the grammar reads that.
        #expect(Self.range("May 5, 1885-)an. 21, 1688") == ["1885-05-05", "1888-01-21"])
    }

    @Test("A space before a month's full stop does not hide its day")
    func spaceBeforeTheMonthsStop() {
        #expect(Self.range("Despatches: Volumes 12 - 13: Mar . 19, 1874 - April 28, 1879") == ["1874-03-19", "1879-04-28"])
        #expect(Self.range("Despatches: Volumes 20 - 21: January 1, 1885 - Mar . 31, 1887") == ["1885-01-01", "1887-03-31"])
        // With a misread month at its end: the volumes before and after end on 2 September 1861 and begin on 5 January 1865.
        #expect(Self.range("Volume 5 Sept .8, 1861-Deco 28, 1864") == ["1861-09-08", "1864-12-28"])
    }

    @Test("A day the catalogue's OCR printed with a letter for its 1 is read as the day it was")
    func misreadDays() {
        #expect(Self.range("Sept. l, 1888--Aug. 30, 1889") == ["1888-09-01", "1889-08-30"])
        #expect(Self.range("Mar. 20, 1826-Dec. l, 1831") == ["1826-03-20", "1831-12-01"])
        #expect(Self.range("Feb, l, 1886-June 30, 1687") == ["1886-02-01", "1887-06-30"])
        #expect(Self.range("Volume 76-Germany: Mar. 3-Aug. l4, 1902") == ["1902-03-03", "1902-08-14"])
        #expect(Self.range("Despatches: January 12, 1904 - August l, 1906") == ["1904-01-12", "1906-08-01"])
        // Only after a month: a word that is not one keeps its letter, and the report's years stand alone.
        #expect(Self.range("Annual report of consul general, 1903 - 1904") == ["1903-01-01", "1904-12-31"])
    }

    @Test("Central America's slash titles run from their first full date to their last")
    func slashTitles() {
        // The split took the page numbers' dash, so the roll ended open.
        #expect(Self.range("30/Central America/ Henry C. Hall/October 1, 1888/May 31, 1889/872-971/Department of State")
                == ["1888-10-01", "1889-05-31"])
        #expect(Self.range(
            "32/Central/America/Lansing B. Mizner/January 1, 1890/Augugst 31, 1890/62-150/Department of State")
                == ["1890-01-01", "1890-08-31"])
    }

    @Test("A title naming three dates or more runs from the earliest to the latest")
    func titlesNamingThreeDatesOrMore() {
        // A register with its volumes. Read from its first date to its last, the first roll lost the despatches of
        // 1794 to 1828 and the register's years after 1841, and the second ran backwards.
        #expect(Self.range("Register: August 20, 1828 - July 18, 1906 / Despatches: Volume 1: January 15, 1794 - "
                           + "October 6, 1805; January 18, 1817 - September 1, 1834 / Volume 2: January 1, 1835 - "
                           + "August 1, 1838 / Volume 3: September 24, 1838 - December 30, 1841")
                == ["1794-01-15", "1906-07-18"])
        #expect(Self.range("Register Jan. 2, 1826-Aug. 14, 1906; Volume 1 June 7, 1789-Mar. 1, 1805")
                == ["1789-06-07", "1906-08-14"])
        // A series with its consular agents' earlier despatches.
        #expect(Self.range("Despatches: January 3, 1883 - May 20, 1890, including despatches from consular agents in "
                           + "Manaos, Maranham, and Parnaiba, November 21, 1867 - October 4, 1882")
                == ["1867-11-21", "1890-05-20"])
        // The end of a span printed backwards is left out (the roll before begins in 1870), and so is a year outside
        // the series'.
        #expect(Self.range("Despatches: April 27, 1881 - March 11, 1865 / June 1, 1892 - August 11, 1906")
                == ["1881-04-27", "1906-08-11"])
        #expect(Self.range("1/Guatemala/(Central America)/Henry Savage/June 18, 1842/September 13,1848/Elijah Hise/"
                           + "April 23, 2848/September 15, 1849/Department of State")
                == ["1842-06-18", "1849-09-15"])
    }

    @Test("A start that names its month alone, or a dash the catalogue mis-decoded, still opens the range")
    func monthOnlyStartsAndMisdecodedDashes() {
        #expect(Self.range("Aug. &-Dec. 31, 1880") == ["1880-08-01", "1880-12-31"])
        #expect(Self.range("June ZS-Oct. 29, 1897") == ["1897-06-01", "1897-10-29"])
        // U+0096 is a Windows-1252 en dash read as Latin-1.
        #expect(Self.range("Volume 131; July 1 \u{00C2}\u{0096}October 31, 1897") == ["1897-07-01", "1897-10-31"])
        #expect(Self.range("Volume 147; September 1 \u{00C2}\u{0096}29, 1900") == ["1900-09-01", "1900-09-29"])
    }

    @Test("A register's two-digit end year takes its start's century")
    func twoDigitEndYear() {
        #expect(Self.range("Register- 1814-70") == ["1814-01-01", "1870-12-31"])
        #expect(Self.range("Register-1811-12; 1827-70") == ["1811-01-01", "1870-12-31"])
    }

    @Test("An end without a day is the last day of its month, or of its year")
    func endsWithoutADay() {
        #expect(Self.range("Register: 1789-1906") == ["1789-01-01", "1906-12-31"])
        #expect(Self.range("Apr 30-Jun 1875") == ["1875-04-30", "1875-06-30"])
        // A start is still the first day, and a lone date is still a start.
        #expect(Self.range("1906") == ["1906-01-01", nil])
        #expect(Self.range("September 28, 1875") == ["1875-09-28", nil])
    }

    @Test("A year one side borrows moves a year when the range would run backwards")
    func borrowedYearAcrossTheNewYear() {
        #expect(Self.range("Nov 11-Jun 20, 1890") == ["1889-11-11", "1890-06-20"])
        #expect(Self.range("Volume 74: December 23, 1884 - February 28, 18E") == ["1884-12-23", "1885-02-28"])
        #expect(Self.range("Dec. 2. 189Cl-June 30, 1891") == ["1890-12-02", "1891-06-30"])
        #expect(Self.range("Volume 16- July 13, -1818 - June 17, 1819") == ["1818-07-13", "1819-06-17"])
        // Within one year, nothing moves.
        #expect(Self.range("Apr. 16-Aug. 23, 1881") == ["1881-04-16", "1881-08-23"])
    }

    @Test("A start whose year's last digit can't be read opens its decade, and borrows no year")
    func startWithAnUnreadableLastDigit() {
        // Venezuela's last roll of notes, 188288899. The roll before ends in 1896.
        #expect(Self.range("Apr. 2, 189&-Aug. 11, 1906") == ["1890-04-02", "1906-08-11"])
        #expect(Self.range("Dec. 2. 189Cl-June 30, 1891") == ["1890-12-02", "1891-06-30"])
        // A year with a letter for its last digit is read in full, and a start's own year comes before a later one.
        #expect(Self.range("Volume 12- Prussia: May 1, 186l-Dec. 28, 1863") == ["1861-05-01", "1863-12-28"])
        #expect(Self.range("June 18. 1874; Aug. 11, 187r.-Feb. 25. 1876") == ["1874-06-18", "1876-02-25"])
        // Three digits with no mark may have lost any of the four: this is 1881's.
        #expect(Self.range("Volume 56: November 16, 1880 - February 28, 181") == ["1880-11-16", "1881-02-28"])
    }

    /// Eleven rolls took the first or the last day of a year for a date their titles do print, so a lookup listed them outside
    /// their span: seven of them for 33 letters of FRUS, each beside the right roll (row L175, the owner's answer 821).
    @Test("A mark the OCR left in a month or around its day doesn't cost the date", arguments: [
        // The month broken in two.
        ("Ma r. 29, 1845-Feb. 16, 1849", "1845-03-29", "1849-02-16"),                       // Colombia, 189277584
        ("Ma y 19, 1885-Dec. 30, 1896", "1885-05-19", "1896-12-30"),                        // Denmark's notes, 188111002
        ("Jan. 1-J une 30, 1904", "1904-01-01", "1904-06-30"),                              // Great Britain's notes, 188098631
        ("Volume 25: J\"uly 24, 1868 - June 5, 1869", "1868-07-24", "1869-06-05"),           // China, 189032714
        // The day run into the month, or parted from it.
        ("Despatches: January 9, 1864 - December16, 1869", "1864-01-09", "1869-12-16"),     // Smyrna, 211926486
        ("Despatches: Volume 27: June 19, 1878 - March7, 1879", "1878-06-19", "1879-03-07"), // Shanghai, 210971333
        ("Volume 3: July ,1, 1887 - May 31, 1888", "1887-07-01", "1888-05-31"),             // Persia, 188505632
        ("Volume 8 June- 15, 1874-Dec. 24, 1879", "1874-06-15", "1879-12-24"),              // the Netherlands' notes, 188171793
        // A letter after the day, in it, and for it.
        ("Apr. 6---July 16a 1880", "1880-04-06", "1880-07-16"),                             // Turkey, 188893604
        ("Volume 27; December 23, 1860-May 1S, 1861", "1860-12-23", "1861-05-18"),          // Mexico, 189112633
        ("Feb. B, 1902-Apr. 26, 1903", "1902-02-01", "1903-04-26"),                         // Austria, 189228858
    ])
    func marksInAMonthOrAroundItsDay(_ title: String, _ start: String, _ end: String) {
        #expect(Self.range(title) == [start, end])
    }

    /// What a title prints and what the roll covers can be a century apart, and a page can say so only if the two are read apart (L187).
    @Test("A title's days are read with the years it prints, however unlikely", arguments: [
        ("Feb. 26-Aug. 19, 1878", ["02-26", "08-19 1878"]),
        ("Aug. 24-Nov. 20, 1661", ["08-24", "11-20 1661"]),
        ("Apr. 1, 1865-Sept. 30, 1666", ["04-01 1865", "09-30 1666"]),
        ("Nov. 1, 1860--0ct. 20, 1881", ["11-01 1860", "10-20 1881"]),
        ("Sept. 30, 18611-Apr. 28, 1870", ["09-30 1861", "04-28 1870"]),
        ("Volume 64: February 1 - March 31, 1883", ["02-01", "03-31 1883"]),
        ("Apr. 2, 189&-Aug. 11, 1906", ["04-02", "08-11 1906"]),
        ("Dec. 6, 1695-Aug. 1897", ["12-06 1695"]),
        ("Register- 1814-70", []),
    ])
    func daysAsPrinted(_ title: String, _ days: [String]) {
        let read = HistoricalDateParser.printedDays(in: title).map { day in day.year.map { "\(day.monthDay) \($0)" } ?? day.monthDay }
        #expect(read == days)
    }

    /// A day that can't be read leaves its month, so the span is the widest it may be: a start opens on the month's first day, and
    /// an end closes on its last. An S is a 5 or an 8, so a start that has one isn't read as the later of the two.
    @Test("A day that can't be read never makes a roll's span too short")
    func unreadableDayKeepsTheWidestSpan() {
        #expect(Self.range("Feb. 3, 1902-Apr. B, 1903") == ["1902-02-03", "1903-04-30"])
        #expect(Self.range("May 1S, 1861-Dec. 22, 1861") == ["1861-01-01", "1861-12-22"])
        #expect(Self.range("June ZS-Oct. 29, 1897") == ["1897-06-01", "1897-10-29"])
        // Only after a month: these words aren't months, and the dash between two dates stays one.
        #expect(Self.range("Volume27, 1865-Mar. 7, 1866") == ["1865-01-01", "1866-03-07"])
        #expect(Self.range("Volume 102- February 15-April 5, 1870") == ["1870-02-15", "1870-04-05"])
        #expect(Self.range("Nov-Dec. 15, 1880") == ["1880-11-01", "1880-12-15"])
    }
}
