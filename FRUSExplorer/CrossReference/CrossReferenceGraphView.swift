// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import TipKit

// MARK: - CompactGraphContent

#if os(iOS)
/// What the compact-width (iPhone) graph sheet shows: the reference list or the
/// canvas. The list is the default — it is the more usable presentation on a
/// small screen — with the canvas one tap away.
enum CompactGraphContent {
    /// The canvas.
    case graph
    /// The reference list.
    case list
}
#endif

// MARK: - CrossReferenceGraphView

/// Cross-reference graph renderer for a single FRUS document.
///
/// ## Layout
/// Uses a three-column directed layout:
///   [Inbound nodes] → [Central document] → [Outbound nodes]
///
/// For graphs with ≤20 cross-references the columns are statically distributed.
/// Larger graphs, and any with nodes two or three hops out, take the force-directed
/// layout (`CrossReferenceGraphViewModel.forceDirectedLayout`, Fruchterman–Reingold
/// since #1764), with animated settling that respects the system Reduce Motion setting.
///
/// Where the canvas has no room for every document, the graph draws them in groups, each opened by a
/// tap or a click, and a line over it says so (row L190).
///
/// ## Node Labels
/// A node's label is its number ("Doc. 42"), its page ("p. 531") or its header cut to 20
/// characters, with its date under it; a group's is its volume, years or dates over its count
/// ("12 docs"). Labels are placed by `GraphNodeLabels` in `labelPriority` order (#1764): the central
/// document's always, every other below or above its node only where it keeps clear of the labels
/// already placed and of every other disc.
///
/// ## Edge Labels
/// When there are 10 or fewer visible edges and an edge carries context text,
/// a truncated snippet (up to 40 characters) is drawn at the edge midpoint.
/// The full context is always available in the node info panel.
///
/// ## Degree Expansion
/// A segmented picker in the filter bar lets users toggle between 1st, 2nd, and 3rd
/// degree neighbourhoods. Extended nodes (degree 2+) appear in grey; extended edges
/// are drawn thinner and lighter than degree-1 edges.
///
/// ## Accessibility
/// The `Canvas` is hidden from VoiceOver. Transparent hit-area buttons overlaid at
/// each node position take taps, clicks and keyboard focus. VoiceOver reads the graph as a list
/// of its documents instead (`graphAccessibilityList`), every one of them, whatever the canvas
/// draws in groups.
///
/// ## Reduce Motion
/// The force-directed settling animation is disabled when the system Reduce Motion
/// setting is active. Nodes appear immediately in their final positions.
///
/// Version history:
///   1.0 — Session 18: initial implementation
///   1.1 — Session 27: Q3 structured-list a11y representation; Q4 Reduce Motion transition fix
///   1.2 — Session 37: context passage shown in node info panel when available
///   1.3 — Session 61: node hit areas converted from Circle+onTapGesture to Button
///          so Tab-key keyboard navigation can reach individual nodes (F-018)
///   1.4 — Interactive re-centering: breadcrumb history bar; macOS "View Document"
///          sets `appState.pendingBrowseDocument` to open in the main window rather
///          than pushing inline; macOS click re-centres instead of navigating
///   1.5 — Session 129: node labels, edge context-snippet labels, degree picker,
///          extended node colours
///   1.7 — Session 130: "Documents from Same Lot File" context menu item; uses
///          CrossReferenceStore.documentsFromSameLotFile() on the new document_sources table
///   1.6 — Session 130:
///          • Filter controls removed; toolbar shows degree picker only
///          • 2nd-degree bug fixed (force-directed layout now used when extended nodes present)
///          • Edge context labels replaced by hover/tap disclosure on edge midpoint hit areas
///          • Node hit areas gain `.contextMenu` with Recenter Graph / Open in Main Window
///          • macOS primary click changed from immediate re-centre to node selection;
///            re-centre moved to context menu and info panel
///          • Info button added (popover explaining the graph)
///          • `GraphFilterMode` removed; `filterMode` state dropped
///   1.8 — Session 161:
///          • Hover and pinned selection separated (macOS): hovering previews the
///            info panel; clicking pins it so its buttons are reachable by mouse
///          • Pan/zoom gestures accumulate across gestures instead of snapping back
///   1.9 — Session 166: the "Documents from Same Lot File" context-menu item is
///          generalized to "Archival Neighbors", backed by
///          `IndexingPipeline.archivalNeighbors(forVolumeId:documentId:)` (lot file,
///          central decimal file, record-group series, or presidential-library
///          collection) and the shared `ArchivalNeighborsSheet`. The lot-file-only
///          `LotFileDocumentsSheet`/`LotFileSheetID` were removed.
///   2.0 — Session 2026-07-04 (Source Explorer Phase 5 S6): the node context-menu
///          "Archival Neighbors…" opens the value-based window on macOS
///          (`openWindow(value: ArchivalNeighborsRequest.document…)`); the sheet and
///          its target state are now iOS-only
///   2.1 — Wave R / R-8: the three icon-only toolbar controls (reference-list toggle, reset
///          viewport, info) name themselves in their `Label`s. This toolbar carries three
///          primary items plus Done, so it is the most overflow-prone in the app, and an
///          overflowed row takes its name from the label closure — not `.controlHelp`.
///   2.2 — The graph help now names the footnote harvest's SCOPE, not only its match failures.
///          The previous wording said an unmatched citation is left off, which reads as "the app
///          tried and missed" and is true only of citations the harvest actually read. It reads
///          exactly two anchors — lot files and presidential-library collections — so a footnote
///          citing the central files by decimal number (`681.8229/8–2950`) yields no node at all,
///          and the reader had no way to tell that case from a document whose editors cited
///          nothing. Measured over the shippable corpus, that is the majority channel well past
///          the point the old wording implied. The per-volume figures this comment used to quote
///          came from a proxy regex over raw `<note>` elements whose own denominator (579,563
///          footnotes) does not reproduce; #834 re-measured through `DocumentFootnoteExtractor`
///          and counts 470,827, finding 28,721 central-file references corpus-wide against 19,800
///          lot and library ones. `ArchivalFlowsView` already disclosed the limit; the graph,
///          built on the same index, did not — so the two surfaces described it differently.
///   2.3 — Session 2026-08-20: #834 ships the central-file channel in the ARTIFACT, so Archival
///          Analytics reads it. This graph does not: its teal nodes come from the
///          `external_citations` TABLE, which gains a class column only with the index-version
///          bump #834's third commit carries. The copy now says which surface reads what, rather
///          than claiming the app cannot read these citations at all.
///   2.4 — Session 2026-08-23: `graph.info.interact.body` → `.v2`. The 2.3 wording outlived its
///          facts: #834's final commit put `.centralFileClass` nodes on this canvas, so the info
///          sheet was denying nodes the reader could see. The body now names all three citation
///          kinds, says a class node carries its number with no subject (the 1950 renumbering —
///          #828's no-wrong-gloss standard), and keeps the unmatched-citation refusal verbatim.
///   2.5 — Session 2026-09-24: #1368 — Done closes through `AuxWindowClose`: at the root of the
///          iPad graph window it brings a main window forward instead of leaving the reader on the
///          Home Screen
///   2.6 — Session 2026-09-26: #1471 — the edge and node hit areas write their macOS `.onHover`
///          (and the edge's `.help`) before `.position(pos)`, so each answers the pointer at its
///          own disc and not over the whole canvas, where the topmost hit area took every hover;
///          the node's double-click stays after `.position(pos)`, where it was (review round 1)
///   2.7 — Session 2026-09-30: #1481 — "Navigating the graph" is two texts, the Mac's
///          (`graph.info.interact.body.v2`) and the touch one (`graph.info.interact.body.ios`),
///          worded by the owner's EditableContent pass (lane WB)
///   2.8 — Session 2026-09-30: #1483 — the node panel's close button has one accessibility name,
///          "Close details", set by `.controlHelp`; a stacked `.accessibilityLabel` had declared
///          `graph.panel.close.a11y` a second time as "Close details panel"
///   2.9 — Session 2026-10-01 (lane GRAPH): #1517 — a drag, pinch or double-tap can start on empty
///          canvas (`GraphEmptyCanvas`), and a click or tap there still clears nothing (the owner's
///          D8); #1518 — a node's context menu comes before `.position(pos)`, so iOS lifts the node
///          and anchors the menu beside it; #1481 — the node menu's open item reads "View Document"
///          on iOS (`openDocumentActionName`), keeping "Open in Main Window" on the Mac
///   2.10 — 2026-10-01 (lane GRAPH review round 1): #1481 — `openDocumentActionName` names the
///          reference list's row item too, which read "Open in Main Window" on iPhone and iPad
///   2.11 — #1799: a page node is labelled by its page ("p. 531"), and the node panel's View
///          Document is disabled where the list's Open is, for a node with no document to open
///   2.12 — #1764: labels are placed by `GraphNodeLabels` in the view model's `labelPriority`
///          order (`drawLabels(_:in:)`), where a graph of more than 40 nodes labelled only the
///          central, cluster and focused nodes and a smaller one drew every label wherever it fell;
///          the VoiceOver list takes the reference list's order
///   2.13 — 2026-11-26 (L26, decision 191): "Navigating the graph" names the Subject-Numeric file
///          beside the decimal one, since from index version 76 its footnote citations are class nodes
///   2.14 — 2026-11-27 (#1990, L42): a Save As menu in the toolbar and under the reference list, which
///          saves every document the graph holds as drawn as a working corpus, after a question that says
///          what the save holds (`workingCorpusSave(_:outcome:)`), or adds them to an Archives Visit
///          through the picker every add flow presents, both halves on, with a line that says what a visit
///          of them lists; each says what it did in the graph's toast
///   2.15 — 2026-12-03 (L94, A5 of the owner's Mac sitting): the banner over documents that cite this one from volumes
///          not on this device is said by its counts (`undownloadedCitingSentence(documentCount:volumeCount:locale:)`),
///          where its one form read "1 documents in 1 volumes"
///   2.16 — L114 (#2081): the timeline's axis line ends where the layout says (`axisEndX`), short of
///          the Undated band however many columns it takes, where it ended 64 pt from the edge
///   2.17 — L135 (#2267): on the Mac the window names the document the graph is centred on, under its title, as that
///          document's own window is titled (`MacDocumentTitle`), *1961-63 v5 · Doc 10*, and a re-centre or Back
///          renames it (`windowSubtitle(centralDocumentId:centralVolumeId:openingEntry:volume:)`). Every document's
///          graph window was *Cross-References* alone, so two read alike in the Window menu
///   2.18 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   2.19 — 2026-12-23 (row L176, the owner's answer 838): a graph that couldn't be read is titled *The Graph Didn’t
///          Load* (`failedTitle`), as the other two are; the ⓘ explains Depth in the control's own words (`depthHelp`),
///          and iPhone's leaves out the advice to resize a window; VoiceOver says the reference list's *hops*
///   2.20 — 2026-12-29 (row L188, #2382): the layout and the depth are in a bar of their own (``GraphControlBar``), as menus
///          where the row can't hold their names, which every iPhone cut
///   2.21 — 2026-12-29 (row L190, #2427, #2384): a graph too large for its canvas is drawn in groups by volume, by the volumes'
///          years or by date (the owner's answer 1014), with a line over it that says so and closes them (``GraphGroupsNote``).
///          An opened group that needs more room is laid out on a larger sheet, shown whole. A touch or a click takes the
///          circle the reader sees, since no node's reach covers another's disc. Volumes go by their names, where a
///          document's card, the strip of documents visited and a document with no heading gave their files'
///   2.22 — 2026-12-30 (row L196, #2423): the Mac's Document ▸ Back does what the strip's ‹ does (`centerHistory`)
///   2.23 — 2026-12-31 (row L217): the button that opens the list says by its color, and to VoiceOver, whether the list is open;
///          and on an iPhone VoiceOver reaches the card of a document chosen, which the list for the canvas had hidden. A button at
///          the end of the strip under a timeline opens *Dates* (`TimelineBrushView`; the owner's answer 1127)
struct CrossReferenceGraphView: View {

    @Environment(AppState.self) private var appState
    /// #338 step 4: the scene this graph renders in (nil in the iPad aux Graph window), so its Archival
    /// Neighbors sheet's open-document action targets a window — or `.anyWindow` when scene-less.
    @Environment(\.sceneID) private var sceneID
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Done's close: the presenting sheet's dismissal, or — at the root of the iPad graph window —
    /// the window's close, which brings a main window forward first (#1368). On macOS, where no
    /// window publishes the close payload, the plain dismissal.
    @AuxWindowClose private var closeWindow
    /// Opens the S6 Archival Neighbors window (`WindowGroup(for: ArchivalNeighborsRequest.self)`)
    /// — macOS, and iPad with Stage Manager as of #241.
    @Environment(\.openWindow) private var openWindow
    #if os(iOS)
    /// Gates the neighbors window on iOS (``AuxWindowGate``): false on every phone (the sheet stays the
    /// presentation); on iPad the value is plist-derived, NOT strictly "Stage Manager on" —
    /// a Full Screen Apps-mode iPad reports true and gives a full-screen window. **The #241
    /// review finding is PROBED, not owed** (W-2d/F-18, 2026-08-27, iPad Pro 13-inch simulator,
    /// iPadOS 26.5): the true report is TRUTHFUL. `openWindow` opened a real second full-screen
    /// scene, reached through the app switcher — the mode governs how windows are ARRANGED, not
    /// whether a scene can open, so no extra fallback is owed here. The measurement is stated
    /// once, in `FRUSExplorerApp`'s scene table; it drove the standalone document scene rather
    /// than this one, but both cross the same environment value and the same `openWindow`. The
    /// sheet stays for every phone: an iPhone's flag is false, and the iPhone Duo's true is overruled.
    @AuxWindowGate private var opensAuxWindows
    #endif

    @State private var vm: CrossReferenceGraphViewModel
    #if os(macOS)
    /// The document the graph opened on (#2267). While the graph is centred there, the window is named by this entry,
    /// whose stored number the document's own window title reads too (`centreSubtitle`).
    private let openingEntry: DocumentBrowserEntry
    #endif
    @State private var showInfoPopover = false
    #if os(iOS)
    /// When set, presents the "Archival Neighbors" discovery sheet for a node's document
    /// (iOS only — macOS opens the S6 Archival Neighbors window instead).
    @State private var archivalNeighborsTarget: ArchivalNeighborsDocKey? = nil
    #endif
    /// The collection record a tapped unit node routes to (#837), or `nil`.
    ///
    /// Outside the iOS gate above: a unit node terminates the walk on BOTH platforms, and
    /// declaring this inside it compiled on iOS and broke the Mac build.
    @State private var unitCollectionRecord: AuthorityCollectionRecord? = nil
    /// Volumes the user queued for download from this graph during the current
    /// presentation; drives the "Download queued" state in the node info panel.
    @State private var requestedDownloadVolumeIds: Set<String> = []
    /// Whether the regular-width layout shows the reference list side panel.
    @State private var showReferenceList = false
    /// Whether VoiceOver is on the card of the document chosen, where the card floats over the graph (L217).
    @AccessibilityFocusState private var cardIsFocused: Bool
    /// The working corpus the reader asked to save from the graph, while the question before the save is
    /// up (#1990).
    @State private var corpusSaveRequest: WorkingCorpusSaveRequest? = nil
    /// The Archives Visit picker over the graph's documents, once their preview is read (#1990).
    @State private var planPickerRequest: PlanPickerRequest? = nil
    /// How many documents the picker on screen adds, for what the add says after it.
    @State private var planPickerDocumentCount = 0
    /// Whether the visit's preview is being read, between the menu item and the picker.
    @State private var isPreparingVisit = false
    /// What a save just did, in the graph's toast, which VoiceOver hears (#1990, as L19's Add to
    /// Collection says it).
    @State private var saveOutcome: String? = nil
    #if os(iOS)
    /// Compact-width content choice. The list is the default on iPhone, where
    /// the canvas is hardest to read and operate; the Graph/List picker in the
    /// filter bar switches between them.
    @State private var compactContentMode: CompactGraphContent = .list
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    #endif

