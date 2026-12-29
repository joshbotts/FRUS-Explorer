// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import SwiftData

// BrowserView is iOS-only. macOS uses MainWindowView with a NavigationStack.
#if os(iOS)

// MARK: - BrowserView

/// Root view for the hierarchical FRUS corpus browser.
///
/// Uses `NavigationSplitView` on macOS and iPadOS (regular horizontal size class)
/// for a persistent sidebar, and `NavigationStack` on iPhone for push navigation.
///
/// The sidebar (or root list) always shows the full subseries list so the user can
/// jump between subseries without backtracking.
///
/// ## Settings sheet coordination
/// The Settings sheet presentation flag lives in `AppState` (not as a local `@State`)
/// so that `ResetView` can dismiss the sheet programmatically. The sheet carries an
/// `onDismiss` handler (`handleSettingsSheetDismiss`) that completes the post-reset
/// transition to `OnboardingView` only after the sheet has fully animated out,
/// preventing a SwiftUI race where `ContentView` tries to replace this view while
/// a modal is still on screen.
///
/// Version history:
///   1.0 — Session 11: initial implementation
///   1.1 — Session 32: moved Settings sheet flag to `AppState`; added `onDismiss`
///          handler for safe post-reset navigation to `OnboardingView`
///   1.2 — Session 35: macOS fallback — `onChange(of: showSettingsSheet)` ensures
///          `handleSettingsSheetDismiss()` fires even when `onDismiss` is skipped
///          by SwiftUI on programmatic sheet dismissal (known macOS limitation)
///   1.3 — Session 40: pendingSearch observation — opens search sheet pre-filled
///   1.4 — Session 43: showSearch and showCitationLookup promoted to AppState
///   1.5 — Session 44: iOS stackLayout sheets/toolbar buttons removed; Settings/Search/
///          CitationLookup are tabs on iOS; pendingBrowseDocument observer added both platforms
///   1.6 — Session 46: macOS Settings sheet removed (now a Settings scene); gear button
///          removed; handleSettingsSheetDismiss removed; Collections toolbar button added
///   1.7 — Session 50: downloaded-volumes filter toggle in both toolbars; AppState sync
///          via onChange; macOS About sheet
///   1.8 — Session 60: Search and Collections sheets replaced with `.inspector` panel
///          (MacPanel enum); toolbar reorganized — ProjectPickerMenu to .navigation,
///          search tools grouped as .primaryAction, download filter as .secondaryAction
///          with Label; iPad splitLayout retains only picker + filter (tabs cover the rest)
///   1.9 — Session 61: About sheet removed; About is now a Window scene (F-014)
///   2.0 — Session 121: suppress BrowserBreadcrumbBar at .document level; multi-row
///          breadcrumb path was blocking document header on narrow screens (iOS)
///   2.1 — Session 2026-06-07: removed dead `#if os(macOS)` branches — this file has
///          been iOS-only (wrapped in a file-level `#if os(iOS)`) since Session 60's
///          `MainWindowView`/inspector-panel split, which made the nested macOS
///          `.inspector`/`MacPanel`/`showProjectContext`/toolbar code unreachable;
///          `appState.showSearch` (only ever set from the removed branch) was left
///          fully unused — removed from `AppState` in 2.2
///   2.2 — Session 2026-06-07: removed orphaned `appState.showSearch` (see 2.1);
///          `showCitationLookup` remains in AppState for the Citation Lookup sheet
///          (removed from AppState in 2.3 — iOS Citation Lookup is SearchView-local
///          sheet state; macOS is the frus.citationLookup Window scene)
///   2.3 — Session 2026-07-04 (macOS UI audit gap 12): pendingBrowseVolume observer —
///          Cross-Volume Provenance rows dismiss-and-navigate to the cited volume
///          (the volume-grain sibling of the pendingBrowseDocument observer)
///   2.4 — Session 1 / #238 Fix B: iPad (regular width) now uses `stackLayout`
///          (`NavigationStack`) instead of `splitLayout` (`NavigationSplitView`). The nested
///          split inside the `.sidebarAdaptable` TabView overlaid content in the iPadOS
///          floating-top-tab-bar representation; `splitLayout`/`SubseriesListView` are kept
///          unreferenced for easy revert. Breadcrumb also suppressed at regular width (Fix A).
///   2.5 — Session 1 review: Fix A's breadcrumb suppression gated on pad idiom + regular
///          width (size class alone also fired on Plus/Max iPhones in landscape, where the
///          bottom tab bar never occludes the bar)
///   2.6 — #486: the "Working on:" banner moved INSIDE the NavigationStack — a top
///          `.safeAreaInset` on `BrowserView()` (applied by `BrowserTabView`) drew over the
///          navigation bar rather than below it. It is now an inset on the `CorpusView` root
///          and folded into the per-level breadcrumb inset, so it appears at every Browse
///          depth and reserves space below the bar.
///   2.7 — #498: `.statusBarHidden(false)` on each analysis sheet's content, outside the inner
///          NavigationStack — the actual fix for the rotation deadlock the orientation lock was
///          only mitigating. See the note above the sheet declarations.
///   2.8 — Wave R / R-9: `appState.indexingPipeline` is back-filled into the view model by
///          an `onChange` observer, alongside the #324 `downloadManager` one it was always
///          missing. Bootstrapping from `.onAppear` can capture a nil pipeline, which made
///          every compilation report "Index Required" for the rest of the session.
///   2.9 — Wave R / R-8: the analysis menu and the downloaded-only filter name themselves in
///          their `Label`s instead of relying on `.controlHelp` / `.accessibilityLabel` alone.
///          An item collapsed into the iPadOS toolbar overflow takes its accessible name from
///          the label closure, so the analysis menu announced "chart.bar.xaxis". Adds the
///          `#if DEBUG` `uiTestOverflowFillerItems` seam that lets a UI test reach that state.
///   Session 09: `pendingBrowseVolume` resolves against the unfiltered manifest —
///         the filtered-groups lookup silently dropped hand-offs to undownloaded
///         volumes, which the subject pivot routinely targets.
///   2.10 — Session 2026-08-11: #833 — the Archival Analytics row produces a hand-off instead
///          of presenting its own sheet, so iOS has one presenter of that surface
///   2.11 — F-2 follow-up: the two-pane's list pane is conditional on the LEVEL as well as the
///          width. A document brings the Research rail with it, and three columns measured
///          451.5pt of reader on a 13-inch iPad. `BrowseTwoPaneMetrics` holds the rule; the
///          detail pane's Back is coupled to it, or a handed-off document at depth 1 has neither
///   2.12 — #1301: the REUSE CONTRACT is written down at `levelView` — a level view rendered in
///          the detail pane may be reused across two values of the same case, so every load task
///          in one must be keyed. Doc comment only here; the keys are in the level views
///   2.13 — #1301 round 3: the contract records WHERE each level's gate is, because the key
///          assertions round 2 added pin a key's identity and not a view's use of it — a mutant
///          reverted three call sites to bare `.task`s with every suite green. The two reachable
///          self-to-self steps are walked; the other two levels hold identity-carrying state
///   2.14 — #1365: the Topic index is bound to the view model's `topicIndex`, which a hand-off
///          posts into; the index's search, chip and sheet live there too, so the two-pane's Back
///          and a layout change across its gate return the reader to the area they left
///   2.15 — #1367 (with #1363's title half): the two-pane's one bar names the detail level. The
///          list pane's `CorpusView` writes no title, display mode or question to it; the
///          container titles the empty path "FRUS Corpus" and carries the research question once;
///          People pins its title inline there. The comments that said the bar already named the
///          level are corrected
///   2.16 — #1431: the two-pane's list pane is handed `vm.navigationPath.first`, so the corpus-root
///          door the detail pane was opened from is marked; the stack's root is handed nothing
///   2.17 — #1363 (the state half): what a reader sets on Archives, All Volumes and Editors lives
///          in the view model's per-level memory, bound through `memoryBinding(for:_:)`, so the
///          two-pane's Back — which builds the level beneath anew — and a crossing of its gate
///          return the reader to it
///   2.18 — #1363 review round 1: a collection's expanded lists join the per-level memory, and
///          `CorpusView`'s search is the view model's `rootSearch`, so the list pane dropped beside
///          a document, or rebuilt across the gate, comes back holding it
///   2.19 — lane HYG (2026-10-01): `splitLayout` and the `SubseriesListView` / `SubseriesRowView`
///          it alone drew are deleted. Nothing had called them since 2.4 kept them "for easy
///          revert"; F-2's `twoPaneLayout` is the iPad layout that revert would have restored
///   2.20 — 2026-11-06: the editors' annotations design, lane C — `levelView` mounts the
///          `.annotations` axis and a layer's `.annotationCategory` page
///   2.21 — 2026-11-06: lane D — consumes `AppState.pendingBrowseAnnotationLayer`
///          (`consumePendingAnnotationLayer`), on change and in the appear-time drain
///   2.22 — L37 (F11): the two-pane gate's note says that crossing it builds the reader anew,
///          and where the reader keeps its rail through that
///   2.23 — L56: the Chronology sheet takes the shared container, since its range's save writes a
///          working corpus
///   2.24 — L79: consumes `AppState.pendingBrowseCluster`, the semantic map's card opening its document's
///          cluster on the Semantic Clusters axis
///   2.25 — L109 (#2043): a document level's reader is told when Back went to it (`BrowserViewModel.pathWentBack`),
///          which the two-pane layout hands a new document in place, so that Back keeps the rail as the reader left it
///   2.26 — L162 (#2315): hands the view model `AppState`'s answers about a volume, which Browse's lists and pages
///          hear change: whether it's on the device, whether it's in the index, and how many of its passes have ended
///   2.27 — 2026-12-29 (row L188): consumes `AppState.pendingBrowseArchives`, Archival Analytics' Flows opening a central
///          file's page on the Archives axis
struct BrowserView: View {

