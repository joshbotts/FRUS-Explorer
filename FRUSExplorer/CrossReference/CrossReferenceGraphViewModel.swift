// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

// MARK: - GraphTextMeasure

/// The size a line of a graph's label is drawn at, for a layout that keeps its circles clear of the center's name (row L190),
/// before there is a canvas to measure it on: the system font's, which a canvas's `.system(size:weight:)` text is drawn in.
/// `ArchivalNetworkBuilder.measuredCaptionSize(_:)` measures the archival network's captions the same way.
///
/// Version history:
///   1.0 — 2026-12-29 (row L190): initial implementation
enum GraphTextMeasure {

    /// The size of `lines` one under another, each in the system font at its own size and weight.
    static func size(of lines: [(text: String, pointSize: CGFloat, isSemibold: Bool)]) -> CGSize {
        lines.reduce(into: CGSize.zero) { size, line in
            #if canImport(UIKit)
            let font = UIFont.systemFont(ofSize: line.pointSize, weight: line.isSemibold ? .semibold : .regular)
            #else
            let font = NSFont.systemFont(ofSize: line.pointSize, weight: line.isSemibold ? .semibold : .regular)
            #endif
            let measured = (line.text as NSString).size(withAttributes: [.font: font])
            size = CGSize(width: max(size.width, ceil(measured.width)), height: size.height + ceil(measured.height))
        }
    }
}

// MARK: - NavigationHistoryEntry

/// One step in the cross-reference graph's interactive navigation history.
struct NavigationHistoryEntry: Sendable {
    let documentId: String
    let volumeId: String
    /// What the strip over the graph calls the document: its heading, or its volume and number where the device holds none
    /// (`DisplayNode.titleWithVolume`; #2384).
    let title: String
}

// MARK: - CrossReferenceGraphViewModel

/// ViewModel for the cross-reference graph view.
///
/// Loads the `CrossReferenceGraph` from `CrossReferenceStore`, builds its nodes and edges, draws them in
/// groups where the canvas has no room for each (row L190), and runs the appropriate layout algorithm:
///   - **Standard layout** (21 nodes or fewer at one hop, none of them archival, where the columns fit the
///     canvas): three-column static distribution.
///   - **Force-directed layout** (every other network): iterative spring-repulsion simulation, then a last
///     pass that parts any two circles still touching (`GraphDiscs`); animated settling unless system
///     Reduce Motion is active.
///
/// ## Groups (row L190, #2427)
/// `baseDisplayNodes` is the graph whole, which the reference list, VoiceOver and the graph's saves read. The canvas draws
/// `displayNodes`, the same or in groups by volume, by the volumes' years or by date
/// (`CrossReferenceGraphGroups.swift` in FRUSCoreKit). A tap or a click opens a group in place (`openGroup(_:)`), and
/// `closeGroups()` closes every one. An opened group can need more room than the screen has, and so can a timeline on a low
/// canvas: the graph is then laid out on a larger sheet (`layoutSize`) and shown whole (`fitScale`), for the reader to zoom
/// in on.
///
/// ## Degree Expansion
/// `graphDegree` controls how many hops from the central document are loaded:
/// - **1** (default) — direct inbound and outbound references only.
/// - **2** — additionally loads edges for each 1st-degree node.
/// - **3** — extends further from 2nd-degree nodes.
/// Extended nodes render as `.extended` (grey) and with thinner, lighter edges.
///
/// ## Interactive Re-centering
/// Double-clicking a document on macOS (or second-tapping it on iOS) calls `recenterOn`,
/// which pushes the current central document onto `history`, updates the central identity,
/// resets layout state, and re-loads the ego graph for the new centre. `navigateBack()`
/// pops the previous entry and re-centres without pushing to history (going back).
///
/// All mutable state is `@MainActor`-isolated. The layout algorithms are `nonisolated static`
/// so they can be called from off-actor contexts (animated task) and unit tests.
///
/// Version history:
///   1.0 — Session 18: initial implementation
///   1.1 — Session 37: `DisplayEdge.context` added; `contextForSelectedNode()` helper
///          surfaces footnote text in the info panel
///   1.2 — Interactive re-centering: mutable central identity, history stack,
///          `recenterOn()`, `navigateBack()`; macOS navigateToNode re-centres instead
///          of pushing to navigationPath
///   1.3 — Session 129: `graphDegree` (1/2/3) for multi-hop expansion; node labels;
///          edge context-snippet labels; `DisplayNode.Kind.extended`; `DisplayEdge.degree`
///   1.4 — Session 130: removed `GraphFilterMode`/`filterMode`; added `selectedEdgeKey`;
///          fixed `rerunLayout` to force-direct whenever extended nodes are present
///   1.5 — Session 161: hover state (`hoveredNodeKey`/`hoveredEdgeKey`) separated from
///          pinned click selection so the macOS info panel survives the pointer
///          travelling to its buttons; cumulative pan/zoom (`steadyScale`/
///          `steadyPanOffset`) so consecutive gestures no longer snap back
///   1.6 — #1799: a node dated by a span is labelled with it, its volume's at the precision of
///          years, and placed at its middle; `makeEntry` gives a page node no entry, since its id
///          names a page
///   1.7 — #1764: `forceDirectedLayout` is Fruchterman–Reingold with a cutoff, scaled to the
///          canvas, and its animated batches follow one cooling schedule; `labelPriority` orders
///          the canvas's labels; `precedesInReferenceList` orders the reference list, with
///          `DisplayNode.documentId` and `isPageNode`
///   1.8 — 2026-11-10 (FRUS Explorer Light, S23b): the display half is FRUSCoreKit's
///          (`CrossReferenceGraphDisplay`, `FRUSCoreKit/CrossReference/CrossReferenceGraphDisplay.swift`):
///          `DisplayNode`, `DisplayEdge`, `GraphLayoutMode` and `TimelineTick` with the display build,
///          the date labels and values, the date clustering, the timeline layout and the reference
///          list's order, `Double` for `CGFloat`; this model calls them with its state, as it called
///          its own statics, and turns the timeline's positions into the `CGPoint`s it publishes.
///          The sparse widening, the unit nodes, their attachment and `timelineEligible` call the
///          kit's rules where their code was inline; `precedesInReferenceList` forwards to the kit's;
///          `loadUnprintedUnits`' doc drops the gloss's paragraphs, which `classGloss` carries in the kit
///   1.9 — 2026-11-15 (#1914, L16): `timelineEligible` asks the kit's rule of the built nodes
///          (`baseDisplayNodes`, or `displayNodes` while the base is empty, as `rerunLayout` reads
///          them), not the displayed ones, so a graph whose dated neighbours fold into one date
///          cluster keeps its timeline, its layout picker and its brush through a resize, an expanded
///          cluster or a brushed range
///   1.10 — 2026-11-27 (#1990, L42): `saveCapture()`, what the graph's two saves take, by the kit's rule,
///          over the graph as built and the range the timeline draws within (`drawnDateWindow`), and
///          `saveDocumentLabel`, the name both saves give the central document
///   1.11 — L114 (#2081): a network that holds an archival node takes the force-directed layout
///          whatever its size, since the three columns place none; the timeline passes its edges and
///          the canvas's height to the kit's band, and publishes where the axis's line ends
///          (`timelineAxisEndX`)
///   1.12 — 2026-12-23 (row L176): a volume in the clusters' words, and in the name both saves give the central document,
///          is named by its citation, from the catalog `loadGraph(naming:)` is given
///   1.13 — 2026-12-29 (row L190, #2427, #2384): groups in place of the clusters of a graph with more than 30 direct references
///          and the timeline's date clusters, only where the canvas has no room for every document; every document stays
///          joined to the center (`rebuildDisplay()`), as above 30 it didn't. Past one hop a network is placed by the line that
///          leads each circle back to the center, and no network leaves two circles touching (`settled(_:)`). The graph is laid
///          out again once the connection counts are in, since they size its circles. Three columns that would run off the
///          canvas give way to the spring layout. A volume the catalog doesn't list has a name
///   1.14 — 2026-12-31 (row L209, from L190): a page of the front matter has its numeral on the canvas, "p. IX", where it had no label
///   1.15 — 2026-12-31 (row L217, the owner's answer 1127): the timeline by days (`timelineDates`, `showTimeline(dated:)`,
///          `timelineDatesWords`), for *Dates*
@Observable
@MainActor
final class CrossReferenceGraphViewModel {

    // MARK: - Identity

    /// Mutable so `recenterOn` can replace the central document without creating a new VM instance.
    var centralDocumentId: String
    var centralVolumeId: String

    // MARK: - Data

    var graph: CrossReferenceGraph?
    var isLoading = false
    var error: String?

    // MARK: - Display

    /// Nodes currently rendered by the canvas: `baseDisplayNodes`, or some of them and groups that
    /// stand for the rest.
    var displayNodes: [DisplayNode] = []
    var displayEdges: [DisplayEdge] = []
    var nodePositions: [String: CGPoint] = [:]

    /// The graph as built: every document, page and archival node and every aggregated edge, whatever
    /// the canvas draws in groups. The reference list, VoiceOver and the graph's saves read these.
    private(set) var baseDisplayNodes: [DisplayNode] = []
    private(set) var baseDisplayEdges: [DisplayEdge] = []

    /// The graph's documents and pages but for the central one, in the reference list's order (`precedesInReferenceList(_:_:)`),
    /// which VoiceOver's list has too. Ordered once a build: the list is drawn again at every move of the pointer over the graph,
    /// and three hops can hold hundreds.
    private(set) var listedNodes: [DisplayNode] = []

    /// Total corpus-wide reference count per node key (inbound + outbound), loaded
    /// after the graph itself so the layout appears immediately and node sizes
    /// refine when the counts arrive. Drives `nodeRadius(for:)`. Settable for the reason `unitsByDocument`
    /// is: the layout reads the circles' sizes, and a test that can't seed them can't drive it.
    var nodeConnectionCounts: [String: Int] = [:]

    /// Unprinted archival units the graph's documents point at (#837), by document node key.
    ///
    /// Fetched AFTER the layout is on screen, like `nodeConnectionCounts` beside it: the join
    /// decodes a ~2 MB authority, and a graph that waited for it would be blank for that long.
    /// The graph is laid out again when both land.
    /// Settable rather than `private(set)` for the same reason `graph` is: the display build
    /// that consumes it is the part with the logic, and a test that cannot seed the input
    /// cannot drive it.
    var unitsByDocument: [String: [DisplayNode]] = [:]

    /// Pre-formatted short date label per node key ("Mar 4, 1962", "Mar 1962", or
    /// "1962"), derived from `CrossReferenceNodeMetadata.dateISO` once per rebuild
    /// so the Canvas draw loop never touches a `DateFormatter`.
    private(set) var nodeDateLabels: [String: String] = [:]

    /// Numeric date per node key (`timeIntervalSinceReferenceDate`), parsed from
    /// `dateISO` once per rebuild. Drives the timeline layout's x positions.
    /// Year-only and year-month dates resolve to the start of their period.
    private(set) var nodeDateValues: [String: TimeInterval] = [:]

    // MARK: - Layout mode

    /// Current layout mode. Defaults to `.timeline` when the loaded graph has
    /// enough dated nodes (see `timelineEligible`); the user's explicit choice
    /// (via `setLayoutMode`) is respected across re-centres.
    var layoutMode: GraphLayoutMode = .network

