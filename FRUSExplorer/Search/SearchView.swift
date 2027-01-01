// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import TipKit
import SwiftData

// MARK: - ResultReading

/// The mutually exclusive ways the search screen can present a result set.
///
/// The three analytical readings each replace the result list entirely, so only one can be on at
/// a time. They used to be three independent `Bool`s whose toggles hand-cleared the other two,
/// and the active one was signalled *only* by swapping a menu row's `systemImage` to a checkmark.
/// `Label(_:systemImage:)` contributes no accessible text from its image, so VoiceOver announced
/// "Timeline" identically whether Timeline was on or off — state carried by icon alone, with no
/// programmatic equivalent.
///
/// Modelling the choice as one value lets an inline `Picker` draw the checkmarks *and* announce
/// the selection for free, and the mutual exclusion stops being bookkeeping that a fourth reading
/// could forget to join. The three flags remain the storage the view body and the `.task(id:)`
/// rebuild keys read; this is a projection over them, not a replacement for them.
///
/// Version history:
///   1.0 — Q-wave: initial implementation
enum ResultReading: String, CaseIterable, Identifiable {

    /// The ordinary paged result list — the absence of a reading, not a fourth one.
    case list
    /// Matches plotted over time.
    case timeline
    /// Every occurrence of the query term on its own line, aligned.
    case concordance
    /// The words that occur near the query term.
    case collocates

    var id: String { rawValue }

    /// The menu row's title. Keys are the ones these rows already shipped with, so the change
    /// does not orphan translations.
    var title: String {
        switch self {
        case .list:
            String(localized: "search.mode.list", defaultValue: "List")
        case .timeline:
            String(localized: "search.mode.timeline", defaultValue: "Timeline")
        case .concordance:
            String(localized: "search.mode.concordance", defaultValue: "Concordance")
        case .collocates:
            String(localized: "search.mode.collocates", defaultValue: "Collocates")
        }
    }

    /// The menu row's glyph. Each reading keeps the mark it shipped with; the checkmark that used
    /// to displace it now comes from the `Picker` instead of replacing the icon.
    var systemImage: String {
        switch self {
        case .list: "list.bullet"
        case .timeline: "chart.bar"
        case .concordance: "text.alignleft"
        case .collocates: "circle.grid.cross"
        }
    }

    /// The set this reading runs over, stated only where it DIFFERS from its neighbours'.
    ///
    /// The five surfaces behind this control span three denominators: the concordance covers one
    /// page, the list/timeline/collocates the whole retained set, and the facets every result the
    /// search found, the ones past the list's ceiling included. A reader has no way to know that, and
    /// the numbers each produces are quotable — "214 occurrences" reads as a fact about the search,
    /// not about twenty-five rows.
    ///
    /// Only the two OUTLIERS are labelled. Annotating all five would put a line under every row
    /// and the distinction — which is the whole point — would disappear into it. `nil` here means
    /// "the same set as the reading above", not "unknown".
    var denominatorDescription: String? {
        switch self {
        case .concordance:
            String(localized: "search.mode.denominator.concordance", defaultValue: "This page")
        case .list, .timeline, .collocates:
            nil
        }
    }

    /// What the facet panel covers. Not a ``ResultReading`` — it opens a sheet over the results
    /// rather than replacing them — but it is the other outlier, and its wording belongs beside
    /// the one it contrasts with rather than at a call site on each platform.
    ///
    /// Shown under Facets over a keyword match alone: over a list, Facets describes the list itself (L151, the owner's
    /// answer 644).
    static let facetsDenominatorDescription = String(
        localized: "search.mode.denominator.facets",
        defaultValue: "Every result your search found")

    /// Whether this reading is a view of ONE PAGE, and so pages with the pagination controls.
    ///
    /// The list and the concordance are; the timeline and the collocates panel are not — both cover
    /// the whole retained set, so a page control does nothing to them. Getting this wrong was live
    /// on both platforms in opposite directions: iOS rendered the controls over the collocates
    /// panel where they moved nothing, and macOS hid them under the concordance, which covers
    /// exactly one page and therefore *needs* them.
    var isPaged: Bool {
        switch self {
        case .list, .concordance: true
        case .timeline, .collocates: false
        }
    }

    /// Which reading three stored flags amount to.
    ///
    /// The precedence order mirrors the `else if` chain in `SearchView.resultsList` exactly. If
    /// the two ever disagree the control names one reading while the screen shows another, so this
    /// lives beside the flags it reads rather than inside a view where no test can reach it.
    static func active(timeline: Bool, concordance: Bool, collocates: Bool) -> ResultReading {
        if collocates { return .collocates }
        if concordance { return .concordance }
        if timeline { return .timeline }
        return .list
    }

    /// The flags this reading implies — all three, always, never a toggle.
    ///
    /// Assigning the whole triple is what makes exclusivity structural: there is no assignment
    /// reachable from here that leaves two readings on at once, which is exactly the invariant the
    /// three hand-cleared `Bool`s relied on every call site to maintain.
    var flags: (timeline: Bool, concordance: Bool, collocates: Bool) {
        (timeline: self == .timeline,
         concordance: self == .concordance,
         collocates: self == .collocates)
    }
}

// MARK: - SearchView

/// Full composable search view with keyword search, advanced filters, and a results list.
///
/// ## Layout
/// Uses SwiftUI's `.searchable` modifier to place the keyword field in the navigation
/// bar (on iOS) or toolbar (on macOS). Advanced filters are presented via a separate
/// `SearchFilterView` sheet, opened with the filter toolbar button.
///
/// ## Navigation
/// Uses its own `NavigationStack` so document navigation stays within the search
/// context without affecting the browser's navigation stack.
///
/// ## Suffix Wildcard
/// Only prefix wildcards are supported by FTS5 (`negoti*`). The Search Tips sheet's prefix row states what a prefix
/// does, and warns that it is matched against word stems (#1299); `SearchFilterView`'s advanced text section, which
/// this comment used to cite, was removed in Session 2026-06-08.
///
/// Version history:
///   1.0 — Session 16: initial implementation
///   1.1 — Session 38: document type filter section added to filter panel
///   1.2 — Session 40: person ref filter field added; `initialParameters` support
///   1.3 — Session 41: person ref field replaced with autocomplete picker backed by SQLite
///   1.4 — Session 44: Done button and dismiss guarded to non-iOS (Search is a tab on iOS)
///   1.5 — Session 62: replaced custom `searchInputRow` with `.searchable` modifier;
///          filter panel extracted to `SearchFilterView` sheet (F-002); `personSearchText`
///          and `personSuggestions` moved to `SearchFilterView`
///   1.6 — Session 88: timeline toggle button; `DocumentTimelineView` replaces results list when active
///   1.7 — Session 96: Save Search toolbar button + name sheet; Saved Searches toolbar button + list sheet
///   1.8 — Session 100: vm.appState wired in .task for searchSubmit logging
///          (removed in Wave R-2a — see 1.17)
///   1.9 — Session 2026-06-07: over-cap "Visualize in Corpus Analytics" button in
///          `resultCountHeader` — hands keywords + active date filter off to
///          `AnalyticsView` via `AppState.pendingAnalytics` (see `AnalyticsParameters`)
///   1.10 — Session 2026-06-08: removed the `.bottomBar` toolbar placement used on
///          compact-width iPhones — it visually conflicted with `MainTabView`'s
///          app-level tab bar (the tab bar won the z-order fight and hid the
///          buttons entirely). Save Search and Saved Searches are now folded into
///          a single "More" overflow `Menu`, and Filter/Timeline stay as compact
///          icons — keeping everything in the nav bar at every size class so there
///          is no second bottom bar to collide with the tab bar.
///   1.11 — Session 156: "Find by citation" added to the "More" overflow `Menu` and
///          its sheet moved here from `SearchTabView`. `SearchView` owns its own
///          `NavigationStack`/toolbar (since 1.10), so a `.toolbar` modifier applied
///          outside it (as `SearchTabView` previously did) never reaches the nav
///          bar — the button was silently unreachable on iOS.
///   1.12 — Session 159: on iPad with Stage Manager (`supportsMultipleWindows`),
///          opening a result opens the document in its own window so the results
///          list stays visible alongside (open several documents from one list in
///          turn); per-document window identity focuses an already-open document
///          rather than duplicating it. A row context-menu "Open in Place" pushes
///          inline instead. iPhone / non-Stage-Manager keeps the push behaviour.
///   1.13 — Dynamic Type pass 2026-07-04 (UI audit A1): the empty-prompt hero
///          glyph scales via `@ScaledMetric` (capped at accessibility3).
///   1.14 — Dynamic Type review 2026-07-04: glyph cap enforced in code via
///          `FRUSTheme.cappedGlyphSize` (the `.dynamicTypeSize` cap was inert
///          on a `.system(size:)` font).
///   1.15 — 2026-07-22: reversed the 1.12 Stage-Manager default per owner request —
///          a result tap now opens the document IN THIS window (push), keeping the
///          search context one back-swipe away; opening in a separate document window
///          (the 1.12 behaviour, so the results list stays visible) is demoted to the
///          row context menu's "Open in New Window". iPhone unchanged (always pushed).
///   1.16 — Wave R-4 (2026-07-26): all five search entry points now route through
///          `runSearch()`, which runs the query and then records a `SearchHistoryEntry`
///          via `SearchViewModel.recordSearchHistory`. Before this, iOS recorded searches
///          only as `SessionEvent.searchSubmit`, so Project Home's "Searches Run" tile and
///          Recent Searches card — both backed by `SearchHistoryEntry` — were structurally
///          empty for anyone who never used the Mac app.
///   1.17 — Wave R-2a: `vm.appState` is no longer wired in `.task` — the only thing it fed was
///          the retired `.searchSubmit` session event. `runSearch()` is unchanged.
///   1.18 — Q wave: the actions-bar chart control becomes `examineMenu` — `binoculars`,
///          named after what it does rather than after one of its four children. The three
///          mutually exclusive readings become an inline `Picker` over ``ResultReading`` so
///          VoiceOver can announce the selection, the glyph now fills for any active reading
///          (it tracked only Timeline), and Save as Working Corpus moves to `moreMenu` beside
///          Save this search — it is an action, not a reading.
///   1.19 — Session 2026-08-11: #833 — the facet panel's provenance section opens an archival
///          profile of the volumes the results sit in
///   1.20 — #1275 follow-up: the My Tags filter follows the reader's tag order, and is re-sent
///          when that order changes as well as when a tag is added or renamed
///   1.21 — #1297 round 1: the Query Inspector refreshes on `vm.queryInspectorRefreshKey`, the whole
///          parameter set, where it refreshed on `vm.keywords` alone and went stale when a restored
///          phrase, prefix or excluded term changed; the card shows on `QueryInspection.showsStrip`, so a
///          refused query says why it has no expression
///   1.22 — #1297 round 3: the zero-result decomposition runs under `vm.submittedSearchParameters`, the search
///          that ran, not the live field, which the researcher may have edited since
///   1.23 — #1299: Search Tips on iOS and iPadOS — `SearchTipsSheet`, reached from More ▸ Search Tips (after Look up
///          an abbreviation), a keyword-only link on the pre-search screen (now `initialPromptView`, a scroll view in
///          place of a fixed frame), a link below the Query Inspector's disclosure button on a refused or
///          narrower-than-typed query, and the iPadOS Find menu through `AppState.pendingSearchTips`. The More menu's
///          help names the abbreviation lookup and the tips (`search.moreActions.help.v2`). No icon joins the actions
///          bar. Corrected by the #1299 follow-up: the scroll view alone did not make the link reachable at AX5 — the
///          tab shell's Local Only banner is drawn over the Search content, and the prompt fitted its frame, so there was
///          nothing to scroll. `initialPromptView` now reserves `\.tabShellBottomOverlay` below its content (measured on
///          iPhone 17 at AX5 with the banner from y = 551: the link sat at y 707–770 and did not move; one drag now
///          brings it to y 472–535, clear of the banner).
///   1.24 — #1565: `initialPromptView` no longer reserves the banner's height itself. The tab shell now sets the
///          banner's room aside in the tab's safe area, so this view's frame already ends above it;
///          `\.tabShellBottomOverlay` is gone.
///   1.25 — #1584, #1592, #1596, #1597: the result-set scope is the view model's; the picker goes through
///          `switchSearchMode(to:)` and a hand-off through `applyHandoff(_:)`; the working-corpus banner and a
///          person-filter rebind run a search again only when one is on screen; Checklist Mode says when Log
///          Research Sessions is off (`ChecklistLoggingNotice`).
///   1.26 — #1576 lane 3: results can be selected on iPhone and iPad. `ResultSelectionBar` takes the actions
///          bar's slot while selecting, with the commands in its Actions menu, and a row's tap picks it. The
///          results branch is one column whose fixed rows scroll where they do not fit (`resultsColumn`),
///          inside `TopAnchoredOverflow`, so results too tall for their room no longer move the bars.
///   1.27 — #1577 lane 2: the facet panel's count, wording and keys, and the Examine menu's gate, are asked of
///          the view model, which answers from the route recorded with the rows; a reading that is open when its
///          gate shuts goes back to the list.
///   1.28 — #1577 lane 3: a ranked row's score is its accessibility value (`SemanticScoreCopy`). The row's label
///          is its heading alone, so VoiceOver, and a UI test, could not read the chip's figure.
///   1.29 — 2026-10-15: the filter panel's volume list is read again when the panel opens and whenever the
///          indexed set changes (`reloadAvailableVolumes`), not only when the tab appears. A Search tab the app
///          opened on read the set before boot had, and Filters lost its volume-scoped groups until the tab next appeared.
///   1.30 — #1646, #1648: `runSearch()` records a search only when no later one replaced it, and an emptied field
///          replaces the search under way; a recalled saved search is stamped with its own count
///          (`SavedSearchFreshnessEvaluator.recordRun(of:service:people:indexedVolumeCount:context:)`), not the total on
///          screen.
///   1.31 — #1577 lane 4: Search Within These Results. More ▸ Find Words in These Matches / Rank These Results by a
///          Question, and on a keyword list Sort ▸ Closest to a Question…, hold the list as a base
///          (`SearchViewModel.holdBase(meaningAvailable:)`); `SearchLayerBaseRow` takes the Keywords | Meaning control's
///          place, and the field runs the other engine inside the base. A layer that finds nothing shows
///          `SearchLayerEmptyState`; a ranking's unranked rows follow a line that counts them. Save this search is off
///          while a base is held, the Meaning strip waits until a question has ranked a held list, and the More menu's
///          help is `.v4`. Select Results is off while a search runs (#1683)
///   1.32 — 2026-10-18: More ▸ Save this search presents `SaveSearchSheet` from a `SaveSearchRequest`, which carries
///          the name it offers and the search it saves. The sheet was built from a name and a Bool set beside it,
///          which the body never read, so it opened with its Save off until the name was edited.
///   1.33 — #1577 lane 7: the base row's Swap, once a search has run inside the held list (`swapLayer()`), records
///          each of the swap's two searches as `runSearch()` records one; the row goes on naming the list a swap let go
///          of until the new one is held
///   1.34 — #1684: a result row's label is the row as drawn, heading first (`SearchResultAccessibility`), with its
///          snippet as VoiceOver's More Content and a Filter by action for each tag outside selection
///   1.35 — A18 (index version 70): a row with no dateline — a section's own text, a meeting's list of those
///          present — draws the day or span the index dates it by (`SearchResult.drawnDate`)
///   1.36 — #1758: emptying the field closes the facet panel and takes away the narrowings it made
///          (`endSearch()`); the binoculars menu's Facets is a toggle, offered while the panel is open; a
///          *Narrowed by* chip's ✕ runs the search again only when something is left to search
///   1.37 — 2026-11-15: #1918 (L18, IPS-1) — the Filters sheet's closing runs the search on screen again when its
///          filters changed (`filterSheetDismissed()`), where Done only closed it
///   1.38 — 2026-11-15: #1918 (L18, IPH-3) — the facet panel's Apply sends every staged section, and the reader's own
///          close (the sheet's Done, a swipe, the binoculars menu's Facets) applies them (`closeFacetPanelByHand()`)
///   1.39 — 2026-11-15: #1918 (L18, HCD-4) — with no volume indexed a finished search shows `EmptyLibraryNotice`, with
///          Download Volumes… opening `DownloadVolumesSheet`, where the zero-result state blamed a term
///   1.40 — 2026-11-15: #1918 (L18, A11Y-2) — every finished search is announced (`announceFinishedSearch()`), and a
///          failed one says its error, where only a layer's finish was
///   1.41 — 2026-11-15: #1918 (L18, IPH-5) — the actions bar's five controls and the pager's two chevrons take 44-pt hit
///          areas by an outset content shape (`minimumHitTarget()`), their layout unchanged
///   1.42 — 2026-11-19: R6a (the Facets check) — the closes SwiftUI writes to the Facets inspector's binding as an
///          iPad window narrows or widens apply nothing; a reader's swipe on its compact sheet still applies, as IPH-3
///          asks (`closesFacetsByHand`, `FacetsWidthWatch`)
///   1.43 — 2026-11-27: #2013 (L57) — Visualize in Corpus Analytics reads the date filter's years from the view model
///          (`SearchViewModel.dateRangeYears`), in the zone the filter's days are read and written in
///   1.44 — 2026-12-09: row Copy-6m — the volume scope's label is FRUSCoreKit's `SearchScopeCopy`, word for word
///   1.45 — 2026-12-09: row L122 — the zero-result view is shown the decomposition of the search on screen alone
///          (`QueryInspectorController.zeroResultDecomposition(for:)`), and nothing about its terms before their count
///   1.46 — 2026-12-12: #2210 (L124) — each run is handed the index's people, among whom a person filter's person is
///          found again (`SearchViewModel.personMentionStore`)
///   1.47 — L129 (#2223): the zero-result view's last line names what the search was narrowed to (`ZeroResultScope`)
///   1.48 — 2026-12-17: L151 (the owner's answers 616 and 643) — the binoculars menu is offered over any rows, so Facets
///          opens over a Meaning list and a ranking, as on the Mac; *Read as* keeps its own door (`offersReadings`); and
///          (answer 644) Facets' subtitle, *The whole match*, is left out over a list, which Facets describes itself
///   1.49 — 2026-12-21 (row L169, the owner's answer 728): the binoculars menu's line under Facets, over a keyword
///         match, and what VoiceOver says for the menu speak of the reader's results, not of "the whole match, before
///         any narrowing"; and the facet panel's note on Checklist Mode takes no count
///   1.50 — 2026-12-22 (row L169): Concordance's, Facets' and a dimmed Save this search's second lines stand beside their
///         labels, where a menu draws them; each was inside its label's title, and no reader saw one. Save this
///         search's is a sentence of its own, which fits there (the owner's answer 800)
///   1.51 — 2026-12-23 (row L170, the owner's answer 860): the ✕ on a filter's chip grows with its words (`NarrowingChipLabel`),
///         and Filters is told how wide the window is
///   1.52 — 2026-12-23 (row L178, the owner's answer 862): a long list's first page shows under *Searching…* while the rest is
///         read, with no count and no page turner, and an order can be chosen over it (`sortOffered`); a page's lines are cut
///         when it's shown, their place kept meanwhile (`AwaitedSnippetLines`); and Save as Working Corpus… waits for a
///         search under way
///   1.53 — 2026-12-30 (row L194, the owner's answers 1019 and 1023): the bar over the results names a collection or a saved
///         search that a chart or a word cloud opened Search inside, as it names a working corpus; and Visualize in Corpus
///         Analytics charts the documents that the search looked in
///   1.54 — 2026-12-30 (row L196, #2418): an iPad's ⌥⌘F puts the cursor in the field (`SearchFieldRequest`)
///   1.55 — 2026-12-31 (row L195, the owner's answers 1037 and 1042): a saved search opens inside the working corpus it was
///         saved in, or inside the documents it was saved with, and a line under that one says what it leaves out
///   1.56 — 2026-12-31 (row L200, #2365 and the owner's answers 1085 and 1087): on a phone on its side the choice of Keywords or
///         Meaning shares a line with the buttons, the field stands in the title's place, and the rows over the results scroll
///         with them, as they do upright where they leave a result no room (`SearchRowsRoom`). The list, and each of the other
///         readings, goes back to where the reader had it (`ResultsPlace`, `KeepsReadingPlace`). An iPad has the project's
///         question in a line over the results, and not under the title
///   1.57 — 2027-01-01 (row L217): *Filter*, *Checklist* and the two arrows that turn the page have their 44 points to touch
///         (`buttonHitTwin`). #1918's shape gave them none, since a button of iOS's own style takes no notice of it
struct SearchView: View {

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    #if !os(iOS)
    @Environment(\.dismiss) private var dismiss
    #endif

    @Environment(\.openWindow) private var openWindow
    #if os(iOS)
    /// Whether Corpus Analytics, a result's Open in New Window and its Archival Neighbors open
    /// windows here: an iPad with windows, never a phone (``AuxWindowGate``).
    @AuxWindowGate private var opensAuxWindows
    #endif
    /// #338 step 2: this scene's identity, injected into the Saved Searches sheet so its Word Cloud
    /// action addresses THIS window (a sheet doesn't reliably inherit `\.sceneID`).
    @Environment(\.sceneID) private var sceneID
    #if os(iOS)
    /// Whether this window is regular or compact, which `body` notes and the Facets inspector's setter reads live
    /// (R6a, the Facets check; ``closesFacetsByHand``).
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif

