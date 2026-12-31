// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - CorpusSeriesPoint

/// One plotted point of a Corpus Analytics series, in the neutral form the CSV adapter consumes (D3).
///
/// Version history:
///   1.0 — D3 Phase 0: initial implementation
///   1.1 — 2026-11-11 (FRUS Explorer Light, S24a): moved into FRUSCoreKit, public, with its
///          memberwise initialiser spelt out so that a host builds the points it hands the table
public struct CorpusSeriesPoint: Sendable, Equatable {
    /// The period as the chart labels it (`1969`, `1960s`, `February 1969`, `Berlin Crisis`…).
    public let periodLabel: String
    /// The key into the corpus-totals denominator (a year, or a decade's start year) — `nil` on the
    /// axes that have no per-period corpus total (By Month / By Day / the categorical breakdowns).
    public let denominatorKey: Int?
    /// Documents matching the term in this period.
    public let count: Int

    /// Creates a point, as the memberwise initialiser did.
    public init(periodLabel: String, denominatorKey: Int?, count: Int) {
        self.periodLabel = periodLabel
        self.denominatorKey = denominatorKey
        self.count = count
    }
}

// MARK: - AnalyticsChartTables

/// Builds `ChartInspectorData` tables for the analytics charts (D3), so every figure has a citable
/// data table behind it.
///
/// SwiftUI-free and dependency-free — the caller pre-resolves labels — so the row shapes are
/// directly unit-testable, matching `ChartInspectorAdapters` in the Series dashboards.
///
/// Version history:
///   1.0 — D3 Phase 0: initial implementation
///   1.1 — 2026-09-30: #1483 — the word-cloud term table's count column has a key of its own,
///         `analytics.export.column.wordcloud.occurrences` ("Occurrences"), so
///         `analytics.export.column.occurrences` is Corpus Analytics' "Occurrences (index stems)"
///         alone: the two count different things, NLTagger lemmas against FTS index stems
///   1.2 — 2026-10-11: #1616 — the Corpus Analytics series table and the mention-trajectory table
///         state the numbers their charts plot (`ChartInspectorData.audioGraph`), a share as
///         `shareValue(_:)`. VoiceOver's Audio Graph read each Plotted cell back, and read `12,4`
///         as 124 on a device whose region writes decimals with a comma
///   1.3 — 2026-10-12: #1617 — the Most-Referenced Documents table states its graph too, each
///         bar under the name the chart's axis gives it, so two documents of one title are two
///         categories
///   1.4 — 2026-11-11 (FRUS Explorer Light, S24a): moved into FRUSCoreKit, public
///   1.5 — 2026-12-13 (row L126, #2216): the five tables that hold a share or a score write it for the reader's region
///         on screen and in one fixed form in the CSV (`ChartInspectorData.csvLocale`), and the three that read the
///         region by default take a `locale:`, as the other two did
///   1.6 — 2026-12-22 (row L172, the owner's answer 836): the Corpus Analytics series table gives no share of documents
///         when it counts occurrences, where it divided the occurrences by the documents
///   1.7 — 2026-12-22 (row L172, the owner's answer 837): the word cloud's Distinctive table takes the ranking, and leaves
///         the last cell empty for a word the reference doesn't hold, where it printed 0
///   1.8 — 2026-12-23 (row L176, the owner's answer 866): a share under 1% keeps its first two figures, in the tables and in
///         what VoiceOver plays, where one decimal wrote every share under 0.05% as 0; and ``axisShare(_:locale:)``
///   1.9 — 2026-12-29 (row L206, the owner's answers 954 and 960): the mention-trajectory table's share is of the dated
///         documents in volumes whose editors tagged people, and its column says so. A year with too few of them for a share
///         keeps its row, with both counts and an empty Plotted cell
///   1.10 — 2026-12-30 (row L194, the owner's answer 1022): both tables of people end with the address of each person's entry
///         in a volume's list of persons, where they had the number the index gives them until its people next change
public enum AnalyticsChartTables {

