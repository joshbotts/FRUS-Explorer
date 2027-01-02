// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
import SwiftUI
@testable import FRUSExplorer

// MARK: - AXChartNumericParsingTests

/// Reading an inspector cell back to a number (#268).
///
/// The bridge from `ChartInspectorData` is the tempting shortcut and the dangerous one: those
/// cells are localised display strings, and a lenient parse yields a **wrong axis range** rather
/// than an error — which on an audio graph is inaudible. The tones simply describe a shape the
/// chart does not have.
///
/// Version history:
///   1.0 — Session 2026-08-10: #268 (I-1)
@Suite("AX chart numeric parsing (#268)")
struct AXChartNumericParsingTests {

    @Test("The three shapes the adapters emit all parse")
    func parsesRealCells() {
        #expect(AXChartDescriptorBuilder.numeric("42") == 42)
        #expect(AXChartDescriptorBuilder.numeric("1,204") == 1204)
        #expect(AXChartDescriptorBuilder.numeric("38%") == 38)
        #expect(AXChartDescriptorBuilder.numeric(" 7 ") == 7)
        #expect(AXChartDescriptorBuilder.numeric("12.5") == 12.5)
    }

    @Test("Anything with a letter is refused, not partially read")
    func refusesNonNumeric() {
        // A lenient parser pulls 1969 out of "frus1969-76v01" and puts a point on the graph that
        // the chart does not plot.
        for cell in ["frus1969-76v01", "n/a", "—", "", "  ", "12 volumes", "N"] {
            #expect(AXChartDescriptorBuilder.numeric(cell) == nil,
                    "\(cell) must be refused, got \(String(describing: AXChartDescriptorBuilder.numeric(cell)))")
        }
    }

    @Test("A table whose values do not parse yields no points at all")
    func tableRefusalIsWholesale() {
        // Partial parsing would drop rows silently, and an audio graph missing a third of its
        // points still sounds like a complete graph.
        let data = ChartInspectorData(
            id: "t", title: "T", columns: ["Year", "Count"],
            rowCells: [["1969", "12"], ["1970", "n/a"], ["1971", "8"]])
        #expect(AXChartDescriptorBuilder.points(from: data) == nil)
    }

    @Test("A clean table yields a point per row, with numeric x where the label is a year")
    func parsesAWholeTable() {
        let data = ChartInspectorData(
            id: "t", title: "T", columns: ["Year", "Count"],
            rowCells: [["1969", "12"], ["1970", "1,204"], ["1971", "8"]])
        let points = AXChartDescriptorBuilder.points(from: data)
        #expect(points?.count == 3)
        #expect(points?.map(\.y) == [12, 1204, 8])
        #expect(points?.map(\.x) == [1969, 1970, 1971], "a year label is a numeric x axis")
        #expect(points?.first?.label == "1969")
    }

    @Test("A categorical table has no numeric x")
    func categoricalLabels() {
        // Subseries and volume axes have no numeric x; forcing an index onto them would read as a
        // meaningless coordinate.
        let data = ChartInspectorData(
            id: "t", title: "T", columns: ["Subseries", "Documents"],
            rowCells: [["Truman", "120"], ["Eisenhower", "340"]])
        let points = AXChartDescriptorBuilder.points(from: data)
        #expect(points?.allSatisfy { $0.x == nil } == true)
        #expect(points?.map(\.label) == ["Truman", "Eisenhower"])
    }

    @Test("An empty or malformed table is refused")
    func emptyTable() {
        let empty = ChartInspectorData(id: "t", title: "T", columns: ["A", "B"], rowCells: [])
        #expect(AXChartDescriptorBuilder.points(from: empty) == nil)
        let oneColumn = ChartInspectorData(id: "t", title: "T", columns: ["A"],
                                           rowCells: [["1969"]])
        #expect(AXChartDescriptorBuilder.points(from: oneColumn) == nil,
                "a value column that does not exist must refuse, not crash")
    }
}

#if canImport(Accessibility)
import Accessibility

// MARK: - AXChartDescriptorShapeTests

/// The descriptor itself (#268).
///
/// Version history:
///   1.0 — Session 2026-08-10: #268 (I-1)
@Suite("AX chart descriptor (#268)")
@MainActor
struct AXChartDescriptorShapeTests {

    private func points(_ pairs: [(String, Double?, Double)]) -> [AXChartPoint] {
        pairs.map { AXChartPoint(label: $0.0, x: $0.1, y: $0.2) }
    }

    @Test("An empty series yields no descriptor")
    func emptyIsNil() {
        // A descriptor over 0...0 is one flat tone, which reads as data rather than as absence.
        #expect(AXChartDescriptorBuilder.descriptor(
            title: "T", xLabel: "Year", yLabel: "Count", points: []) == nil)
    }

    @Test("A constant series still gets a usable range")
    func constantSeriesIsWidened() throws {
        // lowerBound == upperBound makes the audio graph silent-flat and VoiceOver's own range
        // arithmetic divide by zero.
        let d = AXChartDescriptorBuilder.descriptor(
            title: "T", xLabel: "Year", yLabel: "Count",
            points: points([("1969", 1969, 5), ("1970", 1970, 5)]))
        let y = try #require(d?.yAxis as? AXNumericDataAxisDescriptor)
        #expect(y.range.lowerBound == 5)
        #expect(y.range.upperBound > 5, "a constant series must not have a zero-width range")
    }

    @Test("A numeric x axis is numeric; a categorical one is categorical")
    func axisKindFollowsTheData() {
        let numeric = AXChartDescriptorBuilder.descriptor(
            title: "T", xLabel: "Year", yLabel: "Count",
            points: points([("1969", 1969, 5), ("1970", 1970, 9)]))
        #expect(numeric?.xAxis is AXNumericDataAxisDescriptor)

        let categorical = AXChartDescriptorBuilder.descriptor(
            title: "T", xLabel: "Subseries", yLabel: "Documents",
            points: points([("Truman", nil, 120), ("Eisenhower", nil, 340)]))
        #expect(categorical?.xAxis is AXCategoricalDataAxisDescriptor)
    }

    @Test("Every plotted point reaches the series")
    func allPointsCarried() {
        let d = AXChartDescriptorBuilder.descriptor(
            title: "T", xLabel: "Year", yLabel: "Count",
            points: points([("1969", 1969, 5), ("1970", 1970, 9), ("1971", 1971, 2)]))
        #expect(d?.series.first?.dataPoints.count == 3,
                "a graph missing points still sounds complete — the failure is inaudible")
    }

    // MARK: - #268 adoption wave: column overrides, series splits, blank-skipping

    /// THE YEAR TRAP, pinned against the real corpus table. Under the default mapping the
    /// label column is the TERM and the value column is the PERIOD — and "1969" parses, so
    /// the descriptor would sonify years as values without a sound of complaint. This is why
    /// every corpus adoption states (labelColumn: 1, valueColumn: 5), and why this test
    /// drives the real builder rather than a hand-made fixture.
    @Test("The corpus table's default mapping mis-reads years as values; the override reads Plotted")
    func corpusTableNeedsColumnOverride() {
        let table = AnalyticsChartTables.corpusSeriesTable(
            id: "corpus.byYear", title: "Berlin \u{2014} by Year", periodColumn: "Year",
            seriesByTerm: [(term: "Berlin", points: [
                CorpusSeriesPoint(periodLabel: "1969", denominatorKey: 1969, count: 40),
                CorpusSeriesPoint(periodLabel: "1970", denominatorKey: 1970, count: 55),
            ])],
            totals: [1969: 400, 1970: 500], isNormalized: false)

        // The trap parses: default columns yield "points" whose y-values are YEARS.
        let trapped = AXChartDescriptorBuilder.points(from: table)
        #expect(trapped != nil, "if this starts refusing, the trap is gone and the doc comments should say so")
        #expect(trapped?.map(\.y) == [1969, 1970], "the mis-read shape: periods as values")

        // The stated mapping reads (Period, Plotted).
        let points = AXChartDescriptorBuilder.points(from: table, labelColumn: 1, valueColumn: 5)
        #expect(points?.map(\.label) == ["1969", "1970"])
        #expect(points?.map(\.y) == [40, 55])
    }

    /// The interleaved multi-series shape, against the real trajectory builder: fed whole it
    /// parses into one zig-zag; split by the person column it yields one series per person in
    /// first-appearance order.
    @Test("seriesSplit separates the trajectory table by person")
    func trajectoryTableSplitsByPerson() {
        let table = AnalyticsChartTables.personTrajectoryTable(
            title: "Mention Trajectories", periodColumn: "Year",
            series: [
                (rollupId: 1, name: "Acheson", points: [
                    (period: 1949, documents: 10, datedTotal: 100, plotted: 10),
                    (period: 1950, documents: 20, datedTotal: 120, plotted: 20)]),
                (rollupId: 2, name: "Dulles", points: [
                    (period: 1949, documents: 5, datedTotal: 100, plotted: 5)]),
            ], isNormalized: false)

        let split = AXChartDescriptorBuilder.seriesSplit(
            from: table, seriesColumn: 0, labelColumn: 1, valueColumn: 4)
        #expect(split?.map(\.name) == ["Acheson", "Dulles"], "first-appearance order")
        #expect(split?.first?.points.map(\.y) == [10, 20])
        #expect(split?.last?.points.map(\.y) == [5])

        // The zig-zag the split exists to prevent: fed whole, the table still parses.
        let whole = AXChartDescriptorBuilder.points(from: table, labelColumn: 1, valueColumn: 4)
        #expect(whole?.count == 3, "which is why splitBySeriesColumn is mandatory for this chart")
    }

    /// The distribution's optional outbound column: blank cells SKIP under
    /// `skippingBlankValues`, and still refuse without it — absence is optional, garbage is not.
    @Test("Blank optional cells skip when asked, refuse otherwise")
    func distributionBlankOutboundCells() {
        let table = AnalyticsChartTables.crossRefDistributionTable(
            title: "References per Document",
            rows: [(bucket: "1", inDegreeDocuments: 900, outDegreeDocuments: 700),
                   (bucket: "2\u{2013}5", inDegreeDocuments: 400, outDegreeDocuments: nil)])
        #expect(AXChartDescriptorBuilder.points(from: table, labelColumn: 0, valueColumn: 2) == nil,
                "a blank cell refuses by default")
        let out = AXChartDescriptorBuilder.points(from: table, labelColumn: 0, valueColumn: 2,
                                                  skippingBlankValues: true)
        #expect(out?.map(\.y) == [700], "the blank row is skipped, not zero-filled")
        let inbound = AXChartDescriptorBuilder.points(from: table, labelColumn: 0, valueColumn: 1)
        #expect(inbound?.map(\.y) == [900, 400])
    }

    /// The person ranking's stated columns, against the real builder — label is the
    /// disambiguated chart label, value the mention count; the default would read (Rank,
    /// Person) and sonify rank positions.
    @Test("The person ranking's stated columns read label and mentions")
    func personRankingColumns() {
        let table = AnalyticsChartTables.personRankingTable(
            title: "Most-Mentioned People",
            rows: [(rollupId: 7, name: "Kissinger, Henry", axisLabel: "Kissinger, Henry",
                    documents: 3200)])
        let points = AXChartDescriptorBuilder.points(from: table, labelColumn: 2, valueColumn: 3)
        #expect(points?.first?.label == "Kissinger, Henry")
        #expect(points?.first?.y == 3200)
    }

    /// The multi-series descriptor itself: one AXDataSeriesDescriptor per named series.
    @Test("The multi-series descriptor carries one series per name")
    @MainActor
    func multiSeriesDescriptorShape() {
        let a = [AXChartPoint(label: "1969", x: 1969, y: 1),
                 AXChartPoint(label: "1970", x: 1970, y: 2)]
        let b = [AXChartPoint(label: "1969", x: 1969, y: 3)]
        let d = AXChartDescriptorBuilder.descriptor(
            title: "Compare", xLabel: "Year", yLabel: "Documents",
            namedSeries: [("Berlin", a), ("Vietnam", b)])
        #expect(d?.series.count == 2)
        #expect(d?.series.map(\.name) == ["Berlin", "Vietnam"])
    }
}

