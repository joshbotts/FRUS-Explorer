// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import Charts

// MARK: - Row models

/// What a Cross-Reference Analytics row calls the document it names (#1372).
///
/// **Membership decides the form, not the header.** An indexed document is named the way every
/// other list names it — `DocumentDisplayTitle`, its printed head first. Only a document the
/// reader has *not* downloaded gets the manifest form, "Document 245 — <volume title>", which is
/// the one case both manuals describe. The rule this replaces keyed on an empty header instead,
/// so an indexed editorial note — stored with an empty header until index v55 — was named as if
/// its volume were missing, beside a row from the same volume that showed its head.
///
/// The row stores the result once, so the list, both CSVs and the header `openDocument` titles the
/// reader with are the same string, and the chart axis and its VoiceOver label start from it (they
/// append the document id only when two rows would otherwise read alike).
///
/// Version history:
///   1.0 — #1372: extracted from the view's `targetLabel`, keyed on membership
///   1.1 — #1491 (#1492's hardening): the not-downloaded form names a document number only where
///          the id spells one, and shows any other id whole rather than as "Document 710a-1"
///   1.2 — 2026-12-23 (row L176, the owner's answer 838): `place(volumeId:documentId:facts:entry:)`, the line under it
enum CrossReferenceTargetLabel {

    /// The label for one target.
    ///
    /// - Parameters:
    ///   - facts: What the index holds for this document, or `nil` when it is not indexed.
    ///   - documentId: The document's id (`d245`), whose number the manifest form prints.
    ///   - volumeTitle: The volume's title as a screen shows it, for the manifest form.
    /// - Returns: A non-empty label.
    static func text(facts: CrossReferenceStore.DocumentTitleFacts?,
                     documentId: String, volumeTitle: String) -> String {
        if let facts { return DocumentDisplayTitle.text(facts, documentId: documentId) }
        // A number only where the id spells one (`CitableDocumentNumber.fromDocumentId`, the
        // exports' rule; the #1492 hardening, carried by #1491): `d710a-1`, `eta_d1` and `appA`
        // name no printed number, and are shown as the ids they are.
        guard let number = CitableDocumentNumber.fromDocumentId(documentId) else {
            return "\(documentId) — \(volumeTitle)"
        }
        let prefix = String(localized: "crossRefAnalytics.row.documentPrefix", defaultValue: "Document")
        return "\(prefix) \(number) — \(volumeTitle)"
    }

    /// Where a row's document is, under its title: "FRUS, 1943, vol. I · Document 684", as the reader names a volume and a
    /// citation numbers a document (the owner's answer 838). Until row L176 the line was the two ids, "frus1943v01 · d684".
    ///
    /// - Parameters:
    ///   - volumeId: The document's volume.
    ///   - documentId: The document's id.
    ///   - facts: What the index holds for it, its printed number among them, or `nil` when it is not indexed.
    ///   - entry: The catalogue's entry for the volume, or `nil` where it lists none.
    /// - Returns: The line.
    static func place(volumeId: String, documentId: String, facts: CrossReferenceStore.DocumentTitleFacts?,
                      entry: VolumeManifestEntry?) -> String {
        let document = CitableDocumentNumber.rowLabel(printed: facts?.documentNumber, documentId: documentId)
        return "\(ReaderCopy.volumeName(volumeId, entry: entry)) · \(document)"
    }

    /// A row's label and membership, looked up in one batch of title facts — the whole of what
    /// the ranking and the landmarks each ask of the store, so neither view site spells the key,
    /// the membership test or the label rule itself.
    ///
    /// - Parameters:
    ///   - volumeId: The target's volume.
    ///   - documentId: The target's document.
    ///   - facts: `CrossReferenceStore.documentTitleFacts(for:)`'s result, keyed `volume/document`;
    ///     a key is present exactly when the document is indexed.
    ///   - volumeTitle: The volume's title as a screen shows it, for the not-downloaded form.
    /// - Returns: The label, and whether the document is indexed locally.
    static func resolve(volumeId: String, documentId: String,
                        in facts: [String: CrossReferenceStore.DocumentTitleFacts],
                        volumeTitle: String) -> (label: String, isIndexed: Bool) {
        let found = facts["\(volumeId)/\(documentId)"]
        return (text(facts: found, documentId: documentId, volumeTitle: volumeTitle), found != nil)
    }
}

/// One most-referenced document row: its node, inbound citation count, and label.
///
/// Version history:
///   1.0 — CA-6 (analytics CA-track): initial implementation
///   1.1 — #1372: carries its `CrossReferenceTargetLabel` rather than a raw header
///   1.2 — #1473: internal, not private, so `CrossReferenceRankingChart` — and the test that draws
///          it — can take a ranking
///   1.3 — 2026-12-23 (row L176): ``place``
struct InDegreeRow: Identifiable, Equatable {
    let volumeId: String
    let documentId: String
    let inDegree: Int
    /// What the row, the chart axis, the CSV and the opened reader call this document.
    let label: String
    /// Its volume and its number, under the label in the list (`CrossReferenceTargetLabel.place(volumeId:documentId:facts:entry:)`).
    let place: String
    /// Whether the target is indexed locally (present in `document_cache`), independent of whether
    /// it has a `<head>` (#278).
    let isIndexed: Bool

    var id: String { "\(volumeId)/\(documentId)" }
}

/// One PageRank landmark row: its node, score, and label.
///
/// Version history:
///   1.0 — CA-6 (analytics CA-track): initial implementation
///   1.1 — #1372: carries its `CrossReferenceTargetLabel` rather than a raw header
///   1.2 — 2026-12-23 (row L176): ``place``
private struct LandmarkRow: Identifiable, Equatable {
    let volumeId: String
    let documentId: String
    let score: Double
    /// What the row, the CSV and the opened reader call this document.
    let label: String
    /// Its volume and its number, under the label (`CrossReferenceTargetLabel.place(volumeId:documentId:facts:entry:)`).
    let place: String
    /// Whether the target is indexed locally (present in `document_cache`), independent of whether
    /// it has a `<head>` (#278).
    let isIndexed: Bool

    var id: String { "\(volumeId)/\(documentId)" }
}

/// One cell of the volume heat matrix: source volume, target volume, ref count.
///
/// Version history:
///   1.0 — CA-6 (analytics CA-track): initial implementation
private struct HeatCell: Identifiable, Equatable {
    let sourceVolumeId: String
    let targetVolumeId: String
    let count: Int

    var id: String { "\(sourceVolumeId)->\(targetVolumeId)" }
}

// MARK: - CrossReferenceAnalyticsView

/// Corpus cross-reference analytics (CA-6): the citation network as a statistical object,
/// over the local SQLite index.
///
/// ## What it shows
/// - **Most-referenced documents** — the top-N documents by the references they receive
///   (in-degree), as a ranked bar chart or table, each tappable to open the document.
/// - **References per document** — a histogram of in-degree (with an optional second series of
///   the references documents make), showing the network's skew: a few heavily-cited documents
///   and a long tail.
/// - **Volume heat matrix** — the top-N most-connected volumes as an N×N grid whose cells
///   are shaded by cross-volume reference count.
/// - **Landmark documents (PageRank)** — the top-N documents by an offline PageRank
///   *influence* score, each tappable.
///
/// ## Same-volume attribution
/// The `cross_references` table stores a NULL `target_volume_id` for a **same-volume** reference
/// (a bare `#…` TEI fragment, including the page references resolved at index time). The three
/// document-level sections (most-referenced, degree distribution, PageRank) attribute those to
/// the source's own volume via `COALESCE(target_volume_id, source_volume_id)`, so within-volume
/// citations count. The **volume heat matrix** is inherently cross-volume — it plots connections
/// *between* volumes — so it continues to exclude same-volume edges.
///
/// ## What no document figure counts
/// A reference to a page the index could not place, to a chapter or to a whole volume names no one
/// document, so the three leave it out, 27,053 of the series' 193,162, and the caption at the top
/// says how many (row L176). The matrix counts it.
///
/// ## Scope & era slicing (#189-B)
/// A year-range bar and a subseries/volume scope picker restrict the analysis so
/// project-specific citation structure emerges from behind the corpus-wide totals. The four
/// document-level figures are **source-anchored**: they count citations *made by* documents in
/// the selected era/scope (a heavily-cited foundational document outside the slice still ranks).
/// The volume heat matrix keeps its both-endpoints volume filter. The default full-corpus span +
/// no scope analyzes the whole graph, exactly as before.
///
/// ## No-index degradation
/// When `appState.crossReferenceStore` is `nil`, it says that the app is starting, or that its
/// search index would not open, as `AnalyticsView` does of a `nil` `analyticsService` and
/// `PersonAnalyticsView` of a `nil` `personMentionStore`.
///
/// ## Platform placement
/// - **macOS**: standalone `frus.crossRefAnalytics` Window.
/// - **iOS**: sheet presented from the Browse "Analysis Tools" menu.
///
/// Version history:
///   1.0 — CA-6 (analytics CA-track): initial implementation
///   1.1 — Session 3 / #236: administration preset menu beneath the year-range bar
///          (one tap sets the document-year range to a president's term, bounded
///          and clamped to the corpus span)
///   1.2 — Session 7 / #240B: broken-reference disclosure — `excludedBrokenCount`
///          fetched per scope and appended to the resolved caption when non-zero
///   1.3 — #275 follow-up: (a) the most-referenced-documents bar chart keys each bar on the
///          document's unique id, not its title — distinct documents sharing a generic FRUS
///          title (e.g. "Department of State Minutes") were being summed into one oversized
///          bar by Swift Charts' categorical aggregation; (b) reloads on
///          `readOnlyStoresGeneration` so a dashboard on screen when a reindex finishes
///          refreshes against the reopened store instead of showing stale-connection emptiness
///   1.4 — #1372: rows are labelled by membership (`CrossReferenceTargetLabel`), so an indexed
///          editorial note is no longer named as if its volume were missing, and both CSVs write
///          the label the screen shows
///   1.5 — #1379: the heat matrix lays out in the page — its scroll view scrolls sideways only,
///          with no 480 pt cap, and the row labels stand outside it — and a row label is its topic,
///          cut at the tail over up to two lines, beside a tag that is never cut, in a column the
///          window sizes from 150 pt up to the figure's 320 pt
///   1.6 — #1472, #1473, XREF fold-in: the Most-Referenced chart is `CrossReferenceRankingChart`,
///          its labels at most `RankingChartAxis.labelWidth` wide on two lines, so its bars keep
///          their room at the Mac's 720–820 pt, and its exported figure gives it its own height; a
///          matrix row label is `HeatMatrixRowLabel`, its tag below its topic where beside it would
///          leave the topic too little room; the column input is `HeatMatrixColumnAxis.column`
///   1.7 — #1761: the excluded-references caption says one reference in the singular and groups a
///          larger count, as the export's caveat does
///   1.8 — #1797: a bar of the Most-Referenced chart, or its title, opens the document as its row
///          in the list does; the exported figure's chart takes no action
///   1.9 — 2026-12-05 (row Copy-1b): the exports' statement, the heat matrix's caveats and the
///          landmarks' score caveat are the kit's (`CrossReferenceAnalyticsExport`), over what this
///          screen holds
/// What keys a Cross-Reference Analytics window (UI review F-11, CW-9e).
///   1.10 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   1.11 — L173 (the owner's answer 799): with no index it says that the app is starting or that the index would not
///          open, and no longer asks for a volume to be indexed
///   1.12 — 2026-12-23 (row L176, the owner's answer 838): says how many references name no one document, and that a
///          chart is empty for the years and the scope chosen; a chart whose read failed says so; an export names the
///          years only once they are narrowed; and references are "received" and "made", never a degree. A window that
///          comes back while the app starts loads as soon as there is a store
///   1.13 — 2026-12-29 (row L188, #2383): the axis of References per Document leaves out a label that has no room, where
///          an iPhone cut every one after 9 to "…"; and a section's message stands in the middle of the Mac's window
///   1.14 — 2026-12-30 (row L210): the names of a chart's documents are read with it, so that a chart whose names can't be
///          read says that it wasn't, where it named each document as one that isn't on this device
///
/// ## An empty marker, deliberately — and the assessment that chose it
/// This surface takes no parameters, so a window value carries no information and every value is
/// equal: `openWindow(value:)` therefore always focuses the one window, which is the correct
/// semantics for a parameterless surface.
///
/// The owner asked whether integrating with the cross-reference **graph** should change that
/// shape. Assessed, it should not — and the reason is worth keeping, because it is the argument
/// against widening this type on a hunch later. Every focus an integration would introduce fails
/// for its own reason: a **document** focus is already owned by `GraphWindowRequest`; a **matrix
/// cell** has no tap target and the two surfaces reach volume-to-volume counts by two different
/// queries; and a **volume scope** has no producer at all — both call sites construct this view
/// with no arguments, so a scope-carrying request would ship with exactly one reachable value,
/// which is an empty marker with extra fields.
///
/// Widening later is safe and non-breaking: optional fields decode cleanly from restoration
/// payloads written before the widening (the `GraphWindowRequest` pattern). So the integration is
/// logged as its own feature rather than pre-empted here — see
/// `Planning/Cross-Platform-UI-Adversarial-Review/crossref-integration.md`.
///
/// Version history:
///   1.0 — CW-9e
struct CrossReferenceAnalyticsRequest: Codable, Hashable, Sendable {
    /// Creates the request. It carries nothing, by design.
    init() {}
}