    init(
        entry: DocumentBrowserEntry,
        crossReferenceStore: CrossReferenceStore,
        indexingPipeline: IndexingPipeline? = nil,
        downloadedVolumeIds: Set<String>
    ) {
        _vm = State(initialValue: CrossReferenceGraphViewModel(
            centralDocumentId: entry.documentId,
            centralVolumeId: entry.volumeId,
            crossReferenceStore: crossReferenceStore,
            indexingPipeline: indexingPipeline,
            downloadedVolumeIds: downloadedVolumeIds
        ))
        #if os(macOS)
        openingEntry = entry
        #endif
    }

    /// What the Mac's graph window says under its title (#2267, L135): the document the graph is centred on, named as
    /// that document's own window is (`MacDocumentTitle`), *1961-63 v5 · Doc 10*. So two graphs open at once read apart
    /// in the Window menu, as Source Explorer's windows do (decision 871), and a re-centre or *Back* renames the window
    /// with its graph. Centred where it opened, the window is named by the entry it opened with, whose stored number
    /// wins; centred elsewhere, by the centre's ids, whose number `MacDocumentTitle` reads from the id.
    ///
    /// - Parameters:
    ///   - centralDocumentId: The document the graph is centred on.
    ///   - centralVolumeId: Its volume.
    ///   - openingEntry: The document the graph opened on.
    ///   - volume: The manifest's entry for a volume id, or `nil` when the manifest holds none.
    /// - Returns: The subtitle.
    static func windowSubtitle(centralDocumentId: String, centralVolumeId: String,
                               openingEntry: DocumentBrowserEntry,
                               volume: (String) -> VolumeManifestEntry?) -> String {
        let centre = centralDocumentId == openingEntry.documentId && centralVolumeId == openingEntry.volumeId
            ? openingEntry
            : DocumentBrowserEntry(documentId: centralDocumentId, volumeId: centralVolumeId, header: "")
        return MacDocumentTitle.windowTitle(for: centre, volume: volume(centre.volumeId))
    }

    #if os(macOS)
    /// ``windowSubtitle(centralDocumentId:centralVolumeId:openingEntry:volume:)`` for where the graph is centred now.
    private var centreSubtitle: String {
        Self.windowSubtitle(centralDocumentId: vm.centralDocumentId, centralVolumeId: vm.centralVolumeId,
                            openingEntry: openingEntry,
                            volume: { appState.manifestStore.entry(forVolumeId: $0) })
    }
    #endif

    /// Pushes a cross-reference / page-turn target onto **this sheet's** stack (#750).
    ///
    /// A method rather than an inline closure: `body` shadows `vm` with a `@Bindable` local, and
    /// capturing that shadow in an escaping closure fails to type-check — reported, unhelpfully, as
    /// "extra argument 'onNavigateToDocument' in call".
    #if os(iOS)
    private func pushInGraphStack(_ entry: DocumentBrowserEntry, _ jump: DocumentJump) {
        jump.apply(to: &vm.navigationPath, appending: entry)
    }
    #endif

