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

// MARK: - AnalyticsViewMode

/// Presentation mode for `AnalyticsView`.
///
/// Version history:
///   1.0 — Session 99: initial implementation
///   1.1 — 2026-10-09: #1583 — `displayed(selected:isComparing:)`, the mode the content area
///          draws, which every gate in `AnalyticsView` reads where it read the picker's value
enum AnalyticsViewMode: String, CaseIterable {
    case chart, table

    /// The mode the content area draws.
    ///
    /// A comparison is drawn as a chart whatever the chart/table control last held, because the
    /// table shows one term. The control's stored value is not that answer: a reader who charts a
    /// term, switches to the table and adds a second term has `.table` stored under a chart. Until
    /// #1583 each gate read the stored value, so that comparison was drawn in raw counts under a
    /// greyed Values control that read "% of documents", and no control on the screen could
    /// change it.
    ///
    /// The stored value is kept, not overwritten: removing the second term returns the reader to
    /// the single-term table they chose.
    ///
    /// - Parameters:
    ///   - selected: What the chart/table control holds.
    ///   - isComparing: Whether two or more terms are committed.
    /// - Returns: `.chart` for a comparison, `selected` otherwise.
    static func displayed(selected: AnalyticsViewMode, isComparing: Bool) -> AnalyticsViewMode {
        isComparing ? .chart : selected
    }
}

// MARK: - SavedAnalyticsQuery

/// A persisted Corpus Analytics query (D1 Phase 3): the term(s), axis, year range, and volume scope,
/// so a user can save a comparison and jump back to it, and recent queries are remembered per window.
///
/// Persisted as JSON under a plain `UserDefaults` key (never a `RawRepresentable` `@AppStorage`, which
/// crashes when `rawValue` re-encodes `self` — see the codable-rawrepresentable-recursion note).
/// Normalization mode is intentionally NOT captured (it's forced to % while comparing anyway).
///
/// ## Why the counting unit IS captured, when normalisation is not
/// They look like the same kind of setting and are not. Normalisation is a *display* choice — the same
/// query, drawn against a denominator. The counting unit changes **what the query asks**: documents
/// and occurrences are different numbers over the same corpus, and on this corpus they can move in
/// opposite directions (`Article 43`'s documents fall 34 → 11 from 1948 to 1949 while its occurrences
/// rise 77 → 92). A starred query that silently re-ran in the other unit would re-export a
/// numerically different figure under an identical title and the same filename stem.
///
/// Optional with a `documents` default so queries saved before PR-D still decode.
///
/// Version history:
///   1.0 — D1 Phase 3: initial implementation
///   1.1 — R-2 PR-D: `valueUnit` captured — it changes what is counted, not how it is drawn
///   1.2 — 2026-12-30 (row L194): a chart of one of the reader's sets keeps it by its record, and a chart of a search keeps
///          the search's filters
struct SavedAnalyticsQuery: Codable, Identifiable, Equatable {
    /// Stable identity for `ForEach` / list membership (not part of query equality).
    let id: UUID
    /// The compared terms, in chip order.
    var terms: [String]
    /// The active chart axis.
    var axis: AnalyticsChartAxis
    /// Year-range bounds.
    var yearStart: Int
    var yearEnd: Int
    /// Volume scope (`nil` = whole corpus) and its display label.
    var scopeVolumeIds: [String]?
    var scopeLabel: String?
    /// When the query was last saved / viewed (drives recents ordering; not part of equality).
    var savedAt: Date
    /// What the query counted. `nil` in queries saved before PR-D; treated as `documents`.
    var valueUnit: AnalyticsValueUnit?
    /// The reader's set it counted, or `nil`. It's read again each time the query is, so a tag's chart counts what the tag is
    /// on now, and a set that has been deleted says so.
    var scopeRecord: ReaderSetRecord? = nil
    /// The search whose documents it counted, or `nil`.
    var scopeSearch: AnalyticsSearchScope? = nil

    /// Query equality ignoring `id`/`savedAt` — used for de-duplication and the "is the current
    /// query already saved?" check. Scope identity is the volume-id set, or the set's record or search; `scopeLabel` is derived.
    ///
    /// The year range is compared only on the **date-based** axes: the categorical breakdowns
    /// (By Subseries / By Volume) ignore it entirely when computing results, so including it would
    /// make the star read "unsaved" — and let the user pile up duplicate entries — for queries that
    /// render an identical chart (review fix).
    func matchesQuery(_ other: SavedAnalyticsQuery) -> Bool {
        guard terms == other.terms, axis == other.axis, scopeVolumeIds == other.scopeVolumeIds,
              scopeRecord == other.scopeRecord, scopeSearch == other.scopeSearch,
              (valueUnit ?? .documents) == (other.valueUnit ?? .documents) else {
            return false
        }
        guard !axis.isCategorical else { return true }
        return yearStart == other.yearStart && yearEnd == other.yearEnd
    }

    /// A one-line menu label: the terms joined, then the axis (and scope when narrowed).
    var menuLabel: String {
        let joined = terms.joined(separator: ", ")
        if let scope = scopeLabel, !scope.isEmpty {
            return "\(joined) · \(axis.pickerLabel) · \(scope)"
        }
        return "\(joined) · \(axis.pickerLabel)"
    }
}

extension AnalyticsYears {
    /// Opens a chart as it was saved, on the years it was saved with.
    mutating func open(_ saved: SavedAnalyticsQuery) {
        open(on: saved.yearStart...max(saved.yearStart, saved.yearEnd))
    }
}

// MARK: - AnalyticsView

/// Corpus frequency analytics view with Swift Charts.
///
/// Accepts a keyword term and charts how many indexed documents match that
/// term, broken down either by year of origin or by FRUS subseries. Results
/// are fetched asynchronously from `CorpusAnalyticsService` via `AppState`.
///
/// ## Layout
/// A search field at the top drives the query. When the "By Year" axis is
/// active a compact year-range filter bar is shown below the search field,
/// allowing users to restrict the chart to a custom date window. The body
/// shows either a bar + line chart or a scrollable data table depending on
/// `viewMode`. A toolbar picker switches between "By Year" and "By Subseries".
///
/// ## Year range filtering
/// The years shown are the scope's own, from the first document it counts to the last, until the reader
/// sets others (`AnalyticsYears`, row L194); for every indexed volume they are the series'. The chart
/// x-axis is pinned to them via `.chartXScale(domain:)`. Filtering is applied in `filteredYearData`
/// at display time; no re-query is needed.
///
/// ## The scope
/// A chart counts every indexed volume, the volumes chosen, or a set of documents: one of the reader's own, or those a search
/// looked in (`CorpusChartScope`, row L194). A set is read when the chart is loaded, and again when the reader changes it.
///
/// ## Platform placement
/// - **macOS**: standalone `frus.analytics` Window opened from `MainWindowView`.
/// - **iOS**: sheet presented from the Browse tab toolbar button.
///
/// ## Nil analytics service
/// When `appState.analyticsService` is `nil`, it says that the app is starting, or that its
/// search index would not open.
///
/// Version history:
///   1.0 — Session 99: initial implementation
///   1.1 — Session 119: year-range filter controls; explicit x-axis domain
///          (1861 default); removed 20,000 result limit (see FTS5Store 1.3)
///   1.2 — Session 121: by-decade / by-month / by-day granularity options; year
///          axis labels rendered without comma grouping; user-toggleable fit
///          line; info popover explaining metric semantics
///   1.3 — Session 2026-06-07: two-way Search ↔ Analytics integration —
///          `init(initialParameters:)` seeds and auto-runs from a `pendingAnalytics`
///          handoff (Search's over-cap "Visualize in Corpus Analytics" suggestion);
///          `searchHandoffBar` lets the user jump from a committed term/year-range
///          straight to Search, pre-filled via `pendingSearch`
///   1.4 — Session 163: add the `byVolume` axis (per-volume breakdown) and make the
///          categorical By-Subseries / By-Volume charts and table rows tappable —
///          each opens Search scoped to that subseries/volume via
///          `openScopedDocumentsInSearch(volumeIds:)`
///   1.5 — Prep-B (analytics CA-track): year-range bar and chart/table mode picker
///          extracted into reusable `AnalyticsYearRangeBar` / `AnalyticsViewModePicker`
///          chrome components (behavior-preserving; no user-facing change)
///   1.6 — CA-4 (analytics CA-track): "% of documents" normalization toggle for the
///          date-based By-Year / By-Decade charts — plots each period's matches as a
///          share of all indexed documents in that period (scoped denominator, zero-
///          total guard), persisted per-user via `@AppStorage`; raw mode unchanged
///   1.7 — CA-4 review fix: `valueAxisMarks` raw path emits a default `AxisValueLabel()`
///          so raw-mode By-Year/By-Decade Y labels keep Swift Charts' framework-default
///          thousands grouping ("4,187"), restoring byte-for-byte parity with the
///          pre-CA-4 axis instead of the no-grouping integer format
///   1.8 — #1274: `onNavigate`, so the scope bar's Topic-index door closes the sheet it
///          navigates out of — and only the sheet; every window still passes nil
///   1.9 — #1297 round 4 (docs only): `unsupportedExactTerms` lists words, one per word within a term since parser
///          6.6, and says its de-duplication across compared terms is by spelling
///   1.10 — #1368: Done and the View-in-Search hand-off close through `AuxWindowClose`; in the iPad
///          window the search goes to the main window the close brings forward
///   1.11 — #1380: the drill-in hint says "Select a bar" beside `FRUSTheme.selectGlyph`, and the
///          empty state names the Search button with "click" on the Mac, under a key of its own
///   1.12 — 2026-10-09: #1583 — every gate reads the mode on screen (`viewMode`, from
///          `AnalyticsViewMode.displayed(selected:isComparing:)`) where it read the chart/table
///          control's stored value, so a comparison begun from the table is drawn in % of documents
///          with its Values control live
///   1.13 — 2026-10-21: #1761 — the chart headings and the empty state quote a term that is one
///          phrase once, without its own marks (`quotedTerm`, `chartHeadingTerms`)
///   1.14 — 2026-10-22: #1756 — "View N documents ↗" prints Search's count of the search it opens
///          (`AnalyticsSearchHandoff`, `handoffMatch`), which passes the years only when the reader
///          narrowed them, and the dispersion line beside it describes those documents
///   1.15 — 2026-11-11 (FRUS Explorer Light, S24a): `AnalyticsNormalizationMode`, `AnalyticsChartAxis`,
///          `AnalyticsSearchHandoff` and the volume folding (`sourceColoring`) moved into FRUSCoreKit;
///          the folding's names forward to the kit's `AnalyticsSourceColoring`
///   1.16 — L21 (UI review IPS-3, #1921): the comparison's lines take a pattern per term as well as
///          a colour (`compareLineStyleScale`, `ChartSeriesPalette.linePattern(at:)`), so they are
///          not told apart by colour alone
///   1.17 — 2026-12-05 (row Copy-1b): the export's statement and figure title, the heading's quoted
///          terms and the two normalisation rules are the kit's (`CorpusAnalyticsExport`), over what
///          this screen holds
///   1.18 — L131 (#2235): the bars' counts, the table's and a term's point read aloud group their digits
///          (`formatted()`), where they printed "1234"
///   1.19 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   1.20 — 2026-12-21 (row L169, the owner's answer 728): the period after the term No Results quotes goes inside its
///         closing quotation mark, and the exact-word message's straight quotation marks are curly
///   1.21 — L173 (the owner's answer 799): with no index it says that the app is starting or that the index would not
///          open, and no longer asks for a volume to be indexed
///   1.22 — 2026-12-22 (row L172, the owner's answer 836): the exported figure's bars are the screen's (`termSegments`),
///         so a figure saved under Occurrences draws occurrences, where it drew documents
///   1.23 — 2026-12-23 (row L176, the owner's answer 836): its sentences with a term, a year or a count are
///         `CorpusAnalyticsCopy`'s; an empty chart by month or day says what isn't there, not that dates lack a month or
///         a day; occurrences are called that in the legend, in the table and by VoiceOver; the heading is the saved
///         file's title; the line on volumes is out of the scope's; and a failed index gets a sentence, not its error
///   1.24 — 2026-12-23 (row L176, the owner's answer 836): a line, and the curve over the bars, drops to zero where the
///         volumes hold documents and none matches, and breaks where they hold none (the kit's `ChartLine`); a chart by
///         decade runs its axis over whole decades, and says that it counts them when the years chosen cut one; and its
///         bars, which weren't drawn, are (`WholeDecades.bar(_:)`)
///   1.25 — 2026-12-23 (row L176, the owner's answer 866): an axis of shares writes its numbers in full, and VoiceOver reads a
///         share under 1% to two figures, where both cut every share to one decimal
///   1.26 — 2026-12-29 (row L188): VoiceOver stops at each decade of a chart over years, and at each term's own where terms
///         are compared (`ChartStop`, #2401). The names and values given to the bars and lines are gone, since nothing read
///         them; and a drag by decade takes the decades it touches (#2354). *By Year*'s menu has one arrow on the Mac
///   1.27 — 2026-12-30 (row L194, the owner's answers 1015, 1018, 1019, 1023 and 1028): a chart of one of the reader's tags,
///         collections, working corpora or saved searches, or of what a search looked in, with a line that says how many of
///         its documents are counted; it opens on its scope's own years, with half a year of room at each end; a chart by
///         year or decade with nothing in the years chosen says so; and a tapped bar opens the scope's volumes alone
///   1.28 — 2026-12-30 (row L196, the owner's answer 1035): on the Mac *Chart colors* opens to its numbers
///   1.29 — 2026-12-31 (row L217): VoiceOver has stops along the charts by month and by day too, and each term's own where terms are
///         compared (`DatedStop`)
struct AnalyticsView: View {

    @Environment(AppState.self) private var appState
    /// The reader's records, which a chart of one of their sets is read from.
    @Environment(\.modelContext) private var modelContext
    /// Done's close and the View-in-Search hand-off's: the sheet's dismissal, or — at the root of
    /// the iPad Corpus Analytics window — the window's close, which brings a main window forward
    /// first (#1368).
    @AuxWindowClose private var closeWindow
    @Environment(\.sceneID) private var sceneID
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    #if os(macOS)
    /// Opens the Search window directly for the View-in-Search hand-offs (the
    /// MainWindowView relay is retired — provenance PR 2).
    @Environment(\.openWindow) private var openWindow
    #endif

    // MARK: - State

    @State private var termInput: String = ""

    /// Whether the term field holds first responder. Written **only** to `false`
    /// (``addTerm()``) — see ``termField`` for why that restriction is what makes a single
    /// binding safe across the two `ViewThatFits` instantiations.
    @FocusState private var isTermFieldFocused: Bool

    /// The committed comparison terms, in chip order — the source of both iteration order and the
    /// per-term color index (D1). Phase 1 keeps this at 0 or 1 element (a Search press replaces it);
    /// a later phase lets the user add up to five. The single-term `committedTerm` shim below feeds
    /// the existing call sites and chart headings unchanged.
    @State private var committedTerms: [String] = []
    /// Per-term By-Year data, keyed by the committed term (D1). Read through the `yearData` shim in
    /// single-term mode; the compare charts iterate all terms in a later phase.
    @State private var yearDataByTerm: [String: [YearFrequency]] = [:]
    /// Per-`(year, volume)` breakdown driving the source color-coding of the By-Year and By-Decade
    /// charts. Stays SINGLE (not per-term): source coloring is dropped while comparing, so this is
    /// fetched only for a single committed term.
    @State private var yearVolumeData: [YearVolumeFrequency] = []

    /// The same breakdown counted in OCCURRENCES, for when the Measure picker is on Occurrences
    /// (#1305). Held beside the document series rather than replacing it, because the picker can
    /// be switched without refetching.
    @State private var occurrenceYearVolumeData: [YearVolumeFrequency] = []
    /// Per-term occurrence series (PR-D). Populated only for By Year / By Decade — the axes
    /// `measureApplies` admits — and only for query shapes with an honest occurrence count.
    @State private var occurrenceYearDataByTerm: [String: [YearFrequency]] = [:]
    /// Whether the committed query can be counted by occurrence, and if not, why. Fetched with the
    /// data so the notice and the picker's enablement agree with what was actually loaded.
    @State private var occurrenceAvailability: OccurrenceAvailability = .unavailable(reason: .noPositiveTerm)
    @State private var decadeDataByTerm: [String: [DecadeFrequency]] = [:]
    @State private var monthDataByTerm: [String: [MonthFrequency]] = [:]
    @State private var dayDataByTerm: [String: [DayFrequency]] = [:]
    @State private var subseriesDataByTerm: [String: [SubseriesFrequency]] = [:]
    @State private var volumeDataByTerm: [String: [VolumeFrequency]] = [:]
    /// Monotonic token that discards a stale `reloadData` run when the term set changes mid-fetch (D1).
    @State private var fetchToken: Int = 0

    /// Search's count of the documents the hand-off link opens, with the parameters it was taken
    /// for (#1756). Read through ``currentHandoffMatch``, never directly, so a count taken for other
    /// years is never shown beside these.
    @State private var handoffMatch: AnalyticsSearchHandoff.Match?

    /// Saved and recent analytics queries (D1 Phase 3). Held per window in `@State`, loaded from and
    /// written back to `UserDefaults` as JSON (see `loadQueries()` and `AnalyticsQueryLists`).
    @State private var savedQueries: [SavedAnalyticsQuery] = []
    @State private var recentQueries: [SavedAnalyticsQuery] = []

    /// The written export awaiting an iOS share sheet (D3); always `nil` on macOS, where the save
    /// panel writes straight to the user's chosen destination.
    @State private var exportShareItem: AnalyticsExportFile?
    /// A human-readable export failure, surfaced in an alert (the word-cloud exporter swallows these).
    @State private var exportError: String?
    @State private var isLoading = false
    /// Whether the last load threw: the index didn't answer (`CorpusAnalyticsCopy.indexDidNotAnswer(comparing:)`).
    @State private var loadFailed = false
    /// What the chart/table control holds. Gates read ``viewMode``, the mode on screen (#1583).
    @State private var selectedViewMode: AnalyticsViewMode = .chart
    @State private var chartAxis: AnalyticsChartAxis = .byYear

    /// The in-chart scrubber's live selection (#306), in the chart's own x units — calendar years
    /// on the By Year axis, decade *starts* on By Decade.
    ///
    /// Held separately from ``years`` rather than bound to them directly:
    /// Swift Charts updates this continuously through a drag, and writing the year range on every
    /// frame would re-filter and re-render the series under the user's finger. It is committed
    /// once, when the drag ends.
    @State private var scrubSelection: ClosedRange<Int>?

    /// The years the chart shows: its scope's own, until the reader sets others (row L194). They start at 1861, the year of
    /// the first FRUS volume, and end with the calendar year until the series' last is known (`seedDefaultYearRange()`).
    @State private var years = AnalyticsYears(bounds: ChartScrubRange.corpusFirstYear...Calendar.current.component(.year, from: Date()))

    /// Guards one-time seeding of ``years`` from the corpus span on first
    /// appearance (see `seedDefaultYearRange()`).
    @State private var didSeedYearRange = false

    /// What the chart counts: every indexed volume, the volumes chosen, or a set of documents (row L194).
    @State private var chartScope = CorpusChartScope()
    /// How often the records of the set charted have changed since the view appeared (`ReaderSetObserver`).
    @State private var setChanges = 0
    /// What the set was last read under, so that a term added to its chart doesn't run its saved search again.
    @State private var setReadUnder: SetReadKey?
    /// The reading under way. A later choice stops it.
    @State private var setReadTask: Task<CorpusAnalyticsSetReader.Outcome, any Error>?
    /// Whether the reading under way runs a saved search, which the line under the chips says.
    @State private var runsASavedSearch = false

    /// What a set's reading depends on besides the set.
    private struct SetReadKey: Equatable {
        /// The set.
        let set: CorpusChartSet
        /// The changes of its records so far.
        let changes: Int
        /// The volumes this device has indexed, since a chart counts text.
        let indexedVolumeIds: Set<String>
        /// The index they are in, which a re-index replaces.
        let indexGeneration: Int
    }

    /// User preference: whether to overlay a smoothed trend line on date-bucketed
    /// charts. Defaults to true. Has no effect on the by-subseries horizontal
    /// bar chart, which never plots a line.
    @State private var showFitLine: Bool = true

