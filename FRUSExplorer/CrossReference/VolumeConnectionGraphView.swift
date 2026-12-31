// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - VolumeConnectionGraphViewModel

/// ViewModel for the per-volume cross-reference ego graph.
///
/// Loads inbound and outbound cross-volume reference counts for `centralVolumeId`
/// from `CrossReferenceStore.volumeEgoGraph(forVolumeId:)`, then runs a pinned
/// spring-repulsion layout — the central volume node is fixed at the canvas centre
/// while partner volume nodes settle around it. Its last step parts any two circles
/// that still lie on each other (`settled(_:)`, #2436).
///
/// ## Navigation
/// Tapping a partner node opens an info panel with a reference count breakdown and
/// an "Explore connections" button that recenters the graph on that volume. A history
/// stack supports back-navigation. Both move `centralVolumeId` and nothing else, so a host that
/// names the graph reads it from here: the Mac Cross-Reference Graph window keeps this view model
/// in its stage and titles the stage through `centreTitle(in:)` (#1500).
///
/// ## Node colour coding
/// The colors of a document's graph, which each kind of color blindness tells apart (#2438), and a key under the graph says what
/// they mean (`VolumeConnectionKey`):
/// - Central volume: accent colour
/// - Blue: the volume cites the one at the center
/// - Orange: the one at the center cites it
/// - Half of each: both
///
/// ## Hover and selection (#1383)
/// A click or tap pins a partner (`selectedPartnerId`, written only by `toggleSelection(_:)`
/// and `clearSelection()`); on macOS the pointer previews one (`hoveredPartnerId`, written by
/// `hoverChanged(_:hovering:)`). The info panel and the node emphasis read
/// `displayedPartnerId` — the same rules as `PersonCoMentionGraphViewModel`. `clearSelection()`
/// drops both: `load` calls it, so Explore connections and Back open with an empty panel, and so
/// does a click on the Mac's empty canvas (#1471).
///
/// Version history:
///   1.0 — Corpus-wide free-layout graph
///   2.0 — Redesigned as per-volume ego graph with pinned centre and navigation history
///   2.1 — #1383: hover (`hoveredPartnerId`) separated from the clicked selection, which only
///          `toggleSelection(_:)` writes; `displayedPartnerId` and `isPreviewingHover`
///   2.2 — #1384: the label rules the canvas places through `GraphNodeLabels` — `labelLimit`,
///          `labelPriority`, `label(for:)`, `labelRequests(sizes:)` — and `nodeRadius(for:)`, the
///          disc radius the canvas draws and the placement keeps clear of
///   2.3 — #1471: `clearSelection()`, which `load` and a click on the Mac's empty canvas call;
///          #1500: `centreTitle(in:)`, the title the Mac window names the graph by
///   2.4 — #1434: `isLayoutSettling`, set while an animated layout runs and cleared by its last pass
///   2.5 — 2026-12-23 (row L176, the owner's answer 838): a volume goes by its name, "FRUS, 1943, vol. I", in the panel
///          and to VoiceOver, and by "1943, vol. I" on the canvas, where each was its id (`name(of:)`, `labelLines(for:)`)
///   2.6 — 2026-12-29 (row L190, #2436, #2439; the owner's answers 1005 to 1007): the layout's last step moves apart any two
///          circles that lie on each other, and draws them smaller where they couldn't all keep apart; a circle takes a touch
///          up to its neighbors and never over one; a volume the catalog doesn't list has a name; and VoiceOver says how often
///          each volume cites the one at the center and is cited by it. `volumeAt(point:)`, which nothing called, is gone
@Observable
@MainActor
final class VolumeConnectionGraphViewModel {

    // MARK: - Data

    private(set) var centralVolumeId: String
    var inboundEdges:  [VolumeConnectionEdge] = []
    var outboundEdges: [VolumeConnectionEdge] = []
    var isLoading = false
    var error: String? = nil

    // MARK: - Navigation

    private(set) var history: [String] = []

    // MARK: - Interaction

    /// The partner volume the reader pinned by clicking (macOS) or tapping (iOS) its node. Only
    /// `toggleSelection(_:)` and `clearSelection()` write it — never the pointer (#1383).
    private(set) var selectedPartnerId: String? = nil

    /// The partner node under the pointer (macOS hover; never set on iOS). Transient:
    /// `hoverChanged(_:hovering:)` sets and clears it, and a click on a node, a click on empty
    /// canvas and a reload drop it.
    private(set) var hoveredPartnerId: String? = nil

    /// The partner the info panel and the node emphasis show: the hovered one while the pointer
    /// is over a node, otherwise the pinned one (#1383). The precedence, and why a click is never
    /// masked by it, are `PersonCoMentionGraphViewModel.displayedPartnerId`'s.
    var displayedPartnerId: String? { hoveredPartnerId ?? selectedPartnerId }

    /// Whether the info panel shows a hover preview rather than the pinned volume (#1383).
    ///
    /// This graph's panel floats over the canvas, unlike the co-mention graph's dock, so a preview
    /// can appear over the very node being hovered. The view stops a previewing panel from taking
    /// the pointer, so it cannot come between the pointer and that node — which, if SwiftUI then
    /// reported the node's exit, would close the preview and reopen it as the pointer re-entered.
    /// A pinned panel still takes the pointer, or its Explore button could not be clicked.
    var isPreviewingHover: Bool { hoveredPartnerId != nil && hoveredPartnerId != selectedPartnerId }

    /// The pointer entered (`hovering`) or left a partner node's hit area (#1383). Entry previews
    /// the node; exit clears the preview only while it still names this node, so an exit that
    /// arrives after an overlapping neighbour's entry keeps the neighbour's preview. Never writes
    /// the selection.
    /// - Parameters:
    ///   - volumeId: The partner volume whose hit area the pointer entered or left.
    ///   - hovering: `true` on entry, `false` on exit.
    func hoverChanged(_ volumeId: String, hovering: Bool) {
        if hovering {
            hoveredPartnerId = volumeId
        } else if hoveredPartnerId == volumeId {
            hoveredPartnerId = nil
        }
    }

    /// A click or tap on a partner node: pins it, or unpins it when it is the pinned one (#1383).
    /// It also drops the hover preview, so the panel shows what the click did at once.
    /// - Parameter volumeId: The partner volume clicked.
    func toggleSelection(_ volumeId: String) {
        selectedPartnerId = (selectedPartnerId == volumeId) ? nil : volumeId
        hoveredPartnerId = nil
    }

    /// Drops the pinned volume and any hover preview, so the info panel closes (#1471). A click on
    /// the Mac's empty canvas calls it, which before #1471 nothing did: a pinned panel closed only
    /// on a second click on the same disc. `load` calls it too, so Explore connections and Back —
    /// both of which reload — never open a new centre with a volume in the panel.
    func clearSelection() {
        selectedPartnerId = nil
        hoveredPartnerId = nil
    }