    var body: some View {
        @Bindable var vm = vm
        NavigationStack(path: $vm.navigationPath) {
            VStack(spacing: 0) {
                if !vm.history.isEmpty { breadcrumbBar }
                if vm.hasUndownloadedSources { undownloadedBanner }
                #if os(iOS)
                GraphControlBar(vm: vm, content: $compactContentMode)
                #else
                GraphControlBar(vm: vm)
                #endif

                if vm.isLoading {
                    Spacer()
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    Spacer()
                } else if let err = vm.error {
                    Spacer()
                    ContentUnavailableView(
                        Self.failedTitle,
                        systemImage: "exclamationmark.triangle",
                        description: Text(err)
                    )
                    Spacer()
                } else if vm.displayNodes.isEmpty {
                    Spacer()
                    ContentUnavailableView(
                        String(localized: "graph.empty.title", defaultValue: "No References"),
                        systemImage: "arrow.triangle.branch",
                        description: Text(String(localized: "graph.empty.detail",
                            defaultValue: "This document has no recorded cross-references."))
                    )
                    Spacer()
                } else {
                    contentArea
                }
            }
            .navigationTitle(
                String(localized: "graph.title", defaultValue: "Cross-References")
            )
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #elseif os(macOS)
            // #2267 (L135): the window names the document the graph is centred on, under its title. On the Mac only
            // its graph window constructs this view; the other three constructions are iOS's, which skip this branch.
            .navigationSubtitle(centreSubtitle)
            #endif
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    #if os(iOS)
                    if horizontalSizeClass != .compact {
                        referenceListToggleButton
                    }
                    #else
                    referenceListToggleButton
                    #endif
                }
                ToolbarItem(placement: .primaryAction) {
                    resetViewportButton
                }
                ToolbarItem(placement: .primaryAction) {
                    saveMenu
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showInfoPopover.toggle()
                    } label: {
                        // R-8: named `Label`, not a bare `Image` — this toolbar carries
                        // three primary items plus Done, so it can collapse into the
                        // iPadOS overflow, which reads its name from this closure.
                        Label(Self.graphInfoName, systemImage: "info.circle")
                    }
                    .controlHelp(
                        Self.graphInfoName,
                        detail: String(localized: "graph.info.help",
                                       defaultValue: "Learn what this graph shows and how to interact with it"),
                        systemImage: "info.circle"
                    )
                    .popover(isPresented: $showInfoPopover, arrowEdge: .top) {
                        InfoPopoverScrolling { graphInfoPopoverContent }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "graph.done", defaultValue: "Done")) {
                        closeWindow()
                    }
                }
            }
            // iOS pushes documents inline. macOS has no in-graph document destination — graph doc
            // opens ROUTE to the provenance host (`.tool(.graph)`), never push onto vm.navigationPath,
            // so a macOS destination here would be dead code with a broken `.constant([])` binding
            // (the same trap D1 removed from Chronology).
            #if os(iOS)
            .navigationDestination(for: DocumentBrowserEntry.self) { entry in
                // Follow cross-references and page-turns inside THIS sheet's stack (#750). The
                // default routing appends to the Browse tab, which is beneath this sheet — the tap
                // read as dead, and the user later found documents on a stack they never navigated.
                DocumentView(entry: entry, onNavigateToDocument: pushInGraphStack)
            }
            #endif
        }
        #if os(macOS)
        .frame(minWidth: 640, minHeight: 520)
        #endif
        .task { await vm.loadGraph(naming: { appState.manifestStore.entry(forVolumeId: $0) }) }
        .onChange(of: vm.graphDegree) {
            vm.degreePickerChanged()
            // Deep neighbourhoods read better as a list — surface it alongside.
            if vm.graphDegree >= 3 {
                revealDetailPanelIfNeeded()
            }
        }
        #if os(iOS)
        .sheet(item: $archivalNeighborsTarget) { target in
            ArchivalNeighborsSheet(appState: appState, docKey: target)
                .environment(appState)
                .environment(\.sceneID, sceneID ?? .anyWindow)
        }
        #endif
        // #837: where a unit node's walk ends — on BOTH platforms, so outside the gate above.
        // `CollectionDetailView` declares a NON-optional `@Environment(AppState.self)`, which
        // resolves on DECLARATION rather than on use, so the environment is re-injected here
        // rather than assumed — the #950 shape.
        .sheet(item: $unitCollectionRecord) { record in
            CollectionDetailSheet(record: record)
                .environment(appState)
                .environment(\.sceneID, sceneID ?? .anyWindow)
        }
        // #1990: the graph's two saves. The question before a corpus is saved, and the picker a
        // visit's add goes through, each saying what it did after in the graph's toast.
        .workingCorpusSave($corpusSaveRequest, outcome: $saveOutcome)
        .sheet(item: $planPickerRequest) { request in
            PlanPickerSheet(request: request) { plan in
                saveOutcome = CrossReferenceGraphCapture.visitOutcome(documentCount: planPickerDocumentCount,
                                                                      planName: plan.displayName)
            }
            .environment(appState)
        }
        .transientToast($saveOutcome)
        #if os(macOS)
        // Row L196: Document ▸ Back does what the strip's ‹ does, returning to the document that was at the center before.
        .focusedSceneValue(\.windowHistory, centerHistory as WindowHistoryCommands?)
        #endif
    }

    #if os(macOS)
    /// The Document menu's Back over a graph (row L196, #2423): what the ‹ of ``breadcrumbBar`` does. A graph keeps no way forward.
    private var centerHistory: WindowHistoryCommands {
        WindowHistoryCommands(of: ObjectIdentifier(vm), canGoBack: !vm.history.isEmpty, goBack: { vm.navigateBack() })
    }
    #endif

    // MARK: - Saving the graph (#1990)

    /// The graph's two saves, for the toolbar's Save As menu and the reference list's.
    private var saveActions: GraphSaveActions {
        GraphSaveActions(isEnabled: !vm.isLoading && !vm.baseDisplayNodes.isEmpty && !isPreparingVisit,
                         saveAsWorkingCorpus: saveAsWorkingCorpus,
                         addToArchivesVisit: addToArchivesVisit)
    }

    /// The toolbar's Save As menu (#1990): the graph's documents as a working corpus, or as the seeds of
    /// an Archives Visit. A named `Label`, as every item of this toolbar is (R-8): the toolbar holds up to four
    /// items and Done, and an item that overflows takes its name from its label.
    private var saveMenu: some View {
        Menu {
            GraphSaveMenuItems(actions: saveActions)
        } label: {
            Label(Self.saveAsName, systemImage: "square.and.arrow.down")
        }
        .disabled(!saveActions.isEnabled)
        .controlHelp(
            Self.saveAsName,
            detail: String(localized: "graph.save.menu.help",
                           defaultValue: "Save the graph’s documents as a working corpus, or add them to an Archives Visit"),
            systemImage: "square.and.arrow.down"
        )
    }

    /// What the graph's saves take now, or `nil` with the toast saying why when it holds no document,
    /// which only a brushed range can leave. Read when an item is chosen, not as the menu draws: the
    /// canvas redraws the view at each frame of a settling layout, and the menu's state reads none of it.
    private func savableCapture() -> CrossReferenceGraphCapture? {
        guard let capture = vm.saveCapture() else { return nil }
        guard capture.documentCount > 0 else {
            saveOutcome = CrossReferenceGraphCapture.nothingToSave
            return nil
        }
        return capture
    }

    /// Asks to save every document the graph holds as drawn as a working corpus (decision 180): the
    /// question says what the save holds, and the graph's toast what it did.
    private func saveAsWorkingCorpus() {
        guard let capture = savableCapture() else { return }
        let corpus = capture.workingCorpus(documentLabel: vm.saveDocumentLabel,
                                           stamp: WorkingCorpusCapture.stamp(for: Date()))
        corpusSaveRequest = WorkingCorpusSaveRequest(capture: corpus,
                                                     notes: capture.pagesNote().map { [$0] } ?? [])
    }

    /// Opens the Archives Visit picker over every document the graph holds as drawn, as its seeds with both
    /// halves on (decision 181), once the line that says what a visit of them lists is read.
    ///
    /// The picker's write is `ArchiveVisitPlan.addSeeds`, the one every add flow shares, which upserts each
    /// document under its derived id in one pass over the plan's seeds, so a graph's few hundred are one
    /// write; a collection's record adds up to 17,613 through it.
    private func addToArchivesVisit() {
        guard let capture = savableCapture() else { return }
        let label = vm.saveDocumentLabel
        isPreparingVisit = true
        Task {
            let preview = await visitPreview(of: capture)
            isPreparingVisit = false
            planPickerDocumentCount = capture.documentCount
            planPickerRequest = PlanPickerRequest(
                documents: capture.seeds, includeSource: true, includeExternalRefs: true,
                basis: capture.visitBasis(documentLabel: label, preview: preview),
                suggestedName: CrossReferenceGraphCapture.visitName(documentLabel: label))
        }
    }

    /// What a visit of the capture's documents lists on this device: the packet the plan editor would
    /// derive from them, both halves on, read through the same data source and bundled indexes
    /// (`ArchiveVisitEditorView`'s). `nil` when the device has no index to read it from, or it can't be read (L210).
    private func visitPreview(of capture: CrossReferenceGraphCapture) async -> CrossReferenceGraphVisitPreview? {
        guard let pipeline = appState.indexingPipeline else { return nil }
        let manifest = appState.manifestStore.catalogueEntries
        let dataSource = TripPacketDataSource(
            pipeline: pipeline,
            manifestMap: Dictionary(manifest.map { ($0.volumeId, $0) }, uniquingKeysWith: { first, _ in first }))
        let model = await TripPacketBuilder.build(
            sourceDocuments: capture.seeds, referenceDocuments: capture.seeds, researchQuestion: nil,
            dataSource: dataSource, indexes: .bundled)
        guard dataSource.reads.failure == nil else { return nil }
        return CrossReferenceGraphVisitPreview(model: model, capture: capture,
                                               indexedVolumeIds: appState.indexedVolumeIds)
    }

    // MARK: - Content Area

    /// Chooses between canvas, list, or side-by-side presentation based on
    /// platform width and user toggles. On compact widths (iPhone) the list and
    /// canvas are alternatives; on regular widths the list is a trailing panel.
    @ViewBuilder
    private var contentArea: some View {
        #if os(iOS)
        if horizontalSizeClass == .compact {
            if compactContentMode == .list {
                ReferenceListPanel(vm: vm, openDocument: openDocument, saveActions: saveActions)
            } else {
                graphWithLegend
            }
        } else {
            regularContentArea
        }
        #else
        regularContentArea
        #endif
    }

    /// `true` when node/edge details belong in the reference side panel instead
    /// of a floating card over the canvas (Session 162: regular widths fold
    /// details into the panel; compact iPhone keeps the floating card because
    /// there is no side panel real estate).
    private var usesSidePanelForDetails: Bool {
        #if os(iOS)
        return horizontalSizeClass != .compact
        #else
        return true
        #endif
    }

    /// Pins are most useful when their details are visible — called after any
    /// pinning interaction to reveal the side panel on regular widths.
    private func revealDetailPanelIfNeeded() {
        guard usesSidePanelForDetails, !showReferenceList else { return }
        withAnimation { showReferenceList = true }
    }

    /// Canvas with the time brush and legend strip docked beneath it (outside
    /// the canvas, so they can never obscure nodes), and over it, on a narrow screen,
    /// the line that says the graph is in groups.
    ///
    /// The whole of it is measured, and the canvas told how much room it would have without that line and
    /// with a key of one row: whether the graph is in groups can't depend on the line that says so.
    private var graphWithLegend: some View {
        GeometryReader { area in
            VStack(spacing: 0) {
                if vm.groupsNote != nil, hasGroupsNoteOverGraph {
                    GraphGroupsNote(vm: vm, isStacked: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal)
                        .padding(.bottom, 6)
                }
                let isTimeline = vm.layoutMode == .timeline && vm.timelineEligible
                graphContentArea(room: CGSize(width: area.size.width,
                                              height: max(area.size.height - min(legendRowHeight, 40) - (isTimeline ? 30 : 0), 0)))
                if isTimeline {
                    TimelineBrushView(vm: vm)
                }
                CrossReferenceGraphKey(hasFartherDocuments: vm.displayNodes.contains(where: CrossReferenceGraphViewModel.isFarther),
                                       hasCollections: vm.displayNodes.contains(where: \.isUnit),
                                       hasCentralFiles: vm.displayNodes.contains { $0.centralFileClassKey != nil })
            }
        }
    }

    /// The height of the key while it's of one row, at the reader's text size.
    @ScaledMetric(relativeTo: .caption2) private var legendRowHeight: CGFloat = 22

    /// Whether the line that says the graph is in groups stands over the graph: on a narrow screen, and at the largest text
    /// sizes, where the bar has no room for it (``GraphControlBar``).
    private var hasGroupsNoteOverGraph: Bool {
        #if os(iOS)
        horizontalSizeClass == .compact || dynamicTypeSize.isAccessibilitySize
        #else
        false
        #endif
    }

    /// Canvas with the optional reference-list side panel (regular widths).
    private var regularContentArea: some View {
        HStack(spacing: 0) {
            graphWithLegend
            if showReferenceList {
                Divider()
                ReferenceListPanel(vm: vm, openDocument: openDocument, saveActions: saveActions)
                    .frame(width: 320)
            }
        }
    }

    /// Opens a document using the platform's navigation convention and clears
    /// any pinned selection. macOS routes to this graph window's provenance host
    /// (`AppState.openDocument`); iOS pushes inline.
    private func openDocument(_ entry: DocumentBrowserEntry) {
        #if os(macOS)
        appState.openDocument(entry, from: .tool(.graph), using: openWindow)
        #else
        vm.navigationPath.append(entry)
        #endif
        vm.selectedNodeKey = nil
    }

    // MARK: - Graph Content

    /// - Parameter room: The canvas as it would be without the line that says the graph is in groups, and with a key of one row.
    @ViewBuilder
    private func graphContentArea(room: CGSize) -> some View {
        ZStack(alignment: .topLeading) {
            GeometryReader { geo in
                // The layout's own size, which an opened group can make larger than the canvas; its middle is the canvas's.
                let sheet = vm.layoutSize == .zero ? geo.size : vm.layoutSize
                ZStack(alignment: .topLeading) {
                    edgeHitAreas    // invisible hit areas at each edge midpoint
                    nodeHitAreas
                }
                .frame(width: sheet.width, height: sheet.height)
                .frame(width: geo.size.width, height: geo.size.height)
                .scaleEffect(vm.scale, anchor: .center)
                .offset(vm.panOffset)
                // The empty canvas takes hits, so a drag, pinch or double-tap can start there as
                // well as on a node (#1517); a click or tap on it clears nothing (the owner's D8).
                .background { GraphEmptyCanvas() }
                .gesture(magnificationGesture)
                .gesture(panGesture)
                .gesture(resetViewportGesture)
                .onChange(of: geo.size, initial: true) { _, size in
                    vm.onCanvasSizeChanged(size, room: room, reduceMotion: reduceMotion)
                }
                // Under the hit areas, and as large as the canvas whatever the sheet's size.
                .background { graphCanvas(of: sheet) }
                #if os(macOS)
                .background {
                    // Scroll-wheel / trackpad-scroll zoom (spec Section 11:
                    // "Pinch or scroll wheel"). Event-monitor based, so it never
                    // intercepts clicks, drags, or hover.
                    ScrollWheelZoomCatcher { factor in
                        vm.zoom(by: factor)
                    }
                    .allowsHitTesting(false)
                }
                #endif
            }
            // R6a (F5): the zoomed canvas stays inside its frame, drawing and taps alike.
            .graphViewportClip()
            // Q3: VoiceOver alternative — structured inbound/outbound reference list. On the canvas alone, since it takes the place
            // of all it wraps: around the stack it hid the card below too, and VoiceOver couldn't reach *View Document* (L217).
            .accessibilityRepresentation { graphAccessibilityList }

            // Compact widths only: details float over the canvas at the
            // bottom-trailing corner (the least node-dense region). On regular
            // widths details live in the reference side panel instead, which
            // auto-opens on click (Session 162) — nothing floats over the graph.
            if !usesSidePanelForDetails {
                infoPanel
                    .accessibilityElement(children: .contain)
                    .accessibilityAction(.escape, closeCard)
                    .padding()
                    .frame(maxWidth: .infinity, maxHeight: .infinity,
                           alignment: .bottomTrailing)
                    .animation(
                        reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.8),
                        value: vm.resolvedNodeKey
                    )
                    .animation(
                        reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.8),
                        value: vm.resolvedEdgeKey
                    )
            }
        }
        #if os(macOS)
        // Escape clears any pinned node/edge selection (and dismisses the panel).
        .onExitCommand {
            vm.selectedNodeKey = nil
            vm.selectedEdgeKey = nil
        }
        #endif
    }

    // MARK: - Accessibility List Representation (Q3)

    @ViewBuilder
    private var graphAccessibilityList: some View {
        // Reads the graph as built, so VoiceOver always lists every document, even
        // while the canvas draws some of them in groups; in the reference list's
        // order (#1764), so VoiceOver reads the rows the eye sees.
        let inbound = vm.listedNodes.filter(CrossReferenceGraphViewModel.isInbound)
        let outbound = vm.listedNodes.filter(CrossReferenceGraphViewModel.isOutbound)
        let extended = vm.listedNodes.filter(CrossReferenceGraphViewModel.isFarther)

        VStack(alignment: .leading, spacing: 0) {
            if !inbound.isEmpty {
                Text(String(localized: "graph.a11y.section.inbound",
                            defaultValue: "Inbound References"))
                    .accessibilityAddTraits(.isHeader)
                ForEach(inbound) { node in
                    Button {
                        #if os(macOS)
                        vm.navigateToNode(node.id)
                        #else
                        vm.tapNode(node.id, reduceMotion: reduceMotion)
                        #endif
                    } label: {
                        Text(node.accessibilityLabel)
                    }
                }
            }
            if !outbound.isEmpty {
                Text(String(localized: "graph.a11y.section.outbound",
                            defaultValue: "Outbound References"))
                    .accessibilityAddTraits(.isHeader)
                ForEach(outbound) { node in
                    Button {
                        #if os(macOS)
                        vm.navigateToNode(node.id)
                        #else
                        vm.tapNode(node.id, reduceMotion: reduceMotion)
                        #endif
                    } label: {
                        Text(node.accessibilityLabel)
                    }
                }
            }
            if !extended.isEmpty {
                Text(String(localized: "graph.a11y.section.extended",
                            defaultValue: "Further hops"))
                    .accessibilityAddTraits(.isHeader)
                ForEach(extended) { node in
                    Button {
                        #if os(macOS)
                        vm.navigateToNode(node.id)
                        #else
                        vm.tapNode(node.id, reduceMotion: reduceMotion)
                        #endif
                    } label: {
                        Text(node.accessibilityLabel)
                    }
                }
            }
        }
    }

    // MARK: - Render Snapshot

    /// Immutable copy of everything the canvas draws, captured during body
    /// evaluation.
    ///
    /// Reads inside a `Canvas` rendering closure are **not** tracked by
    /// Observation — the closure runs at render time, outside body — so a canvas
    /// that reads the view model directly never invalidates when hover or
    /// selection change. That was the "hovering and clicking does nothing" bug
    /// found in live testing (Session 162): every interaction mutated the view
    /// model, but nothing re-rendered until an unrelated change forced it.
    /// Building this snapshot in body registers all the dependencies and hands
    /// the renderer stable value types.
    private struct GraphRenderSnapshot {
        let nodes: [DisplayNode]
        let edges: [DisplayEdge]
        let positions: [String: CGPoint]
        let radii: [String: CGFloat]
        let dateLabels: [String: String]
        let resolvedNodeKey: String?
        let resolvedEdgeKey: String?
        let isTimeline: Bool
        let ticks: [TimelineTick]
        let axisY: CGFloat
        /// Where the axis's line ends: 32 pt past the plot's last date, short of the Undated band
        /// however many columns it takes (#2081).
        let axisEndX: CGFloat
        let hasParkedNodes: Bool
        /// Every node's id in the order its label is offered for placement (#1764):
        /// `CrossReferenceGraphViewModel.labelPriority(focusKeys:)`.
        let labelOrder: [String]
        /// Whether the network layout is still animating, while only the central
        /// document's label is placed (#1434's rule, which #1764 brought here).
        let isSettling: Bool
        /// When the user has a node or edge active: that element's key set plus
        /// every adjacent node. Everything outside the set draws dimmed so the
        /// active neighbourhood pops out of a dense graph. `nil` = no focus.
        let focusKeys: Set<String>?
        /// The edges that lead each circle back to the center, while the graph is in groups: every other is drawn fainter (row
        /// L190). `nil` = every edge at its own strength.
        let leadingEdgeIds: Set<String>?

        /// `true` when `key` should draw at full strength.
        func isFocused(_ key: String) -> Bool {
            focusKeys?.contains(key) ?? true
        }
    }

    /// Captures the render snapshot. Every `vm` read here is intentional: it
    /// registers the Observation dependency that keeps the canvas live.
    private func makeRenderSnapshot() -> GraphRenderSnapshot {
        let resolvedNode = vm.resolvedNodeKey
        let resolvedEdge = vm.resolvedEdgeKey

        var focusKeys: Set<String>? = nil
        // A document that stands in a closed group is on no circle to focus.
        if let key = resolvedNode, vm.displayNodes.contains(where: { $0.id == key }) {
            var keys: Set<String> = [key]
            for edge in vm.displayEdges where edge.source == key || edge.target == key {
                keys.insert(edge.source)
                keys.insert(edge.target)
            }
            focusKeys = keys
        } else if let edgeKey = resolvedEdge,
                  let edge = vm.displayEdges.first(where: { $0.id == edgeKey }) {
            focusKeys = [edge.source, edge.target]
        }

        return GraphRenderSnapshot(
            nodes: vm.displayNodes,
            edges: vm.displayEdges,
            positions: vm.nodePositions,
            radii: Dictionary(uniqueKeysWithValues: vm.displayNodes.map {
                ($0.id, vm.nodeRadius(for: $0))
            }),
            dateLabels: vm.nodeDateLabels,
            resolvedNodeKey: resolvedNode,
            resolvedEdgeKey: resolvedEdge,
            isTimeline: vm.layoutMode == .timeline && !vm.timelineTicks.isEmpty,
            ticks: vm.timelineTicks,
            axisY: vm.timelineAxisY,
            axisEndX: vm.timelineAxisEndX,
            hasParkedNodes: vm.timelineHasParkedNodes,
            labelOrder: vm.labelPriority(focusKeys: focusKeys),
            isSettling: vm.isAnimatingLayout,
            focusKeys: focusKeys,
            leadingEdgeIds: vm.leadingEdgeIds
        )
    }

    // MARK: - Canvas

    /// The graph as it's drawn, on a sheet of a size.
    private func graphCanvas(of sheet: CGSize) -> some View {
        let snapshot = makeRenderSnapshot()
        return GraphSheetCanvas(scale: vm.scale, offset: vm.panOffset, sheet: sheet) { context, size in
            // Date axis first so nodes and labels draw above it (timeline mode only).
            if snapshot.isTimeline {
                drawTimelineAxis(snapshot, in: &context, size: size)
            }
            // Draw edges first (below nodes). Context snippets are no longer drawn inline;
            // they appear in the info panel when the user hovers over or taps an edge midpoint.
            for edge in snapshot.edges {
                guard let from = snapshot.positions[edge.source],
                      let to   = snapshot.positions[edge.target] else { continue }
                let isFocused = snapshot.isFocused(edge.source) && snapshot.isFocused(edge.target)
                var edgeContext = context
                if !isFocused { edgeContext.opacity = 0.15 }
                drawEdge(&edgeContext, from: from, to: to,
                         referenceType: edge.referenceType,
                         degree: edge.degree,
                         isSelected: snapshot.resolvedEdgeKey == edge.id,
                         isFaint: snapshot.leadingEdgeIds.map { !$0.contains(edge.id) } ?? false,
                         referenceCount: edge.referenceCount,
                         targetRadius: snapshot.radii[edge.target] ?? 18)
            }
            // Draw nodes on top
            for node in snapshot.nodes {
                guard let pos = snapshot.positions[node.id] else { continue }
                let isFocused = snapshot.isFocused(node.id)
                var nodeContext = context
                if !isFocused { nodeContext.opacity = 0.3 }
                drawNode(&nodeContext, node: node, at: pos,
                         isSelected: snapshot.resolvedNodeKey == node.id,
                         radius: snapshot.radii[node.id] ?? 18)
            }
            // Labels last, above every disc and edge (#1764).
            drawLabels(snapshot, in: &context, size: size)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    // MARK: - Hit Areas (accessibility elements + interaction)

    /// Invisible hit areas positioned at the midpoint of each edge that carries context.
    /// Hover (macOS) or tap (iOS) discloses the context text in the info panel.
    @ViewBuilder
    private var edgeHitAreas: some View {
        ForEach(vm.displayEdges.filter { $0.context != nil }) { edge in
            if let from = vm.nodePositions[edge.source],
               let to   = vm.nodePositions[edge.target] {
                let mid = CGPoint(x: (from.x + to.x) / 2,
                                  y: (from.y + to.y) / 2)
                edgeHitArea(edge: edge, at: mid)
            }
        }
    }

    @ViewBuilder
    private func edgeHitArea(edge: DisplayEdge, at pos: CGPoint) -> some View {
        Button {
            // Tap/click toggles edge context panel; clears any node selection and
            // any stale hover (pinned state wins in resolution).
            let key = edge.id
            vm.hoveredEdgeKey = nil
            vm.hoveredNodeKey = nil
            if vm.selectedEdgeKey == key {
                vm.selectedEdgeKey = nil
            } else {
                vm.selectedEdgeKey = key
                vm.selectedNodeKey = nil
                revealDetailPanelIfNeeded()
            }
        } label: {
            Circle()
                .fill(Color.clear)
                .frame(width: 28, height: 28)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        #if os(macOS)
        .onHover { hovering in
            // Transient hover preview only — pinned selections are untouched, so
            // a panel the user clicked open survives the pointer moving on.
            if hovering {
                vm.hoveredEdgeKey = edge.id
                vm.hoveredNodeKey = nil
            } else if vm.hoveredEdgeKey == edge.id {
                vm.hoveredEdgeKey = nil
            }
        }
        .help(edge.context ?? "")
        #endif
        // After the pointer modifiers (#1471): `.position` returns a view that fills the canvas,
        // so a hover or help written after it answers the pointer anywhere on the canvas.
        .position(pos)
        .accessibilityLabel(String(
            localized: "graph.edge.a11y",
            defaultValue: "Reference context — select to view"
        ))
    }

    /// Node hit areas — accessibility elements and tap/click interaction targets.
    @ViewBuilder
    private var nodeHitAreas: some View {
        ForEach(vm.displayNodes) { node in
            if let pos = vm.nodePositions[node.id] {
                nodeHitArea(node: node, at: pos)
            }
        }
    }

    /// Accessibility hint matching the node's interaction (expand vs. details). Each says what
    /// happens, not which gesture does it, so it reads on the Mac as well as on iOS (#1380).
    private func nodeHitAreaHint(for node: DisplayNode) -> String {
        if node.isUnit {
            // #837: the walk ends here. Promising "actions" on a node with no document behind
            // it is the fall-through this branch exists to prevent.
            return String(localized: "graph.node.unit.hint",
                          defaultValue: "Opens this collection’s record. There is no document here to open.")
        }
        if node.group != nil { return Self.openGroupName }
        return String(localized: "graph.node.hint",
                      defaultValue: "Shows details; right-click or long-press for actions")
    }

    @ViewBuilder
    private func nodeHitArea(node: DisplayNode, at pos: CGPoint) -> some View {
        let isHint = nodeHitAreaHint(for: node)
        // Using Button (not Circle+onTapGesture) so the hit area participates in the
        // SwiftUI focus system. Tab-key and Full Keyboard Access users can now navigate
        // between nodes without VoiceOver (F-018).
        Button {
            guard !vm.hasJustOpenedAGroup else { return }
            // #837: a unit node terminates the walk. There is no document behind it to select,
            // recentre on, or open — so the tap routes to the collection record and returns
            // before any of the document-node handling below.
            if node.isUnit {
                if let id = node.unitCollectionId,
                   let record = CollectionAuthorityStore.shared?.record(id: id) {
                    unitCollectionRecord = record
                }
                return
            }
            // A group opens, on every platform: there's nothing about it to pin (row L190).
            if node.group != nil {
                vm.openGroup(node.id)
                return
            }
            #if os(macOS)
            // Toggle selection so the details stay visible until dismissed.
            // Hover state is cleared too: pinned wins in resolution, and a stale
            // hover must never resurface after an explicit click (Session 162).
            vm.selectedEdgeKey = nil
            vm.hoveredEdgeKey = nil
            vm.hoveredNodeKey = nil
            vm.selectedNodeKey = (vm.selectedNodeKey == node.id) ? nil : node.id
            if vm.selectedNodeKey != nil {
                revealDetailPanelIfNeeded()
            }
            #else
            vm.tapNode(node.id, reduceMotion: reduceMotion)
            if vm.selectedNodeKey == node.id {
                revealDetailPanelIfNeeded()
            }
            #endif
        } label: {
            // As far as `graphNodeHitAreaDiameter` allows, but never over another node's disc, so that a touch chooses the
            // circle the reader sees (row L190). Where two stood side by side, the later one's reach lay over the earlier.
            let reach = 2 * (vm.nodeTouchRadii[node.id] ?? FRUSTheme.graphNodeHitAreaDiameter / 2)
            Circle()
                .fill(Color.clear)
                .frame(width: reach, height: reach)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        #if os(macOS)
        .onHover { hovering in
            // Transient hover preview. Pinned state (`selectedNodeKey`) is managed
            // exclusively by clicks, so the panel a user pins stays put while the
            // pointer travels to its buttons (the pre-1.5 behaviour cleared the
            // pinned key on un-hover, making those buttons unreachable).
            if hovering {
                vm.hoveredNodeKey = node.id
                vm.hoveredEdgeKey = nil
            } else if vm.hoveredNodeKey == node.id {
                vm.hoveredNodeKey = nil
            }
        }
        #endif
        // Before `.position(pos)`, as the pointer modifier is (#1518): a menu is found by
        // hit-testing, which `.position` does not widen (measured on the Mac, #1471), but iOS lifts
        // the view the menu is written on as its preview and anchors the menu to that view's frame.
        // Written after `.position`, that view was the whole canvas: a long press dimmed the canvas
        // and opened the menu at its top-left corner.
        .contextMenu {
            nodeContextMenuItems(for: node)
        }
        // After the pointer modifier (#1471), as on the edge hit area above. The double-click
        // stays after it, where it was: its place is the shipped one.
        .position(pos)
        #if os(macOS)
        // Double-click re-centres directly (single click pins the info panel;
        // the same action also lives in the context menu and the panel button).
        .simultaneousGesture(TapGesture(count: 2).onEnded {
            if !node.isCentral {
                vm.navigateToNode(node.id)
            }
        })
        #endif
        .accessibilityLabel(node.accessibilityLabel)
        .accessibilityHint(isHint)
    }

    @ViewBuilder
    private func nodeContextMenuItems(for node: DisplayNode) -> some View {
        if node.isUnit {
            // Checked FIRST so a unit can never reach the document items below — two of which
            // are disabled by `!isDownloaded` and would otherwise appear enabled on a node
            // whose `isDownloaded` is `true` for an unrelated reason.
            if let id = node.unitCollectionId,
               let record = CollectionAuthorityStore.shared?.record(id: id) {
                Button {
                    unitCollectionRecord = record
                } label: {
                    Label(String(localized: "graph.contextMenu.openCollection",
                                 defaultValue: "Open Collection Record"),
                          systemImage: "building.columns")
                }
            }
        } else if node.group != nil {
            Button {
                vm.openGroup(node.id)
            } label: {
                Label(Self.openGroupName, systemImage: "arrow.up.left.and.arrow.down.right")
            }
        } else if !node.isCentral, node.documentId != nil {
            // Nothing for a central-file class, which has no document: its menu offered three items that did nothing.
            Button {
                vm.navigateToNode(node.id)
            } label: {
                Label(
                    String(localized: "graph.contextMenu.recenter",
                           defaultValue: "Recenter Graph"),
                    systemImage: "arrow.triangle.2.circlepath"
                )
            }

            Divider()

            Button {
                guard let entry = vm.makeEntry(for: node.id) else { return }
                #if os(macOS)
                appState.openDocument(entry, from: .tool(.graph), using: openWindow)
                #else
                vm.navigationPath.append(entry)
                #endif
                vm.selectedNodeKey = nil
            } label: {
                Label(Self.openDocumentActionName, systemImage: "arrow.up.right.square")
            }
            .disabled(!node.isDownloaded)

            // Archival provenance: show documents sharing this one's original archival
            // source — lot file, central decimal file, record-group series, or
            // presidential-library collection (the Source Explorer "archival neighbors"
            // protocol, a strict superset of the former lot-file-only discovery). The
            // sheet loads on present; an undownloaded/unindexed node has no stored source
            // note, so the action is disabled there.
            Divider()

            Button {
                guard let meta = vm.graph?.nodeMetadata[node.id] else { return }
                // S6/#241: a window wherever windows exist (macOS; iPad with Stage
                // Manager) — it survives row navigation and sits beside the graph, which
                // is the point. Sheet only where windows are unavailable.
                #if os(iOS)
                guard opensAuxWindows else {
                    archivalNeighborsTarget = ArchivalNeighborsDocKey(
                        volumeId:     meta.volumeId,
                        documentId:   meta.documentId,
                        documentYear: meta.dateISO.flatMap { Int($0.prefix(4)) }
                    )
                    return
                }
                #endif
                let request = ArchivalNeighborsRequest.document(
                    volumeId:     meta.volumeId,
                    documentId:   meta.documentId,
                    documentYear: meta.dateISO.flatMap { Int($0.prefix(4)) }
                )
                #if os(macOS)
                // The neighbors window inherits this graph window's provenance (transitive bind).
                appState.bindTool(.archivalNeighbors(request), to: appState.provenance(of: .graph))
                #endif
                appState.openAuxWindow(request, from: sceneID, using: openWindow)
            } label: {
                Label(
                    String(localized: "graph.contextMenu.archivalNeighbors",
                           defaultValue: "Archival Neighbors…"),
                    systemImage: "archivebox"
                )
            }
            .disabled(!node.isDownloaded)
            .help(String(localized: "graph.contextMenu.archivalNeighbors.help",
                         defaultValue: "Find other FRUS documents drawn from the same archival source — lot file, central file, collection, or library"))
        }
    }

    // MARK: - Info Panel

    /// Unified info panel: shows node details when a node is active, or edge
    /// context when an edge midpoint is hovered / pinned. The view model's
    /// `resolvedEdgeKey`/`resolvedNodeKey` guarantee the two are mutually
    /// exclusive (hover wins over pinned state).
    @ViewBuilder
    private var infoPanel: some View {
        if let edge = vm.selectedEdge(), let context = edge.combinedContext {
            edgeInfoPanel(edge: edge, context: context)
        } else if let key = vm.resolvedNodeKey,
                  let node = vm.displayNodes.first(where: { $0.id == key })
                    ?? vm.baseDisplayNodes.first(where: { $0.id == key }) {
            nodeInfoPanel(node: node, key: key)
        }
    }

    @ViewBuilder
    private func edgeInfoPanel(edge: DisplayEdge, context: String) -> some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 6) {
                // Source → Target header
                HStack(spacing: 4) {
                    Text(vm.displayNodes.first(where: { $0.id == edge.source })?.nameAtLineEnd ?? edge.source)
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                    Image(systemName: "arrow.right")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(vm.displayNodes.first(where: { $0.id == edge.target })?.nameAtLineEnd ?? edge.target)
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                }
                .foregroundStyle(.secondary)

                if edge.referenceCount > 1 {
                    Text(CountCopy.phrase(edge.referenceCount,
                                          one: String(localized: "graph.edge.refCount.one",
                                                      defaultValue: "%@ separate reference"),
                                          many: String(localized: "graph.edge.refCount.many",
                                                       defaultValue: "%@ separate references")))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                }

                let directionLabel = edge.degree > 1
                    ? String(localized: "graph.context.extendedRef", defaultValue: "Extended reference")
                    : (edge.source == vm.centralKey
                        ? String(localized: "graph.context.referencesFrom", defaultValue: "References from")
                        : String(localized: "graph.context.referencedIn",   defaultValue: "Referenced in"))
                EdgeContextView(context: context, directionLabel: directionLabel)

                Button {
                    vm.selectedEdgeKey = nil
                    vm.hoveredEdgeKey = nil
                    vm.hoveredNodeKey = nil
                } label: {
                    Text(String(localized: "graph.edge.dismiss", defaultValue: "Dismiss"))
                }
                .buttonStyle(.bordered)
                .font(.caption)
            }
        }
        .frame(maxWidth: 280)
        .fixedSize()
        .transition(reduceMotion
            ? .opacity
            : .opacity.combined(with: .scale(scale: 0.95, anchor: .bottomTrailing)))
    }

    @ViewBuilder
    private func nodeInfoPanel(node: DisplayNode, key: String) -> some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 6) {
                Text(node.title)
                    .font(.headline)
                    .lineLimit(2)
                    // A document chosen in VoiceOver's list opens this at the far end of it, so VoiceOver goes to it (L217).
                    .accessibilityFocused($cardIsFocused)
                    .task(id: key) { cardIsFocused = true }

                if let dateline = node.metadata?.dateline {
                    Text(dateline)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                if node.documentId != nil, let volumeId = node.volumeId {
                    Text(vm.volumeName(of: volumeId))
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }

                // On-device summary, when the user has generated one — lets each
                // node visit answer "is this document worth opening?" in place.
                if let summary = node.metadata?.summary,
                   !summary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(summary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(4)
                }

                // Context passage — shown only when the edge carries footnote text.
                if let context = vm.contextForSelectedNode() {
                    EdgeContextView(
                        context: context,
                        directionLabel: nodeEdgeContextLabel(for: node)
                    )
                }

                if !node.isDownloaded, !node.isCentral, node.documentId != nil {
                    undownloadedSection(for: node)
                }

                // A group opens at a tap, so its card has nothing to press, and an archival node has no document.
                if !node.isCentral, node.documentId != nil {
                    HStack(spacing: 8) {
                        Button {
                            vm.navigateToNode(key)
                        } label: {
                            Text(String(localized: "graph.node.recenter",
                                        defaultValue: "Recenter"))
                        }
                        .buttonStyle(.bordered)

                        Button {
                            if let entry = vm.makeEntry(for: key) {
                                #if os(macOS)
                                appState.openDocument(entry, from: .tool(.graph), using: openWindow)
                                #else
                                vm.navigationPath.append(entry)
                                #endif
                            }
                            vm.selectedNodeKey = nil
                        } label: {
                            Text(String(localized: "graph.node.viewDocument",
                                        defaultValue: "View Document"))
                        }
                        .buttonStyle(.borderedProminent)
                        // A page node names no document to open (#1799), as the list's Open says.
                        .disabled(!node.isDownloaded || vm.makeEntry(for: key) == nil)
                    }
                }
            }
        }
        .frame(maxWidth: 280)
        .fixedSize()
        .overlay(alignment: .topTrailing) { panelCloseButton }
        .transition(reduceMotion
            ? .opacity
            : .opacity.combined(with: .scale(scale: 0.95, anchor: .bottomTrailing)))
    }

    /// Small dismiss control in the node info panel's corner — clears the pinned
    /// selection (and any hover) so the panel can always be put away explicitly.
    private var panelCloseButton: some View {
        Button(action: closeCard) {
            Image(systemName: "xmark.circle.fill")
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
        }
        .buttonStyle(.plain)
        .padding(6)
        // One name, from `controlHelp`: it sets the accessibility label, so a second
        // `.accessibilityLabel` here declared the key with a second text (#1483).
        .controlHelp(
            String(localized: "graph.panel.close.a11y", defaultValue: "Close details"),
            detail: String(localized: "graph.panel.close.help",
                           defaultValue: "Hide this document’s details panel"),
            systemImage: "xmark.circle.fill"
        )
    }

    /// Puts the card away, with the choice it's of.
    private func closeCard() {
        vm.selectedNodeKey = nil
        vm.selectedEdgeKey = nil
        vm.hoveredNodeKey = nil
        vm.hoveredEdgeKey = nil
    }

    // MARK: - Undownloaded Volume Section

    /// Info-panel block for nodes whose volume is not downloaded: a status label plus
    /// a "Download Volume" action (spec Section 11: navigating to a node in an
    /// undownloaded volume initiates download). Once tapped, shows a queued state —
    /// the graph itself refreshes only after the volume downloads and is indexed.
    @ViewBuilder
    private func undownloadedSection(for node: DisplayNode) -> some View {
        Label(
            String(localized: "graph.node.notDownloaded",
                   defaultValue: "Volume not downloaded"),
            systemImage: "icloud.slash"
        )
        .font(.caption)
        .foregroundStyle(FRUSTheme.warningText)

        if let volumeId = node.volumeId {
            if requestedDownloadVolumeIds.contains(volumeId) {
                Label(
                    String(localized: "graph.node.downloadQueued",
                           defaultValue: "Download queued"),
                    systemImage: "arrow.down.circle"
                )
                .font(.caption)
                .foregroundStyle(.secondary)
                Text(String(localized: "graph.node.downloadQueued.detail",
                            defaultValue: "This document becomes available here after the volume downloads and is indexed."))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else if let entry = manifestEntry(for: volumeId),
                      let downloadManager = appState.downloadManager {
                Button {
                    requestedDownloadVolumeIds.insert(volumeId)
                    Task {
                        await downloadManager.enqueueDownload(entry)
                    }
                } label: {
                    Label(
                        String(localized: "graph.node.downloadVolume",
                               defaultValue: "Download Volume"),
                        systemImage: "arrow.down.circle"
                    )
                }
                .buttonStyle(.bordered)
                .help(String(localized: "graph.node.downloadVolume.help",
                             defaultValue: "Download and index this volume so its documents can be opened from the graph"))
            }
        }
    }

    /// Manifest entry for `volumeId`, if the manifest knows it.
    private func manifestEntry(for volumeId: String) -> VolumeManifestEntry? {
        let entries = appState.manifestStore.catalogueEntries
        return entries.first { $0.volumeId == volumeId }
    }

    // MARK: - Node Edge Context Helper

    private func nodeEdgeContextLabel(for node: DisplayNode) -> String {
        switch node.kind {
        case .inbound:
            return String(localized: "graph.context.referencedIn",
                          defaultValue: "Referenced in")
        case .outbound:
            return String(localized: "graph.context.referencesFrom",
                          defaultValue: "References from")
        case .extended:
            return String(localized: "graph.context.extendedRef",
                          defaultValue: "Extended reference")
        case .unit:
            return String(localized: "graph.context.unprinted",
                          defaultValue: "Not printed")
        case .centralFileClass:
            return String(localized: "graph.context.centralFile",
                          defaultValue: "Central file, not printed")
        default:
            return String(localized: "graph.context.context",
                          defaultValue: "Context")
        }
    }

    // MARK: - Breadcrumb Bar

    /// Horizontal strip shown when the user has navigated away from the original document.
    /// Tapping ← goes back one step; tapping a chip jumps directly to that position.
    private var breadcrumbBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                Button {
                    vm.navigateBack()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .accessibilityLabel(String(localized: "graph.navigateBack.a11y",
                                                   defaultValue: "Back to previous focus"))
                        .background(Color.accentColor.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                }
                .buttonStyle(.plain)
                .controlHelp(
                    String(localized: "graph.breadcrumb.back", defaultValue: "Go back"),
                    detail: String(localized: "graph.breadcrumb.back.help",
                                   defaultValue: "Return to the previous document in the graph’s history"),
                    systemImage: "chevron.left"
                )

                ForEach(Array(vm.history.enumerated()), id: \.offset) { index, entry in
                    Button {
                        // Pop history back to this entry (inclusive)
                        let stepsBack = vm.history.count - index
                        for _ in 0..<stepsBack { vm.navigateBack() }
                    } label: {
                        Text(entry.title)
                            .font(.system(size: 11))
                            .lineLimit(1)
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)

                    Image(systemName: "chevron.right")
                        .font(.system(size: 9))
                        .foregroundStyle(.tertiary)
                }

                // Current document (non-interactive)
                if let central = vm.baseDisplayNodes.first(where: \.isCentral) {
                    Text(central.titleWithVolume)
                        .font(.system(size: 11, weight: .medium))
                        .lineLimit(1)
                        .foregroundStyle(.primary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
        }
        .background(.bar)
        .overlay(alignment: .bottom) { Divider() }
    }

    /// Toolbar button toggling the reference-list side panel (regular widths).
    private var referenceListToggleButton: some View {
        Button {
            GraphReferenceListTip().invalidate(reason: .actionPerformed)
            withAnimation { showReferenceList.toggle() }
        } label: {
            // R-8: see `graphInfoName` — a toolbar item's name must live in its label.
            Label(Self.referenceListToggleName, systemImage: "sidebar.trailing")
        }
        .popoverTip(GraphReferenceListTip())
        .controlHelp(
            Self.referenceListToggleName,
            detail: String(localized: "graph.list.toggle.help",
                           defaultValue: "Show or hide the reference list panel"),
            systemImage: "sidebar.trailing"
        )
        // On an iPad the tint is the button's own, since a toolbar's drawing of a glyph takes none from its label (#1761).
        #if os(iOS)
        .tint(showReferenceList ? Color.accentColor : Color.primary)
        #else
        .foregroundStyle(showReferenceList ? Color.accentColor : Color.primary)
        #endif
        .speaksWhetherOn(showReferenceList, inABarAs: Self.referenceListToggleName)
    }

    /// The title over a graph whose cross-references the app couldn't read: this graph's and a volume's
    /// (`VolumeConnectionGraphView`). The network of people has the same words (`PersonCoMentionGraphView`).
    static var failedTitle: String {
        String(localized: "graph.error.title", defaultValue: "The Graph Didn’t Load")
    }

    /// Names for the graph toolbar's icon-only controls, four since the Save As menu (#1990). Each is
    /// read twice — from the `Label` (the iPadOS toolbar-overflow row) and from `.controlHelp` (the
    /// in-bar control) — so each has exactly one definition. See R-8 / `ControlHelpModifier`.
    /// Computed rather than stored so the lookup is re-resolved per render exactly as the
    /// inline `String(localized:)` calls they replaced were.
    static var graphInfoName: String {
        String(localized: "graph.info.a11y", defaultValue: "About this graph")
    }
    /// Name of the reference-list toggle; see ``graphInfoName``.
    static var referenceListToggleName: String {
        String(localized: "graph.list.toggle.a11y", defaultValue: "Toggle reference list")
    }
    /// Name of the reset-viewport control; see ``graphInfoName``.
    static var resetViewportName: String {
        String(localized: "graph.resetView.a11y", defaultValue: "Reset view")
    }
    /// What a group's menu does with it, as a tap or a click does (row L190).
    static var openGroupName: String {
        String(localized: "graph.contextMenu.openGroup", defaultValue: "Open Group")
    }
    /// Name of the Save As menu, in the toolbar and on the reference list (#1990); see ``graphInfoName``.
    static var saveAsName: String {
        String(localized: "graph.save.menu", defaultValue: "Save As")
    }

    /// The open item of the node menu and of the reference list's row menu, named for what it does
    /// on each platform (#1481, the owner's decision D9). Both call the graph's `openDocument`: the
    /// Mac opens the document in the main window (`AppState.openDocument`); iOS pushes it inside
    /// this graph's own navigation stack, as the info panel's "View Document" button does, so it
    /// takes that button's name rather than promising a window. `ReferenceListPanel` declares no
    /// key of its own for it: until review round 1 of lane GRAPH it declared the Mac's, so its row
    /// menu read "Open in Main Window" on iPhone and iPad too.
    static var openDocumentActionName: String {
        #if os(macOS)
        String(localized: "graph.contextMenu.openDocument", defaultValue: "Open in Main Window")
        #else
        String(localized: "graph.contextMenu.openDocument.ios", defaultValue: "View Document")
        #endif
    }

    // MARK: - Info Popover

    /// The info popover's "Navigating the graph" item, in each platform's own gestures (#1481): the
    /// Mac clicks, right-clicks and drags; a touch screen taps, long-presses and pinches. One shared
    /// key used to tell iPhone and iPad readers to right-click. The touch text says the long-press
    /// menu can "open" a document, not "open it in the main window": on iOS that item pushes the
    /// document inside the graph's own navigation stack (`nodeContextMenuItems`), and since lane
    /// GRAPH it reads "View Document" there (`openDocumentActionName`), which this sentence's
    /// "open it" still describes. "Drag to pan" holds on empty canvas since #1517, in a sheet too:
    /// measured on an iPhone 17 simulator (iOS 26.5) and an iPad Pro 13-inch (M5) (iOS 27.0), not
    /// yet on the Mac by eye (`GraphEmptyCanvas` gives the measurements).
    static var interactHelp: String {
        #if os(macOS)
        String(localized: "graph.info.interact.body.v2",
               defaultValue: "Click a node to see its details. Right-click to recenter the graph on that document or open it in the main window. Use drag to pan.\n\nTeal nodes are archival material the editors pointed to in a footnote but did not print. There is no document behind one, so the walk ends there (unless you track the cited record down yourself in the archives).\n\nThis graph draws three kinds of archival citation: State Department lot files, collections in the presidential libraries, and the central files cited by decimal number, such as 681.8229/8–2950 — the usual practice in the earlier volumes, and still most archival footnotes in the volumes covering the 1950s — or, from February 1963, by Subject-Numeric file, such as POL 27 VIET S. Opening a lot-file or library node shows the collection’s record. A central-file node is labeled by the number or code alone, with no subject beside it. A citation that was read but could not be matched is left off rather than drawn as a guess.")
        #else
        String(localized: "graph.info.interact.body.ios",
               defaultValue: "Tap a node to see its details. Long-press to recenter the graph on that document or open it. Use pinch-to-zoom and drag to pan.\n\nTeal nodes are archival material the editors pointed to in a footnote but did not print. There is no document behind one, so the walk ends there (unless you track the cited record down yourself in the archives).\n\nThis graph draws three kinds of archival citation: State Department lot files, collections in the presidential libraries, and the central files cited by decimal number, such as 681.8229/8–2950 — the usual practice in the earlier volumes, and still most archival footnotes in the volumes covering the 1950s — or, from February 1963, by Subject-Numeric file, such as POL 27 VIET S. Opening a lot-file or library node shows the collection’s record. A central-file node is labeled by the number or code alone, with no subject beside it. A citation that was read but could not be matched is left off rather than drawn as a guess.")
        #endif
    }

    /// The info popover's paragraph on the Depth control, in the words of its choices (the owner's answer 838), and on the groups
    /// a deep graph is drawn in (answer 1014). An iPhone has no window to resize, so its paragraph leaves that advice out.
    /// - Parameter resizesWindow: Whether the graph is in a window a reader can resize: on the Mac and iPad.
    /// - Returns: The paragraph.
    static func depthHelp(resizesWindow: Bool) -> String {
        let depth = resizesWindow
            ? String(localized: "graph.info.degree.body",
                     defaultValue: "1 hop shows only direct references to and from the central document. 2 hops adds the neighbors of those documents. 3 hops extends one hop further. Resize the window to see denser graphs more clearly.")
            : String(localized: "graph.info.degree.body.phone",
                     defaultValue: "1 hop shows only direct references to and from the central document. 2 hops adds the neighbors of those documents. 3 hops extends one hop further.")
        return depth + " " + String(localized: "graph.info.degree.groups",
                                    defaultValue: "Where there isn’t room for every document, the graph draws them in groups: by volume, by their volumes’ years, or, on the timeline, by date. Select a group to open it.")
    }

    /// Whether this device gives the graph a window a reader can resize.
    private static var resizesWindow: Bool {
        #if os(macOS)
        true
        #else
        UIDevice.current.userInterfaceIdiom != .phone
        #endif
    }

    private var graphInfoPopoverContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "graph.info.heading",
                        defaultValue: "About the Cross-Reference Graph"))
                .font(.headline)

            graphInfoRow(
                title: String(localized: "graph.info.what.title",
                              defaultValue: "What the graph shows"),
                body:  String(localized: "graph.info.what.body",
                              defaultValue: "Nodes are either FRUS documents or archival locations of documents referenced in FRUS documents. Light blue nodes represent incoming cross-references from other FRUS documents. Orange nodes represent outgoing cross-references to other FRUS documents. Teal nodes with the building icon represent outgoing archival references. Gray nodes are 2nd- or 3rd-degree neighbors. Larger nodes have more connections in the volumes you’ve indexed. Each arrow points at the document being cited.")
            )
            graphInfoRow(
                title: String(localized: "graph.info.edges.title",
                              defaultValue: "Edge context"),
                body:  String(localized: "graph.info.edges.body",
                              defaultValue: "Wherever feasible, lines between nodes carry the original footnote or editorial-note text that contains the reference that connects them. Hover over or tap the middle of a line to read it. A thicker line means the two documents are linked by several separate references.")
            )
            graphInfoRow(
                title: String(localized: "graph.info.timeline.title",
                              defaultValue: "Timeline and Network layouts"),
                body:  String(localized: "graph.info.timeline.body",
                              defaultValue: "Timeline mode places each document at its date along a horizontal time axis. Outgoing references usually sit to the left, since they are earlier. Incoming references usually sit to the right, since they are later. A cited page number sits at the dates of the documents printed on it. The app places and labels a document or page in a volume you have not downloaded at the dates it can access from its existing data, often only its enclosing volume’s span. Documents with no recorded date go in the Undated column. Network mode arranges nodes by their connections alone.")
            )
            graphInfoRow(
                title: String(localized: "graph.info.degree.title",
                              defaultValue: "Depth"),
                body:  Self.depthHelp(resizesWindow: Self.resizesWindow)
            )
            graphInfoRow(
                title: String(localized: "graph.info.interact.title",
                              defaultValue: "Navigating the graph"),
                body:  Self.interactHelp
            )
            graphInfoRow(
                title: String(localized: "graph.info.undownloaded.title",
                              defaultValue: "Undownloaded volumes"),
                body:  String(localized: "graph.info.undownloaded.body",
                              defaultValue: "A reference can point to a document in a volume you have not downloaded. The graph still shows it, because the connection was recorded when the citing volume was indexed. Those nodes have a dashed border and a struck-through cloud icon. Select one to download its volume from the info panel.\n\nUsing bundled series-wide cross-reference data, the app displays documents that cite this one even when their volumes are not on your device. They carry a dashed border and appear without titles or footnote text until you download their volumes; an orange banner at the top of the graph counts them. The 2nd- and 3rd-degree neighbors come only from volumes you have indexed, so download and index more volumes to fill in those links.")
            )
        }
        .padding(16)
        .frame(width: 360)
    }

    @ViewBuilder
    private func graphInfoRow(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
            Text(body)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Undownloaded Banner

    private var undownloadedBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.circle")
                .foregroundStyle(FRUSTheme.warningText)
            // #262: this used to hedge — "some volumes that MAY reference this document" — because
            // the app could not know. The bundled resolved-edge index makes the count exact, and
            // naming the volumes is what tells a reader which one to download.
            // L94 (A5): the sentence by its counts, since the app ships no localization to choose a form.
            Text(vm.undownloadedCitingVolumeIds.isEmpty
                 ? String(localized: "graph.banner.undownloaded",
                          defaultValue: "Some volumes that may reference this document have not been downloaded.")
                 : Self.undownloadedCitingSentence(documentCount: vm.undownloadedCitingCount,
                                                   volumeCount: vm.undownloadedCitingVolumeIds.count))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal)
        .padding(.vertical, 6)
        .background(.orange.opacity(0.08))
        .accessibilityElement(children: .combine)
    }

    /// What the banner says of the documents that cite this one from volumes not on this device (#788), by their
    /// counts (L94; A5 of the owner's Mac sitting of 2026-12-03): "1 document in 1 volume … also cites this one", where
    /// one form read "1 documents in 1 volumes … also cite this one", since the app ships no localization to choose
    /// a form by count. The counts are grouped, through `CountCopy`.
    ///
    /// - Parameters:
    ///   - documentCount: How many documents cite this one from volumes not on this device.
    ///   - volumeCount: How many volumes hold them.
    ///   - locale: The locale that groups the counts.
    /// - Returns: The banner's two sentences.
    nonisolated static func undownloadedCitingSentence(documentCount: Int, volumeCount: Int,
                                                       locale: Locale = .autoupdatingCurrent) -> String {
        guard volumeCount != 1 else {
            return CountCopy.phrase(
                documentCount,
                one: String(localized: "graph.banner.undownloaded.oneVolume.one %@",
                            defaultValue: "%@ document in a volume you have not downloaded also cites this one. It is shown without its title until you download the volume."),
                many: String(localized: "graph.banner.undownloaded.oneVolume.many %@",
                             defaultValue: "%@ documents in a volume you have not downloaded also cite this one. They are shown without titles until you download the volume."),
                locale: locale)
        }
        // Two volumes or more hold two documents or more, so the sentence has one form here.
        return String(format: String(localized: "graph.banner.undownloaded.volumes %@ %@",
                                     defaultValue: "%1$@ documents in %2$@ volumes you have not downloaded also cite this one. They are shown without titles until you download them."),
                      documentCount.formatted(.number.locale(locale)), volumeCount.formatted(.number.locale(locale)))
    }

    // MARK: - Gestures

    private var magnificationGesture: some Gesture {
        MagnificationGesture()
            .onChanged { value in
                vm.magnificationChanged(value)
            }
            .onEnded { _ in
                vm.magnificationEnded()
            }
    }

    private var panGesture: some Gesture {
        DragGesture(minimumDistance: 5)
            .onChanged { value in
                vm.panChanged(value.translation)
            }
            .onEnded { _ in
                vm.panEnded()
            }
    }

    /// Double-tap anywhere on the canvas to restore the pan/zoom viewport to its
    /// neutral state.
    ///
    /// `magnificationGesture`/`panGesture` have no bounds-clamping or rubber-banding
    /// — an inadvertent pinch or drag can leave the (always-centred) central node
    /// arbitrarily far off-screen with no way back. This mirrors the familiar
    /// double-tap-to-reset-zoom convention from Maps/Photos and is the gesture-level
    /// counterpart to the toolbar "Reset view" button (`resetViewportButton`), which
    /// remains available for users who prefer (or need, for accessibility reasons) a
    /// discoverable on-screen control instead of a gesture.
    private var resetViewportGesture: some Gesture {
        TapGesture(count: 2)
            .onEnded {
                vm.resetViewport(animated: !reduceMotion)
            }
    }

    /// Toolbar button that restores the pan/zoom viewport to its neutral state.
    ///
    /// This is the discoverable, on-screen counterpart to `resetViewportGesture`
    /// (double-tap) — important for users who don't know the gesture exists, who
    /// can't perform it reliably (e.g. motor-control accessibility needs), or who
    /// simply prefer an explicit control. Both paths call the same
    /// `vm.resetViewport(animated:)`, which itself no-ops when the viewport is
    /// already neutral, so tapping this when nothing has drifted is harmless.
    private var resetViewportButton: some View {
        Button {
            vm.resetViewport(animated: !reduceMotion)
        } label: {
            // R-8: see `graphInfoName` — a toolbar item's name must live in its label.
            Label(Self.resetViewportName,
                  systemImage: "arrow.up.left.and.down.right.magnifyingglass")
        }
        .controlHelp(
            Self.resetViewportName,
            detail: String(localized: "graph.resetView.help",
                           defaultValue: "Restore the graph’s pan and zoom to their original position"),
            systemImage: "arrow.up.left.and.down.right.magnifyingglass"
        )
    }

    // MARK: - Canvas Drawing Helpers

    /// Draws the timeline layout's date axis: a horizontal baseline near the
    /// bottom edge, ending short of the Undated band, adaptive tick marks with labels, and — when
    /// nodes are parked in that band at the trailing edge — a caption above its first column.
    /// Reads only the snapshot (never the view model) so Observation tracking stays in body.
    private func drawTimelineAxis(
        _ snapshot: GraphRenderSnapshot,
        in ctx: inout GraphicsContext,
        size: CGSize
    ) {
        let axisY = snapshot.axisY
        var axis = Path()
        axis.move(to: CGPoint(x: 40, y: axisY))
        axis.addLine(to: CGPoint(x: max(snapshot.axisEndX, 40), y: axisY))
        ctx.stroke(axis, with: .color(.secondary.opacity(0.35)), lineWidth: 0.75)

        for tick in snapshot.ticks {
            var mark = Path()
            mark.move(to: CGPoint(x: tick.x, y: axisY - 4))
            mark.addLine(to: CGPoint(x: tick.x, y: axisY + 4))
            ctx.stroke(mark, with: .color(.secondary.opacity(0.5)), lineWidth: 0.75)
            let label = Text(verbatim: tick.label)
                .font(.system(size: 9))
                .foregroundStyle(Color.secondary)
            ctx.draw(label, at: CGPoint(x: tick.x, y: axisY + 7), anchor: .top)
        }

        if snapshot.hasParkedNodes {
            let caption = Text(String(localized: "graph.timeline.undated",
                                      defaultValue: "Undated"))
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(Color.secondary)
            ctx.draw(caption, at: CGPoint(x: size.width - 44, y: 46), anchor: .center)
        }
    }

    /// Point on a cubic Bézier at parameter `t`.
    private func cubicPoint(
        _ t: CGFloat, _ p0: CGPoint, _ p1: CGPoint, _ p2: CGPoint, _ p3: CGPoint
    ) -> CGPoint {
        let mt = 1 - t
        let a = mt * mt * mt, b = 3 * mt * mt * t, c = 3 * mt * t * t, d = t * t * t
        return CGPoint(
            x: a * p0.x + b * p1.x + c * p2.x + d * p3.x,
            y: a * p0.y + b * p1.y + c * p2.y + d * p3.y
        )
    }

    /// Draws a single directed edge as an S-curve Bézier with an arrowhead at the
    /// target node's rim.
    ///
    /// - Thickness encodes `referenceCount` — an edge aggregating three footnote
    ///   references draws heavier than a single reference.
    /// - The arrowhead always points at the *cited* document, making direction
    ///   readable without relying on node colour alone.
    /// - When `isSelected` is `true` (the edge's midpoint hit area is hovered or
    ///   pinned), the stroke is drawn brighter for feedback.
    /// - When `isFaint` is `true`, it's drawn at 35% of its strength: in a graph in groups, every
    ///   edge but those that lead back to the center (row L190).
    private func drawEdge(
        _ ctx: inout GraphicsContext,
        from: CGPoint,
        to: CGPoint,
        referenceType: ReferenceType,
        degree: Int,
        isSelected: Bool,
        isFaint: Bool,
        referenceCount: Int,
        targetRadius: CGFloat
    ) {
        let cp1 = CGPoint(x: from.x + (to.x - from.x) * 0.5, y: from.y)
        let cp2 = CGPoint(x: to.x   - (to.x - from.x) * 0.5, y: to.y)
        var path = Path()
        path.move(to: from)
        path.addCurve(to: to, control1: cp1, control2: cp2)

        let isExtended = degree > 1
        let baseWidth: CGFloat = isSelected ? 2.5 : (isExtended ? 1.0 : 1.5)
        let lineWidth = baseWidth + min(CGFloat(referenceCount - 1) * 0.5, 2.0)
        let strength = isFaint ? 0.35 : 1
        let color: Color
        if isSelected {
            color = .accentColor.opacity(0.7)
        } else if isExtended {
            color = .secondary.opacity(0.25 * strength)
        } else if referenceType == .editorialNote {
            color = .accentColor.opacity(0.4 * strength)
        } else {
            color = .secondary.opacity(0.4 * strength)
        }
        ctx.stroke(path, with: .color(color), lineWidth: lineWidth)

        // Arrowhead: walk back along the curve from the target until just outside
        // its rim, then draw a chevron oriented along the local tangent.
        guard hypot(to.x - from.x, to.y - from.y) > targetRadius * 2 else { return }
        var tHit: CGFloat = 1.0
        while tHit > 0.5 {
            let p = cubicPoint(tHit, from, cp1, cp2, to)
            if hypot(p.x - to.x, p.y - to.y) >= targetRadius + 2 { break }
            tHit -= 0.02
        }
        let tip  = cubicPoint(tHit, from, cp1, cp2, to)
        let back = cubicPoint(max(tHit - 0.05, 0), from, cp1, cp2, to)
        let angle = atan2(tip.y - back.y, tip.x - back.x)
        let arm: CGFloat = 5 + lineWidth
        var head = Path()
        head.move(to: CGPoint(x: tip.x - arm * cos(angle - 0.5),
                              y: tip.y - arm * sin(angle - 0.5)))
        head.addLine(to: tip)
        head.addLine(to: CGPoint(x: tip.x - arm * cos(angle + 0.5),
                                 y: tip.y - arm * sin(angle + 0.5)))
        ctx.stroke(head, with: .color(color), lineWidth: max(lineWidth, 1.5))
    }

    private func drawNode(
        _ ctx: inout GraphicsContext,
        node: DisplayNode,
        at pos: CGPoint,
        isSelected: Bool,
        radius: CGFloat
    ) {
        let r = radius
        let rect = CGRect(x: pos.x - r, y: pos.y - r, width: r * 2, height: r * 2)

        // Background circle. Outbound nodes are orange (not green) so the
        // inbound/outbound distinction survives red-green colour blindness;
        // edge arrowheads carry direction redundantly.
        let fillColor: Color
        switch node.kind {
        case .central:                     fillColor = .accentColor
        case .inbound:                     fillColor = isSelected ? .blue.opacity(0.7) : .blue.opacity(0.3)
        case .outbound:                    fillColor = isSelected ? .orange.opacity(0.7) : .orange.opacity(0.3)
        case .extended:                    fillColor = isSelected ? .secondary.opacity(0.5) : .secondary.opacity(0.2)
        // A group has the color of what its documents are to the center, on the timeline too: until row L190 one of dates was
        // purple, whatever it held.
        case .group(let group):
            let strength = isSelected ? 0.5 : group.isOfDates ? 0.25 : 0.2
            switch group.relation {
            case .inbound:                 fillColor = .blue.opacity(strength)
            case .outbound:                fillColor = .orange.opacity(strength)
            case .extended:                fillColor = .secondary.opacity(isSelected ? 0.5 : 0.3)
            }
        // #837. TEAL because every other hue is spoken for: accent is central, blue inbound,
        // orange outbound (chosen for red-green safety), secondary extended. And it is a
        // CIRCLE like every other node, not the handoff's rounded square:
        // the shipped archival vocabulary already reads circle = collection and square = class,
        // and inverting it here would make one shape mean two things across one feature (owner's
        // decision, 2026-08-19). The `building.columns` glyph below carries the distinction
        // redundantly, so colour is not the only signal.
        case .unit:                        fillColor = isSelected ? .teal.opacity(0.7) : .teal.opacity(0.3)
        // The same teal as a unit: both are archival material FRUS did not print, and the legend
        // and help describe them together. A second colour would imply a distinction the reader has
        // no use for — the difference is which catalogue can name the thing, not what it is.
        case .centralFileClass:            fillColor = isSelected ? .teal.opacity(0.7) : .teal.opacity(0.3)
        }
        ctx.fill(Path(ellipseIn: rect), with: .color(fillColor))

        // Border ring: solid white when selected; dashed grey when the node's
        // volume is not downloaded (dashed = "outline only", reinforced by the
        // icloud.slash icon below — colour is not the only carrier).
        if isSelected {
            ctx.stroke(
                Path(ellipseIn: rect.insetBy(dx: -1.5, dy: -1.5)),
                with: .color(.white),
                lineWidth: 2
            )
        } else if !node.isDownloaded && !node.isUnit {
            // The `!isUnit` is load-bearing, not defensive. Dash means "volume not downloaded"
            // and is the PRIMARY carrier of that (the icon reinforces it), so a unit node
            // inheriting it would say something false: a unit has no volume to download. Unit
            // nodes are built with `isDownloaded: true` for the same reason, and this guard
            // means neither fact alone can put a dash on one.
            ctx.stroke(
                Path(ellipseIn: rect.insetBy(dx: -1.5, dy: -1.5)),
                with: .color(.secondary.opacity(0.8)),
                style: StrokeStyle(lineWidth: 1.5, dash: [3, 2.5])
            )
        }

        // SF Symbol icon
        let symbolName = node.glyphName
        let symbolRect = rect.insetBy(dx: r * 0.3, dy: r * 0.3)
        let image = Image(systemName: symbolName)
        ctx.draw(image, in: symbolRect)
    }

    // MARK: - Node labels (#1764)

    /// A node's label as the canvas draws it: its number or title with its date under it, or a group's name with its count under
    /// it, measured together so `GraphNodeLabels.place(_:avoiding:settling:within:)` keeps the whole block clear.
    private struct NodeLabelBlock {
        /// The lines, top to bottom, each with the distance from the top of the block to its own.
        let lines: [(text: GraphicsContext.ResolvedText, top: CGFloat)]
        /// The block's measured size: the widest line by all the lines' heights.
        let size: CGSize
    }

    /// A node's label block, styled and measured as the canvas draws it: the central document's in
    /// 10 pt, every other in 8 pt, a document two hops out or more in a fainter colour, and the last line,
    /// its date or a group's count, a point smaller and a point lower. `nil` for a node with no label.
    private func labelBlock(for node: DisplayNode, dateLabel: String?,
                            in context: GraphicsContext) -> NodeLabelBlock? {
        var names = CrossReferenceGraphViewModel.labelLines(for: node)
        let detail = node.group == nil ? dateLabel : names.popLast()
        guard !names.isEmpty || detail != nil else { return nil }
        let isExtendedNode: Bool
        if case .extended = node.kind { isExtendedNode = true } else { isExtendedNode = false }
        let primaryStyle: AnyShapeStyle = isExtendedNode
            ? AnyShapeStyle(Color.secondary.opacity(0.6))
            : AnyShapeStyle(Color.primary.opacity(0.75))
        let fontSize = CrossReferenceGraphViewModel.labelPointSize(isCentral: node.isCentral)
        let unbounded = CGSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)

        var lines: [(text: GraphicsContext.ResolvedText, top: CGFloat)] = []
        var size = CGSize.zero
        func add(_ text: Text) {
            let line = context.resolve(text), measured = line.measure(in: unbounded)
            lines.append((line, size.height))
            size = CGSize(width: max(size.width, measured.width), height: size.height + measured.height)
        }
        for name in names { add(Text(verbatim: name).font(.system(size: fontSize)).foregroundStyle(primaryStyle)) }
        if let detail {
            if !names.isEmpty { size.height += 1 }
            add(Text(verbatim: detail)
                .font(.system(size: fontSize - 1))
                .foregroundStyle(Color.secondary.opacity(isExtendedNode ? 0.6 : 0.9)))
        }
        return NodeLabelBlock(lines: lines, size: size)
    }

    /// Places and draws the node labels (#1764), as the co-mention, volume and archival network
    /// graphs do (#1384, #1434, #1438): in `labelOrder`, the central document's always, on a plate
    /// over whatever lies under it, and every other only under or over its node where it keeps
    /// clear of the labels already placed and of every other disc, a node with no label's included
    /// (`CrossReferenceGraphViewModel.labelRequests(order:positions:radii:sizes:)`). While the layout
    /// animates, only the central document's label is placed. A label outside the selected node's
    /// neighbourhood is dimmed with its node. None crosses the canvas's edges (row L190).
    ///
    /// Until #1764 a graph of 40 nodes or fewer drew every label wherever it fell and a larger one
    /// drew only the central, cluster and focused nodes' labels; at three hops from
    /// `frus1952-54v02p1` d16, 247 nodes, the iPad capture labelled the focus alone.
    private func drawLabels(_ snapshot: GraphRenderSnapshot, in context: inout GraphicsContext, size: CGSize) {
        var blocks: [String: NodeLabelBlock] = [:]
        for node in snapshot.nodes {
            if let block = labelBlock(for: node, dateLabel: snapshot.dateLabels[node.id], in: context) {
                blocks[node.id] = block
            }
        }
        let requests = CrossReferenceGraphViewModel.labelRequests(
            order: snapshot.labelOrder, positions: snapshot.positions, radii: snapshot.radii,
            sizes: blocks.mapValues(\.size))
        // On the timeline no name stands on the axis or its years.
        let axis = snapshot.isTimeline ? [CGRect(x: 0, y: snapshot.axisY - 5, width: size.width, height: 24)] : []
        let placed = GraphNodeLabels.place(requests, avoiding: axis, settling: snapshot.isSettling, within: CGRect(origin: .zero, size: size))
        if let first = requests.first, blocks[first.id] != nil,
           let plate = GraphNodeLabels.plate(for: requests, placed: placed) {
            GraphNodeLabels.drawPlate(&context, in: plate)
        }
        for (id, rect) in placed {
            guard let block = blocks[id] else { continue }
            var labelContext = context
            if !snapshot.isFocused(id) { labelContext.opacity = 0.3 }
            for line in block.lines {
                labelContext.draw(line.text, at: CGPoint(x: rect.midX, y: rect.minY + line.top), anchor: .top)
            }
        }
    }
}

