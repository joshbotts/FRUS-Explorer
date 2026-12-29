// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import Charts

// MARK: - SeriesGeographyDashboard

/// The live "Geographic Emphasis" dashboard rendered inside the Research Guide
/// (Series Analytics SA-2).
///
/// It reads the bundled/known volume manifest through `AppState.manifestStore`,
/// builds the place-tag → region map from `AppState.volumeLevelTagStore`, derives
/// a pure `SeriesGeographyData`, and renders three Swift Charts telling the
/// geographic story of the FRUS series: how regional emphasis shifted from an
/// early Europe/Western-Hemisphere concentration toward postwar diversification
/// into Asia, the Near East, and Africa; the overall regional emphasis of the
/// corpus; and the individual countries the series covers most. Everything is
/// derived from the bundled `manifest.json` and `volume-tag-taxonomy.json`, so it
/// renders offline, with zero index, mid-onboarding.
///
/// `AppState` is read as an *optional* environment value (the defensive pattern
/// Prep-A established and SA-1b followed): an absent environment degrades to a
/// neutral empty state rather than trapping.
///
/// Version history:
///   1.0 — Analytics SA-2: initial implementation
///   1.1 — Analytics SA (x-axis bounds): bounded coverage x-domain (1861–1993)
///          on the regional-emphasis trend plus an editable year-range bar; the
///          1861 floor also drops the pre-1861 retrospective outlier decades
///   1.2 — Analytics SA (series chart refinements): no-comma decade x-axis on the
///          regional-emphasis trend
///   1.3 — Analytics SA (chart table inspector): each chart card gains a "View as
///          table" button opening a `ChartDataInspectorView` pop-up
///   1.4 — Session 3 / #236: subseries scope bar (`SeriesScopeBar` over the manifest
///          entries; charts derive from the scoped entries) with a scope caveat;
///          `chartCard` delegates to the shared `SeriesChartCard`
///   1.5 — Session 3 review: the scope bar's and year bar's resets clear scope +
///          year range together (#236 plan item 7)
///   1.6 — 2026-09-30: #1483 — the region-totals figure is titled "Overall regional emphasis",
///          the card's own title, on the plate, the CSV's Figure line and the file name; the
///          trend's AreaMark names its value "Share of volumes", the axis's text
///   1.7 — R5 (1.0 (1823), decision 141): Most-covered countries' names are drawn beside their
///          bars (`CategoryAxisTitles`); under iOS 27.2 and macOS 27.2 Swift Charts drew them half
///          a row up
///   1.8 — 2026-12-06 (row L118, the owner's answer 263): the exports pass the volumes the charts count and
///          the live listing as FRUS Explorer last read it (`seriesCatalog`), so their corpus line claims the
///          whole series only with the day FRUS Explorer checked it online
///   1.9 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`, and a
///          verb or pronoun a count governs agrees with it (the owner's answer 668); and the caveat's lone `%` is
///          doubled, where "totals 100%." drew as "totals 100."
///   1.10 — 2026-12-23 (row L176): the regions' chart draws a zero for a region with no volume in a decade
///          (`SeriesGeographyData.stacked(_:)`), where its band ended and left a white hole. And a line under it, and in its
///          files, says how many volumes the last decade has until it has five (`LastDecade`, the owner's answer 865)
///   1.11 — 2026-12-23 (row L176, the owner's answer 866): the chart by decade draws every decade that the years chosen
///          touch, the 1860s among them, and says so where the reader's own years cut one (`SeriesDecades`); and where it
///          has one decade it draws a bar, where it was blank. The caption over the regions' bars no longer says "across the
///          whole series", which it said under any scope; and on an iPhone those bars have no legend to repeat their names
struct SeriesGeographyDashboard: View {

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

    /// This dashboard's default upper year — its only time-series chart is
    /// coverage-valued, so the range ends at the coverage ceiling.
    private static let defaultEnd = SeriesChartKind.coverageCeilingYear

    /// The editable range's start year (floors at the series' start).
    @State private var yearStart = SeriesChartKind.floorYear
    /// The editable range's end year (defaults to the coverage ceiling).
    @State private var yearEnd = defaultEnd

