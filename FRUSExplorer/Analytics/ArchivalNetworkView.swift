// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - ArchivalNetworkView

/// The co-citation neighbourhood of one archival collection, drawn in four custodian sectors —
/// the Network mode of Archival Analytics (#765, design direction 2a).
///
/// The layout is **deterministic**: the sector comes from who holds the records and the radius
/// from how strongly the neighbour is co-cited, so the same focus always draws the same picture
/// and two readers comparing screens are comparing the same thing. There is no physics to settle,
/// which also means Reduce Motion has nothing to suppress in the layout itself.
///
/// It reuses CA-8's chrome — `Canvas` for the drawing, transparent buttons over each node for
/// hit-testing and VoiceOver, a permanently reserved info dock so the canvas never resizes under
/// a selection, pinch/pan with a double-tap reset, and `ScrollWheelZoomCatcher` on macOS.
///
/// ## What a link means
/// Volume-grain co-citation: two collections are linked when the same volumes drew on both. A
/// document has exactly one source note, so there is no document-level co-citation to draw — the
/// "shared documents" measure is how much material the two *jointly* supplied to the volumes they
/// share, not documents that cite both.
///
/// Version history:
///   1.0 — Session 2026-08-09: #765 stage 2
///   1.1 — Session 2026-08-11: #825(b) Open Collection on the node dock
///   1.2 — Session 2026-08-11: #825(f) the custodian wedges become tap targets, with a group
///          card, a group filter that discloses its own re-scale, and corner labels
///   1.3 — 2026-09-24: #1384 — node and focus labels are measured and placed by
///          `GraphNodeLabels.place(_:)` — the focus's always, on a plate over whatever lies under
///          it, and every node's only where it keeps clear of every other label and of every other
///          node — and a cut in either half of a disambiguated label is marked
///          (`ArchivalNetworkBuilder.drawnLabel(_:)`), where every label was drawn under its node
///          and the repository half was its first ten characters, unmarked
///   1.4 — 2026-09-30: #1478 — the dock's first sentence is `dockSummarySentence`, in the owner's
///          wording, with both counts grouped and "node" singular at one
///   1.5 — 2026-10-01: #1517 — the canvas outside the outer ring takes a drag, pinch or double-tap
///          (`GraphEmptyCanvas`); #1518 — a node's context menu comes before `.position`, so iOS
///          lifts the node and opens the menu beside it
///   1.6 — 2026-10-01: #1470 — each custodian's caption is drawn in the rect the layout reserves
///          for it, clear of every node, and selects its wedge; #1438 — labels keep clear of the
///          captions and the class box's border, and fall back to a place above their node;
///          #1468 — the selected node's card is `ArchivalNetworkNodeCard`, its actions wrapping
///          in `ArchivalNetworkInfoDock`, the panel's sentences cut a long name, and the focus
///          picker holds a name to three lines; #1437 — the export names the focus by its label
///   1.7 — 2026-10-12: #1643 — the dock's partner, held-back and class-square sentences are
///          `ArchivalCounts`', each with a form for one ("The 1 squares are central-file classes")
///   1.8 — 2026-12-06 (row L118: no count of the device's, since the whole-series export it builds states the whole published series)
///   1.9 — 2026-12-06 (row L118, the owner's answer 260): the export names the authority's count and the day it was
///          counted (`CollectionAuthorityStore.seriesCount`)
///   1.10 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`, and a
///          verb or pronoun a count governs agrees with it (the owner's answer 668)
struct ArchivalNetworkView: View {

    /// Every authority record, for the neighbourhood scan and the focus search.
    let collections: [AuthorityCollectionRecord]
    /// The usage index, for the document measure and the umbrella expansion.
    let usage: CollectionUsageIndex?
    /// Opens Archival Neighbors for a collection.
    let onOpenNeighbors: (AuthorityCollectionRecord) -> Void
    /// Opens a collection's own authority record (#825b).
    let onOpenCollection: (AuthorityCollectionRecord) -> Void
    /// An authority collection id to open focused on, or `nil` to open unfocused (#825e).
    var initialFocusId: String?
    /// Opens Archival Neighbors for a central-file class.
    let onOpenClassNeighbors: (String) -> Void
    /// Hands a table and its methods statement up to the shell, which owns the share sheet.
    let onExport: (ArchivalExportRequest) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Compact height is iPhone landscape, where the fixed dock and a 240pt canvas would not both
    /// fit inside the sheet and the controls would be pushed off the top.
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    /// The collection at the centre.
    /// The collection whose neighbourhood is drawn. Seeded from ``initialFocusId`` on first
    /// appearance so a deep link can arrive focused (#825e); user-driven after that.
    @State private var focus: AuthorityCollectionRecord?
    /// Whether the initial focus has been applied, so re-appearing does not undo the reader's
    /// own choice of focus.
    @State private var hasSeededFocus = false
    /// Where the user has been, so re-centring is reversible.
    @State private var history: [AuthorityCollectionRecord] = []
    /// The computed neighbourhood.
    @State private var graph: ArchivalNetworkGraph?
    /// The selected node's id, which drives the dock and the node's ring.
    @State private var selectedNodeId: String?
    /// The custodian sector being inspected as a group, or `nil` for all four (#825f).
    @State private var selectedSector: ArchivalRepositoryCategory?
    /// Whether the graph is filtered to `selectedSector`'s partners only.
    @State private var showsOnlySelectedSector = false
    /// The focus search field's text.
    @State private var searchText = ""
    /// Whether the focus picker is showing.
    @State private var isChoosingFocus = false

    /// The edge measure. Persisted — it is a way of reading, not a per-visit choice.
    @AppStorage("frus.archivalAnalytics.edgeMeasure")
    private var measureRaw: String = ArchivalEdgeMeasure.sharedVolumes.rawValue
    /// The threshold slider, as a fraction of the focus's strongest link.
    @State private var minimumStrength: Double = 0.25
    /// How the Central Files umbrella is drawn.
    @State private var expansionRaw: String = ArchivalUmbrellaExpansion.collapsed.rawValue

    /// Live pinch value.
    @State private var scale: CGFloat = 1
    /// Committed zoom.
    @State private var steadyScale: CGFloat = 1
    /// Live drag value.
    @State private var panOffset: CGSize = .zero
    /// Committed pan.
    @State private var steadyPan: CGSize = .zero
    private var measure: ArchivalEdgeMeasure {
        let stored = ArchivalEdgeMeasure(rawValue: measureRaw) ?? .sharedVolumes
        // The document measure needs the usage index; without it every edge would weigh zero and
        // the graph would collapse to a ring of identical nodes.
        return (stored == .sharedDocuments && usage == nil) ? .sharedVolumes : stored
    }
    private var expansion: ArchivalUmbrellaExpansion {
        ArchivalUmbrellaExpansion(rawValue: expansionRaw) ?? .collapsed
    }