    /// The Corpus Analytics series table: one row per (term, period).
    ///
    /// The schema is the same whether one term or several are charted — the `Term` column is always
    /// present — so a single-term export and a D1 comparison export are the same file shape.
    ///
    /// Every intermediate value is carried, not just the plotted one: the raw matching-document
    /// count, the corpus denominator for that period, the derived share, and finally the value the
    /// chart actually plots. That makes the figure checkable, and it **exposes the periods the chart
    /// silently drops** — in `% of documents` mode a period whose denominator is missing or zero is
    /// omitted from the chart (a divide-by-zero guard), and here it appears as a row with a count
    /// but an empty share and an empty plotted value.
    ///
    /// **Under Occurrences it has no share column** (row L172, the owner's answer 836). A share is of the period's
    /// documents, and occurrences divided by documents is a rate, which passes 100: for *Berlin* in 1961 the column
    /// said 118.4, where 599 of 3,705 documents, 16.2%, hold the word. The period's documents stay, since they say how
    /// much text the count is out of.
    ///
    /// - Parameters:
    ///   - id: A stable per-chart key, also the inspector sheet's identity.
    ///   - title: The chart's title.
    ///   - periodColumn: The localized header for the period column (`Year`, `Decade`, …).
    ///   - seriesByTerm: Each charted term with its points, in chip (color) order.
    ///   - totals: The corpus document totals keyed the same way as `denominatorKey`; empty when the
    ///     axis has no denominator.
    ///   - isNormalized: Whether the chart is plotting shares rather than raw counts. Occurrences have no share, so
    ///     under them it plots the counts whatever this says (`CorpusAnalyticsExport.isNormalized` never asks for both).
    ///   - unit: What the counts are of, which names their column and decides whether they have a share.
    ///   - locale: The locale that writes a share's decimal on screen; the user's own unless a test passes one.
    /// - Returns: The table backing this chart. It states the numbers the chart plots
    ///   (`ChartInspectorData.audioGraph`, #1616): one series a term, a point for each period the
    ///   chart draws, and none where a share has no denominator. The plotted value is the last column.
    public static func corpusSeriesTable(
        id: String,
        title: String,
        periodColumn: String,
        seriesByTerm: [(term: String, points: [CorpusSeriesPoint])],
        totals: [Int: Int],
        isNormalized: Bool,
        unit: AnalyticsValueUnit = .documents,
        locale: Locale = .autoupdatingCurrent
    ) -> ChartInspectorData {
        let hasShares = unit == .documents
        let plotsShares = isNormalized && hasShares
        var columns = [
            String(localized: "analytics.export.column.term", defaultValue: "Term"),
            periodColumn,
            // Derived, not written out: the audit's primary silent-lie site was occurrence counts
            // shipping under a column headed "Matching documents". Taking the header from the same
            // unit the chart used makes that impossible rather than merely discouraged.
            unit.exportColumnHeader,
            String(localized: "analytics.export.column.corpusTotal", defaultValue: "Indexed documents in period"),
        ]
        if hasShares {
            columns.append(String(localized: "analytics.export.column.share", defaultValue: "Share of indexed documents (%)"))
        }
        let plotted = String(localized: "analytics.export.column.plotted", defaultValue: "Plotted value")
        columns.append(plotted)
        func share(of point: CorpusSeriesPoint) -> Double? {
            guard let total = point.denominatorKey.flatMap({ totals[$0] }), total > 0 else { return nil }
            return Double(point.count) / Double(total) * 100
        }
        var graphSeries: [ChartAudioGraph.Series] = []
        for series in seriesByTerm {
            var plottedPoints: [AXChartPoint] = []
            for point in series.points {
                // The Plotted cell as a number, and no point where the cell is empty. The x is
                // the one the cell's reader gave: a year's label is its year, and any other
                // label (`1960s`, a month, a subseries) is a category.
                if let value = plotsShares ? share(of: point).map(shareValue) : Double(point.count) {
                    plottedPoints.append(AXChartPoint(
                        label: point.periodLabel,
                        x: AXChartDescriptorBuilder.numeric(point.periodLabel),
                        y: value))
                }
            }
            graphSeries.append(.init(name: series.term, points: plottedPoints))
        }
        return ChartInspectorData(
            id: id, title: title, columns: columns, locale: locale,
            audioGraph: ChartAudioGraph(xLabel: periodColumn, yLabel: plotted, series: graphSeries)
        ) { locale in
            seriesByTerm.flatMap { series in
                series.points.map { point in
                    let share = share(of: point).map { formatShare($0, locale: locale) } ?? ""
                    var cells = [
                        series.term,
                        point.periodLabel,
                        "\(point.count)",
                        point.denominatorKey.flatMap { totals[$0] }.map(String.init) ?? "",
                    ]
                    if hasShares { cells.append(share) }
                    // Matches `normalizedValue`: no denominator ⇒ the chart plots nothing here.
                    cells.append(plotsShares ? share : "\(point.count)")
                    return cells
                }
            }
        }
    }