// MARK: - SeriesAudioGraphTests

/// The About the Series charts' Audio Graphs, against the arrays the charts draw (#1587).
///
/// The shared card built each chart's descriptor from columns 0 and 1 of its "View as table" data,
/// and none of the four dashboards said otherwise. For six of the eleven tables column 1 is not the
/// plotted value: the Publication lag chart played each volume's publication year, and five charts
/// whose column 1 is a name were refused and got no descriptor. No test drove a Series adapter
/// through the descriptor builder, which is how the default went unchecked.
///
/// Each adapter now states the numbers its chart plots (`ChartInspectorData.audioGraph`). These
/// tests build every one of the eleven real tables and compare that statement with the property
/// the chart's mark reads, then with what the descriptor carries.
///
/// Version history:
///   1.0 — 2026-10-09: #1587 — initial implementation
@Suite("About the Series Audio Graphs (#1587)")
@MainActor
struct SeriesAudioGraphTests {

    // MARK: Fixtures

    /// Lag values no print year, coverage year or row index could be mistaken for, in an order
    /// that is not publication order.
    private static let lagPoints: [SeriesProductionData.LagPoint] = [
        .init(volumeId: "frus1969-76v01", subseries: "1969-76", coverageEndYear: 1972,
              printYear: 2003, lagYears: 31, coverageEra: .coldWar),
        .init(volumeId: "frus1861", subseries: "1861", coverageEndYear: 1861,
              printYear: 1861, lagYears: 0, coverageEra: .pre1900),
        .init(volumeId: "frus1945v05", subseries: "1945", coverageEndYear: 1945,
              printYear: 1967, lagYears: 22, coverageEra: .coldWar),
        .init(volumeId: "frus1945v02", subseries: "1945", coverageEndYear: 1945,
              printYear: 1967, lagYears: 23, coverageEra: .coldWar),
    ]

    private static func profile(_ id: String, _ president: String, _ party: PoliticalParty,
                                documents: Int, perYear: Double) -> AdministrationProfilesData.Profile {
        .init(id: id, number: 1, president: president, party: party, start: "1961-01-20", end: nil,
              pointDocCount: documents, rangeDocCount: 0, documentCount: documents, volumeCount: 3,
              termYears: 4, volumesPerAdministrationYear: perYear,
              coverageEarliest: nil, coverageLatest: nil)
    }

    private static let profiles = [
        profile("kennedy", "John F. Kennedy", .democratic, documents: 12_345, perYear: 8.66),
        profile("nixon", "Richard M. Nixon", .republican, documents: 20_001, perYear: 10.04),
    ]

    /// The y values of each series in `table`'s graph, by series name.
    private func plotted(_ table: ChartInspectorData) throws -> [(name: String, y: [Double])] {
        let graph = try #require(table.audioGraph, "\(table.id) states no graph: the card would read columns 0 and 1")
        return graph.series.map { ($0.name, $0.points.map(\.y)) }
    }

