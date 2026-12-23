// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import Charts

// MARK: - ArchivalAnalyticsView

/// Where the FRUS editors found what they published — the Archival Analytics surface (#765),
/// joining Corpus, Person, Cross-Reference, and Word Cloud in the Analytics family.
///
/// Four modes. **Collections** ranks the archival units each era's volumes drew on, corpus-wide,
/// from the bundled authority and usage index. **Network** draws the co-citation neighbourhood of
/// one collection in custodian sectors. **Flows** maps where the editors sent the reader when they
/// cross-referenced one document from another. **Your Library** counts the same things in the
/// volumes this reader has actually indexed.
///
/// Network owns its own gestures and so bypasses the shell's `ScrollView`; see
/// ``ArchivalAnalyticsMode/isFullFrameCanvas``.
///
/// `AppState` is read as an **optional** environment value, the defensive pattern every
/// analytics surface here follows: an absent environment degrades to an empty state instead of
/// trapping.
///
/// Version history:
///   1.0 — Session 2026-08-09: #765 stage 1 (Collections + Your Library)
///   1.1 — Session 2026-08-09: #765 stage 2 adds Network and Flows
///   1.2 — Session 2026-08-10: #832(c) removes the lifecycle card; the mode ends with a
///          pointer to where one collection's own timing lives
///   1.3 — Session 2026-08-10: #826 adds the denominator line above the ranking and the
///          "Inside these families" leaf list below it
///   1.4 — Session 2026-08-10: #825(a, c) — ranking rows open a destination, and the row cap
///          gains a way out through the uncapped all-units table
///   1.5 — Session 2026-08-11: #825(b, e) — Network and Flows gain Open Collection, and the
///          surface becomes addressable through a defaulted initializer
///   1.6 — Session 2026-08-11: #838 — plain labels on the controls, the standing method
///          statement moved into the info popover, the conditional disclosures left on the page
///   1.7 — Session 2026-08-11: #827 — volume scoping over the SERIES (not the local index),
///          applied to the derivation's coverage map so every figure narrows together
///   1.8 — Session 2026-08-11: #833 — `initialScope:`, because the iOS presenter consumes the
///         hand-off before this view mounts; and the load task is keyed on the scope, which
///         is what #827 shipped without (the chip changed, the chart did not)
/// The uncapped "Every Unit" sheet's whole input, captured at the moment it opens (#833 review).
///   1.9 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`, and a
///         verb or pronoun a count governs agrees with it (the owner's answer 668)
///
/// The sheet used to read the host's live `collectionsData`, `band`, `unitLens`, `weight` and
/// `hidesUmbrella`. Since a scope change drops the derivation, a hand-off arriving from another
/// window while the sheet was open emptied its body — and because the sheet owns the only Done
/// button, on macOS that left a window-modal sheet the reader could not dismiss. Capturing also
/// keeps the list honest: it says "same as the chart", and it now means the chart it was opened
/// from rather than whatever the chart became underneath it.
///   1.9 — Session 2026-08-11: #835 — `onNavigateAway`, so a presenter that is itself a sheet
///         closes behind a hand-off; a return link to the Research Guide; and the two store
///         touches move inside `loadCollections`'s detached block, off the main actor
///   1.10 — #1274: the scope bar's Topic-index door gets the same `onNavigateAway`, so a door
///         that leaves for the Browse tab closes the sheets standing over it
///   1.11 — #1368: Done and the collection sheet's citing-volume hand-off close through
///         `AuxWindowClose`, so in the iPad window closing brings a main window forward instead
///         of leaving the reader on the Home Screen
///   1.12 — 2026-10-02 (#1543, landing round 2): the two Your Library charts take their colours
///         from `provenanceCategoryColorScale()`, and the composition chart keeps a plot of 40
///         points under a legend of any height (`libraryCompositionChart(_:)`)
///   1.13 — R5 (1.0 (1823), decision 141): the ranking's names are drawn beside their bars
///         (`CategoryAxisTitles`); under iOS 27.2 and macOS 27.2 Swift Charts drew them half a row up
///   1.14 — 2026-12-06 (row L118, the owner's answers 237 and 260): the library's exports pass the device's volumes
///         set against the catalog (`indexedVolumes`), and the ranking's names the count and the day of the file it
///         was read from (`ArchivalRanking.seriesCount`)
///   1.15 — 2026-12-06 (row L118, the owner's answer 263): the library's exports set the device's volumes against
///         the series as FRUS Explorer last checked it online (`AppState.indexedVolumes`), so they claim the whole
///         series only with the day of the check
///   1.16 — 2026-12-13 (row L126, #2212 and #2216): its exports go through `SeriesExportBox`, which gives each the time
///         it is made, in place of this view's own copy of the box's two functions; and the composition's CSV writes
///         its shares in one fixed form
///   1.17 — 2026-12-21 (row L169, the owner's answer 738): the ranking's hint names the full list, which its button opens
///         wherever the chart has a bar
///   1.18 — L173 (the owner's answer 799): Your Library says that the index would not open, where it counted for good
private struct ArchivalAllUnitsPresentation: Identifiable {
    /// Fresh per presentation, which is all `.sheet(item:)` needs.
    let id = UUID()
    /// The derivation the list is drawn from.
    let data: ArchivalCollectionsData
    /// The era it describes.
    let band: ArchivalEraBand
    /// Named collections or central-file classes.
    let lens: ArchivalUnitLens
    /// Documents or volumes.
    let weight: ArchivalWeight
    /// Whether the Central Files umbrella was withheld.
    let hidingUmbrella: Bool
    /// The scope's label, for the CSV's methods block.
    let scopeLabel: String?
}

struct ArchivalAnalyticsView: View {

    /// Optional so a missing environment yields an empty state rather than a trap.
    @Environment(AppState.self) private var appState: AppState?
    /// The plain dismissal, for the one exit that only ever runs in a sheet — the Topic-index door,
    /// which is withheld in a window (`closeBehindTopicIndexDoor()`).
    @Environment(\.dismiss) private var dismiss
    /// Done's close and the citing-volume hand-off's: the sheet's dismissal, or — at the root of the
    /// iPad Archival Analytics window — the window's close, which brings a main window forward first
    /// (#1368).
    @AuxWindowClose private var closeWindow
    /// Folds the four-segment mode control into a menu on iPhone (UI review P-8). This was the
    /// only analytics dashboard that read no size class at all.
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    /// The hosting scene, so hand-offs target this window (#338).
    @Environment(\.sceneID) private var sceneID
    @Environment(\.openWindow) private var openWindow
    #if os(iOS)
    @AuxWindowGate private var opensAuxWindows
    #endif

    /// The active mode.
    @State private var mode: ArchivalAnalyticsMode
    /// The collection a deep link asked to focus the Network on, consumed once by that mode.
    private let initialFocusId: String?

    /// Invoked after this surface hands off and dismisses itself, so a presenter that is *also* a
    /// sheet can close too (#798). `nil` wherever this view is the outermost presentation.
    private let onNavigateAway: (() -> Void)?

    /// Whether the band still has to be moved to the initializer's scope. The move needs
    /// `appState`'s manifest, which no initializer has, so it happens on the first appearance.
    private let initialScopeNeedsBand: Bool

    /// Opens the surface, optionally aimed at a mode and a collection (#825e).
    ///
    /// Every parameter is defaulted, so `ArchivalAnalyticsView()` remains valid — the macOS
    /// window scene still opens the surface that way, and that call site is pinned by a
    /// source-scan test.
    ///
    /// This is what makes the surface addressable at all: until now every selection was
    /// `@State` with no way in, so `CollectionDetailView` could not offer "see this collection's
    /// co-citation neighbourhood" and the Research Guide's iOS cross-link (#798) had nothing to
    /// hand a destination to. #833 added the third parameter for the same reason: iOS delivers a
    /// scope through the initializer because its presenter drains the hand-off slot before this
    /// view mounts.
    ///
    /// - Parameters:
    ///   - mode: The mode to open on.
    ///   - focusCollectionId: An authority collection id for the Network's focus. Ignored by the
    ///     other modes, and ignored if the bundled authority does not carry it.
    ///   - onNavigateAway: Invoked after this surface hands off and dismisses itself on iOS, so
    ///     a presenter that is itself a sheet — the Research Guide (#798) — can close too.
    ///   - initialScope: A volume scope delivered by the presenter rather than through
    ///     `pendingArchivalScope`. iOS needs it: the tab shell consumes the hand-off in order to
    ///     decide whether to present at all, so by the time this view mounts the slot is already
    ///     empty. An empty volume set means no scope.
    init(mode: ArchivalAnalyticsMode = .collections, focusCollectionId: String? = nil,
         initialScope: ArchivalScopeRequest? = nil, onNavigateAway: (() -> Void)? = nil) {
        _mode = State(initialValue: mode)
        self.onNavigateAway = onNavigateAway
        self.initialFocusId = focusCollectionId
        if let initialScope, !initialScope.volumeIds.isEmpty {
            _scopeVolumeIds = State(initialValue: initialScope.volumeIds)
            _scopeLabel = State(initialValue: initialScope.label)
            self.initialScopeNeedsBand = true
        } else {
            self.initialScopeNeedsBand = false
        }
    }

    /// The era band the Collections ranking covers.
    ///
    /// Opens on 1948–1960: the first band in which named collections and central-file classes
    /// are both well populated, so the unit switch means something on the first screen. The
    /// earlier band is dominated by classes and the later ones by libraries.
    @State private var band: ArchivalEraBand = ArchivalEraBand.all[1]

    /// Named collections or central-file classes. Persisted — it is a way of working, not a
    /// per-visit selection.
    @AppStorage("frus.archivalAnalytics.unitLens")
    private var unitLensRaw: String = ArchivalUnitLens.namedCollections.rawValue
    /// Documents or volumes. Persisted for the same reason.
    @AppStorage("frus.archivalAnalytics.weight")
    private var weightRaw: String = ArchivalWeight.documents.rawValue

    /// The volume set the Collections mode describes, or `nil` for the whole series (#827).
    @State private var scopeVolumeIds: [String]?
    /// The active scope's human label, shown on the chip and stamped on the export.
    @State private var scopeLabel: String?

    /// Whether the `Central Files` umbrella is filtered out. Per-visit, like every other
    /// narrowing in the analytics family.
    @State private var hidesUmbrella = true

    /// The corpus-wide derivation, `nil` until the first load finishes.
    @State private var collectionsData: ArchivalCollectionsData?
    /// The local profile, `nil` until the first load finishes.
    @State private var libraryProfile: ArchivalLibraryProfile?
    /// Whether the library query has been kicked off, so re-entering the mode does not re-run
    /// it on every appearance.
    @State private var hasLoadedLibrary = false