    /// Point size of the empty-prompt hero glyph, scaled with Dynamic Type
    /// relative to `.largeTitle` so it tracks the prompt text. Clamped via
    /// `FRUSTheme.cappedGlyphSize` at the glyph site.
    @ScaledMetric(relativeTo: .largeTitle) private var promptGlyphSize: CGFloat = 48

    /// Whether the search field has the keyboard, so that holding a base can hand it the field (#1577 lane 4): the
    /// rows stay on screen and the reader's next move is to type the words or the question.
    @FocusState private var searchFieldFocused: Bool

    /// What stands over the results, measured, and whether it leaves a result any room (row L200, #2365).
    @State private var rowsRoom = SearchRowsRoom()
    /// The height a result needs under those rows, most of a whole one, at the reader's text size.
    @ScaledMetric(relativeTo: .body) private var leastResult: CGFloat = 100
    /// The height a reading needs that can't be a list's rows: the Timeline's chart, or a few lines of the other two.
    @ScaledMetric(relativeTo: .body) private var leastReading: CGFloat = 280
    #if os(iOS)
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    #endif
    /// Whether the field stands where a phone on its side has it. It follows ``isOnItsSide`` while the field isn't being typed in.
    @State private var fieldIsOnItsSide = false
    /// How far the reading that isn't the list has been scrolled, for the one that takes its place when the phone is turned.
    @State private var readingPlace = ReadingPlace()
    /// Whether the Timeline is a chart or a list, kept for the same reason.
    @State private var timelineMode: DocumentTimelineView.DisplayMode = .chart
    /// What a search by meaning under a search that found nothing has found, kept for the same reason.
    @State private var meaningOffer = SemanticFallbackSearch()
    #if os(iOS)
    /// The Meaning strip's whole caption while it's up. The strip is made anew too, and would close a sheet of its own.
    @State private var wholeCaption: SemanticModeStripCaption?
    /// Which of the selection's outcomes was last spoken, so that a bar made anew doesn't speak it again.
    @State private var announcedOutcome = 0
    #endif

    /// The actions bar's glyph size, tracking `.title3` and capped at
    /// `FRUSTheme.barGlyphMaxScale` (#1307).
    ///
    /// `.title3` is 20 pt at L, so this renders exactly what shipped up to AX1 and then holds at
    /// 31 pt. The cap is applied to the resolved value rather than through
    /// `.dynamicTypeSize(…)` on the HStack: that modifier changes the ENVIRONMENT, which the
    /// Examine menu's `.popoverTip` and the menus this row presents also read, so it would shrink
    /// text an accessibility reader chose.
    @ScaledMetric(relativeTo: .title3) private var actionGlyphSize: CGFloat = 20

    @State private var vm: SearchViewModel
    /// Live list of the user's tags, kept current by SwiftData. Fed into
    /// `vm.availableUserTags` so a tag created elsewhere (e.g. the research-note
    /// editor) appears as a search filter chip without an app restart (#188-D).
    @Query(sort: \UserTag.name) private var liveUserTags: [UserTag]
    /// The preferences record carrying the reader's own tag order (#1275), so My Tags follows it.
    @Query(sort: \SyncedPreferences.createdAt) private var preferences: [SyncedPreferences]
    /// `liveUserTags` in the reader's own order over the alphabetical baseline (#1275).
    private var orderedUserTags: [UserTag] {
        ListOrderPreferences.apply(liveUserTags,
                                   order: ListOrderPreferences.order(for: .tags, in: preferences),
                                   id: \.id)
    }
    /// The Query Inspector's state (Q-2).
    @State private var inspectorController = QueryInspectorController()

    /// The facet panel's state (R-1).
    @State private var facetController = FacetPanelController()

    /// Whether the facet panel is showing — as a sheet on iPhone, as a trailing inspector on iPad.
    @State private var showFacetSheet = false

    /// When this window last turned compact or regular, as `body` read it (R6a, the Facets check; ``closesFacetsByHand``).
    @State private var facetsWidthWatch = FacetsWidthWatch()

    /// `true` on iPhone. Uses `userInterfaceIdiom`, not `sizeClass`, for the reason
    /// `DocumentView.isPhone` documents: an iPhone Plus/Max in landscape reports `.regular` yet
    /// must still use the sheet.
    private var isPhone: Bool {
        #if os(iOS)
        UIDevice.current.userInterfaceIdiom == .phone
        #else
        // This file is compiled into the Mac target as well, where `UIDevice` does not exist and
        // the sheet branch is unreachable anyway — the Mac window is `SearchSheet`, which has had
        // the facet inspector since R-1c.
        false
        #endif
    }

    /// Whether a close that reaches the Facets inspector's binding is the reader's own, which applies what Years or
    /// Volumes holds staged (IPH-3), or SwiftUI's as an iPad window narrows or widens, which applies nothing (R6a, the
    /// Facets check).
    ///
    /// Before R6a every close applied: in R6a's check a staged Year was applied as the window narrowed, and the results
    /// then read *Narrowed by 1962* (`FacetsAtCompactWidthTests`). Measured on the iPad Pro 13-inch (M5) under iOS 27.2,
    /// with a log at each write: as the width turns compact SwiftUI writes `false` about 0.17 s before `body` runs at the
    /// new width, while the size class still reads regular, then `true` and `false` again once it has; widening writes
    /// `true`, `false` and `true`, which shows Facets again. At a regular width the reader cannot close the column
    /// through this binding (the binoculars menu's Facets calls ``closeFacetPanelByHand()`` itself), so a close there is
    /// SwiftUI's; and at compact width a close is SwiftUI's while the width is not settled (``FacetsWidthWatch``). A
    /// reader's swipe on the sheet the inspector is at compact width comes at a settled width, and applies, as the iPhone
    /// sheet's does. The Mac's Facets is `SearchSheet`'s, never this one.
    private var closesFacetsByHand: Bool {
        windowIsCompact && facetsWidthWatch.isSettled(liveIsCompact: true)
    }

    /// Whether this window is compact, read live wherever it is read; never on the Mac, which has no size class.
    private var windowIsCompact: Bool {
        #if os(iOS)
        horizontalSizeClass == .compact
        #else
        false
        #endif
    }

    /// The width `body` last read and when it changed, so that a close SwiftUI writes to the Facets inspector's binding
    /// as the window narrows or widens is told from the reader's own (R6a, the Facets check; ``closesFacetsByHand``). A
    /// reference held in `@State`, so that `body`'s note of the width redraws nothing.
    @MainActor
    private final class FacetsWidthWatch {
        /// The width `body` last read, or `nil` before its first read.
        private var isCompact: Bool?
        /// When ``isCompact`` last changed.
        private var changedAt = Date.distantPast

        /// Notes the width `body` reads, restamping ``changedAt`` when it changes.
        func note(isCompact: Bool) {
            guard isCompact != self.isCompact else { return }
            self.isCompact = isCompact
            changedAt = Date()
        }

        /// Whether the width is settled: the live width is the one `body` last noted, and it has not changed within
        /// the last second.
        func isSettled(liveIsCompact: Bool) -> Bool {
            liveIsCompact == isCompact && Date().timeIntervalSince(changedAt) >= 1
        }
    }

    /// The facet panel, built once for both containers.
    ///
    /// - Parameter dismissesOnApply: `true` in the sheet, where a commit should close the modal;
    ///   `false` in the inspector, which stays open beside the results it is narrowing.
    /// - Returns: The panel.
    @ViewBuilder
    private func facetPanel(dismissesOnApply: Bool) -> some View {
        FacetPanelView(
            controller: facetController,
            // The count, the wording and the keys below are the view model's, which answers from the
            // route recorded with the rows and not from the picker (#1577 lane 2).
            matchCount: vm.facetMatchCount,
            isPartialEvidence: resultSetScope.isPartialEvidence,
            isChecklistHiding: vm.checklistMode
                && vm.displayedResults.count < vm.results.count,
            isMeaningSearch: vm.resultsAreSemantic,
            // #2224: Volumes' rows are named from the catalogue, which the panel doesn't reach into.
            volumeEntry: { appState.manifestStore.entry(forVolumeId: $0) },
            onNarrow: { narrowing in
                facetController.recordNarrowing(from: vm.totalMatchCountForFacets)
                vm.applyFacetNarrowing(narrowing)
                if dismissesOnApply { showFacetSheet = false }
                Task { await runSearch() }
            },
            onApplySelection: { choices in
                // #775: one search for the whole selection, and the sheet closes on the commit
                // rather than on the first tap — staging is what makes a second row reachable.
                // IPH-3: one search for every section that holds a choice.
                applyFacetChoices(choices)
                if dismissesOnApply { showFacetSheet = false }
            },
            onOpenArchivalProfile: { openArchivalProfile(volumeIds: $0, query: $1) },
            onBrowseTopics: { browseAllTopics() },
            onDiscloseSection: { section in
                Task {
                    await facetController.load(
                        section,
                        // A held list's own rows are aggregated under the match that found them (#1577 lane 4).
                        parameters: vm.facetParameters,
                        service: appState.searchService,
                        // Every route but a keyword match describes the keys of the list it holds.
                        documentKeys: vm.facetDocumentKeys)
                }
            },
            // #1577 lane 4: a layer's preamble says what its list is.
            layerRoute: vm.executedRoute.isLayer ? vm.executedRoute : nil)
            .awaitingTheList(vm.firstPage != nil)
    }

    /// Whether the inspector card's detail rows are showing. `@SceneStorage` so the choice
    /// survives per scene, matching the macOS strip.
    /// Per-session, not `@SceneStorage` (#754 / L-45): it describes a search that resets on
    /// relaunch, so persisting it alone made the restored combination incoherent.
    @State private var inspectorExpanded = false

    @State private var showTimeline = false
    /// Concordance mode (R-3b) — mutually exclusive with the timeline, since both replace the list.
    @State private var showConcordance = false
    @State private var concordance = ConcordancePage()
    @State private var concordanceSort: KWICSort = .leftContext
    @State private var showCollocates = false
    @State private var showSaveCorpusSheet = false
    @State private var collocation: CollocationAnalysis.Outcome = .pending
    @State private var isLoadingCollocation = false
    /// Whether Log Research Sessions is on, for the line Checklist Mode shows while it is off (#1592).
    /// The key and the absent-means-on default are `AppState`'s, as in `HistoryView`.
    @AppStorage(AppState.researchLoggingPreferenceKey) private var loggingEnabled = true
    @AppStorage(SearchCollocationDefaults.windowKey) private var collocationWindow = 10
    @AppStorage(SearchCollocationDefaults.orderKey)
    private var collocationOrderRaw = CollocationOrder.evidence.rawValue
    @State private var isLoadingConcordance = false
    /// What More ▸ Save this search names and saves, from the tap until the sheet closes: one item, not a name beside a
    /// Bool (`SaveSearchRequest` says why).
    @State private var saveSearchRequest: SaveSearchRequest? = nil
    @State private var showSavedSearches = false
    /// #265: the corpus-wide abbreviation lookup.
    @State private var showGlossaryLookup = false
    /// HCD-4: the download browser, opened by an empty library's **Download Volumes…**.
    @State private var showDownloadVolumes = false
    /// #1299: the Search Tips sheet, opened from More ▸ Search Tips, the pre-search link, the Query Inspector's link and
    /// the iPadOS Find menu. iOS-only in effect: the macOS window is `SearchSheet`, which has its own Tips panel.
    @State private var showSearchTips = false
    @State private var showCitationLookup = false
    /// When set, presents the Archival Neighbors sheet for a search result's document.
    @State private var archivalNeighborsTarget: ArchivalNeighborsDocKey? = nil
    /// A command chosen on a result row, with its documents frozen (#1576 lane 2). Presented by
    /// `bulkResultSheets`.
    @State private var bulkRequest: BulkResultRequest? = nil
    private let initialParameters: SearchParameters?

    init(
        searchService: SearchService,
        initialParameters: SearchParameters? = nil
    ) {
        _vm = State(initialValue: SearchViewModel(searchService: searchService))
        self.initialParameters = initialParameters
    }

    /// Applies the facet panel's staged choices, Years' and Volumes', and runs one search for them (#775, IPH-3).
    ///
    /// - Parameter choices: The resolved choices (`FacetPanelController.stagedChoices`); nothing runs when empty.
    private func applyFacetChoices(_ choices: [FacetStagedChoice]) {
        guard !choices.isEmpty else { return }
        facetController.recordNarrowing(from: vm.totalMatchCountForFacets)
        for choice in choices {
            vm.applyFacetSelection(choice.section, keys: choice.keys)
        }
        Task { await runSearch() }
    }

    /// Closes the facet panel by the reader's own hand — the sheet's Done, a swipe, the binoculars
    /// menu's Facets — and applies what Years or Volumes has staged, as Apply does (the review's IPH-3).
    ///
    /// Until IPH-3 the sheet's Done closed it and left a choice staged, ticked in the rows and
    /// applied to nothing until the next search cleared it, while the panel's tip said a selected
    /// year narrows the search. A close the app makes on its way elsewhere (the Topic index, an
    /// archival profile, a held list, an emptied field) applies nothing: those set
    /// `showFacetSheet` themselves.
    private func closeFacetPanelByHand() {
        let staged = facetController.stagedChoices
        showFacetSheet = false
        applyFacetChoices(staged)
    }

    /// Opens the Topic index on the Browse tab (#1023, #1274).
    ///
    /// A method rather than an inline closure, for the reason the sibling door above gives: the
    /// facet panel's initializer is already a large expression.
    ///
    /// Three statements, in one turn, and each is load-bearing:
    ///
    /// - The panel closes UNCONDITIONALLY, not gated on `dismissesOnApply`, matching the sibling
    ///   archival door below rather than the two commit actions above it. The commit actions gate
    ///   because a narrowing may want the panel left open beside the results it just narrowed; a
    ///   navigation out of Search has no such reading. Only one of the two containers can occlude
    ///   the destination — the iPhone sheet, and the iPad inspector at compact width, which
    ///   SwiftUI presents AS a sheet. On a regular-width iPad the inspector is a side column and
    ///   closing it is a state change the reader did not ask for; it is closed anyway, so that
    ///   coming back to Search does not resume in a panel describing a search left behind.
    /// - The hand-off stays on BOTH platforms: `openSubjectExplorer` addresses the Mac's Topics
    ///   window on macOS and this window's Browse tab on iOS.
    /// - The tab switch is iOS-only because `openTab` and `AppTab` are, and this file compiles
    ///   into the Mac target. WITHOUT it the index is written to a Browse tab the reader is not
    ///   looking at: it opens out of sight and replaces Browse's history, which is #1274.
    ///
    /// One turn rather than the deferral the archival door above uses: that destination is another
    /// sheet, and a dismissal cannot be followed by a presentation in the same state change. The
    /// Topic index is a Browse navigation LEVEL, so there is nothing to race.
    private func browseAllTopics() {
        showFacetSheet = false
        appState.openSubjectExplorer(.all, from: sceneID)
        #if os(iOS)
        appState.openTab(.browse, from: sceneID)
        #endif
    }

