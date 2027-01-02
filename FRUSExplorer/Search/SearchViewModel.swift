// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData
import Observation

// MARK: - SearchViewModel

/// Manages state and business logic for the Search view.
///
/// Holds the full set of search parameters and drives the results list.
/// Binds directly to `SearchService` for FTS5 queries.
///
/// ## Project Defaults
/// Call `applyProjectDefaults(_:)` after init to pre-populate filters from
/// the active project's default date range and subject tag IDs.
///
/// ## Lifecycle
/// 1. Init with `searchService`.
/// 2. `SearchView` feeds `availableUserTags` from a live `@Query`, so a tag created
///    elsewhere (e.g. the research-note editor) appears as a filter chip without a restart.
/// 3. Optionally call `applyProjectDefaults(_:)` if a project is active.
/// 4. Call `search()` when the user submits.
///
/// ## Suffix Wildcard Limitation
/// Only prefix wildcards are supported by FTS5 (e.g. `negoti*`). The `*`
/// is appended automatically to `prefixWildcard`. Suffix wildcards (`*ate`)
/// are not valid FTS5 syntax and are not exposed in the UI.
///
/// Version history:
///   1.0 — Session 16: initial implementation
///   1.1 — Session 38: `documentTypeFilter` property added
///   1.2 — Session 40: `personRefText` property and `applyParameters(_:)` added
///   1.3 — Session 62: `showFilterPanel` semantics changed from inline panel to sheet flag
///   1.4 — Session 100: `appState` property for logEvent(.searchSubmit) after search()
///          (both removed in Wave R-2a — see the last entry)
///   1.5 — Session 130: `searchHardLimit = 500` passed to `searchService.search()`; iOS
///          was silently capped at `defaultPageSize = 20` (the macOS VM already used 7 500)
///   1.6 — Session 2026-06-08: `phrase`, `prefixWildcard`, `booleanMode`, and
///          `excludedTermsText` are no longer user-editable — `SearchFilterView`'s
///          "Advanced Text" controls were removed in favour of `FTS5InlineQueryParser`
///          inline syntax in the main search box. The properties remain solely so
///          `applyParameters(_:)` can restore older `SavedSearch`/`pendingSearch`
///          snapshots without data loss.
///   1.7 — Session 163: add `selectedSubseriesIds` + `availableVolumes` for the
///          advanced-filter volume/subseries pickers; `effectiveVolumeIds` unions the
///          two selections; `applyParameters`/`reconstructScope` round-trip a flat
///          `volumeIds` scope back into the two pickers.
///   1.8 — Session 2026-07-04 (macOS UI audit C4): `advancedFilterSignature` added —
///          Equatable fingerprint of the applied advanced-filter fields, observed by
///          the macOS Search window's live filter popover to apply edits immediately.
///   Session 09: `selectedSubjectTagIds` live state removed — persisted subject ids
///         no longer echo into `hasActiveFilters`, emitted parameters, or new
///         `SavedSearch` records (the filter is inert).
///   1.9 — Wave R-4 (2026-07-26): `recordSearchHistory(projectId:in:defaults:)` added —
///          the iOS producer for `SearchHistoryEntry`, which until now had exactly one
///          writer and it was `MacSearchViewModel` (`#if os(macOS)`). An iOS-only
///          researcher's Project Home "Searches Run" tile was therefore structurally
///          always 0 and its Recent Searches card permanently empty. Mirrors the macOS
///          writer's semantics exactly, including the `submittedQuery` de-duplication
///          that keeps a filter/scope-only re-run from minting a second row.
///   2.0 — Wave R-2a: the `.searchSubmit` session event and the `appState` back reference it
///          needed are gone. `SearchHistoryEntry` is the only record of a search now, on both
///          platforms; `ResearchTrailMigration` brings the events earlier builds wrote across,
///          de-duplicated against the entries R-4's producer already wrote.
///   2.1 — #1297 round 1: `queryInspectorRefreshKey`, the iOS Query Inspector's refresh key — the whole
///          parameter set, where `SearchView` had keyed the refresh on `keywords` alone.
///   2.2 — #1297 round 2: `queryInspectorRefreshKey` is `QueryInspector.Inputs`, the fields the inspection reads, so a
///          person filter's relabel or anchor capture, or the boolean mode, no longer restarts the refresh and wipes
///          the scoped counts and zero-result blame (A3).
///   2.3 — #1299: `search()` passes a failure through `SearchQueryRefusal.readable(_:for:)`, so a query the parse refuses
///          (`-korea`, groups nested past 32) shows a message pointing at Search Tips, and — since the #1299 follow-up —
///          a query that parses with document text, summaries and research notes all off shows one naming Filters ▸
///          Search Scope. Both showed "The operation couldn’t be completed. (FRUSExplorer.FTS5Error error 5.)";
///          `SearchRefusalMessageTests` measured that on four refused queries and on those three toggles off first.
///   2.4 — #1584, #1597, #1598: `resultSetScope` is composed here, from `lastFetchLimit` and the new
///          `resultsAreSemantic`, both now written with the rows; `switchSearchMode(to:)` clears a search the new
///          engine cannot run and restores it on the way back; `applyHandoff(_:)` runs a hand-off that names a
///          search as a keyword search; the engine is held as `MeaningSearchRunning`
///   2.5 — #1577 lane 2: `executedRoute`, an `ExecutedSearchRoute`, is what is written with the rows, and
///          `resultsAreSemantic` reads it; `offersReadings` is the readings' door, asked of the field's engine and
///          of the rows' route
///   2.6 — FRUS Explorer Light: `sortedResults` is `SearchSortOrder.sorted(_:)`, the kit's date order, which the
///          macOS view model and the web edition sort by too; this file's copy of the comparator is gone
///   2.7 — #1648: `search()` numbers its run (`SearchRunLedger`), asks once after its last wait whether a later search
///          has replaced it, writes nothing if one has, and returns `true` when none has; a switch of engine and
///          `replaceSearchesUnderWay()` replace the runs under way, so a run sent before them cannot land after, and
///          `isSearchingWithNoWords` tells the emptied field a hand-off's own search from one to replace
///   2.8 — #1680: a keyword run's fetch is a task of its own (`keywordFetchUnderWay`), and whatever replaces the
///          run cancels it (`startRun()`, `replaceRunsUnderWay()`), so the kit stops its statements and the search
///          that replaced it no longer waits for them
///   2.9 — #1577 lane 4: Search Within These Results. `holdBase(meaningAvailable:)` holds the list on screen as a
///          `PinnedResultBase`, the field then runs the other engine inside it (`search()`'s layer), and
///          `leaveBase()` puts the list and its figures back with no search. Every hand-off leaves the base; Clear
///          Filters does not. A layer never overwrites the base's trail row, and keeps the checklist's marks
///   2.10 — #1577 lane 5: the rules a list is held by, its filters' narrowing, its unranked rows' line and the
///          layer's scope sentences are read from `PinnedResultBase`, `LayeredResultComposer` and
///          `ResultSetScope.describingLayer(over:filtersNarrowed:sortOrder:)`, which the Mac's window reads too; the
///          held list is built from `displayedResults`, in the search's order, as before
///   2.11 — #1577 lane 6: a question over a list held at its ceiling ranks the list's whole match, inside the filters
///          chosen since (`rankWholeMatch(run:base:match:backend:)`), in a task whatever replaces the run cancels, and
///          the trail signs the documents it ranked inside; a UI test can lower the keyword ceiling
///          (`keywordFetchCeiling`)
///   2.12 — #1577 lane 7: `swapLayer(meaningAvailable:recording:)` swaps a held list and the search inside it, by
///          running the other order's two searches through `search()`, each recorded, with the trail's anchor set aside;
///          `layerSwap` is the swap the row offers, and `swapUnderWay` the list the row names while the first search runs
///   2.13 — #1758: `endSearchOnScreen()` takes the search off the screen, as an emptied field does, and the narrowings
///          the facet panel made go with it (`clearFacetNarrowings()`), each while it is still as the panel made it
///   2.14 — #1758: `resultSetScope` carries what narrowed the rows beyond their words (`ResultSetScope.narrowing`), read
///          from the filters they were found under, which a working corpus records
///   2.15 — 2026-11-15: #1905 (L15) — an unnamed subject chip reads *Subject filter*
///   2.16 — 2026-11-15: #1918 (L18, IPS-1) — `filterSheetOpened()` and `filterSheetClosed()`: the Filters sheet's
///          closing runs the search on screen again when the filters changed, or ends it when nothing is left to search
///   2.17 — 2026-11-27: #2013 (L57) — the date filter's two days are read and written in the zone its pickers are in
///          (`dateRangeTimeZone`, `filterDay(of:in:)`, `filterDate(ofDay:in:)`), where they were in GMT; Visualize in
///          Corpus Analytics reads `dateRangeYears`
///   2.18 — 2026-11-27: #2033 (L62) — `applyDateRange(_:)` and `dateRangeDays`, the filter's read of a hand-off's days
///          and its write of the pickers' days, which the Mac's Search window shares; the two conversions forward to
///          the kit's `DateRange.day(of:in:)` and `firstMoment(ofDay:in:)`, which the word cloud converts through too
///   2.19 — 2026-11-29: L73 — `dateRangeRevision`, which the three that set the filter's days from code raise where a
///          day moves, and Filters' two date pickers are keyed by, so the Mac's popover draws the days the filter holds
///   2.20 — 2026-12-04: #2160 (L99) — the date filter holds its two days as days (`dateRangeStartDay`,
///          `dateRangeEndDay`), which the chip, the search and Visualize read; `dateRangeStart` and `dateRangeEnd` are the
///          dates Filters' pickers hold for them, made in `dateRangeTimeZone` at each read, so a day picked stays that day
///          when the device's zone changes, where the date held read as another day; `deviceTimeZoneChanged()` makes the
///          pickers again
///   2.21 — 2026-12-12: #2210 (L124) — the Person filter names a person, not one volume's id for a name:
///          `filterByPerson(_:)` is its pick and `clearPersonFilter()` its clear, and `search()` finds the person again
///          in the index before it runs (`findFilteredPerson()`), so a recalled search cannot open on someone else. One
///          saved with an id that several people have offers them (`peopleToChooseFrom`), and `choosePerson(_:)` is the
///          reader's choice, which the saved search keeps
///   2.22 — L129 (#2223): `workingCorpusNameAlone`, the name the last line under No Results gives a search the applied
///          working corpus alone narrowed, on both platforms
///   2.23 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   2.24 — 2026-12-22 (row L170, the owner's answers 789, 832 and 833): `hasActiveFilters(in:)` counts the fields a search
///          looks in for a Keywords search alone; a document type's chip has its name in Filters; and a Meaning run is
///          recorded by the filters it was sent with
///   2.25 — 2026-12-23 (row L170, the owner's answer 849): the date chip names its days in words, and one day once
///   2.26 — 2026-12-23 (row L178, the owner's answer 862): a search lists 15,000 results, with words or without
///          (`searchHardLimit`; `filterOnlyHardLimit` is gone, and `keywordFetchCeiling` is `listCeiling`). Its rows come
///          without their documents' text (`SearchService.fetchList(parameters:limit:firstPage:wait:show:beforeTheRest:)`), a page's
///          lines are cut when it's shown (`cutLines()`), and a long list's first page is shown while the rest is read
///          (`firstPage`). `displayedResults` is kept rather than sorted at each read
///   2.27 — 2026-12-28 (row L184): a search is kept as it was sent, its filters and its working corpus with its words
///          (`sentSearch`), so the log's row, *No Results* and the facet panel describe the search that ran and not the filters
///          chosen since (#2351). A question on a device with no search model is no row of the log
///          (`SearchHistoryWriter.Ending`, #2348), and one whose words were just searched is a row of its own (the owner's answer
///          938). `listCanHoldFrontMatter(in:)` says where *Include front matter* counts (#2371)
///   2.28 — 2026-12-30 (row L194): `appliedSet`, a set of documents by its record, its name and its keys, in place of a
///          working corpus's four fields. A chart or a word cloud hands over a collection or a saved search to search inside
///          (`take(handedOver:)`), which the next hand-over ends; and a corpus is told from another by its record.
///          `chartOfTheSearch(tagName:volumesName:)` took the place of `dateRangeYears`
///   2.29 — 2026-12-31 (row L199, #2410): `loadUserTagCounts(scope:tags:service:)` has the search service count, as the panel's
///          other numbers are counted, so that the tags' don't wait for a grouping of the index's people. The counts are the same.
///          And `isSearchingForTheSame`, by which Return leaves a search that is under way alone, as on the Mac
///   2.30 — 2026-12-31 (row L195, the owner's answer 1037): a saved search opens inside the working corpus it was saved in, or
///          inside the documents it was saved with, and leaves out what it left out (`leftOut`)
///   2.31 — 2026-12-31 (row L200): front matter left out has a chip in *Narrowed by* (`activeNarrowings`)
///   2.32 — 2026-12-31 (row L218, the owner's answer 1100): so have a project's scope and each of the three other switches of
///          *Search Scope*, and what no search reads doesn't light the filter glyph (`hasActiveFilters(in:)`)
@Observable
@MainActor
final class SearchViewModel {

    // MARK: - Text Search Parameters

    /// Raw text typed into the main search box, in Google-style inline syntax
    /// (`"phrase"`, `term1 OR term2`, `-excluded`, `term*`) — parsed by
    /// `FTS5InlineQueryParser` in `SearchService`.
    var keywords: String = ""

    /// Legacy/backward-compatibility only — **no longer user-editable**.
    ///
    /// Exact phrase — order-sensitive, case-insensitive. Session 2026-06-08 removed
    /// the dedicated "Exact phrase" field from `SearchFilterView`; users now type
    /// `"quoted phrases"` directly into the main search box, where
    /// `FTS5InlineQueryParser` handles them natively. This property is retained only
    /// so `applyParameters(_:)` can faithfully restore older `SavedSearch`/
    /// `pendingSearch` snapshots that still carry a populated `phrase` value.
    var phrase: String = ""

    /// Legacy/backward-compatibility only — **no longer user-editable**.
    ///
    /// Prefix for a wildcard search. `*` is appended automatically. Session
    /// 2026-06-08 removed the dedicated "Prefix wildcard" field from
    /// `SearchFilterView`; users now type `term*` directly into the main search box.
    /// Retained only for `applyParameters(_:)` restoration of older snapshots.
    var prefixWildcard: String = ""

    /// Legacy/backward-compatibility only — **no longer user-editable**.
    ///
    /// How keyword terms are combined. Default `.and`. Session 2026-06-08 removed
    /// the "Keyword mode" (AND/OR) picker from `SearchFilterView`; users now type
    /// `term1 OR term2` directly into the main search box, where mixed AND/OR/NOT
    /// expressions are supported per-query (something this single global mode never
    /// could express). Retained only for `applyParameters(_:)` restoration.
    var booleanMode: FTS5Query.BooleanMode = .and

    /// Legacy/backward-compatibility only — **no longer user-editable**.
    ///
    /// Comma-separated terms that must NOT appear in matching documents. Session
    /// 2026-06-08 removed the "Excluded terms" field from `SearchFilterView`; users
    /// now type `-word` or `NOT word` directly into the main search box. Retained
    /// only for `applyParameters(_:)` restoration of older snapshots.
    var excludedTermsText: String = ""

    // MARK: - Date Range Parameters

    var dateRangeEnabled: Bool = false

    /// The Years facet's applied selection: documents whose **start year** is one of these (#775).
    ///
    /// `nil` = no year-set filter; an empty array matches nothing (see
    /// `SearchParameters.yearKeys`). Separate from `dateRangeEnabled`/`dateRangeStart`/`End`
    /// because a set of years is not an interval — `{1951, 1953}` cannot be written as a range —
    /// and because the two ask different questions: this one is start-year containment, matching
    /// the facet's own bucket rule, while the date range is interval overlap. They AND.
    var facetYearKeys: [String]? = nil

    /// The date filter's From, as a `yyyy-MM-dd` day: what the filter holds, and what the *Narrowed by* chip, the search
    /// (``dateRangeDays``), a search saved from it and Visualize in Corpus Analytics read.
    ///
    /// Until #2160 the filter held two dates and read each one's day in the device's zone at the time of the read, so a
    /// change of zone between a pick and a read moved the day: 22 October 1962 picked on Tokyo's time read as the 21st on
    /// New York's (R9c, on an iPhone 17 Pro). A day held is the same in every zone. The first is the day eighty years
    /// before the view model was made, in the device's zone then, as the first date was.
    private(set) var dateRangeStartDay: String = DateRange.day(
        of: Calendar.current.date(byAdding: .year, value: -80, to: .now) ?? .distantPast, in: .autoupdatingCurrent)
    /// The date filter's To, held as ``dateRangeStartDay`` holds From. The first is the day the view model was made on, in
    /// the device's zone then: it stays that day when the zone changes, where until #2160 it followed the device to
    /// another zone's today.
    private(set) var dateRangeEndDay: String = DateRange.day(of: .now, in: .autoupdatingCurrent)

    /// From's date, as Filters' picker holds it: the first moment of ``dateRangeStartDay`` in ``dateRangeTimeZone``, made
    /// at each read, so the picker shows the day held in whatever zone the device is in. A date set here, as a pick sets
    /// it, is held as the day it falls on in that zone, whatever its time of day: a pick keeps the time of day of the date
    /// the picker held (L57).
    var dateRangeStart: Date {
        get { Self.pickerDate(ofDay: dateRangeStartDay, in: dateRangeTimeZone) }
        set { dateRangeStartDay = Self.filterDay(of: newValue, in: dateRangeTimeZone) }
    }

    /// To's date, as Filters' picker holds it, made from ``dateRangeEndDay`` and set as ``dateRangeStart`` is.
    var dateRangeEnd: Date {
        get { Self.pickerDate(ofDay: dateRangeEndDay, in: dateRangeTimeZone) }
        set { dateRangeEndDay = Self.filterDay(of: newValue, in: dateRangeTimeZone) }
    }

    /// How many times Filters' two date pickers must be made again with the dates that stand for the filter's days: each
    /// time code, not the reader, moves the days (a hand-off's or a recalled search's, ``applyDateRange(_:)``; a facet's
    /// year, ``applyFacetNarrowing(_:)``; a project's defaults, ``applyProjectDefaults(_:)``), and each time the device's
    /// zone changes (``deviceTimeZoneChanged()``), which moves the dates that stand for the same days (#2160). The pickers
    /// are keyed by it (`SearchFilterView`), so each is made again with its day and its bound together: on the Mac a
    /// picker bounded by its partner's day drew the day clamped to the partner's old one when code moved both at once,
    /// with the popover open (L73). A reader's edit leaves it as it is.
    private(set) var dateRangeRevision = 0

    /// The zone Filters' two date pickers show and set the filter's days in: the device's, at the time of each read
    /// (`SearchFilterView.dateRangeSection` puts the pickers in it).
    ///
    /// The filter holds days (``dateRangeStartDay``, ``dateRangeEndDay``). A picker's date is the first moment of its day
    /// in this zone, made at each read (``dateRangeStart``, ``dateRangeEnd``), so the picker shows that day; and a date a
    /// pick sets is held as the day it falls on here, whatever its time of day, so the day held is the day the picker
    /// showed. Until #2013 both ran in GMT: west of UTC a hand-off's 1 October 1962 showed as 30 September, and a pick,
    /// which keeps the time of day of the date the picker held (20:00 after that hand-off in New York, measured by L57),
    /// was written as the day after. Until #2160 the filter held two dates and read their days in this zone at each read,
    /// so a change of the device's zone moved them (R9c). The tests set it, to read and write in a zone of their own and
    /// to change it under a live view model; nothing else does. The Mac's Search window reads and writes its popover's
    /// days through this view model too (``applyDateRange(_:)``, ``dateRangeDays``, #2033).
    @ObservationIgnored var dateRangeTimeZone: TimeZone = .autoupdatingCurrent

    // MARK: - Tag Filter Parameters

    // (The former `selectedSubjectTagIds` live state was removed in Session 09 with the
    // document-level subject taxonomy: the SQL filter is inert, so echoing persisted
    // subject ids here would only fake an "active filter" and write retired ids into
    // new SavedSearch records. `SearchParameters.subjectTagIds` itself survives for
    // persistence stability and is always emitted empty from live state.)
    var selectedUserTagIds: Set<UUID> = []

    // MARK: - Content Scope Parameters

    /// Whether document body content (header, dateline, source note, body text)
    /// is included in the search scope. Seeded from the Settings "Search Defaults"
    /// pane (`SearchDefaults`); per-session changes here do not write back.
    var includeDocumentText: Bool = SearchDefaults.scopeDocuments
    var includeSummaries: Bool = SearchDefaults.scopeSummaries
    var includeNotes: Bool = SearchDefaults.scopeNotes

    // MARK: - Document Type Filter

    /// Which document types to include in results. Seeded from the Settings
    /// "Search Defaults" pane (`SearchDefaults`).
    var documentTypeFilter: DocumentTypeFilter = SearchDefaults.documentTypeFilter

    // MARK: - Front Matter Scope

    /// Whether front-matter prose sections (preface, introduction, prefatoryNote, terms, etc.)
    /// are included in search results. Default `true`.
    var includeFrontMatter: Bool = true

    // MARK: - Person Reference Filter

    /// One volume's id for a person (a `<persName>`'s `ref`), which the search matches in every volume. Empty string
    /// means no filter.
    ///
    /// Two volumes can use one id for two people, so this finds other people's documents too (#2210). The Person filter
    /// set it until 1.1.1; since then it arrives from a search saved by an earlier version, whose person the search finds
    /// or offers as it runs (``personChoices``), and from a person's name in a document when the index has not gathered
    /// that volume's people yet.
    var personRefText: String = ""

    /// Cross-corpus person rollup id (the People browser's "Find all mentions" handoff). Restricts
    /// results to documents mentioning any member of the clustered identity. `nil` means no filter.
    var personRollupId: Int?

    /// Active subject bucket from the results facet (#308) — a position in
    /// ``SubjectBucketVocabulary``. `nil` means no subject filter.
    var subjectBucket: Int?

    /// The durable `category`/`subcategory` identity of ``subjectBucket``. See
    /// `SearchParameters.subjectBucketKey`.
    var subjectBucketKey: String?

    /// Active SUBJECT filter from the Subject Explorer (#1023) — the durable ref. `nil` means no
    /// subject filter. Finer than ``subjectBucket``: a bucket is a `(category, subcategory)` pair
    /// and a subject is one of the ~4.6 subjects inside it.
    var subjectRef: String?

