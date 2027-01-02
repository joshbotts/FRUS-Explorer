// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import Charts
import Combine

// MARK: - ChronologyWindowContent

/// Chronology in a window of its own, an iPad's or the Mac's one, which comes back as the reader left it: on the days last
/// shown, oldest or newest first, with the chart shown or hidden (row L196; the owner's answers 946 and 1036). The Mac's always
/// started over until then, and an iPad's came back on the days it had been opened with.
///
/// Version history:
///   1.0 — 2026-12-30 (row L196): initial implementation
struct ChronologyWindowContent: View {

    /// The days an iPad's window was opened with, if it was opened with any. The Mac's one window takes none this way.
    var initialParameters: ChronologyParameters? = nil

    /// What the window keeps.
    @SceneStorage("frus.chronology.asLeft") private var asLeft: KeptByWindow<ChronologyAsLeft>?

    var body: some View {
        ChronologyView(initialParameters: initialParameters, asLeft: $asLeft)
    }
}

// MARK: - ChronologyView

/// Corpus-wide chronological browser: pick a date range and read every document in the
/// indexed corpus that falls within it, grouped into date sections.
///
/// Built on `IndexingPipeline.documentsInDateRange`. Distinct from `DocumentTimelineView`
/// (which visualizes a supplied result set) — this is a primary browsing surface.
///
/// ## Dense dates
/// Sections over `denseThreshold` rows (e.g. a summit or crisis) collapse to a preview
/// with a "Show all N" expander, and the section header summarises the cluster (count,
/// volumes, subseries, editorial notes) with an inline density bar.
///
/// ## Platform placement
/// - **iOS**: from the Browse tab's Analysis Tools (mirrors Corpus Analytics): a sheet on an iPhone, and a window of
///   its own (`chronologyScene`) on an iPad that opens windows.
/// - **macOS**: standalone `frus.chronology` Window.
///
/// Version history:
///   1.0 — Session 163: initial implementation
///   1.1 — #1388: the Mac hover magnifier lays a volume's topic and tag out as two texts, so a long
///          topic truncates and the tag never does
///   1.2 — #1387: the "extend beyond this range" chip draws `ChronologyOverflowCounts`, whose
///          breakdown adds up to its headline; it had counted an enclosing row as before and after
///   1.3 — #1387 review: the spanning chip draws `ChronologyViewModel.spanningChipTitle` and its
///          VoiceOver twin, so it reads "1 editorial note" and groups its count; the overflow chip's
///          VoiceOver label now speaks the breakdown too
///   1.4 — #1368: Done, Word Cloud for this range and Search in this range close through
///          `AuxWindowClose`; in the iPad window the two hand-offs go to the main window the close
///          brings forward (the word cloud was addressed to no window there before)
///   1.5 — #1380: the empty state names the Show button with "click" on the Mac, under a key of
///          its own
///   1.6 — #1422: the spanning section's header is `ChronologyViewModel.spanningSectionHeader`,
///          "Spans more than a year", in the words of the chip that opens it
///   1.7 — #2012 (L56): Search in this range and Word Cloud for this range hand on the two days the
///          screen loaded (`ChronologyViewModel.loadedRange`), and neither is offered while a load runs.
///          Search in this range wrote a local midnight in UTC, a day early at both ends east of UTC,
///          and both read the pickers. A UI test's range opens the screen (`UITestBrowseSeams.chronologyRange`)
///   1.8 — L56: Save as Working Corpus… saves every document whose dates overlap the range the screen
///          shows, after a question that says what it holds, and a toast says what it did. It and the two
///          hand-offs are the toolbar's This Range menu, which takes Word Cloud for this range's place, so
///          the bar keeps its five items and Done
///   1.9 — #2047 (L71): a value that names no day opens the screen as no value does, on the corpus's latest
///          year and waiting for Show (`handOffRange(from:)`). The iPad's window, which Analysis Tools opens
///          with `ChronologyParameters()`, had loaded the placeholder year, 1969, at once
///   1.10 — L73: the seed and `apply(_:)` set the range through `ChronologyViewModel.setRange(start:end:)`, and the two
///          date pickers are keyed by its count, each under a key of its own, so on the Mac the From field draws the
///          day the range holds, where it drew *12/31/1969* on a fresh open
///   1.11 — L102: the range is two days (`ChronologyViewModel.rangeStartDay`, `rangeEndDay`), a hand-off's too
///          (`ChronologyParameters.startDay`, `endDay`); the range bar is in the view model's zone (`rangeTimeZone`), and
///          a change of the system's zone makes its two pickers again (`deviceTimeZoneChanged()`), so each shows the day
///          the range holds, which a change of zone no longer moves
///   1.12 — L106: each bar is binned in the view model's chart calendar (`chartCalendar`), its date's zone, which a
///          change of the device's zone makes again, and drawn at the unit of the last load (`chartUnit`, answer 214)
///   1.13 — L117: a point over the chart picks its bar, and the magnifier card is placed, by the view model's rules
///          (`ChronologyViewModel.chartBucket(at:)`, `magnifierAnchor(for:)`, answer 242), each moved there unchanged
///   1.14 — L131 (#2222, #2235, #2237): a bar takes the list to its day at once on the Mac
///          (`ScrollViewProxy.scrollList(to:anchor:)`), and a chip to its section once the section is in the list; the
///          chart pane is drawn over what follows it, so that the Mac's magnifier card reads to its foot; the card colours
///          a bar by the view model's rule (`ChronologyViewModel.magnifierSeriesKey(for:)`), so a volume the chart folds
///          into Other volumes is gray on it; and the legend, the card and each day's count group their digits
///   1.15 — L131 (#2236): on the Mac the range bar carries `PointerStaysShownWhileTyping`, so a key typed in a date
///          field leaves the pointer shown, and the card goes on following it
///   1.16 — L148: on the Mac the chart's overlay follows the pointer with an AppKit tracking area of its own
///          (`PointerTrackingArea`) in place of `.onContinuousHover`, so the card goes on following after a key typed
///          in another window
///   1.17 — L173 (the owner's answer 799): with no index it says that the app is starting or that the index would not
///          open, and no longer asks for a volume to be indexed
///   1.18 — 2026-12-30 (row L196): in a window of its own it comes back as the reader left it (`ChronologyWindowContent`; the
///          owner's answers 946 and 1036); *Chart colors* opens to its numbers on the Mac; and two items of *This Range* have
///          lost the help that a Mac's menu never drew (the owner's answer 1035, #2405)
///   1.19 — 2026-12-31 (row L217): VoiceOver has the chart's documents by the day, the week, the month or the year (`DatedStop`)
struct ChronologyView: View {

    @Environment(AppState.self) private var appState
    /// #338 step 2: this scene's identity, so a word-cloud hand-off is addressed to THIS window.
    /// `nil` in the iPad Chronology window, which publishes no scene of its own.
    @Environment(\.sceneID) private var sceneID
    /// Done's close and the two hand-offs': the sheet's dismissal, or — at the root of the iPad
    /// Chronology window — the window's close, which brings a main window forward first (#1368).
    @AuxWindowClose private var closeWindow
    #if os(macOS)
    @Environment(\.openWindow) private var openWindow
    #endif

    @State private var vm = ChronologyViewModel(
        startDay: ChronologyView.defaultStartDay,
        endDay: ChronologyView.defaultEndDay
    )
    @State private var navigationPath: [DocumentBrowserEntry] = []
    @State private var expandedSections: Set<String> = []
    @State private var didSeedDefaults = false
    /// Whether the distribution chart pane is shown (toolbar toggle).
    @State private var showChart = true
    /// Whether the wide-span ("Spans more than a year") section is expanded.
    @State private var showSpanning = false
    /// Whether the "extends beyond this range" overflow section is expanded.
    @State private var showOverflow = false
    #if os(macOS)
    /// Bucket key currently under the pointer, driving the hover magnifier (macOS only).
    @State private var hoveredBucketKey: String? = nil
    #endif
    /// Active legend filter: a volume ID (or `chronologyOtherSeriesKey`) restricting the
    /// list to documents from that volume. `nil` = show all.
    @State private var selectedSeries: String? = nil

    /// The range's save as a working corpus while its question is asked (L56).
    @State private var corpusSaveRequest: WorkingCorpusSaveRequest? = nil
    /// What the save did, or why there was nothing to ask, for the toast.
    @State private var saveOutcome: String? = nil
    /// Whether the save is reading the range, during which it is not offered again.
    @State private var isPreparingSave = false

    /// Whether the two hand-offs, Search in this range and Word Cloud for this range, are offered:
    /// once a load holds a document dated inside the range, as the summary line's link is drawn. The
    /// save asks only that the range hold a document of any kind (L56).
    private var rangeHandOffsAvailable: Bool {
        vm.hasLoaded && !vm.isLoading && !vm.groups.isEmpty
    }