    /// The y values the descriptor carries for `table`, by series, through the call the card makes.
    private func described(_ table: ChartInspectorData) throws -> [[Double]] {
        let graph = try #require(table.audioGraph)
        let descriptor = try #require(AXChartDescriptorBuilder.descriptor(title: table.title, graph: graph),
                                      "\(table.id) builds no descriptor")
        // `__number`: the header marks `number` as refined for Swift and the overlay gives no reader.
        return descriptor.series.map { $0.dataPoints.compactMap { $0.yValue?.__number } }
    }

    // MARK: The lag chart: the wrong series

    @Test("Publication lag plays each volume's lag against its publication year, as a scatter")
    func lagPlaysTheLag() throws {
        let table = ChartInspectorAdapters.lagTable(Self.lagPoints)
        let graph = try #require(table.audioGraph)
        let points = try #require(graph.series.first).points

        // In publication order, ties by volume id; the table keeps the order it was given.
        #expect(points.map(\.label) == ["frus1861", "frus1945v02", "frus1945v05", "frus1969-76v01"])
        #expect(points.map(\.y) == [0, 23, 22, 31], "the lag, which is what the chart plots")
        #expect(points.map(\.x) == [1861, 1967, 1967, 2003], "against the publication year")
        #expect(table.rows.map { $0.cells[0] } == Self.lagPoints.map(\.volumeId))
        #expect(graph.xLabel == "Publication year")
        #expect(graph.yLabel == "Lag (years)")

        // Two volumes share 1967, so no line joins the points.
        let descriptor = try #require(AXChartDescriptorBuilder.descriptor(title: table.title, graph: graph))
        #expect(descriptor.series.count == 1)
        #expect(descriptor.series.first?.isContinuous == false)
        #expect(try described(table) == [[0, 23, 22, 31]])
        #expect(descriptor.yAxis?.title == "Lag (years)")
        #expect((descriptor.xAxis as? AXNumericDataAxisDescriptor)?.range == 1861...2003)

        // What the card's default columns read from this same table, and played until #1587:
        // the volume id as the label and the PUBLICATION YEAR as the value.
        let old = try #require(AXChartDescriptorBuilder.points(from: table))
        #expect(old.map(\.y) == [2003, 1861, 1967, 1967])
        #expect(old.map(\.label) == Self.lagPoints.map(\.volumeId))
    }

    // MARK: The five that had no descriptor

    @Test("Volumes published per year plays the count of each year, not its era's name")
    func perYearPlaysCounts() throws {
        let buckets: [SeriesProductionData.PrintYearCount] = [
            .init(printYear: 1899, pubEra: .pre1900, count: 2),
            .init(printYear: 1946, pubEra: .coldWar, count: 7),
            .init(printYear: 2014, pubEra: .contemporary, count: 11),
        ]
        let table = ChartInspectorAdapters.perYearTable(buckets)
        #expect(AXChartDescriptorBuilder.points(from: table) == nil, "the default columns refused this table")
        let series = try plotted(table)
        #expect(series.count == 1)
        #expect(series.first?.y == [2, 7, 11])
        #expect(table.audioGraph?.series.first?.points.map(\.x) == [1899, 1946, 2014])
        #expect(try described(table) == [[2, 7, 11]])
        #expect(table.audioGraph?.yLabel == "Volumes")
    }

    @Test("Regional emphasis over time plays one series per region, each its share by decade")
    func regionTrendSplitsByRegion() throws {
        let shares: [SeriesGeographyData.RegionDecadeShare] = [
            .init(decade: 1940, region: .europe, share: 0.5),
            .init(decade: 1940, region: .nearEast, share: 0.125),
            .init(decade: 1950, region: .europe, share: 0.423),
            .init(decade: 1950, region: .nearEast, share: 0.2),
        ]
        let table = ChartInspectorAdapters.regionTrendTable(shares)
        #expect(AXChartDescriptorBuilder.points(from: table) == nil, "the default columns refused this table")
        let series = try plotted(table)
        #expect(series.map { $0.name } == [GeographicRegion.europe.displayName, GeographicRegion.nearEast.displayName])
        // The share in percent, to the decimal the table prints.
        #expect(series.map { $0.y } == [[50, 42.3], [12.5, 20]])
        #expect(try described(table) == [[50, 42.3], [12.5, 20]])
        #expect(table.audioGraph?.series.allSatisfy { $0.points.map(\.x) == [1940, 1950] } == true)
        // Read flat, by the columns that do hold the decade and the share, the four rows are one
        // series that crosses both regions.
        #expect(AXChartDescriptorBuilder.points(from: table, labelColumn: 0, valueColumn: 2)?.count == 4)
    }

    @Test("The two administration charts play documents and volumes per year, not the party's name")
    func administrationChartsPlayTheirValues() throws {
        let documents = ChartInspectorAdapters.administrationDocumentsTable(Self.profiles)
        #expect(AXChartDescriptorBuilder.points(from: documents) == nil, "the default columns refused this table")
        #expect(try plotted(documents).first?.y == [12_345, 20_001])
        #expect(documents.audioGraph?.series.first?.points.map(\.label) == ["John F. Kennedy", "Richard M. Nixon"])
        #expect(try described(documents) == [[12_345, 20_001]])

        let perYear = ChartInspectorAdapters.administrationVolumesPerYearTable(Self.profiles)
        #expect(AXChartDescriptorBuilder.points(from: perYear) == nil, "the default columns refused this table")
        // To one decimal, the figure the table prints and the bar's VoiceOver value reads.
        #expect(try plotted(perYear).first?.y == [8.7, 10])
        #expect(try described(perYear) == [[8.7, 10]])
        #expect(perYear.audioGraph?.yLabel == "Volumes per Year in Office")
    }

    @Test("Archival provenance over time plays one series per category, zero where the band is at zero")
    func provenanceMixKeepsItsZeroRows() throws {
        // The chart's rows: every category in every decade (#1543). The Lot File has no notes
        // in the 1950s here.
        let shares: [SourceProvenanceData.CategoryDecadeShare] = [
            .init(decade: 1940, category: .centralDecimalFile, share: 0.75),
            .init(decade: 1940, category: .lotFile, share: 0.25),
            .init(decade: 1950, category: .centralDecimalFile, share: 1),
            .init(decade: 1950, category: .lotFile, share: 0),
            .init(decade: 1960, category: .centralDecimalFile, share: 0.4),
            .init(decade: 1960, category: .lotFile, share: 0.6),
        ]
        let table = ChartInspectorAdapters.provenanceMixTable(shares)
        #expect(AXChartDescriptorBuilder.points(from: table) == nil, "the default columns refused this table")
        // The table leaves the zero row out, as it always has.
        #expect(table.rows.count == 5)

        let series = try plotted(table)
        #expect(series.map { $0.name } == [SourceProvenanceCategory.centralDecimalFile.displayName,
                                       SourceProvenanceCategory.lotFile.displayName])
        #expect(series.map { $0.y } == [[75, 100, 40], [25, 0, 60]],
                "the lot file's series passes through zero in the 1950s, where its band closes")
        #expect(try described(table) == [[75, 100, 40], [25, 0, 60]])
        #expect(table.audioGraph?.series.allSatisfy { $0.points.map(\.x) == [1940, 1950, 1960] } == true)
    }

    // MARK: The five that were read correctly: nothing they played has changed

    @Test("The five tables the default columns read correctly state the same points")
    func theFiveUnchangedTables() throws {
        let tables: [ChartInspectorData] = [
            ChartInspectorAdapters.cumulativeTable([
                .init(printYear: 1861, cumulativeCount: 1), .init(printYear: 1862, cumulativeCount: 3),
                .init(printYear: 2026, cumulativeCount: 553)]),
            ChartInspectorAdapters.regionTotalsTable([
                .init(region: .europe, volumeCount: 212), .init(region: .eastAsiaPacific, volumeCount: 97)]),
            ChartInspectorAdapters.topCountriesTable(
                [.init(slug: "soviet-union", volumeCount: 68), .init(slug: "china", volumeCount: 41)],
                displayName: { $0 == "china" ? "China" : "Soviet Union" }),
            ChartInspectorAdapters.compositionTable([
                .init(category: .centralDecimalFile, noteCount: 135_668, share: 0.52),
                .init(category: .lotFile, noteCount: 40_112, share: 0.154)]),
            ChartInspectorAdapters.densityTable([
                .init(decade: 1940, totalNotes: 30_524, volumeCount: 64),
                .init(decade: 1950, totalNotes: 59_973, volumeCount: 120)]),
        ]
        #expect(tables.map(\.id) == ["sa1.cumulative", "sa2.regionTotals", "sa2.topCountries",
                                     "sa3.composition", "sa3.density"])
        for table in tables {
            let graph = try #require(table.audioGraph, "\(table.id) states no graph")
            let fromColumns = try #require(AXChartDescriptorBuilder.points(from: table),
                                           "\(table.id) was readable by column")
            #expect(graph.series.count == 1)
            #expect(graph.series.first?.points == fromColumns, "\(table.id) plays different points")
            #expect(graph.series.first?.name == table.title)
            #expect(graph.xLabel == table.columns[0])
            #expect(graph.yLabel == table.columns[1])
            #expect(graph.isContinuous == nil)
            #expect(try described(table) == [fromColumns.map(\.y)])
        }
    }

    // MARK: Every table states its graph

    @Test("All eleven About the Series tables state a graph, and the card reads it first")
    func everySeriesTableStatesAGraph() throws {
        let tables: [ChartInspectorData] = [
            ChartInspectorAdapters.lagTable(Self.lagPoints),
            ChartInspectorAdapters.perYearTable([.init(printYear: 1946, pubEra: .coldWar, count: 7)]),
            ChartInspectorAdapters.cumulativeTable([.init(printYear: 1861, cumulativeCount: 1)]),
            ChartInspectorAdapters.regionTrendTable([.init(decade: 1940, region: .europe, share: 0.5)]),
            ChartInspectorAdapters.regionTotalsTable([.init(region: .europe, volumeCount: 212)]),
            ChartInspectorAdapters.topCountriesTable([.init(slug: "china", volumeCount: 41)], displayName: { $0 }),
            ChartInspectorAdapters.administrationDocumentsTable(Self.profiles),
            ChartInspectorAdapters.administrationVolumesPerYearTable(Self.profiles),
            ChartInspectorAdapters.provenanceMixTable([.init(decade: 1940, category: .lotFile, share: 1)]),
            ChartInspectorAdapters.compositionTable([.init(category: .lotFile, noteCount: 9, share: 1)]),
            ChartInspectorAdapters.densityTable([.init(decade: 1940, totalNotes: 9, volumeCount: 1)]),
        ]
        #expect(Set(tables.map(\.id)).count == 11)
        for table in tables {
            let graph = try #require(table.audioGraph, "\(table.id) states no graph")
            #expect(AXChartDescriptorBuilder.descriptor(title: table.title, graph: graph) != nil,
                    "\(table.id) builds no descriptor")
            #expect(!graph.xLabel.isEmpty && !graph.yLabel.isEmpty)
        }
        // A table that states none is still read by column, as the archival cards' are.
        let plain = ChartInspectorData(id: "t", title: "T", columns: ["Year", "Count"], rowCells: [["1969", "12"]])
        #expect(plain.audioGraph == nil)

        // The card's modifier asks the table before it reads any column.
        let card = try String(contentsOf: URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/SeriesAnalytics/SeriesChartCard.swift"), encoding: .utf8)
        let asks = try #require(card.range(of: "if let graph = inspector.audioGraph {"))
        let columns = try #require(card.range(of: "let xLabel = inspector.columns.indices.contains(labelColumn)"))
        #expect(asks.lowerBound < columns.lowerBound)
        #expect(card.contains("return AXChartDescriptorBuilder.descriptor(title: title, graph: graph)"))
    }

    @Test("A scatter is not continuous; a series left to the rule is continuous when its x is numeric")
    func continuityFollowsTheGraph() throws {
        let numeric = [AXChartPoint(label: "1969", x: 1969, y: 1), AXChartPoint(label: "1970", x: 1970, y: 2)]
        let named = [AXChartPoint(label: "Europe", x: nil, y: 1)]
        func continuous(_ points: [AXChartPoint], _ flag: Bool?) -> Bool? {
            AXChartDescriptorBuilder.descriptor(
                title: "T", graph: ChartAudioGraph(xLabel: "x", yLabel: "y",
                                                   series: [.init(name: "T", points: points)],
                                                   isContinuous: flag))?.series.first?.isContinuous
        }
        #expect(continuous(numeric, nil) == true)
        #expect(continuous(named, nil) == false)
        #expect(continuous(numeric, false) == false)
        // Several series take the flag too.
        let two = ChartAudioGraph(xLabel: "x", yLabel: "y",
                                  series: [.init(name: "A", points: numeric), .init(name: "B", points: numeric)],
                                  isContinuous: false)
        let descriptor = try #require(AXChartDescriptorBuilder.descriptor(title: "T", graph: two))
        #expect(descriptor.series.map(\.isContinuous) == [false, false])
        #expect(descriptor.series.map { $0.name } == ["A", "B"])
    }
}

// MARK: - AnalyticsAudioGraphTests

/// The Corpus Analytics and mention-trajectory Audio Graphs where decimals take a comma (#1616).
///
/// Both charts' descriptors read the Plotted column of their table back to numbers. In % of
/// documents that column holds a share written for the reader's region, and the reader takes a
/// comma for a thousands separator: `12,4` read as 124 and `12` as 12, so the series was ten times
/// too large wherever a share had a decimal digit. Each table now states the numbers its chart
/// plots. These tests build the real tables for a comma-decimal locale, read them by column to
/// show what was played, and compare the stated graph with the shares; then they hold the graph to
/// the columns where the columns were right, so nothing else the charts played has changed.
///
/// Version history:
///   1.0 — 2026-10-11: #1616 — initial implementation
@Suite("Analytics Audio Graphs where decimals take a comma (#1616)")
@MainActor
struct AnalyticsAudioGraphTests {

    private static let german = Locale(identifier: "de_DE")
    private static let american = Locale(identifier: "en_US")

    /// The y values the descriptor carries for `table`, by series, through the call the modifier makes.
    private func described(_ table: ChartInspectorData) throws -> [[Double]] {
        let descriptor = try built(table)
        // `__number`: the header marks `number` as refined for Swift and the overlay gives no reader.
        return descriptor.series.map { $0.dataPoints.compactMap { $0.yValue?.__number } }
    }