    /// Opens Archival Analytics scoped to this result set's volumes (#833).
    ///
    /// A method rather than an inline closure: the facet panel's initializer is already a large
    /// expression and the type-checker could not solve it with this inside.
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
        let request = ArchivalScopeRequest(volumeIds: volumeIds, label: label)
        // Close the facet sheet FIRST, then hand off on the next turn. The destination is another
        // sheet — the tab shell presents Archival Analytics — and a dismissal and a presentation
        // in one state change drop the presentation. No tab switch: the shell hosts the sheet, so
        // it opens over whichever tab the reader is on.
        showFacetSheet = false
        let appState = appState
        let sceneID = sceneID
        Task { @MainActor in appState.openArchivalScope(request, from: sceneID) }
    }

    var body: some View {
        @Bindable var vm = vm
        // R6a (the Facets check): the moment the window turns compact or regular, for ``closesFacetsByHand``.
        let _ = facetsWidthWatch.note(isCompact: windowIsCompact)
        NavigationStack(path: $vm.navigationPath) {
            // #1576 lane 3: content taller than its room runs out at the bottom, and does not
            // move the bars that the insets further down this chain attach to it.
            TopAnchoredOverflow {
                // Row L200 (#2365): on a page with no room for a result under them, the rows below scroll with the results. The list
                // takes them in itself, and stays the one list it is: another in its place would open at its top.
                if rowsScroll, !showsTheList { scrollingPage } else { resultsSection }
            }
                // Checklist mode (#189-D): a hidden, always-mounted observer keeps the reviewed
                // set live as documents are opened, independent of which results branch (list or
                // timeline) is showing or how the document was opened. Re-created when the anchor
                // moves so it queries against the current cutoff.
                .background {
                    if vm.checklistMode, let enabledAt = vm.checklistEnabledAt {
                        ChecklistReviewedObserver(enabledAt: enabledAt) { keys in
                            vm.readSinceEnabledKeys = keys
                        }
                        .id(enabledAt)
                    }
                }
                .navigationTitle(
                    String(localized: "search.title", defaultValue: "Search")
                )
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                .toolbarRole(barRole)
                #endif
                // System search bar — integrates with the navigation bar on iOS
                // and the toolbar area on macOS (inspector context).
                // `.navigationBarDrawer(.always)` pins the search field in its own
                // row beneath the nav bar on iOS, so it never expands into the bar
                // and suppresses the trailing `.primaryAction` toolbar items
                // (filters, timeline, the Save/Saved/Citation overflow menu) on the
                // compact-width results screen. With the default placement + inline
                // title those buttons were unreachable on iPhone (Session 162).
                // The prompt follows the engine: Meaning mode asks for a question, not for
                // keywords. `searchMode` is a stored property on an @Observable view model, so
                // flipping the mode picker re-evaluates this argument.
                .searchable(
                    text: $vm.keywords,
                    placement: searchFieldPlacement,
                    // Inside a held base the prompt says what to type and where it runs (#1577 lane 4).
                    prompt: vm.pinnedBase?.direction.fieldPrompt ?? vm.searchMode.fieldPrompt(
                        keywordPrompt: String(localized: "search.keywords.placeholder",
                                              defaultValue: "Keywords…"))
                )
                .searchFocused($searchFieldFocused)
                // Fire search on keyboard Return / iOS "Search" button, unless that search is under way (row L199).
                .onSubmit(of: .search) {
                    if !vm.isSearchingForTheSame { Task { await runSearch() } }
                }
                // Clearing the search bar resets results so the view returns to
                // the initial "enter keywords" prompt state.
                .onChange(of: vm.keywords) { _, newValue in
                    if newValue.isEmpty {
                        // #1577 lane 4: inside a held base the emptied field shows the base's rows again, and
                        // the base stays; leaving a browse's base empties the field itself.
                        guard !vm.fieldEmptiedInsideBase() else { return }
                        // A hand-off or a recalled search with no words empties the field itself, and the
                        // search it starts can be under way before this runs: it stands, with its screen
                        // (#1648, `SearchViewModel.isSearchingWithNoWords`).
                        guard !vm.isSearchingWithNoWords else { return }
                        endSearch()
                    }
                }
                // Active volume scope (e.g. the post-indexing "Search this volume"
                // handoff) is surfaced as a dismissible banner pinned above the
                // results. `.safeAreaInset` reserves no height when no scope is
                // active because `volumeScopeBanner` resolves to `EmptyView`.
                .safeAreaInset(edge: .top, spacing: 0) {
                    if !rowsScroll { scopeRows }
                }
                // macOS keeps the search actions in the inspector toolbar (where `.searchable` does
                // not suppress them). iOS uses the persistent `searchActionsBar` content row below —
                // an active `.searchable` field hides nav-bar trailing items, which made filters /
                // timeline / Save vanish over the results.
                .toolbar {
                    #if os(macOS)
                    ToolbarItem(placement: .confirmationAction) {
                        Button(String(localized: "search.done", defaultValue: "Done")) { dismiss() }
                    }
                    ToolbarItem(placement: .primaryAction) { filterButton }
                    ToolbarItem(placement: .primaryAction) { examineMenu }
                    ToolbarItem(placement: .primaryAction) { moreMenu }
                    #endif
                }
                #if os(iOS)
                .safeAreaInset(edge: .top, spacing: 0) {
                    if !rowsScroll { askingRows } else if vm.resultSelection.isSelecting { pinnedSelectionRows }
                }
                .background { pageRoomReader }
                .sheet(isPresented: $showSaveCorpusSheet) { saveCorpusSheet }
                // The facet sheet (R-1c). Medium and large detents per the design, so it can
                // be skimmed beside the results or opened fully to work through a long list.
                // **iPhone keeps the sheet; iPad gets a trailing inspector** (UI review F-12).
                // Faceting is an iterative loop — tap a year, watch the list narrow, tap a person,
                // back out one — and a sheet forces open→tap→dismiss per step while hiding the very
                // results it is narrowing. `FacetPanelView` was already written to be shared ("only
                // the container differs"), and the macOS window has shipped it in an inspector since
                // R-1c; this gives iPad the same container. The `!isPhone` guard matters: on compact
                // width SwiftUI presents an inspector AS a sheet, which would collide with this
                // view's other sheets — the same trap `DocumentView`'s rail documents.
                // IPH-3: the reader's own close — Done, or a swipe, which reaches the binding's setter —
                // applies what Years or Volumes has staged (`closeFacetPanelByHand()`).
                .sheet(isPresented: Binding(
                    get: { isPhone && showFacetSheet },
                    set: { isOpen in
                        guard isPhone else { return }
                        if isOpen { showFacetSheet = true } else if showFacetSheet { closeFacetPanelByHand() }
                    }
                )) {
                    NavigationStack {
                        facetPanel(dismissesOnApply: true)
                            .navigationTitle(String(localized: "search.facets.title",
                                                    defaultValue: "This result set"))
                            .toolbar {
                                ToolbarItem(placement: .confirmationAction) {
                                    Button(String(localized: "search.done", defaultValue: "Done")) {
                                        closeFacetPanelByHand()
                                    }
                                }
                            }
                    }
                    .presentationDetents([.medium, .large])
                }
                .inspector(isPresented: Binding(
                    get: { !isPhone && showFacetSheet },
                    set: { isOpen in
                        guard !isPhone else { return }
                        if isOpen {
                            showFacetSheet = true
                        } else if showFacetSheet {
                            // R6a (the Facets check): SwiftUI closes the inspector here as the window narrows, which
                            // is not the reader's close, so what is staged stays staged (``closesFacetsByHand``).
                            if closesFacetsByHand { closeFacetPanelByHand() } else { showFacetSheet = false }
                        }
                    }
                )) {
                    // No dismissal on apply: staying open beside the narrowing results is the
                    // entire point of the inspector container.
                    facetPanel(dismissesOnApply: false)
                        .inspectorColumnWidth(min: 280, ideal: 320, max: 420)
                }
                // Keyed on the live field so the expression updates as the researcher
                // types — the design's "a researcher learns NEAR by watching the
                // expression change". The controller debounces; a keystroke costs nothing
                // until typing settles. The search itself still runs only on submit.
                // The facet panel MUST be invalidated when the search changes. Without this
                // — which is how R-1c shipped — `load` early-returns on
                // `loadedSections.contains(section)` and `@State facetController` lives for
                // the tab's lifetime, so a section opened once was shown against every later
                // search: stale buckets beside a live match count. `narrowedFrom` was also
                // unreachable, because it is only promoted inside `invalidate`.
                //
                // Keyed on `executedSearchVersion`, which bumps once per *executed* search —
                // `keywords` changes while typing and would discard the panel mid-read.
                // The concordance is built for the page on screen, so it is rebuilt when the mode opens,
        // when the page turns, and when a new search replaces the results. `executedSearchVersion`
        // rather than `results` — it is bumped once per COMPLETED search, so this cannot fire against
        // a half-replaced set.
        .task(id: ConcordanceRebuildKey(mode: showConcordance, rows: vm.pagedResults,
                                        version: vm.executedSearchVersion)) {
            await rebuildConcordance()
        }
        // Keyed on the WINDOW too, and NOT on the page: a collocation reads the whole retained
        // result set, so paging changes nothing about it — rebuilding on page turn would rescan
        // thousands of documents to produce the identical ranking.
        .task(id: CollocationRebuildKey(mode: showCollocates, window: collocationWindow,
                                        version: vm.executedSearchVersion,
                                        language: LanguageAnalysisMonitor.shared.revision)) {
            await rebuildCollocation()
        }
        .onChange(of: vm.executedSearchVersion) { _, _ in
                    facetController.invalidate(signature: "ios-\(vm.executedSearchVersion)")
                }
                // Keyed on every part of the query the inspection reads, not the typed text alone: a
                // restored search's phrase, prefix and excluded terms join the parse, and Clear Filters
                // removes them without touching `keywords` (#1297 round 1, F7). macOS keys the same
                // refresh on `queryText` and `parametersVersion`.
                .task(id: vm.queryInspectorRefreshKey) {
                    await inspectorController.refresh(
                        parameters: vm.searchParameters,
                        service: appState.searchService,
                        indexedVolumeCount: appState.indexedVolumeIds.count)
                }
                #endif
                // Advanced filter sheet — iOS uses detents; macOS uses a fixed frame
                // declared inside SearchFilterView. Its closing, by Done or a swipe, runs the
                // search on screen again when the filters changed (IPS-1, `filterSheetDismissed()`).
                .sheet(isPresented: $vm.showFilterPanel, onDismiss: filterSheetDismissed) {
                    // iOS's filter sheet shares this view model, so its parameters ARE the
                    // search's — but pass them explicitly anyway, because macOS's do not.
                    SearchFilterView(vm: vm, searchMode: vm.searchMode, windowIsCompact: windowIsCompact,
                                     tagCountScope: vm.userTagCountScope, tagCountVersion: vm.executedSearchVersion)
                        .environment(appState)
                        .modelContainer(modelContext.container)
                }
                // Refresh the project's engaged-document set as the filter panel opens, so
                // the History scope reflects documents engaged since the tab was shown (#377
                // Phase 2a) — parity with the macOS Advanced panel, which reloads on open. The
                // panel's volume list is read again for the same reason (`reloadAvailableVolumes`).
                // The parameters are recorded first, so a scope those reads move under the list
                // on screen also runs it again when the sheet closes (IPS-1).
                .onChange(of: vm.showFilterPanel) { _, isOpen in
                    if isOpen {
                        vm.filterSheetOpened()
                        refreshEngagedKeys()
                        reloadAvailableVolumes()
                    }
                }
                // #1577 lane 2: a reading that is open when its door shuts goes back to the list. The
                // picker's own setter closes the readings on a switch; this is for rows that arrive
                // by another route while a reading is open, which would otherwise leave it behind a
                // dimmed control with no way back.
                .onChange(of: vm.offersReadings) { _, offered in
                    if !offered { readingSelection.wrappedValue = .list }
                }
                // Row L178: a reading chosen while a search runs has no first page to show.
                .onChange(of: activeReading) { _, reading in vm.readsAsAList = reading == .list }
                // A11Y-2: every finished search is announced, what it found, where #1577 lane 4 announced a
                // layer's alone; a failed one says its error, which a refused query sets with no search run.
                .modifier(SearchFinishAnnouncer(version: vm.executedSearchVersion, error: vm.searchError,
                                                finished: { announceFinishedSearch() }))
                .sheet(item: $saveSearchRequest) { request in
                    SaveSearchSheet(request: request) { name in
                        modelContext.insert(SavedSearch(name: name, parameters: request.parameters))
                    }
                }
                .sheet(isPresented: $showSavedSearches) {
                    SavedSearchesView { saved in
                        // A SavedSearch archives FTS parameters; running one IS a keyword
                        // search, whatever mode the picker showed (and its W-5 freshness
                        // watermark diffs against FTS counts, so it must never run semantic).
                        vm.searchMode = .keywords
                        // Inside the set it was saved in (row L195, the owner's answer 1037).
                        let gates = saved.gates(in: modelContext, indexedVolumeIds: appState.indexedVolumeIds)
                        vm.applyParameters(saved.searchParameters, savedSearch: saved.id, inside: gates.set, leavingOut: gates.leftOut)
                        Task {
                            await runSearch()
                            // W-5 (#266): stamp the run watermark after the search, from the saved
                            // search's own count, which is what its badge compares. Not the total on
                            // screen: a search saved outside any set runs inside the corpus applied, and a
                            // run a later search replaced leaves none (#1646, #1648).
                            await SavedSearchFreshnessEvaluator.recordRun(
                                of: saved, service: appState.searchService, people: appState.personMentionStore,
                                indexedVolumeCount: appState.indexedVolumeIds.count,
                                context: modelContext)
                        }
                    }
                    .modelContainer(modelContext.container)
                    // #338 step 2: publish this window's scene id into the sheet so
                    // SavedSearchesView's Word Cloud action targets THIS window (Finding 2).
                    .environment(\.sceneID, sceneID)
                }
                .sheet(isPresented: $showCitationLookup) {
                    // #752 (audit L-39): a sheet does not reliably inherit `\.sceneID`, so a
                    // document pushed inside this one read nil and its cross-references posted to
                    // `.anyWindow` — first-wins across every open iPad window. Its four sibling
                    // sheets already inject this; these two were the exceptions.
                    CitationLookupView()
                        .environment(\.sceneID, sceneID)
                }
                .sheet(isPresented: $showGlossaryLookup) {
                    // #265: same scene-id injection as its siblings — see the note above.
                    GlossaryLookupView()
                        .environment(\.sceneID, sceneID)
                }
                // iOS only, like the one action that sets the target (a result row's context-menu
                // Archival Neighbors…, inside `#if os(iOS)`): the Mac compiled this presenter with
                // nothing to present, and it was the one Mac `.sheet(` reaching
                // `ArchivalNeighborsSheet`, whose title sits at `.principal`, a placement #1377's
                // rule does not admit in a Mac sheet. The Mac opens Archival Neighbors as a window.
                #if os(iOS)
                .modifier(WholeCaptionSheet(caption: $wholeCaption))
                .sheet(item: $archivalNeighborsTarget) { key in
                    ArchivalNeighborsSheet(appState: appState, docKey: key)
                        .environment(appState)
                        // #338 step 4: address THIS window for the sheet's open-document action.
                        .environment(\.sceneID, sceneID)
                }
                // HCD-4: an empty library's Download Volumes…, the download browser Volumes & Storage holds.
                .sheet(isPresented: $showDownloadVolumes) {
                    DownloadVolumesSheet()
                        .environment(appState)
                }
                // #1576 lane 2: Add to Collection from a result row. iOS only for the same
                // reason: the actions that set the request are the row's, inside `#if os(iOS)`.
                // Lane 3: the outcome of a selection's add stays on screen, above the results.
                // Lane 5: Add Tags, whose outcome also goes to the rows, which show the new tag
                // at once.
                .bulkResultSheets($bulkRequest, indexingPipeline: appState.indexingPipeline,
                                  onAdded: { outcome, collection in
                    vm.recordCollectionAdd(
                        outcome, collectionName: CollectionEditorNaming.listName(savedName: collection.name))
                }, onTagged: { outcome, tagNames in
                    vm.recordTagAssign(outcome, tagNames: tagNames)
                })
                #endif
                .navigationDestination(for: DocumentBrowserEntry.self) { entry in
                    #if os(iOS)
                    // #377 Phase 5 follow-up: a document opened from Search results has the project's
                    // question under its title on a regular-width iPad (no-op elsewhere). The line over
                    // the results is the page's, not the document's.
                    // #751: keep the reading journey in the Search tab. A cross-reference used to
                    // switch to Browse and strand this document here, so Back unwound unrelated
                    // Browse history instead of returning to what the reader was reading. macOS
                    // never had this problem — it pushes onto the same window's stack.
                    DocumentView(entry: entry, onNavigateToDocument: pushInSearchStack)
                        .workingOnSubtitle()
                    #else
                    // #757 (L-42): a REAL binding, not `.constant([])`.
                    //
                    // Dead today — `MainTabView` is SearchView's only instantiation site and is
                    // iOS-only — but armed: `.constant([])` is the exact defect the Citation Lookup
                    // window (#239) and Chronology (D1) were rebuilt to remove, because
                    // MacDocumentView's navigation appends into a constant are silently dropped,
                    // killing cross-reference taps and prev/next with no symptom. `vm.navigationPath`
                    // exists on both platforms, so the correct binding costs nothing and the trap
                    // cannot spring if this view is ever reused on macOS.
                    MacDocumentView(entry: entry,
                                    navigationPath: $vm.navigationPath,
                                    highlightCoordinator: HighlightCoordinator(),
                                    // Constant, since this stack draws no title from what its documents name
                                    // themselves (L165). A window that does needs a binding of its own.
                                    documentsRead: .constant([:]))
                    #endif
                }
        }
        #if os(macOS)
        .frame(minWidth: 680, minHeight: 520)
        #endif
        // The rollup table is renumbered from 1 on every rebuild, so a person filter that is on
        // screen when someone merges two identities starts filtering to whoever now occupies that
        // slot (#747). Re-resolve through the durable anchor, and re-run only if it actually moved.
        .onChange(of: appState.personRollupGeneration) { _, _ in
            Task { await rebindPersonFilter() }
        }
        // A dropped person filter changes the result set, so it is announced rather than left for
        // the user to notice that a chip is missing (#747). Rare by construction: it fires only
        // when the anchor's volume has left the index.
        .alert(String(localized: "search.person.filterDropped.title",
                      defaultValue: "Person filter cleared"),
               isPresented: Binding(get: { vm.droppedPersonFilterNotice != nil },
                                    set: { if !$0 { vm.droppedPersonFilterNotice = nil } })) {
            Button(String(localized: "common.ok", defaultValue: "OK"), role: .cancel) {}
        } message: {
            Text(vm.droppedPersonFilterNotice ?? "")
        }

        .task {
            vm.availableUserTags = orderedUserTags
            // Load the volume/subseries picker options before applying any incoming
            // parameters so `applyParameters` can reconstruct the subseries selection
            // from a flat `volumeIds` scope (see `SearchViewModel.reconstructScope`).
            reloadAvailableVolumes()
            if let params = initialParameters {
                vm.applyParameters(params)
            }
            applyActiveProject()
            // Consume a handoff that was already pending when this tab first
            // appeared (e.g. the user opened Analytics, tapped "open matching
            // documents", and the Search tab is being created for the first time).
            consumePendingSearch()
        }
        // Keep the filter panel's tag chips current: when SwiftData reports a tag
        // added/removed/renamed (on this device or via CloudKit), feed the fresh
        // list into the view model so chips update live (#188-D). Keyed on each tag's id
        // AND name, in the reader's order: the name so a rename propagates (an array of
        // `@Model` objects compares by persistent identity, which a rename does not
        // change), and the order so a reorder in Settings or a note picker does (#1275).
        .onChange(of: orderedUserTags.map { "\($0.id.uuidString)|\($0.name)" }) { _, _ in
            vm.availableUserTags = orderedUserTags
        }
        // Which tags there are, once the store holds them all, so that a filter by one that was deleted says so (L174).
        .onChange(of: appState.settledTagIds(liveUserTags), initial: true) { _, ids in
            vm.settledTagIds = ids
        }
        // And its volume list current: the set changes while this tab is on screen, the first time
        // at launch, when the boot's read of the index lands (`reloadAvailableVolumes`).
        .onChange(of: appState.indexedVolumeIds) { _, _ in
            reloadAvailableVolumes()
        }
        // Consume handoffs that arrive while the Search tab is already alive —
        // `AppState.pendingSearch` is set by Corpus Analytics, "Find all mentions",
        // and the indexing banners, which also switch `activeTab` to `.search`.
        // Before Session 162 nothing on iOS read `pendingSearch`, so every one of
        // those handoffs silently did nothing.
        .onChange(of: appState.pendingSearch) { _, params in
            if params != nil { consumePendingSearch() }
        }
        #if os(iOS)
        // #1299: the Search Tips sheet and the Find menu's request for it, as ONE modifier. On this chain rather than
        // the actions bar so the sheet also opens over a document pushed from the results; one `.modifier` rather than
        // three because this chain is at the type-checker's limit (see `rebindPersonFilter`).
        .modifier(SearchTipsPresenter(isPresented: $showSearchTips,
                                      searchMode: vm.searchMode,
                                      pendingRequest: appState.pendingSearchTips,
                                      consume: consumePendingSearchTips))
        .modifier(SearchFieldRequest(pending: appState.pendingSearchField, consume: consumePendingSearchField))
        #endif
        // Re-apply project context when the active project changes: refresh the date
        // defaults and the engaged-document set that backs the History search scope
        // (#377 Phase 2). Resets the scope to `.off` so a prior selection can't silently
        // gate results to a different project's history.
        .onChange(of: appState.activeProjectId) { _, _ in
            applyActiveProject()
        }
    }

    // MARK: - Running a Search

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

    /// Runs the current query and records it in the research trail (Wave R-4).
    ///
    /// **Every** search entry point in this view must call this rather than `vm.search()`
    /// directly — the keyboard Return, the Saved Searches sheet, an incoming `pendingSearch`
    /// hand-off, clearing the volume scope, and tapping a tag chip on a result row. A bare
    /// `vm.search()` would run the search but leave no `SearchHistoryEntry`, which is the
    /// failure this indirection exists to prevent; `ResearchLoggingGateTests`
    /// `iOSSearchEntryPointsRouteThroughTheRecorder` fails if one reappears.
    ///
    /// `recordSearchHistory` applies its own skip conditions (logging off, empty query,
    /// errored search, or a filter/scope-only re-run of the same query), so calling it after
    /// every execution is correct — the last two entry points above are re-runs by nature.
    /// A search that a later one replaced is not recorded at all, since nothing it found reached
    /// the screen (#1648).
    private func runSearch() async {
        // Row L200 (#2388): the strip takes its place as the search is sent, so that the results arrive under it.
        inspectorController.searchSent(parameters: vm.searchParameters, service: appState.searchService,
                                       indexedVolumeCount: appState.indexedVolumeIds.count)
        vm.semanticBackend = makeSemanticBackend()
        vm.personMentionStore = appState.personMentionStore
        vm.readsAsAList = activeReading == .list
        // A search a later one replaced records nothing: its rows never reached the screen (#1648).
        guard await vm.search() else { return }
        vm.recordSearchHistory(projectId: appState.activeProjectId,
                               indexedVolumeCount: appState.indexedVolumeIds.count,
                               in: modelContext)
    }

    /// Takes the search off the screen, which goes back to its prompt, and the facet panel with it
    /// (#1758): the panel described the search's whole match, and there is none. Its narrowings go
    /// too (`SearchViewModel.endSearchOnScreen()`).
    ///
    /// Before #1758 the panel stayed open over the prompt on iPad, reading "Describing this result set —
    /// total unavailable" over the old match's rows, and nothing on the binoculars menu closed it, which
    /// is dimmed while there are no results.
    private func endSearch() {
        vm.endSearchOnScreen()
        showFacetSheet = false
        facetController.clear()
    }

    /// Why a finished search found nothing because of the library, or `nil` when the search's own words and filters
    /// are what found nothing (HCD-4): no volume is indexed, and the run left no Meaning matches beyond the library or
    /// need for the search model, each of which its own state says.
    ///
    /// While volumes are downloading or being indexed the reason is `.preparing`, so the notice does not say the
    /// device has none while the queue banner counts them; and until the launch has read the indexed set, there is
    /// none (`AppState.hasReadIndexedVolumeIds`).
    private var emptyLibraryReason: EmptyLibraryNotice.Reason? {
        guard vm.hasSearched, vm.results.isEmpty, vm.searchError == nil, vm.pinnedBase == nil,
              vm.beyondLibraryHits.isEmpty, !vm.semanticNeedsModel, appState.hasReadIndexedVolumeIds
        else { return nil }
        return EmptyLibraryNotice.reason(
            indexedVolumeCount: appState.indexedVolumeIds.count,
            isPreparing: !appState.downloadQueue.isEmpty || appState.indexingBatch != nil)
    }

    /// Where an empty library's **Download Volumes…** goes (HCD-4): the download browser, in a sheet. `nil` on the
    /// Mac, whose Search window is `SearchSheet`.
    private var downloadVolumesAction: (() -> Void)? {
        #if os(iOS)
        return { showDownloadVolumes = true }
        #else
        return nil
        #endif
    }

    /// Says to VoiceOver what a finished search found (the review's A11Y-2): the results header's words, or the
    /// empty-library notice's headline (`SearchFinishAnnouncement`). A failed search says its error instead, from the
    /// error's own observer.
    ///
    /// Nothing is said while another search is under way: it replaced this one, as the second of a swap's two
    /// searches replaces the first, and says what it found when it finishes.
    private func announceFinishedSearch() {
        guard !vm.isSearching, vm.searchError == nil else { return }
        AccessibilityNotification.Announcement(
            SearchFinishAnnouncement.text(header: resultSetScope.headerDescription,
                                          rowsFound: vm.results.count,
                                          beyondLibrary: vm.beyondLibraryHits.count,
                                          needsModel: vm.semanticNeedsModel,
                                          emptyLibrary: emptyLibraryReason)).post()
    }

    /// What the Filters sheet's closing does, by Done or by a swipe (IPS-1): the search on screen runs
    /// again when the filters changed, or ends when they took away the last thing to search, by
    /// ``removeNarrowing(_:)``'s rule (`SearchViewModel.filterSheetClosed()`).
    ///
    /// Until the review's IPS-1 the sheet's Done only closed it. The *Narrowed by* chips, the scope
    /// banners and the filled filter glyph, which read the filters as they are edited, then described a
    /// narrowing the list on screen did not have, and the manual told the reader to submit the search
    /// again by hand.
    private func filterSheetDismissed() {
        switch vm.filterSheetClosed() {
        case .runAgain:
            Task { await runSearch() }
        case .endSearch:
            endSearch()
        case .nothing:
            break
        }
    }

    /// Takes away one *Narrowed by* chip, and runs the search again when there is still something to
    /// search (#1758). With nothing left, a search on screen ends (``endSearch()``), and the prompt
    /// stays as it is: run, the search failed with "Enter a keyword, phrase, or prefix to search."
    private func removeNarrowing(_ id: String) {
        vm.clearNarrowing(id)
        runWhatIsLeft()
    }

    /// Runs the search a filter has just been taken from, or takes it off the screen where nothing is left of it.
    private func runWhatIsLeft() {
        // Inside a held list an empty field shows the list's own rows (`SearchViewModel.search()`).
        if vm.pinnedBase != nil || vm.hasRunnableQuery(in: vm.searchMode) {
            Task { await runSearch() }
        } else if vm.hasSearched {
            endSearch()
        }
    }

    // MARK: - Search within these results (#1577 lane 4)

    /// The way the More menu's layer command will run, for its title: the way a layer over the rows on screen would
    /// take, or the held base's, or the engine's other way while there are no rows to hold.
    private var layerMenuDirection: SearchLayerDirection {
        vm.layerDirection(meaningAvailable: appState.semanticQuerySearcher != nil)
            ?? SearchLayerDirection.starting(over: vm.executedRoute)
            ?? vm.pinnedBase?.direction
            ?? (vm.searchMode == .meaning ? .wordsInMatches : .rankByMeaning)
    }

    /// Holds the list on screen as a base, hands the field the keyboard and says so to VoiceOver. A reading or the facet
    /// panel open over the list is closed: the field's engine changes, as a switch of the picker changes it.
    private func holdBase() {
        guard let base = vm.holdBase(meaningAvailable: appState.semanticQuerySearcher != nil) else { return }
        readingSelection.wrappedValue = .list
        showFacetSheet = false
        searchFieldFocused = true
        AccessibilityNotification.Announcement(base.accessibilityLabel).post()
    }

    /// Leaves the held base: its rows and figures come back with no search, and VoiceOver hears it.
    private func leaveBase() {
        vm.leaveBase()
        readingSelection.wrappedValue = .list
        showFacetSheet = false
        AccessibilityNotification.Announcement(SearchLayerCopy.leftAnnouncement).post()
    }

    /// Swaps the held list and the search inside it (#1577 lane 7): the row's Swap. The view model runs the two searches
    /// of the other order (`SearchViewModel.swapLayer(meaningAvailable:recording:)`), and each is recorded in the trail
    /// as ``runSearch()`` records a search. VoiceOver hears what the swap will do as it starts, and the new layer's
    /// header as it finishes. A reading or the facet panel open over the list goes back to the list: the field's engine
    /// changes, as holding a list changes it.
    private func swapLayer() async {
        guard !vm.isSearching, let swap = vm.layerSwap else { return }
        vm.semanticBackend = makeSemanticBackend()
        vm.personMentionStore = appState.personMentionStore
        readingSelection.wrappedValue = .list
        showFacetSheet = false
        AccessibilityNotification.Announcement(SearchLayerCopy.swapHelp(swap)).post()
        await vm.swapLayer(meaningAvailable: appState.semanticQuerySearcher != nil) {
            vm.recordSearchHistory(projectId: appState.activeProjectId,
                                   indexedVolumeCount: appState.indexedVolumeIds.count,
                                   in: modelContext)
        }
    }

    /// What a layer that found nothing shows (#1577 lane 4): the header's own sentence, which says what it looked in,
    /// and the ways on.
    private func layerEmptyState(_ base: PinnedResultBase) -> some View {
        let wordsInMatches = base.direction == .wordsInMatches
        return SearchLayerEmptyState(
            statement: wordsInMatches
                ? resultSetScope.headerDescription
                : SearchLayerEmptyState.rankedStatement(route: resultSetScope.route, disclosure: vm.semanticDisclosure),
            searchLibraryTitle: wordsInMatches ? SearchLayerEmptyState.searchLibraryTitle : nil,
            backTitle: base.backTitle,
            searchLibrary: {
                vm.leaveBaseKeepingTheWords()
                Task { await runSearch() }
            },
            back: { leaveBase() })
    }

    /// Re-resolves the person filter after a rollup rebuild, re-running only if it moved (#747).
    ///
    /// Extracted from the `.onChange` closure rather than inlined: the body chain is already at the
    /// type-checker's limit, and an inline `Task` there tipped it over.
    ///
    /// Routes through `runSearch()` like every other iOS entry point, so the re-run is recorded —
    /// `recordSearchHistory` de-duplicates a same-query re-run, so this mints no spurious row.
    private func rebindPersonFilter() async {
        guard await vm.refreshPersonRollupBinding(using: appState.personMentionStore) else { return }
        // The binding is refreshed either way. A search is run again only when one is on screen: after
        // a mode switch cleared a browse (#1597) the Meaning engine has no question to run.
        guard vm.hasSearched else { return }
        await runSearch()
    }

    /// Loads the active project's search context into the view model: date defaults,
    /// the project name (for the scope picker's label), and the engaged
    /// `"volumeId/documentId"` set that the History scope gates on (#377 Phase 2).
    /// Clears everything and resets the scope in Global Context.
    private func applyActiveProject() {
        guard let pid = appState.activeProjectId else {
            vm.projectScope = .off
            vm.projectOnlyNew = false
            refreshEngagedKeys()
            return
        }
        let descriptor = FetchDescriptor<Project>(
            predicate: #Predicate { $0.id == pid }
        )
        let project = try? modelContext.fetch(descriptor).first
        vm.applyProjectDefaults(project)
        vm.projectScope = .off
        vm.projectOnlyNew = false
        refreshEngagedKeys()
    }

    /// Reloads the active project's engaged-document set (+ display name) into the VM
    /// **without** touching the current scope selection (#377 Phase 2a). Called on active-
    /// project change (via `applyActiveProject`) and whenever the filter panel opens, so the
    /// History scope reflects documents engaged since the Search tab was first shown — the
    /// macOS panel already reloads on every open; this gives iOS the same freshness. Keys are
    /// sorted so the set has a stable order.
    private func refreshEngagedKeys() {
        guard let pid = appState.activeProjectId else {
            vm.projectEngagedDocumentKeys = []
            vm.projectFocusVolumeIds = []
            vm.projectScopeName = nil
            return
        }
        let descriptor = FetchDescriptor<Project>(predicate: #Predicate { $0.id == pid })
        let project = try? modelContext.fetch(descriptor).first
        vm.projectScopeName = project?.name
        // Focus volumes resolve from the project's subjects via the bundled profiles — an
        // in-memory lookup, so it's set synchronously (#377 Phase 2b).
        vm.projectFocusVolumeIds = SearchViewModel.focusVolumeIds(for: project)
        // Compute the engaged set off the main thread so a large library never freezes the
        // UI when the filter panel opens or the project changes (#377 Phase 2a fix).
        let container = modelContext.container
        Task {
            let keys = await ProjectEngagedDocuments.keys(forProject: pid, container: container)
            vm.projectEngagedDocumentKeys = keys.sorted()
        }
    }

    /// Fills the filter panel's volume list (`SearchViewModel.availableVolumes`) from the volumes
    /// the index holds now.
    ///
    /// Called when the tab appears, when the panel opens, and whenever `appState.indexedVolumeIds`
    /// changes. Until 2026-10-15 it was called only when the tab appeared, and the set is not final
    /// then: boot publishes the search service and reads the set from the index afterwards, in a
    /// task of its own, so a Search tab the app opens on can appear first. Measured on an iPhone 17
    /// simulator (iOS 27.0) whose restored window opens on Search: the tab read the set while it
    /// was empty, and boot's read of it began a second later. With an empty list Filters draws
    /// none of the four groups it gates (My Working Corpora, My Volume Scopes, By Subject and Limit
    /// to Volumes), and nothing read the list again until the tab next appeared. A volume indexed
    /// while the tab was on screen was missing in the same way, from the pickers and from a
    /// selected subseries' scope (`SearchViewModel.effectiveVolumeIds`). The macOS panel reads the
    /// list each time it opens (`MacSearchViewModel.syncToFilterVM`).
    private func reloadAvailableVolumes() {
        vm.loadAvailableVolumes(
            allEntries: appState.manifestStore.catalogueEntries,
            indexedIds: appState.indexedVolumeIds
        )
    }


    /// Placement for the `.searchable` field — a pinned drawer on iOS so the
    /// nav-bar toolbar stays reachable (see the `.searchable` call site), and the
    /// system default on macOS where the field lives in the inspector toolbar.
    private var searchFieldPlacement: SearchFieldPlacement {
        #if os(iOS)
        // On a phone on its side the title makes way as the page scrolls, and the field takes its place and stays (row L200, #2365).
        fieldIsOnItsSide ? .toolbarPrincipal : .navigationBarDrawer(displayMode: .always)
        #else
        .automatic
        #endif
    }

    #if os(iOS)
    /// What the bar is told it's for. With the field in the title's place it puts the title at the left, and it leaves it there
    /// when the phone is upright again unless it's told what it is (row L200).
    private var barRole: ToolbarRole { isPhone && !fieldIsOnItsSide ? .navigationStack : .automatic }
    #endif

    /// Applies and runs a `pendingSearch` handoff, then clears it so it fires once.
    ///
    /// Runs the search immediately when the parameters carry a positive
    /// constraint (keywords/phrase/prefix, or a person filter) so the user lands
    /// on results rather than a pre-filled-but-unexecuted form. A volume-only
    /// snapshot ("Search this volume") has no executable FTS term, so it just
    /// applies the volume scope — surfaced as the dismissible `volumeScopeBanner`
    /// — and waits for the user to type a query that will be scoped to it.
    /// Follows a cross-reference or page-turn inside the Search tab's own stack (#751).
    private func pushInSearchStack(_ entry: DocumentBrowserEntry, _ jump: DocumentJump) {
        jump.apply(to: &vm.navigationPath, appending: entry)
    }

    private func consumePendingSearch() {
        // #338 step 5: consume only a search hand-off addressed to THIS window (or the `.anyWindow`
        // wildcard), so the query runs in the window it was triggered from, coupled to the tab switch.
        guard let sceneID,
              let search = appState.consumeHandoff(\.pendingSearch, for: sceneID, orAnyWindow: true) else { return }
        // Pop to the result list first (#750 / audit H-4, M-29). The hand-off replaces the query,
        // every filter, and the results — but `applyParameters` never touched `navigationPath`, so
        // a document the user had pushed from an EARLIER search stayed on top while the new search
        // ran invisibly beneath it. Tapping "Find all mentions" looked like it had opened the wrong
        // document, and the results were only reachable via Back.
        //
        // Unconditional: the pushed document belongs to the query being replaced, so keeping it
        // would leave the stack describing a search that no longer exists.
        vm.navigationPath.removeAll()
        // Anything the service will execute, this has to be willing to start: the rule is
        // `SearchParameters.namesASearchToRun`, written out here until #1596 (it was the fifth
        // enumeration of one rule, and missed subject-only hand-offs until #1022). A hand-off it
        // admits also sets the picker to Keywords, since its parameters are the keyword engine's. A question from
        // the log goes to Meaning, once there is an engine to ask: for a moment after launch there isn't, nor a picker, and
        // its words are looked for then, as every row's were (row L194).
        if vm.applyHandoff(search.parameters, savedSearch: search.savedSearch, inside: search.set, leavingOut: search.leftOut,
                           asQuestion: search.isQuestion && appState.semanticQuerySearcher != nil) {
            Task { await runSearch() }
        }
    }

    #if os(iOS)
    /// Opens Search Tips for a request from the iPadOS Find menu (#1299), once.
    ///
    /// Consumed the way `consumePendingSearch()` consumes a query — addressed to this window or to `.anyWindow`, and
    /// cleared as it is read, so of several windows' Search tabs exactly one opens the sheet. `SearchTipsPresenter`
    /// calls this only while this view is on screen, so the sheet is never asked to present from a hidden tab.
    private func consumePendingSearchTips() {
        guard let sceneID,
              appState.consumeHandoff(\.pendingSearchTips, for: sceneID, orAnyWindow: true) != nil else { return }
        showSearchTips = true
    }

    /// Goes back to the results and puts the cursor in the field, after whatever it holds, for the Find menu's Search (⌥⌘F; row
    /// L196, #2418), once. It's read as a request for the tips is, so of several windows' Search tabs one takes it.
    ///
    /// A menu's key works under a sheet too. So while another screen is over this one, such as a note being written about the
    /// document beneath it, the document stays, and the note with it.
    ///
    /// - Parameter window: The window this view is in.
    private func consumePendingSearchField(in window: WindowCover) {
        guard let sceneID,
              appState.consumeHandoff(\.pendingSearchField, for: sceneID, orAnyWindow: true) != nil else { return }
        Task { @MainActor in
            // The field takes the cursor once it's on the screen, and a tab just chosen or a document just left isn't there at
            // once. SwiftUI sets the state back where the field didn't take it, so it's asked again, for two seconds at most.
            for _ in 0..<20 {
                if !window.isCovered {
                    vm.navigationPath.removeAll()
                    if searchFieldFocused { return }
                    searchFieldFocused = true
                }
                try? await Task.sleep(for: .milliseconds(100))
            }
        }
    }
    #endif

    // MARK: - Search Action Controls

    /// Opens the filters, for *Filter* and for its hit twin.
    private func showFilters() { vm.showFilterPanel = true }

    /// Filter toggle — shared by the macOS nav-bar toolbar and the iOS `searchActionsBar`.
    @ViewBuilder
    private var filterButton: some View {
        Button(action: showFilters) {
            Image(systemName: vm.hasActiveFilters
                  ? "line.3.horizontal.decrease.circle.fill"
                  : "line.3.horizontal.decrease.circle")
        }
        .controlHelp(
            String(localized: "search.filters.toggle.a11y", defaultValue: "Toggle filters"),
            detail: String(localized: "search.filters.toggle.help",
                           defaultValue: "Filter results by volume, date range, document type, or tags"),
            systemImage: "line.3.horizontal.decrease.circle"
        )
    }

    /// Which set this screen is showing: `SearchViewModel.resultSetScope`, which composes it from
    /// what the run recorded with the rows. It was composed here until #1584, from the keyword
    /// ceiling as a constant and from the picker, and both were wrong for a browse.
    private var resultSetScope: ResultSetScope { vm.resultSetScope }

    /// The active reading, derived from the three flags the body and rebuild keys still read.
    ///
    /// The precedence order mirrors the `else if` chain in `resultsReading` exactly. If the two ever
    /// disagree, the control would name one reading while the screen showed another.
    private var activeReading: ResultReading {
        ResultReading.active(timeline: showTimeline,
                             concordance: showConcordance,
                             collocates: showCollocates)
    }

    /// A single-selection projection over the three flags, so the menu can host a `Picker`.
    ///
    /// The setter assigns all three unconditionally rather than toggling, which is what makes the
    /// exclusivity structural: there is no assignment that can leave two readings on.
    private var readingSelection: Binding<ResultReading> {
        Binding(
            get: { activeReading },
            set: { selected in
                let flags = selected.flags
                showTimeline = flags.timeline
                showConcordance = flags.concordance
                showCollocates = flags.collocates
            }
        )
    }

    /// The Examine menu's items, drawn by the menu and by its hit twin (`menuHitTwin`, IPH-5).
    ///
    /// An item's second line is a `Text` beside its `Label`. Until row L169 the lines here and in More were a second
    /// `Text` inside the label's title, and iOS 26 and 27 drew none of them (`MenuSecondLineAuditTests`).
    @ViewBuilder
    private var examineMenuItems: some View {
        Picker(String(localized: "search.mode.picker", defaultValue: "Read as"),
               selection: readingSelection) {
            ForEach(ResultReading.allCases) { reading in
                // An option is one view, and a `Button` is the one that keeps a second line beside its label. The picker
                // answers the tap (iOS 26.5, 27.0 and 27.2); the button sets the same reading, should a later one ask it.
                Button {
                    readingSelection.wrappedValue = reading
                } label: {
                    Label(reading.title, systemImage: reading.systemImage)
                    if let denominator = reading.denominatorDescription {
                        Text(denominator)
                    }
                }
                .tag(reading)
            }
        }
        .pickerStyle(.inline)
        .disabled(vm.results.isEmpty || !vm.offersReadings)

        Divider()

        // Closing the panel from here is the reader's own close, so it applies what is staged (IPH-3).
        Toggle(isOn: Binding(get: { showFacetSheet },
                             set: { isOn in
                                 if isOn { showFacetSheet = true } else { closeFacetPanelByHand() }
                             })) {
            Label(String(localized: "search.mode.facets", defaultValue: "Facets"),
                  systemImage: "chart.bar.doc.horizontal")
            // Only a keyword match has a whole match to read. Over a list, a Meaning list's, a ranking's or the
            // words found inside a Meaning list, Facets describes the list itself, as the panel's heading says, so
            // the line is left out there (L151, the owner's answer 644).
            if !vm.executedRoute.facetsDescribeTheList {
                Text(ResultReading.facetsDenominatorDescription)
            }
        }
        // Opened over any rows (L151); closed whatever the rows.
        .disabled(!examineOffered && !showFacetSheet)
    }

    /// The actions-bar control for examining the result set as a whole (R-1c, R-3b, S-2, M-1).
    ///
    /// ## Why binoculars, and not a chart
    /// This menu once held Timeline and Facets and was labelled `chart.bar` — the glyph of one of
    /// its own children. Three readings later only Timeline produces a chart, so the icon promised
    /// a picture the other three do not deliver, and named the container after a single child. No
    /// symbol depicts "timeline + concordance + collocates + facets" because they share no picture;
    /// binoculars is chosen for being *about surveying what is already in front of you* while
    /// colliding with nothing — the app's optical vocabulary is otherwise `magnifyingglass`
    /// (search) and `eye` (visibility), and neither is this.
    ///
    /// ## Why the readings are a `Picker`
    /// See ``ResultReading``. The three were `Button`s that toggled `Bool`s and showed a checkmark
    /// in place of their icon, which VoiceOver could not read.
    ///
    /// Facets sits below the divider because it is not a reading: it opens a sheet over the
    /// results rather than replacing them, and it is the one item measured against the whole match
    /// rather than the retained set, or, over a Meaning list or a ranking, against the list itself.
    ///
    /// Facets is a toggle, checked while the panel is open, so the menu closes the panel it opened
    /// (#1758): on iPad the panel is an inspector beside the results, with no Done of its own, and
    /// until #1758 only a Keywords ⇄ Meaning switch closed it. The menu stays enabled while the panel
    /// is open, so the panel can be closed when no rows are left.
    ///
    /// The menu is offered over any rows, since Facets describes any list (L151, the owner's answer 616): over a
    /// Meaning list or a ranking *Read as* is off, by its own door, and Facets opens, as on the Mac.
    @ViewBuilder
    private var examineMenu: some View {
        Menu {
            examineMenuItems
        } label: {
            Image(systemName: activeReading == .list ? "binoculars" : "binoculars.fill")
                .minimumHitTarget()
        }
        // #597 Phase 1. Anchored on the menu LABEL: `.popoverTip` cannot attach to a Button inside
        // a Menu's content, because a menu row is not a popover host — which is also why the tip's
        // copy names all four readings rather than pointing at one.
        .popoverTip(ExamineResultsTip())
        .controlHelp(
            String(localized: "search.mode.a11y", defaultValue: "Examine these results"),
            // .v2: the enumeration read as complete and was missing Subjects (#308).
            detail: String(localized: "search.mode.help.v2",
                           defaultValue: "Read your results as a timeline, as your search term in context, or as the words that occur near it, or break them down by year, volume, person, document type, archival provenance, and subject."),
            // The Large Content Viewer HUD is driven by this SEPARATE literal. Left behind, a
            // low-vision user would keep seeing chart.bar after the visible glyph had moved.
            systemImage: "binoculars"
        )
        // The control had no value at all: with a reading active, the whole results region is
        // replaced while nothing announces which control did it.
        .accessibilityValue(activeReading.title)
        // Offered over any rows, for Facets (L151). Every reading in it reads the words a keyword match
        // found, so *Read as* keeps the view model's door: the field's engine is Keywords and the rows on
        // screen are a keyword match's own (#1577 lane 2). A reading that is open when that door shuts is
        // closed with it, in `body`. Open while the facet panel is, whose toggle closes it (#1758).
        .disabled(!examineOffered && !showFacetSheet)
    }

    /// Whether the binoculars menu is offered over the rows on screen: whenever there are rows (L151).
    ///
    /// Facets describes any list: a keyword match in the index, and a Meaning list's or a ranking's own rows
    /// (`ExecutedSearchRoute.facetsDescribeTheList`), as on the Mac, whose Facets button asks only for results. Until
    /// L151 this gate also asked for the readings' door, so over a Meaning list the whole menu was off, and Facets with
    /// it. The readings keep that door themselves: *Read as* is off over a Meaning list or a ranking
    /// (`SearchViewModel.offersReadings`, #1577 lane 2).
    private var examineOffered: Bool {
        !vm.results.isEmpty
    }

    #if os(iOS)
    /// Turns Checklist Mode on or off, for its button and for the button's hit twin.
    private func switchChecklist() { vm.setChecklistMode(!vm.checklistMode) }

    /// Checklist-review toggle (#189-D), promoted to a first-class, self-labeling control in the
    /// iOS `searchActionsBar` (#218) so it's discoverable without opening the overflow menu.
    /// Tints when active. Disabled until a search returns results, but — like the macOS control —
    /// stays enabled once results exist even in the all-reviewed state (gated on raw `results`,
    /// not `displayedResults`), so the user can always turn it back off. iOS-only: its sole call
    /// site (`searchActionsBar`) is `#if os(iOS)`; the macOS `SearchView` surface keeps the
    /// overflow-menu toggle.
    @ViewBuilder
    private var checklistButton: some View {
        Button(action: switchChecklist) { checklistGlyph }
        .controlHelp(
            String(localized: "search.checklist.toggle", defaultValue: "Checklist Mode"),
            detail: vm.checklistMode
                ? String(localized: "search.checklist.off.help",
                         defaultValue: "Turn off Checklist Mode and show every result")
                : String(localized: "search.checklist.on.help",
                         defaultValue: "Checklist review mode — hide results as you review them"),
            systemImage: "checklist"
        )
        .accessibilityValue(vm.checklistMode
                            ? String(localized: "search.checklist.state.on", defaultValue: "On")
                            : String(localized: "search.checklist.state.off", defaultValue: "Off"))
        .disabled(vm.results.isEmpty)
    }

    /// The Checklist button's glyph. Its colors say whether the mode is on, and would hide that the button is off: with no list
    /// to check it takes none, and the system grays it, as it does the glyphs beside it (row L178).
    @ViewBuilder
    private var checklistGlyph: some View {
        if vm.results.isEmpty {
            Image(systemName: "checklist")
        } else {
            Image(systemName: "checklist")
                .foregroundStyle(vm.checklistMode ? Color.accentColor : Color.primary)
        }
    }
    #endif

    /// The More menu's items, drawn by the menu and by its hit twin (`menuHitTwin`, IPH-5).
    @ViewBuilder
    private var moreMenuItems: some View {
        Button {
            saveSearchRequest = SaveSearchRequest(words: vm.keywords, parameters: vm.parametersToSave(in: modelContext))
        } label: {
            Label(String(localized: "search.saveSearch.a11y", defaultValue: "Save this search"),
                  systemImage: "bookmark")
            // #1577 lane 4: a layered search is not saved (the owner's decision 4). Its gate would be
            // stored and dropped on recall, and a smart collection honours it, so one saved layered
            // search would give two result sets. What stands under the name says so in one sentence, since a
            // menu cuts more than three lines of type there; the durable form is the next item.
            if vm.pinnedBase != nil {
                Text(SearchLayerCopy.saveSearchUnavailableInMenu)
            }
        }
        .disabled(!vm.hasSearched || vm.pinnedBase != nil)
        // Saving the RESULTS is the sibling of saving the QUERY, which is why it lives here
        // and not among the readings. Every other item in the examine menu re-presents the set
        // and leaves nothing behind; this one writes a CloudKit-synced `WorkingCorpus` whose
        // consumer is a different control on a different surface. It also carried the only
        // second enablement rule in that menu — `displayedResults`, where the readings gate on
        // `results` — which is a further sign it was never the same kind of thing.
        Button {
            showSaveCorpusSheet = true
        } label: {
            Label(String(localized: "search.corpus.save", defaultValue: "Save as Working Corpus…"),
                  systemImage: "tray.full")
        }
        // Nor while a search runs (row L178): the rows it would save are the last search's, which are not on screen.
        .disabled(vm.displayedResults.isEmpty || vm.isSearching)
        #if os(iOS)
        // #1576 lane 3: selection, after the two save items, which
        // `ExamineMenuAuditTests.saveLivesInMoreMenu` keeps adjacent. The list reading only:
        // the other readings have no rows to pick. And not under an error, which is drawn in
        // the rows' place while `results` may still hold them, nor while a search runs (#1683).
        Button {
            vm.beginSelecting()
        } label: {
            Label(ResultSelectionCopy.selectResults, systemImage: "checkmark.circle")
        }
        .disabled(vm.displayedResults.isEmpty || activeReading != .list || vm.searchError != nil
                  || vm.isSearching)
        #endif
        #if os(iOS)
        // #1577 lane 4: Search Within These Results, after Select Results, and titled by what it will
        // do: words found in a Meaning list, or a keyword list or browse ranked by a question. Not
        // before it: at AX5 an iPhone SE's menu shows three items and scrolls to the rest, and
        // Select Results keeps its place among them (`ResultSelectionBarFitTests`).
        Button {
            holdBase()
        } label: {
            Label(layerMenuDirection.startTitle,
                  systemImage: layerMenuDirection == .rankByMeaning ? SemanticGlyph.feature : "text.magnifyingglass")
        }
        .disabled(vm.layerDirection(meaningAvailable: appState.semanticQuerySearcher != nil) == nil)
        #endif
        Button {
            showSavedSearches = true
        } label: {
            Label(String(localized: "search.savedSearches.a11y", defaultValue: "Saved searches"),
                  systemImage: "bookmark.fill")
        }
        Button {
            showCitationLookup = true
        } label: {
            Label(String(localized: "search.citationLookup.a11y", defaultValue: "Find by citation"),
                  systemImage: "text.magnifyingglass")
        }
        // #265: sits beside citation lookup because they answer the same kind of question —
        // "what does this reference in front of me mean?" — from the two directions a reader
        // meets: a citation, and an abbreviation.
        Button {
            showGlossaryLookup = true
        } label: {
            Label(String(localized: "search.glossaryLookup.a11y",
                         defaultValue: "Look up an abbreviation"),
                  systemImage: "character.book.closed")
        }
        #if os(iOS)
        // #1299: the search-syntax reference. After the two lookups and never between the save items, which
        // `ExamineMenuAuditTests.saveLivesInMoreMenu` keeps adjacent. Not mode-gated (owner decision Q3): in
        // Meaning mode the sheet says why the syntax does not apply, which a disabled item could not.
        Button {
            showSearchTips = true
        } label: {
            Label(String(localized: "search.tips.open", defaultValue: "Search Tips"),
                  systemImage: "questionmark.circle")
        }
        #endif
        // Checklist mode (#189-D): hides results as you review them (open them, or tap
        // "Mark reviewed"), so a long result set becomes a shrinking to-do list.
        // On iOS this now lives as a promoted control in `searchActionsBar` (#218), so the
        // overflow toggle is retained only for the macOS `SearchView` surface to avoid two
        // controls for one state; the shipping macOS search window (SearchSheet) has its own.
        #if os(macOS)
        Divider()
        Toggle(isOn: Binding(
            get: { vm.checklistMode },
            set: { on in vm.setChecklistMode(on) }
        )) {
            Label(String(localized: "search.checklist.toggle", defaultValue: "Checklist Mode"),
                  systemImage: "checklist")
        }
        .disabled(vm.results.isEmpty)
        #endif
    }

    /// Save / Saved searches / Find by citation overflow menu.
    @ViewBuilder
    private var moreMenu: some View {
        Menu {
            moreMenuItems
        } label: {
            Image(systemName: "ellipsis.circle")
                .minimumHitTarget()
        }
        .controlHelp(
            String(localized: "search.moreActions.a11y", defaultValue: "More search actions"),
            // .v4: the menu gained Search Within These Results (#1577 lane 4), after .v3's Select Results (#1576).
            detail: String(localized: "search.moreActions.help.v4",
                           defaultValue: "Save this search or its results, select results to act on several at once, search within these results, revisit saved searches, find a document by citation, look up an abbreviation, or read the search tips"),
            systemImage: "ellipsis.circle"
        )
    }


    #if os(iOS)
    /// Persistent search-action row pinned below the `.searchable` field on iOS. An active search
    /// field suppresses the nav-bar trailing items, which used to make filters / timeline / Save
    /// disappear over the results; this content row keeps them reachable in every state.
    /// Active narrowings, as clearable chips under the inspector card (R-1c).
    ///
    /// iOS has never had an active-filter row — only a filled filter glyph, which says *that*
    /// something is filtered but neither what nor how to undo it. That was tolerable while
    /// every filter was set in a sheet the user had just closed. Once a single tap in a facet
    /// list narrows the result set, the narrowing *is* the interaction, and it has to be
    /// legible and reversible on the screen where it took effect.
    @ViewBuilder
    private var narrowedByRow: some View {
        let narrowings = vm.activeNarrowings
        if !narrowings.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    Text(String(localized: "search.narrowedBy", defaultValue: "Narrowed by"))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                    ForEach(narrowings) { narrowing in
                        Button {
                            removeNarrowing(narrowing.id)
                        } label: {
                            NarrowingChipLabel(text: narrowing.label)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(String(
                            localized: "search.narrowing.clear.a11y",
                            defaultValue: "Remove the \(narrowing.label) filter"))
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 6)
            }
            .background(.bar)
            .overlay(alignment: .bottom) { Divider() }
        }
    }

    /// The Query Inspector as a disclosure card under the search field (Q-2).
    ///
    /// Collapsed it is one mono line — the expression the search will actually run.
    /// Expanded it adds each term's stem and counts. Per decision Q-2-2 the expression
    /// line itself is never hidden: the audience publishes method appendices, and hiding
    /// the raw expression optimises for the wrong user.
    @ViewBuilder
    private var queryInspectorCard: some View {
        if let inspection = inspectorController.inspection,
           inspection.showsStrip {
            VStack(spacing: 0) {
                Button {
                    withAnimation(.easeInOut(duration: 0.15)) { inspectorExpanded.toggle() }
                } label: {
                    HStack(alignment: .top, spacing: 8) {
                        QueryInspectorStrip(
                            inspection: inspection,
                            isExpanded: inspectorExpanded,
                            isCountingScoped: inspectorController.isCountingScoped,
                            onRequestScopedCounts: {
                                Task {
                                    await inspectorController.loadScopedCounts(
                                        parameters: vm.searchParameters,
                                        service: appState.searchService)
                                }
                            })
                        Image(systemName: inspectorExpanded ? "chevron.up" : "chevron.down")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(inspectorExpanded
                    ? String(localized: "search.inspector.collapse", defaultValue: "Hide term detail")
                    : String(localized: "search.inspector.expand", defaultValue: "Show term detail"))
                .padding(.horizontal)
                .padding(.vertical, 8)
                // #1299: where the question arises — a query that cannot run, or runs narrower than typed. A SIBLING
                // below the disclosure button, never inside `QueryInspectorStrip`: on iOS the whole strip is that
                // button's label, and VoiceOver reaches no control nested there.
                if inspection.isRefused || inspection.isApproximate {
                    Button {
                        showSearchTips = true
                    } label: {
                        Label(SearchTipsSheet.linkTitle, systemImage: "questionmark.circle")
                            .font(.caption)
                            .padding(.vertical, 4)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.borderless)
                    .accessibilityIdentifier("search.tips.link.inspector")
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
                    .padding(.bottom, 4)
                }
            }
            .background(.bar)
            .overlay(alignment: .bottom) { Divider() }
        }
    }

    /// The engine picker (V-5 hybrid page). Rendered only when the semantic stack booted —
    /// on a build without it the search surface is exactly what it always was.
    ///
    /// While a base is held the row that names it takes the picker's place (#1577 lane 4), so the inset does not gain
    /// a row: the field runs the other engine inside the base, and the picker has nothing to choose. While a swap runs
    /// its first search the row goes on naming the list it let go of (#1577 lane 7), its buttons dimmed, rather than
    /// give way to the picker for a moment.
    @ViewBuilder
    private var searchModePicker: some View {
        if let base = vm.pinnedBase ?? vm.swapUnderWay?.heldList {
            SearchLayerBaseRow(base: base,
                               swap: vm.swapUnderWay ?? vm.layerSwap,
                               canSwap: vm.swapUnderWay == nil && !vm.isSearching,
                               canLeave: vm.swapUnderWay == nil,
                               performSwap: { Task { await swapLayer() } },
                               leave: { leaveBase() })
        } else if appState.semanticQuerySearcher != nil {
            modeChoice
                .padding(.horizontal)
                .padding(.vertical, 6)
                .background(.bar)
        }
    }

    /// Whether the reader is choosing between Keywords and Meaning there, and not looking at the row of a list they hold.
    private var choosesMode: Bool {
        vm.pinnedBase == nil && vm.swapUnderWay?.heldList == nil && appState.semanticQuerySearcher != nil
    }

    /// The choice of Keywords or Meaning.
    private var modeChoice: some View {
        Picker(String(localized: "search.mode.title", defaultValue: "Search by"),
               selection: Binding(
                   get: { vm.searchMode },
                   set: { newMode in
                       guard newMode != vm.searchMode else { return }
                       // The readings are keyword surfaces, and the facet panel describes
                       // the rows the switch replaces: either, left open across a mode flip,
                       // would render against the other engine's results.
                       showTimeline = false
                       showConcordance = false
                       showCollocates = false
                       showFacetSheet = false
                       // A standing search re-runs through the newly chosen engine, via the
                       // one funnel every search entry point must use. One the new engine
                       // cannot run (Meaning over a browse) is cleared by the view model and
                       // comes back on the way back (#1597).
                       if vm.switchSearchMode(to: newMode) {
                           Task { await runSearch() }
                       }
                   })) {
            ForEach(SearchMode.allCases, id: \.self) { mode in
                Text(mode.label).tag(mode)
            }
        }
        .pickerStyle(.segmented)
    }

    /// The choice of Keywords or Meaning and the search's buttons in one line, on a phone on its side (row L200, #2365), where each
    /// needs no more than half the width.
    ///
    /// The choice takes 280 points at most. The five buttons need 311 from the first accessibility size up, and an iPhone SE has 635
    /// for the two: with half of it for each, the page ran a few points past both of its edges.
    private var modeAndActionsBar: some View {
        HStack(spacing: 20) {
            modeChoice.frame(maxWidth: 280)
            searchActions
        }
        .padding(.horizontal)
        .padding(.vertical, 6)
        .background(.bar)
        .overlay(alignment: .bottom) { Divider() }
    }

    private var searchActionsBar: some View {
        searchActions
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(.bar)
            .overlay(alignment: .bottom) { Divider() }
    }

    /// The five controls of that bar.
    private var searchActions: some View {
        HStack(spacing: 20) {
            // Identifiers, not labels: iOS 27 reorders the XCUI tree and a label query can match
            // a covered element, so `SearchActionsBarFitTests` measures these frames by id.
            // Applied here rather than on the control vars, three of which the macOS toolbar
            // shares (`SearchView.swift`'s `ToolbarItem`s).
            // IPH-5: each control's hit twin is a background outside its identified element, so its frame, which
            // `SearchActionsBarFitTests` measures, stays the glyph's (`menuHitTwin`, `buttonHitTwin`).
            filterButton.accessibilityIdentifier("search.actions.filter")
                .background { buttonHitTwin(action: showFilters) }
            examineMenu.accessibilityIdentifier("search.actions.examine")
                .background { menuHitTwin(disabled: !examineOffered && !showFacetSheet) { examineMenuItems } }
            checklistButton.accessibilityIdentifier("search.actions.checklist")
                .background { buttonHitTwin(disabled: vm.results.isEmpty, action: switchChecklist) }
            sortMenu.accessibilityIdentifier("search.actions.sort")
                .background { menuHitTwin(disabled: !sortOffered) { sortMenuItems } }
            Spacer()
            moreMenu.accessibilityIdentifier("search.actions.more")
                .background { menuHitTwin(disabled: false) { moreMenuItems } }
        }
        // #1307: capped rather than `.title3`. The row cannot wrap, scroll or fold, so glyphs that
        // kept growing pushed it off BOTH screen edges — an over-wide HStack is centred — and at
        // AX5 on an iPhone 17 the Filter control sat at x = −34.7. Everything up to AX1 renders
        // exactly as it did; past that the glyphs hold at 31 pt and the Large Content Viewer
        // carries the magnified name on a long press.
        .font(.system(size: FRUSTheme.cappedGlyphSize(actionGlyphSize, base: 20,
                                                      maxScale: FRUSTheme.barGlyphMaxScale)))
    }

    /// A hidden twin of one of the actions bar's menus, 44 points each way about the menu's centre and carrying
    /// the menu's own items, drawn behind it (the review's IPH-5).
    ///
    /// A menu's label takes no hit area beyond its frame. Measured on an iPhone 17 under iOS 27.0: a tap 8 pt beside
    /// More's glyph opened nothing with `minimumHitTarget()` on its label; nor did a tap below Examine's with the menu
    /// drawn as a button. The shape on the menu
    /// itself, and a twin inside the menu's accessibility element, each grew that element's frame to 44 pt, which
    /// `SearchActionsBarFitTests` measures. Behind the menu and outside its element, the twin takes a tap the glyph
    /// does not, opens the same items from the same place, and leaves the frame and the layout alone. VoiceOver does
    /// not see it: the menu in front is the one control.
    ///
    /// - Parameters:
    ///   - disabled: Whether the menu it stands behind is off.
    ///   - items: The menu's items.
    /// - Returns: The twin.
    private func menuHitTwin<Items: View>(disabled: Bool, @ViewBuilder items: () -> Items) -> some View {
        Menu {
            items()
        } label: {
            Color.clear
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .disabled(disabled)
        .accessibilityHidden(true)
    }

    /// A hidden twin of one of this screen's small buttons, 44 points each way about the button's centre, drawn behind it (row L217).
    ///
    /// A button of iOS's own style, or a borderless one, takes no notice of its label's content shape, so `minimumHitTarget()` on
    /// these glyphs gave them nothing from #1918 on. iOS takes a touch a little off a button by itself, until something else is as
    /// near: on an iPhone 17 (iOS 27.0) a touch 14 points under the middle of a glyph of 15 opened the tile that began 9 points
    /// further down. A style of the app's own would heed the shape, and then the button's frame would be the shape's, which
    /// `SearchActionsBarFitTests` and `SearchWithinResultsTests` read as the glyph's.
    ///
    /// - Parameters:
    ///   - disabled: Whether the button it stands behind is off.
    ///   - action: What the button does.
    /// - Returns: The twin.
    private func buttonHitTwin(disabled: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Color.clear
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .accessibilityHidden(true)
    }

    /// The Sort menu's items, drawn by the menu and by its hit twin (`menuHitTwin`, IPH-5).
    @ViewBuilder
    private var sortMenuItems: some View {
        Picker(String(localized: "search.sort.title", defaultValue: "Sort results"),
               selection: Binding(get: { vm.sortOrder }, set: { vm.sortOrder = $0 })) {
            ForEach(SearchSortOrder.allCases, id: \.self) { order in
                Text(order.label).tag(order)
            }
        }
        .pickerStyle(.inline)
        // #1577 lane 4: on a keyword list, an order by a question, the second way into a ranking.
        if vm.layerDirection(meaningAvailable: appState.semanticQuerySearcher != nil) == .rankByMeaning {
            Divider()
            Button {
                holdBase()
            } label: {
                Label(SearchLayerCopy.closestToAQuestion, systemImage: SemanticGlyph.feature)
            }
        }
    }

    /// Whether there is a list to sort, or one on its way: over a first page an order can be chosen already, which the
    /// whole list then comes in (row L178).
    private var sortOffered: Bool { !vm.results.isEmpty || vm.firstPage != nil }

    /// Sort control (#305): a compact menu to reorder results by relevance or document date, ported
    /// from the macOS sort bar. The icon fills when a non-default order is active.
    private var sortMenu: some View {
        Menu {
            sortMenuItems
        } label: {
            Label(String(localized: "search.sort.title", defaultValue: "Sort results"),
                  systemImage: vm.sortOrder == .relevance
                      ? "arrow.up.arrow.down"
                      : "arrow.up.arrow.down.circle.fill")
                .labelStyle(.iconOnly)
                .minimumHitTarget()
        }
        .disabled(!sortOffered)
        // #1307: Sort was the one capped control with no Large Content Viewer HUD, which is what
        // carries the magnified NAME once the glyph stops growing. `controlHelp` supplies the
        // accessibility label too, so the separate `.accessibilityLabel` would be a duplicate.
        .controlHelp(
            String(localized: "search.sort.a11y", defaultValue: "Sort results"),
            detail: String(localized: "search.sort.help",
                           defaultValue: "Order results by relevance or by document date"),
            systemImage: "arrow.up.arrow.down"
        )
        .accessibilityValue(vm.sortOrder.label)
    }
    #endif

    // MARK: - The rows over the results (row L200, #2365)

    /// Whether the window is a phone's on its side, which has width to spare and no height.
    private var isOnItsSide: Bool {
        #if os(iOS)
        verticalSizeClass == .compact
        #else
        false
        #endif
    }

    /// Whether the rows over the results scroll with them: always on a phone on its side, and upright where they leave a result no
    /// room, as they do at the largest text sizes.
    private var rowsScroll: Bool { isOnItsSide || rowsRoom.scrolls }

    /// Whether what shows under the rows is the list of results.
    private var showsTheList: Bool {
        showsRows && activeReading == .list && !(vm.checklistMode && vm.displayedResults.isEmpty)
    }

    /// What the search is about, nearest the results: the project's question, the set it runs inside, and its volumes.
    private var scopeRows: some View {
        // #377 Phase 5: the ambient "Working on: <question>" lens above the (transient)
        // volume-scope banner. Both reserve zero height when inactive.
        VStack(spacing: 0) {
            WorkingOnBanner()
            appliedSetBanner
            volumeScopeBanner
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { measured(\.scope, $0) }
    }

    /// Records the height of a part of the page, and decides again whether the rows scroll (``SearchRowsRoom``).
    private func measured(_ part: WritableKeyPath<SearchRowsRoom, CGFloat>, _ height: CGFloat) {
        rowsRoom[keyPath: part] = height
        rowsRoom.settle(least: leastResult)
    }

    #if os(iOS)
    /// How the search is asked, and what narrows it.
    private var askingRows: some View {
        VStack(spacing: 0) {
            if isOnItsSide, choosesMode, !vm.resultSelection.isSelecting {
                modeAndActionsBar
            } else {
                searchModePicker
                // #1576 lane 3: while results are being selected the bar's slot is the
                // selection's. The five controls and their fit test are untouched.
                if vm.resultSelection.isSelecting {
                    // Where the rows scroll it stays over the results, whose picks it acts on (`pinnedSelectionRows`).
                    if !rowsScroll { selectionBar }
                } else {
                    searchActionsBar
                }
            }
            if vm.searchMode == .meaning {
                // The Meaning strip replaces the MATCH inspector: there is no FTS
                // expression to show, and the strip carries the route's disclosures.
                // Not over a held list's own rows, before a question has ranked them
                // (#1577 lane 4): the row and the field's prompt say what the field will
                // do, and at AX3 and AX5 the strip's opening put the list below the screen.
                if !vm.isShowingBase {
                    SemanticModeStrip(disclosure: vm.semanticDisclosure,
                                      beyondCount: vm.beyondLibraryHits.count,
                                      pendingSetSize: vm.documentSetSize, scoreNote: vm.scoreNote)
                        .openingWholeCaption { wholeCaption = $0 }
                }
            } else {
                queryInspectorCard
            }
            narrowedByRow
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { measured(\.asking, $0) }
    }

    /// The selection's bar and what its last command did, which stay over the results where the other rows scroll: a reader
    /// picks results all the way down the list, and the bar acts on every one.
    private var pinnedSelectionRows: some View {
        VStack(spacing: 0) {
            selectionBar
            selectionStatus
        }
        .background(.bar)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { measured(\.pinned, $0) }
    }

    /// Measures the page, a keyboard apart, and holds the rows as they are while the field has the keyboard.
    private var pageRoomReader: some View {
        Color.clear
            .ignoresSafeArea(.keyboard)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { measured(\.page, $0) }
            .onChange(of: leastResult) { rowsRoom.settle(least: leastResult) }
            .onChange(of: showsRows) { _, shows in if !shows { measured(\.header, 0); timelineMode = .chart } }
            // It begins as a chart each time it's opened, as it did while the choice was its own.
            .onChange(of: showTimeline) { _, shows in if !shows { timelineMode = .chart } }
            .onChange(of: vm.resultSelection.isSelecting) { _, selecting in if !selecting { measured(\.pinned, 0) } }
            // Not under a reader who is typing: a field that is in use stands in the title's place either way.
            .task(id: isOnItsSide && !searchFieldFocused ? 1 : searchFieldFocused ? 2 : 0) {
                if !searchFieldFocused { fieldIsOnItsSide = isOnItsSide }
            }
            // Until the keyboard has gone and the tab shell's banner is back in its place.
            .task(id: searchFieldFocused) {
                if searchFieldFocused { rowsRoom.isHeld = true; return }
                guard rowsRoom.isHeld else { return }
                try? await Task.sleep(for: .milliseconds(600))
                guard !Task.isCancelled else { return }
                rowsRoom.isHeld = false
                rowsRoom.settle(least: leastResult)
            }
    }

    /// The rows over the results and the count under them, where they scroll: the first rows of the list, or the top of the page.
    private var movingRows: some View {
        Group {
            VStack(spacing: 0) {
                askingRows
                scopeRows
            }
            if showsRows { resultsFixedRows }
        }
        // In a list's row a button with no style of its own would answer for the whole row.
        .buttonsAnswerAlone()
        .listRowInsets(EdgeInsets())
        .listRowSeparator(.hidden)
        .listRowBackground(Color.clear)
    }

    /// The page where the rows scroll and what they stand over isn't the list, which has them among its own (`resultsList`).
    private var scrollingPage: some View {
        ScrollView {
            VStack(spacing: 0) {
                movingRows
                if showsRows {
                    // A reading scrolls by itself, and has the whole page once the rows are out of the way, or more where the
                    // page is too short to hold one.
                    resultsReading.frame(height: max(rowsRoom.page, leastReading), alignment: .top)
                } else if vm.isSearching {
                    resultsSection.frame(height: max(rowsRoom.left, leastResult))
                } else if vm.hasSearched || vm.searchError != nil {
                    // A message has the height its words take, and the middle of what's left where that is more.
                    resultsSection.frame(maxWidth: .infinity, minHeight: max(rowsRoom.left, 0))
                } else {
                    promptContent.frame(maxWidth: .infinity, minHeight: max(rowsRoom.left, 0))
                }
            }
        }
        .scrollBounceBehavior(.basedOnSize)
    }
    #else
    /// The Mac's window is `SearchSheet`, and nothing measures a page here.
    private var scrollingPage: some View { resultsSection }
    #endif

    // MARK: - Scope Banners

    /// The set of documents that searches run inside, named on the screen it governs: a working corpus applied in Filters, or
    /// a set that a chart or a word cloud handed over (row L194).
    ///
    /// The applied corpus's name had existed since M-1 with a doc comment promising "the
    /// applied-scope chip", and nothing rendered it — so a researcher searching inside a corpus
    /// saw a bare result count, an unfilled filter glyph (the corpus was absent from
    /// `hasActiveFilters`) and nothing at all naming the scope every row had passed through.
    ///
    /// Deliberately the sibling of ``volumeScopeBanner`` rather than a new idiom: the two are the
    /// same idea at two grains, and a researcher who has learned one should recognise the other.
    ///
    /// Under it, for a search saved with *Only new to this project*, that it leaves out the documents the project had that day
    /// (row L195, the owner's answer 1042).
    @ViewBuilder
    private var appliedSetBanner: some View {
        if let set = vm.appliedSet {
            documentGateBanner(DocumentSetCopy.banner(set), systemImage: "tray.full.fill", leave: DocumentSetCopy.leave(set)) {
                vm.leaveAppliedSet()
            }
        }
        if let leftOut = vm.leftOut {
            documentGateBanner(DocumentSetCopy.onlyNew(leftOut), systemImage: "folder.fill.badge.minus",
                               leave: DocumentSetCopy.includeLeftOut) {
                vm.includeLeftOut()
            }
        }
    }

    /// One line of ``appliedSetBanner``, with its ✕.
    ///
    /// - Parameters:
    ///   - text: What gates the search's documents.
    ///   - systemImage: The line's symbol.
    ///   - leave: What VoiceOver calls the ✕.
    ///   - action: Takes the gate off. The search on screen is then run again.
    private func documentGateBanner(_ text: String, systemImage: String, leave: String, action: @escaping () -> Void) -> some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text(text)
                .font(.footnote)
                .lineLimit(1)
                .truncationMode(.tail)
            Spacer(minLength: 8)
            Button {
                action()
                // Only a search that is on screen is run again. With none, the run had nothing
                // to find and put a Search Error panel where the prompt was.
                if vm.hasSearched {
                    Task { await runSearch() }
                }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(leave)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial)
        .overlay(alignment: .bottom) { Divider() }
    }

    /// A dismissible banner pinned above the results whenever the search is
    /// scoped to one or more volumes. Lets the user see the active scope (the
    /// volume's title) and clear it. Resolves to `EmptyView` when no scope is
    /// active so the enclosing `.safeAreaInset` reserves no height.
    @ViewBuilder
    private var volumeScopeBanner: some View {
        if !vm.effectiveVolumeIds.isEmpty {
            HStack(spacing: 8) {
                Image(systemName: "books.vertical.fill")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                Text(volumeScopeLabel)
                    .font(.footnote)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 8)
                Button {
                    clearVolumeScope()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(String(localized: "search.volumeScope.clear.a11y",
                                           defaultValue: "Clear volume filter"))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.thinMaterial)
            .overlay(alignment: .bottom) { Divider() }
        }
    }

    /// Human-readable label for the active volume scope — the volume's title
    /// (resolved from the manifest) when the effective scope is a single volume,
    /// otherwise a count of the effective volumes (the union of the individually
    /// selected volumes and every volume in the selected subseries). Falls back to
    /// the raw volume ID if the manifest lacks an entry.
    private var volumeScopeLabel: String {
        let ids = vm.effectiveVolumeIds
        let title = ids.count == 1 ? appState.manifestStore.entry(forVolumeId: ids[0])?.displayTitle ?? ids[0] : ""
        return SearchScopeCopy.volumeScope(volumeCount: ids.count, title: title)
    }

    /// Clears the active volume scope (both the individual-volume and subseries
    /// selections) and re-runs the current query (if one is active) so the results
    /// immediately widen to the full corpus.
    private func clearVolumeScope() {
        vm.selectedVolumeIds = []
        vm.selectedSubseriesIds = []
        // Same rule again: a subject-only search is a query, so clearing the scope must re-run it.
        // Otherwise the banner disappears while the narrowed results stay on screen, which reads as
        // the control having done nothing.
        let hasQuery = !vm.keywords.trimmingCharacters(in: .whitespaces).isEmpty
            || !vm.personRefText.trimmingCharacters(in: .whitespaces).isEmpty
            || vm.searchParameters.supportsFilterOnlySearch
        if vm.hasSearched && hasQuery {
            Task { await runSearch() }
        }
    }

    // MARK: - Results Section

    /// Names the wait, so the drifting words are never the only thing on a searching screen.
    ///
    /// Mode-specific because the two waits are not the same claim: a keyword search is looking for
    /// the words the reader typed, and a meaning search explicitly is not.
    private var searchingLabel: some View {
        Text(vm.searchMode == .meaning
             ? String(localized: "search.pending.meaning",
                      defaultValue: "Searching by meaning…",
                      comment: "Shown while a semantic search runs, over the word-cloud backdrop")
             : Self.searchingText)
            .font(FRUSTheme.captionFont)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(.regularMaterial, in: Capsule())
            .accessibilityHidden(true)
    }

    /// Whether the results' rows are on screen: a finished search's, or a search's first page while the rest of its list is
    /// read (row L178).
    private var showsRows: Bool {
        vm.isShowingFirstPage || (!vm.isSearching && vm.searchError == nil && !vm.results.isEmpty)
    }

    /// What a keyword search says while it runs, over the word cloud and, once its first page is up, in the count's place.
    private static var searchingText: String {
        String(localized: "search.pending.keywords",
               defaultValue: "Searching…",
               comment: "Shown while a keyword search runs, over the word-cloud backdrop and over its first page")
    }

    @ViewBuilder
    private var resultsSection: some View {
        // Row L178: first, and in one branch for a first page and the whole list, so that the list stands where the reader
        // has scrolled it when the rest arrives.
        if showsRows {
            resultsColumn
        } else if vm.isSearching {
            // iOS unmounts the whole results area while searching — count header, List and
            // pagination all go — so this is already an empty pending surface and the cloud
            // fights nothing. It is also why the delay matters here: a rare term returns in
            // tens of milliseconds and this branch would otherwise flash.
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .pendingCloudBackdrop(
                    scope: CloudSurfaceArbiter.searchScope(volumeIds: vm.effectiveVolumeIds,
                                                           manifest: appState.manifestStore),
                    isPending: vm.isSearching
                )
                // OUTSIDE the modifier, so it is not the thing that fades.
                //
                // `PendingCloudBackdrop` takes its content to opacity 0 once the cloud is up —
                // rightly, since a spinner turning in front of a drifting field is two indicators
                // competing. But it leaves a SIGHTED user with no indication that anything is
                // running, and the Mac never had that problem: `SearchSheet.firstSearchPendingView`
                // says so directly — "the sort bar's own 'Searching…' indicator stays as it is".
                // iOS was the odd platform.
                //
                // It matters most in Meaning mode, where the modifier's own defence — "with
                // nothing else on screen there is nothing to misread them against" — is false.
                // The query is four lines above, under a caveat reading "your exact words may not
                // appear", and below it sits a page of the corpus's own vocabulary. A reader
                // going top to bottom is being invited to read the cloud as the answer.
                .overlay { searchingLabel }
        } else if let err = vm.searchError {
            ContentUnavailableView(
                String(localized: "search.error.title", defaultValue: "Search Error"),
                systemImage: "exclamationmark.triangle",
                description: Text(err)
            )
        } else if let base = vm.pinnedBase, vm.hasSearched, vm.results.isEmpty, !vm.semanticNeedsModel {
            // #1577 lane 4: before both zero-states below, neither of which may show while a base is held (rule 7).
            // With no search model the Meaning empty state's download offer shows, and the base row stays.
            layerEmptyState(base)
        } else if let reason = emptyLibraryReason {
            // HCD-4: before both zero-states below. With no volume indexed the library is why nothing was found,
            // and the keyword state blamed a term ("Berlin matches no document in your current scope").
            EmptyLibraryNotice(reason: reason, context: .search, onDownloadVolumes: downloadVolumesAction)
        } else if vm.hasSearched, vm.results.isEmpty, vm.beyondLibraryHits.isEmpty, !vm.semanticNeedsModel,
                  !vm.deletedTagFilterIds.isEmpty {
            // L174: before both zero-states below, in either mode. The deleted tag is why nothing was found, and they
            // blamed the reader's words, their filters or the series.
            DeletedTagZeroResultView(deleted: vm.deletedTagFilterIds.count) {
                vm.clearDeletedTagFilter()
                runWhatIsLeft()
            }
        } else if vm.searchMode == .meaning && vm.hasSearched && vm.results.isEmpty {
            // The Meaning mode's empty surface: the keyword zero-state below diagnoses which
            // TERM is absent, which is the wrong claim twice over here — and a meaning search
            // whose matches are all beyond the library is not a zero at all.
            SemanticMeaningEmptyState(
                needsModel: vm.semanticNeedsModel,
                disclosure: vm.semanticDisclosure,
                beyondHits: vm.beyondLibraryHits,
                // Two cards can see one download end, where the phone was turned meanwhile.
                onModelReady: { if !vm.isSearchingForTheSame { Task { await runSearch() } } })
        } else if vm.hasSearched && vm.results.isEmpty {
            // Q-2: "Try different keywords" is indistinguishable from a typo, a stemming
            // surprise, and a genuine historical absence. Name the conjunct that is empty.
            // V-5 s3 mounts the semantic fallback BENEATH the decomposition, not instead of
            // it: the conjunct diagnosis explains the zero, the fallback offers the route the
            // sitting measured as the only one that answers questions.
            ScrollView {
                VStack(spacing: 0) {
                    QueryZeroResultView(
                        inspection: inspectorController.inspection
                            ?? QueryInspection(expression: nil, operands: [],
                                               indexedVolumeCount: appState.indexedVolumeIds.count,
                                               isFilterOnly: false),
                        // #2223: the last line names what the search that ran was narrowed to.
                        scope: ZeroResultScope(parameters: vm.submittedSearchParameters,
                                               indexedVolumeIds: appState.indexedVolumeIds,
                                               set: vm.appliedSetAlone),
                        hasTextTerms: vm.submittedSearchParameters.hasTextTerms,
                        decomposition: inspectorController.zeroResultDecomposition(
                            for: vm.submittedSearchParameters))
                        .frame(maxWidth: .infinity)
                    SemanticSearchFallbackView(
                        query: vm.submittedSearchParameters.keywords ?? "",
                        searchVersion: vm.executedSearchVersion,
                        hasActiveFilters: vm.hasActiveFilters,
                        openEntry: { openResult($0) },
                        held: meaningOffer)
                }
            }
            .task(id: vm.executedSearchVersion) {
                // The search that came back empty: text typed since it ran is not part of what is decomposed.
                await inspectorController.decomposeZeroResult(
                    parameters: vm.submittedSearchParameters, service: appState.searchService)
            }
        } else {
            initialPromptView
        }
    }

    /// The results with the rows fixed above them: the count header and, in Checklist Mode, its
    /// strip (#1576 lane 3).
    ///
    /// One view, where until lane 3 the header, the strip and the reading were three siblings in
    /// the navigation root's own stack. That stack could not give way: the header and the strip
    /// take the height their text needs, and at the accessibility sizes, on an iPhone with the
    /// tab shell's banner showing, the two are taller than the room between the Query Inspector
    /// and the banner. The list was then given nothing, and the overflow moved the bars above
    /// (see ``TopAnchoredOverflow``, which records what was seen).
    ///
    /// So the fixed rows take their own height where that is no more than their share of the
    /// column, and scroll within that share where it is more. The stack decides: it offers its
    /// children the room that is left in equal shares, the least flexible first, and
    /// `ViewThatFits` takes the plain rows if they fit the share it is offered and the scrolling
    /// ones if they do not. With the list, the concordance or the collocates under them the share
    /// is half the column, so the reading always has half or more; the timeline's caption, where
    /// it has one, is given its height first. At the standard text sizes on an upright iPhone
    /// the rows fit. They scroll at the accessibility sizes, and at any size where the column is
    /// short: with the keyboard up, or on an iPhone on its side.
    ///
    /// A reading with fixed rows of its own, as Collocates has its two controls, can still be
    /// taller than what is left; ``TopAnchoredOverflow`` is what keeps that from moving the bars.
    ///
    /// The choice follows the rows' height, so a line added to the strip at a size where the rows
    /// only just fit turns them into the scrolling copy, which is a new view: VoiceOver's focus,
    /// if it was on one of them, starts again at the rows' first.
    private var resultsColumn: some View {
        // Built once and used twice: the rows read the shown results several times over, and
        // those are sorted and filtered again at each read.
        let rows = resultsFixedRows
        // The default spacing in both stacks, which is what the root's own stack gave the three.
        return VStack {
            // Not where they scroll with the list, among its own rows (row L200).
            if !rowsScroll {
                ViewThatFits(in: .vertical) {
                    rows
                    ScrollView { rows }
                        .scrollBounceBehavior(.basedOnSize)
                        // A selection's outcome is the first of the rows: each new one brings the
                        // scrolling rows back to their top, where it is.
                        .id(vm.bulkOutcomeSerial)
                }
            }
            resultsReading
        }
    }

    /// The rows above the reading: in selection what its last command did (#1576 lane 3), then
    /// how many results there are and which page is showing, and in Checklist Mode its strip.
    private var resultsFixedRows: some View {
        VStack {
            #if os(iOS)
            // Where the rows scroll it's pinned with the selection's bar.
            if !rowsScroll { selectionStatus }
            #endif
            resultCountHeader
            checklistHiddenBanner
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { measured(\.header, $0) }
    }

    /// The reading of the results that is showing: the list, the concordance, the collocates or
    /// the timeline, or the note that Checklist Mode has hidden every result.
    @ViewBuilder
    private var resultsReading: some View {
        if vm.checklistMode && vm.displayedResults.isEmpty {
            // Checklist mode has hidden every result (#189-D) — applies in both list and
            // timeline modes (checked before the timeline branch).
            ContentUnavailableView(
                String(localized: "search.checklist.allReviewed.title",
                       defaultValue: "All Results Reviewed"),
                systemImage: "checkmark.circle",
                description: Text(String(localized: "search.checklist.allReviewed.detail",
                                         defaultValue: "You’ve reviewed every result. Turn off Checklist Mode to see them again."))
            )
        } else if showCollocates {
            CollocationView(
                scope: resultSetScope,
                outcome: collocation, searchHasWords: vm.submittedSearchParameters.hasTextTerms,
                windowSize: $collocationWindow,
                order: Binding(get: { CollocationOrder(rawValue: collocationOrderRaw) ?? .evidence },
                               set: { collocationOrderRaw = $0.rawValue }),
                isLoading: isLoadingCollocation)
                .modifier(KeepsReadingPlace(place: readingPlace, shown: ["collocates", "\(vm.executedSearchVersion)", "\(collocationWindow)", collocationOrderRaw]))
        } else if showConcordance {
            ConcordanceView(scope: resultSetScope, page: concordance, searchHasWords: vm.submittedSearchParameters.hasTextTerms, sort: $concordanceSort) { line in
                // Open the line's document through the same path a list row uses, so a
                // concordance line and a result row land in exactly the same place.
                if let result = vm.pagedResults.first(where: {
                    $0.volumeId == line.volumeId && $0.documentId == line.documentId
                }) {
                    openResult(vm.makeEntry(from: result))
                }
            }
            .overlay { if isLoadingConcordance { ProgressView() } }
            .modifier(KeepsReadingPlace(place: readingPlace, shown: ["concordance", "\(vm.executedSearchVersion)", "\(vm.currentPage)", concordanceSort.rawValue]))
        } else if showTimeline {
            // The bias caption, above the chart rather than below it — a distribution is read
            // before a footnote. It states that the SHAPE is skewed, which nothing else on
            // screen says: the cap notice reports a size, and a reader can discount a size.
            // A relevance-ranked top-N is not date-neutral, so no amount of knowing "there are
            // more" corrects the shape of what is plotted.
            if let bias = resultSetScope.timelineBiasCaption {
                Text(bias)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
                    .padding(.top, 6)
            }
            // Plot the checklist-filtered set so the timeline hides reviewed documents the
            // same way the list does (#189-D).
            DocumentTimelineView(
                items: vm.displayedResults.map {
                    DocumentTimelineView.Item(
                        volumeId: $0.volumeId,
                        documentId: $0.documentId,
                        header: $0.header
                    )
                },
                onSelect: { item in
                    if let r = vm.displayedResults.first(where: {
                        $0.volumeId == item.volumeId && $0.documentId == item.documentId
                    }) {
                        openResult(vm.makeEntry(from: r))
                    }
                },
                mode: $timelineMode
            )
            .modifier(KeepsReadingPlace(place: readingPlace, shown: ["timeline", "\(vm.executedSearchVersion)", "\(timelineMode)"]))
        } else {
            resultsList
        }
    }

    /// The pre-search screen: no search has run yet.
    ///
    /// The prompt varies on two axes. When a volume scope is active (e.g. just arrived via "Search this volume"), it
    /// says the next query will be scoped to that volume; and it follows the engine, so Meaning mode stops asking for
    /// keywords directly beneath a field that has already stopped asking for them.
    ///
    /// In Keywords mode a **Search tips** link follows it (#1299), which only opens the sheet: an example that ran
    /// would be a search entry point, and every one of those must go through `runSearch()`. Meaning mode offers no
    /// link, since none of the syntax applies there.
    ///
    /// Centred in a scroll view rather than a greedy frame, because the glyph is capped but the prompt and the link are
    /// not, and text that grows past its frame has to be scrollable to be reachable.
    ///
    /// **Centred in the part of the screen the tab shell's banner leaves uncovered.** Until #1565 the shell drew its
    /// Local Only or indexing banner over the Search content, and this view reserved the banner's height itself: at
    /// AX5 on iPhone 17 the link had sat at y 707–770 under a banner starting at y = 551, with nothing to scroll. The
    /// shell now sets the banner's room aside in the tab's safe area (`TabShellBannerModifier`), so the frame measured
    /// here already ends at the banner's top edge: content that fits is centred above the banner and does not scroll,
    /// and content that does not can scroll until its end clears it.
    private var initialPromptView: some View {
        GeometryReader { proxy in
            ScrollView {
                promptContent.frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    /// The prompt and its link, at the height they take.
    private var promptContent: some View {
        VStack(spacing: 8) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: FRUSTheme.cappedGlyphSize(promptGlyphSize, base: 48)))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
            Text(vm.searchMode.documentSetPrompt(size: vm.documentSetSize)
                 ?? vm.searchMode.initialPrompt(scoped: !vm.effectiveVolumeIds.isEmpty))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            #if os(iOS)
            if vm.searchMode == .keywords {
                Button {
                    showSearchTips = true
                } label: {
                    Text(SearchTipsSheet.linkTitle)
                }
                .accessibilityIdentifier("search.tips.link.presearch")
                .padding(.top, 4)
            }
            #endif
        }
        .padding()
    }

    /// The checklist's strip, shown whenever Checklist Mode is on (#189-D, #1576 lane 1): how many
    /// results are hidden as reviewed, Mark Page Reviewed, and Undo after a bulk mark.
    ///
    /// Until #1576 this was one line, drawn only once a result was hidden. ``ChecklistStrip`` is
    /// the Mac window's strip too, so the two cannot differ on what a page mark hides.
    @ViewBuilder
    private var checklistHiddenBanner: some View {
        if vm.checklistMode {
            ChecklistStrip(
                hiddenCount: vm.results.count - vm.displayedResults.count,
                // The timeline and the collocates cover the whole retained set, so there is no
                // page under them to mark, and none to bring back: a collocation is not rebuilt
                // when a mark changes, so an undo under it would leave a ranking of another set.
                pageRowCount: activeReading.isPaged ? vm.pagedResults.count : 0,
                canUndo: activeReading.isPaged && vm.canUndoBulkMark,
                // #1592: with Log Research Sessions off nothing records that a result was opened,
                // so opening one cannot hide it. Shown whether or not anything is hidden yet: the
                // reader who needs it is the one whose list did not shrink.
                loggingNotice: ChecklistLoggingNotice.text(checklistMode: vm.checklistMode,
                                                           loggingEnabled: loggingEnabled),
                markPage: { vm.markReviewed(vm.pagedResults) },
                undo: { vm.undoLastBulkMark() })
        }
    }

    private var resultCountHeader: some View {
        // Row L178: over a first page the header says *Searching…*, and no count, which isn't so until the list is whole. What
        // it will say then is laid out and not drawn, so that no row moves when it's said, at any text size.
        let isWaiting = vm.isShowingFirstPage
        let scope = isWaiting ? vm.scopeWhenWhole : resultSetScope
        return VStack(alignment: .leading, spacing: 2) {
            HStack {
                if isWaiting {
                    Text(scope?.headerDescription ?? Self.searchingText)
                        .font(.footnote)
                        .hidden()
                        .overlay(alignment: .topLeading) {
                            HStack {
                                ProgressView().controlSize(.mini)
                                Text(Self.searchingText)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            .fixedSize()
                        }
                } else {
                    Text(resultSetScope.headerDescription)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if isWaiting, let pages = scope?.pageCount, pages > 1 { pageControls(of: pages).hidden() }
                // Page controls, shown for the readings that actually page. `!showTimeline` let
                // them render over the collocates panel, where turning the page moved nothing:
                // `CollocationRebuildKey` deliberately excludes the page, so the controls worked
                // and had no effect.
                if activeReading.isPaged && vm.totalPages > 1 {
                    pageControls(of: vm.totalPages)
                }
            }
            // Over-cap guidance: shown when the result set hit the hard limit, meaning
            // there are likely more matching documents not visible in the list.
            // Over-cap guidance — only when the result set hit the hard limit.
            if let guidance = scope?.overCapGuidance {
                let advice = Text(guidance)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                // `hidden()`, as the count is. Drawn at no opacity and marked hidden from accessibility, its words were still in
                // what a UI test reads of the screen (row L178, iOS 27.0).
                if isWaiting { advice.hidden() } else { advice }
            }

            // Search → Analytics handoff (Direction B): available for any keyword
            // search so the user can always chart the term's distribution over time.
            // When the result set is capped, it also helps find a date range that
            // narrows the match set. Keyword mode only: the chart plots LEXICAL term
            // frequency, and a Meaning query is not a term — plotting it would be a
            // category error wearing a chart. And over the results of words, which the chart is of (row L194).
            if vm.searchMode == .keywords, vm.offersAChart {
                Button {
                    openSearchInAnalytics()
                } label: {
                    Label(
                        String(localized: "search.analytics.button",
                               defaultValue: "Visualize in Corpus Analytics"),
                        systemImage: "chart.bar.xaxis"
                    )
                    .font(.caption2.weight(.medium))
                }
                .buttonStyle(.borderless)
                .padding(.top, 1)
                .help(String(
                    localized: "search.analytics.help",
                    defaultValue: "Open Corpus Analytics charting how often these keywords appear over time"
                ))
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 4)
    }

    /// Previous / next page controls shown in the results header when the result set
    /// spans more than one page. Tapping re-pages `vm.pagedResults` (and resets scroll).
    ///
    /// - Parameter pages: How many pages there are, or will be once the list is whole (row L178).
    private func pageControls(of pages: Int) -> some View {
        HStack(spacing: 12) {
            pageButton("chevron.left", named: String(localized: "search.page.previous",
                                                     defaultValue: "Previous page"),
                       disabled: vm.currentPage == 0) {
                if vm.currentPage > 0 { vm.currentPage -= 1 }
            }

            Text(String(
                format: String(localized: "search.page.indicator %lld %lld",
                               defaultValue: "Page %lld of %lld"),
                Int64(vm.currentPage + 1), Int64(pages)
            ))
            .font(.footnote.monospacedDigit())
            .foregroundStyle(.secondary)

            pageButton("chevron.right", named: String(localized: "search.page.next",
                                                      defaultValue: "Next page"),
                       disabled: vm.currentPage >= pages - 1) {
                if vm.currentPage < pages - 1 { vm.currentPage += 1 }
            }
        }
        .font(.footnote)
        .buttonStyle(.borderless)
    }

    /// One of the two arrows that turn the results' page, a footnote's glyph with 44 points to touch on iPhone and iPad (IPH-5).
    ///
    /// - Parameters:
    ///   - glyph: The arrow's symbol.
    ///   - name: What VoiceOver calls it.
    ///   - disabled: Whether there's no page that way.
    ///   - turn: Turns the page.
    private func pageButton(_ glyph: String, named name: String, disabled: Bool, turn: @escaping () -> Void) -> some View {
        Button(action: turn) { Image(systemName: glyph) }
            .disabled(disabled)
            .accessibilityLabel(name)
            #if os(iOS)
            .background { buttonHitTwin(disabled: disabled, action: turn) }
            #endif
    }

    /// Opens the chart of the search on screen: its words, in the documents that it looked in
    /// (`SearchViewModel.chartOfTheSearch(tagName:volumesName:)`). Available for any keyword search (not only over-cap ones).
    ///
    /// Until row L194 it took the words and the years of the date filter, and dropped every other filter without a word: a
    /// search inside a working corpus of 282 documents opened the chart of all 321,000 (the owner's answer 1019).
    private func openSearchInAnalytics() {
        guard let params = vm.chartOfTheSearch(
            tagName: { id in vm.availableUserTags.first { $0.id == id }?.name },
            volumesName: { CorpusAnalyticsCopy.scopeName(ofVolumes: $0, indexed: appState.indexedVolumeIds) {
                appState.manifestStore.entry(forVolumeId: $0)?.displayTitle ?? $0
            } }) else { return }

        // UI review F-13, fixed by CW-9b's `corpusAnalyticsScene`. Where a window is available the
        // chart opens as its own scene and **the reader stays in Search** — no hand-off, and
        // therefore no tab hop. The teleport below was never a routing bug; it was the only way to
        // reach a sheet another tab owned, which is exactly what F-13 said.
        #if os(iOS)
        if opensAuxWindows {
            appState.openAuxWindow(params, from: sceneID, using: openWindow)
            return
        }
        #endif

        appState.openAnalytics(params, from: sceneID)
        // #369 BUG-11: the analytics sheet is owned by BrowserView (Browse tab), so bring that tab
        // forward — otherwise, handed off from the Search tab, the sheet presents on a backgrounded
        // tab and nothing appears to happen. Mirrors WordCloudView's analyze/chronology hand-offs.
        // `pendingTab` is iOS-only (macOS routes to windows), so guard it like the siblings do.
        #if os(iOS)
        appState.openTab(.browse, from: sceneID)
        #endif
        #if DEBUG
        print("[SearchView] Handoff to Analytics — term: \"\(params.term)\", years: \(String(describing: params.yearRangeStart))–\(String(describing: params.yearRangeEnd)), scope: \(params.scopeLabel ?? "corpus")")
        #endif
    }

    /// Opens a search result. On a platform that can open a second window (Stage
    /// Manager on iPad) the document opens in its own window — the results list
    /// stays visible alongside, so the user can open several documents from one
    /// list in turn. Per-document window identity means reopening the same document
    /// Opens a tapped result IN THIS window by pushing it onto the search navigation stack, so the
    /// document opens where the search is and the results list is one back-swipe away. "Open in New
    /// Window" (the row context menu, Stage Manager) is the explicit alternative that opens a separate
    /// document window so the results list stays visible alongside.
    /// Builds the concordance for the page on screen.
    ///
    /// Driven by mode, page and result changes rather than computed in `body`: the build is a DB
    /// fetch plus a scan, and a view body must not do either. Concordancing `pagedResults` (not the
    /// whole retained set) is what keeps it to one page's worth of body text — see
    /// `SearchService.concordance(for:parameters:radius:)`.
    private func rebuildConcordance() async {
        guard showConcordance, let service = appState.searchService else { return }
        isLoadingConcordance = true
        defer { isLoadingConcordance = false }
        guard let read = await ConcordancePage.reading(vm.pagedResults, foundBy: vm.submittedSearchParameters,
                                                       in: service) else { return }
        concordance = read
    }

    /// Recomputes the collocation over the whole retained result set.
    ///
    /// `vm.displayedResults`, not `vm.pagedResults`: a measure over one page cannot clear its own
    /// floor — 25 documents yield roughly 400 window tokens across ~290 distinct lemmas, so almost
    /// nothing reaches three occurrences and the panel reads as broken rather than bounded.
    private func rebuildCollocation() async {
        guard showCollocates, let service = appState.searchService else { return }
        let results = vm.displayedResults
        guard !results.isEmpty else { collocation = .unavailable(.noMatches); return }
        isLoadingCollocation = true
        defer { isLoadingCollocation = false }

        // The reference decodes off the main actor at launch; a read taken before it lands would
        // verdict `.noArtifact`, which is a different claim from "not yet".
        await BundledKeynessBaseline.prepare()
        // The neighbours are counted in THIS process, so its tagger verdict is the one that says
        // whether they are lemmas (#1373). Awaited on every rebuild: a re-check can replace it (#1539).
        let languageAnalysis = await NaturalLanguageReadiness.verdictWhenReady().health
        // ONE resolution of the live settings and of the verdict, shared by the tokenizer and the
        // reference lookup — the guard validates what a caller claims, not what its tokenizer was
        // built with. With no lemmatiser the tokenizer counts printed forms and the lookup reads
        // the reference counted as printed (#1608); both follow `configuration.languageAnalysis`.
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
            for: results, parameters: vm.submittedSearchParameters, windowSize: collocationWindow,
            configuration: configuration, reference: reference)
        } catch is CancellationError {
            // Switching modes or re-running a search cancels a scan in flight — the common case.
            // Writing a verdict here would replace a fresh panel with a stale one's failure, and
            // `.noMatches` would state something specific and false about the query.
            return
        } catch {
            collocation = .unavailable(.scanFailed)
        }
    }

    /// The capture sheet, extracted from the modifier chain: inlined, it pushed the body past the
    /// type-checker's budget outright.
    ///
    /// Captures the whole retained set, not the page — a corpus is the answer to a query, and a page
    /// is an accident of pagination.
    private var saveCorpusSheet: some View {
        SaveWorkingCorpusSheet(results: vm.displayedResults,
                               queryText: vm.submittedSearchParameters.keywords ?? "",
                               indexedVolumeCount: appState.indexedVolumeIds.count,
                               scope: resultSetScope)
    }

    private func openResult(_ entry: DocumentBrowserEntry) {
        vm.navigationPath.append(entry)
    }

    private var resultsList: some View {
        List {
            #if os(iOS)
            if rowsScroll { movingRows }
            #endif
            if let note = vm.scoreNote { SemanticScoreNote(text: note) }
            resultRows
            // Meaning mode's beyond-library stratum (#262 rows); empty — and absent — in
            // Keywords mode by construction (the Section renders nothing when empty).
            SemanticBeyondLibrarySection(hits: vm.beyondLibraryHits)
        }.measuresLastRows()
        #if os(iOS)
        .listStyle(.plain)
        #else
        .listStyle(.inset)
        #endif
        .modifier(KeepsPlaceInResults(results: vm.pagedResults.map(\.id), rowsScroll: rowsScroll))
        // Re-identify the list when the page changes so it scrolls back to the top
        // instead of retaining the previous page's offset. A page marked reviewed, or brought
        // back, changes every row under the same index, so it counts as a change of page
        // (#1576 lane 1): the reader who pressed Mark Page Reviewed at the foot of a page would
        // otherwise be left at the foot of the next.
        .id([vm.currentPage, vm.bulkMarkGeneration])
        // Row L178: a page's lines are cut when it's shown, and the next page's after them.
        .task(id: vm.pageOnScreen) { await vm.cutLines() }
    }

    /// The paged result rows — extracted so the List can hold them AND the beyond-library
    /// section without re-nesting this already-large ForEach.
    ///
    /// In a ranking of a held list the rows it could not rank follow a line that counts them (#1577 lane 4, rule 4).
    ///
    /// Each row is one button, so VoiceOver reads it as one element, by the label
    /// `SearchResultAccessibility` composes from what the row draws (#1684).
    private var resultRows: some View {
            let unrankedTail = vm.unrankedTail
            return ForEach(vm.pagedResults) { result in
                // The row's tags, which it draws as chips, names in its label and offers as actions.
                let chips = UserTag.chips(for: result.userTagIds, among: vm.availableUserTags)
                let moreContent = SearchResultAccessibility.moreContent(for: result)
                if result.id == unrankedTail?.firstId, let count = unrankedTail?.count {
                    Text(SearchLayerCopy.unrankedHeader(count))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("search.layer.unranked")
                }
                Button {
                    // #1576 lane 3: in selection a tap picks the row, and its menu opens it.
                    if vm.resultSelection.isSelecting {
                        vm.toggleSelection(of: result)
                    } else {
                        openResult(vm.makeEntry(from: result))
                    }
                } label: {
                    HStack(alignment: .top, spacing: 10) {
                        if vm.resultSelection.isSelecting {
                            ResultSelectionMark(isSelected: vm.resultSelection.contains(result.id))
                        }
                        SearchResultRow(
                            result: result,
                            chips: chips,
                            onUserTagTap: { tagId in
                                // In selection a chip is part of its row: it picks, and narrows nothing.
                                guard !vm.resultSelection.isSelecting else {
                                    vm.toggleSelection(of: result)
                                    return
                                }
                                filterResults(byUserTag: tagId)
                            }
                        )
                    }
                }
                .buttonStyle(.plain)
                .modifier(StandsInResults(id: result.id))
                // #1684: the label replaces everything the row draws, so it says the row as drawn,
                // heading first. It had been the heading alone.
                .accessibilityLabel(SearchResultAccessibility.label(for: result, tags: chips))
                // #1577 lane 3: the label said nothing of a ranked row's score. The chip's figure is
                // the row's value, for VoiceOver and for a UI test.
                .accessibilityValue(result.semanticScore.map(SemanticScoreCopy.accessibilityValue(for:)) ?? "")
                // #1684: the snippet on request, in VoiceOver's More Content, not read with the row.
                .accessibilityCustomContent(
                    AccessibilityCustomContentKey(Text(moreContent?.label ?? ""), id: "search.result.snippet"),
                    moreContent.map { Text($0.text) })
                // The trait is what tells VoiceOver a row is picked; the mark is hidden from it.
                .accessibilityAddTraits(vm.resultSelection.contains(result.id) ? .isSelected : [])
                .accessibilityHint(vm.resultSelection.isSelecting ? ResultSelectionCopy.rowHint : "")
                // Checklist mode (#189-D): swipe (and the context menu) to mark a result
                // reviewed — hides it without opening it. Only offered while checklist mode is on.
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    if vm.checklistMode && !vm.resultSelection.isSelecting {
                        Button {
                            vm.markReviewed(volumeId: result.volumeId, documentId: result.documentId)
                        } label: {
                            Label(String(localized: "search.checklist.markReviewed.short",
                                         defaultValue: "Reviewed"),
                                  systemImage: "checkmark.circle")
                        }
                        .tint(.green)
                    }
                }
                #if os(iOS)
                // The row opens the document IN THIS window by default (push); on Stage Manager, offer
                // "Open in New Window" as the explicit alternative that keeps the results list visible
                // alongside while several documents are opened in turn.
                .contextMenu {
                    if vm.resultSelection.isSelecting {
                        // #1576 lane 3: the row's tap is picking, so its menu is how it is opened.
                        Button {
                            openResult(vm.makeEntry(from: result))
                        } label: {
                            Label(ResultSelectionCopy.open, systemImage: "arrow.up.right.square")
                        }
                        if opensAuxWindows {
                            Button {
                                appState.openAuxWindow(DocumentWindowID(
                                    volumeId: result.volumeId,
                                    documentId: result.documentId,
                                    header: result.header
                                ), from: sceneID, using: openWindow)
                            } label: {
                                Label(
                                    String(localized: "search.result.openInNewWindow",
                                           defaultValue: "Open in New Window"),
                                    systemImage: "rectangle.badge.plus"
                                )
                            }
                        }
                    } else {
                        if vm.checklistMode {
                            Button {
                                vm.markReviewed(volumeId: result.volumeId, documentId: result.documentId)
                            } label: {
                                Label(String(localized: "search.checklist.markReviewed",
                                             defaultValue: "Mark Reviewed"),
                                      systemImage: "checkmark.circle")
                            }
                            Divider()
                        }
                        if opensAuxWindows {
                            Button {
                                appState.openAuxWindow(DocumentWindowID(
                                    volumeId: result.volumeId,
                                    documentId: result.documentId,
                                    header: result.header
                                ), from: sceneID, using: openWindow)
                            } label: {
                                Label(
                                    String(localized: "search.result.openInNewWindow",
                                           defaultValue: "Open in New Window"),
                                    systemImage: "rectangle.badge.plus"
                                )
                            }
                        }
                        Button {
                            // #241: on a Stage-Manager iPad the neighbor list opens as its own
                            // window, so it survives opening result after result from this list
                            // — the same reason `openResult` prefers a document window above.
                            // Elsewhere (iPhone, iPads without Stage Manager) it stays a sheet.
                            if opensAuxWindows {
                                appState.openAuxWindow(ArchivalNeighborsRequest.document(
                                    volumeId:     result.volumeId,
                                    documentId:   result.documentId,
                                    documentYear: result.dateISO.flatMap { Int($0.prefix(4)) }
                                ), from: sceneID, using: openWindow)
                            } else {
                                archivalNeighborsTarget = ArchivalNeighborsDocKey(
                                    volumeId:     result.volumeId,
                                    documentId:   result.documentId,
                                    documentYear: result.dateISO.flatMap { Int($0.prefix(4)) }
                                )
                            }
                        } label: {
                            Label(
                                String(localized: "search.result.archivalNeighbors",
                                       defaultValue: "Archival Neighbors…"),
                                systemImage: "archivebox"
                            )
                        }
                        // #1576 lane 2: the result's document into a collection, without opening it.
                        Divider()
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
                        // #1576 lane 3: into selection, with this row picked. Not over a first page (row L178), whose
                        // list is still being read.
                        Button {
                            vm.beginSelecting(with: result)
                        } label: {
                            Label(ResultSelectionCopy.selectRow, systemImage: "checkmark.circle")
                        }
                        .disabled(vm.isShowingFirstPage)
                    }
                }
                // The same command as a VoiceOver action, which reaches a row's actions without
                // opening its menu (#1576 lane 2).
                .accessibilityAction(named: Text(BulkResultCopy.addToCollection)) {
                    bulkRequest = addToCollectionRequest(for: result)
                }
                .accessibilityAction(named: Text(BulkResultCopy.addTags)) {
                    bulkRequest = addTagsRequest(for: result)
                }
                #endif
                // #1684: a tag chip is a button inside the row's button, which VoiceOver cannot reach,
                // so each chip's filter is an action on the row, after the two above. Not in
                // selection, where a chip picks its row as the row's own activation does.
                .accessibilityActions {
                    if !vm.resultSelection.isSelecting {
                        ForEach(chips) { chip in
                            Button(SearchResultAccessibility.filterAction(tagName: chip.name)) {
                                filterResults(byUserTag: chip.id)
                            }
                        }
                    }
                }
            }
    }

    /// Narrows the search to the documents that carry a tag, as a tap on a result's tag chip does
    /// outside selection, and as the row's VoiceOver action for the chip does (#1684).
    ///
    /// - Parameter tagId: The tag's id, as the index stores it.
    private func filterResults(byUserTag tagId: String) {
        guard let uuid = UUID(uuidString: tagId) else { return }
        vm.selectedUserTagIds.insert(uuid)
        Task { await runSearch() }
    }

    #if os(iOS)
    /// The selection bar, in the actions bar's slot (#1576 lane 3). Add to Collection makes its
    /// request from the picked rows as they stand in the list now, and the sheet reads that
    /// request and nothing else.
    private var selectionBar: some View {
        ResultSelectionBar(
            count: vm.resultSelection.count,
            pageRowCount: vm.pagedResults.count,
            shownCount: vm.displayedResults.count,
            canAdd: vm.canAddSelectionToCollection,
            // Said under each command it dims, in the Actions menu (#1683).
            addRefusal: vm.selectionExceedsAddLimit
                ? ResultSelectionCopy.overLimit(CollectionDocumentDiscovery.bulkDocumentLimit) : nil,
            showsMarkReviewed: vm.checklistMode,
            outcomeMessage: vm.bulkOutcome?.message,
            outcomeSerial: vm.bulkOutcomeSerial,
            announcedSerial: $announcedOutcome,
            rowGlyphSize: FRUSTheme.cappedGlyphSize(actionGlyphSize, base: 20,
                                                    maxScale: FRUSTheme.barGlyphMaxScale),
            done: { vm.endSelecting() },
            selectPage: { vm.selectPage() },
            selectAllShown: { vm.selectAllShown() },
            selectNone: { vm.selectNone() },
            addToCollection: {
                bulkRequest = BulkResultRequest(.addToCollection, results: vm.selectedResults,
                                                fromMeaningSearch: vm.resultsAreSemantic)
            },
            addTags: {
                bulkRequest = BulkResultRequest(.addTags, results: vm.selectedResults,
                                                fromMeaningSearch: vm.resultsAreSemantic)
            },
            markReviewed: { vm.markSelectionReviewed() })
    }

    /// The line a selection adds above the results (#1576 lane 3): what the last command did. Nothing
    /// outside selection. Why Add to Collection is dimmed is said in the Actions menu (#1683).
    @ViewBuilder
    private var selectionStatus: some View {
        if vm.resultSelection.isSelecting {
            ResultSelectionStatus(
                outcome: vm.bulkOutcome,
                undo: {
                    vm.undoBulkOutcome(removingEntries: { ids in
                        try CollectionDocumentDiscovery.removeEntries(withIds: ids, modelContext: modelContext)
                    }, removingTagAssignments: { ids in
                        try UserTagAdmin.removeAssignmentsAndIndex(
                            withIds: ids, context: modelContext, pipeline: appState.indexingPipeline)
                    })
                })
        }
    }

    /// The request to add one result row's document to a collection (#1576 lane 2): the row's
    /// document and the engine that listed it, taken now, so that the sheet reads nothing that a
    /// search completing behind it could change.
    private func addToCollectionRequest(for result: SearchResult) -> BulkResultRequest? {
        BulkResultRequest(.addToCollection, results: [result], fromMeaningSearch: vm.resultsAreSemantic)
    }

    /// The request to add tags to one result row's document (#1576 lane 5), frozen as the
    /// collection's is.
    private func addTagsRequest(for result: SearchResult) -> BulkResultRequest? {
        BulkResultRequest(.addTags, results: [result], fromMeaningSearch: vm.resultsAreSemantic)
    }
    #endif
}

// MARK: - NarrowingChipLabel (L170)

/// A filter in use, as *Narrowed by* has it over the results on iPhone and iPad: what it is, and the ✕ that says a tap takes it
/// off. The whole chip is the button, which its host makes.
///
/// The ✕ grows with the words. Until L170 it was 8 points at every text size, so at the largest it was a speck beside words
/// more than three times as tall as they are at the usual one (the owner's answer 860).
///
/// Version history:
///   1.0 — L170: moved out of `SearchView`, with the ✕ scaled
struct NarrowingChipLabel: View {

    /// What the chip says: the filter's value.
    let text: String

    /// How tall the ✕ is: 8 points at the usual text size.
    @ScaledMetric(relativeTo: .caption) private var crossSize: CGFloat = 8

    var body: some View {
        HStack(spacing: 3) {
            Text(text)
                .font(.caption)
                .lineLimit(1)
            Image(systemName: "xmark")
                .font(.system(size: crossSize, weight: .semibold))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.accentColor.opacity(0.12), in: Capsule())
        .foregroundStyle(Color.accentColor)
    }
}

// MARK: - ChecklistReviewedObserver

/// A zero-size, always-mounted observer that keeps the search view model's
/// `readSinceEnabledKeys` in sync with the local reading history while checklist mode is on
/// (#189-D). Backed by a live `@Query`, so a document opened by *any* means — pushed in place,
/// opened in a Stage-Manager sibling window, reached from timeline mode, or even read from
/// another screen — updates the reviewed set the moment its `ReadingHistoryEntry` lands, with no
/// fragile navigation/scene-phase triggers. Re-created (via `.id(enabledAt)`) whenever the anchor
/// moves (mode re-enable or a new search), so it always queries against the current cutoff.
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
        entries.map { SearchViewModel.reviewedKey(volumeId: $0.volumeId, documentId: $0.documentId) }
    }

    private func push() { onKeys(Set(reviewedKeys)) }
}

// MARK: - SearchResultRow

private struct SearchResultRow: View {
    let result: SearchResult
    /// The row's tag chips, `UserTag.chips(for:among:)` over the parent's `vm.availableUserTags`:
    /// the parent reads them too, for the row's label and its actions (#1684).
    let chips: [UserTagChip]
    let onUserTagTap: (String) -> Void

    /// Global default snippet length and this surface's override (#189-C); observed so the row
    /// re-renders live when either is changed in Settings or the search filter panel.
    @AppStorage(SearchDefaults.snippetLineCountKey) private var globalSnippetLines = SearchDefaults.defaultSnippetLineCount
    @AppStorage(SearchDefaults.snippetLineCountMainOverrideKey) private var snippetOverride = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            // Header + document number
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                // The chip is withheld when the indexed header already opens with its own number —
                // otherwise the row reads "251. 251. Memorandum…" and a 390-pt row's first line is a
                // repeated number (X-2 / P-5).
                if let num = result.documentNumber,
                   !DocumentHeaderDisplay.headerRepeatsNumber(result.header, number: num) {
                    Text("\(num).")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text(DocumentHeaderDisplay.trimmedHeader(result.header))
                    // .headline (17pt semibold) is correct for iOS list rows; on macOS
                    // in the inspector panel .body is more appropriate for the density.
                    #if os(macOS)
                    .font(.body)
                    #else
                    .font(.headline)
                    #endif
                    .lineLimit(2)
            }

            // Dateline — or, for a row whose text prints none, the day or span the index dates it
            // by (index version 70): a section's row is dated by the documents it holds, and a
            // meeting's list of those present said no day.
            if let dateline = result.dateline ?? result.drawnDate {
                Text(dateline)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            // Volume ID
            Text(result.volumeId)
                .font(.caption)
                .foregroundStyle(.tertiary)

            // Snippet — render <b>…</b> markers as highlighted text, clamped to the user's
            // chosen line count (#189-C).
            if !result.snippet.isEmpty {
                SearchSnippetView(snippet: result.snippet)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(SearchDefaults.effectiveSnippetLineCount(global: globalSnippetLines, override: snippetOverride))
                    .padding(.top, 1)
            } else if result.awaitsSnippet {
                AwaitedSnippetLines(count: SearchDefaults.effectiveSnippetLineCount(global: globalSnippetLines,
                                                                                    override: snippetOverride))
                    .font(.caption)
                    .padding(.top, 1)
            }

            // Classification chip (Source Explorer Phase 5) — the source note's marking, else
            // the one the index stores, which since index version 72 is the marking a 1932–1954
            // document prints in its opener. Both are on the row, so no per-row query is added.
            if let marking = result.classificationMarking {
                ClassificationChip(marking: marking)
                    .padding(.top, 1)
            }

            // Document-type badges
            // Meaning mode's score, in the shared chip every semantic surface uses. Sits
            // above the badges so a row that is also an editorial note shows both.
            if let semanticScore = result.semanticScore {
                SemanticScoreChip(score: semanticScore)
            }
            if result.isEditorialNote || result.isFrontMatter {
                HStack(spacing: 6) {
                    // The badges' words are the label's too (#1684).
                    if result.isEditorialNote {
                        Label(SearchResultAccessibility.editorialNoteBadge, systemImage: "text.badge.checkmark")
                            .font(.caption2)
                            .foregroundStyle(.purple)
                    }
                    if result.isFrontMatter {
                        Label(SearchResultAccessibility.frontMatterBadge, systemImage: "doc.text")
                            .font(.caption2)
                            .foregroundStyle(.teal)
                    }
                }
            }

            // User tag chips: one per stored id the reader's tag list names (#1591), so a chip
            // shows a name and never a raw UUID, and a row with none draws no empty strip.
            if !chips.isEmpty {
                SearchTagChipsRow(
                    chips: chips,
                    systemImage: "person.crop.circle.badge.plus",
                    onTap: onUserTagTap
                )
            }
        }
        .padding(.vertical, 4)
        // #312 follow-up: full-row tap target (frame widens, contentShape makes the widened area
        // hit-testable; the enclosing row Button is `.buttonStyle(.plain)`, which hit-tests only
        // opaque content). NOTE this row nests its own tag chips: contentShape on the parent should
        // not shadow them, since SwiftUI hit-tests children before the parent's shape — if a chip
        // tap ever starts opening the document instead of filtering by the tag, this pair is the
        // first thing to suspect.
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}

// MARK: - AwaitedSnippetLines (row L178)

/// The place of a row's lines while they're being cut, on both search surfaces: as many empty lines as the row will draw, so
/// that nothing below it moves when they come. They take a few thousandths of a second, and VoiceOver passes over them.
struct AwaitedSnippetLines: View {
    /// How many lines the row draws of a snippet.
    let count: Int

    var body: some View {
        Text(verbatim: " ")
            .lineLimit(count, reservesSpace: true)
            .accessibilityHidden(true)
    }
}

// MARK: - SearchSnippetView

/// Renders an FTS5 snippet where `<b>` / `</b>` delimiters mark matched terms.
///
/// Matched terms are shown in the accent colour with medium weight; the surrounding
/// context text uses the inherited foreground style. Mirrors `SnippetView` in
/// `SearchSheet.swift` (used by the macOS search sheet and iOS search view).
struct SearchSnippetView: View {
    /// The raw snippet with `<b>…</b>` match markers.
    let snippet: String

    var body: some View {
        (try? AttributedString(styledSnippet(snippet), including: \.swiftUI))
            .map { Text($0) } ?? Text(plainSnippet)
    }

    private var plainSnippet: String {
        snippet
            .replacingOccurrences(of: "<b>", with: "")
            .replacingOccurrences(of: "</b>", with: "")
    }

    private func styledSnippet(_ raw: String) throws -> AttributedString {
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
                span.swiftUI.foregroundColor = .accentColor
                span.swiftUI.font = .caption.weight(.medium)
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

// MARK: - SnippetLengthOverridePicker

/// A per-surface snippet-length override picker (#189-C): "Follow global" (`0`) plus 1…10 lines.
/// Bound to a persisted `@AppStorage` override; `0` defers to the global default set in Settings.
/// Reused by the main search filter panel and the add-document sheet.
struct SnippetLengthOverridePicker: View {
    /// The per-surface override binding (`0` = follow the global default).
    @Binding var override: Int

    var body: some View {
        Picker(String(localized: "search.snippet.override.label", defaultValue: "Preview length"),
               selection: $override) {
            Text(String(localized: "search.snippet.override.followGlobal",
                        defaultValue: "Same as Settings")).tag(0)
            ForEach(1...10, id: \.self) { n in
                Text(SearchDefaults.snippetLinesLabel(n)).tag(n)
            }
        }
    }
}

// MARK: - SearchTagChipsRow

/// Horizontally scrolling row of tappable user-tag chips for a search result.
///
/// `chips` is `UserTag.chips(for:among:)`: one for each stored tag id the reader's tag list
/// names. An id it does not name has no chip (#1591); the row used to print the id itself.
private struct SearchTagChipsRow: View {
    let chips: [UserTagChip]
    let systemImage: String
    let onTap: (String) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(chips) { chip in
                    let tagId = chip.id
                    let name = chip.name
                    Button {
                        onTap(tagId)
                    } label: {
                        Label(name, systemImage: systemImage)
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.quaternary, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    // Inside the row's button VoiceOver does not reach the chip: the row offers
                    // the same words as an action (#1684).
                    .accessibilityLabel(SearchResultAccessibility.filterAction(tagName: name))
                }
            }
        }
    }
}

#if os(iOS)

// MARK: - SearchTipsSheet

/// The search-syntax reference on iOS and iPadOS (#1299): the shared `SearchTip.syntaxRows` and the iOS filter notes,
/// in a sheet.
///
/// Shaped like `GlossaryLookupView` — a `NavigationStack` and a `List`, with an inline title and a navigation-bar
/// **Done**, which is also where `UITestPresentation.dismissAnyPresentation` looks for it — and presented at medium and
/// large detents, so at medium the search field stays visible above while the reader works from the tips. On a
/// regular-width iPad the sheet is a form sheet and the detents do not apply.
///
/// **In Meaning mode it shows the Meaning-mode note INSTEAD of the rows** (owner decision Q3). A meaning search reads
/// the words as a whole, so every row would be false there; a reader who typed operators and saw no Boolean behaviour
/// is the one most likely to open this, and the note says why.
///
/// No row sizes are fixed, so the list wraps and scrolls at every text size. `SearchTipsSheetTests` opens it from each
/// tap-reachable entry point and scrolls to its last row at AX5.
///
/// Version history:
///   1.0 — #1299: initial implementation
struct SearchTipsSheet: View {

    /// The engine the Search screen is in; Meaning mode shows the note in place of the rows.
    let searchMode: SearchMode

    @Environment(\.dismiss) private var dismiss

    /// The title of the links that open this sheet from the pre-search screen and the Query Inspector. Localized.
    static var linkTitle: String {
        String(localized: "search.tips.link", defaultValue: "Search tips")
    }

    var body: some View {
        NavigationStack {
            List {
                if searchMode == .meaning {
                    Section {
                        SearchTipNoteRow(note: .meaningMode)
                    }
                } else {
                    Section {
                        ForEach(SearchTip.syntaxRows) { tip in
                            SearchTipRow(tip: tip)
                        }
                    } header: {
                        Text(String(localized: "search.tips.section.syntax", defaultValue: "Typing a search"))
                    }
                    Section {
                        ForEach(SearchTipNote.filterNotesIOS) { note in
                            SearchTipNoteRow(note: note)
                        }
                    } header: {
                        Text(String(localized: "search.tips.section.filters", defaultValue: "Filters and scope"))
                    }
                }
            }
            .navigationTitle(String(localized: "search.tips.title", defaultValue: "Search Tips"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "search.done", defaultValue: "Done")) { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

/// One syntax row of the Search Tips sheet: the example as a verbatim chip, then what it does.
///
/// **One accessibility element**, read as the spoken example and then the detail. The chip's own text is not read: how
/// VoiceOver speaks `-`, `*`, `=` and quotation marks depends on the reader's punctuation setting, and the spoken form
/// names each one in words. The identifier is for UI tests and is never spoken.
private struct SearchTipRow: View {

    /// The row to show.
    let tip: SearchTip

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Verbatim: this is syntax to type exactly, never a localization key.
            Text(verbatim: tip.example)
                .font(.body.monospaced())
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 4))
            Text(tip.detail)
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(tip.accessibilityLabel)
        .accessibilityIdentifier("search.tips.row.\(tip.id.rawValue)")
    }
}

/// One note of the Search Tips sheet: what a filter does, where the scope lives, or, in Meaning mode, why none of the
/// syntax applies.
private struct SearchTipNoteRow: View {

    /// The note to show.
    let note: SearchTipNote

    var body: some View {
        Text(note.text)
            .font(.callout)
            .foregroundStyle(note == .meaningMode ? .primary : .secondary)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("search.tips.note.\(note.rawValue)")
    }
}

// MARK: - SearchTipsPresenter

/// Presents `SearchTipsSheet` for `SearchView`, and reads the Find menu's request for it (#1299).
///
/// A modifier so `SearchView`'s body chain, already at the type-checker's limit, gains one call rather than three.
///
/// **The request is read only while the view is on screen.** The Find menu raises the Search tab and asks for the tips
/// in the same turn; a `SearchView` alive in a hidden tab would otherwise consume the request and ask a sheet to present
/// from a view that is not in the window. Unread, the request waits for `onAppear`, which the tab switch delivers — and
/// which a document pushed from the results does not take away, because this modifier sits on the navigation stack
/// itself, so the sheet still opens over a document being read.
private struct SearchTipsPresenter: ViewModifier {

    /// Whether the sheet is showing — `SearchView.showSearchTips`.
    @Binding var isPresented: Bool

    /// The Search screen's engine, which decides whether the sheet shows the rows or the Meaning-mode note.
    let searchMode: SearchMode

    /// `AppState.pendingSearchTips`, observed for a request that arrives while the view is alive.
    let pendingRequest: Handoff<Bool>?

    /// Consumes the request and opens the sheet if it was addressed here — `SearchView.consumePendingSearchTips`.
    let consume: @MainActor () -> Void

    /// Whether the host is on screen: set on appear, cleared on disappear.
    @State private var isOnScreen = false

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $isPresented) {
                SearchTipsSheet(searchMode: searchMode)
            }
            .onAppear {
                isOnScreen = true
                consume()
            }
            .onDisappear { isOnScreen = false }
            .onChange(of: pendingRequest) { _, request in
                if request != nil, isOnScreen { consume() }
            }
    }
}

// MARK: - SearchFieldRequest

/// Reads the Find menu's request for the cursor in Search's field (row L196, #2418), only while `SearchView` is on screen, as
/// `SearchTipsPresenter` reads the one for the tips and for its reasons.
private struct SearchFieldRequest: ViewModifier {

    /// `AppState.pendingSearchField`, observed for a request that arrives while the view is alive.
    let pending: Handoff<Bool>?

    /// Consumes the request if it was addressed here — `SearchView.consumePendingSearchField(in:)`.
    let consume: @MainActor (WindowCover) -> Void

    /// Whether the host is on screen: set on appear, cleared on disappear.
    @State private var isOnScreen = false

    /// The window, which can say whether another screen is over this one.
    @State private var window = WindowCover()

    func body(content: Content) -> some View {
        content
            .background(WindowCoverReader(cover: window))
            .onAppear {
                isOnScreen = true
                consume(window)
            }
            .onDisappear { isOnScreen = false }
            .onChange(of: pending) { _, request in
                if request != nil, isOnScreen { consume(window) }
            }
    }
}

#endif

// MARK: - SearchFinishAnnouncer (#1918, A11Y-2)

/// Says a search's outcome to VoiceOver on both platforms' search screens (the review's A11Y-2): each completed search
/// through the host's `finished`, which reads its own screen, and each error as it appears.
///
/// A modifier rather than two `onChange`s in each host's chain: the Mac window's chain is at the type checker's limit,
/// and one of its two more observers would not type-check in reasonable time.
///
/// Version history:
///   1.0 — #1918 (L18, A11Y-2): initial implementation
struct SearchFinishAnnouncer: ViewModifier {

    /// The host's `executedSearchVersion`, which moves once per completed search.
    let version: Int
    /// The error the host shows in place of results, or `nil`.
    let error: String?
    /// Says what the completed search found.
    let finished: () -> Void

    func body(content: Content) -> some View {
        content
            .onChange(of: version) { _, _ in finished() }
            .onChange(of: error) { _, error in
                if let error { AccessibilityNotification.Announcement(error).post() }
            }
    }
}