    /// Global default colored-series count, mirrored from Display settings.
    @AppStorage(ChartSeriesPalette.storageKey) private var defaultSeriesCount = ChartSeriesPalette.defaultCount
    /// Per-view colored-series count, seeded from the global default; overrides it for
    /// this session via the chart-colors menu.
    @State private var seriesCount = ChartSeriesPalette.defaultCount

    /// Parameters this view was opened with: a `pendingChronology` handoff, or the value that keys the iPad's
    /// window, which names no day when Analysis Tools opens it (`handOffRange(from:)`, #2047).
    private let initialParameters: ChronologyParameters?

    /// What this window keeps for its return (row L196), or `nil` where the screen is no window of its own, as an iPhone's
    /// sheet, which opens afresh each time.
    private let asLeft: Binding<KeptByWindow<ChronologyAsLeft>?>?

    /// Rows shown in a dense section before the "Show all" expander.
    private static let denseThreshold = 25

    /// `id` of the spanning section, used as a scroll target from its chip.
    private static let spanningSectionID = "__chronology_spanning__"

    /// `id` of the overflow ("extends beyond this range") section, a scroll target from its chip.
    private static let overflowSectionID = "__chronology_overflow__"

    init(initialParameters: ChronologyParameters? = nil, asLeft: Binding<KeptByWindow<ChronologyAsLeft>?>? = nil) {
        self.initialParameters = initialParameters
        self.asLeft = asLeft
    }

    // MARK: - Body

    var body: some View {
        NavigationStack(path: $navigationPath) {
            Group {
                if appState.indexingPipeline == nil {
                    BootPlaceholderView().givesWayToIndexFailure(in: appState)
                } else {
                    VStack(spacing: 0) {
                        rangeBar
                        Divider()
                        contentArea
                    }
                }
            }
            // iOS omits the nav title to unify the "no-title" pattern across the analytics family
            // and give the toolbar its full width (#219); the accessible screen name is preserved
            // via .accessibilityLabel. macOS keeps the title for its window title bar.
            #if os(macOS)
            .navigationTitle(String(localized: "chronology.title", defaultValue: "Chronology"))
            #else
            .accessibilityElement(children: .contain)
            .accessibilityLabel(String(localized: "chronology.title", defaultValue: "Chronology"))
            #endif
            // iOS pushes the document inline. On macOS a row routes to the provenance host
            // instead (owner decision D1) — the old inline push mounted a
            // `MacDocumentView(navigationPath: .constant([]))` whose constant binding
            // silently broke cross-reference taps and prev/next (the same defect the
            // Citation Lookup window fixed in #239).
            #if os(iOS)
            .navigationDestination(for: DocumentBrowserEntry.self) { entry in
                // Follow cross-references and page-turns inside THIS sheet's stack (#750). The
                // default routing appends to the Browse tab, which is beneath this sheet — the tap
                // read as dead, and the user later found documents on a stack they never navigated.
                DocumentView(entry: entry,
                             onNavigateToDocument: { entry, jump in
                                 jump.apply(to: &navigationPath, appending: entry)
                             })
            }
            #endif
            .toolbar { toolbarContent }
        }
        #if os(macOS)
        .frame(minWidth: 640, minHeight: 520)
        #endif
        .task { seedDefaultsAndApply(initialParameters) }
        .onChange(of: seriesCount) { _, newCount in vm.applySeriesCount(newCount) }
        .onChange(of: showChart) { keep() }
        // Re-seed when a new hand-off arrives while the macOS `frus.chronology` singleton is open
        // (`.macChronology`). iOS seeds via `initialParameters` (BrowserView), so on iOS this consumes
        // nothing (the hand-off targets the producing window, not `.macChronology`).
        .onChange(of: appState.pendingChronology) { _, _ in
            guard let params = appState.consumeHandoff(\.pendingChronology, for: .macChronology) else { return }
            apply(params)
        }
        // L56: the question before the range is saved as a working corpus, and the toast that says
        // what the save did, as the cross-reference graph asks and says (#1990).
        .workingCorpusSave($corpusSaveRequest, outcome: $saveOutcome)
        .transientToast($saveOutcome)
    }

    // MARK: - Defaults & handoff

    /// Placeholder range used before the manifest is consulted — a representative FRUS
    /// year, replaced on first appearance by the corpus's most recent year.
    private static let defaultStartDay = "1969-01-01"
    /// The placeholder range's last day.
    private static let defaultEndDay = "1969-12-31"

    /// On first appearance, point the VM at the pipeline and default the range to the
    /// corpus's most recent year (unless a handoff seeds an explicit range).
    private func seedDefaultsAndApply(_ params: ChronologyParameters?) {
        vm.pipeline = appState.indexingPipeline
        seriesCount = defaultSeriesCount
        vm.seriesCount = defaultSeriesCount
        // A value that names no day hands no range (#2047, L71): the iPad's window always passes one,
        // with no dates from Analysis Tools, and opens as the iPhone's sheet, given none, does.
        let handOff = Self.handOffRange(from: params)
        // A range that the reader has just asked the Mac's window for, set just before `openWindow` (which won't fire
        // `.onChange` because the value is already in place when this fresh window appears), comes before what the
        // window kept.
        if let pending = appState.consumeHandoff(\.pendingChronology, for: .macChronology) {
            apply(pending)
            return
        }
        guard !didSeedDefaults else { return }
        // Then what the window listed when the reader left it, before the range it was opened with (row L196).
        if let left = asLeft?.wrappedValue?.value,
           let range = Self.handOffRange(from: ChronologyParameters(startDay: left.startDay, endDay: left.endDay)) {
            vm.ascending = left.isAscending
            showChart = left.showsChart
            apply(range)
            return
        }
        #if DEBUG
        // A UI test's range (#2012, L56), which the date pickers cannot be driven to, where no
        // hand-off names one.
        if handOff == nil, let seeded = UITestBrowseSeams.chronologyRange {
            apply(seeded)
            return
        }
        #endif
        // Then a hand-off's range, the iOS sheet's or window's.
        if let handOff {
            apply(handOff)
            return
        }
        didSeedDefaults = true
        // Dates made now, in the zone the device is in now, whose days the range takes in that zone (L102).
        let corpus = appState.manifestStore.corpusDateRange
        let cal = Calendar(identifier: .gregorian)
        vm.setRange(start: cal.date(byAdding: .year, value: -1, to: corpus.upperBound) ?? corpus.lowerBound,
                    end: corpus.upperBound)
    }

    /// The range the value the screen is opened with hands it, or `nil` where the value hands none.
    ///
    /// A value that names neither day is no hand-off (#2047, L71). Analysis Tools opens the iPad's
    /// window with one, `ChronologyParameters()`, since a value keys the window, and a window rebuilt
    /// from its stored value, as one left open at a quit is, decodes it again. Taken as a hand-off's
    /// range, it set neither day and loaded the placeholder year, 1969, at once, where the iPhone's
    /// sheet, given `nil`, opens on the corpus's latest year and waits for Show. A value that names
    /// either day is a hand-off's, as the word cloud's View in Chronology passes one. A string that names
    /// no day (`1962-02-30`) names none here either, since the range would keep its own (L102).
    ///
    /// - Parameter params: The value the screen was opened with, or `nil`.
    /// - Returns: `params` where it names a day, else `nil`.
    nonisolated static func handOffRange(from params: ChronologyParameters?) -> ChronologyParameters? {
        guard let params,
              [params.startDay, params.endDay].contains(where: { day in
                  day.flatMap { DateRange.firstMoment(ofDay: $0, in: .gmt) } != nil
              }) else { return nil }
        return params
    }

    /// Applies a seeded date range and loads immediately.
    private func apply(_ params: ChronologyParameters) {
        didSeedDefaults = true
        vm.setRange(startDay: params.startDay, endDay: params.endDay)
        reload()
    }

    /// Clears any active legend filter, then reloads the current range. Routing every
    /// reload through here prevents a stale volume filter persisting across a new query.
    private func reload() {
        selectedSeries = nil
        Task {
            await vm.reload()
            keep()
        }
    }

    /// Keeps what the window lists, for its return (row L196): the days last shown, their order and the chart. A load that
    /// failed shows none of it, and leaves what was kept before.
    private func keep() {
        guard let asLeft, !vm.loadFailed, let range = vm.loadedRange, let start = range.earliest, let end = range.latest
        else { return }
        asLeft.wrappedValue = KeptByWindow(ChronologyAsLeft(startDay: start, endDay: end, isAscending: vm.ascending,
                                                            showsChart: showChart))
    }