struct CrossReferenceAnalyticsView: View {

    /// Invoked after a row tap posts its navigation hand-off. **The sheet passes `dismiss`; the
    /// window passes `nil`.**
    ///
    /// Without this the window would close on the first landmark tap: `dismiss()` closes a
    /// `WindowGroup` scene, and the sheet needs it because `BrowserView` both presents the sheet
    /// and consumes the hand-off (#750 / audit H-5). Same shape as
    /// `RelatedDocumentsView.onNavigate`, for the same reason.
    var onNavigate: (() -> Void)? = nil

    @Environment(AppState.self) private var appState
    /// The toolbar Done's close: the sheet's dismissal, or — at the root of the iPad window — the
    /// window's close, which brings a main window forward first (#1368). Unused on macOS, where this
    /// view is its own window. (Row hand-offs do not read it: they call `onNavigate`, above.)
    @AuxWindowClose private var closeWindow
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    /// #338 step 4: the scene this view renders in on iOS (the Browse-tab sheet), so its document /
    /// volume open hand-offs address the presenting window. Injected at the sheet site; nil on macOS.
    @Environment(\.sceneID) private var sceneID
    #if os(macOS)
    /// Mint tail for `AppState.openDocument` — when no document host is live, a document
    /// tap lands in a fresh standalone document window instead of being dropped.
    @Environment(\.openWindow) private var openWindow
    #endif

    /// The four charts, each of which reads the index for itself.
    private enum ReferenceChart: Hashable {
        case ranking, distribution, matrix, landmarks
    }

    // MARK: - Tunables

    /// Top-N size for the in-degree ranking.
    private static let rankingLimit = 15
    /// Top-N size for the PageRank landmark list.
    private static let landmarkLimit = 15
    /// N for the N×N volume heat matrix (readable bound; disclosed in-UI).
    private static let matrixVolumeLimit = 15

    // MARK: - State

    @State private var ranking: [InDegreeRow] = []
    @State private var distribution: [DegreeBucket] = []
    @State private var outDistribution: [DegreeBucket] = []
    @State private var matrixVolumes: [String] = []
    @State private var matrixCells: [HeatCell] = []
    @State private var matrixMaxCount: Int = 0
    @State private var landmarks: [LandmarkRow] = []
    /// Count of unresolvable references excluded from the current scope (#240B); drives the footnote.
    @State private var excludedBrokenCount: Int = 0
    /// Count of the scope's references that name no one document, which the document charts leave out (row L176).
    @State private var unmatchedCount: Int = 0
    /// The charts whose reads threw when they were last loaded: each says so in its place, where it had said that there
    /// were no references (row L176).
    @State private var failedCharts: Set<ReferenceChart> = []

    @State private var viewMode: AnalyticsViewMode = .chart
    @State private var showOutDegree = false
    @State private var isLoading = false
    @State private var didLoad = false

    /// Per-chart expansion (#209), persisted so a user's focus choice sticks. Distinct keys so the
    /// analytics dashboards don't share collapse state.
    @AppStorage("frus.crossRefAnalytics.rankingExpanded") private var rankingExpanded = true
    @AppStorage("frus.crossRefAnalytics.distributionExpanded") private var distributionExpanded = true
    @AppStorage("frus.crossRefAnalytics.matrixExpanded") private var matrixExpanded = true
    @AppStorage("frus.crossRefAnalytics.landmarkExpanded") private var landmarkExpanded = true