    /// A share to one decimal place, and a share under 1% to its first two figures: `12.4`, `0.14`, `0.0071`.
    ///
    /// One decimal wrote every share under 0.05% as 0, beside a count that wasn't: *guano* is in 5 of the 47,027 documents
    /// dated in the 1950s, and its share stood as 0 (row L176, the owner's answer 866).
    ///
    /// The decimal is written for `locale`: `12.4` where decimals take a point, `12,4` where they
    /// take a comma, which the table on screen shows and the CSV does not
    /// (``ChartInspectorData/csvLocale``). Nothing reads a number back out of it: ``shareValue(_:)``
    /// is the number.
    ///
    /// - Parameters:
    ///   - share: A percentage in `0...100`.
    ///   - locale: The locale that writes the decimal; the user's own unless a test passes one.
    /// - Returns: The formatted value, e.g. `12.4`.
    public static func formatShare(_ share: Double, locale: Locale = .autoupdatingCurrent) -> String {
        share.formatted(.number.precision(share < 1 ? .significantDigits(1...2) : .fractionLength(0...1)).locale(locale))
    }

    /// A number on an axis of shares, in full. An axis steps by 0.05 or by 2.5, and one decimal wrote 0.15 as `0.2`, and
    /// 0.05 as `0`, which then stood twice on one axis (row L176, the owner's answer 866).
    ///
    /// - Parameters:
    ///   - share: A percentage in `0...100`.
    ///   - locale: The locale that writes the decimal; the user's own unless a test passes one.
    /// - Returns: The number, without its percent sign.
    public static func axisShare(_ share: Double, locale: Locale = .autoupdatingCurrent) -> String {
        share.formatted(.number.precision(.significantDigits(1...3)).locale(locale))
    }

    /// A share as ``formatShare(_:locale:)`` prints it, as a number: what VoiceOver's
    /// Audio Graph plays for a share (#1616).
    ///
    /// The descriptor used to read the Plotted cell back to a number, and its reader takes a comma
    /// for a thousands separator. Where decimals take a comma the cell for 12.4 is `12,4`, which
    /// it read as 124, while `12` read as 12: a series ten times too large wherever a share had a
    /// decimal digit, on any device with such a region and VoiceOver on.
    ///
    /// Half to even, which is the formatter's rule (6.25 prints `6.2`), so this is the number the
    /// cell shows. `AnalyticsAudioGraphTests` holds the two together for every share that a count
    /// of 0 to n documents in n gives, n up to 400.
    ///
    /// - Parameter share: A percentage in `0...100`.
    /// - Returns: The share rounded to one decimal, or under 1% to two figures.
    public static func shareValue(_ share: Double) -> Double {
        guard share > 0, share < 1 else { return (share * 10).rounded(.toNearestOrEven) / 10 }
        let scale = pow(10, 1 - log10(share).rounded(.down))
        return (share * scale).rounded(.toNearestOrEven) / scale
    }

    // MARK: - Person Analytics

    /// The most-mentioned-people ranking table.
    ///
    /// `axisLabel` is the chart's own y-axis text (`disambiguatedRankingLabels`), so a row whose
    /// canonical name is shared by two people reads the same here as on the figure.
    ///
    /// The last column is the address of the person's main entry in a volume's list of persons (row L194, the owner's answer
    /// 1022), which tells two people of one name apart for anyone who opens it. It took the place of the number the index
    /// gives a person until its people next change: when one volume is taken away, 15,132 of 18,029 people get another.
    ///
    /// - Parameters:
    ///   - title: The chart's title.
    ///   - rows: Each ranked person's rollup id, canonical name, chart axis label, and how many dated documents name them.
    ///   - entries: The address of each person's entry, by rollup id (`PersonAnalyticsExport.entryAddresses(of:people:structures:)`):
    ///     none for the chart's own Audio Graph, which reads the same table and not that column.
    /// - Returns: The table backing the ranking chart.
    public static func personRankingTable(
        title: String,
        rows: [(rollupId: Int, name: String, axisLabel: String, documents: Int)],
        entries: [Int: String] = [:]
    ) -> ChartInspectorData {
        let columns = [
            String(localized: "analytics.export.column.rank", defaultValue: "Rank"),
            String(localized: "analytics.export.column.person", defaultValue: "Person"),
            String(localized: "analytics.export.column.chartLabel", defaultValue: "Chart label"),
            String(localized: "analytics.export.column.mentions", defaultValue: "Dated documents that name the person"),
            personEntryColumn,
        ]
        let cells = rows.enumerated().map { index, row in
            ["\(index + 1)", row.name, row.axisLabel, "\(row.documents)", entries[row.rollupId] ?? ""]
        }
        return ChartInspectorData(id: "person.ranking", title: title, columns: columns, rowCells: cells)
    }