    /// Opens a word cloud over the documents in the currently displayed date range —
    /// the inverse of the word cloud's "View in Chronology" handoff.
    ///
    /// The range is the one the screen loaded (`ChronologyViewModel.loadedRange`, #2012), not the
    /// pickers', which a reader can move without pressing Show.
    private func openWordCloudForRange() {
        guard let range = vm.loadedRange, let startISO = range.earliest, let endISO = range.latest else { return }
        let scope = WordCloudScope.dateRange(startISO: startISO, endISO: endISO)
        // In the iPad window `sceneID` is nil, which `openWordCloud` addresses to no window at
        // all; the close action names the main window it is about to bring forward (#1368).
        let target = closeWindow.handOffTarget(from: sceneID)
        appState.openWordCloud(scope, from: target)
        #if os(macOS)
        // The word cloud inherits this Chronology window's provenance (transitive bind).
        appState.bindTool(.wordCloud, to: appState.provenance(of: .chronology))
        openWindow.fronting(id: "frus.wordcloud")
        #else
        // The word cloud is presented at the tab-container level (MainTabView) on iOS;
        // close this sheet or window so it can present on the `pendingWordCloud` change.
        closeWindow(frontingHandOffTo: target)
        #endif
    }

    // MARK: - Range Bar

    /// The range's start field. Extracted so the wide and stacked arrangements share one
    /// definition — a duplicated pair would let the two drift in their bounds or their label. Keyed by
    /// `ChronologyViewModel.rangeRevision`, so code's sets of the range make it again with its day and its bound (L73).
    /// The key names the field too: two siblings under one key collide in a container that tells its rows apart by
    /// key, where the second draws as the first (Search's Filters, in L73's walk of its first fix).
    private var rangeStartPicker: some View {
        DatePicker(
            String(localized: "chronology.range.from", defaultValue: "From"),
            selection: $vm.rangeStart,
            in: ...vm.rangeEnd,
            displayedComponents: .date
        )
        .datePickerStyle(.compact)
        .id("from \(vm.rangeRevision)")
    }

    /// The range's end field, keyed as the start field is (L73).
    private var rangeEndPicker: some View {
        DatePicker(
            String(localized: "chronology.range.to", defaultValue: "To"),
            selection: $vm.rangeEnd,
            in: vm.rangeStart...,
            displayedComponents: .date
        )
        .datePickerStyle(.compact)
        .id("to \(vm.rangeRevision)")
    }

    /// Applies the range.
    private var showButton: some View {
        Button {
            reload()
        } label: {
            Text(String(localized: "chronology.show", defaultValue: "Show"))
        }
        .buttonStyle(.borderedProminent)
        .disabled(vm.isLoading)
    }

    private var rangeBar: some View {
        VStack(spacing: 8) {
            // Found while driving the UI review: at `accessibility-large` the two compact date
            // pickers grow past the row and it overflowed BOTH screen edges — the From field's
            // left edge and the Show button both sat off-screen, so the range could not be set at
            // all. `ViewThatFits` is this repo's idiom for the same problem (ArchivalAnalyticsView's
            // `filterRow`, and seven other sites); the stacked fallback UNHIDES the labels, because
            // two bare date fields on separate lines are no longer told apart by their order.
            ViewThatFits(in: .horizontal) {
                HStack {
                    rangeStartPicker.labelsHidden()
                    Text(verbatim: "–").foregroundStyle(.tertiary)
                    rangeEndPicker.labelsHidden()
                    Spacer(minLength: 0)
                    showButton
                }
                VStack(alignment: .leading, spacing: 8) {
                    rangeStartPicker
                    rangeEndPicker
                    showButton
                }
            }
            // The pickers show and set their days in the zone the view model makes their dates in, so the two never
            // differ (L102).
            .environment(\.timeZone, vm.rangeTimeZone)
            if vm.hasLoaded && !vm.groups.isEmpty {
                HStack(spacing: 12) {
                    Text(summaryLine)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button {
                        searchInRange()
                    } label: {
                        Label(
                            String(localized: "chronology.searchRange", defaultValue: "Search in this range"),
                            systemImage: "magnifyingglass"
                        )
                        .font(.caption)
                    }
                    .buttonStyle(.borderless)
                    // While a load runs the screen shows no range (#2012).
                    .disabled(vm.isLoading)
                }
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        #if os(macOS)
        // A key typed in either date field hides the pointer until it moves, and the chart's hover then stops until the
        // app is left and returned to; the keeper keeps the pointer shown (L131, #2236).
        .background(PointerStaysShownWhileTyping())
        #endif
        // A picker made before the system's zone changed shows its old date in the new zone, the day before or after the
        // day the range holds, so both are made again (L102). On the main queue: the action is the view's.
        .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)
            .receive(on: DispatchQueue.main)) { _ in
            vm.deviceTimeZoneChanged()
        }
    }

    private var summaryLine: String {
        ChronologyCopy.summary(vm.totalShown, chartShowsAll: vm.chartShowsFullDistribution, isCapped: vm.isCapped)
    }

    // MARK: - Content

    /// The empty state's instruction. It names the Show button, so it says "tap" on iPhone and iPad
    /// and "click" on the Mac — each under its own key, because two `String(localized:)` calls
    /// sharing a key with different default values collide (#1380). It names what the list holds,
    /// the documents indexed on this device (row Copy-2a, the owner's answer 266: it read "every
    /// corpus document").
    private var promptDetail: String {
        #if os(macOS)
        String(localized: "chronology.prompt.detail.mac.v2",
               defaultValue: "Pick a start and end date, then click Show to browse every indexed document from that period.")
        #else
        String(localized: "chronology.prompt.detail.v2",
               defaultValue: "Pick a start and end date, then tap Show to browse every indexed document from that period.")
        #endif
    }