    /// The descriptor the modifier builds for a table that states its graph.
    private func built(_ table: ChartInspectorData) throws -> AXChartDescriptor {
        let graph = try #require(table.audioGraph, "\(table.id) states no graph: its cells would be read back")
        return try #require(AXChartDescriptorBuilder.descriptor(title: table.title, graph: graph),
                            "\(table.id) builds no descriptor")
    }

    /// One term by year in % of documents: 12.4%, 12%, and 6.25%, which prints as 6.2.
    private static func berlinShares(locale: Locale, withAnUncountedYear: Bool = false) -> ChartInspectorData {
        var points = [
            CorpusSeriesPoint(periodLabel: "1969", denominatorKey: 1969, count: 31),
            CorpusSeriesPoint(periodLabel: "1970", denominatorKey: 1970, count: 60),
            CorpusSeriesPoint(periodLabel: "1971", denominatorKey: 1971, count: 1),
        ]
        if withAnUncountedYear {
            points.append(CorpusSeriesPoint(periodLabel: "1972", denominatorKey: 1972, count: 3))
        }
        return AnalyticsChartTables.corpusSeriesTable(
            id: "corpus.byYear", title: "\u{201C}Berlin\u{201D} \u{2014} By Year", periodColumn: "Year",
            seriesByTerm: [(term: "Berlin", points: points)],
            totals: [1969: 250, 1970: 500, 1971: 16], isNormalized: true, locale: locale)
    }

    // MARK: Corpus Analytics

    @Test("Where decimals take a comma, the corpus table prints 12,4 and the Audio Graph plays 12.4")
    func corpusSharesAreNotReadBackFromTheirCells() throws {
        let table = Self.berlinShares(locale: Self.german)

        // The premise, printed: the Plotted and Share cells take the region's comma.
        #expect(table.rows.map { $0.cells[5] } == ["12,4", "12", "6,2"])
        #expect(table.rows.map { $0.cells[4] } == ["12,4", "12", "6,2"])

        // What the descriptor played: the columns the ten chart sites name, read back. A share
        // with a decimal digit is ten times too large, and one without is right.
        let readBack = try #require(AXChartDescriptorBuilder.points(from: table, labelColumn: 1, valueColumn: 5))
        #expect(readBack.map(\.y) == [124, 12, 62])

        // What it plays now: the shares, to the decimal the table prints.
        let graph = try #require(table.audioGraph)
        #expect(graph.series.count == 1)
        #expect(graph.series.first?.points.map(\.y) == [12.4, 12, 6.2])
        #expect(graph.series.first?.points.map(\.x) == [1969, 1970, 1971])
        #expect(graph.series.first?.points.map(\.label) == ["1969", "1970", "1971"])
        #expect(graph.xLabel == "Year")
        #expect(graph.yLabel == table.columns[5])

        let descriptor = try built(table)
        #expect(try described(table) == [[12.4, 12, 6.2]])
        #expect(descriptor.yAxis?.range == 6.2...12.4, "the y axis ran to 124")
        #expect(descriptor.series.map { $0.name } == [table.title], "one term is the chart's one series")
        #expect(descriptor.xAxis is AXNumericDataAxisDescriptor)
    }

    @Test("A year with no denominator has a row and no point, where it used to refuse the whole graph")
    func aYearTheChartDoesNotPlotIsNotPlayed() throws {
        let table = Self.berlinShares(locale: Self.american, withAnUncountedYear: true)
        #expect(table.rows.count == 4)
        #expect(table.rows.last?.cells == ["Berlin", "1972", "3", "", "", ""])

        // The chart draws three marks (`AnalyticsView.normalizedValue` returns nil for 1972).
        let graph = try #require(table.audioGraph)
        #expect(graph.series.first?.points.map(\.label) == ["1969", "1970", "1971"])
        #expect(try described(table) == [[12.4, 12, 6.2]])
        // Read by column, the empty cell refused the table, so this chart had no Audio Graph.
        #expect(AXChartDescriptorBuilder.points(from: table, labelColumn: 1, valueColumn: 5) == nil)

        // With no denominator at all there is nothing to play, by either route.
        let none = AnalyticsChartTables.corpusSeriesTable(
            id: "corpus.byYear", title: "T", periodColumn: "Year",
            seriesByTerm: [(term: "Berlin", points: [
                CorpusSeriesPoint(periodLabel: "1969", denominatorKey: 1969, count: 31)])],
            totals: [:], isNormalized: true, locale: Self.american)
        let empty = try #require(none.audioGraph)
        #expect(empty.series.map(\.points) == [[]])
        #expect(AXChartDescriptorBuilder.descriptor(title: none.title, graph: empty) == nil)
    }

    @Test("Where decimals take a point, the graph is what the chart sites' columns read")
    func theCorpusGraphIsItsColumns() throws {
        let years = [CorpusSeriesPoint(periodLabel: "1969", denominatorKey: 1969, count: 31),
                     CorpusSeriesPoint(periodLabel: "1970", denominatorKey: 1970, count: 1_204)]
        let decades = [CorpusSeriesPoint(periodLabel: "1960s", denominatorKey: 1960, count: 31),
                       CorpusSeriesPoint(periodLabel: "1970s", denominatorKey: 1970, count: 60)]
        let subseries = [CorpusSeriesPoint(periodLabel: "1969\u{2013}76", denominatorKey: nil, count: 9),
                         CorpusSeriesPoint(periodLabel: "Kennedy", denominatorKey: nil, count: 4)]
        var compared = 0
        for (points, totals, isNormalized) in [
            (years, [1969: 250, 1970: 9_000], false), (years, [1969: 250, 1970: 9_000], true),
            (decades, [1960: 250, 1970: 500], false), (decades, [1960: 250, 1970: 500], true),
            (subseries, [:], false),
        ] as [([CorpusSeriesPoint], [Int: Int], Bool)] {
            let table = AnalyticsChartTables.corpusSeriesTable(
                id: "corpus", title: "T", periodColumn: "Period",
                seriesByTerm: [(term: "Berlin", points: points)],
                totals: totals, isNormalized: isNormalized, locale: Self.american)
            let fromColumns = try #require(
                AXChartDescriptorBuilder.points(from: table, labelColumn: 1, valueColumn: 5))
            #expect(table.audioGraph?.series.map(\.points) == [fromColumns],
                    "normalized \(isNormalized), \(points.map(\.periodLabel))")
            #expect(table.audioGraph?.xLabel == table.columns[1])
            #expect(table.audioGraph?.yLabel == table.columns[5])
            compared += 1
        }
        #expect(compared == 5)

        // A year is a numeric x; a decade's label and a subseries' name are categories, as before.
        let byDecade = AnalyticsChartTables.corpusSeriesTable(
            id: "corpus", title: "T", periodColumn: "Decade",
            seriesByTerm: [(term: "Berlin", points: decades)],
            totals: [:], isNormalized: false, locale: Self.american)
        #expect(byDecade.audioGraph?.series.first?.points.map(\.x) == [nil, nil])
        #expect(try built(byDecade).xAxis is AXCategoricalDataAxisDescriptor)

        // A comparison: one series a term, in chip order, as the split by the Term column gave.
        let comparison = AnalyticsChartTables.corpusSeriesTable(
            id: "corpus", title: "T", periodColumn: "Year",
            seriesByTerm: [(term: "Berlin", points: years), (term: "Saigon", points: [years[0]])],
            totals: [1969: 250, 1970: 9_000], isNormalized: true, locale: Self.american)
        let split = try #require(AXChartDescriptorBuilder.seriesSplit(
            from: comparison, seriesColumn: 0, labelColumn: 1, valueColumn: 5))
        #expect(split.map(\.name) == ["Berlin", "Saigon"])
        #expect(comparison.audioGraph?.series.map(\.name) == split.map(\.name))
        #expect(comparison.audioGraph?.series.map(\.points) == split.map(\.points))
        #expect(try built(comparison).series.map { $0.name } == ["Berlin", "Saigon"])
    }

    @Test("The number the graph plays for a share is the number its cell prints, ties included")
    func shareValueIsTheCellsNumber() {
        // Every share a count of 0...n documents in n gives, n up to 400.
        var shares = 0, withADecimal = 0, ties = 0
        for total in 1...400 {
            for count in 0...total {
                let share = Double(count) / Double(total) * 100
                let cell = AnalyticsChartTables.formatShare(share, locale: Self.american)
                let value = AnalyticsChartTables.shareValue(share)
                shares += 1
                if cell.contains(".") { withADecimal += 1 }
                // A tie is where rounding half away from zero would differ: 6.25 prints 6.2. Under 1% a share keeps two
                // figures (row L176), which one decimal is no measure of.
                if share >= 1, (share * 10).rounded() / 10 != value { ties += 1 }
                guard AXChartDescriptorBuilder.numeric(cell) == value else {
                    Issue.record("\(count)/\(total): the cell prints \(cell) and the graph plays \(value)")
                    return
                }
                // The comma region prints the same digits.
                guard AnalyticsChartTables.formatShare(share, locale: Self.german)
                        == cell.replacingOccurrences(of: ".", with: ",") else {
                    Issue.record("\(count)/\(total): de_DE prints another number than \(cell)")
                    return
                }
            }
        }
        #expect(shares == 80_600)
        #expect(withADecimal > 60_000, "only \(withADecimal) shares had a decimal digit")
        #expect(ties > 0, "no tie was met, so the rounding rule went untested")
        #expect(AnalyticsChartTables.shareValue(6.25) == 6.2)
        #expect(AnalyticsChartTables.shareValue(6.35) == 6.4)
        #expect(AnalyticsChartTables.formatShare(6.25, locale: Self.american) == "6.2")
    }

    /// Row L176, the owner's answer 866. Each share was cut to one decimal, on both screens.
    @Test("Corpus and Person Analytics write their axes' shares in full, and VoiceOver reads a share as the table prints it")
    func axesWriteTheirSharesInFull() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let corpus = try String(contentsOf: root.appending(path: "FRUSExplorer/Analytics/AnalyticsView.swift"), encoding: .utf8)
        let people = try String(contentsOf: root.appending(path: "FRUSExplorer/Analytics/PersonAnalyticsView.swift"), encoding: .utf8)
        #expect(corpus.contains("Text(verbatim: \"\\(AnalyticsChartTables.axisShare(percent))%\")"))
        #expect(corpus.contains("AnalyticsChartTables.formatShare(plotted))"))
        #expect(people.contains("Text(verbatim: \"\\(AnalyticsChartTables.axisShare(share * 100))%\")"))
        for page in [corpus, people] { #expect(!page.contains(".fractionLength(0...1)")) }
    }

    // MARK: Person Analytics

    private typealias Person = (rollupId: Int, name: String,
                                points: [(period: Int, documents: Int, datedTotal: Int?, plotted: Double?)])

    /// Acheson at 12.4% and 12%, Dulles at 6.25%: shares as the trajectory holds them, fractions.
    private static let shares: [Person] = [
        (rollupId: 1, name: "Acheson", points: [
            (period: 1949, documents: 31, datedTotal: 250, plotted: 0.124),
            (period: 1950, documents: 60, datedTotal: 500, plotted: 0.12)]),
        (rollupId: 2, name: "Dulles", points: [
            (period: 1949, documents: 1, datedTotal: 16, plotted: 0.0625)]),
    ]

    @Test("Where decimals take a comma, the trajectory table prints 12,4 and the Audio Graph plays 12.4")
    func trajectorySharesAreNotReadBackFromTheirCells() throws {
        let table = AnalyticsChartTables.personTrajectoryTable(
            title: "Mention Trajectories", periodColumn: "Year", series: Self.shares,
            isNormalized: true, locale: Self.german)
        #expect(table.rows.map { $0.cells[4] } == ["12,4", "12", "6,2"])

        // What the descriptor played: the split the chart's site names, read back.
        let readBack = try #require(AXChartDescriptorBuilder.seriesSplit(
            from: table, seriesColumn: 0, labelColumn: 1, valueColumn: 4))
        #expect(readBack.map { $0.points.map(\.y) } == [[124, 12], [62]])

        let graph = try #require(table.audioGraph)
        #expect(graph.series.map(\.name) == ["Acheson", "Dulles"])
        #expect(graph.series.map { $0.points.map(\.y) } == [[12.4, 12], [6.2]])
        #expect(graph.series.map { $0.points.map(\.x) } == [[1949, 1950], [1949]])
        #expect(graph.xLabel == "Year")
        #expect(graph.yLabel == table.columns[4])
        #expect(try described(table) == [[12.4, 12], [6.2]])
        #expect(try built(table).series.map { $0.name } == ["Acheson", "Dulles"])
    }

    @Test("In counts of documents, and where decimals take a point, the trajectory graph is its columns")
    func theTrajectoryGraphIsItsColumns() throws {
        let counts: [Person] = [
            (rollupId: 1, name: "Acheson", points: [
                (period: 1949, documents: 10, datedTotal: 100, plotted: 10),
                (period: 1950, documents: 1_204, datedTotal: 9_000, plotted: 1_204)]),
            (rollupId: 2, name: "Dulles", points: [
                (period: 1949, documents: 5, datedTotal: 100, plotted: 5)]),
        ]
        var compared = 0
        for (series, isNormalized) in [(counts, false), (Self.shares, true)] {
            let table = AnalyticsChartTables.personTrajectoryTable(
                title: "Mention Trajectories", periodColumn: "Year", series: series,
                isNormalized: isNormalized, locale: Self.american)
            let split = try #require(AXChartDescriptorBuilder.seriesSplit(
                from: table, seriesColumn: 0, labelColumn: 1, valueColumn: 4))
            #expect(table.audioGraph?.series.map(\.name) == split.map(\.name))
            #expect(table.audioGraph?.series.map(\.points) == split.map(\.points), "normalized \(isNormalized)")
            compared += 1
        }
        #expect(compared == 2)
    }

    /// Row L206, the owner's answer 960: a year with too few documents for a share keeps its row, with an empty Plotted
    /// cell. The graph has no point there. Read back by its columns, the whole table would be refused.
    @Test("A year with no share has a row and no tone, and leaves the other years theirs")
    func aYearWithNoShareHasNoTone() throws {
        let people: [Person] = [
            (rollupId: 185, name: "Lansing", points: [
                (period: 1919, documents: 153, datedTotal: 1_013, plotted: 153.0 / 1_013),
                (period: 1920, documents: 3, datedTotal: 7, plotted: nil)]),
            (rollupId: 9, name: "Polk", points: [(period: 1920, documents: 1, datedTotal: 7, plotted: nil)]),
        ]
        let table = AnalyticsChartTables.personTrajectoryTable(
            title: "Mention Trajectories", periodColumn: "Year", series: people, isNormalized: true, locale: Self.american)
        #expect(table.rows.map { $0.cells[4] } == ["15.1", "", ""])
        #expect(AXChartDescriptorBuilder.seriesSplit(from: table, seriesColumn: 0, labelColumn: 1, valueColumn: 4) == nil)
        #expect(table.audioGraph?.series.map { $0.points.count } == [1, 0])
        #expect(try built(table).series.map { $0.name } == ["Lansing"], "someone with no share to play has no series")
        #expect(try described(table) == [[15.1]])
    }

    @Test("One person charted is spoken as that person, not as the chart")
    func aLoneTrajectoryKeepsItsPersonsName() throws {
        let table = AnalyticsChartTables.personTrajectoryTable(
            title: "Mention Trajectories", periodColumn: "Year", series: [Self.shares[0]],
            isNormalized: true, locale: Self.american)
        let graph = try #require(table.audioGraph)
        #expect(graph.namesEverySeries)
        #expect(graph.series.count == 1)
        #expect(try built(table).series.map { $0.name } == ["Acheson"],
                "the split by the person column named a lone series for its person")

        // The flag is what keeps the name: the same graph without it takes the chart's title, as
        // a corpus chart of one term does.
        var untitled = graph
        untitled.namesEverySeries = false
        let titled = try #require(AXChartDescriptorBuilder.descriptor(title: table.title, graph: untitled))
        #expect(titled.series.map { $0.name } == ["Mention Trajectories"])
        #expect(Self.berlinShares(locale: Self.american).audioGraph?.namesEverySeries == false)
    }

    @Test("Two people who share a name are two series, where the split by name made them one")
    func twoPeopleOfOneNameAreTwoSeries() throws {
        let namesakes: [Person] = [
            (rollupId: 7, name: "Smith, John", points: [
                (period: 1949, documents: 3, datedTotal: 100, plotted: 3),
                (period: 1950, documents: 4, datedTotal: 100, plotted: 4)]),
            (rollupId: 9, name: "Smith, John", points: [
                (period: 1949, documents: 8, datedTotal: 100, plotted: 8)]),
        ]
        let table = AnalyticsChartTables.personTrajectoryTable(
            title: "Mention Trajectories", periodColumn: "Year", series: namesakes,
            isNormalized: false, locale: Self.american)
        let split = try #require(AXChartDescriptorBuilder.seriesSplit(
            from: table, seriesColumn: 0, labelColumn: 1, valueColumn: 4))
        #expect(split.map { $0.points.map(\.y) } == [[3, 4, 8]], "one series that ran 1949, 1950, 1949")
        #expect(try described(table) == [[3, 4], [8]])
    }

    // MARK: The views hand the modifier these tables

    @Test("Corpus Analytics and Person Analytics build the tables their Audio Graphs are given through these builders")
    func theViewsBuildTheirTablesHere() throws {
        typealias Scan = NaturalLanguageReadinessScanTests
        func squeezed(_ text: some StringProtocol) -> String {
            String(text.unicodeScalars.filter { !CharacterSet.whitespacesAndNewlines.contains($0) }
                .map(Character.init))
        }
        func code(_ path: String) throws -> String {
            Scan.code(try String(contentsOf: Scan.repoRoot.appending(path: path), encoding: .utf8))
        }
        /// The body of `declaration` in `text`, whitespace removed, or `nil` when it is not there.
        func body(of declaration: String, in text: String) -> String? {
            guard let found = text.range(of: declaration),
                  let braces = Scan.braceBody(in: text, after: found.upperBound) else { return nil }
            return squeezed(text[braces])
        }

        // Corpus Analytics: every chart site is given `exportTable`, which is the series table.
        let corpus = try code("FRUSExplorer/Analytics/AnalyticsView.swift")
        let sites = squeezed(corpus).components(separatedBy: ".axChartDescriptor(").dropFirst()
        #expect(sites.count == 10)
        #expect(sites.allSatisfy { $0.hasPrefix("inspector:exportTable,title:exportFigureTitle,") },
                "a Corpus Analytics chart reads another table")
        let exportTable = try #require(body(of: "private var exportTable: ChartInspectorData?", in: corpus))
        #expect(exportTable.contains("returnAnalyticsChartTables.corpusSeriesTable("))

        // Person Analytics: the trajectory chart is given the trajectory table.
        let person = try code("FRUSExplorer/Analytics/PersonAnalyticsView.swift")
        let chart = try #require(body(of: "private var trajectoryChart: some View", in: person))
        #expect(chart.contains(".axChartDescriptor(inspector:trajectoryInspectorTable("))
        let table = try #require(body(of: "private func trajectoryInspectorTable(", in: person))
        #expect(table.contains("AnalyticsChartTables.personTrajectoryTable("))
    }
}