    /// Display name of ``subjectRef`` — the fallback half of the durable key AND what the filter
    /// chip says. Both uses need it: a ref alone cannot be shown to a reader, and after an upstream
    /// re-mint it is the only thing that still resolves.
    var subjectName: String?

    /// Display name for the active `personRollupId`/`personRef` filter, shown in the filter chip.
    var personLabel: String?

    /// Durable `(volumeId, ref)` identity behind `personRollupId` (#747).
    ///
    /// `personRollupId` is a **slot number**: the rollup table is rebuilt wholesale and renumbered
    /// from 1 on every correction and every corpus change, so a chip that holds only the integer
    /// starts filtering to a different person the moment anyone merges two identities. The anchor
    /// is a TEI key and does not move, so it survives the rebuild and re-resolves to the current
    /// slot. A pick from the Person filter sets it (``filterByPerson(_:)``, #2210); every other site
    /// that sets a rollup id has none to give, and a search captures it as it runs.
    var personAnchor: PersonRollupAnchor?

    /// Set when the last rebind dropped the person filter because its anchor no longer resolves,
    /// so the view can say so instead of silently widening the result set.
    var droppedPersonFilterNotice: String?

    // MARK: - Volume & Subseries Filter

    /// **Individually** selected volume IDs (the Volumes picker), distinct from the
    /// subseries selection below.
    ///
    /// Empty = no individual-volume constraint. Populated by the post-indexing
    /// "Search this volume" handoff (`IndexingSummaryCard.onSearchVolume` →
    /// `AppState.pendingSearch` → `applyParameters(_:)`), by the Volumes picker in
    /// `SearchFilterView`, and by analytics drill-in handoffs. The *effective* scope
    /// forwarded to `SearchService` is `effectiveVolumeIds` (the union with the
    /// subseries selection), which `IndexingPipeline.searchDocuments` applies SQL-side.
    var selectedVolumeIds: [String] = []

    /// Selected subseries identifiers (the Subseries picker), e.g. `"1969-76"`.
    ///
    /// Each selected subseries expands to all of its **indexed** volumes (from
    /// `availableVolumes`) when computing `effectiveVolumeIds`. Kept separate from
    /// `selectedVolumeIds` so the two pickers round-trip independently.
    var selectedSubseriesIds: Set<String> = []

    /// Indexed volumes available to the volume/subseries pickers, loaded via
    /// `loadAvailableVolumes(allEntries:indexedIds:)`. Only indexed volumes appear so
    /// users cannot scope to a volume that can never return results.
    var availableVolumes: [VolumeManifestEntry] = []

    // MARK: - Project Scope (#377 Phase 2)

    /// How the active project constrains this search. `.off` (the default) ignores the
    /// project; `.history` gates results to `projectEngagedDocumentKeys`.
    ///
    /// The filter panel exposes the picker only when `projectEngagedDocumentKeys` is
    /// non-empty (i.e. a project is active and has engaged documents), so this stays
    /// `.off` and inert in Global Context.
    var projectScope: ProjectSearchScope = .off {
        // A project's scope chosen in Filters takes the place of the documents that a saved search leaves out (row L195).
        didSet { if projectScope != .off { leftOut = nil } }
    }

    /// The active project's engaged `"volumeId/documentId"` keys, loaded by the view
    /// from live project activity (`ProjectEngagedDocuments`). Empty when no project is
    /// active or the project has engaged no documents.
    ///
    /// When `projectScope == .history`, this becomes `SearchParameters.documentIds`: a
    /// non-empty set gates the FTS query to exactly these documents, and an empty set
    /// (History chosen for a project with no history yet) matches nothing.
    var projectEngagedDocumentKeys: [String] = []

    /// The active project's display name, for the scope picker's label. `nil` in Global
    /// Context.
    var projectScopeName: String?

    /// The volumes the active project's focus subjects are characteristic of (#377 Phase 2b),
    /// resolved by the view from `Project.defaultSubjectTagIds` via `VolumeSubjectProfiles`.
    /// When `projectScope == .focus`, this becomes `SearchParameters.volumeIds` — a discovery
    /// scope over the corpus. Empty when the project has no focus subjects (then `.focus` is
    /// not offered).
    var projectFocusVolumeIds: [String] = []

    /// The Focus-mode "only new to this project" toggle (#377 Phase 2b, default off): when on,
    /// `projectEngagedDocumentKeys` becomes `SearchParameters.excludeDocumentIds`, dropping
    /// documents already collected/annotated/visited so discovery emphasizes fresh material.
    var projectOnlyNew: Bool = false

    /// The volumes a project's focus subjects are characteristic of, resolved via the bundled
    /// volume-subject profiles (#377 Phase 2b). Empty when the project has no focus subjects
    /// or the profiles are unavailable. An in-memory lookup — safe to call synchronously.
    /// Shared by the iOS `SearchView` and the macOS `SearchSheet` so Focus resolves the same
    /// way on both.
    static func focusVolumeIds(for project: Project?) -> [String] {
        guard let project, !project.defaultSubjectTagIds.isEmpty,
              let profiles = VolumeSubjectProfilesStore.shared else { return [] }
        return profiles.volumeIds(forSubjectRefs: project.defaultSubjectTagIds).sorted()
    }

    /// Equatable fingerprint of every advanced-filter field that
    /// `MacSearchViewModel.applyAdvancedFilters()` copies back into its parameters.
    ///
    /// Observed by the macOS Search window (`.onChange` inside the live filter
    /// popover, UI audit C4) so edits apply to the result list immediately instead
    /// of batching on dismiss. Reading it inside a view body registers Observation
    /// tracking on all constituent fields. The legacy non-editable fields (`phrase`,
    /// `prefixWildcard`, `booleanMode`, `excludedTermsText`) are excluded — they
    /// cannot change while the popover is open.
    var advancedFilterSignature: String {
        var parts: [String] = []
        // The days, not the dates the pickers hold for them, which a change of the device's zone moves (#2160).
        parts.append(dateRangeEnabled ? "d1|\(dateRangeStartDay)|\(dateRangeEndDay)" : "d0")
        // #775: the Years facet's set. Without it macOS's `applyAdvancedFilters` never fires on a
        // year selection — the signature is what tells it the filter state changed — so the set
        // would be applied, shown, and silently ignored by the search. Exactly M-1 again.
        parts.append(facetYearKeys.map { $0.sorted().joined(separator: ",") } ?? "y-")
        parts.append(personRefText)
        parts.append(personRollupId.map(String.init) ?? "")
        parts.append(personLabel ?? "")
        parts.append(String(describing: documentTypeFilter))
        parts.append(includeDocumentText ? "1" : "0")
        parts.append(includeSummaries ? "1" : "0")
        parts.append(includeNotes ? "1" : "0")
        // The fourth scope, missing until now: the Mac's live "Include front matter" toggle moved
        // and nothing re-applied. See `AdvancedFilterSignatureTests`, which pins the whole class.
        parts.append(includeFrontMatter ? "1" : "0")
        parts.append(selectedSubseriesIds.sorted().joined(separator: ","))
        // M-1: without this the Mac's `applyAdvancedFilters` never fires on an apply or a clear —
        // the signature is what tells it the filter VM changed — so the corpus was set, shown as
        // applied, and silently ignored by the search. The count is enough to distinguish; the keys
        // themselves can be thousands of strings and this runs on every filter edit.
        // The record as well since row L194: of two corpora with one name and one size, applying the second changed nothing.
        parts.append(appliedSet?.name ?? "")
        parts.append(appliedSet?.record?.id.uuidString ?? "")
        parts.append(String(appliedSet?.documentKeys.count ?? -1))
        parts.append(String(leftOut?.documentKeys.count ?? -1))
        parts.append(selectedVolumeIds.joined(separator: ","))
        // User-tag filter (188-D): sorted for order-independence so toggling a tag perturbs the
        // signature deterministically, which drives the macOS live-apply observer (#212). iOS
        // does not observe this signature, so its behavior is unchanged.
        parts.append(selectedUserTagIds.map(\.uuidString).sorted().joined(separator: ","))
        // Project scope (#377 Phase 2): a scope change must perturb the signature so the
        // macOS live-apply observer copies the resulting gates into `parameters`. Focus mode's
        // "only new" toggle is part of the scope, so it joins the fingerprint too.
        parts.append("ps|\(projectScope.rawValue)|\(projectOnlyNew ? 1 : 0)")
        return parts.joined(separator: "§")
    }

    // MARK: - Results

    var results: [SearchResult] = [] {
        didSet {
            refreshDisplayedResults()
            if currentPage >= totalPages { currentPage = 0 }
            // No rows, no route (#1577 lane 2): an emptied list is a keyword list until rows arrive,
            // whoever emptied it. The view clears the rows itself when the field is emptied.
            if results.isEmpty { executedRoute = .keywords }
            selectionFollowsReplacedResults()
        }
    }
    /// Every document matching the query, uncapped — or `nil` when the count could not be taken.
    ///
    /// ## Why this now exists, having been argued against
    /// The doc comment on `recordSearchHistory` recorded the decision not to have one: "adding
    /// [a count] would put a second FTS5 `COUNT(*)` on every iPhone search to improve a number
    /// nothing yet displays". Both halves have changed. ``ResultSetScope`` displays it — in the
    /// capture warning, in the corpus's own stored provenance, and in the results header — and the
    /// cost turns out not to be a second query's worth of work.
    ///
    /// Measured against the real 6.3 GB store, a filtered count over a date range, as the marginal
    /// cost of running it directly after the search that shares its joins:
    ///
    ///     term            filtered match   search    count     marginal
    ///     petroleum            1,506       0.099 s   0.021 s      21%
    ///     negotiations        35,275       0.974 s   0.104 s      11%
    ///     ambassador          53,388       1.189 s   0.156 s      13%
    ///
    /// Taken cold and alone the same count is 10.96 s — but that is the first touch of the join
    /// pages, and `searchDocuments` pays it already: it emits the identical CTE, joins and WHERE,
    /// differing only by `ORDER BY m.score LIMIT n`, and ordering on a computed score means the
    /// join is evaluated for **every** matched row however small the limit. The expensive part is
    /// not added by counting; it is already the search's.
    ///
    /// `nil` rather than a fallback when the count fails: a wrong total is worse than none here,
    /// since it becomes the denominator stored on a working corpus.
    var totalMatchCount: Int?

    /// The FTS5 expression the last completed search executed, captured during `search()`.
    ///
    /// Recorded there rather than re-derived in `recordSearchHistory` for two reasons: the
    /// renderer lives on the `SearchService` actor and cannot be reached from the synchronous
    /// recorder, and a later re-derivation would describe whatever the parameters are THEN. An
    /// appendix entry has to carry the expression that produced its count.
    var lastRenderedExpression: String?

    var isSearching: Bool = false {
        // No first page outlasts its search, whatever ended it (row L178).
        didSet { if !isSearching { firstPage = nil } }
    }

    /// The first page of the search under way, shown while the rest of its list is read (row L178), or `nil`: its best
    /// matches, with the lines under them, as they'll stand when the list is whole.
    ///
    /// While it stands the last search's list is gone, with everything said of it (``showFirstPage(_:of:)``), so whatever
    /// acts on a list, a save, a reading, Checklist Mode, finds none, and is dimmed by its own rule. It ends when the list
    /// comes, when the search fails, and when another search or anything else replaces this one.
    private(set) var firstPage: SearchFirstPage?

    /// What the header will say once the list is whole, while its first page shows, or `nil` where that isn't known. The
    /// screen keeps its place and says none of it (`SearchFirstPage.scopeWhenWhole(limit:locale:)`).
    var scopeWhenWhole: ResultSetScope? {
        isShowingFirstPage ? firstPage?.scopeWhenWhole(limit: listLimit) : nil
    }

    /// Whether ``firstPage`` is what the list shows. By date no page is known until every row is, so a date order chosen
    /// meanwhile puts it away, and the screen waits for the list as it does for any search by date.
    var isShowingFirstPage: Bool { firstPage != nil && sortOrder == .relevance && readsAsAList }

    /// Whether the results are being read as a list, which `SearchView` says as it runs a search and whenever the reading
    /// changes: a timeline, a concordance or the collocates have no first page to show.
    var readsAsAList = true

    var searchError: String? = nil {
        // #1576 lane 3: an error takes the rows off the screen, and some refusals leave `results`
        // as it was. A selection of rows that are not drawn is one a command must not act on.
        didSet { if searchError != nil { endSelecting() } }
    }
    var hasSearched: Bool = false

    /// The searches this screen has sent, numbered, so that a run a later one replaced writes
    /// nothing when it comes back (#1648). See ``SearchRunLedger``.
    @ObservationIgnored private var searchRuns = SearchRunLedger()

    /// The keyword fetch of the run under way, its rows and its total, held so that whatever replaces
    /// the run can cancel it and the kit stops its statements (#1680). `nil` while no keyword run is
    /// under way. A Meaning run has none: its engine does not stop when cancelled.
    @ObservationIgnored private var keywordFetchUnderWay: Task<SearchListFetch, any Error>?

    /// The ranking of a held list's whole match under way (#1577 lane 6), held for the reason
    /// ``keywordFetchUnderWay`` is: it reads the match's keys and fetches rows through the kit, whose statements
    /// stop when the task is cancelled, and for a common word that can be most of a second, or a minute for an
    /// exact word. `nil` while none is under way.
    @ObservationIgnored private var wholeMatchRankingUnderWay: Task<SemanticSearchBackend.WholeMatchOutcome, any Error>?

    /// The trail's signature of the last Meaning run, written with its rows from the parameters it ran under, so that a
    /// filter changed while it ran is not recorded as one it used (the owner's answer 833). A ranking of a list's whole
    /// match brings its own, of the documents it ranked inside, which no parameter value holds (#1577 lane 6).
    @ObservationIgnored private var meaningSignature = SearchScopeSignature.semanticRouteSignature

    /// Increments once per executed search — a stable `.task(id:)` key for views that
    /// must recompute when a search *runs*, not when its text changes.
    var executedSearchVersion: Int = 0

    /// Which set the Filters ▸ My Tags counts describe, frozen when a search COMPLETES (#1310).
    ///
    /// Set beside every `executedSearchVersion` bump and cleared wherever results are cleared,
    /// rather than derived when the panel opens. `lastRunWasSemantic` and `hasSearched` are both
    /// written BEFORE the await, so a panel opened mid-search would combine the new run's route
    /// with the old run's results and count a set that was never on screen.
    var userTagCountScope: UserTagCountScope?

    // MARK: - Sorting (#305)

    /// Result ordering. `relevance` = FTS5 BM25 (as returned); the date orders use `dateISO`.
    /// Changing it resets to the first page so the user sees the top of the re-sorted list.
    var sortOrder: SearchSortOrder = .relevance {
        didSet {
            guard sortOrder != oldValue else { return }
            refreshDisplayedResults()
            currentPage = 0
        }
    }

    // MARK: - Checklist Mode (#189-D)

    /// True when checklist mode is active. Session-scoped; not persisted (resets on relaunch).
    /// While on, results the user has reviewed this session are hidden.
    var checklistMode: Bool = false {
        didSet { shownRowsChanged() }
    }

    /// The instant checklist mode was last enabled. Documents opened at or after this instant
    /// (per `ReadingHistoryEntry.accessedAt`) are hidden. `nil` while mode is off.
    var checklistEnabledAt: Date?

    /// `(volumeId|documentId)` keys the user opened since `checklistEnabledAt`, fetched from
    /// `ReadingHistoryEntry` by `SearchView` and pushed in (mirrors `availableUserTags`).
    var readSinceEnabledKeys: Set<String> = [] {
        didSet { shownRowsChanged() }
    }

    /// The results the reader marked reviewed this session, by hand or with Mark Page Reviewed,
    /// and the last bulk mark apart so that it can be undone (#1576 lane 1). A lightweight
    /// in-memory value, NOT a fabricated `ReadingHistoryEntry`.
    private(set) var reviewedMarks = ReviewedMarks() {
        didSet { shownRowsChanged() }
    }

    /// `(volumeId|documentId)` keys the reader marked reviewed this session: ``reviewedMarks``' keys.
    /// A read, since #1576: the marks are written through ``markReviewed(volumeId:documentId:)``,
    /// ``markReviewed(_:)`` and ``undoLastBulkMark()``.
    var markedReviewedKeys: Set<String> { reviewedMarks.keys }

    /// The search the checklist's marks belong to, or `nil` while the mode is off (#1576 lane 1).
    ///
    /// A completed search keeps the marks when it is the same search (``ChecklistAnchor``) and
    /// clears them, re-anchoring, when it is another. Until #1576 every completed search cleared
    /// them here, so one tap on a tag chip, which re-runs the search on screen, undid every mark;
    /// the Mac kept them across a re-run of the same query, and this is now the Mac's rule, with
    /// both platforms telling one wordless browse from another.
    private(set) var checklistAnchor: ChecklistAnchor?

    /// A stable reviewed-set key for a `(volume, document)` pair.
    nonisolated static func reviewedKey(volumeId: String, documentId: String) -> String {
        "\(volumeId)|\(documentId)"
    }

    /// The reviewed set while checklist mode is on: docs opened since enable ∪ docs marked.
    var hiddenReviewedKeys: Set<String> {
        checklistMode ? readSinceEnabledKeys.union(markedReviewedKeys) : []
    }

    /// The list as shown: ``results`` in the order chosen, less the documents reviewed while Checklist Mode is on. All
    /// display-time page math pages over this array, so the slice, count, and page index stay in sync.
    ///
    /// Kept, and made again only when one of those changes (row L178). It was sorted and filtered again at each read, many
    /// times for one drawing of the screen, which for 15,000 results by date is 4 ms a time on the M5 Mac.
    private(set) var displayedResults: [SearchResult] = []

    /// Makes ``displayedResults`` again.
    private func refreshDisplayedResults() {
        displayedResults = shown(results)
    }

    /// `rows` as the list shows them. By date the order is `SearchSortOrder.sorted(_:)`'s, which the Mac's window and the
    /// web edition list by too: the structured `dateISO` (`yyyy-MM-dd`), the undated last in both directions, and the
    /// more relevant first on one day.
    private func shown(_ rows: [SearchResult]) -> [SearchResult] {
        let sorted = sortOrder.sorted(rows)
        let hidden = hiddenReviewedKeys
        guard !hidden.isEmpty else { return sorted }
        return sorted.filter { !hidden.contains(Self.reviewedKey(volumeId: $0.volumeId, documentId: $0.documentId)) }
    }

    /// Follows a change in which rows Checklist Mode hides: the list as shown, the page in it, and the picks.
    private func shownRowsChanged() {
        refreshDisplayedResults()
        clampCurrentPage()
        pruneSelection()
    }

    /// Enables/disables checklist mode. Enabling stamps the anchor time, anchors the checklist to
    /// the search on screen and clears prior marks; disabling clears all reviewed state so the full
    /// list returns.
    func setChecklistMode(_ on: Bool) {
        checklistMode = on
        if on {
            checklistEnabledAt = .now
            // The search whose rows are on screen, not the Filters fields as they stand now: a
            // filter edited and not yet run is no part of the list the marks will be made in.
            checklistAnchor = lastCompletedSearchAnchor
                ?? ChecklistAnchor(query: submittedQuery, parameters: submittedSearchParameters)
            forgetReviewedMarks()
        } else {
            checklistEnabledAt = nil
            checklistAnchor = nil
            readSinceEnabledKeys.removeAll()
            forgetReviewedMarks()
        }
        currentPage = 0
    }

    /// Forgets every mark, and with them a line in the selection's bar that offers to undo one
    /// (#1576 lane 4): after this there is nothing for that Undo to bring back. The one place the
    /// marks are reset, so that no reset leaves the line behind. Here the selection bar takes the
    /// Checklist toggle's place, so no control turns the mode off while a line stands; the Mac's
    /// window has one that does. `MacSearchViewModel`'s is this function's twin.
    private func forgetReviewedMarks() {
        reviewedMarks.reset()
        selectionSession.withdrawOutcomeOfferingToUndoMarks()
    }

    /// Marks a document reviewed for this checklist session (hides it without opening it).
    func markReviewed(volumeId: String, documentId: String) {
        reviewedMarks.mark(Self.reviewedKey(volumeId: volumeId, documentId: documentId))
    }

    /// Marks several results reviewed at one stroke — Mark Page Reviewed hands this the page — and
    /// remembers the ones it newly hid, so that ``undoLastBulkMark()`` can bring them back
    /// (#1576 lane 1).
    ///
    /// The page index is left where it is: with a page hidden, the rows that follow move up into
    /// it, which is what a reader working down a list wants next.
    ///
    /// - Parameter results: The results to mark, in any order.
    /// - Returns: How many rows left the list: the results newly marked, less any a document
    ///   opened since the mode came on was hiding already.
    @discardableResult
    func markReviewed(_ results: [SearchResult]) -> Int {
        markBulk(results, returnsListToTop: true)
    }

    /// The bulk mark itself.
    ///
    /// - Parameters:
    ///   - results: The results to mark.
    ///   - returnsListToTop: Whether the marked rows were the page, so that the rows that move
    ///     up should be shown from their top. A selection's rows are scattered down the list and
    ///     the reader is among them: marking those must leave the list where it is.
    /// - Returns: How many rows left the list.
    private func markBulk(_ results: [SearchResult], returnsListToTop: Bool) -> Int {
        let hidden = reviewedMarks.markBulk(results.map {
            Self.reviewedKey(volumeId: $0.volumeId, documentId: $0.documentId)
        }).subtracting(readSinceEnabledKeys).count
        if hidden > 0, returnsListToTop { bulkMarkGeneration &+= 1 }
        // A new bulk mark is what Undo takes back now, so a line offering to undo an earlier
        // one would name the wrong rows (#1576 lane 3).
        selectionSession.withdrawOutcomeOfferingToUndoMarks()
        return hidden
    }

    /// How many rows of the loaded results Undo would bring back
    /// (``ReviewedMarks/undoableCount(among:otherwiseHidden:)``).
    private var undoableRowCount: Int {
        reviewedMarks.undoableCount(
            among: results.lazy.map { Self.reviewedKey(volumeId: $0.volumeId, documentId: $0.documentId) },
            otherwiseHidden: readSinceEnabledKeys)
    }