    var body: some View {
        VStack(spacing: 0) {
            controls
            Divider()
            if let graph, !graph.nodes.isEmpty {
                graphRegion(drawnGraph(graph))
                Divider()
                infoDock(graph)
            } else {
                emptyState
            }
        }
        .sheet(isPresented: $isChoosingFocus) {
            // #498: the picker's `.searchable` field is exactly the shape that wedges — a text
            // field inside a sheet's own NavigationStack. The preference is authored HERE, on the
            // view handed to `.sheet`, outside that stack. BrowserView's comment predicted this
            // surface by name.
            focusPicker
                #if os(iOS)
                .statusBarHidden(false)
                #endif
        }
        // One trigger, keyed on everything the graph depends on. `.task(id:)` also *cancels* a
        // rebuild that is still running when the reader drags the threshold slider again, which
        // an `.onChange` per input would not.
        // Seeded before the first rebuild, so a deep link draws its focus immediately rather
        // than drawing an unfocused graph and then replacing it. Guarded, because this view
        // re-appears whenever the mode picker returns to Network and the reader's own focus
        // must survive that.
        .task {
            guard !hasSeededFocus else { return }
            hasSeededFocus = true
            if let initialFocusId,
               let record = collections.first(where: { $0.id == initialFocusId }) {
                focus = record
            }
        }
        .task(id: rebuildToken) { await rebuild() }
    }

    /// Everything the neighbourhood depends on, as one comparable value.
    private var rebuildToken: String {
        "\(focus?.id ?? "")|\(measure.rawValue)|\(expansion.rawValue)|\(minimumStrength)"
    }

    // MARK: - Controls