    /// Pinch-to-zoom magnification applied to the canvas; `1.0` is neutral.
    /// Holds `steadyScale × gestureValue` during a pinch (see `magnificationChanged(_:)`).
    var scale: CGFloat    = 1.0

    /// Pan translation applied to the canvas; `.zero` is neutral.
    /// Holds `steadyPanOffset + gestureTranslation` during a drag (see `panChanged(_:)`).
    var panOffset: CGSize = .zero

    /// Committed zoom level carried between magnification gestures, so consecutive
    /// pinches accumulate instead of snapping back to the 1.0 baseline.
    private(set) var steadyScale: CGFloat = 1.0

    /// Committed pan offset carried between drag gestures.
    private(set) var steadyPanOffset: CGSize = .zero

    // MARK: - Layout

    var nodePositions: [String: CGPoint] = [:]

    /// Whether the spring layout is still animating toward its settled positions (#1434): `true`
    /// from the moment `rerunLayout` starts an animated layout until its last pass is published, and
    /// `false` for a layout settled at once (Reduce Motion, or three volumes or fewer). The canvas
    /// hands it to `GraphNodeLabels.place(_:avoiding:settling:)`, which places only the central
    /// volume's label while it is set, so the partner labels are chosen once, from the settled
    /// layout, and do not flicker.
    private(set) var isLayoutSettling = false

    /// How many passes an animated layout publishes before it rests: each runs `runPhysics` for 20
    /// iterations, then waits a frame (16 ms).
    static let layoutSteps = 15

    // MARK: - Private

    private var canvasSize: CGSize = .zero
    private var layoutTask: Task<Void, Never>? = nil

    // MARK: - Init

    init(centralVolumeId: String) {
        self.centralVolumeId = centralVolumeId
    }

    // MARK: - Derived

    var partnerVolumeIds: [String] {
        var seen = Set<String>()
        var ids:  [String] = []
        for edge in inboundEdges  { if seen.insert(edge.sourceVolumeId).inserted { ids.append(edge.sourceVolumeId) } }
        for edge in outboundEdges { if seen.insert(edge.targetVolumeId).inserted { ids.append(edge.targetVolumeId) } }
        return ids.sorted()
    }

    var allVolumeIds: [String] { [centralVolumeId] + partnerVolumeIds }

    var bidirectionalVolumeIds: Set<String> {
        Set(inboundEdges.map(\.sourceVolumeId)).intersection(Set(outboundEdges.map(\.targetVolumeId)))
    }

    var maxCount: Int {
        (inboundEdges.map(\.count) + outboundEdges.map(\.count)).max() ?? 1
    }

    func inboundCount(for volumeId: String) -> Int {
        inboundEdges.first(where: { $0.sourceVolumeId == volumeId })?.count ?? 0
    }

    func outboundCount(for volumeId: String) -> Int {
        outboundEdges.first(where: { $0.targetVolumeId == volumeId })?.count ?? 0
    }

    var canNavigateBack: Bool { !history.isEmpty }

    /// The title a host names the graph by (#1500): the shown title of the volume at the centre
    /// now, which Explore connections and Back move, or its name when `entries` holds no entry
    /// for it. The Mac Cross-Reference Graph window titles its Volume Connections stage with this;
    /// it used to name the volume the stage opened on, so after an Explore the title named one
    /// volume over another's graph.
    /// - Parameter entries: The manifest entries to find the centre volume's title in.
    /// - Returns: The centre volume's title, or its name.
    func centreTitle(in entries: [VolumeManifestEntry]) -> String {
        entries.first(where: { $0.volumeId == centralVolumeId })?.displayTitle
            ?? CrossReferenceGraphDisplay.volumeName(centralVolumeId, entry: nil)
    }

    // MARK: - Names (row L176)

    /// Each volume's name, by its id, as `nameVolumes(from:)` last set them.
    private var names: [String: String] = [:]

    /// Names every volume in the graph from the catalogue. Each load does it once: an animated layout redraws every
    /// label at each of its passes, and a name is read out of the volume's title.
    /// - Parameter entry: The catalogue's entry for a volume id, or `nil` where it lists none.
    func nameVolumes(from entry: (String) -> VolumeManifestEntry?) {
        names = Dictionary(allVolumeIds.map { ($0, CrossReferenceGraphDisplay.volumeName($0, entry: entry($0))) },
                           uniquingKeysWith: { first, _ in first })
    }

    /// A volume as the reader names one, "FRUS, 1943, vol. I" (the owner's answer 838), one the catalogue doesn't list
    /// included (answer 1006).
    /// - Parameter volumeId: The volume.
    /// - Returns: The name, which the panel shows and VoiceOver says.
    func name(of volumeId: String) -> String { names[volumeId] ?? volumeId }

    /// What VoiceOver says of a volume: its name, and how often it cites the one at the center and is cited by it, which its
    /// color and its lines show (the owner's answer 1007).
    /// - Parameters:
    ///   - volumeId: The volume.
    ///   - locale: The locale that groups the counts.
    /// - Returns: "FRUS, 1961–1963, vol. V. 70 references to this volume, 13 from it."
    func spokenLabel(for volumeId: String, locale: Locale = .autoupdatingCurrent) -> String {
        let name = name(of: volumeId), citing = inboundCount(for: volumeId), cited = outboundCount(for: volumeId)
        if citing > 0, cited > 0 {
            return CountCopy.phrase(
                citing,
                one: String(localized: "volumeGraph.a11y.both.one", defaultValue: "%2$@. %1$@ reference to this volume, %3$@ from it."),
                many: String(localized: "volumeGraph.a11y.both.many", defaultValue: "%2$@. %1$@ references to this volume, %3$@ from it."),
                then: [name, cited.formatted(.number.locale(locale))], locale: locale)
        }
        return citing > 0
            ? CountCopy.phrase(
                citing,
                one: String(localized: "volumeGraph.a11y.to.one", defaultValue: "%2$@. %1$@ reference to this volume."),
                many: String(localized: "volumeGraph.a11y.to.many", defaultValue: "%2$@. %1$@ references to this volume."),
                then: [name], locale: locale)
            : CountCopy.phrase(
                cited,
                one: String(localized: "volumeGraph.a11y.from.one", defaultValue: "%2$@. %1$@ reference from this volume."),
                many: String(localized: "volumeGraph.a11y.from.many", defaultValue: "%2$@. %1$@ references from this volume."),
                then: [name], locale: locale)
    }

    // MARK: - Labels (#1384)

    /// The most characters a line of a node's label may have (`GraphNodeLabels.volumeNameLimit`), which draws every bundled
    /// volume's name whole, on two lines at most.
    ///
    /// Until row L176 the label was the volume's id, at most 22 characters. Names are wider, which costs labels, since
    /// `GraphNodeLabels.place(_:avoiding:settling:within:)` drops a label crowded in both its places: over
    /// `VolumeConnectionLabelTests`' two laid-out graphs of 49 volumes, sized by that suite's estimate rather than a font,
    /// names kept 24 labels on a 700 × 520 canvas and 17 on a 360 × 420 one, where ids kept 31 and 19.
    static let labelLimit = GraphNodeLabels.volumeNameLimit

