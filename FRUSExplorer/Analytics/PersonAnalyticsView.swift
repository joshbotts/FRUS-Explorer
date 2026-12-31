// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import Charts

// MARK: - PersonAnalyticsMode

/// Top-level surface of `PersonAnalyticsView` (CA-8): the scrolling trends dashboard vs
/// the full-frame co-mention network. A `Canvas` and a `ScrollView` do not mix, so the
/// network takes the whole frame rather than living as a section inside the trends scroll.
///
/// Version history:
///   1.0 — CA-8 (analytics CA-track): initial implementation
// MARK: - PersonAnalyticsRequest

/// What keys a Person Analytics window (UI review F-11, CW-9d).
///
/// ## Why this type carries a mode when it could have been empty
/// Person Analytics takes no parameters — no deep-link hand-off, nothing a caller pre-sets — so
/// #906 offered two shapes: an empty marker (every value equal, therefore exactly one window), or
/// this one. The owner chose this one, and the reason is the comparison it makes possible: the
/// rankings dashboard and the co-mention ego network are two readings of the same evidence, and
/// on an iPad they can now sit side by side instead of taking turns behind a segmented control.
///
/// The mode is therefore **window identity**, not view state: `openWindow(value:)` focuses the
/// existing window for an equal request, so Trends and Network open as two windows while asking
/// for Trends twice focuses the one already showing it.
///
/// It is not a *freeze*, though — the picker inside a window still switches modes in place. A
/// reader who opens Trends and flips it to Network has one window showing Network; opening
/// Network from the menu then focuses the *other* window. That is the ordinary consequence of
/// keying a scene by a value the surface can also change, and it is preferable to disabling the
/// picker in windows, which would make the two hosts behave differently.
///
/// Version history:
///   1.0 — CW-9d: created for the mode-carrying window (owner decision, #906 option 2)
struct PersonAnalyticsRequest: Codable, Hashable, Sendable {

    /// Which half of the dashboard the window opens in.
    var mode: PersonAnalyticsMode

    /// Creates a request.
    /// - Parameter mode: The half to open. Defaults to the dashboard's own default.
    init(mode: PersonAnalyticsMode = .trends) {
        self.mode = mode
    }
}

// MARK: - PersonAnalyticsMode

enum PersonAnalyticsMode: String, CaseIterable, Codable, Hashable {
    /// Rankings, trajectories, and the two-person relationship-dynamics chart.
    case trends
    /// The person co-mention ego network (`PersonCoMentionGraphView`).
    case network

    /// Segmented-picker label.
    var pickerLabel: String {
        switch self {
        case .trends:
            return String(localized: "personAnalytics.mode.trends", defaultValue: "Trends")
        case .network:
            return String(localized: "personAnalytics.mode.network", defaultValue: "Network")
        }
    }
}

// MARK: - PersonAnalyticsView

/// Corpus person analytics (CA-5): the most-mentioned people in a coverage era and a
/// multi-person mention-trajectory comparison, over the local SQLite index.
///
/// ## What it shows
/// - **Most-mentioned people by era** — for the selected year range, the top-N person
///   rollups by how many dated documents name them, as a ranked bar chart or table. The honest replacement
///   for the removed `CorpusAnalyticsService.topTermsByYear` stub.
/// - **Multi-person mention-trajectory comparison** — a search-to-add picker (chips,
///   capped at `maxComparisonPeople`) driving a multi-series line chart of the documents that
///   name each selected person over time, with a Raw / `% of documents` toggle.
///
/// ## Identity
/// A "person" is a `person_rollup` cluster (the People browser's identity), so a person
/// tracked across volumes counts as one. All counts come from the dated join
/// (`person_mentions × person_rollup_member × document_dates`), a document once for each
/// person however often it names them; an undated document can't be placed on the year axis,
/// so it is excluded and disclosed rather than silently dropped.
///
/// ## Normalization population (the CA-4 lesson)
/// The `% of documents` numerator (distinct dated documents mentioning a person in year Y)
/// and the denominator (the dated documents of year Y in volumes whose editors tagged people,
/// which are the ones that could name anyone: row L206) are BOTH dated-only, so a share
/// never exceeds 100%. This deliberately does not reuse
/// `CorpusAnalyticsService.documentTotalsByYear`, whose volume-start-year fallback for
/// undated documents would mismatch this dated-only numerator.
///
/// ## No-index degradation
/// When `appState.personMentionStore` is `nil`, it says that the app is starting, or that its
/// search index would not open, as `AnalyticsView` does of a `nil` `analyticsService`.
///
/// ## Platform placement
/// - **macOS**: standalone `frus.personAnalytics` Window.
/// - **iOS**: sheet presented from the Browse "Analysis Tools" menu.
///
/// ## Modes (CA-8)
/// A top-level **Trends / Network** picker splits the surface: *Trends* is the scrolling
/// dashboard (rankings + trajectories + the two-person relationship-dynamics chart);
/// *Network* is the full-frame `PersonCoMentionGraphView` co-mention ego graph (a `Canvas`
/// and a `ScrollView` do not mix, so the network takes the whole frame). Both share the
/// store and the no-index placeholder. When EXACTLY two people are in the comparison, a
/// relationship-dynamics bar chart of their shared-document count over time appears inline.
///
/// Version history:
///   1.0 — CA-5 (analytics CA-track): initial implementation
///   1.1 — CA-5 review fixes: explicit color-scale domain (chip/line color parity) and a
///         latest-fetch token guarding the trajectory refetch race
///   1.2 — CA-8 (analytics CA-track): Trends/Network mode picker, the co-mention ego
///         network (full-frame), and the two-person relationship-dynamics chart
///   1.3 — #1274: `onNavigate`, so the scope bar's Topic-index door closes the sheet it
///         navigates out of — and only the sheet; every window still passes nil
///   1.4 — #1368: Done closes through `AuxWindowClose`, so in the iPad window it brings a main
///         window forward instead of leaving the reader on the Home Screen
///   1.5 — #1433: the Network Focus bar reads the graph's own focus, through `PersonNetworkFocus`,
///         which holds the graph's view model, so Explore connections and Back move it; a person
///         picked in the focus search always re-centres the graph, the seed person included
///   1.6 — 2026-11-06: the editors' annotations design, lane D — `PeopleTaggingCaption` under the
///         scope bar, its door (`taggedVolumesDoor`) opening People tagged's page on the axis
///   1.7 — 2026-11-12 (FRUS Explorer Light, S24b): `PersonTrajectoryNormalization`,
///         `PersonTrajectoryPoint`, `PersonAnalyticsMath`, `PersonRelationshipPoint` and
///         `PersonRelationshipMath` moved into FRUSCoreKit (`FRUSCoreKit/Analytics/PersonAnalyticsMath.swift`),
///         unchanged but for access
///   1.8 — R5 (1.0 (1823), decision 141): the ranking's names are drawn beside their bars
///         (`CategoryAxisTitles`); under iOS 27.2 and macOS 27.2 Swift Charts drew them half a row up
///   1.9 — 2026-12-05 (row Copy-1b): the exports' statement and the decade-share caveat are the kit's
///         (`PersonAnalyticsExport`), over what this screen holds
///   1.10 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   1.11 — L173 (the owner's answer 799): with no index it says that the app is starting or that the index would not
///          open, and no longer asks for a volume to be indexed
///   1.12 — 2026-12-23 (row L176, the owner's answer 838): it counts documents and says so, a decade's share is the
///          decade's own, and both charts say that few volumes tag people for the years before 1952. A line stands at
///          zero where a volume that tags people has documents and none names the person, and breaks where none has any
///          (the kit's `ChartLine`); a decade counts whole, and the charts say so when the years chosen cut one. A window
///          that comes back while the app starts loads as soon as there is a store
///   1.13 — 2026-12-23 (row L176, the owner's answer 866): while volumes are being indexed or their people grouped, a
///          ranking of an index that lists no one says so (`StillGatheringPeople`), where it read "No People in These
///          Years"; and an axis of shares writes its numbers in full
///   1.14 — 2026-12-28 (row L183, #2350): both fields for a person's name find them by any name the volumes print, with or
///          without its accents, as Search's Person filter does, and say which it was. They looked at people's main names
///          alone. A slow answer to an earlier letter no longer takes the place of a later one's. And on an iPhone the
///          comparison's field comes to the top once it lists people, whom the keyboard covered
///   1.15 — 2026-12-29 (row L206, the owner's answers 954, 960 and 961): a share is of the dated documents in volumes whose
///          editors tagged people, where it was of every dated document, and the line under the chart says so. A year or a
///          decade with fewer than 15 of them has no share: the line breaks there, a saved table keeps the row, and a chart
///          with nothing else to draw says why
///   1.16 — 2026-12-29 (row L206): a chart stays its own person's when the index numbers its people afresh, as it does when
///          a volume comes or goes and when two people are merged or separated. The view went on reading by the numbers it
///          had, and drew someone else's documents under the name the reader chose. The people compared, and what is read
///          for them, are ``PersonComparison``'s, which finds each of them again first, and so does the network
///   1.17 — 2026-12-29 (row L188): the controls over the trajectories are menus where their names don't fit side by side (#2382),
///          and VoiceOver stops at each decade of both charts, one person's line at a time (#2401). A message in a chart's place
///          stands in the middle of the Mac's window, where three of the four stood at its left
///   1.18 — 2026-12-30 (row L194, the owner's answer 1022): the two saved tables of people end with the address of each
///          person's entry in a volume's list of persons, and two people of one name are told apart on the ranking by the
///          volume that most documents name them by. Both were the index's number for the person
///   1.19 — 2026-12-30 (row L210, the owner's answer 1069): people that can't be read are said, under *This Chart Didn't Load*
///          and with *Retry*, where the ranking had no one in it and two people were never named together. Nor is a table saved
///          without the addresses of their entries
struct PersonAnalyticsView: View {

