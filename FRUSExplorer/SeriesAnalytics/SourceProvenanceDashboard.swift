// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import SwiftData
import Charts

// MARK: - SourceProvenanceDashboard

/// The live "Archival Sourcing Over Time" dashboard rendered inside the Research
/// Guide (Series Analytics SA-3b) — the third "About the Series" dashboard, after
/// Production & Timeliness (SA-1b) and Geographic Emphasis (SA-2).
///
/// It reads the bundled `source-provenance-index.json` aggregate through
/// `AppState.sourceProvenanceStore`, derives a pure `SourceProvenanceData`, and
/// renders three Swift Charts telling the sourcing story of the FRUS series: how
/// the archival base shifted from the near-total dominance of the State
/// Department's Central Decimal File in the 1900s–1930s, through the 1950s
/// appearance of bureau lot files and presidential libraries and the 1960s'
/// Subject-Numeric File, to the 1970s preponderance of presidential-library
/// material beside the Central Foreign Policy File.
/// Everything is derived from the bundled aggregate, so it renders offline, with
/// zero index, mid-onboarding.
///
/// The pre-1900 retrospective-compilation decades are floored out of the trend by
/// `SourceProvenanceData` (they are tiny buckets, almost entirely unclassified) and
/// disclosed in the caveats.
///
/// `AppState` is read as an *optional* environment value (the defensive pattern
/// Prep-A established and SA-1b/SA-2 followed): an absent environment degrades to a
/// neutral empty state rather than trapping.
///
/// Version history:
///   1.0 — Analytics SA-3b: initial implementation
///   1.1 — Analytics SA (x-axis bounds): bounded coverage x-domain (1861–1993) on
///          the provenance-mix and density charts plus an editable year-range bar
///   1.2 — Analytics SA (series chart refinements): no-comma decade x-axes on the
///          provenance-mix and density charts
///   1.3 — Analytics SA (chart table inspector): each chart card gains a "View as
///          table" button opening a `ChartDataInspectorView` pop-up
///   1.4 — Session 3 / #236: category include/exclude filter (per-category menu +
///          "Hide Other / Unclassified" shortcut) with shares renormalized exactly
///          over the shown categories; a filter caveat discloses the re-basing;
///          `chartCard` delegates to the shared `SeriesChartCard`
///   1.5 — Session 3 review: per-category rows are menu `Toggle`s so shown/hidden
///          state is voiced (the icon-swapped Buttons read identically under
///          VoiceOver); the last shown category's items disable instead of the tap
///          silently dead-ending
///   1.6 — Session 2026-08-08 (#267): the subseries scope bar the other three "About the
///          Series" dashboards already carry. Session 3 withheld it because the bundled
///          aggregate was decade × category and a scope would have had to be approximated;
///          schema 2 adds the per-volume table, so the narrowing is now exact. The bar is
///          still withheld — not approximated — if the artifact lacks that table
///   1.7 — Session 2026-08-09 (#795): a cross-link into Archival Analytics — the #765 D-1
///          rider. macOS only; the iOS arm is withheld because this dashboard also renders
///          inside the mid-onboarding `WhileIndexingSheet`, where it would be a sheet over
///          a sheet during the first index (see `archivalAnalyticsLink`)
///   1.8 — Session 2026-08-11: #835 — the `TopCollectionsCard` narrative layer, and #798's
///         iOS arm of the cross-link, withheld mid-onboarding through a threaded
///         `presentationContext` and presented locally rather than through the tab shell
///   1.9 — 2026-09-30: #1483 — the trend's AreaMark names its value "Share of source notes",
///         the axis's text under the same key
///   1.10 — 2026-10-02 (#1543, landing round 2): the two charts take their colours from
///         `provenanceCategoryColorScale()`, declared at the foot of this file, instead of Swift
///         Charts' seven-colour cycle by position
///   1.11 — 2026-10-02 (#1543, landing round 3): the trend chart is `provenanceMixChart(_:domain:)`,
///         static so a test draws it, over rows that give every category a point in every decade;
///         the rows added for that are hidden from VoiceOver
///   1.12 — 2026-12-06 (row L118, the owner's answer 261): the exports pass the artifact's own count and
///         day (`SourceProvenanceData.seriesCount`), which their corpus line names once, where they passed
///         the scope's volumes with source notes as the series' and the stamp for a second line
///   1.13 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   1.14 — 2026-12-23 (row L176, the owner's answer 839): a scope whose volumes print no source notes says so and keeps
///         its menu, where the page said that its data was unavailable and took the menu away. And a line under the chart by
///         decade, and in its files, says how many volumes the last decade has until it has five (`LastDecade`, answer 865)
///   1.15 — 2026-12-23 (row L176, the owner's answer 866): both charts by decade draw every decade that the years chosen
///         touch, and say so where the reader's own years cut one (`SeriesDecades`); and where there's one decade the
///         first draws a bar, where it was blank. The caption over the kinds of collection says "the whole series" of the
///         Central Decimal File's lead alone, where it said it of the count under any scope
///   1.16 — 2026-12-29 (row L188, #2401): VoiceOver stops at each decade of both charts by decade, and hears its parts from
///         the largest, or its source notes; and the categories' menu has one arrow on the Mac
struct SourceProvenanceDashboard: View {