    @Environment(AppState.self) private var appState
    /// #338 step 2: this scene's identity, so a word-cloud hand-off is addressed to THIS window.
    @Environment(\.sceneID) private var sceneID
    /// The shared container, re-injected into the three analytics sheets (#258 P3 review).
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: BrowserViewModel?
    /// This container's measured width, driving the F-2 two-pane gate.
    ///
    /// `onGeometryChange` rather than a wrapping `GeometryReader`: a GeometryReader around the
    /// whole body would change this view's layout semantics (it fills and aligns topLeading),
    /// which is a large side effect for a number. This reads the width the container was actually
    /// given — which, unlike the horizontal size class, already excludes the tab sidebar.
    @State private var containerWidth: CGFloat = 0

    // The Subject Explorer hand-off waiting for the `.subjects` level (#1023) is not held here: it
    // lives in the view model's `topicIndex` (#1365), beside the index's search, chip and sheet,
    // because the two-pane mounts a new index on Back and when the layout crosses its gate, and
    // the reader's state has to outlive every one of them. `consumePendingSubjectExplorer` posts
    // into it; the corpus-root Topics row resets it (`BrowserViewModel.openTopicIndex()`).

    // Corpus Analytics / Chronology are presented as sheets from the Browse toolbar. These items
    // MUST live inside BrowserView's own NavigationStack/NavigationSplitView — when they were
    // declared on `BrowserView()` from BrowserTabView (outside the nav container) they were silently
    // dropped and the features became unreachable on iPhone and iPad.
    @State private var showAnalytics = false
    @State private var analyticsParameters: AnalyticsParameters?
    @State private var showPersonAnalytics = false
    @State private var showCrossRefAnalytics = false
    /// Series Maps (the semantic map, its lenses and slices, and the series' chronology and cross-references beside it
    /// on an iPad), presented as ONE item that
    /// carries its continuation — the #862 rule. The first shape here was
    /// `isPresented:` Bool beside a sibling `continuedSemanticMap` @State, and the B-7
    /// cluster focus found the trap live on device: the sheet's content closure read the
    /// sibling as `nil` even though the presenting function had just written it, so the
    /// map opened whole-corpus and the focus silently vanished. Carrying the request IN
    /// the item is what makes the write and the presentation one fact.
    @State private var semanticMapSheet: SemanticMapSheetItem?
    @State private var showChronology = false
    @State private var chronologyParameters: ChronologyParameters?
    // #498: every one of these sheets presents a view that opens its OWN NavigationStack, which
    // nests a second SwiftUI graph host inside the window's. Rotating one of them while a
    // platform-backed text field inside it has been focused makes UIKit re-enter that nested host
    // through `-[UIViewController _traitCollectionDidChange:]` to resolve `childForStatusBarHidden`,
    // reading a preference out of the transaction that is still building it — the AttributeGraph
    // cycle. Authoring `.statusBarHidden(false)` on the view handed to `.sheet` (OUTSIDE the inner
    // NavigationStack) gives that query a locally-resolvable answer, so it never recurses. The
    // placement is the fix: the identical modifier applied INSIDE the inner NavigationStack still
    // wedges. Measured on iPhone 17 Pro Max, iOS 26: 29,040,997 cycle detections + a hang before,
    // 0 after; see the sibling coverage in `AnalyticsRotationTests`.
    // showCitationLookup lives in AppState (promoted in Session 43) so that macOS
    // menu commands and future iOS tab navigation can trigger it. On iOS, Search/
    // Citation Lookup/Settings are persistent tabs (MainTabView) — BrowserView
    // itself only reacts to ProjectPickerMenu taps (→ Research tab) and
    // pendingBrowseDocument/filterDownloadedOnly below.