    /// The radius of the central volume's disc.
    static let centralRadius: CGFloat = 28

    /// The radii a partner's disc can have, the widest first: as small as the canvas needs for every one to stand clear of the
    /// others (#2436).
    static let partnerRadii = stride(from: CGFloat(18), through: 9, by: -1)

    /// The radius the last layout gave the partners: 18 points, or less where the canvas couldn't hold them all at that.
    private(set) var partnerRadius: CGFloat = 18

    /// The radius a node's disc is drawn at, which the canvas and the label placement both read: the
    /// central volume's `centralRadius`, or a partner's `partnerRadius`, 4 pt more while it is the displayed
    /// partner (#1383).
    /// - Parameter volumeId: The node.
    /// - Returns: The disc's radius in points.
    func nodeRadius(for volumeId: String) -> CGFloat {
        if volumeId == centralVolumeId { return Self.centralRadius }
        return displayedPartnerId == volumeId ? partnerRadius + 4 : partnerRadius
    }

    /// How far from its center each partner takes a click, a tap or the pointer, as the last layout left it: 24 points, or up to the
    /// next disc (`GraphDiscs.touchRadii(_:radii:reach:)`).
    private(set) var touchRadii: [String: CGFloat] = [:]

    /// The order the labels are placed in (#1384): the central volume, then the partner the panel
    /// shows (`displayedPartnerId`), then the other partners by references in both directions,
    /// most first, and by id among equals — the co-mention graph's rule, with this graph's weight in
    /// place of shared documents (`PersonCoMentionGraphViewModel.labelPriority` says why the
    /// displayed partner, not the pinned one, ranks second).
    var labelPriority: [String] {
        var references: [String: Int] = [:]
        for edge in inboundEdges { references[edge.sourceVolumeId, default: 0] += edge.count }
        for edge in outboundEdges { references[edge.targetVolumeId, default: 0] += edge.count }
        let ranked = partnerVolumeIds.sorted { a, b in
            let ra = references[a, default: 0], rb = references[b, default: 0]
            return ra != rb ? ra > rb : a < b
        }
        return [centralVolumeId]
            + ranked.filter { $0 == displayedPartnerId }
            + ranked.filter { $0 != displayedPartnerId }
    }

    /// The label a node draws, line by line: the volume's name without its "FRUS", "1943, vol. I" (the owner's answer
    /// 838), on two lines where it's longer than `labelLimit` (`GraphNodeLabels.volumeNameLines(_:yearsApart:)`).
    /// - Parameter volumeId: The node.
    /// - Returns: One line, or two.
    func labelLines(for volumeId: String) -> [String] { GraphNodeLabels.volumeNameLines(name(of: volumeId)) }

    /// One placement request per laid-out node, in `labelPriority` order, for
    /// `GraphNodeLabels.place(_:avoiding:settling:within:)`. A node with no position or no measured size
    /// is left out, since the canvas draws neither its disc nor its label.
    /// - Parameter sizes: Each node's measured label size, keyed by volume id.
    /// - Returns: The requests, highest priority first.
    func labelRequests(sizes: [String: CGSize]) -> [GraphLabelRequest<String>] {
        labelPriority.compactMap { id in
            guard let center = nodePositions[id], let size = sizes[id] else { return nil }
            return GraphLabelRequest(id: id, center: center, radius: nodeRadius(for: id), size: size)
        }
    }

    // MARK: - Viewport gestures

    /// Applies an in-flight pinch gesture value on top of the committed zoom level.
    func magnificationChanged(_ value: CGFloat) {
        scale = max(0.25, min(4.0, steadyScale * value))
    }

    /// Commits the current zoom level so the next pinch starts from it.
    func magnificationEnded() {
        steadyScale = scale
    }

    /// Applies an in-flight drag translation on top of the committed pan offset.
    func panChanged(_ translation: CGSize) {
        panOffset = CGSize(
            width:  steadyPanOffset.width  + translation.width,
            height: steadyPanOffset.height + translation.height
        )
    }

    /// Commits the current pan offset so the next drag continues from it.
    func panEnded() {
        steadyPanOffset = panOffset
    }