    /// Whether Undo would bring a row back: there is a bulk mark, and at least one result it hid
    /// is among the loaded results and hidden by nothing else. After a re-run that loaded none of
    /// the marked page there is nothing here to bring back, and the control is dimmed.
    var canUndoBulkMark: Bool { undoableRowCount > 0 }

    /// Takes back the last bulk mark, and only that: marks made a row at a time stay.
    ///
    /// - Returns: How many rows came back to the list, which is not always the size of the mark:
    ///   see ``ReviewedMarks/undoableCount(among:otherwiseHidden:)``.
    @discardableResult
    func undoLastBulkMark() -> Int {
        let restored = undoableRowCount
        reviewedMarks.undoLastBulk()
        if restored > 0 { bulkMarkGeneration &+= 1 }
        selectionSession.withdrawOutcomeOfferingToUndoMarks()
        return restored
    }

    /// Counts the bulk marks and undos that changed the list. The result list is identified by
    /// it with the page index, so that after Mark Page Reviewed the list stands at the top of the
    /// rows that moved up, as it does after a page turn, and not at the offset the reader had
    /// scrolled the marked page to. A mark made on one row does not move it: the reader is in
    /// mid-list.
    private(set) var bulkMarkGeneration = 0

    /// Settles the checklist against a search that has just completed (#1576 lane 1).
    ///
    /// The same search keeps its marks, the documents opened since the mode came on, and its
    /// anchor time. Another search starts the checklist again: reviewed identity is document
    /// identity, which recurs across searches, so a mark kept past its search would hide a result
    /// the reader has not reviewed under this one.
    ///
    /// - Parameter anchor: The anchor of the search that ran.
    private func settleChecklist(for anchor: ChecklistAnchor) {
        lastCompletedSearchAnchor = anchor
        guard checklistMode, checklistAnchor?.isSameSearch(as: anchor) != true else { return }
        checklistAnchor = anchor
        checklistEnabledAt = .now
        readSinceEnabledKeys.removeAll()
        forgetReviewedMarks()
    }

    /// The search that last completed, which is the one any rows on screen came from; `nil`
    /// before the first. Recorded whether or not Checklist Mode is on, so that turning the mode on
    /// anchors it to those rows' search. `submittedSearchParameters` cannot serve: it is the search
    /// last sent, which while a search runs is not the one that found the rows on screen.
    private var lastCompletedSearchAnchor: ChecklistAnchor?

    /// Resets `currentPage` to 0 when a reviewed-set change shrank the list below the current page.
    private func clampCurrentPage() {
        if currentPage >= totalPages { currentPage = 0 }
    }

    // MARK: - Selection (#1576 lane 3)

    /// The selection and what follows it: the picks, the search they were made in, and what the
    /// last command did. The rules are ``ResultSelectionSession``'s, which the Mac's view model
    /// holds too (#1576 lane 4); this view model tells it what only it knows. Written only
    /// through the functions below; pruned whenever the shown results change, and ended when an
    /// error takes the rows off the screen, so that no pick is ever of a row the list does not
    /// show.
    private var selectionSession = ResultSelectionSession()

    /// The results the reader has picked to act on at once, and whether the list is in selection.
    var resultSelection: ResultSelection { selectionSession.selection }

    /// What the last command on the selection did, shown above the results until the next
    /// command, the next completed search or Done.
    var bulkOutcome: BulkOutcome? { selectionSession.outcome }

    /// Counts the outcomes set, so that the bar can announce each one.
    var bulkOutcomeSerial: Int { selectionSession.outcomeSerial }

    /// The picked results, in the order the list shows them: what a command acts on.
    var selectedResults: [SearchResult] { resultSelection.resolved(in: displayedResults) }

    /// Whether more results are picked than one Add to Collection takes (the owner's decision 5).
    /// Mark Reviewed has no limit.
    var selectionExceedsAddLimit: Bool { selectionSession.exceedsAddLimit }

    /// Whether Add to Collection can run: something is picked, and no more than one add takes.
    var canAddSelectionToCollection: Bool { selectionSession.canAdd }

    /// Enters selection, with one row picked when the reader chose Select on it.
    ///
    /// - Parameter result: The row whose menu was used, or `nil` from the More menu.
    func beginSelecting(with result: SearchResult? = nil) {
        // An error is drawn in the rows' place, whatever `results` still holds.
        guard searchError == nil, !displayedResults.isEmpty else { return }
        selectionSession.begin(
            picking: result?.id,
            anchor: lastCompletedSearchAnchor
                ?? ChecklistAnchor(query: submittedQuery, parameters: submittedSearchParameters))
    }

    /// Leaves selection: Done, a new search, a Keywords/Meaning flip, an emptied list.
    func endSelecting() {
        selectionSession.end()
    }

    /// Picks a row, or un-picks it.
    func toggleSelection(of result: SearchResult) {
        selectionSession.toggle(result.id)
    }

    /// Picks every row on the page on screen.
    func selectPage() {
        selectionSession.pick(pagedResults.map(\.id))
    }

    /// Picks every result the list shows: the loaded results less those Checklist Mode hides.
    /// Never a match that was not loaded.
    func selectAllShown() {
        selectionSession.pick(displayedResults.map(\.id))
    }

    /// Un-picks everything and stays in selection.
    func selectNone() {
        selectionSession.clear()
    }

    /// Mark Reviewed for the selection: hides the picked rows, which takes them out of the
    /// selection, and keeps the line and its Undo.
    func markSelectionReviewed() {
        // The picked rows are scattered and the reader is among them, so the list stays put.
        // Marked first and recorded after: marking prunes the session, and the two writes to it
        // must not overlap.
        let hidden = markBulk(selectedResults, returnsListToTop: false)
        selectionSession.recordMark(hidden: hidden)
    }

    /// Records what an Add to Collection did while selecting: the selection's, or one row's from
    /// its own menu. Outside selection nothing shows an outcome, and the picker's checkmark is the
    /// feedback.
    ///
    /// - Parameters:
    ///   - outcome: What `CollectionDocumentDiscovery.appendDocuments` answered.
    ///   - collectionName: The collection's name as its row shows it.
    func recordCollectionAdd(_ outcome: CollectionDocumentAppend, collectionName: String) {
        selectionSession.recordAdd(outcome, collectionName: collectionName)
    }

    /// Records what an Add Tags did, and shows the documents' tags on their rows at once
    /// (#1576 lane 5). The rows are refreshed in selection and out of it; the line and its Undo
    /// are kept in selection only, where there is a place for them.
    ///
    /// - Parameters:
    ///   - outcome: What `UserTagAdmin.assign` answered.
    ///   - tagNames: The names of the tags given.
    func recordTagAssign(_ outcome: UserTagAssign, tagNames: [String]) {
        refreshUserTags(outcome.tagIdsByDocument)
        selectionSession.recordTagging(outcome, tagNames: tagNames)
    }

    /// Gives the rows of the named documents the tags the store says they carry now, in memory
    /// (#1576 lane 5). A row's tags are a snapshot from when its search ran; without this a
    /// tagged row would show its new tag only after the next search. No other row changes, and
    /// neither do the picks, the page or the checklist's marks: the rows are the same rows.
    ///
    /// - Parameter tagIdsByDocument: Each document's whole tag set, keyed by `SearchResult.id`.
    func refreshUserTags(_ tagIdsByDocument: [String: Set<UUID>]) {
        guard results.contains(where: { tagIdsByDocument[$0.id] != nil }) else { return }
        results = results.map { row in
            tagIdsByDocument[row.id].map { row.replacingUserTagIds($0) } ?? row
        }
    }

    /// Takes the last command back and says what that did.
    ///
    /// The marks are this view model's to restore. Collection entries and tag assignments are
    /// the store's, so the caller, which holds the model context, removes them.
    ///
    /// - Parameters:
    ///   - removingEntries: Removes the collection entries with these ids and answers how many
    ///     it removed (`CollectionDocumentDiscovery.removeEntries`).
    ///   - removingTagAssignments: Removes the tag assignments with these ids and answers which
    ///     documents lost one and what each still carries
    ///     (`UserTagAdmin.removeAssignmentsAndIndex`).
    func undoBulkOutcome(removingEntries: ([UUID]) throws -> Int,
                         removingTagAssignments: ([UUID]) throws -> UserTagRemoval) {
        // A copy, so that restoring the marks, which writes this view model's own state, is not
        // a second write to the session while the session is being changed.
        var session = selectionSession
        var removal: UserTagRemoval?
        session.undo(
            removingEntries: removingEntries,
            removingTagAssignments: { ids in
                let removed = try removingTagAssignments(ids)
                removal = removed
                return removed.documents.count
            },
            restoringMarks: { undoLastBulkMark() })
        selectionSession = session
        // The rows lose the tags the Undo took back, as they gained them: in memory, at once.
        if let removal { refreshUserTags(removal.tagIdsByDocument) }
    }

    /// Follows a replaced result list. An emptied list ends selection; otherwise the picks the
    /// new list does not show are dropped and counted, for the completed search to settle.
    private func selectionFollowsReplacedResults() {
        selectionSession.resultsWereReplaced(nowEmpty: results.isEmpty,
                                             shown: Set(displayedResults.map(\.id)))
    }

    /// Drops the picks the list no longer shows: a row Checklist Mode has just hidden, because
    /// its document was opened or it was marked reviewed.
    private func pruneSelection() {
        selectionSession.prune(toShown: Set(displayedResults.map(\.id)))
    }

    /// Settles the selection against a search that has just completed. The same search keeps the
    /// picks it still shows and says how many it does not; another search ends selection.
    ///
    /// - Parameter anchor: The anchor of the search that ran.
    private func settleSelection(for anchor: ChecklistAnchor) {
        selectionSession.settle(for: anchor)
    }

    // MARK: - Available Filter Options

    /// The user's tags, used to render the filter panel's tag chips and to resolve
    /// tag UUIDs to names in result rows. Fed by `SearchView` from a live SwiftData
    /// `@Query`, so newly-created tags appear without an app restart.
    var availableUserTags: [UserTag] = []

    /// The ids of every tag in the store, or `nil` while it may not hold them all (`AppState.settledTagIds(_:)`), so that a
    /// filter by a tag that's gone says so (L174, answer 787). Fed by `SearchView` from its live list of tags.
    var settledTagIds: Set<UUID>?

    /// The tags this search filters by that have been deleted.
    var deletedTagFilterIds: Set<UUID> {
        guard let settledTagIds else { return [] }
        return selectedUserTagIds.subtracting(settledTagIds)
    }

    /// Takes the deleted tags out of the filter, for **Search Without It** (L174). The saved search keeps them, since a tag
    /// just made on another device can arrive after the search does. The caller runs the search again.
    func clearDeletedTagFilter() {
        selectedUserTagIds.subtract(deletedTagFilterIds)
    }

    // MARK: - UI State

    /// Controls presentation of the `SearchFilterView` sheet.
    /// Set to `true` by the filter toolbar button; `false` when the sheet is dismissed.
    var showFilterPanel: Bool = false
    var navigationPath: [DocumentBrowserEntry] = []

    // MARK: - The Filters sheet's dismissal (IPS-1)

    /// The search's parameters as they stood when the Filters sheet opened, or `nil` while it is closed.
    ///
    /// The whole parameter set, not `advancedFilterSignature`: the sheet's Clear also takes away what that
    /// signature does not sign — a subject narrowing from the facet panel, a restored phrase, prefix or excluded
    /// terms — and a change the comparison could not see would leave the list unfiltered under chips that say it
    /// was (the review's IPS-1). `SearchParameters` is `Equatable`, so nothing here has to be kept in step with
    /// the fields the sheet edits.
    @ObservationIgnored private var parametersWhenFiltersOpened: SearchParameters?

    /// What closing the Filters sheet does to the search on screen (IPS-1).
    enum FilterSheetDismissal: Equatable {
        /// The filters are as they were when the sheet opened, or no search is on screen: nothing runs.
        case nothing
        /// The filters changed and there is something to search: the search runs again under them.
        case runAgain
        /// The filters changed and took away the last thing there was to search: the search on screen ends,
        /// as it ends when a *Narrowed by* chip takes it away (`SearchView.removeNarrowing(_:)`).
        case endSearch
    }

    /// Records the parameters as the Filters sheet opens, for ``filterSheetClosed()`` to compare with.
    func filterSheetOpened() {
        parametersWhenFiltersOpened = searchParameters
    }

    /// Says what the Filters sheet's closing does to the search on screen, and forgets the opening's parameters.
    ///
    /// The sheet edits the search's own fields as the reader changes them, so the *Narrowed by* chips, the scope
    /// banners and the filled filter glyph all describe the new filters at once. Until the review's IPS-1 nothing
    /// ran when the sheet closed, and the list went on showing the search the filters had just changed: "900
    /// results" under a chip that said they were narrowed. The Mac applies each change as it is made
    /// (`MacSearchViewModel.applyAdvancedFilters()`); this sheet applies them when it closes, by Done or by a
    /// swipe, since either way the chips already say the filters are in force.
    ///
    /// The rule is `SearchView.removeNarrowing(_:)`'s: a search on screen runs again when there is still
    /// something to search (inside a held list, its own rows count), and ends when there is not. A search the
    /// reader has not run is left alone: the filters wait for it, as they always have.
    ///
    /// - Returns: What the view should do.
    func filterSheetClosed() -> FilterSheetDismissal {
        defer { parametersWhenFiltersOpened = nil }
        guard let opened = parametersWhenFiltersOpened, hasSearched, opened != searchParameters else {
            return .nothing
        }
        return pinnedBase != nil || hasRunnableQuery(in: searchMode) ? .runAgain : .endSearch
    }

    // MARK: - Pagination

    /// The most results a search lists: 15,000 on every device, for words and for a browse with none (row L178, the
    /// owner's answer 862). The Mac's window lists by it too (`MacSearchViewModel.listLimit`).
    ///
    /// It's the most documents a working corpus holds (`SemanticMapPicking.corpusCaptureLimit`), so whatever is listed can
    /// be saved whole, on any device. Until row L178 it was 1,000 on iPhone and iPad, 7,500 on the Mac, and 7,500 for a
    /// browse.
    ///
    /// ## What a long list costs
    /// A thousand rows were what a phone could hold while each brought its document's whole text, for the lines under it.
    /// Now a row's lines are cut when a page shows it, and the rows alone are small: in the iPhone simulator *Berlin*'s
    /// 15,000 take 11 MB, where 1,000 took 9 with their text. The first reading is the wait, 1.06 s there against 0.34, so
    /// the first page is shown as soon as it's found, in 0.11 s (``firstPage``).
    ///
    /// ## What it covers
    /// Measured over the whole series at index version 81: every result, for 90% of 491 subject names searched as words, 98%
    /// of 321 countries, 98% of 560 last names, and 486 of the 491 subjects browsed by filter. A list of 25,000 would show
    /// few more of them whole (96%, 98% and 99% of the words), and a corpus could not hold it.
    nonisolated static let searchHardLimit: Int = 15_000

    /// The ceiling a search is fetched at: ``searchHardLimit``, except under a UI test that asks for
    /// a lower one (`UITestSearchCeiling`, #1577 lane 6), so that a fixture of a few documents can be a list cut at
    /// its ceiling, which a question then ranks whole. DEBUG builds only read the request; a release build has none.
    nonisolated static var listCeiling: Int {
        #if DEBUG
        UITestSearchCeiling.requested ?? searchHardLimit
        #else
        searchHardLimit
        #endif
    }

    /// Holds back the rest of a list as long as a UI test asks, so that it can look at a first page (`UITestListHold`, row
    /// L178). DEBUG builds only read the request; a release build has none.
    nonisolated static var listHold: (@Sendable () async throws -> Void)? {
        #if DEBUG
        guard let pause = UITestListHold.requested else { return nil }
        return { try await Task.sleep(for: pause) }
        #else
        nil
        #endif
    }

    /// The most results this view model lists: ``listCeiling``, unless a test makes one that lists fewer.
    let listLimit: Int

    /// The ceiling the CURRENT results were actually fetched at: ``listLimit`` for a keyword search or a browse, and the
    /// engine's own list length for a Meaning search. Recorded with the rows it fetched, since it decides whether the app
    /// claims a count is complete.
    private(set) var lastFetchLimit: Int

    /// Number of results rendered per page on iOS.
    static let pageSize: Int = 25

    /// Zero-based index of the currently displayed results page.
    var currentPage: Int = 0

    /// Total number of result pages for the currently-displayed (checklist-filtered) set (≥ 1).
    var totalPages: Int {
        max(1, Int(ceil(Double(displayedResults.count) / Double(Self.pageSize))))
    }

    /// The slice of `displayedResults` shown on the current page. Only these rows are rendered,
    /// keeping the list bounded regardless of how many results were fetched. The page index is
    /// clamped here (side-effect-free) so a reviewed-set change that shrinks the list can never
    /// leave `pagedResults` returning a blank page for a now-out-of-range `currentPage`.
    ///
    /// Each row has its lines once they're cut (``cutLines()``). While the rest of a list is read, this is its
    /// ``firstPage``, whose rows have theirs.
    var pagedResults: [SearchResult] {
        if let firstPage { return firstPage.rows }
        return lines.filling(rows(onPage: min(max(0, currentPage), totalPages - 1), of: displayedResults),
                             ofList: executedSearchVersion)
    }

    /// The rows of one page of a list as shown; none past its end.
    private func rows(onPage page: Int, of list: [SearchResult]) -> ArraySlice<SearchResult> {
        let start = page * Self.pageSize
        guard start < list.count else { return [] }
        return list[start..<min(start + Self.pageSize, list.count)]
    }

    // MARK: - The lines under a row (row L178)

    /// The lines cut so far for the list on screen, a page at a time.
    private var lines = ResultLines()

    /// The page on screen, by its list and its rows: when it changes, `SearchView` has its lines cut.
    struct PageOnScreen: Equatable {
        /// The list, by ``executedSearchVersion``.
        let list: Int
        /// The rows, by ``SearchResult/id``.
        let rows: [String]
    }

    /// The page on screen now.
    var pageOnScreen: PageOnScreen { PageOnScreen(list: executedSearchVersion, rows: pagedResults.map(\.id)) }

    /// The search whose words the lines under the rows mark, or `nil` for rows that no words found: a held keyword list's
    /// own, which its rows go on showing while a question ranks them, else the search that ran.
    private var searchOfTheLines: SearchParameters? {
        pinnedBase?.ranParameters ?? userTagCountScope?.ranParameters
    }

    /// Cuts the lines of the page on screen, and then of the page after it, so that a page turned to is drawn whole.
    ///
    /// Until a row's lines come it keeps their place empty (`AwaitedSnippetLines`), and its heading, date and badges stand.
    func cutLines() async {
        guard firstPage == nil, let search = searchOfTheLines else { return }
        let list = executedSearchVersion
        for page in [currentPage, currentPage + 1] {
            let waiting = lines.filling(rows(onPage: page, of: displayedResults), ofList: list).filter(\.awaitsSnippet)
            guard !waiting.isEmpty else { continue }
            guard let cut = await FailureWords.passingOver("Cutting results’ lines", { try await searchService.snippets(for: waiting, parameters: search) }),
                  list == executedSearchVersion else { return }
            lines.keep(cut, ofList: list)
        }
    }

    /// The lines of the page `rows` will open on, for a list about to be shown, so that it's drawn whole.
    ///
    /// - Parameters:
    ///   - rows: The list's rows.
    ///   - search: The search that found them.
    /// - Returns: The lines; none where they have them already, or can't be cut now, which ``cutLines()`` tries again.
    private func linesOfTheOpeningPage(of rows: [SearchResult], foundBy search: SearchParameters?) async -> [String: String] {
        guard let search else { return [:] }
        let waiting = self.rows(onPage: 0, of: shown(rows)).filter(\.awaitsSnippet)
        guard !waiting.isEmpty else { return [:] }
        return await FailureWords.passingOver("Cutting the first results’ lines") { try await searchService.snippets(for: waiting, parameters: search) } ?? [:]
    }

    // MARK: - Dependencies

    private let searchService: SearchService

    // Wave R-2a: the `weak var appState` injected here since Session 100 existed solely so
    // `search()` could fire `AppState.logEvent(.searchSubmit(…))`. That writer is retired, and
    // `SearchView` passes the active project id to `recordSearchHistory` directly, so the back
    // reference is gone rather than left as an unread property.

    // MARK: - Initialisation

    /// - Parameters:
    ///   - searchService: What the words are searched through.
    ///   - listLimit: The most results a search lists.
    init(searchService: SearchService, listLimit: Int = listCeiling) {
        self.searchService = searchService
        self.listLimit = listLimit
        lastFetchLimit = listLimit
    }

    // MARK: - Setup

    /// Populates `availableVolumes` with the indexed subset of `allEntries`, sorted by
    /// volume ID, for the volume/subseries pickers in `SearchFilterView`.
    ///
    /// - Parameters:
    ///   - allEntries: Every volume of the catalogue (typically
    ///     `ManifestStore.catalogueEntries`).
    ///   - indexedIds: The set of volume IDs that have been indexed
    ///     (`AppState.indexedVolumeIds`).
    func loadAvailableVolumes(allEntries: [VolumeManifestEntry], indexedIds: Set<String>) {
        availableVolumes = allEntries
            .filter { indexedIds.contains($0.volumeId) }
            .sorted { $0.volumeId < $1.volumeId }
    }

    func applyProjectDefaults(_ project: Project?) {
        guard let project else { return }
        if let start = project.defaultDateRangeStart,
           let end = project.defaultDateRangeEnd {
            dateRangeEnabled = true
            // A project keeps its range as two dates, which onboarding makes in the device's zone: each is held as the day
            // it falls on in the device's zone now, as a pick is (#2160).
            setDateRangeFromCode(startDay: Self.filterDay(of: start, in: dateRangeTimeZone),
                                 endDay: Self.filterDay(of: end, in: dateRangeTimeZone))
        }
        // Project.defaultSubjectTagIds is deliberately NOT applied: subject-tag
        // filtering is inert since Session 09 (see SearchParameters.subjectTagIds).
    }

    // MARK: - Search

    /// The keyword text of the search most recently *executed*, trimmed.
    ///
    // MARK: - Meaning mode (V-5 hybrid page)

    /// Which engine a submitted search runs through. Per-session, defaulting to Keywords —
    /// see `SearchMode`'s reasoning for why this is deliberately not persisted.
    var searchMode: SearchMode = .keywords {
        // #1576 lane 3: picks made in one engine's list end with it, whoever changes the engine
        // (the picker, a hand-off, a restored search).
        didSet { if searchMode != oldValue { endSelecting() } }
    }