    /// The chart whose data the table inspector is showing.
    @State private var inspectorData: ChartInspectorData?
    /// The collection record to present, set when a ranking row is opened (#825a).
    @State private var collectionDetail: AuthorityCollectionRecord?
    /// The uncapped "every unit in this era" table's presentation, or `nil` (#825c).
    ///
    /// Holds a SNAPSHOT rather than a flag. The sheet used to read `collectionsData` live, and
    /// since a scope change now drops that derivation (#833), a hand-off arriving from another
    /// window while the sheet was up emptied it — and the sheet owns the only Done button, so on
    /// macOS that left a window-modal sheet with no way to dismiss it. The band, lens, weight and
    /// umbrella state are captured with it so the list cannot end up describing a different era
    /// from the one it was opened for.
    @State private var allUnits: ArchivalAllUnitsPresentation?
    /// Writes this view's exports, and holds the file waiting to be shared or the failure to report.
    @State private var exportBox = SeriesExportBox()
    #if os(iOS)
    /// The iPhone fallback target for Archival Neighbors, where there are no extra windows.
    @State private var neighborsTarget: ArchivalLibraryNeighborsTarget?
    /// The same fallback for a class-keyed neighbours query.
    @State private var classNeighborsTarget: ArchivalClassNeighborsTarget?
    #endif

    private var unitLens: ArchivalUnitLens {
        ArchivalUnitLens(rawValue: unitLensRaw) ?? .namedCollections
    }

    /// The weight actually in force.
    ///
    /// Falls back to volumes when the usage index did not load, because the stored preference
    /// outlives the artifact: a reader who last chose Documents would otherwise open onto an
    /// empty chart with no indication that the weight, not the era, was the reason. The caveat
    /// block says which fallback happened.
    private var weight: ArchivalWeight {
        let stored = ArchivalWeight(rawValue: weightRaw) ?? .documents
        return supports(stored) ? stored : .volumes
    }

    /// Whether a weight can be drawn right now, under the current lens and this build's artifacts.
    ///
    /// **Volumes is the floor**: it is derived from the authority alone, so it is always available
    /// and is what every fallback lands on. The other two each need their own bundled artifact, and
    /// `unprintedPointers` additionally needs the named-collections lens — #784's harvest reads lot
    /// files and presidential libraries and never a decimal class, so the class lens has no pointer
    /// vocabulary to rank. Without this gate a stored pointer preference would open the class lens
    /// onto an empty chart, with the era looking like the reason.
    ///
    /// - Parameters:
    ///   - candidate: The weight to test.
    ///   - lens: The lens it would be drawn under; defaults to the active one.
    /// - Returns: `true` when the weight has data.
    private func supports(_ candidate: ArchivalWeight,
                          for lens: ArchivalUnitLens? = nil) -> Bool {
        let lens = lens ?? unitLens
        switch candidate {
        case .volumes: return true
        case .documents: return collectionsData?.supportsDocumentWeight ?? true
        case .unprintedPointers:
            // #834 gave the class lens its own pointer vocabulary, so the weight is no longer
            // withheld there. Both lenses still require the index itself.
            return (lens == .namedCollections || lens == .centralFileClasses)
                && (collectionsData?.supportsPointerWeight ?? false)
        }
    }

    /// Re-runs the library query when the mode changes **or** the search infrastructure finishes
    /// booting. Without the second half, a view that appeared before `indexingPipeline` existed
    /// would show an empty library for the rest of the session — the macOS window and the iOS
    /// sheet can both open mid-boot.
    private var libraryLoadToken: String {
        "\(mode.rawValue)|\(appState?.indexingPipeline == nil ? "waiting" : "ready")"
    }

    var body: some View {
        NavigationStack {
            Group {
                // Network owns its own pinch and pan. Nesting it in the shell's ScrollView would
                // put two gesture recognisers on the same drag, so the full-frame modes bypass
                // the scroll container entirely rather than fighting it.
                if mode.isFullFrameCanvas {
                    networkMode
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 28) {
                            switch mode {
                            case .collections: collectionsMode
                            case .flows: flowsMode
                            case .yourLibrary: yourLibraryMode
                            case .network: EmptyView()   // handled above
                            }
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            #if os(macOS)
            .navigationTitle(String(localized: "archival.title", defaultValue: "Archival Analytics"))
            #else
            .accessibilityElement(children: .contain)
            .accessibilityLabel(String(localized: "archival.title", defaultValue: "Archival Analytics"))
            #endif
            .toolbar { toolbarContent }
        }
        #if os(macOS)
        .frame(minWidth: 720, minHeight: 580)
        #endif
        .sheet(item: $inspectorData) { ChartDataInspectorView(data: $0) }
        .sheet(item: $collectionDetail) { record in
            // `CollectionDetailView` declares a NON-optional `@Environment(AppState.self)`, and
            // that traps on DECLARATION rather than on use — so presenting it without an
            // AppState would crash the very surface whose whole defensive pattern is to hold
            // AppState optionally and degrade. Withheld instead.
            if let appState {
                CollectionDetailSheet(record: record)
                    // Applied BEFORE the environment modifiers, which erase the concrete type.
                    .onNavigateAwayFromCollection {
                        #if os(iOS)
                        // The analytics surface is itself a sheet on iPhone, so a hand-off to the
                        // Browse tab would land under it. Close both. On iPad it is a window whose
                        // `sceneID` is nil, so the volume went to `.anyWindow`, and closing the
                        // window has to bring a main window forward or it leaves the Home Screen
                        // (#1368).
                        collectionDetail = nil
                        closeWindow(frontingHandOffTo: sceneID ?? .anyWindow)
                        // And whatever presented THIS surface, if it is itself a sheet. Reached
                        // from the Research Guide (#798), dismissing only this one leaves the
                        // guide sitting over the Browse tab that just navigated — the same
                        // "nothing appears to have happened" shape one level further out.
                        onNavigateAway?()
                        #endif
                    }
                    .environment(appState)
                    .environment(\.sceneID, sceneID ?? .anyWindow)
            }
        }
        .sheet(item: $allUnits) { presentation in
            ArchivalAllUnitsSheet(
                band: presentation.band, lens: presentation.lens, weight: presentation.weight,
                hidingUmbrella: presentation.hidingUmbrella,
                data: presentation.data,
                scopeLabel: presentation.scopeLabel,
                onOpen: { row in
                    allUnits = nil
                    // Presented on the NEXT update, not this one: dismissing a sheet and
                    // presenting another in the same state change drops the second.
                    Task { @MainActor in open(row, data: presentation.data) }
                },
                canOpen: { canOpen($0, data: presentation.data) })
        }
        // D3 (#787): anchored on the outermost view, not on a `Group` child — see the
        // Group-modifier gotcha, which applies the presentation once per child.
        .seriesExportPresentation(exportBox)
        #if os(iOS)
        .sheet(item: $neighborsTarget) { target in
            if let appState {
                ArchivalNeighborsSheet(appState: appState) { scopeVolumeIds in
                    await loadNeighbors(for: target.record, scopeVolumeIds: scopeVolumeIds)
                }
                .environment(appState)
                .environment(\.sceneID, sceneID ?? .anyWindow)
            }
        }
        .sheet(item: $classNeighborsTarget) { target in
            if let appState {
                ArchivalNeighborsSheet(appState: appState) { scopeVolumeIds in
                    await .ofSource(in: appState.indexingPipeline) {
                        try await $0.archivalNeighbors(
                            forLotFile: nil, recordGroup: nil, series: nil, repository: nil,
                            decimalClass: target.classKey,
                            scopeVolumeIds: scopeVolumeIds)
                    }
                }
                .environment(appState)
                .environment(\.sceneID, sceneID ?? .anyWindow)
            }
        }
        #endif
        // KEYED ON THE SCOPE. `.task` without an id runs once per appearance, and
        // `loadCollections` early-returns while `collectionsData` is non-nil — so an unkeyed
        // task means changing the scope changes nothing on screen. The scope is the id, and
        // `scopeSignature` is a value `.task(id:)` can compare.
        .task(id: scopeSignature) { await loadCollections() }
        .onChange(of: appState?.pendingArchivalScope) { _, _ in consumePendingScope() }
        .task {
            if initialScopeNeedsBand, let ids = scopeVolumeIds {
                moveToTheBandTheScopeLivesIn(ids)
            }
            consumePendingScope()
        }
        .task(id: libraryLoadToken) { await loadLibraryIfNeeded() }
    }

    // MARK: - Toolbar

    /// The mode control's content, defined once so the compact and regular arrangements cannot
    /// drift in their options, tags, or help text.
    private var modePicker: some View {
        Picker(String(localized: "archival.mode.picker", defaultValue: "Mode"),
               selection: $mode) {
            ForEach(ArchivalAnalyticsMode.allCases) { m in
                Text(m.title).tag(m)
            }
        }
        .help(String(localized: "archival.mode.help.v2",
                     defaultValue: "Switch between the era rankings, the co-citation network, the reference hand-off diagram, and the archival profile of your own indexed volumes."))
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        // UI review P-8's actual defect. Four segments — Collections / Network / Flows / Your
        // Library — in one toolbar with no size-class awareness truncated to `Col… Net… Flo… You…`
        // at compact width, and this was the only analytics dashboard with no compact branch at
        // all. Owner decision 2026-08-15: fold to a menu on iPhone, accepting the extra tap.
        //
        // **`.menu` rather than a generic "Options" button**, because the stated cost of folding
        // was losing the at-a-glance sense of which of the four views you are in — and a menu-style
        // Picker still shows its current selection as its label, so that half of the cost is
        // recovered for free. The `pickerStyle` cannot be chosen with a ternary (it takes a
        // concrete type), which is why this is a branch over two `ToolbarItem`s rather than one
        // modifier, and why `modePicker` is extracted so the two cannot drift.
        if horizontalSizeClass == .compact {
            ToolbarItem(placement: .primaryAction) {
                modePicker.pickerStyle(.menu)
            }
        } else {
            ToolbarItem(placement: .primaryAction) {
                modePicker.pickerStyle(.segmented)
            }
        }
        ToolbarItem(placement: .primaryAction) {
            FeatureInfoButton.archivalAnalytics
        }
        ToolbarItem(placement: .primaryAction) {
            // The return half of #835's cross-link: the Archival Sourcing page frames what these
            // rankings are about, and until now the pointer ran one way only. Guarded because
            // `ResearchGuideLinkButton` declares a NON-optional AppState, which traps on
            // declaration, while this surface holds it optionally.
            // Withheld when the guide is what presented THIS surface (`onNavigateAway` is the
            // marker for that): on iOS the button opens its own guide sheet, so offering it there
            // makes the guide reachable from inside itself, one sheet deeper each time.
            if appState != nil, onNavigateAway == nil {
                ResearchGuideLinkButton(
                    pageId: "series-sourcing",
                    label: String(localized: "archival.researchGuide",
                                  defaultValue: "About Archival Sourcing"))
            }
        }
        // On an iPad this view is a WINDOW's root, and `closeWindow` brings a main window forward
        // before closing it, where a bare `dismiss()` left the Home Screen (#1368).
        #if os(iOS)
        ToolbarItem(placement: .confirmationAction) {
            Button(String(localized: "archival.done", defaultValue: "Done")) { closeWindow() }
        }
        #endif
    }

    // MARK: - Network mode

    @ViewBuilder
    private var networkMode: some View {
        if let collections = CollectionAuthorityStore.shared?.collections, !collections.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
            ArchivalNetworkView(
                collections: collections,
                usage: CollectionUsageIndexStore.shared,
                onOpenNeighbors: { openNeighbors(for: $0) },
                onOpenCollection: { collectionDetail = $0 },
                initialFocusId: initialFocusId,
                onOpenClassNeighbors: { openClassNeighbors($0) },
                onExport: { exportBox.deliver($0.table, $0.provenance) })
            // #838(3): the one bottom line naming where the method lives, per mode.
            methodPointer
            }
        } else {
            unavailableState(String(localized: "archival.network.unavailable",
                                    defaultValue: "The bundled collection authority is unavailable in this build, so the network cannot be drawn."))
        }
    }