    @Environment(AppState.self) private var appState
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    /// The toolbar Done's close: the iOS sheet's dismissal, or — at the root of the iPad window — the
    /// window's close, which brings a main window forward first (#1368). Unused on macOS, where this
    /// view is a window and the close button is the exit.
    @AuxWindowClose private var closeWindow
    /// This view's owning scene, so person-mention deep-links target the originating window (#338).
    @Environment(\.sceneID) private var sceneID
    #if os(macOS)
    /// Opens the Search window directly for the person-mentions deep-link (the
    /// MainWindowView relay is retired — provenance PR 2).
    @Environment(\.openWindow) private var openWindow
    #endif

    // MARK: - Tunables

    /// Maximum people in the comparison chart — the documented cap (no silent truncation:
    /// the add field disables at the cap and says why).
    private static let maxComparisonPeople = 5
    /// Top-N size for the "most mentioned" ranking.
    private static let rankingLimit = 15
    /// The mark of each person's line, in the order they were added: one for each of ``maxComparisonPeople``.
    private static let symbols: [BasicChartSymbolShape] = [.circle, .square, .triangle, .diamond, .pentagon]

    // MARK: - State

    @State private var yearRangeStart: Int = 1861
    @State private var yearRangeEnd: Int = Calendar.current.component(.year, from: Date())
    @State private var didSeedYearRange = false

    @State private var ranking: [PersonMentionRanking] = []
    /// The volume that most documents name each of the ranked people by, where two of them have one name, by their numbers: what
    /// tells the two apart on the chart (row L194, the owner's answer 1022).
    @State private var namesakesVolumes: [Int: String] = [:]
    @State private var viewMode: AnalyticsViewMode = .chart
    @State private var isLoadingRanking = false
    /// Whether the index lists no person at all, in any year, as of the last reading of an empty ranking.
    @State private var listsNoOne = false
    /// What the ranking says where it couldn't be read from the index (row L210), or `nil` where it was.
    @State private var rankingUnread: String?
    /// The grouping that the ranking was last read from (`AppState.personRollupGeneration`), or `nil` before the first
    /// reading. An empty ranking from an older one is about to be read again.
    @State private var rankedGeneration: Int?

    /// Trends vs Network top-level mode (CA-8). The network takes the full frame.
    ///
    /// Seeded from `initialMode` so a window can open straight into either one (CW-9d). The
    /// picker still switches it in place afterwards: the mode keys which *window* the menu opens,
    /// it does not freeze the surface.
    @State private var mode: PersonAnalyticsMode

    /// The mode this view was opened with — `.trends` from the sheet and from the menu's default,
    /// or whichever the reader chose when opening a window.
    private let initialMode: PersonAnalyticsMode

    /// Invoked after a door inside this view hands off and leaves — **the sheet passes a closure
    /// that closes it; every window passes `nil`** (#1274).
    ///
    /// The shape `CrossReferenceAnalyticsView.onNavigate` established, for the reason it records:
    /// this view is the root of window scenes on both platforms, where `dismiss()` closes the scene.
    private let onNavigate: (() -> Void)?

    /// Creates the dashboard.
    ///
    /// - Parameters:
    ///   - initialMode: Which half to open in. Defaults to `.trends`, so every existing
    ///     call site is unchanged.
    ///   - onNavigate: Invoked just before a door inside this view navigates away, so a
    ///     presentation that would otherwise sit over the destination can close. Sheets pass one;
    ///     windows pass `nil`.
    ///   - comparison: The people *Mention Trajectories* compares. A test passes its own, to ask what the chart draws.
    ///   - networkFocus: Whom the network is centered on. A test passes its own.
    init(initialMode: PersonAnalyticsMode = .trends, onNavigate: (() -> Void)? = nil,
         comparison: PersonComparison = PersonComparison(), networkFocus: PersonNetworkFocus = PersonNetworkFocus()) {
        self.initialMode = initialMode
        self.onNavigate = onNavigate
        _mode = State(initialValue: initialMode)
        _comparison = State(initialValue: comparison)
        _networkFocus = State(initialValue: networkFocus)
    }

    /// Network mode's focus (CA-8, #1433): the graph it draws, seeded with the person picked in the
    /// focus search or else the top-ranked, and navigated by the graph's own Explore connections and
    /// Back. The Focus bar and the graph read the one view model this holds.
    @State private var networkFocus: PersonNetworkFocus

    /// The people *Mention Trajectories* compares, capped at ``maxComparisonPeople``, and what is read for them: found again
    /// first, each time (row L206).
    @State private var comparison: PersonComparison
    @State private var searchText: String = ""
    /// Whom the typed name finds, for the comparison's field and the network's, the best match first (#2350).
    @State private var searchResults: [PersonNameMatch] = []
    /// What the field says where the name couldn't be looked up in the index (row L210), or `nil` where it was.
    @State private var searchUnread: String?

    /// Decade toggle for the trajectory chart. Off → per-year.
    /// Active volume scope for every Person Analytics query (`nil` = whole corpus). Set via the
    /// scope bar; drives the ranking, trajectories, relationship timeline, and co-mention
    /// network so project-specific person trends become visible (#189-B).
    @State private var scopeVolumeIds: [String]? = nil
    /// Human-readable label for `scopeVolumeIds`, shown in the scope bar.
    @State private var scopeLabel: String? = nil
    @State private var byDecade = false

    /// Per-chart expansion (#207), persisted so a user's focus choice sticks across visits.
    /// Distinct keys per screen so the analytics dashboards don't share collapse state.
    @AppStorage("frus.personAnalytics.rankingExpanded") private var rankingExpanded = true
    @AppStorage("frus.personAnalytics.trajectoriesExpanded") private var trajectoriesExpanded = true

    /// Persisted normalization choice (default Raw).
    @AppStorage(PersonTrajectoryNormalization.storageKey)
    private var normalization: PersonTrajectoryNormalization = .raw

    // MARK: - Derived

    /// Most recent corpus year — the year-range upper bound and reset target.
    private var corpusMaxYear: Int {
        Calendar(identifier: .gregorian)
            .component(.year, from: appState.manifestStore.corpusDateRange.upperBound)
    }

    private var yearRange: ClosedRange<Int> {
        let lo = min(yearRangeStart, yearRangeEnd)
        let hi = max(yearRangeStart, yearRangeEnd)
        return lo...hi
    }

    private var yearRangeIsCustom: Bool {
        yearRangeStart != 1861 || yearRangeEnd != corpusMaxYear
    }

    private var isCompactWidth: Bool { horizontalSizeClass == .compact }

    private var isNormalized: Bool { normalization == .percentOfDocuments }

    private var atComparisonCap: Bool { selectedPeople.count >= Self.maxComparisonPeople }

    /// The people compared, in the order they were added.
    private var selectedPeople: [ChosenPerson] { comparison.people }

    /// The dated documents that name each of them (rollup → year → count): what the chart draws, and the normalized
    /// numerator.
    private var mentioningDocs: [Int: [Int: Int]] { comparison.documents }

    /// The dated documents of each year in volumes whose editors tagged people: the normalized denominator (row L206), and
    /// the years where a line stands at zero rather than breaking (row L176).
    private var datedTotals: [Int: Int] { comparison.datedTotals }

    /// The chart points for the current normalization + decade toggle.
    private var trajectoryPoints: [PersonTrajectoryPoint] {
        comparison.points(range: yearRange, byDecade: byDecade, isShare: isNormalized)
    }

    /// The points of one person's line, with its zeros and its breaks (`PersonAnalyticsMath.line`), each with an identity
    /// of its own among everyone's.
    private struct TrajectoryLinePoint: Identifiable {
        let rollupId: Int
        let name: String
        let point: ChartLinePoint<Double>
        var id: String { "\(rollupId)/\(point.period)" }
        /// Its stretch of the line, apart from every other person's.
        var stretch: String { "\(rollupId)/\(point.run)" }
    }

    /// Everyone's line, in the order they were added.
    private var trajectoryLines: [TrajectoryLinePoint] {
        let byPerson = Dictionary(grouping: trajectoryPoints, by: \.rollupId)
        return selectedPeople.flatMap { person in
            PersonAnalyticsMath.line(through: byPerson[person.rollupId] ?? [], datedTotals: datedTotals, range: yearRange,
                                     byDecade: byDecade, isShare: isNormalized)
                .map { TrajectoryLinePoint(rollupId: person.rollupId, name: person.canonicalName, point: $0) }
        }
    }

    /// Whether the chart draws shares and leaves one out, since someone in it is named in a year, or a decade, with too few
    /// documents for one (row L206).
    private var leavesOutShares: Bool {
        isNormalized && PersonAnalyticsMath.leavesOutShares(documents: mentioningDocs, datedTotals: datedTotals,
                                                            range: yearRange, byDecade: byDecade)
    }

    /// The trajectories, as their picture and their table both describe them.
    private var trajectoryFigure: PersonAnalyticsExport.Figure {
        .trajectories(byDecade: byDecade, isNormalized: isNormalized, leavesOutShares: leavesOutShares)
    }

    /// Whether the charts are by decade and the years chosen start or end partway through one: each decade counts whole,
    /// so they then say that they hold years outside those chosen (row L176).
    private var decadesAreCut: Bool {
        byDecade && yearRangeIsCustom && WholeDecades.areCut(by: yearRange)
    }

    /// The x-axis of both charts: the years chosen, or whole decades with room for the marks at each end.
    private var chartYears: ClosedRange<Int> { byDecade ? WholeDecades.axis(for: yearRange) : yearRange }

    /// Whether EXACTLY two people are selected — the trigger for relationship dynamics (CA-8).
    private var isTwoPersonComparison: Bool { selectedPeople.count == 2 }

    // MARK: - Research-grade export (D3)

    /// The written export awaiting an iOS share sheet; always `nil` on macOS (the save panel writes
    /// straight to the chosen destination).
    @State private var exportShareItem: AnalyticsExportFile?
    /// A human-readable export failure, surfaced in an alert.
    @State private var exportError: String?