// MARK: - CategoricalAudioGraphPointTests

/// A point on a categorical x axis carries its category's name, as the framework asks (#1617).
///
/// `AXAudiograph.h` says a data point's x value "should be a Double for a numeric x-axis or a
/// String for a categorical x-axis", and of the value itself that "only the `category` property
/// will be used for data points in a categorical axis". Both builders declared a categorical axis
/// from the points' labels and then gave each point a number, its position in the list. So the
/// one property the framework reads on that axis was empty for every bar of every ranking chart:
/// people, archival units, regions, countries, provenance categories and administrations.
///
/// Nothing here was heard. A simulator plays no Audio Graph, so these tests hold each point to
/// the header's contract, which is what can be checked without a device: on a categorical axis a
/// point's x is a category, that category is the point's own label, and the axis lists it.
///
/// ## One label is one category
/// A name for an x value means that two points of one series under one label are one category,
/// where their positions in the list were two. The header asks the axis for "every possible
/// category value", so the axis lists a label once. That is right for a stacked chart read as one
/// series, and wrong for a chart whose rows are separate bars. Two charts drew separate bars
/// under one label: both administration charts (Grover Cleveland's two terms) and Most-Referenced
/// Documents (two documents of one title). Each now gives its graph the names its own axis tells
/// the bars apart by, and `twoTermsOfOnePresident`, `theShippedAdministrations` and
/// `sameTitledDocuments` hold them to it.
///
/// Version history:
///   1.0 — 2026-10-12: #1617 — initial implementation
@Suite("A categorical Audio Graph gives each point its category's name (#1617)")
@MainActor
struct CategoricalAudioGraphPointTests {

    /// One point as the framework holds it: the category of its x value, and its label.
    /// `__category`: the header marks it as refined for Swift and the overlay gives no reader. A
    /// value made from a number has no category, which reads as "".
    private struct Held: Equatable {
        let category: String
        let label: String?
    }

    private func held(_ descriptor: AXChartDescriptor) -> [[Held]] {
        descriptor.series.map { series in
            series.dataPoints.map { Held(category: $0.xValue.__category, label: $0.label) }
        }
    }

    /// The number of each point's x value, by series, for a numeric axis.
    private func numbers(_ descriptor: AXChartDescriptor) -> [[Double]] {
        descriptor.series.map { $0.dataPoints.map { $0.xValue.__number } }
    }