    /// Restores the pan/zoom viewport to its neutral state. The layout itself never
    /// needs touching — the central volume node is pinned to the canvas centre.
    /// - Parameter animated: When `true`, the change glides back with a spring.
    func resetViewport(animated: Bool) {
        guard scale != 1.0 || panOffset != .zero
                || steadyScale != 1.0 || steadyPanOffset != .zero else { return }
        steadyScale = 1.0
        steadyPanOffset = .zero
        if animated {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                scale = 1.0
                panOffset = .zero
            }
        } else {
            scale = 1.0
            panOffset = .zero
        }
    }

    // MARK: - Load

    /// Reads the central volume's connections and names every volume they reach.
    /// - Parameters:
    ///   - store: The index's cross-references.
    ///   - entry: The catalogue's entry for a volume id, for its name.
    func load(from store: CrossReferenceStore, naming entry: (String) -> VolumeManifestEntry?) async {
        isLoading = true
        error = nil
        inboundEdges  = []
        outboundEdges = []
        nodePositions = [:]
        // The pin and the hover both go. The hit areas are rebuilt for the new centre, and a
        // removed one is not guaranteed to report the pointer's exit, so a hover would otherwise
        // outlive its node.
        clearSelection()
        // A stale pinch/pan transform from the previous volume would otherwise be
        // applied on top of the freshly built layout.
        resetViewport(animated: false)
        do {
            let ego = try await store.volumeEgoGraph(forVolumeId: centralVolumeId)
            inboundEdges  = ego.inboundEdges
            outboundEdges = ego.outboundEdges
            nameVolumes(from: entry)
        } catch {
            // The reader's words; SQLite's own message goes to the console (row Copy-6m, L114's finding).
            self.error = CrossReferenceError.sentence(for: error, "Loading a volume’s connections")
            #if DEBUG
            print("[VolumeConnectionGraphView] load failed: \(error)")
            #endif
        }
        isLoading = false
        if canvasSize.width > 0 { rerunLayout(reduceMotion: false) }
    }

    // MARK: - Navigation

    func recenterOn(volumeId: String, from store: CrossReferenceStore,
                    naming entry: (String) -> VolumeManifestEntry?) async {
        history.append(centralVolumeId)
        centralVolumeId = volumeId
        await load(from: store, naming: entry)
    }

    func navigateBack(from store: CrossReferenceStore, naming entry: (String) -> VolumeManifestEntry?) async {
        guard let prev = history.popLast() else { return }
        centralVolumeId = prev
        await load(from: store, naming: entry)
    }

    // MARK: - Canvas size / layout

    func onCanvasSizeChanged(_ size: CGSize, reduceMotion: Bool) {
        canvasSize = size
        guard size.width > 0, size.height > 0,
              !inboundEdges.isEmpty || !outboundEdges.isEmpty else { return }
        rerunLayout(reduceMotion: reduceMotion)
    }

    private func rerunLayout(reduceMotion: Bool) {
        layoutTask?.cancel()
        // Every layout settled at once leaves the labels free (#1434); only the animated one below
        // holds them back, and only until its last pass.
        isLayoutSettling = false
        let central  = centralVolumeId
        let ids      = allVolumeIds
        let inbound  = inboundEdges
        let outbound = outboundEdges
        let size     = canvasSize
        guard ids.count > 1 else {
            nodePositions = [central: CGPoint(x: size.width / 2, y: size.height / 2)]
            touchRadii = [:]
            return
        }

        let cx = size.width / 2, cy = size.height / 2
        let r  = min(size.width, size.height) * 0.35
        var initial: [String: CGPoint] = [central: CGPoint(x: cx, y: cy)]
        let partners = ids.filter { $0 != central }
        for (i, id) in partners.enumerated() {
            let angle = 2 * Double.pi * Double(i) / Double(partners.count)
            initial[id] = CGPoint(x: cx + r * CGFloat(cos(angle)),
                                  y: cy + r * CGFloat(sin(angle)))
        }

        let allEdges = inbound + outbound

        if reduceMotion || ids.count <= 3 {
            settle(Self.runPhysics(
                ids: ids, centralId: central, edges: allEdges,
                positions: initial, size: size, iterations: 300))
            return
        }

        nodePositions = initial
        isLayoutSettling = true
        layoutTask = Task { [weak self] in
            var current = initial
            for step in 0..<Self.layoutSteps {
                guard !Task.isCancelled else { break }
                current = VolumeConnectionGraphViewModel.runPhysics(
                    ids: ids, centralId: central, edges: allEdges,
                    positions: current, size: size, iterations: 20)
                guard !Task.isCancelled else { break }
                await MainActor.run { [weak self] in
                    guard let self, !Task.isCancelled else { return }
                    guard step == Self.layoutSteps - 1 else {
                        self.nodePositions = current
                        return
                    }
                    // The last pass is the settled layout, published with the flag in one change,
                    // so the frame that draws it places every label (#1434). A cancelled layout
                    // never gets here: the one that cancelled it owns the flag.
                    self.settle(current)
                    self.isLayoutSettling = false
                }
                try? await Task.sleep(for: .milliseconds(16))
            }
        }
    }

    /// Draws a settled layout, once any two of its circles closer than 2 points have moved apart, and all of them clear of the
    /// central volume's name (#2436).
    ///
    /// The physics pushes two volumes apart as strongly however many there are and however small the canvas, and holds them
    /// inside it, so in a large graph the outer ones ended at one point in a corner: *FRUS*, 1907, pt. II, has 97 volumes around
    /// it, and 89 couldn't be seen on an iPhone's sheet as it opens. Where even this can't part them, they're drawn smaller until
    /// it can. With every volume indexed, that's so in 23 of the 601 graphs on that sheet, and on the Mac in none (measured
    /// 2026-12-29).
    /// - Parameter positions: The layout, as the physics left it.
    private func settle(_ positions: [String: CGPoint]) {
        let ids = allVolumeIds.filter { positions[$0] != nil }, centers = ids.map { positions[$0] ?? .zero }
        let bounds = CGRect(origin: .zero, size: canvasSize).insetBy(dx: Self.edgeMargin, dy: Self.edgeMargin)
        guard let central = ids.firstIndex(of: centralVolumeId), !bounds.isNull else {
            nodePositions = positions
            return
        }
        let label = GraphLabelRequest(
            id: centralVolumeId, center: centers[central], radius: Self.centralRadius,
            size: GraphTextMeasure.size(of: labelLines(for: centralVolumeId).map { ($0, Self.centralLabelPointSize, true) }))
        let plate = GraphNodeLabels.plateRect(behind: GraphNodeLabels.labelRect(for: label))
        var parted = centers, radii: [CGFloat] = []
        for radius in Self.partnerRadii {
            radii = ids.indices.map { $0 == central ? Self.centralRadius : radius }
            parted = GraphDiscs.parted(centers, radii: radii, pinned: central, within: bounds, clearOf: plate)
            partnerRadius = radius
            if GraphDiscs.areClear(parted, radii: radii, pinned: central, plate: plate) { break }
        }
        nodePositions = Dictionary(zip(ids, parted), uniquingKeysWith: { first, _ in first })
        touchRadii = Dictionary(zip(ids, GraphDiscs.touchRadii(parted, radii: radii, reach: 24)), uniquingKeysWith: { first, _ in first })
    }

    /// The size of the central volume's label.
    static let centralLabelPointSize: CGFloat = 9

    // MARK: - Physics (static for testability)

    /// The space the layout keeps between a volume's center and the canvas's edge.
    static let edgeMargin: CGFloat = 48

    /// Spring-repulsion layout with the central node pinned at the canvas centre.
    static func runPhysics(
        ids: [String],
        centralId: String,
        edges: [VolumeConnectionEdge],
        positions: [String: CGPoint],
        size: CGSize,
        iterations: Int
    ) -> [String: CGPoint] {
        let k_s:     CGFloat = 0.008
        let L0:      CGFloat = 150
        let k_r:     CGFloat = 6_000
        let damping: CGFloat = 0.82
        let pad      = edgeMargin
        let center   = CGPoint(x: size.width / 2, y: size.height / 2)

        var pos = positions
        var vel: [String: CGVector] = ids.reduce(into: [:]) { $0[$1] = .zero }

        for _ in 0..<iterations {
            var forces: [String: CGVector] = ids.reduce(into: [:]) { $0[$1] = .zero }

            for edge in edges {
                guard let ps = pos[edge.sourceVolumeId],
                      let pt = pos[edge.targetVolumeId] else { continue }
                let dx = pt.x - ps.x, dy = pt.y - ps.y
                let d  = max(hypot(dx, dy), 1)
                let f  = k_s * (d - L0)
                let ux = dx / d, uy = dy / d
                forces[edge.sourceVolumeId]?.dx += ux * f
                forces[edge.sourceVolumeId]?.dy += uy * f
                forces[edge.targetVolumeId]?.dx  -= ux * f
                forces[edge.targetVolumeId]?.dy  -= uy * f
            }

            for i in 0..<ids.count {
                for j in (i + 1)..<ids.count {
                    guard let pa = pos[ids[i]], let pb = pos[ids[j]] else { continue }
                    let dx = pa.x - pb.x, dy = pa.y - pb.y
                    let d  = max(hypot(dx, dy), 1)
                    let f  = k_r / (d * d)
                    let ux = dx / d, uy = dy / d
                    forces[ids[i]]?.dx += ux * f; forces[ids[i]]?.dy += uy * f
                    forces[ids[j]]?.dx -= ux * f; forces[ids[j]]?.dy -= uy * f
                }
            }

            for id in ids {
                if id == centralId {
                    pos[id] = center
                    vel[id] = .zero
                    continue
                }
                guard var v = vel[id], var p = pos[id], let f = forces[id] else { continue }
                v.dx = (v.dx + f.dx) * damping
                v.dy = (v.dy + f.dy) * damping
                p.x  = max(pad, min(size.width  - pad, p.x + v.dx))
                p.y  = max(pad, min(size.height - pad, p.y + v.dy))
                vel[id] = v; pos[id] = p
            }
        }
        return pos
    }
}

