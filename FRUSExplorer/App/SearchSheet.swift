// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

#if os(macOS)

import SwiftData
import SwiftUI

// MARK: - MacSearchWindowView

/// Full-text search window content for the macOS Search window scene (`"frus.search"`).
///
/// ## Layout (top to bottom)
/// 1. Search input + Tips toggle
/// 2. Scope toggles (Documents · Notes · Summaries · Collections)
/// 3. Filter row (Date · Volume/subseries · Tagged · Advanced…)
/// 4. Document type selector (Both / Primary only / Editorial notes only)
/// 5. Sort bar (result count with page range · page size picker · sort order)
/// 6. Results list (current page of `pagedResults`)
/// 7. Pagination bar (prev · page indicator · next)
/// 8. Tips panel (collapsible)
///
/// ## Persistence
/// Lives in a `Window` scene so state (query, filters, results, page) is retained
/// while the user examines documents in the main window. The window can be resized
/// freely and remains open across navigation.
///
/// ## Navigation
/// Selecting a result calls `AppState.openDocument(_:from: .tool(.search))`, which routes it to
/// this window's provenance host — the document window Search was launched from — falling back
/// (most-recently-key live host → mint a standalone window) when that host has closed. The search
/// window stays open.
///
/// ## Pending Search
/// `AppState.pendingSearch` (set by "Find all mentions" in `PersonDetailSheet`) is
/// observed here. On change the parameters are applied and a new search fires.
/// Producers open the window directly (`openWindow(id: "frus.search")`) alongside the
/// hand-off — the old MainWindowView opening relay is retired (provenance PR 2).
///
/// ## Advanced Filters
/// Tapping "Advanced…" in the filter row opens `SearchFilterView` in a popover
/// anchored to the button (UI audit C4). Filters apply **live**: an `.onChange`
/// on `filterVM.advancedFilterSignature` calls `searchVM.applyAdvancedFilters()`
/// per edit, which copies filter state into `parameters` and bumps
/// `parametersVersion`, re-running the search via `.task(id: searchVM.searchTrigger)`
/// while the result list stays visible behind the popover.
///
/// Version history:
///   1.0 — New UI scaffolding (macOS-only; uses MacSearchViewModel)
///   1.1 — Add pagination, page size picker, Advanced Filters sheet, resizable frame
///   1.2 — Converted from sheet to Window scene; removed navigationPath binding and Cancel
///   1.3 — Session 120: result-count label shows true uncapped total; over-cap advisory
///          recommends narrowing by date; result row uses TEI-derived snippet with two
///          full lines of surrounding context (no stemmed-token leakage)
///   1.4 — Session 120: "Find by Citation" button surfaces CitationLookupView in the
///          search window so macOS users have a direct entry point
///   1.5 — Session 121: `.onSubmit` now calls `searchVM.submitSearch()` instead of
///          launching an independent Task; avoids parallel search tasks that caused
///          the "three result sets" cycling bug
///   1.6 — Session 2026-06-07: over-cap advisory gains a "Visualize in Corpus
///          Analytics" button — hands submittedQuery + active date filter off to
///          `AnalyticsView` via `AppState.pendingAnalytics` (see `AnalyticsParameters`)
///   1.7 — Session 2026-06-07: each completed search now records a
///          `SearchHistoryEntry` (`searchVM.recordSearchHistory`), surfaced in
///          the new macOS "History" menu and "Complete History" window
///   1.8 — Session 2026-06-07: timeline toggle added to the sort bar — swaps
///          the results list/pagination for `DocumentTimelineView` (the same
///          Swift Charts visualization already used on iOS Search and in the
///          Collections editor), bringing chronological browsing to macOS
///   1.9 — Fix: added `.task` (no id) to consume `AppState.pendingSearch` on
///          initial window load. The existing `.onChange` only fires on value
///          *changes*; when the window is newly opened after `pendingSearch` is
///          already set, the new view's `.onChange` never fires for that value.
///   1.10 — Session 159: result row context menu gained a working "Open in New
///          Window" (was a deferred stub) that opens the document in its own
///          `DocumentWindowID` window via `openWindow`; macOS shows it as a tab or
///          a separate window per the user's "Prefer tabs" setting since document
///          windows share a `WindowGroup`. Default click still opens in the main
///          window (`navigateToResult` → `pendingBrowseDocument`).
///   1.11 — Session 2026-07-04 (Source Explorer Phase 5 S6): the result row's
///          "Archival Neighbors…" action opens the value-based Archival Neighbors
///          window (`openWindow(value: ArchivalNeighborsRequest.document…)`) instead
///          of a sheet, so the neighbors list survives row navigation; the
///          `archivalNeighborsTarget` state and its `.sheet` were removed
///   1.12 — Session 2026-07-04 (macOS UI audit B4): "Find by Citation" opens the
///          frus.citationLookup window (⌘⇧F, the sibling find flow) instead of a
///          sheet; the `showCitationLookup` state and its `.sheet` were removed
///   1.13 — Session 2026-07-04 (macOS UI audit C4): advanced filters became a live
///          popover anchored to the "Advanced…" button — edits apply immediately
///          via `.onChange(of: filterVM.advancedFilterSignature)`; the modal sheet
///          and its `onDismiss` batch `applyAdvancedFilters()` call were removed
///   1.14 — Session 2026-07-04 (macOS UI audit A7): result rows are keyboard-
///          navigable — the results List gained selection (`selectedResultId`),
///          so ↑/↓ traverse rows natively and ↩ opens the selected result; a row
///          click now also selects it (so arrow keys continue from the row the
///          user last opened), preserving the click-to-open behavior
///   1.15 — #1275 follow-up: the Advanced popover's My Tags list follows the reader's tag order,
///          over a tag query now sorted by name so the order has an alphabetical baseline
///   1.16 — #1297: the search tips stop calling lowercase or/not literal words (false since
///          Session 159), say an exclusion applies to the terms typed with it wherever it sits
///          and is the same as NOT, and that `-(…)` or `NOT (…)` excludes a group
///   1.17 — #1297 round 1: the Query Inspector strip shows on `QueryInspection.showsStrip`, so a refused
///          query says why it has no expression; the `=word` tip says the mark is ignored where a match
///          need not contain the word (parser 6.3)
///   1.18 — #1297 round 4: the `=word` tip states D4 as the Analytics help and both manuals do — the mark applies
///          where every OR alternative marks the word and is ignored when only one does. Its "as in one OR
///          alternative" read as though each mark of `=cold war OR =cold peace` were ignored, which parser 6.5
///          applies
///   1.19 — #1299: the Tips panel renders `SearchTip.syntaxRows` and `SearchTipNote.filterNotesMac` from the shared
///          model, in place of ten literal rows (the date row named an attribute the index no longer prefers, the
///          person row said "across volumes" and is gone by owner decision, the scope row said a chip change
///          persisted); in Meaning mode it shows the Meaning-mode note instead of the rows. Rows are one accessibility
///          element each, in an adaptive grid inside a height-capped scroll view. The button's label, the header
///          (now a heading) and the help text (`search.tips.help.v2`, which no longer promises a stemming tip) are
///          localized, and the button carries `.isSelected` while open. Find ▸ Search Tips… opens the panel through
///          `AppState.pendingSearchTips`. A failed search now shows its message: the window never rendered
///          `searchError`, so a refused query, the empty-scope guard and the Meaning-mode errors all fell through to
///          an empty result list. Since the view shows any standing error, a rebuilt index clears it with the results
///          and the field (#1299 follow-up).
///   1.20 — #1491 review round 1: a result row names a document the volume prints without a number "Unnumbered
///          (d710a-1)" (`CitableDocumentNumber.captionLabel`), where it printed "Doc [Unnumbered document following …]"
///   1.21 — #1584, #1592, #1595, #1596: the result-set scope is the view model's, so a full Meaning list no
///          longer draws the over-cap advisory or its triangle; Visualize in Corpus Analytics is offered in
///          Keywords mode only; a hand-off goes through `applyHandoff(_:)`; Checklist Mode says when Log Research
///          Sessions is off (`ChecklistLoggingNotice`).
///   1.22 — #1577 lane 2: the facet panel's count, wording and keys, and the Reading picker's gate, are asked of
///          the view model, which answers from the route recorded with the rows; a reading that is open when its
///          gate shuts goes back to the list.
///   1.23 — #1646, #1648: the search task is the window's only search. A run a later one replaced records nothing and
///          leaves the facets alone; a recalled saved search and a moved person filter no longer run a second search
///          beside the task's; a recalled search is stamped with its own count, not the total on screen; a rebuilt
///          index replaces the search under way; and the working corpus banner's ✕ leaves the corpus alone
///          (`MacSearchViewModel.leaveWorkingCorpus()`), where it re-applied the filter view model over a facet's choice.
///   1.24 — 2026-10-18: the bookmark button presents `SaveSearchSheet`, iPhone and iPad's sheet with a body for the
///          Mac, from a `SaveSearchRequest`. This window's own sheet was built from a name and a Bool set beside it,
///          which the body never read, so it opened with its Save dimmed, and a click on it did nothing.
///   1.25 — #1577 lane 5: Search Within These Results. A titled toolbar button, Search Within Results, after Save as
///          Working Corpus…, holds the list on screen (`MacSearchViewModel.holdBase(meaningAvailable:)`); a row under
///          the corpus banner names it, with a ✕ that puts it back, and a plain label naming the field's engine takes the
///          Keywords | Meaning control's place. The field's prompt says what to type; a layer that finds nothing shows
///          `SearchLayerEmptyState`; a ranking's unranked rows follow a line that counts them; the count line, the facet
///          panel's preamble and a capture say what a layer is; and Save this search is off while a list is held. #1683:
///          a row's Mark Reviewed and Mark Page Reviewed wait for the rows of the search they mark, Select is off while a
///          search runs, a highlighted row's location and chips are drawn white (`SearchResultRow.tint(_:)`), and the
///          Reading picker is drawn dimmed while it is off
///   1.26 — #1577 lane 7: the held list's row offers Swap once a search has run inside the list
///          (`MacSearchViewModel.swapLayer()`), and the search task holds the swap's new list once its search is
///          recorded (`continueSwap(meaningAvailable:)`); the row and the engine label go on naming the list a swap let
///          go of until then
///   1.27 — #1686: the facet panel narrows through the view model (`MacSearchViewModel.applyFacetNarrowing(_:)` and
///          `applyFacetSelection(_:keys:)`), which remembers a Volumes facet's choice, so a change of project leaves it
///   1.28 — #1683: a checked row's Add N Selected to Collection… and Add Tags to N Selected…, dimmed by the limit,
///          say why under their names (`selectionAddRefusal`), which the strip says under its two buttons
///   1.29 — A18 (index version 70): a row with no dateline draws the day or span the index dates it by
///          (`SearchResult.drawnDate`), as the iPhone's and iPad's rows do
///   1.30 — #1761: a filter chip's ✕ takes the chip's trailing end at its full height, where only its
///          8-point glyph took a click, and keeps its own help; the editor's help moves onto the editor
///   1.31 — #1758: the results list opens at its top for a new search's rows and for another page, re-identified
///          on `executedSearchVersion` and `currentPage`
///   1.32 — 2026-11-15: #1905 (L15) — the token help reads *Chosen in Subjects* and *Subject areas are chosen in the facet panel*
///   1.33 — 2026-11-15: #1918 (L18) — the facet panel's Apply sends every staged section (IPH-3); with no volume
///          indexed a finished search shows `EmptyLibraryNotice`, whose Download Volumes… opens Settings ▸ Library ▸
///          Volumes & Storage, where the zero-result state blamed a term (HCD-4); every finished search is announced,
///          and a failed one says its error, where only a layer's finish was (A11Y-2); a snippet's matched words are
///          drawn as the reader draws a highlight, where they were yellow text (A11Y-1)
///   1.34 — 2026-12-06: row L120 — the Tips panel's items are laid out whole in the grid's own columns (`TipColumns`),
///          so a jump to the panel's end lands there, where the lazy grid's stopped up to 103 points short
///   1.35 — 2026-12-09: row Copy-6m — the count line, its "narrowed from" clause and its cap tooltip are FRUSCoreKit's
///          `MacResultCountCopy`, word for word
///   1.36 — 2026-12-09: row L122 — the zero-result view is shown the decomposition of the search on screen alone
///          (`QueryInspectorController.zeroResultDecomposition(for:)`), and nothing about its terms before their count
///   1.37 — 2026-12-12: #2210 (L124) — each run is handed the index's people, among whom a person filter's person is
///          found again (`MacSearchViewModel.personMentionStore`)
///   1.38 — L129: the count and the zero-result state ask whether a search ran (`MacSearchViewModel.hasSearched`), not
///          whether the field holds words, so a search with no words is counted and its zero-result state shows (#2227);
///          the zero-result view's last line names what the search was narrowed to (`ZeroResultScope`, #2223)
///   1.39 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   1.40 — L165 (the owner's answer 732): a row whose result is a section of a volume gives the volume's id alone over
///          its heading (`SearchResultRow.location`), where it said "Doc preface" over *Preface*
///   1.41 — 2026-12-21 (row L169, the owner's answer 728): the tooltip on a list cut short gives the results the app
///         loaded, whatever Checklist Mode hides, and Facets' tooltip no longer says the counts come before narrowing
///   1.42 — L173 (the owner's answer 799): an index that would not open is said, where the window prepared one for
///          good
///   1.43 — 2026-12-22 (row L170, the owner's answers 789 and 832): the Type menu has Search's own names, and its token's
///         help says what *Documents only* leaves out, in place of help on the menu's items, which a Mac shows nowhere; and
///         the panel behind Advanced… is told the engine the window searches with
///   1.44 — 2026-12-23 (row L170): the Type and Front matter filters over the results show their value, which a borderless
///         menu had left out
///   1.45 — 2026-12-23 (row L178, the owner's answer 862): a long list's first page takes the last search's place while the
///         rest is read, in the list it becomes (`MacSearchViewModel.listOnScreen`), and a page's lines are cut when it's
///         shown; Facets waits for the list
///   1.46 — 2026-12-28 (row L184, #2385): the sentence beside + Filter says what the search on screen covers, and Advanced…'s
///         help names what its panel has. The first said "front matter included, everything indexed" over a question too, and
///         the second named the document type, which that panel lost to the token row
///   1.47 — 2026-12-29 (row L198): no "No results" over a search that failed or the search model's offer, since neither
///         looked (`MacSearchViewModel.lookedForResults`); and a Concordance the index couldn't be read for says so
///   1.48 — 2026-12-30 (row L194, the owner's answers 1019 and 1023): the bar over the results names a collection or a saved
///         search that a chart or a word cloud opened Search inside, as it names a working corpus; and Visualize in Corpus
///         Analytics charts the documents that the search looked in
///   1.49 — 2026-12-30 (row L196, #2405; the owner's answer 1035): + Filter is drawn with its outline, and offers a question
///         to the whole series no Front matter
///   1.50 — 2026-12-31 (row L201, #2428): *Facets* says to VoiceOver whether its panel is open, as *Checklist* and *Select*
///         beside it say
struct MacSearchWindowView: View {

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openWindow) private var openWindow
    /// Opens the Settings window, for an empty library's Download Volumes… (HCD-4).
    @Environment(\.openSettings) private var openSettings

    /// Opens Archival Analytics scoped to this result set's volumes (#833).
    ///
    /// Extracted from the closure because the type-checker could not solve it inline — the
    /// facet panel's initializer is already a large expression.
    private func openArchivalProfile(volumeIds: [String], query: String) {
        // The query the FACETS describe, handed over by the panel. The view model's own property
        // is a live text-field buffer (#833 review).
        let term = query.trimmingCharacters(in: .whitespaces)
        let label: String
        if term.isEmpty {
            label = String(localized: "facets.provenance.openProfile.label.results",
                           defaultValue: "Search results")
        } else {
            label = String(format: String(localized: "facets.provenance.openProfile.label %@",
                                          defaultValue: "Search: %@"), term)
        }
        appState.openArchivalScope(ArchivalScopeRequest(volumeIds: volumeIds, label: label),
                                   from: nil)
        appState.bindTool(.archivalAnalytics, to: appState.provenance(of: .search))
        openWindow.fronting(id: "frus.archivalAnalytics")
    }

    /// Opens the Subject Explorer window (#1023).
    ///
    /// `from: nil` because on macOS `openSubjectExplorer` addresses `.macSubjects` itself — the
    /// scene id, not the presenting window. Fronting is a separate step and is required: the
    /// hand-off alone sets the payload and leaves the window wherever it was, which for a window
    /// the reader has never opened means nowhere.
    private func browseTopics() {
        appState.openSubjectExplorer(.all, from: nil)
        appState.bindTool(.subjects, to: appState.provenance(of: .search))
        openWindow.fronting(id: "frus.subjects")
    }

    @State private var searchVM = MacSearchViewModel()

    /// Keyboard focus for the query field (#749 / audit L-35).
    ///
    /// The window had no focus machinery at all, so on first open the caret landed wherever AppKit's
    /// initial-first-responder pick put it, and on every re-summon it stayed on whatever was last
    /// focused — typing a query moved the result-list selection instead of editing text.
    @FocusState private var queryFieldFocused: Bool

    /// The Query Inspector's state for this window (Q-2).
    @State private var inspectorController = QueryInspectorController()

    /// The facet panel's state for this window (R-1).
    @State private var facetController = FacetPanelController()

    /// Whether the facet inspector column is showing. `@SceneStorage` so each window keeps
    /// its own choice.
    /// Was `@SceneStorage`; now per-session (#754 / audit L-45, owner decision: stop persisting).
    ///
    /// The flag survived a relaunch. The query, results and `FacetPanelController` it describes did
    /// not — they are `@State` — so the window could reopen with **the facet inspector extended over
    /// nothing**: a persisted description of discarded content. Restoring only the half that costs
    /// nothing to restore is worse than restoring neither, because the surviving half asserts the
    /// other one exists.
    @State private var showFacetPanel = false

    /// Whether the inspector's detail rows are showing. `@SceneStorage` so the choice is
    /// remembered per window, as the design asks, rather than globally.
    /// Same reasoning as `showFacetPanel` (#754 / L-45): the Query Inspector describes a search
    /// that does not survive the relaunch either.
    @State private var inspectorExpanded = false

    @State private var showAdvancedFilters = false
    @State private var showTimeline = false
    /// Concordance mode (R-3b). Mutually exclusive with the timeline — both replace the results list.
    @State private var showConcordance = false
    @State private var concordance = ConcordancePage()
    @State private var concordanceSort: KWICSort = .leftContext
    /// Collocates mode (S-2). Mutually exclusive with the other two — all three replace the list.
    @State private var showCollocates = false

    /// Which reading the three flags currently amount to.
    ///
    /// `ResultReading` was already used in this file for `isPaged`; M-4's toolbar adopts the rest
    /// of it. The precedence lives in the enum, beside the flags, so the control cannot name one
    /// reading while `resultsList`'s `else if` chain shows another.
    private var activeReading: ResultReading {
        ResultReading.active(timeline: showTimeline,
                             concordance: showConcordance,
                             collocates: showCollocates)
    }

    /// The toolbar picker's binding — **assigns all three flags, never toggles one** (M-4 / 1b).
    ///
    /// This is the same shape `SearchView.readingSelection` has carried since the Q wave, and
    /// adopting it makes macOS's exclusivity **structural** rather than maintained by hand: the
    /// three buttons this replaces each cleared the other two in their own action closure, so the
    /// invariant lived at three call sites and a fourth reading would have had to remember it.
    /// `CollocationWiringAuditTests.modesAreMutuallyExclusive` branches on exactly this literal and
    /// then demands `let flags = selected.flags` below — it is written to fail a half-migration.
    private var readingSelection: Binding<ResultReading> {
        Binding(
            get: { activeReading },
            set: { selected in
                let flags = selected.flags
                showTimeline = flags.timeline
                showConcordance = flags.concordance
                showCollocates = flags.collocates
                // #1576 lane 4: the rows a selection is of are the list's. Another reading has
                // none to check, and the toolbar's toggle is dimmed under it.
                if selected != .list { searchVM.endSelecting() }
            }
        )
    }
    @State private var showSaveCorpusSheet = false
    /// A command chosen on a result row, with its documents frozen (#1576 lane 2). Presented by
    /// `bulkResultSheets`.
    @State private var bulkRequest: BulkResultRequest? = nil
    @State private var collocation: CollocationAnalysis.Outcome = .pending
    @State private var isLoadingCollocation = false
    /// macOS had no concordance loading indicator at all: `rebuildConcordance` set nothing, so a
    /// slow rebuild simply looked frozen. Added here because a collocation scan is heavier still.
    @State private var isLoadingConcordance = false
    /// Whether Log Research Sessions is on, for the line Checklist Mode shows while it is off (#1592).
    /// The key and the absent-means-on default are `AppState`'s, as in `HistoryView`.
    @AppStorage(AppState.researchLoggingPreferenceKey) private var loggingEnabled = true
    @AppStorage(SearchCollocationDefaults.windowKey) private var collocationWindow = 10
    @AppStorage(SearchCollocationDefaults.orderKey)
    private var collocationOrderRaw = CollocationOrder.evidence.rawValue
    /// What the bookmark button's Save this search names and saves, from the click until the sheet closes: one item, not
    /// a name beside a Bool (`SaveSearchRequest` says why).
    @State private var saveSearchRequest: SaveSearchRequest? = nil
    @State private var showSavedSearches = false
    /// The result row selected in the results List (UI audit A7): gives the list
    /// native ↑/↓ keyboard traversal, and ↩ opens the selected result. A stale id
    /// (after a new search or page change) simply matches no row. Never persisted.
    @State private var selectedResultId: SearchResult.ID? = nil

    /// All user tags fetched from SwiftData. Passed to `SearchResultRow` so tag UUID
    /// strings in results can be resolved to human-readable names. Sorted by name, because the
    /// Advanced popover's My Tags lists them in the reader's own order over that baseline (#1275);
    /// unsorted, it listed them in SwiftData's storage order.
    @Query(sort: \UserTag.name) private var allUserTags: [UserTag]
    /// The preferences record carrying the reader's own tag order (#1275).
    @Query(sort: \SyncedPreferences.createdAt) private var preferences: [SyncedPreferences]

    /// All known projects, for resolving the active project's name in the advanced
    /// filter panel's project-scope picker (#377 Phase 2).
    @Query private var allProjects: [Project]

    var body: some View {
        // The S6 boot guard, which this window never had — the same one `PeopleWindowView` and
        // `CitationLookupView` carry so a restored window "never renders the definitive empty
        // state as a lie".
        //
        // Without it, a Search window that came up before the search stack existed answered every
        // query with "No Results. Try different keywords." over an index holding 316,839
        // documents, left Facets disabled, and rendered the Advanced popover as an empty box —
        // three symptoms of one absence, none of them saying so.
        if appState.searchService == nil {
            ProgressView(String(localized: "search.preparingIndex",
                                defaultValue: "Preparing your index…"))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .givesWayToIndexFailure(in: appState)
        } else {
            loadedBody
        }
    }

    /// The window proper, once there is an index behind it.
    private var loadedBody: some View {
        VStack(spacing: 0) {

            // Checklist mode (#189-D): a zero-size, always-mounted observer keeps the reviewed
            // set in sync with the reading history via a live `@Query`, so opening a result by
            // any means (main window, new window, timeline) hides it. Re-created via `.id` when
            // the anchor moves (mode re-enable or a new search).
            if searchVM.checklistMode, let enabledAt = searchVM.checklistEnabledAt {
                ChecklistReviewedObserver(enabledAt: enabledAt) { keys in
                    searchVM.readSinceEnabledKeys = keys
                }
                .id(enabledAt)
            }

            searchInputRow
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 10)

            // #377 Phase 5: the ambient "Working on: <question>" lens (self-padded; zero height when inactive).
            WorkingOnBanner()
            appliedSetBanner
            // #1577 lane 5: the held list, named where the corpus is, inside it.
            heldListRow

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                // The "Search in" scope chips gate FTS columns; a meaning search reads none
                // of them, so offering the chips there would be a control wired to nothing.
                if searchVM.searchMode == .keywords {
                    scopeRow
                }
                // M-4 / design option 3a: the filter chips row and the always-visible Type row
                // collapse into one token row where only ACTIVE filters take space.
                filterTokenRow
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            Divider()

            if searchVM.searchMode == .meaning {
                // The Meaning strip replaces the MATCH inspector — no FTS expression exists,
                // and the strip carries the route's own disclosures. Not over a list cut at its
                // ceiling while what a question would rank inside it is not known (#1577 lane 6).
                if !searchVM.holdsTheMeaningStripBack {
                    SemanticModeStrip(disclosure: searchVM.semanticDisclosure,
                                      beyondCount: searchVM.beyondLibraryHits.count,
                                      pendingSetSize: searchVM.documentSetSize)
                }
            } else {
                queryInspectorStrip
            }

            sortBar
                .padding(.horizontal, 16)
                .padding(.vertical, 6)

            Divider()

            overCapAdvisory

            selectionStrip

            checklistHiddenBanner

            if searchVM.checklistMode && searchVM.displayedResults.isEmpty && !searchVM.results.isEmpty {
                // Checklist mode has hidden every result (#189-D).
                allReviewedEmptyState
            } else if let searchError = searchVM.searchError, searchVM.results.isEmpty, !searchVM.isSearching {
                // #1299: the window set `searchError` and never showed it. `hasZeroResults` excludes an errored search,
                // so every failure fell through to an empty `resultsList`: a query the parser refuses (`-korea`), the
                // empty-scope guard's own message, and the Meaning-mode errors were all a blank list. Before the
                // Meaning-mode empty state, which is a zero result and not a failure.
                searchErrorView(searchError)
            } else if let base = searchVM.pinnedBase ?? searchVM.swapUnderWay?.heldList, hasZeroResults,
                      !searchVM.semanticNeedsModel {
                // #1577 lane 5: before both zero-states below, neither of which may show while a list is held
                // (rule 7). With no search model the Meaning empty state's download offer shows, and the row stays.
                // A swap that has let go of the list keeps this until its first search runs (#1577 lane 7).
                layerEmptyState(base)
            } else if let reason = emptyLibraryReason {
                // HCD-4: before both zero-states below, as on iPhone and iPad. With no volume indexed the library is
                // why nothing was found, and the keyword state blamed a term.
                EmptyLibraryNotice(reason: reason, context: .search, onDownloadVolumes: openVolumesAndStorage)
                    // Fills the results area, as `searchErrorView` does: nothing else in this column grows, so the
                    // window centred its content on the notice, a blank band above the search row (L18's walk).
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if hasZeroResults, searchVM.beyondLibraryHits.isEmpty, !searchVM.semanticNeedsModel,
                      !searchVM.deletedTagFilterIds.isEmpty {
                // L174: before both zero-states below, as on iPhone and iPad. The deleted tag is why nothing was found.
                DeletedTagZeroResultView(deleted: searchVM.deletedTagFilterIds.count) {
                    searchVM.clearDeletedTagFilter()
                }
            } else if searchVM.searchMode == .meaning && hasZeroResults {
                // The Meaning mode's empty surface — the keyword zero-state diagnoses which
                // TERM is absent, the wrong claim twice over here, and beyond-library-only
                // matches are not a zero at all. See the iOS twin.
                SemanticMeaningEmptyState(
                    needsModel: searchVM.semanticNeedsModel,
                    disclosure: searchVM.semanticDisclosure,
                    beyondHits: searchVM.beyondLibraryHits,
                    onModelReady: {
                        // Re-fire the standing query through the trigger the executor owns.
                        searchVM.parametersVersion += 1
                    })
            } else if hasZeroResults {
                // macOS had NO zero-result state at all before Q-2: the chain fell through
                // to `resultsList`, which rendered an empty `List`, and the only zero-result
                // copy anywhere was the sort bar's "No results".
                //
                // Placement is load-bearing. This must precede `showTimeline`, which has no
                // emptiness condition of its own — after it, a zero-result search with the
                // timeline toggled on would render an empty timeline and the decomposition
                // would never evaluate. There is nothing to preserve in either mode when
                // the result set is empty.
                //
                // `hasZeroResults` asks whether a search ran (`MacSearchViewModel.hasSearched`), as iPhone and iPad ask
                // theirs, not whether words were submitted, which a search of filters alone has none of (#2227).
                // V-5 s3: the semantic fallback mounts BENEATH the decomposition — the shared
                // view, same as iOS, with the macOS document-opening route injected.
                ScrollView {
                    VStack(spacing: 0) {
                        QueryZeroResultView(
                            inspection: inspectorController.inspection
                                ?? QueryInspection(expression: nil, operands: [],
                                                   indexedVolumeCount: appState.indexedVolumeIds.count,
                                                   isFilterOnly: false),
                            // #2223: the last line names what the search that ran was narrowed to.
                            scope: ZeroResultScope(parameters: searchVM.submittedSearchParameters,
                                                   indexedVolumeIds: appState.indexedVolumeIds,
                                                   set: searchVM.appliedSetAlone),
                            hasTextTerms: searchVM.submittedSearchParameters.hasTextTerms,
                            decomposition: inspectorController.zeroResultDecomposition(
                                for: searchVM.submittedSearchParameters))
                            .frame(maxWidth: .infinity)
                        SemanticSearchFallbackView(
                            query: searchVM.submittedQuery,
                            searchVersion: searchVM.executedSearchVersion,
                            hasActiveFilters: searchVM.activeFilterSummary != nil,
                            openEntry: { entry in
                                appState.openDocument(entry, from: .tool(.search),
                                                      using: openWindow)
                            })
                    }
                }
                .task(id: searchVM.searchTrigger) {
                    await inspectorController.decomposeZeroResult(
                        parameters: searchVM.submittedSearchParameters,
                        service: appState.searchService)
                }
            } else if showCollocates {
                CollocationView(
                    scope: resultSetScope,
                    outcome: collocation, searchHasWords: searchVM.submittedSearchParameters.hasTextTerms,
                    windowSize: $collocationWindow,
                    order: Binding(get: { CollocationOrder(rawValue: collocationOrderRaw) ?? .evidence },
                                   set: { collocationOrderRaw = $0.rawValue }),
                    isLoading: isLoadingCollocation)
            } else if showConcordance {
                concordancePanel
            } else if showTimeline {
                timelineView
            } else if searchVM.isSearching, searchVM.results.isEmpty, !searchVM.isShowingFirstPage {
                // Under a first page the list shows (row L178), unless a date order chosen meanwhile has put it away.
                //
                // A dedicated branch, NOT a background on `resultsList`.
                //
                // The first attempt attached the cloud as `.background` of the List and it
                // was never visible on macOS. Measured on this platform, rendering the same
                // composition off-screen and counting pixels of a solid backdrop colour:
                //
                //     control, no List ......................... 100.0%
                //     List(.plain) + .background ................ 20.8%   <- what shipped
                //     List(.plain) + scrollContentBackground(.hidden)  20.8%
                //     EMPTY List(.plain) + .background .......... 20.8%
                //     greedy ProgressView + .background ......... 98.7%   <- this branch
                //
                // Two things worth keeping from that. An EMPTY list occludes just as much as
                // a populated one, so "the list has no rows, the background will show" is
                // false. And `.scrollContentBackground(.hidden)` — the obvious fix, and the
                // one the P-2 integration map suggested — changes nothing here at all.
                //
                // Replacing the list is sound precisely because this branch requires
                // `results.isEmpty`: there is nothing on screen to preserve. macOS's
                // deliberate keep-the-previous-results behaviour is untouched, because that
                // case takes the `else` below.
                firstSearchPendingView
            } else {
                resultsList
            }

            // Hoisted out of the results-list branch. It was unreachable under the concordance,
            // which covers exactly the page on screen (`SearchService.concordance` takes the
            // caller's displayed page) — so a macOS user could read the first page's occurrences
            // and had no control to reach the second. It must stay hidden under the timeline and
            // the collocates panel, which cover the whole retained set.
            if ResultReading.active(timeline: showTimeline,
                                    concordance: showConcordance,
                                    collocates: showCollocates).isPaged,
               searchVM.totalPages > 1 {
                Divider()
                paginationBar
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
            }

            if searchVM.showTips {
                Divider()
                tipsPanel
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .frame(minWidth: 640, idealWidth: 1380, maxWidth: .infinity,
               minHeight: 500, idealHeight: 680, maxHeight: .infinity)
        .animation(.easeInOut(duration: 0.15), value: searchVM.showTips)
        // The facet panel (R-1). `.inspector` is the macOS idiom the design asks for, and its
        // toggle now sits where that design wanted it: the **titlebar**, in the standard trailing
        // inspector position. R-1's own note here recorded why it could not — "`MacSearchWindowView`
        // has no `.toolbar` at all — verified, zero occurrences ... Adding one would change this
        // window's chrome, which is a separate decision from shipping the panel". M-4 / option 1b
        // is that decision, taken; `searchToolbar` below is the host R-1 lacked.
        .toolbar { searchToolbar }
        .inspector(isPresented: $showFacetPanel) {
            FacetPanelView(
                controller: facetController,
                // The count, the wording and the keys below are the view model's, which answers from the
                // route recorded with the rows and not from the picker (#1577 lane 2).
                matchCount: searchVM.facetMatchCount,
                isPartialEvidence: resultSetScope.isPartialEvidence,
                isChecklistHiding: searchVM.checklistMode
                    && searchVM.displayedResults.count < searchVM.results.count,
                isMeaningSearch: searchVM.resultsAreSemantic,
                // #2224: Volumes' rows are named from the catalogue, which the panel doesn't reach into.
                volumeEntry: { appState.manifestStore.entry(forVolumeId: $0) },
                onNarrow: { narrowing in
                    // Captured here because the narrow re-runs the search, and by the time
                    // the panel recomputes, its match count describes the narrowed set.
                    facetController.recordNarrowing(from: searchVM.totalMatchCount)
                    // The view model's, which remembers a volume so that a change of project
                    // leaves it (#1686).
                    searchVM.applyFacetNarrowing(narrowing)
                },
                onApplySelection: { choices in
                    // IPH-3: every staged section at once; the window's search task runs once for them.
                    guard !choices.isEmpty else { return }
                    facetController.recordNarrowing(from: searchVM.totalMatchCount)
                    for choice in choices {
                        searchVM.applyFacetSelection(choice.section, keys: choice.keys)
                    }
                },
                onOpenArchivalProfile: { openArchivalProfile(volumeIds: $0, query: $1) },
                onBrowseTopics: { browseTopics() },
                onDiscloseSection: { section in
                    Task {
                        await facetController.load(
                            section,
                            // A held list's own rows are aggregated under the match that found them (#1577 lane 5).
                            parameters: searchVM.facetParameters,
                            service: appState.searchService,
                            // Every route but a keyword match describes the keys of the list it holds.
                            documentKeys: searchVM.facetDocumentKeys)
                    }
                },
                // #1577 lane 5: a layer's preamble says what its list is.
                layerRoute: searchVM.facetLayerRoute)
                .awaitingTheList(searchVM.firstPage != nil)
                .inspectorColumnWidth(min: 240, ideal: 300, max: 420)
        }
        // Which tags there are, once the store holds them all, so that a filter by one that was deleted says so (L174).
        .onChange(of: appState.settledTagIds(allUserTags), initial: true) { _, ids in
            searchVM.settledTagIds = ids
        }
        .task(id: searchVM.searchTrigger) {
            searchVM.semanticBackend = makeSemanticBackend()
            searchVM.personMentionStore = appState.personMentionStore
            searchVM.readsAsAList = activeReading == .list
            // Row L200 (#2388): the strip takes its place as the search is sent, so that the results arrive under it.
            inspectorController.searchSent(parameters: searchVM.liveSearchParameters, service: appState.searchService,
                                           indexedVolumeCount: appState.indexedVolumeIds.count)
            // A run a later one replaced records nothing and leaves the facets alone: nothing it
            // found reached the window (#1648). This task is the window's only search: every change
            // that runs one changes the trigger.
            guard await searchVM.performSearch(service: appState.searchService) else { return }
            searchVM.recordSearchHistory(projectId: appState.activeProjectId,
                                         indexedVolumeCount: appState.indexedVolumeIds.count,
                                         in: modelContext)
            // A new result set invalidates every computed section. Keyed on the same trigger
            // the search itself uses, so a facet can never describe a previous match.
            facetController.invalidate(signature: searchVM.searchTrigger)
            // #1577 lane 7: a swap's new list is on screen and recorded. Holding it and submitting the held list's own
            // words inside it changes the trigger, so this task runs that search next, and records it.
            searchVM.continueSwap(meaningAvailable: appState.semanticQuerySearcher != nil)
        }
        // Keyed on the *live* text plus the filter version, not `searchTrigger`, so the
        // inspector explains the query as it is being typed — the design's "a researcher
        // learns NEAR by watching the expression change". The controller debounces, so a
        // keystroke costs nothing until typing settles.
        .task(id: "\(searchVM.queryText)|\(searchVM.parametersVersion)") {
            await inspectorController.refresh(
                parameters: searchVM.liveSearchParameters,
                service: appState.searchService,
                indexedVolumeCount: appState.indexedVolumeIds.count)
        }
        // R-3b: rebuild the concordance for the page on screen. `sort` is not a trigger — ordering is
        // applied at render time, and making it a fetch would stall a control that must feel instant.
        .task(id: ConcordanceRebuildKey(mode: showConcordance, rows: searchVM.pagedResults,
                                        version: searchVM.executedSearchVersion)) {
            await rebuildConcordance()
        }
        // Put the caret in the query field when the window first appears (#749 / audit L-35).
        // `.defaultFocus` alone is not trusted here: `CitationLookupView` — the sibling find window —
        // needed `.defaultFocus` PLUS a `.task` fallback because, in its own words, defaultFocus
        // "never landed". A one-tick delay lets the field exist before focus is assigned.
        .task {
            await Task.yield()
            queryFieldFocused = true
        }
        // And again on every ⌥⌘F / toolbar-Search re-summon. Re-fronting a singleton window runs no
        // code inside it and never resets first responder, so without this the caret stayed on
        // whatever was last focused — typing a query drove the result-list selection instead. Same
        // shape as `DocumentFindBar`'s `focusToken` (the established in-repo pattern).
        .onChange(of: appState.searchQueryFocusToken) { _, _ in
            queryFieldFocused = true
        }
        // Same rollup-renumbering hazard as iOS (#747), in a window that can sit open for days.
        .onChange(of: appState.personRollupGeneration) { _, _ in
            Task {
                // A binding that moved bumps `parametersVersion`, so the search task runs the search
                // again. A second run here raced it, and since #1648 one of the two would be dropped.
                await searchVM.refreshPersonRollupBinding(using: appState.personMentionStore)
            }
        }
        // A dropped person filter changes the result set, so it is announced rather than left for
        // the user to notice that a chip is missing (#747). Rare by construction: it fires only
        // when the anchor's volume has left the index.
        .alert(String(localized: "search.person.filterDropped.title",
                      defaultValue: "Person filter cleared"),
               isPresented: Binding(get: { searchVM.droppedPersonFilterNotice != nil },
                                    set: { if !$0 { searchVM.droppedPersonFilterNotice = nil } })) {
            Button(String(localized: "common.ok", defaultValue: "OK"), role: .cancel) {}
        } message: {
            Text(searchVM.droppedPersonFilterNotice ?? "")
        }

        .task {
            // Consume search parameters set *before* this window was opened.
            // `.onChange` only fires on subsequent value changes — it misses the
            // initial `pendingSearch` that was already set when the Window scene
            // created a fresh `MacSearchWindowView` instance.
            if let search = appState.consumeHandoff(\.pendingSearch, for: .macSearch) { take(search) }
            // #1299: Find ▸ Search Tips… usually opens this window as well, so its request is read here too.
            if appState.consumeHandoff(\.pendingSearchTips, for: .macSearch) != nil {
                searchVM.showTips = true
            }
        }
        // Not keyed on the page: a collocation reads the whole retained set, so paging changes
        // nothing about the answer. Keyed on the window, which does.
        .sheet(isPresented: $showSaveCorpusSheet) {
            SaveWorkingCorpusSheet(
                results: searchVM.displayedResults,
                // A held list's own words while its rows are shown, where the field is empty (#1577 lane 5).
                queryText: searchVM.wordsOfTheRowsShown,
                indexedVolumeCount: appState.indexedVolumeIds.count,
                scope: resultSetScope)
        }
        // #1576 lane 2: Add to Collection from a result row, presented from the request's own
        // frozen list. Lane 4: what an add did while selecting goes to the strip, the selection's
        // or one row's from its own menu.
        // Lane 5: Add Tags, whose outcome also goes to the rows, which show the new tag at once.
        .bulkResultSheets($bulkRequest, indexingPipeline: appState.indexingPipeline,
                          onAdded: { outcome, collection in
            searchVM.recordCollectionAdd(
                outcome, collectionName: CollectionEditorNaming.listName(savedName: collection.name))
        }, onTagged: { outcome, tagNames in
            searchVM.recordTagAssign(outcome, tagNames: tagNames)
        })
        .task(id: CollocationRebuildKey(mode: showCollocates, window: collocationWindow,
                                        version: searchVM.executedSearchVersion,
                                        language: LanguageAnalysisMonitor.shared.revision)) {
            await rebuildCollocation()
        }
        .onChange(of: appState.pendingSearch) { _, _ in
            guard let search = appState.consumeHandoff(\.pendingSearch, for: .macSearch) else { return }
            take(search)
        }
        .onChange(of: appState.pendingSearchTips) { _, _ in
            guard appState.consumeHandoff(\.pendingSearchTips, for: .macSearch) != nil else { return }
            searchVM.showTips = true
        }
        .onChange(of: appState.indexGeneration) { _, _ in
            // #1648: a search still under way against the old index cannot put its rows back.
            searchVM.replaceSearchesUnderWay()
            // #1577 lane 5: nor can a held list, whose rows were the old index's.
            searchVM.letGoOfBaseForRebuiltIndex()
            searchVM.results = []
            searchVM.queryText = ""
            // #1299: `searchErrorView` shows any standing error beside empty results, so it goes with them.
            searchVM.searchError = nil
            // #1577 lane 1: and so does the last Meaning run's disclosure, which the strip and
            // the empty state would go on reading as a description of rows that are gone.
            searchVM.semanticDisclosure = nil
        }
        // #1577 lane 2: a reading that is open when its door shuts goes back to the list. The picker's
        // own setter closes the readings on a switch; this is for rows that arrive by another route
        // while a reading is open, which would otherwise leave it behind a dimmed control. Here and
        // not on the toolbar's picker, which is not in the window while it is folded into the » menu.
        .onChange(of: searchVM.offersReadings) { _, offered in
            if !offered { readingSelection.wrappedValue = .list }
        }
        // Row L178: a reading chosen while a search runs has no first page to show.
        .onChange(of: activeReading) { _, reading in searchVM.readsAsAList = reading == .list }
        // A11Y-2: every finished search is announced, what it found, where #1577 lane 5 announced a layer's
        // alone; a failed one says its error, which a refused query sets with no search run.
        .modifier(SearchFinishAnnouncer(version: searchVM.executedSearchVersion,
                                        error: searchVM.searchErrorText,
                                        finished: { announceFinishedSearch() }))
        // Project History scope (#377 Phase 2a): the macOS Search window is a persistent
        // Window scene, so an active-project change must reset the scope and drop any stale
        // `documentIds` gate — otherwise a search picked to "this project's documents" for
        // project A would keep gating results to A's set after the user switched to B.
        .onChange(of: appState.activeProjectId) { _, _ in
            refreshProjectScope(resetSelection: true)
        }
        .sheet(item: $saveSearchRequest) { request in
            SaveSearchSheet(request: request) { name in
                modelContext.insert(SavedSearch(name: name, parameters: request.parameters))
            }
            .modelContainer(modelContext.container)
        }
        .sheet(isPresented: $showSavedSearches) {
            SavedSearchesView { saved in
                // A SavedSearch archives FTS parameters and its freshness watermark diffs
                // against FTS counts — running one is a keyword search by definition.
                searchVM.searchMode = .keywords
                // The search task runs it: `applyParameters` changes the trigger. This closure ran a
                // second search of its own until #1648, which raced the task's.
                // Inside the set it was saved in (row L195, the owner's answer 1037).
                let gates = saved.gates(in: modelContext, indexedVolumeIds: appState.indexedVolumeIds)
                searchVM.applyParameters(saved.searchParameters, savedSearch: saved.id, inside: gates.set, leavingOut: gates.leftOut)
                Task {
                    // W-5 (#266): stamp the run watermark from the saved search's own count, the
                    // baseline the freshness badge is computed against. Synced, so running it here
                    // clears every device's badge. Not the total on screen: a search saved outside any
                    // set runs inside the corpus applied (#1646).
                    await SavedSearchFreshnessEvaluator.recordRun(
                        of: saved, service: appState.searchService, people: appState.personMentionStore,
                        indexedVolumeCount: appState.indexedVolumeIds.count,
                        context: modelContext)
                }
            }
            .modelContainer(modelContext.container)
        }
    }

    // MARK: - Search Input Row

    private var searchInputRow: some View {
        HStack(spacing: 10) {
            // The engine picker (V-5 hybrid page); absent on a build whose semantic stack
            // never booted, leaving the window exactly what it always was. While a list is held it
            // gives way to a label naming the engine the field runs inside it (#1577 lane 5): the
            // field runs the other engine only, and a disabled picker would explain nothing. A swap
            // under way keeps the label until its new list is held (#1577 lane 7).
            if let base = searchVM.pinnedBase ?? searchVM.swapUnderWay?.heldList {
                heldEngineLabel(base.direction.fieldEngine)
            } else if appState.semanticQuerySearcher != nil {
                Picker(String(localized: "search.mode.title", defaultValue: "Search by"),
                       selection: Binding(
                           get: { searchVM.searchMode },
                           set: { newMode in
                               guard newMode != searchVM.searchMode else { return }
                               searchVM.searchMode = newMode
                               // Keyword-only surfaces close on a mode flip — see the iOS
                               // twin. The trigger itself carries the mode, so a standing
                               // query re-runs through the newly chosen engine.
                               showTimeline = false
                               showConcordance = false
                               showCollocates = false
                               showFacetPanel = false
                           })) {
                    ForEach(SearchMode.allCases, id: \.self) { mode in
                        Text(mode.label).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)

                // The prompt follows the engine (Meaning mode asks for a question), and the
                // keyword wording keeps naming this window's three searchable scopes — their
                // chips are far below the field, so this is where a reader learns notes and
                // summaries are in play. Inside a held list it says what to type and where it
                // runs (#1577 lane 5, `SearchLayerDirection.fieldPrompt`).
                TextField(
                    searchVM.pinnedBase?.direction.fieldPrompt ?? searchVM.searchMode.fieldPrompt(
                        keywordPrompt: String(localized: "search.query.placeholder.mac",
                                              defaultValue: "Search documents, notes, summaries…")),
                    text: $searchVM.queryText)
                    .textFieldStyle(.plain)
                    .font(.title3)
                    .focused($queryFieldFocused)
                    .onSubmit { searchVM.submitSearch() }

                if !searchVM.queryText.isEmpty {
                    Button {
                        searchVM.queryText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.tertiary)
                    }
                    .buttonStyle(.plain)
                    .help(String(
                        localized: "search.field.clear.help",
                        defaultValue: "Clear search field"
                    ))
                    .accessibilityLabel(String(
                        localized: "search.field.clear.a11y",
                        defaultValue: "Clear search"
                    ))
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color.secondary.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(Color.secondary.opacity(0.2), lineWidth: 0.5)
            )

            Button {
                searchVM.showTips.toggle()
            } label: {
                Label(String(localized: "search.tips.button", defaultValue: "Tips"),
                      systemImage: "questionmark.circle")
                    .font(.subheadline)
                    .foregroundStyle(searchVM.showTips ? Color.accentColor : Color.secondary)
            }
            .buttonStyle(.plain)
            .help(String(
                localized: "search.tips.help.v2",
                defaultValue: "Show or hide the search tips: phrases, OR and NOT, exclusions, groups, prefixes, NEAR, exact words, and what the date filter and the Search in chips do"
            ))
            // The on state was carried by colour alone; the same fix #1215 gave the scope chips.
            .accessibilityAddTraits(searchVM.showTips ? .isSelected : [])

            Button {
                // B4: Citation Lookup is its own window (⌘⇧F) — the sibling find
                // flow to this Search window (⌥⌘F).
                openWindow.fronting(id: "frus.citationLookup")
            } label: {
                Label(
                    String(localized: "search.citationLookup.button",
                           defaultValue: "Find by Citation"),
                    systemImage: "doc.text.magnifyingglass"
                )
                .font(.subheadline)
                .foregroundStyle(Color.secondary)
            }
            .buttonStyle(.plain)
            .help(String(
                localized: "search.citationLookup.help",
                defaultValue: "Resolve a pasted or manually entered FRUS citation to a specific document"
            ))

            Divider()
                .frame(height: 14)
                .padding(.horizontal, 2)

            // Save this search
            Button {
                saveSearchRequest = SaveSearchRequest(words: searchVM.submittedQuery, parameters: parametersToSave)
            } label: {
                Image(systemName: "bookmark")
                    .font(.callout)
                    .foregroundStyle(Color.secondary)
            }
            .buttonStyle(.plain)
            // #1577 lane 5: a layered search is not saved (the owner's decision 4). The help says where the durable
            // form is. The reason then was that its gate would be stored and dropped on recall, where a smart
            // collection honours it. Since row L195 a recalled search takes its gate up again, and the decision stands.
            .disabled(searchVM.submittedQuery.trimmingCharacters(in: .whitespaces).isEmpty
                      || searchVM.pinnedBase != nil)
            .help(searchVM.pinnedBase != nil
                  ? SearchLayerCopy.saveSearchUnavailable
                  : String(
                      localized: "search.saveSearch.help",
                      defaultValue: "Save this search so you can quickly run it again"
                  ))
            .accessibilityLabel(String(
                localized: "search.saveSearch.a11y",
                defaultValue: "Save this search"
            ))

            // Open saved searches
            Button {
                showSavedSearches = true
            } label: {
                Image(systemName: "bookmark.fill")
                    .font(.callout)
                    .foregroundStyle(Color.secondary)
            }
            .buttonStyle(.plain)
            .help(String(
                localized: "search.savedSearches.help",
                defaultValue: "Browse and re-run your saved searches"
            ))
            .accessibilityLabel(String(
                localized: "search.savedSearches.a11y",
                defaultValue: "Saved searches"
            ))
        }
    }

    // MARK: - Save this search

    /// The search Save this search saves: the window's parameters with the submitted words in them, which
    /// `MacSearchViewModel` keeps apart, in `submittedQuery`; and inside a working corpus, with every document of the corpus
    /// (row L195, `SearchParameters.savedInsideAll(of:projectGate:in:)`).
    private var parametersToSave: SearchParameters {
        var parameters = searchVM.parameters
        let words = searchVM.submittedQuery.trimmingCharacters(in: .whitespaces)
        parameters.keywords = words.isEmpty ? nil : words
        return parameters.savedInsideAll(of: searchVM.appliedSet, projectGate: searchVM.filterVM?.projectDocumentGate, in: modelContext)
    }

    // MARK: - Scope Row

    /// The row's own lead-in, and the three chip names.
    ///
    /// **Computed properties rather than expressions inlined into the calls below, for a reason
    /// that is not style.** `MacChromeHonestyTests.everyScopeChipIsWired` reads this file line by
    /// line and, on each line that mounts a chip, looks for the view-model property it binds.
    /// Wrapping a `String(localized:)` call into the argument list pushes `isOn:` onto a line of
    /// its own, the parse finds nothing, and the M-10 guard — that every scope chip reaches the
    /// query — stops measuring anything. (Its `bound.count >= 3` floor would report that rather
    /// than pass quietly, which is why the shape of that test is worth preserving instead of
    /// loosening.)
    ///
    /// Both scanners key on the type name followed by an open paren, so this note deliberately
    /// does not spell that pair: prose holding it reads as a mount, which is exactly how
    /// `ScopeChipTests.chipLabelsAreLocalized` first failed.
    ///
    /// **Computed, not `static let`.** A `static let` resolves once per process, so the strings
    /// would survive a locale change that recreated the view.
    ///
    /// No String Catalog ships, so each `defaultValue:` here **is** the string on screen. The
    /// wording is unchanged from the raw literals these replace.
    private var searchInLabel: String {
        String(localized: "search.scope.searchIn", defaultValue: "Search in")
    }

    /// The Documents chip's name.
    private var documentsScopeLabel: String {
        String(localized: "search.scope.documents.label", defaultValue: "Documents")
    }

    /// The Notes chip's name.
    private var notesScopeLabel: String {
        String(localized: "search.scope.notes.label", defaultValue: "Notes")
    }

    /// The Summaries chip's name.
    private var summariesScopeLabel: String {
        String(localized: "search.scope.summaries.label", defaultValue: "Summaries")
    }

    private var scopeRow: some View {
        HStack(spacing: 6) {
            Text(searchInLabel)
                .font(.subheadline)
                .foregroundStyle(.tertiary)

            ScopeChip(label: documentsScopeLabel, isOn: $searchVM.scopeDocuments)
                .help(String(
                    localized: "search.scope.documents.help",
                    defaultValue: "Search the full text of FRUS documents (header, dateline, source note, body)"
                ))
            ScopeChip(label: notesScopeLabel, isOn: $searchVM.scopeNotes)
                .help(String(
                    localized: "search.scope.notes.help",
                    defaultValue: "Search the body text of your research notes"
                ))
            ScopeChip(label: summariesScopeLabel, isOn: $searchVM.scopeSummaries)
                .help(String(
                    localized: "search.scope.summaries.help",
                    defaultValue: "Search the text of generated AI summaries"
                ))
            // A "Collections" chip stood here and was removed (UI review M-10). It was a live,
            // toggleable control bound to `MacSearchViewModel.scopeCollections`, which had
            // **exactly one reader in the codebase: this binding**. Every sibling scope projects
            // through a `didSet` into `parameters` and `filterVM`; that one did not, so toggling
            // it returned identical results. Its only disclosure was `.help` hover text reading
            // "(deferred — not yet wired)" — on the platform where hover is the one interaction a
            // user need never perform.
            //
            // The repo's no-silent-no-ops standard leaves three outcomes: it works, it is
            // disabled with a visible reason, or it does not ship. Removal is the smallest honest
            // one while collection search is unimplemented — a disabled chip with visible
            // "not available" text would spend width in a row this review separately calls dense
            // (M-4) to advertise a feature that does not exist.
            //
            // **Collection search was designed and DECLINED by the owner, 2026-09-10**, so the
            // chip is not coming back. This comment used to end "restoring it is a one-line change
            // on the day `includeCollections` reaches `SearchParameters`"; that sentence was wrong
            // in both halves, and `MacSearchViewModel`'s `scopeCollections` note records why.
        }
    }

    // MARK: - Project Scope (#377 Phase 2a)

    /// (Re)loads the active project's engaged-document set into the advanced-filter VM and
    /// re-applies the resulting `documentIds` gate to the executed query. The single path
    /// for keeping the macOS project scope live — called both when the Advanced-filter
    /// panel opens and when the active project changes.
    ///
    /// - Parameter resetSelection: when `true`, first resets the scope to `.off` (used on an
    ///   active-project change, so a History selection never silently carries to a different
    ///   project); when `false`, preserves the current selection (used when merely reopening
    ///   the panel for the same project).
    ///
    /// No-ops when the filter VM does not yet exist (the panel has never been opened, so no
    /// scope can be active and `parameters.documentIds` is already `nil`).
    private func refreshProjectScope(resetSelection: Bool) {
        guard let fvm = searchVM.filterVM else { return }
        if resetSelection {
            fvm.projectScope = .off
            fvm.projectOnlyNew = false
        }
        guard let pid = appState.activeProjectId else {
            fvm.projectScope = .off
            fvm.projectOnlyNew = false
            fvm.projectEngagedDocumentKeys = []
            fvm.projectFocusVolumeIds = []
            fvm.projectScopeName = nil
            searchVM.applyProjectScope()
            return
        }
        let project = allProjects.first { $0.id == pid }
        fvm.projectScopeName = project?.name
        // Focus volumes resolve from the project's subjects via the bundled profiles — an
        // in-memory lookup, so set synchronously (#377 Phase 2b).
        fvm.projectFocusVolumeIds = SearchViewModel.focusVolumeIds(for: project)
        // Compute the engaged set on a background context so a large library never freezes
        // the UI (#377 Phase 2a fix). The scalar name is set synchronously (cheap); the
        // key set arrives asynchronously and re-applies the scope when ready. Sorted so an
        // unchanged set compares equal in `applyProjectScope` (no spurious re-search).
        let container = modelContext.container
        Task {
            let keys = await ProjectEngagedDocuments.keys(forProject: pid, container: container)
            fvm.projectEngagedDocumentKeys = keys.sorted()
            searchVM.applyProjectScope()
        }
    }

    // MARK: - Titlebar toolbar (M-4 / design option 1b)

    /// The window's titlebar controls: how to read the results, and what to do with them.
    ///
    /// ## What this fixes, in the review's own words
    /// M-4's complaint is that the Search window delivers meaning through hover: a row of icon-only
    /// toggles whose names existed only in `.help` text, on the one platform where hover is an
    /// interaction a reader need never perform. **Every control here carries a visible label.** The
    /// sort bar keeps only what reads the list — the count, the page size, the sort order.
    ///
    /// ## Why the three readings become one control rather than three labelled buttons
    /// Because exclusivity stops being a rule three call sites must remember. Each of the buttons
    /// this replaces did `showX.toggle(); if showX { showY = false; showZ = false }` — the invariant
    /// restated three times, once per control, with nothing checking that a fourth reading would
    /// restate it. A `Picker` over `ResultReading` assigns the whole triple through
    /// ``readingSelection``, so no reachable assignment leaves two readings on. It also gives the
    /// control real picker semantics for VoiceOver ("Timeline, 2 of 4") in place of four unrelated
    /// buttons, and it makes **List an explicit state** rather than the absence of the other three.
    ///
    /// ## What is lost, and why it is acceptable
    /// A segmented picker cannot carry per-segment `.help`, so the four individual tooltips go. The
    /// one fact they carried that the labels do not is the **denominator**: the concordance covers
    /// one page while its neighbours cover the whole retained set. That is preserved on the
    /// picker's own tooltip, from `ResultReading.denominatorDescription` — the same string iOS
    /// shows under its menu row, rather than a second wording of the same fact.
    ///
    /// ## Placement is load-bearing in two ways
    /// **Save Corpus is beside the readings, never inside them.** It writes a durable
    /// `WorkingCorpus`, it is the only one of these whose effect outlives the search, and it gates
    /// on `displayedResults` where the readings gate on `results`. It once sat physically between
    /// Concordance and Collocates, which `ResultReadingTests.macOSGrouping` was written to prevent;
    /// that test is retargeted at this structure rather than retired.
    /// **Facets is trailing**, the standard position for an inspector toggle, which is what it is.
    ///
    /// ## No keyboard shortcuts here, deliberately
    /// The design proposes ⌘1–⌘4, ⌥⌘S, ⇧⌘L and ⌥⌘F. **⌥⌘F is already this window's own summon
    /// shortcut** (`FindMenuContent`, with a recorded M-14 decision behind it: "⌘S is Save
    /// everywhere on the platform"), so binding Facets to it would collide with the command that
    /// opens the window Facets lives in. The rest are free — but the app has no Search
    /// `CommandMenu` and no Search focused-value key, so they would ship with **no menu-bar
    /// equivalent**, i.e. as meaning discoverable only by already knowing it. That is M-4's own
    /// complaint in a new costume. Shortcuts and their menu-bar equivalents belong together, in a
    /// change that adds the command channel.
    @ToolbarContentBuilder
    private var searchToolbar: some ToolbarContent {
        ToolbarItem(placement: .automatic) {
            Picker(selection: readingSelection) {
                ForEach(ResultReading.allCases) { reading in
                    Label(reading.title, systemImage: reading.systemImage)
                        .tag(reading)
                }
            } label: {
                Text(String(localized: "search.reading.label", defaultValue: "Reading"))
            }
            .pickerStyle(.segmented)
            // macOS renders a toolbar `Label` icon-only unless the style is forced.
            .labelStyle(.titleAndIcon)
            // Every reading reads the words a keyword match found: the view model's rule, as on iOS
            // (#1577 lane 2). A reading open when the door shuts is closed with it, in `body`.
            .disabled(searchVM.results.isEmpty || !searchVM.offersReadings)
            // Dimmed by hand (#1683): macOS 27 draws a disabled segmented picker in the titlebar at full strength
            // beside its dimmed neighbours, though it answers no click.
            .opacity(searchVM.results.isEmpty || !searchVM.offersReadings ? 0.45 : 1)
            .help(String(
                format: String(localized: "search.reading.help %@",
                               defaultValue: "How to read these results. The concordance covers %@; the others cover the whole retained set."),
                ResultReading.concordance.denominatorDescription?.lowercased()
                    ?? String(localized: "search.mode.denominator.concordance.fallback",
                              defaultValue: "this page")))
        }

        ToolbarItem(placement: .automatic) {
            Button {
                showSaveCorpusSheet = true
            } label: {
                Label(String(localized: "search.corpus.save", defaultValue: "Save as Working Corpus…"),
                      systemImage: "tray.full")
            }
            .labelStyle(.titleAndIcon)
            .disabled(searchVM.displayedResults.isEmpty)
            .help(String(localized: "search.corpus.save.help",
                         defaultValue: "Save these results as a named working corpus you can search inside later"))
        }

        // #1577 lane 5: Search Within Results, after Save as Working Corpus…, titled as its neighbours are.
        // It holds the list on screen and turns the field to the other engine: words in a Meaning list, a
        // question over a keyword list or a browse. The help says which; no shortcut, as for the rest.
        ToolbarItem(placement: .automatic) {
            let direction = searchVM.layerDirection(meaningAvailable: appState.semanticQuerySearcher != nil)
            Button {
                holdBase()
            } label: {
                Label(SearchLayerCopy.searchWithinResults,
                      systemImage: direction == .rankByMeaning ? SemanticGlyph.feature : "text.magnifyingglass")
            }
            .labelStyle(.titleAndIcon)
            .disabled(direction == nil)
            // #1577 lane 6: over a list cut at its ceiling, the help says a question ranks the whole match.
            .help(SearchLayerCopy.searchWithinResultsHelp(
                direction, isHolding: searchVM.pinnedBase != nil,
                cutAt: searchVM.isResultSetTruncated ? searchVM.lastFetchLimit : nil))
        }

        ToolbarItem(placement: .primaryAction) {
            Button {
                searchVM.setChecklistMode(!searchVM.checklistMode)
            } label: {
                Label(String(localized: "search.checklist.short", defaultValue: "Checklist"),
                      systemImage: "checklist")
            }
            .labelStyle(.titleAndIcon)
            .foregroundStyle(searchVM.checklistMode ? Color.accentColor : Color.secondary)
            .disabled(searchVM.results.isEmpty)
            .help(searchVM.checklistMode
                  ? String(localized: "search.checklist.off.help",
                           defaultValue: "Turn off Checklist Mode and show every result")
                  : String(localized: "search.checklist.on.help",
                           defaultValue: "Checklist review mode — hide results as you review them"))
            .accessibilityLabel(String(localized: "search.checklist.toggle", defaultValue: "Checklist Mode"))
            .accessibilityValue(searchVM.checklistMode
                                ? String(localized: "search.checklist.state.on", defaultValue: "On")
                                : String(localized: "search.checklist.state.off", defaultValue: "Off"))
        }

        // #1576 lane 4: selection, beside Checklist. Titled, like its neighbours, and a toggle:
        // on, every row shows a checkbox and the strip above the list holds the commands. It
        // turns on for the list reading only, with rows to check and no error, which is drawn in
        // the rows' place; and it is never dimmed while on, so that it can always turn off: a
        // selection marked reviewed to its last row leaves a list with nothing in it.
        ToolbarItem(placement: .primaryAction) {
            Button {
                if searchVM.resultSelection.isSelecting {
                    searchVM.endSelecting()
                } else {
                    searchVM.beginSelecting()
                }
            } label: {
                Label(ResultSelectionCopy.selectToggle, systemImage: "checkmark.circle")
            }
            .labelStyle(.titleAndIcon)
            .foregroundStyle(searchVM.resultSelection.isSelecting ? Color.accentColor : Color.secondary)
            // Not while a search runs (#1683): the rows on screen are the last search's until the new
            // ones arrive, and a selection begun over them lasted into the other engine's list.
            .disabled(!searchVM.resultSelection.isSelecting
                      && (searchVM.displayedResults.isEmpty || activeReading != .list
                          || searchVM.searchError != nil || searchVM.isSearching))
            .help(searchVM.resultSelection.isSelecting
                  ? ResultSelectionCopy.selectToggleOffHelp
                  : ResultSelectionCopy.selectToggleOnHelp)
            .accessibilityLabel(ResultSelectionCopy.selectResults)
            .accessibilityValue(searchVM.resultSelection.isSelecting
                                ? String(localized: "search.checklist.state.on", defaultValue: "On")
                                : String(localized: "search.checklist.state.off", defaultValue: "Off"))
        }

        ToolbarItem(placement: .primaryAction) {
            Button {
                showFacetPanel.toggle()
            } label: {
                Label(String(localized: "search.facets.short", defaultValue: "Facets"),
                      systemImage: "chart.bar.doc.horizontal")
            }
            .labelStyle(.titleAndIcon)
            .foregroundStyle(showFacetPanel ? Color.accentColor : Color.secondary)
            .disabled(searchVM.results.isEmpty)
            .help(showFacetPanel
                  ? String(localized: "search.facets.off.help",
                           defaultValue: "Hide the result-set facets")
                  // .v3: the enumeration read as complete and was missing Subjects (#308).
                  : String(localized: "search.facets.on.help.v3",
                           defaultValue: "Break your results down by year, volume, person, document type, archival provenance, and subject"))
            .accessibilityLabel(String(localized: "search.facets.a11y",
                                       defaultValue: "Result-set facets"))
            .speaksWhetherOn(showFacetPanel)
        }
    }

    // MARK: - Filter Token Row (M-4 / design option 3a)

    /// The label strings the token projection needs, read from the view model that computes them.
    private var filterTokenLabels: SearchFilterTokens.Labels {
        SearchFilterTokens.Labels(
            date:   searchVM.dateRangeLabel,
            years:  searchVM.yearFilterLabel,
            volume: searchVM.volumeFilterLabel,
            person: searchVM.personFilterLabel,
            tags:   searchVM.tagFilterLabel
        )
    }

    /// The filters currently narrowing the search.
    private var filterTokens: [SearchFilterToken] {
        SearchFilterTokens.tokens(parameters: searchVM.parameters, labels: filterTokenLabels)
    }

    /// The sentence beside the tokens: the stated default, a named residual narrowing, or nothing.
    private var filterRowCaption: String? {
        SearchFilterTokens.caption(parameters: searchVM.parameters,
                                   hasTokens: !filterTokens.isEmpty,
                                   over: searchVM.coverageAtRest)
    }

    /// One row where only ACTIVE filters take space (M-4, design option 3a).
    ///
    /// ## What this replaces, and the claim that licenses it
    /// Two rows: five `FilterChip`s that spelled their field name and an italic "any" whether or
    /// not anything was set, and a permanently visible three-way Type control. Between them they
    /// spent a full row of a 640 pt window advertising defaults.
    ///
    /// The design's argument for removing the always-visible Type chips is that **the at-rest line
    /// states the whole default in words**, so nothing is hidden. That is only true if the sentence
    /// is true — see `SearchFilterTokens.atRestCaption(parameters:)`, which refuses to claim
    /// "everything indexed" while a working corpus, a project gate, a phrase, excluded terms or a
    /// prefix wildcard is in force. Those are real narrowings that no token represents.
    ///
    /// ## Why a wrapping layout rather than a scroll or a truncation
    /// Seven tokens do not fit 640 pt, and the design makes this "the only chrome row permitted to
    /// grow vertically" — a truncated filter is an in-force filter the reader cannot see, which is
    /// the #775 defect the Years chip exists to prevent. `FlowLayout` is the repo's existing
    /// wrapping layout, moved out of `WordCloudSettingsView` rather than written again.
    private var filterTokenRow: some View {
        FlowLayout(spacing: 7) {
            ForEach(filterTokens) { token in
                filterTokenView(token)
            }

            addFilterMenu

            // **Shown whenever it has something to say, not only when the row is empty.** Gating
            // this on `filterTokens.isEmpty` — the obvious reading of "at-rest caption" — hides the
            // residual sentence in exactly the case that needs it most: a Date token beside an
            // applied working corpus would show "Date · 1948" and say nothing about the document
            // set the query is actually confined to, which is the stronger narrowing of the two.
            if let caption = filterRowCaption {
                Text(caption)
                    .font(.subheadline)
                    .italic()
                    .foregroundStyle(.secondary)
                    .fixedSize()
            }

            Divider().frame(height: 16)

            advancedFiltersButton
        }
    }

    /// One active filter: field name, value, an edit affordance, and a remove button.
    ///
    /// The edit affordance is **per field**, because the editors are not uniform — see
    /// `SearchFilterField.editor`. Type and Front matter carry their own menu; Date, Volume, Person
    /// and Tags open the Advanced popover, which holds their only editor; Years opens the facet
    /// panel, which is the only thing in the app that produces a year set.
    ///
    /// **The ✕ takes the chip's whole trailing end** (#1761). It was its glyph alone, 8 by 8 points
    /// by accessibility, and a click 2 points off the glyph did nothing; and the chip's help, set on
    /// the whole chip, was the ✕'s too, so hovering it read "Edit this filter in Advanced filters".
    /// The chip's padding now belongs to its two parts — the leading and vertical padding to the
    /// editor, which carries the editor's help, and the gap, the trailing padding and the full height
    /// to the ✕ — so the chip is drawn as it was and the ✕ keeps "Remove this filter".
    @ViewBuilder
    private func filterTokenView(_ token: SearchFilterToken) -> some View {
        HStack(spacing: 0) {
            filterTokenEditor(token)
                .padding(.leading, 9)
                .padding(.vertical, 3)
                .help(editorHelpText(for: token.field))

            Button { clearFilter(token.field) } label: {
                Image(systemName: "xmark")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Color.accentColor)
                    .padding(.leading, 4)
                    .padding(.trailing, 9)
                    .frame(maxHeight: .infinity)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(String(localized: "search.token.clear.help",
                         defaultValue: "Remove this filter"))
            .accessibilityLabel(String(
                format: String(localized: "search.token.clear.a11y %@",
                               defaultValue: "Clear %@ filter"),
                token.field.displayName))
        }
        .background(Color.accentColor.opacity(0.10))
        .clipShape(Capsule())
        .overlay(Capsule().strokeBorder(Color.accentColor.opacity(0.3), lineWidth: 0.5))
        // One element for VoiceOver, so the field and its value are announced together rather
        // than as two unrelated fragments; the remove button stays separately focusable.
        .accessibilityElement(children: .contain)
        .accessibilityLabel(String(
            format: String(localized: "search.token.a11y %@ %@",
                           defaultValue: "%@ filter, %@"),
            token.field.displayName, token.value))
    }

    /// The control that edits one filter: the field's own menu, or a button that opens its editor.
    @ViewBuilder
    private func filterTokenEditor(_ token: SearchFilterToken) -> some View {
        if token.field.editor == .inlineMenu {
            Menu {
                inlineEditorMenuItems(for: token.field)
            } label: {
                filterTokenBody(token)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
        } else {
            Button { openEditor(for: token.field) } label: {
                filterTokenBody(token)
            }
            .buttonStyle(.plain)
            .disabled(!canOpenEditor(for: token.field))
        }
    }

    /// The token's text: field name in secondary, value in accent, chevron when it can be edited.
    ///
    /// The name and the value are one text, because a borderless menu on the Mac draws the first text of its label and no
    /// other. As two, the Type and Front matter filters, which edit in such a menu, showed no value: "Type" alone, with
    /// *Documents only* chosen. VoiceOver was still told it, by the token's own label.
    private func filterTokenBody(_ token: SearchFilterToken) -> some View {
        HStack(spacing: 4) {
            Text("\(Text(token.field.displayName).foregroundStyle(.secondary)) \(Text(token.value).fontWeight(.medium).foregroundStyle(Color.accentColor))")
                .font(.subheadline)
            if canOpenEditor(for: token.field) {
                Image(systemName: "chevron.down")
                    .font(.caption2)
                    .foregroundStyle(Color.accentColor.opacity(0.7))
            }
        }
        .fixedSize()
    }

    /// The "+ Filter" pull-down: every field that has no token yet.
    ///
    /// A field whose value is chosen from a short list is offered with its values inline (Type as a
    /// submenu, Front matter as the single non-default choice), so adding it is one gesture rather
    /// than "add, then find its editor". The rest open their editor, which is the design's
    /// "the token appears and immediately opens its editor".
    @ViewBuilder
    private var addFilterMenu: some View {
        let addable = SearchFilterTokens.addableFields(parameters: searchVM.parameters,
                                                       labels: filterTokenLabels,
                                                       over: searchVM.coverageAtRest)
        Menu {
            ForEach(addable) { field in
                switch field.editor {
                case .inlineMenu:
                    if field == .type {
                        Menu(field.displayName) { inlineEditorMenuItems(for: field) }
                    } else {
                        Button(field.displayName) { searchVM.setIncludeFrontMatter(false) }
                    }
                case .advancedPopover, .facetPanel:
                    Button(field.displayName) { openEditor(for: field) }
                        .disabled(!canOpenEditor(for: field))
                case .elsewhere:
                    // Unreachable: `addableFields` filters these out, because a field with no
                    // editor cannot be added from this menu. Handled explicitly rather than by a
                    // `default:` so that a future editor-less field is a compile error here and
                    // gets classified deliberately.
                    EmptyView()
                }
            }
        } label: {
            // One text, plus sign included, in a plain button: the Mac draws such a label whole, and the whole capsule takes the click.
            // A borderless menu draws a picture and a title alone, with no outline (#2405). Two parts would be two buttons to VoiceOver.
            let plus = Image(systemName: "plus")
            Text("\(plus) \(String(localized: "search.token.add", defaultValue: "Filter"))")
                .font(.subheadline)
                .padding(.horizontal, 9)
                .padding(.vertical, 3)
                .overlay(Capsule().strokeBorder(Color.secondary.opacity(0.35), lineWidth: 0.5))
                .contentShape(Capsule())
                .fixedSize()
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .disabled(addable.isEmpty)
        .help(SearchFilterTokens.addHelp(over: searchVM.coverageAtRest))
        .accessibilityLabel(String(localized: "search.token.add.a11y", defaultValue: "Add a filter"))
    }

    /// The value choices for a field edited inline.
    @ViewBuilder
    private func inlineEditorMenuItems(for field: SearchFilterField) -> some View {
        switch field {
        case .type:
            // The trio stays exclusive, under the names Filters has for it on iPhone and iPad.
            ForEach([DocumentTypeFilter.all, .documentsOnly, .editorialNotesOnly], id: \.self) { choice in
                Button {
                    searchVM.setDocumentTypeFilter(choice)
                } label: {
                    if searchVM.parameters.documentTypeFilter == choice {
                        Label(choice.searchName, systemImage: "checkmark")
                    } else {
                        Text(choice.searchName)
                    }
                }
            }
        case .frontMatter:
            Button {
                searchVM.setIncludeFrontMatter(true)
            } label: {
                if searchVM.parameters.includeFrontMatter {
                    Label(String(localized: "search.token.frontMatter.included",
                                 defaultValue: "Included"), systemImage: "checkmark")
                } else {
                    Text(String(localized: "search.token.frontMatter.included",
                                defaultValue: "Included"))
                }
            }
            Button {
                searchVM.setIncludeFrontMatter(false)
            } label: {
                if searchVM.parameters.includeFrontMatter {
                    Text(String(localized: "search.token.frontMatter.excludedMenu",
                                defaultValue: "Excluded"))
                } else {
                    Label(String(localized: "search.token.frontMatter.excludedMenu",
                                 defaultValue: "Excluded"), systemImage: "checkmark")
                }
            }
        default:
            EmptyView()
        }
    }

    /// Whether this field's editor can be opened right now.
    ///
    /// The facet panel needs results to describe, and its own toggle is disabled without them —
    /// so a Years token must be too, rather than opening an empty panel.
    private func canOpenEditor(for field: SearchFilterField) -> Bool {
        switch field.editor {
        case .inlineMenu:      return true
        case .advancedPopover: return true
        case .facetPanel:      return !searchVM.results.isEmpty
        // No editor to open. The token still clears — which is the part that matters — and the
        // help text below says where the value came from instead of promising a door.
        case .elsewhere:       return false
        }
    }

    /// Opens the surface that edits this field.
    private func openEditor(for field: SearchFilterField) {
        switch field.editor {
        case .inlineMenu:
            break   // handled by the token's own Menu
        case .advancedPopover:
            openAdvancedFilters()
        case .elsewhere:
            break   // nothing to open; `canOpenEditor` already returns false
        case .facetPanel:
            guard !searchVM.results.isEmpty else { return }
            // **Seed the panel with the filter being edited, or editing it destroys it.**
            // `FacetPanelController.seedSelection` was written for exactly this — its doc comment
            // says it exists "so opening the panel shows what is filtering rather than an empty
            // slate the Apply button would then undo" — and it had **zero callers** repo-wide
            // until this line. Without it, a Years token's chevron opens a panel with no years
            // checked, and the reader's first Apply clears the filter they came to change.
            //
            // Seeding is per-field: `.subjects` is not a staged section (single-tap, no Apply),
            // so it has nothing to seed, and seeding YEARS while the reader opened a SUBJECT token
            // would stage a year selection they never made.
            if field == .years {
                facetController.seedSelection(searchVM.parameters.yearKeys, in: .years)
            }
            showFacetPanel = true
        }
    }

    /// The hover text naming where a token's value is edited.
    private func editorHelpText(for field: SearchFilterField) -> String {
        switch field.editor {
        case .inlineMenu where searchVM.parameters.documentTypeFilter == .documentsOnly && field == .type:
            // Said on the token, since a menu's item shows no help: macOS 27.3 gives it neither to the pointer nor to
            // VoiceOver, and the three this menu's items had were never seen (row L170, 2026-12-22).
            return String(localized: "search.token.editor.documentsOnly.help",
                          defaultValue: "Change this filter’s value. Documents only leaves out editorial notes and the front matter that a volume’s editors wrote, such as its preface.")
        case .inlineMenu:
            return String(localized: "search.token.editor.menu.help",
                          defaultValue: "Change this filter’s value")
        case .advancedPopover:
            return String(localized: "search.token.editor.advanced.help",
                          defaultValue: "Edit this filter in Advanced filters")
        case .elsewhere:
            return String(localized: "search.token.editor.elsewhere.help",
                          defaultValue: "Chosen in Subjects. Remove it here, or pick another there.")
        case .facetPanel:
            // Named per field: two fields route here now, and "Years are chosen in the facet
            // panel" is simply false hovering over a Subject area token.
            return field == .subject
                ? String(localized: "search.token.editor.facets.subject.help",
                         defaultValue: "Subject areas are chosen in the facet panel")
                : String(localized: "search.token.editor.facets.help",
                         defaultValue: "Years are chosen in the facet panel")
        }
    }

    /// Resets one field to its default, which is what makes its token disappear.
    private func clearFilter(_ field: SearchFilterField) {
        switch field {
        case .date:        searchVM.clearDateFilter()
        case .years:       searchVM.clearYearFilter()
        case .volume:      searchVM.clearVolumeFilter()
        case .person:      searchVM.clearPersonFilter()
        case .tags:        searchVM.clearTagFilter()
        case .type:        searchVM.setDocumentTypeFilter(.all)
        case .frontMatter: searchVM.setIncludeFrontMatter(true)
        case .subject:     searchVM.clearSubjectFilter()
        case .topic:       searchVM.clearTopicFilter()
        }
    }

    /// Prepares and presents the Advanced filters popover.
    ///
    /// Extracted so the button and every token that routes here share one preamble — a second call
    /// site that forgot `syncToFilterVM` would open the popover against stale state, and a second
    /// that forgot `refreshProjectScope` would drop the project gate.
    private func openAdvancedFilters() {
        searchVM.syncToFilterVM(
            searchService: appState.searchService,
            volumeEntries: appState.manifestStore.catalogueEntries,
            indexedVolumeIds: appState.indexedVolumeIds,
            userTags: ListOrderPreferences.apply(
                allUserTags, order: ListOrderPreferences.order(for: .tags, in: preferences), id: \.id)
        )
        // Open the popover IMMEDIATELY, then load the project-scope engaged set off the main
        // thread (#377 Phase 2a fix). Doing the fetch synchronously here froze the UI on a large
        // library and made the popover appear not to display at all.
        showAdvancedFilters = true
        refreshProjectScope(resetSelection: false)
    }

    /// The Advanced… button, unchanged by M-4 apart from carrying a count (D11).
    private var advancedFiltersButton: some View {
        Button {
            openAdvancedFilters()
        } label: {
            HStack(spacing: 3) {
                if searchVM.activeFilterSummary != nil {
                    Image(systemName: "line.3.horizontal.decrease.circle.fill")
                        .font(.caption2)
                        .foregroundStyle(Color.accentColor)
                } else {
                    Image(systemName: "line.3.horizontal.decrease.circle")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Text("Advanced…")
                    .font(.subheadline)
                    .foregroundStyle(searchVM.activeFilterSummary != nil
                        ? Color.accentColor : Color.secondary)
            }
            .fixedSize()
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open advanced search filters")
        // Names what the panel always has, and what it has once the reader has made some. The document type left it for the
        // token row, and Search Scope is there for a keyword search alone, so neither is named (#2385).
        .help(String(
            localized: "search.filter.advanced.help.v2",
            defaultValue: "Filter by date, subject, volume, or person, or by the tags and working corpora you’ve made. Changes apply immediately."
        ))
        // Live filter popover (UI audit C4): anchored to the button so the
        // result list stays visible while filtering — the modal sheet this
        // replaces hid the very results being narrowed. Edits apply
        // immediately via the `advancedFilterSignature` observation below;
        // there is no dismiss-time batch.
        .popover(isPresented: $showAdvancedFilters, arrowEdge: .bottom) {
            // `filterVM` is created by `syncToFilterVM` only once `appState.searchService`
            // exists. When it does not, this used to render nothing at all — a zero-size
            // popover, which reads as a control that simply does not work. The guard above
            // should make that unreachable now; this stays because "unreachable" is a claim
            // about today's scene graph, and the failure it replaces was silent.
            if searchVM.filterVM == nil {
                VStack(spacing: 6) {
                    ProgressView()
                    Text(String(localized: "search.filters.preparing",
                                defaultValue: "Filters aren’t ready yet — the index is still loading."))
                        .font(.callout)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                }
                .padding(24)
                .frame(width: 320)
            }
            if let filterVM = searchVM.filterVM {
                // `filterVM` is the sheet's own view model and `syncToFilterVM` copies
                // `phrase` but not `keywords`, so counting against its own parameters
                // would describe a different result set than the one behind the sheet.
                // Nor does it hold the window's engine, which is passed for the same reason (the owner's answer 789).
                SearchFilterView(vm: filterVM,
                                 searchMode: searchVM.searchMode,
                                 tagCountScope: searchVM.userTagCountScope,
                                 tagCountVersion: searchVM.executedSearchVersion)
                    .frame(width: 480, height: 560)
                    .onChange(of: filterVM.advancedFilterSignature) { _, _ in
                        searchVM.applyAdvancedFilters()
                    }
            }
        }
    }

    /// The blank area a fresh Search window shows while its first query runs.
    ///
    /// Only reachable with an empty result set, so it never displaces results. The sort
    /// bar's own "Searching…" indicator stays as it is — this fills the space below it.
    private var firstSearchPendingView: some View {
        ProgressView()
            .controlSize(.large)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .pendingCloudBackdrop(
                scope: CloudSurfaceArbiter.searchScope(
                    volumeIds: searchVM.parameters.volumeIds,
                    manifest: appState.manifestStore),
                isPending: true
            )
    }

    // MARK: - Sort Bar

    /// Whether a search has run and returned nothing.
    ///
    /// Asks whether a search ran (`MacSearchViewModel.hasSearched`), as iPhone and iPad ask theirs (#2227). Until L129
    /// it asked for submitted words, which a search of filters alone has none of: a person's **Find all mentions**
    /// limited to a volume they are not in found nothing on a blank window, where the owner's sentence for a search of
    /// filters alone (decision 753) belongs.
    private var hasZeroResults: Bool {
        !searchVM.isSearching
            && searchVM.results.isEmpty
            && searchVM.hasSearched
            && searchVM.searchError == nil
    }

    /// Why a finished search found nothing because of the library, or `nil` when the search's own words and filters
    /// are what found nothing (HCD-4), once the launch has read the indexed set. The iOS twin is
    /// `SearchView.emptyLibraryReason`.
    private var emptyLibraryReason: EmptyLibraryNotice.Reason? {
        guard hasZeroResults, searchVM.pinnedBase == nil, searchVM.swapUnderWay == nil,
              searchVM.beyondLibraryHits.isEmpty, !searchVM.semanticNeedsModel, appState.hasReadIndexedVolumeIds
        else { return nil }
        return EmptyLibraryNotice.reason(
            indexedVolumeCount: appState.indexedVolumeIds.count,
            isPreparing: !appState.downloadQueue.isEmpty || appState.indexingBatch != nil)
    }

    /// Opens Settings on Volumes & Storage, where a Mac downloads volumes: an empty library's Download Volumes…
    /// (HCD-4). The pane is set before the window opens, as Manage Projects… sets its own.
    private func openVolumesAndStorage() {
        appState.pendingSettingsPaneRaw = SettingsPane.volumesStorage.rawValue
        openSettings()
    }

    /// The Query Inspector strip: what the query became, between the control rows and the
    /// sort bar (Q-2).
    ///
    /// Hidden entirely until there is something to say. The expression row itself never
    /// collapses once present — decision Q-2-2 — only the detail rows do, and that state
    /// is remembered per window.
    @ViewBuilder
    private var queryInspectorStrip: some View {
        if let inspection = inspectorController.inspection,
           inspection.showsStrip {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 8) {
                    QueryInspectorStrip(
                        inspection: inspection,
                        isExpanded: inspectorExpanded,
                        isCountingScoped: inspectorController.isCountingScoped,
                        onRequestScopedCounts: {
                            Task {
                                await inspectorController.loadScopedCounts(
                                    parameters: searchVM.submittedSearchParameters,
                                    service: appState.searchService)
                            }
                        })
                    Button {
                        inspectorExpanded.toggle()
                    } label: {
                        Image(systemName: inspectorExpanded ? "chevron.up" : "chevron.down")
                            .font(.caption2)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .help(inspectorExpanded
                          ? String(localized: "search.inspector.collapse", defaultValue: "Hide term detail")
                          : String(localized: "search.inspector.expand", defaultValue: "Show term detail"))
                    .accessibilityLabel(inspectorExpanded
                          ? String(localized: "search.inspector.collapse", defaultValue: "Hide term detail")
                          : String(localized: "search.inspector.expand", defaultValue: "Show term detail"))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
            }
            .background(.quaternary.opacity(0.35))
            Divider()
        }
    }

    private var sortBar: some View {
        HStack {
            if searchVM.isSearching {
                ProgressView().controlSize(.small)
                Text("Searching…").font(.subheadline).foregroundStyle(.secondary)
            } else if searchVM.hasSearched || searchVM.pinnedBase != nil {
                // Any search that ran is counted, whatever the field holds now (#2227): until L129 the count needed text
                // in the field, so a search with no words, such as a person's Find all mentions, showed none, and
                // emptying the field took it from rows still on screen. A held list's rows are counted with the field
                // empty, as it is when the list is held (#1577 lane 5).
                if searchVM.lookedForResults { resultCountLabel }
            }

            Spacer()

            // **Six controls left this bar for the titlebar in M-4 / option 1b**: the three
            // readings (now one `Picker`), Save Corpus, Checklist and Facets. What remains is
            // exactly what READS the list — how many results there are, how many fit a page, and
            // in what order. The review's density finding dissolves rather than being managed.
            //
            // "Visualize in Corpus Analytics" is NOT missing from this list: it is nested inside
            // `resultCountLabel` below, beside the count it acts on, and adding a second one here
            // would give the window two buttons firing `openSearchInAnalytics()`.
            pageSizePicker

            Divider().frame(height: 14)

            HStack(spacing: 4) {
                Text("Sort").font(.subheadline).foregroundStyle(.tertiary)

                ForEach(SearchSortOrder.allCases, id: \.self) { order in
                    Button {
                        searchVM.sortOrder = order
                    } label: {
                        Text(order.label)
                            .font(.subheadline)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(
                                searchVM.sortOrder == order
                                    ? Color.accentColor.opacity(0.12)
                                    : Color.clear
                            )
                            .foregroundStyle(
                                searchVM.sortOrder == order ? Color.accentColor : Color.secondary
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 5))
                            .overlay(
                                RoundedRectangle(cornerRadius: 5)
                                    .strokeBorder(
                                        searchVM.sortOrder == order
                                            ? Color.accentColor.opacity(0.3)
                                            : Color.secondary.opacity(0.15),
                                        lineWidth: 0.5
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                    .help(sortOrderHelpText(for: order))
                }
            }
        }
    }

    @ViewBuilder
    private var resultCountLabel: some View {
        // `loaded` = how many results are currently shown — the checklist-filtered count
        // (#189-D) when checklist mode is on, else the materialised set (capped at
        // `MacSearchViewModel.listLimit`). The paging math below pages over the same
        // `displayedResults`, so the start–end range and page count stay in sync.
        // `total`  = the true uncapped match count returned by FTS5 COUNT(*) (unaffected by
        // the client-side reviewed filter, as the advisory's tooltip is, which gives what was fetched).
        let loaded   = searchVM.displayedResults.count
        // `nil` when the concurrent COUNT(*) did not come back. Previously this fell back
        // to the fetched count, which made a truncated set look complete — see
        // `MacSearchViewModel.totalMatchCount`. Never below what was fetched, which the tooltip gives beside it.
        let total: Int? = searchVM.totalMatchCount.map { max($0, searchVM.results.count) }
        let start    = searchVM.currentPage * searchVM.pageSize + 1
        let end      = min(start + searchVM.pageSize - 1, loaded)
        // Over a layer the held list's row says where the list was cut (#1577 lane 5).
        let layered  = resultSetScope.route.isLayer
        let truncated = searchVM.isResultSetTruncated && !layered

        HStack(spacing: 6) {
            // The count line's sentences are FRUSCoreKit's `MacResultCountCopy` (row Copy-6m): a layer's header, the
            // corpus's capture, the closest matches, and the "loaded · total" grammar with its page ranges.
            Text(MacResultCountCopy.countLine(scope: resultSetScope, loaded: loaded, total: total, firstShown: start,
                                              lastShown: end, pageSize: searchVM.pageSize))
                .font(.subheadline.weight(.medium))

            // "narrowed from N" (R-1). Shown only while the facet panel is open, because that
            // is when the pre-narrowing figure is on screen to be narrowed *from* — outside
            // that context it is a number with no referent.
            if showFacetPanel, let pre = facetController.narrowedFrom,
               let total, pre > total {
                Text(MacResultCountCopy.narrowedFrom(pre))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if truncated {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.caption2)
                    .foregroundStyle(FRUSTheme.warningText)
                    // What the app loaded, not `loaded`: Checklist Mode takes rows off the screen, and the search loaded
                    // no fewer (row L169).
                    .help(MacResultCountCopy.capTooltip(loaded: searchVM.results.count, total: total))
            }

            // Search → Analytics handoff (Direction B): available for any keyword
            // search, not only over-cap ones, so the user can always chart the term's
            // distribution over time. Keywords mode only, as on iPhone and iPad (#1596): the chart
            // reads its term with the keyword parser, so above a Meaning list it would count the
            // documents holding every word of the question, which is not the list beside it.
            if searchVM.searchMode == .keywords,
               loaded > 0, searchVM.offersAChart {
                Spacer(minLength: 8)
                Button {
                    openSearchInAnalytics()
                } label: {
                    Label("Visualize in Corpus Analytics", systemImage: "chart.bar.xaxis")
                        .font(.caption2.weight(.medium))
                }
                .buttonStyle(.borderless)
                .help(String(localized: "search.analytics.help",
                             defaultValue: "Open Corpus Analytics charting how often these keywords appear over time"))
            }
        }
    }

    /// Which set this window is showing. Unlike iOS, macOS holds a real whole-query count, so the
    /// sentences that can name a total will name one here and not there.
    /// The concordance branch, lifted out of the reading chain.
    ///
    /// Not cosmetic: the chain is a `ViewBuilder` `if/else if` over five branches, and adding one
    /// member to ``ResultSetScope`` pushed the whole expression past the type-checker's budget
    /// ("unable to type-check this expression in reasonable time"). Extracting the largest branch
    /// gives the solver a boundary.
    @ViewBuilder
    private var concordancePanel: some View {
        ConcordanceView(scope: resultSetScope, page: concordance, searchHasWords: searchVM.submittedSearchParameters.hasTextTerms, sort: $concordanceSort) { line in
            // Same destination a results-list row reaches, so a concordance line and a row
            // behave identically.
            if let result = searchVM.pagedResults.first(where: {
                $0.volumeId == line.volumeId && $0.documentId == line.documentId
            }) {
                selectedResultId = result.id
                navigateToResult(result)
            }
        }
        // Matches SearchView's overlay. macOS had none, so a rebuild simply looked frozen.
        .overlay { if isLoadingConcordance { ProgressView() } }
    }

    /// The set of documents that searches run inside, named on the window it governs: a working corpus applied in Filters, or
    /// a set that a chart or a word cloud handed over (row L194).
    ///
    /// The macOS half of iOS's `appliedSetBanner`, which #606 added on one platform only. Until
    /// now the Mac named the corpus nowhere: `activeFilterSummary` contributes the bare token
    /// "corpus" among other filter names, so the only positive signal that a document-grain scope
    /// was in force was the result count changing when it was removed.
    ///
    /// Placed with `WorkingOnBanner` rather than in the filter row, because it is a statement
    /// about what the window is showing rather than a control — the same reasoning that put it
    /// above the results on iOS.
    ///
    /// Under it, as on iPhone and iPad, what a search saved with *Only new to this project* leaves out (row L195).
    @ViewBuilder
    private var appliedSetBanner: some View {
        if let set = searchVM.appliedSet {
            // The document gate alone: re-applying the filter view model undid a facet's
            // narrowing, which it never sees (#1646).
            documentGateBanner(DocumentSetCopy.banner(set), systemImage: "tray.full.fill", leave: DocumentSetCopy.leave(set),
                               help: DocumentSetCopy.leaveHelp(set)) { searchVM.leaveAppliedSet() }
        }
        if let leftOut = searchVM.leftOut {
            documentGateBanner(DocumentSetCopy.onlyNew(leftOut), systemImage: "folder.fill.badge.minus",
                               leave: DocumentSetCopy.includeLeftOut, help: DocumentSetCopy.includeLeftOutHelp) { searchVM.includeLeftOut() }
        }
    }

    /// One line of ``appliedSetBanner``, with its ✕.
    ///
    /// - Parameters:
    ///   - text: What gates the search's documents.
    ///   - systemImage: The line's symbol.
    ///   - leave: What VoiceOver calls the ✕.
    ///   - help: The ✕'s help.
    ///   - action: Takes the gate off and runs the search again.
    private func documentGateBanner(_ text: String, systemImage: String, leave: String, help: String,
                                    action: @escaping () -> Void) -> some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text(text)
                .font(.subheadline.weight(.medium))
                .lineLimit(1)
                .truncationMode(.tail)
            Spacer(minLength: 8)
            Button(action: action) {
                Image(systemName: "xmark.circle.fill")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help(help)
            .accessibilityLabel(leave)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 5)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial)
        .overlay(alignment: .bottom) { Divider() }
    }

    // MARK: - Search within these results (#1577 lane 5)

    /// The held list, named where the working corpus is: "Within 100 closest matches to “…”", with its ✕. It sits
    /// under the corpus banner, the wider scope it runs inside, and is drawn as that banner is.
    ///
    /// One element for VoiceOver, "Searching within 100 closest matches to …", with its close button a child of its
    /// own, "Stop searching within these results", as on iPhone and iPad. The sentences are `PinnedResultBase`'s, so a
    /// test reads them with no window; the second line counts what the list held that a layer leaves out.
    ///
    /// Once a search has run inside the list, **Swap** stands before the ✕ (#1577 lane 7): the two searches change
    /// places (`MacSearchViewModel.swapLayer()`), a titled button as the row's on iPhone and iPad is, its help naming
    /// both searches. While a swap runs its first search the row goes on naming the list it let go of, both buttons off.
    @ViewBuilder
    private var heldListRow: some View {
        if let base = searchVM.pinnedBase ?? searchVM.swapUnderWay?.heldList {
            HStack(spacing: 6) {
                Image(systemName: base.kind == .meaning ? SemanticGlyph.feature : "magnifyingglass")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text(base.rowDescription)
                        .font(.subheadline.weight(.medium))
                        .lineLimit(2)
                        .truncationMode(.tail)
                    if let leftOut = base.leftOutDescription {
                        Text(leftOut)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel([base.accessibilityLabel, base.leftOutDescription]
                    .compactMap { $0 }.joined(separator: ". "))
                .help([base.rowDescription, base.leftOutDescription].compactMap { $0 }.joined(separator: " "))
                .accessibilityIdentifier("search.layer.base")
                Spacer(minLength: 8)
                if let swap = searchVM.swapUnderWay ?? searchVM.layerSwap {
                    Button {
                        swapLayer()
                    } label: {
                        Label(SearchLayerCopy.swapTitle, systemImage: SearchLayerCopy.swapGlyph)
                            .labelStyle(.titleAndIcon)
                    }
                    .controlSize(.small)
                    .disabled(searchVM.swapUnderWay != nil || searchVM.isSearching)
                    .help(SearchLayerCopy.swapHelp(swap))
                    .accessibilityLabel(SearchLayerCopy.swapLabel)
                    .accessibilityHint(SearchLayerCopy.swapHelp(swap))
                    .accessibilityIdentifier("search.layer.swap")
                }
                Button {
                    leaveBase()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .disabled(searchVM.swapUnderWay != nil)
                .help(String(localized: "search.layer.leave.help",
                             defaultValue: "Show the list you were searching within again, as it was"))
                .accessibilityLabel(String(localized: "search.layer.leave.a11y",
                                           defaultValue: "Stop searching within these results"))
                .accessibilityIdentifier("search.layer.leave")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.thinMaterial)
            .overlay(alignment: .bottom) { Divider() }
            .accessibilityElement(children: .contain)
        }
    }

    /// The plain label in the Keywords | Meaning control's place while a list is held: the engine the field runs inside
    /// the list. VoiceOver reads it as the control it stands for, "Search by", with the engine as its value.
    ///
    /// - Parameter engine: The engine the field runs.
    /// - Returns: The label.
    private func heldEngineLabel(_ engine: SearchMode) -> some View {
        Text(engine.label)
            .font(.subheadline.weight(.medium))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Color.secondary.opacity(0.12), in: Capsule())
            .fixedSize()
            .help(SearchLayerCopy.heldEngineHelp(engine))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(String(localized: "search.mode.title", defaultValue: "Search by"))
            .accessibilityValue(engine.label)
            .accessibilityIdentifier("search.layer.engine")
    }

    /// What a layer that found nothing shows: the header's own sentence, which says what it looked in, and the ways on.
    /// The view is the iPhone's and iPad's (`SearchLayerEmptyState`).
    ///
    /// - Parameter base: The held list.
    /// - Returns: The empty state.
    private func layerEmptyState(_ base: PinnedResultBase) -> some View {
        let wordsInMatches = base.direction == .wordsInMatches
        return SearchLayerEmptyState(
            statement: wordsInMatches
                ? resultSetScope.headerDescription
                : SearchLayerEmptyState.rankedStatement(route: resultSetScope.route,
                                                        disclosure: searchVM.semanticDisclosure),
            searchLibraryTitle: wordsInMatches ? SearchLayerEmptyState.searchLibraryTitle : nil,
            backTitle: base.backTitle,
            searchLibrary: { searchVM.leaveBaseKeepingTheWords() },
            back: { leaveBase() })
    }

    /// Holds the list on screen, hands the field the keyboard and says so to VoiceOver. A reading open over the list
    /// goes back to the list: the field's engine changes, as a switch of the picker changes it.
    private func holdBase() {
        guard let base = searchVM.holdBase(meaningAvailable: appState.semanticQuerySearcher != nil) else { return }
        readingSelection.wrappedValue = .list
        queryFieldFocused = true
        AccessibilityNotification.Announcement(base.accessibilityLabel).post()
    }

    /// Leaves the held list, and VoiceOver hears it. Its rows come back with no search, unless a filter changed since,
    /// and the facets start over for them, which no search's completion does then.
    private func leaveBase() {
        if searchVM.leaveBase() {
            facetController.invalidate(signature: searchVM.searchTrigger)
        }
        readingSelection.wrappedValue = .list
        AccessibilityNotification.Announcement(SearchLayerCopy.leftAnnouncement).post()
    }

    /// Swaps the held list and the search inside it (#1577 lane 7): the row's Swap. The view model starts it, and this
    /// window's search task runs and records its two searches (`MacSearchViewModel.continueSwap(meaningAvailable:)`).
    /// VoiceOver hears what the swap will do as it starts, and the new layer's header as it finishes. A reading open
    /// over the list goes back to the list: the field's engine changes, as holding a list changes it.
    private func swapLayer() {
        guard let swap = searchVM.layerSwap, searchVM.swapLayer() else { return }
        readingSelection.wrappedValue = .list
        AccessibilityNotification.Announcement(SearchLayerCopy.swapHelp(swap)).post()
    }

    /// Says to VoiceOver what a finished search found (the review's A11Y-2): the header's words, or the empty-library
    /// notice's headline (`SearchFinishAnnouncement`). A failed search says its error instead, from the error's own
    /// observer. Until A11Y-2 only a layer's finish was announced, behind `executedRoute.isLayer`.
    ///
    /// Nothing is said while another search is under way: it replaced this one, and says what it found when it
    /// finishes. The window runs a search on each filter edit, so each edit's count is said, as the list shows it.
    private func announceFinishedSearch() {
        guard !searchVM.isSearching, searchVM.searchError == nil else { return }
        AccessibilityNotification.Announcement(
            SearchFinishAnnouncement.text(header: resultSetScope.headerDescription,
                                          rowsFound: searchVM.results.count,
                                          beyondLibrary: searchVM.beyondLibraryHits.count,
                                          needsModel: searchVM.semanticNeedsModel,
                                          emptyLibrary: emptyLibraryReason)).post()
    }

    /// Which set this window is showing: `MacSearchViewModel.resultSetScope`, which composes it from
    /// what the run recorded with the rows (#1584, #1595). It was composed here from the keyword
    /// ceiling as a constant and from the picker.
    private var resultSetScope: ResultSetScope { searchVM.resultSetScope }

    /// Advisory banner shown directly below the results header when the underlying
    /// match count exceeds what was loaded (capped at `MacSearchViewModel.listLimit`).
    ///
    /// Encourages the user to constrain with date filters rather than scrolling
    /// through a partial set unknowingly.
    ///
    /// Not over a layer (#1577 lane 5): the held list's row says where the list was cut, and the advice
    /// to narrow with more specific terms is not advice a reader can take with a question in the field
    /// (`ResultSetScope.overCapGuidance`, which iPhone and iPad withhold there too).
    @ViewBuilder
    private var overCapAdvisory: some View {
        if searchVM.isResultSetTruncated, !resultSetScope.route.isLayer {
            overCapBanner(loaded: searchVM.results.count, total: searchVM.totalMatchCount)
        } else if let coming = searchVM.scopeWhenWhole, coming.didHitFetchLimit {
            // Row L178: over the first page of a list that will be cut, its place is kept and nothing is said, since it isn't
            // so yet. The rows would otherwise move down as the rest arrives, under a pointer on its way to one of them.
            overCapBanner(loaded: coming.loaded, total: coming.totalMatchCount).hidden()
        }
    }

    /// The advisory's banner: how much of the match the list holds, and what to do about it.
    private func overCapBanner(loaded: Int, total: Int?) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.subheadline)
                .foregroundStyle(FRUSTheme.warningText)
            VStack(alignment: .leading, spacing: 1) {
                // The warning must survive an unavailable count — that combination is
                // exactly the case that used to render as "complete".
                // Row L139: through CountCopy, so one match reads "match" and a count past 999 is grouped.
                Text(total.map {
                    CountCopy.phrase($0,
                                     one: String(localized: "search.overCap.loaded.one",
                                                 defaultValue: "Showing %2$@ of %1$@ match"),
                                     many: String(localized: "search.overCap.loaded.many",
                                                  defaultValue: "Showing %2$@ of %1$@ matches"),
                                     then: [loaded.formatted()])
                } ?? CountCopy.phrase(loaded,
                                      one: String(localized: "search.overCap.firstLoaded.one",
                                                  defaultValue: "Showing the first %@ match — the total is unavailable"),
                                      many: String(localized: "search.overCap.firstLoaded.many",
                                                   defaultValue: "Showing the first %@ matches — the total is unavailable")))
                    .font(.subheadline.weight(.medium))
                Text("Narrow your search with a date range, volume filter, or more specific terms to load every match.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            // The "Visualize in Corpus Analytics" handoff now lives in the result-count
            // header (available for every keyword search, not only over-cap ones).
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.orange.opacity(0.08))
        .overlay(alignment: .top) { Divider() }
        .overlay(alignment: .bottom) { Divider() }
    }

    /// The checklist's strip, shown whenever Checklist Mode is on (#189-D, #1576 lane 1): how many
    /// results are hidden as reviewed, Mark Page Reviewed, and Undo after a bulk mark.
    ///
    /// Until #1576 this was one line, drawn only once a result was hidden. ``ChecklistStrip`` is
    /// the iPhone and iPad view's strip too, so the two cannot differ on what a page mark hides.
    @ViewBuilder
    private var checklistHiddenBanner: some View {
        if searchVM.checklistMode {
            ChecklistStrip(
                hiddenCount: searchVM.results.count - searchVM.displayedResults.count,
                // The timeline and the collocates cover the whole retained set, so there is no
                // page under them to mark, and none to bring back: a collocation is not rebuilt
                // when a mark changes, so an undo under it would leave a ranking of another set.
                // Nor is there while another search's rows are coming (#1683): the page on screen is
                // the last search's, and its marks would be kept under the new one.
                pageRowCount: activeReading.isPaged && searchVM.canMarkReviewed ? searchVM.pagedResults.count : 0,
                canUndo: activeReading.isPaged && searchVM.canUndoBulkMark,
                // #1592: with Log Research Sessions off nothing records that a result was opened,
                // so opening one cannot hide it. Shown whether or not anything is hidden yet: the
                // reader who needs it is the one whose list did not shrink.
                loggingNotice: ChecklistLoggingNotice.text(checklistMode: searchVM.checklistMode,
                                                           loggingEnabled: loggingEnabled),
                markPage: { searchVM.markReviewed(searchVM.pagedResults) },
                undo: { searchVM.undoLastBulkMark() })
        }
    }

    /// Shown in place of the results list/timeline when checklist mode has hidden every result
    /// (#189-D).
    private var allReviewedEmptyState: some View {
        ContentUnavailableView {
            Label(String(localized: "search.checklist.allReviewed.title",
                         defaultValue: "All Results Reviewed"),
                  systemImage: "checkmark.circle")
        } description: {
            Text(String(localized: "search.checklist.allReviewed.detail",
                        defaultValue: "You’ve reviewed every result. Turn off Checklist Mode to see them again."))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// Shown in place of the results when a search failed (#1299), with the failure's own message — for a query the
    /// parser refuses, the sentence `SearchQueryRefusal` has for the reason; for all three scopes off,
    /// `MacSearchError.emptyScope`'s; for a meaning search, `SemanticModeError`'s; and for an index that couldn't be
    /// searched, that and what to do (row L198). The same title iOS gives its Search Error screen.
    ///
    /// - Parameter searchError: What `searchVM.searchError` holds.
    /// - Returns: The empty-state view.
    private func searchErrorView(_ searchError: any Error) -> some View {
        ContentUnavailableView {
            Label(String(localized: "search.error.title", defaultValue: "Search Error"),
                  systemImage: "exclamationmark.triangle")
        } description: {
            Text(MacSearchViewModel.text(of: searchError))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var pageSizePicker: some View {
        HStack(spacing: 4) {
            Text("Show")
                .font(.subheadline)
                .foregroundStyle(.tertiary)
            Menu {
                ForEach(MacSearchViewModel.pageSizeOptions, id: \.self) { size in
                    Button("\(size)") { searchVM.pageSize = size }
                }
            } label: {
                Text("\(searchVM.pageSize)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.secondary.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .strokeBorder(Color.secondary.opacity(0.2), lineWidth: 0.5)
                    )
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .help(String(
                localized: "search.pageSize.help",
                defaultValue: "Choose how many results to display per page"
            ))
        }
    }

    // MARK: - Results List

    /// Chronological visualization of the current result set, shown in place
    /// of `resultsList`/`paginationBar` when `showTimeline` is enabled.
    /// Reuses `DocumentTimelineView` (Search/DocumentTimelineView.swift) —
    /// the same Swift Charts component already wired into the iOS Search tab
    /// and the Collections editor — so chart/list display modes, year
    /// grouping, and undated-document handling all come for free.
    private var timelineView: some View {
        VStack(spacing: 0) {
            // Above the chart, as on iOS. The over-cap advisory two rows up reports a SIZE; this
            // is the only thing on screen that says the plotted SHAPE is a relevance ranking's,
            // not the whole match's.
            if let bias = resultSetScope.timelineBiasCaption {
                Text(bias)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
            }
            DocumentTimelineView(
            // Page over the checklist-filtered set (#189-D) so reviewed documents drop out of
            // the timeline just as they do from the list.
            items: searchVM.displayedResults.map {
                DocumentTimelineView.Item(
                    volumeId: $0.volumeId,
                    documentId: $0.documentId,
                    header: $0.header
                )
            },
            onSelect: { item in
                if let result = searchVM.displayedResults.first(where: {
                    $0.volumeId == item.volumeId && $0.documentId == item.documentId
                }) {
                    navigateToResult(result)
                }
            }
            )
        }
    }

    /// Takes a search that another screen opened here, which the window's search task then runs.
    ///
    /// A question from the log goes to Meaning, once there is an engine to ask: for a moment after launch there isn't, nor a
    /// picker, and its words are looked for then, as every row's were (row L194).
    private func take(_ search: SearchHandoff) {
        searchVM.applyHandoff(search.parameters, savedSearch: search.savedSearch, inside: search.set, leavingOut: search.leftOut,
                              asQuestion: search.isQuestion && appState.semanticQuerySearcher != nil)
    }

    /// Builds the Meaning engine from the booted semantic stack, or `nil` when unavailable.
    private func makeSemanticBackend() -> SemanticSearchBackend? {
        guard let searcher = appState.semanticQuerySearcher,
              let service = appState.searchService else { return nil }
        return SemanticSearchBackend(
            searcher: searcher,
            searchService: service,
            manifestStore: appState.manifestStore,
            indexedVolumeIds: { [weak appState] in appState?.indexedVolumeIds ?? [] })
    }

    /// The request to add one result row's document to a collection (#1576 lane 2): the row's
    /// document and the engine that listed it, taken now, so that the sheet reads nothing that a
    /// search completing behind it could change.
    private func addToCollectionRequest(for result: SearchResult) -> BulkResultRequest? {
        BulkResultRequest(.addToCollection, results: [result],
                          fromMeaningSearch: searchVM.resultsAreSemantic)
    }

    /// The request to add tags to one result row's document (#1576 lane 5), frozen as the
    /// collection's is.
    private func addTagsRequest(for result: SearchResult) -> BulkResultRequest? {
        BulkResultRequest(.addTags, results: [result],
                          fromMeaningSearch: searchVM.resultsAreSemantic)
    }

    private var resultsList: some View {
        // Selection (UI audit A7) gives the NSTableView-backed List its native
        // arrow-key traversal once focus is in the list (click a row or Tab to it);
        // ↩ opens the selected row via `.onKeyPress` below. The tap gesture keeps
        // the long-standing click-to-open behavior AND records the row as selected,
        // so ↑/↓ continue from the result the user last opened.
        List(selection: $selectedResultId) {
            // Row L172: what the percentage means, over a Meaning list's first page. No click selects it.
            if let note = searchVM.scoreNote {
                SemanticScoreNote(text: note)
                    .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
                    .listRowSeparator(.visible, edges: .bottom)
                    .selectionDisabled()
            }
            // #1577 lane 5: in a ranking of a held list, the rows it could not rank follow a line that counts them
            // (rule 4), which no click selects or opens.
            let unrankedTail = searchVM.unrankedTail
            ForEach(searchVM.pagedResults, id: \.id) { result in
            if result.id == unrankedTail?.firstId, let count = unrankedTail?.count {
                Text(SearchLayerCopy.unrankedHeader(count))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityAddTraits(.isHeader)
                    .selectionDisabled()
            }
            // #1576 lane 4: in selection every row has a checkbox at its leading edge. It is
            // beside the row and not in it: `SearchResultRow` is private, `InAppCitationNumberTests`
            // reads it, and the click that opens a document is the row's own, so a click on the
            // checkbox checks it and a click anywhere else on the row still opens. The row is not
            // highlighted by a checkbox click, so Space goes on acting on the row last opened or
            // reached with the arrow keys.
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                if searchVM.resultSelection.isSelecting {
                    Toggle(isOn: Binding(
                        get: { searchVM.resultSelection.contains(result.id) },
                        set: { _ in searchVM.toggleSelection(of: result) })) {
                        Text(result.header)
                    }
                    .toggleStyle(.checkbox)
                    // Hidden from sight and still the checkbox's name: VoiceOver reads the
                    // result's heading from this label. An `.accessibilityLabel` on top of it
                    // is read as well, and the heading is then said twice.
                    .labelsHidden()
                    .help(ResultSelectionCopy.rowHint)
                }
                SearchResultRow(result: result, userTags: allUserTags, isHighlighted: selectedResultId == result.id)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        selectedResultId = result.id
                        navigateToResult(result)
                    }
            }
                .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 10, trailing: 16))
                .listRowSeparator(.visible, edges: .bottom)
                .contextMenu {
                    // Default click routes to this Search window's provenance host
                    // (navigateToResult → appState.openDocument); offered explicitly here too.
                    Button {
                        navigateToResult(result)
                    } label: {
                        Label(
                            String(localized: "search.result.open",
                                   defaultValue: "Open"),
                            systemImage: "arrow.up.right.square"
                        )
                    }
                    Button {
                        openResultInNewWindow(result)
                    } label: {
                        Label(
                            String(localized: "search.result.openNewWindow",
                                   defaultValue: "Open in New Window"),
                            systemImage: "macwindow.on.rectangle"
                        )
                    }
                    Button {
                        // S6: Archival Neighbors opens in its own window so the
                        // result list survives every row navigation. The spawned window
                        // inherits this Search window's provenance (transitive bind).
                        let request = ArchivalNeighborsRequest.document(
                            volumeId:     result.volumeId,
                            documentId:   result.documentId,
                            documentYear: result.dateISO.flatMap { Int($0.prefix(4)) }
                        )
                        appState.bindTool(.archivalNeighbors(request),
                                          to: appState.provenance(of: .search))
                        openWindow(value: request)
                    } label: {
                        Label(
                            String(localized: "search.result.archivalNeighbors",
                                   defaultValue: "Archival Neighbors…"),
                            systemImage: "archivebox"
                        )
                    }

                    // #1576 lane 2: the result's document into a collection, without opening it.
                    // The menu is VoiceOver's route to it here too, as to every command on this
                    // row; the row is not one accessibility element, so it carries no named action.
                    Divider()
                    if checkedTogether(with: result) {
                        // #1576 lane 4: on a checked row with others checked, the command is the
                        // selection's, and says how many. #1683: dimmed by the limit, each says why
                        // under its name, as the strip does under its buttons.
                        Button {
                            bulkRequest = selectionAddRequest
                        } label: {
                            Label(ResultSelectionCopy.addSelectedToCollection(searchVM.resultSelection.count),
                                  systemImage: "plus.circle")
                            if let selectionAddRefusal { Text(selectionAddRefusal) }
                        }
                        .disabled(!searchVM.canAddSelectionToCollection)
                        // #1576 lane 5: and so are its tags.
                        Button {
                            bulkRequest = selectionTagRequest
                        } label: {
                            Label(ResultSelectionCopy.addTagsToSelected(searchVM.resultSelection.count),
                                  systemImage: "tag")
                            if let selectionAddRefusal { Text(selectionAddRefusal) }
                        }
                        .disabled(!searchVM.canAddSelectionToCollection)
                    } else {
                        Button {
                            bulkRequest = addToCollectionRequest(for: result)
                        } label: {
                            Label(BulkResultCopy.addToCollection, systemImage: "plus.circle")
                        }
                        // #1576 lane 5: tags onto the result's document, keeping the ones it has.
                        Button {
                            bulkRequest = addTagsRequest(for: result)
                        } label: {
                            Label(BulkResultCopy.addTags, systemImage: "tag")
                        }
                    }

                    // Checklist mode (#189-D): mark a result reviewed — hides it without
                    // opening it. Offered only while checklist mode is on. (macOS uses the
                    // context menu; the iOS row also offers a swipe action.)
                    if searchVM.checklistMode {
                        Divider()
                        Button {
                            searchVM.markReviewed(volumeId: result.volumeId, documentId: result.documentId)
                        } label: {
                            Label(
                                String(localized: "search.checklist.markReviewed",
                                       defaultValue: "Mark Reviewed"),
                                systemImage: "checklist"
                            )
                        }
                        // Not while another search's rows are coming (#1683): the mark would be kept under it.
                        .disabled(!searchVM.canMarkReviewed)
                    }
                }
            }
            // Meaning mode's beyond-library stratum (#262 rows); renders nothing when empty,
            // which is every Keywords-mode search by construction.
            SemanticBeyondLibrarySection(hits: searchVM.beyondLibraryHits)
        }.measuresLastRows()
        .listStyle(.plain)
        // A new list opens at its top (#1758): re-identified when a search's rows arrive and when the
        // page changes, as iPhone and iPad re-identify theirs on a page. The window keeps the last
        // search's rows on screen while the next runs, so the list was never rebuilt, and *Berlin
        // blockade* opened on its sixth row because the list had been scrolled two searches before.
        // A first page and the whole list it begins are one list (row L178), so the rest arrives under the reader's place.
        .id([searchVM.listOnScreen, searchVM.currentPage])
        // Row L178: a page's lines are cut when it's shown, and the next page's after them.
        .task(id: searchVM.pageOnScreen) { await searchVM.cutLines() }
        // ↩ opens the selected result (A7) — same navigation as a row click. Fires
        // only while focus is inside the List, so the search field's own Return
        // (`.onSubmit` → submitSearch) is untouched; `.ignored` hands anything
        // else back to the system.
        .onKeyPress(.return) {
            guard let id = selectedResultId,
                  let result = searchVM.pagedResults.first(where: { $0.id == id })
            else { return .ignored }
            navigateToResult(result)
            return .handled
        }
        // #1576 lane 4: Space checks or clears the highlighted row while selecting, once for
        // each press: a key held down repeats, and would flip the box back and forth. Outside
        // selection it is handed back, so the list keeps whatever Space did before.
        .onKeyPress(.space, phases: .down) { _ in
            guard searchVM.resultSelection.isSelecting,
                  let id = selectedResultId,
                  let result = searchVM.pagedResults.first(where: { $0.id == id })
            else { return .ignored }
            searchVM.toggleSelection(of: result)
            return .handled
        }
    }

    /// Whether a row's Add to Collection and Add Tags are the selection's: the row is checked, and
    /// it is not the only one (#1576 lane 4, and lane 5 for the tags). Those two items then say
    /// how many they are for. Every other item on the menu is the row's own, Mark Reviewed among
    /// them, and an unchecked row's menu is that row's throughout, in selection or out of it.
    private func checkedTogether(with result: SearchResult) -> Bool {
        searchVM.resultSelection.contains(result.id) && searchVM.resultSelection.count > 1
    }

    /// The request to add the selection to a collection (#1576 lane 4): the checked rows as they
    /// stand in the list now, in its order, and the engine that listed them.
    private var selectionAddRequest: BulkResultRequest? {
        BulkResultRequest(.addToCollection, results: searchVM.selectedResults,
                          fromMeaningSearch: searchVM.resultsAreSemantic)
    }

    /// The request to add tags to the selection (#1576 lane 5), made as the collection's is.
    private var selectionTagRequest: BulkResultRequest? {
        BulkResultRequest(.addTags, results: searchVM.selectedResults,
                          fromMeaningSearch: searchVM.resultsAreSemantic)
    }

    /// Why the selection's Add to Collection and Add Tags are dimmed, when more are checked than one of
    /// them takes; `nil` otherwise. The strip says it under its two buttons, and a checked row's menu
    /// under its two items (#1683).
    private var selectionAddRefusal: String? {
        searchVM.selectionExceedsAddLimit
            ? ResultSelectionCopy.overLimit(CollectionDocumentDiscovery.bulkDocumentLimit) : nil
    }

    /// The strip the Select toggle brings up, above the list and the checklist's own strip
    /// (#1576 lane 4). Nothing outside selection.
    @ViewBuilder
    private var selectionStrip: some View {
        if searchVM.resultSelection.isSelecting {
            ResultSelectionStrip(
                count: searchVM.resultSelection.count,
                pageRowCount: searchVM.pagedResults.count,
                shownCount: searchVM.displayedResults.count,
                canAdd: searchVM.canAddSelectionToCollection,
                showsMarkReviewed: searchVM.checklistMode,
                canMarkReviewed: searchVM.canMarkSelectionReviewed,
                addRefusal: selectionAddRefusal,
                outcome: searchVM.bulkOutcome,
                outcomeSerial: searchVM.bulkOutcomeSerial,
                done: { searchVM.endSelecting() },
                selectPage: { searchVM.selectPage() },
                selectAllShown: { searchVM.selectAllShown() },
                selectNone: { searchVM.selectNone() },
                addToCollection: { bulkRequest = selectionAddRequest },
                addTags: { bulkRequest = selectionTagRequest },
                markReviewed: { searchVM.markSelectionReviewed() },
                undo: {
                    searchVM.undoBulkOutcome(removingEntries: { ids in
                        try CollectionDocumentDiscovery.removeEntries(withIds: ids, modelContext: modelContext)
                    }, removingTagAssignments: { ids in
                        try UserTagAdmin.removeAssignmentsAndIndex(
                            withIds: ids, context: modelContext, pipeline: appState.indexingPipeline)
                    })
                })
        }
    }

    // MARK: - Pagination Bar

    private var paginationBar: some View {
        HStack(spacing: 12) {
            Button {
                if searchVM.currentPage > 0 { searchVM.currentPage -= 1 }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.subheadline.weight(.medium))
            }
            .buttonStyle(.plain)
            .disabled(searchVM.currentPage == 0)
            .help(String(
                localized: "search.pagination.previous.help",
                defaultValue: "Previous page of results"
            ))
            .accessibilityLabel(String(
                localized: "search.pagination.previous.a11y",
                defaultValue: "Previous page"
            ))

            Text("Page \(searchVM.currentPage + 1) of \(searchVM.totalPages)")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .monospacedDigit()

            Button {
                if searchVM.currentPage < searchVM.totalPages - 1 {
                    searchVM.currentPage += 1
                }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.subheadline.weight(.medium))
            }
            .buttonStyle(.plain)
            .disabled(searchVM.currentPage >= searchVM.totalPages - 1)
            .help(String(
                localized: "search.pagination.next.help",
                defaultValue: "Next page of results"
            ))
            .accessibilityLabel(String(
                localized: "search.pagination.next.a11y",
                defaultValue: "Next page"
            ))
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Tips Panel

    /// The search-syntax reference under the results (#1299): the shared `SearchTip.syntaxRows` and the Mac filter notes
    /// — the same rows the iOS Search Tips sheet shows, checked against the parser and SQLite by `SearchTipsTests`.
    ///
    /// In Meaning mode it shows the Meaning-mode note INSTEAD of the rows (owner decision Q3), since none of the syntax
    /// applies to a search that reads the words as a whole; the Tips button stays, because that reader is the one most
    /// likely to open it.
    ///
    /// The grid is adaptive and scrolls inside a height cap: the thirteen rows are longer than the ten literals they
    /// replace, and an uncapped panel under the results would take their height at the window's 640×500 minimum.
    private var tipsPanel: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(String(localized: "search.tips.header", defaultValue: "Search tips"))
                .font(.caption2.weight(.medium))
                .foregroundStyle(.tertiary)
                .textCase(.uppercase)
                .kerning(0.7)
                .accessibilityAddTraits(.isHeader)

            if searchVM.searchMode == .meaning {
                TipNoteItem(note: .meaningMode)
            } else {
                ScrollView {
                    // Laid out whole (row L120): as a lazy grid, a jump to the panel's end stopped up to 103 points
                    // short of it. `TipColumns` places each item where the grid's adaptive columns did.
                    TipColumns(minimumWidth: 280, columnSpacing: 16, rowSpacing: 8) {
                        ForEach(SearchTip.syntaxRows) { tip in
                            TipItem(tip: tip)
                        }
                        ForEach(SearchTipNote.filterNotesMac) { note in
                            TipNoteItem(note: note)
                        }
                    }
                }
                .frame(maxHeight: 180)
            }
        }
    }

    // MARK: - Tooltip Helpers

    private func sortOrderHelpText(for order: SearchSortOrder) -> String {
        switch order {
        case .relevance:
            return String(localized: "search.sort.relevance.help",
                          defaultValue: "Sort results by BM25 relevance — best matches first")
        case .dateAscending:
            return String(localized: "search.sort.dateAsc.help",
                          defaultValue: "Sort by document date, oldest first. Undated documents go to the end.")
        case .dateDescending:
            return String(localized: "search.sort.dateDesc.help",
                          defaultValue: "Sort by document date, most recent first. Undated documents go to the end.")
        }
    }

    // MARK: - Actions

    /// Opens the chart of the search on screen: its words, in the documents that it looked in
    /// (`MacSearchViewModel.chartOfTheSearch(tagName:volumesName:)`, row L194). Available for any keyword search (not only
    /// over-cap ones).
    ///
    /// Opens `frus.analytics` DIRECTLY (the MainWindowView relay is retired — provenance PR 2), binding it to this Search
    /// window's own provenance; `AnalyticsView` applies the parameters and runs the chart query immediately.
    private func openSearchInAnalytics() {
        guard let params = searchVM.chartOfTheSearch(
            tagName: { id in allUserTags.first { $0.id == id }?.name },
            volumesName: { CorpusAnalyticsCopy.scopeName(ofVolumes: $0, indexed: appState.indexedVolumeIds) {
                appState.manifestStore.entry(forVolumeId: $0)?.displayTitle ?? $0
            } }) else { return }
        appState.openAnalytics(params, from: nil)
        appState.bindTool(.analytics, to: appState.provenance(of: .search))
        openWindow.fronting(id: "frus.analytics")
    }

    /// Opens the result in this Search window's provenance host (the window the user
    /// launched Search from), resolved through the fallback chain when that host has closed.
    private func navigateToResult(_ result: SearchResult) {
        appState.openDocument(DocumentBrowserEntry(
            documentId: result.documentId,
            volumeId: result.volumeId,
            documentNumber: result.documentNumber,
            header: result.header,
            dateline: result.dateline,
            sourceNote: result.sourceNote,
            isEditorialNote: result.isEditorialNote
        ), from: .tool(.search), using: openWindow)
    }

    /// Opens the result in its own document window, leaving the Search window and
    /// the main window untouched (so the results list stays put). macOS shows it as
    /// a tab or a separate window per the user's "Prefer tabs when opening documents"
    /// setting (System Settings ▸ Desktop & Dock) — document windows share one
    /// `WindowGroup`, so they tab together. Per-document identity means reopening the
    /// same document focuses its existing window/tab.
    /// Builds the concordance for the page on screen (R-3b).
    ///
    /// The macOS twin of `SearchView.rebuildConcordance()`. Deliberately concordances
    /// `pagedResults` rather than `results`: this window retains up to 15,000 results, and fetching
    /// body text for all of them would be tens of megabytes for a view showing twenty lines.
    private func rebuildConcordance() async {
        guard showConcordance, let service = appState.searchService else { return }
        isLoadingConcordance = true
        defer { isLoadingConcordance = false }
        guard let read = await ConcordancePage.reading(searchVM.pagedResults, foundBy: searchVM.submittedSearchParameters,
                                                       in: service) else { return }
        concordance = read
    }

    /// Recomputes the collocation over the whole retained result set.
    ///
    /// `displayedResults`, not `pagedResults`: a measure over one page cannot clear its own floor.
    /// This window retains up to 15,000 results, so the scan is bounded by a match budget rather than
    /// by document count — see `SearchService.collocationMatchBudget`.
    private func rebuildCollocation() async {
        guard showCollocates, let service = appState.searchService else { return }
        let results = searchVM.displayedResults
        guard !results.isEmpty else { collocation = .unavailable(.noMatches); return }
        isLoadingCollocation = true
        defer { isLoadingCollocation = false }

        await BundledKeynessBaseline.prepare()
        // The neighbours are counted in THIS process, so its tagger verdict is the one that says
        // whether they are lemmas (#1373). Awaited on every rebuild: a re-check can replace it (#1539).
        let languageAnalysis = await NaturalLanguageReadiness.verdictWhenReady().health
        // ONE resolution of the live settings and of the verdict, shared by the tokenizer and the
        // reference lookup (#1608) — see `SearchView.rebuildCollocation`.
        let configuration = CollocationConfiguration.live(languageAnalysis: languageAnalysis)
        let availability = BundledKeynessBaseline.baseline(
            for: .allTerms, tuning: configuration.tuning,
            includeDiplomatic: configuration.includeDiplomatic,
            languageAnalysis: configuration.languageAnalysis)
        let reference: KeynessReference
        switch availability {
        case .unavailable(.noArtifact), .unavailable(.lensNotPriced):
            collocation = .unavailable(.noArtifact); return
        case .unavailable(.languageAnalysisUnavailable):
            collocation = .unavailable(.languageAnalysisUnavailable); return
        case .unavailable(.configurationMismatch(let mismatches)):
            collocation = .unavailable(.configurationMismatch(mismatches)); return
        case .available(let found):
            reference = found
        }

        do {
            collocation = try await service.collocation(
            for: results, parameters: searchVM.submittedSearchParameters,
            windowSize: collocationWindow, configuration: configuration,
            reference: reference)
        } catch is CancellationError {
            // Switching modes or re-running a search cancels a scan in flight — the common case.
            // Writing a verdict here would replace a fresh panel with a stale one's failure, and
            // `.noMatches` would state something specific and false about the query.
            return
        } catch {
            collocation = .unavailable(.scanFailed)
        }
    }

    private func openResultInNewWindow(_ result: SearchResult) {
        // Mint from the full result payload (widened DocumentWindowID) so the new window renders
        // the same document chrome as a routed open — matching navigateToResult's entry fields.
        openWindow(value: DocumentWindowID(entry: DocumentBrowserEntry(
            documentId: result.documentId,
            volumeId: result.volumeId,
            documentNumber: result.documentNumber,
            header: result.header,
            dateline: result.dateline,
            sourceNote: result.sourceNote,
            isEditorialNote: result.isEditorialNote
        )))
    }
}

// MARK: - ChecklistReviewedObserver

/// A zero-size, always-mounted observer that keeps `MacSearchViewModel.readSinceEnabledKeys` in
/// sync with the local reading history while checklist mode is on (#189-D). Backed by a live
/// `@Query`, so a document opened by *any* means — the main window, a new tab/window, or from
/// the timeline — updates the reviewed set the moment its `ReadingHistoryEntry` lands, with no
/// fragile navigation triggers. Re-created (via `.id(enabledAt)`) whenever the anchor moves
/// (mode re-enable or a new search). Mirrors the iOS observer in `SearchView.swift`.
private struct ChecklistReviewedObserver: View {

    /// Pushes the freshly-computed reviewed keys up to the view model.
    private let onKeys: (Set<String>) -> Void

    /// Documents opened at or after the checklist anchor. `accessedAt` is optional, so the
    /// predicate uses `flatMap`; `nil`-dated rows are excluded (correct for a "since" query).
    @Query private var entries: [ReadingHistoryEntry]

    init(enabledAt: Date, onKeys: @escaping (Set<String>) -> Void) {
        self.onKeys = onKeys
        _entries = Query(filter: #Predicate<ReadingHistoryEntry> { entry in
            (entry.accessedAt.flatMap { $0 >= enabledAt }) == true
        })
    }

    var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .accessibilityHidden(true)
            .onAppear { push() }
            .onChange(of: reviewedKeys) { _, _ in push() }
    }

    /// The reviewed keys derived from the current query rows.
    private var reviewedKeys: [String] {
        entries.map { MacSearchViewModel.reviewedKey(volumeId: $0.volumeId, documentId: $0.documentId) }
    }

    private func push() { onKeys(Set(reviewedKeys)) }
}

// MARK: - SearchResultRow

/// A single search-result row for the macOS Search window.
///
/// `userTags` resolves UUID strings in `result.userTagIds` to human-readable
/// tag names. Supplied by the parent `MacSearchWindowView` via its `@Query`.
private struct SearchResultRow: View {
    let result: SearchResult
    /// All known user tags, supplied by the parent view's `@Query`. Used to
    /// resolve UUID strings in `result.userTagIds` to display names.
    let userTags: [UserTag]
    /// Whether the list draws this row on its highlight, the accent fill or the grey one: its matched words then take
    /// black text in both appearances (`SnippetView`). Not the Select mode's checkbox, which the row knows nothing of.
    let isHighlighted: Bool

    /// Global default snippet length and this window's per-surface override (#189-C); observed so
    /// the row re-renders live when either is changed in Settings or the search filter popover's
    /// Result Preview control. The override writes the same key the filter popover binds to
    /// (`snippetLineCountMainOverrideKey`), bringing the macOS Search window to iOS parity.
    @AppStorage(SearchDefaults.snippetLineCountKey) private var globalSnippetLines = SearchDefaults.defaultSnippetLineCount
    @AppStorage(SearchDefaults.snippetLineCountMainOverrideKey) private var snippetOverride = 0

    /// `.increased` while the row is drawn on the list's emphasised highlight, the accent fill. The title and the
    /// snippet, in `.primary` and `.secondary`, turn white there by themselves; the location and the chips are drawn in
    /// fixed colours, which all but vanished into the fill (#1683), so they take ``tint(_:)`` and ``chipFill(_:opacity:)``.
    @Environment(\.backgroundProminence) private var backgroundProminence

    /// A colour the row draws text in, the location's accent or a chip's purple or teal: itself, or white on the
    /// emphasised highlight (#1683), as `CollectionChipStyle` draws a collection row's chips there (#1477).
    ///
    /// - Parameter color: The colour at standard prominence.
    /// - Returns: The colour to draw in.
    private func tint(_ color: Color) -> Color {
        backgroundProminence == .increased ? .white : color
    }

    /// A chip's fill: its colour, faint, or white at 22 % on the emphasised highlight (#1683), where the faint colour
    /// does not show at all.
    ///
    /// - Parameters:
    ///   - color: The chip's colour at standard prominence.
    ///   - opacity: How faint the fill is at standard prominence.
    /// - Returns: The fill.
    private func chipFill(_ color: Color, opacity: Double = 0.1) -> Color {
        backgroundProminence == .increased ? .white.opacity(0.22) : color.opacity(opacity)
    }

    /// Where the result is: its volume's id, and its number.
    ///
    /// "Doc N" is withheld when the header below already opens with N (X-2 / M-6), and for a section of the volume,
    /// which has no number and is named by that header (L165: it read "Doc preface" over *Preface*). The volume id half
    /// stays, since nothing else on the row carries it. A document the volume prints without a number reads
    /// "Unnumbered (d710a-1)" (#1491).
    private var location: String {
        guard let number = MacDocumentTitle.numberCaption(stored: result.documentNumber, documentId: result.documentId),
              !DocumentHeaderDisplay.headerRepeatsNumber(result.header, number: result.documentNumber) else {
            return result.volumeId
        }
        return String(format: String(localized: "search.result.location %@ %@",
                                     defaultValue: "%1$@ · %2$@"),
                      result.volumeId, number)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(location)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(tint(Color.accentColor))

                if result.isEditorialNote {
                    Text("editorial note")
                        .font(.caption2)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(chipFill(.purple))
                        .foregroundStyle(tint(.purple))
                        .clipShape(RoundedRectangle(cornerRadius: 3))
                }
                if result.isFrontMatter {
                    Text("front matter")
                        .font(.caption2)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(chipFill(.teal))
                        .foregroundStyle(tint(.teal))
                        .clipShape(RoundedRectangle(cornerRadius: 3))
                }
                // Meaning mode's score, in the shared chip every semantic surface uses.
                if let semanticScore = result.semanticScore {
                    SemanticScoreChip(score: semanticScore)
                }
                // Classification chip (Source Explorer Phase 5) — the source note's marking,
                // else the one the index stores, which since index version 72 is the marking a
                // 1932–1954 document prints in its opener. Both are on the row; no per-row query.
                if let marking = result.classificationMarking {
                    ClassificationChip(marking: marking)
                }

                Spacer()

                // The dateline, or for a row whose text prints none the day or span the index
                // dates it by (index version 70), as the iPhone's and iPad's rows draw it.
                if let dateline = result.dateline ?? result.drawnDate {
                    Text(dateline)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }

            Text(DocumentHeaderDisplay.trimmedHeader(result.header))
                .font(.body.weight(.medium))
                .lineLimit(2)

            // TEI-derived snippet from SearchService.search: the document's prose from about 30
            // characters before the match and 2,000 after it, past its own heading, source note and
            // dateline (A10b). Clamped to the user's chosen line count
            // (#189-C) — the global default, or this window's Result Preview override — so readers
            // can widen or tighten the preview just as on iOS.
            // Until they're cut, a moment after the page is shown, their place is kept (row L178).
            if result.awaitsSnippet {
                AwaitedSnippetLines(count: SearchDefaults.effectiveSnippetLineCount(global: globalSnippetLines,
                                                                                    override: snippetOverride))
                    .font(.callout)
                    .lineSpacing(2)
            } else {
                SnippetView(snippet: result.snippet, isOnHighlight: isHighlighted)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineSpacing(2)
                    .lineLimit(SearchDefaults.effectiveSnippetLineCount(global: globalSnippetLines, override: snippetOverride))
                    .fixedSize(horizontal: false, vertical: true)
            }

            // One chip per stored id the reader's tag list names (#1591): an id it does not name
            // was printed as itself, a raw UUID.
            let chips = UserTag.chips(for: result.userTagIds, among: userTags)
            if !chips.isEmpty {
                HStack(spacing: 4) {
                    ForEach(chips.prefix(3)) { chip in
                        Text("◆ \(chip.name)")
                            .font(.caption2)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(chipFill(Color.accentColor, opacity: 0.08))
                            .foregroundStyle(tint(Color.accentColor))
                            .clipShape(RoundedRectangle(cornerRadius: 3))
                    }
                }
            }
        }
        // #312 follow-up: full-row tap target — both modifiers, in this order. The macOS Search
        // window is a separate implementation from the iOS `SearchView` (see the parallel fix to
        // `SearchView.SearchResultRow`), so this had to be ported rather than inherited.
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}

// MARK: - SnippetView

/// Renders an FTS5 snippet string where `<b>` / `</b>` delimiters mark matched terms.
///
/// Uses `Text(AttributedString)` directly — avoids the throwing
/// `AttributedString.init(_:including:)` scope-filter initializer, which silently
/// fails on macOS when attribute scopes are mixed (AppKit vs SwiftUI), causing the
/// raw `<b>word</b>` fallback to render.
///
/// A matched word is drawn as the reader draws a highlight (the review's A11Y-1): bold, in full black (full white in
/// dark mode) on the reader's yellow wash (`FRUSTheme.searchMatchText`, `.searchMatchBackground`). It was drawn in
/// `Color.yellow` text, 1.51:1 on white. Not in the snippet's own grey, which is 4.0:1 on white and lower on the wash,
/// the reason #1602 gave the reader's highlighted text its own colour; and not in the accent, whose light blue is
/// about 3.5:1.
///
/// On the list's highlight, a selected row's, the wash lies over the highlight's fill. White text there was 3.5:1 on
/// dark mode's accent and 4.0:1 on its grey, measured in L18's walk, so a highlighted row's matched words are black
/// in both appearances (5.9:1 and 5.3:1 in dark mode, 6.4:1 on light mode's accent).
///
/// Version history:
///   1.0 — initial implementation
///   1.1 — #1918 (L18, A11Y-1): matched words drawn as a highlight, where they were yellow text
///   1.2 — #1918 (L18's Mac walk): black text on the list's highlight, in both appearances
private struct SnippetView: View {
    let snippet: String
    /// Whether the row is drawn on the list's highlight, which puts the highlight's fill under the wash.
    let isOnHighlight: Bool

    var body: some View {
        Text(styledSnippet(snippet))
    }

    private func styledSnippet(_ raw: String) -> AttributedString {
        var result = AttributedString()
        var remainder = raw

        while !remainder.isEmpty {
            if let openRange = remainder.range(of: "<b>"),
               let closeRange = remainder.range(of: "</b>",
                   range: openRange.upperBound..<remainder.endIndex) {
                let before = String(remainder[..<openRange.lowerBound])
                if !before.isEmpty { result += AttributedString(before) }

                let highlighted = String(remainder[openRange.upperBound..<closeRange.lowerBound])
                var span = AttributedString(highlighted)
                span.swiftUI.foregroundColor = isOnHighlight ? .black : FRUSTheme.searchMatchText
                span.swiftUI.backgroundColor = FRUSTheme.searchMatchBackground
                span.swiftUI.font = .callout.weight(.bold)
                result += span

                remainder = String(remainder[closeRange.upperBound...])
            } else {
                result += AttributedString(remainder)
                break
            }
        }
        return result
    }
}

// MARK: - Filter Chip

private struct FilterChip: View {
    let label: String
    let value: String?
    let isActive: Bool
    let onClear: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            Text(label).font(.subheadline).foregroundStyle(.tertiary)

            if isActive, let value {
                HStack(spacing: 3) {
                    Text(value).font(.subheadline).foregroundStyle(Color.accentColor)
                    Button { onClear() } label: {
                        Image(systemName: "xmark")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(Color.accentColor)
                    }
                    .buttonStyle(.plain)
                    .help(String(
                        localized: "search.filter.chip.clear.help",
                        defaultValue: "Clear this filter"
                    ))
                    .accessibilityLabel(String(
                        localized: "search.filter.chip.clear.a11y",
                        defaultValue: "Clear filter"
                    ))
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.accentColor.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 4))
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .strokeBorder(Color.accentColor.opacity(0.25), lineWidth: 0.5)
                )
            } else {
                Text("any")
                    .font(.subheadline)
                    .foregroundStyle(.quaternary)
                    .italic()
            }
        }
    }
}

