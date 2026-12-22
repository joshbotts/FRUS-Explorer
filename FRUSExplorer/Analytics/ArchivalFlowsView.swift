// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - ArchivalFlowsView

/// Where FRUS's editors sent the reader when they cross-referenced one document from another,
/// aggregated to the archival unit each document came from — the Flows mode (#765, design
/// direction 2b), over the bundled `provenance-flow-index.json` (#764).
///
/// ## The sentence this surface owes
/// 94.6% of these references are footnotes. A ribbon says *the editors, annotating material from
/// this collection, pointed the reader at material from that one* — it does **not** say the two
/// archives cite each other. The share is recomputed from the artifact so it cannot go stale.
///
/// ## No silent truncation
/// A focused collection can have up to 240 destinations. The diagram draws the ten heaviest as
/// blocks and folds every remaining one into a single dashed remainder block that states its own
/// count and reference total, and expands to a full list. Nothing is dropped without being
/// counted somewhere the reader can see.
///
/// ## Two layers, never added together (#784)
/// The `References` picker switches the diagram between two bodies of evidence: references
/// between **printed** documents (the original, `provenance-flow-index.json`) and footnote
/// citations of material FRUS **did not print** (`external-citation-index.json`). Same claim
/// shape, different evidence, different disclosures — `caveats(_:)` branches, and so does the
/// export's methods statement, because the printed layer's "94.6% are footnotes" and
/// class-exclusion sentences describe a measurement the unprinted table is not.
///
/// Version history:
///   1.0 — Session 2026-08-09: #765 stage 2
///   1.1 — Session 2026-08-10 (#784): the unprinted layer, its picker, and its own caveats
///   1.2 — 2026-12-06 (row L118: no count of the device's, since the whole-series export it builds states the whole published series)
///   1.3 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`, and a
///      verb or pronoun a count governs agrees with it (the owner's answer 668); the diagram's caption is built by
///      count
///   1.4 — 2026-12-22 (row L171, the owner's answer 798): the coverage caption counts the volumes the diagrams draw from,
///      and a collection with nothing to draw has a sentence for each layer and direction (`noFlowsSentence`)
struct ArchivalFlowsView: View {

    /// The bundled flow index.
    let index: ProvenanceFlowIndex
    /// The bundled footnote-citation index (#784), or `nil` when the resource is unavailable —
    /// in which case the layer picker is withheld rather than offering an empty diagram.
    let externalIndex: ExternalCitationIndex?
    /// Manifest entries by volume id, so the unprinted layer can state the era it actually covers.
    let entriesById: [String: VolumeManifestEntry]
    /// The bundled authority, for names and repositories.
    let authority: CollectionAuthorityIndex
    /// Opens a collection's own authority record (#825b).
    let onOpenCollection: (AuthorityCollectionRecord) -> Void
    /// Opens Archival Neighbors for a collection.
    let onOpenNeighbors: (AuthorityCollectionRecord) -> Void
    /// Hands a table and its methods statement up to the shell, which owns the share sheet.
    let onExport: (ArchivalExportRequest) -> Void

    /// The focused collection, or `nil` for the corpus-wide view.
    @State private var focus: AuthorityCollectionRecord?
    /// Which way the focused hand-off runs.
    @State private var direction: ArchivalFlowDirection = .outgoing
    /// Which body of references is drawn (#784).
    @State private var layer: ArchivalFlowLayer = .betweenPrinted
    /// The selected endpoint's id, which pins the flow card.
    @State private var selectedEndpointId: String?
    /// Whether the remainder block has been expanded into a list.
    @State private var isRemainderExpanded = false
    /// Whether the focus picker is showing.
    @State private var isChoosingFocus = false
    /// The focus search field's text.
    @State private var searchText = ""

    /// The derivation. Cached in state rather than computed per body pass: the corpus-wide view
    /// sorts all 4,864 stored flows, and a focused view linear-scans them after a `firstIndex`
    /// over 1,108 ids — cheap once, wasteful on every frame.
    @State private var cached: ArchivalFlowsData?

    var body: some View {
        let data = cached ?? ArchivalFlowsData.corpusWide(index: index, authority: authority)
        content(data)
            .sheet(isPresented: $isChoosingFocus) { focusPicker }
            .task(id: "\(focus?.id ?? "")|\(direction.rawValue)|\(layer.rawValue)") { await rebuild() }
    }

