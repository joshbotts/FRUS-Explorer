// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - DateRangeISO

/// An inclusive date range parsed from a roll/file-unit title, as ISO `yyyy-MM-dd`
/// strings. Either endpoint may be `nil` when the title carries only one date.
public struct DateRangeISO: Sendable, Equatable {
    /// Start date, `yyyy-MM-dd`, or `nil`.
    public let startISO: String?
    /// End date, `yyyy-MM-dd`, or `nil`.
    public let endISO: String?
    /// `false` when a parsed year fell outside the plausible band (1780–1915) — a likely
    /// catalog typo (e.g. "1675" for "1875"). The value is still emitted; the flag is for
    /// the survey. A too-wide range never causes a missed lookup, only a looser match.
    public let plausible: Bool
    /// The decade of a start whose year's last digit can't be read, `189` for `Apr. 2, 189&`, or `nil`. `startISO` is
    /// then in the decade's first year, and the roll before says which year it was
    /// (`CountrySeriesIndexBuilder.boundedByNeighbours`, L163).
    public let startDecade: Int?

    public init(startISO: String?, endISO: String?, plausible: Bool, startDecade: Int? = nil) {
        self.startISO = startISO
        self.endISO = endISO
        self.plausible = plausible
        self.startDecade = startDecade
    }
}

// MARK: - HistoricalDateParser

/// Parses the human date ranges in NARA roll/file-unit titles into ISO date ranges.
///
/// Handles the forms seen in the diplomatic-series titles:
/// - `Aug. 17, 1861 - Sept. 2, 1863` (abbreviated months, spaces around the dash)
/// - `Apr. 19, 1893-Mar. 28, 1896` (no spaces)
/// - `July 2, 1675-Dec. 18, 1876` (a catalog year typo — flagged not-plausible)
/// - `Mar. 4, 1905-Aug. 31, 1905`, `July 7, 1834 - June 26, 1906`
/// - a single date (`September 28, 1875`) or a bare year (`1906`)
/// - since L105 (#2070), the forms it read wrong, each of which left a roll with one date or two inverted: a label
///   before the first date (`Volume 64: February 1 - March 31, 1883`), a full stop or a comma where the punctuation
///   wavers (`Mar. 7. 1889`, `Nov, 12, 1846`), an end that gives its day alone (`Dec. 6-31, 1864`), a start that
///   names its month alone (`Aug. &-Dec. 31, 1880`), a register's two-digit end year (`Register- 1814-70`), Central
///   America's slash titles, a month run into its day (`Sept.17, 1784`) or a space before its stop (`Mar . 19,
///   1874`), and the catalogue's OCR in a year (`l858`, `1.879`, `l.892`, `1S45`), a month (`]an.`, `0ct.`,
///   `Novem ber`, `)une`, `Feburary`, `Jw1e`) or a day (`Sept. l, 1888`)
/// - since L105 too, a title naming three full dates or more, a register's span with its volumes', which runs from the
///   earliest of them to the latest (`compoundRange(_:)`)
/// - since L163, a start whose year has a mark for its last digit (`Apr. 2, 189&-Aug. 11, 1906`), which opens in its
///   decade's first year and says so (`DateRangeISO.startDecade`)
/// - since L175, the marks that left 11 rolls with the first or the last day of a year: a month broken in two (`Ma r. 29`,
///   `J"uly 24`), a day run into its month or parted from it (`March7, 1879`, `July ,1, 1887`, `June- 15, 1874`), a
///   letter after the day or in it (`July 16a 1880`, `May 1S, 1861`), and a day that can't be read (`Feb. B, 1902`), which
///   leaves its month
///
/// Separators include the dash family plus the Unicode replacement character and underscore (corrupted en-dashes
/// seen in the Numerical File harvest) and U+0096 (a Windows-1252 en dash read as Latin-1).
///
/// A start opens on the first day it names, and so does a lone date. An END closes on the last day it names: the
/// month's last day when it gives no day (`Apr 30-Jun 1875` ends 30 June), the year's when it gives no month. Where
/// one side borrows its year from the other and the range would then run backwards, the borrowed year is the one
/// before or after (`Nov 11-Jun 20, 1890` began in 1889).
///
/// Version history:
///   1.0 — Session 2026-06-15: Phase 2 — diplomatic-series date ranges
///   1.1 — W-8: numeric `M/D/YYYY` form (the Notes to/from Foreign Consuls volume titles)
///   1.2 — 2026-12-05 (L105, #2070): the forms above, an end closed on the last day it names, a borrowed year
///         moved across the New Year, a title naming three dates or more, and `monthDayCount(in:)`
///   1.3 — 2026-12-22 (L163, the owner's answer 732): a start whose year's last digit can't be read keeps its decade,
///         where it had borrowed the end's year: Venezuela's last roll of notes, of 1896 to 1906, was one of 1906 alone
///   1.4 — 2026-12-23 (L175, the owner's answer 821): eleven titles more. Seven of the rolls were on the lists of 33 letters
///         from outside the dates they cover, each beside the right one
///   1.5 — 2026-12-28 (L187): `printedDays(in:)`, a title's days with its years as they're printed
public enum HistoricalDateParser {