    /// The heading of the column that both tables of people end with.
    private static var personEntryColumn: String {
        String(localized: "analytics.export.column.personEntry", defaultValue: "Entry in a list of persons")
    }

    /// The mention-trajectory table — the one that genuinely lets a reader check the figure.
    ///
    /// A share's two sides are both carried, the dated documents that name the person and the period's
    /// dated documents in volumes whose editors tagged people, so the plotted share can be recomputed
    /// from the file rather than trusted: by decade too, since row L176.
    ///
    /// **A period with too few documents for a share keeps its row** (``PersonTagging/leastForAShare``), with both counts and
    /// an empty Plotted cell, as Corpus Analytics' table keeps a period with nothing to divide by. The graph has no point
    /// there, since the chart draws none.
    ///
    /// - Parameters:
    ///   - title: The chart's title.
    ///   - periodColumn: `Year` or `Decade`, matching the by-decade toggle.
    ///   - series: Each compared person with their periods (``PersonAnalyticsMath/periods(documents:datedTotals:range:byDecade:isShare:)``).
    ///   - entries: The address of each person's entry in a list of persons, by rollup id, as for ``personRankingTable(title:rows:entries:)``.
    ///   - isNormalized: Whether the chart plots shares rather than counts of documents.
    ///   - locale: The locale that writes a share's decimal on screen; the user's own unless a test passes one.
    /// - Returns: The table backing the trajectory chart. It states the numbers the chart plots
    ///   (`ChartInspectorData.audioGraph`, #1616): one series a person, under that person's name
    ///   when one person is charted as when several are.
    public static func personTrajectoryTable(
        title: String,
        periodColumn: String,
        series: [(rollupId: Int, name: String, points: [(period: Int, documents: Int, datedTotal: Int?, plotted: Double?)])],
        entries: [Int: String] = [:],
        isNormalized: Bool,
        locale: Locale = .autoupdatingCurrent
    ) -> ChartInspectorData {
        let columns = [
            String(localized: "analytics.export.column.person", defaultValue: "Person"),
            periodColumn,
            String(localized: "analytics.export.column.mentions", defaultValue: "Dated documents that name the person"),
            String(localized: "analytics.export.column.datedTotal", defaultValue: "Dated documents in volumes that tag people"),
            String(localized: "analytics.export.column.plotted", defaultValue: "Plotted value"),
            personEntryColumn,
        ]
        let graphSeries = series.map { person in
            ChartAudioGraph.Series(name: person.name, points: person.points.compactMap { point in
                // The Plotted cell as a number: a share in percent, or a count of documents. No point where it's empty.
                point.plotted.map {
                    AXChartPoint(
                        label: "\(point.period)",
                        x: Double(point.period),
                        y: isNormalized ? shareValue($0 * 100) : Double(Int($0)))
                }
            })
        }
        return ChartInspectorData(
            id: "person.trajectory", title: title, columns: columns, locale: locale,
            audioGraph: ChartAudioGraph(xLabel: columns[1], yLabel: columns[4], series: graphSeries,
                                        namesEverySeries: true)
        ) { locale in
            series.flatMap { person in
                person.points.map { point in
                    [
                        person.name,
                        "\(point.period)",
                        "\(point.documents)",
                        point.datedTotal.map(String.init) ?? "",
                        point.plotted.map { isNormalized ? formatShare($0 * 100, locale: locale) : "\(Int($0))" } ?? "",
                        entries[person.rollupId] ?? "",
                    ]
                }
            }
        }
    }