// MARK: - VolumeConnectionGraphView

/// Canvas-based ego graph showing one volume's incoming and outgoing cross-references.
///
/// The central volume node is pinned at the canvas centre. Partner nodes orbit it in
/// a force-directed spring-repulsion layout. Volumes that cite this one are blue, volumes
/// that this one cites are orange, and those that do both are half of each, with a line for
/// each direction; the key under the graph says so (`VolumeConnectionKey`).
///
/// Tapping a partner node opens an info panel with reference counts and an "Explore
/// connections" button that recenters the graph on that partner volume. A back button
/// returns to the previous centre. On the Mac a click on empty canvas closes the panel (#1471).
///
/// ## Who owns the view model (#1500)
/// `init(volumeId:)` makes the view its own, as the iOS sheet in `VolumeView` has always had it:
/// the sheet is titled "Connections" and names no volume. `init(vm:)` takes one the host owns, so
/// the host can name the volume at the centre: the Mac Cross-Reference Graph window keeps it in its
/// stage and titles the stage from `centreTitle(in:)`, which Explore connections and Back move. The
/// view keeps the model in `@State` either way, so a host that hands in a NEW model must key the
/// view on it (`.id(ObjectIdentifier(graph))`) for the new one to be drawn and loaded.
///
/// Version history:
///   1.0 — Corpus-wide free-layout graph
///   2.0 — Per-volume ego graph with pinned centre and navigation history
///   2.1 — #1383: a hit area's click calls `toggleSelection(_:)` and its hover
///          `hoverChanged(_:hovering:)`; the panel and node emphasis read `displayedPartnerId`,
///          and a previewing panel does not take the pointer (`isPreviewingHover`)
///   2.2 — #1384: labels are measured and placed by `GraphNodeLabels.place(_:)` — the central
///          volume's always, on a plate over whatever lies under it, and every partner's only where
///          it keeps clear of every other label and of every other disc — and each is the whole
///          volume id, where every label was the id's first ten characters, unmarked
///   2.3 — #1471: each hit area writes its `.onHover` and `.help` before `.position(pos)`, so
///          its pointer region is its disc and not the whole canvas; on the Mac a click on empty
///          canvas calls `clearSelection()`. #1500: `init(vm:)`, a view model the host owns
///   2.4 — 2026-10-01: #1434, the partner labels wait for the settled layout; #1517, the empty
///          canvas takes hits on iOS too, so a drag, pinch or double-tap can start there (a tap
///          clears nothing there; the Mac's click still clears). Measured in review round 1, on
///          the sheet in an iPhone 17 and an iPad Pro 13-inch (M5) simulator: see `emptyCanvas`
///   2.5 — 2026-12-23 (row L176, the owner's answer 838): volumes by name; its five sentences have keys, and counts are
///          grouped; an empty graph says whose citations it looked for, and with no index the graph says so, where it said
///          that the volume had no cross-references
///   2.6 — 2026-12-29 (row L190, #2436 to #2439; the owner's answers 1005 to 1007): blue and orange, and half of each for both,
///          in place of blue, green and indigo; a line for each direction, side by side, where two volumes that cite each other
///          had both lines on one path; a key under the graph; and VoiceOver says each volume's references both ways
struct VolumeConnectionGraphView: View {

    /// The graph's view model: this view's own (`init(volumeId:)`) or the host's (`init(vm:)`,
    /// #1500). This view loads it, navigates it (Explore connections and Back) and draws it.
    @State private var vm: VolumeConnectionGraphViewModel

    @Environment(AppState.self) private var appState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// A graph with a view model of its own, centred on `volumeId` — the iOS sheet's.
    /// - Parameter volumeId: The volume at the graph's centre when it opens.
    init(volumeId: String) {
        _vm = State(initialValue: VolumeConnectionGraphViewModel(centralVolumeId: volumeId))
    }

    /// A graph drawing a view model the host owns and reads (#1500) — the Mac window's, which
    /// titles its stage from the model's centre. Key the view on the model
    /// (`.id(ObjectIdentifier(vm))`) when the host can hand in another: this view keeps the first
    /// one it is given in `@State`.
    /// - Parameter vm: The view model to draw, navigate and load.
    init(vm: VolumeConnectionGraphViewModel) {
        _vm = State(initialValue: vm)
    }

    // MARK: - Body

