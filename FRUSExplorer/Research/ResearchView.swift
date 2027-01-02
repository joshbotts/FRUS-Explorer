// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import SwiftData
import os

// MARK: - ResearchSidebarItem

/// Identifies a selection in the Research sidebar.
enum ResearchSidebarItem: Hashable {
    /// Synthetic "all research documents" entry — union of notes, direct tags, collections, and highlights.
    ///
    /// **Named `allAnnotated`, not `allNotes`, since #1275.** It is a six-source union and the row
    /// reads "All Research Documents"; with ``hasNotes`` beside it, a case called `allNotes` that
    /// does not mean "has notes" is a trap. The user-visible string and its localization key are
    /// unchanged — two UI suites use "All Research Documents" as their drill-in oracle.
    case allAnnotated
    /// Documents that carry a `ResearchNote` — and nothing else (#1275).
    ///
    /// The narrow filter ``allAnnotated`` is not: a document tagged, highlighted or collected but
    /// never written on appears there and not here. This is the axis the Research tab lacked, which
    /// is why the Settings pane grew its own notes list.
    case hasNotes
    /// A specific user tag — shows only documents whose notes or direct assignments carry this tag ID.
    case tag(UUID)
    /// A specific named collection — shows only documents in that `Collection`.
    case collection(UUID)
    /// A specific highlight color — shows documents that have at least one highlight of this color.
    case highlightColor(DocumentHighlight.Color)
    /// Every note the reader has written, as a browsable list (#1275).
    ///
    /// **Not a document filter**, like ``history`` and unlike everything else here: it pushes
    /// ``AllNotesScreen``, whose rows are NOTES rather than documents, so `documents(for:)` returns
    /// nothing for it. It lived behind Settings ▸ Notes until #1275 — a list of content behind a
    /// gear icon — and the pane retired when it left.
    ///
    /// Offered on **both** platforms, unlike `history`: there is no separate macOS notes window for
    /// a sidebar row here to duplicate.
    case notes
    /// The research trail — every document opened and search run (Wave R-3).
    ///
    /// **Unlike every other case this is not a document filter**: it pushes ``HistoryView``
    /// rather than a `ResearchDocumentEntry` list, so `documents(for:)` returns nothing for it.
    /// It rides this enum because the iOS Research tab's `NavigationStack` path is typed
    /// `[ResearchSidebarItem]` (#272) and a push of any other type could not enter it.
    ///
    /// Offered on **iOS only**. macOS reaches the same view through the `frus.history` window
    /// and its History menu, so a second door in the Research window's sidebar would be a
    /// duplicate surface.
    case history
    /// Documents an OH correction changed since the reader annotated them — the affected-documents
    /// filter of the annotation-integrity design (R-5 P2). Keys come from `document_revisions`.
    case updated

    /// The color whose list this is, or `nil` for any other.
    var highlightColor: DocumentHighlight.Color? {
        if case .highlightColor(let color) = self { color } else { nil }
    }

    /// The prefix every sidebar category row's accessibility identifier starts with, so a UI test
    /// can sweep ALL the category rows at once — which is how #1362's test proves that the open
    /// category is the only row marked, rather than only that the open one is.
    static let rowAccessibilityIdentifierPrefix = "research.sidebar.row."

    /// The sidebar row's accessibility identifier (#1362): one per category, stable across launches.
    ///
    /// **The case name is part of every identifier, not only the payload.** A tag and a collection
    /// are both keyed by a `UUID`, and nothing stops the two from sharing one, so an identifier
    /// built from the id alone could name two rows at once; `ResearchSidebarRowIdentityTests` pins
    /// that. English-free on purpose: a test that finds a row by its label breaks when the label
    /// is reworded, and the label of a collection or tag row is whatever the reader typed.
    var rowAccessibilityIdentifier: String {
        let key: String
        switch self {
        case .allAnnotated: key = "allAnnotated"
        case .hasNotes: key = "hasNotes"
        case .notes: key = "notes"
        case .history: key = "history"
        case .updated: key = "updated"
        case .tag(let id): key = "tag.\(id.uuidString)"
        case .collection(let id): key = "collection.\(id.uuidString)"
        case .highlightColor(let color): key = "highlightColor.\(color.rawValue)"
        }
        return Self.rowAccessibilityIdentifierPrefix + key
    }
}

// MARK: - ResearchDocumentEntry

/// One row in the Research document list, aggregating all researcher engagement for a single
/// `(volumeId, documentId)` pair from six independent sources (four originally; two added for
/// R-5 P2, see below):
///
/// - `ResearchNote` records in SwiftData (`latestNote`, `noteCount`, note-level tags)
/// - `DocumentTagAssignment` records in SwiftData (direct user tags)
/// - `CollectionEntry` records in SwiftData (collection membership)
/// - `DocumentHighlight` records in SwiftData (highlighted passages, newest-first)
///
/// `latestNote` is `nil` when a document has only direct tags, collection entries, or highlights.
/// `collectionIds` is empty when the document has not been added to any collection.
/// `highlights` is empty when the document has no saved highlights.
///
/// **Widened for R-5 P2** so the affected-documents filter reaches every annotation the design's
/// §5.3 names: `summaryCount` (`GeneratedSummary` — *derived from the text*, so the annotation most
/// certainly superseded by a correction) and `isInVisitPlan` (`ArchiveVisitDocument`, whose plan is
/// built on the source note). A document carrying only one of those was invisible here before, and
/// so would have been invisible to a review of what an update changed.
///
/// `revision` is the device's own record of the last change a re-index found for this document
/// (`document_revisions`, P1), or `nil` when nothing has changed since it was first indexed here.
struct ResearchDocumentEntry: Identifiable {
    /// Stable key: `"volumeId/documentId"`.
    let id: String
    let volumeId: String
    let documentId: String
    /// Most-recently-modified note, or `nil` if this document has no notes.
    let latestNote: ResearchNote?
    /// Total number of `ResearchNote` records for this document.
    let noteCount: Int
    /// `GeneratedSummary` records for this document (R-5 P2).
    var summaryCount: Int = 0
    /// Whether an archive-visit plan names this document (R-5 P2).
    var isInVisitPlan: Bool = false
    /// The unreviewed change a re-index recorded, if any (R-5 P2).
    var revision: IndexingPipeline.DocumentRevision? = nil
    /// Whether an update removed this document from its volume — reviewed or not (R-5 P3b-1).
    /// Independent of `revision`, which is nil once the change is reviewed.
    var isVanished: Bool = false
    /// Union of tags from all notes and direct `DocumentTagAssignment` records.
    let allTagIds: Set<UUID>
    /// IDs of `Collection` records this document belongs to.
    let collectionIds: Set<UUID>
    /// Highlights for this document, newest first. May be empty.
    let highlights: [DocumentHighlight]
    /// The color whose list the row is in, or `nil` in any other list.
    var listedColor: DocumentHighlight.Color? = nil

    /// The highlights in the order the row shows them: the newest first, and in a color's list that color's before the others
    /// (the owner's answer 1061). Until row L207 the row showed the three newest of any color, so the list for blue could show
    /// none of the blue.
    var highlightsAsShown: [DocumentHighlight] {
        guard let listedColor else { return highlights }
        return highlights.filter { $0.color == listedColor } + highlights.filter { $0.color != listedColor }
    }
}

// MARK: - ResearchView

/// Cross-platform Research view.
///
/// On macOS this is presented inside the `Window("Research", id: "frus.research")` scene.
/// On iOS it fills the Research tab (replacing the former Activity tab).
///
/// ## Layout
/// Two levels, composed per platform by `navigationContainer` (#272): macOS keeps a
/// two-column `NavigationSplitView`; iOS uses a `NavigationStack` whose root is the category
/// list, pushing the document list on selection (a split nested in the `.sidebarAdaptable`
/// TabView overlays content on iPadOS — see MainTabView's #238 guard rule).
/// - **Category list** (macOS sidebar column / iOS stack root): "All Research Documents"
///   synthetic entry, then per-tag rows sorted by distinct-document count descending
///   (most-used tags first).
/// - **Document list** (macOS detail column / iOS pushed level): documents for the selected
///   category. Each row shows the document header, volume title, latest note preview, tag
///   chips, and relative note date. Tapping a row opens the document in the main window;
///   right-click (macOS) / long-press (iOS) exposes a context menu for cross-reference graph
///   and further actions.
///
/// ## Data
/// `@Query` for all `ResearchNote` and `UserTag` records. Document headers are loaded
/// asynchronously from `document_cache` via `CrossReferenceStore.documentTitleFacts(for:)`
/// and cached in `documentHeaders` state. The header load (`ResearchRowHeads`) runs whenever the
/// selected category's documents change, and again when the cross-reference store arrives or is
/// reopened; the body reads the state as well as the rows, so a merge redraws them (#1946).
///
/// Version history:
///   1.0 — Session 130: initial implementation
///   1.1 — Session 130: explicit context saves + onChange triggers for note reactivity
///   1.2 — Session 130: directly-tagged documents merged as a first-class data source
///   1.3 — Session 130: collection membership merged as a third data source; "By Collection"
///          sidebar section; collection chips in document rows; ResearchSidebarItem.collection
///   1.4 — Dynamic Type (UI-Audit A1): sidebar count badges + tag/collection glyphs moved
///          off fixed points onto scalable caption tokens so this shared iOS-tab / macOS-window
///          surface tracks the reader's text-size setting.
///   1.5 — #272: iOS flattens to a `NavigationStack` (macOS keeps the split) — a split nested in
///          the `.sidebarAdaptable` TabView is unsupported on iPadOS 26. Adds `navigationContainer`,
///          `sidebarRow`, and `researchNavigationPath`.
///   1.6 — #272 follow-up: `selectedItem` defaults to `nil` on iOS, since 1.5 projects it into
///          the stack path and a non-nil default asks the stack to launch auto-pushed. Defensive
///          only — measured on iPad, the `.allAnnotated` default did NOT auto-push (SwiftUI drops the
///          initial path element); the claim that it did, recorded in a8b20ca, does not reproduce.
///   1.7 — Wave R-3: `ResearchSidebarItem.history` pushes the shared `HistoryView` on iOS, the
///          research trail's first surface on iPhone/iPad. macOS keeps its `frus.history` window.
///   1.8 — #1362: the iPad two-pane marks the open category in the list beside it (a row background
///          and the `.isSelected` trait, both from `selectedItem`), and every category row carries
///          `ResearchSidebarItem.rowAccessibilityIdentifier` on all three layouts.
///   1.9 — #1791: a document's notes are grouped one copy of each, however many are stored
///   1.10 — L21 (UI review MAC-5, #1921): each document row prints the document's number above its
///          head (`ResearchDocumentRowText`)
///   1.11 — L38 (#1946): the rows' heads load again when the cross-reference store arrives or is
///          reopened (`ResearchRowHeads`), and the body reads the heads, so a merge redraws the rows,
///          where a load made before the store, or a merge the Mac did not redraw, kept each row's id
///   1.12 — L136 (#2244): the iPad's two panes take an inline title, as Browse's do, so a chosen
///          category no longer leaves a large title standing over the column's rows as they scroll
///   1.13 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   1.14 — 2026-12-30 (row L210, the owner's answer 1069): changes that can't be read are said under *Changed by an update*,
///          with *Retry*, where no annotated document was said to have changed
///   1.15 — 2026-12-31 (row L195, the owner's answer 1025): a collection's row and a tag's keep their documents as a working
///          corpus, and VoiceOver has the menu's items as the row's actions
///   1.16 — 2026-12-31 (row L207; the owner's answers 963 and 1061): the highlight colors by the reader's names for them, with
///          *Rename* on each; and in a color's list a document's passages in that color come first
///   1.17 — 2026-12-31 (row L200): what waits for the end of an indexing batch is a modifier of its own
///          (`RunsWhenIndexingEnds`), so the tab, and every sheet it has presented, isn't drawn again at each step of it
///   1.18 — 2026-12-31 (row L201, #2428): a document's row is a button, with its menu's other items as VoiceOver's actions. It
///          was up to a dozen texts with a tap on them
///   1.19 — 2027-01-01 (row L217, #2428; the owner's answer 1142): on a Mac ↑ and ↓ go from document to document and Return opens
///          one (`ResearchRowList`), and every line of the row that the keyboard is at can be read on its blue
struct ResearchView: View {