    /// The Meaning mode's engine, injected by the view once the semantic stack has booted.
    /// `nil` means the mode is unavailable (a build state) and the picker should not offer it.
    /// Held as ``MeaningSearchRunning`` so a test can drive a Meaning run with a list of its own.
    var semanticBackend: (any MeaningSearchRunning)?

    /// The index's people, among whom a search finds its person filter's person again before it runs (#2210), or `nil`
    /// where there are none to read. `SearchView` hands it over before each run, as it does ``semanticBackend``. Weak,
    /// because the app opens a new one after every re-index, and this must not keep the old one open.
    @ObservationIgnored weak var personMentionStore: PersonMentionStore?

    /// Hits beyond the indexed library from the last Meaning search — rendered under the
    /// results list by the #262 rule, never mixed into `results` (they have no metadata rows).
    var beyondLibraryHits: [SemanticSearchBackend.BeyondLibraryHit] = []

    /// The Meaning mode's disclosure counts, or `nil` outside the mode.
    var semanticDisclosure: SemanticSearchBackend.Disclosure?

    /// Set when a Meaning search found no model on device — the view's cue to show the
    /// download offer instead of an error.
    var semanticNeedsModel = false

    /// Whether the last completed run was a Meaning run — frozen with the results so the
    /// history record describes the search that ran, not the mode the picker shows now.
    private(set) var lastRunWasSemantic = false

    /// The route that produced the rows in `results` (#1597, #1598; a route and not a flag since
    /// #1577 lane 2).
    ///
    /// Written in the statements that assign `results`, so it describes the rows on screen.
    /// `lastRunWasSemantic` is written before the await, for the history record, and `searchMode` is the
    /// picker: during a run, and after a mode switch that had nothing to run, each can name an engine
    /// the rows did not come from. ``resultSetScope`` reads this one, and so does whatever else
    /// describes the rows: the facet panel's counts and ``offersReadings``.
    private(set) var executedRoute: ExecutedSearchRoute = .keywords

    /// Whether the rows in `results` were ranked by a Meaning run: a read of ``executedRoute``.
    var resultsAreSemantic: Bool { executedRoute == .meaning }

    /// Whether the Timeline, Concordance and Collocates readings are offered (#1577 lane 2).
    ///
    /// Two conditions, and the door needs both. The rows on screen are a keyword match's own
    /// (`ExecutedSearchRoute.offersReadings`): after a switch back from Meaning, until the keyword
    /// rows arrive, the picker says Keywords over a Meaning list, and a reading opened then read that
    /// list. And the field's engine is Keywords: after a switch to Meaning the keyword rows stay
    /// until the Meaning list arrives, and a reading opened over them would be left open over that
    /// list. The view asked the picker alone until this lane. It also closes an open reading when
    /// this turns false, so that a reading is never left behind a dimmed control.
    var offersReadings: Bool { searchMode == .keywords && executedRoute.offersReadings }

    /// The count the facet panel heads its preamble with (#1577 lane 2), or `nil` when it is not known.
    ///
    /// For a route whose facets describe the list, the list's own size, which is exact. For a keyword
    /// match, the whole match (``totalMatchCountForFacets``). The route is the rows' and not the
    /// picker's, so between a switch of the picker and the new rows the panel goes on describing the
    /// rows that are on screen.
    var facetMatchCount: Int? {
        guard hasSearched else { return nil }
        return executedRoute.facetsDescribeTheList ? results.count : totalMatchCountForFacets
    }

    /// The documents the facet panel counts over (#1577 lane 2), or `nil` for a keyword match, which
    /// the panel aggregates in the index. The route is the rows', as for ``facetMatchCount``.
    var facetDocumentKeys: [(volumeId: String, documentId: String)]? {
        executedRoute.facetsDescribeTheList
            ? results.map { (volumeId: $0.volumeId, documentId: $0.documentId) }
            : nil
    }

    /// The parameters the facet panel aggregates a keyword match under: the ones that found the rows on screen, a held list's
    /// own rows included (#1577 lane 4), as My Tags' counts read them (``userTagCountScope``).
    ///
    /// They were the live ones until #2351 was mended. The panel stays open beside the results on iPad, and a section is
    /// broken down when it is opened, so words typed and not yet searched were broken down under the count of the ones that
    /// were. A Meaning list is described by its rows, and by its question where the panel names one.
    var facetParameters: SearchParameters {
        userTagCountScope?.ranParameters ?? submittedSearchParameters
    }

    /// Whether a mode switch cleared a search's rows because the new engine had nothing to run, so that
    /// the switch back runs it again (#1597). See ``switchSearchMode(to:)``.
    private var searchSetAsideByModeSwitch = false

    // MARK: - Search within these results (#1577 lane 4)

    /// The list a layer runs inside, or `nil` while none is held. See ``PinnedResultBase``.
    ///
    /// Held in memory for the session and never saved (the owner's decision 4): Save this search is
    /// off while one is held, and Save as Working Corpus is the durable form. It is a scope and not a
    /// filter, so ``hasActiveFilters`` does not count it and the filter glyph does not light for it
    /// (rule 3); it joins the document gate in ``searchParameters`` only.
    private(set) var pinnedBase: PinnedResultBase?

    /// Whether the rows on screen are the held list's own: from the moment it is held, after the
    /// field is emptied during a layer, until a layer completes, its failure included.
    ///
    /// Read from the search version rather than kept as a flag, since every completed run bumps the
    /// version, a failure and a refusal of the model included, and a flag left behind by any one of
    /// them would leave the field's handler showing an emptied list for the base.
    var isShowingBase: Bool { pinnedBase != nil && baseRowsVersion == executedSearchVersion }

    /// The search version at which the held base's own rows were last put on screen, or `nil`.
    private var baseRowsVersion: Int?

    /// Whether the filters the last layer ran under were other than its list's (`ResultSetScope.layerFiltersNarrowed`),
    /// recorded with the layer's rows.
    private var lastLayerFiltersNarrowed = false

    /// The sort the reader had chosen when a ranking was started, which the list gets back on leaving
    /// the base: a ranking is read closest first, and its own control turns the sort to relevance.
    private var sortOrderBeforeBase: SearchSortOrder?

    /// Set when leaving a browse's base empties the field, which the field's handler would otherwise
    /// take for the reader clearing it and empty the list just put back (``fieldEmptiedInsideBase()``).
    @ObservationIgnored private var fieldEmptiedByLeaving = false

    /// The scope signature of the filters the rows on screen ran under, written with them by the two
    /// runs a base can be held from: what a held list's ``PinnedResultBase/filterSignature`` is, so
    /// that a filter set in the sheet and never run is not taken for the list's own.
    @ObservationIgnored private var filterSignatureOfTheRows: String?

    /// The way a layer over the rows on screen would run, or `nil` when none can start now: no rows
    /// shown, a search under way or failed, a base already held (no deeper stacks), rows that are a
    /// layer's own, or a ranking asked for with no Meaning engine.
    ///
    /// - Parameter meaningAvailable: Whether the Meaning engine has booted, which a ranking needs.
    /// - Returns: The direction, or `nil`.
    func layerDirection(meaningAvailable: Bool) -> SearchLayerDirection? {
        guard pinnedBase == nil, !isSearching, searchError == nil, !displayedResults.isEmpty,
              let direction = SearchLayerDirection.starting(over: executedRoute) else { return nil }
        if direction == .rankByMeaning, !meaningAvailable { return nil }
        return direction
    }

    /// Holds the list on screen as the base a layer runs inside, and turns the field to the other
    /// engine (#1577 lane 4).
    ///
    /// The rows stay on screen. The field empties, and its prompt asks for words or a question; the
    /// row that names the base takes the Keywords | Meaning control's place. Nothing is searched until
    /// the reader types.
    ///
    /// The trail's anchor is set aside with the base, so that no layer refreshes the base's row
    /// (rule 5). The checklist is left as it is: its marks belong to the base's search, and they last
    /// through every layer and the return (``search()`` does not settle the checklist inside a base).
    ///
    /// - Parameter meaningAvailable: Whether the Meaning engine has booted, which a ranking needs.
    /// - Returns: The held base, or `nil` when no layer can start (``layerDirection(meaningAvailable:)``).
    @discardableResult
    func holdBase(meaningAvailable: Bool) -> PinnedResultBase? {
        guard let direction = layerDirection(meaningAvailable: meaningAvailable) else { return nil }
        // The list as shown, in the search's own order; the rules are `PinnedResultBase`'s, which the Mac's window
        // holds a list by too (#1577 lane 5). A list restored with a phrase or a prefix and no typed words (an older
        // saved search's) is a keyword list all the same, named by those words.
        // Its rows keep the lines cut for them so far, so that the list is put back with them (row L178).
        let listed = lines.filling(results, ofList: executedSearchVersion)
        let members = PinnedResultBase.members(of: listed, shown: displayedResults)
        let (kind, describedQuery) = PinnedResultBase.kind(route: executedRoute, query: submittedQuery,
                                                           ran: userTagCountScope?.ranParameters,
                                                           browseName: browseName)
        let base = PinnedResultBase(
            direction: direction,
            kind: kind,
            query: submittedQuery,
            rows: listed,
            members: members,
            hiddenByChecklist: listed.count - members.count,
            notDownloaded: executedRoute == .meaning ? beyondLibraryHits.count : 0,
            route: executedRoute,
            fetchLimit: lastFetchLimit,
            totalMatchCount: totalMatchCount,
            renderedExpression: lastRenderedExpression,
            disclosure: semanticDisclosure,
            beyondLibraryHits: beyondLibraryHits,
            userTagCountScope: userTagCountScope,
            historyAnchor: historyAnchor,
            completedSearchAnchor: lastCompletedSearchAnchor,
            filterSignature: filterSignatureOfTheRows
                ?? SearchScopeSignature.signature(for: parameters(insideBase: nil)),
            describedQuery: describedQuery)
        replaceRunsUnderWay()
        endSelecting()
        pinnedBase = base
        sentSearchOfTheBase = sentSearch
        baseRowsVersion = executedSearchVersion
        lastLayerFiltersNarrowed = false
        // Set aside, and given back by `leaveBase()` (rule 5).
        historyAnchor = nil
        if direction == .rankByMeaning {
            sortOrderBeforeBase = sortOrder
            sortOrder = .relevance
        }
        // The field turns to the other engine and empties. The field's handler finds the base on
        // screen and leaves it there.
        searchMode = direction.fieldEngine
        keywords = ""
        return base
    }

    /// What a browse with no words is of, for the row that names it as a held base: the person, the
    /// topic or the subject area its filter names, in that order, or `nil` when none has a name
    /// (`PinnedResultBase.browseName(of:)`, the rule the Mac's window names a browse by too).
    var browseName: String? { PinnedResultBase.browseName(of: parametersOutsideBase) }

    /// Leaves the held base: its rows and every figure come back from memory with no search, the field
    /// holds the base's words again and the Keywords | Meaning control its engine (#1577 lane 4).
    ///
    /// The version is bumped, because facets, the concordance and the tag counts are keyed on it:
    /// rows put back without it would sit under the layer's figures. The base's trail anchor comes
    /// back, so a re-run of its words refreshes its own row as before it was held.
    func leaveBase() {
        foldShownTagsIntoBase()
        guard let base = pinnedBase else { return }
        dropBase()
        restoreRows(of: base)
        searchMode = base.direction.baseEngine
        if !keywords.isEmpty, base.query.isEmpty { fieldEmptiedByLeaving = true }
        keywords = base.query
        if let sort = sortOrderBeforeBase { sortOrder = sort }
        sortOrderBeforeBase = nil
    }

    /// Leaves a held base for a hand-off or a recalled search (rule 3) as ✕ does, the list, its
    /// figures and the reader's sort coming back, so that a hand-off that runs nothing (Search this
    /// volume) leaves the screen as it was before the list was held. One that runs a search replaces the
    /// rows itself. The field and the engine are the caller's. A swap under way ends too (#1577 lane 7): it holds
    /// nothing once its first search is done, which a hand-off that runs no search of its own would leave to finish.
    private func leaveBaseForHandoff() {
        swapUnderWay = nil
        foldShownTagsIntoBase()
        guard let base = pinnedBase else { return }
        dropBase()
        restoreRows(of: base)
        if let sort = sortOrderBeforeBase { sortOrder = sort }
        sortOrderBeforeBase = nil
    }

    /// Carries the tags the rows on screen were given since the list was held into the held list
    /// (`PinnedResultBase.takeUserTags(from:)`), before those rows are replaced: by a layer, by the
    /// list's own rows, or on leaving. `refreshUserTags(_:)` writes the rows on screen alone.
    private func foldShownTagsIntoBase() {
        guard var base = pinnedBase else { return }
        base.takeUserTags(from: results)
        pinnedBase = base
    }

    /// Leaves a held Meaning list and runs the layer's words across the whole library: the command
    /// a layer that found nothing offers ("Search the Whole Library for These Words"). The field and
    /// the engine stay as they are; the caller runs the search.
    func leaveBaseKeepingTheWords() {
        guard pinnedBase != nil else { return }
        dropBase()
        sortOrderBeforeBase = nil
    }

    // MARK: Swap (#1577 lane 7)

    /// A swap under way, from its start until it holds the new list or ends, or `nil`. The row goes on naming the list
    /// it let go of (`SearchLayerSwap.heldList`) while the new list's search runs, and a hand-off ends the swap by
    /// clearing this (``leaveBaseForHandoff()``).
    private(set) var swapUnderWay: SearchLayerSwap?

    /// The swap the held list's row offers, or `nil`: no list held, no search run inside it on screen (its own rows, or
    /// a search that failed), or a list with no words of its own (`SearchLayerSwap.init(heldList:route:layerQuery:)`).
    /// Read from the submitted words, which ran, not the field, which may have been edited since.
    var layerSwap: SearchLayerSwap? {
        guard let base = pinnedBase, searchError == nil else { return nil }
        return SearchLayerSwap(heldList: base, route: executedRoute, layerQuery: submittedQuery)
    }

    /// Swaps the held list and the search inside it (#1577 lane 7): the row's Swap. "7 of your 100 closest matches
    /// contain these words" becomes every result for the words, closest to the question first, and the reverse.
    ///
    /// The two searches a reader would run by hand in the other order, run in turn, each through ``search()`` and each
    /// recorded by `record`, as `SearchView.runSearch()` records a search: first the layer's words or question through
    /// its own engine, under the working corpus and the filters in force; then, once that list is on screen, it is held
    /// (``holdBase(meaningAvailable:)``) and the held list's own words or question run inside it. So the list is the
    /// one built by hand in that order, and the trail gains the rows that order writes.
    ///
    /// The trail's anchor is set aside before the first search, as holding a list sets it aside (rule 5): left, the
    /// layer's anchor would have the first search, its own words, rewrite the layer's row, and the held list's anchor
    /// would have a re-run of its words rewrite its row. The reader's sort comes back as on leaving the list, and a
    /// ranking sets its own when it is held. The swap ends with nothing more run where the first search was replaced
    /// or found nothing to hold, or a hand-off came meanwhile.
    ///
    /// - Parameters:
    ///   - meaningAvailable: Whether the Meaning engine has booted, which a ranking needs.
    ///   - record: Records the search that just ran, as `SearchView.runSearch()` does after ``search()``: called after
    ///     each of the two searches that was not replaced.
    /// - Returns: `true` when the search inside the new list ran and was not replaced.
    @discardableResult
    func swapLayer(meaningAvailable: Bool, recording record: () -> Void) async -> Bool {
        guard !isSearching, let swap = layerSwap else { return false }
        swapUnderWay = swap
        defer { swapUnderWay = nil }
        dropBase()
        // Set aside, as a held list sets it aside: the swap's searches write rows of their own (rule 5).
        historyAnchor = nil
        if let sort = sortOrderBeforeBase { sortOrder = sort }
        sortOrderBeforeBase = nil
        searchMode = swap.listEngine
        keywords = swap.listQuery
        guard await search() else { return false }
        record()
        // The rows the first search left are the new list, held the way the swap names: `isAnswered` reads the way
        // from the route `holdBase` reads it from.
        guard swapUnderWay != nil, swap.isAnswered(by: executedRoute, query: submittedQuery),
              holdBase(meaningAvailable: meaningAvailable) != nil else { return false }
        swapUnderWay = nil
        keywords = swap.layerQuery
        guard await search() else { return false }
        record()
        return true
    }

    /// Lets go of the held base without putting its rows back, which its callers do or not: leaving,
    /// a hand-off, and the words searched across the whole library, which run a search of their own
    /// (rule 3). The base's trail anchor comes back, as on leaving it.
    private func dropBase() {
        guard let base = pinnedBase else { return }
        replaceRunsUnderWay()
        isSearching = false
        pinnedBase = nil
        baseRowsVersion = nil
        lastLayerFiltersNarrowed = false
        historyAnchor = base.historyAnchor
    }

    /// Puts a base's rows and figures back, and counts a completed list, with no search.
    private func restoreRows(of base: PinnedResultBase) {
        results = base.rows
        executedRoute = base.route
        // The rows' own words, which a Save as Working Corpus records (the review's finding: a layer's
        // stayed after its rows had gone), and the search they ran in, its filters among it.
        submittedQuery = base.query
        sentSearch = sentSearchOfTheBase
        filterSignatureOfTheRows = base.filterSignature
        totalMatchCount = base.totalMatchCount
        lastFetchLimit = base.fetchLimit
        lastRenderedExpression = base.renderedExpression
        semanticDisclosure = base.disclosure
        beyondLibraryHits = base.beyondLibraryHits
        semanticNeedsModel = false
        userTagCountScope = base.userTagCountScope
        lastCompletedSearchAnchor = base.completedSearchAnchor
        hasSearched = true
        searchError = nil
        currentPage = 0
        executedSearchVersion &+= 1
    }

    /// Shows the held base's own rows again while it stays held: a layer's words or question erased.
    private func showBaseRows() {
        foldShownTagsIntoBase()
        guard let base = pinnedBase else { return }
        replaceRunsUnderWay()
        isSearching = false
        endSelecting()
        restoreRows(of: base)
        baseRowsVersion = executedSearchVersion
        lastLayerFiltersNarrowed = false
    }

    /// What an emptied field means while a base is held, asked by `SearchView`'s handler on the field
    /// before it clears anything (#1577 lane 4).
    ///
    /// With a base held, emptying the field shows the base's rows again, and the base stays: the
    /// reader has erased a layer's words, not left the list (the assessment's first state trap). And
    /// leaving a browse's base empties the field itself, which is not the reader clearing it.
    ///
    /// - Returns: `true` when this has dealt with the emptied field, so that the handler clears nothing.
    func fieldEmptiedInsideBase() -> Bool {
        if fieldEmptiedByLeaving {
            fieldEmptiedByLeaving = false
            return true
        }
        guard pinnedBase != nil else { return false }
        // A layer's rows, a run under way, or a refusal drawn in the rows' place.
        if isSearching || !isShowingBase || searchError != nil { showBaseRows() }
        return true
    }

    /// What the percentage on the rows means, which the list says as its first row, or `nil` where it doesn't
    /// (`SemanticScoreCopy.listNote(inMeaningMode:route:page:rankedWithin:showsAPercentage:)`, row L172).
    var scoreNote: String? {
        SemanticScoreCopy.listNote(
            inMeaningMode: searchMode == .meaning, route: executedRoute, page: currentPage,
            rankedWithin: semanticDisclosure?.rankedWithin,
            showsAPercentage: !beyondLibraryHits.isEmpty || pagedResults.contains { $0.semanticScore != nil })
    }

    /// Where a ranking's unranked rows begin in the list as shown, and how many it shows (#1577 lane 4): the line
    /// that counts them goes above the first. `nil` outside a ranking of a held list, with every row ranked, and under
    /// a date order, where the unranked rows are no longer together at the end
    /// (`LayeredResultComposer.unrankedTail(of:route:sortOrder:)`, which the Mac's window reads too).
    var unrankedTail: (firstId: String, count: Int)? {
        LayeredResultComposer.unrankedTail(of: displayedResults, route: executedRoute, sortOrder: sortOrder)
    }

    /// The parameters with the held base joined to the document gate, or without it.
    ///
    /// - Parameter base: The held base, or `nil` for the parameters outside any base.
    private func parameters(insideBase base: PinnedResultBase?) -> SearchParameters {
        var params = parametersOutsideBase
        params.documentIds = DocumentScopeGate.combine(corpus: params.documentIds, projectGate: nil,
                                                       pin: base?.memberKeys)
        return params
    }

    /// Frozen at the top of `search()` rather than read from `keywords` at recording time:
    /// `keywords` is bound live to the `.searchable` field, so a user who keeps typing while
    /// the FTS5 query is in flight would otherwise have the *later* text recorded against the
    /// *earlier* search. Named for its macOS counterpart, `MacSearchViewModel.submittedQuery`.
    private var submittedQuery: String = ""

    /// A search as it was sent: what it runs with, words and filters alike, and the set it runs inside.
    private struct SentSearch {
        /// The parameters it runs with, its words as ``submittedQuery`` holds them.
        let parameters: SearchParameters
        /// The set of documents among its filters, as Search names it: a working corpus by the id that the log's row has.
        let set: NamedDocumentSet?
    }

    /// The search last sent, or `nil` before the first. A held list's own once the list's rows are put back (#2351).
    ///
    /// Kept as the search starts, for the reason ``submittedQuery`` is: the filters are bound live to the Filters sheet, which
    /// can be open while a search runs. ``submittedSearchParameters`` is how the rest of the screen reads it.
    private var sentSearch: SentSearch?

    /// The search that found the held list, which comes back with the list's rows.
    @ObservationIgnored private var sentSearchOfTheBase: SentSearch?

    /// Keeps the search a run is about to send (``sentSearch``). ``submittedQuery`` is set first.
    ///
    /// - Parameter parameters: What the run is sent with.
    private func keepSentSearch(_ parameters: SearchParameters) {
        var sent = parameters
        sent.keywords = submittedQuery.isEmpty ? nil : submittedQuery
        sentSearch = SentSearch(parameters: sent, set: appliedSet)
    }