    /// `true` once the user has explicitly chosen a layout mode, which stops
    /// `rebuildDisplay` from auto-selecting one.
    private var userPickedLayoutMode = false

    /// Ticks for the timeline layout's date axis; empty in network mode.
    private(set) var timelineTicks: [TimelineTick] = []

    /// Y position of the timeline layout's date axis in canvas coordinates.
    private(set) var timelineAxisY: CGFloat = 0

    /// Where the timeline's axis line ends in canvas coordinates: 32 pt past the plot's last date,
    /// short of the Undated band however many columns it takes (#2081).
    private(set) var timelineAxisEndX: CGFloat = 0

    /// `true` when the timeline layout has parked nodes in its Undated band at the trailing edge:
    /// undated documents, and the archival nodes of drawn ones (the canvas draws an "Undated"
    /// caption above it).
    private(set) var timelineHasParkedNodes = false

    /// Whether the current graph can be laid out chronologically: the central
    /// document and at least two other nodes need parseable dates spanning a
    /// non-zero interval.
    ///
    /// Asked of the nodes the graph is built of (`baseDisplayNodes`), never of the
    /// ones a layout displays, whose groups have no date value of their own here
    /// (#1914). Read over the displayed nodes, a graph whose dated neighbours stand
    /// in one group counted fewer than two: as soon as the timeline was drawn, the
    /// view disabled its layout picker and hid its brush, which both read this, and
    /// the next relayout (a resize, an opened group, a brushed range) drew the
    /// network instead. Falls back to `displayNodes` while the base is empty, as
    /// `rerunLayout` does.
    var timelineEligible: Bool {
        CrossReferenceGraphDisplay.isTimelineEligible(centralKey: centralKey, dateValues: nodeDateValues,
                                                      nodes: baseDisplayNodes.isEmpty ? displayNodes : baseDisplayNodes)
    }

    /// Sets the layout mode from the toolbar picker and re-runs the layout.
    func setLayoutMode(_ mode: GraphLayoutMode, reduceMotion: Bool) {
        guard mode != layoutMode else { return }
        layoutMode = mode
        userPickedLayoutMode = true
        if canvasSize.width > 0 && canvasSize.height > 0 {
            rerunLayout(reduceMotion: reduceMotion)
        }
    }

    // MARK: - Interaction

    /// Key of the node the user has *pinned* by clicking (macOS) or tapping (iOS).
    /// A pinned selection keeps the info panel visible until explicitly dismissed,
    /// so the pointer can travel to the panel's buttons without losing it.
    /// Transient pointer-hover state lives in `hoveredNodeKey` instead.
    var selectedNodeKey: String?

    /// Key of the node currently under the pointer (macOS hover). Transient: cleared
    /// as soon as the pointer leaves the node. Never set on iOS. Display code should
    /// read `resolvedNodeKey`, which combines hover and pinned state.
    var hoveredNodeKey: String?

    /// Pinch-to-zoom magnification applied to the canvas, clamped to `0.25...4.0`.
    /// `1.0` renders the layout's own coordinates (in `nodePositions`) at their
    /// natural scale, and is the neutral/initial value unless the layout is larger
    /// than the canvas: `fitScale` then is.
    ///
    /// During a pinch this holds `steadyScale × gestureValue` (see
    /// `magnificationChanged(_:)`); `magnificationEnded()` commits it back into
    /// `steadyScale` so consecutive pinches accumulate instead of snapping back
    /// to the 1.0 baseline.
    var scale: CGFloat = 1.0

    /// Pan translation applied to the canvas, in canvas points. `.zero` is the
    /// neutral/initial value (canvas centred on the pinned central node).
    /// During a drag this holds `steadyPanOffset + gestureTranslation` (see
    /// `panChanged(_:)`); `panEnded()` commits it so consecutive drags accumulate.
    var panOffset: CGSize = .zero

    /// Committed zoom level carried between magnification gestures. See `scale`.
    private(set) var steadyScale: CGFloat = 1.0

    /// Committed pan offset carried between drag gestures. See `panOffset`.
    private(set) var steadyPanOffset: CGSize = .zero

    var navigationPath: [DocumentBrowserEntry] = []

    // MARK: - Selection

    /// Key of the edge the user has *pinned* by clicking/tapping its midpoint hit
    /// area. Format: `"src->tgt"`. `nil` when no edge is pinned. Setting this should
    /// be accompanied by clearing `selectedNodeKey` (they are mutually exclusive).
    /// Transient pointer-hover state lives in `hoveredEdgeKey` instead.
    var selectedEdgeKey: String?

    /// Key of the edge whose midpoint hit area is currently under the pointer
    /// (macOS hover). Transient; never set on iOS. Display code should read
    /// `resolvedEdgeKey`.
    var hoveredEdgeKey: String?

    // MARK: - Resolved selection

    /// The edge key the info panel and canvas highlighting should treat as active.
    ///
    /// **Pinned state always wins over hover.** Live testing (Session 162) showed
    /// the opposite priority made the UI feel dead: a hover that never received
    /// its exit event — synthetic pointer moves, or the pointer parking on a hit
    /// area — masked every subsequent click. Hover is a preview that only applies
    /// when nothing is pinned; clicks additionally clear hover state at the call
    /// sites so a stale hover can never linger past an explicit action.
    var resolvedEdgeKey: String? {
        if selectedEdgeKey != nil { return selectedEdgeKey }
        if selectedNodeKey != nil { return nil }
        if let hovered = hoveredEdgeKey { return hovered }
        return nil
    }

    /// The node key the info panel and canvas highlighting should treat as active.
    /// Mirror of `resolvedEdgeKey`: pinned wins, hover previews only when nothing
    /// is pinned, and an active edge suppresses the node so the two are mutually
    /// exclusive.
    var resolvedNodeKey: String? {
        if selectedEdgeKey != nil { return nil }
        if let pinned = selectedNodeKey { return pinned }
        if hoveredEdgeKey != nil { return nil }
        return hoveredNodeKey
    }

    // MARK: - Groups (row L190, #2427)

    /// How far the network is drawn in groups on this canvas; `.none` on the timeline, whose groups are of dates.
    private(set) var grouping: GraphGrouping = .none

    /// The groups the reader opened, by their nodes' keys, in either layout. Layout-level state: opening one re-runs the
    /// layout, not the data build.
    private(set) var openGroupKeys: Set<String> = []

    /// The groups opened to show the document chosen in the reference list, which close when another document is chosen there
    /// (`showInGraph(_:)`).
    private var groupKeysOpenedByList: Set<String> = []

    /// Whether a group is open, so that there's something to close.
    private(set) var hasOpenGroups = false

    /// The documents and pages the canvas draws, alone or in a group, while the graph is in groups; `nil` while every one of
    /// them is drawn.
    private(set) var countsInGroups: (documents: Int, pages: Int)?

    /// The line over the graph while it's in groups, or `nil`: "844 documents and 98 pages, in groups. Select one to open it."
    var groupsNote: String? {
        countsInGroups.map { DisplayGroup.note(documents: $0.documents, pages: $0.pages) }
    }

    /// The edges that lead each circle back to the center, which keep their strength while the graph is in groups and every
    /// other gives way; `nil` while every edge is drawn at its own. A graph of groups has a line between nearly every two.
    private(set) var leadingEdgeIds: Set<String>?

    /// Opens a group in place: years into their volumes, a volume or a span of dates into its documents. The view shows the
    /// graph whole again, since every circle has moved.
    func openGroup(_ key: String) {
        openGroupKeys.insert(key)
        groupOpenedAt = ProcessInfo.processInfo.systemUptime
        relayGroups()
    }

    /// When the last group was opened, by the system's uptime.
    private var groupOpenedAt = -TimeInterval.infinity

    /// Whether a group was opened within the half second of a double-click, whose second click lands on whatever stands there
    /// once the circles have moved: another group, or a document. A double-click is how the Mac re-centers on a document.
    var hasJustOpenedAGroup: Bool { ProcessInfo.processInfo.systemUptime - groupOpenedAt < 0.5 }

    /// Closes every group, on both layouts.
    func closeGroups() {
        openGroupKeys = []
        groupKeysOpenedByList = []
        selectedNodeKey = nil
        selectedEdgeKey = nil
        relayGroups()
    }

    /// Lays the graph out after its groups changed, shown whole. A pointer that stood on a group that's gone never hears that it
    /// left.
    private func relayGroups() {
        hoveredNodeKey = nil
        hoveredEdgeKey = nil
        refreshLayout()
        resetViewport(animated: false)
    }

    /// Draws a document chosen in the reference list, opening the groups that hold it, so that the canvas can show it chosen.
    /// The groups opened for the document chosen before it close: a reader going down a list of hundreds would open them all.
    func showInGraph(_ nodeKey: String) {
        guard canvasSize.width > 0, canvasSize.height > 0 else { return }
        let holding = layoutMode == .timeline && timelineEligible
            ? timelineDisplay(openKeys: openGroupKeys).display.nodes.filter { $0.group?.memberKeys.contains(nodeKey) ?? false }.map(\.id)
            : CrossReferenceGraphDisplay.groupKeys(holding: nodeKey, nodes: baseDisplayNodes, grouping: grouping,
                                                   openKeys: openGroupKeys)
        guard Set(holding) != groupKeysOpenedByList else { return }
        groupKeysOpenedByList = Set(holding)
        relayGroups()
    }

    /// Re-runs the current layout (without re-querying the store) when layout
    /// inputs like the open groups or the timeline brush change.
    func refreshLayout() {
        if canvasSize.width > 0 && canvasSize.height > 0 {
            rerunLayout(reduceMotion: true)
        }
    }

    // MARK: - Timeline brush

    /// Date window the user has brushed (timeline mode, Session 162): the layout
    /// restricts its x-domain to this range — the axis zooms in and dated nodes
    /// outside the window disappear. `nil` shows the full range.
    private(set) var timelineBrushRange: ClosedRange<TimeInterval>?

    /// Full extent of the graph's dated nodes; the brush strip maps against
    /// this regardless of the current zoom.
    var timelineFullDateRange: ClosedRange<TimeInterval>? {
        let values = nodeDateValues.values
        guard let lower = values.min(), let upper = values.max(), upper > lower else {
            return nil
        }
        return lower...upper
    }

    /// Sets (or clears, with `nil`) the brushed date window and re-lays-out.
    func setTimelineBrush(_ range: ClosedRange<TimeInterval>?) {
        timelineBrushRange = range
        refreshLayout()
    }

    // MARK: - Dates (row L217)

    /// The first day and the last that *Dates* offers: those the graph's own dates run over.
    var timelineDays: ClosedRange<Int32>? { CrossReferenceGraphDisplay.days(of: nodeDateValues) }

    /// The days the timeline is held to, or `nil` while it shows every date. After a drag across the strip, which ends at moments, they're the
    /// days whose documents it shows.
    var timelineDates: SemanticMapDateRange? { timelineBrushRange.map { CrossReferenceGraphDisplay.days(within: $0) } }

    /// Holds the timeline to the documents dated within some days, the first and the last included.
    func showTimeline(dated range: SemanticMapDateRange) { setTimelineBrush(CrossReferenceGraphDisplay.window(of: range)) }