    /// User preference (CA-4): whether the date-based charts plot raw matching-document
    /// counts or each period's matches as a **share of all indexed documents** in that
    /// period. Persisted per-user; defaults to `raw` (byte-for-byte the original
    /// behavior). Only consulted for the date-based By-Year / By-Decade axes.
    @AppStorage(AnalyticsNormalizationMode.storageKey) private var normalizationMode: AnalyticsNormalizationMode = .raw

    /// The normalization mode used **while comparing** (D1). Defaults to `.percentOfDocuments` so
    /// several terms are comparable regardless of absolute frequency, but the Raw/% toggle still
    /// drives it — kept separate from `normalizationMode` so the compare default never persists into
    /// the single-term `@AppStorage` preference.
    @State private var compareNormalizationMode: AnalyticsNormalizationMode = .percentOfDocuments

    /// Corpus document totals per year — the `% of documents` denominator (CA-4),
    /// fetched (in ``chartScope``) alongside the term data in `reloadData()`.
    @State private var documentTotalsByYear: [Int: Int] = [:]

    /// Corpus document totals per decade bucket — the By-Decade `% of documents`
    /// denominator (CA-4). Fetched alongside `documentTotalsByYear`.
    @State private var documentTotalsByDecade: [Int: Int] = [:]

    /// The months and the days the volumes counted hold documents from (row L176): where a line by month or by day stands
    /// at zero, and where it breaks. By year and by decade the two totals above say it.
    @State private var datedPeriods = CorpusAnalyticsService.DatedPeriods()

    /// Global default colored-series count, mirrored from Display settings.
    @AppStorage(ChartSeriesPalette.storageKey) private var defaultSeriesCount = ChartSeriesPalette.defaultCount
    /// Per-view colored-series count, seeded from the global default; overrides it for
    /// this session via the chart-colors menu.
    @State private var seriesCount = ChartSeriesPalette.defaultCount

    /// Parameters this view was opened with — e.g. from `SearchView`'s "Visualize
    /// in Corpus Analytics" handoff when a search hits `searchHardLimit`. Applied
    /// once on appearance via `seedFromInitialParameters()`. `nil` for the normal
    /// toolbar-button / menu-command presentation paths.
    private let initialParameters: AnalyticsParameters?

    /// Invoked after a door inside this view hands off and leaves — **the sheet passes a closure
    /// that closes it; every window passes `nil`** (#1274).
    ///
    /// The shape `CrossReferenceAnalyticsView.onNavigate` established, for the reason it records:
    /// this view is the root of window scenes on both platforms, where `dismiss()` closes the scene,
    /// so a door that read `\.dismiss` itself would shut the window the reader was working in.
    private let onNavigate: (() -> Void)?

    // MARK: - Single-term shims (D1)

    /// The primary committed term (first chip) or `""` — the single-term value behind the existing
    /// `.isEmpty` gates and chart headings, so they keep working unchanged while storage moved to
    /// `committedTerms`. Empty exactly when nothing is committed.
    private var committedTerm: String { committedTerms.first ?? "" }
    /// The primary term's per-axis data — the single-term view the existing chart code reads. The
    /// compare charts (a later phase) read the `*DataByTerm` dictionaries directly.
    private var yearData: [YearFrequency] { yearSeries(for: committedTerm) }
    private var decadeData: [DecadeFrequency] { decadeSeries(for: committedTerm) }

    /// The By-Year series for `term` in the active unit.
    ///
    /// Every chart, table, footnote and export reads its data through here and its decade sibling, so
    /// switching measure cannot leave one surface plotting documents while another plots occurrences.
    private func yearSeries(for term: String) -> [YearFrequency] {
        valueUnit == .occurrences
            ? (occurrenceYearDataByTerm[term] ?? [])
            : (yearDataByTerm[term] ?? [])
    }

    /// The By-Decade series for `term` in the active unit.
    ///
    /// Occurrences are bucketed from the year series rather than fetched: a decade is the sum of its
    /// years, so a second query would cost latency for a number arithmetic already has — and any
    /// disagreement between the two would be a bug with no way to tell which side was wrong.
    private func decadeSeries(for term: String) -> [DecadeFrequency] {
        guard valueUnit == .occurrences else { return decadeDataByTerm[term] ?? [] }
        var byDecade: [Int: Int] = [:]
        for entry in occurrenceYearDataByTerm[term] ?? [] {
            byDecade[(entry.year / 10) * 10, default: 0] += entry.count
        }
        return byDecade
            .map { DecadeFrequency(decadeStart: $0.key, count: $0.value) }
            .sorted { $0.decadeStart < $1.decadeStart }
    }
    private var monthData: [MonthFrequency] { monthDataByTerm[committedTerm] ?? [] }
    private var dayData: [DayFrequency] { dayDataByTerm[committedTerm] ?? [] }
    private var subseriesData: [SubseriesFrequency] { subseriesDataByTerm[committedTerm] ?? [] }
    private var volumeData: [VolumeFrequency] { volumeDataByTerm[committedTerm] ?? [] }

    // MARK: - Initialisation

    /// Creates the analytics view, optionally pre-seeded with a term and year
    /// range carried over from another view (currently: Search's over-cap
    /// handoff — see `AnalyticsParameters`).
    ///
    /// - Parameter initialParameters: When non-nil, `committedTerm`
    ///   and the year-range bounds are seeded from it and a search is run
    ///   automatically as soon as the view appears, so the chart is already
    ///   populated — mirroring how `SearchView(initialParameters:)` immediately
    ///   reflects a `pendingSearch` handoff.
    /// - Parameter onNavigate: Invoked just before a door inside this view navigates away, so a
    ///   presentation that would otherwise sit over the destination can close. Sheets pass one;
    ///   windows pass `nil`.
    init(initialParameters: AnalyticsParameters? = nil, onNavigate: (() -> Void)? = nil) {
        self.initialParameters = initialParameters
        self.onNavigate = onNavigate
    }

    // MARK: - Derived Properties

    /// Most recent year covered by the known FRUS corpus, used as the default
    /// upper bound and stepper maximum. Derived from the manifest's volume span
    /// (typically 1992/1993) rather than the calendar year, since no published
    /// FRUS volume includes documents past the most recent published volume —
    /// defaulting to the current year would leave an empty tail on the chart.
    private var corpusMaxYear: Int {
        Calendar(identifier: .gregorian)
            .component(.year, from: appState.manifestStore.corpusDateRange.upperBound)
    }

    /// `yearData` filtered to `yearRangeStart...yearRangeEnd`.
    ///
    /// Filtering is applied at display time so no re-query is needed when the
    /// range changes.
    private var filteredYearData: [YearFrequency] {
        guard !yearData.isEmpty else { return [] }
        return yearData.filter { $0.year >= yearRangeStart && $0.year <= yearRangeEnd }
    }

    /// `decadeData` filtered to ten-year buckets that intersect `yearRangeStart`...`yearRangeEnd`.
    /// A decade is included if any of its years falls inside the range.
    private var filteredDecadeData: [DecadeFrequency] {
        guard !decadeData.isEmpty else { return [] }
        return decadeData.filter { d in
            let bucketEnd = d.decadeStart + 9
            return bucketEnd >= yearRangeStart && d.decadeStart <= yearRangeEnd
        }
    }

    /// `monthData` filtered to entries whose year falls within `yearRangeStart`...`yearRangeEnd`.
    private var filteredMonthData: [MonthFrequency] {
        guard !monthData.isEmpty else { return [] }
        let cal = Calendar(identifier: .gregorian)
        return monthData.filter { m in
            let y = cal.component(.year, from: m.date)
            return y >= yearRangeStart && y <= yearRangeEnd
        }
    }

    /// `dayData` filtered to entries whose year falls within `yearRangeStart`...`yearRangeEnd`.
    ///
    /// Compares the year off the stored `yyyy-MM-dd` label, never off `date` (#1327): `date` is an
    /// instant, and which year an instant falls in depends on the zone reading it.
    private var filteredDayData: [DayFrequency] {
        guard !dayData.isEmpty else { return [] }
        return dayData.filter { d in
            guard let y = d.year else { return false }
            return y >= yearRangeStart && y <= yearRangeEnd
        }
    }

    /// The first year shown, for the chart's x-axis and its year-data filter.
    private var yearRangeStart: Int { years.shown.lowerBound }
    /// The last year shown.
    private var yearRangeEnd: Int { years.shown.upperBound }

    /// The years shown.
    private var chosenYears: ClosedRange<Int> { years.shown }

    /// Whether the chart is by decade and the years the reader chose start or end partway through one. Every mark by
    /// decade counts its ten years, so the chart then says that it holds years outside them (row L176). A scope's own years
    /// can cut one too, and there is nothing outside them to speak of.
    private var decadesAreCut: Bool {
        chartAxis == .byDecade && years.areNarrowed && WholeDecades.areCut(by: chosenYears)
    }

    // MARK: - Lines (row L176)

    /// One term's line by year or by decade, with the zeros and the breaks between its matches (the kit's `ChartLine`).
    ///
    /// - Parameter term: A committed term.
    /// - Returns: The points, each period with a match among them.
    private func periodLine(for term: String) -> [ChartLinePoint<Int>] {
        let byDecade = chartAxis == .byDecade
        let years = byDecade ? WholeDecades.covering(chosenYears) : chosenYears
        let counted = byDecade
            ? filteredDecadeData(for: term).map { ($0.decadeStart, $0.count) }
            : filteredYearData(for: term).map { ($0.year, $0.count) }
        let totals = byDecade ? documentTotalsByDecade : documentTotalsByYear
        return ChartLine.points(counted: Dictionary(counted, uniquingKeysWith: +),
                                held: totals.filter { $0.value > 0 && years.contains($0.key) }.keys,
                                step: byDecade ? 10 : 1)
    }

    /// A point of a line by month or by day, with its place on the axis.
    private struct DatedLinePoint: Identifiable {
        /// The point.
        let point: ChartLinePoint<Int>
        /// Where it stands.
        let date: Date
        var id: Int { point.period }
    }

    /// One term's line by month or by day, as ``periodLine(for:)`` is by year.
    ///
    /// - Parameter term: A committed term.
    /// - Returns: The points, in order.
    private func datedLine(for term: String) -> [DatedLinePoint] {
        let start = exportDateDomain.lowerBound
        if chartAxis == .byMonth {
            let rows = filteredMonthData(for: term).compactMap { row in PeriodNumber.month(of: row.label).map { ($0, row) } }
            let places = Dictionary(rows.map { ($0.0, $0.1.date) }, uniquingKeysWith: { first, _ in first })
            let calendar = Calendar(identifier: .gregorian)
            return ChartLine.points(counted: Dictionary(rows.map { ($0.0, $0.1.count) }, uniquingKeysWith: +),
                                    held: datedPeriods.months.filter((yearRangeStart * 12...yearRangeEnd * 12 + 11).contains))
                .map { DatedLinePoint(point: $0, date: places[$0.period]
                    ?? calendar.date(from: PeriodNumber.components(ofMonth: $0.period)) ?? start) }
        }
        let rows = filteredDayData(for: term).compactMap { row in PeriodNumber.day(of: row.label).map { ($0, row) } }
        let places = Dictionary(rows.map { ($0.0, $0.1.date) }, uniquingKeysWith: { first, _ in first })
        let days = (PeriodNumber.day(of: "\(yearRangeStart)-01-01") ?? 0)...(PeriodNumber.day(of: "\(yearRangeEnd)-12-31") ?? 0)
        return ChartLine.points(counted: Dictionary(rows.map { ($0.0, $0.1.count) }, uniquingKeysWith: +),
                                held: datedPeriods.days.filter(days.contains),
                                bridging: ChartLine.bridgedDays(across: days))
            // A zero's place is counted from the chart's first day. The hour a clock change moves it can't be seen.
            .map { DatedLinePoint(point: $0, date: places[$0.period]
                ?? start.addingTimeInterval(Double($0.period - days.lowerBound) * 86_400)) }
    }

    /// The name of the value that keeps one stretch of a line apart from the next, which no legend and no reader sees.
    private static let stretchLabel = String(localized: "analytics.chart.line.stretch", defaultValue: "Stretch")

    /// `true` when the normalization toggle applies to the active axis — the date-based
    /// By-Year / By-Decade axes, which have a per-period corpus denominator. The kit's rule
    /// (`CorpusAnalyticsExport.normalizationApplies(to:)`, row Copy-1b), which the export reads too.
    private var normalizationApplies: Bool {
        CorpusAnalyticsExport.normalizationApplies(to: chartAxis)
    }

    /// `true` when normalized (`% of documents`) plotting is active — the preference is on, the axis
    /// supports it, the numbers count documents, **and** a chart is what is on screen. While
    /// comparing, the effective mode is `compareNormalizationMode` (default %) rather than the
    /// persisted single-term preference.
    ///
    /// The kit's rule (`CorpusAnalyticsExport.isNormalized(axis:showsChart:unit:mode:)`, row
    /// Copy-1b), whose comment says why each term is load-bearing. The screen, the export's
    /// statement and `exportTable` read this one property, so they cannot disagree about what the
    /// numbers are. `viewMode` is the mode on screen, not the control's stored value (#1583): a
    /// comparison begun from the table is a chart, and is drawn in its default, % of documents.
    private var isNormalized: Bool {
        CorpusAnalyticsExport.isNormalized(axis: chartAxis, showsChart: viewMode == .chart, unit: valueUnit,
                                           mode: effectiveNormalizationMode)
    }

    /// The `=` words the analytics service refuses to chart, for the term(s) currently committed.
    ///
    /// Each term lists a word once, in the spelling of its first applied mark (parser 6.6 compares marks by the word
    /// the filter reads). Across compared terms the lists are de-duplicated by spelling, so `=Soviet` in one term and
    /// `=soviet` in another are both named.
    ///
    /// Non-empty means the frequency functions returned nothing **by design** — see
    /// `CorpusAnalyticsService.makeExpression(from:)`. Checked before the No-Results branch so the state
    /// explains itself; a bare "No Results" would tell the researcher their word never appears when
    /// in fact it appears and Analytics simply cannot count it exactly.
    private var unsupportedExactTerms: [String] {
        let terms = isComparing ? committedTerms : (committedTerm.isEmpty ? [] : [committedTerm])
        var seen: Set<String> = []
        return terms
            .flatMap { CorpusAnalyticsService.unsupportedExactTerms(in: $0) }
            .filter { seen.insert($0).inserted }
    }

    // MARK: - Compare terms (D1)

    /// The maximum number of terms compared at once (owner decision: 5, matching Person Analytics and
    /// staying under the palette's 6-color floor so series colors never wrap).
    private static let maxCompareTerms = 5

    /// `true` once two or more terms are committed — the compare charts (per-term line marks) replace
    /// the single-term source-colored bars.
    private var isComparing: Bool { committedTerms.count >= 2 }

    /// The mode the content area draws: the chart while comparing, the control's choice otherwise
    /// (`AnalyticsViewMode.displayed(selected:isComparing:)`, #1583). Every gate reads this.
    private var viewMode: AnalyticsViewMode {
        .displayed(selected: selectedViewMode, isComparing: isComparing)
    }

    /// The chart/table control's binding. It shows the mode on screen, so the control, which is
    /// disabled while comparing, has its chart segment selected above a comparison; a choice the
    /// reader makes is stored.
    private var viewModeBinding: Binding<AnalyticsViewMode> {
        Binding(get: { viewMode }, set: { selectedViewMode = $0 })
    }

    /// `true` when the committed set has reached `maxCompareTerms` (disables the add affordance).
    private var atCompareCap: Bool { committedTerms.count >= Self.maxCompareTerms }

    /// The palette color for a term's series — its chip-order index into the shared palette.
    private func termColor(_ term: String) -> Color {
        ChartSeriesPalette.color(at: max(0, committedTerms.firstIndex(of: term) ?? 0))
    }

    /// The normalization mode actually in effect: `compareNormalizationMode` while comparing, the
    /// persisted `normalizationMode` otherwise.
    private var effectiveNormalizationMode: AnalyticsNormalizationMode {
        isComparing ? compareNormalizationMode : normalizationMode
    }

    /// Binding for the Raw/% picker that routes to the compare mode while comparing (so the toggle
    /// stays live without persisting the compare default into the single-term `@AppStorage`).
    private var normalizationBinding: Binding<AnalyticsNormalizationMode> {
        Binding(
            get: { isComparing ? compareNormalizationMode : normalizationMode },
            set: { newValue in
                if isComparing { compareNormalizationMode = newValue } else { normalizationMode = newValue }
            }
        )
    }

    /// The per-term color scale for the compare charts — domain = committed terms (chip order),
    /// range = the palette colors at those indices.
    private var compareColorScale: (domain: [String], range: [Color]) {
        (committedTerms, committedTerms.indices.map { ChartSeriesPalette.color(at: $0) })
    }

    /// One committed term's By-Year data, filtered to the active year range.
    private func filteredYearData(for term: String) -> [YearFrequency] {
        yearSeries(for: term).filter { $0.year >= yearRangeStart && $0.year <= yearRangeEnd }
    }
    /// One committed term's By-Decade data, filtered to decades intersecting the active range.
    private func filteredDecadeData(for term: String) -> [DecadeFrequency] {
        decadeSeries(for: term).filter { $0.decadeStart + 9 >= yearRangeStart && $0.decadeStart <= yearRangeEnd }
    }
    /// One committed term's By-Month data, filtered to the active year range.
    private func filteredMonthData(for term: String) -> [MonthFrequency] {
        let cal = Calendar(identifier: .gregorian)
        return (monthDataByTerm[term] ?? []).filter {
            let y = cal.component(.year, from: $0.date); return y >= yearRangeStart && y <= yearRangeEnd
        }
    }
    /// One committed term's By-Day data, filtered to the active year range.
    ///
    /// Off the stored label, for the reason `filteredDayData` gives (#1327).
    private func filteredDayData(for term: String) -> [DayFrequency] {
        (dayDataByTerm[term] ?? []).filter {
            guard let y = $0.year else { return false }
            return y >= yearRangeStart && y <= yearRangeEnd
        }
    }

    /// Appends the live `termInput` as a comparison term (Return / ＋): trims, de-dups
    /// case-insensitively, enforces `maxCompareTerms`, clears the field, and reloads.
    private func addTerm() {
        let term = termInput.trimmingCharacters(in: .whitespaces)
        guard !term.isEmpty, !atCompareCap else { return }
        guard !committedTerms.contains(where: { $0.caseInsensitiveCompare(term) == .orderedSame }) else {
            termInput = ""
            return
        }
        committedTerms.append(term)
        termInput = ""
        #if os(iOS)
        // #559: the term is committed, so the field's work is done — give the screen back. Left up,
        // the keyboard covers the chart it was typed to produce, and in landscape it covers
        // essentially all of it, with no way down: this view has no Done bar and nothing else here
        // resigns first responder.
        //
        // iOS only. On macOS the Return key committing a term and *keeping* focus is what lets a
        // second term be typed without reaching for the mouse, so resigning there would be a
        // regression rather than a fix.
        isTermFieldFocused = false
        #endif
        // A categorical axis can't compare (owner decision A) — fall back to By-Year on the 2nd term.
        if isComparing && chartAxis.isCategorical { chartAxis = .byYear }
        reloadData()
    }

    /// Removes a comparison term (chip ✕) and reloads (or clears when the last term goes).
    private func removeTerm(_ term: String) {
        committedTerms.removeAll { $0 == term }
        reloadData()
    }

    // MARK: - Saved & recent queries (D1 Phase 3)

    /// A snapshot of the current committed query (terms · axis · range · scope).
    private func currentQuery() -> SavedAnalyticsQuery {
        SavedAnalyticsQuery(id: UUID(), terms: committedTerms, axis: chartAxis,
                            yearStart: yearRangeStart, yearEnd: yearRangeEnd,
                            scopeVolumeIds: chartScope.volumeIds, scopeLabel: chartScope.label, savedAt: Date(),
                            // The PREFERENCE, not the effective unit: restoring must reinstate what
                            // the researcher asked for. `valueUnit` falls back to documents on an axis
                            // or query that cannot serve occurrences, and saving that fallback would
                            // quietly demote the query for every later restore.
                            valueUnit: storedValueUnit,
                            scopeRecord: chartScope.set?.record, scopeSearch: chartScope.set?.search)
    }

    /// `true` when the current query is already in the saved list (drives the star's filled state).
    private var isCurrentQuerySaved: Bool {
        guard !committedTerms.isEmpty else { return false }
        let q = currentQuery()
        return savedQueries.contains { $0.matchesQuery(q) }
    }