    /// The methods statement for a Person Analytics export: the kit's
    /// (`PersonAnalyticsExport.provenance`, row Copy-1b), over what this screen holds.
    ///
    /// Carries the caveat that distinguishes this view from Corpus Analytics: people are counted
    /// over **dated documents only**, with no fallback to the volume's years, so a Person figure
    /// and a Corpus figure are drawn from different document populations and their absolute counts
    /// are not directly comparable.
    ///
    /// - Parameters:
    ///   - figureTitle: The chart's title.
    ///   - periodGrain: The period grain shown (`By Year` / `By Decade`), or `nil` for the ranking.
    ///   - valueMode: The value mode, or `nil` where normalization does not apply.
    ///   - figure: The chart it is of, for a picture and for a table alike, or `nil` for the relationship's table.
    /// - Returns: The provenance to stamp on the export.
    private func personProvenance(figureTitle: String,
                                  periodGrain: String?,
                                  valueMode: String?,
                                  figure: PersonAnalyticsExport.Figure? = nil) -> AnalyticsProvenance {
        // The ranking has no periods, and counts the years chosen.
        let cut = periodGrain != nil && decadesAreCut
        return PersonAnalyticsExport.provenance(
            figureTitle: figureTitle, periodGrain: periodGrain, valueMode: valueMode, scopeLabel: scopeLabel,
            indexedVolumes: appState.indexedVolumes, yearRange: yearRangeStart...yearRangeEnd, decadesAreCut: cut,
            figure: figure)
    }

    /// The period grain label for the trajectory/relationship charts.
    private var periodGrainLabel: String {
        byDecade
            ? String(localized: "analytics.axis.decade", defaultValue: "Decade")
            : String(localized: "analytics.axis.year", defaultValue: "Year")
    }

    /// Delivers one chart's provenance-stamped CSV.
    ///
    /// - Parameters:
    ///   - table: The chart's data table.
    ///   - provenance: The methods statement to stamp above it.
    private func deliver(_ table: ChartInspectorData, _ provenance: AnalyticsProvenance) {
        let filename = AnalyticsExportDelivery.filenameStem(title: provenance.figureTitle, date: provenance.exportDate) + ".csv"
        switch AnalyticsExportDelivery.deliver(text: table.provenancedCSV(provenance), filename: filename) {
        case .share(let item): exportShareItem = item
        case .saved, .cancelled: break
        case .failed(let reason): exportError = reason
        }
    }

    /// Exports the most-mentioned-people ranking.
    private func exportRankingCSV() {
        let title = String(localized: "personAnalytics.ranking.heading", defaultValue: "Most-Mentioned People")
        // The rows as they are now, and not as they are once the addresses have been read.
        deliver(for: ranking.map(\.rollupId), { [self, ranking, namesakesVolumes] in
            rankingInspectorTable(title: title, of: ranking, namesakesVolumes: namesakesVolumes, entries: $0)
        }, personProvenance(figureTitle: title, periodGrain: nil, valueMode: nil, figure: .ranking))
    }

    /// Writes a table of people, once the address of each person's entry has been read for its last column (row L194). Where they
    /// can't be read, no file is made, and the reader is told why (row L210).
    ///
    /// - Parameters:
    ///   - people: The people in the table, by their numbers.
    ///   - table: Makes the table, given the addresses by number.
    ///   - provenance: The methods statement to stamp above it.
    private func deliver(for people: [Int], _ table: @escaping @MainActor ([Int: String]) -> ChartInspectorData,
                         _ provenance: AnalyticsProvenance) {
        Task {
            var entries: [Int: String] = [:]
            if let store = appState.personMentionStore {
                do {
                    entries = try await PersonAnalyticsExport.entryAddresses(of: people, people: store,
                                                                             structures: appState.indexingPipeline)
                } catch {
                    exportError = FailureWords.peopleNotRead(error, "Reading people’s entries for a saved table")
                    return
                }
            }
            deliver(table(entries), provenance)
        }
    }

    /// The per-person trajectory series exactly as the CSV exports them — plotted value
    /// included — shared with the render-time descriptor so the two cannot drift (#268). It carries
    /// both sides of a share, so the plotted value can be recomputed from the file, and a period
    /// with too few documents for a share, whose plotted value is `nil` (row L206).
    private func trajectoryExportSeries() -> [PersonComparison.Series] {
        comparison.series(range: yearRange, byDecade: byDecade, isShare: isNormalized)
    }

    /// Exports the mention-trajectory comparison.
    private func exportTrajectoryCSV() {
        let title = String(localized: "personAnalytics.comparison.heading", defaultValue: "Mention Trajectories")
        let series = trajectoryExportSeries()
        deliver(for: series.map(\.rollupId), { [self] in trajectoryInspectorTable(title: title, series: series, entries: $0) },
                personProvenance(figureTitle: title,
                                 periodGrain: periodGrainLabel,
                                 valueMode: normalization.pickerLabel,
                                 figure: trajectoryFigure))
    }

    /// Renders one Person chart as a publication figure and shares (iOS) or saves (macOS).
    ///
    /// - Parameters:
    ///   - format: PNG or PDF.
    ///   - provenance: The methods statement printed on the plate.
    ///   - chartHeight: The plate's chart area height.
    ///   - chart: The chart, built from data already resolved on this side of the render boundary.
    private func deliverFigure<Content: View>(_ format: AnalyticsFigureFormat,
                                              provenance: AnalyticsProvenance,
                                              chartHeight: CGFloat,
                                              @ViewBuilder chart: @escaping () -> Content) {
        let canvas = AnalyticsFigureCanvas(provenance: provenance, chartHeight: chartHeight, content: chart)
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

    /// Exports the ranking as a figure — without the transient selection styling (see
    /// `rankingChartBody(showsSelection:)`).
    private func exportRankingFigure(_ format: AnalyticsFigureFormat) {
        let title = String(localized: "personAnalytics.ranking.heading", defaultValue: "Most-Mentioned People")
        deliverFigure(format,
                      provenance: personProvenance(figureTitle: title, periodGrain: nil, valueMode: nil,
                                                   figure: .ranking),
                      chartHeight: max(240, CGFloat(ranking.count) * 26 + 40)) {
            rankingChartBody(showsSelection: false)
        }
    }

    /// Exports the mention-trajectory comparison as a figure.
    private func exportTrajectoryFigure(_ format: AnalyticsFigureFormat) {
        let title = String(localized: "personAnalytics.comparison.heading", defaultValue: "Mention Trajectories")
        deliverFigure(format,
                      provenance: personProvenance(figureTitle: title,
                                                   periodGrain: periodGrainLabel,
                                                   valueMode: normalization.pickerLabel,
                                                   figure: trajectoryFigure),
                      chartHeight: 420) {
            trajectoryChart
        }
    }

    /// The trajectory's tabular form — one build shared by export and descriptor (#268).
    private func trajectoryInspectorTable(
        title: String,
        series: [PersonComparison.Series],
        entries: [Int: String] = [:]
    ) -> ChartInspectorData {
        AnalyticsChartTables.personTrajectoryTable(
            title: title, periodColumn: periodGrainLabel, series: series, entries: entries,
            isNormalized: isNormalized)
    }

    /// Exports the two-person relationship series (only meaningful with exactly two people selected).
    private func exportRelationshipCSV() {
        guard isTwoPersonComparison else { return }
        let title = String(localized: "personAnalytics.relationship.heading", defaultValue: "Relationship Dynamics")
        let table = AnalyticsChartTables.personRelationshipTable(
            title: title,
            periodColumn: periodGrainLabel,
            personA: selectedPeople[0].canonicalName,
            personB: selectedPeople[1].canonicalName,
            points: relationshipPoints.map { (period: $0.year, coMentions: $0.coMentions) })
        deliver(table, personProvenance(figureTitle: title, periodGrain: periodGrainLabel, valueMode: nil))
    }

    /// The relationship-dynamics chart points for the current year range + decade toggle (CA-8).
    private var relationshipPoints: [PersonRelationshipPoint] {
        PersonRelationshipMath.points(timeline: comparison.sharedDocuments, range: yearRange, byDecade: byDecade)
    }

    /// Stable color for a person, by their position in the selection.
    private func color(forRollupId rollupId: Int) -> Color {
        let idx = selectedPeople.firstIndex { $0.rollupId == rollupId } ?? 0
        return ChartSeriesPalette.color(at: idx)
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Group {
                if appState.personMentionStore == nil {
                    BootPlaceholderView().givesWayToIndexFailure(in: appState)
                } else {
                    VStack(spacing: 0) {
                        scopeBar
                        // How many volumes tag their people, which is all these charts can read
                        // (the editors' annotations design, lane D).
                        PeopleTaggingCaption(onOpen: taggedVolumesDoor)
                            .padding(.horizontal)
                            .padding(.vertical, 6)
                        Divider()
                        switch mode {
                        case .trends:  content
                        case .network: networkContent
                        }
                    }
                }
            }
            // iOS omits the nav title so the full nav-bar width goes to the trailing controls
            // (#219); the accessible screen name is preserved via .accessibilityLabel. macOS keeps
            // the title for its window title bar.
            #if os(macOS)
            .navigationTitle(
                String(localized: "personAnalytics.title", defaultValue: "Person Analytics")
            )
            #else
            .accessibilityElement(children: .contain)
            .accessibilityLabel(String(localized: "personAnalytics.title", defaultValue: "Person Analytics"))
            #endif
            .toolbar { toolbarContent }
        }
        #if os(macOS)
        .frame(minWidth: 680, minHeight: 560)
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
        // Keyed on there being a store, as the People list is. A window that comes back while the app starts has none to
        // read yet, and said that no one is tagged in these years until the launch's work was over (row L176).
        .task(id: appState.personMentionStore == nil) {
            seedDefaultYearRange()
            await loadRanking()
        }
        .onChange(of: yearRange) { _, _ in
            Task { await loadRanking() }
        }
        // Reload against the freshly reopened person store after a reindex settles (#275): the
        // boot-time read-only connection can be left stale by the rebuild, so a dashboard already
        // on screen would otherwise keep showing empty results until the app is relaunched.
        .onChange(of: appState.readOnlyStoresGeneration) { _, _ in
            reloadForScopeChange()
        }
        // A correction rebuilds `person_rollup` *without* reopening the store, so
        // `readOnlyStoresGeneration` never moves and this dashboard kept charting rollup ids that
        // had since been renumbered — every series silently re-attributed to a neighbour (#747 /
        // audit M-27). Reading again by the ids on screen, as this did until row L206, is what drew
        // the neighbour: everyone is found again first.
        .onChange(of: appState.personRollupGeneration) { _, _ in
            reloadForScopeChange()
        }
        // #1433: the graph follows the ranking's top person while nothing is picked, and restarts
        // from its seed when a reindex settles (#275: the store was reopened). This runs only when
        // the seed changes, so a reload keeping the same top person never calls `follow` and keeps
        // the reader's Explore and Back history; `follow` skips the seed a pick has just applied.
        .onChange(of: networkFocus.seed(topRanked: ranking.first,
                                        storesGeneration: appState.readOnlyStoresGeneration),
                  initial: true) { _, _ in
            networkFocus.follow(topRanked: ranking.first,
                                storesGeneration: appState.readOnlyStoresGeneration)
        }
    }

