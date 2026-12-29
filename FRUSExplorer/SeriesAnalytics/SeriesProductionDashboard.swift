// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import Charts

// MARK: - SeriesProductionDashboard

/// The live "Production & Timeliness" dashboard rendered inside the Research
/// Guide (Series Analytics SA-1b), replacing the Prep-A development placeholder.
///
/// It reads the bundled/known volume manifest through `AppState.manifestStore`,
/// builds a pure `SeriesProductionData`, and renders three Swift Charts telling
/// the production story of the FRUS series: how long volumes take to reach
/// print (against the evolving publication-timeliness target), how publication
/// output has ebbed and flowed, and the cumulative growth of the published
/// corpus. Everything is derived from `manifest.json`, so it renders offline,
/// with zero index, mid-onboarding.
///
/// `AppState` is read as an *optional* environment value (the defensive pattern
/// Prep-A established): an absent environment degrades to a neutral empty state
/// rather than trapping.
///
/// Version history:
///   1.0 — Analytics SA-1b: initial implementation
///   1.1 — Analytics SA (x-axis bounds): fixed default x-domains (coverage
///          1861–1993, production 1861–2026) plus an editable year-range bar that
///          scales and filters every time-series chart
///   1.2 — Analytics SA (series chart refinements): no-comma year axes; removed
///          the coverage-span Gantt chart; replaced the flat 30-year lag rule with
///          the evolving `PublicationLagTarget` step line (15→20→30)
///   1.3 — Analytics SA (series chart refinements): the lag chart's x-axis is the
///          volume's publication year (production domain), so the timeliness-target
///          step is exact — the directive in force when a volume was published
///   1.4 — Analytics SA (chart table inspector): each chart card gains a "View as
///          table" button opening a `ChartDataInspectorView` pop-up
///   1.5 — Session 3 / #236: subseries scope bar (`SeriesScopeBar` over the manifest
///          entries; charts derive from the scoped entries) with a scope caveat;
///          `chartCard` delegates to the shared `SeriesChartCard`
///   1.6 — Session 3 review: the scope bar's and year bar's resets clear scope +
///          year range together (#236 plan item 7) over the
///          range-filtered data
///   1.7 — 2026-12-06 (row L118, the owner's answer 263): the exports pass the volumes the charts count and
///          the live listing as FRUS Explorer last read it (`seriesCatalog`), so their corpus line claims the
///          whole series only with the day FRUS Explorer checked it online
///   1.8 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   1.9 — 2026-12-23 (row L176, the owner's answer 839): the captions say that volumes are counted by the year each was
///          printed, and give no reason for the pace; in a scope the running total says that it is the scope's, and the
///          foot's count stays the catalog's
struct SeriesProductionDashboard: View {

    /// Optional so a missing environment yields a neutral empty state instead
    /// of a trap. Both live presentation paths (the onboarding sheet and the
    /// standalone Research Guide) inject `AppState` at the scene root, so this
    /// normally resolves; the optionality is purely defensive.
    @Environment(AppState.self) private var appState: AppState?

    /// Closes the Research Guide behind a navigation that lands on another surface — the scope
    /// bar's Topic-index door (#1274), which sends the reader to the Browse tab.
    ///
    /// Read HERE rather than inside `SeriesScopeBar`: on iOS the guide is always a sheet and this
    /// resolves to it, while the same bar on macOS renders inside the guide WINDOW, where a
    /// `dismiss()` would close the window. Same reason `SourceProvenanceDashboard` holds one.
    @Environment(\.dismiss) private var dismiss

    /// Compact-width detection for the year-range bar (drops its label on iPhone).
    /// Resolves to `.regular` on macOS, so `isCompactWidth` is `false` there.
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    /// This dashboard's default upper year — it is the Production & Timeliness
    /// dashboard, so its range runs to the present publication horizon.
    private static let defaultEnd = SeriesChartKind.productionCeilingYear

    /// The editable range's start year (floors at the series' start).
    @State private var yearStart = SeriesChartKind.floorYear
    /// The editable range's end year (defaults to the production ceiling).
    @State private var yearEnd = defaultEnd