    /// Year-range filter (#189-B). Seeded to the corpus span on first appear; when the user
    /// narrows it, every CA-6 query is restricted to citations whose SOURCE document is dated in
    /// range (source-anchored). A whole-corpus span emits no date SQL (unfiltered = unchanged).
    @State private var yearRangeStart: Int = 1861
    @State private var yearRangeEnd: Int = Calendar.current.component(.year, from: Date())
    @State private var didSeedYearRange = false
    /// Volume scope (#189-B). `nil` = whole corpus. Source-anchored for the four document-level
    /// figures; both-endpoints for the volume heat matrix (its shipped contract).
    @State private var scopeVolumeIds: [String]? = nil
    @State private var scopeLabel: String? = nil

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Group {
                if appState.crossReferenceStore == nil {
                    BootPlaceholderView().givesWayToIndexFailure(in: appState)
                } else {
                    VStack(spacing: 0) {
                        scopeBar
                        Divider()
                        yearRangeBar
                        Divider()
                        content
                    }
                }
            }
            // iOS omits the nav title so the full nav-bar width goes to the trailing controls
            // (#219), unifying the "no-title" pattern across the analytics family. The accessible
            // screen name is preserved via `.accessibilityLabel`; macOS keeps the title for its
            // window title bar.
            //
            // **The original reason given here — "this is the worst-crowding view (longest title,
            // no compact fold)" — was false within the hour.** #209 moved this view's chart/table
            // picker and out-degree toggle into their own collapsible sections thirty minutes
            // after that sentence was committed, leaving a bar with a single glyph in it. The
            // surface is now the LEAST crowded in the family, and the one that genuinely truncates
            // is Archival Analytics' four-segment mode picker (fixed in #908).
            //
            // The claim outlived its own refutation because nothing re-reads a comment after the
            // code beneath it changes — and the UI review then quoted it back as evidence for
            // finding P-8, which is how a stale comment becomes a work item. The no-title choice
            // stands on the family-consistency reason above; the crowding reason is retired.
            #if os(macOS)
            .navigationTitle(
                String(localized: "crossRefAnalytics.title", defaultValue: "Cross-Reference Analytics")
            )
            #else
            .accessibilityElement(children: .contain)
            .accessibilityLabel(String(localized: "crossRefAnalytics.title", defaultValue: "Cross-Reference Analytics"))
            #endif
            // The chart/table picker and out-degree toggle moved into their own collapsible sections
            // (#209). Win 7 restores a single toolbar affordance: the shared feature-info button,
            // matching Corpus and Person Analytics.
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    FeatureInfoButton.crossReferenceAnalytics
                }
                // Done button — iOS only; macOS windows use the close button. Matching Corpus
                // Analytics, Archival Analytics, Chronology and the word cloud, all of which have
                // had one since they shipped. Without it this sheet's only exit is the swipe-down,
                // which is undiscoverable and unavailable to a switch-control or VoiceOver reader.
                // On an iPad this view is a WINDOW's root, and `closeWindow` brings a main window
                // forward before closing it, where a bare `dismiss()` left the Home Screen (#1368).
                #if os(iOS)
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "crossRefAnalytics.done", defaultValue: "Done")) {
                        closeWindow()
                    }
                }
                #endif
            }
        }
        // D3: anchored on the outermost view (not the inner `Group`, which would apply the
        // presentation per child — see the Group-modifier gotcha).
        .sheet(item: $exportShareItem) { item in
            AnalyticsExportShareSheet(item: item)
        }
        // UI review P-2: the matrix's numbers, readable without leaving the app. Same modifier
        // placement and the same Group gotcha as the share sheet above.
        .sheet(item: $inspectorData) { ChartDataInspectorView(data: $0) }
        .alert(String(localized: "analytics.export.error.title", defaultValue: "Export Failed"),
               isPresented: Binding(get: { exportError != nil }, set: { if !$0 { exportError = nil } })) {
            Button(String(localized: "common.ok", defaultValue: "OK"), role: .cancel) { exportError = nil }
        } message: {
            Text(exportError ?? "")
        }
        #if os(macOS)
        .frame(minWidth: 720, minHeight: 600)
        #endif
        // Keyed on there being a store, as the People list is. A window that comes back while the app starts has none to
        // read yet, and said that there were no references until the launch's work was over (row L176).
        .task(id: appState.crossReferenceStore == nil) {
            seedDefaultYearRange()
            guard !didLoad, appState.crossReferenceStore != nil else { return }
            didLoad = true
            await loadAll()
        }
        .onChange(of: yearRange) { _, _ in
            Task { await loadAll() }
        }
        // Reload against the freshly reopened store after a reindex settles (#275): the boot-time
        // read-only connection this view read through can be left stale by the rebuild, so a
        // dashboard already on screen would otherwise keep showing "No Data" until relaunch.
        .onChange(of: appState.readOnlyStoresGeneration) { _, _ in
            Task { await loadAll() }
        }
    }

    // MARK: - Filters (#189-B)

    /// Most recent corpus year — the year-range upper bound and reset target (mirrors
    /// `AnalyticsView`/`PersonAnalyticsView`).
    private var corpusMaxYear: Int {
        Calendar(identifier: .gregorian).component(.year, from: appState.manifestStore.corpusDateRange.upperBound)
    }

    /// The active year range, normalised so start ≤ end.
    private var yearRange: ClosedRange<Int> {
        let lo = min(yearRangeStart, yearRangeEnd)
        let hi = max(yearRangeStart, yearRangeEnd)
        return lo...hi
    }

    /// `true` once the user has narrowed the range away from the full-corpus default.
    private var yearRangeIsCustom: Bool {
        yearRangeStart != 1861 || yearRangeEnd != corpusMaxYear
    }

    /// The year range to pass to the store, or `nil` when the range is the full-corpus default
    /// (so the store emits no date SQL and whole-corpus output is byte-for-byte unchanged).
    private var effectiveYearRange: ClosedRange<Int>? {
        yearRangeIsCustom ? yearRange : nil
    }

    private var isCompactWidth: Bool { horizontalSizeClass == .compact }

    /// Seeds `yearRangeEnd` to the corpus span once, on first appearance.
    private func seedDefaultYearRange() {
        guard !didSeedYearRange else { return }
        didSeedYearRange = true
        yearRangeEnd = corpusMaxYear
    }

    /// Re-runs every CA-6 query after the scope changes.
    private func reloadForFilterChange() {
        Task { await loadAll() }
    }

    private var scopeBar: some View {
        AnalyticsScopeBar(
            indexedVolumeIds: appState.indexedVolumeIds,
            wholeScope: .indexed,
            volumeTitle: volumeTitle,
            scopeVolumeIds: $scopeVolumeIds,
            scopeLabel: $scopeLabel,
            onChange: reloadForFilterChange,
            // The scope bar's Topic-index door leaves this surface entirely, so the sheet must go
            // the same way a row tap makes it go (#1274). Nil in the window, as ever.
            onNavigateAway: onNavigate
        )
    }

    private var yearRangeBar: some View {
        VStack(spacing: 2) {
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
            // Administration presets (#236): one tap sets the document-year range to a
            // president's term — this view's year filter is the document's coverage year.
            let administrations = appState.administrationProfilesStore.index?.administrations ?? []
            if !administrations.isEmpty {
                HStack {
                    AdministrationPresetMenu(
                        administrations: administrations,
                        corpusMaxYear: corpusMaxYear,
                        yearStart: $yearRangeStart,
                        yearEnd: $yearRangeEnd
                    )
                    Spacer()
                }
                .padding(.horizontal)
            }
        }
    }

    // MARK: - Content

    @ViewBuilder
    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                resolvedCaption
                Divider()
                // Each chart is a collapsible section hosting its OWN controls (#209): the
                // chart/table picker lives with Most-Referenced, the out-degree overlay with the
                // degree distribution — so it's clear which chart a control affects.
                AnalyticsCollapsibleSection(
                    title: String(localized: "crossRefAnalytics.ranking.heading",
                                  defaultValue: "Most-Referenced Documents"),
                    isExpanded: $rankingExpanded,
                    controls: { rankingControls },
                    content: { rankingSection }
                )
                Divider()
                AnalyticsCollapsibleSection(
                    title: String(localized: "crossRefAnalytics.distribution.heading",
                                  defaultValue: "References per Document"),
                    isExpanded: $distributionExpanded,
                    controls: { distributionControls },
                    content: { distributionSection }
                )
                Divider()
                // D3: these two switch from the EmptyView convenience init to the `controls:`
                // variant so each can host its own export button (never in the collapsible header,
                // which is itself a Button).
                AnalyticsCollapsibleSection(
                    title: String(localized: "crossRefAnalytics.matrix.heading",
                                  defaultValue: "Volume Citation Heat Matrix"),
                    isExpanded: $matrixExpanded,
                    controls: {
                        HStack {
                            Spacer()
                            // UI review P-2. On screen a cell carries its count as fill opacity
                            // and nothing else — the export's own doc comment has said so since it
                            // was written — so on a phone the grid is a texture, 707pt wide on a
                            // ~393pt screen, and the ONLY route to a number was to write a CSV and
                            // leave the app. This is that route, in the app, on every width.
                            // `ChartDataInspectorView` already renders a table as a plain list at
                            // compact width; it had simply never been handed this table.
                            Button {
                                inspectorData = matrixTable
                            } label: {
                                Label(Self.matrixTableName, systemImage: "tablecells")
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                            .disabled(matrixCells.isEmpty)
                            .controlHelp(
                                Self.matrixTableName,
                                detail: String(localized: "crossRefAnalytics.matrix.table.help",
                                               defaultValue: "Lists every citing–cited volume pair with its reference count, ranked"),
                                systemImage: "tablecells")
                            AnalyticsSectionExportControl(isEnabled: !matrixCells.isEmpty,
                                                          exportCSV: exportMatrixCSV,
                                                          exportFigure: exportMatrixFigure)
                        }
                        .padding(.horizontal)
                    },
                    content: { matrixSection }
                )
                Divider()
                AnalyticsCollapsibleSection(
                    title: String(localized: "crossRefAnalytics.landmarks.heading",
                                  defaultValue: "Landmark Documents (Influence)"),
                    isExpanded: $landmarkExpanded,
                    controls: {
                        HStack {
                            Spacer()
                            AnalyticsSectionExportControl(isEnabled: !landmarks.isEmpty,
                                                          exportCSV: exportLandmarkCSV)
                        }
                        .padding(.horizontal)
                    },
                    content: { landmarkSection }
                )
            }
            .padding(.vertical, 8)
        }
    }

    /// Chart/table display toggle for the Most-Referenced ranking — moved out of the shared
    /// toolbar into this chart's section (#209). Disabled when there's nothing ranked.
    @ViewBuilder
    private var rankingControls: some View {
        HStack {
            AnalyticsViewModePicker(viewMode: $viewMode, isDisabled: ranking.isEmpty)
            Spacer()
            // D3: per-section export — this view shows four artifacts, so a view-level control would
            // be ambiguous about which one it acts on (owner decision H).
            AnalyticsSectionExportControl(isEnabled: !ranking.isEmpty,
                                          exportCSV: exportRankingCSV,
                                          exportFigure: exportRankingFigure)
        }
        .padding(.horizontal)
    }

    // MARK: - Research-grade export (D3)

    /// The written export awaiting an iOS share sheet; always `nil` on macOS.
    /// The table the reader asked to see (UI review P-2), or `nil`.
    @State private var inspectorData: ChartInspectorData?
    @State private var exportShareItem: AnalyticsExportFile?
    /// A human-readable export failure, surfaced in an alert.
    @State private var exportError: String?

    /// The methods statement for a Cross-Reference Analytics export: the kit's
    /// (`CrossReferenceAnalyticsExport.provenance`, row Copy-1b), over what this screen holds.
    ///
    /// Always discloses the unresolvable-reference exclusion — on screen that caption appears only
    /// when the count is non-zero, but "none were excluded" is itself a fact a reader needs.
    /// Its years are those the counts were read with: none until the reader narrows the range (row L176).
    ///
    /// - Parameters:
    ///   - figureTitle: The chart's title.
    ///   - axisLabel: What the chart is ranked/grouped by.
    ///   - population: What the chart counts; a chart of documents by default.
    ///   - extra: Any further chart-specific caveats.
    /// - Returns: The provenance to stamp on the export.
    private func crossRefProvenance(figureTitle: String,
                                    axisLabel: String,
                                    counting population: CrossReferenceAnalyticsExport.Population? = nil,
                                    extra: [String] = [],
                                    figure: CrossReferenceAnalyticsExport.Figure? = nil) -> AnalyticsProvenance {
        CrossReferenceAnalyticsExport.provenance(
            figureTitle: figureTitle, axisLabel: axisLabel, counting: population ?? .documents(unmatched: unmatchedCount),
            excludedCount: excludedBrokenCount, scopeLabel: scopeLabel, indexedVolumes: appState.indexedVolumes,
            yearRange: effectiveYearRange, extra: extra, figure: figure)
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

    /// Exports the most-referenced-documents ranking.
    /// The ranking's tabular form — one build shared by CSV export and the Audio Graph (#268).
    private var rankingInspectorTable: ChartInspectorData {
        AnalyticsChartTables.crossRefRankingTable(
            title: String(localized: "crossRefAnalytics.ranking.heading",
                          defaultValue: "Most-Referenced Documents"),
            rows: ranking.map { (volumeId: $0.volumeId, documentId: $0.documentId,
                                 label: $0.label, inDegree: $0.inDegree) })
    }

    private func exportRankingCSV() {
        let title = String(localized: "crossRefAnalytics.ranking.heading", defaultValue: "Most-Referenced Documents")
        let table = rankingInspectorTable
        deliver(table, crossRefProvenance(
            figureTitle: title,
            axisLabel: String(localized: "crossRefAnalytics.export.axis.inDegree",
                              defaultValue: "Ranked by references received")))
    }

    /// Renders one Cross-Reference chart as a publication figure and shares (iOS) or saves (macOS).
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

    /// Exports the most-referenced ranking as a figure.
    private func exportRankingFigure(_ format: AnalyticsFigureFormat) {
        let title = String(localized: "crossRefAnalytics.ranking.heading", defaultValue: "Most-Referenced Documents")
        deliverFigure(format,
                      provenance: crossRefProvenance(
                        figureTitle: title,
                        axisLabel: String(localized: "crossRefAnalytics.export.axis.inDegree",
                                          defaultValue: "Ranked by references received"),
                        figure: .ranking),
                      chartHeight: max(240, RankingChartAxis.chartHeight(rows: ranking.count))) {
            rankingChart
        }
    }

    /// Exports References per Document as a figure.
    private func exportDistributionFigure(_ format: AnalyticsFigureFormat) {
        let title = String(localized: "crossRefAnalytics.distribution.heading", defaultValue: "References per Document")
        deliverFigure(format,
                      provenance: crossRefProvenance(
                        figureTitle: title,
                        axisLabel: String(localized: "crossRefAnalytics.export.axis.degree",
                                          defaultValue: "Grouped by references received"),
                        figure: .distribution(showsOutbound: showOutDegree)),
                      chartHeight: 380) {
            distributionChart
        }
    }

    /// Exports References per Document, including the references made when shown.
    /// The distribution's tabular form — shared by CSV export and the Audio Graph (#268).
    /// The outbound column exists only while the overlay is shown, mirroring the chart.
    private var distributionInspectorTable: ChartInspectorData {
        let outByLabel = Dictionary(outDistribution.map { ($0.label, $0.documentCount) },
                                    uniquingKeysWith: { first, _ in first })
        return AnalyticsChartTables.crossRefDistributionTable(
            title: String(localized: "crossRefAnalytics.distribution.heading",
                          defaultValue: "References per Document"),
            rows: distribution.map { (bucket: $0.label,
                                      inDegreeDocuments: $0.documentCount,
                                      outDegreeDocuments: showOutDegree ? outByLabel[$0.label] : nil) })
    }

    private func exportDistributionCSV() {
        let title = String(localized: "crossRefAnalytics.distribution.heading", defaultValue: "References per Document")
        let table = distributionInspectorTable
        deliver(table, crossRefProvenance(
            figureTitle: title,
            axisLabel: String(localized: "crossRefAnalytics.export.axis.degree",
                              defaultValue: "Grouped by references received")))
    }

    /// The inspector button's name, shared by its `Label` and its `controlHelp`.
    static var matrixTableName: String {
        String(localized: "crossRefAnalytics.matrix.table", defaultValue: "View as table")
    }

    /// The matrix as a ranked source→target edge list.
    ///
    /// **Extracted so the screen and the CSV cannot diverge** (UI review P-2). It was inline in
    /// `exportMatrixCSV`, which meant the only way to read a cell's number was to write a file and
    /// leave the app; the same table now also backs the on-screen inspector. `matrixCells` arrives
    /// already ordered — `CrossReferenceStore.volumeLevelConnections` ends `ORDER BY ref_count
    /// DESC` and only emits pairs that exist — so the ranking is the store's, not a second sort
    /// that could disagree with it.
    private var matrixTable: ChartInspectorData {
        let title = String(localized: "crossRefAnalytics.matrix.heading",
                           defaultValue: "Volume Citation Heat Matrix")
        let rows = matrixCells.map { cell in
            (sourceId: cell.sourceVolumeId, sourceTitle: volumeTitle(cell.sourceVolumeId),
             targetId: cell.targetVolumeId, targetTitle: volumeTitle(cell.targetVolumeId),
             count: cell.count)
        }
        return AnalyticsChartTables.crossRefMatrixTable(title: title, rows: rows)
    }

    /// Exports the volume heat matrix as an edge list — on screen a cell's value is encoded only as
    /// opacity, so these counts are otherwise unreadable without the inspector.
    private func exportMatrixCSV() {
        let title = String(localized: "crossRefAnalytics.matrix.heading", defaultValue: "Volume Citation Heat Matrix")
        let table = matrixTable
        deliver(table, crossRefProvenance(
            figureTitle: title,
            axisLabel: String(localized: "crossRefAnalytics.export.axis.matrix",
                              defaultValue: "Cross-volume citation counts"),
            counting: .volumes, extra: matrixCaveats))
    }

    /// The caveats every heat-matrix export carries, CSV and figure alike: the kit's
    /// (`CrossReferenceAnalyticsExport.matrixCaveats(volumeLimit:)`, row Copy-1b), for the volumes
    /// this view's matrix covers.
    private var matrixCaveats: [String] {
        CrossReferenceAnalyticsExport.matrixCaveats(volumeLimit: Self.matrixVolumeLimit)
    }

    /// Exports the volume heat matrix as a figure.
    ///
    /// Three departures from the on-screen matrix, all forced by what a static image can carry:
    ///  - the cells render **outside** the sideways `ScrollView` at natural size, since rasterizing a
    ///    scroll view captures only its visible clip;
    ///  - each cell **prints its count** (owner decision G) on a larger cell, because a figure has
    ///    neither the hover tooltip nor the scroll context that make an opacity-only cell readable;
    ///  - the row labels get the plate's full `HeatMatrixRowAxis.figureLabelWidth`, the most the
    ///    screen's column ever gets. They are the screen's labels otherwise — the topic cut at its
    ///    tail over two lines beside a tag that is never cut (#1379).
    private func exportMatrixFigure(_ format: AnalyticsFigureFormat) {
        let title = String(localized: "crossRefAnalytics.matrix.heading", defaultValue: "Volume Citation Heat Matrix")
        let labels = matrixLabels
        let cellSize: CGFloat = 44
        // Header row + one row per volume (each with its 1pt grid spacing), plus the legend strip.
        let gridHeight = Self.matrixFigureHeaderHeight + CGFloat(matrixVolumes.count) * (cellSize + 1)
        deliverFigure(format,
                      provenance: crossRefProvenance(
                        figureTitle: title,
                        axisLabel: String(localized: "crossRefAnalytics.export.axis.matrix",
                                          defaultValue: "Cross-volume citation counts"),
                        counting: .volumes, extra: matrixCaveats,
                        figure: .matrix(volumes: matrixVolumes.count)),
                      chartHeight: gridHeight + 40) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 1) {
                    heatMatrixRowLabels(labels: labels, cellSize: cellSize,
                                        width: HeatMatrixRowAxis.figureLabelWidth, interactive: false)
                    heatMatrixCells(labels: labels, cellSize: cellSize, showsCounts: true, interactive: false)
                }
                matrixLegend
            }
        }
    }

    /// The heat matrix's header-row height, shared by the on-screen grid and the figure's height
    /// calculation so the exported plate cannot crop its own top row. The row-label column's spacer
    /// is this tall too, which is what lines each label up with its row of cells.
    private static let matrixFigureHeaderHeight: CGFloat = 40

    /// Exports the PageRank landmarks — the scores are otherwise reachable only through the chart's
    /// VoiceOver value.
    private func exportLandmarkCSV() {
        let title = String(localized: "crossRefAnalytics.landmarks.heading", defaultValue: "Landmark Documents (Influence)")
        let table = AnalyticsChartTables.crossRefLandmarkTable(
            title: title,
            rows: landmarks.map { (volumeId: $0.volumeId, documentId: $0.documentId,
                                   label: $0.label, score: $0.score) })
        deliver(table, crossRefProvenance(
            figureTitle: title,
            axisLabel: String(localized: "crossRefAnalytics.export.axis.pageRank",
                              defaultValue: "Ranked by PageRank influence score"),
            extra: [CrossReferenceAnalyticsExport.pageRankCaveat]))
    }

    /// The button that adds the references documents make to References per Document — moved out of the shared toolbar
    /// into this chart's section (#209). Disabled when there's no distribution to chart.
    @ViewBuilder
    private var distributionControls: some View {
        HStack {
            Toggle(isOn: $showOutDegree) {
                Text(String(localized: "crossRefAnalytics.outDegree.toggle", defaultValue: "References made"))
            }
            .toggleStyle(.button)
            .controlSize(.small)
            .disabled(distribution.isEmpty)
            .help(String(localized: "crossRefAnalytics.outDegree.help",
                         defaultValue: "Show how many references documents make, beside how many they receive."))
            Spacer()
            AnalyticsSectionExportControl(isEnabled: !distribution.isEmpty,
                                          exportCSV: exportDistributionCSV,
                                          exportFigure: exportDistributionFigure)
        }
        .padding(.horizontal)
    }

    private var resolvedCaption: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(documentsCaption)
            // No accessibilityLabel override: the explanatory clause exists nowhere else in the
            // view, so VoiceOver must read the full visible caption.
            if excludedBrokenCount > 0 {
                // A form for one reference, whose verb agrees with it, and the count grouped, as the export's caveat
                // is (`crossRefProvenance`): over 1961–1963 it read "1 unresolvable references are excluded" (#1761).
                Text(CountCopy.phrase(
                    excludedBrokenCount,
                    one: String(localized: "crossRefAnalytics.excludedBrokenCaption.one",
                                defaultValue: "The app also leaves out %@ reference that points to a document, page, or volume it doesn’t have."),
                    many: String(localized: "crossRefAnalytics.excludedBrokenCaption.many",
                                 defaultValue: "The app also leaves out %@ references that point to a document, page, or volume it doesn’t have.")))
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .padding(.horizontal)
    }

    /// What the four charts count, with how many of the scope's references name no one document, when some do
    /// (row L176, the owner's answer 838).
    private var documentsCaption: String {
        let counted = String(localized: "crossRefAnalytics.resolvedCaption",
                             defaultValue: "Most-Referenced Documents, References per Document, and Landmark Documents count references from one document to another, in the same volume or a different one.")
        let unmatched = unmatchedCount == 0 ? [] : [CountCopy.phrase(
            unmatchedCount,
            one: String(localized: "crossRefAnalytics.unmatchedCaption.one",
                        defaultValue: "They leave out %@ that points to a page, a chapter, or a whole volume, which the app can’t match to one document."),
            many: String(localized: "crossRefAnalytics.unmatchedCaption.many",
                         defaultValue: "They leave out %@ that point to a page, a chapter, or a whole volume, which the app can’t match to one document."))]
        let rest = String(localized: "crossRefAnalytics.resolvedCaption.matrix",
                          defaultValue: "The heat matrix counts every reference from one volume to another. If you choose years or a scope, each chart counts only the references made by documents in those years and volumes.")
        return ([counted] + unmatched + [rest]).joined(separator: " ")
    }

    /// In place of a chart whose read of the index failed. Every read dropped its error until row L176, and the chart
    /// then said that there were no references.
    private static var failedReadText: String {
        String(localized: "crossRefAnalytics.failed",
               defaultValue: "The app couldn’t count these references, because the search index didn’t answer. Close Cross-Reference Analytics and open it again.")
    }

    /// In place of a chart of documents with nothing to draw.
    private static var noReferencesText: String {
        String(localized: "crossRefAnalytics.empty.documents",
               defaultValue: "The app found no references from one document to another for these years and volumes. Choose other years or another scope.")
    }

    // MARK: - Most-referenced documents

    @ViewBuilder
    private var rankingSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionSubtitle(String(localized: "crossRefAnalytics.ranking.subtitle",
                                   defaultValue: "The documents that the editors’ cross-references point to most often. Select one to open it."))

            if isLoading {
                loadingRow
            } else if failedCharts.contains(.ranking) {
                emptyRow(Self.failedReadText)
            } else if ranking.isEmpty {
                emptyRow(Self.noReferencesText)
            } else if viewMode == .chart {
                // A bar, or its title, opens the document as its row in the list does (#1797).
                CrossReferenceRankingChart(ranking: ranking, inspector: rankingInspectorTable) { row in
                    openDocument(volumeId: row.volumeId, documentId: row.documentId, header: row.label)
                }
            } else {
                rankingTable
            }
        }
    }

    /// The Most-Referenced Documents chart as the exported figure draws it — its own view since
    /// #1473, so a test can draw it at a given width (`CrossReferenceRankingChart`). It takes no
    /// open action, so the figure carries no tap targets; the screen's chart takes one (#1797).
    private var rankingChart: some View {
        CrossReferenceRankingChart(ranking: ranking, inspector: rankingInspectorTable)
    }

    private var rankingTable: some View {
        VStack(spacing: 0) {
            ForEach(Array(ranking.enumerated()), id: \.element.id) { index, row in
                Button {
                    openDocument(volumeId: row.volumeId, documentId: row.documentId, header: row.label)
                } label: {
                    HStack {
                        Text("\(index + 1).")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(width: 28, alignment: .trailing)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(row.label)
                                .font(.body).lineLimit(2)
                            Text(verbatim: row.place)
                                .font(.caption2).foregroundStyle(.secondary)
                            if !row.isIndexed {
                                Text(String(localized: "crossRefAnalytics.row.notDownloaded",
                                            defaultValue: "In a volume you haven’t downloaded"))
                                    .font(.caption2).foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Text(row.inDegree, format: .number)
                            .font(.body.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    .contentShape(Rectangle())
                    .padding(.vertical, 6)
                    .padding(.horizontal)
                }
                .buttonStyle(.plain)
                Divider()
            }
        }
    }

    // MARK: - References per document

    @ViewBuilder
    private var distributionSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionSubtitle(String(localized: "crossRefAnalytics.distribution.subtitle",
                                   defaultValue: "Each bar counts the documents that receive that many references. Documents that receive none aren’t shown. Turn on References made to compare how many references documents make."))

            if isLoading {
                loadingRow
            } else if failedCharts.contains(.distribution) {
                emptyRow(Self.failedReadText)
            } else if distribution.isEmpty {
                emptyRow(Self.noReferencesText)
            } else {
                distributionChart
            }
        }
    }

    private var distributionChart: some View {
        Chart {
            ForEach(distribution) { bucket in
                BarMark(
                    x: .value(String(localized: "crossRefAnalytics.axis.degree", defaultValue: "References"),
                              bucket.label),
                    y: .value(String(localized: "crossRefAnalytics.axis.documentCount", defaultValue: "Documents"),
                              bucket.documentCount)
                )
                .foregroundStyle(by: .value(
                    String(localized: "crossRefAnalytics.axis.series", defaultValue: "Direction"),
                    String(localized: "crossRefAnalytics.series.inDegree", defaultValue: "References received")))
                .position(by: .value(
                    String(localized: "crossRefAnalytics.axis.series", defaultValue: "Direction"),
                    String(localized: "crossRefAnalytics.series.inDegree", defaultValue: "References received")))
            }
            if showOutDegree {
                ForEach(outDistribution) { bucket in
                    BarMark(
                        x: .value(String(localized: "crossRefAnalytics.axis.degree", defaultValue: "References"),
                                  bucket.label),
                        y: .value(String(localized: "crossRefAnalytics.axis.documentCount", defaultValue: "Documents"),
                                  bucket.documentCount)
                    )
                    .foregroundStyle(by: .value(
                        String(localized: "crossRefAnalytics.axis.series", defaultValue: "Direction"),
                        String(localized: "crossRefAnalytics.series.outDegree", defaultValue: "References made")))
                    .position(by: .value(
                        String(localized: "crossRefAnalytics.axis.series", defaultValue: "Direction"),
                        String(localized: "crossRefAnalytics.series.outDegree", defaultValue: "References made")))
                }
            }
        }
        // Explicit domain+range: supplying only `range:` maps the palette positionally onto
        // Swift Charts' inferred (sorted) series domain, which can mis-color the overlay
        // (the CA-5 color-scale gotcha, per ChronologyView). Keep the two series' colors fixed.
        .chartForegroundStyleScale(
            domain: [
                String(localized: "crossRefAnalytics.series.inDegree", defaultValue: "References received"),
                String(localized: "crossRefAnalytics.series.outDegree", defaultValue: "References made")
            ],
            range: [Color.accentColor, Color.orange]
        )
        .chartLegend(showOutDegree ? .visible : .hidden)
        // A label with no room is left out, where an iPhone cut every one after 9 to "…" (#2383). A range goes before a single
        // number, so that the bar after 9 says it's 10–19.
        .chartXAxis {
            AxisMarks { value in
                AxisGridLine()
                AxisTick()
                AxisValueLabel(collisionResolution: .greedy(priority: (value.as(String.self) ?? "").count > 1 ? 1 : 0,
                                                            minimumSpacing: 4))
            }
        }
        // #268: the in-degree histogram — (bucket, inbound documents). The outbound overlay is
        // a SECOND VALUE COLUMN, not interleaved rows, so the split API does not apply; the
        // descriptor carries the chart's primary series, and the table remains the full record.
        .axChartDescriptor(inspector: distributionInspectorTable,
                           title: String(localized: "crossRefAnalytics.distribution.heading",
                                         defaultValue: "References per Document"),
                           labelColumn: 0, valueColumn: 1)
        .frame(height: 260)
        .padding(.horizontal)
    }

    // MARK: - Volume heat matrix

    @ViewBuilder
    private var matrixSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionSubtitle(CountCopy.phrase(Self.matrixVolumeLimit,
                                             one: String(localized: "crossRefAnalytics.matrix.subtitle.one",
                                                         defaultValue: "Citations between the %@ volume with the most references in and out. Rows cite columns. Darker cells mean more references. Select a volume label to open it."),
                                             many: String(localized: "crossRefAnalytics.matrix.subtitle.many",
                                                          defaultValue: "Citations between the %@ volumes with the most references in and out. Rows cite columns. Darker cells mean more references. Select a volume label to open it.")))

            if isLoading {
                loadingRow
            } else if failedCharts.contains(.matrix) {
                emptyRow(Self.failedReadText)
            } else if matrixVolumes.count < 2 {
                emptyRow(String(localized: "crossRefAnalytics.matrix.empty",
                                defaultValue: "The app found too few references between volumes to draw this. Choose other years or another scope."))
            } else {
                heatMatrix
                matrixLegend
            }
        }
    }

    /// The matrix's pre-resolved axis labels (D3).
    ///
    /// Every one of these reads `appState`, so they must be resolved on this side of the render
    /// boundary — exported figure content is environment-detached and cannot reach it.
    private struct MatrixLabels {
        /// Volume id → short column code (`'55–57 II`).
        var codes: [String: String] = [:]
        /// Volume id → descriptive row label, as its topic and its tag (#1379).
        var rows: [String: VolumeLabelParts] = [:]
        /// Volume id → full title as a screen shows it (tooltips / VoiceOver).
        var titles: [String: String] = [:]
    }

    /// Resolves the matrix's column codes, row labels, and full titles from the manifest.
    private var matrixLabels: MatrixLabels {
        let entries = matrixVolumes.map { (id: $0, entry: appState.manifestStore.entry(forVolumeId: $0)) }
        // A column code reads only the topic's first two words, so the codes keep the joined
        // label's topic half, as they always have; the row labels read the whole topic.
        let columns = entries.map { HeatMatrixColumnAxis.column(volumeId: $0.id, entry: $0.entry) }
        return MatrixLabels(
            codes: matrixColumnCodes(columns),
            rows: Dictionary(uniqueKeysWithValues: entries.map { id, entry in
                (id, HeatMatrixRowAxis.label(volumeId: id, entry: entry))
            }),
            titles: Dictionary(uniqueKeysWithValues: matrixVolumes.map { ($0, volumeTitle($0)) })
        )
    }

    /// The on-screen matrix's cell edge.
    private static let matrixCellSize: CGFloat = 34

    /// The width the on-screen matrix lays out in — the page's width less its side padding — which
    /// sizes the row-label column (#1379). Zero until the first layout measures it, which gives the
    /// column its minimum for that one pass.
    @State private var matrixAvailableWidth: CGFloat = 0

    /// The on-screen matrix: the row labels, then the cells in a scroll view that scrolls SIDEWAYS
    /// only (#1379).
    ///
    /// **The page does the vertical scrolling.** The matrix used to sit in a scroll view of its own
    /// that scrolled both ways and stopped at 480 pt, inside the page's scroll view. A full matrix
    /// is 565 pt tall — the 40 pt header row and fifteen 34 pt rows, 1 pt apart — so rows 14 and 15
    /// were always below that box's edge, a drag that started on the matrix scrolled the box and not
    /// the page, and reaching the last rows took the column codes off the top. The grid never has
    /// more than fifteen rows, so it lays out whole in the page.
    ///
    /// **The labels stand outside the sideways scroll.** Where the cells are wider than the window —
    /// a phone in portrait — they scroll sideways beside a label column that stays where it is; it
    /// used to be each row's first cell and scrolled away with them. The column's width comes from
    /// `HeatMatrixRowAxis.labelWidth`, so on an iPad or a Mac the labels take the room beside the
    /// cells, up to the exported figure's 320 pt, instead of 150 pt at every width.
    ///
    /// The exported figure draws the same two pieces with no scroll view at all, since rasterizing a
    /// scroll view captures only its visible clip.
    private var heatMatrix: some View {
        let labels = matrixLabels
        let labelWidth = HeatMatrixRowAxis.labelWidth(availableWidth: matrixAvailableWidth,
                                                      columnCount: matrixVolumes.count,
                                                      cellSize: Self.matrixCellSize)
        return HStack(alignment: .top, spacing: 1) {
            heatMatrixRowLabels(labels: labels, cellSize: Self.matrixCellSize, width: labelWidth, interactive: true)
            ScrollView(.horizontal) {
                heatMatrixCells(labels: labels, cellSize: Self.matrixCellSize, showsCounts: false, interactive: true)
            }
            // A grid that fits the window does not rubber-band sideways under a vertical drag.
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        }
        // The HStack is as wide as the space it is given — the scroll view takes whatever the
        // labels leave — so this reads the window, not the label column it sizes.
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { matrixAvailableWidth = $0 }
        .padding(.horizontal)
    }

    /// The heat matrix's row-label column, shared by the screen and the D3 figure export: a spacer
    /// the height of the column codes' row, then one label per volume, each one cell tall and 1 pt
    /// apart, so each lines up with its row of cells in `heatMatrixCells`.
    ///
    /// - Parameters:
    ///   - labels: Pre-resolved row labels and full titles.
    ///   - cellSize: The square cell edge — each label's height.
    ///   - width: The column's width: the window's share on screen, the plate's 320 pt in the figure.
    ///   - interactive: Whether the labels are buttons that open their volume (screen only — a
    ///     figure has no tap targets, and buttons would render with control styling).
    private func heatMatrixRowLabels(labels: MatrixLabels, cellSize: CGFloat, width: CGFloat,
                                     interactive: Bool) -> some View {
        VStack(alignment: .trailing, spacing: 1) {
            Color.clear.frame(width: width, height: Self.matrixFigureHeaderHeight)
            ForEach(matrixVolumes, id: \.self) { source in
                let rowLabel = HeatMatrixRowLabel(parts: labels.rows[source] ?? HeatMatrixRowAxis.label(volumeId: source, entry: nil))
                    .frame(width: width, height: cellSize, alignment: .trailing)
                if interactive {
                    Button { openVolume(source) } label: { rowLabel }
                        .buttonStyle(.plain)
                        .help(labels.titles[source] ?? source)
                        .accessibilityLabel(Text(labels.titles[source] ?? source))
                        .accessibilityIdentifier(HeatMatrixRowAxis.rowLabelIdentifierPrefix + source)
                } else {
                    rowLabel
                }
            }
        }
    }

    /// The heat matrix's cells under their column codes, shared by the on-screen sideways scroll
    /// view and the D3 figure export.
    ///
    /// - Parameters:
    ///   - labels: Pre-resolved column codes and full titles.
    ///   - cellSize: The square cell edge (the export uses a larger cell so a count fits).
    ///   - showsCounts: Whether to print each cell's reference count. **The exported figure sets
    ///     this**: on screen a cell's value is carried by opacity plus a hover tooltip, neither of
    ///     which survives into a static image, so an exported matrix without numbers would be
    ///     uncheckable.
    ///   - interactive: Whether the column codes are tappable (screen only — a figure has no tap
    ///     targets, and buttons would render with control styling).
    private func heatMatrixCells(labels: MatrixLabels,
                                 cellSize: CGFloat,
                                 showsCounts: Bool,
                                 interactive: Bool) -> some View {
        let headerHeight = Self.matrixFigureHeaderHeight
        return Grid(horizontalSpacing: 1, verticalSpacing: 1) {
            // Header row: column (target) codes — horizontal, up to two lines.
            GridRow {
                ForEach(matrixVolumes, id: \.self) { target in
                    let code = Text(labels.codes[target] ?? shortVolumeLabel(target))
                        .font(.system(size: 10).monospaced())
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                        .multilineTextAlignment(.center)
                        .frame(width: cellSize, height: headerHeight, alignment: .center)
                    if interactive {
                        Button { openVolume(target) } label: { code }
                            .buttonStyle(.plain)
                            .help(labels.titles[target] ?? target)
                            .accessibilityLabel(Text(labels.titles[target] ?? target))
                            .accessibilityIdentifier(HeatMatrixRowAxis.columnCodeIdentifierPrefix + target)
                    } else {
                        code
                    }
                }
            }
            ForEach(matrixVolumes, id: \.self) { source in
                GridRow {
                    ForEach(matrixVolumes, id: \.self) { target in
                        heatCellView(source: source, target: target, size: cellSize,
                                     labels: labels, showsCount: showsCounts)
                    }
                }
            }
        }
    }

    private func heatCellView(source: String, target: String, size: CGFloat,
                              labels: MatrixLabels, showsCount: Bool) -> some View {
        let count = cellCount(source: source, target: target)
        let isDiagonal = source == target
        return RoundedRectangle(cornerRadius: 2)
            .fill(heatColor(for: count))
            .frame(width: size, height: size)
            .overlay {
                if isDiagonal {
                    // Diagonal (self) — no cross-volume value; mark it neutral.
                    Rectangle().fill(Color.secondary.opacity(0.12))
                } else if showsCount && count > 0 {
                    // The exported figure prints the value: on screen a cell's number is carried by
                    // opacity plus a hover tooltip, and neither survives into a static image.
                    Text("\(count)")
                        .font(.system(size: size * 0.3).monospacedDigit())
                        .foregroundStyle(Self.heatCountInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .padding(.horizontal, 1)
                }
            }
            .help(count > 0
                  ? CountCopy.phrase(count,
                                     one: String(localized: "crossRefAnalytics.matrix.cell.help.one",
                                                 defaultValue: "%2$@ → %3$@: %1$@ reference"),
                                     many: String(localized: "crossRefAnalytics.matrix.cell.help.many",
                                                  defaultValue: "%2$@ → %3$@: %1$@ references"),
                                     then: [shortVolumeLabel(source), shortVolumeLabel(target)])
                  : String(localized: "crossRefAnalytics.matrix.cell.none",
                           defaultValue: "\(shortVolumeLabel(source)) → \(shortVolumeLabel(target)): no references"))
            // Distinct keys from the `.help` tooltip above: same fact, but spoken with the volumes'
            // full titles rather than their compact ids (reusing the tooltip's key with different
            // text would be a silent localization collision).
            .accessibilityLabel(Text(count > 0
                  ? CountCopy.phrase(count,
                                     one: String(localized: "crossRefAnalytics.matrix.cell.axLabel.one",
                                                 defaultValue: "%2$@ cites %3$@: %1$@ reference"),
                                     many: String(localized: "crossRefAnalytics.matrix.cell.axLabel.many",
                                                  defaultValue: "%2$@ cites %3$@: %1$@ references"),
                                     then: [labels.titles[source] ?? source, labels.titles[target] ?? target])
                  : String(localized: "crossRefAnalytics.matrix.cell.axLabel.none",
                           defaultValue: "\(labels.titles[source] ?? source) cites \(labels.titles[target] ?? target): no references")))
    }

    /// The ink for a printed cell count in the exported figure — one dark tone for every cell, never
    /// a light-on-dark flip.
    ///
    /// The obvious heat-map treatment (dark ink on pale cells, white ink on saturated ones) is wrong
    /// here, because `heatColor` ramps **alpha**, not lightness: it tops out at `.opacity(0.95)` over
    /// the plate's white, so even the maximum cell stays a tint rather than becoming dark. Measured
    /// against that ramp on a white plate, dark ink beats white at *every* reachable count ratio —
    /// 6.3:1 vs 2.3:1 just past a mid-range flip, and still 4.7:1 vs 4.0:1 at the maximum. The app
    /// also ships no `AccentColor` asset, so on macOS the fill is the reader's own system accent
    /// (yellow, orange, graphite…), against which white digits measure below 2.5:1. There is no
    /// crossover to switch at.
    private static let heatCountInk = Color.black.opacity(0.85)

    private var matrixLegend: some View {
        HStack(spacing: 8) {
            Text(String(localized: "crossRefAnalytics.matrix.legend.low", defaultValue: "Fewer"))
                .font(.caption2).foregroundStyle(.secondary)
            HStack(spacing: 2) {
                ForEach([0.15, 0.35, 0.55, 0.75, 0.95], id: \.self) { t in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.accentColor.opacity(t))
                        .frame(width: 18, height: 12)
                }
            }
            Text(String(localized: "crossRefAnalytics.matrix.legend.high", defaultValue: "More"))
                .font(.caption2).foregroundStyle(.secondary)
            if matrixMaxCount > 0 {
                Text(String(localized: "crossRefAnalytics.matrix.legend.max",
                            defaultValue: "(max \(matrixMaxCount))"))
                    .font(.caption2).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal)
    }

    // MARK: - Landmark documents (PageRank)

    @ViewBuilder
    private var landmarkSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionSubtitle(String(localized: "crossRefAnalytics.landmarks.subtitle",
                                   defaultValue: "Ranked by a PageRank score computed on this device over the citations the app resolved. These are the documents a reader who follows citations would keep returning to. The score measures position in the citation network, not historical importance. Select one to open it."))

            if isLoading {
                loadingRow
            } else if failedCharts.contains(.landmarks) {
                emptyRow(Self.failedReadText)
            } else if landmarks.isEmpty {
                emptyRow(Self.noReferencesText)
            } else {
                landmarkTable
            }
        }
    }

    private var landmarkTable: some View {
        VStack(spacing: 0) {
            ForEach(Array(landmarks.enumerated()), id: \.element.id) { index, row in
                Button {
                    openDocument(volumeId: row.volumeId, documentId: row.documentId, header: row.label)
                } label: {
                    HStack(alignment: .top, spacing: 12) {
                        // Rank chip (design Win 9) — the ordinal position, replacing the plain "1."
                        // number and (with the bar below) the raw PageRank decimal ("0.0042") that
                        // meant nothing to a reader.
                        Text("\(index + 1)")
                            .font(.caption.monospacedDigit().weight(.semibold))
                            .foregroundStyle(index == 0 ? Color.white : Color.accentColor)
                            .frame(width: 26, height: 26)
                            .background(Circle().fill(index == 0
                                                      ? Color.accentColor
                                                      : Color.accentColor.opacity(0.15)))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(row.label)
                                .font(.body).lineLimit(2)
                            Text(verbatim: row.place)
                                .font(.caption2).foregroundStyle(.secondary)
                            if !row.isIndexed {
                                Text(String(localized: "crossRefAnalytics.row.notDownloaded",
                                            defaultValue: "In a volume you haven’t downloaded"))
                                    .font(.caption2).foregroundStyle(.secondary)
                            }
                            // Relative influence bar — width ∝ score / max landmark score.
                            influenceBar(fraction: maxLandmarkScore > 0 ? row.score / maxLandmarkScore : 0)
                                .padding(.top, 2)
                        }
                    }
                    .contentShape(Rectangle())
                    .padding(.vertical, 8)
                    .padding(.horizontal)
                    // The exact PageRank score is kept for VoiceOver, per the design, and named (row L176).
                    .accessibilityElement(children: .combine)
                    .accessibilityValue(Text(Self.spokenScore(row.score)))
                }
                .buttonStyle(.plain)
                Divider()
            }
        }
    }

    /// "influence score 0.0042": a landmark's score as VoiceOver says it, where it said only the number (the owner's
    /// answer 838). "Influence" is what the bar beside it draws.
    static func spokenScore(_ score: Double) -> String {
        String(format: String(localized: "crossRefAnalytics.landmarks.score.a11y %@", defaultValue: "influence score %@"),
               score.formatted(.number.precision(.significantDigits(2))))
    }

    /// The largest landmark PageRank score — the denominator for the influence bars (design Win 9).
    private var maxLandmarkScore: Double { landmarks.map(\.score).max() ?? 1 }

    /// A thin relative-influence bar whose filled width is `fraction` of the track. Decorative — the
    /// exact PageRank value lives on each row's `accessibilityValue`, so the bar is hidden from a11y.
    private func influenceBar(fraction: Double) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.secondary.opacity(0.15))
                Capsule().fill(Color.accentColor)
                    .frame(width: max(4, geo.size.width * min(max(fraction, 0), 1)))
            }
        }
        .frame(height: 6)
        .accessibilityHidden(true)
    }

    // MARK: - Shared row chrome

    private func sectionSubtitle(_ text: String) -> some View {
        Text(text).font(.caption).foregroundStyle(.secondary).padding(.horizontal)
    }

    private var loadingRow: some View {
        ProgressView().frame(maxWidth: .infinity).padding()
    }

    private func emptyRow(_ text: String) -> some View {
        ContentUnavailableView(
            String(localized: "crossRefAnalytics.section.empty.title", defaultValue: "No Data"),
            systemImage: "point.3.connected.trianglepath.dotted",
            description: Text(text)
        )
        .frame(maxWidth: .infinity)
    }

    // MARK: - Matrix helpers

    private func cellCount(source: String, target: String) -> Int {
        matrixCells.first { $0.sourceVolumeId == source && $0.targetVolumeId == target }?.count ?? 0
    }

    /// Heat shade for a cross-volume cell, scaled against the matrix maximum. Zero → clear.
    private func heatColor(for count: Int) -> Color {
        guard count > 0, matrixMaxCount > 0 else { return Color.secondary.opacity(0.06) }
        // Log-ish emphasis so small nonzero counts remain visible; floor at 0.15 opacity.
        let ratio = Double(count) / Double(matrixMaxCount)
        let opacity = 0.15 + 0.80 * ratio
        return Color.accentColor.opacity(opacity)
    }

    /// A compact matrix label: the volume id with the leading "frus" stripped.
    private func shortVolumeLabel(_ volumeId: String) -> String {
        volumeId.hasPrefix("frus") ? String(volumeId.dropFirst(4)) : volumeId
    }

    /// The volume's full title (for tooltips), falling back to the id.
    private func volumeTitle(_ volumeId: String) -> String {
        appState.manifestStore.entry(forVolumeId: volumeId)?.displayTitle ?? volumeId
    }

    // MARK: - Navigation

    /// Document tap → open in this window's provenance host on macOS
    /// (`AppState.openDocument(_:from: .tool(.crossRefAnalytics))`), or the Browse tab on iOS. On
    /// macOS this view renders only in the `frus.crossRefAnalytics` window (the `frus.analytics`
    /// window hosts `AnalyticsView`, which has no document-open path), so `.crossRefAnalytics` is
    /// its unambiguous provenance. (It is also shown as a sheet from the iOS Browse tab.)
    private func openDocument(volumeId: String, documentId: String, header: String) {
        let entry = DocumentBrowserEntry(
            documentId: documentId, volumeId: volumeId, header: header)
        #if os(macOS)
        appState.openDocument(entry, from: .tool(.crossRefAnalytics), using: openWindow)
        #else
        // Dismiss FIRST (#750 / audit H-5). BrowserView presents this sheet AND consumes the
        // hand-off, so without this the document was appended to the stack directly underneath —
        // the tap read as dead, and each retry stacked another copy the user found later.
        // `openTab(.browse)` cannot help: Browse is already the selected tab.
        onNavigate?()
        appState.openBrowseDocument(entry, from: sceneID)
        appState.openTab(.browse, from: sceneID)
        #endif
        #if DEBUG
        print("[CrossReferenceAnalyticsView] Open document \(volumeId)/\(documentId)")
        #endif
    }

    /// Volume tap → open the browser to that volume (the `pendingBrowseVolume` deep-link,
    /// the volume-grain sibling used by Cross-Volume Provenance rows).
    private func openVolume(_ volumeId: String) {
        #if os(iOS)
        onNavigate?()   // same reason as openDocument (#750 / audit H-5)
        #endif
        appState.openBrowseVolume(volumeId, from: sceneID)
        #if os(iOS)
        appState.openTab(.browse, from: sceneID)
        #endif
        #if DEBUG
        print("[CrossReferenceAnalyticsView] Open volume \(volumeId)")
        #endif
    }

    // MARK: - Data loading

    /// The line under a row's title, from the batch of title facts its label is read from.
    private func place(_ volumeId: String, _ documentId: String,
                       in facts: [String: CrossReferenceStore.DocumentTitleFacts]) -> String {
        CrossReferenceTargetLabel.place(volumeId: volumeId, documentId: documentId, facts: facts["\(volumeId)/\(documentId)"],
                                        entry: appState.manifestStore.entry(forVolumeId: volumeId))
    }

    private func loadAll() async {
        guard let store = appState.crossReferenceStore else { return }
        isLoading = true

        // Snapshot the active filters (#189-B): source-anchored year + volume scope for the four
        // document-level figures; the heat matrix reuses the scope as its both-endpoints filter.
        let range = effectiveYearRange
        let scope = scopeVolumeIds

        // A read that throws leaves its chart empty and marks it, so that the chart says the index didn't answer and not
        // that there are no references (row L176).
        var failed: Set<ReferenceChart> = []
        func read<Answer>(for chart: ReferenceChart, else nothing: Answer, _ query: () async throws -> Answer) async -> Answer {
            do {
                return try await query()
            } catch {
                failed.insert(chart)
                FailureWords.note(error, "Reading a chart of the cross-references", during: "\(chart)")
                return nothing
            }
        }

        // Unresolvable references excluded from this scope (#240B), and those that name no one document (row L176) —
        // disclosed in the caption, which leaves out the sentence of one that can't be counted. The charts are whole
        // without it, and each reads the same rows, so one of them says that the index didn't answer.
        do {
            excludedBrokenCount = try await store.excludedBrokenCount(yearRange: range, volumeIds: scope)
            unmatchedCount = try await store.referencesToNoDocumentCount(yearRange: range, volumeIds: scope)
        } catch {
            FailureWords.note(error, "Counting the references that the charts leave out")
            (excludedBrokenCount, unmatchedCount) = (0, 0)
        }

        // In-degree ranking.
        let topDocs = await read(for: .ranking, else: []) {
            try await store.topDocumentsByInDegree(limit: Self.rankingLimit, yearRange: range, volumeIds: scope)
        }
        // One query answers both questions a row asks — is it indexed, and what is it called
        // (#1372): a key is present exactly when the document is in `document_cache`.
        let rankingFacts = await read(for: .ranking, else: [:]) {
            try await store.documentTitleFacts(for: topDocs.map { (volumeId: $0.volumeId, documentId: $0.documentId) })
        }
        ranking = topDocs.map {
            let target = CrossReferenceTargetLabel.resolve(
                volumeId: $0.volumeId, documentId: $0.documentId, in: rankingFacts,
                volumeTitle: volumeTitle($0.volumeId))
            return InDegreeRow(volumeId: $0.volumeId, documentId: $0.documentId,
                               inDegree: $0.inDegree, label: target.label,
                               place: place($0.volumeId, $0.documentId, in: rankingFacts),
                               isIndexed: target.isIndexed)
        }

        // Degree distributions.
        let inDeg = await read(for: .distribution, else: []) {
            try await store.resolvedInDegrees(yearRange: range, volumeIds: scope)
        }
        let outDeg = await read(for: .distribution, else: []) {
            try await store.resolvedOutDegrees(yearRange: range, volumeIds: scope)
        }
        distribution = CrossReferenceStats.degreeDistribution(inDeg)
        outDistribution = CrossReferenceStats.degreeDistribution(outDeg)

        // Volume heat matrix (both-endpoints volume scope via limitToVolumeIds; source-anchored date).
        let edges = await read(for: .matrix, else: []) {
            try await store.volumeLevelConnections(limitToVolumeIds: scope, yearRange: range)
        }
        let topVolumes = CrossReferenceStats.topVolumesByTotalDegree(edges, limit: Self.matrixVolumeLimit)
        let volumeSet = Set(topVolumes)
        let cells = edges
            .filter { volumeSet.contains($0.sourceVolumeId) && volumeSet.contains($0.targetVolumeId) }
            .map { HeatCell(sourceVolumeId: $0.sourceVolumeId, targetVolumeId: $0.targetVolumeId, count: $0.count) }
        matrixVolumes = topVolumes
        matrixCells = cells
        matrixMaxCount = cells.map(\.count).max() ?? 0

        // PageRank landmarks — compute off the main actor (bounded/offline).
        let citationEdges = await read(for: .landmarks, else: []) {
            try await store.resolvedCitationEdges(yearRange: range, volumeIds: scope)
        }
        let scored = await Task.detached(priority: .userInitiated) {
            PageRank.compute(edges: citationEdges)
        }.value
        let topScored = Array(scored.prefix(Self.landmarkLimit))
        // Title facts for the landmark set — membership and name in one query, as for the ranking.
        let landmarkKeys = topScored.map { (volumeId: $0.key.volumeId, documentId: $0.key.documentId) }
        let landmarkFacts = await read(for: .landmarks, else: [:]) { try await store.documentTitleFacts(for: landmarkKeys) }
        landmarks = topScored.map {
            let target = CrossReferenceTargetLabel.resolve(
                volumeId: $0.key.volumeId, documentId: $0.key.documentId, in: landmarkFacts,
                volumeTitle: volumeTitle($0.key.volumeId))
            return LandmarkRow(volumeId: $0.key.volumeId, documentId: $0.key.documentId,
                               score: $0.score, label: target.label,
                               place: place($0.key.volumeId, $0.key.documentId, in: landmarkFacts),
                               isIndexed: target.isIndexed)
        }

        failedCharts = failed
        isLoading = false
    }
}