    /// What *Dates* says under its two days: what they will do, or, once the timeline is held to some, how many of the graph's documents are
    /// dated in them. The graph as built is counted, not its circles, some of which can be groups.
    var timelineDatesWords: String {
        guard let window = timelineBrushRange, let range = timelineDates else { return CrossReferenceGraphDisplay.datesRule }
        let counts = CrossReferenceGraphDisplay.documentCounts(nodes: baseDisplayNodes, dateValues: nodeDateValues, in: window)
        return CrossReferenceGraphDisplay.datesSentence(dated: counts.dated, of: counts.all, in: range)
    }

    // MARK: - Degree Expansion

    /// Number of reference hops to display (1 = direct neighbours only, 2 or 3 = extended).
    var graphDegree: Int = 1

    /// `true` when the current graph was automatically widened to 2 hops because
    /// the direct neighbourhood was sparse (1–3 references). The degree picker
    /// still shows the user's chosen value; a toolbar note explains the expansion.
    private(set) var autoExpandedSparseGraph = false

    /// Set once the user manually changes the degree picker; disables sparse
    /// auto-expansion for the rest of the session so the picker is never
    /// second-guessed.
    private var userAdjustedDegree = false

    /// Called by the view when the degree picker changes. Records that the user
    /// has taken manual control of the degree, then reloads.
    func degreePickerChanged() {
        userAdjustedDegree = true
        openGroupKeys = []
        groupKeysOpenedByList = []
        Task { await loadGraph() }
    }

    // MARK: - Navigation History

    /// Documents visited before the current central document, oldest-first.
    /// Populated by `recenterOn`; drained by `navigateBack`.
    var history: [NavigationHistoryEntry] = []

    // MARK: - Animation state (readable by tests)

    /// `true` while the force-directed settling animation task is running.
    private(set) var isAnimatingLayout = false

    // MARK: - Private

    private let crossReferenceStore: CrossReferenceStore?
    /// The pipeline, for the unprinted-pointer fetch only (#837). Optional and separate from
    /// `crossReferenceStore` because the testing init has neither, and because the graph is
    /// fully usable without it — a missing pipeline means no unit nodes, not a broken graph.
    private let indexingPipeline: IndexingPipeline?
    private let downloadedVolumeIds: Set<String>
    private var canvasSize: CGSize = .zero
    /// The canvas as it would be without the line that says the graph is in groups, and with a key of one row: what decides
    /// whether it is in groups. By the canvas alone, the line and the key would decide it for themselves.
    private var canvasRoom: CGSize = .zero
    private var layoutTask: Task<Void, Never>?
    /// The catalog's entry for a volume id, which names the graph's volumes, as `loadGraph(naming:)` was last given it.
    @ObservationIgnored private var catalogEntry: (String) -> VolumeManifestEntry? = { _ in nil }

    // MARK: - Init

    /// Production init.
    init(
        centralDocumentId: String,
        centralVolumeId: String,
        crossReferenceStore: CrossReferenceStore,
        indexingPipeline: IndexingPipeline? = nil,
        downloadedVolumeIds: Set<String>
    ) {
        self.centralDocumentId = centralDocumentId
        self.centralVolumeId = centralVolumeId
        self.crossReferenceStore = crossReferenceStore
        self.indexingPipeline = indexingPipeline
        self.downloadedVolumeIds = downloadedVolumeIds
    }

    /// Testing init — no store; set `graph` directly then call `rebuildDisplay()`.
    init(
        centralDocumentId: String,
        centralVolumeId: String,
        downloadedVolumeIds: Set<String> = []
    ) {
        self.centralDocumentId = centralDocumentId
        self.centralVolumeId = centralVolumeId
        self.crossReferenceStore = nil
        self.indexingPipeline = nil
        self.downloadedVolumeIds = downloadedVolumeIds
    }

    // MARK: - Derived

    var hasUndownloadedSources: Bool { graph?.hasUndownloadedSources ?? false }

    /// Volumes citing the central document that the reader has not downloaded (#262), sorted.
    var undownloadedCitingVolumeIds: [String] { graph?.undownloadedCitingVolumeIds ?? [] }

    /// How many citing documents live in those volumes — the figure the banner leads with,
    /// because it is what tells the reader how much is missing rather than merely that some is.
    var undownloadedCitingCount: Int {
        guard let graph else { return 0 }
        let missing = Set(graph.undownloadedCitingVolumeIds)
        return graph.inboundEdges.count { missing.contains($0.sourceVolumeId) }
    }
    var centralKey: String { "\(centralVolumeId)/\(centralDocumentId)" }

    // MARK: - Public API

    func loadGraph(naming entry: ((String) -> VolumeManifestEntry?)? = nil) async {
        if let entry { catalogEntry = entry }
        guard let store = crossReferenceStore else { return }
        isLoading = true
        error = nil
        let degree = graphDegree
        do {
            var loaded = try await store.expandedGraph(
                forDocumentId: centralDocumentId,
                volumeId: centralVolumeId,
                degree: degree,
                downloadedVolumeIds: downloadedVolumeIds
            )
            // Sparse auto-expansion: a 1–3 reference star is the most common (and
            // least informative) first impression, so widen it one hop. The degree
            // *picker* keeps showing the user's chosen value — this only affects
            // the loaded data, and never fires once the user has touched the picker.
            var autoExpanded = false
            if !userAdjustedDegree,
               CrossReferenceGraphDisplay.widensSparseGraph(loadedAtDegree: degree, edgeCount: loaded.edgeCount) {
                let widened = try await store.expandedGraph(
                    forDocumentId: centralDocumentId,
                    volumeId: centralVolumeId,
                    degree: 2,
                    downloadedVolumeIds: downloadedVolumeIds
                )
                if CrossReferenceGraphDisplay.keepsWidenedGraph(widened, over: loaded) {
                    loaded = widened
                    autoExpanded = true
                }
            }
            graph = loaded
            autoExpandedSparseGraph = autoExpanded
            rebuildDisplay()
        } catch {
            // The reader's words; SQLite's own message goes to the console (row Copy-6m, L114's finding).
            self.error = CrossReferenceError.sentence(for: error, "Loading a document’s cross-references")
            #if DEBUG
            print("[CrossReferenceGraph] load failed: \(error)")
            #endif
        }
        isLoading = false

        #if DEBUG
        print("[CrossReferenceGraph] Loaded \(displayNodes.count) nodes, \(displayEdges.count) edges (degree=\(degree)) for \(centralKey)")
        #endif

        // The connection counts, which size the circles, and the archival nodes arrive after the
        // layout is already on screen. It's laid out again with both, or circles that grew would
        // touch (row L190).
        if let graph {
            let keys = graph.nodeMetadata.values.map {
                (volumeId: $0.volumeId, documentId: $0.documentId)
            }
            nodeConnectionCounts = await FailureWords.passingOver("Counting a graph’s references") { try await store.connectionCounts(forKeys: keys) } ?? [:]
            await loadUnprintedUnits(keys: keys)
            rebuildDisplay()
        }
    }

    /// Fetches every graph document's unprinted pointers and turns them into unit nodes (#837).
    ///
    /// ## Why this covers "expanded nodes too" without a per-node mechanic
    /// `graph.nodeMetadata` already holds the central document, its direct neighbours, and the
    /// degree-2/3 endpoints, and a degree change is a full `loadGraph()` rather than an
    /// incremental fetch. So one pass over that key set is the whole requirement; opening a
    /// group is display-only and needs nothing.
    ///
    /// ## What is deliberately dropped
    /// A citation that does not join to an authority record becomes NO node. #837 is explicit —
    /// unmatched citations stay off the graph rather than being drawn as guesses — and the
    /// corpus generator joins 96% at aggregate grain, so misses are certain at this one. A node
    /// the reader cannot open, standing for a match the app did not make, would be a guess drawn
    /// as a finding.
    ///
    /// Several documents citing the same unit produce several nodes, one per citing document:
    /// the edge is what carries meaning here, and a shared node would imply the two documents
    /// are related to each other rather than to the same archive.
    private func loadUnprintedUnits(keys: [(volumeId: String, documentId: String)]) async {
        guard let pipeline = indexingPipeline else { unitsByDocument = [:]; return }
        var rowsByDocument: [String: [ExternalCitation]] = [:]
        for key in keys {
            let rows = await FailureWords.passingOver("Reading a graph’s archival citations") {
                try await pipeline.externalCitations(volumeId: key.volumeId, documentId: key.documentId) } ?? []
            guard !rows.isEmpty else { continue }
            rowsByDocument["\(key.volumeId)/\(key.documentId)"] = rows
        }
        guard !rowsByDocument.isEmpty else { unitsByDocument = [:]; return }
        let snapshot = rowsByDocument
        unitsByDocument = await Task.detached(priority: .userInitiated) {
            guard let authority = CollectionAuthorityStore.shared else { return [:] }
            return CrossReferenceGraphDisplay.unitNodes(rowsByDocument: snapshot, authority: authority)
        }.value
    }

    // MARK: - Node sizing

    /// The sizing rule itself, as a pure function of what a node is and how connected it is.
    ///
    /// **Split out of ``nodeRadius(for:)`` so it can be driven at a connection count the app has
    /// not yet fetched.** The counts arrive asynchronously into `nodeConnectionCounts`, so a test
    /// going through the instance method saw every document node at the
    /// same size and could not reach the cap below. Measured: with the rule inline, raising that cap
    /// from 22 to 30 — above the central node's fixed 24, which would have let a well-connected
    /// document out-size the centre of its own graph — passed the suite unnoticed.
    ///
    /// `nonisolated` because it is arithmetic: it reads nothing from the view model.
    nonisolated static func radius(for kind: DisplayNode.Kind, connectionCount: Int) -> CGFloat {
        switch kind {
        case .central:
            return 24
        case .group(let group):
            // A group of dates is slightly larger than a document, growing gently with its size.
            // One of farther documents grows more, since a volume's or its years' can hold
            // hundreds; one of direct references is a document's size, beside those that stand alone.
            let count = CGFloat(max(group.count, 2))
            if group.isOfDates { return min(16 + 2 * log2(count), 24) }
            return group.relation == .extended ? min(14 + 2.5 * log2(count), 28) : 18
        case .inbound, .outbound, .extended, .unit, .centralFileClass:
            let count  = max(connectionCount, 1)
            let radius = 12.0 + 3.0 * log2(CGFloat(count) + 1)
            let cap: CGFloat
            if case .extended = kind { cap = 18 } else { cap = 22 }
            return min(max(radius, 12), cap)
        }
    }

    // MARK: - Label priority (#1764)

