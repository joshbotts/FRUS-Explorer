// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - ChartInspectorRow

/// One row of a chart's underlying data table.
///
/// `cells` holds the already-formatted, already-localised string value for each
/// column, in the same order as the owning `ChartInspectorData.columns`, so
/// `cells.count == columns.count`. Formatting (years without commas, shares as
/// percents, plain counts) is the adapter's responsibility — the row is a pure
/// presentation value.
///
/// Version history:
///   1.0 — Analytics SA (chart table inspector): initial implementation
///   1.1 — 2026-11-11 (FRUS Explorer Light, S24a): out of `ChartDataInspector.swift`, a SwiftUI file,
///          into FRUSCoreKit, public
///   1.2 — 2026-12-13 (row L126, #2216): `csvCells`, the same cells as the CSV writes them
public struct ChartInspectorRow: Identifiable, Sendable, Hashable {
    /// The row's stable position (also its `Identifiable` id), 0-based in the
    /// order the adapter produced.
    public let id: Int
    /// The formatted cell strings, one per column in `columns` order, as the table on screen shows them.
    public let cells: [String]
    /// The same cells as the CSV writes them. They differ from ``cells`` only where a cell is a number with a decimal,
    /// a percent or a thousands separator, which the screen writes for the reader's region and the file does not.
    public let csvCells: [String]
}

// MARK: - ChartAudioGraph

/// What VoiceOver's Audio Graph plays for a chart: the numbers the chart plots, written by the
/// adapter that builds the chart's table, from the same array (#1587).
///
/// The other route to a descriptor reads a table's formatted cells back to numbers, by column
/// index (`AXChartDescriptorBuilder.points(from:labelColumn:valueColumn:)`). For the About the
/// Series tables that route went wrong in three ways no column index could repair: the card's
/// default columns (0 and 1) gave the Publication lag chart its publication years as the series,
/// and gave five charts whose column 1 is a name no descriptor at all; the provenance table
/// leaves out the zero rows its chart draws, so a band would have sounded across a decade it is
/// absent from; and a scatter has no "continuous" reading. A table that carries its graph has
/// none of the three, and its adapter's test compares these numbers with the array the chart
/// draws (`SeriesAudioGraphTests`).
///
/// Version history:
///   1.0 — 2026-10-09: #1587 — initial implementation
///   1.1 — 2026-10-11: #1616 — `namesEverySeries`, for the mention-trajectory chart, whose one
///          series is still a person
///   1.2 — 2026-11-11 (FRUS Explorer Light, S24a): out of `ChartDataInspector.swift`, a SwiftUI file,
///          into FRUSCoreKit, public
public struct ChartAudioGraph: Sendable, Hashable {

    /// One series: a name VoiceOver speaks, and its points in x order.
    public struct Series: Sendable, Hashable {
        /// The series' name: the chart's title for a single series, the region or category for
        /// one band of a stacked chart.
        public let name: String
        /// The plotted points.
        public let points: [AXChartPoint]
    }

    /// The x axis's title.
    public let xLabel: String
    /// The y axis's title.
    public let yLabel: String
    /// The series, in legend order. One for most charts; one per band for a stacked area.
    public let series: [Series]
    /// `false` for a scatter, whose points no line joins. `nil` leaves it to the descriptor
    /// builder's rule: a series is continuous when every point has a numeric x.
    public var isContinuous: Bool? = nil
    /// Whether a lone series is spoken under its own name. `false`, the default, gives it the
    /// chart's title: a chart of one series is that series. `true` is for a chart whose series
    /// are the things it compares, the people of a mention trajectory, where one person charted
    /// is still spoken as that person (#1616).
    public var namesEverySeries: Bool = false
}

// MARK: - ChartInspectorData

/// The full underlying-data table for a single Series-dashboard chart, ready to
/// be shown in a pop-up via `ChartDataInspectorView`.
///
/// Adapters build this from the *same* arrays their chart plots — for the
/// range-filtered time-series charts that means the in-domain arrays, so the
/// table matches the visible chart and updates with the year range. Column
/// headers arrive already-localised; cell values arrive already-formatted.
///
/// Version history:
///   1.0 — Analytics SA (chart table inspector): initial implementation
///   1.1 — 2026-10-09: #1587 — `audioGraph`, the numbers the chart plots, for a table whose
///          adapter states them; `nil` for every table that does not
///   1.2 — 2026-11-11 (FRUS Explorer Light, S24a): out of `ChartDataInspector.swift`, a SwiftUI file,
///          into FRUSCoreKit, public
///   1.3 — 2026-12-13 (row L126, #2216): the CSV writes every number in one fixed form (``csvLocale``), where a
///          Keyness of 1,000 or more carried a comma and a share its region's decimal; and `csvMethodLines(_:)` and
///          `quoteCSV(_:)` write the method lines and the quoted fields of this file and the method appendix's
///   1.4 — 2026-12-31 (row L195, the owner's answers 1033 and 1038): `csvFile(_:)`, a CSV's bytes with the mark that Excel needs
public struct ChartInspectorData: Identifiable, Sendable, Hashable {
    /// The locale every number in a CSV is written in: a point for the decimal and nothing between the thousands, in
    /// every region, so that a file reads the same wherever it is opened (#2216).
    public static let csvLocale = Locale(identifier: "en_US_POSIX")

    /// A stable per-chart key (e.g. `"sa1.lag"`), also the `Identifiable` id used
    /// to drive the presenting `.sheet(item:)`.
    public let id: String
    /// The chart's localised title, shown at the top of the pop-up.
    public let title: String
    /// The localised column headers, in table order.
    public let columns: [String]
    /// The data rows; each row's `cells.count` equals `columns.count`.
    public let rows: [ChartInspectorRow]
    /// The numbers the chart plots, for VoiceOver's Audio Graph, when the table's adapter states
    /// them (#1587). `nil` leaves the descriptor to the columns its chart's view names.
    public let audioGraph: ChartAudioGraph?