// MARK: - GraphControlBar

/// The bar over the graph: its layout and its depth, and on a narrow screen the choice of list or graph.
///
/// The two are segments where the row holds all five names whole, and menus where it doesn't, as on every iPhone held upright,
/// which cut all five (#2382). At the largest text sizes the menus themselves need two rows.
///
/// A row that's chosen has room for each control at its own width, so each keeps it. Left to share the row out equally, the
/// depth broke "1 hop" over three lines on an iPhone SE, beside room that nothing used. The segments' own width is the one the
/// system gives them, with every name whole: at a width worked out here, the names and six points, an iPad's narrow window
/// showed "Netwo…" and "3 ho…".
///
/// Version history:
///   1.0 — 2026-12-29 (row L188): out of ``CrossReferenceGraphView``, so that a test can measure it at every width
///   1.1 — 2026-12-29 (row L190): the line that says the graph is in groups, beside the controls where there's a row for it
struct GraphControlBar: View {

    /// The graph, whose layout and depth these set.
    let vm: CrossReferenceGraphViewModel
    #if os(iOS)
    /// What a narrow screen shows.
    @Binding var content: CompactGraphContent
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    layoutControl(asMenu: false)
                    Divider().frame(height: 16)
                    depthControl(asMenu: false)
                    notesInRow
                    contentPicker
                }
                HStack(spacing: 12) {
                    layoutControl(asMenu: true).fixedSize()
                    Divider().frame(height: 16)
                    depthControl(asMenu: true).fixedSize()
                    notesInRow
                    contentPicker
                }
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) { layoutControl(asMenu: true); Spacer(minLength: 0); contentPicker }
                    depthControl(asMenu: true)
                }
            }
            if vm.autoExpandedSparseGraph, isNarrow { sparseGraphNote.fixedSize(horizontal: false, vertical: true) }
        }
        .padding(.horizontal)
        .padding(.vertical, 6)
    }

    /// Whether the bar is an iPhone's or a narrow iPad window's, where the note about the depth has a line of its own.
    private var isNarrow: Bool {
        #if os(iOS)
        horizontalSizeClass == .compact
        #else
        false
        #endif
    }

    /// Timeline or Network.
    @ViewBuilder
    private func layoutControl(asMenu: Bool) -> some View {
        let label = String(localized: "graph.layout.a11y", defaultValue: "Graph layout")
        let choices = [(name: String(localized: "graph.layout.timeline", defaultValue: "Timeline"), tag: GraphLayoutMode.timeline),
                       (name: String(localized: "graph.layout.network", defaultValue: "Network"), tag: GraphLayoutMode.network)]
        let chosen = Binding(
            get: { vm.layoutMode },
            set: {
                TimelineLayoutTip().invalidate(reason: .actionPerformed)
                vm.setLayoutMode($0, reduceMotion: reduceMotion)
            })
        Group {
            if asMenu {
                ChoiceMenu(label: label, choices: choices, chosen: chosen)
            } else {
                Picker(label, selection: chosen) {
                    ForEach(choices, id: \.tag) { choice in Text(choice.name).tag(choice.tag) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: isNarrow ? nil : 170)
                .fixedSize()
            }
        }
        .popoverTip(TimelineLayoutTip())
        .disabled(!vm.timelineEligible)
        .help(String(localized: "graph.layout.help",
                     defaultValue: "Timeline places each document at its date. Network places documents by their connections. Timeline is dimmed when too few documents have dates."))
    }

    /// How many hops of references are drawn.
    @ViewBuilder
    private func depthControl(asMenu: Bool) -> some View {
        let label = String(localized: "graph.degree.a11y", defaultValue: "Reference depth")
        let choices = [(name: String(localized: "graph.degree.oneHop", defaultValue: "1 hop"), tag: 1,
                        help: String(localized: "graph.degree.1.help", defaultValue: "Direct inbound and outbound references only")),
                       (name: String(localized: "graph.degree.twoHops", defaultValue: "2 hops"), tag: 2,
                        help: String(localized: "graph.degree.2.help", defaultValue: "Add references to and from each direct neighbor")),
                       (name: String(localized: "graph.degree.threeHops", defaultValue: "3 hops"), tag: 3,
                        help: String(localized: "graph.degree.3.help", defaultValue: "Extend one further hop from each 2nd-degree node"))]
        let chosen = Binding(get: { vm.graphDegree }, set: { vm.graphDegree = $0 })
        HStack(spacing: 8) {
            Text(String(localized: "graph.degree.depthLabel", defaultValue: "Depth:"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize()
            if asMenu {
                ChoiceMenu(label: label, choices: choices.map { (name: $0.name, tag: $0.tag) }, chosen: chosen)
            } else {
                Picker(label, selection: chosen) {
                    ForEach(choices, id: \.tag) { choice in Text(choice.name).tag(choice.tag).help(choice.help) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: isNarrow ? nil : 190)
                .fixedSize()
            }
        }
        .help(String(localized: "graph.degree.picker.help",
                     defaultValue: "Choose how many hops of cross-references to display"))
    }

    /// What the graph has to say of itself, in the row where there's room for it: that it opened at two hops, and that it's in
    /// groups. Or the row's empty middle.
    @ViewBuilder
    private var notesInRow: some View {
        let isInGroups = vm.groupsNote != nil && !dynamicTypeSize.isAccessibilitySize
        if vm.autoExpandedSparseGraph || isInGroups, !isNarrow {
            // They take what the controls leave, and ask for nothing, so that they don't turn the controls into menus.
            VStack(alignment: .leading, spacing: 1) {
                if vm.autoExpandedSparseGraph { sparseGraphNote.lineLimit(1) }
                if isInGroups { GraphGroupsNote(vm: vm) }
            }
            .frame(minWidth: 0, idealWidth: 0, maxWidth: .infinity, alignment: .leading)
        } else {
            Spacer(minLength: 0)
        }
    }

    private var sparseGraphNote: some View {
        Text(String(localized: "graph.autoExpanded.note",
                    defaultValue: "Few direct references, so this shows 2 hops"))
            .font(.caption)
            .foregroundStyle(.secondary)
    }

    /// On a narrow screen, the references as a list or as the graph.
    @ViewBuilder
    private var contentPicker: some View {
        #if os(iOS)
        if isNarrow {
            Picker(
                String(localized: "graph.content.a11y", defaultValue: "Content style"),
                selection: $content
            ) {
                Image(systemName: "list.bullet")
                    .tag(CompactGraphContent.list)
                    .accessibilityLabel(String(localized: "graph.content.list",
                                               defaultValue: "List"))
                Image(systemName: "point.3.connected.trianglepath.dotted")
                    .tag(CompactGraphContent.graph)
                    .accessibilityLabel(String(localized: "graph.content.graph",
                                               defaultValue: "Graph"))
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            // No wider than the width the row is measured by, or it takes what "Depth:" needs.
            .frame(idealWidth: 88, maxWidth: 88)
        }
        #endif
    }
}

// MARK: - GraphGroupsNote

/// The line over a graph drawn in groups, "844 documents and 98 pages, in groups. Select one to open it.", with *Close Groups* once
/// one is open (row L190; the owner's answer 1014).
///
/// VoiceOver hears only the counts: its list of the graph has every document, and no group to open.
///
/// Its text stops growing at the first accessibility size, as a bar's does (the owner's answer 671): at the largest it would take
/// four lines, 204 points, from an iPhone SE's graph.
///
/// Version history:
///   1.0 — 2026-12-29 (row L190): initial implementation
struct GraphGroupsNote: View {

    /// The graph the line is about.
    let vm: CrossReferenceGraphViewModel
    /// Whether *Close Groups* goes under the line, as over a narrow screen's graph, and not beside it.
    var isStacked = false

    /// What closes every open group.
    static var closeName: String { String(localized: "graph.groups.close", defaultValue: "Close Groups") }

    var body: some View {
        if let note = vm.groupsNote, let counts = vm.countsInGroups {
            let layout = isStacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6)) : AnyLayout(HStackLayout(spacing: 12))
            layout {
                Text(note)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel(DisplayGroup.countPhrase(documents: counts.documents, pages: counts.pages))
                if vm.hasOpenGroups {
                    Button {
                        vm.closeGroups()
                    } label: {
                        Text(Self.closeName)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Color.accentColor)
                            .fixedSize()
                            .minimumHitTarget()
                    }
                    .buttonStyle(.plain)
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        }
    }
}

// MARK: - CrossReferenceGraphKey

/// What the colors of a document's graph mean, on a strip *below* the canvas (never over it: the floating overlay version obscured
/// nodes; Session 162 live-testing feedback), with the arrow's convention and, where there's room, what sets a circle's size.
///
/// On an iPhone, and in the Mac's window as it opens, its words are shorter, on two rows where one can't hold them all: an iPhone's
/// can't where the graph has both farther documents and archives (row L190, the owner's answer 1020). Until that row those words
/// left the gray circles out, which are most of a graph at two hops or three, and neither key had a word for the archives of a graph
/// whose only ones are central files.
///
/// Its text stops growing at the first accessibility size, as a bar's does (the owner's answer 671): at the largest, no iPhone held
/// one row's words, and each row takes its height from the graph.
///
/// Version history:
///   1.0 — 2026-12-29 (row L190): initial implementation, from the graph's own view, with *Further hops* in the shorter words
struct CrossReferenceGraphKey: View {

    /// Whether the graph draws documents two or three hops away, alone or in groups: the gray circles.
    let hasFartherDocuments: Bool

    /// Whether it draws an archival collection (#837). A permanent entry for something usually absent would teach a vocabulary the
    /// reader doesn't see, on a strip that's already at its width.
    let hasCollections: Bool

    /// Whether it draws a central file (#834), which has a collection's color and none to open.
    let hasCentralFiles: Bool

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 14) {
                item(color: .blue, text: String(
                    localized: "graph.legend.inbound",
                    defaultValue: "Cites this document"))
                item(color: .orange, text: String(
                    localized: "graph.legend.outbound",
                    defaultValue: "Cited by this document"))
                fartherItem
                arrowItem(String(localized: "graph.legend.arrow.short",
                                 defaultValue: "Points to the cited document"))
                Text(String(localized: "graph.legend.size",
                            defaultValue: "Size = connection count"))
                if hasCollections {
                    item(color: .teal, text: String(
                        localized: "graph.legend.unit",
                        defaultValue: "Not printed — opens the collection"))
                } else if hasCentralFiles {
                    notPrintedItem
                }
            }
            HStack(spacing: 12) {
                shorterColors
                shorterRest
            }
            VStack(spacing: 3) {
                HStack(spacing: 12) { shorterColors }
                HStack(spacing: 12) { shorterRest }
            }
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(String(localized: "graph.legend.a11y",
                                   defaultValue: "Graph legend"))
    }

    /// The documents' colors, in fewer words.
    @ViewBuilder
    private var shorterColors: some View {
        item(color: .blue, text: String(
            localized: "graph.legend.inbound.short",
            defaultValue: "Cites"))
        item(color: .orange, text: String(
            localized: "graph.legend.outbound.short",
            defaultValue: "Cited by"))
        if hasFartherDocuments { fartherItem }
    }

    /// The arrow and the archival color, in fewer words.
    @ViewBuilder
    private var shorterRest: some View {
        arrowItem(String(localized: "graph.legend.arrow.shorter",
                         defaultValue: "To the cited document"))
        if hasCollections || hasCentralFiles { notPrintedItem }
    }

    /// The archives, in fewer words, which are true of a central file too.
    private var notPrintedItem: some View {
        item(color: .teal, text: String(
            localized: "graph.legend.unit.short",
            defaultValue: "Not printed"))
    }

    /// The gray circles, in the reference list's words.
    private var fartherItem: some View {
        item(color: .secondary.opacity(0.5), text: String(
            localized: "graph.legend.extended",
            defaultValue: "Further hops"))
    }

    /// The arrow, and what it means.
    private func arrowItem(_ text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: "arrow.right")
                .font(.system(size: 8, weight: .semibold))
            Text(text)
        }
    }

    /// One color of the graph, and what it means.
    private func item(color: Color, text: String) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color.opacity(0.45))
                .frame(width: 8, height: 8)
            Text(text)
        }
    }
}