    /// Optional so a missing environment yields a neutral empty state instead of
    /// a trap. Both live presentation paths (the onboarding sheet and the
    /// standalone Research Guide) inject `AppState` at the scene root, so this
    /// normally resolves; the optionality is purely defensive.
    @Environment(AppState.self) private var appState: AppState?

    /// Compact-width detection for the year-range bar (drops its label on iPhone).
    /// Resolves to `.regular` on macOS, so `isCompactWidth` is `false` there.
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    /// This scene, so a collection record opened from the card addresses the window the reader is
    /// in (#338). Absent on macOS and in the guide's own containers, where `.anyWindow` is right.
    @Environment(\.sceneID) private var sceneID

    /// This scene's model context, only for handing its container to the Archival Analytics sheet
    /// — which a sheet does not reliably inherit (#798).
    @Environment(\.modelContext) private var modelContext

    /// Closes the guide behind a navigation that lands on another surface (#798).
    @Environment(\.dismiss) private var dismiss

    #if os(macOS)
    /// Opens the Archival Analytics window from the #795 cross-link. macOS-only, because
    /// `OpenWindowAction.fronting(id:)` is itself declared inside `#if os(macOS)`.
    @Environment(\.openWindow) private var openWindow
    #endif

    /// This dashboard's default upper year — its time-series charts are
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

    /// Provenance categories hidden from the mix + composition charts (#236). Shares
    /// renormalize over the shown categories. `@State`, resets per visit.
    @State private var hiddenCategories: Set<SourceProvenanceCategory> = []

    /// The active subseries scope (#267). `@State`, resets per visit like the sibling
    /// dashboards — re-opening on a stale narrowed scope would misrepresent the series.
    @State private var scope = SeriesScope.whole

    /// Whether the guide is read mid-onboarding, which withholds the iOS door into Archival
    /// Analytics (#798, owner decision (a)). Defaulted, so the macOS window and any future caller
    /// keep today's behaviour.
    var presentationContext: IndexingEducationView.PresentationContext = .standalone

    /// Whether the iOS Archival Analytics sheet is up (#798).
    @State private var showsArchivalAnalytics = false

    /// The collection record whose detail sheet is up, set by a Top-collections row (#835).
    @State private var collectionDetail: AuthorityCollectionRecord?

    /// The manifest entries the scope bar derives its subseries menu from: the diff's known set
    /// when a live refresh has happened, else the bundled set, else empty.
    private var entries: [VolumeManifestEntry] {
        guard let store = appState?.manifestStore else { return [] }
        return store.catalogueEntries
    }

    /// The pure derivation driving every chart, over the in-scope volumes (empty/zeroed when
    /// `AppState` or the resource is absent).
    private var data: SourceProvenanceData {
        SourceProvenanceData(index: appState?.sourceProvenanceStore.index,
                             scopeVolumeIds: scope.volumeIds)
    }

    /// Whether the bundled file was read, whatever the scope holds: the guard for the "no data" state. It asked the scope's
    /// own rows, so a reader who chose the volumes of a year before 1907, which print no source notes, was told that the data
    /// was unavailable, and lost the scope menu that brings the rest back (row L176).
    private var indexHasData: Bool {
        !(appState?.sourceProvenanceStore.index?.byDecade.isEmpty ?? true)
    }

    /// `true` on compact-width (iPhone); always `false` on macOS / regular-width.
    private var isCompactWidth: Bool { horizontalSizeClass == .compact }