    /// Rebuilds off the main actor, for the same reason the Network does.
    private func rebuild() async {
        let inputs = (index: index, external: externalIndex, entries: entriesById,
                      authority: authority, focus: focus, direction: direction, layer: layer)
        let built = await Task.detached(priority: .userInitiated) {
            if inputs.layer == .toUnprinted, let external = inputs.external {
                guard let focus = inputs.focus else {
                    return ArchivalFlowsData.corpusWideExternal(index: external,
                                                                authority: inputs.authority,
                                                                entriesById: inputs.entries)
                }
                return ArchivalFlowsData.focusedExternal(on: focus, direction: inputs.direction,
                                                         index: external,
                                                         authority: inputs.authority,
                                                         entriesById: inputs.entries)
            }
            guard let focus = inputs.focus else {
                return ArchivalFlowsData.corpusWide(index: inputs.index,
                                                    authority: inputs.authority)
            }
            return ArchivalFlowsData.focused(on: focus, direction: inputs.direction,
                                             index: inputs.index, authority: inputs.authority)
        }.value
        // A detached child outlives its parent's cancellation; without this a superseded
        // derivation could land after the current one and pin the wrong diagram.
        guard !Task.isCancelled else { return }
        cached = built
    }

    @ViewBuilder
    private func content(_ data: ArchivalFlowsData) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            intro(data)
            filterRow
            if data.focus == nil {
                corpusWideCard(data)
            } else if data.endpoints.isEmpty {
                noFlowsState(data)
            } else {
                diagramCard(data)
                if isRemainderExpanded { remainderList(data) }
            }
            if let selected = data.endpoints.first(where: { $0.id == selectedEndpointId }),
               !selected.isRemainder {
                flowCard(selected, data: data)
            }
            caveats(data)
        }
    }

    // MARK: - Intro and filters

    /// Flows keeps a **two-sentence** on-page intro. #838 item 2, RATIFIED — not an oversight.
    ///
    /// The handoff's interaction rule is "on-page text stays to one plain line + the denominator
    /// line", and every other archival mode obeys it. This one does not, and the exception is the
    /// handoff's own: the diagram is unreadable until the reader knows what it is counting.
    /// Collections shows collections and Network shows collections; a reader can name those before
    /// the chart loads. A *flow* here is neither a relationship between archives nor a citation
    /// count — it is where an editor sent a reader while annotating, which no label on the diagram
    /// can convey and which a reader will otherwise mis-read as the archives being connected. The
    /// unprinted layer is worse: "unprinted material" means a document FRUS declined to print but
    /// pointed at, and nothing on screen says so.
    ///
    /// There is also **no denominator line**, because the denominators are inside the measured
    /// sentence — `unprintedCaveats` states citations found, citations joined, and volumes
    /// contributing out of volumes scanned, all read off the artifact. A separate denominator line
    /// would repeat them.
    ///
    /// The alternative — conform, and move both sentences into the ⓘ — was rejected because the
    /// misreading it prevents happens *before* a reader has any reason to open a popover. Pinned
    /// by `ArchivalCopyRulesTests.flowsKeepsItsRatifiedTwoSentenceIntro` so a later "make every
    /// mode conform" pass has to change the decision rather than the code.
    private func intro(_ data: ArchivalFlowsData) -> some View {
        Text(data.layer == .toUnprinted
             ? String(localized: "archival.flows.intro.unprinted",
                      defaultValue: "FRUS editors often include references to documents they did not print, and say where they are filed. Added up across the series, those pointers show where in the archives the editors sent readers for records they left out.")
             : String(localized: "archival.flows.intro",
                      defaultValue: "When a FRUS editor annotated one published document by pointing to another, the two documents sometimes came from different archives. Added up across the series, those pointers map the research paths the editors walked between bodies of records."))
            .font(.callout)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private var filterRow: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { filterChips; Spacer(minLength: 0) }
            VStack(alignment: .leading, spacing: 8) { filterChips }
        }
    }

    @ViewBuilder
    private var filterChips: some View {
        if externalIndex != nil {
            Picker(String(localized: "archival.flows.layer", defaultValue: "References"),
                   selection: $layer) {
                ForEach(ArchivalFlowLayer.allCases) { option in
                    Text(option.title).tag(option)
                }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 340)
            .onChange(of: layer) { _, _ in
                // The two layers have different vocabularies: a collection the printed layer knows
                // may appear in no footnote citation at all. Clearing the focus is what stops the
                // switch landing on an empty diagram with no explanation.
                focus = nil
                selectedEndpointId = nil
                isRemainderExpanded = false
            }
        }

        Button {
            isChoosingFocus = true
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "scope").font(.caption2)
                Text(String(localized: "archival.flows.focus", defaultValue: "Focus"))
                    .font(.caption).foregroundStyle(.secondary)
                Text(focus?.name ?? String(localized: "archival.flows.focus.all",
                                           defaultValue: "The whole series"))
                    .font(.caption.weight(.medium)).lineLimit(1)
                Image(systemName: "chevron.down").font(.caption2).foregroundStyle(.secondary)
            }
        }
        .buttonStyle(.bordered)
        .controlSize(.small)

        if focus != nil {
            Button {
                clearFocus()
            } label: {
                Label(String(localized: "archival.flows.clearFocus", defaultValue: "Clear focus"),
                      systemImage: "xmark.circle.fill")
                    .font(.caption)
                    .labelStyle(.iconOnly)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .accessibilityLabel(String(localized: "archival.flows.clearFocus",
                                       defaultValue: "Clear focus"))

            Picker(String(localized: "archival.flows.direction", defaultValue: "Direction"),
                   selection: $direction) {
                ForEach(ArchivalFlowDirection.allCases) { option in
                    Text(option.title).tag(option)
                }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 200)
            .onChange(of: direction) { _, _ in
                selectedEndpointId = nil
                isRemainderExpanded = false
            }
        }

        // CSV only, for the same reason as the Network: the ribbons are a `Canvas`, and no figure
        // has ever been rendered from one in this app.
        AnalyticsSectionExportControl(exportCSV: { export(cached) })
    }

    /// Exports the diagram's rows — every destination, including the ones folded into the
    /// remainder block, because a CSV that stopped at the drawn blocks would be the silent
    /// truncation the diagram itself refuses.
    private func export(_ data: ArchivalFlowsData?) {
        let data = data ?? ArchivalFlowsData.corpusWide(index: index, authority: authority)
        let title: String
        let axis: String
        let columns: [String]
        let rows: [[String]]
        if let focus = data.focus {
            title = String(format: String(localized: "archival.export.title.flows %@ %@",
                                          defaultValue: "%1$@ — %2$@"),
                           focus.name, direction.title)
            if data.layer == .toUnprinted {
                axis = direction == .outgoing
                    ? String(localized: "archival.export.axis.flows.unprinted.outgoing",
                             defaultValue: "Unprinted material this collection’s footnotes name")
                    : String(localized: "archival.export.axis.flows.unprinted.incoming",
                             defaultValue: "Footnotes naming unprinted material in this collection")
            } else {
                axis = direction == .outgoing
                    ? String(localized: "archival.export.axis.flows.outgoing",
                             defaultValue: "References out of this collection")
                    : String(localized: "archival.export.axis.flows.incoming",
                             defaultValue: "References into this collection")
            }
            columns = [
                String(localized: "archival.table.unit", defaultValue: "Archival unit"),
                String(localized: "archival.table.custodian", defaultValue: "Custodian"),
                String(localized: "archival.export.unit.references", defaultValue: "References"),
            ]
            rows = data.allEndpoints.map {
                [$0.label, $0.category.displayName, "\($0.count)"]
            }
        } else {
            title = data.layer == .toUnprinted
                ? String(localized: "archival.flows.top.title.unprinted",
                         defaultValue: "The heaviest pointers to unprinted material")
                : String(localized: "archival.flows.top.title",
                         defaultValue: "The heaviest hand-offs in the series")
            axis = String(localized: "archival.export.axis.flows.top",
                          defaultValue: "Ranked by references between the pair")
            columns = [
                String(localized: "archival.export.column.source", defaultValue: "From"),
                String(localized: "archival.export.column.target", defaultValue: "To"),
                String(localized: "archival.export.unit.references", defaultValue: "References"),
            ]
            rows = data.topPairs.map { [$0.source.label, $0.target.label, "\($0.source.count)"] }
        }
        onExport(ArchivalExportRequest(
            table: ChartInspectorData(id: "archival.flows", title: title, columns: columns,
                                      rowCells: rows),
            provenance: ArchivalAnalyticsExport.flows(
                title: title, axisLabel: axis, data: data)))
    }

    // MARK: - Corpus-wide

    private func corpusWideCard(_ data: ArchivalFlowsData) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(data.layer == .toUnprinted
                 ? String(localized: "archival.flows.top.title.unprinted",
                          defaultValue: "The heaviest pointers to unprinted material")
                 : String(localized: "archival.flows.top.title",
                          defaultValue: "The heaviest hand-offs in the series"))
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Text(data.layer == .toUnprinted
                 ? String(localized: "archival.flows.top.caption.unprinted",
                          defaultValue: "Choose a focus collection above to see everywhere its footnotes send you.")
                 : String(localized: "archival.flows.top.caption",
                          defaultValue: "Choose a focus collection above to see everywhere its documents point."))
                .font(.caption).foregroundStyle(.secondary)
            ForEach(Array(data.topPairs.enumerated()), id: \.offset) { _, pair in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Circle().fill(pair.source.category.color).frame(width: 7, height: 7)
                    Text(pair.source.label).font(.callout).lineLimit(1)
                    Image(systemName: "arrow.right").font(.caption2).foregroundStyle(.secondary)
                    Circle().fill(pair.target.category.color).frame(width: 7, height: 7)
                    Text(pair.target.label).font(.callout).lineLimit(1)
                    Spacer(minLength: 8)
                    Text(pair.source.count, format: .number)
                        .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(CountCopy.phrase(pair.source.count,
                                                     one: String(localized: "archival.flows.top.a11y.one",
                                                                 defaultValue: "%2$@ to %3$@, %1$@ reference"),
                                                     many: String(localized: "archival.flows.top.a11y.many",
                                                                  defaultValue: "%2$@ to %3$@, %1$@ references"),
                                                     then: [pair.source.label, pair.target.label]))
                Divider()
            }
        }
    }

    // MARK: - The focused diagram

    private func diagramCard(_ data: ArchivalFlowsData) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(diagramTitle(data)).font(.headline).accessibilityAddTraits(.isHeader)
                Spacer()
                // #1374 review, round 1: "all 1 destinations" at one, and ungrouped past 999.
                Text(direction == .outgoing
                     ? CountCopy.phrase(data.allEndpoints.count,
                                        one: String(localized: "archival.flows.showingAll.outgoing.one",
                                                    defaultValue: "%@ destination"),
                                        many: String(localized: "archival.flows.showingAll.outgoing.many",
                                                     defaultValue: "all %@ destinations"))
                     : CountCopy.phrase(data.allEndpoints.count,
                                        one: String(localized: "archival.flows.showingAll.incoming.one",
                                                    defaultValue: "%@ origin"),
                                        many: String(localized: "archival.flows.showingAll.incoming.many",
                                                     defaultValue: "all %@ origins")))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Text(AttributedString(markdownBody: diagramCaption(data))).font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            GeometryReader { geometry in
                ZStack(alignment: .topLeading) {
                    ribbonCanvas(data, size: geometry.size)
                    blockOverlay(data, size: geometry.size)
                }
            }
            .frame(height: diagramHeight(data))
        }
    }

    private func diagramTitle(_ data: ArchivalFlowsData) -> String {
        if data.layer == .toUnprinted {
            return direction == .outgoing
                ? String(localized: "archival.flows.title.unprinted.outgoing",
                         defaultValue: "Where the footnotes send you")
                : String(localized: "archival.flows.title.unprinted.incoming",
                         defaultValue: "Which collections’ footnotes send you here")
        }
        return direction == .outgoing
            ? String(localized: "archival.flows.title.outgoing",
                     defaultValue: "Where these documents point")
            : String(localized: "archival.flows.title.incoming",
                     defaultValue: "What points at these documents")
    }

    /// The diagram's caption: what it counts, then what it leaves out. Each sentence agrees with its own count, so a
    /// single reference "runs" and a single one left out "stays" (row L139, #2229, the owner's answer 668).
    private func diagramCaption(_ data: ArchivalFlowsData) -> String {
        if data.layer == .toUnprinted {
            if direction == .outgoing {
                let leftOut = CountCopy.phrase(data.sameUnitReferences,
                                               one: String(localized: "archival.flows.caption.unprinted.outgoing.sameUnit.one",
                                                           defaultValue: "A further %@ names unprinted material in this collection itself, and it is left out because the diagram only shows where FRUS editors sent you *away* to."),
                                               many: String(localized: "archival.flows.caption.unprinted.outgoing.sameUnit.many",
                                                            defaultValue: "A further %@ name unprinted material in this collection itself, and these are left out because the diagram only shows where FRUS editors sent you *away* to."))
                return CountCopy.phrase(data.totalReferences,
                                        one: String(localized: "archival.flows.caption.unprinted.outgoing.one",
                                                    defaultValue: "%1$@ footnote on documents from this collection names unprinted material in other collections. %2$@"),
                                        many: String(localized: "archival.flows.caption.unprinted.outgoing.many",
                                                     defaultValue: "%1$@ footnotes on documents from this collection name unprinted material in other collections. %2$@"),
                                        then: [leftOut])
            }
            let leftOut = CountCopy.phrase(data.sameUnitReferences,
                                           one: String(localized: "archival.flows.caption.unprinted.incoming.sameUnit.one",
                                                       defaultValue: "A further %@ comes from documents already in this collection, and is left out."),
                                           many: String(localized: "archival.flows.caption.unprinted.incoming.sameUnit.many",
                                                        defaultValue: "A further %@ come from documents already in this collection, and are left out."))
            return CountCopy.phrase(data.totalReferences,
                                    one: String(localized: "archival.flows.caption.unprinted.incoming.one",
                                                defaultValue: "%1$@ footnote on documents from other collections names unprinted material in this one. %2$@"),
                                    many: String(localized: "archival.flows.caption.unprinted.incoming.many",
                                                 defaultValue: "%1$@ footnotes on documents from other collections name unprinted material in this one. %2$@"),
                                    then: [leftOut])
        }
        let excluded = CountCopy.phrase(data.sameUnitReferences,
                                        one: String(localized: "archival.flows.caption.sameUnit.one",
                                                    defaultValue: "A further %@ stays inside the collection itself and is excluded."),
                                        many: String(localized: "archival.flows.caption.sameUnit.many",
                                                     defaultValue: "A further %@ stay inside the collection itself and are excluded."))
        return direction == .outgoing
            ? CountCopy.phrase(data.totalReferences,
                               one: String(localized: "archival.flows.caption.outgoing.one",
                                           defaultValue: "%1$@ reference runs from this collection to others. %2$@"),
                               many: String(localized: "archival.flows.caption.outgoing.many",
                                            defaultValue: "%1$@ references run from this collection to others. %2$@"),
                               then: [excluded])
            : CountCopy.phrase(data.totalReferences,
                               one: String(localized: "archival.flows.caption.incoming.one",
                                           defaultValue: "%1$@ reference runs from other collections to this one. %2$@"),
                               many: String(localized: "archival.flows.caption.incoming.many",
                                            defaultValue: "%1$@ references run from other collections to this one. %2$@"),
                               then: [excluded])
    }

    /// A hand-off's share of the focus's references, in whole percent rounded down as the card has always stated it,
    /// for the card's sentence (row L139).
    ///
    /// - Parameters:
    ///   - count: The hand-off's references.
    ///   - total: Every reference the focus hands off, or is handed.
    /// - Returns: The share, formatted.
    private static func handOffShare(_ count: Int, of total: Int) -> String {
        (total > 0 ? count * 100 / total : 0).formatted()
    }

    /// "the 553 volumes", as the whole-series caveats and the empty state name the series (row L139): the noun agrees
    /// with the count, like every count the view prints.
    ///
    /// - Parameter count: How many volumes the series has.
    /// - Returns: The phrase.
    private static func seriesVolumes(_ count: Int) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "archival.flows.seriesVolumes.one", defaultValue: "the %@ volume"),
                         many: String(localized: "archival.flows.seriesVolumes.many", defaultValue: "the %@ volumes"))
    }

    private func diagramHeight(_ data: ArchivalFlowsData) -> CGFloat {
        CGFloat(max(data.endpoints.count, 1)) * 44 + 24
    }

    /// Block geometry, shared by the canvas and the button overlay so a ribbon always lands on
    /// the block a reader can actually tap.
    private func blockFrames(_ data: ArchivalFlowsData, size: CGSize) -> [String: CGRect] {
        let width = destinationWidth(for: size)
        let rowHeight: CGFloat = 44
        var frames: [String: CGRect] = [:]
        for (index, endpoint) in data.endpoints.enumerated() {
            frames[endpoint.id] = CGRect(x: size.width - width,
                                         y: CGFloat(index) * rowHeight + 12,
                                         width: width, height: rowHeight - 8)
        }
        return frames
    }

    /// The two columns are budgeted from ONE width so they cannot collide. Clamping each
    /// independently let their minimums (100 + 120) exceed a narrow canvas, and below about
    /// 220pt the destination blocks were drawn on top of the focus block with every ribbon
    /// running backwards.
    private func destinationWidth(for size: CGSize) -> CGFloat {
        max(min(size.width * 0.42, 260), size.width * 0.34)
    }

    private func focusFrame(_ data: ArchivalFlowsData, size: CGSize) -> CGRect {
        let width = max(size.width - destinationWidth(for: size) - 48, 60)
        let height = min(CGFloat(data.endpoints.count) * 44, size.height - 24)
        return CGRect(x: 0, y: 12, width: width, height: max(height - 8, 44))
    }

    private func ribbonCanvas(_ data: ArchivalFlowsData, size: CGSize) -> some View {
        let frames = blockFrames(data, size: size)
        let origin = focusFrame(data, size: size)
        let maxCount = data.endpoints.map(\.count).max() ?? 1
        return Canvas { context, _ in
            // The focus block.
            context.fill(Path(roundedRect: origin, cornerRadius: 8),
                         with: .color((data.focusCategory ?? .otherInstitution).color.opacity(0.18)))
            for endpoint in data.endpoints {
                guard let frame = frames[endpoint.id] else { continue }
                let thickness = max(2, CGFloat(endpoint.count) / CGFloat(maxCount) * 22)
                let startY = origin.midY
                let endY = frame.midY
                var path = Path()
                path.move(to: CGPoint(x: origin.maxX, y: startY - thickness / 2))
                path.addCurve(to: CGPoint(x: frame.minX, y: endY - thickness / 2),
                              control1: CGPoint(x: origin.maxX + 60, y: startY - thickness / 2),
                              control2: CGPoint(x: frame.minX - 60, y: endY - thickness / 2))
                path.addLine(to: CGPoint(x: frame.minX, y: endY + thickness / 2))
                path.addCurve(to: CGPoint(x: origin.maxX, y: startY + thickness / 2),
                              control1: CGPoint(x: frame.minX - 60, y: endY + thickness / 2),
                              control2: CGPoint(x: origin.maxX + 60, y: startY + thickness / 2))
                path.closeSubpath()
                let isSelected = selectedEndpointId == endpoint.id
                context.fill(path, with: .color(endpoint.category.color
                    .opacity(isSelected ? 0.55 : 0.28)))
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    @ViewBuilder
    private func blockOverlay(_ data: ArchivalFlowsData, size: CGSize) -> some View {
        let frames = blockFrames(data, size: size)
        let origin = focusFrame(data, size: size)
        VStack(alignment: .leading, spacing: 2) {
            Text(data.focus?.name ?? "").font(.caption.weight(.semibold)).lineLimit(2)
            Text(CountCopy.phrase(data.totalReferences,
                                  one: String(localized: "archival.flows.focusBlock.one",
                                              defaultValue: "%@ reference"),
                                  many: String(localized: "archival.flows.focusBlock.many",
                                               defaultValue: "%@ references")))
                .font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
        }
        .padding(6)
        .frame(width: origin.width, height: origin.height, alignment: .topLeading)
        .position(x: origin.midX, y: origin.midY)
        .accessibilityElement(children: .combine)

        ForEach(data.endpoints) { endpoint in
            if let frame = frames[endpoint.id] {
                Button {
                    if endpoint.isRemainder {
                        isRemainderExpanded.toggle()
                    } else {
                        selectedEndpointId = selectedEndpointId == endpoint.id ? nil : endpoint.id
                    }
                } label: {
                    HStack(spacing: 6) {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(endpoint.label).font(.caption).lineLimit(1)
                            if let repository = endpoint.repository {
                                Text(repository).font(.system(size: 9)).foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                        Spacer(minLength: 4)
                        Text(endpoint.count, format: .number)
                            .font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 8)
                    .frame(width: frame.width, height: frame.height, alignment: .leading)
                    .background {
                        RoundedRectangle(cornerRadius: 7)
                            .fill(endpoint.category.color.opacity(0.14))
                            .overlay {
                                RoundedRectangle(cornerRadius: 7)
                                    .strokeBorder(endpoint.category.color.opacity(0.5),
                                                  style: StrokeStyle(lineWidth: 1,
                                                                     dash: endpoint.isRemainder ? [4, 3] : []))
                            }
                    }
                    .contentShape(RoundedRectangle(cornerRadius: 7))
                }
                .buttonStyle(.plain)
                .position(x: frame.midX, y: frame.midY)
                .accessibilityLabel(endpoint.label)
                .accessibilityValue(CountCopy.phrase(endpoint.count,
                                                     one: String(localized: "archival.flows.block.a11y.one",
                                                                 defaultValue: "%@ reference"),
                                                     many: String(localized: "archival.flows.block.a11y.many",
                                                                  defaultValue: "%@ references")))
                .accessibilityHint(endpoint.isRemainder
                                   ? String(localized: "archival.flows.block.hint.remainder",
                                            defaultValue: "Expands the collections folded into this block")
                                   : String(localized: "archival.flows.block.hint",
                                            defaultValue: "Selects this hand-off"))
            }
        }
    }

    /// The expanded remainder — every collection the diagram folded, listed in full.
    private func remainderList(_ data: ArchivalFlowsData) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(direction == .outgoing
                 ? String(localized: "archival.flows.remainder.title.outgoing",
                          defaultValue: "The rest of the destinations")
                 : String(localized: "archival.flows.remainder.title.incoming",
                          defaultValue: "The rest of the origins"))
                .font(.subheadline.weight(.medium))
            ForEach(Array(data.allEndpoints.dropFirst(ArchivalFlowsData.endpointCap))) { endpoint in
                HStack(spacing: 8) {
                    Circle().fill(endpoint.category.color).frame(width: 6, height: 6)
                    Text(endpoint.label).font(.caption).lineLimit(1)
                    Spacer(minLength: 8)
                    Text(endpoint.count, format: .number)
                        .font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    // MARK: - Flow card

    private func flowCard(_ endpoint: ArchivalFlowEndpoint,
                          data: ArchivalFlowsData) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(String(format: String(localized: "archival.flows.card.title %@ %@",
                                       defaultValue: "%1$@ → %2$@"),
                        direction == .outgoing ? (data.focus?.name ?? "") : endpoint.label,
                        direction == .outgoing ? endpoint.label : (data.focus?.name ?? "")))
                .font(.headline)
            Text(direction == .outgoing
                 ? CountCopy.phrase(endpoint.count,
                                    one: String(localized: "archival.flows.card.detail.outgoing.one",
                                                defaultValue: "%1$@ reference, %2$@%% of everything this collection hands off."),
                                    many: String(localized: "archival.flows.card.detail.outgoing.many",
                                                 defaultValue: "%1$@ references, %2$@%% of everything this collection hands off."),
                                    then: [Self.handOffShare(endpoint.count, of: data.totalReferences)])
                 : CountCopy.phrase(endpoint.count,
                                    one: String(localized: "archival.flows.card.detail.incoming.one",
                                                defaultValue: "%1$@ reference, %2$@%% of everything handed off to this collection."),
                                    many: String(localized: "archival.flows.card.detail.incoming.many",
                                                 defaultValue: "%1$@ references, %2$@%% of everything handed off to this collection."),
                                    then: [Self.handOffShare(endpoint.count, of: data.totalReferences)]))
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            // "Browse these citations" is deliberately absent — see the caveats. What the app can
            // honestly offer is the other half of the pair, through a route that exists.
            if let record = authority.record(id: endpoint.id) {
                HStack {
                    Button {
                        onOpenNeighbors(record)
                    } label: {
                        Label(String(localized: "archival.flows.card.neighbors",
                                     defaultValue: "Show Archival Neighbors"),
                              systemImage: "square.stack.3d.up")
                    }
                    Button {
                        onOpenCollection(record)
                    } label: {
                        Label(String(localized: "archival.flows.card.openCollection",
                                     defaultValue: "Open Collection"),
                              systemImage: "archivebox")
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(12)
        .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 10))
    }

    // MARK: - Empty state

    private func noFlowsState(_ data: ArchivalFlowsData) -> some View {
        ContentUnavailableView(
            String(localized: "archival.flows.none.title", defaultValue: "No Hand-Offs Recorded"),
            systemImage: "arrow.triangle.branch",
            description: Text(Self.noFlowsSentence(layer: data.layer, direction: direction, focus: data.focus?.name ?? ""))
        )
    }

    /// Which way nothing runs from or to `focus`, in the words of the layer it was looked for in (the owner's answer 798).
    /// The caption below the diagram's place says how many volumes have such references, so this doesn't.
    nonisolated static func noFlowsSentence(layer: ArchivalFlowLayer, direction: ArchivalFlowDirection, focus: String) -> String {
        // A name in the middle of the sentence, and one that ends it, whose own last period would meet the sentence's.
        let name = CollectionNameMarks.inSentence(focus), last = CollectionNameMarks.inSentence(focus, endsSentence: true)
        switch (layer, direction) {
        case (.betweenPrinted, .outgoing):
            return String(format: String(localized: "archival.flows.none.printed.outgoing %@",
                                         defaultValue: "No reference runs from %@ to another collection."), name)
        case (.betweenPrinted, .incoming):
            return String(format: String(localized: "archival.flows.none.printed.incoming %@",
                                         defaultValue: "No reference runs from another collection to %@."), last)
        case (.toUnprinted, .outgoing):
            return String(format: String(localized: "archival.flows.none.unprinted.outgoing %@",
                                         defaultValue: "No footnote on a document from %@ names unprinted material in another collection."), name)
        case (.toUnprinted, .incoming):
            return String(format: String(localized: "archival.flows.none.unprinted.incoming %@",
                                         defaultValue: "No footnote on a document from another collection names unprinted material in %@."), last)
        }
    }

    // MARK: - Caveats

    @ViewBuilder
    private func caveats(_ data: ArchivalFlowsData) -> some View {
        if let facts = data.externalFacts {
            unprintedCaveats(data, facts: facts)
        } else {
            printedCaveats(data)
        }
    }

    /// What the unprinted layer owes its reader (#784).
    ///
    /// The first paragraph is the one that matters and it corrects the issue that asked for this
    /// feature. #784's case rests on footnote citations reaching 1910–1945; at the scope the same
    /// issue mandates — lot files and library collections — the harvest reaches
    /// `facts.eraSpan`, which on the shipped artifact starts in the 1930s and is effectively
    /// post-war. Stating the span the data has is the only honest option, and it is read off the
    /// manifest rather than written down, so a regenerated index cannot leave it wrong.
    private func unprintedCaveats(_ data: ArchivalFlowsData,
                                  facts: ArchivalFlowsData.ExternalFacts) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            // #838(1): the rules moved to the ⓘ popover; what stays is measured, so the heading
            // says so. A section headed "About these figures" over three numbers reads like the
            // method is here when the method is one tap away.
            Text(String(localized: "archival.caveats.measured", defaultValue: "Measured here"))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(CountCopy.phrase(facts.referencesFound,
                                  one: String(localized: "archival.flows.caveats.unprinted.scope.v2.one",
                                              defaultValue: "%1$@ citation was found and %2$@, across %3$@ of %4$@ in the series. What this layer reads, and why the earlier volumes are nearly absent, is in the ⓘ."),
                                  many: String(localized: "archival.flows.caveats.unprinted.scope.v2.many",
                                               defaultValue: "%1$@ citations were found and %2$@ of them matched a known collection, across %3$@ of %4$@ in the series. What this layer reads, and why the earlier volumes are nearly absent, is in the ⓘ."),
                                  then: [facts.referencesFound == 1
                                            ? (facts.referencesJoined == 1
                                                ? String(localized: "archival.flows.caveats.unprinted.scope.matched",
                                                         defaultValue: "it matched a known collection")
                                                : String(localized: "archival.flows.caveats.unprinted.scope.unmatched",
                                                         defaultValue: "it didn’t match a known collection"))
                                            : facts.referencesJoined.formatted(),
                                         data.volumesWithEdges.formatted(),
                                         Self.seriesVolumes(data.volumesScanned)]))
                .font(.footnote.weight(.medium))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if let span = facts.eraSpan {
                Text(String(format: String(
                    localized: "archival.flows.caveats.unprinted.era %lld %lld",
                    defaultValue: "The volumes contributing here cover %1$lld to %2$lld."),
                    Int64(span.lowerBound), Int64(span.upperBound)))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(String(format: String(
                localized: "archival.flows.caveats.unprinted.ibid.v2 %@",
                defaultValue: "%@ of these citations come from an “Ibid.”, which the app follows back — a reading rather than a quotation, explained in the ⓘ."),
                facts.inheritedShare.formatted(.percent.precision(.fractionLength(1)))))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 4)
    }

    private func printedCaveats(_ data: ArchivalFlowsData) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            // #838(1): the rules moved to the ⓘ popover; what stays is measured, so the heading
            // says so. A section headed "About these figures" over three numbers reads like the
            // method is here when the method is one tap away.
            Text(String(localized: "archival.caveats.measured", defaultValue: "Measured here"))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(String(format: String(
                localized: "archival.flows.caveats.footnotes %@",
                defaultValue: "%@ of these references are footnotes. While annotating material from one collection, they pointed the reader to material from another. It is not necessarily a relationship between the archives themselves."),
                data.footnoteShare.formatted(.percent.precision(.fractionLength(1)))))
                .font(.footnote.weight(.medium))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            // Of the volumes the diagrams draw from, and not of all that have a cross-reference (the owner's answer 798).
            if let volumes = data.volumesBetweenCollections {
                Text(CountCopy.phrase(volumes,
                                      one: String(localized: "archival.flows.caveats.body.v4.one",
                                                  defaultValue: "Across the series, %1$@ of %2$@ has a reference from one collection to another. %3$@ These figures cover the whole series regardless of what you have downloaded, and carry no dates, so this mode cannot be narrowed to a period."),
                                      many: String(localized: "archival.flows.caveats.body.v4.many",
                                                   defaultValue: "Across the series, %1$@ of %2$@ have a reference from one collection to another. %3$@ These figures cover the whole series regardless of what you have downloaded, and carry no dates, so this mode cannot be narrowed to a period."),
                                      then: [Self.seriesVolumes(data.volumesScanned),
                                             CountCopy.phrase(data.classBetweenReferences,
                                                              one: String(localized: "archival.flows.caveats.classes.one",
                                                                          defaultValue: "The central-file classes left out of the diagrams carry %1$@ reference over %2$@."),
                                                              many: String(localized: "archival.flows.caveats.classes.many",
                                                                           defaultValue: "The central-file classes left out of the diagrams carry %1$@ references over %2$@."),
                                                              then: [CountCopy.phrase(data.classBetweenPairs,
                                                                                      one: String(localized: "archival.flows.caveats.classes.pairs.one",
                                                                                                  defaultValue: "%@ pair"),
                                                                                      many: String(localized: "archival.flows.caveats.classes.pairs.many",
                                                                                                   defaultValue: "%@ pairs"))])]))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            // #831: citations that cross the two filing systems are in neither diagram, and the ⓘ says so with their number
            // (`archival.info.flows.mixed`), which is typed there because the artifact doesn't carry this axis.
        }
        .padding(.top, 4)
    }

    // MARK: - Focus picker

    private var focusPicker: some View {
        NavigationStack {
            List(pickerCandidates, id: \.record.id) { candidate in
                Button {
                    focus = candidate.record
                    selectedEndpointId = nil
                    isRemainderExpanded = false
                    isChoosingFocus = false
                } label: {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(candidate.record.name).font(.callout)
                        Text(CountCopy.phrase(candidate.references,
                                              one: String(localized: "archival.flows.picker.caption.one",
                                                          defaultValue: "%2$@ · %1$@ reference"),
                                              many: String(localized: "archival.flows.picker.caption.many",
                                                           defaultValue: "%2$@ · %1$@ references"),
                                              then: [candidate.record.repository ?? ArchivalRepositoryCategory.from(candidate.record).displayName]))
                            .font(.caption2).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }.measuresLastRows()
            .searchable(text: $searchText,
                        prompt: Text(String(localized: "archival.flows.picker.prompt",
                                            defaultValue: "Set focus collection…")))
            .navigationTitle(String(localized: "archival.flows.picker.title",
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

    /// Only collections that actually appear in a between-unit flow are offered — a picker that
    /// listed all 4,432 records would mostly lead to the empty state.
    private var pickerCandidates: [(record: AuthorityCollectionRecord, references: Int)] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let candidates: [(record: AuthorityCollectionRecord, references: Int)]
        if layer == .toUnprinted, let external = externalIndex {
            candidates = ArchivalFlowsData.externalFocusCandidates(index: external,
                                                                   authority: authority)
        } else {
            candidates = ArchivalFlowsData.focusCandidates(index: index, authority: authority)
        }
        return candidates
            .filter {
                query.isEmpty || $0.record.name.lowercased().contains(query)
                    || ($0.record.repository?.lowercased().contains(query) ?? false)
            }
            .prefix(200)
            .map { $0 }
    }

    private func clearFocus() {
        focus = nil
        selectedEndpointId = nil
        isRemainderExpanded = false
    }
}