    /// Plausible year band for pre-1910 Central Files titles. Years outside flag a typo.
    static let plausibleYears = 1780...1915

    /// The years a year token the OCR misread may be read as: the country series' own window
    /// (`CountrySeriesIndexBuilder.plausibleDate`), so a volume number such as `113A` is never one.
    private static let readableYears = 1780...1911

    private static let separators = CharacterSet(charactersIn: "-–—‐\u{FFFD}_\u{0096}")

    /// Parses a date range (or single date) from `text`. Returns `nil` only when no year
    /// can be found at all (after correction and year-sharing).
    public static func parse(_ text: String) -> DateRangeISO? {
        let text = correctingOCR(text)
        if let range = compoundRange(text) { return range }
        if let range = slashRange(text) { return range }
        let (lhs, rhs) = splitOnSeparator(text)

        var start = parseComponents(lhs)
        var end = rhs.flatMap(parseComponents)

        // A register's two-digit end year ("Register- 1814-70") is in its start's century. A start's is not read.
        if let short = end?.shortYear { end?.year = start?.year.map { $0 / 100 * 100 + short } }

        // A start whose year's last digit can't be read ("Apr. 2, 189&") borrows no year: it opens its decade.
        if let decade = start?.decade { start?.year = decade * 10 }

        // Year-sharing: a day-range roll like "Apr. 16-Aug. 23, 1881" gives the year only
        // on one side — borrow it for the other.
        var startBorrowed = false
        var endBorrowed = false
        if start != nil, start?.year == nil, let y = end?.year { start?.year = y; startBorrowed = true }
        if end != nil, end?.year == nil, let y = start?.year { end?.year = y; endBorrowed = true }
        // An end that gives its day alone ("Dec. 6-31, 1864") is in its start's month.
        if end?.dayOnly == true, let start, !start.dayOnly { end?.month = start.month }

        if rhs == nil {
            guard let startISO = start?.iso() else { return nil }
            return DateRangeISO(startISO: startISO, endISO: nil, plausible: start?.plausible ?? true,
                                startDecade: start?.decade)
        }
        var startISO = start?.iso()
        var endISO = end?.iso(closing: true)
        // A borrowed year that runs the range backwards is the year before the end's, or after the start's: "Nov
        // 11-Jun 20, 1890" began in November 1889.
        if let a = startISO, let b = endISO, a > b {
            if startBorrowed, let y = start?.year {
                start?.year = y - 1
                startISO = start?.iso()
            } else if endBorrowed, let y = end?.year {
                end?.year = y + 1
                endISO = end?.iso(closing: true)
            }
        }
        guard startISO != nil || endISO != nil else { return nil }
        let plausible = (start?.plausible ?? true) && (end?.plausible ?? true)
        return DateRangeISO(startISO: startISO, endISO: endISO, plausible: plausible, startDecade: start?.decade)
    }