    private func categories(_ descriptor: AXChartDescriptor) throws -> [String] {
        try #require(descriptor.xAxis as? AXCategoricalDataAxisDescriptor,
                     "the x axis is not categorical").categoryOrder
    }

    @Test("A single series over named categories gives each point its category")
    func singleSeries() throws {
        let points = [AXChartPoint(label: "Truman", x: nil, y: 120),
                      AXChartPoint(label: "Eisenhower", x: nil, y: 340),
                      AXChartPoint(label: "Kennedy", x: nil, y: 90)]
        let descriptor = try #require(AXChartDescriptorBuilder.descriptor(
            title: "Documents", xLabel: "Administration", yLabel: "Documents", points: points))
        #expect(try categories(descriptor) == ["Truman", "Eisenhower", "Kennedy"])
        // The unfixed builder gave these three the numbers 0, 1 and 2 and no category.
        #expect(held(descriptor) == [[Held(category: "Truman", label: "Truman"),
                                      Held(category: "Eisenhower", label: "Eisenhower"),
                                      Held(category: "Kennedy", label: "Kennedy")]])
    }

    @Test("Points of one series under one label share its category, and the axis lists it once")
    func oneLabelIsOneCategory() throws {
        // An era of a stacked chart read as one series, where each kind of file is a point: the
        // table behind "Citation forms across your volumes". The unfixed builder listed the era
        // once for every point and gave the points the numbers 0 to 3, and `firstIndex(of:)`
        // gave two equal points one number.
        let twin = AXChartPoint(label: "1861–1899", x: nil, y: 12)
        let descriptor = try #require(AXChartDescriptorBuilder.descriptor(
            title: "T", xLabel: "Era", yLabel: "Documents",
            points: [twin, AXChartPoint(label: "1900–1944", x: nil, y: 7), twin,
                     AXChartPoint(label: "1861–1899", x: nil, y: 3)]))
        #expect(try categories(descriptor) == ["1861–1899", "1900–1944"])
        #expect(held(descriptor).first?.map(\.category)
                == ["1861–1899", "1900–1944", "1861–1899", "1861–1899"])
    }

    // MARK: Charts whose rows are separate bars

    private func administration(_ id: String, _ president: String, start: String,
                                documents: Int) -> AdministrationProfilesData.Profile {
        .init(id: id, number: 22, president: president, party: .democratic, start: start, end: nil,
              pointDocCount: documents, rangeDocCount: 0, documentCount: documents, volumeCount: 4,
              termYears: 4, volumesPerAdministrationYear: 1, coverageEarliest: nil, coverageLatest: nil)
    }

    @Test("Two administrations of one president are two bars under two names")
    func twoTermsOfOnePresident() throws {
        // Grover Cleveland's two terms were not consecutive, so the series has two
        // administrations under one name. The chart's axis prints "Cleveland 1885" and
        // "Cleveland 1893"; under the president's name alone the two bars were one category.
        let profiles = [administration("cleveland-1", "Grover Cleveland", start: "1885-03-04", documents: 3_251),
                        administration("harrison", "Benjamin Harrison", start: "1889-03-04", documents: 2_900),
                        administration("cleveland-2", "Grover Cleveland", start: "1893-03-04", documents: 4_809)]
        let names = ["Grover Cleveland 1885", "Benjamin Harrison", "Grover Cleveland 1893"]
        #expect(ChartInspectorAdapters.administrationGraphLabels(profiles) == names)
        // One of the two terms alone needs no year.
        #expect(ChartInspectorAdapters.administrationGraphLabels(Array(profiles.prefix(2)))
                == ["Grover Cleveland", "Benjamin Harrison"])
        for table in [ChartInspectorAdapters.administrationDocumentsTable(profiles),
                      ChartInspectorAdapters.administrationVolumesPerYearTable(profiles)] {
            let graph = try #require(table.audioGraph, "\(table.id) states no graph")
            let descriptor = try #require(AXChartDescriptorBuilder.descriptor(title: table.title, graph: graph))
            #expect(try categories(descriptor) == names, "\(table.id)")
            #expect(held(descriptor).first?.map(\.category) == names, "\(table.id)")
            // The table a reader opens still prints the name as it did.
            #expect(table.rows.map { $0.cells[0] } == ["Grover Cleveland", "Benjamin Harrison", "Grover Cleveland"])
        }
    }

    @Test("In the shipped index every administration's bar has a category of its own")
    func theShippedAdministrations() throws {
        let url = try #require(Bundle.main.url(forResource: "administration-profiles-index", withExtension: "json"),
                               "administration-profiles-index.json is not bundled")
        let index = try JSONDecoder().decode(AdministrationProfilesIndex.self, from: Data(contentsOf: url))
        var tables = 0
        for includesNotes in [false, true] {
            let profiles = AdministrationProfilesData(index: index, includeEditorialNotes: includesNotes).profiles
            // What makes this a test: the shipped index does hold one president twice.
            let twice = Dictionary(grouping: profiles, by: \.president).filter { $0.value.count > 1 }.keys.sorted()
            #expect(twice == ["Grover Cleveland"], "presidents with two populated administrations: \(twice)")
            // The second chart leaves out an administration with no term length, as the dashboard does.
            for table in [ChartInspectorAdapters.administrationDocumentsTable(profiles),
                          ChartInspectorAdapters.administrationVolumesPerYearTable(profiles.filter { $0.termYears > 0 })] {
                let graph = try #require(table.audioGraph, "\(table.id) states no graph")
                let descriptor = try #require(AXChartDescriptorBuilder.descriptor(title: table.title, graph: graph))
                let bars = held(descriptor).joined().map(\.category)
                #expect(bars.count == table.rows.count, "\(table.id): \(bars.count) points for \(table.rows.count) rows")
                #expect(Set(bars).count == bars.count, "\(table.id): two bars share a category in \(bars)")
                #expect(try categories(descriptor) == bars, "\(table.id): the axis does not list each bar once")
                #expect(bars.filter { $0.hasPrefix("Grover Cleveland") } == ["Grover Cleveland 1885", "Grover Cleveland 1893"],
                        "\(table.id): \(bars)")
                tables += 1
            }
        }
        #expect(tables == 4)
    }

    @Test("Two ranked documents of one title are two bars, named as the chart's axis names them")
    func sameTitledDocuments() throws {
        // An indexed document is named by its printed head, and heads repeat. The third and
        // fourth rows also share a document id, which the axis settles with the row's own id.
        let ranking = [
            InDegreeRow(volumeId: "frus1969-76v17", documentId: "d12", inDegree: 31,
                        label: "Memorandum of Conversation", place: "", isIndexed: true),
            InDegreeRow(volumeId: "frus1969-76v17", documentId: "d40", inDegree: 22,
                        label: "Memorandum of Conversation", place: "", isIndexed: true),
            InDegreeRow(volumeId: "frus1961-63v05", documentId: "d7", inDegree: 19,
                        label: "Editorial Note", place: "", isIndexed: true),
            InDegreeRow(volumeId: "frus1961-63v06", documentId: "d7", inDegree: 14,
                        label: "Editorial Note", place: "", isIndexed: true),
            InDegreeRow(volumeId: "frus1964-68v14", documentId: "d3", inDegree: 9,
                        label: "Paper Prepared in the Department of State", place: "", isIndexed: true),
        ]
        // The table as the view builds it, and the names as the chart's body makes them.
        let table = AnalyticsChartTables.crossRefRankingTable(
            title: "Most-Referenced Documents",
            rows: ranking.map { (volumeId: $0.volumeId, documentId: $0.documentId, label: $0.label, inDegree: $0.inDegree) })
        let axis = disambiguatedRankingLabels(ranking.map { (id: $0.id, name: $0.label, shortSuffix: $0.documentId) })
        let names = ranking.map { axis[$0.id] ?? "" }
        #expect(names == ["Memorandum of Conversation · d12", "Memorandum of Conversation · d40",
                          "Editorial Note · frus1961-63v05/d7", "Editorial Note · frus1961-63v06/d7",
                          "Paper Prepared in the Department of State"])

        let graph = try #require(table.audioGraph, "the ranking table states no graph: its Document column would be read")
        let descriptor = try #require(AXChartDescriptorBuilder.descriptor(title: table.title, graph: graph))
        #expect(try categories(descriptor) == names)
        #expect(held(descriptor).first?.map(\.category) == names)
        #expect(graph.series.first?.points.map(\.y) == [31, 22, 19, 14, 9])
        #expect(graph.xLabel == table.columns[1] && graph.yLabel == table.columns[4])
        // Read by the columns the chart names, the five bars were three categories.
        let byColumn = try #require(AXChartDescriptorBuilder.points(from: table, labelColumn: 1, valueColumn: 4))
        #expect(Set(byColumn.map(\.label)).count == 3)
        #expect(byColumn.map(\.y) == graph.series.first?.points.map(\.y))
    }

    @Test("A ranking with no row states a graph that builds no descriptor")
    func anEmptyRanking() throws {
        let table = AnalyticsChartTables.crossRefRankingTable(title: "Most-Referenced Documents", rows: [])
        let graph = try #require(table.audioGraph)
        #expect(AXChartDescriptorBuilder.descriptor(title: table.title, graph: graph) == nil)
    }

    @Test("Several series over shared categories give each point its category, and the axis lists each once")
    func namedSeries() throws {
        let inbound = [AXChartPoint(label: "1969–76", x: nil, y: 40), AXChartPoint(label: "1977–80", x: nil, y: 12)]
        let outbound = [AXChartPoint(label: "1977–80", x: nil, y: 3), AXChartPoint(label: "1981–88", x: nil, y: 9)]
        let descriptor = try #require(AXChartDescriptorBuilder.descriptor(
            title: "References", xLabel: "Subseries", yLabel: "References",
            namedSeries: [("Inbound", inbound), ("Outbound", outbound)]))
        #expect(try categories(descriptor) == ["1969–76", "1977–80", "1981–88"])
        #expect(held(descriptor).map { $0.map(\.category) } == [["1969–76", "1977–80"], ["1977–80", "1981–88"]])
        // The unfixed builder numbered each series from zero, so "1977–80" was 1 in one series
        // and 0 in the other.
        #expect(held(descriptor).joined().allSatisfy { $0.category == $0.label })
    }

    @Test("When one label is not a number the axis is categorical, and a point whose label is a number is a category too")
    func mixedLabels() throws {
        // "1950" reads as a number and "Undated" does not: the axis is categorical, and the
        // unfixed builder still gave the first two points the numbers 1940 and 1950.
        let points = [AXChartPoint(label: "1940", x: 1940, y: 5),
                      AXChartPoint(label: "1950", x: 1950, y: 9),
                      AXChartPoint(label: "Undated", x: nil, y: 2)]
        let single = try #require(AXChartDescriptorBuilder.descriptor(
            title: "T", xLabel: "Decade", yLabel: "Documents", points: points))
        #expect(try categories(single) == ["1940", "1950", "Undated"])
        #expect(held(single).first?.map(\.category) == ["1940", "1950", "Undated"])

        let named = try #require(AXChartDescriptorBuilder.descriptor(
            title: "T", xLabel: "Decade", yLabel: "Documents",
            namedSeries: [("A", Array(points.prefix(2))), ("B", Array(points.suffix(1)))]))
        #expect(try categories(named) == ["1940", "1950", "Undated"])
        #expect(held(named).map { $0.map(\.category) } == [["1940", "1950"], ["Undated"]])
    }

    @Test("A numeric axis still gives each point its number (control)")
    func numericAxisIsUnchanged() throws {
        // A CONTROL: it passes on the unfixed builder. It holds the fix to the categorical axis.
        let points = [AXChartPoint(label: "1969", x: 1969, y: 5), AXChartPoint(label: "1970", x: 1970, y: 9)]
        let single = try #require(AXChartDescriptorBuilder.descriptor(
            title: "T", xLabel: "Year", yLabel: "Documents", points: points))
        #expect(single.xAxis is AXNumericDataAxisDescriptor)
        #expect(numbers(single) == [[1969, 1970]])
        let named = try #require(AXChartDescriptorBuilder.descriptor(
            title: "T", xLabel: "Year", yLabel: "Documents", namedSeries: [("A", points), ("B", points)]))
        #expect(named.xAxis is AXNumericDataAxisDescriptor)
        #expect(numbers(named) == [[1969, 1970], [1969, 1970]])
    }

    /// The real tables behind the charts #1617 names, each through the call its chart makes.
    @Test("Every ranking chart's table gives each bar a category the axis lists")
    func theRankingChartsTables() throws {
        let profiles: [AdministrationProfilesData.Profile] = [
            .init(id: "kennedy", number: 35, president: "John F. Kennedy", party: .democratic,
                  start: "1961-01-20", end: nil, pointDocCount: 12_345, rangeDocCount: 0,
                  documentCount: 12_345, volumeCount: 3, termYears: 4, volumesPerAdministrationYear: 8.66,
                  coverageEarliest: nil, coverageLatest: nil),
            .init(id: "nixon", number: 37, president: "Richard M. Nixon", party: .republican,
                  start: "1969-01-20", end: nil, pointDocCount: 20_001, rangeDocCount: 0,
                  documentCount: 20_001, volumeCount: 5, termYears: 6, volumesPerAdministrationYear: 10.04,
                  coverageEarliest: nil, coverageLatest: nil),
        ]
        // The five About the Series charts, whose tables state their graph.
        let stated: [ChartInspectorData] = [
            ChartInspectorAdapters.regionTotalsTable([
                .init(region: .europe, volumeCount: 212), .init(region: .eastAsiaPacific, volumeCount: 97)]),
            ChartInspectorAdapters.topCountriesTable(
                [.init(slug: "soviet-union", volumeCount: 68), .init(slug: "china", volumeCount: 41)],
                displayName: { $0 == "china" ? "China" : "Soviet Union" }),
            ChartInspectorAdapters.compositionTable([
                .init(category: .centralDecimalFile, noteCount: 135_668, share: 0.52),
                .init(category: .lotFile, noteCount: 40_112, share: 0.154)]),
            ChartInspectorAdapters.administrationDocumentsTable(profiles),
            ChartInspectorAdapters.administrationVolumesPerYearTable(profiles),
        ]
        var checked = 0
        for table in stated {
            let graph = try #require(table.audioGraph, "\(table.id) states no graph")
            let descriptor = try #require(AXChartDescriptorBuilder.descriptor(title: table.title, graph: graph),
                                          "\(table.id) builds no descriptor")
            let listed = try categories(descriptor)
            for point in held(descriptor).joined() {
                #expect(point.category == point.label, "\(table.id): \(point)")
                #expect(listed.contains(point.category), "\(table.id): the axis does not list \(point.category)")
                checked += 1
            }
        }
        #expect(checked == 10, "ten bars in five tables, checked \(checked)")

        // Person Analytics' ranking, read by the columns its chart states.
        let people = AnalyticsChartTables.personRankingTable(
            title: "Most-Mentioned People",
            rows: [(rollupId: 7, name: "Kissinger, Henry", axisLabel: "Kissinger, Henry", documents: 3_200),
                   (rollupId: 9, name: "Rusk, Dean", axisLabel: "Rusk, Dean", documents: 2_100)])
        let ranked = try #require(AXChartDescriptorBuilder.points(from: people, labelColumn: 2, valueColumn: 3))
        let ranking = try #require(AXChartDescriptorBuilder.descriptor(
            title: people.title, xLabel: "Person", yLabel: "Documents", points: ranked))
        #expect(try categories(ranking) == ["Kissinger, Henry", "Rusk, Dean"])
        #expect(held(ranking).first?.map(\.category) == ["Kissinger, Henry", "Rusk, Dean"])
    }
}
#endif