    /// The caption's door to People tagged's page on the Editors’ Annotations axis (lane D), or `nil`
    /// where the hand-off cannot reach the reader.
    ///
    /// The Topic-index door's rule (`AnalyticsScopeBar.topicIndexDoor`): on iOS the host is notified
    /// first, so a sheet closes before Browse moves under it, and the door is withheld where
    /// `SceneID.tabHandoffOpensInFront(from:)` says the window cannot receive it; on the Mac the
    /// Corpus Browser comes forward.
    private var taggedVolumesDoor: (@MainActor () -> Void)? {
        #if os(macOS)
        return {
            appState.openAnnotationLayer(.people, from: sceneID)
            openWindow.fronting(id: "frus.corpusBrowser")
        }
        #else
        guard SceneID.tabHandoffOpensInFront(from: sceneID) else { return nil }
        return {
            onNavigate?()
            appState.openAnnotationLayer(.people, from: sceneID)
            appState.openTab(.browse, from: sceneID)
        }
        #endif
    }

    // MARK: - Scope

    /// The shared analysis-scope selector, applied to every Person Analytics query in both the
    /// Trends and Network modes (#189-B).
    private var scopeBar: some View {
        AnalyticsScopeBar(
            indexedVolumeIds: appState.indexedVolumeIds,
            wholeScope: .indexed,
            volumeTitle: { appState.manifestStore.entry(forVolumeId: $0)?.displayTitle ?? $0 },
            scopeVolumeIds: $scopeVolumeIds,
            scopeLabel: $scopeLabel,
            onChange: reloadForScopeChange,
            // The bar's Topic-index door leaves this surface for the Browse tab, so a sheet
            // presentation has to close behind it (#1274); a window passes nil and stays.
            onNavigateAway: onNavigate
        )
    }

    /// Reads everything again: after the scope changes, when the stores are reopened, and when the index has grouped its
    /// people afresh. Everyone on screen is found again first (row L206), so that the rows chosen in the ranking are the
    /// same people's. The Network graph reloads itself, and finds its own people: its `.task` is keyed on the scope and on
    /// the grouping.
    private func reloadForScopeChange() {
        Task {
            await networkFocus.findPeopleAgain(using: appState.personMentionStore)
            await comparison.findPeopleAgain(using: appState.personMentionStore)
            await loadRanking()
            await loadTrajectories()
            await loadRelationship()
        }
    }

    // MARK: - Content