    @ViewBuilder
    private var contentArea: some View {
        if vm.isLoading {
            ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if vm.loadFailed {
            ContentUnavailableView(
                ChronologyCopy.failedTitle,
                systemImage: "exclamationmark.triangle",
                description: Text(ChronologyCopy.failedDetail)
            )
        } else if !vm.hasLoaded {
            ContentUnavailableView(
                String(localized: "chronology.prompt.title", defaultValue: "Choose a Date Range"),
                systemImage: "calendar",
                description: Text(promptDetail)
            )
        } else if vm.groups.isEmpty && vm.spanningRows.isEmpty && vm.overflowRows.isEmpty {
            ContentUnavailableView(
                String(localized: "chronology.empty.title", defaultValue: "No Documents"),
                systemImage: "calendar.badge.exclamationmark",
                description: Text(String(
                    localized: "chronology.empty.detail",
                    defaultValue: "No indexed documents fall within this date range. Try widening it or indexing more volumes."
                ))
            )
        } else {
            loadedContent
        }
    }

    private var maxSectionCount: Int {
        max(1, displayedGroups.map(\.count).max() ?? 1)
    }

    // MARK: - Legend filter

    /// Volume IDs that have their own coloured series (everything not folded into "Other").
    private var topSeriesKeys: Set<String> {
        Set(vm.chartSeries.map(\.key).filter { $0 != chronologyOtherSeriesKey })
    }

    /// Whether a row passes the active legend filter (always `true` when no filter is set).
    private func rowMatchesFilter(_ row: ChronologyRow) -> Bool {
        guard let selected = selectedSeries else { return true }
        if selected == chronologyOtherSeriesKey { return !topSeriesKeys.contains(row.volumeId) }
        return row.volumeId == selected
    }

    /// Placed date groups after applying the legend filter — groups left empty are dropped,
    /// and per-group provenance counts are recomputed from the surviving rows.
    private var displayedGroups: [ChronologyDateGroup] {
        guard selectedSeries != nil else { return vm.groups }
        return vm.groups.compactMap { group in
            let rows = group.rows.filter(rowMatchesFilter)
            guard !rows.isEmpty else { return nil }
            let subseries = Set(rows.compactMap { CorpusAnalyticsService.subseries(fromVolumeId: $0.volumeId) })
            return ChronologyDateGroup(
                bucketKey: group.bucketKey,
                granularity: group.granularity,
                sortDate: group.sortDate,
                displayLabel: group.displayLabel,
                rows: rows,
                volumeCount: Set(rows.map(\.volumeId)).count,
                subseriesCount: subseries.count,
                editorialNoteCount: rows.filter(\.isEditorialNote).count
            )
        }
    }

    /// Spanning rows after applying the legend filter.
    private var displayedSpanningRows: [ChronologyRow] {
        vm.spanningRows.filter(rowMatchesFilter)
    }

    /// Overflow rows (dates that reach past the range's ends) after the legend filter.
    private var displayedOverflowRows: [ChronologyRow] {
        vm.overflowRows.filter(rowMatchesFilter)
    }

    /// The chart pane (pinned above), the spanning chip, and the scrolling section list,
    /// all inside one `ScrollViewReader` so the chart and chip can scroll the list.
    private var loadedContent: some View {
        ScrollViewReader { proxy in
            VStack(spacing: 0) {
                if showChart && !vm.chartBuckets.isEmpty {
                    // Drawn over what follows it, so that the Mac's magnifier card reads to its foot over the chips
                    // and the list, where the list drew over the card's lower part (L131, #2237).
                    chartPane(scrollProxy: proxy)
                        .zIndex(1)
                    Divider()
                }
                if !displayedSpanningRows.isEmpty {
                    spanningChip()
                    Divider()
                }
                if !displayedOverflowRows.isEmpty {
                    overflowChip()
                    Divider()
                }
                sectionList
            }
            // A chip's section is in the list only once the chip's action has run, so the list goes to it from
            // here; asked in the action, the scroll found no section and the list stayed where it was (L131, #2222).
            .onChange(of: showSpanning) { _, shown in
                if shown { proxy.scrollList(to: Self.spanningSectionID, anchor: .top) }
            }
            .onChange(of: showOverflow) { _, shown in
                if shown { proxy.scrollList(to: Self.overflowSectionID, anchor: .top) }
            }
        }
    }

    private var sectionList: some View {
        List {
            ForEach(displayedGroups) { group in
                Section {
                    let visible = isExpanded(group) ? group.rows : Array(group.rows.prefix(Self.denseThreshold))
                    ForEach(visible) { row in
                        Button {
                            open(row)
                        } label: {
                            ChronologyRowView(row: row, volumeTitle: volumeTitle(row.volumeId))
                        }
                        .buttonStyle(.plain)
                    }
                    if group.count > Self.denseThreshold && !isExpanded(group) {
                        Button {
                            expandedSections.insert(group.bucketKey)
                        } label: {
                            // Grouped through `CountCopy` (#1422). Shown only above the dense
                            // threshold, so a count of one never reaches it.
                            Text(String(
                                format: String(localized: "chronology.showAll %@",
                                               defaultValue: "Show all %@ on this date"),
                                CountCopy.documents(group.count)
                            ))
                            .font(.subheadline)
                        }
                    }
                } header: {
                    sectionHeader(group)
                }
                .id(group.bucketKey)
            }

            if showSpanning {
                spanningSection
            }

            if showOverflow {
                overflowSection
            }

            if vm.totalShown > 0 {
                Section {
                    Text(String(localized: "chronology.undated.note",
                                defaultValue: "Documents with no date aren’t shown."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }.measuresLastRows()
        #if os(iOS)
        .listStyle(.plain)
        #else
        .listStyle(.inset)
        #endif
    }

    // MARK: - Distribution Chart

    /// Series colour for a given legend index; the folded "Other" key is always gray.
    private func seriesColor(_ key: String, index: Int) -> Color {
        key == chronologyOtherSeriesKey
            ? Color.gray
            : ChartSeriesPalette.color(at: index)
    }

    /// Colours in `vm.chartSeries` order — shared by the chart's foreground scale and the
    /// legend swatches so they always agree.
    private var seriesColors: [Color] {
        vm.chartSeries.enumerated().map { seriesColor($0.element.key, index: $0.offset) }
    }

    /// Human label for a series key: a volume title, or "Other volumes" for the fold.
    private func seriesTitle(_ key: String) -> String {
        key == chronologyOtherSeriesKey
            ? String(localized: "chronology.chart.other", defaultValue: "Other volumes")
            : distilledVolumeLabel(key)
    }

    /// The unit the chart draws its bars at: the one the last *Show* loaded them at (`ChronologyViewModel.chartUnit`), so
    /// a range moved in the pickers redraws nothing until *Show* loads it (L106, answer 214). Until L106 it was read from
    /// the pickers' dates, and moving From or To past 366 days without *Show* drew the loaded days a month or a year
    /// wide, each in its month's or year's slot. The rule is the view model's, where a unit test reads it, and
    /// `chartXDomain` widens a one-bucket domain by it.
    private var chartUnit: Calendar.Component {
        vm.chartUnit
    }

    /// Inclusive x-domain that anchors the chart to the loaded range (rounded out to whole
    /// buckets by the view model). A one-unit nudge avoids a degenerate zero-width domain
    /// when the range collapses to a single bucket.
    private var chartXDomain: ClosedRange<Date> {
        let lower = vm.chartDomainStart
        var upper = vm.chartDomainEnd
        if upper <= lower {
            upper = Calendar(identifier: .gregorian).date(byAdding: chartUnit, value: 1, to: lower) ?? lower.addingTimeInterval(86_400)
        }
        return lower...upper
    }

    private func chartPane(scrollProxy: ScrollViewProxy) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            chartLegend
            if let selected = selectedSeries {
                filterIndicator(selected)
            }
            distributionChart(scrollProxy: scrollProxy)
                .frame(height: 150)
        }
        .padding(.horizontal)
        .padding(.top, 8)
        .padding(.bottom, 6)
    }

    /// Textual legend — the non-colour channel for volume identity (each entry names the
    /// volume and its count), so the chart's colour encoding is fully available to
    /// VoiceOver and colour-blind users. Each entry is also a toggle that filters the list
    /// to that volume.
    private var chartLegend: some View {
        LazyVGrid(
            columns: [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)],
            alignment: .leading,
            spacing: 4
        ) {
            ForEach(Array(vm.chartSeries.enumerated()), id: \.element.id) { index, series in
                Button {
                    selectedSeries = (selectedSeries == series.key) ? nil : series.key
                } label: {
                    HStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(seriesColor(series.key, index: index))
                            .frame(width: 10, height: 10)
                        Text(seriesTitle(series.key))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Text(verbatim: series.total.formatted())
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.tertiary)
                        Spacer(minLength: 0)
                    }
                    .opacity(legendOpacity(series.key))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)
                .accessibilityLabel(Text(String(
                    format: String(localized: "chronology.chart.legend.a11y %@ %@",
                                   defaultValue: "%1$@, %2$@"),
                    seriesTitle(series.key), CountCopy.documents(series.total)
                )))
                .accessibilityAddTraits(selectedSeries == series.key ? .isSelected : [])
                .accessibilityHint(Text(String(localized: "chronology.chart.legend.hint",
                                               defaultValue: "Filters the list to this volume")))
            }
        }
    }

    /// Dim non-selected legend entries when a filter is active so the active volume stands
    /// out without relying on colour alone.
    private func legendOpacity(_ key: String) -> Double {
        guard let selected = selectedSeries else { return 1 }
        return key == selected ? 1 : 0.35
    }