    // MARK: - Flows mode

    @ViewBuilder
    private var flowsMode: some View {
        if let index = ProvenanceFlowIndexStore.shared,
           let authority = CollectionAuthorityStore.shared {
            VStack(alignment: .leading, spacing: 12) {
            ArchivalFlowsView(index: index,
                              externalIndex: ExternalCitationIndexStore.shared,
                              entriesById: manifestEntriesById,
                              authority: authority,
                              onOpenCollection: { collectionDetail = $0 },
                              onOpenNeighbors: { openNeighbors(for: $0) },
                              onExport: { exportBox.deliver($0.table, $0.provenance) })
            // #838(3): as above — the mode ends by pointing at the ⓘ.
            methodPointer
            }
        } else {
            unavailableState(String(localized: "archival.flows.unavailable",
                                    defaultValue: "The bundled reference-flow index is unavailable in this build, so hand-offs cannot be shown. This is not the same as the series having none."))
        }
    }

    /// A missing bundled artifact reads as "unavailable", never as "there is nothing here".
    private func unavailableState(_ message: String) -> some View {
        ContentUnavailableView(
            String(localized: "archival.unavailable.title", defaultValue: "Data Unavailable"),
            systemImage: "exclamationmark.triangle",
            description: Text(message)
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Collections mode

    @ViewBuilder
    private var collectionsMode: some View {
        if let data = collectionsData {
            let ranking = data.ranking(band: band, lens: unitLens, weight: weight,
                                       hidingUmbrella: hidesUmbrella)
            filterRow(data: data)
            denominatorLine(ranking, data: data)
            rankingCard(ranking, data: data)
            drillInHint(ranking)
            showAllUnitsButton(ranking, data: data)
            classFamilies(ranking)
            // The conditional disclosures stay on the page — they describe THIS view, change with
            // the controls, and a reader who never opens the popover must still see them.
            collectionsConditionalCaveats(data: data, ranking: ranking)
            perCollectionTimingPointer
            methodPointer
        } else {
            loadingState(String(localized: "archival.collections.loading",
                                defaultValue: "Reading the archival authority…"))
        }
    }


    // MARK: - The topic door (#833)

    /// Applies a scope handed in from elsewhere, once.
    ///
    /// Consumed rather than merely read: the hand-off is cleared on arrival, so re-entering the
    /// mode does not re-apply a scope the reader has since changed. An **empty** volume set is
    /// treated as no scope, because a topic that matches no volume is a fact about the topic and
    /// an empty chart under its name would read as a broken filter.
    private func consumePendingScope() {
        guard let appState, let handoff = appState.pendingArchivalScope else { return }
        #if os(macOS)
        let isForThisScene = handoff.target == .macArchivalAnalytics
        #else
        let isForThisScene = handoff.target == (sceneID ?? .anyWindow)
        #endif
        guard isForThisScene else { return }
        appState.pendingArchivalScope = nil
        mode = .collections
        guard !handoff.payload.volumeIds.isEmpty else { return }
        setScope(handoff.payload.volumeIds, label: handoff.payload.label)
        moveToTheBandTheScopeLivesIn(handoff.payload.volumeIds)
    }

    // MARK: - Scope (#827)

    /// The scope as one comparable value, so `.task(id:)` can watch it.
    ///
    /// `[String]?` is `Equatable`, but the id also has to change when only the LABEL changes —
    /// two different topics can select the same volumes, and the chart's own sentences name the
    /// label.
    ///
    /// **`scopeGeneration` is in the key because the scope value alone is not enough.** Picking a
    /// scope that is ALREADY active — tapping the checked "Whole corpus" row, re-picking the same
    /// administration, using the same door twice for the same query — drops the derivation and
    /// leaves the signature byte-identical, so a value-only key would never restart the load. The
    /// chart would sit on its spinner permanently, and the scope chip lives inside the
    /// `if let data` branch, so the control that could undo it would have vanished with the data.
    private var scopeSignature: String {
        "\(scopeGeneration)|\(scopeLabel ?? "")|\(scopeVolumeIds?.joined(separator: ",") ?? "")"
    }

    /// Bumped by every invalidation, so an idempotent re-pick still restarts the keyed load.
    @State private var scopeGeneration = 0

    /// Drops the derivation AND moves the key that rebuilds it. Always both, never one.
    private func invalidateCollections() {
        collectionsData = nil
        scopeGeneration += 1
    }

    /// Sets the scope and drops the derivation, so the keyed task rebuilds it.
    ///
    /// Both halves are load-bearing and neither is enough alone: without clearing
    /// `collectionsData` the reload early-returns, and without the keyed `.task` nothing re-runs
    /// the reload. Every setter of the scope goes through here for that reason — the scope bar's
    /// own bindings included.
    private func setScope(_ ids: [String]?, label: String?) {
        scopeVolumeIds = ids
        scopeLabel = label
        invalidateCollections()
    }

    /// Moves the era band to wherever the scoped volumes actually are.
    ///
    /// The band opens on 1948–1960 and is otherwise only ever moved by the reader's own segmented
    /// control — which is right when the reader picked the scope while looking at the chart, and
    /// wrong for a scope arriving from somewhere else. A subject like Vietnamization or a search
    /// for a 1970s term selects volumes that no part of the default band covers, so the door would
    /// land on an empty chart under the topic's name: a reader has every reason to read that as
    /// "FRUS cites no archives for this topic" rather than "you are looking at the wrong decade".
    ///
    /// Applied ONLY to a scope handed in from elsewhere. Moving the band under a reader who is
    /// working the scope bar would be a control changing itself while they use it.
    ///
    /// - Parameter ids: The scope's volumes.
    private func moveToTheBandTheScopeLivesIn(_ ids: [String]) {
        guard let best = ArchivalEraBand.bandHoldingMost(of: volumeCoverage(limitedTo: ids))
        else { return }
        band = best
    }

    /// The scope chip and the administration presets.
    ///
    /// `AnalyticsScopeBar` is the machinery the rest of the analytics family already uses, so a
    /// reader who has scoped a word cloud knows this control. What differs is the POPULATION it
    /// offers — see ``scopableVolumeIds``: this mode scopes over the **series**, not over the
    /// reader's library, because its derivation is the bundled corpus-wide authority and is
    /// honest with nothing downloaded.
    ///
    /// The administrations are a second menu rather than `AdministrationPresetMenu`, which binds
    /// a **year range** and is documented as belonging to coverage-year surfaces only. Here an
    /// administration is a volume SET, taken from the bundled profile index's own per-volume
    /// breakdown, so "the Nixon administration" means the volumes that index attributes to it
    /// rather than a date window this surface would then have to reconcile with its era bands.
    /// Closes this surface, and anything presenting it, behind the scope bar's Topic-index door.
    ///
    /// **Not `onNavigateAway` forwarded straight through, which is the shape that reads right and
    /// is wrong.** That property doubles as the marker for "the Research Guide presented me" — the
    /// **About Archival Sourcing** toolbar link is withheld on it (#835) — so wiring the tab
    /// shell's own dismisser into it, to close this sheet, silently deleted that link from the
    /// app's primary iOS presentation of this surface. So the surface closes ITSELF, exactly as
    /// the collection sheet's hand-off does above, and then passes the message on.
    ///
    /// iOS only. The bar's macOS arm never calls this, and `dismiss()` in a macOS window would
    /// close the scene; the `#if` makes that a property of this code rather than of its caller.
    private func closeBehindTopicIndexDoor() {
        #if os(iOS)
        dismiss()
        onNavigateAway?()
        #endif
    }

    @ViewBuilder
    private var scopeControls: some View {
        AnalyticsScopeBar(
            indexedVolumeIds: scopableVolumeIds,
            wholeScope: .series,
            volumeTitle: { appState?.manifestStore.entry(forVolumeId: $0)?.displayTitle ?? $0 },
            // The bar writes both halves through `setScope`, so its selections invalidate the
            // derivation exactly as the administration menu's do. Assigning the state directly
            // here is what let a scope change leave the chart untouched.
            scopeVolumeIds: Binding(get: { scopeVolumeIds },
                                    set: { setScope($0, label: scopeLabel) }),
            scopeLabel: Binding(get: { scopeLabel },
                                set: { setScope(scopeVolumeIds, label: $0) }),
            onChange: { invalidateCollections() },
            // The bar's Topic-index door leaves for the Browse tab, so this surface and anything
            // presenting it have to close behind it (#1274).
            onNavigateAway: closeBehindTopicIndexDoor,
            presentation: .chip)
        administrationMenu
    }

    /// Scope to one presidential administration's volumes.
    @ViewBuilder
    private var administrationMenu: some View {
        let profiles = appState?.administrationProfilesStore.index?.administrations ?? []
        if !profiles.isEmpty {
            Menu {
                ForEach(profiles, id: \.id) { profile in
                    Button(profile.president) {
                        let ids = profile.volumes.map(\.volumeId)
                            .filter { scopableVolumeIds.contains($0) }
                        guard !ids.isEmpty else { return }
                        setScope(ids.sorted(), label: profile.president)
                    }
                }
            } label: {
                chipLabel(systemImage: "person.crop.square",
                          caption: String(localized: "archival.filter.administration",
                                          defaultValue: "Administration"),
                          value: String(localized: "archival.filter.administration.choose",
                                        defaultValue: "Choose"))
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
    }

    /// The era / units / weight controls, wrapped so they stack on a narrow window.
    ///
    /// **#838 item 4, RATIFIED: Menu chips, not a segmented control.** The handoff drew
    /// `Documents | Volumes | Unprinted pointers` as a three-segment control at iPad width and
    /// asked for the iPhone fallback to be decided once rather than per session. It is decided
    /// here, and the implementation already embodies it: every filter is a `Menu` chip showing
    /// caption + current value, and `ViewThatFits` drops them from a row to a stack when the width
    /// runs out. So the third segment's long label never has to fit a segment — it is a menu row,
    /// where it can be as long as it needs to be.
    ///
    /// The two alternatives were worse in ways specific to this control. Shortened labels would
    /// have to shorten "Unprinted pointers", and every shortening tested reads as something else
    /// ("Pointers" loses that they are unprinted; "Unprinted" loses that they are pointers, which
    /// is the whole distinction #784 exists to draw). A `ViewThatFits` between a segmented control
    /// and a Menu would ship two different controls for one setting, so a reader moving between
    /// iPhone and iPad would learn the surface twice.
    ///
    /// There is precedent in this very view, found while ratifying: the four-segment MODE picker
    /// is already `.segmented` on a regular width and `.menu` on a compact one (`:395-401`). So
    /// "a menu when the width runs out" is the surface's established answer, and the filter row
    /// reaches it by a different route — chips that restack — rather than by a second rule.
    ///
    /// Pinned by `ArchivalCopyRulesTests.countByIsAMenuChipNotASegmentedControl`, which permits
    /// the mode picker's segmented style by name and forbids any other.
    private func filterRow(data: ArchivalCollectionsData) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { scopeControls; filterChips(data: data); Spacer(minLength: 0) }
            VStack(alignment: .leading, spacing: 8) { scopeControls; filterChips(data: data) }
        }
    }

    @ViewBuilder
    private func filterChips(data: ArchivalCollectionsData) -> some View {
        Menu {
            Picker(String(localized: "archival.filter.era", defaultValue: "Era"),
                   selection: $band) {
                ForEach(ArchivalEraBand.all) { b in Text(b.title).tag(b) }
            }
        } label: {
            chipLabel(systemImage: "calendar",
                      caption: String(localized: "archival.filter.era", defaultValue: "Era"),
                      value: band.title)
        }
        .buttonStyle(.bordered)
        .controlSize(.small)

        Menu {
            Picker(String(localized: "archival.filter.units", defaultValue: "Show"),
                   selection: $unitLensRaw) {
                ForEach(ArchivalUnitLens.allCases) { lens in
                    Text(lens.title).tag(lens.rawValue)
                }
            }
        } label: {
            chipLabel(systemImage: "archivebox",
                      caption: String(localized: "archival.filter.units", defaultValue: "Show"),
                      value: unitLens.title)
        }
        .buttonStyle(.bordered)
        .controlSize(.small)

        Menu {
            Picker(String(localized: "archival.filter.weight", defaultValue: "Count by"),
                   selection: $weightRaw) {
                // **Per option, not whole.** With two weights they failed together and dimming the
                // control was right; with three they do not — `unprintedPointers` is unavailable on
                // the class lens while Documents is fine, so dimming the whole picker there would
                // withhold a weight that works. An unavailable option is shown and disabled, so the
                // reader can see that it exists and is not offered here.
                ForEach(ArchivalWeight.allCases) { w in
                    Text(w.title).tag(w.rawValue).disabled(!supports(w))
                }
            }
        } label: {
            chipLabel(systemImage: "doc.on.doc",
                      caption: String(localized: "archival.filter.weight", defaultValue: "Count by"),
                      value: weight.title)
        }
        .buttonStyle(.bordered)
        .controlSize(.small)

        if unitLens == .namedCollections {
            Button {
                hidesUmbrella.toggle()
            } label: {
                chipLabel(systemImage: hidesUmbrella ? "eye.slash" : "eye",
                          // #838(4): "Central Files", not "Central Files umbrella" — the chip's
                          // VALUE already reads Hidden/Shown, so "umbrella" named an internal
                          // concept (the aggregate record) rather than anything on screen.
                          caption: String(localized: "archival.filter.umbrella",
                                          defaultValue: "Central Files"),
                          value: hidesUmbrella
                              ? String(localized: "archival.filter.umbrella.hidden", defaultValue: "Hidden")
                              : String(localized: "archival.filter.umbrella.shown", defaultValue: "Shown"),
                          showsChevron: false)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .accessibilityLabel(String(localized: "archival.filter.umbrella.a11y",
                                       defaultValue: "Central Files umbrella record"))
            .accessibilityValue(hidesUmbrella
                                ? String(localized: "archival.filter.umbrella.hidden", defaultValue: "Hidden")
                                : String(localized: "archival.filter.umbrella.shown", defaultValue: "Shown"))
        }
    }

    /// The Wave-B chip label: icon, caption, value, chevron.
    private func chipLabel(systemImage: String, caption: String, value: String,
                           showsChevron: Bool = true) -> some View {
        HStack(spacing: 4) {
            Image(systemName: systemImage).font(.caption2)
            Text(caption).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.caption.weight(.medium))
            if showsChevron {
                Image(systemName: "chevron.down").font(.caption2).foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - The denominator line (#826/R-5)

    /// What the drawn rows account for, against the band's own source-note total.
    ///
    /// The shipped artifact has carried `volumeNoteCounts` since #763 — described in its own
    /// generator notes as "the per-volume source-note totals every share needs as a denominator"
    /// — and nothing read it. Without it the mode opens on 1948–1960 drawing twelve bars that
    /// account for **9.4%** of the band's sourced documents, with nothing on screen saying so.
    /// The era asymmetry the caveat block describes in prose is, stated this way, the finding.
    ///
    /// The share is withheld rather than approximated under the volumes weight: the numerator
    /// would be volumes and the denominator notes.
    @ViewBuilder
    private func denominatorLine(_ ranking: ArchivalRanking,
                                 data: ArchivalCollectionsData) -> some View {
        if let notes = data.noteCount(band: band) {
            VStack(alignment: .leading, spacing: 2) {
                Text(denominatorSentence(ranking, notes: notes))
                    .font(.footnote.weight(.medium))
                if let pointer = denominatorPointer(data: data) {
                    Text(pointer).font(.footnote)
                }
            }
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// "N source notes in this era. The M rows below account for X% of them."
    private func denominatorSentence(_ ranking: ArchivalRanking, notes: Int) -> String {
        // The population's name, not just the era: once a scope is on, "22,737 source notes in
        // 1961–1968" would be read as the series' 1961–1968 when it is the scope's.
        let population = scopeLabel.map {
            String(format: String(localized: "archival.denominator.scoped %@ %@",
                                  defaultValue: "%1$@, %2$@"), $0, band.title)
        } ?? band.title
        // Both counts through `CountCopy` (#1374): the note total printed ungrouped in every band
        // ("59973 source notes in 1948–1960."), and one row read "The 1 rows below account for".
        guard let share = ranking.shownShare(weight: weight) else {
            return String(format: String(
                localized: "archival.denominator.notes %@ %@",
                defaultValue: "%1$@ in %2$@."), ArchivalCounts.sourceNotes(notes), population)
        }
        let rows = CountCopy.phrase(
            ranking.rows.count,
            one: String(localized: "archival.denominator.rows.one",
                        defaultValue: "The %@ row below accounts for"),
            many: String(localized: "archival.denominator.rows.many",
                         defaultValue: "The %@ rows below account for"))
        return String(format: String(
            localized: "archival.denominator.share %@ %@ %@ %@",
            defaultValue: "%1$@ in %2$@. %3$@ %4$@ of them."),
            ArchivalCounts.sourceNotes(notes), population, rows, Self.shareText(share))
    }

    /// A share, never rounded to a number that reads as nothing.
    ///
    /// `fractionLength` has a *minimum* of zero, so a plain percent style renders the class
    /// lens's 1977–1992 share — 3 documents in 12,697 notes — as "0%", which states that the
    /// rows below account for none of the era while three bars sit under it. Anything below a
    /// percent says so in words instead. Browse ▸ Archives' volume lists give a small share in the same words (row L175).
    nonisolated static func shareText(_ share: Double) -> String {
        guard share >= 0.01 else {
            return String(localized: "archival.denominator.underOnePercent",
                          defaultValue: "under 1%")
        }
        return share.formatted(.percent.precision(.fractionLength(share < 0.1 ? 1 : 0)))
    }

    /// The one comparison the collection/class overlap does not spoil: whether the *other* lens
    /// reaches materially more of this band, which in the early eras it does by an order of
    /// magnitude and is the whole reason the unit switch exists.
    private func denominatorPointer(data: ArchivalCollectionsData) -> String? {
        let other: ArchivalUnitLens = unitLens == .namedCollections ? .centralFileClasses
                                                                    : .namedCollections
        let mine = data.reach(band: band, lens: unitLens)
        let theirs = data.reach(band: band, lens: other)
        guard theirs > mine * 2 else { return nil }
        switch other {
        case .centralFileClasses:
            return String(localized: "archival.denominator.tryClasses",
                          defaultValue: "Most of this era’s sourcing names a central-file number rather than a named collection — switch the unit to File numbers to rank those.")
        case .namedCollections:
            return String(localized: "archival.denominator.tryCollections",
                          defaultValue: "Most of this era’s sourcing names a collection rather than a central-file number — switch the unit to Collections to rank those.")
        }
    }

    /// Says the bars can be opened, and where the same rows are reachable without the chart.
    /// "Select" reads on every platform, and the glyph is the platform's own (#1380).
    ///
    /// Two precedents in this app pair a chart tap with a hint (`AnalyticsView`'s by-subseries
    /// and by-volume charts); an unannounced tap target is a feature only the person who wrote
    /// it knows about. It also names the full list, which `showAllUnitsButton(_:data:)` opens under
    /// any chart with a bar (row L169, the owner's answer 738: it pointed at a "list below" that this
    /// mode has never drawn). The list is the route that works for VoiceOver: a
    /// `chartOverlay` tap is not an accessibility element, so the rows-as-rows table is the
    /// accessible way to the same destinations — the same division Person Analytics draws
    /// between its chart and its table.
    @ViewBuilder
    private func drillInHint(_ ranking: ArchivalRanking) -> some View {
        if !ranking.rows.isEmpty {
            Label(unitLens == .namedCollections
                  ? String(localized: "archival.ranking.drillIn.collections",
                           defaultValue: "Select a bar, or a row in the full list, to open that collection’s record.")
                  : String(localized: "archival.ranking.drillIn.classes",
                           defaultValue: "Select a bar, or a row in the full list, to see that file number’s documents."),
                  systemImage: FRUSTheme.selectGlyph)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Every unit (#825c)

    /// The way out of the row cap, and into the rows as a list.
    ///
    /// The chart draws twelve bars and the caption has always counted the units reached in the
    /// hundreds, but until now those rows existed nowhere the reader could get at them: the
    /// table inspector and the CSV both carried the capped twelve, so the full list was
    /// unobtainable in the app *and* out of it. Shown wherever the chart has a bar since row L169
    /// (the owner's answer 738): withheld when nothing was capped, it left VoiceOver no way to open a
    /// row under a chart of twelve bars or fewer.
    @ViewBuilder
    private func showAllUnitsButton(_ ranking: ArchivalRanking, data: ArchivalCollectionsData)
        -> some View
    {
        if !ranking.rows.isEmpty {
            Button {
                allUnits = ArchivalAllUnitsPresentation(
                    data: data, band: band, lens: unitLens, weight: weight,
                    hidingUmbrella: hidesUmbrella, scopeLabel: scopeLabel)
            } label: {
                // Grouped (#1374 review, round 1): it read "Show all 3665 units" under a caption
                // reading "draw on 3,665 classes". Singular for a scope of one volume that names a
                // single unit.
                Label(CountCopy.phrase(ranking.unitsReached,
                                       one: String(localized: "archival.allUnits.button.one",
                                                   defaultValue: "Show the %@ unit in this era"),
                                       many: String(localized: "archival.allUnits.button.many",
                                                    defaultValue: "Show all %@ units in this era")),
                      systemImage: "tablecells")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
    }

    // MARK: - Opening a row (#825a)

    /// Where a ranking row goes when it is opened.
    ///
    /// The two lenses rank different kinds of thing and so have different destinations, which is
    /// the whole reason this is one function rather than a tap handler per surface:
    ///
    /// - A **collection** is a body of records, so it opens its authority record — the one screen
    ///   holding the NARA catalog link, the aliases, the citing volumes and Divided at NARA. A row
    ///   whose id the authority does not carry simply does not open (see
    ///   ``ArchivalCollectionsData/record(forId:)``); it has no record to show, and inventing a
    ///   destination would be worse than the dead end this issue is closing.
    /// - A **class** is a subject heading inside a filing system, not a body of records. There is
    ///   nothing to open, so it routes to the class-keyed Archival Neighbors — the documents
    ///   themselves.
    private func open(_ row: ArchivalRankingRow, data: ArchivalCollectionsData) {
        switch unitLens {
        case .namedCollections:
            guard appState != nil, let record = data.record(forId: row.id) else { return }
            collectionDetail = record
        case .centralFileClasses:
            openClassNeighbors(row.id)
        }
    }

    /// Whether a row has somewhere to go, so a list can withhold the affordance rather than
    /// offering a control that does nothing.
    private func canOpen(_ row: ArchivalRankingRow, data: ArchivalCollectionsData) -> Bool {
        unitLens == .centralFileClasses
            || (appState != nil && data.record(forId: row.id) != nil)
    }

    // MARK: - Class families (#826/R-4)

    /// The way back from a folded family to the leaf a pull slip actually names.
    ///
    /// The fold is what makes the class lens rankable — at leaf grain half the subject-numeric
    /// keys carry a single document — but `POL 27 VIET S` is what a researcher writes at NARA,
    /// and `POL 27` is not. So every folded row can be opened to its leaves with their own
    /// counts. Rows that fold nothing (every decimal file number, and a family with one leaf
    /// under its own name) are omitted rather than listed as empty disclosures.
    ///
    /// A list below the chart rather than expansion inside it: the ranking is a Swift Charts
    /// `Chart` whose categorical axis is one row per bar, and inserting leaf rows into it would
    /// redraw the bars at a grain the axis does not describe.
    /// The families list's caption, which has to change with the weight because the arithmetic
    /// does: document counts add up to the bar, distinct-volume counts do not.
    private var familiesCaption: String {
        weight == .documents
            ? String(localized: "archival.families.caption.documents",
                     defaultValue: "Related file numbers are ranked together. Open one for the exact designator a pull slip needs; its parts add up to the bar above.")
            : String(localized: "archival.families.caption.volumes",
                     defaultValue: "Related file numbers are ranked together. Open one for the exact designator a pull slip needs. Each line counts the volumes citing that designator, so they overlap and do not add up to the bar: a volume citing two of them counts once for the group.")
    }

    @ViewBuilder
    private func classFamilies(_ ranking: ArchivalRanking) -> some View {
        let families = ranking.rows.filter(\.isFamily)
        if unitLens == .centralFileClasses, !families.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text(String(localized: "archival.families.title",
                            defaultValue: "Inside these families"))
                    .font(.subheadline.weight(.semibold))
                Text(familiesCaption)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(families) { family in
                    DisclosureGroup {
                        VStack(alignment: .leading, spacing: 4) {
                            // Ordered by the weight on screen. The stored order is by documents,
                            // which under Count-by = Volumes draws a visibly non-monotonic
                            // column — measured on POL 27, 5 of 20 adjacent pairs inverted.
                            ForEach(family.leaves.sorted {
                                $0.value(weight: weight) != $1.value(weight: weight)
                                    ? $0.value(weight: weight) > $1.value(weight: weight)
                                    : $0.key < $1.key
                            }) { leaf in
                                HStack(alignment: .firstTextBaseline) {
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(leaf.key)
                                            .font(.caption.monospaced())
                                        // #1254: the country element belongs to the leaf, not to
                                        // the row above it — `POL 27 VIET S` and `POL 27 CYP` are
                                        // two countries' files under one subject — so this is
                                        // where the reading can be given. It is composed in the
                                        // order NARA FILES the records, country then subject,
                                        // which is not the order the citation writes them in.
                                        if let gloss = leaf.gloss {
                                            Text(gloss)
                                                .font(.caption2)
                                                .foregroundStyle(.secondary)
                                                .fixedSize(horizontal: false, vertical: true)
                                        }
                                    }
                                    // #838(6): a leaf is one file, and the row is otherwise a bare
                                    // designator that reads like another grouping. The family
                                    // header above already counts "N in family", so this says what
                                    // the row itself IS rather than repeating the count.
                                    Text(String(localized: "archival.families.leaf",
                                                defaultValue: "single file"))
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                    Spacer(minLength: 12)
                                    // The weight's own unit. Under Documents the leaves sum to
                                    // the bar; under Volumes they do NOT, and must not be added:
                                    // each leaf counts its own distinct volumes while the bar
                                    // counts their union, so a volume citing two designators is
                                    // one bar-volume and two leaf-volumes. The caption says so.
                                    Text(leaf.value(weight: weight), format: .number)
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                }
                                .accessibilityElement(children: .combine)
                            }
                        }
                        .padding(.top, 2)
                    } label: {
                        HStack(alignment: .firstTextBaseline) {
                            Text(family.name).font(.callout)
                            Spacer(minLength: 12)
                            Text(String(format: String(
                                localized: "archival.families.count %lld",
                                defaultValue: "%lld in family"), Int64(family.leaves.count)))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
    }

    // MARK: - The ranking card

    @ViewBuilder
    private func rankingCard(_ ranking: ArchivalRanking, data: ArchivalCollectionsData) -> some View {
        let title = rankingTitle
        let table = rankingInspector(ranking, title: title)
        let provenance = ArchivalAnalyticsExport.ranking(
            band: band, lens: unitLens, weight: weight,
            hiddenUmbrella: ranking.hiddenUmbrellaValue, unitsReached: ranking.unitsReached,
            bandVolumeCount: ranking.bandVolumeCount,
            noteCount: ranking.bandNoteCount, shownValue: ranking.shownValue,
            scopeLabel: scopeLabel, counted: ranking.seriesCount)
        SeriesChartCard(
            title: title,
            caption: rankingCaption(ranking),
            inspector: table,
            // #268: this table's column 1 is the custodian NAME, so the card's default value
            // column silently refused for as long as the card has hosted this chart — adopted
            // in source, nothing delivered at runtime. The count is column 2.
            axValueColumn: 2,
            onInspect: { inspectorData = $0 },
            controls: {
                exportControl(table: table, provenance: provenance) { format in
                    exportBox.deliverFigure(format, provenance: provenance,
                                            chartHeight: CGFloat(ranking.rows.count) * 26 + 60) {
                        rankingChart(ranking)
                    }
                }
            }
        ) {
            if ranking.rows.isEmpty {
                Text(String(localized: "archival.ranking.empty",
                            defaultValue: "No archival units resolved in this era under the current unit and weight."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.vertical, 12)
            } else {
                interactiveRankingChart(ranking, data: data)
                    .frame(height: CGFloat(ranking.rows.count) * 26 + 60)
            }
        }
    }

    /// The ranking chart itself, separated from its card so the figure exporter can render it.
    ///
    /// `AnalyticsFigureCanvas` renders detached from the view hierarchy and inherits no
    /// environment, so everything this reads — the weight's title, the category colours, the row
    /// labels — must already be resolved by the time it is called. All of it is.
    /// The ranking chart with its tap-through, for the screen only.
    ///
    /// Interaction is added here rather than inside ``rankingChart(_:)`` because that body is
    /// also what the figure exporter rasterises, and a hit-test overlay in a PNG is dead weight
    /// — the same split Person Analytics draws between its screen chart and its export.
    private func interactiveRankingChart(_ ranking: ArchivalRanking,
                                         data: ArchivalCollectionsData) -> some View {
        rankingChart(ranking)
            .chartOverlay { proxy in
                GeometryReader { geo in
                    Rectangle()
                        .fill(Color.clear)
                        .contentShape(Rectangle())
                        .onTapGesture { location in
                            guard let anchor = proxy.plotFrame else { return }
                            let plot = geo[anchor]
                            // The Y axis is categorical on `label`, which `disambiguate` has
                            // already made unique within the ranking — so the label round-trips
                            // to exactly one row.
                            guard let label = proxy.value(atY: location.y - plot.origin.y,
                                                          as: String.self),
                                  let row = ranking.rows.first(where: { $0.label == label })
                            else { return }
                            open(row, data: data)
                        }
                }
            }
    }

    @ViewBuilder
    private func rankingChart(_ ranking: ArchivalRanking) -> some View {
        Chart {
            ForEach(ranking.rows) { row in
                BarMark(
                    x: .value(weight.title, row.value),
                    y: .value(String(localized: "archival.ranking.y",
                                     defaultValue: "Archival unit"), row.label)
                )
                .foregroundStyle(by: .value(
                    String(localized: "archival.ranking.legend", defaultValue: "Custodian"),
                    row.category.displayName))
                .annotation(position: .trailing, alignment: .leading) {
                    Text(row.value, format: .number)
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                // #828: the axis keeps the bare key — it is the disambiguation key, and a chart
                // silently merges two bars sharing a label — but VoiceOver reads the gloss, which
                // is the one place a reader cannot glance at the row beneath for it.
                // #1257: VoiceOver hears the alternates count too, since the popover that
                // carries it on screen is not reachable from the chart.
                .accessibilityLabel(Text([row.label, row.gloss,
                                          row.glossAlternates.isEmpty ? nil
                                              : ArchivalCounts.andOthers(row.glossAlternates.count)]
                                            .compactMap { $0 }
                    .joined(separator: ", ")))
                .accessibilityValue(Text(accessibilityValue(for: row)))
            }
        }
        .chartForegroundStyleScale(
            domain: ArchivalRepositoryCategory.ordered.map(\.displayName),
            range: ArchivalRepositoryCategory.ordered.map(\.color))
        .chartYAxis {
            AxisMarks(preset: .extended, position: .leading) { value in
                // The axis's own label holds the name column at the name's width and draws
                // nothing: `CategoryAxisTitles` draws each name beside its bar, where iOS 27.2 and
                // macOS 27.2 drew the axis's half a row up (R5).
                AxisValueLabel(horizontalSpacing: 8) {
                    if let label = value.as(String.self) {
                        Text(label).hidden()
                    }
                }
            }
        }
        .chartBackground { proxy in
            CategoryAxisTitles(chart: proxy, categories: ranking.rows.map(\.label), placement: .atLeadingEdge) { label in
                Text(label)
            }
        }
        .chartXAxisLabel(weight.title)
    }

    /// The ranking card's title, which follows the unit lens — the two lenses rank different
    /// kinds of thing and one title for both would be wrong on one of them.
    private var rankingTitle: String {
        unitLens == .namedCollections
            ? String(localized: "archival.ranking.title.collections",
                     defaultValue: "Top collections by era")
            : String(localized: "archival.ranking.title.classes",
                     defaultValue: "Top central-file classes by era")
    }

    /// The ranking card's caption, grouped and singular at one (#1374) — see
    /// `ArchivalCounts.rankingCaption`, which also says why it branches for the pointers weight.
    private func rankingCaption(_ ranking: ArchivalRanking) -> String {
        ArchivalCounts.rankingCaption(bandTitle: band.title,
                                      bandVolumeCount: ranking.bandVolumeCount,
                                      unitsReached: ranking.unitsReached, lens: unitLens,
                                      measuresPrintedMaterial: weight.measuresPrintedMaterial)
    }

    private func accessibilityValue(for row: ArchivalRankingRow) -> String {
        ArchivalCounts.rankingAccessibilityValue(row.value, weight: weight,
                                                 custodian: row.category.displayName)
    }

    private func rankingInspector(_ ranking: ArchivalRanking, title: String)
        -> ChartInspectorData? {
        guard !ranking.rows.isEmpty else { return nil }
        return ChartInspectorData(
            id: "archival.ranking",
            title: title,
            columns: [
                String(localized: "archival.table.unit", defaultValue: "Archival unit"),
                String(localized: "archival.table.custodian", defaultValue: "Custodian"),
                weight.title,
            ],
            rowCells: ranking.rows.map { [$0.label, $0.category.displayName, "\($0.value)"] })
    }

    /// The per-card export control, in `SeriesChartCard`'s controls slot.
    ///
    /// Per-card rather than one control for the view, because this surface shows several charts
    /// at once and a single control would be ambiguous about which it acts on — the same reason
    /// Person and Cross-Reference Analytics put theirs per section.
    ///
    /// A figure is offered only on the Swift Charts cards. The two `Canvas` modes, Network and Flows, hand up their data
    /// and not a figure.
    @ViewBuilder
    private func exportControl(table: ChartInspectorData?, provenance: AnalyticsProvenance,
                               onFigure: ((AnalyticsFigureFormat) -> Void)? = nil) -> some View {
        HStack {
            Spacer()
            AnalyticsSectionExportControl(
                isEnabled: !(table?.rows.isEmpty ?? true),
                exportCSV: { if let table { exportBox.deliver(table, provenance) } },
                exportFigure: onFigure)
        }
    }

    // MARK: - Collections caveats

    /// Where a *single* collection's timing lives, now that the corpus-wide lifecycle card is gone.
    ///
    /// The card this replaces ranked collections by citing volumes and drew each one's first-to-last
    /// coverage span. Two things made it an accident of derivation order rather than a finding: it
    /// ignored the umbrella chip, so `Central Files` topped it whatever the reader had chosen, and
    /// repository-grain records ranked beside collections. The same question — when did this body of
    /// records enter the published series, and how long did the editors keep returning to it — is
    /// answered per collection, and correctly, by `CollectionDetailView`'s Cited Over Time chart.
    private var perCollectionTimingPointer: some View {
        Label {
            Text(String(localized: "archival.collections.timingPointer",
                        defaultValue: "When one collection entered the published record, and how long the editors kept returning to it, is on that collection’s own record, under Cited Over Time."))
        } icon: {
            Image(systemName: "info.circle")
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
    }

    /// The disclosures that describe **this** view rather than the method.
    ///
    /// #838 moved the standing method statement into the ⓘ popover, and deliberately left these
    /// behind. They are conditional: each appears only when the thing it discloses is true of
    /// the chart on screen right now — what the umbrella filter withheld *in this era*, and
    /// whether an artifact failed to load. A caveat that changes with the controls has to be
    /// where the controls are; a reader who never opens a popover must still be told that the
    /// largest bar is missing.
    private func collectionsConditionalCaveats(data: ArchivalCollectionsData,
                                               ranking: ArchivalRanking) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if let hidden = ranking.hiddenUmbrellaValue {
                // The count in the weight's own words, grouped (#1374: it read "accounts for
                // 12067 documents in the 1948–1960 volumes").
                Text(ArchivalCounts.umbrellaCaveat(weight: weight, hidden: hidden,
                                                   bandTitle: band.title))
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !data.supportsDocumentWeight {
                Text(String(localized: "archival.caveats.noUsageIndex",
                            defaultValue: "Document counts are unavailable in this build — the bundled usage index did not load — so only the volume weight is offered."))
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if unitLens == .centralFileClasses, weight == .unprintedPointers {
                // #834 turned this from "the weight is not offered here" into the disclosure the
                // weight needs. Most central-file citations point at the citing document's OWN
                // file, so the count is roughly three times the number of pointers that lead
                // somewhere else — a reader comparing this lens to the collections lens is
                // otherwise comparing two different things.
                Text(String(localized: "archival.caveats.classPointersSelfCitation",
                            defaultValue: "Most central-file citations name the file the citing document itself came from — about three in five, and closer to three in four before 1946. They are counted here, because the file was still cited, but they are not movement between archives."))
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else if !data.supportsPointerWeight {
                Text(String(localized: "archival.caveats.noExternalIndex",
                            defaultValue: "Unprinted pointers are unavailable in this build — the bundled external-citation index did not load."))
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.top, 4)
    }

    /// The one line that replaces the removed intro and footer blocks.
    private var methodPointer: some View {
        Label(String(localized: "archival.caveats.pointer",
                     defaultValue: "Where these figures come from, what each count measures, and how coverage changes by era — in About These Figures, above."),
              systemImage: "info.circle")
            .font(.footnote)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: - Your Library mode

    @ViewBuilder
    private var yourLibraryMode: some View {
        if let profile = libraryProfile {
            if profile.isEmpty {
                libraryEmptyState
            } else {
                libraryIntro(profile)
                libraryCompositionCard(profile)
                libraryBandsCard(profile)
                libraryCollectionsCard(profile)
                libraryFooter(profile)
                // #838(3): every mode ends with the one line that says where the method is.
                methodPointer
            }
        } else {
            loadingState(String(localized: "archival.library.loading",
                                defaultValue: "Counting your indexed source notes…"))
                .givesWayToIndexFailure(in: appState)
        }
    }

    private func libraryIntro(_ profile: ArchivalLibraryProfile) -> some View {
        Text(AttributedString(markdownBody: CountCopy.phrase(profile.noteCount,
                                                             one: String(localized: "archival.library.intro.one",
                                                                         defaultValue: "The archival profile of **your** library — computed from the %1$@ source note across the 1 indexed volume that carries it, not from the bundled corpus-wide aggregates."),
                                                             many: String(localized: "archival.library.intro.many",
                                                                          defaultValue: "The archival profile of **your** library — computed from the %1$@ source notes across %2$@, not from the bundled corpus-wide aggregates."),
                                                             then: [CountCopy.phrase(profile.volumeCount,
                                                                                     one: String(localized: "archival.library.intro.volumes.one",
                                                                                                 defaultValue: "the %@ indexed volume that carries them"),
                                                                                     many: String(localized: "archival.library.intro.volumes.many",
                                                                                                  defaultValue: "the %@ indexed volumes that carry them"))])))
            .font(.callout)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func libraryCompositionCard(_ profile: ArchivalLibraryProfile) -> some View {
        let provenance = ArchivalAnalyticsExport.library(
            title: String(localized: "archival.library.composition.title",
                          defaultValue: "Where your documents come from"),
            axisLabel: String(localized: "archival.export.axis.composition",
                              defaultValue: "Divided by kind of archival collection"),
            profile: profile, indexedVolumes: indexedVolumes)
        return SeriesChartCard(
            title: String(localized: "archival.library.composition.title",
                          defaultValue: "Where your documents come from"),
            caption: String(localized: "archival.library.composition.caption",
                            defaultValue: "Every source note in your index, divided among the kinds of archival collection they cite."),
            inspector: libraryCompositionTable(profile),
            onInspect: { inspectorData = $0 },
            controls: {
                exportControl(table: libraryCompositionTable(profile), provenance: provenance)
            }
        ) {
            Self.libraryCompositionChart(profile)
        }
    }

    /// The least height of the composition bar's plot area, in points.
    ///
    /// Forty is the plot the card drew at about 700 points wide while its height was fixed, so at
    /// that width and wider the card is the height it was.
    static let libraryCompositionMinimumPlotHeight: CGFloat = 40

    /// The composition chart's height while its legend leaves the plot at least
    /// `libraryCompositionMinimumPlotHeight`.
    static let libraryCompositionRestingHeight: CGFloat = 120

    /// The Your Library composition chart: one stacked bar, a segment per provenance category,
    /// over the legend of all eleven.
    ///
    /// The chart's height was fixed at 120 points, legend included. On an iPhone the legend wraps
    /// to six rows and took all of it, so the bar was a line one or two pixels high (#1543,
    /// landing round 2). The floor is now on the PLOT: the chart rests at 120 points wherever the
    /// legend leaves the plot 40 or more, and grows by what the legend needs wherever it does not —
    /// a narrow window, or a large text size at any width.
    ///
    /// Static and internal so `ArchivalLibraryProfileTests` draws this chart, not a copy of it.
    static func libraryCompositionChart(_ profile: ArchivalLibraryProfile) -> some View {
        Chart {
            ForEach(profile.composition) { item in
                BarMark(
                    x: .value(String(localized: "archival.table.documents",
                                     defaultValue: "Documents"), item.documentCount),
                    y: .value(String(localized: "archival.library.composition.y",
                                     defaultValue: "Your library"), "")
                )
                .foregroundStyle(by: .value(
                    String(localized: "archival.table.provenance", defaultValue: "Provenance"),
                    item.category.displayName))
                .accessibilityLabel(Text(item.category.displayName))
                .accessibilityValue(Text(CountCopy.phrase(item.documentCount,
                                                          one: String(localized: "archival.library.composition.a11y.one",
                                                                      defaultValue: "%1$@ document, %2$@"),
                                                          many: String(localized: "archival.library.composition.a11y.many",
                                                                       defaultValue: "%1$@ documents, %2$@"),
                                                          then: [percentString(item.documentCount, of: profile.noteCount)])))
            }
        }
        .provenanceCategoryColorScale()
        .chartYAxis(.hidden)
        .chartPlotStyle { plot in
            plot.frame(minHeight: libraryCompositionMinimumPlotHeight,
                       idealHeight: libraryCompositionMinimumPlotHeight,
                       maxHeight: .infinity)
        }
        .frame(minHeight: libraryCompositionRestingHeight)
    }

    private func libraryBandsCard(_ profile: ArchivalLibraryProfile) -> some View {
        let provenance = ArchivalAnalyticsExport.library(
            title: String(localized: "archival.library.bands.title",
                          defaultValue: "Citation forms across your volumes"),
            axisLabel: String(localized: "archival.export.axis.bands",
                              defaultValue: "Divided by coverage era and kind of collection"),
            profile: profile, indexedVolumes: indexedVolumes)
        return SeriesChartCard(
            title: String(localized: "archival.library.bands.title",
                          defaultValue: "Citation forms across your volumes"),
            caption: String(localized: "archival.library.bands.caption",
                            defaultValue: "The same composition, split by the era your volumes cover. Read left to right it is the shift from the State Department’s decimal file, through the postwar bureau lot files, to the presidential libraries."),
            inspector: libraryBandsTable(profile),
            axValueColumn: 2,
            onInspect: { inspectorData = $0 },
            controls: {
                exportControl(table: libraryBandsTable(profile), provenance: provenance)
            }
        ) {
            Chart {
                ForEach(profile.bands) { band in
                    ForEach(band.categories) { item in
                        BarMark(
                            // Its OWN key: the filter chip's key now defaults to "Era", and one
                            // key carrying two default values means a translation of either
                            // silently rewrites the other.
                            x: .value(String(localized: "archival.library.bands.axis",
                                             defaultValue: "Coverage era"), band.band.title),
                            y: .value(String(localized: "archival.table.documents",
                                             defaultValue: "Documents"), item.documentCount)
                        )
                        .foregroundStyle(by: .value(
                            String(localized: "archival.table.provenance",
                                   defaultValue: "Provenance"), item.category.displayName))
                        .accessibilityLabel(Text("\(band.band.title), \(item.category.displayName)"))
                        .accessibilityValue(Text(item.documentCount, format: .number))
                    }
                }
            }
            .provenanceCategoryColorScale()
            .chartXAxisLabel(String(localized: "archival.filter.era", defaultValue: "Era"))
            .chartYAxisLabel(String(localized: "archival.table.documents",
                                    defaultValue: "Documents"))
            .frame(height: 260)
        }
    }

    /// The composition card's table, shared by the inspector and the export.
    private func libraryCompositionTable(_ profile: ArchivalLibraryProfile) -> ChartInspectorData {
        ChartInspectorData(
            id: "archival.library.composition",
            title: String(localized: "archival.library.composition.title",
                          defaultValue: "Where your documents come from"),
            columns: [
                String(localized: "archival.table.provenance", defaultValue: "Provenance"),
                String(localized: "archival.table.documents", defaultValue: "Documents"),
                String(localized: "archival.table.share", defaultValue: "Share"),
            ],
            locale: .autoupdatingCurrent
        ) { locale in
            profile.composition.map {
                [$0.category.displayName, "\($0.documentCount)",
                 Self.percentString($0.documentCount, of: profile.noteCount, locale: locale)]
            }
        }
    }

    /// The era-band card's table, shared by the inspector and the export.
    private func libraryBandsTable(_ profile: ArchivalLibraryProfile) -> ChartInspectorData {
        ChartInspectorData(
            id: "archival.library.bands",
            title: String(localized: "archival.library.bands.title",
                          defaultValue: "Citation forms across your volumes"),
            columns: [
                String(localized: "archival.filter.era", defaultValue: "Era"),
                String(localized: "archival.table.provenance", defaultValue: "Provenance"),
                String(localized: "archival.table.documents", defaultValue: "Documents"),
            ],
            rowCells: profile.bands.flatMap { band in
                band.categories.map {
                    [band.band.title, $0.category.displayName, "\($0.documentCount)"]
                }
            })
    }

    /// Your most-cited collections.
    ///
    /// A `SeriesChartCard` like its siblings even though its content is a list rather than a
    /// chart: #765 shipped it as a bare `VStack`, so it was the one card on this surface with
    /// neither a table inspector nor an export — and it is the card whose rows a reader is most
    /// likely to want to take away.
    private func libraryCollectionsCard(_ profile: ArchivalLibraryProfile) -> some View {
        let provenance = ArchivalAnalyticsExport.library(
            title: String(localized: "archival.library.collections.title",
                          defaultValue: "Your most-cited collections"),
            axisLabel: String(localized: "archival.export.axis.collections",
                              defaultValue: "Ranked by documents drawn from the collection"),
            profile: profile, indexedVolumes: indexedVolumes)
        return SeriesChartCard(
            title: String(localized: "archival.library.collections.title",
                          defaultValue: "Your most-cited collections"),
            caption: CountCopy.phrase(profile.centralFileNoteCount,
                                      one: String(localized: "archival.library.collections.caption.v2.one",
                                                  defaultValue: "Matched from your own source notes against the archival authority list in the app. %1$@ note cites the central files, which are filing systems rather than collections. %2$@ Neither group is listed here."),
                                      many: String(localized: "archival.library.collections.caption.v2.many",
                                                   defaultValue: "Matched from your own source notes against the archival authority list in the app. %1$@ notes cite the central files, which are filing systems rather than collections. %2$@ Neither group is listed here."),
                                      then: [CountCopy.phrase(profile.unresolvedCollectionNoteCount,
                                                              one: String(localized: "archival.library.collections.caption.unrecognized.one",
                                                                          defaultValue: "Another %@ names something the list does not recognize."),
                                                              many: String(localized: "archival.library.collections.caption.unrecognized.many",
                                                                           defaultValue: "Another %@ name something the list does not recognize."))]),
            inspector: libraryCollectionsTable(profile),
            onInspect: { inspectorData = $0 },
            controls: {
                exportControl(table: libraryCollectionsTable(profile), provenance: provenance)
            }
        ) {
            if profile.collections.isEmpty {
                Text(String(localized: "archival.library.collections.empty",
                            defaultValue: "None of your volumes’ source notes name a collection the bundled authority recognizes."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(profile.collections) { item in
                        Button {
                            openNeighbors(for: item.record)
                        } label: {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(item.record.name).font(.callout)
                                    if let repository = item.record.repository {
                                        Text(repository).font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer(minLength: 8)
                                Text(CountCopy.phrase(item.documentCount,
                                                      one: String(localized: "archival.library.collections.count.one",
                                                                  defaultValue: "%@ doc"),
                                                      many: String(localized: "archival.library.collections.count.many",
                                                                   defaultValue: "%@ docs")))
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                                Image(systemName: "chevron.right")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint(String(localized: "archival.library.collections.hint",
                                                  defaultValue: "Shows the documents in your index drawn from this collection"))
                        Divider()
                    }
                }
            }
        }
    }

    /// The collections list's table, shared by the inspector and the export.
    private func libraryCollectionsTable(_ profile: ArchivalLibraryProfile) -> ChartInspectorData {
        ChartInspectorData(
            id: "archival.library.collections",
            title: String(localized: "archival.library.collections.title",
                          defaultValue: "Your most-cited collections"),
            columns: [
                String(localized: "archival.table.unit", defaultValue: "Archival unit"),
                String(localized: "archival.table.custodian", defaultValue: "Custodian"),
                String(localized: "archival.table.documents", defaultValue: "Documents"),
            ],
            rowCells: profile.collections.map {
                [$0.record.name,
                 $0.record.repository ?? ArchivalRepositoryCategory.from($0.record).displayName,
                 "\($0.documentCount)"]
            })
    }

    private func libraryFooter(_ profile: ArchivalLibraryProfile) -> some View {
        let indexed = appState?.indexedVolumeIds.count ?? profile.volumeCount
        let total = corpusVolumeCount
        return VStack(alignment: .leading, spacing: 6) {
            Text(String(localized: "archival.caveats.measured", defaultValue: "Measured here"))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(CountCopy.phrase(indexed,
                                  one: String(localized: "archival.library.footer.one",
                                              defaultValue: "Counted from the %1$@ volume you have indexed. %2$@"),
                                  many: String(localized: "archival.library.footer.many",
                                               defaultValue: "Counted from the %1$@ volumes you have indexed. %2$@"),
                                  then: [CountCopy.phrase(max(total - indexed, 0),
                                                          one: String(localized: "archival.library.footer.more.one",
                                                                      defaultValue: "%@ more exists in the series."),
                                                          many: String(localized: "archival.library.footer.more.many",
                                                                       defaultValue: "%@ more exist in the series."))]))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(CountCopy.phrase(profile.centralFileNoteCount,
                                  one: String(localized: "archival.library.footer.detail.one",
                                              defaultValue: "%1$@ note cites the central files, counted in the composition above. %2$@"),
                                  many: String(localized: "archival.library.footer.detail.many",
                                               defaultValue: "%1$@ notes cite the central files, counted in the composition above. %2$@"),
                                  then: [CountCopy.phrase(profile.unresolvedCollectionNoteCount,
                                                          one: String(localized: "archival.library.footer.detail.unrecognized.one",
                                                                      defaultValue: "Another %@ names something the app’s archival authority list does not recognize."),
                                                          many: String(localized: "archival.library.footer.detail.unrecognized.many",
                                                                       defaultValue: "Another %@ name something the app’s archival authority list does not recognize."))]))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 4)
    }

    private var libraryEmptyState: some View {
        ContentUnavailableView(
            String(localized: "archival.library.empty.title", defaultValue: "No Source Notes Yet"),
            systemImage: "archivebox",
            description: Text(String(localized: "archival.library.empty.detail",
                                     defaultValue: "Download and index a volume and this page will show where its documents came from. The Collections mode works without any downloads."))
        )
    }

    // MARK: - Shared chrome

    private func loadingState(_ message: String) -> some View {
        HStack(spacing: 8) {
            ProgressView()
            Text(message).font(.footnote).foregroundStyle(.secondary)
        }
        .padding(.vertical, 24)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// A count's share of a total, to one decimal at most, written for the reader's region or the `locale` given.
    private static func percentString(_ value: Int, of total: Int,
                                      locale: Locale = .autoupdatingCurrent) -> String {
        guard total > 0 else { return "0%" }
        return (Double(value) / Double(total))
            .formatted(.percent.precision(.fractionLength(0...1)).locale(locale))
    }

    // MARK: - Data

    /// Manifest entries by volume id, for the Flows mode's unprinted layer (#784).
    ///
    /// `browsableEntries` rather than the catalogue, so a side-loaded volume is not silently
    /// missing from an era span it belongs to (#777).
    @MainActor
    private var manifestEntriesById: [String: VolumeManifestEntry] {
        guard let store = appState?.manifestStore else { return [:] }
        return Dictionary(store.browsableEntries.map { ($0.volumeId, $0) },
                          uniquingKeysWith: { first, _ in first })
    }

    /// The manifest volumes' coverage spans — the join both modes bucket by.
    ///
    /// Read on the main actor because `ManifestStore` is `@MainActor`; the value is a plain
    /// dictionary, so the derivations that consume it can run anywhere.
    @MainActor
    private func volumeCoverage(limitedTo scope: [String]? = nil) -> [String: ArchivalVolumeCoverage] {
        guard let store = appState?.manifestStore else { return [:] }
        // The map is built by the shared builder (#835), not here: the coverage map IS the volume
        // set, so a second copy of this loop would be a second definition of what a scope means —
        // and the Archival Sourcing card scopes the same corpus by the same rule.
        return ArchivalVolumeCoverage.map(from: store.diffResult?.known ?? store.bundledEntries,
                                          limitedTo: scope.map(Set.init))
    }

    /// Every volume the **series** has, which is what the scope selector offers (#827).
    ///
    /// Deliberately NOT `appState.indexedVolumeIds`, which is what every other analytics surface
    /// scopes over. Those surfaces read the local index and can only describe what is
    /// downloaded; this mode's derivation is the bundled corpus-wide authority and usage index,
    /// and it is honest about all 553 volumes with none of them downloaded. Intersecting with
    /// the library would silently answer a different question for every reader — "the collections
    /// of the 1969–76 subseries" would mean the eleven volumes they happen to hold.
    private var scopableVolumeIds: Set<String> {
        guard let store = appState?.manifestStore else { return [] }
        let entries = store.diffResult?.known ?? store.bundledEntries
        return Set(entries.map(\.volumeId))
    }

    /// The volumes indexed on this device, set against the series as FRUS Explorer last checked it, for the
    /// library's exports (row L118, the owner's answers 237 and 263): their corpus caveat names the device's
    /// count, or says the counts cover the whole series as checked online on the reader's day of the check,
    /// or every volume this version offers when FRUS Explorer has not checked; their Scope sentence names the
    /// volumes FRUS Explorer offers.
    private var indexedVolumes: AnalyticsProvenance.IndexedVolumes {
        appState?.indexedVolumes
            ?? AnalyticsProvenance.IndexedVolumes(indexedVolumeIds: [], catalog: .init(offeredVolumeIds: [], listing: nil))
    }

    /// Volumes in the series, for the library footer's "more exist" clause.
    private var corpusVolumeCount: Int {
        guard let store = appState?.manifestStore else { return 0 }
        return (store.diffResult?.known ?? store.bundledEntries).count
    }

    /// Builds the corpus-wide derivation off the main actor.
    ///
    /// **The result is admitted only if the scope has not moved under it.** `Task.detached` does
    /// not inherit cancellation and `Task.value` is non-throwing, so when `.task(id:)` cancels a
    /// run in flight the work still finishes and this function still resumes after the `await`.
    /// Two runs overlap whenever a scope arrives while the first load is going — the macOS window
    /// mounts unscoped and consumes the hand-off a moment later, which is precisely that shape —
    /// and an unconditional assignment lets the superseded UNSCOPED derivation land last. The
    /// chart would then show corpus-wide figures under the scope's own name and label, with no
    /// visible sign anything was wrong.
    private func loadCollections() async {
        guard collectionsData == nil else { return }
        let requested = scopeSignature
        let coverage = volumeCoverage(limitedTo: scopeVolumeIds)
        // The `.shared` touches happen INSIDE the detached block. They are lazy `static let`
        // globals, so whichever thread reaches one first pays its decode — and these two are
        // 1.8 MB and 0.6 MB of JSON plus the authority's three lookup dictionaries. Read here,
        // on the main actor, that is a visible stall before the spinner even appears; only
        // `coverage` needs to cross the boundary.
        let built = await Task.detached(priority: .userInitiated) {
            ArchivalCollectionsData.make(
                authority: CollectionAuthorityStore.shared?.collections ?? [],
                usage: CollectionUsageIndexStore.shared,
                coverage: coverage)
        }.value
        guard requested == scopeSignature else { return }
        collectionsData = built
    }

    /// Runs the two grouped queries and folds them, once per visit.
    ///
    /// The "loaded" flag is set only once a pipeline actually exists, so a call that arrives
    /// mid-boot leaves the loading state up and the next token change retries.
    private func loadLibraryIfNeeded() async {
        guard mode == .yourLibrary, !hasLoadedLibrary,
              let pipeline = appState?.indexingPipeline else { return }
        hasLoadedLibrary = true
        let coverage = volumeCoverage()
        let authority = CollectionAuthorityStore.shared
        do {
            let groups = try await pipeline.archivalLibraryGroups()
            let collectionGroups = try await pipeline.archivalLibraryCollectionGroups()
            libraryProfile = ArchivalLibraryProfile.make(
                groups: groups, collectionGroups: collectionGroups,
                coverage: coverage, authority: authority)
        } catch {
            #if DEBUG
            print("[ArchivalAnalyticsView] library profile failed — \(error)")
            #endif
            libraryProfile = .empty
        }
    }

    /// Opens Archival Neighbors for a collection, following the same window-where-windows-exist
    /// rule the collection detail uses (#241 S6): a window wherever windows exist — the
    /// neighbour list is a work list and must survive navigation — and a sheet only on iPhone.
    private func openNeighbors(for record: AuthorityCollectionRecord) {
        let request = ArchivalNeighborsRequest(collectionRecord: record)
        #if os(iOS)
        guard opensAuxWindows else {
            neighborsTarget = ArchivalLibraryNeighborsTarget(record: record)
            return
        }
        appState?.openAuxWindow(request, from: sceneID, using: openWindow)
        #else
        // This view is hosted in the Archival Analytics window, so the neighbours window
        // inherits the analytics provenance.
        appState?.bindTool(.archivalNeighbors(request),
                           to: appState?.provenance(of: .analytics))
        openWindow(value: request)
        #endif
    }

    /// Opens Archival Neighbors for a central-file class.
    ///
    /// A class routes to the class-keyed request, never to a collection detail — it is a subject
    /// heading inside a filing system, not a body of records, and there is no record to open.
    private func openClassNeighbors(_ classKey: String) {
        let request = ArchivalNeighborsRequest.decimalClass(classKey)
        #if os(iOS)
        guard opensAuxWindows else {
            classNeighborsTarget = ArchivalClassNeighborsTarget(classKey: classKey)
            return
        }
        appState?.openAuxWindow(request, from: sceneID, using: openWindow)
        #else
        appState?.bindTool(.archivalNeighbors(request),
                           to: appState?.provenance(of: .analytics))
        openWindow(value: request)
        #endif
    }

    #if os(iOS)
    /// The iPhone sheet's loader — the same record-level query the collection detail runs.
    private func loadNeighbors(for record: AuthorityCollectionRecord,
                               scopeVolumeIds: Set<String>?) async -> ArchivalNeighborsResult {
        await .ofSource(in: appState?.indexingPipeline) {
            try await $0.collectionNeighbors(
                lotFileNorm: record.lotFileNorm,
                repository: record.repository,
                recordGroup: record.recordGroup,
                names: [record.name] + record.aliases,
                scopeVolumeIds: scopeVolumeIds)
        }
    }
    #endif
}

#if os(iOS)

// MARK: - ArchivalLibraryNeighborsTarget

/// `.sheet(item:)` target for the Your Library collection rows on iPhone, where there are no
/// extra windows to open the neighbour list into.
private struct ArchivalLibraryNeighborsTarget: Identifiable {
    /// The collection whose neighbours to show.
    let record: AuthorityCollectionRecord
    let id = UUID()
}

// MARK: - ArchivalClassNeighborsTarget

/// The same `.sheet(item:)` fallback for a central-file class, whose neighbours are a
/// `decimal_class` query rather than a collection match.
private struct ArchivalClassNeighborsTarget: Identifiable {
    /// The class key.
    let classKey: String
    let id = UUID()
}

#endif