// MARK: - CompareLinePatternTests

/// Corpus Analytics' comparison tells its lines apart by a pattern as well as a colour (L21, UI
/// review IPS-3, #1921).
///
/// Before L21 the comparison's `LineMark`s took `.foregroundStyle(by:)` and nothing else, so up to
/// five terms were drawn blue, orange, green, purple and pink, with the table off while comparing
/// (HIG `charts.md`: "Avoid relying solely on color to differentiate between different pieces of
/// data"; WCAG 1.4.1). The patterns are a rule here; the source gate holds both comparison charts
/// to drawing them by term, on every platform, the export's figure included, since each of those
/// draws through the same two functions.
///
/// Version history:
///   1.0 — L21 (IPS-3): initial implementation
@Suite("Corpus Analytics' comparison lines (IPS-3)")
struct CompareLinePatternTests {

    @Test("five patterns, the first solid, no two alike, and wrapping past the fifth")
    func fivePatternsNoTwoAlike() {
        let patterns = ChartSeriesPalette.linePatterns
        #expect(patterns.count == 5, "one pattern for each of the comparison's five terms")
        #expect(patterns.first?.dash.isEmpty == true, "the first term's line is solid, as before L21")
        #expect(Set(patterns.map(\.dash)).count == patterns.count, "two terms would share a pattern: \(patterns.map(\.dash))")
        #expect(patterns.allSatisfy { $0.lineWidth == 2 }, "every line keeps Swift Charts' default width")
        #expect(ChartSeriesPalette.linePattern(at: 5) == patterns[0])
        #expect(ChartSeriesPalette.linePattern(at: 3) == patterns[3])
    }

    /// Both comparison charts give each line a pattern keyed by the value its colour is keyed by,
    /// and a scale in the chips' order.
    @Test("both comparison charts draw each term's line with its own pattern (IPS-3)")
    func compareChartsDrawPatterns() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let code = NaturalLanguageReadinessScanTests.code(try String(
            contentsOf: root.appending(path: "FRUSExplorer/Analytics/AnalyticsView.swift"), encoding: .utf8))
        let flat = { (text: Substring) in text.split(whereSeparator: \.isWhitespace).joined(separator: " ") }
        let byTerm = #".value( String(localized: "analytics.chart.term.series", defaultValue: "Term"), series.term)"#
        for chart in ["private func compareIntChart(", "private func compareDateChart("] {
            let start = try #require(code.range(of: chart), "AnalyticsView has no \(chart)")
            let body = flat(code[try #require(NaturalLanguageReadinessScanTests.braceBody(in: code, after: start.upperBound))])
            #expect(body.contains(".foregroundStyle(by: \(byTerm)) .lineStyle(by: \(byTerm))"),
                    "\(chart) draws its lines by colour alone: \(body.prefix(500))")
            #expect(body.contains(".chartLineStyleScale(domain: compareLineStyleScale.domain, range: compareLineStyleScale.range)"),
                    "\(chart) gives its lines no pattern scale, so a term's pattern follows Swift Charts' order")
        }
        let scale = try #require(code.range(of: "private var compareLineStyleScale: (domain: [String], range: [StrokeStyle])"),
                                 "AnalyticsView has no compareLineStyleScale")
        let scaleBody = flat(code[try #require(NaturalLanguageReadinessScanTests.braceBody(in: code, after: scale.upperBound))])
        #expect(scaleBody == "(committedTerms, committedTerms.indices.map { ChartSeriesPalette.linePattern(at: $0) })",
                "the pattern scale is not the committed terms in chip order: \(scaleBody)")
    }
}

// MARK: - ChartStopWordsTests

/// What VoiceOver hears at each stop of *About the Series*' charts over years (row L188, #2401): the decade, and what the
/// chart shows for it. The stops themselves are the kit's (`ChartStopTests`).
///
/// Version history:
///   1.0 — 2026-12-29: row L188
@Suite("What a chart over years says at each decade (L188, #2401)")
@MainActor
struct ChartStopWordsTests {

    /// Over the whole plot the last stops stood decades to the right of their bars, and from each year to the next the last year's
    /// had no width.
    @Test("Each stop stands over its own marks, the years at both ends of the axis among them")
    func places() {
        func places(_ years: ClosedRange<Int>, byDecade: Bool, axis: ClosedRange<Int>, past: Bool) -> [ClosedRange<CGFloat>] {
            ChartStop.stops(over: years, byDecade: byDecade) { _ in "9 documents" }.map { stop in
                stop.place(byDecade: byDecade, width: 400) { year in
                    guard past || axis.contains(year) else { return nil }
                    return CGFloat(year - axis.lowerBound) / CGFloat(axis.count - 1) * 400
                }
            }
        }
        // Whether or not a chart says where a year past the end of its axis would be.
        for past in [true, false] {
            #expect(places(1958...1962, byDecade: false, axis: 1958...1962, past: past) == [0...50, 50...150, 150...250, 250...350, 350...400])
            #expect(places(1945...1985, byDecade: false, axis: 1945...1985, past: past) == [0...45, 45...145, 145...245, 245...345, 345...400])
            let decades = places(1945...1985, byDecade: true, axis: WholeDecades.axis(for: 1945...1985), past: past)
            #expect(decades == [0...80, 80...160, 160...240, 240...320, 320...400], "each as wide as the others, about its bar")
            #expect(places(1953...1953, byDecade: false, axis: 1952...1954, past: past) == [100...300], "a year alone, on an axis with one to each side")
        }
        let alone = ChartStop(years: 1953...1953, name: "1953", value: "1 document")
        #expect(alone.place(byDecade: false, width: 400) { _ in 0 } == 0...400, "an axis of one year has one place, the whole of it")
    }