    /// The two-person relationship table: documents co-mentioning both people, per period.
    ///
    /// - Parameters:
    ///   - title: The chart's title.
    ///   - periodColumn: `Year` or `Decade`.
    ///   - personA: The first compared person's name.
    ///   - personB: The second compared person's name.
    ///   - points: Each period's co-mention document count.
    /// - Returns: The table backing the relationship chart.
    public static func personRelationshipTable(
        title: String,
        periodColumn: String,
        personA: String,
        personB: String,
        points: [(period: Int, coMentions: Int)]
    ) -> ChartInspectorData {
        let columns = [
            String(localized: "analytics.export.column.personA", defaultValue: "Person A"),
            String(localized: "analytics.export.column.personB", defaultValue: "Person B"),
            periodColumn,
            String(localized: "analytics.export.column.coMentions", defaultValue: "Documents mentioning both"),
        ]
        let cells = points.map { [personA, personB, "\($0.period)", "\($0.coMentions)"] }
        return ChartInspectorData(id: "person.relationship", title: title, columns: columns, rowCells: cells)
    }

    // MARK: - Cross-Reference Analytics

    /// The most-referenced-documents ranking table (in-degree).
    ///
    /// ## Its Audio Graph (#1617)
    /// The table states its graph: each bar's inbound count, under the name the chart's axis
    /// prints for it. An indexed document is named by its printed head, and heads repeat
    /// ("Memorandum of Conversation", "Editorial Note"), so the axis tells two such rows apart
    /// (`disambiguatedRankingLabels`, as `CrossReferenceRankingChart` calls it, with the same
    /// three values for each row). A categorical Audio Graph names each point by its category,
    /// and read from the Document column two documents of one title were one category. The
    /// Document column itself is not changed, in the table or in its CSV.
    ///
    /// - Parameters:
    ///   - title: The chart's title.
    ///   - rows: Each ranked document's volume, document id, display label, and inbound count.
    /// - Returns: The table backing the ranking chart.
    public static func crossRefRankingTable(
        title: String,
        rows: [(volumeId: String, documentId: String, label: String, inDegree: Int)]
    ) -> ChartInspectorData {
        let columns = [
            String(localized: "analytics.export.column.rank", defaultValue: "Rank"),
            String(localized: "analytics.export.column.document", defaultValue: "Document"),
            String(localized: "analytics.export.column.volumeId", defaultValue: "Volume id"),
            String(localized: "analytics.export.column.documentId", defaultValue: "Document id"),
            String(localized: "analytics.export.column.inDegree", defaultValue: "References received"),
        ]
        let cells = rows.enumerated().map { index, row in
            ["\(index + 1)", row.label, row.volumeId, row.documentId, "\(row.inDegree)"]
        }
        // A row's id as `InDegreeRow.id` spells it, which is the key the chart looks its label up by.
        let ids = rows.map { "\($0.volumeId)/\($0.documentId)" }
        let axisLabels = disambiguatedRankingLabels(
            zip(ids, rows).map { (id: $0, name: $1.label, shortSuffix: $1.documentId) })
        let graph = ChartAudioGraph(xLabel: columns[1], yLabel: columns[4], series: [
            .init(name: title, points: zip(ids, rows).map {
                AXChartPoint(label: axisLabels[$0] ?? $1.label, x: nil, y: Double($1.inDegree))
            }),
        ])
        return ChartInspectorData(id: "crossref.ranking", title: title, columns: columns, rowCells: cells,
                                  audioGraph: graph)
    }

    /// The citation-degree distribution table.
    ///
    /// - Parameters:
    ///   - title: The chart's title.
    ///   - rows: Each degree bucket's label, inbound document count, and optional outbound count.
    /// - Returns: The table backing the histogram.
    public static func crossRefDistributionTable(
        title: String,
        rows: [(bucket: String, inDegreeDocuments: Int, outDegreeDocuments: Int?)]
    ) -> ChartInspectorData {
        var columns = [
            String(localized: "analytics.export.column.degreeBucket", defaultValue: "References received"),
            String(localized: "analytics.export.column.docsInBucket", defaultValue: "Documents that receive this many"),
        ]
        let hasOut = rows.contains { $0.outDegreeDocuments != nil }
        if hasOut {
            columns.append(String(localized: "analytics.export.column.docsOutBucket", defaultValue: "Documents that make this many"))
        }
        let cells = rows.map { row -> [String] in
            var cells = [row.bucket, "\(row.inDegreeDocuments)"]
            if hasOut { cells.append(row.outDegreeDocuments.map(String.init) ?? "") }
            return cells
        }
        return ChartInspectorData(id: "crossref.distribution", title: title, columns: columns, rowCells: cells)
    }