// MARK: - TimelineBrushView

/// Interactive time-range brush docked beneath the timeline canvas
/// (Session 162, dense-graph deconfliction recommendation 2).
///
/// The strip shows the graph's full date extent with a faint density mark per
/// dated document. Dragging across empty space selects a window; dragging
/// inside the window moves it; dragging its edges resizes it. While a window
/// is active the timeline axis zooms to it, dated nodes outside disappear,
/// and what's inside is grouped again on the zoomed scale, so zooming in
/// takes the groups of dates apart. The clear button (and a brush narrower than 2% of the
/// range) resets to the full extent.
///
/// The calendar at its end opens *Dates*, the two days that the three maps' *Dates* chooses (row L217, the owner's answer 1127): a drag was
/// the only way to a shorter range, which VoiceOver and a keyboard don't make, and on an iPhone a point of the strip can be weeks.
struct TimelineBrushView: View {

    @Bindable var vm: CrossReferenceGraphViewModel

    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif
    /// Whether *Dates* is open.
    @State private var showsDates = false

    /// The identifier of the button that opens *Dates*; those in it begin with this one.
    static let datesIdentifier = "graph.dates"

    /// Drag interpretation, chosen from the gesture's start location.
    private enum DragMode {
        case create(anchor: TimeInterval)
        case move(offset: TimeInterval)
        case resizeLower
        case resizeUpper
    }
    @State private var dragMode: DragMode? = nil