    /// `true` when the range has been narrowed away from its `1861…1993` default.
    private var isCustomRange: Bool {
        yearStart != SeriesChartKind.floorYear || yearEnd != Self.defaultEnd
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            if !indexHasData {
                emptyState
            } else {
                intro
                // Withheld rather than approximated when the artifact predates #267's
                // per-volume table — the Session-3 position, kept as the fallback.
                if data.supportsVolumeScope {
                    SeriesScopeBar(entries: entries, scope: $scope, onReset: {
                        yearStart = SeriesChartKind.floorYear
                        yearEnd = Self.defaultEnd
                    },
                    // The bar's Topic-index door leaves the guide for the Browse tab, so the
                    // guide sheet has to close behind it (#1274) — read here rather than in
                    // the bar, where on macOS it would close the guide WINDOW.
                    onNavigateAway: { dismiss() })
                }
                yearRangeBar
                if data.shareByDecade.isEmpty {
                    noNotesInScope
                } else {
                    categoryFilterBar
                    mixOverTimeChart
                    compositionChart
                    densityChart
                    TopCollectionsCard(entries: entries, scope: scope,
                                       yearStart: yearStart, yearEnd: yearEnd,
                                       isOnboarding: presentationContext == .onboarding,
                                       onOpenCollection: appState == nil ? nil : { collectionDetail = $0 })
                    archivalAnalyticsLink
                    caveats
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .sheet(item: $inspectorData) { ChartDataInspectorView(data: $0) }
        // Guarded on AppState: `CollectionDetailView` declares a NON-optional
        // `@Environment(AppState.self)`, which traps on DECLARATION, and this page holds it
        // optionally by design. #844 is the crash this shape prevents.
        .sheet(item: $collectionDetail) { record in
            if let appState {
                CollectionDetailSheet(record: record)
                    // Applied BEFORE the environment modifiers, which erase the concrete type.
                    // Without it a Browse hand-off dismisses the record and leaves the GUIDE
                    // sitting over the surface that just navigated — the #844 shape, which the
                    // AppState guard three lines up already protects against in its other form.
                    .onNavigateAwayFromCollection {
                        #if os(iOS)
                        collectionDetail = nil
                        dismiss()
                        #endif
                    }
                    .environment(appState)
                    .environment(\.sceneID, sceneID ?? .anyWindow)
            }
        }
        #if os(iOS)
        // Presented HERE, not through the hand-off: on iOS this page is itself a sheet inside the
        // tab shell, and the shell cannot present a second one while presenting this. The three
        // injections match `MainTabView.archivalSheet`. `onNavigateAway` closes the guide too —
        // otherwise a Browse hand-off from a collection record lands underneath it and nothing
        // appears to happen, the shape #844 fixed one level up.
        .sheet(isPresented: $showsArchivalAnalytics) {
            if let appState {
                // The scope travels with the reader. Opening the instrument unscoped would
                // discard the very narrowing the card above it describes, and #833's
                // `initialScope:` exists precisely so a caller can hand one over. An empty set
                // means "whole series", which is what `SeriesScope.whole` should become.
                ArchivalAnalyticsView(
                    initialScope: ArchivalScopeRequest(
                        volumeIds: scope.volumeIds ?? [],
                        label: scope.label ?? String(localized: "series.provenance.scope.whole",
                                                     defaultValue: "Whole series")),
                    onNavigateAway: {
                        showsArchivalAnalytics = false
                        dismiss()
                    })
                .environment(appState)
                .modelContainer(modelContext.container)
                .environment(\.sceneID, sceneID ?? .anyWindow)
                .statusBarHidden(false)
            }
        }
        #endif
        .seriesExportPresentation(exportBox)
    }

    // MARK: - Intro

    /// A short framing paragraph above the charts.
    private var intro: some View {
        Text(String(localized: "series.provenance.intro",
                    defaultValue: "Where did the editors of Foreign Relations of the United States find the documents they published? Since the early 20th century, nearly every document carries a source note naming the archival file it came from. These charts read those notes across the whole series to trace how its archival provenance changed. The State Department’s central files predominated until bureau lot files and presidential libraries appeared after World War II. Modern volumes draw on a much wider range of sources."))
            .font(.callout)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: - Year-range bar

    /// The editable start/end year filter above the charts, reusing the shared
    /// `AnalyticsYearRangeBar`. Both coverage-valued charts (mix + density) honour
    /// it; the categorical composition bars are unaffected. Provenance data floors
    /// at 1900, so the 1861–1900 span of the axis is honestly empty.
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
            }
        )
    }

    // MARK: - Category filter

