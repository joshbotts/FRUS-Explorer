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
/// ## Four layers, never added together (#784, and rows L188 and L208)
/// The `References` menu says which references are drawn, and between what: references between **printed** documents
/// (`provenance-flow-index.json`), by the collections the two came from, by the State Department's central files, or from one
/// of those kinds to the other; and footnote citations of material FRUS **did not print**
/// (`external-citation-index.json`), by collection. Same claim
/// shape, different evidence, different disclosures — `caveats(_:)` branches, and so does the
/// export's methods statement, because the printed layers' "94.6% are footnotes" describes a measurement the unprinted
/// table is not.
///
/// It is one menu, and not two controls side by side, because the choices don't combine: a citation to an unprinted
/// document in a central file is counted by volume, and not by the file that cites it. Being a menu, its names are whole at
/// every width (#2382); it was a segmented control, which an iPhone and an iPad cut to "Between printed docum…".
///
/// ## The diagram is laid out from its words (row L208, the owner's answer 1004)
/// The focus's block is as wide as its words, up to a third of the page, and each block beside it is as tall as its own, so
/// a long name takes up to three lines. `FlowSides` places the two, by the kit's `ArchivalFlowGeometry`, and the ribbons are
/// drawn behind them from where the blocks then are (`FlowBlockBounds`), so each ends on the block a reader can tap.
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
///   1.5 — 2026-12-23 (row L176, the owner's answer 834): the caption, the card and the unprinted layer's facts come from
///      `ArchivalFlowsCopy`; "hand-offs" are references; the list to choose from says where it stops; and a saved table is
///      grouped by what its rows are
///   1.6 — 2026-12-29 (row L188, the owner's answer 947): the State Department's central files are drawn, as a third entry of
///      *References*, which is a menu in the page's own style (#2382, #2394); a file is found by its number, its name or
///      another name of its country, and its card opens its Archival Neighbors and its page in Browse
///      Its rows grow with the text size, and at the accessibility sizes the page is one column, a list in the diagram's place
///   1.7 — 2026-12-30 (row L208, the owner's answers 1003, 1004 and 1011 to 1013): what runs between collections and central
///      files, as a fourth entry, whose focus is chosen from one list of both; and the diagram gives its ribbons the width that
///      the focus's block had and its names the lines they need, on every layer
///   1.8 — 2026-12-30 (row L208, the owner's answer 1071): a collection's holder is named in full, "Nixon Library" where it was
///      "Nixon", and a search finds it by that name
///   1.9 — 2026-12-31 (row L209, from L208): the list of collections says when a search finds none, where it was blank; and a block
///      whose label has its holder, as one does that shares its name with another, doesn't say it again on the next line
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
    /// Opens Archival Neighbors for a central file, by its number.
    let onOpenFileNeighbors: (String) -> Void
    /// Opens a central file's page on Browse's Archives axis.
    let onBrowseFile: (VolumeListSpec) -> Void
    /// Hands a table and its methods statement up to the shell, which owns the share sheet.
    let onExport: (ArchivalExportRequest) -> Void

    /// The focused collection, or `nil` for the corpus-wide view and for a file's.
    @State private var focus: AuthorityCollectionRecord?
    /// The focused central file, on the two layers that have files.
    @State private var focusFile: CentralFile?
    /// What the central files are called, made when the reader first asks for them.
    @State private var fileNames: CentralFileNames?
    /// What the focus can be on each layer that has files, made when the reader first opens that layer's list.
    @State private var choices: [ArchivalFlowLayer: [ArchivalFlowChoice]] = [:]
    /// The pages that the selected file has in Browse, one for each filing period that cites it.
    @State private var filePages: [ArchivesClassAxis.ClassPage] = []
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

    /// The reader's text size. At the five largest the page is one column (``isOneColumn``).
    @Environment(\.dynamicTypeSize) private var textSize
    /// How tall a block of the diagram is at the least, with the space under it, at the usual text size. It grows with its text.
    @ScaledMetric(relativeTo: .caption) private var scaledRow: CGFloat = 44
    /// The size of the line that says who holds a collection, in a block of the diagram.
    @ScaledMetric(relativeTo: .caption2) private var holderSize: CGFloat = 9

    /// The derivation. Cached in state rather than computed per body pass: the corpus-wide view
    /// sorts all 4,864 stored flows, and a focused view linear-scans them after a `firstIndex`
    /// over 1,108 ids — cheap once, wasteful on every frame.
    @State private var cached: ArchivalFlowsData?

    var body: some View {
        let data = cached ?? ArchivalFlowsData.corpusWide(index: index, authority: authority)
        content(data)
            .sheet(isPresented: $isChoosingFocus) {
                if layer.hasFiles { choicePicker } else { focusPicker }
            }
            .task(id: "\(focus?.id ?? focusFile?.key ?? "")|\(direction.rawValue)|\(layer.rawValue)") { await rebuild() }
            .task(id: selectedFileKey) { await findPages() }
    }

    /// Rebuilds off the main actor, for the same reason the Network does.
    private func rebuild() async {
        if layer.hasFiles {
            await rebuildFiles()
            return
        }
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

    /// The same for the two layers that have central files. The files' names are read once, with the bundled tables they come from.
    private func rebuildFiles() async {
        let inputs = (index: index, entries: entriesById, authority: authority, names: fileNames, layer: layer,
                      focus: focus, file: focusFile?.key, direction: direction)
        let built = await Task.detached(priority: .userInitiated) {
            let names = inputs.names ?? CentralFileNames(coverage: ArchivalVolumeCoverage.map(from: Array(inputs.entries.values)))
            let crosses = inputs.layer == .betweenCollectionsAndFiles
            let data = if let file = inputs.file {
                crosses
                    ? ArchivalFlowsData.focusedCrossing(onFile: file, direction: inputs.direction, index: inputs.index,
                                                        authority: inputs.authority, names: names)
                    : ArchivalFlowsData.focused(onFile: file, direction: inputs.direction, index: inputs.index, names: names)
            } else if crosses, let focus = inputs.focus {
                ArchivalFlowsData.focusedCrossing(on: focus, direction: inputs.direction, index: inputs.index, names: names)
            } else {
                crosses
                    ? ArchivalFlowsData.corpusWideCrossing(index: inputs.index, authority: inputs.authority, names: names)
                    : ArchivalFlowsData.corpusWideFiles(index: inputs.index, names: names)
            }
            return (names: names, data: data)
        }.value
        guard !Task.isCancelled else { return }
        fileNames = built.names
        cached = built.data
    }

    /// The number of the file whose card is open, or `nil`.
    private var selectedFileKey: String? {
        guard let selectedEndpointId else { return nil }
        return cached?.endpoints.first { $0.id == selectedEndpointId }?.file?.key
    }

    /// Finds the pages in Browse for the file whose card is open.
    private func findPages() async {
        filePages = []
        guard let key = selectedFileKey else { return }
        let entries = entriesById
        let found = await Task.detached(priority: .userInitiated) { () -> [ArchivesClassAxis.ClassPage] in
            guard let usage = CollectionUsageIndexStore.shared else { return [] }
            return ArchivesClassAxis.pages(forKey: key, usage: usage,
                                           coverage: ArchivalVolumeCoverage.map(from: Array(entries.values)))
        }.value
        guard !Task.isCancelled else { return }
        filePages = found
    }

    @ViewBuilder
    private func content(_ data: ArchivalFlowsData) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            intro
            filterRow
            // The files' names are made when the reader first asks for that layer, which can take a moment. Until then `data` is
            // still the layer they came from.
            if data.layer != layer {
                ProgressView().frame(maxWidth: .infinity, minHeight: 160)
            } else if !data.isFocused {
                corpusWideCard(data)
            } else if data.endpoints.isEmpty {
                noFlowsState(data)
            } else {
                diagramCard(data)
                if isRemainderExpanded { remainderList(data) }
            }
            // In one column the card stands under its own row (`endpointList`).
            if !isOneColumn, let selected = data.endpoints.first(where: { $0.id == selectedEndpointId }),
               !selected.isRemainder {
                flowCard(selected, data: data)
            }
            if data.layer == layer { caveats(data) }
        }
        // A capsule's ends cut into words that take several lines.
        .buttonBorderShape(isOneColumn ? .roundedRectangle(radius: 14) : .automatic)
    }

    /// Whether the page lists what it would draw, one end of a reference under the other. At the accessibility text sizes a
    /// block of the diagram has room for one digit of a number, and two columns break it in the middle.
    private var isOneColumn: Bool { textSize.isAccessibilitySize }

    /// The least height of a block of the diagram with the space under it, never less than a finger needs.
    private var rowHeight: CGFloat { max(scaledRow, 44) }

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
    private var intro: some View {
        Text(Self.introText(layer))
            .font(.callout)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// The two sentences for a layer.
    private static func introText(_ layer: ArchivalFlowLayer) -> String {
        switch layer {
        case .betweenPrinted:
            String(localized: "archival.flows.intro",
                   defaultValue: "When a FRUS editor annotated one published document by pointing to another, the two documents sometimes came from different archives. Added up across the series, those pointers map the research paths the editors walked between bodies of records.")
        case .betweenCentralFiles:
            String(localized: "archival.flows.intro.files",
                   defaultValue: "The State Department kept its central files by number, such as 793.94 for China and Japan. When a FRUS editor annotated a document from one file by pointing to a document from another, that counts here as a reference between the two files.")
        case .betweenCollectionsAndFiles:
            String(localized: "archival.flows.intro.crossing",
                   defaultValue: "The State Department kept its central files by number, such as 793.94 for China and Japan. When a FRUS editor annotated a document from a collection by pointing to a document from one of those files, or the other way around, that counts here as a reference between the two.")
        case .toUnprinted:
            String(localized: "archival.flows.intro.unprinted",
                   defaultValue: "FRUS editors often include references to documents they did not print, and say where they are filed. Added up across the series, those pointers show where in the archives the editors sent readers for records they left out.")
        }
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
        Menu {
            Picker(String(localized: "archival.flows.layer", defaultValue: "References"),
                   selection: $layer) {
                ForEach(ArchivalFlowLayer.allCases.filter(isOffered)) { option in
                    Text(option.title).tag(option)
                }
            }
            // Or the Mac puts the choices a level down, in a submenu that is the menu's one item.
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            // At the usual text size "Between collections and central files" just fits an iPhone, and at a larger one it doesn't.
            chipLabel(systemImage: "arrow.triangle.branch",
                      caption: String(localized: "archival.flows.layer", defaultValue: "References"),
                      value: layer.title, lines: 2)
        }
        // The label has an arrow, and the Mac would add its own.
        .menuIndicator(.hidden)
        .buttonStyle(.bordered)
        .controlSize(.small)
        .accessibilityIdentifier("archival.flows.layer")
        .onChange(of: layer) { _, _ in
            // The layers have different vocabularies: a collection that one knows
            // may appear nowhere in another. Clearing the focus is what stops the
            // switch landing on an empty diagram with no explanation.
            clearFocus()
            searchText = ""
        }

        // One row, so that on a narrow screen the button that clears the focus stands beside it. In one column it goes under it,
        // or a file's number has no room to be whole.
        let focusRow = isOneColumn ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
        focusRow {
            Button {
                isChoosingFocus = true
            } label: {
                chipLabel(systemImage: "scope",
                          caption: String(localized: "archival.flows.focus", defaultValue: "Focus"),
                          value: focus?.name ?? focusFile?.title ?? String(localized: "archival.flows.focus.all",
                                                                           defaultValue: "The whole series"))
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .accessibilityIdentifier("archival.flows.focus")

            if focus != nil || focusFile != nil {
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
            }
        }

        if focus != nil || focusFile != nil {
            Picker(String(localized: "archival.flows.direction", defaultValue: "Direction"),
                   selection: $direction) {
                ForEach(ArchivalFlowDirection.allCases) { option in
                    Text(option.title).tag(option)
                }
            }
            .pickerStyle(.segmented)
            // The two names say which way. On the Mac the picker's own name stood beside them, in the width they had.
            .labelsHidden()
            #if os(macOS)
            // There it's as wide as its names, and stood in the middle of a frame.
            .fixedSize()
            #else
            .frame(maxWidth: 200)
            #endif
            .onChange(of: direction) { _, _ in
                selectedEndpointId = nil
                isRemainderExpanded = false
            }
        }

        // CSV only, for the same reason as the Network: the ribbons are a `Canvas`, and no figure
        // has ever been rendered from one in this app.
        AnalyticsSectionExportControl(exportCSV: { export(cached) })
    }

    /// Whether *References* offers a layer: one whose data the app hasn't got is withheld, and not offered as an empty diagram.
    private func isOffered(_ layer: ArchivalFlowLayer) -> Bool {
        switch layer {
        case .betweenPrinted, .betweenCentralFiles: true
        case .betweenCollectionsAndFiles: index.crossing != nil
        case .toUnprinted: externalIndex != nil
        }
    }

    /// A control's label in the page's own style: a picture, what it sets, and what it's set to, as the ranking's menus have
    /// (`ArchivalAnalyticsView`). In one column what it's set to goes under what it sets, whole.
    ///
    /// - Parameters:
    ///   - systemImage: The picture.
    ///   - caption: What the control sets.
    ///   - value: What it's set to.
    ///   - lines: How many lines `value` can take beside `caption`.
    private func chipLabel(systemImage: String, caption: String, value: String, lines: Int = 1) -> some View {
        let words = isOneColumn ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout(spacing: 4))
        return HStack(spacing: isOneColumn ? 8 : 4) {
            Image(systemName: systemImage).font(.caption2)
            words {
                Text(caption).font(.caption).foregroundStyle(.secondary)
                Text(value).font(.caption.weight(.medium)).lineLimit(isOneColumn ? nil : lines).multilineTextAlignment(.leading)
            }
            Image(systemName: "chevron.down").font(.caption2).foregroundStyle(.secondary)
        }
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
        let number = String(localized: "archival.export.axis.centralFile", defaultValue: "Central file")
        let meaning = String(localized: "archival.export.column.fileName", defaultValue: "Name")
        let references = String(localized: "archival.export.unit.references", defaultValue: "References")
        if data.isFocused, data.leadsToFiles {
            title = String(format: String(localized: "archival.export.title.flows %@ %@",
                                          defaultValue: "%1$@ — %2$@"),
                           data.focusTitle ?? "", direction.title)
            axis = ArchivalAnalyticsExport.centralFileAxis
            columns = [number, meaning, references]
            rows = data.allEndpoints.map { [$0.label, $0.file?.name ?? "", "\($0.count)"] }
        } else if data.layer == .betweenCentralFiles {
            title = String(localized: "archival.flows.top.title.files",
                           defaultValue: "The pairs of central files with the most references")
            axis = ArchivalAnalyticsExport.centralFilePairAxis
            columns = [String(localized: "archival.export.column.source", defaultValue: "From"),
                       String(localized: "archival.export.column.sourceName", defaultValue: "From: name"),
                       String(localized: "archival.export.column.target", defaultValue: "To"),
                       String(localized: "archival.export.column.targetName", defaultValue: "To: name"), references]
            rows = data.topPairs.map {
                [$0.source.label, $0.source.file?.name ?? "", $0.target.label, $0.target.file?.name ?? "",
                 "\($0.source.count)"]
            }
        } else if data.layer == .betweenCollectionsAndFiles, !data.isFocused {
            title = String(localized: "archival.flows.top.title", defaultValue: "The pairs with the most references")
            axis = ArchivalAnalyticsExport.collectionAndFilePairAxis
            columns = [ArchivalAnalyticsExport.collectionAxis,
                       String(localized: "archival.table.custodian", defaultValue: "Custodian"), number, meaning,
                       String(localized: "archival.export.column.runsFrom", defaultValue: "Runs from"), references]
            rows = data.topPairs.map { pair in
                let (collection, file) = pair.source.file == nil ? (pair.source, pair.target) : (pair.target, pair.source)
                return [collection.label, collection.category.displayName, file.label, file.file?.name ?? "",
                        pair.source.file == nil ? ArchivalAnalyticsExport.collectionAxis : number, "\(pair.source.count)"]
            }
        } else if let focus = data.focusTitle {
            title = String(format: String(localized: "archival.export.title.flows %@ %@",
                                          defaultValue: "%1$@ — %2$@"),
                           focus, direction.title)
            axis = ArchivalAnalyticsExport.collectionAxis
            columns = [
                String(localized: "archival.table.unit", defaultValue: "Archival unit"),
                String(localized: "archival.table.custodian", defaultValue: "Custodian"),
                references,
            ]
            rows = data.allEndpoints.map {
                [$0.label, $0.category.displayName, "\($0.count)"]
            }
        } else {
            title = data.layer == .toUnprinted
                ? String(localized: "archival.flows.top.title.unprinted",
                         defaultValue: "The pairs with the most citations to unprinted material")
                : String(localized: "archival.flows.top.title",
                         defaultValue: "The pairs with the most references")
            axis = String(localized: "archival.export.axis.flows.top",
                          defaultValue: "Pair of collections")
            columns = [
                String(localized: "archival.export.column.source", defaultValue: "From"),
                String(localized: "archival.export.column.target", defaultValue: "To"),
                references,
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

    @ViewBuilder
    private func corpusWideCard(_ data: ArchivalFlowsData) -> some View {
        switch data.layer {
        case .betweenCentralFiles:
            namedPairsCard(data, title: String(localized: "archival.flows.top.title.files",
                                               defaultValue: "The pairs of central files with the most references"),
                           caption: String(localized: "archival.flows.top.caption.files",
                                           defaultValue: "Choose a focus file above to see everywhere its documents point."))
        case .betweenCollectionsAndFiles:
            namedPairsCard(data, title: String(localized: "archival.flows.top.title",
                                               defaultValue: "The pairs with the most references"),
                           caption: String(localized: "archival.flows.top.caption.crossing",
                                           defaultValue: "Choose a collection above to see the files its documents point to, or a file to see the collections."))
        case .betweenPrinted, .toUnprinted:
            collectionPairsCard(data)
        }
    }

    /// The pairs with the most references on a layer that has central files, each end over what it is (``pairEnd(_:in:)``).
    private func namedPairsCard(_ data: ArchivalFlowsData, title: String, caption: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(caption)
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            let most = data.topPairs.first?.source.count ?? 0
            ForEach(Array(data.topPairs.enumerated()), id: \.offset) { _, pair in
                Group {
                    if isOneColumn {
                        stackedPair(pair, in: data.layer)
                    } else {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            pairEnd(pair.source, in: data.layer).frame(maxWidth: .infinity, alignment: .leading)
                            Image(systemName: "arrow.right").font(.caption2).foregroundStyle(.secondary)
                            pairEnd(pair.target, in: data.layer).frame(maxWidth: .infinity, alignment: .leading)
                            // Every count takes the largest one's width, so the arrows stand in one line.
                            Text(most, format: .number).hidden()
                                .overlay(alignment: .trailing) { Text(pair.source.count, format: .number).fixedSize() }
                                .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        }
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(CountCopy.phrase(pair.source.count,
                                                     one: String(localized: "archival.flows.top.a11y.one",
                                                                 defaultValue: "%2$@ to %3$@, %1$@ reference"),
                                                     many: String(localized: "archival.flows.top.a11y.many",
                                                                  defaultValue: "%2$@ to %3$@, %1$@ references"),
                                                     then: [pair.source.file?.title ?? pair.source.label,
                                                            pair.target.file?.title ?? pair.target.label]))
                Divider()
            }
        }
    }

    /// One end of a pair: a file's number over its meaning, or a collection's name. Where the pair has one of each, the end has
    /// its custodian's color, and a collection has who holds it under its name.
    private func pairEnd(_ endpoint: ArchivalFlowEndpoint, in layer: ArchivalFlowLayer) -> some View {
        let crosses = layer == .betweenCollectionsAndFiles
        return HStack(alignment: .firstTextBaseline, spacing: 7) {
            if crosses { FlowHolderDot(color: endpoint.category.color) }
            VStack(alignment: .leading, spacing: 1) {
                Text(endpoint.label).font(.callout)
                if let under = endpoint.file?.name ?? (crosses ? endpoint.holderUnderLabel : nil) {
                    Text(under).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    /// A pair in one column: where the reference runs from, where to, and how many.
    private func stackedPair(_ pair: (source: ArchivalFlowEndpoint, target: ArchivalFlowEndpoint),
                             in layer: ArchivalFlowLayer) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            pairEnd(pair.source, in: layer)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: "arrow.right").font(.caption2).foregroundStyle(.secondary)
                pairEnd(pair.target, in: layer)
            }
            Text(pair.source.count, format: .number).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func collectionPairsCard(_ data: ArchivalFlowsData) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(data.layer == .toUnprinted
                 ? String(localized: "archival.flows.top.title.unprinted",
                          defaultValue: "The pairs with the most citations to unprinted material")
                 : String(localized: "archival.flows.top.title",
                          defaultValue: "The pairs with the most references"))
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Text(data.layer == .toUnprinted
                 ? String(localized: "archival.flows.top.caption.unprinted",
                          defaultValue: "Choose a focus collection above to see everywhere its footnotes send you.")
                 : String(localized: "archival.flows.top.caption",
                          defaultValue: "Choose a focus collection above to see everywhere its documents point."))
                .font(.caption).foregroundStyle(.secondary)
            ForEach(Array(data.topPairs.enumerated()), id: \.offset) { _, pair in
                Group {
                    if isOneColumn {
                        stackedPair(pair, in: data.layer)
                    } else {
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
                    }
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
        let head = isOneColumn ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
        return VStack(alignment: .leading, spacing: 8) {
            head {
                Text(diagramTitle(data)).font(.headline).accessibilityAddTraits(.isHeader)
                if !isOneColumn { Spacer() }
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
            Text(AttributedString(markdownBody: ArchivalFlowsCopy.caption(data, direction: direction))).font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if isOneColumn { endpointList(data) } else { diagram(data) }
        }
    }

    /// The diagram's blocks as a list, at the text sizes it can't be read at. A row's card opens under it.
    private func endpointList(_ data: ArchivalFlowsData) -> some View {
        ForEach(data.endpoints) { endpoint in
            block(endpoint, data: data, inDiagram: false)
            if endpoint.id == selectedEndpointId, !endpoint.isRemainder { flowCard(endpoint, data: data) }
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

    /// The focus at the left, the blocks its ribbons lead to at the right, and the ribbons behind them.
    private func diagram(_ data: ArchivalFlowsData) -> some View {
        FlowSides {
            focusBlock(data)
                .anchorPreference(key: FlowBlockBounds.self, value: .bounds) { [Self.focusBlockId: $0] }
            VStack(spacing: 8) {
                ForEach(data.endpoints) { endpoint in
                    block(endpoint, data: data, inDiagram: true)
                        .anchorPreference(key: FlowBlockBounds.self, value: .bounds) { [endpoint.id: $0] }
                }
            }
        }
        .backgroundPreferenceValue(FlowBlockBounds.self) { ribbons(data, between: $0) }
        .padding(.vertical, 12)
    }

    /// The focus's name among the blocks' ids, which are collections' ids and files' numbers.
    private static let focusBlockId = "archival.flows.focusBlock"

    /// The focus: its name or its number and meaning, and how many references the diagram counts. It is as tall as the blocks
    /// beside it.
    private func focusBlock(_ data: ArchivalFlowsData) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(data.focus?.name ?? data.focusFile?.key ?? "").font(.caption.weight(.semibold)).lineLimit(4)
                .truncationMode(.middle)
            if let name = data.focusFile?.name { Text(name).font(.caption).lineLimit(3) }
            Text(CountCopy.phrase(data.totalReferences,
                                  one: String(localized: "archival.flows.focusBlock.one",
                                              defaultValue: "%@ reference"),
                                  many: String(localized: "archival.flows.focusBlock.many",
                                               defaultValue: "%@ references")))
                .font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
        }
        .padding(6)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background((data.focusCategory ?? .otherInstitution).color.opacity(0.18), in: RoundedRectangle(cornerRadius: 8))
        .accessibilityElement(children: .combine)
    }

    /// The ribbons, from the focus's edge to each block's middle. Each is one curve, as thick where it's steep as where it's flat.
    private func ribbons(_ data: ArchivalFlowsData, between bounds: [String: Anchor<CGRect>]) -> some View {
        GeometryReader { geometry in
            let frames = bounds.mapValues { geometry[$0] }, chosen = selectedEndpointId
            Canvas { context, size in
                guard let focus = frames[Self.focusBlockId] else { return }
                let ribbons = ArchivalFlowGeometry.ribbons(for: data.endpoints.map(\.count), middle: focus.midY)
                for (endpoint, ribbon) in zip(data.endpoints, ribbons) {
                    guard let end = frames[endpoint.id] else { continue }
                    let half = (end.minX - focus.maxX) / 2
                    var path = Path()
                    path.move(to: CGPoint(x: focus.maxX, y: ribbon.y))
                    path.addCurve(to: CGPoint(x: end.minX, y: end.midY),
                                  control1: CGPoint(x: focus.maxX + half, y: ribbon.y),
                                  control2: CGPoint(x: end.minX - half, y: end.midY))
                    // Only between the two blocks: a thick ribbon that turns sharply folds over itself, and left a tooth on each.
                    var gap = context
                    gap.clip(to: Path(CGRect(x: focus.maxX, y: 0, width: end.minX - focus.maxX, height: size.height)))
                    gap.stroke(path, with: .color(endpoint.category.color.opacity(chosen == endpoint.id ? 0.55 : 0.28)),
                               lineWidth: ribbon.thickness)
                }
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    /// One block: a collection or a file at the other end, with its count. It opens its card, and the block that folds the rest
    /// opens their list.
    ///
    /// - Parameters:
    ///   - endpoint: What the block is.
    ///   - data: The diagram.
    ///   - inDiagram: Whether it's in the diagram, where a name or a meaning takes three lines at most, or a row of the list,
    ///     where each is whole. A name cut short keeps its end, where a lot's number is.
    private func block(_ endpoint: ArchivalFlowEndpoint, data: ArchivalFlowsData, inDiagram: Bool) -> some View {
        let lines: Int? = inDiagram ? 3 : nil
        // In the diagram the ribbon says which is chosen.
        let isChosen = !inDiagram && endpoint.id == selectedEndpointId
        return Button {
            if endpoint.isRemainder {
                isRemainderExpanded.toggle()
            } else {
                selectedEndpointId = selectedEndpointId == endpoint.id ? nil : endpoint.id
            }
        } label: {
            HStack(spacing: 6) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(endpoint.label).font(.caption).lineLimit(lines).truncationMode(.middle)
                    if let name = endpoint.file?.name {
                        Text(name).font(.caption2).foregroundStyle(.secondary).lineLimit(lines)
                    }
                    if let repository = endpoint.holderUnderLabel {
                        Text(repository).font(inDiagram ? .system(size: holderSize) : .caption2).foregroundStyle(.secondary)
                            .lineLimit(lines)
                    }
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                Text(endpoint.count, format: .number)
                    .font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                    .fixedSize()
            }
            .padding(.horizontal, 8)
            .padding(.vertical, inDiagram ? 4 : 8)
            .frame(minHeight: inDiagram ? rowHeight - 8 : nil)
            .background {
                RoundedRectangle(cornerRadius: 7)
                    .fill(endpoint.category.color.opacity(isChosen ? 0.3 : 0.14))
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
        .accessibilityLabel(endpoint.file?.title ?? endpoint.label)
        .accessibilityValue(CountCopy.phrase(endpoint.count,
                                             one: String(localized: "archival.flows.block.a11y.one",
                                                         defaultValue: "%@ reference"),
                                             many: String(localized: "archival.flows.block.a11y.many",
                                                          defaultValue: "%@ references")))
        .accessibilityHint(endpoint.isRemainder
                           ? (data.leadsToFiles
                              ? String(localized: "archival.flows.block.hint.remainder.files",
                                       defaultValue: "Shows the rest of the files")
                              : String(localized: "archival.flows.block.hint.remainder",
                                       defaultValue: "Shows the rest of the collections"))
                           : String(localized: "archival.flows.block.hint",
                                    defaultValue: "Selects these references"))
    }

    /// The expanded remainder — every collection or file the diagram folded, listed in full.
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
                    Text(endpoint.file?.title ?? endpoint.label).font(.caption).lineLimit(isOneColumn ? nil : 1)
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
            let focusName = data.focus?.name ?? data.focusFile?.key ?? ""
            Text(String(format: String(localized: "archival.flows.card.title %@ %@",
                                       defaultValue: "%1$@ → %2$@"),
                        direction == .outgoing ? focusName : endpoint.label,
                        direction == .outgoing ? endpoint.label : focusName))
                .font(.headline)
            if let file = endpoint.file, let name = file.name {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(file.title).font(.callout).fixedSize(horizontal: false, vertical: true)
                        .accessibilityLabel(name)
                    GlossAlternatesLink(alternates: file.otherNames, key: file.key)
                }
            }
            Text(ArchivalFlowsCopy.card(endpoint.count, of: data.totalReferences, layer: data.layer,
                                        onFile: data.focusFile != nil, direction: direction))
                .font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            // "Browse these citations" is deliberately absent — see the caveats. What the app can
            // honestly offer is the other half of the pair, through a route that exists.
            // Side by side where both are whole, as on an iPad.
            if let record = authority.record(id: endpoint.id) {
                ViewThatFits(in: .horizontal) {
                    HStack { collectionActions(record) }
                    VStack(alignment: .leading, spacing: 8) { collectionActions(record) }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            } else if let file = endpoint.file {
                ViewThatFits(in: .horizontal) {
                    HStack { fileActions(file) }
                    VStack(alignment: .leading, spacing: 8) { fileActions(file) }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(12)
        .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 10))
    }

    /// What the app has on a collection: the documents in the reader's index that came from it, and its record.
    @ViewBuilder
    private func collectionActions(_ record: AuthorityCollectionRecord) -> some View {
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

    /// What the app has on a central file: the documents in the reader's index that came from it, and the volumes that cite
    /// it, on its page in Browse. A file has a page for each filing period that cites it, since a number's meaning can change
    /// with the period, so one with several asks which.
    @ViewBuilder
    private func fileActions(_ file: CentralFile) -> some View {
        Button {
            onOpenFileNeighbors(file.key)
        } label: {
            Label(String(localized: "archival.flows.card.neighbors",
                         defaultValue: "Show Archival Neighbors"),
                  systemImage: "square.stack.3d.up")
        }
        if let usage = CollectionUsageIndexStore.shared, let first = filePages.first, first.row.key == file.key {
            let label = Label(String(localized: "archival.flows.card.browse", defaultValue: "Show Volumes in Browse"),
                              systemImage: "books.vertical")
            if filePages.count == 1 {
                Button {
                    onBrowseFile(ArchivesClassAxis.spec(for: first.row, era: first.era, usage: usage))
                } label: { label }
            } else {
                Menu {
                    ForEach(filePages) { page in
                        Button(page.era.title) {
                            onBrowseFile(ArchivesClassAxis.spec(for: page.row, era: page.era, usage: usage))
                        }
                    }
                } label: { label }
                // On the Mac a menu takes all the width it's given. At the largest text sizes its words are wider than a phone.
                .fixedSize(horizontal: !isOneColumn, vertical: false)
            }
        }
    }

    // MARK: - Empty state

    private func noFlowsState(_ data: ArchivalFlowsData) -> some View {
        ContentUnavailableView(
            String(localized: "archival.flows.none.title", defaultValue: "No References to Show"),
            systemImage: "arrow.triangle.branch",
            description: Text(Self.noFlowsSentence(layer: data.layer, direction: direction,
                                                   focus: data.focus?.name ?? data.focusFile?.key ?? "",
                                                   onFile: data.focusFile != nil))
        )
        // On the Mac it's as wide as its words, and stood at the page's left.
        .frame(maxWidth: .infinity)
    }

    /// Which way nothing runs from or to `focus`, in the words of the layer it was looked for in (the owner's answer 798).
    /// The caption below the diagram's place says how many volumes have such references, so this doesn't.
    ///
    /// - Parameters:
    ///   - layer: The layer.
    ///   - direction: Which way.
    ///   - focus: The collection's name or the file's number.
    ///   - onFile: Whether the focus is a file, which only the layer between collections and central files needs to be told.
    nonisolated static func noFlowsSentence(layer: ArchivalFlowLayer, direction: ArchivalFlowDirection, focus: String,
                                            onFile: Bool = false) -> String {
        // A name in the middle of the sentence, and one that ends it, whose own last period would meet the sentence's.
        let name = CollectionNameMarks.inSentence(focus), last = CollectionNameMarks.inSentence(focus, endsSentence: true)
        switch (layer, direction) {
        case (.betweenPrinted, .outgoing):
            return String(format: String(localized: "archival.flows.none.printed.outgoing %@",
                                         defaultValue: "No reference runs from %@ to another collection."), name)
        case (.betweenPrinted, .incoming):
            return String(format: String(localized: "archival.flows.none.printed.incoming %@",
                                         defaultValue: "No reference runs from another collection to %@."), last)
        case (.betweenCentralFiles, .outgoing):
            return String(format: String(localized: "archival.flows.none.files.outgoing %@",
                                         defaultValue: "No reference runs from %@ to another central file."), name)
        case (.betweenCentralFiles, .incoming):
            return String(format: String(localized: "archival.flows.none.files.incoming %@",
                                         defaultValue: "No reference runs from another central file to %@."), last)
        case (.betweenCollectionsAndFiles, .outgoing) where onFile:
            return String(format: String(localized: "archival.flows.none.crossing.file.outgoing %@",
                                         defaultValue: "No reference runs from %@ to a collection."), name)
        case (.betweenCollectionsAndFiles, .incoming) where onFile:
            return String(format: String(localized: "archival.flows.none.crossing.file.incoming %@",
                                         defaultValue: "No reference runs from a collection to %@."), last)
        case (.betweenCollectionsAndFiles, .outgoing):
            return String(format: String(localized: "archival.flows.none.crossing.collection.outgoing %@",
                                         defaultValue: "No reference runs from %@ to a central file."), name)
        case (.betweenCollectionsAndFiles, .incoming):
            return String(format: String(localized: "archival.flows.none.crossing.collection.incoming %@",
                                         defaultValue: "No reference runs from a central file to %@."), last)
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
        } else if data.layer == .betweenCentralFiles {
            fileCaveats(footnotes: String(
                localized: "archival.flows.caveats.files.footnotes %@",
                defaultValue: "Of all the references between printed documents, %@ are footnotes. While annotating a document from one file, the editors pointed the reader to a document from another. It is not necessarily a relationship between the files themselves."),
                measured: ArchivalFlowsCopy.filesMeasured(data), data: data)
        } else if data.layer == .betweenCollectionsAndFiles {
            fileCaveats(footnotes: String(
                localized: "archival.flows.caveats.crossing.footnotes %@",
                defaultValue: "Of all the references between printed documents, %@ are footnotes. While annotating a document from a collection, the editors pointed the reader to one from a central file, or the other way around. It is not necessarily a relationship between the records themselves."),
                measured: data.crossingFacts.map { ArchivalFlowsCopy.crossingMeasured($0, volumesScanned: data.volumesScanned) } ?? "",
                data: data)
        } else {
            printedCaveats(data)
        }
    }

    /// What a layer that has central files owes (rows L188 and L208): that a reference is mostly a footnote, what it counts and
    /// leaves out, and where to read why a file can have a number and no name.
    ///
    /// - Parameters:
    ///   - footnotes: The sentence with the share of footnotes, and what such a reference is not.
    ///   - measured: What the layer counts across the series, which can carry Markdown.
    ///   - data: The diagram.
    private func fileCaveats(footnotes: String, measured: String, data: ArchivalFlowsData) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(String(localized: "archival.caveats.measured", defaultValue: "Measured here"))
                .font(.footnote.weight(.semibold))
            Text(String(format: footnotes, data.footnoteShare.formatted(.percent.precision(.fractionLength(1)))))
                .font(.footnote.weight(.medium))
            Text(AttributedString(markdownBody: measured)).font(.footnote)
            Text(String(localized: "archival.flows.caveats.files.reach",
                        defaultValue: "These figures cover the whole series regardless of what you have downloaded, and carry no dates, so this mode cannot be narrowed to a period. The ⓘ says why some files have a number and no name."))
                .font(.footnote)
        }
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, 4)
    }

    /// What the unprinted layer owes its reader (#784).
    ///
    /// The first paragraph is the one that matters and it corrects the issue that asked for this
    /// feature. #784's case rests on footnote citations reaching 1910–1945; at the scope the same
    /// issue mandates — lot files and library collections — the harvest reaches
    /// `facts.eraSpan`, which on the shipped artifact starts in 1939 and is effectively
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
            Text(ArchivalFlowsCopy.unprintedScope(facts, volumesScanned: data.volumesScanned))
                .font(.footnote.weight(.medium))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(String(format: String(
                localized: "archival.flows.caveats.unprinted.ibid.v2 %@",
                defaultValue: "Of these citations, %@ come from an “Ibid.” that the app follows back. That’s a reading, not a quotation, as the ⓘ explains."),
                facts.inheritedShare.formatted(.percent.precision(.fractionLength(1)))))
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
                defaultValue: "Of these references, %@ are footnotes. While annotating material from one collection, the editors pointed the reader to material from another. It is not necessarily a relationship between the archives themselves."),
                data.footnoteShare.formatted(.percent.precision(.fractionLength(1)))))
                .font(.footnote.weight(.medium))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            // Of the volumes the diagrams draw from, and not of all that have a cross-reference (the owner's answer 798).
            if let volumes = data.volumesBetweenCollections {
                Text(CountCopy.phrase(volumes,
                                      one: String(localized: "archival.flows.caveats.body.v5.one",
                                                  defaultValue: "Across the series, %1$@ of %2$@ has a reference from one collection to another. These figures cover the whole series regardless of what you have downloaded, and carry no dates, so this mode cannot be narrowed to a period."),
                                      many: String(localized: "archival.flows.caveats.body.v5.many",
                                                   defaultValue: "Across the series, %1$@ of %2$@ have a reference from one collection to another. These figures cover the whole series regardless of what you have downloaded, and carry no dates, so this mode cannot be narrowed to a period."),
                                      then: [Self.seriesVolumes(data.volumesScanned)]))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.top, 4)
    }

    // MARK: - Focus picker

    private var focusPicker: some View {
        NavigationStack {
            let candidates = pickerCandidates
            List {
                ForEach(candidates.prefix(Self.pickerCap), id: \.record.id) { candidate in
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
                                                  then: [candidate.record.repositoryName ?? ArchivalRepositoryCategory.from(candidate.record).displayName]))
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                if candidates.count > Self.pickerCap {
                    Text(String(localized: "archival.flows.picker.stops",
                                defaultValue: "The list stops at 200 collections, the ones with the most references. To find another, search for its name."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }.measuresLastRows()
            .overlay { if candidates.isEmpty { ContentUnavailableView.search(text: searchText) } }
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

    // MARK: - The files, and the collections beside them, to choose from (rows L188 and L208)

    /// What the focus can be on a layer that has central files: the files, and between collections and files the collections in
    /// the same list. The ones with the most references are first, and a search finds any by a number, by a name, or by another
    /// name of a number's country.
    private var choicePicker: some View {
        NavigationStack {
            let crosses = layer == .betweenCollectionsAndFiles
            let found = ArchivalFlowChoice.matching(searchText, among: choices[layer] ?? [])
            List {
                ForEach(found.prefix(Self.pickerCap)) { choice in
                    Button {
                        focus = choice.collection
                        focusFile = choice.file
                        selectedEndpointId = nil
                        isRemainderExpanded = false
                        isChoosingFocus = false
                    } label: {
                        HStack(alignment: .firstTextBaseline, spacing: 9) {
                            // Its custodian's color, which the diagram will have, and which tells the two kinds apart here.
                            if crosses {
                                FlowHolderDot(color: Self.category(of: choice).color)
                            }
                            VStack(alignment: .leading, spacing: 1) {
                                Text(choice.collection?.name ?? choice.file?.key ?? "").font(.callout)
                                Text(Self.choiceCaption(choice)).font(.caption2).foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                if found.count > Self.pickerCap {
                    Text(crosses
                         ? String(localized: "archival.flows.picker.crossing.stops",
                                  defaultValue: "The list stops at 200 collections and files, the ones with the most references. To find another, search for its name or its number.")
                         : String(localized: "archival.flows.picker.files.stops",
                                  defaultValue: "The list stops at 200 files, the ones with the most references. To find another, search for its number or its name."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }.measuresLastRows()
            .overlay {
                if choices[layer] == nil {
                    ProgressView()
                } else if found.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                }
            }
            .searchable(text: $searchText,
                        prompt: Text(crosses
                                     ? String(localized: "archival.flows.picker.crossing.prompt",
                                              defaultValue: "A name or a file’s number")
                                     : String(localized: "archival.flows.picker.files.prompt",
                                              defaultValue: "A file’s number or name")))
            .navigationTitle(crosses
                             ? String(localized: "archival.flows.picker.crossing.title", defaultValue: "Focus Collection or File")
                             : String(localized: "archival.flows.picker.files.title", defaultValue: "Focus File"))
            #if os(iOS)
            // Beside Cancel, since a large title of its length was cut on an iPhone SE.
            .navigationBarTitleDisplayMode(crosses ? .inline : .automatic)
            #endif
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
        .task { await listChoices() }
    }

    /// Lists a layer's choices once: naming 5,785 files takes too long to do again for each letter typed.
    private func listChoices() async {
        guard choices[layer] == nil else { return }
        let inputs = (index: index, entries: entriesById, authority: authority, names: fileNames, layer: layer)
        let built = await Task.detached(priority: .userInitiated) {
            let names = inputs.names ?? CentralFileNames(coverage: ArchivalVolumeCoverage.map(from: Array(inputs.entries.values)))
            return inputs.layer == .betweenCollectionsAndFiles
                ? ArchivalFlowsData.crossingChoices(index: inputs.index, authority: inputs.authority, names: names)
                : ArchivalFlowsData.fileChoices(index: inputs.index, names: names)
        }.value
        guard !Task.isCancelled else { return }
        choices[inputs.layer] = built
    }

    /// The custodian whose color a line of the list has.
    private static func category(of choice: ArchivalFlowChoice) -> ArchivalRepositoryCategory {
        choice.collection.map(ArchivalRepositoryCategory.from) ?? .stateDepartment
    }

    /// Under a file's number: its meaning, with the other name a search found it by, and its references. Under a collection's
    /// name: who holds it, where its volumes say, and its references.
    private static func choiceCaption(_ choice: ArchivalFlowChoice) -> String {
        guard let name = choice.file?.name ?? choice.collection?.repositoryName else {
            return CountCopy.phrase(choice.references,
                                    one: String(localized: "archival.flows.focusBlock.one", defaultValue: "%@ reference"),
                                    many: String(localized: "archival.flows.focusBlock.many", defaultValue: "%@ references"))
        }
        let shown = choice.foundBy.map {
            String(format: String(localized: "archival.flows.picker.files.alsoNamed %@ %@", defaultValue: "%1$@ (also %2$@)"), name, $0)
        } ?? name
        return CountCopy.phrase(choice.references,
                                one: String(localized: "archival.flows.picker.caption.one",
                                            defaultValue: "%2$@ · %1$@ reference"),
                                many: String(localized: "archival.flows.picker.caption.many",
                                             defaultValue: "%2$@ · %1$@ references"),
                                then: [shown])
    }

    /// Every collection the search finds, of which the picker lists the first ``pickerCap``.
    ///
    /// Only collections that actually appear in a between-unit flow are offered — a picker that
    /// listed all 4,432 records would mostly lead to the empty state.
    private var pickerCandidates: [(record: AuthorityCollectionRecord, references: Int)] {
        let candidates: [(record: AuthorityCollectionRecord, references: Int)]
        if layer == .toUnprinted, let external = externalIndex {
            candidates = ArchivalFlowsData.externalFocusCandidates(index: external,
                                                                   authority: authority)
        } else {
            candidates = ArchivalFlowsData.focusCandidates(index: index, authority: authority)
        }
        return candidates.filter { $0.record.isFound(by: searchText) }
    }

    /// How many collections the picker lists, the ones with the most references first. It ended there without a word until
    /// row L176 (the owner's answer 834); the line that says so names the number.
    private static let pickerCap = 200

    private func clearFocus() {
        focus = nil
        focusFile = nil
        selectedEndpointId = nil
        isRemainderExpanded = false
    }
}

// MARK: - The diagram's layout (row L208, the owner's answer 1004)

/// Where each block of the diagram is, by its id, for the ribbons drawn behind them.
private struct FlowBlockBounds: PreferenceKey {
    static let defaultValue: [String: Anchor<CGRect>] = [:]
    static func reduce(value: inout [String: Anchor<CGRect>], nextValue: () -> [String: Anchor<CGRect>]) {
        value.merge(nextValue()) { _, new in new }
    }
}

/// Places the diagram's two sides: the focus's block at the left, and the column of blocks at the right. What is between them is
/// the ribbons'. The widths are `ArchivalFlowGeometry`'s, both from the one the diagram is given, so the two can't meet.
///
/// The focus's block is asked how wide it would be with each of its lines whole, and then given that width or a third of the
/// page. It is as tall as the column. Where its own words need more, as beside a single block, the column is in the middle of it.
private struct FlowSides: Layout {

    /// The width of each side in a diagram `width` wide.
    private func widths(in width: CGFloat, _ subviews: Subviews) -> (focus: CGFloat, blocks: CGFloat) {
        (ArchivalFlowGeometry.focusWidth(forWords: subviews[0].sizeThatFits(.unspecified).width, in: width),
         ArchivalFlowGeometry.destinationWidth(in: width))
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        // The diagram takes any width it's given. Asked with none, or with how wide it could be, it answers with a page's.
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? 600
        guard subviews.count == 2 else { return CGSize(width: width, height: 0) }
        let widths = widths(in: width, subviews)
        return CGSize(width: width, height: max(
            subviews[0].sizeThatFits(ProposedViewSize(width: widths.focus, height: nil)).height,
            subviews[1].sizeThatFits(ProposedViewSize(width: widths.blocks, height: nil)).height))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 2 else { return }
        let widths = widths(in: bounds.width, subviews)
        subviews[0].place(at: bounds.origin, proposal: ProposedViewSize(width: widths.focus, height: bounds.height))
        subviews[1].place(at: CGPoint(x: bounds.maxX - widths.blocks, y: bounds.midY), anchor: .leading,
                          proposal: ProposedViewSize(width: widths.blocks, height: nil))
    }
}

// MARK: - FlowHolderDot

/// The color of who holds a collection or a file, beside its name in a list. It grows with the reader's text and is level with the
/// middle of the name's first line. A dot of one size on the line itself read as a period at the largest text sizes, where
/// "740.00119" was ".740.00119" (row L208).
private struct FlowHolderDot: View {

    /// The holder's color.
    let color: Color

    /// How wide the dot is, at the size of the name beside it.
    @ScaledMetric(relativeTo: .callout) private var side: CGFloat = 7

    var body: some View {
        Circle().fill(color)
            .frame(width: side, height: side)
            .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + $0.height * 0.8 }
            .accessibilityHidden(true)
    }
}