// MARK: - Tip Columns

/// The Tips panel's columns (row L120): what `LazyVGrid` drew with `GridItem(.adaptive(minimum:), spacing:)` and items
/// at the top leading corner of their cells, laid out whole.
///
/// As many columns as fit at `minimumWidth` with `columnSpacing` between them, sharing the width equally; the items fill
/// them in order, row by row, and a row is as tall as its tallest item. L120's harness drew the fifteen tips both ways
/// at 640, 900 and 1200 points wide, and each item had the same frame in both. Unlike the lazy grid, this measures every
/// item before the panel scrolls, so a jump to its end lands at its end: the lazy grid's stopped 102 to 103 points short
/// at 640.
///
/// Version history:
///   1.0 — row L120: initial implementation
private struct TipColumns: Layout {

    /// The narrowest a column may be.
    let minimumWidth: CGFloat
    /// The space between two columns.
    let columnSpacing: CGFloat
    /// The space between two rows.
    let rowSpacing: CGFloat

    /// How many columns fit in `width`, and how wide each is.
    private func columns(in width: CGFloat) -> (count: Int, width: CGFloat) {
        let count = max(1, Int(((width + columnSpacing) / (minimumWidth + columnSpacing)).rounded(.down)))
        return (count, (width - CGFloat(count - 1) * columnSpacing) / CGFloat(count))
    }