// MARK: - Most-referenced documents chart (#1473)

/// The Most-Referenced Documents bar chart, shared by the screen and the D3 figure export.
///
/// ## Why the axis labels have a width (#1473)
/// Each bar's axis label is its document's full title, and it was a bare `Text`, which Swift
/// Charts lays out at its whole one-line width: the label column took that and the plot got what
/// was left. At the Mac window's 720 pt minimum and its default ~820 pt that was nothing — only
/// titles, running off the right edge, and no bars. A label is now at most
/// `RankingChartAxis.labelWidth` of the chart's width, wraps to two lines and is cut at its tail
/// (`RankingAxisLabelLayout`). The chart reads its width with a `GeometryReader` rather than a
/// measurement kept in `@State`: the exported figure renders this view once, at the plate's width,
/// and a width stored from the screen would size the figure's labels for the window instead.
///
/// ## Why it keys bars on ids
/// Each bar is keyed on its row's UNIQUE id (volumeId/documentId), never its title. FRUS reuses
/// generic titles ("Department of State Minutes", "Mr. Adams to Mr. Seward") across many distinct
/// documents, and Swift Charts SUMS a `BarMark`'s x-values whenever rows share a categorical y — so
/// a title-keyed y silently merged several documents into one oversized bar (e.g. four "Department
/// of State Minutes" documents at in-degrees 48/43/42/39 rendered as a single 172-long bar) while
/// the annotation and table still showed one document's count (#243-followup). Ids are unique → one
/// bar per document, correct length. An explicit domain preserves the in-degree-descending order (a
/// categorical scale otherwise reorders the axis), and a lookup renders the human title —
/// disambiguated when a title is shared — on the axis.
///
/// ## Why a bar opens its document, and how (#1797)
/// The section's subtitle invites the reader to select a document to open it, and until #1797 only
/// the list's rows could: the chart drew no tap target at all. Given ``onOpen``, a tap or click
/// anywhere across a ranked row — its bar, its count or its title — opens that row's document, as
/// its row in the list does. The figure export passes no action, so a figure carries none.
///
/// VoiceOver reaches the same action through a button over each bar's row across the plot, named as
/// the bar was. Swift Charts offers a mark a label and a value but no action, so with an action the
/// marks themselves are hidden from VoiceOver and the buttons take their place: one element a bar,
/// as before, at the bar's row, as before (`CrossReferenceRankingChartTests` measures those rows for
/// #1473).
///
/// Version history:
///   1.0 — #1473: moved out of `CrossReferenceAnalyticsView.rankingChart`; the axis labels take at
///          most `RankingChartAxis.labelWidth` and wrap to two lines
///   1.1 — #1473 review round 1: its height is `RankingChartAxis.chartHeight(rows:)`, which the
///          exported figure now gives it too
///   1.2 — 2026-10-12: #1617 — its Audio Graph names each bar as the axis does: the table states
///          its graph (`AnalyticsChartTables.crossRefRankingTable`), where its Document column
///          was read and two documents of one title were one category
///   1.3 — #1797: ``onOpen`` — a bar or its title opens its document, and VoiceOver can open it too
///   1.4 — R5 (1.0 (1823)): each title is drawn beside its own bar (`CategoryAxisTitles`); under
///          iOS 27.2 and macOS 27.2 Swift Charts drew the axis's labels half a row up, the first cut
///   1.5 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   1.6 — 2026-12-25 (R14, answer 904): a bar is hidden from VoiceOver before its count is put beside it, so the count
///          stays on the screen under iOS 27
struct CrossReferenceRankingChart: View {