    /// Runs the search the field and the filters describe, through the engine the picker names.
    ///
    /// The run is numbered as it starts, which replaces every run still under way (#1648): a run that
    /// a later search or a cleared list has replaced by the time it comes back writes nothing. See
    /// ``SearchRunLedger``.
    ///
    /// A person filter's person is found again first (#2210), because the number it holds is the index's own and the
    /// search can arrive with an old one. That is a wait, so a run goes on to ``search(run:)``, the search itself, only
    /// if none replaced it meanwhile.
    ///
    /// - Returns: `true` when this run was not replaced, so that what it wrote, rows or a refusal, is
    ///   what the screen shows. `SearchView.runSearch()` records the search only then.
    @discardableResult
    func search() async -> Bool {
        let run = startRun()
        let found = await findFilteredPerson()
        guard searchRuns.isLatest(run) else { return false }
        if let found {
            personBinding = found.binding
            personChoices = found.choices
        }
        return await search(run: run)
    }

    /// Runs the search that ``search()`` numbered, filtered to the person it found.
    ///
    /// - Parameter run: This run's number (#1648).
    /// - Returns: `true` when this run was not replaced, as ``search()`` returns.
    private func search(run: Int) async -> Bool {
        // #1577 lane 4: tags given to the rows on screen go with the held list before a layer replaces
        // them, so that a ranking of it, built from its members, carries them.
        foldShownTagsIntoBase()
        // Inside a held base an empty field searches nothing. The base's own rows are shown, and the
        // filters wait for the words or the question they will narrow. Nothing new is on screen, so
        // nothing is recorded.
        if pinnedBase != nil, keywords.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            showBaseRows()
            return false
        }
        if searchMode == .meaning {
            return await searchMeaning(run: run)
        }
        lastRunWasSemantic = false
        let params = searchParameters
        // Inside a held Meaning list this run is the words found in it (#1577 lane 4): its rows are put
        // in the list's order, with the list's scores. Read before the await, with the run.
        let base = pinnedBase
        // A filter narrows the words only where one is set and it is not one the list ran under: a
        // filter taken away since the list was held removes none of its rows (the review's finding).
        let filtersNarrowed = base?.filtersNarrow(parametersOutsideBase) ?? false
        // A person or subject filter is a valid standalone constraint — `SearchService`
        // applies it SQL-side, so "Find all mentions" handoffs (which carry only
        // a `personRef`) can run without a keyword. Before Session 162 this guard
        // rejected them, so the person handoff surfaced an error instead of results.
        guard Self.hasPositiveKeywordTerm(params) else {
            // This refusal replaced any run under way, which will clear nothing now (#1648).
            isSearching = false
            searchError = String(
                localized: "search.error.empty",
                defaultValue: "Enter a keyword, phrase, or prefix to search."
            )
            return true
        }
        // Freeze the query text and the filters for `recordSearchHistory` before awaiting anything (see
        // `submittedQuery` and `sentSearch`).
        submittedQuery = keywords.trimmingCharacters(in: .whitespacesAndNewlines)
        keepSentSearch(params)
        isSearching = true
        searchError = nil
        hasSearched = true
        searchSetAsideByModeSwitch = false
        do {
            let fetchLimit = listLimit
            // Row L178: a long list's best matches are shown while the rest of it is read. For words alone, and a list
            // that opens on them: a browse's rows come in one short statement, a held list's are in its own order, and
            // Checklist Mode and a selection wait for the rows they are about.
            let firstPageSize = base == nil && swapUnderWay == nil && !params.runsAsFilterOnly && opensOnTheBestMatches
                ? Self.pageSize : nil
            // A task of its own, so that whatever replaces this run stops it (#1680): the kit stops a
            // search's statements when the task running them is cancelled, and the search that replaced
            // this one then runs at once instead of after them. See `startRun()`.
            let fetch = Task { [searchService, weak self] in
                try await searchService.fetchList(parameters: params, limit: fetchLimit, firstPage: firstPageSize,
                                                  show: { [weak self] in self?.showFirstPage($0, of: run) },
                                                  beforeTheRest: Self.listHold)
            }
            keywordFetchUnderWay = fetch
            defer { if keywordFetchUnderWay == fetch { keywordFetchUnderWay = nil } }
            let fetched = try await fetch.value
            // Words found in a held Meaning list (#1577 lane 4) are its rows, in its order.
            let rows = base.map { LayeredResultComposer.wordsInMatches(keywordRows: fetched.rows, base: $0) } ?? fetched.rows
            let openingLines = await linesOfTheOpeningPage(of: rows, foundBy: params)
            // Same actor hop as the fetch, no query: a thin face on the renderer the search used.
            let expression = try? await searchService.matchExpressions(for: params).corpus
            // A run a later one replaced writes nothing (#1648). Asked once, after the last wait, so
            // that what is written is one run's rows with their own total, expression and checklist:
            // written as each came back, a run replaced between two waits left its rows under the last
            // search's total. Waiting costs nothing seen: a long list's first page is on screen by then.
            guard searchRuns.isLatest(run) else { return false }
            // The whole list takes the first page's place.
            firstPage = nil
            if let base {
                // Its total stays `nil`: a capture
                // stores the total beside its partial flag, and the layer's own count there would read
                // back as "captured from 7 matches" (`ExecutedSearchRoute.wordsInMatches`).
                results = rows
                executedRoute = .wordsInMatches(base: base.members.count)
                totalMatchCount = nil
                lastLayerFiltersNarrowed = filtersNarrowed
            } else {
                results = rows
                executedRoute = .keywords
                totalMatchCount = fetched.total
                filterSignatureOfTheRows = SearchScopeSignature.signature(for: params)
            }
            // With the rows, not before the await: `resultSetScope` reads both, and until the rows are
            // replaced the ones on screen are the last search's, fetched under its ceiling (#1584).
            lastFetchLimit = fetchLimit
            beyondLibraryHits = []
            semanticDisclosure = nil
            semanticNeedsModel = false
            // #1577 lane 1: a search inside a document set is timed, for `SearchTimingLog`.
            if let documentSet = params.documentIds {
                SearchTimingLog.record(SearchTimingLog.GatedKeyword(
                    setSize: documentSet.count, rowCount: fetched.rows.count,
                    rows: fetched.rowsTime, total: fetched.totalTime))
            }
            // A layer's expression names its base as well, for the method appendix's CSV (#1577 lane 4).
            lastRenderedExpression = base.map { inside in expression.map { $0 + inside.renderedExpressionSuffix } }
                ?? expression
            // Bumped AFTER `results` is replaced, so the "completed search" the doc comment
            // promises is what consumers actually observe. It used to be bumped in the
            // synchronous prefix, five lines and one actor hop earlier: SwiftUI re-evaluated the
            // body during the await — it must, or the `isSearching` spinner would never appear —
            // and every `.task(id:)` keyed on the version fired against the PREVIOUS query's
            // results. The concordance survived that by accident, because its key also carries the
            // page and `currentPage = 0` re-triggered it; a key without a page member had no such
            // rescue and settled on a confident ranking of the wrong documents. Matches
            // `MacSearchViewModel.performSearch`, which has always ordered these correctly.
            executedSearchVersion &+= 1
            lines.keep(openingLines, ofList: executedSearchVersion)
            // #1310: the parameters that RAN, frozen here. The live field may already have moved.
            userTagCountScope = .match(params)
            currentPage = 0
            if base == nil {
                // A new search is a fresh checklist (#189-D): re-anchor "reviewed since" to now and
                // clear prior marks, so results reviewed under a *previous* search aren't silently
                // hidden in this one. A re-run of the same search keeps them (#1576 lane 1). Built
                // from the parameters that ran, not the live ones.
                settleChecklist(for: ChecklistAnchor(query: submittedQuery, parameters: params))
                // #1576 lane 3: the picks last as long as the checklist's marks do, by the same rule.
                settleSelection(for: ChecklistAnchor(query: submittedQuery, parameters: params))
            } else {
                // A layer runs inside the base's search, whose checklist it keeps: marks made on the
                // base last through every layer and the return to it (#1577 lane 4). Its rows are
                // another list, so picks end.
                endSelecting()
            }
            #if DEBUG
            print("[SearchView] Search returned \(results.count) results")
            #endif
        } catch {
            // Nor does a replaced run's failure reach the screen (#1648).
            guard searchRuns.isLatest(run) else { return false }
            firstPage = nil
            results = []
            executedRoute = .keywords
            beyondLibraryHits = []
            semanticDisclosure = nil
            // Cleared with the results, at every site that clears them: a total left over from
            // the previous query is a denominator for a set that no longer exists.
            totalMatchCount = nil
            lastRenderedExpression = nil
            // Bumped here too: a failed search is a completed one for every consumer keyed on the
            // version, and leaving it unchanged would strand them on the previous query's answer.
            executedSearchVersion &+= 1
            userTagCountScope = nil
            // A query the parse refused reads as a message rather than as "FTS5Error error 5" (#1299), and anything the
            // index answered in the app's words too (row L198).
            searchError = SearchQueryRefusal.sentence(for: error, searching: params)
            #if DEBUG
            print("[SearchView] Search error: \(error)")
            #endif
        }
        isSearching = false
        // Wave R-2a: the `appState?.logEvent(.searchSubmit(…))` that stood here is gone, as R-4
        // said it would be. `SearchView.runSearch()` calls `recordSearchHistory` immediately after
        // this method returns, and that `SearchHistoryEntry` is now the only record of a search —
        // read by the History surface, Project Home, and the derived session log alike.
        // `ResearchTrailMigration` carries the events already written by earlier builds across.
        return true
    }

    /// The Meaning run (V-5 hybrid page). Mirrors `search()`'s bookkeeping contract exactly —
    /// freeze, flags, version bump AFTER results land, checklist re-anchor — with the engine
    /// swapped and the FTS-only fields (`totalMatchCount`, the rendered expression) given their
    /// honest Meaning values: the total is `nil` (a top-K list has no uncapped match count, and
    /// recording one would poison the SavedSearch freshness watermark, which diffs against a
    /// later FTS count), and the expression records the route and model instead of an FTS string.
    ///
    /// - Parameter run: This run's number, from `search()` (#1648).
    /// - Returns: `true` when this run was not replaced, as `search()` returns.
    private func searchMeaning(run: Int) async -> Bool {
        submittedQuery = keywords.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !submittedQuery.isEmpty else {
            // A refusal replaced any run under way, which will clear nothing now (#1648).
            isSearching = false
            searchError = String(
                localized: "search.semantic.error.empty",
                defaultValue: "Type a question or phrase to search by meaning.")
            return true
        }
        guard let backend = semanticBackend else {
            isSearching = false
            searchError = String(
                localized: "search.semantic.error.unavailable",
                defaultValue: "Searching by meaning is not available in this build.")
            return true
        }
        isSearching = true
        searchError = nil
        hasSearched = true
        searchSetAsideByModeSwitch = false
        semanticNeedsModel = false
        lastRunWasSemantic = true
        // The parameters it runs with, read once, before the await: the row it writes to the trail names their filters.
        let ran = searchParameters
        keepSentSearch(ran)
        // The checklist's anchor is of the search that ran.
        let checklistAnchorOfThisRun = ChecklistAnchor(query: submittedQuery, parameters: ran)
        // And the filters it runs under, which a list held from it compares a layer's with (#1577 lane 4).
        let filterSignatureOfThisRun = SearchScopeSignature.signature(for: ran)
        do {
            // Inside a held keyword list or browse this run ranks it by the question (#1577 lane 4). Its
            // failures are this function's, in the `catch`es below.
            if let base = pinnedBase {
                return try await rankHeldList(run: run, base: base, backend: backend)
            }
            let outcome = try await backend.run(query: submittedQuery, parameters: ran)
            // A Meaning run a later search replaced writes nothing: the case #1648 was filed for, a
            // Meaning list landing over the keyword rows of the search that followed it. Nor does
            // such a run's failure, below.
            guard searchRuns.isLatest(run) else { return false }
            results = outcome.results
            executedRoute = .meaning
            filterSignatureOfTheRows = filterSignatureOfThisRun
            beyondLibraryHits = outcome.beyondLibrary
            semanticDisclosure = outcome.disclosure
            meaningSignature = SearchScopeSignature.semanticSignature(for: ran, route: .meaning,
                                                                      askedOf: outcome.disclosure.filtersAskedOf)
            totalMatchCount = nil
            lastFetchLimit = SemanticSearchBackend.hitLimit
            // Printed in the method appendix's CSV verbatim — the honest record of what ran.
            lastRenderedExpression = SemanticSearchBackend.renderedExpression
            executedSearchVersion &+= 1
            // #1310: the meaning route counts over the results themselves — there is no FTS match
            // to rebuild, and rebuilding one from the typed question is what this fixes.
            userTagCountScope = .resultKeys(results.map {
                UserTagCountScope.DocumentKey(volumeId: $0.volumeId, documentId: $0.documentId)
            })
            currentPage = 0
            settleChecklist(for: checklistAnchorOfThisRun)
            settleSelection(for: checklistAnchorOfThisRun)
        } catch SemanticQuerySearcher.SearchUnavailable.modelNotDownloaded {
            guard searchRuns.isLatest(run) else { return false }
            results = []
            executedRoute = .keywords
            beyondLibraryHits = []
            semanticDisclosure = nil
            totalMatchCount = nil
            lastRenderedExpression = nil
            meaningSignature = SearchScopeSignature.semanticSignature(for: ran, route: .meaning, askedOf: nil)
            semanticNeedsModel = true
            executedSearchVersion &+= 1
            userTagCountScope = nil
        } catch SemanticQuerySearcher.SearchUnavailable.queryTooLong {
            guard searchRuns.isLatest(run) else { return false }
            results = []
            executedRoute = .keywords
            beyondLibraryHits = []
            semanticDisclosure = nil
            totalMatchCount = nil
            lastRenderedExpression = nil
            executedSearchVersion &+= 1
            userTagCountScope = nil
            searchError = String(
                localized: "search.semantic.error.tooLong",
                defaultValue: "This search is too long for the model. Try a shorter phrasing.")
        } catch {
            guard searchRuns.isLatest(run) else { return false }
            results = []
            executedRoute = .keywords
            beyondLibraryHits = []
            semanticDisclosure = nil
            totalMatchCount = nil
            lastRenderedExpression = nil
            executedSearchVersion &+= 1
            userTagCountScope = nil
            searchError = String(
                localized: "search.semantic.error.failed",
                defaultValue: "Semantic search could not run. Try again.")
            #if DEBUG
            print("[SearchView] Meaning search error: \(error)")
            #endif
        }
        isSearching = false
        return true
    }

    /// A held keyword list or browse ranked by the question in the field (#1577 lane 4): every row of the
    /// list, closest first, and the rows the engine cannot rank last, in the list's own order.
    ///
    /// ``searchMeaning(run:)``'s second path, with its bookkeeping; what fails here is thrown to that
    /// function's `catch`es. A ranking keeps the list's ceiling and total, so the list stays cut where its
    /// keyword fetch was cut (`ExecutedSearchRoute.rankedByMeaning`), and its expression says it ranked the
    /// whole list, not a top hundred. It runs inside the base's search, whose checklist it keeps, as words
    /// found in a list do; its rows are another list, so picks end.
    ///
    /// - Parameters:
    ///   - run: This run's number, from `search()` (#1648).
    ///   - base: The held list.
    ///   - backend: The Meaning engine.
    /// - Returns: `true` when this run was not replaced, as `search()` returns.
    private func rankHeldList(run: Int, base: PinnedResultBase, backend: any MeaningSearchRunning) async throws -> Bool {
        // A list cut at its ceiling is ranked whole (#1577 lane 6).
        if base.ranksWholeMatch, let ran = base.ranParameters {
            return try await rankWholeMatch(run: run, base: base, match: ran, backend: backend)
        }
        let ran = searchParameters
        let ranking = try await backend.rerank(query: submittedQuery, base: base.members, parameters: ran)
        let openingLines = await linesOfTheOpeningPage(of: ranking.results, foundBy: base.ranParameters)
        guard searchRuns.isLatest(run) else { return false }
        results = ranking.results
        executedRoute = .rankedByMeaning(unranked: ranking.results.filter { $0.semanticScore == nil }.count)
        beyondLibraryHits = ranking.beyondLibrary
        semanticDisclosure = ranking.disclosure
        meaningSignature = SearchScopeSignature.semanticSignature(for: ran, route: executedRoute, askedOf: nil)
        totalMatchCount = base.totalMatchCount
        lastFetchLimit = base.fetchLimit
        lastRenderedExpression = SemanticSearchBackend.renderedExpression(rankingAll: base.members.count)
            + base.renderedExpressionSuffix
        executedSearchVersion &+= 1
        lines.keep(openingLines, ofList: executedSearchVersion)
        userTagCountScope = .resultKeys(results.map {
            UserTagCountScope.DocumentKey(volumeId: $0.volumeId, documentId: $0.documentId)
        })
        currentPage = 0
        endSelecting()
        isSearching = false
        return true
    }

    /// A held list cut at its ceiling ranked whole by the question in the field (#1577 lane 6): the closest documents
    /// of its match, up to the list's ceiling, then the list's own rows the engine cannot rank, if there is room.
    ///
    /// ``rankHeldList(run:base:backend:)``'s path for such a list, with the same bookkeeping: the list's ceiling and
    /// total are kept, the checklist is kept, picks end. Three things are its own. The ranking runs in a task of its
    /// own, which whatever replaces this run cancels (``stopKeywordFetchUnderWay()``), since reading the match's keys
    /// and fetching rows go through the kit, whose statements stop when it is cancelled, and the searcher stops between
    /// its steps. The match's keys are kept with
    /// the held list, so a second question does not read them again. And the trail signs the documents it ranked
    /// inside (``meaningSignature``), which the parameters a search runs with do not hold: their gate is the list's
    /// rows.
    ///
    /// - Parameters:
    ///   - run: This run's number, from `search()` (#1648).
    ///   - base: The held list.
    ///   - ran: The search that found it, whose match is ranked.
    ///   - backend: The Meaning engine.
    /// - Returns: `true` when this run was not replaced, as `search()` returns.
    private func rankWholeMatch(run: Int, base: PinnedResultBase, match ran: SearchParameters,
                                backend: any MeaningSearchRunning) async throws -> Bool {
        let query = submittedQuery
        // The filters chosen since the list was held narrow the match before the ranking, which says what they left out.
        let parameters = parametersOutsideBase
        let ranking = Task { () async throws -> SemanticSearchBackend.WholeMatchOutcome in
            try await backend.rankWholeMatch(query: query, base: base, match: ran,
                                             parameters: parameters, limit: base.fetchLimit)
        }
        wholeMatchRankingUnderWay = ranking
        defer { if wholeMatchRankingUnderWay == ranking { wholeMatchRankingUnderWay = nil } }
        let whole = try await ranking.value
        let openingLines = await linesOfTheOpeningPage(of: whole.outcome.results, foundBy: ran)
        guard searchRuns.isLatest(run) else { return false }
        pinnedBase?.keepWholeMatch(whole.matchKeys)
        results = whole.outcome.results
        executedRoute = .rankedByMeaning(unranked: whole.outcome.results.filter { $0.semanticScore == nil }.count,
                                         wholeMatch: whole.ranking)
        beyondLibraryHits = whole.outcome.beyondLibrary
        semanticDisclosure = whole.outcome.disclosure
        meaningSignature = whole.setSignature
        totalMatchCount = base.totalMatchCount
        lastFetchLimit = base.fetchLimit
        // The held list as it is now, with its match's keys, so that its part counts the match (`signaturePart`).
        lastRenderedExpression = SemanticSearchBackend.renderedExpression(rankingAll: whole.ranking.size,
                                                                          listing: base.fetchLimit)
            + (pinnedBase ?? base).renderedExpressionSuffix
        executedSearchVersion &+= 1
        lines.keep(openingLines, ofList: executedSearchVersion)
        userTagCountScope = .resultKeys(results.map {
            UserTagCountScope.DocumentKey(volumeId: $0.volumeId, documentId: $0.documentId)
        })
        currentPage = 0
        endSelecting()
        isSearching = false
        return true
    }

    // MARK: - Switching the engine (#1597)

    /// Whether the keyword engine has anything to run in `params`: typed text, a restored phrase or
    /// prefix, or a person or subject filter alone, which `SearchService` applies in SQL.
    ///
    /// The rule `search()` refuses on. An exclusion is not on the list: alone it names nothing to find.
    private static func hasPositiveKeywordTerm(_ params: SearchParameters) -> Bool {
        params.keywords != nil
            || params.phrase != nil
            || params.prefixWildcard != nil
            || params.supportsFilterOnlySearch
    }

    /// Whether the engine `mode` names has anything to run in the live parameters.
    ///
    /// A Meaning search runs on a typed question and reads nothing else as one, so a browse (a person's
    /// Find all mentions, a topic, a subject area) gives it nothing to run.
    func hasRunnableQuery(in mode: SearchMode) -> Bool {
        switch mode {
        case .keywords:
            return Self.hasPositiveKeywordTerm(searchParameters)
        case .meaning:
            return !keywords.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    /// Moves the Keywords | Meaning picker to `newMode`, and settles what the rows on screen are (#1597).
    ///
    /// **The rows on screen should belong to the engine the picker names.** The strip under the picker
    /// assumes so. (The Examine menu's gate and the facet panel's counts did until #1577 lane 2; they ask
    /// the route recorded with the rows now.) A search that is on screen therefore runs again through
    /// the new engine. When that engine has nothing to run
    /// (Meaning over a browse, which has no question), the rows are cleared and the pre-search prompt
    /// shows, as the Mac's Search window does. Until #1597 the rows stayed where they were, under the
    /// count line "412 closest matches" and the Meaning strip, although no Meaning search had run.
    ///
    /// The cleared search is remembered, so switching back to an engine that can run it shows it again.
    /// Without that a browse would be lost to one tap: the keyboard's Search key is off while the field
    /// is empty, so the reader could not run it again from this screen.
    ///
    /// - Parameter newMode: The mode the reader chose.
    /// - Returns: `true` when the caller must run the search now. It is returned and not run here
    ///   because every search entry point goes through `SearchView.runSearch()`, which records it.
    func switchSearchMode(to newMode: SearchMode) -> Bool {
        guard newMode != searchMode else { return false }
        searchMode = newMode
        // A run under way is the other engine's, and its rows would land under this picker (#1648).
        // `isSearching` stays as it is until the run the caller starts now replaces it, or below.
        replaceRunsUnderWay()
        guard hasSearched || searchSetAsideByModeSwitch else { return false }
        if hasRunnableQuery(in: newMode) { return true }
        isSearching = false
        results = []
        executedRoute = .keywords
        beyondLibraryHits = []
        semanticDisclosure = nil
        semanticNeedsModel = false
        totalMatchCount = nil
        lastRenderedExpression = nil
        searchError = nil
        // As `clearAll()` and the cleared search field do: no search has completed, so the version is
        // not bumped, and a nil scope shows no tag counts for the rows that have gone (#1310).
        userTagCountScope = nil
        hasSearched = false
        currentPage = 0
        searchSetAsideByModeSwitch = true
        return false
    }

    /// Applies a search hand-off (`AppState.pendingSearch`) and says whether it names a search to run.
    ///
    /// A hand-off that names something to find runs as a keyword search whatever the picker showed, as
    /// a saved search does (``SearchParameters/namesASearchToRun``). The picker used to keep its mode,
    /// so with Search on Meaning a person's Find all mentions, which carries no question, arrived on a
    /// Search Error panel ("Type a question or phrase to search by meaning."), and Corpus Analytics'
    /// "View N documents" ranked the term by meaning and did not show those N documents.
    ///
    /// A hand-off that only sets a scope (Search this volume) runs nothing and leaves the picker alone:
    /// the scope applies to either engine.
    ///
    /// - Parameters:
    ///   - params: The hand-off's parameters.
    ///   - savedSearch: The saved search they are, where the hand-off opens one.
    ///   - set: The set the search runs inside, where the hand-off names one (row L194).
    ///   - leftOut: The documents that a saved search leaves out (row L195).
    ///   - asQuestion: Whether its words are a question to ask on Meaning: one from the search log, where this device can ask
    ///     one (`SearchHandoff.isQuestion`).
    /// - Returns: `true` when the caller must run the search now, through `SearchView.runSearch()`.
    func applyHandoff(_ params: SearchParameters, savedSearch: UUID? = nil, inside set: NamedDocumentSet? = nil,
                      leavingOut leftOut: ProjectDocumentsLeftOut? = nil, asQuestion: Bool = false) -> Bool {
        let namesASearch = params.namesASearchToRun
        // A held list's own engine, which comes back with its rows when the hand-off runs nothing (#1577
        // lane 4): the picker then names the engine of the rows it sits over.
        let heldListEngine = pinnedBase?.direction.baseEngine
        if namesASearch { searchMode = asQuestion ? .meaning : .keywords }
        applyParameters(params, savedSearch: savedSearch, inside: set, leavingOut: leftOut)
        if !namesASearch, let heldListEngine { searchMode = heldListEngine }
        return namesASearch
    }

    /// Which set this screen is showing, composed from what was recorded with the rows.
    ///
    /// The one place iPhone and iPad compose it. `totalMatchCount` is a whole-query count taken beside
    /// the search; it stays optional because the count can fail, and every sentence in
    /// ``ResultSetScope`` is true without one.
    ///
    /// On the view model, and not in `SearchView`, since #1584. The view passed the 1,000-row keyword
    /// ceiling for every search, so a complete browse of 3,000 documents, fetched under 7,500, read
    /// "3,000 loaded · 3,000 total", and a working corpus saved from it was stored as a partial capture.
    /// It also read the picker for the engine (#1597). Here both come from the run that produced the
    /// rows, and a test can read the result without a view.
    var resultSetScope: ResultSetScope {
        ResultSetScope(loaded: results.count,
                       shown: displayedResults.count,
                       fetchLimit: lastFetchLimit,
                       totalMatchCount: totalMatchCount,
                       documentsOnPage: pagedResults.count,
                       pageCount: totalPages,
                       appliedCorpusTruncation: appliedSet?.capture,
                       route: executedRoute,
                       // #1758: the filters the rows were found under, not the sheet's, which wait for a search.
                       narrowing: ResultSetScope.narrowing(ofRowsSignedBy: filterSignatureOfTheRows, route: executedRoute,
                                                           askedOf: semanticDisclosure?.filtersAskedOf))
            // #1577 lane 4: what a layer's sentences owe, by the rule the Mac's window says them by (lane 5).
            .describingLayer(over: pinnedBase, filtersNarrowed: lastLayerFiltersNarrowed, sortOrder: sortOrder)
    }

    // MARK: - Search History

    /// What this screen last wrote to the trail — see ``SearchHistoryWriter/Anchor``.
    ///
    /// Several of `SearchView`'s entry points re-run `search()` for the **same** query with a
    /// changed filter — clearing the volume scope, tapping a tag chip on a result row. Those are
    /// not separate searches the researcher ran, so they refresh the anchored row rather than
    /// minting a second one. The same words asked of the other engine are another search, with a row
    /// of its own. Held here rather than derived from the table, which is shared across windows,
    /// devices and projects.
    private var historyAnchor: SearchHistoryWriter.Anchor?

    /// Records the most recently executed search — the iOS half of the trail's search producer.
    ///
    /// Call once after `search()` completes; `SearchView.runSearch()` is the single site that does
    /// so, which is why every search entry point in that view routes through it. All the rules —
    /// the research-logging gate, the skips for an empty query and a search that failed or never ran, and
    /// the insert-or-refresh decision — live in ``SearchHistoryWriter``, shared with macOS, because two copies of them
    /// is how #612 shipped a trail whose two platforms disagreed about the same query's count.
    ///
    /// - Parameters:
    ///   - projectId: the project active at execution, or `nil` in global context.
    ///   - indexedVolumeCount: how many volumes this device has indexed — the denominator.
    ///   - context: the context to write to.
    ///   - defaults: where the research-logging switch is read from.
    func recordSearchHistory(projectId: UUID?,
                             indexedVolumeCount: Int? = nil,
                             in context: ModelContext,
                             defaults: UserDefaults = .standard) {
        // A layer's row records the list it shows as its whole answer (#1577 lane 4): left with no
        // match count, a complete ranking of 212 rows under a 1,000-row ceiling would print as "at
        // least 212", and a ranking keeps its base's total, which is no count of the layer.
        let layer = executedRoute.isLayer ? pinnedBase : nil
        // So does a Meaning list's (#1688): the list is the whole of its ranking, and recorded with
        // no match count under the engine's 100-row length (`lastFetchLimit`) a full one printed as
        // "at least 100" in the method appendix, with `count_basis` `floor`.
        let recordsTheListWhole = layer != nil || executedRoute == .meaning
        let outcome = SearchHistoryWriter.record(
            SearchHistoryWriter.Reading(
                queryText: submittedQuery,
                engine: lastRunWasSemantic ? .meaning : .keywords,
                // The true total when there is one, the fetched count otherwise. `resultCount`
                // cannot express "unknown", so the honest fallback is what was actually seen.
                resultCount: recordsTheListWhole ? results.count : (totalMatchCount ?? results.count),
                loadedCount: results.count,
                matchCount: recordsTheListWhole ? results.count : totalMatchCount,
                fetchLimit: lastFetchLimit,
                indexedVolumeCount: indexedVolumeCount,
                // The parameters the search was sent with, and the corpus among them. The filters may have moved since:
                // until #2351 these were read as the row was written, whatever this comment said.
                parameters: submittedSearchParameters,
                appliedCorpusId: sentSearch?.set?.workingCorpusId,
                // Rendered in `search()` against these parameters. Deliberately NOT the Query
                // Inspector, which is debounced view state keyed on the live text.
                renderedExpression: lastRenderedExpression,
                // A Meaning run must not be stamped with an FTS-shaped scope signature — the
                // appendix would decode it into "searched document text" claims. The route
                // signature has no `mode=` key, so the fails-closed decoder prints it verbatim.
                // It names the set it ranked inside (#1577 lane 1) and the filters it ran under (the
                // owner's answer 833), and a layer adds its base (`base=`, #1577 lane 4). An earlier
                // build passes over each.
                signatureOverride: SearchScopeSignature.layered(
                    lastRunWasSemantic ? meaningSignature : nil,
                    parameters: submittedSearchParameters, base: layer),
                projectId: projectId,
                ending: SearchHistoryWriter.Ending(hasSearched: hasSearched, hasError: searchError != nil,
                                                   needsModel: semanticNeedsModel)),
            anchor: &historyAnchor,
            in: context,
            defaults: defaults)
        #if DEBUG
        print("[SearchViewModel] SearchHistoryEntry \(outcome): \"\(submittedQuery)\"")
        #else
        _ = outcome
        #endif
    }

    func clearFilters() {
        facetNarrowings = [:]
        phrase = ""
        prefixWildcard = ""
        booleanMode = .and
        excludedTermsText = ""
        dateRangeEnabled = false
        facetYearKeys = nil
        selectedUserTagIds = []
        selectedVolumeIds = []
        selectedSubseriesIds = []
        includeDocumentText = SearchDefaults.scopeDocuments
        includeSummaries = SearchDefaults.scopeSummaries
        includeNotes = SearchDefaults.scopeNotes
        includeFrontMatter = true
        documentTypeFilter = SearchDefaults.documentTypeFilter
        clearPersonFilter()
        // #308. Clear Filters must reach a facet-panel narrowing too — it is set by a single tap
        // and is exactly the kind a reader would expect this button to undo.
        subjectBucket = nil
        subjectBucketKey = nil
        // Reset the project scope selection + Focus "only new" toggle (keep the loaded
        // engaged-key/focus-volume sets — they are context, not user filters, and
        // re-populate only when the project changes).
        projectScope = .off
        projectOnlyNew = false
        // Cleared with the rest. Leaving it made Clear Filters a promise it did not keep for the
        // one filter the control could not display either.
        leaveAppliedSet()
        includeLeftOut()
    }

    /// Replaces every search still under way without starting one, for a list emptied with no search
    /// (#1648): the field cleared on iPhone and iPad. A run that comes back after this writes nothing,
    /// so it cannot put rows back under the empty field, and nothing is searching any more.
    func replaceSearchesUnderWay() {
        replaceRunsUnderWay()
        isSearching = false
    }

    /// Takes the search off the screen, which goes back to its prompt: the reader emptied the field, or
    /// took away the last thing there was to search (#1758). `SearchView` closes the facet panel with it.
    ///
    /// The narrowings the facet panel made go with the search they narrowed
    /// (``clearFacetNarrowings()``). Left in force, a *Narrowed by* chip stood over the prompt, and
    /// taking it away ran a search with nothing to search, which failed with "Enter a keyword, phrase,
    /// or prefix to search." A filter set in the sheet stays, as it stays between searches.
    func endSearchOnScreen() {
        // #1648: a search for words still under way cannot put its rows back.
        replaceSearchesUnderWay()
        results    = []
        hasSearched = false
        searchError = nil
        // #1310: the tag counts describe a result set that is now empty. This clear does not bump
        // `executedSearchVersion`, so the panel's task does not re-run — but a nil scope shows no
        // counts rather than the last query's.
        userTagCountScope = nil
        // #1577 lane 1: the Meaning strip describes the run that produced the rows, and the rows have
        // gone. Left in place, the last run's disclosure kept the strip naming that run's set (or the
        // whole series) over a prompt that names the set the next search will rank inside.
        semanticDisclosure = nil
        clearFacetNarrowings()
    }

    /// Whether the screen would open on the search's best matches, whole: read as a list, in order of relevance, with
    /// nothing hidden as reviewed and no selection to keep.
    private var opensOnTheBestMatches: Bool {
        readsAsAList && sortOrder == .relevance && !checklistMode && !resultSelection.isSelecting
    }

    /// Puts a search's first page on screen while the rest of its list is read (row L178).
    ///
    /// The last search's list goes, with everything said of it, as it goes when a list is cleared: a count, a save or a
    /// facet left on screen would be another search's, over this one's rows. The header says that the search is still
    /// running, and gives no count until the list is whole.
    ///
    /// - Parameters:
    ///   - page: The page.
    ///   - run: The run that found it (#1648).
    private func showFirstPage(_ page: SearchFirstPage, of run: Int) {
        guard searchRuns.isLatest(run), isSearching, opensOnTheBestMatches else { return }
        results = []
        executedRoute = .keywords
        beyondLibraryHits = []
        semanticDisclosure = nil
        totalMatchCount = nil
        lastRenderedExpression = nil
        userTagCountScope = nil
        currentPage = 0
        firstPage = page
    }

    /// Starts a run, which replaces the runs under way and stops the keyword fetch of the one that has
    /// one (#1680), and returns its number. `search()` calls nothing else to start one.
    private func startRun() -> Int {
        stopKeywordFetchUnderWay()
        firstPage = nil
        return searchRuns.startRun()
    }

    /// Replaces the runs under way without starting one, and stops the keyword fetch of the one that
    /// has one (#1680). Every replacement on this screen goes through here or ``startRun()``.
    private func replaceRunsUnderWay() {
        stopKeywordFetchUnderWay()
        firstPage = nil
        searchRuns.replaceRunsUnderWay()
    }

    /// Cancels the keyword fetch under way, if any, so that the kit stops its statements (#1680), and the
    /// ranking of a whole match under way (#1577 lane 6). The run it belonged to writes nothing either way: the
    /// ledger says it was replaced.
    private func stopKeywordFetchUnderWay() {
        keywordFetchUnderWay?.cancel()
        keywordFetchUnderWay = nil
        wholeMatchRankingUnderWay?.cancel()
        wholeMatchRankingUnderWay = nil
    }

    /// Whether the search under way has no words (#1648): a browse, such as a person's Find all
    /// mentions or a subject, or a restored phrase or prefix with nothing typed.
    ///
    /// `SearchView` asks it when the field is emptied. A hand-off or a recalled search with no words
    /// empties the field itself, through ``applyParameters(_:)``, and the search it starts can be under
    /// way before the field's handler runs. That search is the reader's latest request, so the handler
    /// leaves it, and its screen, alone; an emptied field replaces only a search for words.
    var isSearchingWithNoWords: Bool { isSearching && submittedQuery.isEmpty }

    /// Whether the search under way is the one that the field and the filters ask for now, through the same engine (row L199).
    ///
    /// `SearchView` asks it at Return, which then does nothing. It would only send the search back to its beginning, and one for
    /// an exact word as common as *government* takes a minute. Once the search has ended, Return searches again. The filters
    /// count as well as the words, since Return can be what sends a filter that has changed.
    var isSearchingForTheSame: Bool {
        guard isSearching, let sent = sentSearch?.parameters, lastRunWasSemantic == (searchMode == .meaning) else { return false }
        // Its words as a run sends them (``keepSentSearch(_:)``).
        var asked = searchParameters
        let words = keywords.trimmingCharacters(in: .whitespacesAndNewlines)
        asked.keywords = words.isEmpty ? nil : words
        return asked == sent
    }

    func clearAll() {
        // Given the same clear as a hand-off, though only a test calls this (#1577 lane 4).
        leaveBaseForHandoff()
        replaceSearchesUnderWay()
        keywords = ""
        clearFilters()
        results = []
        totalMatchCount = nil
        lastRenderedExpression = nil
        hasSearched = false
        searchError = nil
        // #1310: the counts describe a result set that no longer exists.
        userTagCountScope = nil
        executedRoute = .keywords
        searchSetAsideByModeSwitch = false
        // #1577 lane 1: nor does the Meaning strip describe one.
        semanticDisclosure = nil
        beyondLibraryHits = []
    }

    // MARK: - Computed Properties

    /// The effective volume scope forwarded to `SearchService`: the de-duplicated
    /// union of the individually-selected volumes (`selectedVolumeIds`) and every
    /// indexed volume belonging to a selected subseries (`selectedSubseriesIds`).
    ///
    /// Empty when no volume or subseries filter is active, in which case
    /// `searchParameters` passes `nil` (search the whole indexed corpus).
    var effectiveVolumeIds: [String] {
        var ids = Set(selectedVolumeIds)
        if !selectedSubseriesIds.isEmpty {
            for entry in availableVolumes where selectedSubseriesIds.contains(entry.subseries) {
                ids.insert(entry.volumeId)
            }
        }
        return ids.sorted()
    }

    /// The set of documents that searches run inside, or `nil` for none: a working corpus the reader chose in Filters (M-1),
    /// or one of their sets that a chart or a word cloud handed over with a search (row L194).
    ///
    /// Held as its documents and its name rather than as the record's identifier alone, so that the search parameters stay a
    /// self-contained value, the same reason `documentIds` exists at all, and so that a set in force survives its record being
    /// renamed or changed mid-session. The banner over the results names it, and Filters, and the last line under *No Results*.
    var appliedSet: NamedDocumentSet?

    /// Whether ``appliedSet`` came with a hand-over, which the next hand-over or recalled search ends. A corpus chosen in
    /// Filters stays through them (#1646).
    private(set) var appliedSetWasHandedOver = false

    /// The documents that the saved search opened leaves out, one saved with *Only new to this project*, or `nil` (row L195, the
    /// owner's answer 1037). A line over the results says so, and its ✕ puts them back (``includeLeftOut()``).
    private(set) var leftOut: ProjectDocumentsLeftOut?

    /// ``appliedSet`` where it is the one thing that gates a search's documents, for the last line under *No Results*
    /// (`ZeroResultScope`, L129, #2223): `nil` with none, and while a project's History or Focus scope or a held list gates
    /// the documents as well, when the search ran over less than the set. The Mac's Search window reads its filter view
    /// model's.
    var appliedSetAlone: NamedDocumentSet? {
        projectScope == .off && pinnedBase == nil ? appliedSet : nil
    }

    /// How many documents the next search would run inside, or `nil` when no document set is
    /// applied: the live gate's size, an applied working corpus intersected with the project's
    /// History scope (#1577 lane 1).
    ///
    /// The Meaning strip and the pre-search prompt read it to say where a Meaning search will
    /// rank, and since #1688 the prompt reads it in Keywords mode too, to say what a keyword search
    /// will match inside. Zero is a set that holds nothing, which is not the same as no set.
    ///
    /// While a list cut at its ceiling is held it is the list's whole match, which a question ranks (#1577 lane 6;
    /// `PinnedResultBase.wholeMatchSetSize(for:)`), or `nil` where only reading the match could say it: under a gate
    /// or a filter chosen since. The strip waits over a held list's own rows here in any case (`SearchView`), and the
    /// Mac's window by the same rule.
    var documentSetSize: Int? {
        if let base = pinnedBase, base.ranksWholeMatch { return base.wholeMatchSetSize(for: parametersOutsideBase) }
        return searchParameters.documentIds?.count
    }

    /// Runs searches inside `corpus`, as a tap on its row in Filters asks.
    ///
    /// A corpus with no document in a volume this device has indexed is refused. It would set an empty gate and find nothing,
    /// which reads as "no matches for your query" rather than "you have not indexed this corpus".
    ///
    /// - Parameters:
    ///   - corpus: The corpus.
    ///   - indexedVolumeIds: The volumes this device has indexed.
    /// - Returns: Whether it was applied.
    func apply(_ corpus: WorkingCorpus, indexedVolumeIds: Set<String>) -> Bool {
        let resolution = WorkingCorpusResolver(indexedVolumeIds: indexedVolumeIds).resolve(corpus)
        guard !resolution.indexedKeys.isEmpty else { return false }
        // What is known of the corpus's own truncation goes with it, because this is the one place the corpus is in hand.
        appliedSet = NamedDocumentSet(record: ReaderSetRecord(kind: .workingCorpus, id: corpus.id), name: corpus.name,
                                      documentKeys: resolution.indexedKeys, capture: corpus.truncationAtCapture)
        appliedSetWasHandedOver = false
        return true
    }

    /// Whether searches run inside `corpus`. The record says so and not the name, since two corpora can have one name: until
    /// row L194 Filters marked both.
    func isApplied(_ corpus: WorkingCorpus) -> Bool {
        appliedSet?.record == ReaderSetRecord(kind: .workingCorpus, id: corpus.id)
    }

    /// Takes the set that a search was handed over with (row L194), in the place of any other.
    ///
    /// A search handed over with none ends a set that came the same way: *Search for this term*, after *Search within this
    /// corpus*, is a search of everything. A corpus that the reader chose in Filters stays, and its banner with it (#1646).
    ///
    /// What a saved search leaves out is its own, and goes with it.
    ///
    /// - Parameters:
    ///   - set: The set, or `nil`.
    ///   - leftOut: The documents that the search leaves out, or `nil`.
    func take(handedOver set: NamedDocumentSet?, leavingOut leftOut: ProjectDocumentsLeftOut? = nil) {
        self.leftOut = leftOut
        guard let set else {
            if appliedSetWasHandedOver { leaveAppliedSet() }
            return
        }
        // The corpus the reader chose is still their choice when a chart of it opens Search inside it.
        let isTheReadersOwn = appliedSet != nil && !appliedSetWasHandedOver && set.record != nil
            && set.record == appliedSet?.record
        appliedSet = set
        appliedSetWasHandedOver = !isTheReadersOwn
    }

    /// Leaves the set, so that searches run over everything the other filters allow.
    func leaveAppliedSet() {
        appliedSet = nil
        appliedSetWasHandedOver = false
    }

    /// Puts back the documents that a saved search left out.
    func includeLeftOut() { leftOut = nil }

    /// The search as *Save this search* keeps it: inside a working corpus, with every document of the corpus, and not only the
    /// ones in volumes indexed here (row L195). So it opens inside the corpus on a device that has indexed more of it, and on
    /// this one once it has. The Mac's window saves its own parameters, by the same rule
    /// (`SearchParameters.savedInsideAll(of:projectGate:in:)`).
    ///
    /// - Parameter context: The store that holds the corpus.
    /// - Returns: The parameters to save.
    func parametersToSave(in context: ModelContext) -> SearchParameters {
        searchParameters.savedInsideAll(of: appliedSet, projectGate: projectDocumentGate, in: context)
    }

    /// The documents that the project's scope limits a search to, as *History* does, or `nil` where it sets no such limit. The
    /// Mac's window reads its filter view model's, for the search it saves.
    var projectDocumentGate: [String]? { projectScopedGates.documentIds }

    /// The volume scope + History/Focus document gate the active project scope produces
    /// (#377 Phase 2). History gates `documentIds` to the engaged set. Focus scopes to
    /// volumes: a **manual** volume selection (or applied custom scope) *overrides* the
    /// subject-derived focus volumes, otherwise the subject volumes apply; a Focus scope
    /// with neither matches nothing (an empty `documentIds`, mirroring History's empty-set
    /// contract) rather than silently searching the whole corpus.
    private var projectScopedGates: (volumeIds: [String]?, documentIds: [String]?) {
        let manualVolumes = effectiveVolumeIds.isEmpty ? nil : effectiveVolumeIds
        switch projectScope {
        case .off:
            return (manualVolumes, nil)
        case .history:
            return (manualVolumes, projectEngagedDocumentKeys)
        case .focus:
            if let manualVolumes { return (manualVolumes, nil) }        // manual overrides
            return projectFocusVolumeIds.isEmpty
                ? (nil, [])                                             // neither → match nothing
                : (projectFocusVolumeIds, nil)                         // subject-derived
        }
    }

    /// The parameters of the search that actually **ran**: its words and its filters, as they were when it was sent.
    ///
    /// ``searchParameters`` reads the live fields: `keywords`, which changes on every keystroke, and the filters, which the
    /// Filters sheet changes as they are chosen and runs under only when it closes. Whatever describes the results on screen
    /// must read what produced them, or it reports on a search the reader has set up and not run. These do:
    /// - the search log's row, and with it the method appendix (``recordSearchHistory(projectId:indexedVolumeCount:in:defaults:)``);
    /// - *No Results*: what the search looked in, and which of its words is in no document;
    /// - the concordance and Collocates, for the words alone, a restored phrase and prefix among them;
    /// - the facet panel, over a list that no keyword match found (``facetParameters``);
    /// - Save as Working Corpus, and the offer to search by meaning, for the words as typed;
    /// - Checklist Mode and a selection, before any search has completed.
    ///
    /// Until #2351 the words were the search's and the filters were the live ones. Before the first search there is nothing on
    /// screen to describe, and these are the filters as they stand, with no words. The Mac's window runs every change of a filter
    /// at once, and its `MacSearchViewModel.submittedSearchParameters` reads them live.
    var submittedSearchParameters: SearchParameters {
        if let sentSearch { return sentSearch.parameters }
        var params = searchParameters
        params.keywords = nil
        return params
    }

    /// The set of documents that the search on screen ran inside, or `nil`: what ``appliedSet`` was when it was sent.
    private var submittedSet: NamedDocumentSet? {
        guard let sentSearch else { return appliedSet }
        return sentSearch.set
    }

    /// The chart that *Visualize in Corpus Analytics* opens over the results on screen: the search's words, in the documents
    /// that it looked in (row L194, the owner's answer 1019, `AnalyticsSearchHandoff.chart(of:inside:tagName:volumesName:)`).
    ///
    /// Of the search that **ran**, and not of the field and the filters as they stand, which the reader may be changing: the
    /// chart stands beside its results. `nil` over a question's results, whose words aren't terms.
    ///
    /// - Parameters:
    ///   - tagName: A tag's name by its id.
    ///   - volumesName: What to call a choice of volumes.
    /// - Returns: The chart, or `nil` where there is none to offer.
    func chartOfTheSearch(tagName: (UUID) -> String?, volumesName: ([String]) -> String) -> AnalyticsParameters? {
        guard executedRoute.offersReadings else { return nil }
        return AnalyticsSearchHandoff.chart(of: submittedSearchParameters, inside: submittedSet, tagName: tagName, volumesName: volumesName)
    }

    /// Whether the results on screen have a chart to open, which is when they're those of words.
    var offersAChart: Bool { executedRoute.offersReadings && submittedSearchParameters.hasTextTerms }

    /// What the iOS Query Inspector refreshes on: the parts of the live parameter set the inspection reads,
    /// `QueryInspector.Inputs` of `searchParameters`.
    ///
    /// The inspection reads more than the typed text. Its operands, not-applied rows and narrower-than-typed caption
    /// come from the combined parse of `keywords` with a restored search's `phrase`, `prefixWildcard` and excluded
    /// terms (`SearchService.parsedQuery(for:)`); the scope flags decide which expressions render; and the filters
    /// decide whether a query with no expression runs filter-only, and what the scoped counts count. Keyed on
    /// `keywords` alone, as `SearchView` was, Clear Filters removed a restored phrase and left the strip describing the
    /// search before it: `cold OR -korea` beside the phrase "cold war" is searched exactly, and without it is narrower
    /// than typed (#1297 round 1, F7).
    ///
    /// Not the whole parameter set, whose `==` also compares four fields no pass reads — `personLabel`, `personAnchor`,
    /// `booleanMode` and `projectId`. After a rollup rebuild `refreshPersonRollupBinding(using:)` captures an anchor, or
    /// relabels the filter, without running a search, and a key that moved with them restarted the refresh, which
    /// replaced the inspection's scoped counts and cleared the zero-result blame (#1297 round 2, A3).
    /// `QueryInspector.Inputs` says which fields are read and why, and `QueryInspectionTests` fails when
    /// `SearchParameters` gains a field neither side names. The macOS window keys the same refresh on `queryText` and
    /// `parametersVersion`, which its filter and scope edits bump and a person filter's anchor capture or relabel does
    /// not.
    ///
    /// Neither key holds the indexed-volume count or the live index, which the inspection also reads; see
    /// `QueryInspector.Inputs`.
    var queryInspectorRefreshKey: QueryInspector.Inputs { QueryInspector.Inputs(searchParameters) }

    /// The live parameter set: the typed text, the restored structured fields, the scope flags and every filter, as
    /// the next search would run them.
    ///
    /// While a base is held its members join the document gate (#1577 lane 4,
    /// `DocumentScopeGate.combine(corpus:projectGate:pin:)`), so a layer runs inside it, the Query Inspector's counts
    /// "in your current scope" are counts inside it, and the Meaning strip and prompt name its size. Nothing else
    /// reads the base from here: ``hasActiveFilters`` and ``activeNarrowings`` read the fields, so the filter glyph
    /// does not light for it.
    var searchParameters: SearchParameters { parameters(insideBase: pinnedBase) }

    /// The live parameter set with no held base: what ``searchParameters`` was before #1577 lane 4, and what a held
    /// base's own filters are compared with.
    private var parametersOutsideBase: SearchParameters {
        let kw = keywords.trimmingCharacters(in: .whitespaces)
        let ph = phrase.trimmingCharacters(in: .whitespaces)
        let pw = prefixWildcard.trimmingCharacters(in: .whitespaces)
        let excluded = excludedTermsText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        let range = dateRangeDays
        let scoped = projectScopedGates
        return SearchParameters(
            keywords: kw.isEmpty ? nil : kw,
            phrase: ph.isEmpty ? nil : ph,
            booleanMode: booleanMode,
            excludedTerms: excluded,
            prefixWildcard: pw.isEmpty ? nil : pw,
            dateRange: range,
            yearKeys: facetYearKeys,
            subjectTagIds: [],
            userTagIds: selectedUserTagIds.map(\.uuidString),
            volumeIds: scoped.volumeIds,
            documentIds: DocumentScopeGate.combine(corpus: appliedSet?.documentKeys,
                                                   projectGate: scoped.documentIds),
            // Project Focus "only new" (#377 Phase 2b): excludes the engaged set so discovery
            // emphasizes fresh material. Only in `.focus` with the toggle on. Or the documents that a saved search
            // leaves out, which a project's scope takes the place of (row L195).
            excludeDocumentIds: (projectScope == .focus && projectOnlyNew)
                ? projectEngagedDocumentKeys : leftOut?.documentKeys,
            includeDocumentText: includeDocumentText,
            includeSummaries: includeSummaries,
            includeNotes: includeNotes,
            documentTypeFilter: documentTypeFilter,
            personRef: personRefText.trimmingCharacters(in: .whitespaces).isEmpty
                ? nil
                : personRefText.trimmingCharacters(in: .whitespaces),
            personRollupId: personRollupId,
            personLabel: personLabel,
            personAnchor: personAnchor,
            includeFrontMatter: includeFrontMatter,
            subjectBucket: subjectBucket,
            subjectBucketKey: subjectBucketKey,
            subjectRef: subjectRef,
            subjectName: subjectName
        )
    }

    /// The number of results currently shown to the user — the checklist-filtered count, so the
    /// results-count header matches the visible rows.
    var resultCount: Int { displayedResults.count }

    /// The search service, for tests that need to drive the count loader.
    var searchServiceForTesting: SearchService { searchService }

    /// How many documents in the current result set carry each user tag, keyed by
    /// `UUID.uuidString` (R-1 follow-up).
    ///
    /// Populated on demand when the filter sheet opens — never eagerly, and never for the
    /// facet panel. An absent key means the tag matched nothing, or counts have not been
    /// computed; the surface distinguishes those with ``hasUserTagCounts``.
    var userTagCounts: [String: Int] = [:]

    /// Whether the tag counts have been computed for the current match.
    ///
    /// Separate from `userTagCounts.isEmpty`, because "every tag matched nothing" and "not
    /// computed yet" must render differently — the first is an answer.
    var hasUserTagCounts: Bool = false

    /// Whether the count pass is running.
    var isCountingUserTags: Bool = false

    /// Counts each of `tags` against the result set `matchParameters` describes.
    ///
    /// - Parameter matchParameters: the query to count against. Passed in rather than read
    ///   from `self` because on macOS this view model is the *filter sheet's* — seeded by
    ///   `MacSearchViewModel.syncToFilterVM`, which copies `phrase` but **not** `keywords`.
    ///   Counting against `self.searchParameters` there would silently describe a different
    ///   result set than the one on screen.
    func loadUserTagCounts(
        scope: UserTagCountScope,
        tags: [UserTag],
        service: SearchService?
    ) async {
        guard let service, !tags.isEmpty else { return }
        isCountingUserTags = true
        defer { isCountingUserTags = false }
        do {
            let counts: [String: Int]
            switch scope {
            case .match(let matchParameters):
                // The keyword route, unchanged: rebuild the executed match and count over it.
                counts = try await service.userTagCounts(parameters: matchParameters, tagIds: tags.map(\.id.uuidString))
            case .resultKeys(let keys):
                // The keys are already filtered by the backend, so no filters are applied and no
                // expression is asked for. No parameters are given either: a count that asked for an
                // expression, which is how the Meaning leak happened (#1310), would fail for want of words.
                counts = try await service.userTagCounts(
                    parameters: SearchParameters(), tagIds: tags.map(\.id.uuidString),
                    documentKeys: keys.map { (volumeId: $0.volumeId, documentId: $0.documentId) })
            }
            guard !Task.isCancelled else { return }
            userTagCounts = counts
            hasUserTagCounts = true
        } catch {
            // A query with no searchable content throws `emptyQuery`; that is not a count
            // failure and must not leave `hasUserTagCounts` true with stale numbers.
            userTagCounts = [:]
            hasUserTagCounts = false
        }
    }

    /// The match total to show the facet panel, or `nil` when it is not known (R-1c).
    ///
    /// The search's own count where it has one. Where the count failed, the fetched count only when the fetch
    /// demonstrably did **not** hit its cap: at the cap the real total is unknown, and
    /// reporting 15,000 as "all 15,000 matches" would be exactly the lie the Q-M2 work removed
    /// from macOS. The panel renders "total unavailable" instead.
    ///
    /// The facet *sections* are unaffected either way: they aggregate over the whole match in
    /// SQL, independent of what was fetched.
    var totalMatchCountForFacets: Int? {
        // The real total when one was taken; otherwise the old rule, which refuses to report the
        // fetched count as a total once the fetch hit its ceiling. The fallback is not dead code —
        // `searchCount` can fail, and `nil` is what the panel already renders as "total
        // unavailable". Over a first page there is no list yet, and no count of one (row L178).
        guard firstPage == nil else { return nil }
        return totalMatchCount ?? Self.facetTotal(fetched: results.count, cap: lastFetchLimit)
    }

    /// The rule behind ``totalMatchCountForFacets``, extracted so it can be tested at the
    /// boundary.
    ///
    /// It has to be: a test that only exercises an empty result set cannot distinguish
    /// "return the fetched count" from "return nil at the cap" — both give 0 — and a
    /// mutation replacing the whole rule with `fetched` passed on exactly that basis.
    /// Reaching the real cap in a test would need a fixture of 15,000 documents.
    static func facetTotal(fetched: Int, cap: Int) -> Int? {
        fetched >= cap ? nil : fetched
    }

    /// Applies a facet narrowing (R-1c).
    ///
    /// iOS holds filter state as individual fields rather than macOS's single
    /// `SearchParameters`, so `FacetNarrowing.apply(to:)` cannot be shared — the fields are
    /// this view model's own. What *is* shared is the destination: every case writes a field
    /// the filter sheet also owns, so a facet and the sheet can never disagree, which is the
    /// property the design asks for.
    func applyFacetNarrowing(_ narrowing: FacetNarrowing) {
        switch narrowing {
        case .year(let year):
            guard let start = dayToHold("\(year)-01-01"), let end = dayToHold("\(year)-12-31") else { return }
            dateRangeEnabled = true
            setDateRangeFromCode(startDay: start, endDay: end)
        case .volume(let volumeId):
            // Replace rather than add: the facet's count is for that volume alone, so
            // unioning would return more documents than the row promised.
            selectedVolumeIds = [volumeId]
            selectedSubseriesIds = []
        case .person(let rollupId, let label):
            personRollupId = rollupId
            // #1092: carry the tapped bucket's display name, or the chip can't say who it is.
            personLabel = label
            // Drop any anchor from a previous person: it names someone else, and leaving it would
            // make the next rebind silently re-point this filter back at them.
            personAnchor = nil
            // A rollup and a typed ref are alternative spellings of one filter; leaving the
            // text set would AND them and silently undercount.
            personRefText = ""
        case .documentType(let filter):
            documentTypeFilter = filter
        case .subject(let bucket):
            // Replace rather than union, for the reason `.volume` gives: the row's count is for
            // that bucket alone.
            subjectBucket = bucket
            subjectBucketKey = DocumentSubjectStore.shared?.bucketVocabulary.key(at: bucket)
        }
        recordFacetNarrowing(Self.chipId(of: narrowing))
        // No version bump: unlike macOS, this view model has no `parametersVersion` and iOS
        // re-runs the search explicitly. The caller owns that — see `SearchView`.
    }

    /// The *Narrowed by* chip a single-tap narrowing shows as (``activeNarrowings``).
    private static func chipId(of narrowing: FacetNarrowing) -> String {
        switch narrowing {
        case .year: "date"
        case .volume: "volume"
        case .person: "person"
        case .documentType: "type"
        case .subject: "subject"
        }
    }

    /// The narrowings the facet panel made, by chip id, each with the value it set (#1758).
    ///
    /// A facet narrows the search on screen, so its narrowing belongs to that search:
    /// ``clearFacetNarrowings()`` takes it away with the search. Each is kept with the value the panel
    /// set, so that a field the reader has changed in the sheet since is the reader's, and stays.
    @ObservationIgnored private var facetNarrowings: [String: String] = [:]

    /// Records the chip `id` as the facet panel's, with the value it stands for now; a chip the
    /// narrowing cleared is no longer recorded.
    private func recordFacetNarrowing(_ id: String) {
        facetNarrowings[id] = narrowingValue(id)
    }

    /// What the chip `id` stands for now, to compare with what the facet panel set: `nil` when it is
    /// not in force. Only the chips a facet can set have one.
    private func narrowingValue(_ id: String) -> String? {
        switch id {
        case "date":
            return dateRangeEnabled ? "\(dateRangeStartDay)/\(dateRangeEndDay)" : nil
        case "years":
            return facetYearKeys.map { $0.sorted().joined(separator: ",") }
        case "volume":
            return selectedVolumeIds.isEmpty ? nil : selectedVolumeIds.sorted().joined(separator: ",")
        case "person":
            return personRollupId.map(String.init)
        case "type":
            return documentTypeFilter == .all ? nil : documentTypeFilter.rawValue
        case "subject":
            return subjectBucketKey ?? subjectBucket.map(String.init)
        default:
            return nil
        }
    }

    /// Takes away each narrowing the facet panel made that is still as the panel made it (#1758).
    ///
    /// Called when the search they narrowed leaves the screen (``endSearchOnScreen()``). A chip the
    /// reader has since taken away, or a field changed in the sheet since, is not the panel's any more.
    func clearFacetNarrowings() {
        let made = facetNarrowings
        facetNarrowings = [:]
        for (id, value) in made where narrowingValue(id) == value {
            clearNarrowing(id)
        }
    }

    /// Applies a staged facet selection (#775), routed through the one shared applier.
    ///
    /// iOS holds its filters as individual fields rather than a `SearchParameters`, so this
    /// round-trips through a value: build the parameters, let `FacetSelectionApplier` write the
    /// change, read the result back. That is a little indirect and it is the point — the
    /// single-tap path has two appliers, one per platform, and they have already drifted.
    func applyFacetSelection(_ section: FacetSection, keys: [String]?) {
        var parameters = searchParameters
        FacetSelectionApplier.apply(section, keys: keys, to: &parameters)
        switch section {
        case .years:
            facetYearKeys = parameters.yearKeys
            recordFacetNarrowing("years")
        case .volumes:
            // A subseries selection is a different way of naming volumes and would widen the gate
            // back out — the same reason the single-tap path clears it.
            selectedVolumeIds = parameters.volumeIds ?? []
            selectedSubseriesIds = []
            recordFacetNarrowing("volume")
        case .people, .documentType, .provenance, .subjects:
            break
        }
    }

    /// The person filter's fields as one value, which the Mac's window writes too.
    var personBinding: PersonFilterBinding {
        get { PersonFilterBinding(rollupId: personRollupId, label: personLabel, anchor: personAnchor, ref: personRefText) }
        set {
            personRollupId = newValue.rollupId
            personLabel = newValue.label
            personAnchor = newValue.anchor
            personRefText = newValue.ref ?? ""
        }
    }

    /// The people the last search could have been for, where it held one volume's id that several people have (#2210).
    /// `search()` finds them, and on the Mac the window's own search does.
    var personChoices: PersonChoices?

    /// The saved search that was opened, until another search is: it keeps the reader's choice among ``personChoices``.
    @ObservationIgnored private var openedSavedSearch: UUID?

    /// The people Filters lists to choose from, because the saved search can't tell which of them it is for, or couldn't
    /// until the reader chose. Usually none.
    var peopleToChooseFrom: [PersonNameMatch] { personChoices?.people(for: personBinding) ?? [] }

    /// What the person filter is called, here and in Filters; `nil` where there is none.
    var personFilterLabel: String? { personBinding.shownName(amongPeople: peopleToChooseFrom.count) }

    /// Filters to the person picked from the Person filter's list (#2210), in place of whoever it named before.
    ///
    /// The pick sets what Facets' *People* and Find all mentions set, the person across every volume, with the entry
    /// they are found again by. Until #2210 it set one volume's id for the name, which the search then matched in every
    /// volume: the first *Kennedy, John F.* it offered found 522 of the 4,147 documents that mention him, and 4 that
    /// mention someone else.
    func filterByPerson(_ match: PersonNameMatch) {
        personBinding = PersonFilterBinding(match)
        personChoices = nil
    }

    /// The saved search that a pick of `match` in Filters says whom it is for, and that is to keep them (#2210): the one
    /// that was opened, where `match` is one of ``peopleToChooseFrom``, picked from that list or found by typing the name.
    func savedSearch(toKeep match: PersonNameMatch) -> UUID? {
        peopleToChooseFrom.contains { $0.anchor == match.anchor } ? personChoices?.savedSearch : nil
    }

    /// Filters to the one of ``peopleToChooseFrom`` the reader meant, who stay listed with that one marked (#2210).
    /// `SearchFilterView`, which lists them, writes the choice into the saved search.
    func choosePerson(_ match: PersonNameMatch) {
        personBinding = PersonFilterBinding(match)
        personChoices?.chosen = match.anchor
    }

    /// Takes the person filter away, in either of its forms.
    func clearPersonFilter() {
        personBinding = PersonFilterBinding()
        personChoices = nil
    }

    /// Finds the person the filter names in the index as it stands, before a search runs (#2210).
    ///
    /// A person's number is the index's own, and a search can arrive with an old one, or with one volume's id in place
    /// of a person: recalled from Saved Searches, or handed over by another screen. This changes how the search holds
    /// its person, never whom the reader chose (``PersonRollupRefresh/filterToRun(_:listed:of:using:)``).
    ///
    /// It writes nothing: ``search()`` does, once it has asked whether a later run replaced it (#1648).
    ///
    /// - Returns: How the filter is to hold its person, and the people it could have been for. `nil` where it names no
    ///   one, or where it was changed while the index was read, since that change is the newer.
    private func findFilteredPerson() async -> (binding: PersonFilterBinding, choices: PersonChoices?)? {
        let before = personBinding
        guard before != PersonFilterBinding() else { return nil }
        let found = await PersonRollupRefresh.filterToRun(
            before, listed: personChoices, of: openedSavedSearch, using: personMentionStore)
        return personBinding == before ? found : nil
    }

    /// Re-resolves the person filter against the live rollup after a rebuild (#747).
    ///
    /// Call on every `AppState.personRollupGeneration` change: the rollup table is renumbered from 1 on
    /// every rebuild, so an id held since before a merge points at whoever now occupies that slot. Sets
    /// ``droppedPersonFilterNotice`` when no volume names the person any more, so the view can tell the
    /// user rather than quietly returning a wider result set.
    ///
    /// - Returns: `true` if the caller should re-run the search (the filter changed).
    @discardableResult
    func refreshPersonRollupBinding(using store: PersonMentionStore?) async -> Bool {
        let before = personBinding
        let (after, dropped) = await PersonRollupRefresh.rebind(before, using: store)
        guard after != before else { return false }
        personBinding = after
        if dropped {
            droppedPersonFilterNotice = String(
                localized: "search.person.filterDropped",
                defaultValue: "The person filter was cleared — \(before.label ?? "that person") is no longer in the indexed corpus.")
        }
        // A pure anchor capture changes no filter, so it must not cost the user a re-run.
        return dropped || after.rollupId != before.rollupId
    }

    /// The narrowings currently in force, as clearable summaries (R-1c).
    ///
    /// iOS has never had an active-filter row — only a filled filter glyph, which says
    /// *that* something is filtered but not what, and offers no way back. That gap is
    /// tolerable when every filter was set in a sheet the user just closed; it is not
    /// tolerable once a single tap in a facet list can narrow the result set, because then
    /// the narrowing is the interaction and it needs to be legible and reversible.
    ///
    /// Derived from the live fields rather than remembered from the tap, so it cannot drift
    /// from what is actually filtering, and so it also covers filters set in the sheet.
    var activeNarrowings: [ActiveNarrowing] {
        var out: [ActiveNarrowing] = []
        if let scope = projectScopeNarrowing {
            out.append(ActiveNarrowing(id: "project", label: scope))
        }
        if dateRangeEnabled {
            out.append(ActiveNarrowing(
                id: "date",
                // In words, one day once, as the Mac's filter has it (the owner's answer 849).
                label: WordCloudScope.dateRangeTitle(startISO: dateRangeStartDay, endISO: dateRangeEndDay)))
        }
        if let years = facetYearKeys {
            out.append(ActiveNarrowing(
                id: "years",
                // Named, not counted, up to three: "1951, 1953" is the whole point of #775 and a
                // chip reading "2 years" would hide which two. Beyond three the list is longer
                // than the chip, so it degrades to a count.
                label: years.isEmpty
                    ? String(localized: "search.narrowing.years.none",
                             defaultValue: "No years")
                    : years.count <= 3
                    ? years.sorted().joined(separator: ", ")
                    : CountCopy.phrase(years.count,
                                       one: String(localized: "search.narrowing.years.one",
                                                   defaultValue: "%@ year"),
                                       many: String(localized: "search.narrowing.years.many",
                                                    defaultValue: "%@ years"))))
        }
        if !selectedVolumeIds.isEmpty {
            out.append(ActiveNarrowing(
                id: "volume",
                label: selectedVolumeIds.count == 1
                    ? selectedVolumeIds[0]
                    : CountCopy.phrase(selectedVolumeIds.count,
                                       one: String(localized: "search.narrowing.volumes.one",
                                                   defaultValue: "%@ volume"),
                                       many: String(localized: "search.narrowing.volumes.many",
                                                    defaultValue: "%@ volumes"))))
        }
        if !selectedSubseriesIds.isEmpty {
            out.append(ActiveNarrowing(
                id: "subseries",
                label: String(localized: "search.narrowing.subseries",
                              defaultValue: "\(selectedSubseriesIds.count) subseries")))
        }
        // Both forms of the filter, as on the Mac: a search saved before 1.1.1 can hold a volume's id in place of a
        // person, and until #2210 that filter narrowed the list here with no chip to say so or to clear it.
        if let personFilterLabel {
            out.append(ActiveNarrowing(id: "person", label: personFilterLabel))
        }
        if !selectedUserTagIds.isEmpty {
            // `Set<UUID>`, not an array — so no index subscript, and a stable label needs a
            // deterministic pick rather than whatever the set iterates first.
            let onlyName = selectedUserTagIds.count == 1
                ? selectedUserTagIds.first.flatMap { id in
                    availableUserTags.first { $0.id == id }?.name }
                : nil
            out.append(ActiveNarrowing(
                id: "tag",
                // A deleted tag is said first: until L174 it read "1 tag", over a list with nothing in it.
                label: DeletedTagCopy.filterLabel(chosen: selectedUserTagIds.count, deleted: deletedTagFilterIds.count)
                    ?? onlyName
                    ?? (CountCopy.phrase(selectedUserTagIds.count,
                                         one: String(localized: "search.narrowing.tag.one",
                                                     defaultValue: "1 tag"),
                                         many: String(localized: "search.narrowing.tags",
                                                      defaultValue: "%@ tags")))))
        }
        if documentTypeFilter != .all {
            out.append(ActiveNarrowing(id: "type", label: documentTypeFilter.searchName))
        }
        // What a Keywords search doesn't read, each by the switch that turned it off, and in a Keywords search alone, as the filter
        // glyph counts it. Until row L218 the glyph alone said so once Filters was closed.
        if searchMode == .keywords {
            if !includeDocumentText {
                out.append(ActiveNarrowing(
                    id: "documentText",
                    label: String(localized: "search.narrowing.documentText", defaultValue: "No document text")))
            }
            if !includeSummaries {
                out.append(ActiveNarrowing(
                    id: "summaries",
                    label: String(localized: "search.narrowing.summaries", defaultValue: "No summaries")))
            }
            if !includeNotes {
                out.append(ActiveNarrowing(
                    id: "notes",
                    label: String(localized: "search.narrowing.notes", defaultValue: "No research notes")))
            }
        }
        // Only where the list could hold it, by the filter glyph's own rule (``hasActiveFilters(in:)``). Until row L200 the glyph
        // alone said so once Filters was closed. The Mac has a filter of its own for it beside the field.
        if !includeFrontMatter, listCanHoldFrontMatter(in: searchMode) {
            out.append(ActiveNarrowing(
                id: "frontMatter",
                label: String(localized: "search.narrowing.frontMatter", defaultValue: "No front matter")))
        }
        if let bucket = subjectBucketKey
            .flatMap({ DocumentSubjectStore.shared?.bucketVocabulary.id(forKey: $0) }) ?? subjectBucket {
            // Named from the vocabulary, not from the tap: this list is derived from live fields
            // precisely so it cannot describe a filter that is no longer the one applied. A bucket
            // the vocabulary cannot name still gets a chip — a filter with no way back is the one
            // failure this whole list exists to prevent.
            out.append(ActiveNarrowing(
                id: "subject",
                label: DocumentSubjectStore.shared?.bucketVocabulary.label(at: bucket)
                    ?? String(localized: "search.narrowing.subject.unknown",
                              defaultValue: "Subject filter")))
        }
        // The subject chip, separate from the bucket one above: they are different grains and a
        // reader can hold both at once (a bucket from the facet, a subject from the explorer).
        // Named from the STORED name rather than re-resolved, because after an upstream re-mint the
        // ref no longer resolves and a chip that vanished would be a filter with no way back — the
        // one failure this list exists to prevent.
        if subjectRef != nil {
            out.append(ActiveNarrowing(
                id: "subjectRef",
                label: subjectName ?? String(localized: "search.narrowing.subjectRef.unknown",
                                             defaultValue: "Subject filter")))
        }
        return out
    }

    /// What the project's scope is called in *Narrowed by*, in the words of its picker in Filters, or `nil` where it's off.
    private var projectScopeNarrowing: String? {
        switch projectScope {
        case .off: nil
        case .history: String(localized: "search.narrowing.project.history", defaultValue: "Project history")
        case .focus: projectOnlyNew
            ? String(localized: "search.narrowing.project.focus.onlyNew", defaultValue: "Project focus, only new")
            : String(localized: "search.narrowing.project.focus", defaultValue: "Project focus")
        }
    }

    /// Clears one active narrowing by its identifier.
    func clearNarrowing(_ id: String) {
        facetNarrowings[id] = nil
        switch id {
        case "project": projectScope = .off; projectOnlyNew = false
        case "documentText": includeDocumentText = true
        case "summaries": includeSummaries = true
        case "notes": includeNotes = true
        case "date": dateRangeEnabled = false
        case "years": facetYearKeys = nil
        case "volume": selectedVolumeIds = []
        case "subseries": selectedSubseriesIds = []
        case "person": clearPersonFilter()
        case "type": documentTypeFilter = .all
        case "frontMatter": includeFrontMatter = true
        case "tag": selectedUserTagIds = []
        case "subject": subjectBucket = nil; subjectBucketKey = nil
        case "subjectRef": subjectRef = nil; subjectName = nil
        default: return
        }
        // Caller re-runs the search, matching this view model's existing convention.
    }

    /// Whether the list that a search on `mode`'s engine makes can hold front matter, which *Include front matter* then keeps
    /// or leaves out, and *Documents only* leaves out where a volume's editors wrote it (#2371).
    ///
    /// Words find front matter. A question asked of the series never does, since front matter has no match data. But one asked
    /// of a list that words found ranks that list, and keeps the front matter in it, last and unranked.
    ///
    /// - Parameter mode: The engine the search runs on. The Mac's filter panel has a view model that holds no list, so a
    ///   question there is read as one asked of the series; its window has a **Front matter** filter of its own.
    func listCanHoldFrontMatter(in mode: SearchMode) -> Bool {
        mode == .keywords || pinnedBase?.direction == .rankByMeaning
    }

    /// Whether a filter is set that this view model's own search reads, for the filter glyph:
    /// ``hasActiveFilters(in:)`` for the engine that search runs on.
    var hasActiveFilters: Bool { hasActiveFilters(in: searchMode) }

    /// Whether a filter is set that a search on `mode`'s engine reads: what lights the filter glyph and puts **Clear** in
    /// Filters.
    ///
    /// What a search reads (document text, summaries and research notes) counts in a Keywords search alone. A Meaning search
    /// reads none of it, and Filters leaves the section out then (the owner's answer 789), so counting it lit the glyph and
    /// offered Clear with nothing in the panel to clear. Front matter left out counts wherever the list could hold it
    /// (``listCanHoldFrontMatter(in:)``), which is where Filters has its switch.
    ///
    /// **Whatever lights it is said on the screen** (row L218). A chip says it (``activeNarrowings``), or the line over the
    /// results that names a set of documents or the ones left out. A saved search can bring a phrase, a word's beginning or
    /// excluded words that Filters has no field for: the strip that shows what's searched for says those, and **Clear** takes
    /// them away. They count in a Keywords search alone too, since a question reads none of them. Its *any of these words*
    /// doesn't count: no search has read it since June 2026, when the search field began to take an OR
    /// (`FTS5InlineQueryParser`).
    ///
    /// - Parameter mode: The engine the search runs on: the Mac's window passes its own, since the view model behind its
    ///   filter panel doesn't hold it.
    func hasActiveFilters(in mode: SearchMode) -> Bool {
        if documentTypeFilter != .all { return true }
        if personRollupId != nil { return true }
        if !personRefText.trimmingCharacters(in: .whitespaces).isEmpty { return true }
        if dateRangeEnabled { return true }
        // `nil` is no filter; an EMPTY array is a real filter that matches nothing, so this tests
        // for presence rather than for non-emptiness.
        if facetYearKeys != nil { return true }
        // #308's facet-panel narrowing. Like `facetYearKeys` it is set by a tap rather than in the
        // sheet, which is precisely why it has to be reported: nothing else on screen would.
        if subjectBucket != nil { return true }
        if subjectRef != nil { return true }
        if !selectedVolumeIds.isEmpty { return true }
        if !selectedSubseriesIds.isEmpty { return true }
        if !selectedUserTagIds.isEmpty { return true }
        if mode == .keywords, !excludedTermsText.isEmpty || !phrase.isEmpty || !prefixWildcard.isEmpty { return true }
        if mode == .keywords, !includeDocumentText || !includeSummaries || !includeNotes { return true }
        if listCanHoldFrontMatter(in: mode), !includeFrontMatter { return true }
        if projectScope != .off { return true }
        // A set gates every row, so the filter glyph must say so. It was
        // missing here because a corpus is applied through its own field rather than through the
        // volume-checkbox field a custom volume scope writes — so it inherited none of the filter
        // vocabulary that field carries for free.
        return appliedSet != nil || leftOut != nil
    }

    func makeEntry(from result: SearchResult) -> DocumentBrowserEntry {
        DocumentBrowserEntry(
            documentId: result.documentId,
            volumeId: result.volumeId,
            documentNumber: result.documentNumber,
            header: result.header,
            dateline: result.dateline,
            sourceNote: result.sourceNote,
            isEditorialNote: result.isEditorialNote
        )
    }

    // MARK: - Parameter Application (used by pendingSearch)

    /// Applies a `SearchParameters` snapshot to all filter fields.
    /// Called by `SearchView` when presented with pre-filled parameters via
    /// `AppState.pendingSearch`.
    ///
    /// - Parameters:
    ///   - params: The snapshot.
    ///   - savedSearch: The saved search it is, which keeps the reader's choice where it can't tell whom it is for (#2210).
    ///   - set: The set it was handed over with, or `nil` (``take(handedOver:leavingOut:)``).
    ///   - leftOut: The documents that a saved search leaves out, or `nil`.
    func applyParameters(_ params: SearchParameters, savedSearch: UUID? = nil, inside set: NamedDocumentSet? = nil,
                         leavingOut leftOut: ProjectDocumentsLeftOut? = nil) {
        // Every hand-off and saved-search recall leaves a held base (#1577 lane 4, rule 3): the base it
        // would otherwise run inside is no part of what it hands over.
        leaveBaseForHandoff()
        take(handedOver: set, leavingOut: leftOut)
        // The snapshot's filters are its own, whichever screen made them (#1758).
        facetNarrowings = [:]
        // The people listed in Filters are the last search's (#2210).
        openedSavedSearch = savedSearch
        personChoices = nil
        keywords          = params.keywords ?? ""
        phrase            = params.phrase ?? ""
        prefixWildcard    = params.prefixWildcard ?? ""
        booleanMode       = params.booleanMode
        excludedTermsText = params.excludedTerms.joined(separator: ", ")
        personRefText     = params.personRef ?? ""
        personRollupId    = params.personRollupId
        personLabel       = params.personLabel
        personAnchor      = params.personAnchor
        // #775: restore the year set. `nil` is a real value here (no year filter), so this
        // assigns unconditionally rather than guarding on non-nil — a guard would leave a
        // previous search's years in force under a restored search that has none.
        facetYearKeys = params.yearKeys
        // Each day becomes its first moment in the pickers' zone, so they show the days handed over (#2013), by the read
        // the Mac's Search window shares (#2033).
        applyDateRange(params.dateRange)
        // params.subjectTagIds is intentionally dropped (inert since Session 09) —
        // restoring it would fake an "active filter" for a constraint that does nothing.
        selectedUserTagIds    = Set(params.userTagIds.compactMap { UUID(uuidString: $0) })
        let scope = Self.reconstructScope(from: params.volumeIds ?? [], available: availableVolumes)
        selectedSubseriesIds  = scope.subseries
        selectedVolumeIds     = scope.volumes
        includeDocumentText   = params.includeDocumentText
        includeSummaries      = params.includeSummaries
        includeNotes          = params.includeNotes
        includeFrontMatter    = params.includeFrontMatter
        documentTypeFilter    = params.documentTypeFilter
        // ASSIGNED UNCONDITIONALLY, never `if let`. A recalled search that omits it must CLEAR any
        // bucket the previous search left in force — this view model's fields outlive one search,
        // so a conditional assignment would leak a stale subject filter into every hand-off.
        subjectBucket         = params.subjectBucket
        subjectBucketKey      = params.subjectBucketKey
        // Unconditional for the same reason, and this pair is why a hand-off used to die on iOS
        // and live on macOS: `MacSearchViewModel.applyParameters` assigns the whole
        // `SearchParameters`, while this one copies named fields — so a field added there and not
        // here is dropped between `consumePendingSearch` and `search()`, which re-derives from
        // these very fields. The reader got "Enter a keyword, phrase, or prefix to search" from a
        // door that had just handed over a perfectly good subject (#1023).
        subjectRef            = params.subjectRef
        subjectName           = params.subjectName
        // Project History scope is a live, manual choice — never inherited from a restored
        // snapshot or a pending-search hand-off (Analytics drill-in, "Find all mentions",
        // indexing banners). Without this reset a History scope selected earlier in the
        // session would silently keep gating unrelated hand-off searches (#377 Phase 2a).
        // `params.documentIds` is deliberately dropped: `searchParameters` re-derives
        // `documentIds` from `projectScope`, so clearing the scope fully clears the gate. A
        // hand-off that means a set of documents names it, in `set`, and a saved search does, with the
        // documents it leaves out (`SavedSearch.gates(in:indexedVolumeIds:)`, row L195).
        projectScope          = .off
        projectOnlyNew        = false
    }

    // MARK: - Scope Reconstruction

    /// Splits a flat `volumeIds` scope back into a subseries selection plus a set of
    /// individually-selected volumes, so a scope round-tripped through
    /// `SearchParameters` (the analytics drill-in, a `SavedSearch`, or a pending
    /// handoff) repopulates the two pickers faithfully.
    ///
    /// A subseries is treated as "selected as a whole" only when *every* one of its
    /// indexed volumes appears in `volumeIds`; those volumes are then removed from the
    /// individual set. Volumes belonging to a partially-covered subseries remain
    /// individual selections. When `available` is empty (manifest not yet loaded) every
    /// id is returned as an individual selection — the effective scope is identical,
    /// only the picker labelling differs.
    ///
    /// Shared by `applyParameters(_:)` here and `MacSearchViewModel.syncToFilterVM`.
    static func reconstructScope(
        from volumeIds: [String],
        available: [VolumeManifestEntry]
    ) -> (subseries: Set<String>, volumes: [String]) {
        guard !volumeIds.isEmpty, !available.isEmpty else { return ([], volumeIds) }
        let idSet = Set(volumeIds)
        let bySubseries = Dictionary(grouping: available, by: { $0.subseries })
        var subseries: Set<String> = []
        var consumed: Set<String> = []
        for (sub, entries) in bySubseries {
            let subVolumeIds = Set(entries.map(\.volumeId))
            if !subVolumeIds.isEmpty, subVolumeIds.isSubset(of: idSet) {
                subseries.insert(sub)
                consumed.formUnion(subVolumeIds)
            }
        }
        let individual = volumeIds.filter { !consumed.contains($0) }
        return (subseries, individual)
    }

    // MARK: - The Date Filter's Days (#2013, #2160)

    /// Sets the date filter to the days `range` names, as a hand-off or a recalled search carries them, or turns it off
    /// for `nil`. The filter holds each string that names a day, the same day in every zone: a day whose midnight a
    /// change of clocks skips among them (#2033), and a day the device's zone skips whole, which its pickers show at the
    /// day's first moment in GMT (#2160). A string that names no day leaves its day as it was.
    ///
    /// The read of ``applyParameters(_:)`` on iPhone and iPad, and of the Mac's Search window, which mirrors its
    /// parameters into Filters' view model through this (`MacSearchViewModel.mirrorParameters(into:)`). Until #2033 the
    /// Mac read with a strict `DateFormatter`, which reads such a day as no date, so its popover kept the date it held.
    ///
    /// - Parameter range: The filter's two days, or `nil` for no date filter.
    func applyDateRange(_ range: DateRange?) {
        guard let range else {
            dateRangeEnabled = false
            return
        }
        dateRangeEnabled = true
        setDateRangeFromCode(startDay: dayToHold(range.earliest), endDay: dayToHold(range.latest))
    }

    /// Sets the date filter's days from code, a `nil` keeping a day, and raises ``dateRangeRevision`` where either
    /// moved, so Filters' pickers are made again with the new days (L73).
    private func setDateRangeFromCode(startDay: String?, endDay: String?) {
        let newStart = startDay ?? dateRangeStartDay
        let newEnd = endDay ?? dateRangeEndDay
        guard newStart != dateRangeStartDay || newEnd != dateRangeEndDay else { return }
        dateRangeStartDay = newStart
        dateRangeEndDay = newEnd
        dateRangeRevision += 1
    }

    /// `day`, when it names a day (``filterDate(ofDay:in:)``): a day code may set the filter to. It is read in GMT, which
    /// skips no day, so a day the device's zone skips whole is held as any other, where until #2160 the filter kept the
    /// day it held. `nil` for no day and for a string that names none (`1962-02-30`), so that the filter keeps its own.
    private func dayToHold(_ day: String?) -> String? {
        guard let day, Self.filterDate(ofDay: day, in: .gmt) != nil else { return nil }
        return day
    }

    /// Makes Filters' two pickers again, with the dates that stand for the filter's days in the zone the device is in
    /// now. `SearchFilterView` calls it when the system's zone changes (`NSSystemTimeZoneDidChange`): a picker made
    /// before the change shows the first moment of its day in the old zone, which falls on the day before or after in
    /// the new one, until it is given the new zone's date (#2160). The days themselves do not change.
    func deviceTimeZoneChanged() {
        dateRangeRevision += 1
    }

    /// The date filter's two days, as the filter holds them and its pickers show them, or `nil` while it is off: the
    /// days a search runs on (``searchParameters``), and the days the Mac's Search window writes back from its popover
    /// (`MacSearchViewModel.applyAdvancedFilters()`).
    var dateRangeDays: DateRange? {
        guard dateRangeEnabled else { return nil }
        return DateRange(earliest: dateRangeStartDay, latest: dateRangeEndDay)
    }

    /// The `yyyy-MM-dd` day `date` falls on in `timeZone`: the day a date picker in that zone shows it on.
    ///
    /// The date filter holds a date its picker sets as the day this gives in ``dateRangeTimeZone`` (``dateRangeStart``,
    /// ``dateRangeEnd``), so the day held is the day the picker showed, at whatever time of day the date stands: a pick
    /// keeps the time of day of the date the picker held. A project's range, which a project keeps as two dates, is held
    /// so too (``applyProjectDefaults(_:)``). The kit's `DateRange.day(of:in:)` since #2033, which the word cloud writes
    /// its days with too.
    ///
    /// - Parameters:
    ///   - date: One of the filter's two dates.
    ///   - timeZone: The zone to read its day in.
    /// - Returns: The day, as `yyyy-MM-dd`.
    nonisolated static func filterDay(of date: Date, in timeZone: TimeZone) -> String {
        DateRange.day(of: date, in: timeZone)
    }

    /// The first moment of the day `day` names in `timeZone`, or `nil` when `day` is not a `yyyy-MM-dd` day there.
    ///
    /// The date a date picker in that zone shows `day` for, and so the date Filters' pickers hold for each day the
    /// filter holds (``dateRangeStart``, ``dateRangeEnd``): the day's noon taken back to the day's start, which is not its
    /// midnight where a change of clocks skips that. The kit's `DateRange.firstMoment(ofDay:in:)` since #2033, which has
    /// the measurements, and which the word cloud reads its days with too.
    ///
    /// - Parameters:
    ///   - day: A day, as `yyyy-MM-dd`.
    ///   - timeZone: The zone the day is in.
    /// - Returns: The day's first moment, or `nil` for a string that names no day (`1962-02-30`, `1962-10-1`).
    nonisolated static func filterDate(ofDay day: String, in timeZone: TimeZone) -> Date? {
        DateRange.firstMoment(ofDay: day, in: timeZone)
    }

    /// The date Filters' picker holds for `day` in `timeZone`: the day's first moment there (``filterDate(ofDay:in:)``).
    /// A day the zone's clocks skip whole, as Samoa's skipped 30 December 2011, has no moment there, and stands at its
    /// first moment in GMT, which skips no day; the filter still holds the day, and searches on it.
    nonisolated private static func pickerDate(ofDay day: String, in timeZone: TimeZone) -> Date {
        filterDate(ofDay: day, in: timeZone) ?? filterDate(ofDay: day, in: .gmt) ?? .distantPast
    }
}