    /// The chart whose underlying data is currently shown in the table-inspector
    /// pop-up, or `nil` when none. Drives the single dashboard-level `.sheet`.
    @State private var inspectorData: ChartInspectorData?

    /// The share sheet and error state for this dashboard's exports (#790).
    @State private var exportBox = SeriesExportBox()

    /// The active subseries scope (#236). `@State`, so it resets per Research-Guide
    /// visit. Scoping rebuilds every chart — including the two categorical bar charts
    /// (region totals, top countries) the year-range bar cannot narrow, so scope
    /// answers "the most-covered countries in the 1969–76 subseries".
    @State private var scope = SeriesScope.whole

    /// The manifest entries to summarise: the diff's known set when a live
    /// refresh has happened, else the always-available bundled set, else empty
    /// (defensive — `AppState` absent). The full set drives the scope bar's menu.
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

    /// The place-tag slug → region map, built from the bundled taxonomy via the
    /// tag store: every `.places` tag's `subcategory` maps to a
    /// `GeographicRegion`. Empty when `AppState` is absent.
    private var placeRegions: [String: GeographicRegion] {
        guard let store = appState?.volumeLevelTagStore else { return [:] }
        var map: [String: GeographicRegion] = [:]
        for tag in store.allTags(inCategory: .places) {
            map[tag.slug] = GeographicRegion.from(subcategory: tag.subcategory)
        }
        return map
    }

    /// The pure derivation driving every chart, over the in-scope entries (#236).
    private var data: SeriesGeographyData {
        SeriesGeographyData(entries: scope.filter(entries), placeRegions: placeRegions)
    }

    /// Resolves a place-tag slug to its display name via the tag store, falling
    /// back to the raw slug when the taxonomy can't resolve it.
    private func displayName(forSlug slug: String) -> String {
        appState?.volumeLevelTagStore.resolve(slug: slug)?.displayName ?? slug
    }

    /// `true` on compact-width (iPhone); always `false` on macOS / regular-width.
    private var isCompactWidth: Bool { horizontalSizeClass == .compact }