    /// Each row's height: its tallest item's at the column's width.
    private func rowHeights(of subviews: Subviews, columns count: Int, width: CGFloat) -> [CGFloat] {
        stride(from: 0, to: subviews.count, by: count).map { start in
            subviews[start..<min(start + count, subviews.count)]
                .map { $0.sizeThatFits(ProposedViewSize(width: width, height: nil)).height }
                .max() ?? 0
        }
    }

    /// The width offered, and every row's height with the spacing between them.
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? minimumWidth
        let (count, columnWidth) = columns(in: width)
        let heights = rowHeights(of: subviews, columns: count, width: columnWidth)
        return CGSize(width: width,
                      height: heights.reduce(0, +) + rowSpacing * CGFloat(max(0, heights.count - 1)))
    }

    /// Places each item at the top leading corner of its cell, at the column's width.
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let (count, columnWidth) = columns(in: bounds.width)
        var y = bounds.minY
        for (row, height) in rowHeights(of: subviews, columns: count, width: columnWidth).enumerated() {
            for column in 0..<count where row * count + column < subviews.count {
                subviews[row * count + column].place(
                    at: CGPoint(x: bounds.minX + CGFloat(column) * (columnWidth + columnSpacing), y: y),
                    anchor: .topLeading,
                    proposal: ProposedViewSize(width: columnWidth, height: nil))
            }
            y += height + rowSpacing
        }
    }
}

// MARK: - Tip Item

/// One syntax row of the Tips panel: the example as a verbatim chip, then what it does (#1299).
///
/// One accessibility element, read as the spoken example and then the detail, so a row is one VoiceOver stop rather
/// than three and its symbols are named in words whatever the reader's punctuation setting.
private struct TipItem: View {

    /// The row to show.
    let tip: SearchTip

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            // Verbatim: this is syntax to type exactly, never a localization key.
            Text(verbatim: tip.example)
                .font(.system(.caption2, design: .monospaced))
                .padding(.horizontal, 4)
                .padding(.vertical, 1)
                .background(Color.secondary.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 3))
                .foregroundStyle(.secondary)
            Text(tip.detail)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(tip.accessibilityLabel)
    }
}

/// One note of the Tips panel: what the date filter does, where the scope defaults live, or the Meaning-mode note.
private struct TipNoteItem: View {

    /// The note to show.
    let note: SearchTipNote

    var body: some View {
        Text(note.text)
            .font(.caption2)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#endif // os(macOS)