    /// The chart whose underlying data is currently shown in the table-inspector
    /// pop-up, or `nil` when none. Drives the single dashboard-level `.sheet`.
    @State private var inspectorData: ChartInspectorData?

    /// The share sheet and error state for this dashboard's exports (#790).
    @State private var exportBox = SeriesExportBox()

    /// The active subseries scope (#236). `@State`, so it resets per Research-Guide
    /// visit — a stale narrowed scope would misrepresent the whole-series story.
    @State private var scope = SeriesScope.whole

    /// The manifest entries to summarise: the diff's known set when a live refresh
    /// has happened, else the always-available bundled set, else empty (defensive —
    /// `AppState` absent). The full set drives the scope bar's menu and the empty check.
    private var entries: [VolumeManifestEntry] {
        guard let store = appState?.manifestStore else { return [] }
        return store.diffResult?.known ?? store.bundledEntries
    }

    /// The volumes these charts count, and the live listing as FRUS Explorer last read it: what an export's
    /// corpus line checks its claim of the series against (row L118, the owner's answer 263).
    private var seriesCatalog: AnalyticsProvenance.SeriesCatalog {
        AnalyticsProvenance.SeriesCatalog(offeredVolumeIds: Set(entries.map(\.volumeId)),
                                          listing: appState?.seriesListing)
    }

    /// The pure derivation driving every chart, over the in-scope entries (#236).
    private var data: SeriesProductionData {
        SeriesProductionData(entries: scope.filter(entries))
    }

    /// `true` on compact-width (iPhone); always `false` on macOS / regular-width.
    private var isCompactWidth: Bool { horizontalSizeClass == .compact }