    var body: some View {
        if let fullRange = vm.timelineFullDateRange {
            HStack(spacing: 8) {
                Text(Self.endpointLabel(fullRange.lowerBound))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                brushTrack(fullRange: fullRange)
                    .frame(height: 22)
                Text(Self.endpointLabel(fullRange.upperBound))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                if vm.timelineBrushRange != nil {
                    Button {
                        vm.setTimelineBrush(nil)
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .controlHelp(
                        String(localized: "graph.brush.clear.a11y",
                               defaultValue: "Clear time range"),
                        detail: String(localized: "graph.brush.clear.help",
                                       defaultValue: "Show the full date range again"),
                        systemImage: "xmark.circle.fill"
                    )
                }
                if let days = vm.timelineDays { datesButton(over: days) }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .background(.bar)
            .overlay(alignment: .top) { Divider() }
        }
    }

    /// The calendar that opens *Dates*, as a popover, or on an iPhone as a sheet.
    ///
    /// It's the size of a bar's button and grows no further than one, so that at the largest text sizes the strip keeps its room; a touch held
    /// on it shows it large. What it takes of a touch reaches past what it draws, as far as the strip's own edges and a little over and under it.
    private func datesButton(over days: ClosedRange<Int32>) -> some View {
        let name = String(localized: "semanticMap.scope.dates", defaultValue: "Dates"), reach = Self.datesReach
        return Button { showsDates = true } label: {
            Label(name, systemImage: "calendar").labelStyle(.iconOnly)
                .frame(height: 22)
                .padding(reach)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.tint)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        // The strip is as tall as it was, whatever the button takes of a touch.
        .padding(EdgeInsets(top: -reach.top, leading: -reach.leading, bottom: -reach.bottom, trailing: -reach.trailing))
        .accessibilityShowsLargeContentViewer { Label(name, systemImage: "calendar") }
        #if os(macOS)
        .help(name)
        #endif
        .accessibilityIdentifier(Self.datesIdentifier)
        .popover(isPresented: $showsDates, arrowEdge: Self.datesArrowEdge) {
            DateRangePanel(days: days, range: vm.timelineDates, words: vm.timelineDatesWords, longestWords: Self.longestDatesWords,
                           isSheet: isCompact, identifiers: Self.datesIdentifier, choose: { vm.showTimeline(dated: $0) },
                           clear: { vm.setTimelineBrush(nil) })
        }
    }

    /// Whether *Dates* is a sheet.
    private var isCompact: Bool {
        #if os(iOS)
        horizontalSizeClass == .compact
        #else
        false
        #endif
    }

    /// The side of the calendar *Dates* opens on: over it, since the strip stands at the window's foot. An iPad's system picks the side with
    /// room, as it does for the maps' own (`SemanticMapSpikeView.datesArrowEdge`).
    private static var datesArrowEdge: Edge? {
        #if os(macOS)
        .top
        #else
        nil
        #endif
    }

    /// How far past the calendar it still takes a touch, or on the Mac a click: over and under it, to the strip's end, and up to the clear
    /// button. A finger has 44 points from top to bottom.
    private static let datesReach: EdgeInsets = {
        #if os(macOS)
        EdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 12)
        #else
        EdgeInsets(top: 11, leading: 8, bottom: 11, trailing: 12)
        #endif
    }()

    /// The longest things that can stand under the two days, for which *Dates* has room from the start (``DateRangePanel``).
    private static let longestDatesWords: [String] = {
        let longest = SemanticMapDateRange(SeriesMapArtifacts.day(year: 1888, month: 9, day: 28), SeriesMapArtifacts.day(year: 1988, month: 9, day: 28))
        return [CrossReferenceGraphDisplay.datesRule, CrossReferenceGraphDisplay.datesSentence(dated: 8_888, of: 8_888, in: longest)]
    }()

    /// The draggable track: density marks, the selection window, edge handles.
    private func brushTrack(fullRange: ClosedRange<TimeInterval>) -> some View {
        // Captured in body so the Canvas closure never reads the view model.
        let dates = Array(vm.nodeDateValues.values)
        let brush = vm.timelineBrushRange
        let fullSpan = fullRange.upperBound - fullRange.lowerBound

        return GeometryReader { geo in
            let width = max(geo.size.width, 1)
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 5)
                    .fill(Color.secondary.opacity(0.1))

                // Density marks — one faint tick per dated document.
                Canvas { ctx, size in
                    for t in dates {
                        let x = CGFloat((t - fullRange.lowerBound) / fullSpan) * size.width
                        var line = Path()
                        line.move(to: CGPoint(x: x, y: 4))
                        line.addLine(to: CGPoint(x: x, y: size.height - 4))
                        ctx.stroke(line, with: .color(.secondary.opacity(0.45)), lineWidth: 1)
                    }
                }

                if let brush {
                    let lowerX = CGFloat((brush.lowerBound - fullRange.lowerBound) / fullSpan) * width
                    let upperX = CGFloat((brush.upperBound - fullRange.lowerBound) / fullSpan) * width
                    RoundedRectangle(cornerRadius: 5)
                        .fill(Color.accentColor.opacity(0.2))
                        .overlay(
                            RoundedRectangle(cornerRadius: 5)
                                .strokeBorder(Color.accentColor.opacity(0.6), lineWidth: 1)
                        )
                        .frame(width: max(upperX - lowerX, 4))
                        .offset(x: lowerX)
                }
            }
            .contentShape(Rectangle())
            .gesture(brushGesture(fullRange: fullRange, width: width))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(localized: "graph.brush.a11y",
                                   defaultValue: "Timeline range filter"))
        // It said to drag, which VoiceOver can't do here. *Dates*, at the strip's end, can be opened by anyone (L217).
        .accessibilityHint(String(localized: "graph.brush.a11y.hint",
                                  defaultValue: "Shows part of the timeline. Choose its days in Dates."))
    }

    /// Create / move / resize gesture over the track.
    private func brushGesture(
        fullRange: ClosedRange<TimeInterval>,
        width: CGFloat
    ) -> some Gesture {
        let fullSpan = fullRange.upperBound - fullRange.lowerBound
        let minSpan = fullSpan * 0.02

        func time(atX x: CGFloat) -> TimeInterval {
            fullRange.lowerBound + Double(min(max(x / width, 0), 1)) * fullSpan
        }
        func xPosition(_ t: TimeInterval) -> CGFloat {
            CGFloat((t - fullRange.lowerBound) / fullSpan) * width
        }

        return DragGesture(minimumDistance: 2)
            .onChanged { value in
                if dragMode == nil {
                    let startX = value.startLocation.x
                    if let brush = vm.timelineBrushRange {
                        let lowerX = xPosition(brush.lowerBound)
                        let upperX = xPosition(brush.upperBound)
                        if abs(startX - lowerX) < 10 {
                            dragMode = .resizeLower
                        } else if abs(startX - upperX) < 10 {
                            dragMode = .resizeUpper
                        } else if startX > lowerX && startX < upperX {
                            dragMode = .move(offset: time(atX: startX) - brush.lowerBound)
                        } else {
                            dragMode = .create(anchor: time(atX: startX))
                        }
                    } else {
                        dragMode = .create(anchor: time(atX: startX))
                    }
                }
                let current = time(atX: value.location.x)
                switch dragMode {
                case .create(let anchor):
                    let lower = min(anchor, current)
                    let upper = max(anchor, current)
                    if upper - lower >= minSpan {
                        vm.setTimelineBrush(lower...upper)
                    }
                case .move(let offset):
                    guard let brush = vm.timelineBrushRange else { return }
                    let span = brush.upperBound - brush.lowerBound
                    var lower = current - offset
                    lower = min(max(lower, fullRange.lowerBound),
                                fullRange.upperBound - span)
                    vm.setTimelineBrush(lower...(lower + span))
                case .resizeLower:
                    guard let brush = vm.timelineBrushRange else { return }
                    let lower = max(min(current, brush.upperBound - minSpan),
                                    fullRange.lowerBound)
                    vm.setTimelineBrush(lower...brush.upperBound)
                case .resizeUpper:
                    guard let brush = vm.timelineBrushRange else { return }
                    let upper = min(max(current, brush.lowerBound + minSpan),
                                    fullRange.upperBound)
                    vm.setTimelineBrush(brush.lowerBound...upper)
                case nil:
                    break
                }
            }
            .onEnded { _ in dragMode = nil }
    }

    /// Short month-year label for the strip's endpoints.
    private static func endpointLabel(_ t: TimeInterval) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.setLocalizedDateFormatFromTemplate("MMM y")
        return formatter.string(from: Date(timeIntervalSinceReferenceDate: t))
    }
}