    @ViewBuilder
    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                yearRangeBar
                Divider()
                // Each chart is a collapsible section hosting its OWN controls (#207), so it's
                // unambiguous which chart a control affects and users can focus on one at a time.
                AnalyticsCollapsibleSection(
                    title: String(localized: "personAnalytics.ranking.heading",
                                  defaultValue: "Most-Mentioned People"),
                    isExpanded: $rankingExpanded,
                    controls: { rankingControls },
                    content: { rankingSection }
                )
                Divider()
                AnalyticsCollapsibleSection(
                    title: String(localized: "personAnalytics.comparison.heading",
                                  defaultValue: "Mention Trajectories"),
                    isExpanded: $trajectoriesExpanded,
                    controls: { comparisonControls },
                    content: { comparisonSection }
                )
            }
            .padding(.vertical, 8)
        }
        .modifier(PersonFieldAboveItsPeople(isListing: !searchResults.isEmpty))
    }

    /// Chart/table display toggle for the ranking — moved out of the shared toolbar into this
    /// chart's section (#207). Disabled when there are no people to rank.
    @ViewBuilder
    private var rankingControls: some View {
        HStack {
            AnalyticsViewModePicker(viewMode: $viewMode, isDisabled: ranking.isEmpty)
            Spacer()
            // D3: per-section export — this view shows several charts, so a view-level control would
            // be ambiguous about which one it acts on (owner decision H).
            AnalyticsSectionExportControl(isEnabled: !ranking.isEmpty,
                                          exportCSV: exportRankingCSV,
                                          exportFigure: exportRankingFigure)
        }
        .padding(.horizontal)
    }

    /// "By decade" bucketing + value normalization for the trajectory (and nested relationship)
    /// charts — moved out of the shared toolbar into this chart's section (#207). Normalization is
    /// disabled until people are selected.
    ///
    /// The values are segments where the row holds both names whole, and a menu where it doesn't, as on an iPhone, which cut
    /// them to "Raw co…" and "% of doc…" (#2382). With two people chosen there's a second export, which an iPhone gives a row
    /// of its own; and at the largest text sizes each control has one.
    ///
    /// Each keeps its own width but in that last form, where a name wraps: a row that's chosen has room for them all, and would
    /// share it out equally if they didn't.
    private var comparisonControls: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) { decadeToggle.fixedSize(); valuesControl(asMenu: false); Spacer(minLength: 0); comparisonExports.fixedSize() }
            HStack(spacing: 12) { decadeToggle.fixedSize(); valuesControl(asMenu: true).fixedSize(); Spacer(minLength: 0); comparisonExports.fixedSize() }
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 12) { decadeToggle.fixedSize(); valuesControl(asMenu: true).fixedSize(); Spacer(minLength: 0) }
                HStack(spacing: 12) { comparisonExports.fixedSize(); Spacer(minLength: 0) }
            }
            VStack(alignment: .leading, spacing: 8) { decadeToggle; valuesControl(asMenu: true); comparisonExports }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal)
    }

    private var decadeToggle: some View {
        Toggle(isOn: $byDecade) {
            Text(String(localized: "personAnalytics.decade.toggle", defaultValue: "By decade"))
        }
        .toggleStyle(.button)
        .controlSize(.small)
        .help(String(localized: "personAnalytics.decade.help",
                     defaultValue: "Show decades instead of years."))
    }

    /// Counts, or shares.
    private func valuesControl(asMenu: Bool) -> some View {
        let title = String(localized: "personAnalytics.normalize.picker", defaultValue: "Values")
        let modes = PersonTrajectoryNormalization.allCases
        return Group {
            if asMenu {
                ChoiceMenu(label: title, choices: modes.map { (name: $0.pickerLabel, tag: $0) }, chosen: $normalization)
            } else {
                Picker(title, selection: $normalization) {
                    ForEach(modes, id: \.self) { mode in
                        Text(mode.pickerLabel).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
            .disabled(selectedPeople.isEmpty)
            .help(String(localized: "personAnalytics.normalize.help",
                         defaultValue: "Show how many dated documents name each person, or what share of the dated documents do, counting only the volumes whose editors tagged people. With shares, you can compare years that have many documents with years that have few."))
    }

    @ViewBuilder
    private var comparisonExports: some View {
            // D3: the trajectory export, plus the relationship series when exactly two people are
            // compared (that chart is nested in this section and appears only in that case).
            AnalyticsSectionExportControl(isEnabled: !selectedPeople.isEmpty,
                                          exportCSV: exportTrajectoryCSV,
                                          exportFigure: exportTrajectoryFigure)
            if isTwoPersonComparison {
                Button {
                    exportRelationshipCSV()
                } label: {
                    Label(String(localized: "personAnalytics.export.relationship",
                                 defaultValue: "Export relationship CSV"),
                          systemImage: "square.and.arrow.up.on.square")
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help(String(localized: "personAnalytics.export.relationship.help",
                             defaultValue: "Save the number of documents that name both people, with how they were counted."))
            }
    }

    private var yearRangeBar: some View {
        AnalyticsYearRangeBar(
            start: $yearRangeStart,
            end: $yearRangeEnd,
            corpusMaxYear: corpusMaxYear,
            isCompactWidth: isCompactWidth,
            isCustom: yearRangeIsCustom,
            onReset: {
                yearRangeStart = 1861
                yearRangeEnd = corpusMaxYear
            }
        )
    }

    // MARK: - Ranking Section

    @ViewBuilder
    private var rankingSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            // #1382: off the view, so a test reads it; it printed "1,940–1,992".
            Text(PersonAnalyticsCopy.rankingSubtitle(yearRange))
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal)

            if isLoadingRanking || (ranking.isEmpty && rankedGeneration != appState.personRollupGeneration) {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding()
            } else if let rankingUnread {
                UnreadListView(title: CorpusAnalyticsCopy.chartNotLoaded, sentence: rankingUnread) {
                    Task { await loadRanking() }
                }
            } else if ranking.isEmpty, listsNoOne, appState.isGatheringPeople {
                StillGatheringPeople()
            } else if ranking.isEmpty {
                ContentUnavailableView(
                    String(localized: "personAnalytics.ranking.empty.title", defaultValue: "No People in These Years"),
                    systemImage: "person.2",
                    description: Text(String(
                        localized: "personAnalytics.ranking.empty.detail",
                        defaultValue: "No document from these years has a person tagged in the volumes you’ve indexed. The editors tagged people in few volumes for the years before 1952. Choose other years above the chart."))
                )
                .frame(maxWidth: .infinity)
            } else if viewMode == .chart {
                rankingChart
                sparseTaggingNote
            } else {
                rankingTable
                sparseTaggingNote
            }
        }
    }

    /// That few volumes tag people for the years before 1952, under both charts whenever the years
    /// chosen reach back that far (row L176, the owner's answer 838). A chart of shares has
    /// ``shareNote`` in its place.
    @ViewBuilder
    private var sparseTaggingNote: some View {
        if let note = PersonAnalyticsCopy.sparseTaggingNote(yearRange) {
            Text(note)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal)
        }
    }

    /// Under the lines when they are shares: what a share is of, and what that leaves thin (row L206).
    private var shareNote: some View {
        Text(PersonAnalyticsCopy.shareNote(yearRange, byDecade: byDecade, leavesOutShares: leavesOutShares))
            .font(.caption2)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal)
    }

    /// Under the lines and the bars by decade, when the years chosen cut one: that each counts whole decades
    /// (``decadesAreCut``).
    @ViewBuilder
    private var wholeDecadesNote: some View {
        if decadesAreCut {
            Text(PersonAnalyticsCopy.wholeDecadesNote(outside: yearRange))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal)
        }
    }

    /// The ranking's tabular form — ONE build shared by the CSV export and the Audio Graph
    /// descriptor (#268), so the sonified series and the exported one cannot drift.
    private func rankingInspectorTable(title: String, of ranking: [PersonMentionRanking],
                                       namesakesVolumes: [Int: String], entries: [Int: String] = [:]) -> ChartInspectorData {
        // The chart's own labels, so the "chart label" column matches the figure's y-axis text row for row.
        let labels = PersonAnalyticsMath.rankingLabels(ranking, volumes: namesakesVolumes)
        return AnalyticsChartTables.personRankingTable(
            title: title,
            rows: ranking.map { (rollupId: $0.rollupId,
                                 name: $0.canonicalName,
                                 axisLabel: labels[String($0.rollupId)] ?? $0.canonicalName,
                                 documents: $0.mentionCount) },
            entries: entries)
    }

    private var rankingChart: some View {
        rankingChartBody(showsSelection: true)
            // #268: label = "Chart label" (the disambiguated axis text), value = "Dated documents
            // that name the person". The default (0, 1) reads (Rank, Person) — Rank parses, so it
            // would sonify rank positions as values without complaint.
            .axChartDescriptor(
                inspector: rankingInspectorTable(
                    title: String(localized: "personAnalytics.ranking.heading",
                                  defaultValue: "Most-Mentioned People"),
                    of: ranking, namesakesVolumes: namesakesVolumes),
                title: String(localized: "personAnalytics.ranking.heading",
                              defaultValue: "Most-Mentioned People"),
                labelColumn: 2, valueColumn: 3)
            // Interaction belongs to the on-screen chart only; the exported figure omits it.
            .chartOverlay { proxy in
                GeometryReader { geo in
                    Rectangle()
                        .fill(Color.clear)
                        .contentShape(Rectangle())
                        .onTapGesture { location in
                            guard let plotAnchor = proxy.plotFrame else { return }
                            let plotRect = geo[plotAnchor]
                            let relativeY = location.y - plotRect.origin.y
                            guard let id = proxy.value(atY: relativeY, as: String.self),
                                  let row = ranking.first(where: { String($0.rollupId) == id }) else { return }
                            toggleSelection(row)
                        }
                }
            }
            .frame(height: CGFloat(ranking.count) * 30 + 40)
            .padding(.horizontal)
    }

    /// The most-mentioned ranking chart, shared by the screen and the D3 figure export.
    ///
    /// - Parameter showsSelection: `true` on screen, where bars dim and carry a checkmark to mirror
    ///   the comparison set. The exported figure passes `false`: selection is transient UI, and a
    ///   published figure showing half its bars dimmed for a reason it never states would be
    ///   misleading.
    private func rankingChartBody(showsSelection: Bool) -> some View {
        // Key each bar on the rollup's UNIQUE id (as a string), never the canonical name: two
        // distinct rollups can share a canonical name (homonymous or not-yet-merged people), and
        // Swift Charts SUMS a `BarMark`'s x-values whenever rows share a categorical y — which would
        // silently merge distinct people into one oversized bar (#275 follow-up, mirroring the
        // cross-reference ranking fix). Ids are unique → one bar per person; an explicit domain
        // preserves the mention-descending order, and a lookup renders the (disambiguated) name.
        // This keying is kept verbatim in the export — re-keying on names for a published figure
        // would reintroduce the merged-bar bug into the artifact of record.
        let rowKey: (PersonMentionRanking) -> String = { String($0.rollupId) }
        let axisLabels = PersonAnalyticsMath.rankingLabels(ranking, volumes: namesakesVolumes)
        return Chart(ranking) { row in
            BarMark(
                x: .value(String(localized: "personAnalytics.axis.mentions", defaultValue: "Documents"),
                          row.mentionCount),
                y: .value(String(localized: "personAnalytics.axis.person", defaultValue: "Person"),
                          rowKey(row))
            )
            // The chart now matches the table's selection state (design Win 4): full accent when
            // nothing is selected (the default view stays crisp) or this row IS selected; dimmed only
            // when a DIFFERENT row is selected, so the comparison set stands out.
            .foregroundStyle((!showsSelection || selectedPeople.isEmpty || isSelected(row))
                             ? Color.accentColor : Color.accentColor.opacity(0.5))
            .annotation(position: .trailing) {
                HStack(spacing: 5) {
                    if showsSelection {
                        Image(systemName: isSelected(row) ? "checkmark.circle.fill" : "circle")
                            .font(.caption2)
                            .foregroundStyle(isSelected(row) ? Color.accentColor : Color.secondary)
                    }
                    Text(row.mentionCount, format: .number)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityLabel(Text(axisLabels[rowKey(row)] ?? row.canonicalName))
            .accessibilityValue(Text(CountCopy.documents(row.mentionCount)))
        }
        // The most documents at the top: `ranking` is sorted descending, and the first domain
        // element is placed at the top of a horizontal-bar categorical y-axis.
        .chartYScale(domain: ranking.map(rowKey))
        .chartYAxis {
            AxisMarks(preset: .aligned) { value in
                // The axis's own label holds the name column at the name's width and draws
                // nothing: `CategoryAxisTitles` draws each name beside its bar, where iOS 27.2 and
                // macOS 27.2 drew the axis's half a row up (R5).
                AxisValueLabel {
                    if let id = value.as(String.self) {
                        Text(axisLabels[id] ?? id).hidden()
                    }
                }
            }
        }
        .chartBackground { proxy in
            CategoryAxisTitles(chart: proxy, categories: ranking.map(rowKey), placement: .aligned) { id in
                Text(axisLabels[id] ?? id)
            }
        }
    }

    private var rankingTable: some View {
        VStack(spacing: 0) {
            ForEach(Array(ranking.enumerated()), id: \.element.id) { index, row in
                Button {
                    toggleSelection(row)
                } label: {
                    HStack {
                        Text("\(index + 1).")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(width: 28, alignment: .trailing)
                        Text(row.canonicalName)
                            .font(.body)
                        Spacer()
                        Text(row.mentionCount, format: .number)
                            .font(.body.monospacedDigit())
                            .foregroundStyle(.secondary)
                        if isSelected(row) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Color.accentColor)
                        }
                    }
                    .contentShape(Rectangle())
                    .padding(.vertical, 6)
                    .padding(.horizontal)
                }
                .buttonStyle(.plain)
                .contextMenu { findMentionsButton(row) }
                Divider()
            }
        }
    }

    // MARK: - Comparison Section

    @ViewBuilder
    private var comparisonSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            searchToAddField

            if !selectedPeople.isEmpty {
                selectionChips
            }

            if selectedPeople.isEmpty {
                Text(CountCopy.phrase(Self.maxComparisonPeople,
                                      one: String(localized: "personAnalytics.comparison.empty.one",
                                                  defaultValue: "Add up to %@ person — from the ranking above or the search field — to compare how often each is tagged over time."),
                                      many: String(localized: "personAnalytics.comparison.empty.many",
                                                   defaultValue: "Add up to %@ people — from the ranking above or the search field — to compare how often each is tagged over time.")))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
            } else if comparison.isReadingDocuments {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding()
            } else if let unread = comparison.documentsUnread {
                UnreadListView(title: CorpusAnalyticsCopy.chartNotLoaded, sentence: unread) {
                    Task { await loadTrajectories() }
                }
            } else if trajectoryPoints.isEmpty, leavesOutShares {
                // Everyone chosen is named, but only where there are too few documents for a share.
                let none = PersonAnalyticsCopy.noShares(byDecade: byDecade)
                ContentUnavailableView(none.title, systemImage: "chart.xyaxis.line", description: Text(none.detail))
                    .frame(maxWidth: .infinity)
            } else if trajectoryPoints.isEmpty {
                ContentUnavailableView(
                    String(localized: "personAnalytics.comparison.noData.title", defaultValue: "No Dated Mentions"),
                    systemImage: "chart.xyaxis.line",
                    description: Text(String(
                        localized: "personAnalytics.comparison.noData.detail",
                        defaultValue: "The selected people have no mentions in dated documents within this year range."))
                )
                .frame(maxWidth: .infinity)
            } else {
                trajectoryChart
                trajectoryCaption
                wholeDecadesNote
                if isNormalized { shareNote } else { sparseTaggingNote }
            }

            if isTwoPersonComparison {
                Divider().padding(.vertical, 4)
                relationshipSection
            }
        }
    }

    // MARK: - Relationship Dynamics Section (CA-8)

    @ViewBuilder
    private var relationshipSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(String(localized: "personAnalytics.relationship.heading",
                        defaultValue: "Relationship Dynamics"))
                .font(.headline)
                .padding(.horizontal)

            Text(String(localized: "personAnalytics.relationship.subtitle",
                        defaultValue: "How often \(selectedPeople[0].canonicalName) and \(selectedPeople[1].canonicalName) are tagged together over time."))
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal)

            if comparison.isReadingShared {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding()
            } else if let unread = comparison.sharedUnread {
                UnreadListView(title: CorpusAnalyticsCopy.chartNotLoaded, sentence: unread) {
                    Task { await loadRelationship() }
                }
            } else if relationshipPoints.isEmpty {
                ContentUnavailableView(
                    String(localized: "personAnalytics.relationship.empty.title", defaultValue: "No Shared Documents"),
                    systemImage: "person.2.slash",
                    description: Text(String(
                        localized: "personAnalytics.relationship.empty.detail",
                        defaultValue: "These two people are never co-mentioned in a dated document within this year range."))
                )
                .frame(maxWidth: .infinity)
            } else {
                relationshipChart
                Text(String(localized: "personAnalytics.relationship.caption",
                            defaultValue: "Co-occurrences in dated documents only; documents tagging mentions of both people. Undated documents cannot be placed on the year axis."))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
                wholeDecadesNote
            }
        }
    }

    private var relationshipChart: some View {
        Chart(relationshipPoints) { point in
            BarMark(
                x: .value(String(localized: "personAnalytics.axis.year", defaultValue: "Year"), point.year),
                y: .value(String(localized: "personAnalytics.axis.coMentions", defaultValue: "Shared documents"),
                          point.coMentions)
            )
            .foregroundStyle(Color.accentColor)
        }
        .chartXScale(domain: chartYears)
        .chartXAxis {
            AxisMarks { value in
                AxisGridLine()
                AxisValueLabel {
                    if let year = value.as(Int.self) {
                        Text(verbatim: String(year))
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks { value in
                AxisGridLine()
                AxisValueLabel {
                    if let count = value.as(Int.self) {
                        Text(count, format: .number)
                    }
                }
            }
        }
        .chartStops([ChartStop.stops(over: yearRange, byDecade: byDecade) { years in
            let shared = relationshipPoints.filter { years.contains($0.year) }.reduce(0) { $0 + $1.coMentions }
            return shared == 0 ? nil : CountCopy.documents(shared)
        }], byDecade: byDecade)
        // #268: the export's exact table (guarded by the same two-person condition the mount
        // sits inside). Columns: 2 = period, 3 = co-mention count.
        .axChartDescriptor(
            inspector: isTwoPersonComparison ? AnalyticsChartTables.personRelationshipTable(
                title: String(localized: "personAnalytics.relationship.heading",
                              defaultValue: "Relationship Dynamics"),
                periodColumn: periodGrainLabel,
                personA: selectedPeople[0].canonicalName,
                personB: selectedPeople[1].canonicalName,
                points: relationshipPoints.map { (period: $0.year, coMentions: $0.coMentions) }) : nil,
            title: String(localized: "personAnalytics.relationship.heading",
                          defaultValue: "Relationship Dynamics"),
            labelColumn: 2, valueColumn: 3)
        .frame(height: 220)
        .padding(.horizontal)
    }

    // MARK: - Network Content (CA-8)

    @ViewBuilder
    private var networkContent: some View {
        VStack(spacing: 0) {
            networkFocusBar
            Divider()
            if let store = appState.personMentionStore, let graph = networkFocus.graph {
                PersonCoMentionGraphView(
                    vm: graph,
                    store: store,
                    volumeIds: scopeVolumeIds,
                    peopleGeneration: appState.personRollupGeneration,
                    onOpenPerson: { rollupId, name in
                        openPersonMentions(ChosenPerson(rollupId: rollupId, canonicalName: name))
                    }
                )
                // A replaced graph is a new view, so its load runs against the store as it is now.
                // A pick, a new top person and a reindex settling each replace it (#275: the view's
                // own `.task` is keyed on its focus and the scope, not the store, so a generation
                // bump alone would leave it showing the stale-connection empty state until
                // relaunch). Explore connections and Back move the SAME graph (#1433), whose `.task`
                // reloads on its new focus.
                .id(networkFocus.graphSerial)
            } else {
                ContentUnavailableView(
                    String(localized: "personAnalytics.network.noFocus.title", defaultValue: "Pick a Focus Person"),
                    systemImage: "person.crop.circle.badge.questionmark",
                    description: Text(String(
                        localized: "personAnalytics.network.noFocus.detail",
                        defaultValue: "Search for a person above to center the network on them."))
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private var networkFocusBar: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(String(localized: "personAnalytics.network.focusLabel", defaultValue: "Focus:"))
                    .font(.subheadline.weight(.semibold))
                // The graph's own focus (#1433), which Explore connections and Back move — never
                // the person the graph was seeded with, which is who it opened on.
                if let name = networkFocus.focusName {
                    Text(name).font(.subheadline)
                } else {
                    Text(String(localized: "personAnalytics.network.focusNone", defaultValue: "None"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal)

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField(
                    String(localized: "personAnalytics.network.searchPlaceholder", defaultValue: "Set focus person…"),
                    text: $searchText
                )
                .textFieldStyle(.roundedBorder)
                .task(id: personSearchKey) { await runPersonSearch() }
            }
            .padding(.horizontal)
            searchUnreadNote

            if !searchResults.isEmpty {
                VStack(spacing: 0) {
                    ForEach(searchResults.prefix(6)) { result in
                        Button {
                            networkFocus.pick(ChosenPerson(result), storesGeneration: appState.readOnlyStoresGeneration)
                            searchText = ""
                            searchResults = []
                        } label: {
                            foundPerson(result)
                                .contentShape(Rectangle())
                                .padding(.vertical, 5)
                                .padding(.horizontal)
                        }
                        .buttonStyle(.plain)
                        Divider()
                    }
                }
                .background(.quaternary.opacity(0.3))
            }
        }
        .padding(.vertical, 8)
    }

    /// That a typed name couldn't be looked up, under either field (row L210). The field listed no one.
    @ViewBuilder
    private var searchUnreadNote: some View {
        if let searchUnread {
            Text(searchUnread)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal)
        }
    }

    /// One person the typed name finds, in either field's list: their name, the spelling that matched where theirs hasn't the
    /// words, and how many documents name them.
    private func foundPerson(_ match: PersonNameMatch) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(match.person.entry.name).font(.body)
                if let spelling = match.printedSpelling {
                    Text(PrintedSpelling.line(spelling))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Text(match.person.mentionCount, format: .number)
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }

    private var searchToAddField: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField(
                    String(localized: "personAnalytics.search.placeholder", defaultValue: "Add a person to compare…"),
                    text: $searchText
                )
                .textFieldStyle(.roundedBorder)
                .disabled(atComparisonCap)
                .task(id: personSearchKey) { await runPersonSearch() }
            }
            .padding(.horizontal)
            #if os(iOS)
            .id(PersonFieldAboveItsPeople.fieldID)
            #endif
            searchUnreadNote

            if atComparisonCap {
                Text(CountCopy.phrase(Self.maxComparisonPeople,
                                      one: String(localized: "personAnalytics.search.cap.one",
                                                  defaultValue: "Comparison is limited to %@ person. Remove one to add another."),
                                      many: String(localized: "personAnalytics.search.cap.many",
                                                   defaultValue: "Comparison is limited to %@ people. Remove one to add another.")))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
            } else if !searchResults.isEmpty {
                VStack(spacing: 0) {
                    ForEach(searchResults.prefix(6)) { result in
                        Button {
                            addToComparison(ChosenPerson(result))
                            searchText = ""
                            searchResults = []
                        } label: {
                            foundPerson(result)
                                .padding(.horizontal)
                                // Win 5: full-width, ≥44pt row so a tap anywhere across it (including the
                                // gap before the count) adds the person. contentShape must be OUTERMOST so
                                // the whole padded/44pt area is hittable, not just the text glyphs.
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(isSelected(ChosenPerson(result)))
                        Divider()
                    }
                }
                .background(.quaternary.opacity(0.3))
            }
        }
    }

    private var selectionChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(selectedPeople) { person in
                    // Win 5: the name (open-mentions) and ✕ (remove) are SIBLING buttons — never wrap
                    // the whole chip in one gesture or the ✕ gets swallowed. Each control enlarges its
                    // OWN hit area to ≥44pt via a frame + contentShape; the chip settles at 44pt tall
                    // (the old .padding(.vertical, 5) is dropped so it doesn't overshoot).
                    HStack(spacing: 6) {
                        Circle()
                            .fill(color(forRollupId: person.rollupId))
                            .frame(width: 9, height: 9)
                        Button {
                            openPersonMentions(person)
                        } label: {
                            Text(person.canonicalName)
                                .font(.caption)
                                .lineLimit(1)
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Button {
                            removeFromComparison(person)
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(String(
                            localized: "personAnalytics.chip.remove.a11y",
                            defaultValue: "Remove \(person.canonicalName) from comparison"))
                    }
                    .padding(.leading, 10)
                    .background(Capsule().fill(.quaternary.opacity(0.4)))
                }
            }
            .padding(.horizontal)
        }
    }

    private var trajectoryChart: some View {
        let valueLabel = isNormalized
            ? String(localized: "personAnalytics.axis.share", defaultValue: "% of documents")
            : String(localized: "personAnalytics.axis.mentions", defaultValue: "Documents")
        return Chart {
            // The lines, at zero in a year when no document that could have named the person does, and broken where the
            // editors tagged no one (row L176), or too few documents for a share (row L206). The marks below are what
            // VoiceOver reads.
            ForEach(trajectoryLines) { entry in
                LineMark(
                    x: .value(String(localized: "personAnalytics.axis.year", defaultValue: "Year"), entry.point.period),
                    y: .value(valueLabel, entry.point.value),
                    series: .value(String(localized: "analytics.chart.line.stretch", defaultValue: "Stretch"), entry.stretch)
                )
                .foregroundStyle(by: .value(
                    String(localized: "personAnalytics.axis.person", defaultValue: "Person"), entry.name))
                .accessibilityHidden(true)
            }
            // A mark for each year, or decade, with documents that name the person.
            ForEach(trajectoryPoints) { point in
                PointMark(
                    x: .value(String(localized: "personAnalytics.axis.year", defaultValue: "Year"), point.year),
                    y: .value(valueLabel, point.value)
                )
                .foregroundStyle(by: .value(
                    String(localized: "personAnalytics.axis.person", defaultValue: "Person"), point.name))
                .symbol(by: .value(
                    String(localized: "personAnalytics.axis.person", defaultValue: "Person"), point.name))
            }
        }
        // Key the color scale explicitly by person name (the `.foregroundStyle(by:)`
        // series value) so each rendered line matches its chip color regardless of the
        // order people were added. Supplying only `range:` would map the palette
        // positionally onto Swift Charts' inferred (rollupId-sorted) domain, which
        // disagrees with the selection-order chip colors — mirror ChronologyView's
        // domain+range pairing instead.
        .chartForegroundStyleScale(
            domain: selectedPeople.map(\.canonicalName),
            range: selectedPeople.map { color(forRollupId: $0.rollupId) }
        )
        // The shapes a line's own marks took, in the same order, now that the marks are points beside the line.
        .chartSymbolScale(domain: selectedPeople.map(\.canonicalName),
                          range: selectedPeople.indices.map { Self.symbols[$0 % Self.symbols.count] })
        .chartXScale(domain: chartYears)
        .chartXAxis {
            AxisMarks { value in
                AxisGridLine()
                AxisValueLabel {
                    if let year = value.as(Int.self) {
                        Text(verbatim: String(year))
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks { value in
                AxisGridLine()
                AxisValueLabel {
                    if isNormalized, let share = value.as(Double.self) {
                        Text(verbatim: "\(AnalyticsChartTables.axisShare(share * 100))%")
                    } else if let count = value.as(Int.self) {
                        Text(count, format: .number)
                    }
                }
            }
        }
        .chartStops(trajectoryStops, byDecade: byDecade)
        // #268: THE chart the refusal cannot protect — the table interleaves every person's
        // rows and all its cells parse, so fed whole it would sonify one zig-zag crossing
        // every person. Split by Person (0); label = period (1); value = Plotted (4), which
        // matches raw-vs-normalized exactly.
        .axChartDescriptor(
            inspector: trajectoryInspectorTable(
                title: String(localized: "personAnalytics.comparison.heading",
                              defaultValue: "Mention Trajectories"),
                series: trajectoryExportSeries()),
            title: String(localized: "personAnalytics.comparison.heading",
                          defaultValue: "Mention Trajectories"),
            labelColumn: 1, valueColumn: 4, splitBySeriesColumn: 0)
        .frame(height: 300)
        .padding(.horizontal)
    }

    /// What VoiceOver reads along each person's line (row L188, #2401): for each decade the chart shows, the dated documents
    /// that name them, or their share. A decade where the line has no point is no stop. Without these the chart was one stop,
    /// which ran everyone's points together and read a share as "0.1".
    private var trajectoryStops: [[ChartStop]] {
        let points = Dictionary(grouping: trajectoryPoints, by: \.rollupId)
        return selectedPeople.map { person in
            ChartStop.stops(over: yearRange, byDecade: byDecade, series: person.canonicalName) { years in
                guard points[person.rollupId]?.contains(where: { years.contains($0.year) }) == true,
                      let value = PersonAnalyticsMath.together(documents: mentioningDocs[person.rollupId] ?? [:],
                                                               datedTotals: datedTotals, years: years, isShare: isNormalized)
                else { return nil }
                return isNormalized
                    ? String(format: String(localized: "analytics.chart.source.share.a11y %@", defaultValue: "%@ percent of documents"),
                             AnalyticsChartTables.formatShare(value * 100))
                    : CountCopy.documents(Int(value))
            }
        }
    }

    private var trajectoryCaption: some View {
        Text(String(localized: "personAnalytics.comparison.caption",
                    defaultValue: "Counts the dated documents in which each person is tagged. A document counts once, however often it names them. Undated documents cannot be placed on the year axis."))
            .font(.caption2)
            .foregroundStyle(.secondary)
            .padding(.horizontal)
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        // Only the global Trends/Network mode picker lives in the toolbar now; each chart's own
        // controls (display, by-decade, values) moved into its collapsible section (#207), so it's
        // clear which chart each control affects and the compact-width "Options" fold is gone.
        ToolbarItem(placement: .primaryAction) {
            Picker(
                String(localized: "personAnalytics.mode.picker", defaultValue: "Mode"),
                selection: $mode
            ) {
                ForEach(PersonAnalyticsMode.allCases, id: \.self) { m in
                    Text(m.pickerLabel).tag(m)
                }
            }
            .pickerStyle(.segmented)
            .help(String(localized: "personAnalytics.mode.help",
                         defaultValue: "Show charts of people over time, or a network of people named in the same documents."))
        }
        // Win 7: the shared feature-info affordance, matching Corpus and Cross-Reference Analytics.
        ToolbarItem(placement: .primaryAction) {
            FeatureInfoButton.personAnalytics
        }
        // Done button — iOS only; macOS windows use the close button. Matching Corpus
        // Analytics, Archival Analytics, Chronology and the word cloud, all of which have had one
        // since they shipped. Without it this sheet's only exit is the swipe-down, which is
        // undiscoverable and unavailable to a switch-control or VoiceOver reader. On an iPad this
        // view is a WINDOW's root, and `closeWindow` brings a main window forward before closing
        // it, where a bare `dismiss()` left the Home Screen (#1368).
        #if os(iOS)
        ToolbarItem(placement: .confirmationAction) {
            Button(String(localized: "personAnalytics.done", defaultValue: "Done")) {
                closeWindow()
            }
        }
        #endif
    }

    // MARK: - Actions

    private func seedDefaultYearRange() {
        guard !didSeedYearRange else { return }
        didSeedYearRange = true
        yearRangeEnd = corpusMaxYear
    }

    private func isSelected(_ person: ChosenPerson) -> Bool {
        selectedPeople.contains { $0.rollupId == person.rollupId }
    }

    /// Whether a row of the ranking is someone compared.
    private func isSelected(_ row: PersonMentionRanking) -> Bool { isSelected(ChosenPerson(row)) }

    private func toggleSelection(_ row: PersonMentionRanking) {
        let person = ChosenPerson(row)
        if isSelected(person) {
            removeFromComparison(person)
        } else {
            addToComparison(person)
        }
    }

    private func addToComparison(_ person: ChosenPerson) {
        guard !isSelected(person), selectedPeople.count < Self.maxComparisonPeople else { return }
        comparison.add(person)
        Task { await loadTrajectories() }
        Task { await loadRelationship() }
    }

    private func removeFromComparison(_ person: ChosenPerson) {
        comparison.remove(person)
        // No trajectory re-fetch needed on removal — the remaining series stay cached.
        Task { await loadRelationship() }
    }

    /// Person tap → open the person's mentions in Search (the established person
    /// deep-link, reused from the People browser's "Find all mentions" action).
    /// macOS opens the window directly, binding it to this analytics window's provenance.
    ///
    /// Search finds the person again as it runs, by their name and by their entry where this has one.
    private func openPersonMentions(_ person: ChosenPerson) {
        appState.openSearch(SearchParameters(personRollupId: person.rollupId, personLabel: person.canonicalName,
                                             personAnchor: person.entry), from: sceneID)
        #if os(macOS)
        appState.bindTool(.search, to: appState.provenance(of: .personAnalytics))
        openWindow.fronting(id: "frus.search")
        #else
        appState.openTab(.search, from: sceneID)
        #endif
        #if DEBUG
        print("[PersonAnalyticsView] Open mentions for rollup \(person.rollupId) (\(person.canonicalName))")
        #endif
    }

    @ViewBuilder
    private func findMentionsButton(_ row: PersonMentionRanking) -> some View {
        Button {
            openPersonMentions(ChosenPerson(row))
        } label: {
            Label(String(localized: "personAnalytics.row.findMentions", defaultValue: "Find all mentions"),
                  systemImage: "magnifyingglass")
        }
    }

    // MARK: - Data Loading

    private func loadRanking() async {
        guard let store = appState.personMentionStore else { return }
        isLoadingRanking = true
        let range = yearRange, generation = appState.personRollupGeneration
        do {
            let ranked = try await store.topPeopleByMentions(inYearRange: range, limit: Self.rankingLimit, volumeIds: scopeVolumeIds)
            // No one in these years and volumes, or no one yet? Asked only where the ranking is empty.
            let anyone = ranked.isEmpty ? try await store.topPeopleByMentions(inYearRange: 1...9_999, limit: 1) : ranked
            let volumes = await volumesOfNamesakes(among: ranked, in: store)
            ranking = ranked
            namesakesVolumes = volumes
            listsNoOne = anyone.isEmpty
            rankingUnread = nil
        } catch {
            ranking = []
            rankingUnread = FailureWords.peopleNotRead(error, "Ranking people by their mentions")
        }
        rankedGeneration = generation
        isLoadingRanking = false
    }

    /// The volume that most documents name each person by, for those of `people` who share a name: "1977–1980, vol. XI, pt. 1"
    /// for the Hamilton Fish who was a congressman, and "1873, pt. 1, vol. I" for the Secretary of State.
    private func volumesOfNamesakes(among people: [PersonMentionRanking], in store: PersonMentionStore) async -> [Int: String] {
        let shared = Dictionary(grouping: people, by: \.canonicalName).values.filter { $0.count > 1 }.joined().map(\.rollupId)
        guard !shared.isEmpty else { return [:] }
        let entries = await FailureWords.passingOver("Telling people of one name apart") { try await store.mainEntries(of: shared) } ?? [:]
        return entries.mapValues { entry in
            appState.manifestStore.entry(forVolumeId: entry.volumeId)
                .map { FRUSShortCitation($0).volume(in: .historyAtState, namesSeries: false) } ?? entry.volumeId
        }
    }

    /// What the lookup of a typed name goes by: the text, and the grouping whose numbers its people have, since a name left in
    /// the field is looked up again when the index groups its people afresh.
    private var personSearchKey: [String] { [searchText, String(appState.personRollupGeneration)] }

    /// Looks up the typed name once the reader pauses. Each letter cancels the lookup of the one before it, so a slow answer
    /// to an earlier letter never takes the place of a later one's, nor fills the list once the field is empty.
    private func runPersonSearch() async {
        let name = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            searchUnread = nil
            return searchResults = []
        }
        try? await Task.sleep(for: .milliseconds(150))
        guard !Task.isCancelled, let store = appState.personMentionStore else { return }
        let found: [PersonNameMatch], failure: String?
        do {
            found = try await store.peopleMatchingName(name).people
            failure = nil
        } catch {
            found = []
            failure = FailureWords.peopleNotRead(error, "Looking up a person’s name")
        }
        guard !Task.isCancelled else { return }
        searchResults = found
        searchUnread = failure
    }

    /// Reads what the trajectories draw (``PersonComparison/readDocuments(from:volumeIds:)``).
    private func loadTrajectories() async {
        guard let store = appState.personMentionStore else { return }
        await comparison.readDocuments(from: store, volumeIds: scopeVolumeIds)
    }

    /// Reads the documents that name both people, when EXACTLY two are compared (CA-8)
    /// (``PersonComparison/readSharedDocuments(from:volumeIds:)``).
    private func loadRelationship() async {
        await comparison.readSharedDocuments(from: appState.personMentionStore, volumeIds: scopeVolumeIds)
    }
}

// MARK: - PersonComparison

/// The people Person Analytics' *Mention Trajectories* compares, and the documents its charts and its saved files draw for
/// them (row L206).
///
/// ## The defect it ends
/// The view held each person by their number, and read their documents by it. The index gives everyone another number
/// whenever its people change, and #747 had the view read again each time that it did: by the numbers it had. So a chart of
/// Stalin became one of Grigory Sokolnikov's documents, under Stalin's name, on its screen, in its picture and in its file.
/// Removing one volume of 1932 from the whole library gives another number to 15,132 of its 18,029 people.
///
/// ## What holds now
/// - Everything is read for people who have been found again first, by Search's own rule (``ChosenPerson/foundAgain(using:)``).
/// - Each person's documents are kept with them and not by their number, so a new number takes them along. What a read finds
///   goes only to the people it was asked for.
///
/// It is the view's state, out of the view so that a test can ask whose documents the chart draws.
///
/// Version history:
///   1.0 — 2026-12-29 (row L206): out of `PersonAnalyticsView`, which had it as eight states of its own
///   1.1 — 2026-12-30 (row L210): `documentsUnread` and `sharedUnread`, where an index that can't be read was one that names
///         none of them
@Observable
@MainActor
final class PersonComparison {

    /// One person's rows in a saved table, and in what VoiceOver plays: their number, their name, and each period with both
    /// sides of its share.
    typealias Series = (rollupId: Int, name: String,
                        points: [(period: Int, documents: Int, datedTotal: Int?, plotted: Double?)])

    /// One person compared.
    private struct Line: Equatable {
        /// Who they are.
        var person: ChosenPerson
        /// The dated documents that name them, by year. None until they have been read.
        var documents: [Int: Int] = [:]
    }

    /// Everyone compared, in the order they were added.
    private var lines: [Line] = []

    /// The dated documents of each year in volumes whose editors tagged people.
    private(set) var datedTotals: [Int: Int] = [:]
    /// The dated documents that name both people, by year, while exactly two are compared (CA-8).
    private(set) var sharedDocuments: [Int: Int] = [:]
    /// Whether the documents that name each person are being read.
    private(set) var isReadingDocuments = false
    /// Whether the documents that name both people are being read.
    private(set) var isReadingShared = false
    /// What the trajectories say where the documents that name each person couldn't be read (row L210), or `nil`.
    private(set) var documentsUnread: String?
    /// The same, of the documents that name both.
    private(set) var sharedUnread: String?

    /// How many readings of their documents have started. Only the last to start writes what it finds, so that two people
    /// added quickly don't leave the chart with what the first reading found, for one of them (finding CA-5-2).
    @ObservationIgnored private(set) var readsStarted = 0
    /// The same, of the documents that name both.
    @ObservationIgnored private var sharedReadsStarted = 0

    /// Creates a comparison of no one.
    init() {}

    /// The people compared, in the order they were added.
    var people: [ChosenPerson] { lines.map(\.person) }

    /// The dated documents that name each of them (their number → year → count).
    var documents: [Int: [Int: Int]] {
        Dictionary(lines.map { ($0.person.rollupId, $0.documents) }, uniquingKeysWith: { first, _ in first })
    }

    /// The points the trajectories' chart draws (`PersonAnalyticsMath.points`).
    /// - Parameters:
    ///   - range: The years chosen above the charts.
    ///   - byDecade: Whether a point is a whole decade.
    ///   - isShare: Whether a point is a share of the dated documents.
    func points(range: ClosedRange<Int>, byDecade: Bool, isShare: Bool) -> [PersonTrajectoryPoint] {
        PersonAnalyticsMath.points(
            documents: documents, datedTotals: datedTotals,
            names: Dictionary(lines.map { ($0.person.rollupId, $0.person.canonicalName) }, uniquingKeysWith: { first, _ in first }),
            range: range, byDecade: byDecade, isShare: isShare)
    }

    /// The rows of the trajectories' saved table (`PersonAnalyticsMath.periods`).
    /// - Parameters: As ``points(range:byDecade:isShare:)``' own.
    func series(range: ClosedRange<Int>, byDecade: Bool, isShare: Bool) -> [Series] {
        lines.map { line in
            (rollupId: line.person.rollupId, name: line.person.canonicalName,
             points: PersonAnalyticsMath.periods(documents: line.documents, datedTotals: datedTotals, range: range,
                                                 byDecade: byDecade, isShare: isShare))
        }
    }

    // MARK: - Who is compared

    /// Adds someone, unless they are compared already. Their documents are read by the next
    /// ``readDocuments(from:volumeIds:)``.
    func add(_ person: ChosenPerson) {
        guard !lines.contains(where: { $0.person.rollupId == person.rollupId }) else { return }
        lines.append(Line(person: person))
    }

    /// Takes someone away. The others keep what was read for them.
    func remove(_ person: ChosenPerson) {
        lines.removeAll { $0.person.rollupId == person.rollupId }
    }

    /// Finds everyone again, as the index numbers its people now.
    ///
    /// Someone no volume names any more leaves the comparison, as they leave a search's filter. Two people who have been merged
    /// are one from here on, in the place of the first. Whoever the reader added or took away meanwhile stays as they left them.
    func findPeopleAgain(using store: PersonMentionStore?) async {
        let asked = people
        var found: [ChosenPerson?] = []
        for person in asked { found.append(await person.foundAgain(using: store)) }
        var kept: [Line] = []
        for var line in lines {
            if let index = asked.firstIndex(of: line.person) {
                guard let person = found[index] else { continue }
                line.person = person
            }
            if !kept.contains(where: { $0.person.rollupId == line.person.rollupId }) { kept.append(line) }
        }
        if kept != lines { lines = kept }
    }

    // MARK: - What is read for them

    /// Reads the dated documents that name each person, and those of each year that could name anyone.
    /// - Parameters:
    ///   - store: The index's people.
    ///   - volumeIds: The volumes to count in, or `nil` for them all.
    func readDocuments(from store: PersonMentionStore, volumeIds: [String]?) async {
        guard !lines.isEmpty else { return }
        readsStarted += 1
        let read = readsStarted
        isReadingDocuments = true
        await findPeopleAgain(using: store)
        let asked = people, numbers = asked.map(\.rollupId)
        async let named = store.mentioningDocumentTrajectories(rollupIds: numbers, volumeIds: volumeIds)
        async let totals = store.datedDocumentsInTaggedVolumesByYear(volumeIds: volumeIds)
        let documents: [Int: [Int: Int]], byYear: [Int: Int], failure: String?
        do {
            (documents, byYear) = try await (named, totals)
            failure = nil
        } catch {
            (documents, byYear) = ([:], [:])
            failure = FailureWords.peopleNotRead(error, "Reading the documents that name each person")
        }
        guard read == readsStarted else { return }
        documentsUnread = failure
        for index in lines.indices where asked.contains(lines[index].person) {
            lines[index].documents = documents[lines[index].person.rollupId] ?? [:]
        }
        datedTotals = byYear
        isReadingDocuments = false
    }

    /// Reads the dated documents that name both people, when exactly two are compared, and holds none otherwise.
    /// - Parameters: As ``readDocuments(from:volumeIds:)``' own.
    func readSharedDocuments(from store: PersonMentionStore?, volumeIds: [String]?) async {
        sharedReadsStarted += 1
        let read = sharedReadsStarted
        guard let store, lines.count == 2 else {
            sharedDocuments = [:]
            sharedUnread = nil
            isReadingShared = false
            return
        }
        isReadingShared = true
        await findPeopleAgain(using: store)
        let pair = people
        var byYear: [Int: Int] = [:], failure: String?
        if pair.count == 2 {
            do {
                byYear = try await store.coMentionTimeline(rollupA: pair[0].rollupId, rollupB: pair[1].rollupId,
                                                           volumeIds: volumeIds)
            } catch {
                failure = FailureWords.peopleNotRead(error, "Reading the documents that name two people")
            }
        }
        guard read == sharedReadsStarted else { return }
        sharedDocuments = byYear
        sharedUnread = failure
        isReadingShared = false
    }
}