    /// How many dates naming a month and a day `text` holds, numeric ones included, with the catalogue's OCR read as
    /// `parse(_:)` reads it. A roll's title with one names a single item or an annex, not a span
    /// (`CountrySeriesIndexBuilder.boundedByNeighbours`, L105).
    static func monthDayCount(in text: String) -> Int {
        let text = correctingOCR(text)
        let ns = text as NSString
        let full = NSRange(location: 0, length: ns.length)
        let named = (monthDay?.matches(in: text, range: full) ?? [])
            .filter { monthNumber(ns.substring(with: $0.range(at: 1))) != nil }
            .count
        return named + (numericMDY?.numberOfMatches(in: text, range: full) ?? 0)
    }

    /// A month and its day, with the year where one follows them.
    private static let printedDay =
        try? NSRegularExpression(pattern: #"([A-Za-z]+)(?:[.,]\s*|\s+)(\d{1,2})(?!\d)(?:\s*[,.]?\s*(\d{4}))?"#)

    /// The days `text` names by month and day, in order, each with the year printed after it, where there is one: `Feb.
    /// 26-Aug. 19, 1878` gives 26 February with none, and 19 August with 1878. The catalogue's OCR is read as
    /// `parse(_:)` reads it, but a year stands as it's printed, however unlikely, so that a title's misprint can be told
    /// (`CountrySeriesIndexBuilder.titleMisprintsYear(_:)`, L187).
    ///
    /// - Returns: Each day as `MM-dd`, with its year.
    static func printedDays(in text: String) -> [(monthDay: String, year: Int?)] {
        let text = correctingOCR(text)
        let ns = text as NSString
        let matches = printedDay?.matches(in: text, range: NSRange(location: 0, length: ns.length)) ?? []
        return matches.compactMap { match in
            guard let month = monthNumber(ns.substring(with: match.range(at: 1))),
                  let day = Int(ns.substring(with: match.range(at: 2))) else { return nil }
            let year = match.range(at: 3)
            return (monthDay: String(format: "%02d-%02d", month, day),
                    year: year.location == NSNotFound ? nil : Int(ns.substring(with: year)))
        }
    }

    // MARK: - The catalogue's OCR

    /// A lower-case L or a capital I for the 1 of a year: `l858`.
    private static let letterOneYear = try? NSRegularExpression(pattern: #"(?<![A-Za-z0-9])[lI](\d{3})(?!\d)"#)
    /// A full stop inside a year: `1.879`.
    private static let dottedYear = try? NSRegularExpression(pattern: #"(?<!\d)(1)\.(\d{3})(?!\d)"#)
    /// A full stop inside a year whose 1 is a letter: `l.892`.
    private static let letterDottedYear = try? NSRegularExpression(pattern: #"(?<![A-Za-z0-9])[lI]\.(\d{3})(?!\d)"#)
    /// A year-shaped token with a letter for a digit: `1S45`, `1BB2`, `186l`.
    private static let misreadYearToken =
        try? NSRegularExpression(pattern: #"(?<![A-Za-z0-9])([1lI][0-9SBlI]{3})(?![A-Za-z0-9])"#)
    /// The months the catalogue's OCR misread, each as it was printed.
    private static let misreadMonths: [(NSRegularExpression?, String)] = [
        (try? NSRegularExpression(pattern: #"\]an\b"#), "Jan"),
        (try? NSRegularExpression(pattern: #"\b1uly\b"#), "July"),
        (try? NSRegularExpression(pattern: #"\bJ uly\b|\bJ"uly\b"#), "July"),
        (try? NSRegularExpression(pattern: #"\bJ une\b"#), "June"),
        (try? NSRegularExpression(pattern: #"\bMa r\b"#), "Mar"),
        (try? NSRegularExpression(pattern: #"\bMa y\b"#), "May"),
        (try? NSRegularExpression(pattern: #"\b0ct\b"#), "Oct"),
        (try? NSRegularExpression(pattern: #"\bNovem ber\b"#), "November"),
        (try? NSRegularExpression(pattern: #"\b0ec\b"#), "Dec"),
        (try? NSRegularExpression(pattern: #"\bAugugst\b"#), "August"),
        (try? NSRegularExpression(pattern: #"\]une\b|\)une\b"#), "June"),
        (try? NSRegularExpression(pattern: #"\]uly\b|\bIuly\b"#), "July"),
        (try? NSRegularExpression(pattern: #"\)an\b"#), "Jan"),
        (try? NSRegularExpression(pattern: #"\bJanauary\b|\bJnauary\b|\banuary\b"#), "January"),
        (try? NSRegularExpression(pattern: #"\bFeburary\b|\bFebruaury\b"#), "February"),
        (try? NSRegularExpression(pattern: #"\bApr\.il\b"#), "April"),
        (try? NSRegularExpression(pattern: #"\bSeptemer\b"#), "September"),
        (try? NSRegularExpression(pattern: #"\bOtober\b|\bOcober\b"#), "October"),
        (try? NSRegularExpression(pattern: #"\bDecem ber\b"#), "December"),
        (try? NSRegularExpression(pattern: #"\bDeco\b"#), "Dec"),
        // Each a June: the next volume begins on 17 June 1861, 24 June 1899 and 7 June 1902.
        (try? NSRegularExpression(pattern: #"\bJw1e\b|\bJtme\b|\bJillle\b"#), "June"),
    ]
    /// A space before a month's full stop, `Mar . 19, 1874`, or before a comma where the stop was, `July ,1, 1887`, which keeps
    /// the day from the month.
    private static let spacedStop = try? NSRegularExpression(pattern: #"(?<=[A-Za-z]) [.,](?=\s*\d)"#)
    /// A day printed with a letter for its 1 after a word, `Sept. l, 1888` or `Aug. l4, 1902`: read again only
    /// where the word is a month and a year follows.
    private static let misreadDayToken =
        try? NSRegularExpression(pattern: #"\b([A-Za-z]{3,9})(?:[.,]\s*|\s+)([lI]|[lI]\d|\d[lI])(?=\s*[,.]\s*\d{4})"#)
    /// The other marks the OCR left between a month, its day and the year, and how each is written again. Each is read only where
    /// the word, the first group, is a month.
    private static let marksAroundADay: [(NSRegularExpression?, String)] = [
        // Nothing between the month and its day, or a dash: `March7, 1879`, `June- 15, 1874`.
        (try? NSRegularExpression(pattern: #"\b([A-Za-z]{3,9})(?:-\s+)?(\d{1,2})(?=\s*[,.]\s*\d{4})"#), "$1 $2"),
        // A letter where the comma was: `July 16a 1880`.
        (try? NSRegularExpression(pattern: #"\b([A-Za-z]{3,9})([.,]?\s+\d{1,2})[a-z](?=\s+\d{4}\b)"#), "$1$2,"),
        // An S for the last digit of the day a title ends on: `May 1S, 1861`. An S is a 5 or an 8, and the later one is read, so
        // that the roll's span is never too short.
        (try? NSRegularExpression(pattern: #"\b([A-Za-z]{3,9})([.,]?\s+\d)S(?=\s*[,.]\s*\d{4}\s*$)"#), #"$1$2\8"#),
    ]

    /// `text` with the years, months and days the catalogue's OCR misread as they were printed, and without a space
    /// before a month's full stop. A year token is read again only when it holds at least two digits and reads as a
    /// year of the series, so `Volume 113A` stays; a day only after a month and before a year.
    private static func correctingOCR(_ text: String) -> String {
        var text = replacing(letterOneYear, in: text, with: "1$1")
        text = replacing(dottedYear, in: text, with: "$1$2")
        text = replacing(letterDottedYear, in: text, with: "1$1")
        if let misreadYearToken {
            let corrected = NSMutableString(string: text)
            let matches = misreadYearToken.matches(in: text, range: NSRange(location: 0, length: corrected.length))
            for match in matches.reversed() {
                let token = corrected.substring(with: match.range(at: 1))
                let digits = token.filter(\.isWholeNumber).count
                guard digits >= 2, digits < token.count else { continue }
                let read = String(token.map { character -> Character in
                    switch character {
                    case "S", "B": return "8"
                    case "l", "I": return "1"
                    default: return character
                    }
                })
                guard let year = Int(read), readableYears.contains(year) else { continue }
                corrected.replaceCharacters(in: match.range(at: 1), with: String(year))
            }
            text = corrected as String
        }
        for (regex, month) in misreadMonths { text = replacing(regex, in: text, with: month) }
        text = replacing(spacedStop, in: text, with: ".")
        if let misreadDayToken {
            // After the months, so a misread month's day is read too; a word that is not a month keeps its letter.
            let corrected = NSMutableString(string: text)
            let matches = misreadDayToken.matches(in: text, range: NSRange(location: 0, length: corrected.length))
            for match in matches.reversed() where monthNumber(corrected.substring(with: match.range(at: 1))) != nil {
                let day = corrected.substring(with: match.range(at: 2))
                corrected.replaceCharacters(in: match.range(at: 2),
                                            with: String(day.map { $0 == "l" || $0 == "I" ? "1" : $0 }))
            }
            text = corrected as String
        }
        for (regex, template) in marksAroundADay { text = replacingAfterAMonth(regex, in: text, with: template) }
        return text
    }

    /// `text` with every match of `regex` whose first group is a month replaced by `template`.
    private static func replacingAfterAMonth(_ regex: NSRegularExpression?, in text: String, with template: String) -> String {
        guard let regex else { return text }
        let corrected = NSMutableString(string: text)
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: corrected.length))
        for match in matches.reversed() where monthNumber(corrected.substring(with: match.range(at: 1))) != nil {
            corrected.replaceCharacters(in: match.range,
                                        with: regex.replacementString(for: match, in: text, offset: 0, template: template))
        }
        return corrected as String
    }

    /// `text` with every match of `regex` replaced by `template`.
    private static func replacing(_ regex: NSRegularExpression?, in text: String, with template: String) -> String {
        guard let regex else { return text }
        return regex.stringByReplacingMatches(in: text, range: NSRange(location: 0, length: (text as NSString).length),
                                              withTemplate: template)
    }

    // MARK: - Titles naming three dates or more

    /// A title naming three full dates or more runs from the earliest of them to the latest, so every part of the roll
    /// is covered: a register's span with its volumes' (`Register: August 20, 1828 - July 18, 1906 / Despatches: Volume
    /// 1: January 15, 1794 - October 6, 1805; …`, whose despatches begin in 1794) or a series' with an annex's. Read
    /// from its first date to its last, such a title lost the volumes' earlier years or the register's later ones.
    ///
    /// The end of a span printed backwards is left out, since the end is the misprint in 20 of the 27 two-date titles
    /// printed backwards whose neighbours show which date is wrong (L105): in `April 27, 1881 - March 11, 1865 / June
    /// 1, 1892 - August 11, 1906` the roll before begins in 1870, and this one runs from 1881. So is a year outside the
    /// series' (`readableYears`): `April 23, 2848`. `nil` for a title naming fewer than three, or with fewer than two
    /// left.
    private static func compoundRange(_ text: String) -> DateRangeISO? {
        guard let monthDayYear else { return nil }
        let ns = text as NSString
        let matches = monthDayYear.matches(in: text, range: NSRange(location: 0, length: ns.length))
            .filter { monthNumber(ns.substring(with: $0.range(at: 1))) != nil }
        guard matches.count >= 3 else { return nil }
        let days = matches.map { match in
            DateComponents(month: monthNumber(ns.substring(with: match.range(at: 1))),
                           day: Int(ns.substring(with: match.range(at: 2))),
                           year: correctYear(Int(ns.substring(with: match.range(at: 3))))).iso() ?? ""
        }
        var kept: [String] = []
        for (index, match) in matches.enumerated() {
            if index > 0 {
                let after = NSMaxRange(matches[index - 1].range)
                let gap = ns.substring(with: NSRange(location: after, length: match.range.location - after))
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                let joinsASpan = !gap.isEmpty && gap.unicodeScalars.allSatisfy(separators.contains)
                if joinsASpan, days[index] < days[index - 1] { continue }
            }
            if let year = Int(days[index].prefix(4)), readableYears.contains(year) { kept.append(days[index]) }
        }
        guard kept.count >= 2, let first = kept.min(), let last = kept.max() else { return nil }
        return DateRangeISO(startISO: first, endISO: last, plausible: true)
    }

    // MARK: - Slash titles

    /// Central America's slash titles (`30/Central America/ Henry C. Hall/October 1, 1888/May 31, 1889/872-971/…`) run
    /// from their first full date to their last, where the split would take the page numbers' dash. `nil` for a title
    /// without a slash or without two full dates.
    private static func slashRange(_ text: String) -> DateRangeISO? {
        guard text.contains("/"), let monthDayYear else { return nil }
        let ns = text as NSString
        let dates = monthDayYear.matches(in: text, range: NSRange(location: 0, length: ns.length))
            .compactMap { match -> DateComponents? in
                guard let month = monthNumber(ns.substring(with: match.range(at: 1))) else { return nil }
                return DateComponents(month: month, day: Int(ns.substring(with: match.range(at: 2))),
                                      year: correctYear(Int(ns.substring(with: match.range(at: 3)))))
            }
        guard dates.count >= 2, let first = dates.first, let last = dates.last else { return nil }
        return DateRangeISO(startISO: first.iso(), endISO: last.iso(closing: true),
                            plausible: first.plausible && last.plausible)
    }

    // MARK: - Range splitting

    /// Splits at the last separator with a digit after it and, before it, a digit or a month's name
    /// (`Aug. &-Dec. 31, 1880`), so the separator divides the two dates: month-day-year ranges never contain an
    /// internal dash, and the last occurrence is robust to a stray leading dash.
    private static func splitOnSeparator(_ text: String) -> (lhs: String, rhs: String?) {
        let scalars = Array(text.unicodeScalars)
        var splitIndex: Int? = nil
        for i in stride(from: scalars.count - 1, through: 0, by: -1) where separators.contains(scalars[i]) {
            // Require a date after, and the start of one before, to avoid splitting trailing junk.
            guard scalars[(i + 1)...].contains(where: { CharacterSet.decimalDigits.contains($0) }) else { continue }
            let before = scalars[..<i]
            if before.contains(where: { CharacterSet.decimalDigits.contains($0) })
                || firstMonthWord(in: String(String.UnicodeScalarView(before))) != nil {
                splitIndex = i
                break
            }
        }
        guard let idx = splitIndex else {
            return (text.trimmingCharacters(in: .whitespaces), nil)
        }
        let lhs = String(String.UnicodeScalarView(scalars[..<idx])).trimmingCharacters(in: .whitespaces)
        let rhs = String(String.UnicodeScalarView(scalars[(idx + 1)...])).trimmingCharacters(in: .whitespaces)
        return (lhs, rhs.isEmpty ? nil : rhs)
    }

    // MARK: - Single date (component-based)

    /// Partially-parsed date components. `year` may be filled in later by year-sharing.
    private struct DateComponents {
        var month: Int?
        var day: Int?
        var year: Int?
        /// A day given alone (`31, 1864`), whose month is its start's.
        var dayOnly = false
        /// A two-digit year (`70` in `1814-70`), in its start's century.
        var shortYear: Int?
        /// The decade of a year whose last digit can't be read (`189` in `189&`).
        var decade: Int?

        /// Whether the (corrected) year sits in the plausible band.
        var plausible: Bool { year.map(plausibleYears.contains) ?? true }

        /// ISO `yyyy-MM-dd`, a missing month or day the first: a start opens on the first day it names. `closing`
        /// makes them the last, the year's or the month's: an end closes on the last day it names. `nil` without a
        /// year.
        func iso(closing: Bool = false) -> String? {
            guard let year else { return nil }
            if closing {
                guard let month else { return String(format: "%04d-12-31", year) }
                if day == nil { return String(format: "%04d-%02d-%02d", year, month, monthLength(month)) }
            }
            return String(format: "%04d-%02d-%02d", year, month ?? 1, min(max(day ?? 1, 1), 31))
        }
    }

    // Tried in priority order; each may leave fields nil.
    /// Numeric `M/D/YYYY` — the form the Notes to/from Foreign Consuls volumes use
    /// (`6/17/1853 - 1/31/1865`, W-8). Tried FIRST: the alpha patterns cannot match it, and
    /// falling through to `yearOnly` used to flatten `1/31/1865` to `1865-01-01`, which
    /// silently excluded any date after January 1 from a range ending mid-year.
    private static let numericMDY   = try? NSRegularExpression(pattern: #"\b(\d{1,2})/(\d{1,2})/(\d{4})\b"#)
    /// A month, a day and a year, with a full stop or a comma after the month or the day, or neither. The month's may
    /// run into its day (`Sept.17, 1784`), as may the month's of the two patterns after it.
    private static let monthDayYear =
        try? NSRegularExpression(pattern: #"([A-Za-z]+)(?:[.,]\s*|\s+)(\d{1,2})\s*[,.]?\s*(\d{4})"#)
    private static let monthYear    = try? NSRegularExpression(pattern: #"([A-Za-z]+)(?:[.,]\s*|\s+)(\d{4})"#)
    /// A month, a day and a year with a mark where its last digit was (`Apr. 2, 189&`, `Dec. 2. 189Cl`). Three digits
    /// with no mark aren't read so, since the lost one may be another: `February 28, 181` is 1881's.
    private static let monthDayDecade =
        try? NSRegularExpression(pattern: #"([A-Za-z]+)(?:[.,]\s*|\s+)(\d{1,2})\s*[,.]\s*(1[789]\d)[^\s\d.,;:/]"#)
    /// A month, a mark or two where its day was, and a year: `Feb. B, 1902`. It is read as the month alone, whose first day a start
    /// opens on and whose last an end closes on.
    private static let monthLostDayYear =
        try? NSRegularExpression(pattern: #"([A-Za-z]+)[.,]?\s+[^\s\d.,;:/]{1,2}\s*[,.]\s*(\d{4})"#)
    private static let monthDay     = try? NSRegularExpression(pattern: #"([A-Za-z]+)(?:[.,]\s*|\s+)(\d{1,2})\b"#)
    /// A day and a year with no month: the end of `Dec. 6-31, 1864`.
    private static let dayYear      = try? NSRegularExpression(pattern: #"^\s*(\d{1,2})(?:\s*[,.]\s*|\s+)(\d{4})\b"#)
    private static let yearOnly     = try? NSRegularExpression(pattern: #"(\d{4})"#)
    /// Two digits alone: the end year of `Register- 1814-70`.
    private static let twoDigitYear = try? NSRegularExpression(pattern: #"^\s*(\d{2})\s*$"#)
    private static let word         = try? NSRegularExpression(pattern: #"[A-Za-z]+"#)

    /// Parses a single date side into components. Applies the `16xx`→`18xx` OCR correction. Of each pattern naming a
    /// month, the first match whose word IS one is read, so a label such as `Volume 64` before the date is passed over.
    private static func parseComponents(_ text: String) -> DateComponents? {
        let ns = text as NSString
        let full = NSRange(location: 0, length: ns.length)
        func number(_ match: NSTextCheckingResult, _ group: Int) -> Int? {
            Int(ns.substring(with: match.range(at: group)))
        }
        func firstNamingAMonth(_ regex: NSRegularExpression?) -> (match: NSTextCheckingResult, month: Int)? {
            for match in regex?.matches(in: text, range: full) ?? [] {
                if let month = monthNumber(ns.substring(with: match.range(at: 1))) { return (match, month) }
            }
            return nil
        }

        if let m = numericMDY?.firstMatch(in: text, range: full),
           let month = number(m, 1), (1...12).contains(month) {
            return DateComponents(month: month, day: number(m, 2), year: correctYear(number(m, 3)))
        }
        if let hit = firstNamingAMonth(monthDayYear) {
            return DateComponents(month: hit.month, day: number(hit.match, 2), year: correctYear(number(hit.match, 3)))
        }
        if let hit = firstNamingAMonth(monthYear) {
            return DateComponents(month: hit.month, day: nil, year: correctYear(number(hit.match, 2)))
        }
        if let hit = firstNamingAMonth(monthDayDecade) {
            return DateComponents(month: hit.month, day: number(hit.match, 2), year: nil, decade: number(hit.match, 3))
        }
        if let hit = firstNamingAMonth(monthLostDayYear) {
            return DateComponents(month: hit.month, day: nil, year: correctYear(number(hit.match, 2)))
        }
        if let hit = firstNamingAMonth(monthDay) {
            return DateComponents(month: hit.month, day: number(hit.match, 2), year: nil)
        }
        if let m = dayYear?.firstMatch(in: text, range: full), let day = number(m, 1), (1...31).contains(day) {
            return DateComponents(month: nil, day: day, year: correctYear(number(m, 2)), dayOnly: true)
        }
        if let m = yearOnly?.firstMatch(in: text, range: full) {
            return DateComponents(month: nil, day: nil, year: correctYear(number(m, 1)))
        }
        if let m = twoDigitYear?.firstMatch(in: text, range: full) {
            return DateComponents(month: nil, day: nil, year: nil, shortYear: number(m, 1))
        }
        // A month named alone, its day lost to the OCR: the start of `Aug. &-Dec. 31, 1880`.
        if let month = firstMonthWord(in: text) {
            return DateComponents(month: month, day: nil, year: nil)
        }
        return nil
    }

    /// The first word of `text` that names a month, as 1–12, or `nil`.
    private static func firstMonthWord(in text: String) -> Int? {
        let ns = text as NSString
        for match in word?.matches(in: text, range: NSRange(location: 0, length: ns.length)) ?? [] {
            if let month = monthNumber(ns.substring(with: match.range)) { return month }
        }
        return nil
    }

    /// Corrects the dominant catalog OCR error in these 1780–1906 series: a `16xx`/`15xx`
    /// year (the "18"/"17" prefix misread) is shifted up by 200 (1675→1875, 1656→1856).
    /// Years already in or above the plausible band are left untouched.
    static func correctYear(_ year: Int?) -> Int? {
        guard let year else { return nil }
        return year < plausibleYears.lowerBound ? year + 200 : year
    }

    /// The last day of `month` (1–12), February's 29th: a range that closes on its month covers the month in any year.
    static func monthLength(_ month: Int) -> Int {
        [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][max(1, min(month, 12)) - 1]
    }

    /// Maps a full or abbreviated month name to 1–12. Handles `Sept` and common forms.
    static func monthNumber(_ name: String) -> Int? {
        let key = name.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "."))
        switch key {
        case "jan", "january":              return 1
        case "feb", "february":             return 2
        case "mar", "march":                return 3
        case "apr", "april":                return 4
        case "may":                         return 5
        case "jun", "june":                 return 6
        case "jul", "july":                 return 7
        case "aug", "august":               return 8
        case "sep", "sept", "september":    return 9
        case "oct", "october":              return 10
        case "nov", "november":             return 11
        case "dec", "december":             return 12
        default:                            return nil
        }
    }
}