    @Environment(AppState.self) private var appState
    /// #338 step 2: this scene's identity, so a word-cloud hand-off is addressed to THIS window.
    @Environment(\.sceneID) private var sceneID
    @Environment(\.modelContext) private var modelContext
    #if os(macOS)
    @Environment(\.openWindow) private var openWindow
    #endif

    @Query(sort: \ResearchNote.lastModified, order: .reverse) private var allNotes: [ResearchNote]
    @Query(sort: \UserTag.name) private var allTags: [UserTag]
    /// Direct tag-to-document assignments from SwiftData (CloudKit-synced).
    @Query private var allTagAssignments: [DocumentTagAssignment]
    /// Collections and their entries — the third annotation source.
    @Query(sort: \Collection.name) private var allCollections: [Collection]
    @Query private var allCollectionEntries: [CollectionEntry]
    /// Saved highlights — the fourth annotation source; newest-first for display ordering.
    @Query(sort: \DocumentHighlight.createdAt, order: .reverse) private var allHighlights: [DocumentHighlight]
    /// The preferences record that holds what the reader calls the highlight colors (L207).
    @Query(sort: \SyncedPreferences.createdAt) private var preferences: [SyncedPreferences]
    /// What the reader calls the highlight colors.
    private var highlightNames: HighlightColorNames { HighlightColorNames(in: preferences) }
    /// The color that its row's menu asked to rename (L207).
    @State private var colorToName: DocumentHighlight.Color?
    /// R-5 P2: the two annotation types the aggregation did not reach — a summary is derived from
    /// the text and a visit plan from the source note, so both are exactly what a correction
    /// supersedes, and a document carrying only one of them must appear here to be reviewable.
    @Query private var allSummaries: [GeneratedSummary]
    @Query private var allVisitDocuments: [ArchiveVisitDocument]
    /// R-5 P2: every unreviewed change the device's re-indexes have recorded, keyed by document.
    /// Loaded off the body path; re-read when the indexed set changes.
    @State private var unreviewedRevisions: [String: IndexingPipeline.DocumentRevision] = [:]
    /// Whether the changes couldn't be read from the index the last time, so that which documents changed isn't known (L210).
    @State private var changesAreUnread = false
    /// The row whose change set is open in the review sheet (R-5 P3).
    @State private var reviewEntry: ResearchDocumentEntry?
    /// The collection or tag that its row's menu asked to keep as a working corpus (row L195).
    @State private var setToSave: WorkingCorpusSetRequest?
    /// Every `"volumeId/documentId"` an update removed, reviewed or not (R-5 P3b-1).
    @State private var vanishedKeys: Set<String> = []

    /// Projects — used to surface the active project's Project Home entry (#377 Phase 1 iOS follow-up).
    @Query(sort: \Project.name) private var allProjects: [Project]

    #if os(iOS)
    /// iOS/iPadOS presents Project Home as a sheet from the prominent Research-tab entry. macOS uses
    /// the `frus.projectHome` window (Research ▸ Project Home / ⌘P), so this is iOS-only. Presenting
    /// via a sheet keeps it decoupled from the typed `researchNavigationPath` (#272/#238).
    @State private var showProjectHome = false
    /// The Project Home sheet's own reading stack (#553). Separate from `researchNavigationPath`
    /// by design — see the sheet presenter below.
    @State private var projectHomePath: [DocumentBrowserEntry] = []
    /// Whether the Research Guide sheet is up (UI review F-14).
    @State private var showResearchGuide = false
    /// Whether the quick start (`AboutLinks.iosQuickStart`) is up in the in-app browser.
    @State private var showQuickStart = false
    /// Presents the Archive Visits list (Phase 3, §4a) — a sheet, like Project Home, to stay
    /// clear of the typed navigation path.
    @State private var showArchiveVisits = false
    #endif

    /// The active project, if one is selected (Global Context = nil).
    private var activeProject: Project? {
        guard let pid = appState.activeProjectId else { return nil }
        return allProjects.first { $0.id == pid }
    }

    /// The selected category. **The default is platform-specific — do not unify it.**
    ///
    /// macOS defaults to `.allAnnotated` so the `NavigationSplitView` detail column opens populated
    /// rather than on the "Select a category" placeholder.
    ///
    /// iOS defaults to `nil` because `researchNavigationPath` projects this value straight into
    /// the `NavigationStack` path: a non-nil default asks the stack to launch one level deep,
    /// auto-pushed into the document list with the category list stranded behind a Back button.
    ///
    /// This is a **latent hazard, not an observed bug** — stated precisely because the repo has
    /// twice recorded the stronger claim without checking it. Measured on iPad Pro 13-inch (M5)
    /// at dd16bd7: with `.allAnnotated` on iOS the tab still launches at its category root (no Back
    /// button, category rows present) — behaviour identical to `nil`. SwiftUI evidently discards
    /// the initial path element rather than honouring it, so the default is inert today. That
    /// inertness is an implementation detail of the stack's first render, not a guarantee: it is
    /// exactly the kind of thing a SwiftUI release or a refactor of where `navigationDestination`
    /// is attached could change silently. `nil` states the intent directly instead of depending
    /// on it. `UIObstructionTests.assertResearchLaunchedAtCategoryRoot` is the gate if it ever
    /// does activate.
    #if os(macOS)
    @State private var selectedItem: ResearchSidebarItem? = .allAnnotated

    #else
    // Deliberately `nil` on iOS — see the comment above, and
    // `UIObstructionTests.assertResearchLaunchedAtCategoryRoot`, which is its gate. The F-2
    // two-pane does NOT change this: the Research tab still opens at the category root, with the
    // detail pane showing its empty state until the reader chooses.
    @State private var selectedItem: ResearchSidebarItem?
    /// This container's measured width, driving the F-2 two-pane gate.
    @State private var containerWidth: CGFloat = 0
    /// The documents the reader opened from this tab's lists, read INSIDE this tab (2026-09-11): the one
    /// chosen from a list, then each a cross-reference pushed on top of it.
    ///
    /// State-driven pushes rather than elements on `researchNavigationPath`, which is a one-deep
    /// projection of `selectedItem` typed to `ResearchSidebarItem` (#238 / #272) and cannot hold a
    /// document — and the iPad two-pane has no path at all. Held HERE, above the layout branch, because
    /// crossing the 820 pt gate swaps one NavigationStack for the other and rebuilds everything pushed on
    /// it; kept in those views, the reading position was lost with them. See `InPlaceDocumentReader`.
    @State private var readingChain: [DocumentBrowserEntry] = []
    #endif

    /// The notes list's backing snapshot (#1275).
    ///
    /// A snapshot rather than a tenth `@Query`, for the reason `NotesPaneSnapshot` itself records:
    /// a live query re-renders on every CloudKit drip-import, and this view already carries NINE
    /// unbounded ones — eight in one block and `allProjects` on its own below the `@State`s, which
    /// is how an earlier draft of this comment miscounted them. Refreshed on appear and after the
    /// list deletes something.
    @State private var notesSnapshot = NotesPaneSnapshot.empty
    /// Document header text keyed by `"volumeId/documentId"`, loaded from `document_cache`.
    @State private var documentHeaders: [String: CrossReferenceStore.DocumentTitleFacts] = [:]

    // MARK: - Body