    /// Row L217: a bar stands across its day or its month, and a point at the day's start.
    @Test("A stop over days stands from the start of its first day to the end of its last")
    func placesOverDays() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let start = try #require(calendar.date(from: DateComponents(year: 1961, month: 4, day: 1)))
        let first = try #require(PeriodNumber.day(of: "1961-04-01")), days = first...(first + 9)
        // Ten days over 400 points, whether or not the chart says where a moment past the end of its axis would be.
        for past in [true, false] {
            let places = DatedStop.stops(over: days) { _ in "1 document" }.map { stop in
                stop.place(width: 400, in: calendar) { date in
                    let place = date.timeIntervalSince(start) / 86_400 * 40
                    return past || place < 400 ? place : nil
                }
            }
            #expect(places.count == 10 && places.first == 0...40 && places[4] == 160...200 && places.last == 360...400)
        }
        let stop = DatedStop(days: first...first, name: "April 1, 1961", value: "1 document")
        #expect(stop.place(width: 400, in: calendar) { _ in 0 } == 0...400, "an axis of one moment has one place, the whole of it")
    }

    @Test("The lag chart says how many volumes and how far their lags reach, and its target when it changed")
    func lagAndTarget() {
        #expect(SeriesProductionCounts.lags([31, 3, 12]) == "3 volumes, lag 3 to 31 years")
        #expect(SeriesProductionCounts.lags([24]) == "1 volume, lag 24 years")
        #expect(SeriesProductionCounts.lags([1, 1]) == "2 volumes, lag 1 year")
        #expect(SeriesProductionCounts.lags([]) == nil, "a decade with no volume is no stop")

        let targets = SeriesProductionCounts.targets(PublicationLagTarget.stepPoints(in: 1861...2026), name: "Target")
        #expect(targets.map(\.value) == ["From 1961, target 15 years", "From 1972, target 20 years", "From 1985, target 30 years"],
                "the line's last point is where the chart ends, and no change")
        #expect(targets.map(\.years) == [1961...1971, 1972...1984, 1985...2026], "each stands until the next")
        #expect(SeriesProductionCounts.targets([], name: "Target").isEmpty)
    }

    @Test("The running total says how far it has come")
    func runningTotal() {
        #expect(SeriesProductionCounts.toDate(1_214) == "1,214 volumes to date")
        #expect(SeriesProductionCounts.toDate(1) == "1 volume to date")
    }

    @Test("A chart of shares gives each decade once, with its parts from the largest")
    func shares() {
        let parts: [(decade: Int, name: String, share: Double)] = [
            (1950, "Lot Files", 0.124), (1950, "Central Decimal File", 0.612), (1950, "Foreign Archives", 0.004), (1950, "Other Sources", 0),
            (1970, "Presidential and Other Libraries", 1)]
        let decades = SeriesDecades(parts.map(\.decade), for: 1953...1977)
        let stops = SeriesDecadeChart.stops(parts, in: decades)
        #expect(stops.map(\.name) == ["1950s", "1970s"], "the 1960s have no part, and so no stop")
        #expect(stops.map(\.value) == ["Central Decimal File 61%, Lot Files 12%", "Presidential and Other Libraries 100%"],
                "no part is read as 0%")
        #expect(SeriesDecadeChart.years(decades) == 1950...1979, "each decade drawn is whole, whatever years were chosen")
        #expect(SeriesDecadeChart.stops([], in: SeriesDecades([Int](), for: 1861...1993)).isEmpty)
    }
}

// MARK: - ChartsOverYearsTests

/// Every chart in the app has stops of its own for VoiceOver, or is on this suite's list with what its axis holds.
///
/// Over years as plain numbers Swift Charts makes stops that say "1,940 to 1,960" (#2401). The charts that needed the app's own were
/// first looked for by eye, and the timeline over a search's results was missed. Over days it says "Apr 9, 1961 at 12 AM to Apr 23,
/// 1961 at 12 AM", and four charts were left so until row L217.
///
/// Version history:
///   1.0 — 2026-12-29: row L188
///   1.1 — 2026-12-31: row L217 — the charts over days have stops too, and a chart with stops has an audio graph
@Suite("A chart over years or days has stops for VoiceOver (L188, #2401; L217)")
struct ChartsOverYearsTests {

    /// The charts with no stops of their own, by file and declaration, each with what is along the axis that isn't a count. An exact
    /// list: a chart over years as numbers doesn't belong here.
    private static let withoutStops = [
        "AdministrationProfilesDashboard.swift documentsChart": "administrations, by name",
        "AdministrationProfilesDashboard.swift volumesPerYearChart": "administrations, by name",
        "AnalyticsView.swift subseriesChartSection": "subseries, by name",
        "AnalyticsView.swift volumeChartSection": "volumes, by name",
        "ArchivalAnalyticsView.swift libraryBandsCard": "filing eras, by name",
        "ArchivalAnalyticsView.swift libraryCompositionChart": "kinds of source, by name",
        "ArchivalAnalyticsView.swift rankingChart": "collections or central files, by name",
        "CollectionDetailView.swift citedOverTimeSection": "eras, by name",
        "CrossReferenceAnalyticsView.swift chart": "documents, by name",
        "CrossReferenceAnalyticsView.swift distributionChart": "how many references, by ranges with names",
        "PersonAnalyticsView.swift rankingChartBody": "people, by name",
        "SeriesGeographyDashboard.swift regionTotalsBars": "regions, by name",
        "SeriesGeographyDashboard.swift topCountriesChart": "countries, by name",
        "SourceProvenanceDashboard.swift compositionChart": "kinds of source, by name",
    ]

    @Test("Each chart has stops, or is on the list of those whose axes hold names")
    func everyChart() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        var with: [String] = []
        var without: [String] = []
        for file in AppSourceTree.swiftFiles(in: root, directories: ["FRUSExplorer"]) {
            for chart in Self.charts(in: try String(contentsOf: file, encoding: .utf8)) {
                let name = "\(file.lastPathComponent) \(chart.declaration)"
                if chart.modifiers.contains(".chartStops(") { with.append(name) } else { without.append(name) }
            }
        }
        #expect(without.sorted() == Self.withoutStops.keys.sorted(), "a chart over years or days needs `.chartStops`; one over names, a line above")
        #expect(with.count == 15, "\(with)")
    }

    /// The charts with stops that aren't given an audio graph of their own, each with where theirs comes from.
    private static let graphFromElsewhere = [
        "AnalyticsView.swift compareDateChart": "its section",
        "AnalyticsView.swift compareIntChart": "its section",
        "AnalyticsView.swift singleTermDateChart": "its section",
        "DocumentTimelineView.swift chartView": "Swift Charts, whose graph its stops leave it (an iPhone, L201)",
        "SeriesGeographyDashboard.swift regionalEmphasisChart": "its card",
        "SeriesProductionDashboard.swift cumulativeChart": "its card",
        "SeriesProductionDashboard.swift lagChart": "its card",
        "SeriesProductionDashboard.swift perYearChart": "its card",
        "SourceProvenanceDashboard.swift densityChart": "its card",
        "SourceProvenanceDashboard.swift provenanceMixChart": "its card",
    ]

    /// Stops can take with them the audio graph that Swift Charts makes: Chronology's chart had none once it had its own (an iPhone 17
    /// under iOS 27.0, January 2, 2027), and the timeline over a search's results keeps its.
    @Test("A chart with stops has an audio graph too")
    func everyGraph() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        var silent: [String] = []
        for file in AppSourceTree.swiftFiles(in: root, directories: ["FRUSExplorer"]) {
            for chart in Self.charts(in: try String(contentsOf: file, encoding: .utf8))
            where chart.modifiers.contains(".chartStops(") && !chart.modifiers.contains(".axChartDescriptor(") {
                silent.append("\(file.lastPathComponent) \(chart.declaration)")
            }
        }
        #expect(silent.sorted() == Self.graphFromElsewhere.keys.sorted(),
                "a chart with `.chartStops` needs `.axChartDescriptor`, or a line above once it's seen on a phone that VoiceOver is offered its graph")
    }

    /// On a Mac every stop stood in its chart's corner, a point wide, with the right words. Where a chart's plot is comes after the chart
    /// is drawn, and was kept in a state that only the closures VoiceOver runs had read, so nothing drew them again when it was set.
    ///
    /// Only the source can say so here: a unit test's host makes nothing for VoiceOver, and in a UI test it's on from the start, so the
    /// closures had always run.
    @Test("Where the stops stand is read as the chart is drawn, and not only once VoiceOver asks")
    func placesAreReadAsTheChartIsDrawn() throws {
        let chrome = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Analytics/AnalyticsChartChrome.swift")
        let source = try String(contentsOf: chrome, encoding: .utf8)
        let layout = try #require(source.range(of: "private struct ChartStopsLayout"))
        let start = try #require(source.range(of: "func body(content: Content)", range: layout.upperBound..<source.endIndex))
        let body = try #require(WindowTargetingTests.balancedBlock(in: source, from: start.lowerBound))
        let read = try #require(body.range(of: "let known = places\n"), "the state isn't read in the body")
        let drawn = try #require(body.range(of: "        content\n")), asked = try #require(body.range(of: ".accessibilityChildren {"))
        #expect(read.upperBound <= drawn.lowerBound)
        #expect(!body[asked.upperBound...].contains("places"), "and is read there alone")
        #expect(body[asked.upperBound...].contains(".accessibilityElement(children: .contain)"), "a chart's only stop would be the whole chart")
    }

    /// Every `Chart` in a source: the function or computed property it's in, and its modifiers.
    private static func charts(in source: String) -> [(declaration: String, modifiers: Substring)] {
        ["Chart {", "Chart("].flatMap { source.ranges(of: $0) }.compactMap { found in
            let before = found.lowerBound == source.startIndex ? " " : source[source.index(before: found.lowerBound)]
            let lines = source[..<found.lowerBound].split(separator: "\n", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
            guard !(before.isLetter || before.isNumber || "._".contains(before)), lines.last?.contains("//") != true,
                  let marks = WindowTargetingTests.balancedBlock(in: source, from: found.lowerBound) else { return nil }
            let declaration = lines.reversed().lazy.compactMap { line -> String? in
                guard !line.hasPrefix("//"),
                      let word = line.range(of: "func ") ?? (line.hasSuffix("{") && !line.contains("=") ? line.range(of: "var ") : nil) else { return nil }
                return String(line[word.upperBound...].prefix { $0.isLetter || $0.isNumber || $0 == "_" })
            }.first
            return (declaration ?? "?", AnalyticsMenusTests.modifiers(in: source, from: marks.endIndex))
        }
    }
}