// MARK: - Saving the graph (#1990)

/// The graph's two saves, as the toolbar's Save As menu and the reference list's offer them (#1990):
/// every document the graph holds as drawn, as a working corpus or as the seeds of an Archives Visit.
///
/// Version history:
///   1.0 — 2026-11-27 (#1990, L42): initial implementation
struct GraphSaveActions {
    /// Whether the graph holds a document to save and no save is being prepared.
    let isEnabled: Bool
    /// Asks to save the documents as a working corpus.
    let saveAsWorkingCorpus: () -> Void
    /// Opens the Archives Visit picker over the documents.
    let addToArchivesVisit: () -> Void
}

/// The Save As menu's two items, one definition for the toolbar's menu and the reference list's (#1990).
///
/// Version history:
///   1.0 — 2026-11-27 (#1990, L42): initial implementation
struct GraphSaveMenuItems: View {
    /// The saves the two items run.
    let actions: GraphSaveActions

    var body: some View {
        Button(action: actions.saveAsWorkingCorpus) {
            Label(String(localized: "graph.save.corpus", defaultValue: "Working Corpus…"),
                  systemImage: "tray.full")
        }
        Button(action: actions.addToArchivesVisit) {
            Label(String(localized: "graph.save.visit", defaultValue: "Archives Visit…"),
                  systemImage: "building.columns")
        }
    }
}