    private var controls: some View {
        VStack(alignment: .leading, spacing: 8) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { controlChips; Spacer(minLength: 0) }
                VStack(alignment: .leading, spacing: 8) { controlChips }
            }
            thresholdSlider
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
    }

    @ViewBuilder
    private var controlChips: some View {
        Button {
            isChoosingFocus = true
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "scope").font(.caption2)
                Text(String(localized: "archival.network.focus", defaultValue: "Focus"))
                    .font(.caption).foregroundStyle(.secondary)
                Text(focus?.name ?? String(localized: "archival.network.focus.none",
                                           defaultValue: "Choose…"))
                    .font(.caption.weight(.medium)).lineLimit(1)
                Image(systemName: "chevron.down").font(.caption2).foregroundStyle(.secondary)
            }
        }
        .buttonStyle(.bordered)
        .controlSize(.small)

        Menu {
            Picker(String(localized: "archival.network.measure", defaultValue: "Link strength"),
                   selection: $measureRaw) {
                ForEach(ArchivalEdgeMeasure.allCases) { option in
                    Text(option.title).tag(option.rawValue)
                }
            }
            .disabled(usage == nil)
        } label: {
            chip(systemImage: "link",
                 caption: String(localized: "archival.network.measure",
                                 defaultValue: "Link strength"),
                 value: measure.title)
        }
        .buttonStyle(.bordered)
        .controlSize(.small)

        Menu {
            Picker(String(localized: "archival.network.umbrella",
                          defaultValue: "Central Files"), selection: $expansionRaw) {
                ForEach(ArchivalUmbrellaExpansion.allCases) { option in
                    Text(option.title).tag(option.rawValue)
                }
            }
            .disabled(usage == nil)
        } label: {
            chip(systemImage: "square.on.square.dashed",
                 caption: String(localized: "archival.network.umbrella",
                                 defaultValue: "Central Files"),
                 value: expansion.title)
        }
        .buttonStyle(.bordered)
        .controlSize(.small)

        if let selectedSector {
            Button {
                clearSector()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "circle.grid.2x2").font(.caption2)
                    Text(String(localized: "archival.network.group", defaultValue: "Group"))
                        .font(.caption).foregroundStyle(.secondary)
                    Text(selectedSector.displayName).font(.caption.weight(.medium))
                    Image(systemName: "xmark.circle.fill")
                        .font(.caption2).foregroundStyle(.secondary)
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .tint(selectedSector.color)
            .accessibilityLabel(String(format: String(
                localized: "archival.network.group.clear %@",
                defaultValue: "Clear the %@ group"), selectedSector.displayName))
        }

        if let graph, !graph.nodes.isEmpty {
            // CSV only. Nothing in this app has ever rendered a `Canvas` through
            // `AnalyticsFigureExporter`, so a figure here would be an unproven render path
            // shipped as a finished feature.
            AnalyticsSectionExportControl(exportCSV: { exportNeighbourhood(graph) })
        }

        if !history.isEmpty {
            Button {
                guard let previous = history.popLast() else { return }
                selectedNodeId = nil
                focus = previous
            } label: {
                Label(String(localized: "archival.network.back", defaultValue: "Back"),
                      systemImage: "chevron.backward")
                    .font(.caption)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
    }

    private func chip(systemImage: String, caption: String, value: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: systemImage).font(.caption2)
            Text(caption).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.caption.weight(.medium))
            Image(systemName: "chevron.down").font(.caption2).foregroundStyle(.secondary)
        }
    }

    private var thresholdSlider: some View {
        HStack(spacing: 10) {
            Text(String(localized: "archival.network.threshold", defaultValue: "Show links above"))
                .font(.caption).foregroundStyle(.secondary)
            Slider(value: $minimumStrength, in: 0.05...0.60, step: 0.05)
                .frame(maxWidth: 220)
            Text(minimumStrength, format: .percent.precision(.fractionLength(0)))
                .font(.caption.monospacedDigit())
                .frame(width: 38, alignment: .leading)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(String(localized: "archival.network.threshold.a11y",
                                   defaultValue: "Minimum link strength, as a share of the strongest link"))
    }

    // MARK: - Graph

    /// The canvas and its floating viewport button.
    ///
    /// The layout is derived from the `GeometryReader`'s own proxy rather than from state the
    /// reader writes back. Routing it through `@State` deadlocked: the only writer sat inside the
    /// branch that the state gated, so the geometry never entered the hierarchy, the size stayed
    /// zero, and the mode drew a spinner forever. `ArchivalNetworkBuilder.layout` is pure and
    /// runs over at most thirty nodes, so computing it here costs nothing.
    private func graphRegion(_ graph: ArchivalNetworkGraph) -> some View {
        ZStack(alignment: .topLeading) {
            GeometryReader { geometry in
                let layout = ArchivalNetworkBuilder.layout(graph, in: geometry.size)
                ZStack(alignment: .topLeading) {
                    canvas(graph, layout: layout)
                    // Wedges BEFORE nodes: later views win a tap, so a node always beats the
                    // sector it sits in. Reversing these two lines makes every node untappable.
                    sectorZones(layout, size: geometry.size)
                    hitAreas(graph, layout: layout)
                }
                .scaleEffect(scale, anchor: .center)
                .offset(panOffset)
                // The sector wedges end at the outer ring, so the canvas's corners took no hits and
                // a drag, pinch or double-tap could not start there; the empty canvas takes them
                // (#1517), and a tap on it does nothing.
                .background { GraphEmptyCanvas() }
                .gesture(MagnificationGesture()
                    .onChanged { scale = max(0.5, min(steadyScale * $0, 4)) }
                    .onEnded { _ in steadyScale = scale })
                .gesture(DragGesture(minimumDistance: 5)
                    .onChanged { panOffset = CGSize(width: steadyPan.width + $0.translation.width,
                                                    height: steadyPan.height + $0.translation.height) }
                    .onEnded { _ in steadyPan = panOffset })
                .gesture(TapGesture(count: 2).onEnded { resetViewport() })
                #if os(macOS)
                .background {
                    ScrollWheelZoomCatcher { factor in
                        scale = max(0.5, min(scale * factor, 4))
                        steadyScale = scale
                    }
                    .allowsHitTesting(false)
                }
                #endif
            }
            // R6a (F5): the zoomed canvas stays inside its frame, drawing and taps alike.
            .graphViewportClip()
            if scale != 1 || panOffset != .zero {
                Button {
                    resetViewport()
                } label: {
                    Label(String(localized: "archival.network.resetView", defaultValue: "Reset View"),
                          systemImage: "arrow.up.left.and.down.right.magnifyingglass")
                        .font(.system(size: 13, weight: .medium))
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(.regularMaterial, in: Capsule())
                }
                .buttonStyle(.plain)
                .padding()
            }
        }
        .frame(minHeight: isShortScreen ? 150 : 240)
    }

    /// `true` on iPhone landscape; always `false` on macOS and regular-height iOS.
    private var isShortScreen: Bool {
        #if os(iOS)
        return verticalSizeClass == .compact
        #else
        return false
        #endif
    }

    private func canvas(_ graph: ArchivalNetworkGraph,
                        layout: ArchivalNetworkLayout) -> some View {
        Canvas { context, _ in
            drawSectors(&context, layout: layout)
            drawRings(&context, layout: layout)
            drawHull(&context, graph: graph, layout: layout)
            drawSpokes(&context, graph: graph, layout: layout)
            drawNodes(&context, graph: graph, layout: layout)
            drawFocus(&context, graph: graph, layout: layout)
            drawLabels(&context, graph: graph, layout: layout)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    /// The four custodian wedges, tinted so a node's colour and its position agree.
    private func drawSectors(_ context: inout GraphicsContext, layout: ArchivalNetworkLayout) {
        let starts: [(ArchivalRepositoryCategory, Double)] = [
            (.stateDepartment, 180), (.lotFile, 270), (.presidentialLibrary, 0),
            (.otherInstitution, 90),
        ]
        for (category, start) in starts {
            var path = Path()
            path.move(to: layout.center)
            path.addArc(center: layout.center, radius: layout.outerRadius,
                        startAngle: .degrees(start), endAngle: .degrees(start + 90),
                        clockwise: false)
            path.closeSubpath()
            // Selection reads as emphasis rather than as a new colour: the same tint, stronger
            // on the chosen sector and fainter on the rest, so a sector never changes what it
            // means. 0.07 is the resting tint for all four.
            let opacity: Double
            if let selectedSector {
                opacity = selectedSector == category ? 0.17 : 0.04
            } else {
                opacity = 0.07
            }
            context.fill(path, with: .color(category.color.opacity(opacity)))
            if selectedSector == category {
                context.stroke(path, with: .color(category.color.opacity(0.45)),
                               style: StrokeStyle(lineWidth: 1))
            }
            drawSectorLabel(&context, category: category, layout: layout)
        }
    }

    /// The custodian's name in its own corner.
    ///
    /// The wedges have carried meaning since #765 and said so only in a legend below the canvas.
    /// Now that a wedge is a tap target the name has to be by it, or the affordance is a quarter of
    /// the screen that does something unexplained. It was drawn at 45° into the wedge, just inside
    /// the outer radius, where on a small canvas the nodes drawn after it covered it (#1470); it is
    /// now drawn in the rect the layout reserves for it in the corner of its quadrant
    /// (`ArchivalNetworkLayout.captions`), clear of every node, and a tap on it selects the wedge
    /// (`sectorZones(_:size:)`).
    private func drawSectorLabel(_ context: inout GraphicsContext,
                                 category: ArchivalRepositoryCategory,
                                 layout: ArchivalNetworkLayout) {
        guard let caption = layout.captions[category] else { return }
        let text = Text(verbatim: caption.text)
            .font(ArchivalNetworkBuilder.captionFont)
            .foregroundStyle(category.color.opacity(selectedSector == category ? 0.95 : 0.55))
        context.draw(context.resolve(text), at: CGPoint(x: caption.rect.midX, y: caption.rect.midY),
                     anchor: .center)
    }

    /// The dashed guide rings. Each marks a fraction of the *strongest* link in this graph, so
    /// the axis is self-scaling — the labels below the dock say what the fraction is worth here.
    private func drawRings(_ context: inout GraphicsContext, layout: ArchivalNetworkLayout) {
        for radius in layout.ringRadii {
            let rect = CGRect(x: layout.center.x - radius, y: layout.center.y - radius,
                              width: radius * 2, height: radius * 2)
            context.stroke(Path(ellipseIn: rect), with: .color(.secondary.opacity(0.25)),
                           style: StrokeStyle(lineWidth: 0.5, dash: [4, 4]))
        }
    }

    /// The dashed hull around the expanded umbrella's classes, with its label.
    ///
    /// The rectangle comes from ``ArchivalNetworkLayout/classHull``, which the layout computes
    /// after placing the classes in their own sub-arc. Deriving it here from a bounding box of
    /// the class positions also enclosed whatever collection circles happened to fall inside it,
    /// and a dashed outline labelled "Central Files" drawn around a presidential library is the
    /// unit confusion the square-versus-circle distinction exists to prevent.
    private func drawHull(_ context: inout GraphicsContext, graph: ArchivalNetworkGraph,
                          layout: ArchivalNetworkLayout) {
        guard let rect = layout.classHull, graph.expandedUmbrella != nil else { return }
        context.stroke(Path(roundedRect: rect, cornerRadius: 18),
                       with: .color(ArchivalRepositoryCategory.stateDepartment.color.opacity(0.5)),
                       style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
        // In the rect the layout reserved (#1438): above the box, slid sideways only where a
        // custodian's caption would otherwise meet it.
        guard let caption = layout.hullCaption else { return }
        context.draw(
            Text(verbatim: caption.text)
                .font(ArchivalNetworkBuilder.captionFont)
                .foregroundStyle(ArchivalRepositoryCategory.stateDepartment.color),
            at: CGPoint(x: caption.rect.midX, y: caption.rect.midY), anchor: .center)
    }

    private func drawSpokes(_ context: inout GraphicsContext, graph: ArchivalNetworkGraph,
                            layout: ArchivalNetworkLayout) {
        for node in graph.nodes {
            guard let position = layout.positions[node.id] else { continue }
            var path = Path()
            path.move(to: layout.center)
            path.addLine(to: position)
            let weight = CGFloat(node.relativeStrength)
            context.stroke(path,
                           with: .color(node.category.color.opacity(0.2 + weight * 0.45)),
                           lineWidth: 0.5 + weight * 3)
        }
    }

    private func drawNodes(_ context: inout GraphicsContext, graph: ArchivalNetworkGraph,
                           layout: ArchivalNetworkLayout) {
        for node in graph.nodes {
            guard let position = layout.positions[node.id] else { continue }
            let isSelected = selectedNodeId == node.id
            // The radius the label placement keeps clear of (#1384).
            let radius = ArchivalNetworkBuilder.drawnRadius(for: node, isSelected: isSelected)
            let rect = CGRect(x: position.x - radius, y: position.y - radius,
                              width: radius * 2, height: radius * 2)
            // Circle for a collection, rounded square for a class. The shapes carry the unit
            // distinction on their own, so a reader who never opens the legend still cannot
            // mistake a subject heading for a body of records.
            let shape = node.kind == .collection
                ? Path(ellipseIn: rect)
                : Path(roundedRect: rect, cornerRadius: radius * ArchivalNetworkBuilder.classCornerFraction)
            context.fill(shape, with: .color(isSelected
                                             ? node.category.color
                                             : node.category.color.opacity(0.62)))
            if isSelected {
                // `ArchivalNetworkBuilder.nodeReach(outerRadius:)` bounds this ring, a square's
                // corner included, from the same constants.
                let gap = ArchivalNetworkBuilder.selectionRingGap
                let outline = node.kind == .collection
                    ? Path(ellipseIn: rect.insetBy(dx: -gap, dy: -gap))
                    : Path(roundedRect: rect.insetBy(dx: -gap, dy: -gap),
                           cornerRadius: radius * ArchivalNetworkBuilder.selectedClassCornerFraction)
                context.stroke(outline, with: .color(.white),
                               lineWidth: ArchivalNetworkBuilder.selectionRingWidth)
            }
        }
    }

    private func drawFocus(_ context: inout GraphicsContext, graph: ArchivalNetworkGraph,
                           layout: ArchivalNetworkLayout) {
        let radius = ArchivalNetworkBuilder.focusRadius
        let rect = CGRect(x: layout.center.x - radius, y: layout.center.y - radius,
                          width: radius * 2, height: radius * 2)
        context.fill(Path(ellipseIn: rect), with: .color(Color.accentColor))
        context.stroke(Path(ellipseIn: rect.insetBy(dx: -2, dy: -2)), with: .color(.white),
                       lineWidth: 2)
        context.draw(Image(systemName: "archivebox.fill"),
                     in: rect.insetBy(dx: radius * 0.42, dy: radius * 0.42))
    }

    /// The node and focus labels (#1384), drawn last: each measured as it will be drawn, then
    /// placed in priority order — the focus always, on a plate over whatever lies under it, then
    /// the selected node and the others strongest first, each under its node or else above it
    /// (#1438), and only where it keeps clear of the labels already placed, of every other node's
    /// circle or square, and of the captions and the class box's border
    /// (`ArchivalNetworkBuilder.labelObstacles(_:)`, #1438). Before #1384 every label was drawn
    /// 8 pt under its node whatever lay there.
    private func drawLabels(_ context: inout GraphicsContext, graph: ArchivalNetworkGraph,
                            layout: ArchivalNetworkLayout) {
        var resolved: [String: GraphicsContext.ResolvedText] = [:]
        var sizes: [String: CGSize] = [:]
        // Every label at once, since a node's can depend on the others' (#1437).
        let drawn = ArchivalNetworkBuilder.drawnLabels(in: graph)
        for id in ArchivalNetworkBuilder.labelPriority(graph, selectedNodeId: selectedNodeId) {
            let text = context.resolve(labelText(drawn[id] ?? "", isFocus: id == graph.focus.id))
            resolved[id] = text
            sizes[id] = text.measure(in: CGSize(width: CGFloat.greatestFiniteMagnitude,
                                                height: .greatestFiniteMagnitude))
        }
        let requests = ArchivalNetworkBuilder.labelRequests(graph, layout: layout,
                                                            selectedNodeId: selectedNodeId,
                                                            sizes: sizes)
        let placed = GraphNodeLabels.place(requests,
                                           avoiding: ArchivalNetworkBuilder.labelObstacles(layout))
        if let plate = GraphNodeLabels.plate(for: requests, placed: placed) {
            GraphNodeLabels.drawPlate(&context, in: plate)
        }
        for (id, rect) in placed {
            if let text = resolved[id] {
                context.draw(text, at: CGPoint(x: rect.midX, y: rect.midY), anchor: .center)
            }
        }
    }

    /// A node's label styled as the canvas draws it (#1384): the focus's in 9 pt semibold, a
    /// node's in 8 pt secondary, each as `ArchivalNetworkBuilder.drawnLabels(in:)` draws it. The
    /// canvas measures exactly this text before placing it.
    /// - Parameters:
    ///   - label: The drawn label.
    ///   - isFocus: Whether it is the focus's.
    /// - Returns: The styled label.
    private func labelText(_ label: String, isFocus: Bool) -> Text {
        let text = Text(verbatim: label)
        return isFocus
            ? text.font(.system(size: 9, weight: .semibold)).foregroundStyle(Color.primary)
            : text.font(.system(size: 8)).foregroundStyle(Color.secondary)
    }

    /// The graph as drawn, which is the built graph unless a group filter is on.
    ///
    /// Filtering here rather than in the builder keeps the rebuild out of it: the underlying
    /// neighbourhood has not changed, only what is shown. `strongestMeasureValue` is recomputed
    /// over the survivors, which is exactly why the group card discloses the re-scale — the
    /// guide rings are fractions of the strongest link *drawn*, so a partner can sit at a
    /// different radius under the filter while meaning the same thing.
    private func drawnGraph(_ graph: ArchivalNetworkGraph) -> ArchivalNetworkGraph {
        guard showsOnlySelectedSector, let selectedSector else { return graph }
        let kept = graph.nodes.filter { $0.category == selectedSector }
        guard !kept.isEmpty else { return graph }
        return ArchivalNetworkGraph(
            focus: graph.focus,
            focusCategory: graph.focusCategory,
            nodes: kept,
            nodesAboveThreshold: graph.nodesAboveThreshold,
            partnersTotal: graph.partnersTotal,
            strongestMeasureValue: kept.map(\.measureValue).max() ?? graph.strongestMeasureValue,
            expandedUmbrella: graph.expandedUmbrella,
            expansion: graph.expansion)
    }

    // MARK: - Sector zones (#825f)

    /// The four custodian wedges as their own tap targets, **under** the node buttons.
    ///
    /// Order is the whole safety property here: these are emitted before ``hitAreas(_:layout:)``
    /// in the same `ZStack`, so a tap that lands on a node hits the node. A wedge covers a
    /// quarter of the canvas and would otherwise swallow every node in it.
    ///
    /// The wedge is a **quadrant of the canvas**, matching `drawSectors`' four 90° arcs, so the
    /// hit shape and the drawn shape are the same geometry rather than two descriptions of it. The
    /// custodian's caption, which the layout reserves just beyond the arc (#1470), is part of the
    /// target too, so a tap on the name selects the wedge it names.
    @ViewBuilder
    private func sectorZones(_ layout: ArchivalNetworkLayout, size: CGSize) -> some View {
        let quadrants: [(ArchivalRepositoryCategory, Double)] = [
            (.stateDepartment, 180), (.lotFile, 270), (.presidentialLibrary, 0),
            (.otherInstitution, 90),
        ]
        ForEach(quadrants, id: \.0) { category, start in
            Button {
                if selectedSector == category {
                    clearSector()
                } else {
                    selectedSector = category
                    showsOnlySelectedSector = false
                    selectedNodeId = nil
                }
            } label: {
                Path { path in
                    path.move(to: layout.center)
                    path.addArc(center: layout.center, radius: layout.outerRadius,
                                startAngle: .degrees(start), endAngle: .degrees(start + 90),
                                clockwise: false)
                    path.closeSubpath()
                }
                .fill(Color.clear)
                .contentShape(Path { path in
                    path.move(to: layout.center)
                    path.addArc(center: layout.center, radius: layout.outerRadius,
                                startAngle: .degrees(start), endAngle: .degrees(start + 90),
                                clockwise: false)
                    path.closeSubpath()
                    if let caption = layout.captions[category] { path.addRect(caption.rect) }
                })
            }
            .buttonStyle(.plain)
            .frame(width: size.width, height: size.height)
            .accessibilityLabel(category.displayName)
            .accessibilityHint(String(localized: "archival.network.sector.hint",
                                      defaultValue: "Select to inspect this custodian’s partners as a group"))
        }
    }

    /// Restores all four sectors and drops any group filter.
    private func clearSector() {
        selectedSector = nil
        showsOnlySelectedSector = false
    }

    /// The partners in the inspected sector, drawn or not.
    private func sectorPartners(_ graph: ArchivalNetworkGraph) -> [ArchivalNetworkNode] {
        guard let selectedSector else { return [] }
        return graph.nodes.filter { $0.category == selectedSector }
    }

    // MARK: - Hit areas

    @ViewBuilder
    private func hitAreas(_ graph: ArchivalNetworkGraph,
                          layout: ArchivalNetworkLayout) -> some View {
        ForEach(graph.nodes) { node in
            if let position = layout.positions[node.id] {
                Button {
                    selectedNodeId = selectedNodeId == node.id ? nil : node.id
                } label: {
                    Circle().fill(Color.clear).frame(width: 48, height: 48)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                // Before `.position`, so on iOS a long press lifts the node and opens the menu
                // beside it; written after, the menu's view was the whole canvas (#1518).
                .contextMenu { nodeActions(node) }
                .position(position)
                .accessibilityLabel(node.label)
                .accessibilityValue(accessibilityValue(for: node, in: graph))
                .accessibilityHint(String(localized: "archival.network.node.hint",
                                          defaultValue: "Select to see this link’s detail; right-click or long-press for actions"))
            }
        }
    }

    private func accessibilityValue(for node: ArchivalNetworkNode,
                                    in graph: ArchivalNetworkGraph) -> String {
        let kind = node.kind == .collection
            ? String(localized: "archival.network.kind.collection", defaultValue: "collection")
            : String(localized: "archival.network.kind.class",
                     defaultValue: "central-file class")
        return String(format: String(localized: "archival.network.node.a11y %@ %@ %@",
                                     defaultValue: "%1$@, %2$@, %3$@"),
                      kind, node.category.displayName,
                      measure.detail(shared: node.sharedVolumeCount,
                                     documents: node.sharedDocumentCount))
    }

    @ViewBuilder
    private func nodeActions(_ node: ArchivalNetworkNode) -> some View {
        switch node.kind {
        case .collection:
            if let record = collections.first(where: { $0.id == node.id }) {
                Button {
                    recentre(on: record)
                } label: {
                    Label(String(localized: "archival.network.recentre",
                                 defaultValue: "Explore This Collection"),
                          systemImage: "point.3.connected.trianglepath.dotted")
                }
                Button {
                    onOpenNeighbors(record)
                } label: {
                    Label(String(localized: "archival.network.neighbors",
                                 defaultValue: "Show Archival Neighbors"),
                          systemImage: "square.stack.3d.up")
                }
                // #825b: the approved dock listed this beside the other two and it was dropped
                // unrecorded. Archival Neighbors reads the LOCAL index, so for a reader with few
                // volumes indexed it answers honestly-empty — and without this the dock had no
                // route at all to what the app knows about the collection corpus-wide.
                Button {
                    onOpenCollection(record)
                } label: {
                    Label(String(localized: "archival.network.openCollection",
                                 defaultValue: "Open Collection"),
                          systemImage: "archivebox")
                }
            }
        case .centralFileClass:
            // A class routes to the class-keyed neighbours query, never to a collection detail —
            // it is not a collection and has no record to open.
            Button {
                onOpenClassNeighbors(node.name)
            } label: {
                Label(String(localized: "archival.network.classNeighbors",
                             defaultValue: "Show Documents in This Class"),
                      systemImage: "square.stack.3d.up")
            }
        }
    }

    // MARK: - Info dock

    /// Permanently reserved (CA-8 Win-6): the canvas must not resize when a node is selected, or
    /// every other node moves under the reader's finger at the moment they tap one.
    private func infoDock(_ graph: ArchivalNetworkGraph) -> some View {
        ArchivalNetworkInfoDock(isCompact: isShortScreen) {
            if let node = graph.nodes.first(where: { $0.id == selectedNodeId }) {
                selectedCard(node, in: graph)
            } else if let selectedSector {
                groupCard(selectedSector, in: graph)
            } else {
                dockPlaceholder(graph)
            }
        }
    }

    /// What one custodian's partners amount to, for a reader who tapped the wedge rather than a
    /// node (#825f).
    ///
    /// The strongest partner is named because "four of twelve" is a shape without a subject; the
    /// reader's next question is always which one. `Show Only This Group` **re-scales the
    /// radius**, since the rings are fractions of the strongest link *drawn*, and dropping the
    /// other sectors can change which link that is — so the card says so rather than letting the
    /// same collection appear to move.
    @ViewBuilder
    private func groupCard(_ category: ArchivalRepositoryCategory,
                           in graph: ArchivalNetworkGraph) -> some View {
        let partners = sectorPartners(graph)
        let strongest = partners.max { $0.sharedVolumeCount < $1.sharedVolumeCount }
        Text(category.displayName).font(.headline)
        Text(String(localized: "archival.network.group.caption",
                    defaultValue: "Group — select any wedge to inspect it on its own, or a node for one collection."))
            .font(.caption).foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        if partners.isEmpty {
            Text(String(format: String(
                localized: "archival.network.group.none %@",
                defaultValue: "None of this focus’s partners above the link threshold are held by %@. Lowering the threshold may bring some in."),
                category.displayName.lowercased()))
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            // Row L139 (the owner's answer 668): one partner "is held", and each count's noun agrees with it.
            Text(CountCopy.phrase(partners.count,
                                  one: String(localized: "archival.network.group.detail.one",
                                              defaultValue: "%1$@ of %2$@ is held by %3$@. Strongest: %4$@, %5$@."),
                                  many: String(localized: "archival.network.group.detail.many",
                                               defaultValue: "%1$@ of %2$@ are held by %3$@. Strongest: %4$@, %5$@."),
                                  then: [CountCopy.phrase(graph.nodes.count,
                                                          one: String(localized: "archival.network.group.partners.one",
                                                                      defaultValue: "this focus’s %@ partner"),
                                                          many: String(localized: "archival.network.group.partners.many",
                                                                       defaultValue: "this focus’s %@ partners")),
                                         category.displayName.lowercased(),
                                         // Cut like every name inside a panel sentence (#1468).
                                         ArchivalNetworkBuilder.sentenceName(strongest?.label ?? ""),
                                         CountCopy.phrase(strongest?.sharedVolumeCount ?? 0,
                                                          one: String(localized: "archival.network.group.sharedVolumes.one",
                                                                      defaultValue: "%@ shared volume"),
                                                          many: String(localized: "archival.network.group.sharedVolumes.many",
                                                                       defaultValue: "%@ shared volumes"))]))
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if showsOnlySelectedSector {
                Text(String(localized: "archival.network.group.rescaled",
                            defaultValue: "Only this group is drawn, and the rings have re-scaled to its strongest link — distances are not comparable with the full graph."))
                    .font(.caption.weight(.medium)).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 12) {
                Button {
                    showsOnlySelectedSector.toggle()
                } label: {
                    Label(showsOnlySelectedSector
                          ? String(localized: "archival.network.group.showAll",
                                   defaultValue: "Show Every Group")
                          : String(localized: "archival.network.group.only",
                                   defaultValue: "Show Only This Group"),
                          systemImage: "line.3.horizontal.decrease")
                }
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .labelStyle(.titleAndIcon)
        }
    }

    /// The selected node's card (#1468): `ArchivalNetworkNodeCard`, which keeps the actions in the
    /// dock however long the name is.
    private func selectedCard(_ node: ArchivalNetworkNode,
                              in graph: ArchivalNetworkGraph) -> some View {
        ArchivalNetworkNodeCard(
            name: node.label,
            caption: node.kind == .collection
                ? node.category.displayName
                : String(localized: "archival.network.class.caption.v2",
                         defaultValue: "Central-file class — a subject heading inside one of the State Department’s central filing systems, not a collection"),
            detail: ArchivalNetworkBuilder.cardDetail(for: node, in: graph, usage: usage),
            isCompact: isShortScreen) {
                nodeActions(node)
            }
    }

    @ViewBuilder
    private func dockPlaceholder(_ graph: ArchivalNetworkGraph) -> some View {
        Text(String(localized: "archival.network.dock.title",
                    defaultValue: "Select a node to see the link"))
            .font(.subheadline.weight(.medium))
        Text(dockSummary(graph))
            .font(.caption).foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        HStack(spacing: 14) {
            legendKey(shape: "circle.fill",
                      text: String(localized: "archival.network.legend.collection",
                                   defaultValue: "Collection"))
            legendKey(shape: "square.fill",
                      text: String(localized: "archival.network.legend.class",
                                   defaultValue: "Central-file class"))
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
    }

    private func legendKey(shape: String, text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: shape).foregroundStyle(ArchivalRepositoryCategory.stateDepartment.color)
            Text(text)
        }
    }

    /// The dock's first sentence: how many of the nodes above the threshold are drawn, and how
    /// the rings scale (#1478). Both counts are grouped ("1,204") and the noun is singular at one;
    /// the owner's wording has no verb that has to agree with the first count.
    ///
    /// - Parameters:
    ///   - drawn: Nodes on the canvas.
    ///   - aboveThreshold: Nodes whose link clears the threshold, drawn or held back.
    ///   - strongest: The strongest link, already formatted for the current measure.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The sentence.
    static func dockSummarySentence(drawn: Int, aboveThreshold: Int, strongest: String,
                                    locale: Locale = .autoupdatingCurrent) -> String {
        String(format: String(
            localized: "archival.network.dock.summary.v3 %@ %@ %@",
            defaultValue: "%1$@ of the %2$@ above the current threshold drawn. Distance from the center shows link strength. The dashed rings mark three quarters, one half, and one quarter of the strongest link here (%3$@)."),
            drawn.formatted(.number.locale(locale)),
            CountCopy.phrase(aboveThreshold,
                             one: String(localized: "archival.network.dock.nodes.one", defaultValue: "%@ node"),
                             many: String(localized: "archival.network.dock.nodes.many", defaultValue: "%@ nodes"),
                             locale: locale),
            strongest)
    }

    /// The dock's standing sentence — what is drawn, what the rings mean here, and what the cap
    /// withheld. It is the mode's whole disclosure, so it is always visible when nothing is
    /// selected rather than tucked behind an info button.
    private func dockSummary(_ graph: ArchivalNetworkGraph) -> String {
        let strongest: String
        switch measure {
        case .sharedVolumes:
            strongest = graph.strongestMeasureValue
                .formatted(.percent.precision(.fractionLength(0)))
        case .sharedDocuments:
            strongest = Int(graph.strongestMeasureValue).formatted(.number)
        }
        // Numerator and denominator count the same population. The first draft put the drawn
        // nodes — class squares included — over a count of collections only, so an expanded
        // umbrella could report drawing more collections than were co-cited at all.
        var text = Self.dockSummarySentence(drawn: graph.nodes.count,
                                            aboveThreshold: graph.nodesAboveThreshold,
                                            strongest: strongest)
        // #1643: each of the three has a form for one, in `ArchivalCounts`, where a test can call
        // it. With one class drawn the last read "The 1 squares are central-file classes".
        text += " " + ArchivalCounts.networkPartners(graph.partnersTotal)
        if graph.isCapped {
            text += " " + ArchivalCounts.networkHeldBack(graph.withheldCount)
        }
        if graph.classNodeCount > 0 {
            text += " " + ArchivalCounts.networkClassSquares(graph.classNodeCount)
        }
        return text
    }

    // MARK: - Empty states

    @ViewBuilder
    private var emptyState: some View {
        VStack(spacing: 8) {
            if focus == nil {
                ContentUnavailableView(
                    String(localized: "archival.network.empty.title",
                           defaultValue: "Choose a Collection"),
                    systemImage: "point.3.connected.trianglepath.dotted",
                    description: Text(String(localized: "archival.network.empty.detail",
                                             defaultValue: "Pick a collection to see which other bodies of records the same volumes drew on."))
                )
            } else if graph?.nodes.isEmpty == true {
                ContentUnavailableView(
                    String(localized: "archival.network.none.title",
                           defaultValue: "No Co-Cited Collections"),
                    systemImage: "circle.dashed",
                    description: Text(String(format: String(
                        localized: "archival.network.none.detail.v2 %@ %@",
                        defaultValue: "No other collection shares two or more volumes with %1$@ above the current threshold. %2$@"),
                        focus?.name ?? "",
                        minimumStrength > 0.05
                            ? String(localized: "archival.network.none.lower",
                                     defaultValue: "Lower the threshold, or choose a more widely cited collection.")
                            : String(localized: "archival.network.none.floor",
                                     defaultValue: "The threshold is already at its lowest, so this collection simply shares no volumes with another — choose a more widely cited one.")))
                )
            } else {
                ProgressView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Focus picker

    private var focusPicker: some View {
        NavigationStack {
            List(focusCandidates, id: \.id) { record in
                Button {
                    recentre(on: record)
                    isChoosingFocus = false
                } label: {
                    VStack(alignment: .leading, spacing: 1) {
                        // Three lines at most (#1468): 271 authority names run past 100
                        // characters, up to several hundred; the whole name is the row's tooltip
                        // and its accessibility label.
                        Text(record.name).font(.callout)
                            .lineLimit(3)
                            .help(record.name)
                            .accessibilityLabel(record.name)
                        Text(CountCopy.phrase(record.volumeIds.count,
                                              one: String(localized: "archival.network.picker.caption.one",
                                                          defaultValue: "%2$@ · cited by %1$@ volume"),
                                              many: String(localized: "archival.network.picker.caption.many",
                                                           defaultValue: "%2$@ · cited by %1$@ volumes"),
                                              then: [record.repository ?? ArchivalRepositoryCategory.from(record).displayName]))
                            .font(.caption2).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }.measuresLastRows()
            .searchable(text: $searchText,
                        prompt: Text(String(localized: "archival.network.picker.prompt",
                                            defaultValue: "Set focus collection…")))
            .navigationTitle(String(localized: "archival.network.picker.title",
                                    defaultValue: "Focus Collection"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "common.cancel", defaultValue: "Cancel")) {
                        isChoosingFocus = false
                    }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 460)
        #endif
    }

    /// Collections offered as a focus: those citing enough volumes to have a neighbourhood at
    /// all, most widely cited first, narrowed by the search field.
    private var focusCandidates: [AuthorityCollectionRecord] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return collections
            .filter { $0.volumeIds.count >= ArchivalNetworkBuilder.minimumSharedVolumes }
            .filter {
                query.isEmpty || $0.name.lowercased().contains(query)
                    || ($0.repository?.lowercased().contains(query) ?? false)
            }
            .sorted { a, b in
                if a.volumeIds.count != b.volumeIds.count {
                    return a.volumeIds.count > b.volumeIds.count
                }
                return a.id < b.id
            }
            .prefix(200)
            .map { $0 }
    }

    // MARK: - Actions

    private func recentre(on record: AuthorityCollectionRecord) {
        if let focus, focus.id != record.id { history.append(focus) }
        selectedNodeId = nil
        resetViewport()
        focus = record
    }

    private func resetViewport() {
        let apply = {
            scale = 1; steadyScale = 1; panOffset = .zero; steadyPan = .zero
        }
        if reduceMotion { apply() } else { withAnimation(.easeOut(duration: 0.25)) { apply() } }
    }

    /// Opens on the most widely cited collection that is not the umbrella — the umbrella is a
    /// neighbour of nearly everything, so centring on it would open the mode on its least
    /// informative picture.
    private func seedFocus() -> AuthorityCollectionRecord? {
        collections
            .filter { $0.id != ArchivalCollectionsData.umbrellaCollectionId }
            .max { a, b in
                if a.volumeIds.count != b.volumeIds.count {
                    return a.volumeIds.count < b.volumeIds.count
                }
                return a.id > b.id
            }
    }

    /// Rebuilds the neighbourhood **off the main actor**.
    ///
    /// The scan touches every one of the 4,432 authority records with two set intersections, and
    /// an expanded umbrella additionally walks 10,446 class keys. That is not main-thread work,
    /// and the threshold slider fires it on every step.
    /// Exports the drawn neighbourhood — exactly what the graph shows, with the caveats that
    /// make a link readable.
    private func exportNeighbourhood(_ graph: ArchivalNetworkGraph) {
        let table = ChartInspectorData(
            id: "archival.network",
            // The focus's label, which names its repository when a row carries its name (#1437).
            title: String(format: String(localized: "archival.export.title.network %@",
                                         defaultValue: "Co-cited with %@"), graph.focusLabel),
            columns: [
                String(localized: "archival.table.unit", defaultValue: "Archival unit"),
                String(localized: "archival.export.column.kind", defaultValue: "Kind"),
                String(localized: "archival.table.custodian", defaultValue: "Custodian"),
                String(localized: "archival.export.column.sharedVolumes",
                       defaultValue: "Shared volumes"),
                String(localized: "archival.export.column.sharedDocuments",
                       defaultValue: "Jointly supplied documents"),
                String(localized: "archival.export.column.strength",
                       defaultValue: "Share of strongest link"),
            ],
            rowCells: graph.nodes.map(ArchivalNetworkBuilder.exportCells(for:)))
        onExport(ArchivalExportRequest(
            table: table,
            provenance: ArchivalAnalyticsExport.network(
                focusName: graph.focusLabel, measure: measure, drawn: graph.nodes.count,
                aboveThreshold: graph.nodesAboveThreshold, partnersTotal: graph.partnersTotal,
                counted: CollectionAuthorityStore.seriesCount)))
    }

    private func rebuild() async {
        if focus == nil { focus = seedFocus() }
        guard let focus else {
            graph = nil
            return
        }
        let inputs = (collections: collections, usage: usage, focus: focus, measure: measure,
                      threshold: minimumStrength, expansion: expansion)
        let built = await Task.detached(priority: .userInitiated) {
            ArchivalNetworkBuilder.graph(
                focus: inputs.focus, in: inputs.collections, usage: inputs.usage,
                measure: inputs.measure, minimumRelativeStrength: inputs.threshold,
                expansion: inputs.expansion)
        }.value
        // `.task(id:)` cancels this Task when the token changes, but a *detached* child is not
        // cancelled with it — so a superseded scan can still return, and the slower of two
        // overlapping rebuilds would win. Dropping a cancelled result is what makes the last
        // token the one on screen.
        guard !Task.isCancelled else { return }
        graph = built
        if !built.nodes.contains(where: { $0.id == selectedNodeId }) { selectedNodeId = nil }
    }
}

// MARK: - Caption font

extension ArchivalNetworkBuilder {

    /// The font the canvas draws every caption in — the custodians' and the class box's: the
    /// system font at `captionPointSize`, semibold, which `measuredCaptionSize(_:)` measures and
    /// `ArchivalNetworkCaptionTests` holds the two to (#1470).
    static var captionFont: Font { .system(size: captionPointSize, weight: .semibold) }
}

// MARK: - ArchivalNetworkInfoDock

/// The info dock's fixed geometry (CA-8 Win-6), which the dock draws and the selected node's card
/// budgets its lead against (#1468).
enum ArchivalNetworkDock {

    /// The dock's height: 168 pt, and 116 pt at compact height (iPhone landscape), where a taller
    /// dock and the 150 pt canvas would not both fit in the sheet.
    /// - Parameter isCompact: Whether the vertical size class is compact.
    /// - Returns: The height in points.
    static func height(isCompact: Bool) -> CGFloat { isCompact ? 116 : 168 }

    /// The space between the dock's edges and what it shows, on every side.
    static let padding: CGFloat = 16

    /// The most height the selected node's card may give its heading and actions: the dock's, less
    /// its padding above and below — so the actions end inside the dock before it scrolls.
    /// - Parameter isCompact: Whether the vertical size class is compact.
    /// - Returns: The height in points.
    static func leadHeight(isCompact: Bool) -> CGFloat { height(isCompact: isCompact) - 2 * padding }
}

/// The info dock under the canvas: a fixed-height, scrolling panel, so the canvas never moves under
/// a tap (CA-8 Win-6). It shows the selected node's card, the inspected wedge's group card or the
/// placeholder; `ArchivalNetworkNodeCardTests` hosts it with a card to read where the actions land.
///
/// Version history:
///   1.0 — 2026-10-01: #1468 review round 1 — drawn out of `ArchivalNetworkView.infoDock(_:)` so its
///          geometry has one source
struct ArchivalNetworkInfoDock<Content: View>: View {

    /// Whether the vertical size class is compact.
    let isCompact: Bool
    /// What the dock shows.
    @ViewBuilder let content: () -> Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) { content() }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(ArchivalNetworkDock.padding)
        }
        .frame(height: ArchivalNetworkDock.height(isCompact: isCompact))
    }
}

// MARK: - ArchivalNetworkNodeCard

/// The info dock's card for a selected node (#1468): its name, its actions, then what it is and
/// the link's detail sentence — in that order, so at the default text size no name can push the
/// actions out of the dock.
///
/// The dock is a fixed height so the canvas never moves under a tap (CA-8 Win-6): 168 pt, and
/// 116 pt at compact height (`ArchivalNetworkDock`). The name was drawn whole, as a `.headline`
/// above everything else, and selecting Indexed Central Files drew its 2,150-character front-matter
/// paragraph above the buttons, which fell below the fold. The data fix names that record by its
/// printed title (#1468, decision D11), but many authority names still run past 100 characters, so
/// the card holds the heading to `headingLineLimit` lines — one at compact height — cut at the end,
/// and its whole text is the heading's `.help` and accessibility label.
///
/// The actions wrap (`FlowLayout`), each on one line, and the heading takes only the height they
/// leave of `ArchivalNetworkDock.leadHeight(isCompact:)` (`ArchivalNetworkCardLead`). Measured by
/// `ArchivalNetworkNodeCardTests`, which hosts the dock and reads each button's frame: the three a
/// collection offers are 204, 217 and 156 pt wide, so in an iPhone's portrait dock (402 or 375 pt)
/// they take a row each, 102 pt, and leave the heading one line; on an iPhone 17 Pro Max (440 pt)
/// they take two rows and leave it two; at compact height they fit one row. At
/// larger text sizes the rows grow past the fixed dock, which then scrolls to them: the heading
/// still yields its lines, but no heading can leave the actions room that is not there.
///
/// Version history:
///   1.0 — 2026-10-01: #1468
///   1.1 — 2026-10-01: #1468 review round 1 — the actions wrap instead of scrolling sideways, where
///          on an iPhone in portrait "Open Collection" sat past the dock's edge with nothing to say
///          so, and the heading yields lines to them
struct ArchivalNetworkNodeCard<Actions: View>: View {

    /// The node's label, whole.
    let name: String
    /// What the node is: its custodian, or the central-file class caption.
    let caption: String
    /// The link's detail sentence (`ArchivalNetworkBuilder.cardDetail(for:in:usage:)`).
    let detail: String
    /// Whether the dock is the compact-height one, which holds the heading to one line.
    let isCompact: Bool
    /// The node's actions.
    @ViewBuilder let actions: () -> Actions

    /// The most lines the heading takes in the regular dock.
    static var headingLineLimit: Int { 3 }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            lead
            Text(caption)
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(detail)
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// The card from its top through its actions — what the dock must always show.
    var lead: some View {
        ArchivalNetworkCardLead(maxHeight: ArchivalNetworkDock.leadHeight(isCompact: isCompact)) {
            Text(name)
                .font(.headline)
                .lineLimit(isCompact ? 1 : Self.headingLineLimit)
                .truncationMode(.tail)
                .help(name)
                .accessibilityLabel(name)
            FlowLayout(spacing: 8) { actions() }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .labelStyle(.titleAndIcon)
                .lineLimit(1)
        }
    }
}

/// The selected node's card from its heading through its actions (#1468): the first subview, the
/// heading, over the rest, each at the full width — the heading given only the height the others
/// leave of `maxHeight`, so where the actions need more rows it draws fewer of its lines. A text
/// given less height than its line limit draws the lines that fit, cut at the end, and never fewer
/// than one.
///
/// Version history:
///   1.0 — 2026-10-01: #1468 review round 1
struct ArchivalNetworkCardLead: Layout {

    /// The most height the lead may take: `ArchivalNetworkDock.leadHeight(isCompact:)`.
    let maxHeight: CGFloat
    /// The space between the heading and the actions.
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = measured(width: proposal.width, subviews: subviews)
        let height = sizes.reduce(0) { $0 + $1.height } + spacing * CGFloat(max(sizes.count - 1, 0))
        return CGSize(width: proposal.width ?? sizes.map(\.width).max() ?? 0, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews,
                       cache: inout ()) {
        var y = bounds.minY
        for (subview, size) in zip(subviews, measured(width: bounds.width, subviews: subviews)) {
            subview.place(at: CGPoint(x: bounds.minX, y: y),
                          proposal: ProposedViewSize(width: bounds.width, height: size.height))
            y += size.height + spacing
        }
    }

    /// Each subview's size at `width`: every one after the first at its own height, and the first
    /// at the height they leave of `maxHeight`.
    private func measured(width: CGFloat?, subviews: Subviews) -> [CGSize] {
        guard let heading = subviews.first else { return [] }
        let rest = subviews.dropFirst().map { $0.sizeThatFits(ProposedViewSize(width: width, height: nil)) }
        let taken = rest.reduce(0) { $0 + $1.height } + spacing * CGFloat(rest.count)
        let room = max(maxHeight - taken, 0)
        return [heading.sizeThatFits(ProposedViewSize(width: width, height: room))] + rest
    }
}