    var body: some View {
        navigationContainer
            // Reload headers when the selected item or the visible document set changes.
            // R-5 P2: the unreviewed change set. Read once on appear and again when an indexing batch
        // settles — NOT on `indexedVolumeIds`, which a re-index leaves unchanged (the id was already
        // in the set), so a change-set read keyed on it would never refresh after an update.
        .task { await loadUnreviewedRevisions() }
        .modifier(RunsWhenIndexingEnds { await loadUnreviewedRevisions() })
        // R-5 P3: a review write anywhere (the sheet, a document, the hub) re-reads the set.
        .onChange(of: appState.revisionReviewToken) { _, _ in
            Task { await loadUnreviewedRevisions() }
        }
        .sheet(item: $reviewEntry) { entry in
            DocumentChangeReviewSheet(volumeId: entry.volumeId, documentId: entry.documentId,
                                      title: DocumentDisplayTitle.text(documentHeaders[entry.id], documentId: entry.documentId))
        }
            .researchRowHeads(for: selectedItemDocumentIds, from: appState.crossReferenceStore,
                              into: $documentHeaders)
            // Reload note-sourced headers when any note changes.
            .onChange(of: allNotes.count)              { _, _ in Task { await loadHeaders() } }
            // #1275: keep the notes list's snapshot in step with the live note query without
            // making the list a tenth unbounded @Query of its own. BOTH signals, for the reason the
            // header loader beside it uses both: a note EDITED elsewhere does not change the count,
            // and `allNotes` is sorted by `lastModified` descending, so its first element moving is
            // how this view learns that one changed. With only the count, the list showed the old
            // preview text and the old date after any edit made outside its own sheet.
            .onChange(of: allNotes.count) { _, _ in notesSnapshot = NotesPaneSnapshot.fetch(from: modelContext) }
            .onChange(of: allNotes.first?.lastModified) { _, _ in
                notesSnapshot = NotesPaneSnapshot.fetch(from: modelContext)
            }
            .task { notesSnapshot = NotesPaneSnapshot.fetch(from: modelContext) }
            .onChange(of: allNotes.first?.lastModified){ _, _ in Task { await loadHeaders() } }
            // directlyTaggedDocs is now derived from @Query allTagAssignments which is
            // reactive natively — no explicit reload needed.
            #if os(iOS)
            // #377 Phase 1 iOS follow-up: Project Home as a sheet (decoupled from the typed nav path).
            // `onDismiss` clears the sheet's own stack. Without it the path is `@State` that
            // outlives the presentation, so closing Project Home two documents deep and reopening
            // it lands the reader back INSIDE the second document with no way to tell why — and
            // after switching projects, inside a document belonging to the previous one. The
            // hook is `onDismiss` rather than the Done button because a swipe-down dismissal
            // never runs that button's action, and swiping is how a sheet is usually closed.
            .sheet(isPresented: $showProjectHome, onDismiss: { projectHomePath = [] }) {
                if let pid = appState.activeProjectId {
                    // #553 / O-3: the sheet owns a path so a lead, recent visit or note opens
                    // INSIDE it, the way Related Documents and Archival Neighbours have since #757.
                    // `onNavigateAway` stays for `openSurface`'s tab hand-offs, which really are
                    // leaving. Deliberately this sheet's OWN stack, never the Research tab's typed
                    // `researchNavigationPath` — Project Home is a sheet precisely to stay clear of
                    // that projection (#272/#238). Research's own lists read through `readingChain`,
                    // a state-driven push that never enters that path either.
                    NavigationStack(path: $projectHomePath) {
                        ProjectHomeView(projectId: pid,
                                        onNavigateAway: { showProjectHome = false },
                                        onOpenInSheet: { projectHomePath.append($0) })
                            .navigationDestination(for: DocumentBrowserEntry.self) { entry in
                                DocumentView(entry: entry,
                                             onNavigateToDocument: { next, jump in
                                                 jump.apply(to: &projectHomePath, appending: next)
                                             })
                            }
                            .toolbar {
                                ToolbarItem(placement: .confirmationAction) {
                                    Button(String(localized: "research.projectHome.done", defaultValue: "Done")) {
                                        showProjectHome = false
                                    }
                                }
                            }
                    }
                    // #377 follow-up (#338): a sheet doesn't reliably inherit `\.sceneID`, so re-inject
                    // this window's id — Project Home's hand-offs target THIS window on iPad multi-window.
                    .environment(\.sceneID, sceneID)
                }
            }
            // Archive Visits Phase 3 (§4a): the plan list, a sheet with its OWN untyped stack —
            // the same decoupling Project Home uses, because the Research tab's typed
            // `researchNavigationPath` is a one-deep projection no editor push could enter.
            .sheet(isPresented: $showArchiveVisits) {
                NavigationStack {
                    ArchiveVisitListView()
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button(String(localized: "research.projectHome.done",
                                              defaultValue: "Done")) {
                                    showArchiveVisits = false
                                }
                            }
                        }
                }
                .environment(appState)
                .environment(\.sceneID, sceneID)
            }
            // UI review F-14. `ResearchGuideView` already provides its own chrome — the same
            // presentation Settings ▸ About uses — so this is the identical sheet, one tap from the
            // Research tab instead of five levels down inside another one.
            .sheet(isPresented: $showResearchGuide) {
                ResearchGuideView()
                    .environment(appState)
                    .environment(\.sceneID, sceneID)
            }
            // The quick start, the website's page, in the built-in browser About's links use.
            .sheet(isPresented: $showQuickStart) {
                if let url = URL(string: AboutLinks.iosQuickStart) {
                    InAppBrowserView(url: url)
                }
            }
            #endif
    }

    /// The guide's name, shared by the row and anything that announces it.
    static var researchGuideName: String {
        String(localized: "research.sidebar.guide", defaultValue: "FRUS Research Guide")
    }

    /// The navigation container. macOS keeps the two-column `NavigationSplitView`; iOS flattens to a
    /// `NavigationStack` (#272 / #238 Fix B): a `NavigationSplitView` nested inside the
    /// `.sidebarAdaptable` TabView is an unsupported composition on iPadOS 26 — the collapsed
    /// floating-top-tab-bar representation mis-computes the detail column's top safe area and overlays
    /// content that can't be scrolled into view. NavigationStack-per-tab is the shape Apple documents
    /// for `.sidebarAdaptable`: the category list is the stack root and the document list is pushed on
    /// selection. The path projects `selectedItem`, so a push sets it (header loading keys on it) and a
    /// pop clears it. Mirrors BrowserView's Fix B.
    // MARK: - Two-pane (F-2)

    #if os(iOS)
    /// Narrowest content area that earns a second pane. Matches `BrowserView`'s constant and its
    /// reasoning: the gate reads MEASURED width because the `.sidebarAdaptable` tab sidebar takes
    /// a column without changing the horizontal size class.
    private static let twoPaneMinimumWidth: CGFloat = 820

    /// Width of the persistent category list.
    private static let listPaneWidth: CGFloat = 320

    /// Whether this container is wide enough for two panes.
    private var isTwoPane: Bool {
        UIDevice.current.userInterfaceIdiom == .pad && containerWidth >= Self.twoPaneMinimumWidth
    }

    /// What the detail pane shows before a category is chosen — the same copy the macOS split has
    /// always used, so the two hosts say the same thing.
    private var researchDetailPlaceholder: some View {
        ContentUnavailableView(
            String(localized: "research.empty.noSelection", defaultValue: "Select a category"),
            systemImage: "note.text",
            description: Text(String(localized: "research.empty.noSelection.detail.v2",
                                     defaultValue: "Choose a tag or All Research Documents from the sidebar."))
        )
    }
    #endif

    @ViewBuilder
    private var navigationContainer: some View {
        navigationContainerBody
        #if os(iOS)
            .background {
                GeometryReader { proxy in
                    Color.clear
                        .onChange(of: proxy.size.width, initial: true) { _, width in
                            containerWidth = width
                        }
                }
            }
        #endif
    }

    @ViewBuilder
    private var navigationContainerBody: some View {
        // **Read here, in the body, as well as in the rows** (L38, #1946). The rows read the heads
        // inside the list's `ForEach`, under the split view's detail column, and until L38 this
        // view's own body never read `documentHeaders`. On the Mac a merge then did not always
        // redraw the rows: in the check copy the log said all nine heads were read and merged while
        // every row still showed its id, until the sidebar's selection changed. Read here, a merge
        // runs this body again, which builds the detail column and its rows anew. The rows still
        // read the state themselves, as on every platform before, so a list pushed on the iPhone's
        // stack, which its destination closure builds, sees the heads whether or not that closure
        // runs again.
        let _ = documentHeaders
        #if os(macOS)
        NavigationSplitView {
            sidebar
        } detail: {
            if let item = selectedItem {
                destination(for: item)
            } else {
                ContentUnavailableView(
                    String(localized: "research.empty.noSelection",
                           defaultValue: "Select a category"),
                    systemImage: "note.text",
                    description: Text(String(localized: "research.empty.noSelection.detail.v2",
                                             defaultValue: "Choose a tag or All Research Documents from the sidebar."))
                )
            }
        }
        .frame(minWidth: 640, minHeight: 480)
        .savesAsWorkingCorpus($setToSave)
        #else
        // **F-2 on Research.** Same shape as Browse's (`BrowserView.twoPaneLayout`): one outer
        // NavigationStack for the chrome, an HStack of list + a detail that RENDERS the selection
        // rather than pushing it. Two other shapes were refuted by measurement first — a nested
        // stack collapses on the first push, and a nested `NavigationSplitView` empties itself in
        // the sidebar representation (`F-2-two-pane-design.md` §6a, §7.7).
        //
        // Research is the easier half despite `sidebarRow` using `NavigationLink`, because
        // `selectedItem` is ALREADY the single source of truth: `researchNavigationPath` is a
        // one-deep projection of it (#272), and the macOS branch above already renders
        // `destination(for:)` from it directly. The two-pane is that branch without the split.
        if isTwoPane {
            NavigationStack {
                HStack(spacing: 0) {
                    sidebar
                        .frame(width: Self.listPaneWidth)
                    Divider()
                    Group {
                        if let item = selectedItem {
                            destination(for: item)
                        } else {
                            researchDetailPlaceholder
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                // Row L195: over both panes, where what it says has the room to be read.
                .savesAsWorkingCorpus($setToSave)
                // #2244: one bar over both panes, and its title inline, as Browse's two panes have it
                // (`BrowserView.twoPaneLayout`). A bar shrinks a large title by following ONE scroll
                // view: the column's while nothing is chosen, and the chosen category's list once there
                // is one, so the column's rows then scrolled under a large *Research* that stayed where
                // it was (`ResearchColumnTitleTests`). An inline title follows neither. With the floating
                // tab bar iPadOS draws no inline title (#1430), and the tab bar's own *Research* names
                // the page.
                .navigationBarTitleDisplayMode(.inline)
            }
        } else {
            NavigationStack(path: researchNavigationPath) {
                sidebar
                    .savesAsWorkingCorpus($setToSave)
                    .navigationDestination(for: ResearchSidebarItem.self) { item in
                        destination(for: item)
                    }
            }
        }
        #endif
    }

    /// What a sidebar selection pushes (iOS) or fills the detail column with (macOS).
    ///
    /// **Three kinds of case, not two.** Most are filters over annotated documents;
    /// ``ResearchSidebarItem/history`` is the research trail (Wave R-3); and
    /// ``ResearchSidebarItem/notes`` is the note list itself (#1275). The last two render lists of
    /// their own, so `documents(for:)` returns nothing for either.
    @ViewBuilder
    private func destination(for item: ResearchSidebarItem) -> some View {
        #if os(iOS)
        Group {
            if item == .history {
                HistoryView(onOpenDocument: { readingChain = [$0] })
            } else if item == .notes {
                AllNotesScreen(presentation: .embedded, snapshot: notesSnapshot,
                               onChanged: { notesSnapshot = NotesPaneSnapshot.fetch(from: modelContext) })
            } else {
                documentList(for: item)
            }
        }
        // **A document opened from Research reads in Research** (2026-09-11). It used to hand off to
        // the Browse tab, where Back unwound Browse's own history instead of returning to this list —
        // the owner's report that reopened O-3, whose point 2 had kept exactly that routing. Declared
        // here, on the view the reader is looking at, so it serves both layouts: in the stack it pushes
        // over the category level, in the iPad two-pane over the whole two-pane, and in both Back
        // returns to the list with its category still chosen. The chain it reads is `ResearchView`'s,
        // above the layout branch, so a width change that swaps the layouts finds the chain where it left
        // it, rather than losing it with the views the swap rebuilds.
        .inPlaceReader($readingChain)
        #else
        if item == .history {
            HistoryView()
        } else if item == .notes {
            AllNotesScreen(presentation: .embedded, snapshot: notesSnapshot,
                           onChanged: { notesSnapshot = NotesPaneSnapshot.fetch(from: modelContext) })
        } else {
            documentList(for: item)
        }
        #endif
    }

    /// A sidebar row that navigates correctly per platform: a `NavigationLink` push in the iOS
    /// `NavigationStack` (#272), a button that fills the detail pane — and is marked while it does —
    /// in the iPad two-pane (F-2, #1362), a selection `.tag` in the macOS `NavigationSplitView` sidebar.
    /// Every row carries `ResearchSidebarItem.rowAccessibilityIdentifier` in all three.
    @ViewBuilder
    private func sidebarRow<Content: View>(_ item: ResearchSidebarItem,
                                           @ViewBuilder content: () -> Content) -> some View {
        #if os(iOS)
        if isTwoPane {
            // **A `NavigationLink(value:)` outside an enclosing stack is INERT**, which is the one
            // way Research is harder than Browse — Browse's rows were already Buttons. Converting
            // re-arms #312 (a row whose tap target is only its glyphs) unless the greedy frame and
            // `contentShape` come with it, so they do: that defect cost three investigations.
            //
            // **#1362: the open category is marked here, because nothing else marks it.** The list
            // stays on screen beside the detail, and a plain button draws no selected state; the
            // `List(selection:)` binding cannot either, since only the macOS rows are tagged. The
            // stack never needed this: it pushes the category and the list leaves the screen. The
            // fill is `ReferenceListPanel.nodeRow`'s; the trait is what VoiceOver announces and all
            // `ResearchSidebarSelectionTests` can read, since a fill changes no trait, so the pair is
            // pinned in the source by `ResearchSidebarOpenMarkSourceTests`. Both come from
            // `selectedItem`, which the detail renders from, so the two cannot disagree on re-render.
            let isOpen = selectedItem == item
            Button { selectedItem = item } label: {
                content()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(item.rowAccessibilityIdentifier)
            .accessibilityAddTraits(isOpen ? .isSelected : [])
            .listRowBackground(isOpen ? Color.accentColor.opacity(0.12) : nil)
        } else {
            NavigationLink(value: item) { content() }
                .accessibilityIdentifier(item.rowAccessibilityIdentifier)
        }
        #else
        // The identifier goes INSIDE the tag, so the selection tag stays the row's outermost trait.
        content()
            .accessibilityIdentifier(item.rowAccessibilityIdentifier)
            .tag(item)
        #endif
    }

    #if os(iOS)
    /// One-deep navigation path projecting `selectedItem` (#272): a push appends the tapped category
    /// (setting `selectedItem`, which drives header loading); a pop empties the path (clearing it).
    private var researchNavigationPath: Binding<[ResearchSidebarItem]> {
        Binding(get: { selectedItem.map { [$0] } ?? [] },
                set: { selectedItem = $0.last })
    }
    #endif

    // MARK: - Sidebar

    private var sidebar: some View {
        let names = highlightNames
        return List(selection: $selectedItem) {
            #if os(iOS)
            // #377 Phase 1 iOS follow-up: the active project's Project Home, pinned at the top of the
            // Research tab so it's the prominent landing on iPad. Presented as a sheet (see `body`) to
            // stay clear of the typed `researchNavigationPath`. Hidden in Global Context.
            if let project = activeProject {
                Section {
                    Button {
                        showProjectHome = true
                    } label: {
                        Label {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(String(localized: "research.sidebar.projectHome",
                                            defaultValue: "Project Home"))
                                    .foregroundStyle(.primary)
                                Text(project.name)
                                    .font(FRUSTheme.captionFont)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        } icon: {
                            Image(systemName: "square.grid.2x2")
                        }
                    }
                }
            }
            // Archive Visits Phase 3 (§4a): the plan list, pinned beside Project Home —
            // research-workspace furniture, not a corpus axis. Project-independent, so it
            // renders in Global Context too (unlike the Project Home row above).
            Section {
                Button {
                    showArchiveVisits = true
                } label: {
                    Label {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(String(localized: "research.sidebar.archiveVisits",
                                        defaultValue: "Archives Visits"))
                                .foregroundStyle(.primary)
                            Text(String(localized: "research.sidebar.archiveVisits.caption",
                                        defaultValue: "Plans for consulting the records behind your documents"))
                                .font(FRUSTheme.captionFont)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                    } icon: {
                        Image(systemName: "building.columns")
                    }
                }
            }
            // UI review F-14: the guide's door on the platform where it was five levels deep.
            //
            // The Research Guide — the app's educational core, and the host of the four Series
            // Analytics dashboards — was reachable on iPad only through Settings ▸ About ▸ FRUS
            // Research Guide: a sheet presented from a pushed pane inside another tab. The
            // archival review had already indicted that path ("five levels deep in a reference
            // modal") when it blocked relocating analytics there, and the Research tab — the
            // guide's obvious home — never mentioned it.
            //
            // A door, not a move: Settings ▸ About keeps its entry, because a reader who learned
            // the guide lives there should not find it gone.
            Section {
                Button {
                    showResearchGuide = true
                } label: {
                    Label {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(Self.researchGuideName)
                                .foregroundStyle(.primary)
                            Text(String(localized: "research.sidebar.guide.caption",
                                        defaultValue: "How the corpus is organized, and how to read it"))
                                .font(FRUSTheme.captionFont)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                    } icon: {
                        Image(systemName: "book")
                    }
                }
                // The quick start beside the guide: the app's own steps where the guide is the
                // series', in the place a new reader looks for either.
                Button {
                    showQuickStart = true
                } label: {
                    Label {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(String(localized: "research.sidebar.quickStart",
                                        defaultValue: "Quick Start"))
                                .foregroundStyle(.primary)
                            Text(String(localized: "research.sidebar.quickStart.caption",
                                        defaultValue: "The app’s essentials, step by step, with screenshots"))
                                .font(FRUSTheme.captionFont)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                    } icon: {
                        Image(systemName: "list.number")
                    }
                }
            }
            #endif

            // Synthetic "all notes" entry
            Section {
                sidebarRow(.allAnnotated) {
                    Label {
                        HStack {
                            Text(String(localized: "research.sidebar.allNotes",
                                        defaultValue: "All Research Documents"))
                            Spacer()
                            Text("\(allAnnotatedDocumentCount)")
                                .font(FRUSTheme.captionFont)
                                .foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: "note.text")
                    }
                }

                // #1275: the notes-only axis. Placed BELOW All Research Documents deliberately —
                // `UIObstructionTests` asserts the first content row is still hittable after a
                // swipe-to-top, and that assertion is order-sensitive; a row added above pushes the
                // guarded one toward the tab bar. Unconditional, unlike `.updated` below: a reader
                // with no notes yet is exactly who the empty state is written for.
                sidebarRow(.hasNotes) {
                    Label {
                        HStack {
                            Text(String(localized: "research.sidebar.hasNotes",
                                        defaultValue: "Contains Notes"))
                            Spacer()
                            Text("\(documentsWithNotesCount)")
                                .font(FRUSTheme.captionFont)
                                .foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: "square.and.pencil")
                    }
                }

                // #1275: the notes list itself, re-homed from the retired Settings ▸ Notes pane.
                sidebarRow(.notes) {
                    Label {
                        HStack {
                            Text(String(localized: "research.sidebar.notes",
                                        defaultValue: "All Notes"))
                            Spacer()
                            Text("\(notesSnapshot.total)")
                                .font(FRUSTheme.captionFont)
                                .foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: "note.text")
                    }
                }

                // R-5 P2: the affected-documents filter. Shown only when there is something to
                // review — a row that is always present with a zero is a warning the reader learns
                // to skip, and the design's §5.5 asks for "a badge that waits", not one that nags.
                // Shown without a number where the changes couldn't be read, since its list then says so (L210).
                if updatedDocumentCount > 0 || changesAreUnread {
                    sidebarRow(.updated) {
                        Label {
                            HStack {
                                Text(String(localized: "research.sidebar.updated",
                                            defaultValue: "Changed by an update"))
                                Spacer()
                                if !changesAreUnread {
                                    Text("\(updatedDocumentCount)")
                                        .font(FRUSTheme.captionFont)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        } icon: {
                            Image(systemName: "arrow.triangle.2.circlepath")
                        }
                    }
                }

                #if os(iOS)
                // Wave R-3: the research trail's only door on iPhone/iPad. macOS reaches the same
                // `HistoryView` through the `frus.history` window and the History menu, so adding
                // a row here too would be a duplicate surface.
                sidebarRow(.history) {
                    Label {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(String(localized: "research.sidebar.history",
                                        defaultValue: "History"))
                                .foregroundStyle(.primary)
                            Text(String(localized: "research.sidebar.history.detail",
                                        defaultValue: "Documents opened and searches run"))
                                .font(FRUSTheme.captionFont)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    } icon: {
                        Image(systemName: "clock.arrow.circlepath")
                    }
                }
                #endif
            }

            // Collections sorted alphabetically by name
            if !sortedCollectionsWithCounts.isEmpty {
                Section(String(localized: "research.sidebar.collections", defaultValue: "By Collection")) {
                    ForEach(sortedCollectionsWithCounts, id: \.collection.id) { item in
                        sidebarRow(.collection(item.collection.id)) {
                            Label {
                                HStack {
                                    // As every list row reads (#1464).
                                    Text(CollectionEditorNaming.listName(savedName: item.collection.name))
                                    Spacer()
                                    Text("\(item.count)")
                                        .font(FRUSTheme.captionFont)
                                        .foregroundStyle(.secondary)
                                }
                            } icon: {
                                Image(systemName: "tray.2")
                                    .foregroundStyle(Color.accentColor)
                            }
                        }
                        .contextMenu { setActions(.collection(item.collection), cloud: .collection(id: item.collection.id)) }
                        .accessibilityActions { setActions(.collection(item.collection), cloud: .collection(id: item.collection.id)) }
                    }
                }
            }

            // Tags sorted by document count descending
            if !sortedTagsWithCounts.isEmpty {
                Section(String(localized: "research.sidebar.tags", defaultValue: "By Tag")) {
                    ForEach(sortedTagsWithCounts, id: \.tag.id) { item in
                        sidebarRow(.tag(item.tag.id)) {
                            Label {
                                HStack {
                                    Text(item.tag.name)
                                    Spacer()
                                    Text("\(item.count)")
                                        .font(FRUSTheme.captionFont)
                                        .foregroundStyle(.secondary)
                                }
                            } icon: {
                                Text("◆")
                                    .font(FRUSTheme.captionSmallFont)
                                    .foregroundStyle(Color.accentColor)
                            }
                        }
                        .contextMenu {
                            setActions(.tag(item.tag), cloud: .userTag(id: item.tag.id), hasDocuments: item.isOnADocument)
                        }
                        .accessibilityActions {
                            setActions(.tag(item.tag), cloud: .userTag(id: item.tag.id), hasDocuments: item.isOnADocument)
                        }
                    }
                }
            }

            // Highlight colors present in the user's corpus
            if !sortedHighlightColorsWithCounts.isEmpty {
                Section(String(localized: "research.sidebar.highlights",
                               defaultValue: "By Highlight")) {
                    ForEach(sortedHighlightColorsWithCounts, id: \.color) { item in
                        sidebarRow(.highlightColor(item.color)) {
                            Label {
                                HStack {
                                    // A name of the reader's own can be as long as they like.
                                    Text(names.shown(item.color))
                                        .lineLimit(3)
                                    Spacer()
                                    Text("\(item.count)")
                                        .font(FRUSTheme.captionFont)
                                        .foregroundStyle(.secondary)
                                }
                            } icon: {
                                ResearchHighlightDot(color: item.color)
                            }
                        }
                        .contextMenu { renameButton(item.color) }
                        // VoiceOver offers no menu of a row's, so it has the item as the row's action (#2006).
                        .accessibilityActions { renameButton(item.color) }
                    }
                }
            }
        }.measuresLastRows()
        .listStyle(.sidebar)
        .navigationTitle(String(localized: "research.title", defaultValue: "Research"))
        .asksForHighlightColorName($colorToName)
    }

    // MARK: - Document List

    @ViewBuilder
    private func documentList(for item: ResearchSidebarItem) -> some View {
        let docs = documents(for: item)
        let emptyDescription: String = {
            switch item {
            case .allAnnotated:
                return String(localized: "research.empty.noDocs.allNotes",
                              defaultValue: "Research notes, tags, highlights, and collections you add from the document view will appear here.")
            case .hasNotes:
                return String(localized: "research.empty.noDocs.hasNotes",
                              defaultValue: "Notes you write on a document will appear here. A document you have only tagged, highlighted, or collected appears under All Research Documents instead.")
            case .tag:
                return String(localized: "research.empty.noDocs.tag",
                              defaultValue: "No documents have notes or tags matching this tag.")
            case .collection:
                return String(localized: "research.empty.noDocs.collection",
                              defaultValue: "This collection has no documents.")
            case .highlightColor:
                return String(localized: "research.empty.noDocs.highlight",
                              defaultValue: "No documents have highlights in this color.")
            case .updated:
                return String(localized: "research.empty.noDocs.updated",
                              defaultValue: "No document you have annotated has changed since it was indexed on this device.")
            case .history, .notes:
                // Unreachable: `destination(for:)` routes both to a list of their own and never
                // reaches this one. Present so the switch stays exhaustive.
                return ""
            }
        }()
        Group {
            if case .updated = item, changesAreUnread {
                UnreadListView(sentence: FailureWords.updateChangesNotRead) { Task { await loadUnreviewedRevisions() } }
            } else if docs.isEmpty {
                ContentUnavailableView(
                    String(localized: "research.empty.noDocs", defaultValue: "No Documents"),
                    systemImage: "note.text",
                    description: Text(emptyDescription)
                )
            } else {
                ResearchRowList(items: docs, open: openDocument) { entry in
                    // A button, as a note's row in All Notes is, so that VoiceOver stops at it once and says what it is
                    // (L201, #2428). It was up to a dozen texts with a tap on them. A Mac's Tab reaches no row's button (#2137):
                    // the keyboard is the list's there.
                    Button { openDocument(entry) } label: {
                        documentRow(entry)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .contextMenu { contextMenuItems(for: entry) }
                    // VoiceOver offers no menu of a row's, so it has the items as the row's actions (#2006), but for the
                    // one that the button is.
                    .accessibilityActions { otherRowActions(for: entry) }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle(listTitle(for: item))
        #if os(iOS)
        // Large where the list is pushed, on an iPhone or a narrow iPad. In the two panes the bar is
        // over the column beside the list as well, and stays inline (#2244, `navigationContainerBody`).
        .navigationBarTitleDisplayMode(isTwoPane ? .inline : .large)
        #endif
    }

    // MARK: - Document Row

    private func documentRow(_ entry: ResearchDocumentEntry) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            // Document header (falls back to the doc number until `loadHeaders` resolves the title).
            // `reservesSpace: true` keeps the title area a constant TWO body lines whether it shows
            // the short fallback or the (often two-line) real title — so the post-open async header
            // merge swaps text in place instead of growing the row and reflowing the whole list a
            // beat after it appears (the second half of #390's "flickers after open").
            // `.secondary` means PROVISIONAL — the id standing in until the async load lands —
            // so it keys on whether the facts arrived, not on whether a printed head exists. An
            // editorial note resolves to "Editorial Note 304", which is final rather than a
            // placeholder and reads as `.primary` accordingly.
            let facts = documentHeaders[entry.id]
            let naming = ResearchDocumentRowText.parts(facts: facts, documentId: entry.documentId)
            // L21 (MAC-5): the document's number above its head, as the Mac collection manager's
            // rows print it, so same-headed telegrams no longer read alike. One line, always
            // drawn, so the row keeps its height when `loadHeaders` lands.
            Text(naming.label)
                .font(.caption.weight(.medium))
                .foregroundStyle(ResearchRowColor(caption: .secondary))
                .lineLimit(1)
            Text(naming.title)
                .font(.body)
                .foregroundStyle(ResearchRowColor(caption: facts == nil ? .secondary : .primary))
                .lineLimit(2, reservesSpace: true)

            // Volume title + most-recent annotation date
            HStack(spacing: 6) {
                let volumeTitle = appState.manifestStore.entry(forVolumeId: entry.volumeId)?.displayTitle
                Text(volumeTitle ?? entry.volumeId)
                    .font(.caption)
                    .foregroundStyle(ResearchRowColor(caption: .secondary))
                    .lineLimit(1)
                Spacer()
                // Show the date of whichever annotation is newest
                let annotationDate = [
                    entry.latestNote?.lastModified,
                    entry.highlights.first?.createdAt
                ].compactMap { $0 }.max()
                if let date = annotationDate {
                    Text(date, style: .relative)
                        .font(.caption2)
                        .foregroundStyle(ResearchRowColor(caption: .tertiary))
                }
            }

            // Highlight strips — displayed first so the user sees the document's
            // own words before their note commentary. Up to 3 strips; overflow
            // is indicated by a count line.
            // R-5 P2: what a re-index found, in the kind's own words — and never "your note is
            // wrong", which the app cannot know (design §7).
            if let revision = entry.revision,
               let line = ResearchDocumentAggregation.changeLine(for: revision) {
                Label(line, systemImage: "arrow.triangle.2.circlepath")
                    .font(.caption)
                    .foregroundStyle(ResearchRowColor(color: revision.changeKind == "vanished" ? .red : FRUSTheme.warningText))
                    .lineLimit(2)
            } else if entry.isVanished {
                // Reviewed, but still gone: the fact outlives the review (R-5 P3b-1).
                Label(ResearchDocumentAggregation.vanishedLine, systemImage: "arrow.triangle.2.circlepath")
                    .font(.caption)
                    .foregroundStyle(ResearchRowColor(color: .red))
                    .lineLimit(2)
            }
            if entry.summaryCount > 0 || entry.isInVisitPlan {
                HStack(spacing: 8) {
                    if entry.summaryCount > 0 {
                        Label(Self.summaryCountLine(entry.summaryCount), systemImage: "text.alignleft")
                    }
                    if entry.isInVisitPlan {
                        Label(String(localized: "research.row.inVisitPlan", defaultValue: "In a visit plan"),
                              systemImage: "building.columns")
                    }
                }
                .font(.caption2)
                .foregroundStyle(ResearchRowColor(caption: .tertiary))
            }

            if !entry.highlights.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(entry.highlightsAsShown.prefix(3)) { hl in
                        ResearchHighlightStrip(highlight: hl)
                    }
                    if entry.highlights.count > 3 {
                        Text(String(
                            format: String(localized: "research.row.moreHighlights %lld",
                                           defaultValue: "and %lld more"),
                            Int64(entry.highlights.count - 3)
                        ))
                        .font(.caption2)
                        .foregroundStyle(ResearchRowColor(caption: .secondary))
                        .padding(.leading, 10)
                    }
                }
                .padding(.top, 2)
            }

            // Latest note preview
            if let note = entry.latestNote, !note.bodyText.isEmpty {
                Text(note.bodyText)
                    .font(.caption)
                    .foregroundStyle(ResearchRowColor(caption: .secondary))
                    .lineLimit(2)
                    .italic()
            }

            // Footer: tags · note count · collections. Keyed by the record UUID, not the display
            // name — two tags/collections can share a name, and `ForEach(id: \.self)` on the name
            // string would collide (SwiftUI drops/duplicates rows). Name is the sort key, id the tiebreak.
            let tagRows: [(id: UUID, name: String)] = entry.allTagIds
                .compactMap { id in allTags.first(where: { $0.id == id }).map { (id, $0.name) } }
                .sorted {
                    let names = $0.name.localizedCaseInsensitiveCompare($1.name)
                    return names != .orderedSame ? names == .orderedAscending : $0.id.uuidString < $1.id.uuidString
                }
            let collectionRows: [(id: UUID, name: String)] = entry.collectionIds
                .compactMap { id in allCollections.first(where: { $0.id == id }).map { (id, $0.name) } }
                .sorted {
                    // By the name each chip prints (#1464 review, round 1), not the raw one.
                    let names = CollectionEditorNaming.listOrder($0.name, $1.name)
                    return names != .orderedSame ? names == .orderedAscending : $0.id.uuidString < $1.id.uuidString
                }
            let hasFooter = !tagRows.isEmpty || entry.noteCount > 1 || !collectionRows.isEmpty
            if hasFooter {
                HStack(spacing: 4) {
                    ForEach(tagRows, id: \.id) { row in
                        Text("◆ \(row.name)")
                            .font(.caption2)
                            .foregroundStyle(ResearchRowColor(color: .accentColor))
                    }
                    if entry.noteCount > 1 {
                        Text(CountCopy.phrase(entry.noteCount,
                                              one: String(localized: "research.row.noteCount.one",
                                                          defaultValue: "%@ note"),
                                              many: String(localized: "research.row.noteCount.many",
                                                           defaultValue: "%@ notes")))
                        .font(.caption2)
                        .foregroundStyle(ResearchRowColor(caption: .tertiary))
                    }
                    ForEach(collectionRows, id: \.id) { row in
                        HStack(spacing: 2) {
                            Image(systemName: "tray.2")
                            // As every list row reads (#1464).
                            Text(CollectionEditorNaming.listName(savedName: row.name))
                        }
                        .font(.caption2)
                        .foregroundStyle(ResearchRowColor(color: .secondary))
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }

    // MARK: - Highlight Colors

    /// *Rename*, in a color's menu: asks for the name (L207, the owner's answer 1061).
    private func renameButton(_ color: DocumentHighlight.Color) -> some View {
        Button { colorToName = color } label: {
            Label(String(localized: "common.rename", defaultValue: "Rename"), systemImage: "pencil")
        }
    }

    // MARK: - A collection's and a tag's menu

    /// What the menu of a collection's row or a tag's offers: its word cloud, and its documents kept as a working corpus (row
    /// L195, the owner's answer 1025). VoiceOver offers them as the row's actions, since it offers no menu of a row's (#2006).
    ///
    /// - Parameters:
    ///   - set: The collection or the tag.
    ///   - cloud: The same, as the word cloud's scope.
    ///   - hasDocuments: Whether it holds a document of its own. A collection listed here does; a tag may be on notes alone.
    @ViewBuilder
    private func setActions(_ set: WorkingCorpusSetRequest.ReaderSet, cloud: WordCloudScope, hasDocuments: Bool = true) -> some View {
        wordCloudButton(cloud)
        SaveAsWorkingCorpusButton(isEnabled: hasDocuments) { setToSave = WorkingCorpusSetRequest(set: set) }
    }

    /// A context-menu button that opens a word cloud for the given scope. On macOS the
    /// window opens DIRECTLY (the MainWindowView relay is retired — provenance PR 2),
    /// inheriting this Research window's provenance; on iOS the `pendingWordCloud`
    /// hand-off presents the tab-container sheet.
    @ViewBuilder
    private func wordCloudButton(_ scope: WordCloudScope) -> some View {
        Button {
            appState.openWordCloud(scope, from: sceneID)
            #if os(macOS)
            appState.bindTool(.wordCloud, to: appState.provenance(of: .research))
            openWindow.fronting(id: "frus.wordcloud")
            #endif
        } label: {
            Label { Text(String(localized: "research.wordCloud", defaultValue: "Word Cloud")) }
                icon: { Image(systemName: WordCloudGlyph.symbol) }
        }
    }

    // MARK: - Context Menu

    @ViewBuilder
    private func contextMenuItems(for entry: ResearchDocumentEntry) -> some View {
        Button {
            openDocument(entry)
        } label: {
            // A NEW key, not a reworded old one: no String Catalog ships, so `defaultValue` IS the
            // shipped string and rewriting it in place would silently change any translation keyed
            // to the old text (the reason #746 minted a key rather than editing one).
            //
            // The old label said "Open in Main Window" (#749 / audit L-36) but the macOS action
            // routes through the provenance chain — the window Research was launched from, else the
            // most-recently-key host, else a freshly minted standalone window. None of those is
            // necessarily a main window. The routing is the designed behaviour; only the label
            // predated it.
            Label(
                String(localized: "research.action.openDocument.v2",
                       defaultValue: "Open Document"),
                systemImage: "arrow.up.right.square"
            )
        }
        otherRowActions(for: entry)
    }

    /// What a row offers besides opening its document: its menu's other items, and VoiceOver's actions on it.
    @ViewBuilder
    private func otherRowActions(for entry: ResearchDocumentEntry) -> some View {
        // R-5 P3: the per-document review of what an update changed. Offered on any row with an
        // unreviewed change, whichever sidebar filter is showing — and it is the ONLY route for a
        // vanished document, which no document view can open.
        if entry.revision != nil || entry.isVanished {
            Button {
                reviewEntry = entry
            } label: {
                Label(String(localized: "research.action.reviewChanges", defaultValue: "Review Changes…"),
                      systemImage: "arrow.triangle.2.circlepath")
            }
        }

        #if os(macOS)
        Button {
            let header = DocumentDisplayTitle.text(documentHeaders[entry.id], documentId: entry.documentId)
            let browsEntry = DocumentBrowserEntry(
                documentId: entry.documentId,
                volumeId: entry.volumeId,
                header: header
            )
            // The graph inherits this Research window's provenance (transitive bind).
            appState.bindTool(.graph, to: appState.provenance(of: .research))
            // M-2: keyed by the document, so a second graph is a second WINDOW rather than a
            // retarget of this one.
            openWindow(value: GraphWindowRequest(entry: browsEntry))
        } label: {
            Label(
                String(localized: "research.action.showGraph",
                       defaultValue: "Show Cross-References"),
                systemImage: "point.3.connected.trianglepath.dotted"
            )
        }
        #endif
    }

    // MARK: - Actions

    /// Opens the document in this Research window's provenance host (macOS), or reads it inside the
    /// Research tab (iOS) so Back returns to this list — see `readingChain`.
    private func openDocument(_ entry: ResearchDocumentEntry) {
        // R-5 P3b-1 (design Q-11 h): a document an update removed cannot load — both twins land on
        // "Failed to Load" — so its row opens the review sheet, the only surface that can say what
        // happened to it and let the reader act. Keyed on the vanished FACT, not on the unreviewed
        // row: review state does not bring the document back.
        switch ResearchDocumentAggregation.rowDestination(revision: entry.revision, isVanished: entry.isVanished) {
        case .reviewSheet:
            reviewEntry = entry
            return
        case .document:
            break
        }
        let header = DocumentDisplayTitle.text(documentHeaders[entry.id], documentId: entry.documentId)
        let browsEntry = DocumentBrowserEntry(
            documentId: entry.documentId,
            volumeId: entry.volumeId,
            header: header
        )
        #if os(macOS)
        appState.openDocument(browsEntry, from: .tool(.research), using: openWindow)
        #else
        readingChain = [browsEntry]
        #endif
    }

    // MARK: - Header Loading

    /// Flat list of document keys for the current selection, used as `.task(id:)` key.
    private var selectedItemDocumentIds: [String] {
        guard let item = selectedItem else { return [] }
        return documents(for: item).map(\.id)
    }

    /// Loads the heads of the selection's documents, as ``ResearchRowHeads`` does: for the note
    /// observers below `body`, which load again without the documents changing.
    private func loadHeaders() async {
        if let headers = await ResearchRowHeads.facts(for: selectedItemDocumentIds,
                                                      from: appState.crossReferenceStore) {
            documentHeaders.merge(headers) { _, new in new }
        }
    }

    /// Loads all documents that have user tags set in `document_cache` (SQLite/FTS5).
    /// Called on first appear and whenever `AppState.documentTaggingGeneration` changes.
    /// Directly-tagged documents derived from the reactive `@Query allTagAssignments`.
    /// Keyed by `"volumeId/documentId"` → `[UUID]` tag IDs.
    private var directlyTaggedDocs: [String: [UUID]] {
        var result: [String: [UUID]] = [:]
        for a in allTagAssignments {
            let key = "\(a.volumeId)/\(a.documentId)"
            result[key, default: []].append(a.tagId)
        }
        return result
    }

    // MARK: - Computed Data

    /// Doc key → Set of Collection IDs the document belongs to, derived from `allCollectionEntries`.
    private var collectionMemberships: [String: Set<UUID>] {
        var result: [String: Set<UUID>] = [:]
        for entry in allCollectionEntries {
            // The same kind rule the aggregation applies, so this view has ONE answer to "which
            // entry names a document". A no-op against today's data — a heading, a prose block and
            // a generated block are all minted with empty ids — but it stops a future entry kind
            // that does carry ids from silently filing a document under a collection.
            guard ResearchDocumentAggregation.countsAsAnnotation(entry.kind) else { continue }
            guard !entry.volumeId.isEmpty, !entry.documentId.isEmpty else { continue }
            result["\(entry.volumeId)/\(entry.documentId)", default: []].insert(entry.collectionId)
        }
        return result
    }

    /// Collections paired with their document count, sorted alphabetically.
    /// Filters out smart collections (savedSearchId != nil) and empty collections.
    ///
    /// The count is DISTINCT DOCUMENTS, under the same rule as `collectionMemberships` — so it
    /// equals the length of the list the row opens. It used to be `documentEntries.count`, every
    /// entry of every kind, which counted a section heading, an editorial prose block and a
    /// generated apparatus block as documents; a collection of three documents under two headings
    /// showed "5" and opened a list of three. R-5 P3b-4 did not cause that, but it would have made
    /// it worse in a new way: an excerpt and its own document entry are two entries naming one
    /// document.
    private var sortedCollectionsWithCounts: [(collection: Collection, count: Int)] {
        allCollections.compactMap { collection in
            // Exclude smart collections — their document list is dynamic, not curated entries.
            guard collection.savedSearchId == nil else { return nil }
            let count = ResearchDocumentAggregation.distinctDocumentKeys(in: collection.documentEntries ?? []).count
            guard count > 0 else { return nil }
            return (collection: collection, count: count)
        }
        .sorted {
            // Alphabetical by the name each row prints (#1464 review, round 1), then the stable
            // collection id — a total order so equal/empty-named collections (id is a UUID, name
            // defaults to "") don't reshuffle on recompute.
            let names = CollectionEditorNaming.listOrder($0.collection.name, $1.collection.name)
            return names != .orderedSame ? names == .orderedAscending
                                         : $0.collection.id.uuidString < $1.collection.id.uuidString
        }
    }

    /// How many distinct documents carry at least one note — the ``hasNotes`` badge.
    ///
    /// ONE source, unlike its neighbour below: this is what makes "Contains Notes" a narrower
    /// question than "All Research Documents".
    private var documentsWithNotesCount: Int {
        Set(allNotes.map { "\($0.volumeId)/\($0.documentId)" }).count
    }

    /// Total distinct documents across every annotation source — six since R-5 P2.
    private var allAnnotatedDocumentCount: Int { allAnnotatedKeys.count }

    /// Every document carrying any annotation this view knows about — six sources since R-5 P2.
    private var allAnnotatedKeys: Set<String> {
        ResearchDocumentAggregation.annotatedKeys(
            notes: allNotes, tagAssignments: allTagAssignments, collections: allCollections,
            highlights: allHighlights, summaries: allSummaries, visitDocuments: allVisitDocuments)
    }

    /// R-5 P2: the annotated documents an unreviewed change touched — the badge that waits.
    private var updatedDocumentCount: Int {
        allAnnotatedKeys.intersection(unreviewedRevisions.keys).count
    }

    /// Tags paired with their distinct-document count (notes + direct tags), sorted most-used first, and whether any document
    /// carries the tag itself, which a working corpus takes (row L195).
    private var sortedTagsWithCounts: [(tag: UserTag, count: Int, isOnADocument: Bool)] {
        allTags.compactMap { tag in
            let fromNotes = Set(
                allNotes
                    .filter { $0.userTagIds.contains(tag.id) }
                    .map { "\($0.volumeId)/\($0.documentId)" }
            )
            let fromDirect = Set(
                directlyTaggedDocs
                    .filter { $0.value.contains(tag.id) }
                    .map(\.key)
            )
            let count = fromNotes.union(fromDirect).count
            guard count > 0 else { return nil }
            return (tag: tag, count: count, isOnADocument: !fromDirect.isEmpty)
        }
        .sorted {
            // Most-used first, then alphabetical, then the unique tag id — a strict total order so
            // equal-count (and same-named) tags don't reshuffle on recompute.
            if $0.count != $1.count { return $0.count > $1.count }
            let names = $0.tag.name.localizedCaseInsensitiveCompare($1.tag.name)
            return names != .orderedSame ? names == .orderedAscending
                                         : $0.tag.id.uuidString < $1.tag.id.uuidString
        }
    }

    /// Doc key → highlights array (newest-first), built from `allHighlights`.
    /// R-5 P2: summary counts by document key.
    private var summarizedDocs: [String: Int] {
        ResearchDocumentAggregation.summaryCounts(allSummaries)
    }

    /// R-5 P2: documents named by any archive-visit plan. `documentKey` is already the composite.
    private var visitPlanDocs: Set<String> {
        Set(allVisitDocuments.map(\.documentKey).filter { !$0.isEmpty })
    }

    private var highlightedDocs: [String: [DocumentHighlight]] {
        var result: [String: [DocumentHighlight]] = [:]
        for h in allHighlights {
            let key = "\(h.volumeId)/\(h.documentId)"
            result[key, default: []].append(h)
        }
        return result
    }

    /// Highlight colors that have at least one document, paired with distinct-document
    /// count, in the canonical order (`HighlightColor.allCases`).
    private var sortedHighlightColorsWithCounts: [(color: DocumentHighlight.Color, count: Int)] {
        DocumentHighlight.Color.allCases.compactMap { color in
            let docs = Set(
                allHighlights
                    .filter { $0.color == color }
                    .map { "\($0.volumeId)/\($0.documentId)" }
            )
            return docs.isEmpty ? nil : (color: color, count: docs.count)
        }
    }

    /// Aggregates all four annotation sources by document for the given sidebar item.
    ///
    /// - `.allAnnotated`: union of notes, direct tags, collection entries, and highlights
    /// - `.tag(id)`: documents whose notes or direct assignments carry this tag
    /// - `.collection(id)`: documents in this specific collection
    /// - `.highlightColor(color)`: documents with at least one highlight of this color
    ///
    /// Documents with no notes have `latestNote == nil`. Sorted by newest annotation
    /// date (considering both `lastModified` of notes and `createdAt` of highlights).
    /// Reads every unreviewed change the device's re-indexes recorded (R-5 P2).
    private func loadUnreviewedRevisions() async {
        guard let pipeline = appState.indexingPipeline else { return }
        do {
            let rows = try await pipeline.unreviewedDocumentRevisions()
            let vanished = try await pipeline.vanishedDocumentKeys()
            unreviewedRevisions = Dictionary(rows.map { ("\($0.volumeId)/\($0.documentId)", $0) },
                                             uniquingKeysWith: { first, _ in first })
            vanishedKeys = Set(vanished)
            changesAreUnread = false
        } catch {
            // The rows read before stay marked as they were, and the list of the changed ones says that it couldn't be read.
            FailureWords.note(error, "Reading which annotated documents changed")
            changesAreUnread = true
        }
    }

    private func documents(for item: ResearchSidebarItem) -> [ResearchDocumentEntry] {
        let matchingKeys: Set<String>
        switch item {
        case .allAnnotated:
            matchingKeys = allAnnotatedKeys
        case .hasNotes:
            matchingKeys = Set(allNotes.map { "\($0.volumeId)/\($0.documentId)" })
        case .tag(let id):
            let fromNotes  = Set(allNotes.filter { $0.userTagIds.contains(id) }
                                         .map { "\($0.volumeId)/\($0.documentId)" })
            let fromDirect = Set(directlyTaggedDocs.filter { $0.value.contains(id) }.map(\.key))
            matchingKeys = fromNotes.union(fromDirect)
        case .collection(let collId):
            matchingKeys = Set(collectionMemberships.filter { $0.value.contains(collId) }.map(\.key))
        case .highlightColor(let color):
            matchingKeys = Set(
                allHighlights
                    .filter { $0.color == color }
                    .map { "\($0.volumeId)/\($0.documentId)" }
            )
        case .updated:
            // Only ANNOTATED documents: a changed document nobody wrote on is not the reader's
            // to review, and the design's whole claim is confined to what they annotated.
            matchingKeys = allAnnotatedKeys.intersection(unreviewedRevisions.keys)
        case .history:
            // The trail is not an annotation source — `HistoryView` reads it directly.
            matchingKeys = []
        case .notes:
            // Not a document filter either — `destination(for:)` routes this to `AllNotesScreen`,
            // whose rows are notes. Present so the switch stays exhaustive.
            matchingKeys = []
        }

        // Seed the grouped notes dictionary, with one copy of each note however many are stored
        // under its id (#1791), so a document does not list or count a note twice.
        var grouped: [String: [ResearchNote]] = [:]
        for key in matchingKeys { grouped[key] = [] }
        for note in ResearchNote.oneCopyEach(allNotes) {
            let key = "\(note.volumeId)/\(note.documentId)"
            if matchingKeys.contains(key) {
                grouped[key, default: []].append(note)
            }
        }

        // **Hoisted, and this is a hang fix rather than a tidy-up.** All five of these are COMPUTED
        // properties that walk an entire `@Query` array and build a fresh dictionary. Read inside
        // the `compactMap` below they were rebuilt once per document, making this O(documents ×
        // annotations) — and `summarizedDocs` is the expensive one, because every field it touches
        // on a `GeneratedSummary` goes through SwiftData's `persistentBackingData` rather than a
        // plain array read. A sample of the beachball (build 45, Open Research from Settings ▸
        // Volumes & Storage ▸ After an Update) put 2,393 of 2,626 samples in `summarizedDocs` →
        // `summaryCounts`, which reads three properties on every summary, once per document.
        //
        // Shadowing by the same name is deliberate: the loop body needs no edits, and any future
        // read of these names inside this function gets the local rather than the recompute.
        let directlyTaggedDocs = directlyTaggedDocs
        let collectionMemberships = collectionMemberships
        let highlightedDocs = highlightedDocs
        let summarizedDocs = summarizedDocs
        let visitPlanDocs = visitPlanDocs

        return grouped.compactMap { key, notes -> ResearchDocumentEntry? in
            let parts = key.split(separator: "/", maxSplits: 1).map(String.init)
            guard parts.count == 2 else { return nil }

            // Total-order tiebreaks (by record id) so equal-timestamp notes/highlights don't
            // reshuffle across recomputes — `latestNote` (sortedNotes.first) and the highlight-strip
            // `ForEach` below both consume these. UUID isn't Comparable, so compare `uuidString`.
            let sortedNotes = notes.sorted {
                let l = $0.lastModified ?? .distantPast, r = $1.lastModified ?? .distantPast
                return l != r ? l > r : $0.id.uuidString < $1.id.uuidString
            }
            let directTagIds = Set(directlyTaggedDocs[key] ?? [])
            let noteTagIds   = Set(notes.flatMap { $0.userTagIds })
            let colIds       = collectionMemberships[key] ?? []
            let docHighlights = (highlightedDocs[key] ?? []).sorted {
                let l = $0.createdAt ?? .distantPast, r = $1.createdAt ?? .distantPast
                return l != r ? l > r : $0.id.uuidString < $1.id.uuidString
            }

            return ResearchDocumentEntry(
                id: key,
                volumeId: parts[0],
                documentId: parts[1],
                latestNote: sortedNotes.first,
                noteCount: notes.count,
                summaryCount: summarizedDocs[key] ?? 0,
                isInVisitPlan: visitPlanDocs.contains(key),
                revision: unreviewedRevisions[key],
                isVanished: vanishedKeys.contains(key),
                allTagIds: noteTagIds.union(directTagIds),
                collectionIds: colIds,
                highlights: docHighlights,
                listedColor: item.highlightColor
            )
        }
        .sorted { lhs, rhs in
            // Sort by the most recent annotation of any type…
            let lhsDate = [lhs.latestNote?.lastModified,
                           lhs.highlights.first?.createdAt].compactMap { $0 }.max() ?? .distantPast
            let rhsDate = [rhs.latestNote?.lastModified,
                           rhs.highlights.first?.createdAt].compactMap { $0 }.max() ?? .distantPast
            if lhsDate != rhsDate { return lhsDate > rhsDate }
            // …then the doc key, so the order is a strict TOTAL order. Without this, every document
            // with no note/highlight date (collection-only or directly-tagged-only docs) ties at
            // `.distantPast`. `sorted(by:)` IS stable, so it faithfully reproduces the tie order of
            // its input — the `matchingKeys` Set / `grouped` Dictionary iteration order, which Swift
            // derives from a per-process randomized hash seed and re-derives on every recompute (the
            // post-open `loadHeaders` merge, any @Query update). So the tied rows arrive in a new
            // order each time and `ForEach` — keyed by the stable id — animates a reshuffle: issue
            // #390's "reordering/flickering after open". Ordering by the unique id kills the ties.
            return lhs.id < rhs.id
        }
    }

    /// Navigation title for the document list column.
    private func listTitle(for item: ResearchSidebarItem) -> String {
        switch item {
        case .allAnnotated:
            return String(localized: "research.sidebar.allNotes",
                          defaultValue: "All Research Documents")
        case .hasNotes:
            return String(localized: "research.sidebar.hasNotes", defaultValue: "Contains Notes")
        case .notes:
            // Unreachable in practice, like `.history` below: `destination(for:)` routes this to
            // `AllNotesScreen`, which titles itself. Present so the switch stays exhaustive.
            return String(localized: "research.sidebar.notes", defaultValue: "All Notes")
        case .tag(let id):
            return allTags.first(where: { $0.id == id })?.name
                ?? String(localized: "research.list.unknownTag", defaultValue: "Tag")
        case .collection(let id):
            let name = allCollections.first(where: { $0.id == id })?.name ?? ""
            return CollectionEditorNaming.listName(savedName: name)   // As every list row reads (#1464).
        case .highlightColor(let color):
            return highlightNames.listTitle(color)
        case .updated:
            return String(localized: "research.list.updated", defaultValue: "Changed by an update")
        case .history:
            // `HistoryView` sets its own navigation title; this is only reached if a future
            // caller asks for the label outside `destination(for:)`.
            return String(localized: "research.sidebar.history", defaultValue: "History")
        }
    }
}


// MARK: - ResearchDocumentAggregation + the app's models

// `ResearchDocumentAggregation` moved to FRUSCoreKit for FRUS Explorer Light (S17b), with its rules over
// values: `FRUSCoreKit/Research/ResearchDocumentAggregation.swift`. These overloads take the app's models,
// as every call site here passes them, and hand the kit their values.
extension ResearchDocumentAggregation {

    /// The DISTINCT documents a collection's entries name, under ``countsAsAnnotation(_:)``: the kit's
    /// ``distinctDocumentKeys(among:)`` over the entries' values.
    static func distinctDocumentKeys(in entries: [CollectionEntry]) -> Set<String> {
        distinctDocumentKeys(among: entries.map(Entry.init(of:)))
    }

    /// Every `"volumeId/documentId"` carrying at least one annotation, across six sources: the kit's
    /// ``annotatedKeys(among:)`` over the models' values.
    static func annotatedKeys(notes: [ResearchNote],
                              tagAssignments: [DocumentTagAssignment],
                              collections: [Collection],
                              highlights: [DocumentHighlight],
                              summaries: [GeneratedSummary],
                              visitDocuments: [ArchiveVisitDocument]) -> Set<String> {
        annotatedKeys(among: Sources(
            notes: notes.map { DocumentRef(volumeId: $0.volumeId, documentId: $0.documentId) },
            tagAssignments: tagAssignments.map { DocumentRef(volumeId: $0.volumeId, documentId: $0.documentId) },
            collections: collections.map { ($0.documentEntries ?? []).map(Entry.init(of:)) },
            highlights: highlights.map { DocumentRef(volumeId: $0.volumeId, documentId: $0.documentId) },
            summaries: summaries.map(Summary.init(of:)),
            visitDocumentKeys: visitDocuments.map(\.documentKey)))
    }

    /// Per-document count of the summaries a Research row may name — drafts excluded: the kit's
    /// ``summaryCounts(among:)`` over the summaries' values.
    static func summaryCounts(_ summaries: [GeneratedSummary]) -> [String: Int] {
        summaryCounts(among: summaries.map(Summary.init(of:)))
    }
}

extension ResearchDocumentAggregation.Entry {
    /// An entry's values.
    init(of entry: CollectionEntry) {
        self.init(kind: entry.kind, volumeId: entry.volumeId, documentId: entry.documentId)
    }
}

extension ResearchDocumentAggregation.Summary {
    /// A summary's values.
    init(of summary: GeneratedSummary) {
        self.init(volumeId: summary.volumeId, documentId: summary.documentId,
                  isHeadnoteDraft: summary.isHeadnoteDraft)
    }
}

// MARK: - ResearchHighlightDot

/// A color's dot beside its name in Research's list.
///
/// In a chosen row on the Mac it has a white edge (the owner's answer 1061): the row is blue there, and a blue dot on it was
/// not to be seen, which mattered little while the row said *Blue* and matters where it says *Policy*.
///
/// Version history:
///   1.0 — 2026-12-31 (row L207): initial implementation, from the row
private struct ResearchHighlightDot: View {
    /// The color.
    let color: DocumentHighlight.Color

    @Environment(\.backgroundProminence) private var backgroundProminence

    var body: some View {
        let isInAChosenRow = backgroundProminence == .increased
        Circle()
            .fill(color.swiftUIColor.opacity(isInAChosenRow ? 1 : 0.75))
            .frame(width: 10, height: 10)
            .overlay {
                if isInAChosenRow { Circle().stroke(Color.white, lineWidth: 1.5) }
            }
    }
}

// MARK: - ResearchHighlightStrip

/// A highlighted passage in a document's row in Research: a narrow bar in its color, and the passage's words over a little of the
/// color, or words that stand for a highlight kept before its passage was (Session 131).
///
/// In the row that a Mac's keyboard is at, the words stand over a little of their own color, and the bar has a white edge as a
/// color's dot does in the sidebar (``ResearchHighlightDot``): the row is blue there, and the bar may be too.
///
/// Version history:
///   1.0 — 2027-01-01 (row L217): initial implementation, from the row
struct ResearchHighlightStrip: View {
    /// The highlight.
    let highlight: DocumentHighlight

    @Environment(\.backgroundProminence) private var backgroundProminence

    var body: some View {
        let color = highlight.color.swiftUIColor, isInAChosenRow = backgroundProminence == .increased
        let bar = UnevenRoundedRectangle(topLeadingRadius: 2, bottomLeadingRadius: 2, bottomTrailingRadius: 0, topTrailingRadius: 0)
        HStack(spacing: 0) {
            Rectangle()
                .fill(color.opacity(isInAChosenRow ? 1 : 0.75))
                .frame(width: 3)
                .clipShape(bar)
                .overlay {
                    if isInAChosenRow { bar.stroke(Color.white, lineWidth: 1) }
                }
            Group {
                if highlight.selectedText.isEmpty {
                    Text(String(localized: "research.highlight.noText",
                                defaultValue: "Highlighted passage"))
                        .italic()
                        .foregroundStyle(ResearchRowColor(caption: .tertiary))
                } else {
                    Text(highlight.selectedText)
                        .foregroundStyle(ResearchRowColor(caption: .secondary))
                }
            }
            .font(.caption)
            .lineLimit(2)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            Spacer(minLength: 0)
        }
        .background(isInAChosenRow ? AnyShapeStyle(HierarchicalShapeStyle.primary.opacity(0.08)) : AnyShapeStyle(color.opacity(0.08)))
        .clipShape(RoundedRectangle(cornerRadius: 4))
    }
}

// MARK: - ResearchRowList

/// One of Research's two lists whose rows open something: its documents, and *All Notes*. On a Mac the keyboard goes through it
/// (row L217, the owner's answer 1142): ↑ and ↓ go from row to row, and Return opens the row they're at, as in the Search window.
///
/// A Mac's list takes the keyboard as a whole, so Tab reaches no button in a row (#2137), and until L217 no key opened a document
/// or a note here. A click opens a row without choosing it, as it did, since the row is a button. On iPhone and iPad no row can be
/// chosen, and the list is the one it was.
///
/// ## Whose the chosen row is
/// This view's own. Research gathers its documents again each time its own view is drawn (#1196), and with the row's id there,
/// each press of ↓ would gather them.
///
/// ## What can be read on the blue
/// The list draws the row that the keyboard is at on its blue. SwiftUI's two grays were 3.52:1 and 1.94:1 there, and 3.96:1 and
/// 2.06:1 in the dark (macOS 27.3). So each line of that row has the color of its title, 5.46:1 and 6.32:1, and a line with a color
/// of its own gives it up there (``ResearchRowColor``). In a window that isn't in front the chosen row is gray, and every line has
/// its own color again.
///
/// Version history:
///   1.0 — 2027-01-01 (row L217): initial implementation
struct ResearchRowList<Item: Identifiable, Row: View>: View {
    /// What the rows are of.
    let items: [Item]
    /// Opens one, as its row's button does.
    let open: (Item) -> Void
    /// A row: its button, and its menu.
    @ViewBuilder let row: (Item) -> Row

    #if os(macOS)
    /// The row that the keyboard is at.
    @State private var chosen: Item.ID?
    #endif

    var body: some View {
        #if os(macOS)
        List(selection: $chosen) {
            ForEach(items) { row($0) }
        }.measuresLastRows()
        .onKeyPress(.return) {
            guard let item = items.first(where: { $0.id == chosen }) else { return .ignored }
            open(item)
            return .handled
        }
        #else
        List(items) { row($0) }.measuresLastRows()
        #endif
    }
}

/// The color of a line in a row of Research: the line's own, and the color of the row's title while the list draws the row on its
/// blue (``ResearchRowList``), where a gray is hard to read and a tag's blue couldn't be seen.
///
/// Each line asks for itself, since a row can't hand its lines another gray. On a text, `.secondary` is half of the first color set
/// around it, and the second and the third that are set with that one never show (macOS 27.3 and iOS 27.0).
struct ResearchRowColor: ShapeStyle {

    /// What a line has in every other row.
    private enum Own {
        case color(Color)
        case caption(CaptionStyle)
    }

    private let own: Own

    /// A line with a color of its own, such as a tag's.
    init(color: Color) { own = .color(color) }

    /// A line in one of the app's grays, or in the color of the words themselves (``CaptionStyle``).
    init(caption: CaptionStyle) { own = .caption(caption) }

    func resolve(in environment: EnvironmentValues) -> AnyShapeStyle {
        let isOnBlue = environment.backgroundProminence == .increased, title = AnyShapeStyle(HierarchicalShapeStyle.primary)
        return switch own {
        case .color(let color): isOnBlue ? title : AnyShapeStyle(color)
        case .caption(let caption): isOnBlue ? title : caption.resolve(in: environment)
        }
    }
}

// MARK: - ResearchDocumentRowText

/// What a Research document row prints to name its document (L21, UI review MAC-5, #1921): a line
/// with the document's number, and the title beneath it.
///
/// A row printed the head and the volume, so three same-headed telegrams, Documents 474, 475 and
/// 476 of `frus1946v06`, each "The Chargé in the Soviet Union (Kennan) to the Secretary of State",
/// read alike (`macos/research`, rows 1, 5 and 6). The number was loaded with the head and never
/// drawn. The line is the Mac collection manager's row label
/// (`CitableDocumentNumber.rowLabel(printed:documentId:)`): "Document 475"; "Unnumbered
/// (d710a-1)" for a document the volume prints without a number; else the id. Search's rows name
/// the number too, as "Doc 475" on the Mac and "475." on iPhone and iPad.
///
/// The title loses a leading number the line above already prints: #1391's rule for a row that
/// draws the number as an element of its own (`DocumentHeaderDisplay.numberedRow(header:number:)`),
/// since 79,496 of the corpus's 314,571 heads open with it ("81. Memorandum From…"), and the row
/// would read "Document 81" over "81. Memorandum From…". The stored head is not changed: the
/// document a row opens is titled with it in full.
enum ResearchDocumentRowText {

    /// The number line and the title of one row.
    ///
    /// - Parameters:
    ///   - facts: What the index holds for the document, or `nil` until the rows' heads load
    ///     (`ResearchRowHeads`), or when its volume is not indexed.
    ///   - documentId: The document's id.
    /// - Returns: The line, which is never empty, and the title, which is never empty.
    static func parts(facts: DocumentDisplayTitle.Facts?, documentId: String) -> (label: String, title: String) {
        let label = CitableDocumentNumber.rowLabel(printed: facts?.documentNumber, documentId: documentId)
        let title = DocumentDisplayTitle.text(facts, documentId: documentId)
        let number = CitableDocumentNumber.resolve(printed: facts?.documentNumber, documentId: documentId)
        return (label, DocumentHeaderDisplay.numberedRow(header: title, number: number).title)
    }
}

// MARK: - ResearchRowHeads

/// Loads the Research rows' heads from the cross-reference store: ``View/researchRowHeads(for:from:into:)``.
///
/// **A load is made for the documents AND the store it reads** (L38, #1946). `ResearchView`'s own
/// loader until L38 made one each time the documents changed, and a load that found no store kept
/// nothing. The store comes and goes on its own clock:
/// - **boot sets it** after a window that opens first may be up already. The Mac's Research window
///   is a scene of its own; restored at launch, it drew its rows and made its first load with no
///   store, and boot set the store 0.9 s later (measured in the check copy's log);
/// - **`AppState.refreshReadOnlyStores()` replaces it** after every indexing batch, and after the
///   passes a normal launch runs, and the store it replaces may have read nothing for a volume that
///   was being indexed (#275).
///
/// Each of those is a new store, so a load keyed on the store's identity is made again with it.
///
/// **That was not the whole of #1946.** Its sightings, rows with their ids until the sidebar's
/// selection changed, came back in the check copy with the Research window opened from the menu
/// after launch, and this log showed all nine heads read from the store and merged: the rows were
/// not redrawn. They read the state only inside the list's `ForEach`; `ResearchView` now reads it in
/// its own body too (`navigationContainerBody`), so a merge builds the rows anew.
///
/// `ResearchRowHeadsTests` starts the loader with no store, and with a store that has no row for
/// the document; before L38 each kept the row's id.
///
/// Version history:
///   1.0 — L38 (#1946): out of `ResearchView`; loads again when the store arrives or is reopened,
///          and logs what each read found
struct ResearchRowHeads: ViewModifier {

    /// The rows' documents, as `"volumeId/documentId"` keys.
    let documentKeys: [String]
    /// The store the heads are read from; `nil` until boot sets it.
    let store: CrossReferenceStore?
    /// The heads read so far, keyed like ``documentKeys``. A load adds to them and replaces what it
    /// read again; it never removes one.
    @Binding var headers: [String: CrossReferenceStore.DocumentTitleFacts]

    /// Says what each read found, so a sighting like #1946's can be told apart in the log: rows that
    /// keep their ids after a read that found their heads were not redrawn, where rows after a read
    /// that found none, or none with a store, were not loaded.
    nonisolated private static let log = Logger(subsystem: "bottsywattsy.FRUS-Explorer", category: "ResearchRowHeads")

    func body(content: Content) -> some View {
        content.task(id: Load(documentKeys: documentKeys, store: store.map(ObjectIdentifier.init))) {
            let facts = await Self.facts(for: documentKeys, from: store)
            Self.log.notice("""
                Research rows: read \(facts.map { String($0.count) } ?? "none", privacy: .public) \
                of \(documentKeys.count, privacy: .public) heads, \
                \(store == nil ? "with no store" : "from the store", privacy: .public)
                """)
            if let facts {
                headers.merge(facts) { _, new in new }
            }
        }
    }

    /// What one load is made for: the rows' documents, and the store it reads, by identity.
    ///
    /// The store's identity and not a flag for whether there is one, because a reopened store is
    /// a store again where there already was one. A new store is made while the one it replaces is
    /// still held, so the two never share an identity.
    struct Load: Hashable {
        /// The rows' documents.
        let documentKeys: [String]
        /// The store, or `nil` until boot sets it.
        let store: ObjectIdentifier?
    }

    /// What the index holds for each of `documentKeys`, or `nil` when there is no store to read,
    /// no key to read, or the read fails.
    ///
    /// - Parameters:
    ///   - documentKeys: `"volumeId/documentId"` keys. One without a `/` is passed over.
    ///   - store: The store to read; `nil` reads nothing.
    /// - Returns: The facts by key, without the keys the index has no row for.
    static func facts(for documentKeys: [String],
                      from store: CrossReferenceStore?) async -> [String: CrossReferenceStore.DocumentTitleFacts]? {
        guard let store, !documentKeys.isEmpty else { return nil }
        let pairs = documentKeys.compactMap { key -> (volumeId: String, documentId: String)? in
            let parts = key.split(separator: "/", maxSplits: 1).map(String.init)
            return parts.count == 2 ? (volumeId: parts[0], documentId: parts[1]) : nil
        }
        return await FailureWords.passingOver("Reading the titles of Research’s documents") { try await store.documentTitleFacts(for: pairs) }
    }
}

extension View {
    /// Loads the heads of the Research rows' documents into `headers` (``ResearchRowHeads``).
    ///
    /// - Parameters:
    ///   - documentKeys: The rows' documents, as `"volumeId/documentId"` keys.
    ///   - store: The store to read them from; `nil` until boot sets it.
    ///   - headers: Where the heads go.
    func researchRowHeads(for documentKeys: [String], from store: CrossReferenceStore?,
                          into headers: Binding<[String: CrossReferenceStore.DocumentTitleFacts]>) -> some View {
        modifier(ResearchRowHeads(documentKeys: documentKeys, store: store, headers: headers))
    }
}

// MARK: - Counts

extension ResearchView {
    /// A document row's summary count. It read "1 summaries" (row L139, #2229; the owner's answer 540).
    ///
    /// - Parameter count: The document's generated summaries.
    /// - Returns: "1 summary" at one, and the count grouped for the locale otherwise.
    nonisolated static func summaryCountLine(_ count: Int) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "research.row.summaries.one", defaultValue: "%@ summary"),
                         many: String(localized: "research.row.summaries.many", defaultValue: "%@ summaries"))
    }
}

// MARK: - RunsWhenIndexingEnds

/// Runs something once an indexing batch has ended (row L200).
///
/// A modifier, so that the reading is its own and not the page's. The batch changes several times a second while the app
/// indexes, and a page that reads it in its body is drawn again each time, with every sheet that it has presented: over a
/// visit opened from Research, the rows of *Priority Tiers* slid aside and back four times a second in **Edit**, and a row's
/// **Delete** was gone before it could be tapped.
private struct RunsWhenIndexingEnds: ViewModifier {

    /// What to run.
    let action: @MainActor () async -> Void

    @Environment(AppState.self) private var appState

    func body(content: Content) -> some View {
        content
            .onChange(of: appState.indexingBatch == nil) { _, hasEnded in
                if hasEnded { Task { await action() } }
            }
    }
}