    /// The volume heat matrix as edge rows — one row per ordered (citing, cited) volume pair.
    ///
    /// A long edge list rather than a wide grid: it stays readable as a table, and it is the shape a
    /// reader would load to reproduce the matrix. The on-screen matrix encodes a cell's value only as
    /// opacity plus a tooltip, so these counts are otherwise unreadable.
    ///
    /// - Parameters:
    ///   - title: The chart's title.
    ///   - rows: Each cell's citing/cited volume (id, resolved title) and reference count.
    ///   - includingZeroes: When `false`, pairs with no references are omitted.
    /// - Returns: The table backing the heat matrix.
    public static func crossRefMatrixTable(
        title: String,
        rows: [(sourceId: String, sourceTitle: String, targetId: String, targetTitle: String, count: Int)],
        includingZeroes: Bool = false
    ) -> ChartInspectorData {
        let columns = [
            String(localized: "analytics.export.column.citingVolume", defaultValue: "Citing volume"),
            String(localized: "analytics.export.column.citingVolumeId", defaultValue: "Citing volume id"),
            String(localized: "analytics.export.column.citedVolume", defaultValue: "Cited volume"),
            String(localized: "analytics.export.column.citedVolumeId", defaultValue: "Cited volume id"),
            String(localized: "analytics.export.column.references", defaultValue: "References"),
        ]
        let cells = rows
            .filter { includingZeroes || $0.count > 0 }
            .map { [$0.sourceTitle, $0.sourceId, $0.targetTitle, $0.targetId, "\($0.count)"] }
        return ChartInspectorData(id: "crossref.matrix", title: title, columns: columns, rowCells: cells)
    }

    /// The PageRank landmark table.
    ///
    /// The score is otherwise reachable only through the chart's `accessibilityValue`, so this is the
    /// only way to read the actual influence numbers.
    ///
    /// - Parameters:
    ///   - title: The chart's title.
    ///   - rows: Each landmark's volume, document id, display label, and PageRank score.
    ///   - locale: The locale that writes a score on screen; the user's own unless a test passes one.
    /// - Returns: The table backing the landmark chart.
    public static func crossRefLandmarkTable(
        title: String,
        rows: [(volumeId: String, documentId: String, label: String, score: Double)],
        locale: Locale = .autoupdatingCurrent
    ) -> ChartInspectorData {
        let columns = [
            String(localized: "analytics.export.column.rank", defaultValue: "Rank"),
            String(localized: "analytics.export.column.document", defaultValue: "Document"),
            String(localized: "analytics.export.column.volumeId", defaultValue: "Volume id"),
            String(localized: "analytics.export.column.documentId", defaultValue: "Document id"),
            String(localized: "analytics.export.column.pageRank", defaultValue: "PageRank influence score"),
        ]
        return ChartInspectorData(id: "crossref.landmarks", title: title, columns: columns, locale: locale) { locale in
            rows.enumerated().map { index, row in
                ["\(index + 1)", row.label, row.volumeId, row.documentId,
                 row.score.formatted(.number.precision(.significantDigits(1...6)).locale(locale))]
            }
        }
    }

    // MARK: - Word Cloud