    /// Stars / un-stars the current query.
    ///
    /// Re-reads the stored list first so a concurrent Analytics window's saves survive: these lists
    /// live in per-window `@State` over one shared `UserDefaults` key, so writing this window's
    /// (possibly stale) copy wholesale would silently drop the other window's entries (review fix).
    private func toggleSaveCurrentQuery() {
        guard !committedTerms.isEmpty else { return }
        let q = currentQuery()
        var merged = AnalyticsQueryLists.queries(in: .saved)
        if let idx = merged.firstIndex(where: { $0.matchesQuery(q) }) {
            merged.remove(at: idx)
        } else {
            merged.insert(q, at: 0)
        }
        savedQueries = merged
        AnalyticsQueryLists.store(merged, in: .saved)
    }

    /// Records the current committed query as the most-recent (de-duplicated, capped), unless Log
    /// Research Sessions is off (L174, answer 812). Called from `reloadData` on each committed search, once its scope's own
    /// years are known: until row L194 every chart opened on the same ones.
    /// It writes ONLY the recents key, so recording a recent can never clobber another window's saved
    /// queries.
    private func recordRecentQuery() {
        guard !committedTerms.isEmpty else { return }
        recentQueries = AnalyticsQueryLists.recordRecent(currentQuery())
    }

    /// Restores a saved/recent query — terms, axis, year range, and scope together — then re-runs.
    private func restoreQuery(_ q: SavedAnalyticsQuery) {
        committedTerms = q.terms
        chartAxis = q.axis
        years.open(q)
        chartScope = CorpusChartScope(volumeIds: q.scopeVolumeIds, label: q.scopeLabel, record: q.scopeRecord,
                                      search: q.scopeSearch)
        storedValueUnit = q.valueUnit ?? .documents
        termInput = ""
        reloadData()
    }

    /// Loads saved + recent queries (`AnalyticsQueryLists`). Called once on appearance, and again when
    /// Settings clears either list. A concurrent window's other changes are not observed here, but they
    /// are never *lost*: both mutators re-read the stored list before writing, so this window's list is
    /// at worst visually stale until it is next mounted.
    private func loadQueries() {
        savedQueries = AnalyticsQueryLists.queries(in: .saved)
        recentQueries = AnalyticsQueryLists.queries(in: .recent)
    }

    // MARK: - Research-grade export (D3)

    /// The methods statement stamped onto this chart's export — what was counted, over which corpus,
    /// with which value mode, plus the caveats the view shows on screen only conditionally: the kit's
    /// (`CorpusAnalyticsExport.provenance`, row Copy-1b), over what this screen holds. The unit is the
    /// EFFECTIVE one, not the preference: a figure exported from an axis that cannot serve
    /// occurrences contains document counts, whatever the picker still says.
    private var exportProvenance: AnalyticsProvenance {
        CorpusAnalyticsExport.provenance(
            terms: committedTerms, axis: chartAxis, scopeLabel: chartScope.set == nil ? chartScope.label : nil,
            set: chartScope.countedSet(resources: .bundled),
            indexedVolumes: appState.indexedVolumes, yearRange: yearRangeStart...yearRangeEnd,
            isNormalized: isNormalized, normalizationMode: effectiveNormalizationMode, unit: valueUnit,
            showsFitLine: showFitLine, decadesAreCut: decadesAreCut)
    }

    /// The heading over the chart, and the title of what it saves: the quoted term(s) and the active grouping
    /// (`CorpusAnalyticsExport.figureTitle(terms:axis:locale:)`), which is the rule for a phrase's own marks too (#1761).
    private var exportFigureTitle: String {
        CorpusAnalyticsExport.figureTitle(terms: committedTerms, axis: chartAxis)
    }

    /// The heading over the chart, which every section draws.
    private var chartHeading: some View {
        Text(exportFigureTitle)
            .font(.headline)
            .padding(.horizontal)
    }

    /// Whether a scope leaves out any of the documents this device has indexed.
    private var isScoped: Bool { chartScope.isNarrowed }

    /// The data table behind the active chart (D3), or `nil` when nothing is committed.
    ///
    /// Built for every committed term, so a D1 comparison exports the same shape as a single term.
    private var exportTable: ChartInspectorData? {
        guard !committedTerms.isEmpty else { return nil }
        let series: [(term: String, points: [CorpusSeriesPoint])] = committedTerms.map { term in
            let points: [CorpusSeriesPoint]
            switch chartAxis {
            case .byYear:
                points = filteredYearData(for: term).map {
                    CorpusSeriesPoint(periodLabel: "\($0.year)", denominatorKey: $0.year, count: $0.count)
                }
            case .byDecade:
                points = filteredDecadeData(for: term).map {
                    CorpusSeriesPoint(periodLabel: "\($0.decadeStart)s", denominatorKey: $0.decadeStart, count: $0.count)
                }
            case .byMonth:
                points = filteredMonthData(for: term).map {
                    CorpusSeriesPoint(periodLabel: $0.label, denominatorKey: nil, count: $0.count)
                }
            case .byDay:
                points = filteredDayData(for: term).map {
                    // #1327: the stored day, which is what the on-screen table prints. This table
                    // is the CSV and the VoiceOver chart descriptor, and while it formatted the
                    // point's instant in the device's zone it could name a different day from the
                    // one on screen for every row, not only across a year boundary.
                    CorpusSeriesPoint(periodLabel: $0.label, denominatorKey: nil, count: $0.count)
                }
            case .bySubseries:
                points = (subseriesDataByTerm[term] ?? []).map {
                    CorpusSeriesPoint(periodLabel: $0.subseries, denominatorKey: nil, count: $0.count)
                }
            case .byVolume:
                points = (volumeDataByTerm[term] ?? []).map {
                    CorpusSeriesPoint(periodLabel: volumeTitle($0.volumeId), denominatorKey: nil, count: $0.count)
                }
            }
            return (term: term, points: points)
        }
        let totals: [Int: Int]
        switch chartAxis {
        case .byYear:   totals = documentTotalsByYear
        case .byDecade: totals = documentTotalsByDecade
        default:        totals = [:]
        }
        return AnalyticsChartTables.corpusSeriesTable(
            id: "corpus.\(chartAxis.rawValue)",
            title: exportFigureTitle,
            periodColumn: exportPeriodColumn,
            seriesByTerm: series,
            totals: totals,
            isNormalized: isNormalized,
            // Passed explicitly rather than left to the default, so the exported table's unit is
            // the one this view plotted — the two cannot drift apart silently.
            unit: valueUnit
        )
    }

    /// The period column's header for the active axis.
    private var exportPeriodColumn: String {
        switch chartAxis {
        case .byYear:      return String(localized: "analytics.axis.year", defaultValue: "Year")
        case .byDecade:    return String(localized: "analytics.axis.decade", defaultValue: "Decade")
        case .byMonth:     return String(localized: "analytics.axis.month", defaultValue: "Month")
        case .byDay:       return String(localized: "analytics.axis.date", defaultValue: "Date")
        case .bySubseries: return String(localized: "analytics.axis.subseries", defaultValue: "Subseries")
        case .byVolume:    return String(localized: "analytics.axis.volume", defaultValue: "Volume")
        }
    }

    /// `true` when there is committed data to export.
    private var canExport: Bool {
        !committedTerms.isEmpty && !isAllResultDataEmpty
    }

    /// `true` when the active axis can be rendered as a figure (D3 Phase 1 covers the date axes; the
    /// categorical breakdowns and the heat matrix follow).
    private var canExportFigure: Bool {
        canExport && chartAxis.isDateBased
    }

    /// The chart drawn onto an exported figure — the SAME builders the screen uses, with every label
    /// pre-resolved here (exported content is environment-detached and cannot reach `appState`).
    @ViewBuilder
    private var exportFigureChart: some View {
        let xLabel = exportPeriodColumn
        if isComparing {
            switch chartAxis {
            case .byYear, .byDecade:
                compareIntChart(
                    lines: committedTerms.map { (term: $0, line: periodLine(for: $0)) },
                    xLabel: xLabel,
                    totals: chartAxis == .byYear ? documentTotalsByYear : documentTotalsByDecade,
                    decadeStride: chartAxis == .byDecade
                )
            default:
                compareDateChart(
                    lines: committedTerms.map { (term: $0, line: datedLine(for: $0)) },
                    xLabel: xLabel,
                    xDomain: exportDateDomain
                )
            }
        } else {
            switch chartAxis {
            case .byYear, .byDecade:
                let coloring = termSegments
                let titles = resolvedSourceTitles(coloring.series)
                VStack(alignment: .leading, spacing: 10) {
                    // The chart hides Swift Charts' legend, so the figure must carry the color key
                    // itself or its colored segments mean nothing to a reader.
                    if !coloring.series.isEmpty {
                        figureSourceLegend(coloring.series, titles: titles)
                    }
                    singleTermDateChart(
                        segments: coloring.segments,
                        scale: sourceScale(coloring.series),
                        curve: periodLine(for: committedTerm),
                        totals: chartAxis == .byYear ? documentTotalsByYear : documentTotalsByDecade,
                        xLabel: xLabel,
                        decadeStride: chartAxis == .byDecade,
                        showsFitLine: showFitLine
                    )
                }
            default:
                // Month/Day single-term: one series, so the compare builder renders it identically
                // without the per-volume coloring those axes never had.
                compareDateChart(
                    lines: [(term: committedTerm, line: datedLine(for: committedTerm))],
                    xLabel: xLabel,
                    xDomain: exportDateDomain
                )
            }
        }
    }

    /// The date domain for the Month/Day figures, matching the on-screen charts.
    private var exportDateDomain: ClosedRange<Date> {
        let cal = Calendar(identifier: .gregorian)
        let start = cal.date(from: DateComponents(year: yearRangeStart, month: 1, day: 1)) ?? .distantPast
        let end = cal.date(from: DateComponents(year: yearRangeEnd, month: 12, day: 31)) ?? .distantFuture
        return start...end
    }

    /// Renders the active chart as a publication figure and shares (iOS) or saves (macOS).
    ///
    /// - Parameter format: PNG or PDF.
    private func exportFigure(_ format: AnalyticsFigureFormat) {
        guard canExportFigure else { return }
        let provenance = exportProvenance
        let canvas = AnalyticsFigureCanvas(provenance: provenance) { exportFigureChart }
        guard let data = AnalyticsFigureExporter.render(canvas, format: format) else {
            exportError = String(localized: "analytics.export.error.render",
                                 defaultValue: "The app couldn’t draw the figure. Try again.")
            return
        }
        let filename = AnalyticsExportDelivery.filenameStem(title: provenance.figureTitle, date: provenance.exportDate)
            + "." + format.pathExtension
        switch AnalyticsExportDelivery.deliver(data: data, filename: filename, contentType: format.contentType) {
        case .share(let item): exportShareItem = item
        case .saved, .cancelled: break
        case .failed(let reason): exportError = reason
        }
    }

    /// Writes the active chart's provenance-stamped CSV, then shares (iOS) or saves (macOS).
    private func exportCSV() {
        guard let table = exportTable else { return }
        let provenance = exportProvenance
        let filename = AnalyticsExportDelivery.filenameStem(title: provenance.figureTitle, date: provenance.exportDate) + ".csv"
        switch AnalyticsExportDelivery.deliver(text: table.provenancedCSV(provenance), filename: filename) {
        case .share(let item): exportShareItem = item
        case .saved, .cancelled: break
        case .failed(let reason): exportError = reason
        }
    }

    /// `true` on a compact-width layout (iPhone portrait, and most iPhones in
    /// landscape) — used to tighten the year-range bar where horizontal space is scarce.
    /// Always `false` on macOS / regular-width iPad.
    private var isCompactWidth: Bool { horizontalSizeClass == .compact }

    /// `true` in iPhone portrait (compact width + regular height), where rotating to
    /// landscape gives the chart noticeably more room. Drives the landscape hint.
    private var showsLandscapeHint: Bool {
        horizontalSizeClass == .compact && verticalSizeClass == .regular
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Group {
                if appState.analyticsService == nil {
                    BootPlaceholderView().givesWayToIndexFailure(in: appState)
                } else {
                    // #559, the other half: committing a term resigns focus, but a user who
                    // typed and then changed their mind needs a way down too. Dragging the chart
                    // area dismisses interactively. Available on macOS since 13 and inert there,
                    // so no `#if` — a Mac has no software keyboard to dismiss.
                    VStack(spacing: 0) {
                        // D1: the comparison-term chips sit above the consolidated filter row.
                        termChipsRow
                        // Wave B: one consolidated filter row (term + scope / range / group-by chips)
                        // replaces the four stacked bars, so the chart lands above the fold.
                        filterRow
                        countedSetLine
                        if chartAxis.isCategorical && !committedTerm.isEmpty {
                            categoricalYearNote
                        }
                        Divider()
                        // Hide the hand-off link when there's nothing to view — during the async fetch
                        // (data arrays momentarily empty) or a genuine zero-match term (Win 3) — and
                        // while comparing (owner decision C): a per-term overlay has no single
                        // "these documents" population to drill into.
                        if !isComparing && !committedTerm.isEmpty && handoffHasDocuments {
                            searchHandoffBar
                            Divider()
                        }
                        if showsLandscapeHint && !committedTerm.isEmpty && viewMode == .chart {
                            landscapeHint
                        }
                        // Fill the space below the filter row so the VStack takes the whole
                        // window/sheet height and `filterRow` pins to the top. Without this the
                        // VStack shrink-wraps and the macOS window centers it — floating the term
                        // field mid-window (Wave B made this prominent: one compact row replaced the
                        // four tall bars that used to mask the missing greedy frame).
                        contentArea
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .scrollDismissesKeyboard(.interactively)
                }
            }
            // iOS omits the nav title so the full nav-bar width goes to the trailing analytics
            // controls, which otherwise crowd/truncate against a centered title on narrow iPhones
            // (#219). The accessible screen name is preserved by naming the content container
            // (children: .contain keeps the chart/table/toolbar elements individually navigable).
            // macOS keeps the title for its window title bar.
            #if os(macOS)
            .navigationTitle(
                String(localized: "analytics.title", defaultValue: "Corpus Analytics")
            )
            #else
            .accessibilityElement(children: .contain)
            .accessibilityLabel(String(localized: "analytics.title", defaultValue: "Corpus Analytics"))
            #endif
            .toolbar { toolbarContent }
        }
        #if os(macOS)
        .frame(minWidth: 680, minHeight: 520)
        #endif
        // D3: anchored on the outermost view (not the inner `Group`, which would apply the
        // presentation per child — see the Group-modifier gotcha).
        .sheet(item: $exportShareItem) { item in
            AnalyticsExportShareSheet(item: item)
        }
        .alert(String(localized: "analytics.export.error.title", defaultValue: "Export Failed"),
               isPresented: Binding(get: { exportError != nil }, set: { if !$0 { exportError = nil } })) {
            Button(String(localized: "common.ok", defaultValue: "OK"), role: .cancel) { exportError = nil }
        } message: {
            Text(exportError ?? "")
        }
        // Seed the default year-range end from the corpus span, then apply any
        // constructor parameter (iOS sheet presentation — a fresh `AnalyticsView`
        // instance is created each time the sheet opens).
        .task {
            seriesCount = defaultSeriesCount
            loadQueries()   // D1 Phase 3: saved + recent queries
            seedDefaultYearRange()
            applyAnalyticsParameters(initialParameters)
            #if os(macOS)
            // A FRESH macOS `frus.analytics` window is created AFTER the producer set
            // `pendingAnalytics` and opened it directly (relay elimination, PR 2). `initialParameters`
            // is always nil on macOS (the scene mounts `AnalyticsView()`), and the `.onChange` below
            // never fires for a value set BEFORE this view subscribed — so drain the hand-off here on
            // first open, mirroring `MacSearchWindowView`/`WordCloudWindowContent`. Without this the
            // window opens on the empty "enter a term" state and the term/date-range are lost.
            if let pending = appState.consumeHandoff(\.pendingAnalytics, for: .macAnalytics) {
                applyAnalyticsParameters(pending)
            }
            #endif
        }
        // Delete Recorded Sessions… and Erase Everything clear these lists while this window may be open (L174).
        .onChange(of: appState.analyticsQueryClears) { loadQueries() }
        // Re-seed when a new handoff arrives while the view is already on screen
        // (macOS `frus.analytics` Window — a long-lived instance reused across
        // openWindow calls). `MainWindowView` opens the window; this clears the
        // pending value once consumed, mirroring `MacSearchWindowView`'s
        // `pendingSearch` handling.
        // Re-seed when a new hand-off arrives while a window is already open. macOS `frus.analytics`
        // is a long-lived singleton (`.macAnalytics`); iOS seeds via `initialParameters` (BrowserView),
        // so on iOS this consumes nothing (the hand-off targets the producing window, not `.macAnalytics`).
        // Switching to Occurrences after a documents-mode search has to fetch the series that
        // search deliberately skipped — and it re-runs `reloadData()` to do it, rather than a
        // second fetch path of its own.
        //
        // That is the whole design, and it was learned the hard way: a dedicated lazy loader had to
        // own a second in-flight flag and a second producer against `fetchToken`, and an adversarial
        // review found four user-reachable failures in it, including a one-click deterministic wedge
        // (restore a saved Occurrences query -> the trigger steals the token from the reload that
        // just started -> every document series discarded and the spinner never clears). One
        // producer, one token, one flag is worth re-running six cached document queries for.
        //
        // No axis trigger is needed: `reloadData()`'s gate reads the PREFERENCE, not
        // `measureApplies`, so a search made on any axis with Occurrences selected already fetched
        // the series.
        .onChange(of: storedValueUnit) { _, _ in
            guard storedValueUnit == .occurrences, committedTerms.count == 1,
                  let term = committedTerms.first,
                  occurrenceYearDataByTerm[term] == nil else { return }
            reloadData()
        }
        .onChange(of: appState.pendingAnalytics) { _, _ in
            guard let params = appState.consumeHandoff(\.pendingAnalytics, for: .macAnalytics) else { return }
            applyAnalyticsParameters(params)
        }
        // The hand-off link's count (#1756): taken again whenever the search it would open changes —
        // the term, the axis, the years, the scope — and whenever the chart runs again, so a re-run
        // after indexing recounts. `task(id:)` cancels the count it replaces.
        .task(id: handoffCountKey) {
            await countHandoffMatch(for: handoffCountKey)
        }
        // Row L194: an open chart follows its set, so a document tagged in another window is counted.
        .background {
            if let record = chartScope.set?.followed {
                ReaderSetObserver(record) {
                    setChanges += 1
                    if !committedTerms.isEmpty { reloadData() }
                }
                .id(record)
            }
        }
    }

    // MARK: - Cross-View Handoff (Search ↔ Analytics)

    /// Applies a `Search → Analytics` handoff: seeds the term and (if present)
    /// the year-range bounds, then runs the chart query immediately so the user
    /// lands on a populated chart rather than an empty "enter a term" prompt.
    /// Seeds the last of ``years`` to the most recent corpus year on first appearance.
    /// The `@State` initialiser can't read `appState`, so the field starts at a
    /// placeholder and is corrected here once. Runs at most once per view
    /// lifetime so it never clobbers a range the user has since adjusted.
    private func seedDefaultYearRange() {
        guard !didSeedYearRange else { return }
        didSeedYearRange = true
        years = AnalyticsYears(bounds: ChartScrubRange.corpusFirstYear...max(ChartScrubRange.corpusFirstYear, corpusMaxYear))
    }

    private func applyAnalyticsParameters(_ params: AnalyticsParameters?) {
        guard let params else { return }
        let term = params.term.trimmingCharacters(in: .whitespaces)
        guard !term.isEmpty else { return }
        termInput = ""   // The word has its chip. Left in the field, it began the next one that the reader typed.
        // Always assign the years and the scope (including none) so a later corpus-wide handoff
        // clears those left over from a previous one on the long-lived macOS window. Until row L194 the years
        // stayed, so a search with no dates opened a chart of an earlier search's.
        years.open(params)
        chartScope = CorpusChartScope(volumeIds: params.scopeVolumeIds, label: params.scopeLabel, record: params.scopeRecord,
                                      search: params.scopeSearch)
        runSearch(term: term)
    }