    /// Active-filter banner with a clear control, shown below the legend.
    private func filterIndicator(_ key: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "line.3.horizontal.decrease.circle.fill")
                .foregroundStyle(Color.accentColor)
                .font(.caption)
                .accessibilityHidden(true)
            Text(String(
                format: String(localized: "chronology.filter.active %@",
                               defaultValue: "Showing %@ only"),
                seriesTitle(key)
            ))
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
            Spacer(minLength: 8)
            Button {
                selectedSeries = nil
            } label: {
                Text(String(localized: "chronology.filter.clear", defaultValue: "Show all"))
                    .font(.caption.weight(.medium))
            }
            .buttonStyle(.borderless)
        }
    }

    private func distributionChart(scrollProxy: ScrollViewProxy) -> some View {
        Chart {
            ForEach(vm.chartBuckets) { bucket in
                ForEach(bucket.segments) { segment in
                    BarMark(
                        x: .value(String(localized: "chronology.chart.x", defaultValue: "Date"),
                                  bucket.date, unit: chartUnit, calendar: vm.chartCalendar),
                        y: .value(String(localized: "chronology.chart.y", defaultValue: "Documents"),
                                  segment.count)
                    )
                    .foregroundStyle(by: .value(
                        String(localized: "chronology.chart.series", defaultValue: "Volume"),
                        segment.seriesKey
                    ))
                }
            }
        }
        .chartForegroundStyleScale(domain: vm.chartSeries.map(\.key), range: seriesColors)
        .chartLegend(.hidden)
        .chartXScale(domain: chartXDomain)
        .chartXAxis { AxisMarks(values: .automatic(desiredCount: 5)) }
        .chartOverlay { proxy in
            GeometryReader { geo in
                Rectangle()
                    .fill(Color.clear)
                    .contentShape(Rectangle())
                    .onTapGesture { location in
                        if let nearest = bucket(near: location, proxy: proxy, geo: geo) {
                            // At once on the Mac, where an animated scroll stopped short of the day (L131, #2222).
                            scrollProxy.scrollList(to: nearest.bucketKey, anchor: .top)
                        }
                    }
                    #if os(macOS)
                    // Pointer-only enhancement: hovering a bar reveals a finer breakdown of
                    // that slice. The same counts remain in the list and legend, so nothing
                    // becomes hover-only. An AppKit tracking area follows the pointer, where
                    // SwiftUI's hover stopped after a key typed in another window (L148).
                    .overlay {
                        PointerTrackingArea { point in
                            if let location = point {
                                hoveredBucketKey = bucket(near: location, proxy: proxy, geo: geo)?.bucketKey
                            } else {
                                hoveredBucketKey = nil
                            }
                        }
                    }
                    .overlay(alignment: .topLeading) {
                        // The magnifier breaks the hovered bucket down one level finer. For the
                        // full-range aggregate chart (list capped) the loaded rows are
                        // incomplete, so it reads the precomputed aggregate breakdown instead;
                        // otherwise it derives the breakdown from the loaded date group.
                        if let key = hoveredBucketKey {
                            if vm.chartShowsFullDistribution,
                               let bucket = vm.chartBuckets.first(where: { $0.bucketKey == key }) {
                                magnifierCard(title: bucket.label,
                                              total: bucket.total,
                                              bars: vm.aggregatedMagnifierBars[key] ?? [])
                                    .offset(x: magnifierOffsetX(forBucketKey: key, proxy: proxy, geo: geo))
                                    .allowsHitTesting(false)
                            } else if let group = vm.groups.first(where: { $0.bucketKey == key }) {
                                magnifierCard(for: group)
                                    .offset(x: magnifierOffsetX(forBucketKey: key, proxy: proxy, geo: geo))
                                    .allowsHitTesting(false)
                            }
                        }
                    }
                    #endif
                    .accessibilityHidden(true)
            }
        }
        // The volumes are in the legend. A bar's own names were read by nothing, since Swift Charts puts bars together (L217).
        .chartStops([vm.chartStops], in: vm.chartCalendar)
        .axChartDescriptor(graph: ChartAudioGraph(
            xLabel: String(localized: "chronology.chart.x", defaultValue: "Date"),
            yLabel: String(localized: "chronology.chart.y", defaultValue: "Documents"),
            series: [.init(name: String(localized: "chronology.title", defaultValue: "Chronology"), points: vm.chartPoints)]
        ), title: String(localized: "chronology.title", defaultValue: "Chronology"))
        .accessibilityLabel(Text(String(
            localized: "chronology.chart.a11y",
            defaultValue: "Document distribution over the selected dates, stacked by volume. Counts are listed in the legend and in each date section below."
        )))
    }

    /// Maps a point in the chart overlay to the bar it picks (`ChronologyViewModel.chartBucket(at:)`), or `nil` when
    /// the point falls outside the plot. Shared by the tap-to-scroll and macOS hover paths.
    private func bucket(near location: CGPoint, proxy: ChartProxy, geo: GeometryProxy) -> ChronologyChartBucket? {
        guard let plotAnchor = proxy.plotFrame else { return nil }
        let xInPlot = location.x - geo[plotAnchor].origin.x
        guard let target: Date = proxy.value(atX: xInPlot) else { return nil }
        return vm.chartBucket(at: target)
    }

    #if os(macOS)
    // MARK: - Hover Magnifier (macOS)

    /// Maximum mini-bars shown in the magnifier before a "+N more" line.
    private static let magnifierMaxBars = 14

    /// Floating card shown on macOS hover: a finer-grained breakdown (months within a year,
    /// days within a month, or volumes within a day) of the bucket under the pointer.
    /// Card width — wider for the per-volume breakdown so the volume-specific titles read.
    private static let magnifierCardWidth: CGFloat = 210

    /// Convenience for the row-based (non-capped) path, breaking a loaded date group down.
    private func magnifierCard(for group: ChronologyDateGroup) -> some View {
        magnifierCard(title: group.displayLabel,
                      total: group.count,
                      bars: ChronologyViewModel.magnifierBreakdown(for: group))
    }

    private func magnifierCard(title: String, total: Int, bars: [ChronologyMagnifierBar]) -> some View {
        let shown = Array(bars.prefix(Self.magnifierMaxBars))
        let maxCount = max(1, shown.map(\.count).max() ?? 1)
        // Day buckets break down by volume; the per-volume rows put the (long) volume name on
        // its own line so the titles stay legible. Month/year buckets break down by short
        // date labels, which read fine inline. Volume bars carry a series key.
        let isVolumeBreakdown = bars.first?.seriesKey != nil
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Text(title).font(.caption.weight(.semibold))
                Spacer(minLength: 8)
                Text(verbatim: total.formatted())
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            ForEach(shown) { bar in
                if isVolumeBreakdown {
                    VStack(alignment: .leading, spacing: 1) {
                        magnifierBarLabel(bar)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        HStack(spacing: 6) {
                            Capsule()
                                .fill(magnifierBarColor(bar))
                                .frame(width: max(3, 150 * CGFloat(bar.count) / CGFloat(maxCount)), height: 6)
                            Text(verbatim: bar.count.formatted())
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.tertiary)
                            Spacer(minLength: 0)
                        }
                    }
                } else {
                    HStack(spacing: 6) {
                        magnifierBarLabel(bar)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .frame(width: 46, alignment: .trailing)
                        Capsule()
                            .fill(magnifierBarColor(bar))
                            .frame(width: max(3, 70 * CGFloat(bar.count) / CGFloat(maxCount)), height: 6)
                        Text(verbatim: bar.count.formatted())
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.tertiary)
                        Spacer(minLength: 0)
                    }
                }
            }
            if bars.count > shown.count {
                Text(ChronologyMagnifierText.more(bars.count - shown.count))
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
        }
        .padding(8)
        .frame(width: Self.magnifierCardWidth, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(.quaternary))
        .shadow(radius: 4, y: 2)
        .padding(.top, 4)
    }

    /// Display label for a magnifier bar: a per-volume bar's volume topic and tag, or a month/day
    /// bar's pre-formatted date label.
    ///
    /// **The volume label is two texts, not one (#1388).** The topic truncates at the tail and the
    /// tag never truncates, so in the 210 pt card a long topic gives way and the tag — the half
    /// that tells one volume from another — stays whole. Rendered as the joined
    /// `distilledVolumeLabel` on one tail-truncated line, the card cut the microfiche supplement's
    /// label to "Microfiche Supplement, American… ·…", with no tag left at all. The topic comes
    /// uncut from `distilledVolumeLabelParts`, so a short tag leaves room for more of it than the
    /// joined label's 40-character cut would. The caller's `.lineLimit(1)` reaches both texts.
    @ViewBuilder
    private func magnifierBarLabel(_ bar: ChronologyMagnifierBar) -> some View {
        if bar.seriesKey != nil {
            let parts = distilledVolumeLabelParts(bar.label)
            if parts.topic.isEmpty {
                Text(verbatim: parts.tag)
                    .fixedSize(horizontal: true, vertical: false)
            } else {
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    Text(verbatim: parts.topic)
                        .truncationMode(.tail)
                    Text(verbatim: " · \(parts.tag)")
                        .fixedSize(horizontal: true, vertical: false)
                }
                .accessibilityElement(children: .combine)
            }
        } else {
            Text(verbatim: bar.label)
        }
    }

    /// A volume's label halves — uncut topic and tag — resolved from its manifest entry, as
    /// `distilledVolumeLabel(_:)` resolves the joined form.
    private func distilledVolumeLabelParts(_ volumeId: String) -> VolumeLabelParts {
        let entry = appState.manifestStore.entry(forVolumeId: volumeId)
        return ChronologyViewModel.distilledVolumeLabelParts(
            volumeId: volumeId,
            subseries: entry?.subseries ?? "",
            title: entry?.displayTitle ?? volumeId
        )
    }

    /// Colour for a magnifier bar: the colour of the series the view model gives for it
    /// (`ChronologyViewModel.magnifierSeriesKey(for:)`), as the chart and the legend draw that series, or the accent
    /// colour for a month's or a day's bar (L131, #2237).
    private func magnifierBarColor(_ bar: ChronologyMagnifierBar) -> Color {
        guard let key = vm.magnifierSeriesKey(for: bar) else { return Color.accentColor }
        return seriesColor(key, index: vm.chartSeries.firstIndex { $0.key == key } ?? 0)
    }

    /// Horizontal offset that centres the magnifier card on the date the view model gives for the hovered bar
    /// (`ChronologyViewModel.magnifierAnchor(for:)`), clamped to the chart width.
    private func magnifierOffsetX(forBucketKey key: String, proxy: ChartProxy, geo: GeometryProxy) -> CGFloat {
        guard let bucket = vm.chartBuckets.first(where: { $0.bucketKey == key }),
              let plotAnchor = proxy.plotFrame,
              let x = proxy.position(forX: vm.magnifierAnchor(for: bucket)) else { return 0 }
        let cardWidth = Self.magnifierCardWidth
        let raw = geo[plotAnchor].origin.x + x - cardWidth / 2
        return min(max(0, raw), max(0, geo.size.width - cardWidth))
    }
    #endif

    // MARK: - Spanning ("spans more than a year") section

    /// Chip beneath the chart summarising the wide-span documents excluded from the
    /// day-level list, and toggling their dedicated section. Its headline and VoiceOver label come
    /// from `ChronologyViewModel`, singular at one and grouped like the overflow chip beneath it. The list goes to the
    /// section from `loadedContent`, once the section is in it (L131, #2222).
    private func spanningChip() -> some View {
        Button {
            withAnimation { showSpanning.toggle() }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "arrow.left.and.right")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                Text(verbatim: ChronologyViewModel.spanningChipTitle(displayedSpanningRows.count))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Image(systemName: showSpanning ? "chevron.up" : "chevron.down")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: ChronologyViewModel.spanningChipAccessibilityLabel(displayedSpanningRows.count)))
    }

    @ViewBuilder
    private var spanningSection: some View {
        WrappingFooterSection {
            ForEach(displayedSpanningRows) { row in
                Button {
                    open(row)
                } label: {
                    ChronologyRowView(row: row, volumeTitle: volumeTitle(row.volumeId), spanLabel: spanLabel(row))
                }
                .buttonStyle(.plain)
            }
        } header: {
            Text(verbatim: ChronologyViewModel.spanningSectionHeader)
                .textCase(nil)
        } footer: {
            Text(String(localized: "chronology.spanning.footer",
                        defaultValue: "These documents (mostly editorial notes) cover a span of dates rather than a single day, so they’re listed here instead of on the timeline."))
                .font(.caption2)
        }
        .id(Self.spanningSectionID)
    }

    /// Year–year label for a spanning row, e.g. "1952–1975".
    private func spanLabel(_ row: ChronologyRow) -> String {
        let start = String(row.dateISO.prefix(4))
        let end = row.dateISOMax.map { String($0.prefix(4)) } ?? start
        return start == end ? start : "\(start)\u{2013}\(end)"
    }

    // MARK: - Overflow ("extends beyond this range") section

    /// Chip beneath the chart summarising the uncertain documents whose interval straddles a
    /// range boundary, and toggling their dedicated section. Its headline, breakdown and VoiceOver
    /// label all come from one `ChronologyOverflowCounts`, whose three parts do not overlap, so the
    /// breakdown adds up to the headline (#1387). The breakdown sits on its own line under the
    /// headline: at three parts it no longer fits beside it on a phone. The list goes to the section from
    /// `loadedContent`, once the section is in it (L131, #2222).
    private func overflowChip() -> some View {
        let counts = ChronologyViewModel.overflowCounts(
            displayedOverflowRows, startISO: vm.loadedStartISO, endISO: vm.loadedEndISO)
        return Button {
            withAnimation { showOverflow.toggle() }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "arrow.left.and.right")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: counts.chipTitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(verbatim: counts.chipBreakdown)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                Spacer()
                Image(systemName: showOverflow ? "chevron.up" : "chevron.down")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: counts.chipAccessibilityLabel))
    }

    @ViewBuilder
    private var overflowSection: some View {
        WrappingFooterSection {
            ForEach(displayedOverflowRows) { row in
                Button {
                    open(row)
                } label: {
                    ChronologyRowView(row: row, volumeTitle: volumeTitle(row.volumeId), spanLabel: overflowDirectionLabel(row))
                }
                .buttonStyle(.plain)
            }
        } header: {
            Text(String(localized: "chronology.overflow.header", defaultValue: "Extends beyond this range"))
                .textCase(nil)
        } footer: {
            Text(String(localized: "chronology.overflow.footer",
                        defaultValue: "These documents are dated to a span that starts before your range or ends after it, so they’re listed here, not on the chart."))
                .font(.caption2)
        }
        .id(Self.overflowSectionID)
    }

    /// Direction annotation for an overflow row, e.g. "begins 1961 · before range" or
    /// "ends 1970 · after range" (or both when the interval encloses the whole range).
    private func overflowDirectionLabel(_ row: ChronologyRow) -> String {
        let dir = ChronologyViewModel.overflowDirection(row, startISO: vm.loadedStartISO, endISO: vm.loadedEndISO)
        var parts: [String] = []
        if dir.leading {
            parts.append(String(format: String(localized: "chronology.overflow.begins %@",
                                                defaultValue: "begins %@ · before range"),
                                 String(row.dateISO.prefix(4))))
        }
        if dir.trailing {
            let end = row.dateISOMax.map { String($0.prefix(4)) } ?? String(row.dateISO.prefix(4))
            parts.append(String(format: String(localized: "chronology.overflow.ends %@",
                                                defaultValue: "ends %@ · after range"), end))
        }
        return parts.joined(separator: " \u{00b7} ")
    }

    private func sectionHeader(_ group: ChronologyDateGroup) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 8) {
                Text(group.displayLabel)
                    .font(.headline)
                Text(verbatim: group.count.formatted())
                    .font(.caption.monospacedDigit())
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1)
                    .background(Color.accentColor.opacity(0.18), in: Capsule())
                Spacer()
                densityBar(count: group.count)
            }
            Text(aggregateLine(group))
                .font(.caption2)
                // No gray of its own: the list grays a heading, and iOS would halve it (`HeadingGraySourceTests`).
        }
        .padding(.vertical, 2)
        .textCase(nil)
    }

    private func densityBar(count: Int) -> some View {
        let fraction = CGFloat(count) / CGFloat(maxSectionCount)
        return Capsule()
            .fill(Color.secondary.opacity(0.18))
            .frame(width: 56, height: 5)
            .overlay(alignment: .leading) {
                Capsule()
                    .fill(Color.accentColor.opacity(0.7))
                    .frame(width: max(3, 56 * fraction), height: 5)
            }
            .accessibilityHidden(true)
    }

    /// The per-day summary line under a date header.
    ///
    /// Delegates to `ChronologyAggregateText` so the inflection is testable — see that type.
    private func aggregateLine(_ group: ChronologyDateGroup) -> String {
        ChronologyAggregateText.line(volumes: group.volumeCount,
                                     subseries: group.subseriesCount,
                                     editorialNotes: group.editorialNoteCount)
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button {
                showChart.toggle()
            } label: {
                Label(
                    showChart
                        ? String(localized: "chronology.chart.hide", defaultValue: "Hide chart")
                        : String(localized: "chronology.chart.show", defaultValue: "Show chart"),
                    systemImage: showChart ? "chart.bar.fill" : "chart.bar"
                )
            }
            .disabled(!vm.hasLoaded || vm.chartBuckets.isEmpty)
            .help(String(localized: "chronology.chart.toggle.help",
                         defaultValue: "Show or hide the document distribution chart"))
        }
        ToolbarItem(placement: .primaryAction) {
            Button {
                vm.ascending.toggle()
                if vm.hasLoaded { reload() }
            } label: {
                Label(
                    vm.ascending
                        ? String(localized: "chronology.sort.oldest", defaultValue: "Oldest first")
                        : String(localized: "chronology.sort.newest", defaultValue: "Newest first"),
                    systemImage: vm.ascending ? "arrow.up" : "arrow.down"
                )
            }
            .disabled(!vm.hasLoaded)
            .help(String(localized: "chronology.sort.help",
                         defaultValue: "Toggle chronological order"))
        }
        ToolbarItem(placement: .primaryAction) {
            Menu {
                Picker(selection: $seriesCount) {
                    ForEach(Array(ChartSeriesPalette.range), id: \.self) { n in
                        Text(verbatim: "\(n)").tag(n)
                    }
                } label: {
                    // #1756: colors, not volumes — the gray "Other volumes" is one of them once
                    // the volumes outnumber them (`makeChart(from:maxSeries:)`).
                    Text(String(localized: "chronology.colors.count.v2", defaultValue: "Colors per chart"))
                }
                .listedInMacMenu()
            } label: {
                Label(String(localized: "chronology.colors.menu", defaultValue: "Chart colors"),
                      systemImage: "paintpalette")
            }
            .disabled(!vm.hasLoaded || vm.chartBuckets.isEmpty)
            .help(String(localized: "chronology.colors.help.v2",
                         defaultValue: "How many colors the chart uses; with more volumes, the last is a gray “Other volumes”"))
        }
        // L56: the range's three actions, in one menu. Measured on an iPhone 17 under iOS 27.0
        // (2026-11-27), a sixth item in this bar moved Done and About Chronology into its overflow
        // menu at the default text size, so the save and the word cloud, once an item of its own,
        // are items here, with Search in this range, which the summary line also offers. A named
        // `Label`, so a bar too narrow for it lists the menu by name in its overflow (R-8).
        ToolbarItem(placement: .primaryAction) {
            Menu {
                Button {
                    searchInRange()
                } label: {
                    Label(String(localized: "chronology.searchRange", defaultValue: "Search in this range"),
                          systemImage: "magnifyingglass")
                }
                .disabled(!rangeHandOffsAvailable)
                Button {
                    openWordCloudForRange()
                } label: {
                    Label {
                        Text(String(localized: "chronology.wordcloud", defaultValue: "Word Cloud for this range"))
                    } icon: {
                        Image(systemName: WordCloudGlyph.symbol)
                    }
                }
                .disabled(!rangeHandOffsAvailable)
                Button {
                    saveRangeAsWorkingCorpus()
                } label: {
                    Label(String(localized: "chronology.saveCorpus", defaultValue: "Save as Working Corpus…"),
                          systemImage: "tray.and.arrow.down")
                }
                .disabled(isPreparingSave)
            } label: {
                Label(String(localized: "chronology.rangeMenu", defaultValue: "This Range"), systemImage: "calendar")
            }
            .disabled(!vm.hasLoaded || vm.isLoading || !vm.loadedRangeHoldsDocuments)
            .help(String(localized: "chronology.rangeMenu.help",
                         defaultValue: "Search in the displayed date range, build a word cloud from it, or save it as a working corpus"))
        }
        ToolbarItem(placement: .primaryAction) {
            FeatureInfoButton(
                heading: String(localized: "chronology.info.heading", defaultValue: "About Chronology"),
                items: [
                    FeatureInfoItem(
                        title: String(localized: "chronology.info.shows.title", defaultValue: "What you’re seeing"),
                        detail: String(localized: "chronology.info.shows.detail",
                                       defaultValue: "Every indexed document whose date falls within your selected range, grouped into date segments that become less precise (days → months → years) as the range widens.")),
                    FeatureInfoItem(
                        title: String(localized: "chronology.info.dates.title", defaultValue: "How dates work"),
                        detail: String(localized: "chronology.info.dates.detail",
                                       defaultValue: "Each document sits at its TEI date, and is shown no more precisely than its source supports — with the editor’s annotated precision (day/month/year) and certainty (exact vs. approximate) preserved.")),
                    FeatureInfoItem(
                        title: String(localized: "chronology.info.chart.title", defaultValue: "The distribution chart"),
                        detail: String(localized: "chronology.info.chart.detail",
                                       defaultValue: "The stacked chart color-codes documents by source volume (the top volumes, then a gray “Other”). Use the chart-colors menu to choose how many volumes get a distinct color.")),
                    FeatureInfoItem(
                        title: String(localized: "chronology.info.cap.title", defaultValue: "Wide ranges"),
                        detail: ChronologyCopy.wideRanges()),
                ]
            )
            .disabled(!vm.hasLoaded)
        }
        // On an iPad this view is a WINDOW's root, and `closeWindow` brings a main window forward
        // before closing it, where a bare `dismiss()` left the Home Screen (#1368).
        #if os(iOS)
        ToolbarItem(placement: .confirmationAction) {
            Button(String(localized: "chronology.done", defaultValue: "Done")) { closeWindow() }
        }
        #endif
    }

    // MARK: - Helpers

    private func isExpanded(_ group: ChronologyDateGroup) -> Bool {
        expandedSections.contains(group.bucketKey)
    }

    private func volumeTitle(_ volumeId: String) -> String {
        appState.manifestStore.entry(forVolumeId: volumeId)?.displayTitle ?? volumeId
    }

    /// Distilled, distinct, descriptive volume label for the chart legend and the filter banner
    /// (e.g. "Southeast Asia · 1969-76 v20"), resolved from the manifest entry. The Mac hover
    /// magnifier takes the same label as two halves (`distilledVolumeLabelParts(_:)`).
    private func distilledVolumeLabel(_ volumeId: String) -> String {
        let entry = appState.manifestStore.entry(forVolumeId: volumeId)
        return ChronologyViewModel.distilledVolumeLabel(
            volumeId: volumeId,
            subseries: entry?.subseries ?? "",
            title: entry?.displayTitle ?? volumeId
        )
    }

    /// Opens a chronology row: pushed inline on iOS; routed to this window's provenance
    /// host on macOS (owner decision D1 — the broken inline embed is deleted).
    private func open(_ row: ChronologyRow) {
        let entry = DocumentBrowserEntry(
            documentId: row.documentId,
            volumeId: row.volumeId,
            documentNumber: row.documentNumber,
            header: row.header,
            dateline: row.dateline,
            sourceNote: nil,
            isEditorialNote: row.isEditorialNote
        )
        #if os(macOS)
        appState.openDocument(entry, from: .tool(.chronology), using: openWindow)
        #else
        navigationPath.append(entry)
        #endif
    }

    /// Hand off to Search with the current range pre-applied as a date filter.
    ///
    /// The range is the two days the screen loaded (`ChronologyViewModel.loadedRange`, #2012), as
    /// strings, so no formatter here can be in another zone than the load's. This wrote a local
    /// midnight through a formatter in UTC, which east of UTC is the day before: 1 to 31 October
    /// 1962 reached Search as 30 September to 30 October. And it read the pickers, which a reader
    /// can move without pressing Show. `ChronologyRangeHandOffTests` runs the app in Tokyo's zone.
    private func searchInRange() {
        guard let range = vm.loadedRange else { return }
        // The window the close brings forward (#1368): in the iPad window `sceneID` is nil, and
        // the search used to go to the first-wins `.anyWindow` while the close left the Home Screen.
        let target = closeWindow.handOffTarget(from: sceneID)
        appState.openSearch(SearchParameters(dateRange: range), from: target)
        #if DEBUG
        print("[ChronologyView] Handoff to Search — dateRange: \(String(describing: range))")
        #endif
        #if os(macOS)
        // Open the Search window DIRECTLY (the MainWindowView relay is retired —
        // provenance PR 2); it inherits this Chronology window's provenance.
        appState.bindTool(.search, to: appState.provenance(of: .chronology))
        openWindow.fronting(id: "frus.search")
        #else
        appState.openTab(.search, from: target)
        closeWindow(frontingHandOffTo: target)
        #endif
    }

    /// Asks to save every document of the range the screen shows as a working corpus (decisions 184
    /// and 185, L56): those dated inside it, those whose dates extend beyond it and those that span
    /// more than a year, cut at the last whole day that fits when the range holds more than a corpus
    /// keeps. The question says what the save holds and the toast what it did, through the
    /// cross-reference graph's helper (`View.workingCorpusSave(_:outcome:)`). The legend's filter does
    /// not narrow it, and the question says so while one is on.
    private func saveRangeAsWorkingCorpus() {
        let legendFiltered = selectedSeries != nil
        isPreparingSave = true
        Task {
            let plan = await vm.rangeSavePlan()
            isPreparingSave = false
            switch plan {
            case .saves(let save)?:
                corpusSaveRequest = WorkingCorpusSaveRequest(
                    capture: save.workingCorpus(stamp: WorkingCorpusCapture.stamp(for: Date())),
                    notes: save.notes(legendFiltered: legendFiltered))
            case .firstDayOverLimit(let day, let count)?:
                saveOutcome = ChronologyRangeSave.firstDayOverLimitSentence(day: day, count: count)
            case .empty?:
                saveOutcome = ChronologyRangeSave.nothingToSave
            case nil:
                saveOutcome = WorkingCorpusCapture.outcome(savedName: nil)
            }
        }
    }
}