    /// A compact menu to hide provenance categories (the only narrowing the
    /// decade × category aggregate supports). Offers a one-tap "Hide Other
    /// Sources" — the most common narrowing — plus a per-category checklist.
    /// At least one category must stay shown, so the charts never blank.
    private var categoryFilterBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "line.3.horizontal.decrease.circle")
                .foregroundStyle(.secondary)
                .font(.caption)
            Menu {
                Button {
                    toggleCategory(.unrecognized)
                } label: {
                    Label(hiddenCategories.contains(.unrecognized)
                          ? String(localized: "series.provenance.filter.showOther", defaultValue: "Show Other Sources")
                          : String(localized: "series.provenance.filter.hideOther", defaultValue: "Hide Other Sources"),
                          systemImage: hiddenCategories.contains(.unrecognized) ? "eye" : "eye.slash")
                }
                .disabled(isLastShownCategory(.unrecognized))
                Divider()
                ForEach(SourceProvenanceCategory.ordered, id: \.self) { category in
                    // A menu Toggle renders the native checkmark AND announces its
                    // on/off state to VoiceOver — an icon-swapped Button label would
                    // read identically shown or hidden (Session 3 review).
                    Toggle(isOn: Binding(
                        get: { !hiddenCategories.contains(category) },
                        set: { _ in toggleCategory(category) }
                    )) {
                        Text(category.displayName)
                    }
                    // The last shown category cannot be hidden (the charts would
                    // blank); a disabled item is dimmed and voiced as such, instead
                    // of the tap silently dead-ending.
                    .disabled(isLastShownCategory(category))
                }
                if !hiddenCategories.isEmpty {
                    Divider()
                    Button {
                        hiddenCategories.removeAll()
                    } label: {
                        Label(String(localized: "series.provenance.filter.showAll", defaultValue: "Show all categories"),
                              systemImage: "eye")
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(hiddenCategories.isEmpty
                         ? String(localized: "series.provenance.filter.label", defaultValue: "Categories: all")
                         : String(format: String(localized: "series.provenance.filter.label.count %lld",
                                                  defaultValue: "Categories: %lld shown"),
                                  Int64(SourceProvenanceCategory.ordered.count - hiddenCategories.count)))
                        .font(.caption)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption2)
                }
            }
            .menuIndicator(.hidden)
            .accessibilityLabel(String(localized: "series.provenance.filter.a11y",
                                       defaultValue: "Provenance categories shown"))
            .accessibilityValue(hiddenCategories.isEmpty
                                ? String(localized: "series.provenance.filter.a11y.all", defaultValue: "All shown")
                                // The total is the enum's count, not a literal (#1543: the text
                                // carried the number ten itself while there were ten categories).
                                : String(format: String(localized: "series.provenance.filter.a11y.count %lld %lld",
                                                        defaultValue: "%1$lld of %2$lld shown"),
                                         Int64(SourceProvenanceCategory.ordered.count - hiddenCategories.count),
                                         Int64(SourceProvenanceCategory.ordered.count)))
            Spacer()
        }
        .padding(.horizontal)
        .padding(.vertical, 6)
    }

    /// Toggles a category's hidden state, but never hides the last shown category
    /// (that would blank the charts with no way back except this menu). The UI
    /// communicates the constraint by disabling the last shown item
    /// (`isLastShownCategory(_:)`); this guard is the state-level backstop.
    private func toggleCategory(_ category: SourceProvenanceCategory) {
        if hiddenCategories.contains(category) {
            hiddenCategories.remove(category)
        } else if hiddenCategories.count < SourceProvenanceCategory.ordered.count - 1 {
            hiddenCategories.insert(category)
        }
    }

    /// `true` when `category` is the only category still shown — the one item the
    /// filter refuses to hide. Drives `.disabled` on its menu item so the constraint
    /// is dimmed and voiced rather than a silent dead-end tap.
    private func isLastShownCategory(_ category: SourceProvenanceCategory) -> Bool {
        !hiddenCategories.contains(category)
            && hiddenCategories.count == SourceProvenanceCategory.ordered.count - 1
    }

    // MARK: - Export provenance

    /// This dashboard's methods statement, shared by its three charts.
    ///
    /// The hidden-category list is the part that matters: hiding a category **re-bases every
    /// share** over what is left (#236), so a table exported under a filter is not a table of
    /// shares of all source notes, and only the preamble can say so.
    ///
    /// - Parameters:
    ///   - lastDecade: For the chart of shares by decade, the last one it draws. Its files say how many volumes that has,
    ///     where they are few.
    ///   - decadesAreCut: Whether a decade the chart draws holds years outside those chosen, which its files then say.
    private func provenanceStatement(figureTitle: String, axisLabel: String, yearRange: ClosedRange<Int>?,
                                     figure: SeriesAnalyticsExport.Figure,
                                     lastDecade: LastDecade? = nil, decadesAreCut: Bool = false) -> AnalyticsProvenance {
        SeriesAnalyticsExport.provenance(
            figureTitle: figureTitle,
            axisLabel: axisLabel,
            scopeLabel: scope.label,
            yearRange: yearRange,
            counted: data.seriesCount,
            noteCount: data.totalSourceNotes,
            hiddenCategories: hiddenCategories.map(\.displayName), figure: figure, lastDecade: lastDecade,
            decadesAreCut: decadesAreCut)
    }

    // MARK: - Chart 1: Provenance mix over time (stacked area, the anchor)

    /// Stacked area of each provenance category's share of a decade's source
    /// notes, over coverage decades from 1900. The anchor chart.
    private var mixOverTimeChart: some View {
        let domain = effectiveDomain(userStart: yearStart, userEnd: yearEnd, kind: .coverage)
        let data = self.data
        let shares = data.shareByDecade(in: domain, excluding: hiddenCategories)
        let lastDecade = data.lastDecade(in: domain), decades = SeriesDecades(shares.map(\.decade), for: domain)
        return chartCard(
            title: String(localized: "series.provenance.trend.title",
                          defaultValue: "Archival provenance over time"),
            caption: String(localized: "series.provenance.trend.caption",
                            defaultValue: "Each decade’s source notes divided among the archival collections they cite, so every decade totals 100%. Each volume counts in one decade, by the middle year it covers. The trend begins in 1900 because earlier volumes carry no archival source notes."),
            notes: [decades.holdYearsOutside ? PersonAnalyticsCopy.wholeDecadesNote(outside: domain) : nil,
                    lastDecade?.note(isScoped: scope.isNarrowed)].compactMap { $0 },
            inspector: ChartInspectorAdapters.provenanceMixTable(shares),
            provenance: provenanceStatement(
                figureTitle: String(localized: "series.provenance.trend.title",
                                    defaultValue: "Archival provenance over time"),
                axisLabel: String(localized: "series.export.axis.provenanceMix",
                                  defaultValue: "By coverage decade, share of source notes"),
                yearRange: domain.lowerBound...domain.upperBound, figure: .provenanceTrend, lastDecade: lastDecade,
                decadesAreCut: decades.holdYearsOutside),
            figureHeight: 300
        ) {
            Self.provenanceMixChart(shares, domain: domain)
        }
    }

    /// The trend chart itself: one stacked band per category over the coverage decades, or one stacked
    /// bar where there's one decade (`SeriesDecades.isOne`). Static and internal so a test draws the
    /// chart the card shows.
    ///
    /// `shares` holds a row for every shown category in every decade, zero where the category has
    /// no notes, which is what closes the stack: a band with no point in the decade before its
    /// first notes began as a vertical edge and left a white wedge under the bands above it
    /// (`SourceProvenanceData.shareByDecade`). The zero rows are drawn and not read out: VoiceOver
    /// stops once at each decade, and hears its parts from the largest (`SeriesDecadeChart.stops(_:in:)`).
    ///
    /// - Parameters:
    ///   - shares: `SourceProvenanceData.shareByDecade(in:excluding:)`'s rows.
    ///   - domain: The coverage years the x axis spans.
    static func provenanceMixChart(_ shares: [SourceProvenanceData.CategoryDecadeShare],
                                   domain: ClosedRange<Int>) -> some View {
        let decades = SeriesDecades(shares.map(\.decade), for: domain)
        return Chart {
            ForEach(shares) { point in
                SeriesDecadeChart.share(
                    point.share, of: point.decade,
                    x: String(localized: "series.provenance.trend.x", defaultValue: "Coverage decade"),
                    y: String(localized: "series.provenance.trend.y", defaultValue: "Share of source notes"), in: decades)
                .foregroundStyle(by: .value(
                    String(localized: "series.provenance.category.legend", defaultValue: "Provenance"),
                    point.category.displayName
                ))
            }
        }
        .provenanceCategoryColorScale()
        .chartXScale(domain: decades.axis)
        .chartYScale(domain: 0...1)
        .chartXAxis { SeriesDecadeChart.axis(decades) }
        .chartYAxis {
            AxisMarks(format: FloatingPointFormatStyle<Double>.Percent.percent.precision(.fractionLength(0)))
        }
        .chartXAxisLabel(String(localized: "series.provenance.trend.x", defaultValue: "Coverage decade"))
        .chartYAxisLabel(String(localized: "series.provenance.trend.y", defaultValue: "Share of source notes"))
        .chartStops([SeriesDecadeChart.stops(shares.map { (decade: $0.decade, name: $0.category.displayName, share: $0.share) }, in: decades)],
                    byDecade: true)
        .seriesChartHeight(300)
    }

    // MARK: - Chart 2: Overall provenance composition

    /// Bars of the total note count for each provenance category across the shown
    /// decades.
    private var compositionChart: some View {
        let composition = data.overallComposition(excluding: hiddenCategories)
        return chartCard(
            title: String(localized: "series.provenance.composition.title",
                          defaultValue: "Overall provenance composition"),
            caption: String(localized: "series.provenance.composition.caption",
                            defaultValue: "How many source notes, from 1900 on, cite each kind of archival collection. In the whole series, the Central Decimal File dwarfs the rest. Most published FRUS documents came from the State Department’s various central filing systems, but recent volumes draw from presidential records and other kinds of federal record collections."),
            inspector: ChartInspectorAdapters.compositionTable(composition),
            provenance: provenanceStatement(
                figureTitle: String(localized: "series.provenance.composition.title",
                                    defaultValue: "Overall provenance composition"),
                axisLabel: String(localized: "series.export.axis.composition",
                                  defaultValue: "By provenance, across the whole span"),
                yearRange: nil, figure: .composition),
            figureHeight: 300
        ) {
            Chart {
                ForEach(composition) { item in
                    BarMark(
                        // The name under the bar, upright in a chart 300 points tall: the short one where there is one.
                        x: .value(
                            String(localized: "series.provenance.composition.x", defaultValue: "Provenance"),
                            item.category.shortName
                        ),
                        y: .value(
                            String(localized: "series.provenance.composition.y", defaultValue: "Source notes"),
                            item.noteCount
                        )
                    )
                    .foregroundStyle(by: .value(
                        String(localized: "series.provenance.category.legend", defaultValue: "Provenance"),
                        item.category.displayName
                    ))
                    .accessibilityLabel(Text(item.category.displayName))
                    .accessibilityValue(Text(item.noteCount, format: .number))
                }
            }
            .provenanceCategoryColorScale()
            .chartLegend(.hidden)
            .chartXAxis {
                AxisMarks { value in
                    AxisValueLabel(orientation: .vertical)
                    AxisTick()
                }
            }
            .chartXAxisLabel(String(localized: "series.provenance.composition.x", defaultValue: "Provenance"))
            .chartYAxisLabel(String(localized: "series.provenance.composition.y", defaultValue: "Source notes"))
            .seriesChartHeight(300)
        }
    }

    // MARK: - Chart 3: The documentary base by decade

    /// Bars of the total source-note count per shown decade — the density context
    /// behind the shares (a 1970s share sits on far fewer notes than a 1940s one).
    private var densityChart: some View {
        let domain = effectiveDomain(userStart: yearStart, userEnd: yearEnd, kind: .coverage)
        let density = data.notesByDecade(in: domain)
        let decades = SeriesDecades(density.map(\.decade), for: domain)
        return chartCard(
            title: String(localized: "series.provenance.density.title",
                          defaultValue: "The documentary base by decade"),
            caption: String(localized: "series.provenance.density.caption",
                            defaultValue: "How many source notes each decade contributes. These are the counts behind the shares above. The 1940s carry the deepest base. Volumes covering the 1970s, 1980s, and 1990s are still in production, so those decades will grow as new volumes are released."),
            notes: decades.holdYearsOutside ? [PersonAnalyticsCopy.wholeDecadesNote(outside: domain)] : [],
            inspector: ChartInspectorAdapters.densityTable(density),
            provenance: provenanceStatement(
                figureTitle: String(localized: "series.provenance.density.title",
                                    defaultValue: "The documentary base by decade"),
                axisLabel: String(localized: "series.export.axis.density",
                                  defaultValue: "By coverage decade, source notes"),
                yearRange: domain.lowerBound...domain.upperBound, figure: .density, decadesAreCut: decades.holdYearsOutside),
            figureHeight: 240
        ) {
            Chart {
                ForEach(density) { item in
                    SeriesDecadeChart.count(
                        item.totalNotes, of: item.decade,
                        x: String(localized: "series.provenance.density.x", defaultValue: "Coverage decade"),
                        y: String(localized: "series.provenance.density.y", defaultValue: "Source notes"), in: decades)
                    .foregroundStyle(Color.accentColor)
                }
            }
            .chartXScale(domain: decades.barAxis)
            .chartXAxis { SeriesDecadeChart.axis(decades) }
            .chartXAxisLabel(String(localized: "series.provenance.density.x", defaultValue: "Coverage decade"))
            .chartYAxisLabel(String(localized: "series.provenance.density.y", defaultValue: "Source notes"))
            .chartStops([ChartStop.stops(over: SeriesDecadeChart.years(decades), byDecade: true) { years in
                density.first { years.contains($0.decade) }.map { ArchivalCounts.sourceNotes($0.totalNotes) }
            }], byDecade: true)
            .seriesChartHeight(240)
        }
    }

    // MARK: - Cross-link

    /// The #795 rider: a pointer from this dashboard's eleven provenance *categories* to the named
    /// collections behind them.
    ///
    /// **On iOS it is withheld mid-onboarding** (#798, owner decision (a)). The Mac has no
    /// onboarding path for this page, so its arm is unconditional; on iOS the page also renders
    /// inside `WhileIndexingSheet`, where the door would present a sheet over a sheet while the
    /// first index is still building. `presentationContext` is threaded from
    /// `IndexingEducationView` for exactly this decision.
    ///
    /// The iOS sheet is presented **locally** rather than through `AppState.openArchivalScope`:
    /// that hand-off is consumed by `MainTabView`'s own presenter, and on iOS this page is itself
    /// a sheet inside that shell — so the shell would be asked to present a second sheet while
    /// already presenting one. The three environment injections a sheet does not inherit are made
    /// here, as `MainTabView.archivalSheet` makes them.
    @ViewBuilder
    private var archivalAnalyticsLink: some View {
        #if os(iOS)
        if presentationContext == .standalone {
            VStack(alignment: .leading, spacing: 4) {
                Button {
                    showsArchivalAnalytics = true
                } label: {
                    Label(String(localized: "series.provenance.archivalLink",
                                 defaultValue: "Open Archival Analytics"),
                          systemImage: "archivebox")
                }
                Text(String(localized: "series.provenance.archivalLink.detail.v2",
                            defaultValue: "This dashboard groups source notes into eleven broad categories. Archival Analytics names the individual collections inside them, ranks them era by era, and shows which ones the same volumes drew on together."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 4)
        }
        #endif
        #if os(macOS)
        VStack(alignment: .leading, spacing: 4) {
            Button {
                // `nil`, not a host: this dashboard is not a document window, so there is no
                // provenance to inherit — the same reason the menu-bar Analytics menu clears it.
                appState?.bindTool(.archivalAnalytics, to: nil)
                openWindow.fronting(id: "frus.archivalAnalytics")
            } label: {
                Label(String(localized: "series.provenance.archivalLink",
                             defaultValue: "Open Archival Analytics"),
                      systemImage: "archivebox")
            }
            Text(String(localized: "series.provenance.archivalLink.detail.v2",
                        defaultValue: "This dashboard groups source notes into eleven broad categories. Archival Analytics names the individual collections inside them, ranks them era by era, and shows which ones the same volumes drew on together."))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 4)
        #endif
    }

    // MARK: - Caveats

    /// A footer stating the honest limits of the provenance metadata.
    private var caveats: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(String(localized: "series.provenance.caveats.title", defaultValue: "About these figures"))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            if !hiddenCategories.isEmpty {
                // New key (.v2): the zero-decade sentence changed this string's meaning
                // when the review pass made gap decades collapse to zero (1.5).
                Text(String(localized: "series.provenance.caveats.filtered.v2",
                            defaultValue: "Some categories are hidden. Each share is of the kinds still shown, not of all source notes. A decade with none of those kinds shows as zero. Use the Categories menu above to show them all."))
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            // R-3: "covered of cataloged" is `data.volumesCovered` over the bundled manifest's
            // count — a ratio that must be RE-MEASURED at each release, which a literal cannot be.
            // New key (.v3, #1543): the central-files sentences changed meaning. The category
            // the old text said covered the 1963–1973 file never held it.
            Text(CountCopy.phrase(entries.count,
                                  one: String(localized: "series.provenance.caveats.body.v3.one",
                                              defaultValue: "These figures come from parsing each document’s source note, the citation naming where its archival original was found. They are not drawn from a catalog of the archives. “Other Sources” means a citation the parser could not classify, not a missing source note. Coverage spans %2$@ of the %1$@ cataloged volume. Pre-1900 volumes are largely published diplomatic correspondence with no archival source notes, so the trend begins around 1900. The categories follow State Department filing practice. Between 1906 and 1910, the Department used a case-based Numerical File. After 1910, it adopted a classification-based Central Decimal File that persisted (with incremental revisions) until January 1963. The Subject-Numeric File replaced the decimal file in February 1963 and ran through 1973, and the Central Foreign Policy File followed from July 1973. A citation to the central files is placed by what it gives: a decimal file number, a Subject-Numeric file designation or its block of years, or the Central Foreign Policy File’s name or a film number. Lot files were kept by individual bureaus, offices, and posts. Presidential libraries hold the White House records that dominate modern volumes. Remember that these counts show where FRUS editors found the documents they selected for publication. That is an editorial and archival signal, not a full census of the underlying archives."),
                                  many: String(localized: "series.provenance.caveats.body.v3.many",
                                               defaultValue: "These figures come from parsing each document’s source note, the citation naming where its archival original was found. They are not drawn from a catalog of the archives. “Other Sources” means a citation the parser could not classify, not a missing source note. Coverage spans %2$@ of the %1$@ cataloged volumes. Pre-1900 volumes are largely published diplomatic correspondence with no archival source notes, so the trend begins around 1900. The categories follow State Department filing practice. Between 1906 and 1910, the Department used a case-based Numerical File. After 1910, it adopted a classification-based Central Decimal File that persisted (with incremental revisions) until January 1963. The Subject-Numeric File replaced the decimal file in February 1963 and ran through 1973, and the Central Foreign Policy File followed from July 1973. A citation to the central files is placed by what it gives: a decimal file number, a Subject-Numeric file designation or its block of years, or the Central Foreign Policy File’s name or a film number. Lot files were kept by individual bureaus, offices, and posts. Presidential libraries hold the White House records that dominate modern volumes. Remember that these counts show where FRUS editors found the documents they selected for publication. That is an editorial and archival signal, not a full census of the underlying archives."),
                                  then: [data.volumesCovered.formatted()]))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 4)
    }

    // MARK: - Empty state

    /// Shown in place of the charts where no volume in the scope prints a source note, with the scope and the years still
    /// above it, as the page about administrations keeps them.
    private var noNotesInScope: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(String(localized: "series.provenance.scopeEmpty.title", defaultValue: "No Source Notes in This Scope"))
                .font(.headline)
            Text(String(localized: "series.provenance.scopeEmpty.message",
                        defaultValue: "No volume in this scope prints source notes. The volumes for 1906 and earlier have none. Choose another scope above."))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 12)
    }

    /// Neutral state shown when no provenance aggregate is available (e.g.
    /// `AppState` absent or the resource missing). Never a crash.
    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(SeriesAnalyticsCopy.noDataTitle(.sourceNotes))
                .font(.headline)
            Text(SeriesAnalyticsCopy.noData(.sourceNotes))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 12)
    }

    // MARK: - Chart card

    /// A titled, captioned container for a single chart, keeping the three
    /// sections visually consistent (mirrors the SA-1b/SA-2 dashboard card). When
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