    /// `true` when the range has been narrowed away from its `1861…2026` default.
    private var isCustomRange: Bool {
        yearStart != SeriesChartKind.floorYear || yearEnd != Self.defaultEnd
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            if entries.isEmpty {
                emptyState
            } else {
                intro
                // Reset affordances clear scope + year range together (#236 plan
                // item 7); the year bar's reset mirrors this below.
                SeriesScopeBar(entries: entries, scope: $scope, onReset: {
                    yearStart = SeriesChartKind.floorYear
                    yearEnd = Self.defaultEnd
                },
                // The bar's Topic-index door leaves the guide for the Browse tab, so the
                // guide sheet has to close behind it (#1274) — read here rather than in
                // the bar, where on macOS it would close the guide WINDOW.
                onNavigateAway: { dismiss() })
                yearRangeBar
                lagChart
                perYearChart
                cumulativeChart
                caveats
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .sheet(item: $inspectorData) { ChartDataInspectorView(data: $0) }
        .seriesExportPresentation(exportBox)
    }

    // MARK: - Intro

    /// A short framing paragraph above the charts.
    private var intro: some View {
        Text(String(localized: "series.production.intro",
                    defaultValue: "How long does the official record lag events? These charts trace the timeliness of Foreign Relations of the United States across its whole span. They show the lag between the events a volume documents and its publication. That lag is measured against the publication-timeliness target in force at the time. They also show the pace of publication over time and the growth of the series."))
            .font(.callout)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: - Year-range bar

    /// The editable start/end year filter above the charts, reusing the shared
    /// `AnalyticsYearRangeBar` chrome. Coverage charts additionally clamp to 1993
    /// (via `effectiveDomain`), so this bar's `2026` end only widens the
    /// production charts.
    private var yearRangeBar: some View {
        AnalyticsYearRangeBar(
            start: $yearStart,
            end: $yearEnd,
            corpusMaxYear: Self.defaultEnd,
            isCompactWidth: isCompactWidth,
            isCustom: isCustomRange,
            onReset: {
                yearStart = SeriesChartKind.floorYear
                yearEnd = Self.defaultEnd
                scope = .whole
            },
            resetsVolumes: true
        )
    }

    // MARK: - Chart 1: Publication lag over time

    /// Scatter of publication lag against publication year, coloured by coverage
    /// era, overlaid with the evolving publication-timeliness target as a dashed
    /// step line (15→20→30 years). The anchor chart.
    private var lagChart: some View {
        let domain = effectiveDomain(userStart: yearStart, userEnd: yearEnd, kind: .production)
        let points = data.lagPoints(in: domain)
        let targetSteps = PublicationLagTarget.stepPoints(in: domain)
        let targetLabel = String(localized: "series.chart.lag.target.series",
                                 defaultValue: "Publication-timeliness target")
        return chartCard(
            title: String(localized: "series.chart.lag.title",
                          defaultValue: "Publication lag over time"),
            caption: String(localized: "series.chart.lag.caption",
                            defaultValue: "Each point is a volume. The horizontal axis is its publication year. The vertical axis is the lag: the years from the last year it covers to its publication. The dashed step line is the timeliness target in force when the volume appeared. That target was 15 years from the 1961 directive, 20 years from 1972, and 30 years from 1985, codified by the 1991 statute."),
            inspector: ChartInspectorAdapters.lagTable(points),
            provenance: SeriesAnalyticsExport.production(
                figureTitle: String(localized: "series.chart.lag.title",
                                    defaultValue: "Publication lag over time"),
                axisLabel: String(localized: "series.export.axis.lag",
                                  defaultValue: "By print year, lag in years"),
                scopeLabel: scope.label, yearRange: yearStart...yearEnd,
                catalog: seriesCatalog, figure: .lag),
            figureHeight: 260
        ) {
            Chart {
                ForEach(points) { point in
                    PointMark(
                        x: .value(
                            String(localized: "series.chart.lag.x", defaultValue: "Publication year"),
                            point.printYear
                        ),
                        y: .value(
                            String(localized: "series.chart.lag.y", defaultValue: "Years to publication"),
                            point.lagYears
                        )
                    )
                    .symbolSize(20)
                    .foregroundStyle(by: .value(
                        String(localized: "series.chart.era.legend", defaultValue: "Era"),
                        point.coverageEra.label
                    ))
                    .accessibilityLabel(Text(point.volumeId))
                    // #1382: each year wrapped in `String(_:)`, which `String(localized:)` would
                    // otherwise group ("Covers through 1,963"); the lag is a count, so it goes
                    // through `CountCopy` (#1374) and reads "lag 1 year".
                    .accessibilityValue(Text(String(
                        localized: "series.chart.lag.a11y.v2",
                        defaultValue: "Covers through \(String(point.coverageEndYear)), published \(String(point.printYear)), lag \(SeriesProductionCounts.years(point.lagYears))"
                    )))
                }

                // Evolving publication-timeliness target: a dashed step line that
                // only appears from 1961 onward and respects the editable range.
                ForEach(targetSteps) { step in
                    LineMark(
                        x: .value(
                            String(localized: "series.chart.lag.x", defaultValue: "Publication year"),
                            step.year
                        ),
                        y: .value(
                            String(localized: "series.chart.lag.y", defaultValue: "Years to publication"),
                            step.targetYears
                        ),
                        series: .value(
                            String(localized: "series.chart.lag.target.axis", defaultValue: "Target"),
                            targetLabel
                        )
                    )
                    .foregroundStyle(.secondary)
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                    .interpolationMethod(.stepEnd)
                    .accessibilityLabel(Text(targetLabel))
                    .accessibilityValue(Text(SeriesProductionCounts.target(step)))
                }
            }
            .chartForegroundStyleScale(domain: CoverageEra.ordered.map(\.label))
            .chartXScale(domain: domain.lowerBound...domain.upperBound)
            .chartXAxis {
                AxisMarks { value in
                    AxisGridLine()
                    AxisTick()
                    AxisValueLabel(format: SeriesChartKind.yearAxisFormat)
                }
            }
            .chartXAxisLabel(String(localized: "series.chart.lag.x", defaultValue: "Publication year"))
            .chartYAxisLabel(String(localized: "series.chart.lag.y", defaultValue: "Years to publication"))
            .chartStops([
                ChartStop.stops(over: domain, byDecade: false) { years in
                    SeriesProductionCounts.lags(points.filter { years.contains($0.printYear) }.map(\.lagYears))
                },
                SeriesProductionCounts.targets(targetSteps, name: targetLabel)
            ], over: domain)
            .seriesChartHeight(260)
        }
    }

    // MARK: - Chart 2: Volumes published per print year

    /// Bars of volumes printed per year, coloured by the publication-year era.
    private var perYearChart: some View {
        let domain = effectiveDomain(userStart: yearStart, userEnd: yearEnd, kind: .production)
        let buckets = data.volumesPerPrintYearByEra(in: domain)
        return chartCard(
            title: String(localized: "series.chart.peryear.title",
                          defaultValue: "Volumes published per year"),
            caption: String(localized: "series.chart.peryear.caption",
                            defaultValue: "How many volumes were printed in each year, colored by era."),
            inspector: ChartInspectorAdapters.perYearTable(buckets),
            provenance: SeriesAnalyticsExport.production(
                figureTitle: String(localized: "series.chart.peryear.title",
                                    defaultValue: "Volumes published per year"),
                axisLabel: String(localized: "series.export.axis.perYear",
                                  defaultValue: "By print year"),
                scopeLabel: scope.label, yearRange: yearStart...yearEnd,
                catalog: seriesCatalog, figure: .perYear),
            figureHeight: 240
        ) {
            Chart {
                ForEach(buckets) { bucket in
                    BarMark(
                        x: .value(
                            String(localized: "series.chart.peryear.x", defaultValue: "Print year"),
                            bucket.printYear
                        ),
                        y: .value(
                            String(localized: "series.chart.peryear.y", defaultValue: "Volumes"),
                            bucket.count
                        )
                    )
                    .foregroundStyle(by: .value(
                        String(localized: "series.chart.era.legend", defaultValue: "Era"),
                        bucket.pubEra.label
                    ))
                    .accessibilityLabel(Text(String(bucket.printYear)))
                    .accessibilityValue(Text(bucket.count, format: .number))
                }
            }
            .chartForegroundStyleScale(domain: CoverageEra.ordered.map(\.label))
            .chartXScale(domain: domain.lowerBound...domain.upperBound)
            .chartXAxis {
                AxisMarks { value in
                    AxisGridLine()
                    AxisTick()
                    AxisValueLabel(format: SeriesChartKind.yearAxisFormat)
                }
            }
            .chartXAxisLabel(String(localized: "series.chart.peryear.x", defaultValue: "Print year"))
            .chartYAxisLabel(String(localized: "series.chart.peryear.y", defaultValue: "Volumes"))
            .chartStops([ChartStop.stops(over: domain, byDecade: false) { years in
                let count = buckets.filter { years.contains($0.printYear) }.reduce(0) { $0 + $1.count }
                return count == 0 ? nil : CountCopy.volumes(count)
            }], over: domain)
            .seriesChartHeight(240)
        }
    }

    // MARK: - Chart 3: Cumulative volumes published

    /// The series growth curve: a running total of published volumes by print
    /// year. Replaces the impossible pipeline-by-status chart.
    private var cumulativeChart: some View {
        let domain = effectiveDomain(userStart: yearStart, userEnd: yearEnd, kind: .production)
        let points = data.cumulativeByPrintYear(in: domain)
        return chartCard(
            title: String(localized: "series.chart.cumulative.title",
                          defaultValue: "Cumulative volumes published"),
            // R-3: the count is the data's own total, never a literal: in a scope, the scope's.
            caption: SeriesAnalyticsCopy.cumulativeCaption(data.total, isScoped: scope.isNarrowed),
            inspector: ChartInspectorAdapters.cumulativeTable(points),
            provenance: SeriesAnalyticsExport.production(
                figureTitle: String(localized: "series.chart.cumulative.title",
                                    defaultValue: "Cumulative volumes published"),
                axisLabel: String(localized: "series.export.axis.cumulative",
                                  defaultValue: "By print year, running total"),
                scopeLabel: scope.label, yearRange: yearStart...yearEnd,
                catalog: seriesCatalog, figure: .cumulative),
            figureHeight: 240
        ) {
            Chart {
                ForEach(points) { point in
                    AreaMark(
                        x: .value(
                            String(localized: "series.chart.cumulative.x", defaultValue: "Print year"),
                            point.printYear
                        ),
                        y: .value(
                            String(localized: "series.chart.cumulative.y", defaultValue: "Volumes to date"),
                            point.cumulativeCount
                        )
                    )
                    .foregroundStyle(Color.accentColor.opacity(0.25))
                    LineMark(
                        x: .value(
                            String(localized: "series.chart.cumulative.x", defaultValue: "Print year"),
                            point.printYear
                        ),
                        y: .value(
                            String(localized: "series.chart.cumulative.y", defaultValue: "Volumes to date"),
                            point.cumulativeCount
                        )
                    )
                    .foregroundStyle(Color.accentColor)
                    .accessibilityLabel(Text(String(point.printYear)))
                    .accessibilityValue(Text(point.cumulativeCount, format: .number))
                }
            }
            .chartXScale(domain: domain.lowerBound...domain.upperBound)
            .chartXAxis {
                AxisMarks { value in
                    AxisGridLine()
                    AxisTick()
                    AxisValueLabel(format: SeriesChartKind.yearAxisFormat)
                }
            }
            .chartXAxisLabel(String(localized: "series.chart.cumulative.x", defaultValue: "Print year"))
            .chartYAxisLabel(String(localized: "series.chart.cumulative.y", defaultValue: "Volumes to date"))
            .chartStops([ChartStop.stops(over: domain, byDecade: false) { years in
                points.last { years.contains($0.printYear) }.map { SeriesProductionCounts.toDate($0.cumulativeCount) }
            }], over: domain)
            .seriesChartHeight(240)
        }
    }

    // MARK: - Caveats

    /// A footer stating the honest limits of the production metadata.
    private var caveats: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(String(localized: "series.caveats.title", defaultValue: "About these figures"))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            if let label = scope.label {
                Text(SeriesAnalyticsCopy.scopeLine(label))
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            // The catalog's count, whatever the scope: `data.total` called a scope's 27 volumes the ones "the app currently
            // catalogs" (row L176).
            Text(CountCopy.phrase(entries.count,
                                  one: String(localized: "series.caveats.body.v2.one",
                                              defaultValue: "These figures cover only published, digitized volumes. A volume’s publication year is the print year in its source file. The last year it covers is the last one in its title, or its last document’s year where that is earlier. The lag is the years between the two. For the near-contemporaneous early volumes that lag can be close to zero. The timeliness target changed over time. There was no formal target before 1961. It was then 15 years under Kennedy’s 1961 directive, 20 under Nixon’s 1972 directive, and 30 under Reagan’s 1985 directive and as codified by the 1991 statute. The step line is drawn against each volume’s publication year, so it shows exactly the target in force when that volume was published. These charts cover the %@ volume the app currently catalogs, so the newest volumes may not appear yet."),
                                  many: String(localized: "series.caveats.body.v2.many",
                                               defaultValue: "These figures cover only published, digitized volumes. A volume’s publication year is the print year in its source file. The last year it covers is the last one in its title, or its last document’s year where that is earlier. The lag is the years between the two. For the near-contemporaneous early volumes that lag can be close to zero. The timeliness target changed over time. There was no formal target before 1961. It was then 15 years under Kennedy’s 1961 directive, 20 under Nixon’s 1972 directive, and 30 under Reagan’s 1985 directive and as codified by the 1991 statute. The step line is drawn against each volume’s publication year, so it shows exactly the target in force when that volume was published. These charts cover the %@ volumes the app currently catalogs, so the newest volumes may not appear yet.")))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 4)
    }

    // MARK: - Empty state

    /// Neutral state shown when no manifest entries are available (e.g.
    /// `AppState` absent). Never a crash.
    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(SeriesAnalyticsCopy.noDataTitle(.production))
                .font(.headline)
            Text(SeriesAnalyticsCopy.noData(.production))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 12)
    }

    // MARK: - Chart card

    /// Thin binding of the shared `SeriesChartCard` to this dashboard's
    /// `inspectorData` sheet state. Extracted in #236 — the card body now lives in
    /// `SeriesChartCard.swift`.
    /// A titled, captioned chart card with its D3 export control (#790).
    ///
    /// The `content` closure is used twice — once for the card and once, unchanged, as the plate
    /// inside `AnalyticsFigureCanvas`. That is what keeps an exported figure identical to the one
    /// on screen: there is no second rendering of the chart to drift.
    ///
    /// - Parameter figureHeight: The plate's chart area. It matches the height the closure applies
    ///   to itself, so the exported figure is the same shape as the card's chart.
    private func chartCard<Content: View>(
        title: String,
        caption: String,
        inspector: ChartInspectorData?,
        provenance: AnalyticsProvenance,
        figureHeight: CGFloat = 300,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        SeriesChartCard(
            title: title,
            caption: caption,
            inspector: inspector,
            onInspect: { inspectorData = $0 },
            controls: {
                SeriesChartExportControl(
                    table: inspector, provenance: provenance, box: exportBox,
                    figure: { format in
                        exportBox.deliverFigure(format, provenance: provenance,
                                                chartHeight: figureHeight, chart: content)
                    })
            },
            content: content
        )
    }
}