#if os(macOS)
// MARK: - PointerStaysShownWhileTyping

/// Keeps the pointer shown when a key is typed in a date field of the window it is in (L131, #2236).
///
/// AppKit hides the pointer while a key is typed in a text field, until the pointer moves
/// (`NSCursor.setHiddenUntilMouseMoves(_:)`). On macOS 27.3, once the pointer has come back that way, a SwiftUI
/// `.onContinuousHover` follows it no more, though the window still has each move, until the app is left and returned
/// to: Chronology's card stayed on the bar it showed when a day was typed in the From field. Told at once, after the key,
/// that the pointer is shown, AppKit leaves it shown, and the hover follows on. A test app of one date field and one
/// hover area, plain or a chart like Chronology's, showed both with the real pointer, after a typed digit and after
/// Tab; told at the first move after the key, or with every view's tracking areas made again, the hover stayed stopped
/// (decision 937). So while a date is typed in this window, the pointer stays where it is, shown.
///
/// Version history:
///   1.0 — L131 (#2236): initial implementation
private struct PointerStaysShownWhileTyping: NSViewRepresentable {

    /// Makes the view that watches its window's keys.
    func makeNSView(context: Context) -> KeyWatchView { KeyWatchView() }

    /// Nothing to update: the view reads its window when a key comes.
    func updateNSView(_ nsView: KeyWatchView, context: Context) {}