    /// The order the canvas offers node labels to `GraphNodeLabels.place(_:avoiding:settling:)`
    /// (#1764), which places each where it keeps clear of the labels before it and of every disc,
    /// and draws the first, the central document's, whatever lies under it, on its plate.
    ///
    /// After the central document come the node the reader has selected or points at, then its
    /// neighbours, then the direct references, alone or in groups, then the groups of farther
    /// documents, then every other node (row L190): the groups that hold most and the most connected
    /// documents first, then the nearest in hops, then in the reference list's order
    /// (``precedesInReferenceList(_:_:)``), which makes the order total.
    ///
    /// Until #1764 the canvas drew every node's label on a graph of 40 nodes or fewer, overlapping
    /// or not, and above 40 only the central, cluster and focused nodes' labels. A17's archival nodes
    /// and A18b's pages took `frus1952-54v02p1` d16 at three hops to 247 nodes, and the iPad capture
    /// labelled the focus alone.
    /// - Parameters:
    ///   - nodes: The nodes the canvas draws.
    ///   - connectionCounts: Each document's corpus-wide connection count, which sizes its disc.
    ///   - selectedKey: The node selected or pointed at, or `nil`.
    ///   - focusKeys: The selected node and its neighbours, or `nil` when nothing is selected.
    /// - Returns: Every node's id, highest priority first.
    nonisolated static func labelPriority(nodes: [DisplayNode], connectionCounts: [String: Int],
                                          selectedKey: String?, focusKeys: Set<String>?) -> [String] {
        func tier(_ node: DisplayNode) -> Int {
            if node.isCentral { return 0 }
            if node.id == selectedKey { return 1 }
            if focusKeys?.contains(node.id) ?? false { return 2 }
            if isDirect(node) { return 3 }
            return node.group != nil ? 4 : 5
        }
        return nodes.sorted { a, b in
            let ta = tier(a), tb = tier(b)
            if ta != tb { return ta < tb }
            let ca = a.group?.count ?? connectionCounts[a.id] ?? 0, cb = b.group?.count ?? connectionCounts[b.id] ?? 0
            if ca != cb { return ca > cb }
            if a.degree != b.degree { return a.degree < b.degree }
            return precedesInReferenceList(a, b)
        }.map(\.id)
    }

    /// One placement request per drawn node, for `GraphNodeLabels.place(_:avoiding:settling:)`
    /// (#1764): the nodes with a label in `order`, then the nodes without one (an archival unit, a
    /// central-file class) at no size, so every label keeps clear of their discs and none gives way
    /// to them. The first node in `order`, the central document, stays first whether or not it has a
    /// label, since the first request is placed whatever lies under it. A node with no position is
    /// left out, since the canvas draws neither its disc nor its label.
    /// - Parameters:
    ///   - order: Every node's id, highest priority first (``labelPriority(focusKeys:)``).
    ///   - positions: Each node's position on the canvas.
    ///   - radii: Each node's disc radius as drawn; 18 pt where none is given.
    ///   - sizes: Each labelled node's measured label block; a node with none has no label.
    /// - Returns: The requests, highest priority first.
    nonisolated static func labelRequests(order: [String], positions: [String: CGPoint],
                                          radii: [String: CGFloat],
                                          sizes: [String: CGSize]) -> [GraphLabelRequest<String>] {
        var labelled: [GraphLabelRequest<String>] = []
        var unlabelled: [GraphLabelRequest<String>] = []
        for (rank, id) in order.enumerated() {
            guard let center = positions[id] else { continue }
            let radius = radii[id] ?? 18
            if let size = sizes[id] {
                labelled.append(GraphLabelRequest(id: id, center: center, radius: radius, size: size))
            } else if rank == 0 {
                labelled.append(GraphLabelRequest(id: id, center: center, radius: radius, size: .zero))
            } else {
                unlabelled.append(GraphLabelRequest(id: id, center: center, radius: radius, size: .zero))
            }
        }
        return labelled + unlabelled
    }

    /// ``labelPriority(nodes:connectionCounts:selectedKey:focusKeys:)`` over the canvas's nodes, with
    /// the node selected or pointed at.
    /// - Parameter focusKeys: The selected node and its neighbours, or `nil`.
    /// - Returns: Every displayed node's id, highest priority first.
    func labelPriority(focusKeys: Set<String>?) -> [String] {
        Self.labelPriority(nodes: displayNodes, connectionCounts: nodeConnectionCounts,
                           selectedKey: resolvedNodeKey, focusKeys: focusKeys)
    }

    /// Visual radius for a node. The central node has a fixed size, a group's grows with its
    /// documents, and a document's scales logarithmically with its corpus-wide connection
    /// count so heavily referenced documents read as hubs at a glance. A timeline can draw the
    /// documents of an opened group smaller (`openedRadius`).
    func nodeRadius(for node: DisplayNode) -> CGFloat {
        let radius = Self.radius(for: node.kind, connectionCount: nodeConnectionCounts[node.id] ?? 1)
        return openedDocuments.contains(node.id) ? min(radius, openedRadius) : radius
    }

    /// Lays the graph out on a canvas of a new size.
    ///
    /// - Parameters:
    ///   - size: The canvas.
    ///   - room: The canvas as it would be without the line that says the graph is in groups and with a key of one row, by which
    ///     it's decided whether it is; `nil`, the default, is the canvas itself.
    ///   - reduceMotion: Whether to draw the settled layout at once.
    func onCanvasSizeChanged(_ size: CGSize, room: CGSize? = nil, reduceMotion: Bool) {
        let newRoom = room ?? size
        // Where only the line came or went, the canvas moved by its height and nothing else: the settled layout is drawn at
        // once, or each graph in groups would start to settle twice.
        let isOnlyTheLine = newRoom == canvasRoom && size != canvasSize
        canvasSize = size
        canvasRoom = newRoom
        guard !displayNodes.isEmpty, size.width > 0, size.height > 0 else { return }
        rerunLayout(reduceMotion: reduceMotion || isOnlyTheLine)
        // A document chosen in the list before the canvas was up, or drawn into a group by a smaller window, stays in sight.
        if let key = selectedNodeKey, !displayNodes.contains(where: { $0.id == key }) { showInGraph(key) }
    }

    func selectNode(_ key: String?) {
        selectedNodeKey = key
    }

    /// iOS: first tap selects node (shows info panel); second tap re-centres on that document.
    /// The info panel's "View Document" button remains the path for inline document navigation.
    func tapNode(_ key: String, reduceMotion: Bool) {
        guard let node = baseDisplayNodes.first(where: { $0.id == key }) ?? displayNodes.first(where: { $0.id == key }) else { return }
        if node.group != nil {
            openGroup(key)
            return
        }
        if selectedNodeKey == key {
            // Second tap — re-centre on the tapped document.
            guard let meta = graph?.nodeMetadata[key] else { return }
            recenterOn(documentId: meta.documentId, volumeId: meta.volumeId, header: meta.header)
        } else {
            selectedNodeKey = key
            // VoiceOver's list has the documents in groups too.
            if !displayNodes.contains(where: { $0.id == key }) { showInGraph(key) }
        }
    }

    /// Re-centres the graph on a document, as a double-click on the Mac and the node menu do. A group opens.
    func navigateToNode(_ key: String) {
        guard let node = baseDisplayNodes.first(where: { $0.id == key }) ?? displayNodes.first(where: { $0.id == key }) else { return }
        if node.group != nil {
            openGroup(key)
            return
        }
        guard let meta = graph?.nodeMetadata[key] else { return }
        recenterOn(documentId: meta.documentId, volumeId: meta.volumeId, header: meta.header)
    }

    /// Replaces the central document with `(documentId, volumeId)`, pushes the current
    /// centre onto `history`, resets all layout state, and reloads the ego graph.
    func recenterOn(documentId: String, volumeId: String, header: String?) {
        history.append(NavigationHistoryEntry(
            documentId: centralDocumentId,
            volumeId:   centralVolumeId,
            title:      baseDisplayNodes.first(where: \.isCentral)?.titleWithVolume ?? centralKey
        ))
        resetGraphState(documentId: documentId, volumeId: volumeId)
        Task { await loadGraph() }
    }

    /// Pops the most-recent history entry and re-centres on it without pushing to history.
    func navigateBack() {
        guard let prev = history.popLast() else { return }
        resetGraphState(documentId: prev.documentId, volumeId: prev.volumeId)
        Task { await loadGraph() }
    }

    private func resetGraphState(documentId: String, volumeId: String) {
        centralDocumentId   = documentId
        centralVolumeId     = volumeId
        graph               = nil
        displayNodes        = []
        displayEdges        = []
        nodePositions       = [:]
        selectedNodeKey     = nil
        selectedEdgeKey     = nil
        hoveredNodeKey      = nil
        hoveredEdgeKey      = nil
        nodeConnectionCounts = [:]
        nodeDateLabels      = [:]
        nodeDateValues      = [:]
        baseDisplayNodes    = []
        baseDisplayEdges    = []
        listedNodes         = []
        timelineTicks       = []
        timelineHasParkedNodes = false
        autoExpandedSparseGraph = false
        openGroupKeys       = []
        groupKeysOpenedByList = []
        hasOpenGroups       = false
        countsInGroups      = nil
        leadingEdgeIds      = nil
        timelineBrushRange  = nil
        // layoutMode and userPickedLayoutMode survive re-centring, like graphDegree:
        // an explicit Timeline/Network choice is a session preference.
        layoutTask?.cancel()
        isAnimatingLayout   = false
        // graphDegree is intentionally preserved so the user's expansion preference
        // survives re-centering on a different document.

        // Re-centering on a new central node rebuilds the layout around it, but a
        // stale pinch/pan transform from the *previous* graph would still be applied
        // on top — potentially leaving the brand-new central node off-screen before
        // the user has even seen it. Resetting the viewport here guarantees every
        // re-centre starts from a clean, predictable view.
        resetViewport(animated: false)
    }