    /// Opens the `Analytics → Search` hand-off: ``handoffDestination``, the search whose count
    /// the link prints, and switches to Search.
    ///
    /// Carries `committedTerm` over as `keywords`, the active scope — volumes as a filter, and a set of documents as the set
    /// that Search runs inside and names (row L194) — so a Word Cloud →
    /// Analytics → Search chain lands on the documents the scoped chart drew from — and, on a
    /// date-based axis whose range the reader narrowed, the years as a `DateRange` (January 1st of
    /// the start year through December 31st of the end year). Search reads those years by its own
    /// rule, a document whose dates overlap them, which is why the link counts by Search and not by
    /// the chart (#1756, ``AnalyticsSearchHandoff``). Mirrors the `pendingSearch` handoff used
    /// throughout the app (see `PersonIndexView`, `IndexingSummaryCard`, `MacDocumentView`).
    private func openMatchingDocumentsInSearch() {
        guard let destination = handoffDestination else { return }
        let target = closeWindow.handOffTarget(from: sceneID)
        appState.openSearch(destination.parameters, inside: destination.set, from: target)
        #if DEBUG
        print("[AnalyticsView] Handoff to Search — term: \"\(committedTerm)\", dateRange: \(String(describing: destination.parameters.dateRange)), scopeVolumes: \(chartScope.volumeIds?.count ?? 0), set: \(destination.set?.documentKeys.count ?? 0)")
        #endif
        navigateToSearch(frontingHandOffTo: target)
    }

    /// Direction-A drill-in handoff: open Search scoped to a specific subseries or
    /// volume (the `volumeIds` of a single tapped bar/row), carrying the committed
    /// term along. Used by the tappable By-Subseries / By-Volume charts and tables so
    /// the researcher can go straight from "this subseries/volume has N matches" to
    /// the documents themselves. No date range is applied — these axes are not
    /// date-based.
    ///
    /// The search is the kit's, as the link's is (`CorpusChartScope.destination(term:years:bar:)`): over the documents' own
    /// text (#1306), since a tapped bar makes the same offer — this subseries has N matches, go and see them — and in the
    /// scope's documents alone, since the bar counts no others.
    private func openScopedDocumentsInSearch(volumeIds: [String]) {
        guard !volumeIds.isEmpty,
              let destination = chartScope.destination(term: committedTerm, years: nil, bar: volumeIds) else { return }
        let target = closeWindow.handOffTarget(from: sceneID)
        appState.openSearch(destination.parameters, inside: destination.set, from: target)
        #if DEBUG
        print("[AnalyticsView] Scoped handoff to Search — term: \"\(committedTerm)\", volumes: \(volumeIds.count)")
        #endif
        navigateToSearch(frontingHandOffTo: target)
    }

    /// Shared navigation tail for both handoff paths.
    ///
    /// On iOS, Analytics is a sheet over the Browse tab on iPhone and its own window on iPad —
    /// switch to the Search tab (now pre-filled via `pendingSearch`) and close. In the iPad window
    /// the close brings forward the main window `target` names, which is the window the search was
    /// addressed to (``AuxWindowCloseAction/handOffTarget(from:)``, #1368); the window publishes no
    /// scene of its own, so before #1368 the search went to `.anyWindow` and the close left the
    /// Home Screen. On macOS, Analytics is a standalone `frus.analytics` Window; the Search window
    /// is opened DIRECTLY (the MainWindowView relay is retired — provenance PR 2) and inherits this
    /// analytics window's provenance, while the analytics window stays open for side-by-side
    /// comparison.
    ///
    /// - Parameter target: The scene the search was addressed to.
    private func navigateToSearch(frontingHandOffTo target: SceneID?) {
        #if os(macOS)
        appState.bindTool(.search, to: appState.provenance(of: .analytics))
        openWindow.fronting(id: "frus.search")
        #else
        appState.openTab(.search, from: target)
        closeWindow(frontingHandOffTo: target)
        #endif
    }

    /// Resolves the indexed volume IDs belonging to a subseries label, using the same
    /// parsing the chart itself used to bucket documents (`CorpusAnalyticsService
    /// .subseries(fromVolumeId:)`) so the handoff scope matches the bar exactly.
    private func indexedVolumeIds(forSubseries subseries: String) -> [String] {
        appState.indexedVolumeIds
            .filter { CorpusAnalyticsService.subseries(fromVolumeId: $0) == subseries }
            .sorted()
    }

    /// Human-readable title for a volume ID, resolved from the manifest. Falls back
    /// to the raw volume ID when the manifest has no entry.
    private func volumeTitle(_ volumeId: String) -> String {
        appState.manifestStore.entry(forVolumeId: volumeId)?.displayTitle ?? volumeId
    }

    // The scope selector is now the filter row's `scopeChip` (Wave B).

    /// Subtle one-line hint, shown only in iPhone portrait, that rotating the device
    /// widens the chart. Non-modal; disappears in landscape and on iPad / macOS.
    private var landscapeHint: some View {
        HStack(spacing: 6) {
            Image(systemName: "rotate.right")
            Text(String(localized: "analytics.landscapeHint",
                        defaultValue: "Rotate to landscape for a wider chart"))
        }
        .font(.caption2)
        .foregroundStyle(.tertiary)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .accessibilityHidden(true)
    }

    // The year-range control and administration presets are now the filter row's `yearChip` /
    // `adminPresetChip` (Wave B).

    // MARK: - Search Handoff Bar

    /// The search the "View N documents ↗" link opens now (#1756), with the set it opens it inside: the committed term, the
    /// scope and, on a date-based axis whose years leave out some of the scope's, those years. `nil` until a set has been read.
    private var handoffDestination: AnalyticsSearchHandoff.Destination? {
        chartScope.destination(term: committedTerm, years: chartAxis.isDateBased && years.areNarrowed ? chosenYears : nil)
    }

    /// ``handoffMatch`` when it was taken for the search the link would open now, and otherwise
    /// `nil`: the link then reads without a number until Search has counted, rather than print a
    /// count for years no longer chosen.
    private var currentHandoffMatch: AnalyticsSearchHandoff.Match? {
        guard let match = handoffMatch, match.parameters == handoffDestination?.counted else { return nil }
        return match
    }

    /// What the hand-off link's count is taken for (#1756).
    private struct HandoffCountKey: Equatable {
        /// The search the link would open, as it's counted, or `nil` while nothing is committed, while terms are
        /// compared, until a set has been read, or for a term the chart refuses: the link is hidden then.
        let parameters: SearchParameters?
        /// The chart's run, so a run again after indexing counts again.
        let fetchToken: Int
        /// Whether the app has a search service yet: the count runs once it has.
        let hasSearchService: Bool
    }

    /// The hand-off count's key as the view stands.
    ///
    /// No search is counted for a term the chart refuses, an `=` word (``unsupportedExactTerms``):
    /// the link stays hidden over that empty state, as it was, and Search's exact-word filter
    /// re-reads every matched document's text, about a minute for `=government` over a full index
    /// (`IndexingPipeline.documentKeysMatching`).
    private var handoffCountKey: HandoffCountKey {
        let counted = !isComparing && !committedTerm.isEmpty && unsupportedExactTerms.isEmpty
        return HandoffCountKey(parameters: counted ? handoffDestination?.counted : nil,
                               fetchToken: fetchToken, hasSearchService: appState.searchService != nil)
    }

    /// Takes Search's count of the search the link opens, into ``handoffMatch``.
    ///
    /// A count not taken leaves the last one in place, which ``currentHandoffMatch`` does not show
    /// for other parameters, so the link reads without a number: that happens when a newer request
    /// cancels this one, and for a term Search refuses, which the chart refuses as well.
    ///
    /// - Parameter key: The request.
    private func countHandoffMatch(for key: HandoffCountKey) async {
        guard let parameters = key.parameters, let service = appState.searchService else { return }
        do {
            let match = try await AnalyticsSearchHandoff.match(for: parameters, in: service)
            guard !Task.isCancelled else { return }
            handoffMatch = match
        } catch {
            #if DEBUG
            print("[AnalyticsView] Hand-off count not taken — \(error)")
            #endif
        }
    }

    /// Whether the hand-off bar has documents to offer: Search's count once it is taken, and until
    /// then the chart's own, so the bar appears with the chart rather than after the count.
    private var handoffHasDocuments: Bool {
        if let match = currentHandoffMatch { return match.count > 0 }
        return matchedDocumentCount > 0
    }

    /// The link's words: Search's count of the documents it opens, once taken, and the link without
    /// a number until then (#1756).
    private var handoffLinkTitle: String {
        guard let match = currentHandoffMatch else {
            return String(localized: "analytics.handoff.viewDocuments.counting",
                          defaultValue: "View documents")
        }
        // #1374: "View 9162 documents" through a `%lld`.
        return String(format: String(localized: "analytics.handoff.viewDocuments %@",
                                     defaultValue: "View %@"),
                      CountCopy.documents(match.count))
    }

    /// The number of documents the chart plots for the current term/scope/range on the active axis
    /// — the sum of the plotted series, mirroring each chart section's own footnote math.
    ///
    /// It decides whether the hand-off bar shows only until Search has counted
    /// (``handoffHasDocuments``). It is not the link's number (#1756): the chart places a document
    /// at the year it begins and an undated one at its volume's first year, and Search, which the
    /// link opens, takes a document whose dates overlap the years and nothing undated.
    private var matchedDocumentCount: Int {
        // DOCUMENTS, whatever the chart is plotting: the date axes bypass `filteredYearData` and
        // `filteredDecadeData`, which follow the measure. When this was the link's number, reading it
        // off the active axis series made the button read "View 57,433 documents" in Occurrences mode
        // for a term with 39,405 matching documents. The other four axes never carry occurrences and
        // are already document counts.
        switch chartAxis {
        case .byYear:
            return (yearDataByTerm[committedTerm] ?? [])
                .filter { $0.year >= yearRangeStart && $0.year <= yearRangeEnd }
                .reduce(0) { $0 + $1.count }
        case .byDecade:
            return (decadeDataByTerm[committedTerm] ?? [])
                .filter { $0.decadeStart + 9 >= yearRangeStart && $0.decadeStart <= yearRangeEnd }
                .reduce(0) { $0 + $1.count }
        case .byMonth:     return filteredMonthData.reduce(0) { $0 + $1.count }
        case .byDay:       return filteredDayData.reduce(0) { $0 + $1.count }
        case .bySubseries: return subseriesData.reduce(0) { $0 + $1.count }
        case .byVolume:    return volumeData.reduce(0) { $0 + $1.count }
        }
    }

    /// The single document hand-off affordance (design Win 3): one "View N documents ↗" link
    /// carrying Search's count of the documents it opens (#1756), replacing the redundant two-part
    /// bar ("See the documents behind this chart" + a separate "View in Search" button).
    private var searchHandoffBar: some View {
        HStack(spacing: 8) {
            Button {
                openMatchingDocumentsInSearch()
            } label: {
                HStack(spacing: 4) {
                    Text(handoffLinkTitle)
                        .font(.caption.weight(.medium))
                    Image(systemName: "arrow.up.forward")
                        .font(.caption2)
                }
            }
            .buttonStyle(.borderless)
            // The reasons are in the ⓘ since row L176, on every platform; they were in this help, which only a
            // pointer finds.
            .help(String(
                localized: "analytics.handoff.help.v3",
                defaultValue: "Open these documents in Search. Search’s count can differ from the chart’s, and the ⓘ says why."
            ))

            // Dispersion belongs here, beside the link's count, and NOT under a chart's totals
            // footnote: it decomposes the link's count, from the same keys (#1756), so beneath a
            // chart's total it would read as a decomposition of a number it does not share.
            dispersionFootnote

            Spacer(minLength: 0)
        }
        .padding(.horizontal)
        .padding(.vertical, 6)
    }

    // MARK: - Consolidated filter row (Wave B)

    /// The term entry field. D1: an "Add a term…" field that appends on Return (each committed term
    /// becomes a chip); the placeholder reads "Term…" for the first, then "Add a term…".
    ///
    /// ## Why one `@FocusState` is safe here despite two instantiations
    /// `filterRow` puts this field inside a `ViewThatFits`, so it is built **twice** — once in the
    /// one-row candidate and once in the stacked one. Two views sharing a focus binding is normally
    /// a shape to avoid, because *setting* the binding to `true` leaves it ambiguous which of them
    /// receives focus.
    ///
    /// This code never sets it to `true`. The only write is `false`, in ``addTerm()``, and "no view
    /// is focused" is unambiguous no matter how many claim the binding. That is what makes the
    /// small fix legitimate instead of forcing `filterRow` to be restructured — and restructuring
    /// it would cost the one-row layout on macOS and the iPad sheet, which is the whole reason
    /// `ViewThatFits` is here.
    private var termField: some View {
        TextField(termFieldPlaceholder, text: $termInput)
            .textFieldStyle(.roundedBorder)
            .focused($isTermFieldFocused)
            .submitLabel(.search)
            .onSubmit { addTerm() }
            .disabled(atCompareCap)
            // A STABLE identity for UI tests, because this field's own placeholder is not one.
            // `termFieldPlaceholder` deliberately changes from "Term…" to "Add a term…" once a
            // term commits (D1, above), and XCUITest resolves a `TextField` by its placeholder
            // when nothing else is set — so `app.textFields["Term…"]` stopped matching the moment
            // the feature worked as designed, and two #559 regression tests failed on their SECOND
            // tap while the app was entirely correct. Identity that changes with copy is also
            // identity that changes with localization.
            .accessibilityIdentifier(Self.termFieldIdentifier)
    }

    /// The term field's stable test identity — deliberately not a localized string.
    static let termFieldIdentifier = "analytics.termField"

    private var termFieldPlaceholder: String {
        committedTerms.isEmpty
            ? String(localized: "analytics.term.placeholder", defaultValue: "Term…")
            : String(localized: "analytics.term.addPlaceholder", defaultValue: "Add a term…")
    }

    /// The Search / Add trigger — commits the field as a comparison term (D1). Labelled "Search" for
    /// the first term, "Add" thereafter; disabled when empty or at the term cap.
    private var searchButton: some View {
        Button(committedTerms.isEmpty
               ? String(localized: "analytics.search.button", defaultValue: "Search")
               : String(localized: "analytics.addTerm.button", defaultValue: "Add")) {
            addTerm()
        }
        .buttonStyle(.borderedProminent)
        .disabled(atCompareCap || termInput.trimmingCharacters(in: .whitespaces).isEmpty)
    }