    var body: some View {
        Group {
            if appState.crossReferenceStore == nil {
                // Before the app has its index, and for good where the index would not open (L173's answer 799).
                BootPlaceholderView().givesWayToIndexFailure(in: appState)
            } else if vm.isLoading {
                ProgressView(String(localized: "volumeGraph.loading", defaultValue: "Loading connections…"))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let err = vm.error {
                ContentUnavailableView(
                    CrossReferenceGraphView.failedTitle,
                    systemImage: "exclamationmark.triangle",
                    description: Text(err)
                )
            } else if vm.partnerVolumeIds.isEmpty {
                ContentUnavailableView(
                    String(localized: "volumeGraph.empty.title", defaultValue: "No Cross-Volume References"),
                    systemImage: "point.3.connected.trianglepath.dotted",
                    description: Text(String(
                        localized: "volumeGraph.empty.detail",
                        defaultValue: "This volume cites no other volume, and no volume you’ve indexed cites it."))
                )
            } else {
                VStack(spacing: 0) {
                    graphContent
                    VolumeConnectionKey()
                }
            }
        }
        // Keyed on there being an index, so that a graph opened while the app starts loads once there is one.
        .task(id: appState.crossReferenceStore == nil) {
            if let store = appState.crossReferenceStore {
                await vm.load(from: store, naming: catalogueEntry)
            }
        }
        // Reload against the reopened store after an in-session reindex settles (#275): the boot
        // connection this graph read through can be left stale by the rebuild.
        .onChange(of: appState.readOnlyStoresGeneration) { _, _ in
            Task {
                if let store = appState.crossReferenceStore {
                    await vm.load(from: store, naming: catalogueEntry)
                }
            }
        }
    }

    /// The catalogue's entry for a volume, one added from a file included.
    private func catalogueEntry(_ volumeId: String) -> VolumeManifestEntry? {
        appState.manifestStore.entry(forVolumeId: volumeId)
    }

    // MARK: - Graph Content

    private var graphContent: some View {
        ZStack(alignment: .topLeading) {
            GeometryReader { geo in
                ZStack(alignment: .topLeading) {
                    graphCanvas
                    nodeHitAreas
                }
                .scaleEffect(vm.scale, anchor: .center)
                .offset(vm.panOffset)
                .background { emptyCanvas }
                .gesture(magnificationGesture)
                .gesture(panGesture)
                .gesture(resetViewportGesture)
                .onChange(of: geo.size, initial: true) { _, size in
                    vm.onCanvasSizeChanged(size, reduceMotion: reduceMotion)
                }
            }
            // R6a (F5): the zoomed canvas stays inside its frame, drawing and taps alike.
            .graphViewportClip()
            overlayControls
                .padding()
        }
    }

    // MARK: - Canvas

    /// The empty canvas behind the discs, which takes hits (#1471, #1517), and on the Mac a click
    /// (#1471): a single click calls `clearSelection()`, closing the panel whether it shows a pinned
    /// volume or a hover preview.
    ///
    /// The canvas draws nothing a click can hit — `graphCanvas` does not take hits and a hit area
    /// is a disc of 48 pt at most — so without this a pinned panel closed only on a second click on the same
    /// disc. Being hit-testable, it also puts the canvas's own gestures within reach of empty
    /// space: measured on macOS 27 by `tools/hover-region-probe/HoverRegionProbe.swift`, a drag, a
    /// double-click and a single click on empty canvas all went unanswered without it, and with it
    /// the drag pans, the double-click resets the viewport without also clearing, and a click on a
    /// disc still reaches the disc, whose hit area lies above this. It is a `.background` after
    /// `.offset`, so it covers the canvas however far the graph is panned.
    ///
    /// On iOS it was left out until #1517, because the graph is a sheet with detents and a
    /// hit-testable canvas might change which of the sheet and the graph a drag moves. Measured on
    /// `v2` @ `284f52c8`, a drag across empty canvas moved neither: on an iPad Pro 13-inch (M5)
    /// simulator (iOS 27.0) the graph did not pan and the sheet did not move, and on an iPhone 17
    /// simulator (iOS 26.5), at the `.medium` detent, neither a sideways nor an upward drag panned
    /// the graph or raised the sheet. With this canvas (review round 1, the same two simulators), a
    /// drag across empty canvas pans the graph sideways and up or down, on the iPhone at `.medium`
    /// and on the iPad, the sheet staying where it was, and a double-tap there resets the view; the
    /// sheet still changes detent from its grabber and title bar (measured on the iPhone, an upward
    /// drag there raised it to `.large`). A tap here clears nothing on iOS, as a click on empty
    /// canvas clears nothing in the document graph (the owner's decision D8).
    private var emptyCanvas: some View {
        GraphEmptyCanvas()
            #if os(macOS)
            .onTapGesture { vm.clearSelection() }
            #endif
    }

    private var graphCanvas: some View {
        // Read here, in body, where Observation registers it: a read inside the Canvas closure runs
        // at render time and registers nothing (#1434).
        let settling = vm.isLayoutSettling
        return Canvas { context, size in
            let maxCount  = CGFloat(vm.maxCount)
            let centralId = vm.centralVolumeId

            // One line for each direction: blue from a volume that cites the central one, orange to a volume it cites. Two
            // volumes that cite each other have both, side by side (#2437).
            let bidir = vm.bidirectionalVolumeIds
            for edge in vm.inboundEdges {
                guard let from = vm.nodePositions[edge.sourceVolumeId],
                      let to   = vm.nodePositions[centralId] else { continue }
                drawEdge(&context, from: from, to: to, color: .blue, weight: CGFloat(edge.count) / maxCount,
                         isOneOfTwo: bidir.contains(edge.sourceVolumeId))
            }
            for edge in vm.outboundEdges {
                guard let from = vm.nodePositions[centralId],
                      let to   = vm.nodePositions[edge.targetVolumeId] else { continue }
                drawEdge(&context, from: from, to: to, color: .orange, weight: CGFloat(edge.count) / maxCount,
                         isOneOfTwo: bidir.contains(edge.targetVolumeId))
            }

            // Partner nodes (draw before central so central renders on top)
            let citing = Set(vm.inboundEdges.map(\.sourceVolumeId))
            for id in vm.partnerVolumeIds {
                guard let pos = vm.nodePositions[id] else { continue }
                // The panel's volume — hovered or pinned (#1383) — is the one emphasised.
                let isEmphasized = vm.displayedPartnerId == id
                // 4 pt wider when emphasised: the radius the label placement keeps clear of (#1384).
                let r = vm.nodeRadius(for: id)
                let rect = CGRect(x: pos.x - r, y: pos.y - r, width: r * 2, height: r * 2)
                let disc = Path(ellipseIn: rect), strength = isEmphasized ? 1 : 0.6
                if bidir.contains(id) {
                    let (left, right) = rect.divided(atDistance: r, from: .minXEdge)
                    context.fill(disc.intersection(Path(left)), with: .color(.blue.opacity(strength)))
                    context.fill(disc.intersection(Path(right)), with: .color(.orange.opacity(strength)))
                } else {
                    context.fill(disc, with: .color((citing.contains(id) ? Color.blue : .orange).opacity(strength)))
                }
                if isEmphasized {
                    context.stroke(Path(ellipseIn: rect.insetBy(dx: -2, dy: -2)),
                                   with: .color(.white), lineWidth: 1.5)
                }
            }

            // Central node — drawn above the partner nodes
            if let cp = vm.nodePositions[centralId] {
                let cr = vm.nodeRadius(for: centralId)
                let centralRect = CGRect(x: cp.x - cr, y: cp.y - cr, width: cr * 2, height: cr * 2)
                context.fill(Path(ellipseIn: centralRect), with: .color(Color.accentColor))
                context.stroke(Path(ellipseIn: centralRect.insetBy(dx: -2, dy: -2)),
                               with: .color(.white), lineWidth: 2)
                context.draw(Image(systemName: "books.vertical.fill"),
                             in: centralRect.insetBy(dx: cr * 0.35, dy: cr * 0.35))
            }

            // Labels (#1384): each measured as it will be drawn, then placed in priority order —
            // the central volume always, on its plate, then the panel's volume and the partners by
            // references, each only where it keeps clear of the labels already placed and of every
            // other disc. While the layout animates, the central volume's alone (#1434). A long name
            // takes two lines, each centred under the other (row L176).
            let unbounded = CGSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)
            var resolved: [String: [(line: GraphicsContext.ResolvedText, size: CGSize)]] = [:]
            var sizes: [String: CGSize] = [:]
            for id in vm.labelPriority {
                let lines = vm.labelLines(for: id).map {
                    let line = context.resolve(labelText($0, isCentral: id == centralId))
                    return (line: line, size: line.measure(in: unbounded))
                }
                resolved[id] = lines
                sizes[id] = CGSize(width: lines.map(\.size.width).max() ?? 0,
                                   height: lines.map(\.size.height).reduce(0, +))
            }
            let requests = vm.labelRequests(sizes: sizes)
            let placed = GraphNodeLabels.place(requests, settling: settling, within: CGRect(origin: .zero, size: size))
            if let plate = GraphNodeLabels.plate(for: requests, placed: placed) {
                GraphNodeLabels.drawPlate(&context, in: plate)
            }
            for (id, rect) in placed {
                var top = rect.minY
                for (line, lineSize) in resolved[id] ?? [] {
                    context.draw(line, at: CGPoint(x: rect.midX, y: top), anchor: .top)
                    top += lineSize.height
                }
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    /// A line of a node's label styled as the canvas draws it (#1384): the central volume's in 9 pt
    /// semibold, a partner's in 8 pt secondary. The canvas measures exactly this text before
    /// placing it.
    /// - Parameters:
    ///   - line: The line.
    ///   - isCentral: Whether the node is the central volume.
    /// - Returns: The styled line.
    private func labelText(_ line: String, isCentral: Bool) -> Text {
        let text = Text(verbatim: line)
        return isCentral
            ? text.font(.system(size: VolumeConnectionGraphViewModel.centralLabelPointSize, weight: .semibold)).foregroundStyle(Color.primary)
            : text.font(.system(size: 8)).foregroundStyle(Color.secondary)
    }

    /// Draws the references one way between two volumes: the more there are, the thicker and stronger the line.
    /// - Parameters:
    ///   - weight: How many there are, as a share of the most any line of the graph stands for.
    ///   - isOneOfTwo: Whether there's a line the other way too. Each then runs to its own left of the middle, and as the two run
    ///     opposite ways, they part.
    private func drawEdge(
        _ context: inout GraphicsContext,
        from: CGPoint, to: CGPoint,
        color: Color, weight: CGFloat, isOneOfTwo: Bool
    ) {
        let width = 1 + weight * 3
        var aside = CGVector.zero
        let length = hypot(to.x - from.x, to.y - from.y)
        if isOneOfTwo, length > 0 {
            let distance = width / 2 + 0.75
            aside = CGVector(dx: (to.y - from.y) / length * distance, dy: -(to.x - from.x) / length * distance)
        }
        var path = Path()
        path.move(to: CGPoint(x: from.x + aside.dx, y: from.y + aside.dy))
        path.addLine(to: CGPoint(x: to.x + aside.dx, y: to.y + aside.dy))
        context.stroke(path, with: .color(color.opacity(0.35 + weight * 0.4)), lineWidth: width)
    }

    // MARK: - Hit Areas

    @ViewBuilder
    private var nodeHitAreas: some View {
        ForEach(vm.partnerVolumeIds, id: \.self) { id in
            if let pos = vm.nodePositions[id] {
                let reach = 2 * (vm.touchRadii[id] ?? 24)
                Button {
                    vm.toggleSelection(id)
                } label: {
                    Circle().fill(Color.clear).frame(width: reach, height: reach).contentShape(Circle())
                }
                .buttonStyle(.plain)
                #if os(macOS)
                // Hover previews and never pins (#1383): only the click above selects.
                .onHover { hovering in
                    vm.hoverChanged(id, hovering: hovering)
                }
                #endif
                .help(String(
                    localized: "volumeGraph.node.help",
                    defaultValue: "View cross-volume reference counts for this volume — click for details and to explore its connections"
                ))
                // After the pointer modifiers (#1471): `.position` returns a view that fills the
                // canvas, so a hover or help written after it answers the pointer anywhere on the
                // canvas, and the topmost hit area — the last-sorted partner — took every hover.
                .position(pos)
                .accessibilityLabel(vm.spokenLabel(for: id))
                .accessibilityHint(String(localized: "volumeGraph.node.hint",
                                          defaultValue: "Shows this volume’s connections"))
            }
        }
    }

    // MARK: - Overlay Controls

    @ViewBuilder
    private var overlayControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            if vm.scale != 1.0 || vm.panOffset != .zero {
                Button {
                    vm.resetViewport(animated: !reduceMotion)
                } label: {
                    Label(String(localized: "volumeGraph.resetView", defaultValue: "Reset View"),
                          systemImage: "arrow.up.left.and.down.right.magnifyingglass")
                        .font(.system(size: 13, weight: .medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.regularMaterial, in: Capsule())
                }
                .buttonStyle(.plain)
                .help(String(localized: "volumeGraph.resetView.help",
                             defaultValue: "Restore the graph’s pan and zoom to their original position"))
                .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .topLeading)))
            }

            if vm.canNavigateBack {
                Button {
                    if let store = appState.crossReferenceStore {
                        Task { await vm.navigateBack(from: store, naming: catalogueEntry) }
                    }
                } label: {
                    Label(String(localized: "volumeGraph.back", defaultValue: "Back"),
                          systemImage: "chevron.left")
                        .font(.system(size: 13, weight: .medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.regularMaterial, in: Capsule())
                }
                .buttonStyle(.plain)
                .help(String(localized: "volumeGraph.back.help",
                             defaultValue: "Return to the previous volume in the navigation history"))
                .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .topLeading)))
            }

            if let sel = vm.displayedPartnerId {
                infoPanel(for: sel)
                    // A hover preview floats over the canvas without taking the pointer (#1383).
                    .allowsHitTesting(!vm.isPreviewingHover)
                    .transition(.opacity.combined(with: .scale(scale: 0.95, anchor: .topLeading)))
            }
        }
        .animation(.spring(response: 0.25, dampingFraction: 0.85), value: vm.canNavigateBack)
        .animation(.spring(response: 0.25, dampingFraction: 0.85), value: vm.displayedPartnerId)
    }

    private func infoPanel(for partnerId: String) -> some View {
        let central = vm.name(of: vm.centralVolumeId)
        let citesCentral = vm.inboundCount(for: partnerId)
        let citedByCentral = vm.outboundCount(for: partnerId)
        let store = appState.crossReferenceStore
        return VolumeConnectionPanel(
            name: vm.name(of: partnerId),
            title: catalogueEntry(partnerId)?.displayTitle,
            referencesTo: citesCentral > 0 ? Self.referencesTo(central, count: citesCentral) : nil,
            referencesFrom: citedByCentral > 0 ? Self.referencesFrom(central, count: citedByCentral) : nil,
            onExplore: store.map { store in
                { Task { await vm.recenterOn(volumeId: partnerId, from: store, naming: catalogueEntry) } }
            })
    }

    /// "124 references to FRUS, 1943, vol. I": how often the panel's volume cites the one at the centre (the owner's
    /// answer 838).
    /// - Parameters:
    ///   - volume: The central volume's name.
    ///   - count: The references.
    /// - Returns: The line.
    static func referencesTo(_ volume: String, count: Int) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "volumeGraph.panel.to.one", defaultValue: "%1$@ reference to %2$@"),
                         many: String(localized: "volumeGraph.panel.to.many", defaultValue: "%1$@ references to %2$@"),
                         then: [volume])
    }

    /// "42 references from FRUS, 1943, vol. I": how often the volume at the centre cites the panel's.
    /// - Parameters:
    ///   - volume: The central volume's name.
    ///   - count: The references.
    /// - Returns: The line.
    static func referencesFrom(_ volume: String, count: Int) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "volumeGraph.panel.from.one", defaultValue: "%1$@ reference from %2$@"),
                         many: String(localized: "volumeGraph.panel.from.many", defaultValue: "%1$@ references from %2$@"),
                         then: [volume])
    }

    // MARK: - Gestures

    private var magnificationGesture: some Gesture {
        MagnificationGesture()
            .onChanged { vm.magnificationChanged($0) }
            .onEnded { _ in vm.magnificationEnded() }
    }

    private var panGesture: some Gesture {
        DragGesture(minimumDistance: 5)
            .onChanged { vm.panChanged($0.translation) }
            .onEnded { _ in vm.panEnded() }
    }

    /// Double-tap anywhere on the canvas restores the neutral viewport — the same
    /// recovery convention as the document-level graph. On the Mac, empty canvas reaches it
    /// through `emptyCanvas` (#1471).
    private var resetViewportGesture: some Gesture {
        TapGesture(count: 2)
            .onEnded { vm.resetViewport(animated: !reduceMotion) }
    }
}