    /// The word-cloud term table (D3 Phase 4).
    ///
    /// Replaces the cloud's old bare `term,count` file. Two additions earn their place: the **rank**
    /// makes the ordering explicit once a reader sorts the file, and the **share** column carries the
    /// denominator the visual silently encodes — a word's size is relative to the other words, and
    /// nothing in a PNG says how much of the scope's text it accounts for.
    ///
    /// - Parameters:
    ///   - title: The cloud's scope title.
    ///   - terms: The visible ranked terms — i.e. exactly what the cloud drew, hidden words already
    ///     removed (the omission is disclosed in the provenance, not silently absorbed here).
    ///   - totalTokens: Every non-stopword token counted in the scope, the share's denominator, or
    ///     `0` when it is unknown (the share column is then omitted rather than divided by zero).
    ///   - locale: The locale that writes a share on screen; the user's own unless a test passes one.
    /// - Returns: The table backing the cloud.
    public static func wordCloudTable(
        title: String,
        terms: [(term: String, count: Int)],
        totalTokens: Int,
        locale: Locale = .autoupdatingCurrent
    ) -> ChartInspectorData {
        var columns = [
            String(localized: "analytics.export.column.rank", defaultValue: "Rank"),
            String(localized: "analytics.export.column.term", defaultValue: "Term"),
            String(localized: "analytics.export.column.wordcloud.occurrences", defaultValue: "Occurrences"),
        ]
        if totalTokens > 0 {
            columns.append(String(localized: "analytics.export.column.shareOfTokens",
                                  defaultValue: "Share of counted words (%)"))
        }
        return ChartInspectorData(id: "wordcloud.terms", title: title, columns: columns, locale: locale) { locale in
            terms.enumerated().map { index, row -> [String] in
                var cell = ["\(index + 1)", row.term, "\(row.count)"]
                if totalTokens > 0 {
                    let share = Double(row.count) / Double(totalTokens) * 100
                    cell.append(share.formatted(.number.precision(.fractionLength(0...4)).locale(locale)))
                }
                return cell
            }
        }
    }

    /// The word cloud's KEYNESS reading as a table.
    ///
    /// A separate builder rather than a flag on ``wordCloudTable(title:terms:totalTokens:locale:)``, because
    /// every column differs. That table's "Occurrences" and "Share of counted words (%)" describe a
    /// frequency ranking; emitting a keyness ordering under those headers would produce a file that
    /// positively asserts the wrong method — and a CSV outlives the screen that explains it.
    ///
    /// Both raw counts travel with each row so a reader can recompute the statistic, and the effect
    /// size travels beside the significance because G² alone conflates effect with sample size.
    ///
    /// **A word the reference doesn't hold has an empty last cell** (row L172, the owner's answer 837). The reference
    /// keeps the words the series uses at least so many times, so such a word is used fewer times than that, which is
    /// not never: *Friedrichstrasse* occurs 64 times in `frus1961-63v14` and 73 in the series, and this column said 0,
    /// where the screen and a collection's export say it has no count. It takes the ranking itself, whose
    /// `isUnpriced(_:)` tells the two apart, so no caller can pass the 0 on.
    ///
    /// - Parameters:
    ///   - title: The cloud's scope title.
    ///   - ranking: The Distinctive ranking the cloud shows: each word with its two statistics and the two counts they
    ///     come from, and how rare a word the reference counts.
    ///   - locale: The locale that writes the statistics on screen; the user's own unless a test passes one.
    /// - Returns: The table backing the cloud's distinctive words.
    public static func wordCloudKeynessTable(
        title: String,
        ranking: KeynessCloud.Ranking,
        locale: Locale = .autoupdatingCurrent
    ) -> ChartInspectorData {
        let columns = [
            String(localized: "analytics.export.column.rank", defaultValue: "Rank"),
            String(localized: "analytics.export.column.term", defaultValue: "Term"),
            String(localized: "analytics.export.column.keyness",
                   defaultValue: "Keyness (log-likelihood G²)"),
            String(localized: "analytics.export.column.logRatio",
                   defaultValue: "Effect size (log₂ ratio)"),
            String(localized: "analytics.export.column.scopeOccurrences",
                   defaultValue: "Occurrences in scope"),
            String(localized: "analytics.export.column.corpusOccurrences",
                   defaultValue: "Occurrences in the series"),
        ]
        return ChartInspectorData(id: "wordcloud.keyness", title: title, columns: columns, locale: locale) { locale in
            ranking.scores.enumerated().map { index, row in
                [
                    "\(index + 1)", row.term,
                    row.logLikelihood.formatted(.number.precision(.fractionLength(0...3)).locale(locale)),
                    row.logRatio.formatted(.number.precision(.fractionLength(0...3)).locale(locale)),
                    "\(row.scopeCount)", ranking.isUnpriced(row) ? "" : "\(row.referenceCount)",
                ]
            }
        }
    }
}