// MARK: - The provenance colour scale (#1543)

extension SourceProvenanceCategory {

    /// The colour every provenance chart draws this category in.
    ///
    /// Until #1543 the charts gave Swift Charts a domain and no range, so each category took the
    /// default cycle's colour for its POSITION: blue, green, orange, purple, red, teal, yellow,
    /// then blue again. (Measured on macOS 27.0 and an iOS 26.4 simulator, in light and dark: the
    /// sixth is `Color.teal`, not `.cyan`.) Seven colours for ten categories already drew three
    /// pairs alike, and an eleventh category in second place moved every later one a slot: the
    /// Central Decimal File's twin became Named File Series, a visible band of the same blue.
    ///
    /// So the colours are stated. The ten categories the charts had before the Subject-Numeric
    /// File keep exactly the colour the cycle gave them then, by their position among those ten,
    /// and the Subject-Numeric File takes brown, which the cycle never uses. Brown rather than
    /// indigo, pink or mint because those three sit beside the cycle's blue and purple, red, and
    /// teal. The three older pairs are still drawn alike (the decimal file and Foreign Archives,
    /// the Central Foreign Policy File and Previously Published, Lot Files and Other /
    /// Unclassified); giving them colours of their own is a change to every one of these charts
    /// and is not made here.
    ///
    /// The semantic map's provenance lens has its own palette (`SemanticMapLens`), read by
    /// position in `allCases`. This is the charts' alone.
    var chartColor: Color {
        switch self {
        case .centralDecimalFile: return .blue
        case .subjectNumericFile: return .brown
        case .centralForeignPolicyFile: return .green
        case .lotFile: return .orange
        case .presidentialLibrary: return .purple
        case .naraCollection: return .red
        case .intelligence: return .teal
        case .namedFileSeries: return .yellow
        case .foreignArchive: return .blue
        case .previouslyPublished: return .green
        case .unrecognized: return .orange
        }
    }