// MARK: - SeriesProductionCounts

/// The publication-lag chart's durations, for its two VoiceOver values (#1374).
enum SeriesProductionCounts {

    /// "1 year" / "N years" — a duration, so a count, and never one of the chart's calendar years,
    /// which stay ungrouped through `String(_:)`.
    ///
    /// - Parameter count: How many years.
    /// - Returns: The phrase.
    static func years(_ count: Int) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "series.chart.lag.years.one", defaultValue: "%@ year"),
                         many: String(localized: "series.chart.lag.years.many", defaultValue: "%@ years"))
    }

    /// "41 volumes, lag 3 to 31 years": what the lag chart shows for some of its years, for VoiceOver.
    ///
    /// - Parameter lags: Each volume's lag, in years.
    /// - Returns: The phrase, or `nil` with no volume.
    static func lags(_ lags: [Int]) -> String? {
        guard let least = lags.min(), let most = lags.max() else { return nil }
        let volumes = CountCopy.volumes(lags.count)
        return least == most
            ? String(format: String(localized: "series.chart.lag.stop.one %@ %@", defaultValue: "%1$@, lag %2$@"), volumes, years(least))
            : String(format: String(localized: "series.chart.lag.stop %@ %@ %@", defaultValue: "%1$@, lag %2$@ to %3$@"),
                     volumes, least.formatted(), years(most))
    }

    /// "214 volumes to date": what the running total comes to by the end of some of its years, for VoiceOver.
    static func toDate(_ count: Int) -> String {
        String(format: String(localized: "series.chart.cumulative.stop %@", defaultValue: "%@ to date"), CountCopy.volumes(count))
    }

    /// The target line's stops: each year that the target changed. The line's last point is where the chart ends, and no change.
    ///
    /// - Parameters:
    ///   - steps: The line's points, in order.
    ///   - name: What the line is called.
    static func targets(_ steps: [PublicationLagTarget.StepPoint], name: String) -> [ChartStop] {
        steps.enumerated().filter { $0.offset == 0 || steps[$0.offset - 1].targetYears != $0.element.targetYears }.map { _, step in
            ChartStop(years: step.year...step.year, name: name, value: target(step))
        }
    }

    /// "From 1972, target 20 years".
    static func target(_ step: PublicationLagTarget.StepPoint) -> String {
        String(localized: "series.chart.lag.target.a11y.v2",
               defaultValue: "From \(String(step.year)), target \(years(step.targetYears))")
    }
}