    /// The ranked rows, highest in-degree first.
    let ranking: [InDegreeRow]

    /// The ranking as a table, for the chart's audio graph (#268).
    let inspector: ChartInspectorData

    /// Opens a row's document. The screen passes the action the list's rows take; the exported
    /// figure passes none, and draws no tap targets (#1797).
    var onOpen: ((InDegreeRow) -> Void)? = nil

    /// The prefix of each bar button's accessibility identifier, which ends with the row's id
    /// (`volumeId/documentId`), so a UI test can tell which document a bar opens.
    static let barIdentifierPrefix = "crossRefAnalytics.ranking.bar."

    var body: some View {
        let axisLabels = disambiguatedRankingLabels(
            ranking.map { row in
                (id: row.id,
                 name: row.label,
                 shortSuffix: row.documentId)
            }
        )
        // The width the labels and the plot share, which sizes the label column.
        GeometryReader { proxy in
            chart(axisLabels: axisLabels, labelWidth: RankingChartAxis.labelWidth(chartWidth: proxy.size.width))
        }
        .frame(height: RankingChartAxis.chartHeight(rows: ranking.count))
        .padding(.horizontal)
    }

    /// The chart, with its axis labels at most `labelWidth` wide.
    ///
    /// - Parameters:
    ///   - axisLabels: Row id → the label its axis shows.
    ///   - labelWidth: The widest a label may be.
    private func chart(axisLabels: [String: String], labelWidth: CGFloat) -> some View {
        Chart(ranking) { row in
            BarMark(
                x: .value(String(localized: "crossRefAnalytics.axis.inDegree", defaultValue: "References received"),
                          row.inDegree),
                y: .value(String(localized: "crossRefAnalytics.axis.document", defaultValue: "Document"),
                          row.id)
            )
            .foregroundStyle(Color.accentColor)
            // The bar is keyed on the opaque id for correct geometry, so restore a meaningful
            // VoiceOver announcement: the human document label + its inbound-citation count.
            .accessibilityLabel(Text(axisLabels[row.id] ?? row.label))
            .accessibilityValue(Text(Self.inDegreeValue(row)))
            // With an action, the bar's button (`openTargets`) speaks for it instead (#1797).
            .accessibilityHidden(onOpen != nil)
            // The count comes after the hiding. Put before it, the count was hidden too, and not from VoiceOver alone: under
            // iOS 27 it left the screen once a UI test had read the page, as VoiceOver does (R14, answer 904).
            .annotation(position: .trailing) {
                Text(row.inDegree, format: .number)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        // Highest in-degree at the top: `ranking` is sorted descending, and the first domain
        // element is placed at the top of a horizontal-bar categorical y-axis.
        .chartYScale(domain: ranking.map(\.id))
        // #268: label = "Document", value = "References received". The default (0, 1) reads
        // (Rank, Document) — Rank parses, sonifying rank positions as values silently.
        // #1617: the table states its graph now, each bar under `axisLabels`' name for it, so
        // no cell is read. The two columns are the ones that graph is held to
        // (`CategoricalAudioGraphPointTests.sameTitledDocuments`).
        .axChartDescriptor(inspector: inspector,
                           title: String(localized: "crossRefAnalytics.ranking.heading",
                                         defaultValue: "Most-Referenced Documents"),
                           labelColumn: 1, valueColumn: 4)
        .chartYAxis {
            AxisMarks(preset: .aligned) { value in
                // The axis's own label holds the title column at the title's width and draws
                // nothing: `CategoryAxisTitles` draws each title beside its bar (R5).
                AxisValueLabel {
                    if let id = value.as(String.self) {
                        Self.title(axisLabels[id] ?? id, maximumWidth: labelWidth)
                            .hidden()
                    }
                }
            }
        }
        // Each title beside its own bar, which Swift Charts no longer draws on every system (R5).
        .chartBackground { proxy in
            CategoryAxisTitles(chart: proxy, categories: ranking.map(\.id), placement: .aligned) { id in
                Self.title(axisLabels[id] ?? id, maximumWidth: labelWidth)
            }
        }
        .chartOverlay { proxy in
            if let onOpen {
                openTargets(proxy, axisLabels: axisLabels, onOpen: onOpen)
            }
        }
    }

    /// One row's title: at most `maximumWidth` wide, wrapped to two lines and cut at its tail (#1473).
    ///
    /// - Parameters:
    ///   - text: The title.
    ///   - maximumWidth: The widest it may be.
    private static func title(_ text: String, maximumWidth: CGFloat) -> some View {
        RankingAxisLabelLayout(maximumWidth: maximumWidth) {
            Text(text)
                .lineLimit(RankingChartAxis.labelLines)
                .truncationMode(.tail)
                .multilineTextAlignment(.trailing)
        }
    }

    /// What VoiceOver reads as a bar's value: its inbound-citation count.
    private static func inDegreeValue(_ row: InDegreeRow) -> String {
        CountCopy.phrase(row.inDegree,
                         one: String(localized: "crossRefAnalytics.axis.inDegreeValue.one",
                                     defaultValue: "%@ reference"),
                         many: String(localized: "crossRefAnalytics.axis.inDegreeValue.many",
                                      defaultValue: "%@ references"))
    }

    /// The chart's tap targets, on screen only (#1797).
    ///
    /// A clear layer over the whole chart takes a tap or click anywhere across a ranked row — the
    /// title in the label column, the bar, or its count — and opens the row whose band holds it,
    /// read through `ChartProxy.value(atY:as:)` as `AnalyticsView`'s category charts read theirs.
    /// A point above or below the plot, among the x-axis's labels, names no row and opens nothing.
    ///
    /// Over it, each bar's row across the plot is a button, for VoiceOver and keyboard focus, named
    /// as the hidden mark was. It spans the plot and not the titles, so its frame is the row Swift
    /// Charts gave the mark: `CrossReferenceRankingChartTests` measures those rows, and a squeezed
    /// plot (#1473) still shows as narrow ones.
    ///
    /// - Parameters:
    ///   - chart: The chart's proxy.
    ///   - axisLabels: Row id → the label its axis shows.
    ///   - onOpen: Opens a row's document.
    private func openTargets(_ chart: ChartProxy, axisLabels: [String: String],
                             onOpen: @escaping (InDegreeRow) -> Void) -> some View {
        GeometryReader { geometry in
            if let anchor = chart.plotFrame {
                let plot = geometry[anchor]
                let band = plot.height / CGFloat(max(ranking.count, 1))
                ZStack(alignment: .topLeading) {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { location in
                            guard location.y >= plot.minY, location.y <= plot.maxY,
                                  let id = chart.value(atY: location.y - plot.minY, as: String.self),
                                  let row = ranking.first(where: { $0.id == id }) else { return }
                            onOpen(row)
                        }
                        .accessibilityHidden(true)
                    ForEach(ranking) { row in
                        if let y = chart.position(forY: row.id) {
                            Button {
                                onOpen(row)
                            } label: {
                                Color.clear.contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .frame(width: plot.width, height: band)
                            .position(x: plot.midX, y: plot.minY + y)
                            .accessibilityLabel(Text(axisLabels[row.id] ?? row.label))
                            .accessibilityValue(Text(Self.inDegreeValue(row)))
                            .accessibilityIdentifier(Self.barIdentifierPrefix + row.id)
                        }
                    }
                }
            }
        }
    }
}

/// Sets one ranking axis label at its own width up to `maximumWidth`, and wraps it past that (#1473).
///
/// Swift Charts sizes an axis label from what it asks for unconstrained — a bare title's whole
/// one-line width, which is #1473. A `.frame(maxWidth:)` caps the width but answers with its
/// child's one-line height, so every title drew on one cut line; a fixed `.frame(width:)` wraps,
/// but gives every label, however short, the whole column. This answers with the label's own width
/// where it is narrower than the cap, and otherwise with the cap and the height the label wraps to
/// there. Measured in `ImageRenderer` drawings of a chart 688 pt wide with 275 pt labels, on macOS
/// 27 and on iOS 26.5: `.frame(maxWidth:)` drew one line per title and this drew two, and both left
/// the bars 340–341 pt (`RankingChartAxisTests.everyTitleIsDrawn` fails on the first).
///
/// Version history:
///   1.0 — #1473: initial implementation
private struct RankingAxisLabelLayout: Layout {

    /// The widest the label may be.
    let maximumWidth: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let label = subviews.first else { return .zero }
        let width = min(label.sizeThatFits(.unspecified).width, maximumWidth, proposal.width ?? .infinity)
        return CGSize(width: width, height: label.sizeThatFits(ProposedViewSize(width: width, height: nil)).height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }
}

// MARK: - Heat matrix row label (#1379, XREF fold-in)

/// One heat-matrix row's label: the volume's topic, cut at its TAIL, and its tag, which is never
/// cut (#1379) — beside the topic where the column leaves the topic room, on a line below it where
/// it does not.
///
/// It used to be the joined `distilledVolumeLabel` on one line, cut at its HEAD to keep the tag,
/// which dropped a topic's first words — "…chev Exchanges · 1961-63 v6" — and, since the joined
/// label had already cut a long topic to 40 characters, cut the two Potsdam volumes' labels at both
/// ends: "…rlin (The Potsdam… · 1945 v1". As two texts, the topic keeps its first words and gives
/// way at its end, while the tag — which tells every bundled volume apart since #1388
/// (`distilledLabelUniqueAcrossBundledCorpus`) — takes the width it needs. The topic comes uncut
/// from `HeatMatrixRowAxis.label`, so this is the only cut it gets.
///
/// Beside the tag, the topic takes up to two lines and the tag sits on the baseline of its last
/// one. Below it, the topic takes one line of the column's whole width. Which one is
/// `HeatMatrixRowAxis.tagSitsBesideTopic`'s: at a phone's 150 pt a long tag left the topic a sliver
/// whose first word broke over its two lines ("Microfi" over "che S…").
///
/// Version history:
///   1.0 — #1379: `CrossReferenceAnalyticsView.matrixRowLabel`, the topic and the tag side by side
///   1.1 — XREF fold-in: a view of its own, so a test can draw it; the tag drops below the topic
///          where `HeatMatrixRowAxis.tagSitsBesideTopic` says it would leave the topic too little room
struct HeatMatrixRowLabel: View {

    /// The label's topic (`""` for a volume with none) and tag.
    let parts: VolumeLabelParts

    var body: some View {
        label.font(.system(size: 10))
    }

    /// The tag alone for a volume with no topic; otherwise the topic and the tag, arranged.
    @ViewBuilder
    private var label: some View {
        if parts.topic.isEmpty {
            Text(verbatim: parts.tag)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        } else {
            HeatMatrixRowLabelLayout {
                Text(verbatim: parts.topic)
                    .lineLimit(HeatMatrixRowAxis.labelLines)
                    .truncationMode(.tail)
                    .multilineTextAlignment(.trailing)
                Text(verbatim: " · \(parts.tag)")
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                // Measured and never drawn: the tag stays beside the topic only where this fits.
                Text(verbatim: HeatMatrixRowAxis.firstWord(of: parts.topic))
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
                    .hidden()
            }
        }
    }
}

/// Lays out a heat-matrix row label's three texts — its topic, its tag with the separator, and its
/// topic's first word, which it measures and never shows — with the tag beside the topic or on a
/// line below it, as `HeatMatrixRowAxis.tagSitsBesideTopic` decides for the column's width.
///
/// It decides from the width it is OFFERED, not the width it is placed in: the row's frame places
/// it at the size it reported, so its bounds are already the arrangement's, and deciding from them
/// again would read a narrower column than the row has — a prototype that did set every label's tag
/// below its topic, "China" included.
///
/// Version history:
///   1.0 — XREF fold-in: initial implementation
private struct HeatMatrixRowLabelLayout: Layout {

    /// Where each text goes in a column of a given width.
    private struct Arrangement {
        /// Whether the tag sits beside the topic.
        let beside: Bool
        /// The topic's size where it is placed.
        let topic: CGSize
        /// The tag's size.
        let tag: CGSize
        /// How far below the label's top the tag's top is.
        let tagTop: CGFloat
        /// The label's size.
        let size: CGSize
    }

    /// The arrangement for a column `width` wide (`nil`: as wide as the label wants), or `nil`
    /// unless there are exactly the three texts.
    private func arrangement(width: CGFloat?, subviews: Subviews) -> Arrangement? {
        guard subviews.count == 3 else { return nil }
        let topicView = subviews[0], tagView = subviews[1], wordView = subviews[2]
        let tag = tagView.sizeThatFits(.unspecified)
        let word = wordView.sizeThatFits(.unspecified)
        let beside = width.map {
            HeatMatrixRowAxis.tagSitsBesideTopic(columnWidth: $0, tagWidth: tag.width, firstWordWidth: word.width)
        } ?? true
        if beside {
            let topic = topicView.sizeThatFits(ProposedViewSize(width: width.map { $0 - tag.width }, height: nil))
            // The tag on the baseline of the topic's last line.
            let tagTop = topicView.dimensions(in: ProposedViewSize(topic))[VerticalAlignment.lastTextBaseline]
                - tagView.dimensions(in: .unspecified)[VerticalAlignment.lastTextBaseline]
            return Arrangement(beside: true, topic: topic, tag: tag, tagTop: tagTop,
                               size: CGSize(width: topic.width + tag.width,
                                            height: max(topic.height, tagTop + tag.height)))
        }
        // One line of the whole column: a height of one line holds the topic to one.
        let topic = topicView.sizeThatFits(ProposedViewSize(width: width, height: word.height))
        return Arrangement(beside: false, topic: topic, tag: tag, tagTop: topic.height,
                           size: CGSize(width: max(topic.width, tag.width), height: topic.height + tag.height))
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrangement(width: proposal.width, subviews: subviews)?.size ?? .zero
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let layout = arrangement(width: proposal.width ?? bounds.width, subviews: subviews) else { return }
        let topicX = layout.beside ? bounds.maxX - layout.tag.width - layout.topic.width
                                   : bounds.maxX - layout.topic.width
        subviews[0].place(at: CGPoint(x: topicX, y: bounds.minY), proposal: ProposedViewSize(layout.topic))
        subviews[1].place(at: CGPoint(x: bounds.maxX - layout.tag.width, y: bounds.minY + layout.tagTop),
                          proposal: ProposedViewSize(layout.tag))
        subviews[2].place(at: bounds.origin, proposal: .unspecified)
    }
}