    /// The charts' colour scale: every category's display name, in `ordered`'s order, and its
    /// colour. The one source `provenanceCategoryColorScale()` reads, so the legend's order is the
    /// enum's and a category has one colour on every chart.
    static var chartColorScale: (domain: [String], range: [Color]) {
        (ordered.map(\.displayName), ordered.map(\.chartColor))
    }
}

extension View {

    /// Colours a chart whose marks are styled by a provenance category's display name
    /// (`.foregroundStyle(by: .value(…, category.displayName))`) from
    /// `SourceProvenanceCategory.chartColorScale`.
    ///
    /// Every chart that colours by provenance category calls this and passes no scale of its own:
    /// the two on the Archival Sourcing dashboard and the two on Archival Analytics ▸ Your
    /// Library. `SourceProvenanceDataTests` scans for a chart that states its own.
    func provenanceCategoryColorScale() -> some View {
        let scale = SourceProvenanceCategory.chartColorScale
        return chartForegroundStyleScale(domain: scale.domain, range: scale.range)
    }

    /// Puts the key of a chart colored by kind of source under the chart at the largest text sizes, one kind to a line, each on as many
    /// lines as its name needs (row L209, from L208).
    ///
    /// Swift Charts gives each entry of a chart's own key one line. At those sizes "Presidential and Other Libraries" is wider than an
    /// iPhone, and it ran off the page with no mark that it was cut.
    func provenanceKeyUnderneath() -> some View { modifier(ProvenanceKeyUnderneath()) }
}

/// See ``SwiftUI/View/provenanceKeyUnderneath()``.
private struct ProvenanceKeyUnderneath: ViewModifier {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func body(content: Content) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 10) {
                content.chartLegend(.hidden)
                ForEach(SourceProvenanceCategory.ordered, id: \.self) { category in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        FlowHolderDot(color: category.chartColor)
                        Text(category.displayName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                // Each mark of the chart says its kind to VoiceOver.
                .accessibilityHidden(true)
            }
        } else {
            content
        }
    }
}