    /// Restores the pan/zoom viewport to its neutral initial state — `scale = fitScale`,
    /// `panOffset = .zero` — re-centring the canvas on the (always-pinned) central
    /// node with the graph whole: at its natural size, unless its layout is larger than
    /// the canvas.
    ///
    /// `magnificationChanged`/`panChanged` have no bounds-clamping or rubber-banding,
    /// so an inadvertent pinch or drag can leave the central node arbitrarily far
    /// off-screen; this is the recovery path. Note that the underlying *layout*
    /// (`nodePositions`) never needs touching — the central node is always pinned
    /// to the canvas centre by the layout engine; only the view-level transform
    /// drifts, so resetting the transform state is sufficient and exact.
    ///
    /// - Parameter animated: When `true`, the change is wrapped in a gentle spring
    ///   animation so the view glides back rather than snapping; pass `false` for
    ///   silent resets that happen as a side effect of other state changes (e.g.
    ///   re-centring on a new document, where an additional animation would be
    ///   redundant with the graph-rebuild transition already underway).
    func resetViewport(animated: Bool) {
        guard !isShownWhole else { return }
        steadyScale = fitScale
        steadyPanOffset = .zero
        if animated {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                scale = fitScale
                panOffset = .zero
            }
        } else {
            scale = fitScale
            panOffset = .zero
        }
    }

    /// Whether the viewport is neutral, with the graph whole and in the middle.
    private var isShownWhole: Bool {
        scale == fitScale && panOffset == .zero && steadyScale == fitScale && steadyPanOffset == .zero
    }

    /// The size of the sheet the layout is on, whose middle is the canvas's: the canvas's own, or a larger one's where a network's
    /// circles need more room than the canvas has (row L190), as an opened group's can.
    private(set) var layoutSize: CGSize = .zero

    /// The magnification that shows the whole sheet in the canvas: 1 unless it's larger.
    private(set) var fitScale: CGFloat = 1.0

    /// Takes a new layout's sheet. A viewport that showed the last graph whole shows this one whole; one the reader zoomed or
    /// panned stays.
    private func laidOut(on sheet: CGSize) {
        let wasWhole = isShownWhole
        layoutSize = sheet
        fitScale = canvasSize.width > 0 && sheet.width > canvasSize.width ? canvasSize.width / sheet.width : 1
        if wasWhole { resetViewport(animated: false) }
    }

    // MARK: - Viewport gestures

    /// Applies an in-flight pinch gesture value on top of the committed zoom level.
    /// Called from the magnification gesture's `onChanged`.
    func magnificationChanged(_ value: CGFloat) {
        scale = Self.clampScale(steadyScale * value)
    }

    /// Commits the current zoom level so the next pinch starts from it rather than
    /// snapping back to the previous baseline. Called from `onEnded`.
    func magnificationEnded() {
        steadyScale = scale
    }

    /// Applies an in-flight drag translation on top of the committed pan offset.
    /// Called from the drag gesture's `onChanged`.
    func panChanged(_ translation: CGSize) {
        panOffset = CGSize(
            width:  steadyPanOffset.width  + translation.width,
            height: steadyPanOffset.height + translation.height
        )
    }

    /// Commits the current pan offset so the next drag continues from it.
    /// Called from `onEnded`.
    func panEnded() {
        steadyPanOffset = panOffset
    }

    /// Multiplies the committed zoom level by `factor` and applies it immediately.
    /// Used by discrete zoom inputs (scroll wheel on macOS) that have no
    /// changed/ended gesture phases.
    func zoom(by factor: CGFloat) {
        steadyScale = Self.clampScale(steadyScale * factor)
        scale = steadyScale
    }

    /// Clamps a zoom level to the supported `0.25...4.0` range.
    private static func clampScale(_ value: CGFloat) -> CGFloat {
        max(0.25, min(4.0, value))
    }

    /// The entry that opens a node's document, or `nil` for a node with no document to open: one
    /// with no header, and a page node (#1799), whose header is its title and whose id names a page.
    func makeEntry(for nodeKey: String) -> DocumentBrowserEntry? {
        guard let meta = graph?.nodeMetadata[nodeKey], !meta.isPage,
              let header = meta.header else { return nil }
        return DocumentBrowserEntry(
            documentId: meta.documentId,
            volumeId: meta.volumeId,
            documentNumber: meta.documentNumber,
            header: header,
            dateline: meta.dateline,
            sourceNote: nil
        )
    }

    /// Returns the edge context text for the currently active node, if any.
    ///
    /// For inbound nodes the context is the text of the footnote in the source document
    /// that contained the `<ref>` pointing to the central document.
    /// For outbound nodes it is the text from the central document's footnote.
    /// For extended nodes, returns the context of any edge that connects to or from the node.
    /// Returns `nil` for groups, the central node, or edges without context.
    func contextForSelectedNode() -> String? {
        guard let key = resolvedNodeKey,
              let node = displayNodes.first(where: { $0.id == key }),
              !node.isCentral else { return nil }
        switch node.kind {
        case .inbound:
            return displayEdges.first(where: { $0.source == key && $0.target == centralKey })?.combinedContext
        case .outbound:
            return displayEdges.first(where: { $0.source == centralKey && $0.target == key })?.combinedContext
        case .extended:
            // Return context from any edge touching this node that has context available.
            return displayEdges.first(where: {
                ($0.source == key || $0.target == key) && !$0.contexts.isEmpty
            })?.combinedContext
        default:
            return nil
        }
    }

    // MARK: - What the graph saves (#1990)

    /// The brushed range the timeline draws within: `timelineBrushRange` while the timeline is drawn,
    /// and `nil` when no range is brushed or the network is drawn, which shows every date whatever range
    /// a timeline left brushed. The range the graph's saves hold their documents to.
    var drawnDateWindow: ClosedRange<TimeInterval>? {
        layoutMode == .timeline && timelineEligible ? timelineBrushRange : nil
    }

    /// What the graph's two saves take as it is drawn now, by the kit's rule
    /// (`CrossReferenceGraphDisplay.capture(nodes:edges:graph:dateValues:dateWindow:)`), or `nil` before
    /// a graph has loaded.
    ///
    /// Read over the graph as built (`baseDisplayNodes`), not the nodes it displays, some of which can be
    /// groups, with the dates the layout places them by and the range it draws within.
    func saveCapture() -> CrossReferenceGraphCapture? {
        guard let graph, !baseDisplayNodes.isEmpty else { return nil }
        return CrossReferenceGraphDisplay.capture(nodes: baseDisplayNodes, edges: baseDisplayEdges, graph: graph,
                                                  dateValues: nodeDateValues, dateWindow: drawnDateWindow)
    }

    /// A volume as the reader names one, "FRUS, 1969–1976, vol. I", as the graph of volumes does (the owner's answers 838 and
    /// 1006), one the catalog doesn't list included.
    func volumeName(of volumeId: String) -> String {
        CrossReferenceGraphDisplay.volumeName(volumeId, entry: catalogEntry(volumeId))
    }

    /// The central document as both saves name it: its volume and printed number, "FRUS, 1952–1954, vol. II, pt. 1,
    /// Doc. 16" (`CrossReferenceGraphCapture.documentLabel(volumeId:volumeName:documentId:documentNumber:)`).
    var saveDocumentLabel: String {
        CrossReferenceGraphCapture.documentLabel(volumeId: centralVolumeId, volumeName: volumeName(of: centralVolumeId),
                                                 documentId: centralDocumentId,
                                                 documentNumber: graph?.nodeMetadata[centralKey]?.documentNumber)
    }

    /// Returns the edge whose `id` matches `resolvedEdgeKey` (hovered, else pinned),
    /// or `nil` if no edge is active.
    func selectedEdge() -> DisplayEdge? {
        guard let key = resolvedEdgeKey else { return nil }
        return displayEdges.first { $0.id == key }
    }

    /// The aggregated edge that links `nodeKey` to the central document — the
    /// inbound edge first, then the outbound one, then (for extended nodes) any
    /// edge touching the node. Used by the reference list to show per-row
    /// context snippets and reference counts. Searches the graph's edges as built,
    /// so a row keeps its context while its document stands in a group.
    func primaryEdge(for nodeKey: String) -> DisplayEdge? {
        let edges = baseDisplayEdges.isEmpty ? displayEdges : baseDisplayEdges
        if let edge = edges.first(where: { $0.source == nodeKey && $0.target == centralKey }) {
            return edge
        }
        if let edge = edges.first(where: { $0.source == centralKey && $0.target == nodeKey }) {
            return edge
        }
        return edges.first { $0.source == nodeKey || $0.target == nodeKey }
    }

    // MARK: - Internal (accessible to tests)

    func rebuildDisplay() {
        guard let graph else {
            displayNodes = []; displayEdges = []; nodePositions = [:]
            baseDisplayNodes = []; baseDisplayEdges = []; listedNodes = []
            nodeDateLabels = [:]
            return
        }
        let built = CrossReferenceGraphDisplay.buildDisplayNodesAndEdges(
            graph: graph,
            centralKey: centralKey,
            downloadedVolumeIds: downloadedVolumeIds,
            volumeName: { self.volumeName(of: $0) }
        )
        // #837: the unit nodes hang off the document nodes the build kept, by citing document's key.
        let (nodes, edges) = CrossReferenceGraphDisplay.attachingUnits(unitsByDocument, to: built.nodes,
                                                                       edges: built.edges)
        baseDisplayNodes = nodes
        baseDisplayEdges = edges
        listedNodes = nodes.filter { !$0.isCentral && !$0.terminatesWalk }.sorted(by: Self.precedesInReferenceList)
        displayNodes = nodes
        displayEdges = edges
        nodeDateLabels = CrossReferenceGraphDisplay.buildDateLabels(for: nodes)
        nodeDateValues = CrossReferenceGraphDisplay.buildDateValues(for: nodes)

        // Chronology is the more meaningful default whenever the data supports it;
        // an explicit user choice (toolbar picker) is never overridden.
        if !userPickedLayoutMode {
            layoutMode = timelineEligible ? .timeline : .network
        }

        if canvasSize.width > 0 && canvasSize.height > 0 {
            rerunLayout(reduceMotion: true)
        }
    }

    // MARK: - Private layout

    /// The graph's timeline on this canvas, the documents that would lie on one another in groups by date.
    private func timelineDisplay(openKeys: Set<String>)
        -> (display: CrossReferenceGraphDisplay.GroupedDisplay, groupDateValues: [String: TimeInterval]) {
        CrossReferenceGraphDisplay.dateGroupedDisplay(
            nodes: baseDisplayNodes.isEmpty ? displayNodes : baseDisplayNodes,
            edges: baseDisplayEdges.isEmpty ? displayEdges : baseDisplayEdges,
            dateValues: nodeDateValues,
            canvasWidth: Double(canvasSize.width),
            canvasHeight: Double(canvasSize.height),
            openKeys: openKeys,
            domain: timelineBrushRange
        )
    }

    /// A timeline laid out on a sheet of one size.
    private struct TimelineSheet {
        /// Each node's place.
        let positions: [String: CGPoint]
        /// The axis's ticks, its height, and where its line ends.
        let ticks: [TimelineTick], axisY: CGFloat, axisEndX: CGFloat
        /// Whether the Undated band holds any node.
        let hasParkedNodes: Bool
        /// Whether every circle stands clear of the others at its own date.
        let isClear: Bool
    }

    /// The timeline on a sheet of a size, with its last step (row L190): each circle clear of the others, of the central
    /// document's label, of the sheet's top and of the axis, and at its own date (`GraphDiscs.stacked(…)`).
    ///
    /// The timeline's lanes are 58 points apart whatever stands in them. The one below the center put a circle behind the
    /// center's label, a date with more circles than lanes put one on another, and a canvas too low for three lanes had one past
    /// its top edge and one on its axis.
    /// - Parameters:
    ///   - display: What's drawn, some of it in groups.
    ///   - dates: Each node's date value, a group's included.
    ///   - size: The sheet's size.
    private func timelineSheet(of display: CrossReferenceGraphDisplay.GroupedDisplay, dates: [String: TimeInterval], size: CGSize) -> TimelineSheet {
        let laid = CrossReferenceGraphDisplay.timelineLayout(
            nodes: display.nodes, edges: display.edges, dateValues: dates, centralKey: centralKey,
            canvasWidth: Double(size.width), canvasHeight: Double(size.height), domain: timelineBrushRange
        )
        var positions = laid.positions.mapValues { CGPoint(x: $0.x, y: $0.y) }
        // The dated ones: the Undated band has a place of its own, clear of the last date.
        let nodes = display.nodes.filter { dates[$0.id] != nil && positions[$0.id] != nil }
        let radii = nodes.map(nodeRadius(for:)), central = nodes.firstIndex(where: \.isCentral)
        let margin = (radii.max() ?? 0) + GraphDiscs.gap
        let plate = central.flatMap { centralPlate(for: nodes[$0], in: positions) }
        // While every group is closed, the lowest circle has room for its name between it and the axis's years. The documents of
        // an opened one take that room too.
        let nameRoom: CGFloat = openedDocuments.isEmpty ? 24 : 0
        let stacked = GraphDiscs.stacked(
            nodes.map { positions[$0.id] ?? .zero }, radii: radii, pinned: central,
            crowd: Set(nodes.indices.filter { openedDocuments.contains(nodes[$0].id) }),
            between: margin...max(CGFloat(laid.axisY) - margin - 2 - nameRoom, margin), clearOf: plate)
        for (node, center) in zip(nodes, stacked.centers) { positions[node.id] = center }
        return TimelineSheet(positions: positions, ticks: laid.ticks, axisY: CGFloat(laid.axisY), axisEndX: CGFloat(laid.axisEndX),
                             hasParkedNodes: laid.hasParkedNodes, isClear: stacked.isClear)
    }

    /// The documents of the groups that are open on the timeline.
    private var openedDocuments: Set<String> = []

    /// The largest radius those are drawn at, which is less than their own only where not even the largest sheet has room for
    /// them (`rerunLayout(reduceMotion:)`).
    private var openedRadius = CGFloat.infinity

    private func rerunLayout(reduceMotion: Bool) {
        layoutTask?.cancel()
        isAnimatingLayout = false
        let openKeys = openGroupKeys.union(groupKeysOpenedByList)

        // Timeline mode: deterministic chronological placement, no settling
        // animation needed (and therefore Reduce Motion is trivially respected).
        // Same-date pileups are drawn in groups first (Session 162). Falls
        // through to the network layout when the data can't support chronology.
        if layoutMode == .timeline && timelineEligible {
            let (display, groupDateValues) = timelineDisplay(openKeys: openKeys)
            grouping = .none
            displayNodes = display.nodes
            displayEdges = display.edges
            let dates = nodeDateValues.merging(groupDateValues) { base, _ in base }
            // Where a date has more circles than the canvas has height for, as an opened group's documents can and as three
            // groups do on a low canvas, the timeline is on a larger sheet, shown whole. On the largest that can be, the
            // documents of an opened group are drawn smaller until each has its place.
            openedDocuments = display.openedDocuments
            openedRadius = .infinity
            var size = canvasSize
            var sheet = timelineSheet(of: display, dates: dates, size: size)
            for scale in [1.25, 1.5, 2, 2.5, 3, 3.5, 4] where !sheet.isClear {
                size = CGSize(width: canvasSize.width * scale, height: canvasSize.height * scale)
                sheet = timelineSheet(of: display, dates: dates, size: size)
            }
            for radius in [15, 12, 9] where !sheet.isClear && !openedDocuments.isEmpty {
                openedRadius = CGFloat(radius)
                sheet = timelineSheet(of: display, dates: dates, size: size)
            }
            timelineTicks          = sheet.ticks
            timelineAxisY          = sheet.axisY
            timelineAxisEndX       = sheet.axisEndX
            timelineHasParkedNodes = sheet.hasParkedNodes
            laidOut(on: size)
            publish(sheet.positions, of: display)
            return
        }

        // Tests (and any caller that seeds `displayNodes` directly) may not have
        // populated the base arrays; fall back to the current display set so a
        // relayout never silently empties the graph.
        let sourceNodes = baseDisplayNodes.isEmpty ? displayNodes : baseDisplayNodes
        let sourceEdges = baseDisplayEdges.isEmpty ? displayEdges : baseDisplayEdges
        grouping = CrossReferenceGraphDisplay.grouping(nodes: sourceNodes, edges: sourceEdges,
                                                       canvasWidth: Double(canvasRoom.width),
                                                       canvasHeight: Double(canvasRoom.height))
        let display = CrossReferenceGraphDisplay.groupedDisplay(nodes: sourceNodes, edges: sourceEdges, grouping: grouping,
                                                                openKeys: openKeys)
        let nodes = display.nodes, edges = display.edges, central = centralKey
        displayNodes = nodes
        displayEdges = edges
        openedDocuments = []
        timelineTicks = []
        timelineHasParkedNodes = false
        let size = Self.layoutSize(for: nodes.count, on: canvasSize)
        laidOut(on: size)

        // Use force-directed layout when the graph is large, or when it holds a node the
        // three-column `standardLayout` does not place: an extended (degree 2+) node, or an
        // archival unit or class (#2081), each of which would be invisible without this
        // override. Until L114 a network of 21 nodes or fewer at one hop drew no archival node:
        // `frus1952-54v02p1` d16 drew none of its four units there, where the timeline drew all four.
        // And when a column would run off the canvas (row L190), as ten references did on an iPhone,
        // or has a group in it, whose name of two or three lines has no room between two circles.
        let hasFarther = nodes.contains(where: Self.isFarther)
        let useForce = nodes.count > 21 || hasFarther || nodes.contains { $0.terminatesWalk || $0.group != nil }
            || !Self.columnsFit(nodes, canvasSize: size)
        if !useForce {
            publish(Self.standardLayout(nodes: nodes, centralKey: central, canvasSize: size), of: display)
            return
        }

        // Past one hop only the line that leads each circle back to the center pulls.
        let leads = hasFarther ? CrossReferenceGraphDisplay.leads(nodes: nodes, edges: edges, centralKey: central) : [:]
        let pulling = leads.isEmpty ? edges : nodes.compactMap { node in
            leads[node.id].map { DisplayEdge(source: node.id, target: $0, referenceType: .footnote, context: nil) }
        }
        let weights = nodes.map { hasFarther ? Self.networkWeight(for: $0.kind) : Self.layoutWeight(for: $0.kind) }
        let initial = leads.isEmpty
            ? Self.initialPositions(nodes: nodes, centralKey: central, canvasSize: size)
            : Self.startingPositions(nodes: nodes, leads: leads, centralKey: central, canvasSize: size)

        let total = Self.layoutIterations
        if reduceMotion {
            publish(settled(Self.forceDirectedLayout(
                nodes: nodes, edges: pulling,
                initialPositions: initial,
                centralKey: central, canvasSize: size, iterations: total, weights: weights
            )), of: display)
            return
        }

        // Animated settling: run in batches, yielding to the main thread each frame. The batches
        // take the one cooling schedule's steps in order (#1764), so the last frame is the layout
        // Reduce Motion draws at once.
        publish(initial, of: display)
        isAnimatingLayout = true
        layoutTask = Task { [weak self] in
            var current = initial
            let batches = CrossReferenceGraphViewModel.layoutBatches
            let perBatch = total / batches
            for batch in 0..<batches {
                guard !Task.isCancelled else { return }
                current = CrossReferenceGraphViewModel.forceDirectedLayout(
                    nodes: nodes, edges: pulling,
                    initialPositions: current,
                    centralKey: central, canvasSize: size, iterations: perBatch,
                    startingAt: batch * perBatch, of: total, weights: weights
                )
                guard let self, !Task.isCancelled else { return }
                if batch == batches - 1 {
                    // The last pass comes with the flag that lets the labels in, in one change, so
                    // they're placed once (#1434).
                    self.publish(self.settled(current), of: display)
                    self.isAnimatingLayout = false
                } else {
                    self.nodePositions = current
                }
                try? await Task.sleep(for: .milliseconds(16))
            }
        }
    }

    /// Takes a layout's positions, with what follows from them: how far each circle takes a touch, and, for a graph in groups, what
    /// the line over it counts and which edges keep their strength.
    private func publish(_ positions: [String: CGPoint], of display: CrossReferenceGraphDisplay.GroupedDisplay) {
        nodePositions = positions
        let placed = display.nodes.filter { positions[$0.id] != nil }
        let radii = GraphDiscs.touchRadii(placed.map { positions[$0.id] ?? .zero }, radii: placed.map(nodeRadius(for:)),
                                          reach: FRUSTheme.graphNodeHitAreaDiameter / 2)
        nodeTouchRadii = Dictionary(zip(placed.map(\.id), radii), uniquingKeysWith: { first, _ in first })
        hasOpenGroups = !display.openGroups.isEmpty
        guard display.isInGroups else {
            countsInGroups = nil
            leadingEdgeIds = nil
            return
        }
        var documents = 0, pages = 0
        for node in placed where !node.terminatesWalk {
            if let group = node.group {
                documents += group.documentCount
                pages += group.pageCount
            } else if node.isPageNode {
                pages += 1
            } else {
                documents += 1
            }
        }
        countsInGroups = (documents, pages)
        let leads = CrossReferenceGraphDisplay.leads(nodes: placed, edges: display.edges, centralKey: centralKey)
        leadingEdgeIds = Set(leads.flatMap { ["\($0.key)->\($0.value)", "\($0.value)->\($0.key)"] })
    }

    /// How far from its center each node takes a tap, a click or the pointer, as the last layout left it
    /// (`GraphDiscs.touchRadii(_:radii:reach:)`).
    private(set) var nodeTouchRadii: [String: CGFloat] = [:]

    /// A settled network with its last step: any two circles closer than 2 points moved apart, and all of them clear of the
    /// central document's label (`GraphDiscs.parted(_:radii:pinned:within:clearOf:)`).
    private func settled(_ positions: [String: CGPoint]) -> [String: CGPoint] {
        let nodes = displayNodes.filter { positions[$0.id] != nil }
        let bounds = CGRect(origin: .zero, size: layoutSize).insetBy(dx: Self.layoutPad, dy: Self.layoutPad)
        guard bounds.width > 0, bounds.height > 0 else { return positions }
        let central = nodes.firstIndex(where: \.isCentral)
        let parted = GraphDiscs.parted(nodes.map { positions[$0.id] ?? .zero }, radii: nodes.map(nodeRadius(for:)), pinned: central,
                                       within: bounds, clearOf: central.flatMap { centralPlate(for: nodes[$0], in: positions) })
        return Dictionary(zip(nodes.map(\.id), parted), uniquingKeysWith: { first, _ in first })
    }

    /// The plate the canvas draws the central document's label on, before there's a canvas to measure the label on.
    private func centralPlate(for node: DisplayNode, in positions: [String: CGPoint]) -> CGRect? {
        guard let center = positions[node.id] else { return nil }
        let lines = Self.labelLines(for: node) + [nodeDateLabels[node.id]].compactMap { $0 }
        guard !lines.isEmpty else { return nil }
        let hasDate = nodeDateLabels[node.id] != nil
        let size = GraphTextMeasure.size(of: lines.enumerated().map { index, line in
            (line, Self.labelPointSize(isCentral: true) - (hasDate && index == lines.count - 1 ? 1 : 0), false)
        })
        let request = GraphLabelRequest(id: node.id, center: center, radius: nodeRadius(for: node), size: size)
        return GraphNodeLabels.plateRect(behind: GraphNodeLabels.labelRect(for: request))
    }

    // MARK: - Labels

    /// The size a node's label is drawn at, its date or its count a point smaller.
    nonisolated static func labelPointSize(isCentral: Bool) -> CGFloat { isCentral ? 10 : 8 }

    /// The lines of a node's label above its date: a group's name and its count, a page's number (#1799), a document's number, or
    /// its title cut by `GraphNodeLabels.shortLabel(_:limit:)`, or for a document the device holds nothing of, the number its id
    /// spells. None for an archival unit or a class, whose names are in their VoiceOver labels and panels.
    nonisolated static func labelLines(for node: DisplayNode) -> [String] {
        if let group = node.group { return group.labelLines() }
        guard let documentId = node.documentId else { return [] }
        func numbered(_ number: String) -> [String] {
            [String(format: String(localized: "graph.node.docNumber %@", defaultValue: "Doc. %@"), number)]
        }
        if let page = node.metadata?.citedPage {
            // A page the index left on its volume (#1799), named as a document is by its
            // number; the panel's title names the volume too.
            return [String(format: String(localized: "graph.node.page %lld", defaultValue: "p. %lld"), Int64(page))]
        }
        if let page = FRUSURLScheme.romanPage(ofAnchor: documentId.lowercased()) {
            // A page of the front matter, by the numeral the volume prints on it (row L209).
            return [String(format: String(localized: "graph.node.page.roman %@", defaultValue: "p. %@"), PageLink.romanNumeral(page))]
        }
        if let number = node.metadata?.documentNumber { return numbered(number) }
        if let header = node.metadata?.header?.trimmingCharacters(in: .whitespaces), !header.isEmpty {
            return [GraphNodeLabels.shortLabel(header, limit: 20)]
        }
        return CitableDocumentNumber.fromDocumentId(documentId).map(numbered) ?? []
    }

    // MARK: - Layout algorithms (nonisolated static for testability)

    /// Whether a node is one of the central document's own references, or a group of them.
    nonisolated static func isDirect(_ node: DisplayNode) -> Bool { isInbound(node) || isOutbound(node) }

    /// Whether a node cites the central document, or stands for documents that do.
    nonisolated static func isInbound(_ node: DisplayNode) -> Bool {
        if case .inbound = node.kind { return true }
        return node.group?.relation == .inbound
    }

    /// Whether the central document cites a node, or documents it stands for.
    nonisolated static func isOutbound(_ node: DisplayNode) -> Bool {
        if case .outbound = node.kind { return true }
        return node.group?.relation == .outbound
    }

    /// Whether a node is two hops out or more, or stands for documents that are.
    nonisolated static func isFarther(_ node: DisplayNode) -> Bool {
        if case .extended = node.kind { return true }
        return node.group?.relation == .extended
    }

    /// The least space between two nodes of a column.
    nonisolated static let columnSpacing: CGFloat = 60

    /// Whether the three columns of `standardLayout` fit a canvas. Its columns keep `columnSpacing` however low the canvas is, so
    /// until row L190 ten references on one side ran off an iPhone's at both ends.
    nonisolated static func columnsFit(_ nodes: [DisplayNode], canvasSize: CGSize) -> Bool {
        let longest = max(nodes.count(where: isInbound), nodes.count(where: isOutbound))
        return CGFloat(max(longest - 1, 0)) * columnSpacing <= canvasSize.height - 2 * layoutPad
    }

    /// The size of the sheet a network of `circles` nodes is laid out on: the canvas's where each has the room to stand by itself
    /// (`CrossReferenceGraphDisplay.roomToStandAlone`), and otherwise a larger one of the same shape on which each does, up to the
    /// four times that the graph can be zoomed out.
    nonisolated static func layoutSize(for circles: Int, on canvas: CGSize) -> CGSize {
        let side = CGFloat(CrossReferenceGraphDisplay.roomToStandAlone)
        let room = max(canvas.width - 2 * layoutPad, 1) * max(canvas.height - 2 * layoutPad, 1)
        let scale = min(max((CGFloat(circles) * side * side / room).squareRoot(), 1), 4)
        return CGSize(width: canvas.width * scale, height: canvas.height * scale)
    }

    /// Three-column static layout for graphs of 21 nodes or fewer at one hop with no archival node.
    /// Inbound nodes fill the left column, outbound the right, central is centred.
    /// Minimum 60 pt vertical separation is enforced between nodes in each column.
    /// It places no other kind of node, so `rerunLayout` takes the force-directed layout for a
    /// graph that holds an extended node, a unit or a central-file class (#2081), and for one in
    /// groups or whose columns don't fit the canvas (`columnsFit(_:canvasSize:)`).
    static func standardLayout(
        nodes: [DisplayNode],
        centralKey: String,
        canvasSize: CGSize
    ) -> [String: CGPoint] {
        var positions: [String: CGPoint] = [:]
        let cx = canvasSize.width / 2, cy = canvasSize.height / 2
        positions[centralKey] = CGPoint(x: cx, y: cy)

        let inbound  = nodes.filter(isInbound)
        let outbound = nodes.filter(isOutbound)
        let minSep = columnSpacing

        func placeColumn(_ col: [DisplayNode], x: CGFloat) {
            guard !col.isEmpty else { return }
            if col.count == 1 {
                positions[col[0].id] = CGPoint(x: x, y: cy)
                return
            }
            let step = max(minSep, (canvasSize.height - 60) / CGFloat(col.count + 1))
            let totalH = step * CGFloat(col.count - 1)
            let startY = cy - totalH / 2
            for (i, node) in col.enumerated() {
                positions[node.id] = CGPoint(x: x, y: startY + CGFloat(i) * step)
            }
        }

        placeColumn(inbound,  x: canvasSize.width / 4)
        placeColumn(outbound, x: canvasSize.width * 3 / 4)
        return positions
    }

    /// Distributes nodes on a circle around the centre as starting positions
    /// for the force-directed solver.
    static func initialPositions(
        nodes: [DisplayNode],
        centralKey: String,
        canvasSize: CGSize
    ) -> [String: CGPoint] {
        var positions: [String: CGPoint] = [:]
        let cx = canvasSize.width / 2, cy = canvasSize.height / 2
        let r = min(canvasSize.width, canvasSize.height) * 0.35
        positions[centralKey] = CGPoint(x: cx, y: cy)
        let others = nodes.filter { $0.id != centralKey }
        for (i, node) in others.enumerated() {
            let angle = 2 * Double.pi * Double(i) / Double(max(others.count, 1))
            positions[node.id] = CGPoint(
                x: cx + r * CGFloat(cos(angle)),
                y: cy + r * CGFloat(sin(angle))
            )
        }
        return positions
    }

    /// Where a network's nodes start past one hop: out from the central document along the lines that lead back to it, each step
    /// farther out, and each node in the middle of a slice as wide as what hangs from it needs (row L190).
    ///
    /// Starting in a circle in the order of their keys, as one hop does, nodes that hang together started apart, and the lines
    /// between them crossed for good: twice as many of the lines that lead back as with this start, over 161 layouts of 95
    /// graphs of the series (measured 2026-12-29).
    ///
    /// - Parameters:
    ///   - nodes: The nodes to place.
    ///   - leads: The node each one leads to (`CrossReferenceGraphDisplay.leads(nodes:edges:centralKey:)`).
    ///   - centralKey: The central document's key.
    ///   - canvasSize: The canvas.
    /// - Returns: Every node's start. One that leads nowhere starts at the edge of the circle.
    static func startingPositions(nodes: [DisplayNode], leads: [String: String], centralKey: String,
                                  canvasSize: CGSize) -> [String: CGPoint] {
        var hanging: [String: [String]] = [:]
        for node in nodes { if let lead = leads[node.id] { hanging[lead, default: []].append(node.id) } }
        var ends: [String: Int] = [:], deepest = 1
        /// How many nodes with nothing hanging from them lie beyond `key`, itself counted where it's one.
        func countEnds(_ key: String, depth: Int) -> Int {
            deepest = max(deepest, depth)
            let count = max((hanging[key] ?? []).reduce(0) { $0 + countEnds($1, depth: depth + 1) }, 1)
            ends[key] = count
            return count
        }
        let total = CGFloat(countEnds(centralKey, depth: 0))
        let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
        let reach = min(canvasSize.width, canvasSize.height) * 0.425
        var positions = [centralKey: center]
        func place(_ key: String, from start: CGFloat, depth: Int) {
            var start = start
            for node in hanging[key] ?? [] {
                let slice = CGFloat(ends[node] ?? 1)
                let angle = 2 * .pi * (start + slice / 2) / total, distance = reach * CGFloat(depth) / CGFloat(deepest)
                positions[node] = CGPoint(x: center.x + distance * cos(angle), y: center.y + distance * sin(angle))
                place(node, from: start, depth: depth + 1)
                start += slice
            }
        }
        place(centralKey, from: 0, depth: 1)
        let loose = nodes.filter { positions[$0.id] == nil }
        for (index, node) in loose.enumerated() {
            let angle = 2 * CGFloat.pi * CGFloat(index) / CGFloat(loose.count)
            positions[node.id] = CGPoint(x: center.x + reach * cos(angle), y: center.y + reach * sin(angle))
        }
        return positions
    }

    /// How many steps the network layout takes to settle: all at once under Reduce Motion, or in
    /// `layoutBatches` batches published a frame apart.
    nonisolated static let layoutIterations = 200

    /// How many batches an animated network layout publishes, each `layoutIterations / layoutBatches`
    /// steps of the same cooling schedule, so its last frame is the layout Reduce Motion draws at once.
    nonisolated static let layoutBatches = 10

    /// The space the network layout keeps between a node's centre and the canvas's edge.
    nonisolated static let layoutPad = CGFloat(CrossReferenceGraphDisplay.networkMargin)

    /// The longest ideal distance the network layout gives two nodes (#1764), however much canvas
    /// each node's share of it is. See `forceDirectedLayout`'s *The model*.
    nonisolated static let layoutMaximumDistance: CGFloat = 100

    /// How strongly the canvas's edges repel a node in the network layout, against a node of weight 1
    /// at the same distance (#1764). See `forceDirectedLayout`'s *The canvas's edges*.
    nonisolated static let layoutEdgeRepulsion: CGFloat = 0.5

    /// How much the central document and its direct references weigh in the network layout's
    /// repulsion, against 1 for every other node (#1764). See ``layoutWeight(for:)``.
    nonisolated static let directReferenceWeight: CGFloat = 4

    /// A node's weight in the repulsion of a network at one hop (#1764): ``directReferenceWeight`` for the
    /// central document and the documents and groups it cites or is cited by, which are what
    /// the graph is drawn around, and 1 for every other: an archival unit, a central-file class, or a node farther out.
    /// - Parameter kind: The node's kind.
    /// - Returns: The weight.
    nonisolated static func layoutWeight(for kind: DisplayNode.Kind) -> CGFloat {
        switch kind {
        case .central, .inbound, .outbound: return directReferenceWeight
        case .group(let group): return group.relation == .extended ? 1 : directReferenceWeight
        case .extended, .unit, .centralFileClass: return 1
        }
    }

    /// A node's weight in the repulsion of a network past one hop (row L190), where only the line that leads each circle back to
    /// the center pulls: 5 for the central document and its direct references, 2.5 for a document farther out, more for a group
    /// of them the more it holds, since its circle is larger and its label has three lines, and 2 for an archival node, which
    /// has no label.
    ///
    /// Chosen from 24 sets by the names they leave room for (measured 2026-12-29 over 95 graphs of the series, on an iPhone's
    /// canvas, the Mac's window and an iPad's). Of the graphs drawn whole, 82 names in 100 fit, and 95 of 100 direct references'.
    /// As #1764 placed them it was 73 and 97, with one circle in ten touching another. Of those in groups, it's 86 and 97.
    /// - Parameter kind: The node's kind.
    /// - Returns: The weight.
    nonisolated static func networkWeight(for kind: DisplayNode.Kind) -> CGFloat {
        switch kind {
        case .central, .inbound, .outbound: return 5
        case .group(let group): return group.relation == .extended ? 2.5 + log2(CGFloat(max(group.count, 1))) / 3 : 5
        case .extended: return 2.5
        case .unit, .centralFileClass: return 2
        }
    }

    /// The network layout: Fruchterman–Reingold, with its repulsion cut off at twice the ideal
    /// distance (#1764).
    ///
    /// **The model.** The ideal distance between nodes is `k = √(area / n)`, the side of each node's
    /// share of the canvas inside `layoutPad`, so a large graph settles to fill the canvas rather
    /// than outgrow it, and at most `layoutMaximumDistance`, so a small one does not spread to its
    /// edges: at three hops the Long Telegram (`frus1946v06` d475) has 37 nodes, a share 156 pt on a
    /// side, and uncapped it put 15 at an edge where the old layout put 8; capped at 100, tried with
    /// 160, 120 and 80, and with the edges' repulsion below, it puts none there and draws 31 of its
    /// 35 labels (measured in a harness port of this layout and of `GraphNodeLabels`, which gives
    /// d16's figures below exactly). Every edge attracts with `d² / k`. Two nodes of weights `wᵢ` and `wⱼ`
    /// (``layoutWeight(for:)``) repel with `k′² wᵢwⱼ / d` while closer than `2k′√(wᵢwⱼ)`, where
    /// `k′ = k / w̄` and `w̄` is the mean weight, so a graph whose nodes all weigh the same is laid
    /// out as plain Fruchterman–Reingold would lay it out. Each step moves a node along its net force
    /// by at most the temperature, which cools linearly from a tenth of the canvas's shorter side to
    /// nothing over `totalIterations`, so the layout comes to rest. The central node stays pinned at
    /// the centre.
    ///
    /// **What it replaced.** Until #1764 the layout was a damped spring–repulsion simulation with
    /// fixed constants (a 120 pt rest length, repulsion `5000 / d²` between all pairs), clamped to
    /// the canvas with the velocity left running into the wall. A graph of a few dozen nodes fitted;
    /// `frus1952-54v02p1` d16 at three hops has 247 since A17's archival nodes and A18b's pages: 155
    /// documents three hops out, 72 archival units, 9 central-file classes, and 152 of the 247 with
    /// one edge. All-pairs repulsion drove those leaves out to the clamp, the clamp caught each one
    /// where both its coordinates ran out, and two nodes on one point repel in no direction, so they
    /// never parted. Measured on S1's index at the iPad capture's 1055 × 861 pt canvas, in three
    /// orders of the graph's archival nodes (two launches', and the order `rebuildDisplay()` now
    /// fixes), 173 to 185 of the 247 settled in four stacks of up to 52 on the canvas's corners,
    /// drawn as four dark-ringed "hubs" with every edge running to them; 189 or 196 were at an edge,
    /// and 3,781 to 4,256 pairs of discs overlapped. This layout settles it, in the order
    /// `rebuildDisplay()` now fixes, with none at an edge and one overlapping pair, the closest two
    /// 19.5 pt apart. NSC 68 (`frus1950v01` d85) at three hops has 1,259 nodes: the old layout put
    /// 1,225 at an edge, 1,211 of them in four corner stacks of up to 337, and this one, measured in
    /// a harness port of it, puts none at an edge, though 1,259 discs on that canvas cannot all keep
    /// apart.
    ///
    /// **The cutoff** is the grid variant of Fruchterman and Reingold's own paper. Without it, the
    /// same model settled 175 of d16's nodes on the canvas's edges, if none in a stack: every node's
    /// repulsion reaches every leaf, whose one edge cannot hold it against them all. A pull towards
    /// the centre, tried with it, kept every node off the edges and crowded the middle instead.
    ///
    /// **The weights** give the central document's own references room for their labels. With every
    /// node weighing the same, d16's ten references settled in a knot around it, every one of their
    /// labels crowded out by a neighbour's disc (`GraphNodeLabels` keeps a label clear of every
    /// disc), and the labels that fitted were three hops out. Weighing them and the centre 4, chosen
    /// on that graph from 2 to 8, labels 7 of the 10 at the capture's canvas, where 24 labels are
    /// placed in all, and all 10 at the iPad's full width (the harness port). A node's degree as its weight, as
    /// ForceAtlas2 weighs it, labelled more but lined the canvas's edges with leaves.
    ///
    /// **The canvas's edges** repel a node within `2k′` of one, with `k′² / 2d` from the nearest
    /// point on it (`layoutEdgeRepulsion`), so the leaves pushed out of a large graph settle short of
    /// the edge rather than in a row along it, where the clamp held them with their discs
    /// overlapping. d16 at three hops put 19 nodes on the edges of the capture's 1055 × 861 pt canvas
    /// without it, and 33 in rows along the top and bottom of the iPad's full width, 1376 × 860; with
    /// it, none at either. Strengths of 1 and 2 cleared the edges too and labelled fewer.
    ///
    /// **Coincident nodes** are pushed apart along a direction fixed by their pair, so two nodes
    /// that land on one point (two leaves clamped at one corner) separate, where `dx / d` and
    /// `dy / d` alone are both zero, and the result stays the same from run to run.
    ///
    /// - Parameters:
    ///   - nodes: The nodes to place.
    ///   - edges: The edges that attract their ends; an edge to a node not in `nodes` is ignored.
    ///   - initialPositions: Where each node starts; a node with none starts at the centre.
    ///   - centralKey: The node pinned at the canvas's centre.
    ///   - canvasSize: The canvas, whose edges inset by `layoutPad` bound every node.
    ///   - iterations: How many steps to take.
    ///   - firstIteration: The step of the cooling schedule to start from, for an animated layout's
    ///     later batches.
    ///   - totalIterations: The schedule's length, `iterations` when `nil`. Batches that take a
    ///     schedule's steps in order end where one call taking all of them would.
    ///   - weights: Each node's weight in the repulsion, in the order of `nodes`; those of one hop when `nil`
    ///     (``layoutWeight(for:)``).
    /// - Returns: Every node's position.
    static func forceDirectedLayout(
        nodes: [DisplayNode],
        edges: [DisplayEdge],
        initialPositions: [String: CGPoint],
        centralKey: String,
        canvasSize: CGSize,
        iterations: Int,
        startingAt firstIteration: Int = 0,
        of totalIterations: Int? = nil,
        weights: [CGFloat]? = nil
    ) -> [String: CGPoint] {
        let count = nodes.count
        guard count > 0 else { return [:] }
        let schedule = CGFloat(max(totalIterations ?? iterations, 1))
        let pad = layoutPad
        let minX = pad, maxX = max(canvasSize.width - pad, pad)
        let minY = pad, maxY = max(canvasSize.height - pad, pad)
        let k = min((max(maxX - minX, 1) * max(maxY - minY, 1) / CGFloat(count)).squareRoot(),
                    layoutMaximumDistance)
        let weights = weights ?? nodes.map { layoutWeight(for: $0.kind) }
        let repulsionK = k / (weights.reduce(0, +) / CGFloat(count))
        let repulsionKSquared = repulsionK * repulsionK
        let startTemperature = min(maxX - minX, maxY - minY) / 10

        // Arrays by index: the step is all pairs, and a dictionary lookup per pair cost seconds.
        let ids = nodes.map(\.id)
        let index = Dictionary(ids.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
        let centre = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
        var x = ids.map { initialPositions[$0]?.x ?? centre.x }
        var y = ids.map { initialPositions[$0]?.y ?? centre.y }
        let pinned = index[centralKey]
        let springs: [(Int, Int)] = edges.compactMap { edge in
            guard let a = index[edge.source], let b = index[edge.target], a != b else { return nil }
            return (a, b)
        }
        var forceX = [CGFloat](repeating: 0, count: count)
        var forceY = [CGFloat](repeating: 0, count: count)
        /// The push away from one edge on a node `gap` points from it, nothing beyond `2k′`.
        func edgeRepulsion(_ gap: CGFloat) -> CGFloat {
            let d = max(gap, 0.5)
            return d < 2 * repulsionK ? layoutEdgeRepulsion * repulsionKSquared / d : 0
        }

        for step in firstIteration..<(firstIteration + max(iterations, 0)) {
            let temperature = startTemperature * max(0, 1 - CGFloat(step) / schedule)
            for i in 0..<count { forceX[i] = 0; forceY[i] = 0 }

            // Repulsion between every pair within reach, which grows with the pair's weight.
            for i in 0..<count {
                for j in (i + 1)..<count {
                    let weight = weights[i] * weights[j]
                    var dx = x[i] - x[j], dy = y[i] - y[j]
                    var d = (dx * dx + dy * dy).squareRoot()
                    if d < 0.01 {
                        // A direction fixed by the pair: the golden angle times a number of its own.
                        let angle = (CGFloat(i * count + j) * 2.399_963_229_728_653)
                            .truncatingRemainder(dividingBy: 2 * .pi)
                        dx = cos(angle) * 0.01; dy = sin(angle) * 0.01; d = 0.01
                    }
                    guard d < 2 * repulsionK * weight.squareRoot() else { continue }
                    let f = repulsionKSquared * weight / d
                    let fx = dx / d * f, fy = dy / d * f
                    forceX[i] += fx; forceY[i] += fy
                    forceX[j] -= fx; forceY[j] -= fy
                }
            }

            // Attraction along every edge.
            for (a, b) in springs {
                let dx = x[a] - x[b], dy = y[a] - y[b]
                let d = max((dx * dx + dy * dy).squareRoot(), 0.01)
                let f = d * d / k
                let fx = dx / d * f, fy = dy / d * f
                forceX[a] -= fx; forceY[a] -= fy
                forceX[b] += fx; forceY[b] += fy
            }

            // The canvas's edges, each repelling a node from its nearest point on it.
            for i in 0..<count {
                let gaps = (x[i] - minX, maxX - x[i], y[i] - minY, maxY - y[i])
                forceX[i] += edgeRepulsion(gaps.0) - edgeRepulsion(gaps.1)
                forceY[i] += edgeRepulsion(gaps.2) - edgeRepulsion(gaps.3)
            }

            // Each node moves along its force by at most the temperature, inside the canvas.
            for i in 0..<count where i != pinned {
                let length = (forceX[i] * forceX[i] + forceY[i] * forceY[i]).squareRoot()
                guard length > 0 else { continue }
                let scale = min(length, temperature) / length
                x[i] = min(maxX, max(minX, x[i] + forceX[i] * scale))
                y[i] = min(maxY, max(minY, y[i] + forceY[i] * scale))
            }
        }

        var positions: [String: CGPoint] = [:]
        for (i, id) in ids.enumerated() { positions[id] = CGPoint(x: x[i], y: y[i]) }
        return positions
    }

    // MARK: - Reference list order (#1764)

    /// Whether `a` comes before `b` in a section of the reference list, and in the graph's VoiceOver
    /// list: the kit's ``CrossReferenceGraphDisplay/precedesInReferenceList(_:_:)``, under the name the
    /// view, the reference list and ``labelPriority(nodes:connectionCounts:selectedKey:focusKeys:)`` call.
    nonisolated static func precedesInReferenceList(_ a: DisplayNode, _ b: DisplayNode) -> Bool {
        CrossReferenceGraphDisplay.precedesInReferenceList(a, b)
    }
}