// MARK: - VolumeConnectionPanel

/// The panel over a volume's graph: the volume the reader chose or points at, how often it and the volume at the centre
/// cite each other, and a way to move the graph to it.
///
/// It is 260 points wide and as tall as what it holds. Until row L176 its height was that of its text on single lines, so
/// a title of two or three lines ran past the panel's top and bottom, and the names that row gave volumes would have
/// covered Back.
///
/// Version history:
///   1.0 — 2026-12-23 (row L176): out of `VolumeConnectionGraphView`, so that a test can measure it
///   1.1 — 2026-12-29 (row L190, #2438, #2439): the counts are in the text's own color, beside arrows in the graph's: green words
///          were too pale to read; and a volume the catalog doesn't list says so in place of a title
///   1.2 — 2026-12-30 (row L190): on the Mac it stands on a ground of its own, since circles fill the canvas under it now
struct VolumeConnectionPanel: View {
    /// The volume's name, "FRUS, 1943, vol. I".
    let name: String
    /// Its title, as a screen shows one, or `nil` for a volume the catalog doesn't list.
    let title: String?
    /// How often it cites the volume at the centre, in words, or `nil` where it doesn't.
    let referencesTo: String?
    /// How often the volume at the centre cites it, in words, or `nil` where it doesn't.
    let referencesFrom: String?
    /// Moves the graph to it, or `nil` where there is no index to read it from.
    let onExplore: (() -> Void)?