    /// The comparison-term chips (D1) — one per committed term, colored by its series and removable
    /// with a ≥44pt ✕. Sits on its own row above the filter chips (owner decision D).
    @ViewBuilder
    private var termChipsRow: some View {
        if !committedTerms.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(committedTerms, id: \.self) { term in
                        HStack(spacing: 6) {
                            Circle().fill(termColor(term)).frame(width: 9, height: 9)
                            Text(term).font(.caption).lineLimit(1)
                            Button {
                                removeTerm(term)
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.secondary)
                                    .frame(width: 44, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(String(format: String(localized: "analytics.compare.chip.remove.a11y %@",
                                                                      defaultValue: "Remove %@ from comparison"), term))
                        }
                        .padding(.leading, 10)
                        .background(Capsule().fill(.quaternary.opacity(0.4)))
                    }
                    if atCompareCap {
                        Text(CountCopy.phrase(Self.maxCompareTerms,
                                              one: String(localized: "analytics.compare.cap.one",
                                                          defaultValue: "Comparing %@ term (the maximum)."),
                                              many: String(localized: "analytics.compare.cap.many",
                                                           defaultValue: "Comparing %@ terms (the maximum).")))
                            .font(.caption2).foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal)
            }
        }
    }

    /// The compact scope chip — the shared `AnalyticsScopeBar` in its `.chip` presentation,
    /// re-running against the committed term on change (the old `scopeBar`'s behavior).
    private var scopeChip: some View {
        AnalyticsScopeBar(
            indexedVolumeIds: appState.indexedVolumeIds,
            wholeScope: .indexed,
            volumeTitle: volumeTitle,
            // Under a set the bar is handed no volumes rather than none, so that it reads the set's name (`readerSets`).
            // It writes the volumes and then the label, and a choice of volumes lets go of a set.
            scopeVolumeIds: Binding(get: { chartScope.set == nil ? chartScope.volumeIds : [] },
                                    set: { ids in changeScope { $0.choose(volumeIds: ids, label: $0.label) } }),
            scopeLabel: Binding(get: { chartScope.label },
                                set: { label in changeScope { $0.choose(volumeIds: $0.volumeIds, label: label) } }),
            onChange: {
                guard !committedTerms.isEmpty else { return }
                reloadData()
            },
            // The bar's Topic-index door leaves this surface for the Browse tab, so a sheet
            // presentation has to close behind it (#1274); a window passes nil and stays.
            onNavigateAway: onNavigate,
            readerSets: ReaderSetsSection.Choice(chosen: chartScope.set?.record) { record, name in
                changeScope { $0.choose(.record(record), label: name) }
                guard !committedTerms.isEmpty else { return }
                reloadData()
            },
            presentation: .chip
        )
    }

    /// Has the chart count something else, as the scope's menu asks. The years of the scope it leaves go with it.
    private func changeScope(_ change: (inout CorpusChartScope) -> Void) {
        change(&chartScope)
        years.leaveScope()
    }

    /// Under the chips, while the chart counts a set (row L194, the owner's answers 1015 and 1018): how many of its documents
    /// are counted, in amber where some are in volumes this device hasn't indexed; or that its saved search is running. A set
    /// with nothing to count speaks in the chart's place.
    @ViewBuilder
    private var countedSetLine: some View {
        if !committedTerm.isEmpty, chartScope.set != nil {
            if let reading = chartScope.reading {
                if let line = CorpusAnalyticsCopy.countedSet(reading) {
                    CountedSetLine(text: line, isWarning: reading.notIndexed > 0)
                        .padding(.horizontal)
                        .padding(.bottom, 4)
                }
            } else if runsASavedSearch {
                HStack(spacing: 6) {
                    ProgressView().controlSize(.mini)
                    Text(CorpusAnalyticsCopy.runningTheSearch)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal)
                .padding(.bottom, 4)
            }
        }
    }

    /// The compact year-range chip, dimmed (not hidden) on the categorical axes whose breakdowns
    /// ignore the range — `categoricalYearNote` below the row explains it (design decision, Wave B).
    private var yearChip: some View {
        AnalyticsYearRangeBar(
            start: firstYear,
            end: lastYear,
            corpusMaxYear: corpusMaxYear,
            isCompactWidth: isCompactWidth,
            isCustom: years.canReset,
            onReset: { years.reset() },
            note: chartTakesYears ? CorpusAnalyticsCopy.yearsOnTheChart : nil,
            presentation: .chip
        )
        .controlSize(.small)   // match the sibling menu chips' height in the row
        .disabled(chartAxis.isCategorical)
        .opacity(chartAxis.isCategorical ? 0.45 : 1)
    }

    /// Whether the chart on the screen takes its years from two fingers, or from the Mac's pointer: one term's, by year or by
    /// decade (`singleTermDateChart`).
    private var chartTakesYears: Bool {
        viewMode == .chart && !isComparing && !committedTerm.isEmpty && [.byYear, .byDecade].contains(chartAxis)
    }

    /// The first year shown, as the reader sets it.
    private var firstYear: Binding<Int> {
        Binding(get: { yearRangeStart }, set: { years.choose(first: $0) })
    }

    /// The last year shown, as the reader sets it.
    private var lastYear: Binding<Int> {
        Binding(get: { yearRangeEnd }, set: { years.choose(last: $0) })
    }

    /// The Administration-preset menu (one tap sets the range to a president's term), re-homed from
    /// the old year-range bar into the filter row as a chip; dimmed with the year chip on categorical
    /// axes since it too only sets a year range. Absent until the profiles index loads.
    @ViewBuilder private var adminPresetChip: some View {
        let administrations = appState.administrationProfilesStore.index?.administrations ?? []
        if !administrations.isEmpty {
            AdministrationPresetMenu(
                administrations: administrations,
                corpusMaxYear: corpusMaxYear,
                yearStart: firstYear,
                yearEnd: lastYear
            )
            .menuStyle(.button)
            .buttonStyle(.bordered)
            .controlSize(.small)
            .disabled(chartAxis.isCategorical)
            .opacity(chartAxis.isCategorical ? 0.45 : 1)
        }
    }

    /// The "Group by" chip (Wave B) — replaces the toolbar axis picker. Opens a sectioned menu:
    /// "Over time" (the date-based axes) and "Broken down by" (the categorical axes), driven off the
    /// axis enum so the sections can't drift. Binds `$chartAxis`; no new state.
    private var groupByChip: some View {
        Menu {
            Section(String(localized: "analytics.axis.section.overTime", defaultValue: "Over time")) {
                ForEach(AnalyticsChartAxis.allCases.filter { $0.isDateBased }, id: \.self) { axis in
                    Button { chartAxis = axis } label: {
                        if axis == chartAxis {
                            Label(axis.pickerLabel, systemImage: "checkmark")
                        } else {
                            Text(axis.pickerLabel)
                        }
                    }
                }
            }
            Section(String(localized: "analytics.axis.section.brokenDown", defaultValue: "Broken down by")) {
                ForEach(AnalyticsChartAxis.allCases.filter { $0.isCategorical }, id: \.self) { axis in
                    Button { chartAxis = axis } label: {
                        if axis == chartAxis {
                            Label(axis.pickerLabel, systemImage: "checkmark")
                        } else {
                            Text(axis.pickerLabel)
                        }
                    }
                    // The categorical breakdowns can't compare multiple terms (owner decision A) —
                    // disabled while comparing; the date axes carry the per-term line comparison.
                    .disabled(isComparing)
                }
            }
        } label: {
            // Icon + bare axis label (no "Group by:" prefix) — parallels the sibling scope/year
            // chips' icon+value shape and is ~65pt narrower, which lets all four chips share one
            // un-clipped row on the narrow iPad sheet. The menu's sections carry the "group by"
            // meaning; `.help`/`.accessibilityLabel` restate it for pointer and VoiceOver users.
            HStack(spacing: 4) {
                Image(systemName: "chart.bar.xaxis")
                    .font(.caption2)
                Text(chartAxis.pickerLabel)
                    .font(.caption)
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .menuStyle(.button)
        .menuIndicator(.hidden)
        .buttonStyle(.bordered)
        .controlSize(.small)
        .disabled(committedTerm.isEmpty)
        .help(String(localized: "analytics.axis.help", defaultValue: "Group the chart"))
        .accessibilityLabel(String(format: String(localized: "analytics.axis.a11y %@",
                                                  defaultValue: "Group by: %@"), chartAxis.pickerLabel))
    }

    /// Footnote under the filter row on the categorical axes, explaining the dimmed year chip.
    private var categoricalYearNote: some View {
        Text(String(localized: "analytics.yearRange.categoricalNote",
                    defaultValue: "By Subseries and By Volume count every year, whatever years you’ve chosen."))
            .font(.caption2)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal)
            .padding(.bottom, 4)
    }

    /// The consolidated filter row (Wave B): term field + Search, then the scope / year-range /
    /// group-by / administration chips — `ViewThatFits` keeps everything on one row wherever the
    /// actual width allows (macOS window, `.page`-sized iPad sheet), and falls back to a term row
    /// plus a horizontally scrolling chip cluster only when genuinely narrow (iPhone). Replaces the
    /// four stacked filter bars so the chart lands above the fold on the iPad sheet.
    /// Width of the compact chip cluster's content, measured (P-1 residue).
    @State private var chipRowContentWidth: CGFloat = 0
    /// Width the chip cluster actually gets to show.
    @State private var chipRowVisibleWidth: CGFloat = 0

    /// Whether the chips do not all fit, and so a "there is more" cue is owed.
    ///
    /// The 1-point slack keeps a row that fits exactly from flickering a fade on a rounding
    /// difference between the two measurements.
    private var chipRowOverflows: Bool {
        chipRowVisibleWidth > 0 && chipRowContentWidth > chipRowVisibleWidth + 1
    }

    /// Opaque except for a short fade at the trailing edge — the standard overflow cue.
    private var chipFadeMask: some View {
        LinearGradient(
            stops: [
                .init(color: .black, location: 0),
                .init(color: .black, location: 0.9),
                .init(color: .black.opacity(0), location: 1)
            ],
            startPoint: .leading, endPoint: .trailing)
    }

    private var filterRow: some View {
        // Decide one-row vs. two-row by ACTUAL available width, not size class — an iPad sheet reports
        // compact width yet is wide enough for one row (that mismatch put the chips below the field).
        ViewThatFits(in: .horizontal) {
            // Preferred: everything on one row (iPad sheet, macOS window, regular-width iPad).
            HStack(spacing: 8) {
                termField.frame(minWidth: 150, maxWidth: 260)
                searchButton
                if !committedTerm.isEmpty {
                    scopeChip
                    yearChip
                    groupByChip
                    adminPresetChip
                }
            }
            // Fallback (iPhone / genuinely narrow): term row, then a horizontally scrolling chip cluster.
            VStack(spacing: 6) {
                HStack(spacing: 8) {
                    termField.frame(maxWidth: .infinity)
                    searchButton
                }
                if !committedTerm.isEmpty {
                    // **A trailing fade when — and only when — the chips overflow.**
                    // The row already scrolled, with `showsIndicators: false`, so a chip cut at the
                    // right edge read as a layout fault rather than as "there is more": the state
                    // the UI review's P-1 photographed. iOS auto-hides horizontal indicators, so the
                    // cue has to be drawn. Both widths are measured rather than assumed, because a
                    // permanent fade would dim a row that fits — which is most of them, on iPad.
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            scopeChip
                            yearChip
                            groupByChip
                            adminPresetChip
                        }
                        .padding(.vertical, 1)
                        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: {
                            chipRowContentWidth = $0
                        }
                    }
                    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: {
                        chipRowVisibleWidth = $0
                    }
                    .mask(chipRowOverflows ? AnyView(chipFadeMask) : AnyView(Rectangle()))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    // MARK: - Content Area

    @ViewBuilder
    private var contentArea: some View {
        if isLoading {
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if loadFailed {
            let message = CorpusAnalyticsCopy.indexDidNotAnswer(comparing: isComparing)
            ContentUnavailableView(message.title, systemImage: "exclamationmark.triangle",
                                   description: Text(message.detail))
        } else if !committedTerm.isEmpty, let reading = chartScope.reading,
                  let message = CorpusAnalyticsCopy.nothingToCount(reading) {
            // Row L194: ahead of No Results, which would say that no document of the set has the term.
            ContentUnavailableView(message.title, systemImage: Self.setSymbol(reading.kind), description: Text(message.detail))
        } else if committedTerm.isEmpty {
            ContentUnavailableView(
                String(localized: "analytics.prompt.title", defaultValue: "Enter a Term"),
                systemImage: "chart.bar.xaxis",
                description: Text(promptDetail)
            )
        } else if !unsupportedExactTerms.isEmpty {
            // Ahead of the No-Results branch on purpose: this state has matches, and a bare
            // "No Results" would read as "this word never appears" — the opposite of the truth.
            ContentUnavailableView(
                String(localized: "analytics.exactUnsupported.title",
                       defaultValue: "Exact-Word Charting Isn’t Available"),
                systemImage: "equal.circle",
                description: Text(
                    String(localized: "analytics.exactUnsupported.detail",
                           defaultValue: "\(unsupportedExactTerms.map { "=\($0)" }.formatted(.list(type: .and))) can’t be charted: Analytics counts by word stem in the search index, so it cannot tell “containment” from “container.” Remove the = to chart the stem, or use Search, whose exact-word filter re-reads the stored document text to keep only the exact word.")
                )
            )
        } else if isAllResultDataEmpty {
            let message = CorpusAnalyticsCopy.noResults(terms: committedTerms, scoped: isScoped)
            ContentUnavailableView(message.title, systemImage: "chart.bar", description: Text(message.detail))
        } else {
            // A comparison is chart-only, since the table shows a single term (D1 review fix), and
            // the view-mode toggle is disabled while comparing: `viewMode` is `.chart` then (#1583).
            switch viewMode {
            case .chart:
                chartContent
            case .table:
                tableContent
            }
        }
    }

    /// The symbol of a kind of set, over what the chart says of one with nothing to count: the one its own lists have.
    private static func setSymbol(_ kind: ReaderSetRecord.Kind?) -> String {
        switch kind {
        case .tag: "tag"
        case .collection: "folder"
        case .savedSearch: "magnifyingglass"
        case .workingCorpus, nil: "tray.full"
        }
    }

    /// `true` iff every backing data array is empty — used for the "No Results" state regardless of
    /// which granularity is selected. While comparing, checks EVERY committed term (a zero-match term
    /// in any position must not hide the other terms' lines — D1 review fix).
    private var isAllResultDataEmpty: Bool {
        if isComparing {
            return committedTerms.allSatisfy { term in
                (yearDataByTerm[term]?.isEmpty ?? true)
                    && (decadeDataByTerm[term]?.isEmpty ?? true)
                    && (monthDataByTerm[term]?.isEmpty ?? true)
                    && (dayDataByTerm[term]?.isEmpty ?? true)
                    && (subseriesDataByTerm[term]?.isEmpty ?? true)
                    && (volumeDataByTerm[term]?.isEmpty ?? true)
            }
        }
        return yearData.isEmpty
            && decadeData.isEmpty
            && monthData.isEmpty
            && dayData.isEmpty
            && subseriesData.isEmpty
            && volumeData.isEmpty
    }

    // MARK: - Chart Content

    @ViewBuilder
    private var chartContent: some View {
        ScrollView {
            occurrenceNotice
            switch chartAxis {
            case .byDecade:    decadeChartSection
            case .byYear:      yearChartSection
            case .byMonth:     monthChartSection
            case .byDay:       dayChartSection
            case .bySubseries: subseriesChartSection
            case .byVolume:    volumeChartSection
            }
        }
    }

    // MARK: - Source Color-Coding (By Year / By Decade)

    /// Series key for the folded long tail of volumes (`AnalyticsSourceColoring`'s).
    private static let otherSourceKey = AnalyticsSourceColoring.otherSourceKey

    /// A period-bucketed, source-colored chart segment (one stacked rectangle).
    private typealias SourceSegment = AnalyticsSourceColoring.SourceSegment

    /// One legend entry: a source series key and its total over the rendered slice.
    private typealias SourceSeries = AnalyticsSourceColoring.SourceSeries

    /// A single term's bars, for the chart on screen and the exported figure alike (row L172): FRUSCoreKit's
    /// `AnalyticsSourceColoring.termSegments`, over what this view holds. The bars follow the Measure picker (#1305),
    /// as the axis, the gray curve and the totals do.
    private var termSegments: (segments: [SourceSegment], series: [SourceSeries]) {
        AnalyticsSourceColoring.termSegments(
            documents: yearVolumeData, occurrences: occurrenceYearVolumeData, unit: valueUnit, axis: chartAxis,
            years: yearRangeStart...yearRangeEnd, seriesCount: seriesCount)
    }

    /// Color for a source series — palette by rank, gray for the folded "Other".
    private func sourceColor(_ key: String, index: Int) -> Color {
        key == Self.otherSourceKey ? .gray : ChartSeriesPalette.color(at: index)
    }

    /// Human label for a source series — a distilled volume label, or "Other volumes".
    private func sourceTitle(_ key: String) -> String {
        if key == Self.otherSourceKey {
            return String(localized: "analytics.chart.source.other", defaultValue: "Other volumes")
        }
        let subseries = CorpusAnalyticsService.subseries(fromVolumeId: key) ?? ""
        let title = appState.manifestStore.entry(forVolumeId: key)?.displayTitle ?? ""
        return ChronologyViewModel.distilledVolumeLabel(volumeId: key, subseries: subseries, title: title)
    }

    /// The color scale (domain + range) for a source-colored chart, in series order.
    private func sourceScale(_ series: [SourceSeries]) -> (domain: [String], range: [Color]) {
        (series.map(\.key), series.enumerated().map { sourceColor($0.element.key, index: $0.offset) })
    }

    /// Textual legend for the source colors — the non-color channel (volume name +
    /// count) so the encoding is fully available to VoiceOver and color-blind users.
    private func sourceLegend(_ series: [SourceSeries]) -> some View {
        LazyVGrid(
            columns: [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)],
            alignment: .leading, spacing: 4
        ) {
            ForEach(Array(series.enumerated()), id: \.element.id) { index, s in
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(sourceColor(s.key, index: index))
                        .frame(width: 10, height: 10)
                    Text(sourceTitle(s.key))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    // Same unit-less raw total as the exported figure's legend — labelled here too,
                    // so the screen and the figure agree.
                    Text(CorpusAnalyticsCopy.legendCount(s.total, unit: valueUnit))
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.tertiary)
                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(Text(CorpusAnalyticsCopy.legendAccessibilityLabel(
                    volume: sourceTitle(s.key), total: s.total, unit: valueUnit)))
            }
        }
        .padding(.horizontal)
    }

    // MARK: - Normalization Math (CA-4)

    /// The plotted y-value for a raw `count` in `period`, honoring the active
    /// normalization mode. In raw mode this is the count itself (as a `Double`). In
    /// `% of documents` mode it is `count / totals[period] * 100`; a period whose corpus
    /// total is missing or zero yields `nil` (divide-by-zero guard) so the caller can
    /// omit that mark rather than plot a bogus value.
    ///
    /// `totals` is `documentTotalsByYear` for the By-Year axis and
    /// `documentTotalsByDecade` for the By-Decade axis — the scoped corpus denominator
    /// fetched in `reloadData()`, keyed the same way the chart buckets its periods.
    private func normalizedValue(count: Int, period: Int, totals: [Int: Int]) -> Double? {
        guard isNormalized else { return Double(count) }
        guard let total = totals[period], total > 0 else { return nil }
        return Double(count) / Double(total) * 100.0
    }

    /// Y-axis title for the date charts — "Documents" in raw mode, "% of documents"
    /// when the normalization toggle is active for the axis.
    /// What this view's numbers count, as the researcher last chose.
    ///
    /// Read through ``valueUnit``, never directly: the preference persists across axes, but only
    /// By Year and By Decade can serve occurrences, so the effective unit falls back to documents
    /// elsewhere rather than the picker's choice silently applying where no data backs it.
    @AppStorage(AnalyticsValueUnit.storageKey) private var storedValueUnit: AnalyticsValueUnit = .documents

    /// What this view's numbers actually count right now.
    ///
    /// Documents whenever occurrences cannot be served: on an axis without an occurrence series, or
    /// for a query shape that has no honest occurrence count (see ``OccurrenceAvailability``). The
    /// fallback is silent in the data and **loud in the UI** — `occurrenceNotice` states the reason —
    /// because a chart that quietly switched units would be the exact defect this workstream removed.
    private var valueUnit: AnalyticsValueUnit {
        guard storedValueUnit == .occurrences, measureApplies, occurrenceAvailability.isAvailable
        else { return .documents }
        return .occurrences
    }

    /// Whether a measure other than documents can be offered on the current axis.
    ///
    /// By Year and By Decade only — the same two axes normalisation applies to, and for the same
    /// underlying reason: they are the axes with a per-period series the service can produce. Only
    /// `termOccurrencesByYear` exists; the sub-year and categorical axes would each need their own
    /// method with its own population reasoning, which is deliberately not in this change.
    ///
    /// Separate from ``normalizationApplies`` even though the two currently agree: they answer
    /// different questions (what is counted vs. whether it is divided by a denominator), and
    /// collapsing them would make the next axis-scope change edit the wrong one.
    private var measureApplies: Bool {
        chartAxis == .byYear || chartAxis == .byDecade
    }

    private var valueAxisLabel: String {
        isNormalized
            ? AnalyticsValueUnit.axisLabel(unit: valueUnit, isNormalized: true)
            : AnalyticsValueUnit.axisLabel(unit: valueUnit, isNormalized: false)
    }

    /// Y-axis marks for the date charts: percent-formatted value labels in normalized
    /// mode (the plotted values are already 0–100). In raw mode the value labels use
    /// Swift Charts' framework-default formatting (locale thousands grouping, e.g.
    /// "4,187"), preserving the original document-count axis byte-for-byte — the raw
    /// path only supplies grid line + tick + a default `AxisValueLabel()`, exactly as
    /// before this axis was made explicit for the normalized mode. Its marks are whole numbers
    /// (row L194): over one or two documents, which a small set often comes to, the framework's own
    /// counted in halves.
    @AxisContentBuilder
    private var valueAxisMarks: some AxisContent {
        AxisMarks(values: isNormalized ? .automatic : .automatic(minimumStride: 1)) { value in
            AxisGridLine()
            AxisTick()
            if isNormalized {
                AxisValueLabel {
                    if let percent = value.as(Double.self) {
                        Text(verbatim: "\(AnalyticsChartTables.axisShare(percent))%")
                    }
                }
            } else {
                AxisValueLabel()
            }
        }
    }

    /// VoiceOver value string for a source segment, reflecting the active mode: the raw
    /// document count, or the plotted share as a percentage.
    private func sourceValueA11y(count: Int, plotted: Double) -> String {
        if isNormalized {
            return String(
                format: String(localized: "analytics.chart.source.share.a11y %@",
                               defaultValue: "%@ percent of documents"),
                AnalyticsChartTables.formatShare(plotted))
        }
        return valueUnit.accessibilityPhrase(count: count)
    }

    /// Caption disclosing the active normalization mode beneath the By-Year / By-Decade
    /// charts. Only shown when `% of documents` is active; says what is divided by what, over the
    /// volumes counted (`CorpusAnalyticsCopy.shareCaption(byDecade:scoped:inSet:)`).
    @ViewBuilder
    private var normalizationCaption: some View {
        if isNormalized {
            Text(CorpusAnalyticsCopy.shareCaption(byDecade: chartAxis == .byDecade, scoped: isScoped, inSet: chartScope.set != nil))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Single-term date chart (shared by the screen and the D3 figure export)

    /// The source-colored bar chart for the By-Year / By-Decade axes.
    ///
    /// Called by both the on-screen section and the exported figure, so the published image cannot
    /// drift from what the app shows.
    ///
    /// - Parameters:
    ///   - segments: The stacked per-(period, source) segments.
    ///   - scale: The color scale's domain and range.
    ///   - curve: The line through the bars' tops, at zero and broken where there is no bar.
    ///   - totals: The corpus denominator for the axis.
    ///   - xLabel: The x-axis title.
    ///   - decadeStride: Whether the marks are decades', whose axis runs over whole ones.
    ///   - showsFitLine: Whether to draw the curve.
    private func singleTermDateChart(
        segments: [SourceSegment],
        scale: (domain: [String], range: [Color]),
        curve: [ChartLinePoint<Int>],
        totals: [Int: Int],
        xLabel: String,
        decadeStride: Bool,
        showsFitLine: Bool
    ) -> some View {
        Chart {
            ForEach(segments) { seg in
                // In `% of documents` mode the segment height is its share of the period's corpus
                // total; a period with a missing/zero total is omitted (divide-by-zero guard). Raw
                // mode plots the count unchanged.
                if let y = normalizedValue(count: seg.count, period: seg.period, totals: totals) {
                    periodBar(seg.period, value: y, xLabel: xLabel, byDecade: decadeStride)
                    .foregroundStyle(by: .value(
                        String(localized: "analytics.chart.source.series", defaultValue: "Volume"),
                        seg.seriesKey
                    ))
                }
            }
            if showsFitLine {
                ForEach(curve, id: \.period) { point in
                    if let y = normalizedValue(count: point.value, period: point.period, totals: totals) {
                        LineMark(x: .value(xLabel, point.period), y: .value(valueAxisLabel, y),
                                 series: .value(Self.stretchLabel, point.run))
                            // Not Catmull–Rom, which rises over the bars it joins and would dip below zero.
                            .interpolationMethod(.monotone)
                            .foregroundStyle(Color.primary.opacity(0.5))
                    }
                }
            }
        }
        .chartForegroundStyleScale(domain: scale.domain, range: scale.range)
        .chartLegend(.hidden)
        .chartXScale(domain: YearAxis.domain(for: chosenYears, byDecade: decadeStride))
        .chartXAxis {
            if decadeStride {
                decadeAxisMarks
            } else {
                yearAxisMarks
            }
        }
        .chartYAxis { valueAxisMarks }
        .chartXAxisLabel(xLabel, alignment: .center)
        .chartYAxisLabel(valueAxisLabel)
        // #306: drag across the plot to narrow the year range. The selection is committed on
        // release, not continuously — see `scrubSelection`.
        .chartXSelection(range: $scrubSelection)
        .onChange(of: scrubSelection) { _, range in
            guard let range else { return }
            commitScrub(range, decadeStride: decadeStride)
        }
        .chartStops([stops(segments.map { (period: $0.period, count: $0.count) }, totals: totals, byDecade: decadeStride)], byDecade: decadeStride)
    }

    /// What VoiceOver reads along one term's bars or its line: for each decade the chart shows, its documents or occurrences
    /// with the term, or their share of all that it counts there. A decade with none is no stop, as a year with none has no bar.
    ///
    /// - Parameters:
    ///   - counts: Each period's count, or several to a period where its bar is stacked.
    ///   - totals: What a share is of, by period.
    ///   - byDecade: Whether the periods are decades.
    ///   - term: The term, where the chart has several.
    private func stops(_ counts: [(period: Int, count: Int)], totals: [Int: Int], byDecade: Bool, term: String? = nil) -> [ChartStop] {
        ChartStop.stops(over: chosenYears, byDecade: byDecade, series: term) { years in
            let count = counts.filter { years.contains($0.period) }.reduce(0) { $0 + $1.count }
            // A decade's share is of all its documents, and not the mean of its years' shares.
            let total = totals.filter { years.contains($0.key) }.values.reduce(0, +)
            guard count > 0, !isNormalized || total > 0 else { return nil }
            return sourceValueA11y(count: count, plotted: isNormalized ? Double(count) / Double(total) * 100 : Double(count))
        }
    }

    /// What VoiceOver reads along one term's marks by month or by day (row L217): its documents or occurrences in each month, or in as
    /// many days or years as leave the chart fourteen stops or fewer (``DatedStop``). A stretch with none is no stop.
    ///
    /// - Parameters:
    ///   - term: A committed term.
    ///   - named: Whether each stop carries the term's name, where the chart has several.
    private func datedStops(for term: String, named: Bool) -> [DatedStop] {
        let byMonth = chartAxis == .byMonth
        let labels = byMonth ? filteredMonthData(for: term).map { (label: $0.label + "-01", count: $0.count) }
                             : filteredDayData(for: term).map { (label: $0.label, count: $0.count) }
        let counts = labels.compactMap { row in PeriodNumber.day(of: row.label).map { (day: $0, count: row.count) } }
        guard let first = PeriodNumber.day(of: "\(yearRangeStart)-01-01"), let last = PeriodNumber.day(of: "\(yearRangeEnd)-12-31"),
              first <= last else { return [] }
        return DatedStop.stops(over: first...last, marks: byMonth ? .month : .day, series: named ? term : nil) { days in
            let count = counts.filter { days.contains($0.day) }.reduce(0) { $0 + $1.count }
            return count > 0 ? valueUnit.accessibilityPhrase(count: count) : nil
        }
    }

    /// One bar of a year, or of a decade, whose width is in years (`WholeDecades.bar(_:)`).
    ///
    /// - Parameters:
    ///   - period: The year, or the decade's first.
    ///   - value: The bar's height.
    ///   - xLabel: The axis's name.
    ///   - byDecade: Whether the bar is a decade's.
    @ChartContentBuilder
    private func periodBar(_ period: Int, value: Double, xLabel: String, byDecade: Bool) -> some ChartContent {
        if byDecade {
            BarMark(x: .value(xLabel, WholeDecades.bar(period)), y: .value(valueAxisLabel, value))
        } else {
            BarMark(x: .value(xLabel, period), y: .value(valueAxisLabel, value))
        }
    }

    /// The x-axis of a chart by decade: a line and a label at each decade's first year. Where there isn't room for every
    /// label, as on an iPhone with every year shown, it leaves some out; by default it cut each to "18…".
    @AxisContentBuilder
    private var decadeAxisMarks: some AxisContent {
        AxisMarks(values: WholeDecades.firstYears(in: chosenYears)) { _ in
            AxisGridLine()
            AxisTick()
            AxisValueLabel(format: integerNoGroupingFormat, collisionResolution: .greedy)
        }
    }

    /// The x-axis of a chart by year: a line and a label where Swift Charts puts them, and at each year of a chart of ten or
    /// fewer (`YearAxis`).
    @AxisContentBuilder
    private var yearAxisMarks: some AxisContent {
        AxisMarks(values: YearAxis.marksEachYear(chosenYears) ? .stride(by: 1) : .automatic) { _ in
            AxisGridLine(); AxisTick(); AxisValueLabel(format: integerNoGroupingFormat)
        }
    }

    /// Applies a finished scrubber drag to the year range (#306). The arithmetic lives in
    /// `ChartScrubRange.resolve` so it can be tested; this is the state write.
    private func commitScrub(_ range: ClosedRange<Int>, decadeStride: Bool) {
        defer { scrubSelection = nil }
        // The axis has half a year of room at each end (`YearAxis`), and a drag into it is a drag to the last year shown.
        guard let resolved = ChartScrubRange.resolve(selection: decadeStride ? range : range.clamped(to: chosenYears),
                                                     decadeStride: decadeStride,
                                                     corpusMaxYear: corpusMaxYear) else { return }
        guard resolved.lowerBound != yearRangeStart || resolved.upperBound != yearRangeEnd else {
            return
        }
        // Nothing else to do: the years' chip and its Reset read the same value, so a drag surfaces both without a
        // second code path.
        years.choose(resolved)
    }

    /// Display titles for the source series currently colored, resolved here (where `appState` is
    /// available) so the detached export content never has to.
    ///
    /// - Parameter series: The ranked source series.
    /// - Returns: Series key → display title.
    private func resolvedSourceTitles(_ series: [SourceSeries]) -> [String: String] {
        Dictionary(uniqueKeysWithValues: series.map { ($0.key, sourceTitle($0.key)) })
    }

    /// The source-color key drawn onto an exported figure (D3).
    ///
    /// The By-Year / By-Decade charts hide Swift Charts' own legend and draw a hand-rolled one, so
    /// without this an exported figure would show colored segments whose meaning is nowhere stated —
    /// unusable in a publication. Takes pre-resolved titles because export content is detached.
    ///
    /// - Parameters:
    ///   - series: The ranked source series.
    ///   - titles: Series key → display title, resolved by the caller.
    private func figureSourceLegend(_ series: [SourceSeries], titles: [String: String]) -> some View {
        LazyVGrid(
            columns: [GridItem(.flexible(), alignment: .leading),
                      GridItem(.flexible(), alignment: .leading),
                      GridItem(.flexible(), alignment: .leading)],
            alignment: .leading, spacing: 4
        ) {
            ForEach(Array(series.enumerated()), id: \.element.id) { index, s in
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(sourceColor(s.key, index: index))
                        .frame(width: 10, height: 10)
                    Text(titles[s.key] ?? s.key)
                        .font(.system(size: 11))
                        .foregroundStyle(Color.black.opacity(0.7))
                        .lineLimit(1)
                    // Always the raw document total, even when the plotted bars are percentages —
                    // so under a normalised chart this number is in different units from everything
                    // above it. It shipped unlabelled on exported figures, where a reader has only
                    // the image: they read the legend as the plotted quantity and mis-scale every
                    // claim about which volume drives the trend. Naming the unit is enough; the
                    // number itself is the right one to show (a share per source would not sum).
                    Text(CorpusAnalyticsCopy.legendCount(s.total, unit: valueUnit))
                        .font(.system(size: 10).monospacedDigit())
                        .foregroundStyle(Color.black.opacity(0.45))
                    Spacer(minLength: 0)
                }
            }
        }
    }

    // MARK: - Compare charts (D1)

    /// Per-term line chart over an Int period axis (By-Year / By-Decade) for compare mode: one line
    /// per committed term colored by term, y respecting the active (compare-defaulted %) normalization.
    /// Each line comes from ``periodLine(for:)``, so it is at zero where nothing matched and broken where
    /// there was nothing to match; a period with nothing on either side of it is a dot.
    private func compareIntChart(lines: [(term: String, line: [ChartLinePoint<Int>])],
                                 xLabel: String, totals: [Int: Int], decadeStride: Bool) -> some View {
        Chart {
            ForEach(lines, id: \.term) { series in
                ForEach(series.line, id: \.period) { pt in
                    if let y = normalizedValue(count: pt.value, period: pt.period, totals: totals) {
                        LineMark(x: .value(xLabel, pt.period), y: .value(valueAxisLabel, y),
                                 series: .value(Self.stretchLabel, "\(series.term)/\(pt.run)"))
                            .foregroundStyle(by: .value(
                                String(localized: "analytics.chart.term.series", defaultValue: "Term"), series.term))
                            // L21 (IPS-3): a pattern as well as a colour, keyed by the same value so
                            // the legend draws one entry per term with both.
                            .lineStyle(by: .value(
                                String(localized: "analytics.chart.term.series", defaultValue: "Term"), series.term))
                            .interpolationMethod(.monotone)
                        if pt.isAlone {
                            PointMark(x: .value(xLabel, pt.period), y: .value(valueAxisLabel, y))
                                .foregroundStyle(by: .value(
                                    String(localized: "analytics.chart.term.series", defaultValue: "Term"), series.term))
                                .symbolSize(20)
                        }
                    }
                }
            }
        }
        .chartForegroundStyleScale(domain: compareColorScale.domain, range: compareColorScale.range)
        .chartLineStyleScale(domain: compareLineStyleScale.domain, range: compareLineStyleScale.range)
        .chartLegend(.visible)
        .chartXScale(domain: YearAxis.domain(for: chosenYears, byDecade: decadeStride))
        .chartYAxis { valueAxisMarks }
        .chartXAxis {
            if decadeStride {
                decadeAxisMarks
            } else {
                yearAxisMarks
            }
        }
        .chartXAxisLabel(xLabel, alignment: .center)
        .chartYAxisLabel(valueAxisLabel)
        .chartStops(lines.map { series in
            stops(series.line.map { (period: $0.period, count: $0.value) }, totals: totals, byDecade: decadeStride, term: series.term)
        }, byDecade: decadeStride)
        .frame(height: 280)
        .padding(.horizontal)
    }

    /// The per-term line pattern for the compare charts (L21, UI review IPS-3, #1921): domain = the
    /// committed terms in chip order, as `compareColorScale`'s, range = the patterns at those
    /// indices (`ChartSeriesPalette.linePattern(at:)`). Keyed explicitly, like the colours, so a
    /// term keeps its pattern whichever order Swift Charts would infer, and the legend matches.
    private var compareLineStyleScale: (domain: [String], range: [StrokeStyle]) {
        (committedTerms, committedTerms.indices.map { ChartSeriesPalette.linePattern(at: $0) })
    }

    /// Per-term line chart over a Date axis (By-Month / By-Day) for compare mode. These axes have no
    /// corpus denominator, so values are raw counts; one line per committed term, colored by term, with
    /// its zeros and breaks (``datedLine(for:)``).
    private func compareDateChart(lines: [(term: String, line: [DatedLinePoint])],
                                  xLabel: String, xDomain: ClosedRange<Date>) -> some View {
        Chart {
            ForEach(lines, id: \.term) { series in
                ForEach(series.line) { pt in
                    LineMark(x: .value(xLabel, pt.date),
                             y: .value(valueAxisLabel, pt.point.value),
                             series: .value(Self.stretchLabel, "\(series.term)/\(pt.point.run)"))
                        .foregroundStyle(by: .value(
                            String(localized: "analytics.chart.term.series", defaultValue: "Term"), series.term))
                        // L21 (IPS-3): as in `compareIntChart`.
                        .lineStyle(by: .value(
                            String(localized: "analytics.chart.term.series", defaultValue: "Term"), series.term))
                        .interpolationMethod(.monotone)
                    if pt.point.isAlone {
                        PointMark(x: .value(xLabel, pt.date), y: .value(valueAxisLabel, pt.point.value))
                            .foregroundStyle(by: .value(
                                String(localized: "analytics.chart.term.series", defaultValue: "Term"), series.term))
                            .symbolSize(20)
                    }
                }
            }
        }
        .chartForegroundStyleScale(domain: compareColorScale.domain, range: compareColorScale.range)
        .chartLineStyleScale(domain: compareLineStyleScale.domain, range: compareLineStyleScale.range)
        .chartLegend(.visible)
        .chartXScale(domain: xDomain)
        .chartXAxisLabel(xLabel, alignment: .center)
        .chartYAxisLabel(valueAxisLabel)
        .chartStops(lines.map { datedStops(for: $0.term, named: true) }, in: Calendar(identifier: .gregorian))
        .frame(height: 280)
        .padding(.horizontal)
    }

    /// The curve over a single term's chart by month or by day, at zero and broken where the chart has no mark.
    ///
    /// - Parameters:
    ///   - xLabel: The axis's name.
    ///   - color: The curve's color.
    @ChartContentBuilder
    private func datedCurve(xLabel: String, color: Color) -> some ChartContent {
        ForEach(datedLine(for: committedTerm)) { pt in
            LineMark(x: .value(xLabel, pt.date), y: .value(valueAxisLabel, pt.point.value),
                     series: .value(Self.stretchLabel, pt.point.run))
                .interpolationMethod(.monotone)
                .foregroundStyle(color)
        }
    }

    // MARK: - Year Chart

    private var yearChartSection: some View {
        let data = filteredYearData
        let totalAllYears = yearData.reduce(0) { $0 + $1.count }
        let totalFiltered = data.reduce(0) { $0 + $1.count }
        let coloring = termSegments
        let scale = sourceScale(coloring.series)
        return VStack(alignment: .leading, spacing: 8) {
            chartHeading

            if matchesAreInOtherYears {
                nothingInTheYearsShown(total: totalAllYears)
            } else {
            if isComparing {
                compareIntChart(
                    lines: committedTerms.map { (term: $0, line: periodLine(for: $0)) },
                    xLabel: String(localized: "analytics.axis.year", defaultValue: "Year"),
                    totals: documentTotalsByYear,
                    decadeStride: false
                )
                .axChartDescriptor(inspector: exportTable, title: exportFigureTitle,
                                   labelColumn: 1, valueColumn: 5,
                                   splitBySeriesColumn: 0)
                normalizationCaption.padding(.horizontal)
            } else {
            if !coloring.series.isEmpty {
                sourceLegend(coloring.series)
            }

            // D3: the same builder the exported figure uses, so the published image cannot drift
            // from what the app shows.
            singleTermDateChart(
                segments: coloring.segments,
                scale: scale,
                curve: periodLine(for: committedTerm),
                totals: documentTotalsByYear,
                xLabel: String(localized: "analytics.axis.year", defaultValue: "Year"),
                decadeStride: false,
                showsFitLine: showFitLine
            )
            // #268: columns are (Period, Plotted) — the DEFAULT (0, 1) reads (Term,
            // Period), and on the year axis "1969" parses, sonifying years as values
            // silently. Plotted matches raw-vs-normalized exactly.
            .axChartDescriptor(inspector: exportTable, title: exportFigureTitle,
                               labelColumn: 1, valueColumn: 5)
            .frame(height: 280)
            .padding(.horizontal)

            normalizationCaption
                .padding(.horizontal)

            totalsFootnote(filtered: totalFiltered, total: totalAllYears)
                .padding(.horizontal)
            }
            }
        }
        .padding(.vertical)
    }

    // MARK: - Decade Chart

    private var decadeChartSection: some View {
        let data = filteredDecadeData
        let totalAll = decadeData.reduce(0) { $0 + $1.count }
        let totalFiltered = data.reduce(0) { $0 + $1.count }
        let coloring = termSegments
        let scale = sourceScale(coloring.series)
        return VStack(alignment: .leading, spacing: 8) {
            chartHeading

            if matchesAreInOtherYears {
                nothingInTheYearsShown(total: totalAll)
            } else {
            if isComparing {
                compareIntChart(
                    lines: committedTerms.map { (term: $0, line: periodLine(for: $0)) },
                    xLabel: String(localized: "analytics.axis.decade", defaultValue: "Decade"),
                    totals: documentTotalsByDecade,
                    decadeStride: true
                )
                .axChartDescriptor(inspector: exportTable, title: exportFigureTitle,
                                   labelColumn: 1, valueColumn: 5,
                                   splitBySeriesColumn: 0)
                normalizationCaption.padding(.horizontal)
                wholeDecadesNote(inTable: false).padding(.horizontal)
            } else {
            if !coloring.series.isEmpty {
                sourceLegend(coloring.series)
            }

            // D3: the same builder the exported figure uses (see `singleTermDateChart`).
            singleTermDateChart(
                segments: coloring.segments,
                scale: scale,
                curve: periodLine(for: committedTerm),
                totals: documentTotalsByDecade,
                xLabel: String(localized: "analytics.axis.decade", defaultValue: "Decade"),
                decadeStride: true,
                showsFitLine: showFitLine
            )
            // #268: columns are (Period, Plotted) — the DEFAULT (0, 1) reads (Term,
            // Period), and on the year axis "1969" parses, sonifying years as values
            // silently. Plotted matches raw-vs-normalized exactly.
            .axChartDescriptor(inspector: exportTable, title: exportFigureTitle,
                               labelColumn: 1, valueColumn: 5)
            .frame(height: 280)
            .padding(.horizontal)

            normalizationCaption
                .padding(.horizontal)

            totalsFootnote(filtered: totalFiltered, total: totalAll)
                .padding(.horizontal)

            wholeDecadesNote(inTable: false)
                .padding(.horizontal)
            }
            }
        }
        .padding(.vertical)
    }

    /// Under a chart by decade, and over its table, when the years chosen start or end partway through one: that it
    /// counts whole decades (``decadesAreCut``).
    ///
    /// - Parameter inTable: Whether it stands over the table.
    @ViewBuilder
    private func wholeDecadesNote(inTable: Bool) -> some View {
        if decadesAreCut {
            Text(CorpusAnalyticsCopy.wholeDecades(outside: chosenYears, inTable: inTable))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Month Chart

    private var monthChartSection: some View {
        let data = filteredMonthData
        let totalAll = monthData.reduce(0) { $0 + $1.count }
        let totalFiltered = data.reduce(0) { $0 + $1.count }
        let cal = Calendar(identifier: .gregorian)
        let startDate = cal.date(from: DateComponents(year: yearRangeStart, month: 1, day: 1)) ?? .distantPast
        let endDate   = cal.date(from: DateComponents(year: yearRangeEnd,  month: 12, day: 31)) ?? .distantFuture
        return VStack(alignment: .leading, spacing: 8) {
            chartHeading

            if isComparing {
                if committedTerms.allSatisfy({ filteredMonthData(for: $0).isEmpty }) {
                    nothingInYearsNotice(anyDated: committedTerms.contains { !(monthDataByTerm[$0] ?? []).isEmpty })
                        .padding(.horizontal)
                } else {
                    compareDateChart(lines: committedTerms.map { (term: $0, line: datedLine(for: $0)) },
                                     xLabel: String(localized: "analytics.axis.month", defaultValue: "Month"),
                                     xDomain: startDate...endDate)
                .axChartDescriptor(inspector: exportTable, title: exportFigureTitle,
                                   labelColumn: 1, valueColumn: 5,
                                   splitBySeriesColumn: 0)
                }
            } else {
            if data.isEmpty {
                nothingInYearsNotice(anyDated: totalAll > 0)
                    .padding(.horizontal)
            } else {
                Chart {
                    ForEach(data) { point in
                        BarMark(
                            x: .value(
                                String(localized: "analytics.axis.month", defaultValue: "Month"),
                                point.date,
                                unit: .month
                            ),
                            y: .value(
                                valueAxisLabel,
                                point.count
                            )
                        )
                        .foregroundStyle(Color.accentColor.opacity(0.65))
                    }
                    if showFitLine {
                        datedCurve(xLabel: String(localized: "analytics.axis.month", defaultValue: "Month"),
                                   color: Color.accentColor)
                    }
                }
                .chartXScale(domain: startDate...endDate)
                .chartXAxisLabel(
                    String(localized: "analytics.axis.month", defaultValue: "Month"),
                    alignment: .center
                )
                .chartYAxisLabel(
                    valueAxisLabel
                )
                .chartStops([datedStops(for: committedTerm, named: false)], in: cal)
                .axChartDescriptor(inspector: exportTable, title: exportFigureTitle,
                               labelColumn: 1, valueColumn: 5)
                .frame(height: 280)
                .padding(.horizontal)
            }

            // Where no document that matches has a date, this would say "0 documents matched" under a
            // sentence about the ones that do.
            if totalAll > 0 {
                totalsFootnote(filtered: totalFiltered, total: totalAll)
                    .padding(.horizontal)
            }
            }
        }
        .padding(.vertical)
    }

    // MARK: - Day Chart

    private var dayChartSection: some View {
        let data = filteredDayData
        let totalAll = dayData.reduce(0) { $0 + $1.count }
        let totalFiltered = data.reduce(0) { $0 + $1.count }
        let cal = Calendar(identifier: .gregorian)
        let startDate = cal.date(from: DateComponents(year: yearRangeStart, month: 1, day: 1)) ?? .distantPast
        let endDate   = cal.date(from: DateComponents(year: yearRangeEnd,  month: 12, day: 31)) ?? .distantFuture
        return VStack(alignment: .leading, spacing: 8) {
            chartHeading

            if isComparing {
                if committedTerms.allSatisfy({ filteredDayData(for: $0).isEmpty }) {
                    nothingInYearsNotice(anyDated: committedTerms.contains { !(dayDataByTerm[$0] ?? []).isEmpty })
                        .padding(.horizontal)
                } else {
                    compareDateChart(lines: committedTerms.map { (term: $0, line: datedLine(for: $0)) },
                                     xLabel: String(localized: "analytics.axis.date", defaultValue: "Date"),
                                     xDomain: startDate...endDate)
                .axChartDescriptor(inspector: exportTable, title: exportFigureTitle,
                                   labelColumn: 1, valueColumn: 5,
                                   splitBySeriesColumn: 0)
                }
            } else {
            if data.isEmpty {
                nothingInYearsNotice(anyDated: totalAll > 0)
                    .padding(.horizontal)
            } else {
                Chart {
                    ForEach(data) { point in
                        PointMark(
                            x: .value(
                                String(localized: "analytics.axis.date", defaultValue: "Date"),
                                point.date
                            ),
                            y: .value(
                                valueAxisLabel,
                                point.count
                            )
                        )
                        .symbolSize(20)
                        .foregroundStyle(Color.accentColor.opacity(0.55))
                    }
                    if showFitLine {
                        datedCurve(xLabel: String(localized: "analytics.axis.date", defaultValue: "Date"),
                                   color: Color.accentColor.opacity(0.8))
                    }
                }
                .chartXScale(domain: startDate...endDate)
                .chartXAxisLabel(
                    String(localized: "analytics.axis.date", defaultValue: "Date"),
                    alignment: .center
                )
                .chartYAxisLabel(
                    valueAxisLabel
                )
                .chartStops([datedStops(for: committedTerm, named: false)], in: cal)
                .axChartDescriptor(inspector: exportTable, title: exportFigureTitle,
                               labelColumn: 1, valueColumn: 5)
                .frame(height: 280)
                .padding(.horizontal)
            }

            // Where no document that matches has a date, this would say "0 documents matched" under a
            // sentence about the ones that do.
            if totalAll > 0 {
                totalsFootnote(filtered: totalFiltered, total: totalAll)
                    .padding(.horizontal)
            }
            }
        }
        .padding(.vertical)
    }

    // MARK: - Occurrence measure notice (R-2 PR-D)

    /// States why the Measure picker is unavailable, when the researcher has asked for occurrences
    /// and this query cannot honestly supply them.
    ///
    /// ## Why this exists rather than a disabled control alone
    /// A greyed-out picker says "not here" and nothing else. The reasons are not guessable — that
    /// exact-word searches cannot be counted by occurrence is a fact about how the index stores
    /// stems, and no amount of looking at the UI would reveal it. So the reason is stated, once, in
    /// the researcher's own terms.
    ///
    /// Shown only when the preference is `occurrences`: someone who never asked for the measure does
    /// not need to be told which of their queries could not have provided it. And only on the axes
    /// that offer the measure at all, so switching to By Volume does not produce a notice about a
    /// control that is not on screen.
    @ViewBuilder
    private var occurrenceNotice: some View {
        if storedValueUnit == .occurrences, measureApplies, !committedTerm.isEmpty,
           let reason = occurrenceAvailability.reason {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Image(systemName: "info.circle")
                    .foregroundStyle(.secondary)
                Text(reason.explanation)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal)
            .padding(.top, 8)
            .accessibilityElement(children: .combine)
        }
    }

    // MARK: - Dispersion (R-2 PR-C)

    /// How widely the documents the hand-off link opens are spread across volumes, and whether they
    /// concentrate.
    ///
    /// ## Why this is worth a line
    /// "182 documents" describes two completely different findings: a term spread across 150 volumes
    /// is a corpus-wide vocabulary, and one concentrated in three is a specific episode. The charts
    /// show *when* matches occur and never *how narrowly*.
    ///
    /// ## Why it is computed from the link's own count
    /// Three constraints, each of which would produce a wrong number if ignored:
    ///
    /// 1. **The per-volume counts come from the same keys as the link's count**
    ///    (``currentHandoffMatch``), so the parts always sum to the whole printed beside them. Until
    ///    #1756 they came from the volume breakdown, which ignores the years, while the link's count
    ///    followed them: narrowed to Eisenhower's years, *Berlin*'s line went on reading "Spread
    ///    across 502 of 553 indexed volumes", the whole corpus's spread, beside a count of 2,803. The
    ///    2,833 documents the link now opens lie in 99 volumes, the top three holding 34% of them.
    /// 2. **No year is manufactured.** With the years narrowed the keys are Search's, which takes a
    ///    document by its own dates and leaves an undated one out, never placing it at its volume's
    ///    first year as the year charts do; with them at their default, the keys are every match.
    ///    A "spans N years" figure from `yearData` would inherit that fabrication, which is why there
    ///    isn't one.
    /// 3. **The denominator is volumes indexed on this device**, not the manifest's 553, and in a scope the
    ///    scope's among them (row L176), or the ones a set's documents are in (row L194), which are all the search looks in.
    ///    A share of the published series would be a claim about data the device does not have.
    ///
    /// Returns `nil` while comparing (the sentence would need a subject) and until Search has counted
    /// the link's documents.
    ///
    /// The arithmetic lives in ``CorpusDispersion`` rather than here so it can be tested at its
    /// boundaries — a share gate buried in a view body is a rule nothing can check.
    private var volumeDispersion: CorpusDispersion? {
        guard !isComparing, !committedTerm.isEmpty, let match = currentHandoffMatch else { return nil }
        return CorpusDispersion.make(volumeCounts: match.volumeCounts,
                                     indexedVolumeCount: chartScope.searchedVolumeCount(indexed: appState.indexedVolumeIds))
    }

    /// The dispersion footnote: how many volumes hold the match, and — only when it is genuinely a
    /// concentration — how much of it the top three hold.
    ///
    /// The 25% gate follows `FacetPanelView`'s precedent ("Computed, never templated"): measured
    /// across 552 volumes, a common term's top three hold ~1.7%, and announcing that as a
    /// concentration would
    /// train the reader to ignore the line. Above the gate it is the finding.
    ///
    /// One text, so beside the link at a phone's width the line wraps as a sentence. It was three
    /// texts side by side, which wrapped the first into a narrow column with the concentration
    /// pinned beside it; the clause was rare while the line read the whole corpus, and common once
    /// it followed a narrowed range (#1756).
    @ViewBuilder
    private var dispersionFootnote: some View {
        if let d = volumeDispersion,
           let line = chartScope.reading.map({ CorpusAnalyticsCopy.volumesLine(d, of: $0) })
               ?? CorpusAnalyticsCopy.volumesLine(d, scoped: isScoped) {
            Text(line)
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
    }

    // MARK: - Footnote Helpers

    /// Format style for integer axis labels that suppresses comma grouping —
    /// years should display as `1969`, not `1,969`.
    private var integerNoGroupingFormat: IntegerFormatStyle<Int> {
        IntegerFormatStyle<Int>.number.grouping(.never)
    }

    /// Renders the count footnote shown under each chart. Where the years shown leave some of the matches out,
    /// displays both the in-range count and the count of every year alongside: with years the reader set, with a chart
    /// saved before its set grew past them, and with a preface dated years after the documents it introduces (row L194).
    @ViewBuilder
    private func totalsFootnote(filtered: Int, total: Int) -> some View {
        HStack(spacing: 4) {
            totalFootnote(count: filtered)
            if total != filtered {
                Text(verbatim: "·")
                    .foregroundStyle(.tertiary)
                    .font(.caption)
                // Grouped (#1374): it read "16227 total in full corpus" beside a grouped footnote.
                Text(AnalyticsValueUnit.allYearsTotal(total))
                .font(.caption)
                .foregroundStyle(.tertiary)
            }
        }
    }

    /// Whether a chart by year or by decade has matches, and none of them in the years shown (row L194), for one term or for
    /// every term compared.
    private var matchesAreInOtherYears: Bool {
        let byDecade = chartAxis == .byDecade
        return committedTerms.contains { byDecade ? !decadeSeries(for: $0).isEmpty : !yearSeries(for: $0).isEmpty }
            && committedTerms.allSatisfy { byDecade ? filteredDecadeData(for: $0).isEmpty : filteredYearData(for: $0).isEmpty }
    }

    /// In place of a chart by year or by decade with nothing in the years shown (row L194): until then it was an empty plot.
    /// These two place a page with no date in its volume's first year, so there is always something in some year.
    ///
    /// - Parameter total: How many documents of the one term match in every year, which the line under it gives.
    @ViewBuilder
    private func nothingInTheYearsShown(total: Int) -> some View {
        nothingInYearsNotice(anyDated: true)
            .padding(.horizontal)
        if !isComparing {
            totalsFootnote(filtered: 0, total: total)
                .padding(.horizontal)
        }
    }

    /// In place of a chart by month or by day with nothing in the years chosen
    /// (`CorpusAnalyticsCopy.nothingInYears(terms:years:anyDated:)`).
    ///
    /// - Parameter anyDated: Whether any document that matches has a date, in those years or outside them.
    private func nothingInYearsNotice(anyDated: Bool) -> some View {
        let message = CorpusAnalyticsCopy.nothingInYears(terms: committedTerms, years: yearRangeStart...yearRangeEnd,
                                                         anyDated: anyDated)
        return ContentUnavailableView(message.title, systemImage: "calendar.badge.exclamationmark",
                                      description: Text(message.detail))
            .frame(height: 220)
            .frame(maxWidth: .infinity)
    }

    private var subseriesChartSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            chartHeading

            // Horizontal bar chart so subseries labels remain legible.
            Chart {
                ForEach(subseriesData) { point in
                    BarMark(
                        x: .value(
                            valueAxisLabel,
                            point.count
                        ),
                        y: .value(
                            String(localized: "analytics.axis.subseries", defaultValue: "Subseries"),
                            point.subseries
                        )
                    )
                    .foregroundStyle(Color.accentColor.opacity(0.65))
                    .annotation(position: .trailing, alignment: .leading) {
                        Text(verbatim: point.count.formatted())
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .chartXAxisLabel(
                valueAxisLabel,
                alignment: .center
            )
            .chartOverlay { proxy in categoryTapOverlay(proxy) { subseries in
                openScopedDocumentsInSearch(volumeIds: indexedVolumeIds(forSubseries: subseries))
            } }
            .axChartDescriptor(inspector: exportTable, title: exportFigureTitle,
                               labelColumn: 1, valueColumn: 5)
            .frame(height: max(240, CGFloat(subseriesData.count) * 28))
            .padding(.horizontal)

            drillInHint
                .padding(.horizontal)

            totalFootnote(count: subseriesData.reduce(0) { $0 + $1.count })
                .padding(.horizontal)
        }
        .padding(.vertical)
    }

    // MARK: - Volume Chart

    private var volumeChartSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            chartHeading

            // Horizontal bar chart so volume titles remain legible. The bar's
            // category is the resolved title; the tap handler maps it back to its
            // volume ID for the scoped Search handoff.
            Chart {
                ForEach(volumeData) { point in
                    BarMark(
                        x: .value(
                            valueAxisLabel,
                            point.count
                        ),
                        y: .value(
                            String(localized: "analytics.axis.volume", defaultValue: "Volume"),
                            volumeTitle(point.volumeId)
                        )
                    )
                    .foregroundStyle(Color.accentColor.opacity(0.65))
                    .annotation(position: .trailing, alignment: .leading) {
                        Text(verbatim: point.count.formatted())
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .chartXAxisLabel(
                valueAxisLabel,
                alignment: .center
            )
            .chartOverlay { proxy in categoryTapOverlay(proxy) { title in
                // Reverse-resolve the tapped title to its volume ID.
                if let match = volumeData.first(where: { volumeTitle($0.volumeId) == title }) {
                    openScopedDocumentsInSearch(volumeIds: [match.volumeId])
                }
            } }
            .axChartDescriptor(inspector: exportTable, title: exportFigureTitle,
                               labelColumn: 1, valueColumn: 5)
            .frame(height: max(240, CGFloat(volumeData.count) * 28))
            .padding(.horizontal)

            drillInHint
                .padding(.horizontal)

            totalFootnote(count: volumeData.reduce(0) { $0 + $1.count })
                .padding(.horizontal)
        }
        .padding(.vertical)
    }

    /// The empty state's instruction. It names the Search button, so it says "tap" on iPhone and
    /// iPad and "click" on the Mac — each under its own key, because two `String(localized:)`
    /// calls sharing a key with different default values collide (#1380). It names what the chart
    /// counts, the volumes indexed on this device (row Copy-2a, the owner's answer 266: it read
    /// "across the FRUS corpus").
    private var promptDetail: String {
        #if os(macOS)
        String(localized: "analytics.prompt.detail.mac.v2",
               defaultValue: "Type a keyword and click Search to chart its frequency across the volumes you’ve indexed.")
        #else
        String(localized: "analytics.prompt.detail.v2",
               defaultValue: "Type a keyword and tap Search to chart its frequency across the volumes you’ve indexed.")
        #endif
    }

    // MARK: - Drill-in Helpers

    /// Caption shown beneath the categorical (subseries / volume) charts saying a bar opens its
    /// documents. "Select" reads on every platform; the glyph beside it is the platform's own
    /// (#1380).
    private var drillInHint: some View {
        Label(
            String(localized: "analytics.drillIn.hint",
                   defaultValue: "Select a bar to open the matching documents in Search."),
            systemImage: FRUSTheme.selectGlyph
        )
        .font(.caption)
        .foregroundStyle(.secondary)
    }

    /// Transparent overlay that maps a tap on a horizontal bar chart to the category
    /// (string value on the Y axis) under the tap, invoking `onSelect` with it.
    ///
    /// Shared by the By-Subseries and By-Volume charts. The plot frame is resolved via
    /// `GeometryReader` so the tap location is converted into plot-area coordinates
    /// before `proxy.value(atY:)` looks up the nearest category.
    private func categoryTapOverlay(
        _ proxy: ChartProxy,
        onSelect: @escaping (String) -> Void
    ) -> some View {
        GeometryReader { geo in
            Rectangle()
                .fill(Color.clear)
                .contentShape(Rectangle())
                .onTapGesture { location in
                    guard let plotAnchor = proxy.plotFrame else { return }
                    let plotRect = geo[plotAnchor]
                    let relativeY = location.y - plotRect.origin.y
                    guard let category = proxy.value(atY: relativeY, as: String.self) else { return }
                    onSelect(category)
                }
        }
    }

    private func totalFootnote(count: Int) -> some View {
        Text(valueUnit.matchedPhrase(count: count))
        .font(.caption)
        .foregroundStyle(.secondary)
    }

    // MARK: - Table Content

    @ViewBuilder
    private var tableContent: some View {
        switch chartAxis {
        case .byDecade:
            VStack(alignment: .leading, spacing: 0) {
                wholeDecadesNote(inTable: true)
                    .padding(.horizontal)
                    .padding(.vertical, 6)
                tableList(rows: filteredDecadeData,
                          label: { "\($0.decadeStart)s" },
                          countOf: { $0.count })
            }

        case .byYear:
            tableList(rows: filteredYearData,
                      label: { String($0.year) },
                      countOf: { $0.count })

        case .byMonth:
            tableList(rows: filteredMonthData,
                      label: { $0.label },
                      countOf: { $0.count })

        case .byDay:
            tableList(rows: filteredDayData,
                      label: { $0.label },
                      countOf: { $0.count })

        case .bySubseries:
            tableList(rows: subseriesData,
                      label: { $0.subseries },
                      countOf: { $0.count },
                      onTap: { openScopedDocumentsInSearch(volumeIds: indexedVolumeIds(forSubseries: $0.subseries)) })

        case .byVolume:
            tableList(rows: volumeData,
                      label: { volumeTitle($0.volumeId) },
                      countOf: { $0.count },
                      onTap: { openScopedDocumentsInSearch(volumeIds: [$0.volumeId]) })
        }
    }

    /// Generic two-column row list used by every table-mode granularity.
    ///
    /// When `onTap` is non-nil (the categorical subseries / volume axes) each row is a
    /// button that opens Search scoped to that row; otherwise rows are static.
    @ViewBuilder
    private func tableList<Row: Identifiable>(
        rows: [Row],
        label: @escaping (Row) -> String,
        countOf: @escaping (Row) -> Int,
        onTap: ((Row) -> Void)? = nil
    ) -> some View {
        List {
            // The one surface that never said what its numbers are. Every chart carries a
            // "Documents" y-axis label, and the exported CSV heads the column "Matching documents",
            // but the on-screen table printed a bare integer per row with no header — so the reader
            // could not tell document counts from occurrence counts, which for this corpus differ by
            // up to 9× (one 1949 document carries 54 of the 92 "Article 43" occurrences).
            Section {
                ForEach(rows) { row in
                    if let onTap {
                        Button {
                            onTap(row)
                        } label: {
                            tableRow(label: label(row), count: countOf(row), tappable: true)
                        }
                        .buttonStyle(.plain)
                    } else {
                        tableRow(label: label(row), count: countOf(row), tappable: false)
                    }
                }
            } header: {
                HStack {
                    Text(chartAxis.pickerLabel)
                    Spacer()
                    Text(CorpusAnalyticsCopy.tableHeading(valueUnit))
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }.measuresLastRows()
        #if os(iOS)
        .listStyle(.plain)
        #else
        .listStyle(.inset)
        #endif
    }

    /// One row of the analytics data table: a label on the left and a right-aligned
    /// count. Tappable rows (subseries / volume) add a trailing chevron to advertise
    /// the drill-in affordance.
    @ViewBuilder
    private func tableRow(label: String, count: Int, tappable: Bool) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(verbatim: count.formatted())
                .fontWeight(.medium)
                .monospacedDigit()
            if tappable {
                Image(systemName: "chevron.right")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .contentShape(Rectangle())
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        // View mode: chart vs table (reusable chrome component, Prep-B).
        ToolbarItem(placement: .primaryAction) {
            AnalyticsViewModePicker(viewMode: viewModeBinding, isDisabled: committedTerm.isEmpty || isComparing)
        }

        if horizontalSizeClass == .compact {
            // iPhone: fold the secondary chart controls into a single "Options" menu (mirrors
            // WordCloudView). On regular width they render inline below (#188-A). Shown only when the
            // menu would have content — after Wave B moved axis granularity to the filter row's
            // "Group by" chip, a categorical axis leaves normalization + fit-line/colors all
            // inapplicable, so an un-gated button would open an empty menu (R3).
            // D3 adds Export to this menu, so the gate gains `canExport` — still "shown only when the
            // menu would have content" (never unconditionally), which is what R3 fixed.
            // `measureApplies` belongs in this gate for the same reason the others do: without it a
            // By-Year chart whose only available control is Measure would open an EMPTY menu on
            // iPhone — no compile error, no test failure, and invisible on a Mac.
            if measureApplies || normalizationApplies
                || (chartAxis.isDateBased && viewMode == .chart) || canExport {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        compactChartOptionsMenu
                    } label: {
                        Label(String(localized: "analytics.options.menu", defaultValue: "Options"),
                              systemImage: "ellipsis.circle")
                    }
                    .disabled(committedTerm.isEmpty)
                    .help(String(localized: "analytics.options.help",
                                 defaultValue: "Choose what the chart counts and how it looks, or export it."))
                }
            }
        } else {
            // Measure: documents vs occurrences (PR-D). Same two axes as normalisation, for the same
            // underlying reason — those are the axes with a per-period series. Disabled rather than
            // hidden when the query has no honest occurrence count, so the control's absence never
            // has to be inferred; `occurrenceNotice` says why.
            if measureApplies {
                ToolbarItem(placement: .primaryAction) {
                    Picker(
                        String(localized: "analytics.measure.picker", defaultValue: "Measure"),
                        selection: $storedValueUnit
                    ) {
                        ForEach(AnalyticsValueUnit.allCases, id: \.self) { unit in
                            Text(unit.pickerLabel).tag(unit)
                        }
                    }
                    .pickerStyle(.segmented)
                    .disabled(committedTerm.isEmpty || !occurrenceAvailability.isAvailable)
                    .help(String(
                        localized: "analytics.measure.help",
                        defaultValue: "Count matching documents, or every occurrence of the word. A term mentioned fifty times in one document is one document and fifty occurrences, so the two can move in opposite directions."
                    ))
                }
            }

            // Normalization: raw count vs % of documents (CA-4). Only meaningful for the
            // date-based By-Year / By-Decade axes, so it is hidden for the others.
            if normalizationApplies {
                ToolbarItem(placement: .primaryAction) {
                    Picker(
                        String(localized: "analytics.normalize.picker", defaultValue: "Values"),
                        selection: normalizationBinding
                    ) {
                        ForEach(AnalyticsNormalizationMode.allCases, id: \.self) { mode in
                            Text(mode.pickerLabel).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    // #1305: disabled under Occurrences, where it is inert. `isNormalized`
                    // requires `valueUnit == .documents` — occurrences divided by documents is a
                    // rate, not a share — so the control was selectable and did nothing.
                    .disabled(committedTerm.isEmpty || viewMode != .chart
                              || valueUnit == .occurrences)
                    .help(String(
                        localized: "analytics.normalize.help",
                        defaultValue: "Show how many documents match each term, or what share of the indexed documents do. With shares, you can compare years that have many documents with years that have few."
                    ))
                }
            }

            // Axis granularity moved to the "Group by" chip in the consolidated filter row (Wave B).

            // Fit-line toggle. Only meaningful on date-based charts.
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showFitLine.toggle()
                } label: {
                    Label(
                        showFitLine
                            ? String(localized: "analytics.fitLine.hide", defaultValue: "Hide curve")
                            : String(localized: "analytics.fitLine.show", defaultValue: "Show curve"),
                        systemImage: showFitLine ? "chart.line.uptrend.xyaxis" : "chart.bar"
                    )
                }
                .disabled(committedTerm.isEmpty || !chartAxis.isDateBased || viewMode != .chart || isComparing)
                .help(CorpusAnalyticsCopy.curveHelp(chartAxis))
            }

            // Colored-volume count — how many source volumes get a distinct color on the
            // By-Year / By-Decade charts before the rest fold into "Other".
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Picker(selection: $seriesCount) {
                        ForEach(Array(ChartSeriesPalette.range), id: \.self) { n in
                            Text(verbatim: "\(n)").tag(n)
                        }
                    } label: {
                        Text(String(localized: "analytics.colors.count.v2", defaultValue: "Colors per chart"))
                    }
                    .listedInMacMenu()
                } label: {
                    Label(String(localized: "analytics.colors.menu", defaultValue: "Chart colors"),
                          systemImage: "paintpalette")
                }
                .disabled(committedTerm.isEmpty || !chartAxis.isDateBased || viewMode != .chart || isComparing)
                .help(String(localized: "analytics.colors.help.v2",
                             defaultValue: "How many colors the bars use; with more volumes, the last is a gray “Other volumes”"))
            }
        }

        // D1 Phase 3: star the current query, and a menu of saved + recent queries. On compact
        // width the two fold into ONE menu (the save toggle becomes its first item) — the iPhone
        // nav bar already sheds its title to fit the existing controls (#219), so adding two more
        // items would crowd the view-mode picker (review fix).
        if horizontalSizeClass == .compact {
            ToolbarItem(placement: .primaryAction) {
                savedQueriesMenu(includingSaveToggle: true)
            }
        } else {
            ToolbarItem(placement: .primaryAction) {
                saveQueryButton
            }
            ToolbarItem(placement: .primaryAction) {
                savedQueriesMenu(includingSaveToggle: false)
            }
        }

        // D3: research-grade export. Corpus shows one chart at a time, so the control is view-level
        // (owner decision H). At regular width it is its own toolbar menu; on compact width it folds
        // into the existing Options menu instead of adding a nav-bar item (#219, D1 Phase 3).
        if horizontalSizeClass != .compact {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    exportMenuItems
                } label: {
                    Label(String(localized: "analytics.export.menu", defaultValue: "Export"),
                          systemImage: "square.and.arrow.up")
                }
                .disabled(!canExport)
                .help(String(localized: "analytics.export.menu.help",
                             defaultValue: "Save this chart or its numbers, with how they were counted."))
            }
        }

        // Info button — explains metric semantics, query syntax, and stemming. Win 7: now the
        // shared FeatureInfoButton (copy preserved verbatim via `analytics.info.*` keys), matching
        // Person and Cross-Reference Analytics.
        ToolbarItem(placement: .primaryAction) {
            FeatureInfoButton.corpusAnalytics
        }

        // Done button — iOS only; macOS windows use the close button. On an iPad this view is a
        // WINDOW's root, and `closeWindow` brings a main window forward before closing it, where a
        // bare `dismiss()` left the Home Screen (#1368).
        #if os(iOS)
        ToolbarItem(placement: .confirmationAction) {
            Button(String(localized: "analytics.done", defaultValue: "Done")) {
                closeWindow()
            }
        }
        #endif
    }

    /// The export actions (D3), shared by the regular-width toolbar menu and the compact Options
    /// menu. Phase 0 ships the data table; the figure formats join here in the figure phase.
    @ViewBuilder
    private var exportMenuItems: some View {
        Button {
            exportCSV()
        } label: {
            Label(String(localized: "analytics.export.csv", defaultValue: "Chart data (CSV)…"),
                  systemImage: "tablecells")
        }
        .disabled(!canExport)
        Button {
            exportFigure(.png)
        } label: {
            Label(String(localized: "analytics.export.png", defaultValue: "Figure (PNG)…"),
                  systemImage: "photo")
        }
        .disabled(!canExportFigure)
        Button {
            exportFigure(.pdf)
        } label: {
            Label(String(localized: "analytics.export.pdf", defaultValue: "Figure (PDF)…"),
                  systemImage: "doc.richtext")
        }
        .disabled(!canExportFigure)
    }

    /// The star that saves / un-saves the current query (D1 Phase 3). Filled once the current
    /// terms · axis · range · scope match a saved entry.
    private var saveQueryButton: some View {
        Button {
            toggleSaveCurrentQuery()
        } label: {
            Label(isCurrentQuerySaved
                  ? String(localized: "analytics.saved.starred", defaultValue: "Saved")
                  : String(localized: "analytics.saved.save", defaultValue: "Save query"),
                  systemImage: isCurrentQuerySaved ? "star.fill" : "star")
        }
        .disabled(committedTerms.isEmpty)
        .help(String(localized: "analytics.saved.star.help",
                     defaultValue: "Save these terms with their grouping, years, and scope, so you can chart them again."))
    }

    /// The saved / recent queries menu (D1 Phase 3). Each entry restores the whole query — terms,
    /// axis, year range, and scope — and re-runs it.
    ///
    /// - Parameter includingSaveToggle: When `true` (compact width) the save/un-save action leads the
    ///   menu, so the two controls occupy a single nav-bar slot.
    private func savedQueriesMenu(includingSaveToggle: Bool) -> some View {
        Menu {
            if includingSaveToggle {
                saveQueryButton
                Divider()
            }
            if savedQueries.isEmpty && recentQueries.isEmpty {
                Text(String(localized: "analytics.saved.empty", defaultValue: "No saved or recent queries"))
            } else {
                if !savedQueries.isEmpty {
                    Section(String(localized: "analytics.saved.section.saved", defaultValue: "Saved")) {
                        ForEach(savedQueries) { q in
                            Button(q.menuLabel) { restoreQuery(q) }
                        }
                    }
                }
                if !recentQueries.isEmpty {
                    Section(String(localized: "analytics.saved.section.recent", defaultValue: "Recent")) {
                        ForEach(recentQueries) { q in
                            Button(q.menuLabel) { restoreQuery(q) }
                        }
                    }
                }
            }
        } label: {
            Label(String(localized: "analytics.saved.menu", defaultValue: "Saved queries"),
                  systemImage: "bookmark")
        }
        .help(String(localized: "analytics.saved.menu.help", defaultValue: "Jump to a saved or recent query"))
    }

    /// The secondary chart controls, folded into the toolbar's "Options" menu on compact
    /// (iPhone) width where the nav bar cannot hold them inline. On regular width these
    /// render as separate toolbar items instead (see `toolbarContent`). Controls that only
    /// apply to date-based charts are shown conditionally rather than disabled, keeping the
    /// menu concise (#188-A).
    @ViewBuilder
    private var compactChartOptionsMenu: some View {
        // D3: export leads the menu on compact width, where it has no nav-bar item of its own.
        if canExport {
            Section(String(localized: "analytics.export.section", defaultValue: "Export")) {
                exportMenuItems
            }
        }
        // Axis granularity moved to the filter row's "Group by" chip (Wave B).
        // Measure (PR-D) leads the normalisation picker: it decides WHAT is counted, and "Values"
        // only decides whether that is divided by a denominator.
        if measureApplies {
            Picker(selection: $storedValueUnit) {
                ForEach(AnalyticsValueUnit.allCases, id: \.self) { unit in
                    Text(unit.pickerLabel).tag(unit)
                }
            } label: {
                Text(String(localized: "analytics.measure.picker", defaultValue: "Measure"))
            }
            .disabled(committedTerm.isEmpty || !occurrenceAvailability.isAvailable)
        }
        if normalizationApplies {
            Picker(selection: normalizationBinding) {
                ForEach(AnalyticsNormalizationMode.allCases, id: \.self) { mode in
                    Text(mode.pickerLabel).tag(mode)
                }
            } label: {
                Text(String(localized: "analytics.normalize.picker", defaultValue: "Values"))
            }
            // #1305: inert under Occurrences — see the toolbar picker.
            .disabled(viewMode != .chart || valueUnit == .occurrences)
        }

        if chartAxis.isDateBased && viewMode == .chart && !isComparing {
            Divider()
            Toggle(isOn: $showFitLine) {
                Label(String(localized: "analytics.fitLine.toggle", defaultValue: "Curve"),
                      systemImage: "chart.line.uptrend.xyaxis")
            }
            Picker(selection: $seriesCount) {
                ForEach(Array(ChartSeriesPalette.range), id: \.self) { n in
                    Text(verbatim: "\(n)").tag(n)
                }
            } label: {
                Text(String(localized: "analytics.colors.count.v2", defaultValue: "Colors per chart"))
            }
        }
    }

    // MARK: - Search Action

    /// Charts one term in place of those on screen, for a chart that another screen opens. Return in the field adds a term to
    /// them instead (``addTerm()``), and a change of state, such as the scope's, calls `reloadData()`.
    private func runSearch(term: String) {
        committedTerms = [term]
        reloadData()
    }

    /// The reading of ``chartScope``'s set that a load waits for: started here where the set, its records or the index have
    /// changed since it was last read, and `nil` where what was read still stands, or for a scope of volumes.
    ///
    /// A term added to the chart of a saved search therefore doesn't run the search again.
    private func readOfTheSet() -> (key: SetReadKey, name: String?, task: Task<CorpusAnalyticsSetReader.Outcome, any Error>)? {
        guard let set = chartScope.set else { return nil }
        let key = SetReadKey(set: set, changes: setChanges, indexedVolumeIds: appState.indexedVolumeIds,
                             indexGeneration: appState.indexGeneration)
        guard chartScope.outcome == nil || setReadUnder != key else { return nil }
        let reader = CorpusAnalyticsSetReader(
            records: SemanticMapScopeReader(modelContext: modelContext, searchService: appState.searchService,
                                            indexedVolumeCount: appState.indexedVolumeIds.count,
                                            personMentionStore: appState.personMentionStore),
            indexedVolumeIds: appState.indexedVolumeIds)
        runsASavedSearch = reader.runsASavedSearch(set)
        setReadTask?.cancel()
        let task = Task { try await reader.read(set) }
        setReadTask = task
        return (key, set.record.flatMap(reader.name(of:)), task)
    }

    /// Fetches the per-axis chart data for every committed term (D1). The term-independent document
    /// totals (the % denominator) are fetched once, and the per-volume source-color breakdown only
    /// for a single term (it drives coloring that is dropped while comparing). A monotonic
    /// `fetchToken` discards a stale run when the term set changes mid-fetch.
    private func reloadData() {
        guard let service = appState.analyticsService else { return }
        fetchToken &+= 1
        let token = fetchToken
        let terms = committedTerms
        guard !terms.isEmpty else {
            setReadTask?.cancel()
            // Nothing committed — clear every result surface.
            yearDataByTerm = [:]; decadeDataByTerm = [:]; monthDataByTerm = [:]
            dayDataByTerm = [:]; subseriesDataByTerm = [:]; volumeDataByTerm = [:]
            yearVolumeData = []; occurrenceYearVolumeData = []
            documentTotalsByYear = [:]; documentTotalsByDecade = [:]
            datedPeriods = CorpusAnalyticsService.DatedPeriods()
            occurrenceYearDataByTerm = [:]
            occurrenceAvailability = .unavailable(reason: .noPositiveTerm)
            loadFailed = false   // clear a stale failure so removing the last term shows the empty state
            isLoading = false
            return
        }
        isLoading = true
        loadFailed = false
        yearDataByTerm = [:]; decadeDataByTerm = [:]; monthDataByTerm = [:]
        dayDataByTerm = [:]; subseriesDataByTerm = [:]; volumeDataByTerm = [:]
        yearVolumeData = []
        occurrenceYearVolumeData = []
        documentTotalsByYear = [:]; documentTotalsByDecade = [:]
        datedPeriods = CorpusAnalyticsService.DatedPeriods()
        occurrenceYearDataByTerm = [:]
        let set = readOfTheSet()
        let bounds = years.bounds
        let singleTerm = terms.count == 1
        // Read once, here: `storedValueUnit` can change mid-fetch, and a task that decided to skip
        // the occurrence query must not later be treated as though it had run it.
        let unit = storedValueUnit
        Task {
            do {
                if let set {
                    let outcome = try await set.task.value
                    guard token == fetchToken else { return }
                    chartScope.take(outcome, name: set.name)
                    setReadUnder = set.key
                }
                // Restrict every axis to the active scope; no volumes chosen means the whole corpus, the default presentation.
                guard token == fetchToken else { return }
                let scope = chartScope.counted ?? .documents(.none)
                // The years of what it counts, which the chart opens on (row L194, the owner's answer 1028). Every indexed
                // volume keeps the series' years.
                let ownYears = chartScope.isNarrowed ? try await service.documentYears(scope: scope, within: bounds) : nil
                // Term-independent corpus document totals (the % of documents denominator, CA-4),
                // fetched once with the same scope as the numerator so a scoped share is a correct
                // within-scope proportion.
                async let totalsYear   = service.documentTotalsByYear(scope: scope)
                async let totalsDecade = service.documentTotalsByDecade(scope: scope)
                // The months and days with any document, so that a line knows a zero from a gap (row L176).
                async let periods = service.datedPeriods(scope: scope)
                // Per-volume source-color breakdown drives single-term coloring only (dropped while
                // comparing), so fetch it only for a lone committed term.
                let yearVolumes = singleTerm
                    ? try await service.termFrequencyByYearAndVolume(term: terms[0], scope: scope)
                    : []
                // Per-term axis data. The service methods are already single-term and per-term
                // cached, so re-running after adding a term only re-hits the DB for the new term.
                var yearCounts: [String: [YearFrequency]]     = [:]
                var decades:   [String: [DecadeFrequency]]    = [:]
                var months:    [String: [MonthFrequency]]     = [:]
                var days:      [String: [DayFrequency]]       = [:]
                var subseries: [String: [SubseriesFrequency]] = [:]
                var volumes:   [String: [VolumeFrequency]]    = [:]
                // Occurrences (PR-D): only for a single committed term, and only when the shape has
                // an honest count. Compare mode is excluded deliberately, with a reason of its own
                // (`.comparison`): a mixed set where some chips are countable and others are not
                // would need per-chip suppression the chart cannot express without inventing a
                // legend for absence.
                var occurrenceYears: [String: [YearFrequency]] = [:]
                let availability = singleTerm
                    ? await service.occurrenceAvailability(for: terms[0])
                    : OccurrenceAvailability.unavailable(reason: .comparison)
                // Fetched only when the researcher is actually looking at occurrences. It was
                // unconditional, which made toggling the Measure picker instant — at the price of
                // every single-word search paying for a measure most sessions never use. Measured on
                // the owner's iPhone with all 552 volumes indexed, that was a noticeable delay for
                // `state` and `the`. `availability` above stays unconditional: it is one tokenizer
                // probe, and the picker's enabled state and the notice both depend on it whether or
                // not the series is wanted.
                var occurrenceYearVolumes: [YearVolumeFrequency] = []
                if singleTerm, unit == .occurrences, availability.isAvailable {
                    // The segments first: the service derives the year totals from this very
                    // series, so the second call is a cache hit and the two cannot disagree
                    // (#1305).
                    occurrenceYearVolumes = try await service.termOccurrencesByYearAndVolume(
                        term: terms[0], scope: scope)
                    occurrenceYears[terms[0]] = try await service.termOccurrencesByYear(
                        term: terms[0], scope: scope)
                }
                for term in terms {
                    async let y  = service.termFrequencyByYear(term: term, scope: scope)
                    async let d  = service.termFrequencyByDecade(term: term, scope: scope)
                    async let m  = service.termFrequencyByMonth(term: term, scope: scope)
                    async let dd = service.termFrequencyByDay(term: term, scope: scope)
                    async let s  = service.termFrequencyBySubseries(term: term, scope: scope)
                    async let v  = service.termFrequencyByVolume(term: term, scope: scope)
                    yearCounts[term] = try await y
                    decades[term]   = try await d
                    months[term]    = try await m
                    days[term]      = try await dd
                    subseries[term] = try await s
                    volumes[term]   = try await v
                }
                let ty = try await totalsYear
                let td = try await totalsDecade
                let held = try await periods
                // Discard this run if a newer term set superseded it mid-fetch.
                guard token == fetchToken else { return }
                years.take(scopeYears: ownYears)
                recordRecentQuery()   // D1 Phase 3: remember this committed query
                yearDataByTerm = yearCounts
                decadeDataByTerm = decades
                monthDataByTerm = months
                dayDataByTerm = days
                subseriesDataByTerm = subseries
                volumeDataByTerm = volumes
                yearVolumeData = yearVolumes
                documentTotalsByYear = ty
                documentTotalsByDecade = td
                datedPeriods = held
                occurrenceYearDataByTerm = occurrenceYears
                occurrenceYearVolumeData = occurrenceYearVolumes
                occurrenceAvailability = availability
            } catch {
                guard token == fetchToken else { return }
                recordRecentQuery()
                loadFailed = true
                #if DEBUG
                print("[AnalyticsView] The chart's counts were not read — \(error)")
                #endif
            }
            if token == fetchToken { isLoading = false }
        }
    }
}

// MARK: - CountedSetLine

/// The line under the chart's chips that says how many of a set's documents it counts (row L194), in amber where some are in
/// volumes this device hasn't indexed.
///
/// It's whole where the screen has the room. At the largest text size it takes five rows of an iPhone SE's screen, which left
/// the chart 13 points. So where it's taller than its share it scrolls in a strip, as the word cloud's note does
/// (``PrintedFormsNote``).
struct CountedSetLine: View {

    /// What it says: `CorpusAnalyticsCopy.countedSet(_:)`.
    let text: String
    /// Whether some of the set's documents aren't indexed here.
    let isWarning: Bool

    /// The line's identifier, which a UI test finds it by.
    static let identifier = "analytics.countedSet"

    var body: some View {
        ViewThatFits(in: .vertical) {
            label.fixedSize(horizontal: false, vertical: true)
            ScrollView { label }
                .scrollBounceBehavior(.basedOnSize)
                .frame(maxHeight: PrintedFormsNote.scrollingHeight)
        }
    }

    /// The text, at the width the chips have.
    private var label: some View {
        Text(verbatim: text)
            .font(.caption2)
            .foregroundStyle(StatusLineStyle(isWarning: isWarning))
            .accessibilityIdentifier(Self.identifier)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