    @Environment(\.horizontalSizeClass) private var sizeClass
    /// Gates the semantic map onto its own window where one opens (F-25 / CW-9a; ``AuxWindowGate``).
    @AuxWindowGate private var opensAuxWindows
    /// Opens the value-based `semanticMapScene`.
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        @Bindable var appState = appState
        Group {
            if let vm = viewModel {
                // #238 Fix B: use the NavigationStack layout on every size class. A
                // NavigationSplitView nested inside the `.sidebarAdaptable` TabView is an
                // unsupported composition on iPadOS 26 — in the collapsed floating-top-tab-bar
                // representation the nested detail column mis-computes its top safe area and
                // overlays content that can't be scrolled into view. NavigationStack-per-tab is
                // the shape Apple documents for `.sidebarAdaptable`: the tab sidebar remains the
                // persistent rail and the subseries list is the stack root (`CorpusView`).
                //
                // The `NavigationSplitView` layout this replaced (`splitLayout`, with its
                // `SubseriesListView`) was kept unreferenced for a revert until lane HYG deleted it.
                // See Planning/Completed/Issues-233-243-Plan.md Session 1 and Planning/Completed/BigPicture-iPadMacParity.md.
                //
                // **F-2**: where there is genuinely room, that stack becomes the DETAIL half of a
                // two-pane layout with the subseries list beside it. The shape is
                // `twoPaneLayout`; the safe-area question #238 makes unavoidable was measured
                // before this was written (see `F-2-two-pane-design.md` §6). A plain `if/else` in
                // a ViewBuilder, never `AnyView` — `levelView`'s doc comment explains that
                // erasing structural identity here restarts `DocumentView`'s document load on
                // every navigation. Crossing the gate itself builds the reader anew, which keeps
                // its rail as it was (L37, F11: `ReaderRebuildLedger`, in `DocumentView.swift`).
                if isTwoPane {
                    twoPaneLayout(vm: vm)
                } else {
                    stackLayout(vm: vm)
                }
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        // Measured in a `.background`, NOT with `.onGeometryChange` on the `Group` above: a
        // `Group` applies its modifiers to EACH CHILD rather than to a container, so the reading
        // was per-branch and never the content width the gate needs. A background overlay does
        // not participate in layout, so this measures without changing anything.
        .background {
            GeometryReader { proxy in
                // `onChange(initial: true)` rather than `.onAppear` plus `.onChange`: one modifier
                // instead of two, and — less obviously — it keeps this measurement from being an
                // `.onAppear` at all. `HandoffVisibilityTests` scans BrowserView for the
                // appear-time hand-off drain, and an extra `.onAppear` here captured that scan and
                // failed the suite on a change that had nothing to do with hand-offs. (The scan is
                // now bounded properly too, so this is belt and braces — but one modifier is
                // better than two regardless.)
                Color.clear
                    .onChange(of: proxy.size.width, initial: true) { _, width in
                        containerWidth = width
                    }
            }
        }
        .onChange(of: appState.pendingBrowseDocument) { _, _ in
            consumePendingBrowseDocument()
        }
        // Volume-grain sibling of the observer above (UI audit gap 12): Cross-Volume
        // Provenance rows and the Session-9 subject pivot hand off a volume id; push
        // its browser level and clear. Resolve from the UNFILTERED manifest — the old
        // lookup through `allSubseriesGroups` respected the "downloaded only" filter,
        // silently dropping hand-offs to undownloaded volumes, which the subject
        // pivot's cross-corpus list routinely targets (VolumeView shows its own
        // Download placeholder for those).
        .onChange(of: appState.pendingBrowseVolume) { _, _ in
            consumePendingBrowseVolume()
        }
        .onChange(of: appState.pendingSubjectExplorer) { _, _ in
            consumePendingSubjectExplorer()
        }
        .onChange(of: appState.pendingBrowseAnnotationLayer) { _, _ in
            consumePendingAnnotationLayer()
        }
        .onChange(of: appState.pendingBrowseCluster) { _, _ in
            consumePendingBrowseCluster()
        }
        .onChange(of: appState.pendingBrowseArchives) { _, _ in
            consumePendingBrowseArchives()
        }
        .onChange(of: appState.filterDownloadedOnly) { _, flag in
            viewModel?.filterDownloadedOnly = flag
        }
        .sheet(isPresented: $showAnalytics) {
            // `onNavigate`: the scope bar's Topic-index door leaves for the Browse tab underneath
            // this sheet, and this view is that tab — so without closing first the index opens
            // where nobody can see it (#1274). The same argument as `dismissCrossRefSheet` below.
            AnalyticsView(initialParameters: analyticsParameters,
                          onNavigate: { showAnalytics = false })
                .environment(appState)
                // #258 P3 review (INFO, taken): the shared scope bar hosts a @Query;
                // sheets inherit the WindowGroup's container today, but re-injecting
                // matches the SearchView convention and survives a future #241-program
                // move of these views into their own window scenes.
                .modelContainer(modelContext.container)
                // #338 step 5: publish this window's scene id so AnalyticsView's "open in Search"
                // hand-off targets THIS window (a sheet doesn't reliably inherit `\.sceneID`) —
                // matching the sibling CrossRef-Analytics / Chronology sheets below.
                .environment(\.sceneID, sceneID)
                // Wave B fix: the default form sheet (~540pt) is too narrow for the consolidated
                // filter row and cramps the chart. `.page` sizing gives the sheet a wider canvas on
                // iPad (a no-op on compact iPhone, which uses the full-height sheet regardless).
                .presentationSizing(.page)
                // #498: author the status-bar preference HERE, on the view handed to `.sheet`,
                // outside AnalyticsView's own NavigationStack. See the note below.
                .statusBarHidden(false)
        }
        .sheet(isPresented: $showPersonAnalytics) {
            PersonAnalyticsView(onNavigate: { showPersonAnalytics = false })
                .environment(appState)
                .modelContainer(modelContext.container)
                // #1274: this was the one of the four analytics sheets here that never published
                // this window's scene id, and the shared scope bar now both addresses its
                // Topic-index hand-off with it and withholds the door when it is nil. **Measured
                // on the simulator, a sheet DOES inherit `\.sceneID` from the tab shell**, so this
                // line changes no behaviour today — it makes the sheet match its three siblings
                // rather than rest on that inheritance. The repo's re-injection comments say a
                // sheet does not reliably inherit it; the probe that settled this said otherwise.
                .environment(\.sceneID, sceneID)
                // #498: same fix, same reason — this sheet's two person-search fields reproduced
                // the cycle too (bounded, ~30 detections per rotation rather than a wedge, but the
                // same defect). One line here covers every field on the sheet.
                .statusBarHidden(false)
        }
        .sheet(item: $semanticMapSheet) { sheet in
            // A sheet, matching its siblings — and note this is an iOS-only presentation. On macOS
            // the same view is a Window scene, because an MTKView in a SwiftUI sheet there draws,
            // presents, and never reaches the screen. That is an AppKit `SheetPresentationWindow`
            // behaviour; UIKit presents a sheet as a view controller and the map renders. Verified
            // on the simulator rather than assumed, because the macOS failure looked exactly like
            // this and cost two sessions.
            //
            // `item:` rather than `isPresented:` + a sibling request var — see the state
            // declaration for the measured #862 staleness this closes.
            SemanticAnalyticsView(appState: appState, continued: sheet.request,
                                  onNavigate: { semanticMapSheet = nil })
                .environment(appState)
                .modelContainer(modelContext.container)
                .environment(\.sceneID, sceneID)
                .statusBarHidden(false)
        }
        .sheet(isPresented: $showCrossRefAnalytics) {
            CrossReferenceAnalyticsView(onNavigate: dismissCrossRefSheet)
                .environment(appState)
                .modelContainer(modelContext.container)
                // #338 step 4: publish this window's scene id so the analytics view's document /
                // volume open actions target THIS window (a sheet doesn't reliably inherit it).
                .environment(\.sceneID, sceneID)
                // #498: prophylactic. This sheet has no text field today, so it does not currently
                // reproduce — but it is the same sheet → own-NavigationStack shape, and adding a
                // field later would silently re-open the defect.
                .statusBarHidden(false)
        }
        .sheet(isPresented: $showChronology) {
            ChronologyView(initialParameters: chronologyParameters)
                .environment(appState)
                // L56: the range's save writes a working corpus through `\.modelContext`. Re-injected
                // as the analytics sheets above do, though a sheet inherits the container today.
                .modelContainer(modelContext.container)
                // #338 step 2: a sheet doesn't reliably inherit `\.sceneID` (review Finding 1), so
                // publish it explicitly so ChronologyView's Word Cloud button targets THIS window.
                .environment(\.sceneID, sceneID)
                // #498: prophylactic, as above — no text field today, same presentation shape.
                .statusBarHidden(false)
        }
        // Search → Analytics handoff (a capped search offered to "Visualize in Corpus Analytics")
        // and the cross-view → Chronology handoff. Captured into local state before presenting, then
        // cleared on AppState so the observer doesn't refire on the next sheet dismissal.
        // #338 step 3: consume the hand-off only when it is addressed to THIS window's scene, so a
        // word cloud's / search's Analyze or Chronology hand-off no longer fans its sheet out to
        // every open iPad window. `consumeHandoff` re-reads, target-checks, and clears in one step.
        .onChange(of: appState.pendingAnalytics) { _, _ in consumePendingAnalytics() }
        .onChange(of: appState.pendingChronology) { _, _ in consumePendingChronology() }
        .onChange(of: appState.pendingSemanticMap) { _, _ in consumePendingSemanticMap() }
        .onAppear {
            bootstrapViewModel()
            // Cumulative-review fix: `.onChange` only observes changes made while this view is
            // attached, but the content channels can be set BEFORE BrowserView exists — a
            // Related-Documents row tap or subject-chip pivot from another tab posts the value
            // and switches to Browse via pendingTab, and Browse may be freshly instantiated.
            // Drain anything already pending once the view model exists (bootstrap is
            // synchronous, so it does).
            consumePendingBrowseDocument()
            consumePendingBrowseVolume()
            // Analytics and Chronology were the only two iOS channels with no appear-time drain
            // (#750 / audit H-8, H-11) — and they are the ones whose producers ALWAYS instantiate
            // Browse as part of the same action: `openAnalytics(...)` then `openTab(.browse)`. On a
            // cold launch on another tab, or in a fresh iPad window, `.onChange` never fires for a
            // value set before the view attached, so the sheet never opened and the hand-off sat
            // parked until a later one overwrote it. Repeating the action "worked", which is what
            // made it look intermittent rather than broken.
            consumePendingAnalytics()
            consumePendingSemanticMap()
            consumePendingChronology()
            consumePendingSubjectExplorer()   // #1023 — see the function's doc for why both paths
            consumePendingAnnotationLayer()   // lane D: Person analytics pairs it with openTab(.browse)
            consumePendingBrowseCluster()     // L79: the semantic map's card pairs it with openTab(.browse)
            consumePendingBrowseArchives()    // L188: Archival Analytics' Flows pairs it with openTab(.browse)
        }
        // #324: under FRUS_UI_TEST_MODE the browse stack can render before AppState
        // finishes booting the download manager, so the view model would capture nil
        // for the session and report every volume as not-downloaded. Back-fill it the
        // moment the manager appears (a no-op in production, where it exists at boot).
        .onChange(of: appState.downloadManager == nil) { _, isNil in
            if !isNil { viewModel?.attachDownloadManagerIfNeeded(appState.downloadManager) }
        }
        // R-9: the sibling of the #324 back-fill above, and the half that fix left undone.
        // `appState.indexingPipeline` is assigned EARLIER than the download manager (both inside
        // bootDownloadManager), so a view model that captured a nil manager captured a nil
        // pipeline too — and only the manager was ever repaired. Without this, `isIndexed`
        // answered false for every volume for the rest of the session, so CompilationView showed
        // "Index Required" for fully indexed volumes and its "Index Now" button did nothing.
        .onChange(of: appState.indexingPipeline == nil) { _, isNil in
            if !isNil { viewModel?.attachIndexingPipelineIfNeeded(appState.indexingPipeline) }
        }
        // Warm the lazy volume-subject-profiles decode off the main thread while the
        // user is still at the subseries/volume lists, so the first VolumeView push
        // doesn't pay the (small) decode inside its body evaluation. `static let`
        // initialization is thread-safe; later main-thread reads are plain accesses.
        .task {
            Task.detached(priority: .utility) { _ = VolumeSubjectProfilesStore.shared }
        }
    }

    // MARK: - Shared Toolbar Content

    /// Chronology + Corpus Analytics buttons, shared by the split (iPad) and stack (iPhone) layouts.
    /// Declared as `ToolbarContent` so it can be composed into each layout's `.toolbar` *inside* the
    /// navigation container (the only place toolbar items actually render).
    /// Chronology / Corpus Analytics / Word Cloud, grouped into a single explicit
    /// `Menu` rather than three separate `.primaryAction` buttons.
    ///
    /// On iPad the Browse sidebar toolbar previously held five primary items (project
    /// picker, downloaded-only filter, and these three), which iPadOS collapsed into an
    /// auto-overflow "…" control that could fail to open — leaving Corpus Analytics
    /// effectively unreachable from the browser. A dedicated `Menu` is always tappable
    /// and keeps the toolbar to three primary items.
    ///
    /// ## Why the label is a `Label` and not an `Image` (R-8)
    /// This button's name reached VoiceOver as the raw symbol string `chart.bar.xaxis`
    /// whenever iPadOS collapsed it into the navigation-bar overflow. `.controlHelp`'s
    /// `.accessibilityLabel` decorates only the in-bar representation; the overflow row
    /// re-derives its name from the label closure's own content. Naming the `Label`
    /// fixes both representations, and the bar still renders it icon-only.
    @ToolbarContentBuilder
    private var analyticsToolbarItems: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Menu {
                Button {
                    presentChronology(nil)
                } label: {
                    Label(String(localized: "browse.chronology.a11y", defaultValue: "Chronology"),
                          systemImage: "calendar.day.timeline.left")
                }
                Button {
                    presentAnalytics(nil)
                } label: {
                    Label(String(localized: "browse.analytics.a11y", defaultValue: "Corpus Analytics"),
                          systemImage: "chart.bar.xaxis")
                }
                // Person Analytics offers its two halves as a submenu where windows are
                // available, and a single item where they are not (CW-9d). Without the submenu
                // the mode-carrying request would be theoretical: the menu could only ever open
                // Trends, and a reader who wanted the network beside it would have no way to ask
                // for a second window. Where the surface is a sheet, one item is right — a sheet
                // has no side-by-side to offer, and the picker inside it already switches modes.
                if opensAuxWindows {
                    Menu {
                        ForEach(PersonAnalyticsMode.allCases, id: \.self) { mode in
                            Button {
                                presentPersonAnalytics(PersonAnalyticsRequest(mode: mode))
                            } label: {
                                Text(mode.pickerLabel)
                            }
                        }
                    } label: {
                        Label(String(localized: "browse.personAnalytics.a11y",
                                     defaultValue: "Person Analytics"),
                              systemImage: "person.2")
                    }
                } else {
                    Button {
                        presentPersonAnalytics(nil)
                    } label: {
                        Label(String(localized: "browse.personAnalytics.a11y",
                                     defaultValue: "Person Analytics"),
                              systemImage: "person.2")
                    }
                }
                Button {
                    presentCrossRefAnalytics()
                } label: {
                    Label(String(localized: "browse.crossRefAnalytics.a11y", defaultValue: "Cross-Reference Analytics"),
                          systemImage: "point.3.connected.trianglepath.dotted")
                }
                Button {
                    // Through the hand-off, like the word cloud below it: the tab shell is the
                    // single iOS presenter (#833), so this button and the topic/search doors all
                    // reach the same surface. An empty volume set means "no scope".
                    appState.openArchivalScope(.unscoped, from: sceneID)
                } label: {
                    Label(String(localized: "browse.archivalAnalytics.a11y",
                                 defaultValue: "Archival Analytics"),
                          systemImage: "archivebox")
                }
                Button {
                    presentSemanticMap(nil)
                } label: {
                    Label(String(localized: "browse.seriesMaps.a11y",
                                 defaultValue: "Series Maps"),
                          systemImage: SemanticGlyph.feature)
                }
                Button {
                    appState.openWordCloud(.corpus, from: sceneID)
                } label: {
                    Label { Text(String(localized: "browse.wordcloud.a11y", defaultValue: "Corpus Word Cloud")) }
                        icon: { Image(systemName: WordCloudGlyph.symbol) }
                }
            } label: {
                Label(Self.analysisToolsName, systemImage: "chart.bar.xaxis")
            }
            .controlHelp(
                Self.analysisToolsName,
                detail: String(localized: "browse.analysisTools.help.v4",
                               defaultValue: "Chronology, Corpus Analytics, Person Analytics, Cross-Reference Analytics, Archival Analytics, Series Maps, and the corpus Word Cloud"),
                systemImage: "chart.bar.xaxis"
            )
        }
    }

    /// The analysis menu's name, used by BOTH its `Label` (which is what the iPadOS
    /// toolbar overflow reads) and its `.controlHelp` (which is what the in-bar
    /// representation reads). One property so the two can never drift apart — a drift
    /// that is invisible until the toolbar happens to overflow. See R-8.
    /// Computed, not a stored `static let`, so the lookup is re-resolved per render exactly
    /// as the inline `String(localized:)` it replaced was — a stored one would freeze the
    /// locale at first access.
    static var analysisToolsName: String {
        String(localized: "browse.analysisTools.a11y", defaultValue: "Analysis Tools")
    }

    /// The downloaded-only filter's name, shared by both layouts' toolbars. Like the
    /// analysis menu it is read twice — once from the `Label` (the iPadOS overflow row)
    /// and once from `.accessibilityLabel` (the in-bar button) — so it lives in one place.
    private var downloadFilterName: String {
        appState.filterDownloadedOnly
            ? String(localized: "browser.filter.off.a11y",
                     defaultValue: "Show all volumes")
            : String(localized: "browser.filter.on.a11y",
                     defaultValue: "Show downloaded volumes only")
    }

    /// The downloaded-only filter's glyph — filled while the filter is on.
    private var downloadFilterSymbol: String {
        DownloadedFilter.symbol(isOn: appState.filterDownloadedOnly)
    }

    /// The downloaded-only filter's tooltip / VoiceOver hint.
    private var downloadFilterHelp: String {
        appState.filterDownloadedOnly
            ? String(localized: "browser.filter.off.help",
                     defaultValue: "Show all volumes in the corpus, including those not yet downloaded")
            : String(localized: "browser.filter.on.help",
                     defaultValue: "Show only volumes you have downloaded and can browse offline")
    }

    #if DEBUG
    /// The launch-environment key a UI test sets to force this toolbar into the iPadOS
    /// navigation-bar overflow (R-8).
    static let uiTestToolbarOverflowKey = "FRUS_UI_TEST_TOOLBAR_OVERFLOW"

    /// Inert filler toolbar items that exist only to make iPadOS collapse the Browse
    /// toolbar into its overflow control.
    ///
    /// ## Why a seam and not a plain assertion
    /// R-8's defect is observable only once an item has been **re-hosted** into the
    /// overflow: while it sits in the bar, `.controlHelp`'s `accessibilityLabel` is
    /// present and correct, and the raw-symbol name never appears. With no project active no
    /// shipping iPad size collapses the three-item Browse toolbar — measured on iPad Pro
    /// 13-inch (M5) and iPad mini (A17 Pro), portrait — so a UI test that merely looked for
    /// "Analysis Tools" would pass against the bug. This seam creates the state the assertion
    /// is actually about.
    ///
    /// **With a project active the mini DOES overflow, without the seam** (measured 2026-09-18
    /// on iPadOS 26.3, 26.5 and 27.0): the picker's `folder` glyph is a few points wider than
    /// `globe`, the three items no longer fit beside the floating tab bar, and once "…" takes a
    /// slot only the picker and one other item remain — the analysis menu, being last and the
    /// widest, is re-hosted. That is accepted rather than fixed: it stays reachable and named
    /// there (R-8), `ToolbarOverflowAccessibilityTests` guards exactly that, and neither the item
    /// order nor iOS 27's `visibilityPriority(.low)` on the filter keeps it in the bar (both tried).
    ///
    /// Gated twice over, like `UITestVolumeSeeder`: the whole block is `#if DEBUG` (absent
    /// from AppStore and DirectDistribution builds) and it emits nothing unless
    /// ``uiTestToolbarOverflowKey`` is set to `"1"`.
    @ToolbarContentBuilder
    private var uiTestOverflowFillerItems: some ToolbarContent {
        if ProcessInfo.processInfo.environment[Self.uiTestToolbarOverflowKey] == "1" {
            // Six, not three: the item count needed to overflow grows with screen width,
            // and this must hold on the widest installed iPad. Names are unlocalized on
            // purpose — this content cannot reach a shipping build.
            ToolbarItem(placement: .primaryAction) {
                Button { } label: { Label("UI Test Filler 1", systemImage: "1.circle") }
            }
            ToolbarItem(placement: .primaryAction) {
                Button { } label: { Label("UI Test Filler 2", systemImage: "2.circle") }
            }
            ToolbarItem(placement: .primaryAction) {
                Button { } label: { Label("UI Test Filler 3", systemImage: "3.circle") }
            }
            ToolbarItem(placement: .primaryAction) {
                Button { } label: { Label("UI Test Filler 4", systemImage: "4.circle") }
            }
            ToolbarItem(placement: .primaryAction) {
                Button { } label: { Label("UI Test Filler 5", systemImage: "5.circle") }
            }
            ToolbarItem(placement: .primaryAction) {
                Button { } label: { Label("UI Test Filler 6", systemImage: "6.circle") }
            }
        }
    }
    #endif

    // MARK: - Layout Variants: two-pane (F-2)

    /// Whether this container is wide enough for two panes.
    ///
    /// **Measured width, not size class**, and the difference is not pedantry: in the
    /// `.sidebarAdaptable` *sidebar* representation the tab sidebar consumes a column without
    /// changing the horizontal size class, so a `sizeClass == .regular` gate puts a list pane and
    /// a detail pane into whatever is left. The design measured that at roughly **194 pt of
    /// detail** on an 11-inch iPad in portrait — a second pane that makes the first one useless.
    ///
    /// The widths, and the third one that decides whether the list pane survives a *document*,
    /// live in `BrowseTwoPaneMetrics` with the measurements behind them.
    private var isTwoPane: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
            && BrowseTwoPaneMetrics.showsDetailPane(containerWidth: containerWidth)
    }

    /// Whether the deepest level on the path is a document — the only level that brings a second
    /// pane of its own (`DocumentView`'s trailing Research column).
    private func isDocumentLevel(_ vm: BrowserViewModel) -> Bool {
        if case .document = vm.navigationPath.last { return true }
        return false
    }

    /// Whether the corpus list pane belongs on screen right now.
    ///
    /// At every level but the document this is just `isTwoPane`. At a document it additionally
    /// requires room for the Research rail, because otherwise the three columns leave the reader
    /// 451.5 pt on the largest iPad there is — measured, against 752 pt with this rule, and below
    /// the document's own 70 ch measure. `BrowseTwoPaneMetrics` carries the numbers and the
    /// argument.
    private func showsListPane(_ vm: BrowserViewModel) -> Bool {
        BrowseTwoPaneMetrics.showsListPane(containerWidth: containerWidth,
                                           isDocumentLevel: isDocumentLevel(vm))
    }

    /// The subseries list beside the level it opens (UI review F-2).
    ///
    /// ## The shape, and why it is this one
    /// **One outer `NavigationStack` carrying the chrome, and no navigation container in either
    /// pane.** That is `CollectionEditorView.iPadCollectionLayout`'s shape — which contains no
    /// navigation container of its own and hangs its title and toolbar on the `HStack`'s parent —
    /// and it is the only two-pane arrangement that has ever shipped in this app under
    /// `.sidebarAdaptable`. Two sibling stacks, each spanning the tab's top edge, have not. (This
    /// paragraph used to describe a nested stack in the detail pane; that shape was built and
    /// refuted — see the comment above the `detailPane` call below.)
    ///
    /// Neither pane needs a container of its own: **Browse has no `NavigationLink`s at all** —
    /// every row is a `Button` mutating `vm.navigationPath` — so its rows work perfectly well
    /// outside one, and the detail pane RENDERS the path's last level rather than pushing it, with
    /// a Back row of its own (`detailPane`). A `NavigationLink` there would have been inert, which
    /// is what makes Research a different and harder problem.
    ///
    /// ## #238, answered by measurement rather than avoided
    /// A nested navigation container inside a `.sidebarAdaptable` tab is exactly the composition
    /// #238 reverted a `NavigationSplitView` for. Before writing this, the arrangement was stood
    /// up behind a launch argument and measured on a booted iPad in **both** representations: the
    /// detail pane's content begins at y=138 in each, flush with the bar in the floating
    /// representation and below it in the sidebar one, never above it. `F-2-two-pane-design.md`
    /// §6 records the numbers.
    ///
    /// ## What lives where
    /// The three persistent toolbar items are **root-only today** — push a level and the Analysis
    /// Tools menu is gone — so in a two-pane, where the detail is almost always occupied, they
    /// have to hang on the outer container or they become unreachable in practice. There is no
    /// `navigationDestination` in this layout at all: the detail pane renders the level itself,
    /// and a destination on the outer stack would let a level render across both panes.
    ///
    /// ## The bar is the whole window's (#1367)
    /// The `HStack` sits under ONE navigation bar that spans both panes, so what that bar says is
    /// chosen here, for the window — never by a pane that happens to write to it.
    /// - **The list pane writes nothing** (`CorpusView.showsNavigationChrome` is `false`). While it
    ///   wrote its title, `.large` and the research question it won at every depth, because it is
    ///   always on screen: the bar read "FRUS Corpus" over My Scopes, Archives and the Truman
    ///   volume list, and the question ran across the divider into the detail pane.
    /// - **The level's title beats this container's.** An inner `navigationTitle` wins over an
    ///   outer one, so with the list pane silent the bar names the detail level at every depth —
    ///   measured by the B0 probe on iPadOS 26.5 and 27.0 in the sidebar representation. The
    ///   container's own title shows at the empty path — and under a level that sets none, of which
    ///   one is known: the "Collection Unavailable" screen a stale collection id opens
    ///   (`BrowseArchivalCollectionLevel`). It is "FRUS Corpus", what the stack's root shows, so
    ///   the Browse root has one name in both layouts. That is also what the UI tests' Browse-root
    ///   oracle (`navigationBars["FRUS Corpus"]`) reads: titled "FRUS Explorer", as it was, it
    ///   would match nothing at a two-pane's root, and the checks that "FRUS Corpus" is ABSENT
    ///   would pass there whatever happened.
    /// - **Inline throughout.** Every level a row can open either asks for an inline title itself
    ///   or inherits this container's (`.corpus` is a case no row appends), except People, which
    ///   asks for a large one and pins itself inline here
    ///   (`PersonIndexView.pinsInlineTitle`): every anomaly the probe saw around a search — a
    ///   title jumping to the list pane's edge, a question cut at the divider — happened under a
    ///   large title. `UIObstructionTests` scenario 15 checks that the empty path's title sits on
    ///   My Scopes' inline row; without this container's `.inline` it is large.
    /// - **The research question is applied once, here,** as the bar's subtitle: it spans the bar
    ///   it belongs to, needs nothing on the empty-path placeholder, and stays when a document
    ///   drops the list pane. The levels are rendered with `inTwoPane: true`, which turns their
    ///   own copy off. Both panes are therefore inside `WorkingOnSubtitleModifier`, which is why
    ///   it must keep ONE view identity whatever the project: switching the project in this bar's
    ///   picker used to rebuild both panes, emptying a search and reloading a document
    ///   (scenario 16; see the modifier's "One view identity").
    /// - **In the floating tab-bar representation none of this is drawn.** iPadOS gives that slot
    ///   to the tab bar and draws no inline title or subtitle — on Search as well — which the
    ///   owner accepted for now (#1430).
    private func twoPaneLayout(vm: BrowserViewModel) -> some View {
        let listPane = showsListPane(vm)
        return NavigationStack {
            HStack(spacing: 0) {
                // **The list pane is conditional, and the condition is width plus level.** A
                // document brings the Research rail with it, and three columns leave the reader
                // 451.5 pt on a 13-inch iPad — measured. `BrowseTwoPaneMetrics` has the numbers.
                // Dropping it takes `CorpusView` down, which is why its search is the view model's
                // `rootSearch` rather than the view's own state (#1363 review round 1).
                if listPane {
                    // Silent: the bar over both panes is the container's to set (#1367). Handed the
                    // path's root so the door the detail pane was opened from is marked (#1431) —
                    // see `BrowseOpenDoor`. The stack below hands it nothing.
                    CorpusView(vm: vm, showsNavigationChrome: false, openRoot: vm.navigationPath.first)
                        .frame(width: BrowseTwoPaneMetrics.listPaneWidth)
                        // #486: the banner belongs to content inside a navigation container, never
                        // to the container. It renders nothing at pad + regular width, so it costs
                        // this layout nothing — but moving it to the `HStack` would re-open #486
                        // for the compact-width iPad that falls through to `stackLayout`.
                        .safeAreaInset(edge: .top, spacing: 0) { WorkingOnBanner() }

                    Divider()
                }

                // **The detail pane RENDERS the path; it does not push it.** No second navigation
                // container — that shape was built and refuted (design §6a): a nested stack's
                // pushed destination expands to the whole content area and replaces the list pane,
                // and constraining it explicitly does not help. The platform's own two-pane was
                // then tried too (§7.7) and empties itself in the sidebar representation.
                //
                // Rendering directly is not a workaround, it is what Browse already is: there is
                // **no `NavigationLink` anywhere in `FRUSExplorer/Browser/`** — every row is a
                // `Button` mutating `vm.navigationPath`. Selection was always array mutation, and
                // a `NavigationStack` exists to present one thing over its container, which is the
                // opposite of what a detail pane is for.
                detailPane(vm: vm, listPaneShown: listPane)
            }
            // The one bar's title, mode and question — see "The bar is the whole window's" above.
            // The title shows at the empty path; every level that sets its own title beats it.
            .navigationTitle(String(localized: "browser.corpus.title", defaultValue: "FRUS Corpus"))
            .navigationBarTitleDisplayMode(.inline)
            .workingOnSubtitle()
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    ProjectPickerMenu {
                        appState.openTab(.research, from: sceneID)
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        appState.filterDownloadedOnly.toggle()
                    } label: {
                        Label(downloadFilterName, systemImage: downloadFilterSymbol)
                    }
                    .accessibilityLabel(downloadFilterName)
                    .help(downloadFilterHelp)
                }
                analyticsToolbarItems
                #if DEBUG
                uiTestOverflowFillerItems
                #endif
            }
        }
    }

    /// The detail pane: the deepest level on the path, or the empty state.
    ///
    /// ## Back, since there is no stack to supply it
    /// `vm.navigationPath.removeLast()`, shown when there is a parent level to return to **or when
    /// the list pane is absent**. At depth 1 with the list beside it there is nothing to offer —
    /// the parent is the corpus list, already on screen — which is the one respect in which this
    /// is better than the stack's Back rather than merely equal to it.
    ///
    /// **The two conditions are coupled, and decoupling them strands the reader.**
    /// `consumePendingBrowseDocument` *appends*, so a document handed off to a fresh Browse tab — a
    /// Spotlight result, a deep link, Handoff, or a tap in an iPad tool window — lands at depth 1.
    /// With the list pane given up for the reader's width (see `showsListPane`) a `count > 1` rule
    /// would leave that document with no Back and no list — a dead end reachable from each of them. Popping to an empty path also
    /// restores the list pane, because an empty path is not a document level.
    ///
    /// ## Titles and toolbars resolve to the OUTER bar — and the list pane must stay off it
    /// Each level sets its own `navigationTitle` (`SubseriesView`, `VolumeView`,
    /// `CompilationView` and the rest) and several add `.toolbar` items. With no container of
    /// their own these land on the single outer bar. This comment used to stop there and conclude
    /// that the bar names the level the reader is in. It did not, for as long as the list pane's
    /// `CorpusView` wrote a title of its own to the same bar: the build-48 captures show "FRUS
    /// Corpus" over My Scopes, Archives and the Truman volume list, and no level's title anywhere
    /// (#1367, #1363). With the list pane silent the level's title does reach the bar, at every
    /// depth — see "The bar is the whole window's" on `twoPaneLayout`. The toolbar question the
    /// design left open was measured at the same time: in a 1376 pt window nothing overflowed, the
    /// most on the bar being five buttons and a 280 pt search field. 1032 pt was not measured.
    ///
    /// ## The research question is the bar's, not a pane's
    /// `twoPaneLayout` applies `.workingOnSubtitle()` once, to the `HStack`, so the levels here are
    /// rendered with `inTwoPane: true`, which turns their own copy off. That also covers the
    /// document that drops the list pane (see `showsListPane`): the question stays on the bar
    /// whichever panes are present, as the single column shows it at every depth.
    ///
    /// ## State, since there is no stack to keep it (#1363)
    /// This pane holds only the path's last level, so pushing a level takes the one beneath out of
    /// the hierarchy, and Back builds it anew — where a stack keeps it alive underneath. What a
    /// reader sets on a level must therefore live outside its view: Archives' lens, closed eras and
    /// groups and collection search, a collection's expanded lists, and the All Volumes and Editors
    /// searches are the view model's per-level memory (`BrowserViewModel.LevelMemory`), kept for
    /// exactly as long as the level is on the path; the Topic index's is `topicIndex` (#1365); and
    /// the root's search, in the list pane beside this one, is `rootSearch`. Neither `.id(level)`
    /// nor hidden mounted levels would do: the first breaks the reuse contract at `levelView`, and a
    /// hidden level still adds its toolbar items and title to the one bar. **What is still built
    /// anew** is where the level was scrolled to, and a collection row's opened sub-series in
    /// Archives' list; `BrowserViewModel.LevelMemory` says so where the memory is declared.
    @ViewBuilder
    private func detailPane(vm: BrowserViewModel, listPaneShown: Bool) -> some View {
        VStack(spacing: 0) {
            if BrowseTwoPaneMetrics.showsBackControl(pathDepth: vm.navigationPath.count,
                                                     listPaneShown: listPaneShown) {
                HStack {
                    Button {
                        vm.navigationPath.removeLast()
                    } label: {
                        Label(String(localized: "browser.detail.back", defaultValue: "Back"),
                              systemImage: "chevron.backward")
                            .font(.subheadline)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                Divider()
            }

            if let level = vm.navigationPath.last {
                // `inTwoPane`: the level's own research question is off, because the `HStack`
                // carries one for the whole bar, and People pins its title inline (#1367).
                levelView(for: level, vm: vm, inTwoPane: true)
            } else {
                detailPlaceholder
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// What the detail pane shows before anything is chosen.
    ///
    /// A real empty state rather than blank space: the two-pane's first frame has an empty path,
    /// and a bare `Color.clear` beside a populated list reads as a rendering failure.
    private var detailPlaceholder: some View {
        ContentUnavailableView(
            String(localized: "browser.detail.empty.title", defaultValue: "Choose a Subseries"),
            systemImage: "books.vertical",
            description: Text(String(
                localized: "browser.detail.empty.detail",
                defaultValue: "Pick a subseries from the list to browse its volumes, compilations, and documents."))
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func stackLayout(vm: BrowserViewModel) -> some View {
        NavigationStack(path: Binding(
            get: { vm.navigationPath },
            set: { vm.navigationPath = $0 }
        )) {
            CorpusView(vm: vm)
                // #486: the "Working on:" banner, INSIDE the NavigationStack. Applied to
                // `BrowserView()` from the tab wrapper it was drawn over the navigation bar
                // (a top inset on a navigation container is composited into the bar's chrome
                // band, not pushed below it) and clipped the root's three trailing toolbar
                // items. Here it reserves space below the bar, like the per-level breadcrumb.
                // Pushed levels get it from `levelView(for:vm:)`'s inset, so the banner is
                // present at every Browse depth (the #377 Phase 5 intent). Reserves zero
                // height when no project with a research question is active, and renders
                // nothing at all on regular-width iPad (#461/#462 — the research question is
                // a navigation subtitle there instead; see `WorkingOnBanner`).
                .safeAreaInset(edge: .top, spacing: 0) { WorkingOnBanner() }
                .navigationTitle(String(localized: "browser.title", defaultValue: "FRUS Explorer"))
                .navigationDestination(for: BrowserViewModel.BrowserLevel.self) { level in
                    levelView(for: level, vm: vm)
                }
                .toolbar {
                    // On iOS, Search/CitationLookup/Settings are persistent tabs.
                    // Only the ProjectPickerMenu and download filter remain in the Browse toolbar.
                    ToolbarItem(placement: .primaryAction) {
                        ProjectPickerMenu {
                            appState.openTab(.research, from: sceneID)
                        }
                    }
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            appState.filterDownloadedOnly.toggle()
                        } label: {
                            // R-8: named `Label`, not a bare `Image` — the iPadOS toolbar
                            // overflow re-derives the row's name from this closure.
                            Label(downloadFilterName, systemImage: downloadFilterSymbol)
                        }
                        .accessibilityLabel(downloadFilterName)
                        .help(downloadFilterHelp)
                    }
                    analyticsToolbarItems
                    #if DEBUG
                    uiTestOverflowFillerItems
                    #endif
                }
        }
    }

    // MARK: - Level Router

    /// Routes a `BrowserLevel` to its corresponding view and injects the breadcrumb bar.
    ///
    /// `Group` is used instead of `AnyView` so that SwiftUI can look through the wrapper
    /// and determine the concrete view type for each case. This preserves `@State` identity
    /// across re-renders of `BrowserView.body` — critical for `DocumentView`, whose
    /// `@State var vm: DocumentViewModel?` must survive parent re-renders without resetting.
    ///
    /// Using `AnyView` here erases structural identity. When `BrowserView.body` re-renders
    /// (triggered by any change to `vm.navigationPath`), SwiftUI cannot diff through `AnyView`
    /// and recreates the wrapped view, resetting `@State` and restarting document loading.
    ///
    /// ## THE REUSE CONTRACT: every load task in a level view must be KEYED (#1301)
    /// **A level view rendered here may be reused across two different values of the same case.**
    /// `twoPaneLayout`'s `detailPane` *renders* `vm.navigationPath.last` in place — there is no
    /// navigation container below it and no per-element destination — so when the path's last
    /// element goes from one `.compilation` to another, this `Group` takes the same switch branch
    /// at the same structural position and SwiftUI **updates** the existing view: its payload
    /// changes as a property and its `@State` survives. That is exactly what the `Group` above is
    /// for, and it is not a defect.
    ///
    /// What *is* a defect is a load trigger that cannot see it. A bare `.task` is scoped to
    /// appear/disappear, not to identity, so on a reuse it never re-runs and the view goes on
    /// showing whatever it loaded for the previous value. So:
    ///
    ///  - **Every load task in a level view is keyed on the payload it loads for**, through a
    ///    modifier in `BrowseLoadKey.swift` that takes the payload and derives the key itself — so
    ///    no call site holds a key. That shape exists because the prose alone could not be
    ///    checked: keying `CompilationView`'s task on the section's *title* passed every test
    ///    #1301 shipped, and round 2's key assertions went on passing while a mutant reverted
    ///    three call sites to bare `.task`s. Every level that carries a payload is keyed whether
    ///    or not a self-to-self step is reachable today, because a rule with exceptions is a rule
    ///    nobody can apply. Two payload-carrying levels are keyed at their own call sites and
    ///    predate that registry — `.document` (Session 68) and `.corpusDocuments`, whose two
    ///    composite keys carry the corpus id beside the indexed-volume count and the engagement
    ///    revision.
    ///
    ///    **Where each level's gate actually is, said plainly**: the modifier is a structural aid,
    ///    not a test — deleting a call to it still compiles. `.compilation` and `.volume` are the
    ///    two steps a reader can take today, and both are WALKED by
    ///    `FRUSExplorerUITests/BrowseNestedSectionTests`. For `.clusterDocuments` and
    ///    `.archivalCollection` no row appends the step, so no walk can exist; those two hold
    ///    their loaded values in state that carries its own identity (`ClusterDrillState`,
    ///    `CollectionDetailLoad`), which is unit-tested and which makes a missing key a spinner
    ///    rather than another payload's rows under this one's name.
    ///  - **A level whose VIEW takes no varying input needs no key.** `.people`, `.clusters` and
    ///    the rest of the payload-less cases mount views that take only the shared view model, so
    ///    there is nothing for a reuse to leave stale. `.subjects` is the exception that proves the
    ///    rule needs stating this way rather than "a payload-less level is safe by construction"
    ///    (`.archives`, `.catalogue` and `.editors` share its shape; see the end of this item): its
    ///    case carries no value, but `SubjectIndexView(host:)` is bound to
    ///    the view model's `topicIndex`, which is posted into while `.subjects` can already be the
    ///    displayed level (`consumePendingSubjectExplorer` posts and calls `select(.subjects)`,
    ///    which assigns the path) and which the Topics row resets while it can be
    ///    (`openTopicIndex()`). It is correct, by two means. The search, chip and sheet are READ
    ///    from the binding, so a reset or a landing redraws the reused view with no load at all.
    ///    A hand-off is landed by the view's `.onChange(of: host.pending)` observer —
    ///    **change-observation is the acceptable alternative to a key** (landing empties the
    ///    slot, so every post is a change from nil, #1365), and it is the only one that works:
    ///    that view's `load()` guards on `rows.isEmpty`, so keying its task would re-run a
    ///    function that then does nothing. `.archives`, `.catalogue` and `.editors` are the same
    ///    shape since #1363 — payload-less, but bound: their reader state is the view model's
    ///    per-level memory, READ through a binding, so when `select(_:)` empties it with the level
    ///    still on screen — its root tile tapped beside it — the reused view redraws as new with no
    ///    load to key.
    ///  - **Do NOT reach for `.id(level)` on the pane as a general cure.** It recreates the level
    ///    view on every level change, which is precisely what the `Group`-not-`AnyView` choice
    ///    above and commit `bc617d3b` ("Fix stuck Loading document… caused by AnyView identity
    ///    erasure") exist to prevent, and it would throw away `DocumentView`'s loaded document on
    ///    a page-turn `.replace`.
    ///
    /// **Precedent, twice.** `DocumentView` met this in this same container and was fixed with
    /// `.task(id: entry.documentId + "/" + entry.volumeId)` — the reasoning is recorded at
    /// `DocumentView.swift:445-455`. `CompilationView` never got it, which is #1301: on iPad,
    /// stepping compilation → chapter → subchapter left the reader on "Loading documents…" for
    /// ever, with a tab round-trip as the only escape. #253 ("some volumes get stuck", closed
    /// not-planned after a re-index) is the same report on the build where the since-deleted
    /// `splitLayout` rendered the path in place, and both volumes it named are this shape.
    ///
    /// `CompilationView`'s two front-matter subviews (`VolumeSourcesView`,
    /// `FrontMatterPersonsView`) keep bare tasks deliberately: they are not levels, they load per
    /// *volume*, and a `.compilation → .compilation` step always keeps the same `volumeId` — the
    /// subsection rows append `.compilation(volumeId: volumeId, section: sub)`. They also carry a
    /// `didLoad` guard against `Group`-modifier replication that a key alone would not defeat.
    ///
    /// **The sweep behind that claim is a sweep of level views, wherever they live.** Round 1
    /// counted bare `.task`s in `FRUSExplorer/Browser` and reported none in a payload-carrying
    /// level view, which was true of that directory and missed `CollectionDetailView` — the whole
    /// body of `.archivalCollection`, and in `FRUSExplorer/SourceExplorer`. It is keyed now. The
    /// complete list of payload-carrying levels and where each one's load lives: `.volume`
    /// (`VolumeView`), `.compilation` (`CompilationView`), `.document` (`DocumentView`),
    /// `.corpusDocuments` (`CorpusDocumentsView`), `.archivalCollection`
    /// (`CollectionDetailView`), `.clusterDocuments` (`ClusterDocumentsView`) — all keyed — and
    /// `.subseries`, `.volumeList`, `.scopeEditor`, which carry a payload and start no load at all.
    ///
    /// ## Breadcrumb suppression
    /// `BrowserBreadcrumbBar` is a pinned `.safeAreaInset(edge: .top)` overlay. It is suppressed in
    /// two cases:
    ///  - **Regular-width iPad (#238):** under the iPadOS floating top tab bar (the collapsed
    ///    `.sidebarAdaptable` representation) a pinned top inset is drawn beneath the tab bar and
    ///    cannot be scrolled into view. The tab sidebar and the navigation back button convey
    ///    location on iPad, so the bar is dropped when the pad idiom reports regular width
    ///    (Plus/Max iPhones in landscape and compact-width iPads keep the bottom tab bar and
    ///    keep the breadcrumb).
    ///  - **Document level (any width, Session 121):** a full corpus-to-document path wraps to
    ///    2–3 rows (~100 pt) and, as a `.safeAreaInset` overlay, blocks the document header and
    ///    initial body content. The inline document title and back button suffice inside a document.
    ///
    /// ## "Working on:" banner (#486)
    /// The same inset also carries `WorkingOnBanner`, stacked above the breadcrumb. It used to be
    /// applied to `BrowserView()` from `BrowserTabView` — outside this `NavigationStack` — where it
    /// was composited over the navigation bar instead of pushing content below it, clipping the back
    /// button, the title, and the trailing toolbar items on iPhone. Unlike the breadcrumb it is
    /// suppressed at no depth; the reasoning (and the measurement behind it) is at the inset itself.
    ///
    /// ## `inTwoPane` (#1367)
    /// `true` only from the two-pane's `detailPane`. It turns off the level's own "Working on:"
    /// subtitle, because `twoPaneLayout` applies one to the whole bar, and pins People's title
    /// inline (`PersonIndexView.pinsInlineTitle`). The stack pushes every level with the default,
    /// `false`, so nothing on that path changes.
    @ViewBuilder
    private func levelView(for level: BrowserViewModel.BrowserLevel,
                           vm: BrowserViewModel,
                           inTwoPane: Bool = false) -> some View {
        Group {
            switch level {
            case .corpus:            CorpusView(vm: vm)
            case .subseries(let g):  SubseriesView(vm: vm, group: g)
            case .volume(let e):     VolumeView(vm: vm, volume: e)
            case .compilation(let vid, let s): CompilationView(vm: vm, volumeId: vid, opened: s)
            // L109 (#2043): the two-pane layout's one reader is handed the document Back went to in place, so it is told.
            case .document(let e):   DocumentView(entry: e, onNavigateToDocument: pushInBrowseStack,
                                                  arrivedByBack: vm.pathWentBack)
            case .people:            PersonIndexView(pinsInlineTitle: inTwoPane)
            case .subjects:          SubjectIndexView(host: Bindable(vm).topicIndex)
            case .subseriesIndex:    SubseriesDirectoryView(vm: vm)
            case .catalogue:         BrowseCatalogueLevel(vm: vm)
            case .volumeList(let s): VolumeListView(vm: vm, spec: s)
            case .administrations:   BrowseAdministrationsLevel(vm: vm)
            case .editors:           BrowseEditorsLevel(vm: vm)
            case .scopes:            BrowseScopesLevel(vm: vm)
            case .scopeEditor(let id): BrowseScopeEditorLevel(vm: vm, scopeId: id)
            case .corpora:           BrowseCorporaLevel(vm: vm)
            case .corpusDocuments(let id, _): BrowseCorpusDocumentsLevel(vm: vm, corpusId: id)
            case .archives:          BrowseArchivesLevel(vm: vm)
            case .archivalCollection(let id, _): BrowseArchivalCollectionLevel(vm: vm, collectionId: id)
            case .clusters:          BrowseClustersLevel(vm: vm)
            case .clusterDocuments(let id, let label):
                BrowseClusterDocumentsLevel(vm: vm, clusterId: id, label: label,
                                            onSeeMap: { presentSemanticMap($0) })
            case .annotations:       BrowseAnnotationsLevel(vm: vm)
            case .annotationCategory(let id, let fromVolume):
                if let layer = AnnotationLayer(rawValue: id) {
                    BrowseAnnotationCategoryLevel(vm: vm, layer: layer, fromVolumeId: fromVolume)
                }
            }
        }
        // #377 Phase 5 follow-up: keep the "Working on:" research-question subtitle visible at every
        // pushed Browse depth on regular-width iPad (each level sets its own navigationTitle; this
        // pairs the subtitle to it). The corpus root is rendered directly in `stackLayout`, so it
        // carries its own `.workingOnSubtitle()`; no level view sets a subtitle of its own to clobber.
        // In the two-pane the bar's one copy is the `HStack`'s, so this one is off there (#1367).
        .workingOnSubtitle(isActive: !inTwoPane)
        .safeAreaInset(edge: .top, spacing: 0) {
            // #486: banner ABOVE the breadcrumb, in ONE inset rather than a competing second one.
            // Both children reserve zero height when inactive, so a level with neither (no active
            // project, or any level on regular-width iPad) still insets nothing.
            //
            // The banner is NOT suppressed at any depth — including `.document`, unlike the
            // breadcrumb. Measured on iPhone 17 Pro (iOS 26.5) with a real volume open: the
            // document body is a `WKWebView` whose scroll view keeps the default
            // `contentInsetAdjustmentBehavior`, so it adopts the reduced safe area and the prose
            // starts BELOW the banner rather than under it. Session 121's document-level
            // suppression exists because the breadcrumb wraps to 2–3 rows (~100 pt) and buries the
            // document header; the banner is one ~22 pt line and does not.
            VStack(spacing: 0) {
                WorkingOnBanner()
                breadcrumbBarIfAppropriate(for: level, vm: vm)
            }
        }
    }

    /// The breadcrumb bar for a pushed Browse level, or nothing.
    @ViewBuilder
    private func breadcrumbBarIfAppropriate(for level: BrowserViewModel.BrowserLevel,
                                            vm: BrowserViewModel) -> some View {
        Group {
            // Breadcrumb suppression (see doc comment above):
            //  - iPad (#238): a pinned `.safeAreaInset` breadcrumb is occluded by the iPadOS
            //    floating top tab bar (`.sidebarAdaptable`) and cannot be scrolled into view.
            //    The tab sidebar and the navigation back button convey location instead.
            //    Rendering `EmptyView` (rather than hiding a laid-out bar) keeps the crumbs
            //    out of the accessibility tree too — no hidden-but-focusable chrome for
            //    VoiceOver / keyboard users. Gated on the pad idiom AND regular width, NOT
            //    size class alone: Plus/Max iPhones report regular width in landscape but
            //    keep the bottom tab bar (no occlusion, no sidebar rail), and a compact-width
            //    iPad (Slide Over / narrow Split View) also shows the bottom tab bar, where
            //    the breadcrumb is safe and useful.
            //  - Document level (any width, Session 121): the wrapped multi-row path blocks
            //    the document header.
            if UIDevice.current.userInterfaceIdiom == .pad && sizeClass == .regular {
                EmptyView()
            } else if case .document = level {
                EmptyView()
            } else {
                BrowserBreadcrumbBar(path: vm.navigationPath) { index in
                    if let index {
                        vm.navigationPath = Array(vm.navigationPath.prefix(index + 1))
                    } else {
                        vm.navigationPath = []
                    }
                }
            }
        }
    }

    // MARK: - Bootstrap

    /// Consumes a pending document hand-off, pushing it onto the browse stack and clearing the
    /// channel. Callable from both the `.onChange` observer (value set while the view is live)
    /// and `.onAppear` (value set before the view existed). The clear happens only AFTER a
    /// successful adopt — a nil view model leaves the value pending for the drain that runs once
    /// bootstrap completes (previously the optional-chained append silently dropped it).
    /// Follows a cross-reference or page-turn inside the Browse stack (#751 / audit M-17a).
    ///
    /// Browse is where the hand-off already lands, so `.push` is exactly what the old routing did —
    /// this changes nothing for cross-references. What it adds is `.replace`: a page-turn no longer
    /// deepens the stack, so paging through twenty documents costs one Back tap instead of twenty
    /// (there is no breadcrumb escape at document level, and none at all on regular-width iPad).
    ///
    /// Routing directly is also simpler than the hand-off it replaces for this case: no round trip
    /// through `AppState`, and no window-targeting question, because the reader is already here.
    private func pushInBrowseStack(_ entry: DocumentBrowserEntry, _ jump: DocumentJump) {
        guard let vm = viewModel else { return }
        jump.apply(to: &vm.navigationPath, appending: .document(entry))
    }

    private func consumePendingBrowseDocument() {
        // #338 step 4: consume only a hand-off addressed to THIS window's scene, so a document open
        // no longer fans out to every iPad window. The `vm` check precedes the consume (short-circuit),
        // so a not-yet-bootstrapped window leaves the hand-off pending for the onAppear drain.
        guard let sceneID, let vm = viewModel,
              let entry = appState.consumeHandoff(\.pendingBrowseDocument, for: sceneID,
                                                  orAnyWindow: true) else { return }
        vm.navigationPath.append(.document(entry))
        #if DEBUG
        print("[BrowserView] pendingBrowseDocument consumed: \(entry.volumeId)/\(entry.documentId)")
        #endif
    }

    /// Consumes a pending Corpus Analytics hand-off and presents the sheet (#750 / audit H-8, H-11).
    ///
    /// Extracted from the `.onChange` observer so the same code can run from `.onAppear`. Both
    /// entry points are required: the producers write the slot and *then* call `openTab(.browse)`,
    /// so on a cold launch or a fresh iPad window the tab switch is what creates this view — and
    /// `.onChange` never fires for a value that was already set when the view attached.
    ///
    /// Unlike the browse-document twins this does not wait on `viewModel`: presenting the sheet
    /// needs only the parameters, and gating on bootstrap would reintroduce the dropped hand-off
    /// this fixes.
    private func consumePendingAnalytics() {
        guard let sceneID,
              let params = appState.consumeHandoff(\.pendingAnalytics, for: sceneID) else { return }
        presentAnalytics(params)
    }

    /// Semantic-map twin of ``consumePendingAnalytics`` — same both-ways contract (#750).
    ///
    /// The map handed off from another device (UI review F-28). Both entry points matter here for
    /// the reason the doc above gives, and more so: a Handoff arrives at a cold launch as often as
    /// not, so `.onChange` alone would drop the continuation that started the app.
    private func consumePendingSemanticMap() {
        guard let sceneID,
              let request = appState.consumeHandoff(\.pendingSemanticMap, for: sceneID,
                                                    orAnyWindow: true) else { return }
        presentSemanticMap(request)
    }

    /// Opens Corpus Analytics in a window where one is available, and in the sheet where it is
    /// not (UI review F-11 / CW-9b) — the twin of ``presentSemanticMap``.
    private func presentAnalytics(_ params: AnalyticsParameters?) {
        if opensAuxWindows {
            appState.openAuxWindow(params ?? AnalyticsParameters(term: ""),
                                   from: sceneID, using: openWindow)
            return
        }
        analyticsParameters = params
        showAnalytics = true
    }

    /// Opens Person Analytics in a window where one is available, and in the sheet where it is not
    /// (UI review F-11 / CW-9d).
    ///
    /// The request's `mode` is window identity, so Trends and Network open as two windows while
    /// asking twice for the same one focuses it — see `PersonAnalyticsRequest`.
    private func presentPersonAnalytics(_ request: PersonAnalyticsRequest?) {
        if opensAuxWindows {
            appState.openAuxWindow(request ?? PersonAnalyticsRequest(),
                                   from: sceneID, using: openWindow)
            return
        }
        showPersonAnalytics = true
    }

    /// Dismisses the Cross-Reference sheet after a row hand-off.
    ///
    /// The sheet needs this because `BrowserView` both presents it and consumes the hand-off, so
    /// without dismissing first the document lands on the stack underneath and the tap reads as
    /// dead (#750 / audit H-5). The WINDOW deliberately passes nil — closing itself on the first
    /// landmark tap is the opposite of what a window is for.
    private func dismissCrossRefSheet() {
        showCrossRefAnalytics = false
    }

    /// Opens Cross-Reference Analytics in a window where one is available, and in the sheet where
    /// it is not (UI review F-11 / CW-9e).
    private func presentCrossRefAnalytics() {
        if opensAuxWindows {
            appState.openAuxWindow(CrossReferenceAnalyticsRequest(),
                                   from: sceneID, using: openWindow)
            return
        }
        showCrossRefAnalytics = true
    }

    /// Chronology twin of ``presentAnalytics``.
    private func presentChronology(_ params: ChronologyParameters?) {
        if opensAuxWindows {
            appState.openAuxWindow(params ?? ChronologyParameters(),
                                   from: sceneID, using: openWindow)
            return
        }
        chronologyParameters = params
        showChronology = true
    }

    /// Opens the semantic map in a window where one is available, and in the sheet where it is
    /// not (UI review F-25 / CW-9a).
    ///
    /// **The window is not a nicety, it is the layout.** Measured on an iPad Pro 13-inch, the
    /// sheet reports *compact* horizontal size class, so a 1032×1376pt tablet runs the map's
    /// phone layout — folded display options, one action card at a time — and with the
    /// explanatory header at its default expanded state the Metal canvas is ~582×201pt, about 8%
    /// of the screen, for the whole corpus. A window is regular width, so
    /// `SemanticMapSpikeView.isCompactWidth` flips and the tablet layout comes back.
    ///
    /// The sheet stays for iPhone and for iPads without multi-window, following the gate shape
    /// `DocumentView.openCrossReferenceGraph` uses. `supportsMultipleWindows` is plist-derived,
    /// and the doubt this comment used to record — whether it reflects Stage Manager on iPad —
    /// is **settled: F-18 was PROBED (W-2d, 2026-08-27, iPad Pro 13-inch simulator, iPadOS 26.5)
    /// and a Full Screen Apps iPad reports true TRUTHFULLY**, opening a real second full-screen
    /// scene; `FRUSExplorerApp`'s scene table states the measurement. The fallback is still a
    /// real path, for every phone (``AuxWindowGate``, the iPhone Duo too), not a doubted iPad.
    private func presentSemanticMap(_ request: SemanticMapRequest?) {
        if opensAuxWindows {
            // A nil request is the whole-corpus map, which is this menu item's normal meaning.
            appState.openAuxWindow(request ?? .wholeCorpus, from: sceneID, using: openWindow)
            return
        }
        semanticMapSheet = SemanticMapSheetItem(request: request)
    }

    /// Chronology twin of ``consumePendingAnalytics`` — same both-ways contract (#750).
    private func consumePendingChronology() {
        guard let sceneID,
              let params = appState.consumeHandoff(\.pendingChronology, for: sceneID) else { return }
        presentChronology(params)
    }

    /// Volume-grain sibling of `consumePendingBrowseDocument` — same adopt-then-clear contract.
    /// Drains a pending Subject Explorer hand-off into the Browse stack (#1023).
    ///
    /// **Both `.onChange` and the `.onAppear` drain, never one.** `.onChange` cannot fire for a
    /// value set before this view attached, which is precisely what the producers do: the pivot
    /// sheet posts the payload and switches to Browse, and on a cold launch or in a fresh iPad
    /// window Browse is instantiated by that very switch. That is #750 H-8/H-11, and the
    /// appear-time drain exists because of it.
    ///
    /// **ASSIGNS the level rather than appending.** `consumePendingBrowseVolume` appends, because a
    /// volume is a child of wherever the reader already was. This is a top-level index: the pivot
    /// sheet is reachable from `PersonIndexView`, which IS the `.people` level, so appending would
    /// produce Corpus → People → Topics with a breadcrumb claiming Topics sits inside People.
    private func consumePendingSubjectExplorer() {
        // `sceneID` and the view model both guarded, matching the siblings: a not-yet-bootstrapped
        // window leaves the hand-off pending for the onAppear drain rather than consuming it into
        // a view model that cannot navigate.
        guard let sceneID, let vm = viewModel,
              let payload = appState.consumeHandoff(\.pendingSubjectExplorer,
                                                    for: sceneID) else { return }
        // Posts, then selects — NOT `vm.openTopicIndex()`, which resets the index to the whole
        // and would drop what was just posted.
        vm.topicIndex.post(payload)
        vm.select(.subjects)
    }

    /// Opens the Editors’ Annotations axis with a layer's page above it (the editors' annotations
    /// design, lane D): the People browser's and Person analytics' "Volumes that tag people".
    ///
    /// **Selects the axis, then pushes the page**, rather than appending to wherever Browse stood:
    /// the page is a level of the axis, and appended from People it would read Corpus → People →
    /// People tagged, the crumb claiming the axis sits inside People (the reason
    /// `consumePendingSubjectExplorer` assigns its index).
    private func consumePendingAnnotationLayer() {
        guard let sceneID, let vm = viewModel,
              let id = appState.consumeHandoff(\.pendingBrowseAnnotationLayer, for: sceneID,
                                               orAnyWindow: true),
              AnnotationLayer(rawValue: id) != nil else { return }
        vm.select(.annotations)
        vm.navigationPath.append(.annotationCategory(id: id, fromVolume: nil))
        #if DEBUG
        print("[BrowserView] pendingBrowseAnnotationLayer consumed: \(id)")
        #endif
    }

    /// Opens the Semantic Clusters axis with a cluster's page above it (row L79): the semantic map's
    /// card, for the cluster its document falls in. Selects the axis, then pushes the page, for the
    /// reason ``consumePendingAnnotationLayer()`` gives: the page is a level of the axis.
    private func consumePendingBrowseCluster() {
        guard let sceneID, let vm = viewModel,
              let cluster = appState.consumeHandoff(\.pendingBrowseCluster, for: sceneID,
                                                    orAnyWindow: true) else { return }
        vm.select(.clusters)
        vm.navigationPath.append(.clusterDocuments(id: cluster.id, label: cluster.label))
        #if DEBUG
        print("[BrowserView] pendingBrowseCluster consumed: \(cluster.id)")
        #endif
    }

    /// Opens the Archives axis on its classes, with a central file's page above them (row L188): Archival Analytics' Flows, for
    /// a file at an end of a reference. Selects the axis, then pushes the page, for the reason
    /// ``consumePendingAnnotationLayer()`` gives, and Back leads to the list the page is a row of.
    private func consumePendingBrowseArchives() {
        guard let sceneID, let vm = viewModel,
              let page = appState.consumeHandoff(\.pendingBrowseArchives, for: sceneID,
                                                 orAnyWindow: true) else { return }
        vm.select(.archives)
        vm.memoryBinding(for: .archives, \.archives).wrappedValue.show(.classes)
        vm.navigationPath.append(.volumeList(page))
        #if DEBUG
        print("[BrowserView] pendingBrowseArchives consumed: \(page.axisKey)")
        #endif
    }

    private func consumePendingBrowseVolume() {
        // #338 step 4: scene-addressed twin of consumePendingBrowseDocument (same vm-before-consume order).
        guard let sceneID, let vm = viewModel,
              let volumeId = appState.consumeHandoff(\.pendingBrowseVolume, for: sceneID,
                                                     orAnyWindow: true) else { return }
        guard let entry = appState.manifestStore.entry(forVolumeId: volumeId) else { return }
        vm.navigationPath.append(.volume(entry))
        #if DEBUG
        print("[BrowserView] pendingBrowseVolume consumed: \(volumeId)")
        #endif
    }

    private func bootstrapViewModel() {
        guard viewModel == nil else { return }
        let vm = BrowserViewModel(appState: appState)
        vm.filterDownloadedOnly = appState.filterDownloadedOnly
        viewModel = vm
        #if DEBUG
        print("[BrowserView] BrowserViewModel created.")
        #endif
    }
}

// MARK: - SemanticMapSheetItem

/// The semantic-map sheet's presentation item (#1051 B-7): the continuation request,
/// carried IN the item per the #862 rule — an `isPresented:` Bool beside a sibling
/// request `@State` measurably presented the sheet with the sibling still `nil`, which
/// silently dropped the cluster focus the drill had just minted.
///
/// A fresh `id` per presentation, so re-presenting — even with an equal request —
/// replaces the sheet exactly as the Bool used to.
///
/// Version history:
///   1.0 — #1051 B-7: initial implementation
struct SemanticMapSheetItem: Identifiable {
    /// One identity per presentation.
    let id = UUID()
    /// The continuation to open the map with, or `nil` for the whole-corpus map.
    let request: SemanticMapRequest?
}

// MARK: - Per-level memory bindings (#1363)

extension BrowserViewModel {

    /// A binding to one field of `level`'s per-level memory — what a level mount hands its view in
    /// place of the view's own `@State`, so the state outlives the view for as long as the level is
    /// on the path (#1363).
    ///
    /// It reads through ``memory(for:)`` and writes through ``updateMemory(for:_:)``, so it carries
    /// their rules: a read finds the level where it sits on the path, and a write is kept only while
    /// the level is the one on screen. Here rather than on the view model because the view model
    /// imports no SwiftUI, and only the iOS mounts need a `Binding`.
    ///
    /// - Parameters:
    ///   - level: The level the mount renders.
    ///   - field: The field of its memory.
    /// - Returns: The binding.
    func memoryBinding<Value>(for level: BrowserLevel,
                              _ field: WritableKeyPath<LevelMemory, Value>) -> Binding<Value> {
        Binding(
            get: { self.memory(for: level)[keyPath: field] },
            set: { value in self.updateMemory(for: level) { $0[keyPath: field] = value } }
        )
    }
}

#endif // os(iOS)