// MARK: - GraphSheetCanvas

/// A document's graph, drawn at the scale and offset it's shown at (row L190).
///
/// A graph with an opened group can be laid out on a sheet four times as wide as its canvas. Drawn in a view of that size and
/// then scaled, it came out blank on a 13-inch iPad, whose sheet was past the 8,192 pixels that one surface could have there,
/// and where it did come out it took sixteen times the memory of what was on the screen. This view is the canvas's size, and
/// scales what it draws. So a graph is also sharp when the reader zooms in.
///
/// The hit areas over it are views, scaled and moved by the same two values with `.scaleEffect` about the middle and `.offset`,
/// so a point of the sheet is where a touch on it lands. Both values animate, and Reset View moves the drawing with them.
///
/// Version history:
///   1.0 — 2026-12-30 (row L190): initial implementation
@Animatable
struct GraphSheetCanvas: View {
    /// The magnification, about the middle.
    var scale: CGFloat
    /// How far the reader has moved the graph.
    var offset: CGSize
    /// The size of the sheet the graph is laid out on, whose middle is the canvas's.
    @AnimatableIgnored var sheet: CGSize
    /// Draws the graph in the sheet's own coordinates, given its size.
    @AnimatableIgnored var draw: (inout GraphicsContext, CGSize) -> Void

    var body: some View {
        Canvas { context, size in
            context.translateBy(x: size.width / 2 + offset.width, y: size.height / 2 + offset.height)
            context.scaleBy(x: scale, y: scale)
            context.translateBy(x: -sheet.width / 2, y: -sheet.height / 2)
            draw(&context, sheet)
        }
    }
}

// MARK: - GraphEmptyCanvas

/// The empty canvas behind a graph's nodes, which takes hits and acts on none (#1517).
///
/// Each graph that pans — this one, the co-mention network, the volume graph and the archival
/// network — draws its canvas with `.allowsHitTesting(false)` under small hit areas, with its drag,
/// pinch and double-tap on the stack above. A gesture is found by hit-testing, so with nothing
/// hit-testable under the pointer or finger it never starts: a drag across empty canvas panned
/// nothing, and only a drag that began on a node did (measured on `v2` @ `284f52c8`, iPad Pro
/// 13-inch (M5) simulator, iOS 27.0, in this graph and the volume graph; on the Mac by
/// `tools/hover-region-probe`, #1471). Laid as a `.background` after the graph's `.offset` and
/// before its gestures, this clear, shaped view covers the canvas however far the graph is panned
/// and puts empty space within those gestures' reach, while a node's hit area, above it, still
/// takes a click or tap on the node. Measured with it on the same iPad: a drag across empty canvas
/// pans this graph (in its own window), the co-mention network and the archival network, and a
/// double-tap there resets the view.
///
/// In the sheets an iPhone shows (review round 1, iPhone 17 simulator, iOS 26.5, the committed
/// code): a one-finger drag starting on empty canvas panned this graph at both detents, the volume
/// graph, the co-mention network and the archival network, ten drags of ten, and a double-tap there
/// reset each; on the iPad the volume graph's sheet panned and reset too. On `v2` @ `284f52c8` the
/// same drags panned none of this graph, the volume graph or the co-mention network, and a downward
/// drag on this graph's empty canvas at the `.large` detent took the sheet down to `.medium`; with
/// the canvas, that drag pans the graph, and the sheet is resized from its grabber and title bar,
/// measured there. Round 0's iPhone note, that a drag starting on empty canvas still panned nothing
/// in this graph's sheet, did not reproduce. On the Mac the shipped constructions were replayed in
/// process (`tools/hover-region-probe`'s event fakes): a drag and a double-click on empty canvas
/// reached nothing on `v2` and pan and reset with the canvas, and a click there reaches nothing.
/// The real Mac app is not yet checked by eye.
///
/// It carries no gesture of its own, so a click or tap on empty canvas clears nothing — the owner's
/// decision D8 for the document graph, kept for every graph that shares it. The volume graph's Mac
/// canvas adds a clearing click of its own (#1471). Shared, and kept in this file beside
/// `ScrollWheelZoomCatcher`, for that one's reason: a new file needs the xcodegen dance.
///
/// Version history:
///   1.0 — 2026-10-01: #1517
///   1.1 — 2026-10-01: review round 1 — the iPhone sheets and the Mac replay are measured
struct GraphEmptyCanvas: View {
    var body: some View {
        Color.clear
            .contentShape(Rectangle())
            .accessibilityHidden(true)
    }
}

// MARK: - The graph's viewport (R6a, F5)

extension View {
    /// Keeps a graph that zooms and pans inside its own frame: its drawing, and the taps its nodes
    /// take (R6a, F5).
    ///
    /// The four network graphs (the co-mention network, the cross-reference graph, the volume
    /// connection graph and the archival network) zoom and pan their canvas with `.scaleEffect` and
    /// `.offset`, which move the drawing without moving the frame it was laid out in. None clipped
    /// it, so a graph zoomed in drew over its window's own header (Person Analytics' *Trends* and
    /// *Network*, its scope and focus lines) and, in an iPad window, past the window's edges, over
    /// the main window behind it (R6, PD7 on the iPad and PH11 on the iPhone). Applied to the
    /// `GeometryReader` that holds each canvas, so that the floating controls beside it are left
    /// alone: `clipped()` stops the drawing at the frame, and the rectangle content shape keeps a
    /// node scaled past the frame from taking a tap meant for a control there. Shared, and kept
    /// beside `GraphEmptyCanvas`, for its reason.
    func graphViewportClip() -> some View {
        clipped().contentShape(Rectangle())
    }
}

#if os(macOS)

// MARK: - ScrollWheelZoomCatcher

/// Invisible AppKit view that converts scroll-wheel (and trackpad scroll)
/// deltas over the graph canvas into multiplicative zoom commands — the
/// "scroll wheel" half of spec Section 11's "Pinch or scroll wheel" zoom row.
///
/// Implemented with a local `NSEvent` monitor instead of overriding
/// `scrollWheel(with:)` so the view never has to win hit-testing: clicks,
/// drags, and hover continue to reach the SwiftUI layer beneath. Scroll events
/// outside this view's bounds (or in other windows) pass through untouched.
///
/// Internal (not `private`) as of #307: `PersonCoMentionGraphView` shares this catcher for
/// its own macOS scroll-wheel zoom, so the two graphs keep identical zoom mechanics. Kept in
/// this file rather than extracted — a new file would need the xcodegen + scheme-restore dance.
struct ScrollWheelZoomCatcher: NSViewRepresentable {

    /// Receives a multiplicative zoom factor (> 1 zooms in).
    let onZoom: (CGFloat) -> Void

    func makeNSView(context: Context) -> TrackingView {
        let view = TrackingView()
        view.onZoom = onZoom
        return view
    }

    func updateNSView(_ nsView: TrackingView, context: Context) {
        nsView.onZoom = onZoom
    }

    /// NSView that owns the event monitor for its window's lifetime.
    final class TrackingView: NSView {
        /// Forwarded zoom callback; set by the representable.
        var onZoom: ((CGFloat) -> Void)?
        /// Local scroll-wheel monitor token; installed while in a window.
        private var monitor: Any?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if window == nil {
                removeMonitorIfNeeded()
            } else if monitor == nil {
                monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
                    // The monitor runs on the main thread; assumeIsolated lets us
                    // touch MainActor-isolated NSView state. NSEvent itself is not
                    // Sendable, so only a Bool decision crosses the boundary.
                    let consumed = MainActor.assumeIsolated { () -> Bool in
                        guard let self,
                              let window = self.window,
                              event.window === window else { return false }
                        let location = self.convert(event.locationInWindow, from: nil)
                        guard self.bounds.contains(location),
                              event.scrollingDeltaY != 0 else { return false }
                        self.onZoom?(1 + event.scrollingDeltaY * 0.0035)
                        return true
                    }
                    return consumed ? nil : event
                }
            }
        }

        /// Never participates in hit testing; interaction stays with SwiftUI.
        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        /// Removes the event monitor; safe to call repeatedly.
        private func removeMonitorIfNeeded() {
            if let monitor {
                NSEvent.removeMonitor(monitor)
                self.monitor = nil
            }
        }
    }
}

#endif // os(macOS)

// MARK: - EdgeContextView

/// Displays the plain-text passage from the footnote or editorial note that contained
/// a cross-reference `<ref>` element, with a directional label and "Show more" disclosure.
///
/// Shows up to 3 lines by default; the DisclosureGroup reveals the full text.
/// Only rendered when the edge's `context` is non-nil.
///
/// Version history:
///   1.0 — Session 37: initial implementation
///   1.1 — Session 162: made internal so the reference side panel's detail
///          section (ReferenceListPanel) can reuse it
struct EdgeContextView: View {

    let context: String
    let directionLabel: String

    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Divider()

            Text(directionLabel)
                .font(.caption2)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            if isExpanded {
                Text(context)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text(context)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }

            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isExpanded.toggle()
                }
            } label: {
                Text(isExpanded
                     ? String(localized: "graph.context.showLess", defaultValue: "Show less")
                     : String(localized: "graph.context.showMore", defaultValue: "Show more"))
                    .font(.caption2)
            }
            .buttonStyle(.plain)
            .foregroundStyle(Color.accentColor)
        }
        .padding(.top, 2)
    }
}

extension DisplayNode {
    /// The SF Symbol drawn inside this node's circle.
    ///
    /// The archive glyph — the same one "View in NARA Catalog" uses — goes on BOTH
    /// archival kinds, a unit and a central-file class, through ``terminatesWalk``. Until
    /// 2026-09-30 it read ``isUnit``, which is false for a class, so a class node was teal but drew
    /// `doc.text`, the glyph of a downloaded document, and the graph help's "Teal nodes with the
    /// building icon" was untrue for every decimal-file citation. It is checked BEFORE
    /// ``isDownloaded`` so neither archival kind can draw `icloud.slash`, which would offer a
    /// download that does not exist.
    var glyphName: String {
        if terminatesWalk { return "building.columns" }
        if let group { return group.isOfDates ? "calendar" : "folder" }
        if !isDownloaded { return "icloud.slash" }
        return "doc.text"
    }
}