    /// `true` when the range has been narrowed away from its `1861…1993` default.
    private var isCustomRange: Bool {
        yearStart != SeriesChartKind.floorYear || yearEnd != Self.defaultEnd
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            if entries.isEmpty || placeRegions.isEmpty {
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
                regionTrendChart
                regionTotalsChart
                topCountriesChart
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
        Text(String(localized: "series.geography.intro",
                    defaultValue: "Where in the world does Foreign Relations of the United States look? The Office of the Historian tags volumes with the places they cover, and the app groups those by the State Department’s six regional bureaus. These charts show how the series’ geographic emphasis shifted over time. Europe has the largest share in most decades. East Asia’s is highest in the 1910s. After World War II, the shares of the Near East, South and Central Asia, and Africa grow. The charts also show which regions and countries the series covers most."))
            .font(.callout)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: - Year-range bar

    /// The editable start/end year filter above the charts, reusing the shared
    /// `AnalyticsYearRangeBar`. Only the coverage-valued trend chart honours it;
    /// the two categorical bar charts are unaffected.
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

    // MARK: - Chart 1: Regional emphasis over time (stacked area)

    /// Stacked area of each region's fractional share of the volumes covering a
    /// decade, over coverage decades. The anchor chart.
    private var regionTrendChart: some View {
        let domain = effectiveDomain(userStart: yearStart, userEnd: yearEnd, kind: .coverage)
        let data = self.data
        let shares = data.regionShareByDecade(in: domain)
        let lastDecade = data.lastDecade(in: domain), decades = SeriesDecades(shares.map(\.decade), for: domain)
        return chartCard(
            title: String(localized: "series.geography.trend.title",
                          defaultValue: "Regional emphasis over time"),
            caption: String(localized: "series.geography.trend.caption",
                            defaultValue: "Each decade’s volumes divided among the regions they cover. A volume spanning several regions splits evenly between them, so every decade totals 100%. Each volume counts in one decade, by the middle year it covers."),
            notes: [decades.holdYearsOutside ? PersonAnalyticsCopy.wholeDecadesNote(outside: domain) : nil,
                    lastDecade?.note(isScoped: scope.isNarrowed)].compactMap { $0 },
            inspector: ChartInspectorAdapters.regionTrendTable(shares),
            provenance: SeriesAnalyticsExport.geography(
                figureTitle: String(localized: "series.geography.trend.title",
                                    defaultValue: "Regional emphasis over time"),
                axisLabel: String(localized: "series.export.axis.regionTrend",
                                  defaultValue: "By coverage decade, share of volumes"),
                scopeLabel: scope.label, yearRange: yearStart...yearEnd,
                catalog: seriesCatalog, figure: .regionTrend, lastDecade: lastDecade,
                decadesAreCut: decades.holdYearsOutside),
            figureHeight: 280
        ) {
            Self.regionalEmphasisChart(shares, domain: domain)
        }
    }

    /// The trend chart itself: one band for each region over the decades, or one bar of the regions' shares where there's one
    /// decade (`SeriesDecades.isOne`). Static and internal so a test draws the chart the card shows.
    ///
    /// Every region has a row in every decade, a zero where it has no volume, so that the stack has no hole in it
    /// (`SeriesGeographyData.stacked(_:)`). VoiceOver is given the rows that the table lists.
    ///
    /// - Parameters:
    ///   - shares: `SeriesGeographyData.regionShareByDecade(in:)`'s rows.
    ///   - domain: The years chosen.
    static func regionalEmphasisChart(_ shares: [SeriesGeographyData.RegionDecadeShare],
                                      domain: ClosedRange<Int>) -> some View {
        let decades = SeriesDecades(shares.map(\.decade), for: domain)
        return Chart {
            ForEach(SeriesGeographyData.stacked(shares)) { point in
                SeriesDecadeChart.share(
                    point.share, of: point.decade,
                    x: String(localized: "series.geography.trend.x", defaultValue: "Coverage decade"),
                    y: String(localized: "series.geography.trend.y", defaultValue: "Share of volumes"), in: decades)
                .foregroundStyle(by: .value(
                    String(localized: "series.geography.region.legend", defaultValue: "Region"),
                    point.region.displayName
                ))
                .accessibilityLabel(Text(String(
                    localized: "series.geography.trend.a11y.label",
                    defaultValue: "\(point.region.displayName), \(String(point.decade))s"
                )))
                .accessibilityValue(Text(point.share, format: FloatingPointFormatStyle<Double>.Percent.percent.precision(.fractionLength(0))))
                .accessibilityHidden(point.share == 0)
            }
        }
        .chartForegroundStyleScale(domain: GeographicRegion.ordered.map(\.displayName))
        .chartXScale(domain: decades.axis)
        .chartYScale(domain: 0...1)
        .chartXAxis { SeriesDecadeChart.axis(decades) }
        .chartYAxis {
            AxisMarks(format: FloatingPointFormatStyle<Double>.Percent.percent.precision(.fractionLength(0)))
        }
        .chartXAxisLabel(String(localized: "series.geography.trend.x", defaultValue: "Coverage decade"))
        .chartYAxisLabel(String(localized: "series.geography.trend.y", defaultValue: "Share of volumes"))
        .chartStops([SeriesDecadeChart.stops(shares.map { (decade: $0.decade, name: $0.region.displayName, share: $0.share) }, in: decades)],
                    over: SeriesDecadeChart.years(decades))
        .seriesChartHeight(280)
    }

    // MARK: - Chart 2: Overall regional emphasis

    /// Bars of the volume-overlap count for each region.
    private var regionTotalsChart: some View {
        let data = data
        return chartCard(
            title: String(localized: "series.geography.totals.title",
                          defaultValue: "Overall regional emphasis"),
            caption: String(localized: "series.geography.totals.caption",
                            defaultValue: "How many volumes touch each region. A volume that covers several regions counts once in each, so these totals overlap."),
            inspector: ChartInspectorAdapters.regionTotalsTable(data.regionTotals),
            provenance: SeriesAnalyticsExport.geography(
                figureTitle: String(localized: "series.geography.totals.title",
                                    defaultValue: "Overall regional emphasis"),
                axisLabel: String(localized: "series.export.axis.regionTotals",
                                  defaultValue: "By region, across the whole span"),
                scopeLabel: scope.label, yearRange: nil, catalog: seriesCatalog, figure: .regionTotals),
            figureHeight: 260
        ) {
            Self.regionTotalsBars(data.regionTotals, hasLegend: !isCompactWidth)
        }
    }

    /// The bars themselves, one for each region with its name under it. Static and internal so a test draws the bars the card
    /// shows.
    ///
    /// - Parameters:
    ///   - totals: `SeriesGeographyData.regionTotals`.
    ///   - hasLegend: Whether the names stand in a legend too. On an iPhone it took four lines of the chart's 260 points, and
    ///     the names under the bars most of the rest: the tallest bar was 16 points high, with the axis's four numbers printed
    ///     over each other (row L176, the owner's answer 866).
    static func regionTotalsBars(_ totals: [SeriesGeographyData.RegionTotal], hasLegend: Bool) -> some View {
        Chart {
            ForEach(totals) { total in
                BarMark(
                    x: .value(
                        String(localized: "series.geography.totals.x", defaultValue: "Region"),
                        total.region.displayName
                    ),
                    y: .value(
                        String(localized: "series.geography.totals.y", defaultValue: "Volumes"),
                        total.volumeCount
                    )
                )
                .foregroundStyle(by: .value(
                    String(localized: "series.geography.region.legend", defaultValue: "Region"),
                    total.region.displayName
                ))
                .accessibilityLabel(Text(total.region.displayName))
                .accessibilityValue(Text(total.volumeCount, format: .number))
            }
        }
        .chartForegroundStyleScale(domain: GeographicRegion.ordered.map(\.displayName))
        .chartLegend(hasLegend ? .automatic : .hidden)
        .chartXAxis {
            AxisMarks { value in
                AxisValueLabel(orientation: .vertical)
                AxisTick()
            }
        }
        .chartXAxisLabel(String(localized: "series.geography.totals.x", defaultValue: "Region"))
        .chartYAxisLabel(String(localized: "series.geography.totals.y", defaultValue: "Volumes"))
        .seriesChartHeight(260)
    }

    // MARK: - Chart 3: Most-covered countries

    /// Horizontal bars of the most-tagged place tags, resolved to display names.
    private var topCountriesChart: some View {
        let data = data
        return chartCard(
            title: String(localized: "series.geography.countries.title",
                          defaultValue: "Most-covered countries"),
            caption: String(localized: "series.geography.countries.caption",
                            defaultValue: "The countries and other places tagged on the most volumes."),
            inspector: ChartInspectorAdapters.topCountriesTable(
                data.topCountries,
                displayName: { displayName(forSlug: $0) }
            ),
            provenance: SeriesAnalyticsExport.geography(
                figureTitle: String(localized: "series.geography.countries.title",
                                    defaultValue: "Most-covered countries"),
                axisLabel: String(localized: "series.export.axis.topCountries",
                                  defaultValue: "By country, volumes tagged"),
                scopeLabel: scope.label, yearRange: nil, catalog: seriesCatalog, figure: .topCountries),
            figureHeight: CGFloat(max(data.topCountries.count, 1)) * 24 + 40
        ) {
            Chart {
                ForEach(data.topCountries) { country in
                    BarMark(
                        x: .value(
                            String(localized: "series.geography.countries.x", defaultValue: "Volumes"),
                            country.volumeCount
                        ),
                        y: .value(
                            String(localized: "series.geography.countries.y", defaultValue: "Country"),
                            displayName(forSlug: country.slug)
                        )
                    )
                    .foregroundStyle(Color.accentColor)
                    .accessibilityLabel(Text(displayName(forSlug: country.slug)))
                    .accessibilityValue(Text(country.volumeCount, format: .number))
                }
            }
            .chartYAxis {
                AxisMarks(preset: .aligned) { value in
                    // The axis's own label holds the name column at the name's width and draws
                    // nothing: `CategoryAxisTitles` draws each name beside its bar, where iOS 27.2
                    // and macOS 27.2 drew the axis's half a row up (R5).
                    AxisValueLabel {
                        if let name = value.as(String.self) {
                            Text(name).hidden()
                        }
                    }
                }
            }
            .chartBackground { proxy in
                CategoryAxisTitles(chart: proxy,
                                   categories: data.topCountries.map { displayName(forSlug: $0.slug) },
                                   placement: .aligned) { name in
                    Text(name)
                }
            }
            .chartXAxisLabel(String(localized: "series.geography.countries.x", defaultValue: "Volumes"))
            .seriesChartHeight(CGFloat(max(data.topCountries.count, 1)) * 24 + 40)
        }
    }

    // MARK: - Caveats

    /// A footer stating the honest limits of the geographic metadata.
    private var caveats: some View {
        // The catalog's own counts, whatever the scope: a scope's were called "27 of the 27 cataloged volumes" (row L176).
        let catalog = scope.isNarrowed ? SeriesGeographyData(entries: entries, placeRegions: placeRegions) : data
        return VStack(alignment: .leading, spacing: 6) {
            Text(String(localized: "series.geography.caveats.title", defaultValue: "About these figures"))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            if let label = scope.label {
                Text(SeriesAnalyticsCopy.scopeLine(label))
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            // R-3: the ratio is the data's own `volumesWithAnyRegion` over `totalVolumes`. Worded
            // as what it measures — a tag that MAPS to a region — not "carries a place tag".
            Text(CountCopy.phrase(catalog.volumesWithAnyRegion,
                                  one: String(localized: "series.geography.caveats.body.v2.one",
                                              defaultValue: "Place tags are editorial tags on the volume, not on the document. A volume touches a region if it carries a place tag that maps to that region. These are volume counts, not document counts, and a volume commonly spans several regions. The stacked chart splits each volume across its regions. A volume covering three regions contributes a third to each, so every decade totals 100%%. The overall bars work differently: they count a multi-region volume once in every region it touches. Regions roughly follow the State Department’s six current regional bureaus, with dependencies and territories folded into “Other.” %1$@ of %2$@ carries a place tag that maps to a region. These figures cover the volumes the app currently catalogs, so the newest volumes may not appear yet."),
                                  many: String(localized: "series.geography.caveats.body.v2.many",
                                               defaultValue: "Place tags are editorial tags on the volume, not on the document. A volume touches a region if it carries a place tag that maps to that region. These are volume counts, not document counts, and a volume commonly spans several regions. The stacked chart splits each volume across its regions. A volume covering three regions contributes a third to each, so every decade totals 100%%. The overall bars work differently: they count a multi-region volume once in every region it touches. Regions roughly follow the State Department’s six current regional bureaus, with dependencies and territories folded into “Other.” %1$@ of %2$@ carry a place tag that maps to a region. These figures cover the volumes the app currently catalogs, so the newest volumes may not appear yet."),
                                  then: [CountCopy.phrase(catalog.totalVolumes,
                                                          one: String(localized: "series.geography.caveats.volumes.one",
                                                                      defaultValue: "the %@ cataloged volume"),
                                                          many: String(localized: "series.geography.caveats.volumes.many",
                                                                       defaultValue: "the %@ cataloged volumes"))]))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 4)
    }

    // MARK: - Empty state

    /// Neutral state shown when no manifest entries or no place-region map are
    /// available (e.g. `AppState` absent). Never a crash.
    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(SeriesAnalyticsCopy.noDataTitle(.geography))
                .font(.headline)
            Text(SeriesAnalyticsCopy.noData(.geography))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 12)
    }

    // MARK: - Chart card

    /// A titled, captioned container for a single chart, keeping the three
    /// sections visually consistent (mirrors the SA-1b dashboard card). When
    /// `inspector` is non-nil, the header gains a trailing "View as table" button
    /// that opens the data pop-up.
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
        notes: [String] = [],
        inspector: ChartInspectorData?,
        provenance: AnalyticsProvenance,
        figureHeight: CGFloat = 300,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        SeriesChartCard(
            title: title,
            caption: caption,
            notes: notes,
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