    /// The panel's width.
    static let width: CGFloat = 260

    var body: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 6) {
                Text(name)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Color.accentColor)

                if let title {
                    Text(title)
                        .font(.headline)
                        .lineLimit(3)
                } else {
                    Text(Self.notListed)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Divider()

                if let referencesTo { count(referencesTo, arrow: "arrow.left", color: .blue) }
                if let referencesFrom { count(referencesFrom, arrow: "arrow.right", color: .orange) }

                if let onExplore {
                    Button(String(localized: "volumeGraph.exploreConnections",
                                  defaultValue: "Explore connections"), action: onExplore)
                    .buttonStyle(.bordered)
                    .font(.caption)
                    .padding(.top, 2)
                    .help(String(localized: "volumeGraph.exploreConnections.help",
                                 defaultValue: "Recenter the graph on this volume to explore its own cross-volume references"))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        // The height at this width, and not the height of single lines: the order matters.
        .fixedSize(horizontal: false, vertical: true)
        #if os(macOS)
        // The Mac's box is a faint tint, and the circles behind it showed through the panel's words.
        .background(.background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        #endif
        .frame(maxWidth: Self.width)
    }

    /// What the panel says of a volume the catalog doesn't list, in place of a title (the owner's answer 1006).
    static var notListed: String {
        String(localized: "volumeGraph.panel.notListed",
               defaultValue: "The app’s catalog doesn’t list this volume, so you can’t download it here.")
    }

    /// One way's references, beside an arrow in the color of their line.
    private func count(_ references: String, arrow: String, color: Color) -> some View {
        Label {
            Text(references)
        } icon: {
            Image(systemName: arrow).foregroundStyle(color)
        }
        .font(.caption)
    }
}

// MARK: - VolumeConnectionKey

/// What the colors of a volume's graph mean, on a strip under it (#2438, the owner's answer 1005): "Cites this volume", "Cited by this
/// volume", "Both", and "Thicker line = more references" where there's room, as on the Mac and an iPad. At the largest text sizes
/// the words are shorter, on two lines.
///
/// VoiceOver passes it by, since each volume says what its color shows.
///
/// Version history:
///   1.0 — 2026-12-29 (row L190): initial implementation
struct VolumeConnectionKey: View {

    /// The width of a swatch, at the reader's text size.
    @ScaledMetric(relativeTo: .caption2) private var swatch: CGFloat = 8

    /// What a color says of a volume.
    private enum Meaning { case cites, citedBy, both }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 14) {
                items(short: false)
                Text(String(localized: "volumeGraph.key.thicker", defaultValue: "Thicker line = more references"))
            }
            HStack(spacing: 14) { items(short: false) }
            HStack(spacing: 14) { items(short: true) }
            VStack(spacing: 2) {
                HStack(spacing: 14) {
                    item(.cites, short: true)
                    item(.citedBy, short: true)
                }
                item(.both, short: true)
            }
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func items(short: Bool) -> some View {
        item(.cites, short: short)
        item(.citedBy, short: short)
        item(.both, short: short)
    }

    private func item(_ meaning: Meaning, short: Bool) -> some View {
        HStack(spacing: swatch / 2) {
            HStack(spacing: 0) {
                Rectangle().fill(meaning == .citedBy ? Color.orange : .blue)
                Rectangle().fill(meaning == .cites ? Color.blue : .orange)
            }
            .opacity(0.6)
            .frame(width: swatch, height: swatch)
            .clipShape(Circle())
            Text(words(for: meaning, short: short))
        }
    }

    private func words(for meaning: Meaning, short: Bool) -> String {
        switch meaning {
        case .cites:
            short ? String(localized: "volumeGraph.key.cites.short", defaultValue: "Cites")
                : String(localized: "volumeGraph.key.cites", defaultValue: "Cites this volume")
        case .citedBy:
            short ? String(localized: "volumeGraph.key.citedBy.short", defaultValue: "Cited by")
                : String(localized: "volumeGraph.key.citedBy", defaultValue: "Cited by this volume")
        case .both:
            String(localized: "volumeGraph.key.both", defaultValue: "Both")
        }
    }
}