    /// Owns a key monitor while it is in a window, as the Cross-Reference graph's `TrackingView` owns its scroll monitor,
    /// and takes no part in hit testing.
    final class KeyWatchView: NSView {
        /// The local key monitor's token, while the view is in a window.
        private var monitor: Any?

        /// Puts the monitor in when the view joins a window, and takes it out when the view leaves.
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if window == nil {
                if let monitor {
                    NSEvent.removeMonitor(monitor)
                    self.monitor = nil
                }
            } else if monitor == nil {
                monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                    // A local monitor runs on the main thread, before the key reaches the window.
                    MainActor.assumeIsolated {
                        guard let self, let window = self.window, event.window === window,
                              window.firstResponder is NSDatePicker else { return }
                        // On the main queue's next turn, once the date field has taken the key and hidden the pointer.
                        DispatchQueue.main.async { NSCursor.setHiddenUntilMouseMoves(false) }
                    }
                    return event
                }
            }
        }

        /// Never the target of a click: the range bar's controls keep their own.
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
    }
}

// MARK: - PointerTrackingArea

/// Follows the pointer over the view it overlays with an AppKit tracking area of its own, sending the pointer's place
/// in that view's coordinates while the pointer is over it, and `nil` when the pointer leaves (L148).
///
/// On macOS 27.3, a key typed in a text field hides the pointer until it moves, and once a move has brought it back, a
/// SwiftUI `.onContinuousHover` follows it no more until the app is left and returned to.
/// `PointerStaysShownWhileTyping` keeps that from happening for a key typed in Chronology's own date fields (L131,
/// #2236), but a letter typed in another window, such as the Search window's field, still stopped Chronology's card
/// once its window was in front again. A tracking area goes on following in both cases, as a test app with a chart's
/// overlay in one window and a text field in another showed with the real pointer.
///
/// Version history:
///   1.0 — L148: initial implementation
private struct PointerTrackingArea: NSViewRepresentable {