    /// Builds an inspector table, wrapping each raw cell array into a
    /// positionally-identified `ChartInspectorRow`.
    ///
    /// - Parameters:
    ///   - id: The stable per-chart key.
    ///   - title: The localised chart title.
    ///   - columns: The localised column headers.
    ///   - rowCells: Each row's formatted cell strings (each the same length as
    ///     `columns`).
    ///   - audioGraph: The numbers the chart plots, or `nil`, the default.
    public init(id: String, title: String, columns: [String], rowCells: [[String]],
         audioGraph: ChartAudioGraph? = nil) {
        self.id = id
        self.title = title
        self.columns = columns
        self.rows = rowCells.enumerated().map {
            ChartInspectorRow(id: $0.offset, cells: $0.element, csvCells: $0.element)
        }
        self.audioGraph = audioGraph
    }

    /// Builds a table that holds a number with a decimal, a percent or a thousands separator, which the screen writes
    /// for the reader's region and the CSV does not (#2216). The rows are made twice from the same values: for `locale`,
    /// and for ``csvLocale``.
    ///
    /// - Parameters:
    ///   - id: The stable per-chart key.
    ///   - title: The localised chart title.
    ///   - columns: The localised column headers.
    ///   - locale: The locale the table on screen is written for.
    ///   - audioGraph: The numbers the chart plots, or `nil`, the default.
    ///   - rowCells: Each row's cells, written for the locale it is handed.
    public init(id: String, title: String, columns: [String], locale: Locale,
                audioGraph: ChartAudioGraph? = nil, rowCells: (Locale) -> [[String]]) {
        self.id = id
        self.title = title
        self.columns = columns
        self.rows = zip(rowCells(locale), rowCells(Self.csvLocale)).enumerated().map {
            ChartInspectorRow(id: $0.offset, cells: $0.element.0, csvCells: $0.element.1)
        }
        self.audioGraph = audioGraph
    }

    /// A CSV serialisation of the table (header row + data rows), RFC-4180-style:
    /// a cell containing a comma, a double quote, a newline or a `#` is wrapped in
    /// double quotes with any embedded quotes doubled. Rows are joined with `\n`.
    /// Its numbers are written in ``csvLocale``, whatever region the table on screen is written for.
    public var csv: String {
        var lines: [String] = []
        lines.append(columns.map(Self.escapeCSV).joined(separator: ","))
        for row in rows {
            lines.append(row.csvCells.map(Self.escapeCSV).joined(separator: ","))
        }
        return lines.joined(separator: "\n")
    }

    /// The marks that have a CSV field quoted.
    private static let marksToQuote: Set<Unicode.Scalar> = [",", "\"", "\n", "\r", "#"]

    /// Escapes one CSV field, quoting it when it contains a comma, quote, line
    /// break or `#` and doubling any embedded quotes.
    ///
    /// A `#` is quoted for the reader who tells R or pandas that it starts a comment, which is how they leave out the
    /// method lines: outside quotation marks, one in a cell would cut its row short there (#2216).
    ///
    /// - Parameter field: The raw cell text.
    /// - Returns: The CSV-safe field.
    public static func escapeCSV(_ field: String) -> String {
        // Scalars, not characters: a carriage return and a line feed together are one character, equal to neither.
        guard field.unicodeScalars.contains(where: marksToQuote.contains) else { return field }
        return quoteCSV(field)
    }

    /// Quotes one CSV field, doubling any quotation mark in it.
    ///
    /// - Parameter field: The raw text.
    /// - Returns: The quoted field.
    public static func quoteCSV(_ field: String) -> String {
        "\"\(field.replacingOccurrences(of: "\"", with: "\"\""))\""
    }

    /// Method lines as a CSV holds them above its header row: `#` in the first cell and the line whole in the second,
    /// quoted, so that a spreadsheet shows each in one cell and a script told to skip `#` lines gets the table alone
    /// (#2216). An empty line is the mark by itself.
    ///
    /// The lines were written as bare `#` comments, so a spreadsheet split each at its commas. The mark stays outside
    /// the quotation marks because R, pandas and DuckDB skip a line only where its first character is the mark. (The first
    /// line of a saved file has the byte order mark before it, which each has its own way to step over: ``csvFile(_:)``.) A line
    /// break inside a line, which a research question may hold, is written as a space for the same reason: what
    /// followed it would begin a line with no mark.
    ///
    /// - Parameter lines: The lines, without their marks.
    /// - Returns: The file's lines, in order.
    public static func csvMethodLines(_ lines: [String]) -> [String] {
        lines.map { line in
            let line = line.split(whereSeparator: \.isNewline).joined(separator: " ")
            return line.isEmpty ? "#" : "#," + quoteCSV(line)
        }
    }

    /// The byte order mark of UTF-8, `EF BB BF`.
    private static let byteOrderMark = Data([0xEF, 0xBB, 0xBF])

    /// A CSV's bytes: the byte order mark, then the text in UTF-8 (row L195, the owner's answer 1033).
    ///
    /// Excel tells a CSV in UTF-8 by this mark. Without it, Excel takes the file for one in the computer's older encoding, and
    /// “Chargé” and every dash come out as other signs. (Excel isn't on the Mac that this was written on: that was read, and not
    /// tried.) Quick Look shows nothing of the mark, and pandas steps over it. R has to be told of it
    /// (`fileEncoding = "UTF-8-BOM"`), which both manuals say.
    ///
    /// - Parameter text: The file's text.
    /// - Returns: The file.
    public static func csvFile(_ text: String) -> Data { byteOrderMark + Data(text.utf8) }
}