    /// Receives the pointer's place in the overlaid view's coordinates, or `nil` when the pointer leaves it.
    let onChange: (CGPoint?) -> Void

    /// Makes the view that owns the tracking area.
    func makeNSView(context: Context) -> TrackingAreaView {
        let view = TrackingAreaView()
        view.onChange = onChange
        return view
    }

    /// Passes the current closure, which reads the chart's current proxy and geometry.
    func updateNSView(_ nsView: TrackingAreaView, context: Context) {
        nsView.onChange = onChange
    }

    /// A view with one tracking area over its visible rect while the app is active, flipped so that its coordinates run
    /// as SwiftUI's do, and never the target of a click, so the chart's tap beneath keeps every click.
    final class TrackingAreaView: NSView {
        /// The callback the representable sets.
        var onChange: ((CGPoint?) -> Void)?

        /// Its origin at the top left, as the SwiftUI view it overlays has.
        override var isFlipped: Bool { true }

        /// Makes the view's one tracking area again whenever AppKit asks, as its size or its window changes.
        override func updateTrackingAreas() {
            super.updateTrackingAreas()
            for area in trackingAreas where area.owner === self {
                removeTrackingArea(area)
            }
            addTrackingArea(NSTrackingArea(rect: .zero,
                                           options: [.mouseMoved, .mouseEnteredAndExited, .activeInActiveApp,
                                                     .inVisibleRect],
                                           owner: self, userInfo: nil))
        }

        /// The pointer has come over the view: where it is.
        override func mouseEntered(with event: NSEvent) {
            onChange?(convert(event.locationInWindow, from: nil))
        }

        /// The pointer has moved over the view: where it is now.
        override func mouseMoved(with event: NSEvent) {
            onChange?(convert(event.locationInWindow, from: nil))
        }

        /// The pointer has left the view.
        override func mouseExited(with event: NSEvent) {
            onChange?(nil)
        }

        /// Never the target of a click: the chart's tap keeps it.
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
    }
}
#endif

// MARK: - ChronologyRowView

/// One document row in the Chronology list: snippet (summary or header), provenance, and
/// type/precision badges.
private struct ChronologyRowView: View {
    let row: ChronologyRow
    let volumeTitle: String
    /// When set (spanning section), the document's year–year coverage, e.g. "1952–1975",
    /// shown in place of a single dateline.
    var spanLabel: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(snippet)
                .font(.body)
                .foregroundStyle(.primary)
                .lineLimit(3)

            HStack(spacing: 6) {
                Image(systemName: "books.vertical")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(volumeTitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            HStack(spacing: 6) {
                if let spanLabel {
                    Label(spanLabel, systemImage: "calendar")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .labelStyle(.titleAndIcon)
                }
                if spanLabel == nil, let dateline = row.dateline, !dateline.isEmpty {
                    Text(dateline)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
                if row.certainty == .approximate {
                    badge(String(localized: "chronology.badge.approx", defaultValue: "~ approximate"))
                }
                if row.isEditorialNote {
                    badge(String(localized: "chronology.badge.editorial", defaultValue: "Editorial note"))
                }
                if row.isFrontMatter {
                    badge(String(localized: "chronology.badge.frontMatter", defaultValue: "Front matter"))
                }
            }
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
    }

    /// Prefer the generated summary; fall back to the document header.
    private var snippet: String {
        if let summary = row.summary, !summary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return summary
        }
        return row.header.isEmpty ? row.documentId : row.header
    }

    private func badge(_ text: String) -> some View {
        Text(text)
            .font(.caption2)
            .padding(.horizontal, 5)
            .padding(.vertical, 1)
            .background(Color.secondary.opacity(0.15), in: Capsule())
            .foregroundStyle(.secondary)
    }
}

// MARK: - ChronologyAggregateText

/// The magnifier card's overflow line, outside the view so a test can call it (#1422).
///
/// Version history:
///   1.0 — 2026-09-25: #1374 review, round 1 — moved off `ChronologyView`, whose private body
///         no test could reach
enum ChronologyMagnifierText {

    /// "+12 more" / "+1,204 more" — the bars the magnifier had no room to list.
    ///
    /// It went through a `%lld` (#1422). No noun follows, so there is no singular to choose, and
    /// for the same reason no count scan can see it: this function is its only guard.
    ///
    /// - Parameter hidden: How many bars the card leaves out.
    /// - Returns: The line.
    static func more(_ hidden: Int) -> String {
        String(format: String(localized: "chronology.magnifier.more %@", defaultValue: "+%@ more"),
               hidden.formatted())
    }
}

/// The per-day summary line under a chronology date header (UI review P-4).
///
/// A separate type because the defect it fixes is invisible to every test that does not call it:
/// the line read **"1 volumes · 1 subseries"** on any day drawing on a single volume, which in a
/// day-grouped chronology is the common case rather than an edge one.
///
/// The volume and editorial-note parts inflect with `count == 1 ? "" : "s"` inside a
/// `String(localized:)` interpolation, which also groups the count. The subseries part went
/// through a `%lld` and printed its count ungrouped (#1422), so it now goes through
/// `CountCopy.phrase`; "subseries" is invariant in English, so its two forms read the same.
///
/// Version history:
///   1.0 — CW-8a: extracted from `ChronologyView.aggregateLine`
///   1.1 — 2026-09-25: #1422 — the subseries count grouped through `CountCopy`
enum ChronologyAggregateText {

    /// Builds the line.
    ///
    /// - Parameters:
    ///   - volumes: Volumes represented on the day.
    ///   - subseries: Subseries represented on the day.
    ///   - editorialNotes: Editorial notes on the day; omitted entirely when zero.
    /// - Returns: The summary, parts joined with a middle dot.
    static func line(volumes: Int, subseries: Int, editorialNotes: Int) -> String {
        var parts: [String] = []
        parts.append(String(localized: "chronology.agg.volumes.v2",
                            defaultValue: "\(volumes) volume\(volumes == 1 ? "" : "s")"))
        parts.append(CountCopy.phrase(subseries,
                                      one: String(localized: "chronology.agg.subseries.one",
                                                  defaultValue: "%@ subseries"),
                                      many: String(localized: "chronology.agg.subseries.many",
                                                   defaultValue: "%@ subseries")))
        if editorialNotes > 0 {
            parts.append(String(localized: "chronology.agg.editorial.v2",
                                defaultValue: "\(editorialNotes) editorial note\(editorialNotes == 1 ? "" : "s")"))
        }
        return parts.joined(separator: " · ")
    }
}
