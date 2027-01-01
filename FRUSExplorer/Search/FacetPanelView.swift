// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import TipKit

// MARK: - FacetNarrowing + the app's subjects

extension FacetNarrowing {

    /// Applies this narrowing to `parameters`, in place, with the app's bundled data files, whose
    /// subject index names a subject bucket's durable key (`apply(to:resources:)`).
    func apply(to parameters: inout SearchParameters) {
        apply(to: &parameters, resources: .bundled)
    }
}

// MARK: - ActiveNarrowing

/// One narrowing currently in force, as something a surface can show and clear.
///
/// Derived from live filter state rather than remembered from the tap that set it, so it
/// cannot drift from what is actually filtering — and so it also covers filters set in the
/// filter sheet, not only those set from a facet.
///
/// Version history:
///   1.0 — R-1c: initial implementation
struct ActiveNarrowing: Sendable, Equatable, Identifiable {

    /// A stable key naming which dimension this is, used to clear it.
    let id: String

    /// What to show.
    let label: String
}

// MARK: - FacetVolumeChoice

/// The volumes a Volumes facet chose for the Mac's Search window, which a change of project leaves
/// in force (#1686).
///
/// ## Why the window has to remember it
///
/// The window's volume gate (`SearchParameters.volumeIds`) has two writers. The scope chosen in
/// Filters, with a project's Focus volumes, is derived from the filter view model; a Volumes facet
/// writes the gate alone and leaves the filter view model as it was. A change of project derives the
/// project's gates again, and until #1686 it derived the volume gate with them: the filter view
/// model's volumes replaced the facet's, so the search ran again over the volumes chosen in Filters,
/// or over every volume, and the facet's choice was gone.
///
/// ## What a change of project changes
///
/// A project changes two things a search runs inside: its History documents and its Focus volumes.
/// A facet's choice is neither, so a change of project leaves it, as it leaves a year or a person
/// chosen in Facets. Over a project's Focus volumes it stands as a volume selection in Filters
/// stands (#377 Phase 2b): it is the reader's own choice of volumes, made from the counts of the
/// search on screen, where Focus is derived from the project's subjects. Filters shows it as its
/// volume selection from the next time it opens, and its Focus footer then counts "your N selected
/// volumes". iPhone and iPad already behave so, since there a facet's volumes are the filter view
/// model's own selection (`SearchViewModel.applyFacetSelection(_:keys:)`).
///
/// ## How long it lasts
///
/// While the gate still holds it. Any other writer of the gate replaces it: an edit in Filters, a
/// hand-off and a recalled search. The volume filter's ✕ forgets it outright, since the ✕ clears
/// the volumes the token shows, a facet's among them.
///
/// Version history:
///   1.0 — #1686: initial implementation
struct FacetVolumeChoice: Equatable, Sendable {

    /// The volume gate the facet wrote: its volumes, or `nil` where it cleared the gate.
    let volumeIds: [String]?

    /// The volume gate when a project's scope is derived again: on a change of project, when the
    /// project's documents arrive, and when Filters opens.
    ///
    /// - Parameters:
    ///   - gate: The window's volume gate now.
    ///   - choice: The last Volumes facet choice, or `nil` when none is remembered.
    ///   - derived: The volume gate the filter view model's scope gives now.
    /// - Returns: `gate` while it is still `choice`, which nothing has replaced; otherwise `derived`.
    static func volumeGate(_ gate: [String]?, choice: FacetVolumeChoice?, derived: [String]?) -> [String]? {
        guard let choice, choice.volumeIds == gate else { return derived }
        return gate
    }
}

// MARK: - FacetStagedChoice

/// One section's staged choice, resolved over the section's rows, as the facet panel's Apply sends it (#775, IPH-3).
///
/// Version history:
///   1.0 — #1918 (L18, IPH-3): initial implementation, for one Apply over every staged section
struct FacetStagedChoice: Equatable, Sendable {

    /// The section, Years or Volumes (`FacetPanelController.stagedSections`).
    let section: FacetSection

    /// The resolved key set (`FacetSelection.resolved(from:)`). An **empty array is a real value**: the reader
    /// excluded everything they included, which a host passes through rather than reading as no filter.
    let keys: [String]?
}

// MARK: - FacetPanelController

/// Owns the facet panel's state, and decides what is affordable to compute.
///
/// ## Lazy per section, cached per match
/// Decision R-1-1: a section is computed when it is first opened, not when the search runs.
/// Results are cached against a signature of the query and filters, so re-opening a section
/// is free while a new search invalidates everything — which matters because a stale facet
/// describing the *previous* result set is a wrong answer that looks entirely plausible.
///
/// Version history:
///   1.0 — R-1b: initial implementation
///   1.1 — Session 2026-08-07: per-section sort / page / filter state (#586)
///   1.2 — FRUS Explorer Light: `load` asks the search service for a section, which builds the
///          match or reads the keys as `load` did, so the web edition computes facets by the same
///          route; it no longer takes the pipeline. `stagedSections` forwards to the kit's
///          `FacetSelectionApplier.stagedSections`
///   1.3 — #1758: `clear()`, for a search taken off the screen with none in its place
///   1.4 — #1918 (L18, IPH-3): `stagedSelections`, `stagedChoices` and `clearAllSelections()`, for the bar pinned to
///          the panel's foot and for a host's Done, which applies what is staged
@Observable
@MainActor
final class FacetPanelController {

    /// The breakdown so far. Sections not yet opened are empty in it.
    private(set) var facets: ResultSetFacets?

    /// Sections currently being computed, so each can show its own progress.
    private(set) var loadingSections: Set<FacetSection> = []

    /// Sections that have been computed for the current match.
    private(set) var loadedSections: Set<FacetSection> = []

    /// The keywords of the parameters the loaded breakdown was computed against (#833).
    ///
    /// The archival door names its scope after the search, and both hosts' query properties are
    /// LIVE text-field buffers — macOS says so in as many words, and iOS searches on
    /// `.onSubmit(of: .search)`. A reader who types a new term and opens the facet panel without
    /// committing it would otherwise get a chart of the OLD result set's volumes under the NEW
    /// term's name. Recorded here because this is the one place that knows which parameters the
    /// breakdown describes.
    private(set) var loadedQuery: String = ""

    /// Whether the last section computed failed. Kept per-panel rather than per-section: a
    /// failure here is a database error, not a per-facet condition.
    private(set) var failed = false

    /// The match size immediately before the last facet narrow, so a count line can say what
    /// it narrowed *from*.
    ///
    /// This cannot be read off `facets` after the fact: a narrow re-runs the search, which
    /// invalidates the panel, and the recomputed sections describe the **narrowed** set. The
    /// figure only exists at the moment of the click, so it is captured there.
    private(set) var narrowedFrom: Int?

    /// Per-section sort, page size, page, and filter (#586).
    ///
    /// Here rather than in the view because the panel's lifetime is the panel's, not the
    /// match's: `FacetPanelView` keeps its identity across searches, so `@State` would carry a
    /// stale page index into a result set that has no such page.
    private(set) var display: [FacetSection: FacetDisplayState] = [:]

    /// Set by ``recordNarrowing(from:)`` and promoted by the next ``invalidate(signature:)``.
    ///
    /// `invalidate` fires for two different reasons — a facet narrow and an unrelated new
    /// query — and only the first should preserve a "narrowed from". The hand-off through a
    /// pending slot is what tells them apart.
    private var pendingNarrowedFrom: Int?

    /// The staged, not-yet-applied selection in each multi-select section (#775).
    ///
    /// Here rather than in the view for the same reason the display state is: `FacetPanelView`
    /// keeps its identity across searches, so `@State` would carry a selection into a result set
    /// that no longer contains those rows.
    private(set) var selection: [FacetSection: FacetSelection] = [:]

    /// The sections that stage a selection instead of narrowing on the first tap: the kit's
    /// `FacetSelectionApplier.stagedSections`, beside the applier that writes them, which says why
    /// each is there.
    static let stagedSections = FacetSelectionApplier.stagedSections

    /// The staged selection for `section`.
    func selection(for section: FacetSection) -> FacetSelection {
        selection[section] ?? FacetSelection()
    }

    /// Cycles one row neutral → included → excluded → neutral, staging it.
    func cycleSelection(_ key: String, in section: FacetSection) {
        var current = selection(for: section)
        current.cycle(key)
        selection[section] = current
    }

    /// Drops the staged selection for one section.
    func clearSelection(in section: FacetSection) {
        selection[section] = nil
    }

    /// Seeds a section's staged selection from a filter already in force, so opening the panel
    /// shows what is filtering rather than an empty slate the Apply button would then undo.
    func seedSelection(_ keys: [String]?, in section: FacetSection) {
        guard let keys, !keys.isEmpty else {
            selection[section] = nil
            return
        }
        selection[section] = FacetSelection(included: Set(keys))
    }

    /// The sections holding a staged choice, in the panel's order, each with its selection (the review's IPH-3).
    var stagedSelections: [(section: FacetSection, selection: FacetSelection)] {
        FacetSection.allCases.compactMap { section in
            guard Self.stagedSections.contains(section) else { return nil }
            let staged = selection(for: section)
            return staged.isEmpty ? nil : (section, staged)
        }
    }

    /// Every staged choice, each resolved over its section's whole row list, as Apply sends them (#775, IPH-3).
    ///
    /// Over the section's WHOLE bucket list, not the page on screen: an exclude-only selection means "everything here
    /// except these", and resolving it against one page would drop every row the reader had not paged to. Empty while
    /// nothing is computed, since nothing can be staged then.
    var stagedChoices: [FacetStagedChoice] {
        guard let facets else { return [] }
        return stagedSelections.map { section, staged in
            let universe: [String]
            switch section {
            case .years: universe = facets.years.map(\.key)
            case .volumes: universe = facets.volumes.map(\.key)
            case .people, .documentType, .provenance, .subjects: universe = []
            }
            return FacetStagedChoice(section: section, keys: staged.resolved(from: universe))
        }
    }

    /// Drops every section's staged choice: the pinned bar's Clear.
    func clearAllSelections() {
        selection.removeAll()
    }

    /// The match this data describes. Changing it clears everything.
    private var signature: String?

    /// Discards everything when the search changes.
    ///
    /// Called with a signature derived from the query and filters. A section computed for
    /// one result set must never be shown beside another.
    func invalidate(signature newSignature: String) {
        guard newSignature != signature else { return }
        signature = newSignature
        facets = nil
        loadedSections = []
        loadedQuery = ""
        loadingSections = []
        failed = false
        // A narrow hands its pre-count forward exactly once; any other new search clears it,
        // so "narrowed from" never survives into a query it does not describe.
        narrowedFrom = pendingNarrowedFrom
        pendingNarrowedFrom = nil
        // Sort and page size are the researcher's stated preference and survive; the page
        // index and the filter text describe the *previous* result set and do not. Carrying
        // "Dulles" into a narrowed match would show an empty People section with a filter the
        // user has stopped looking at, which reads as a broken facet rather than a filtered
        // one — the same reason the panel invalidates its rows at all.
        for key in display.keys {
            display[key]?.pageIndex = 0
            display[key]?.filterText = ""
        }
        // #775: a staged selection describes the rows of the result set it was made in. Carrying
        // it into a new one would leave the panel showing checkmarks against buckets that may not
        // exist, and an Apply that filtered to years the new search never matched.
        selection.removeAll()
    }

    /// Discards everything when the search it described leaves the screen with none in its place:
    /// the reader emptied the field (#1758). Nothing narrowed, so no "narrowed from" survives.
    ///
    /// The panel closes with the search, and this is what it shows if it is opened again before
    /// another search runs, which ``invalidate(signature:)`` then replaces as usual.
    func clear() {
        pendingNarrowedFrom = nil
        invalidate(signature: "")
    }

    /// The display state for `section`, defaulted on first use.
    func displayState(for section: FacetSection) -> FacetDisplayState {
        display[section] ?? .standard(for: section)
    }

    /// Reorders `section`, returning to its first page.
    ///
    /// The page index cannot survive a re-sort: page 4 of an alphabetical list holds different
    /// people from page 4 of a count-ordered one, so keeping the number would move the reader
    /// somewhere they did not ask to go.
    func setSort(_ sort: FacetSort, for section: FacetSection) {
        var state = displayState(for: section)
        state.sort = sort
        state.pageIndex = 0
        display[section] = state
    }

    /// Resizes `section`'s page, returning to its first page.
    func setPageSize(_ size: FacetPageSize, for section: FacetSection) {
        var state = displayState(for: section)
        state.pageSize = size
        state.pageIndex = 0
        display[section] = state
    }

    /// Turns to a page. Out-of-range values are clamped by ``FacetPaging``, not here, so the
    /// clamp is applied against the rows that actually exist.
    func setPage(_ index: Int, for section: FacetSection) {
        var state = displayState(for: section)
        state.pageIndex = max(0, index)
        display[section] = state
    }

    /// Filters `section` by label substring, returning to its first page.
    func setFilter(_ text: String, for section: FacetSection) {
        var state = displayState(for: section)
        state.filterText = text
        state.pageIndex = 0
        display[section] = state
    }

    /// Records the match size a facet click is about to narrow away from.
    ///
    /// Call immediately before applying the narrowing, while the figure still exists.
    func recordNarrowing(from matchCount: Int?) {
        pendingNarrowedFrom = matchCount
    }

    /// Which open sections have no data and must be (re)computed (#850).
    ///
    /// ## The defect this exists to close
    /// Disclosure used to be the *only* thing that requested a section, and disclosure fires once.
    /// On macOS the panel is a long-lived `.inspector`, so a section stays expanded across a
    /// search — while `invalidate(signature:)` correctly throws the data away. The result was a
    /// section with its header visible and its body permanently blank, recoverable only by
    /// collapsing and re-opening it. iOS never showed it because the panel is a sheet rebuilt per
    /// presentation, so its expanded set resets.
    ///
    /// Framing it as *"what is open and has no data"* rather than *"re-request on invalidation"*
    /// makes the answer self-healing: any future path that clears `facets` is covered too, and the
    /// view needs no notion of why the data went away.
    ///
    /// **Laziness is preserved** (decision R-1-1: nothing computes until it is asked for) — the
    /// answer is derived from the sections the reader has actually opened, so one never opened is
    /// never computed.
    ///
    /// - Parameter expanded: The sections currently open on screen.
    /// - Returns: The sections to request, in `FacetSection.allCases` order so the set of requests
    ///   is stable between evaluations and cannot drive a view update loop.
    func sectionsNeedingLoad(expanded: Set<FacetSection>) -> [FacetSection] {
        var wanted = expanded
        // Provenance's archival door is built from the volume breakdown (#833), so an open
        // Provenance needs Volumes computed even when Volumes itself is closed. Deriving that
        // here rather than at the disclosure site is what stops the first-open path and the
        // re-request path from disagreeing about it — the door would otherwise return only for a
        // reader who had also opened Volumes by hand.
        if wanted.contains(.provenance) { wanted.insert(.volumes) }
        return FacetSection.allCases.filter {
            wanted.contains($0) && !loadedSections.contains($0) && !loadingSections.contains($0)
        }
    }

    /// Computes `section` if it has not been computed for the current match.
    /// - Parameter documentKeys: the result set to describe when it was **not** produced by an FTS
    ///   match — a meaning search's ranked keys. `nil` for the keyword route, which materialises
    ///   its match from the query expression as before.
    func load(
        _ section: FacetSection,
        parameters: SearchParameters,
        service: SearchService?,
        documentKeys: [(volumeId: String, documentId: String)]? = nil
    ) async {
        guard let service else { return }
        guard !loadedSections.contains(section), !loadingSections.contains(section) else { return }
        loadingSections.insert(section)
        defer { loadingSections.remove(section) }

        do {
            // A meaning search has no MATCH to build, so the service skips the expression pass for
            // its keys rather than computing one and discarding it — asking `matchExpressions` for
            // the query text is exactly how the keyword interpretation leaked into these counts in
            // the first place.
            let computed = try await service.resultSetFacets(
                parameters: parameters, request: .one(section), documentKeys: documentKeys)
            guard !Task.isCancelled else { return }
            facets = Self.merge(computed, into: facets, section: section)
            loadedSections.insert(section)
            loadedQuery = (parameters.keywords ?? parameters.phrase ?? "")
                .trimmingCharacters(in: .whitespaces)
            failed = false
        } catch {
            // A filter-only query with no filters throws `emptyQuery`; that is not a facet
            // failure and should not paint an error into the panel.
            if case FTS5Error.emptyQuery = error { return }
            FailureWords.note(error, "Counting a facet")
            failed = true
        }
    }

    /// Folds one freshly-computed section into the accumulated breakdown.
    ///
    /// Only the requested section's rows and bound are taken, so a section computed earlier
    /// is not clobbered by a later request that did not ask for it.
    static func merge(
        _ new: ResultSetFacets, into existing: ResultSetFacets?, section: FacetSection
    ) -> ResultSetFacets {
        let base = existing ?? .empty(matchCount: new.matchCount)
        var bounds = base.bounds
        if let bound = new.bounds[section] { bounds[section] = bound }
        return ResultSetFacets(
            // The match count comes from whichever computation ran most recently; every one
            // of them measures the same set.
            matchCount: new.matchCount,
            years: section == .years ? new.years : base.years,
            undatedCount: section == .years ? new.undatedCount : base.undatedCount,
            volumes: section == .volumes ? new.volumes : base.volumes,
            people: section == .people ? new.people : base.people,
            documentTypes: section == .documentType ? new.documentTypes : base.documentTypes,
            editorsFrontMatterCount: section == .documentType
                ? new.editorsFrontMatterCount : base.editorsFrontMatterCount,
            provenance: section == .provenance ? new.provenance : base.provenance,
            provenanceCoverage: section == .provenance
                ? new.provenanceCoverage : base.provenanceCoverage,
            subjects: section == .subjects ? new.subjects : base.subjects,
            subjectCoverage: section == .subjects ? new.subjectCoverage : base.subjectCoverage,
            subjectsPrepared: section == .subjects ? new.subjectsPrepared : base.subjectsPrepared,
            bounds: bounds)
    }
}

// MARK: - FacetPanelView

/// The facet panel: what the result set contains, broken down six ways.
///
/// Shared so R-1c's iOS sheet renders the identical content; only the container differs.
///
/// Version history:
///   1.0 — R-1b: initial implementation
///   1.1 — Session 2026-08-07: sort pickers, paging, and a filter field (#586)
///   1.2 — Session 2026-08-11: #833 — the archival door out of the descriptive-only provenance
///         section. Disclosing that section also requests the volume breakdown the door is made
///         of, the door's only condition is the section itself (nested in the non-empty branch it
///         vanished exactly when the section had nothing to say), and the controller records the
///         query its breakdown describes so the scope is never labelled with an uncommitted one
///   1.3 — 2026-11-15: #1905 (L15) — the Subjects section's account is the caption; *Subject data covers N of M matches.*
///   1.4 — 2026-11-15: #1918 (L18, IPH-3) — Years' and Volumes' staged choice, Clear and Apply are one bar pinned to
///          the panel's foot (`stagedSelectionBar`), where each section drew a `.mini` strip after its last row; Apply
///          sends every staged section at once (`onApplySelection`)
///   1.5 — 2026-11-15: #1918 (L18, IPH-5) — the bar's Clear and Apply take 44-pt hit areas (`minimumHitTarget()`)
///   1.6 — 2026-12-09 (row Copy-6m): its sentences are FRUSCoreKit's `FacetPanelCopy`, word for word;
///         `preambleHeadline` and `stagedSummary` forward to it. The section names and the controls stay here
///   1.7 — 2026-12-17 (L130, #2224): Volumes' rows are named by each volume's topic and tag (`volumeLabel(_:entry:)`),
///         from a catalogue entry the host passes (`volumeEntry`), where they were ids; and Years' and Volumes' rows
///         stand 24 points tall on the Mac (`stagedRowMinHeight`), where they stood 44
///   1.8 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`, and a
///         verb or pronoun a count governs agrees with it (the owner's answer 668), and "all" gives way at one
///   1.9 — 2026-12-21 (row L169, the owner's answer 728): Checklist Mode's note takes no count, so the panel no longer
///         takes `displayedCount`
///   1.10 — 2026-12-22 (row L170, the owner's answers 822 and 832): a line under Document type counts the front matter that the
///         volumes' editors wrote, which is in neither row
///   1.11 — 2026-12-23 (row L178): ``awaitingTheList(_:)``, which both hosts put the panel out of sight by over a first page
///   1.12 — 2027-01-01 (row L217): Clear and Apply have their 44 points by a twin behind each (`hitTwin(disabled:action:)`). 1.5's
///         shape gave them none
struct FacetPanelView: View {

    /// The panel's state.
    let controller: FacetPanelController

    /// The match size, from the search itself — the denominator the panel describes.
    ///
    /// Passed in rather than read from `facets` so the preamble can be honest before any
    /// section has loaded, and `nil` when the search could not count it (see the Q-M2 work).
    let matchCount: Int?

    /// Whether the match behind these facets is a subset of the answer to the question — because
    /// the fetch capped, or because the search is inside a corpus that was itself a capped capture.
    ///
    /// Beside ``matchCount`` deliberately: it is the qualifier on that denominator.
    let isPartialEvidence: Bool

    /// Whether checklist mode is hiding reviewed rows.
    let isChecklistHiding: Bool

    /// Whether the search that produced these results ran by MEANING rather than by keyword.
    ///
    /// **Facets are computed from an FTS5 MATCH, and a meaning search does not have one** (#1193).
    /// `load(_:parameters:service:documentKeys:)` asks `SearchService.matchExpressions(for:)` for a
    /// keyword expression and aggregates the whole index against it — so in meaning mode every
    /// count here described a *different set of documents* from the results on screen: the
    /// keyword interpretation of the query text, not the ranked neighbours the reader is looking
    /// at. Reported with the results list showing 100 and the panel counting 471.
    ///
    /// The panel therefore says so and computes nothing, which is the treatment `SearchSheet`
    /// already gives the MATCH inspector — "the Meaning strip replaces the MATCH inspector — no
    /// FTS expression exists". This is the same fact reaching a second surface.
    ///
    /// Declared here rather than gated at the two call sites because those hosts are
    /// hand-maintained twins, and a rule spelled in both is a rule that drifts.
    let isMeaningSearch: Bool

    /// A volume's catalogue entry, which names its row in Volumes (#2224), or `nil` for a volume the catalogue doesn't
    /// hold, whose row keeps its id. Injected, as the doors below are, because the panel doesn't reach into `AppState`.
    let volumeEntry: (String) -> VolumeManifestEntry?

    /// Called when a facet row is clicked, for the sections that can narrow.
    let onNarrow: (FacetNarrowing) -> Void


    /// Called when the staged choices are applied (#775): the pinned bar's Apply (IPH-3).
    ///
    /// The payload is every section's RESOLVED key set — include minus exclude, over the section's
    /// own buckets (`FacetPanelController.stagedChoices`) — so the host never has to reproduce the
    /// resolution and the two cannot disagree, and runs one search for all of them. An **empty
    /// array is a real value** meaning "the user excluded everything they included"; hosts must
    /// pass it through rather than treating it as no filter.
    let onApplySelection: ([FacetStagedChoice]) -> Void

    /// Opens the archival profile of this result set's volumes (#833).
    ///
    /// Optional so a host that cannot present Archival Analytics simply does not offer it — the
    /// button is withheld rather than shown inert. The payload is the volume ids the facets
    /// already computed; the HOST names the scope, because it holds the query and the panel
    /// deliberately does not reach into the search parameters for display copy.
    var onOpenArchivalProfile: (([String], String) -> Void)?

    /// Opens the Subject Explorer (#1023).
    ///
    /// Optional for the same reason as the door above — a host that cannot present it withholds
    /// the button rather than showing it inert — and injected for the same reason: the panel does
    /// not reach into `AppState` or `openWindow`, because it is hosted by two different views on
    /// two platforms and each knows its own presentation.
    var onBrowseTopics: (() -> Void)?

    /// Called when a section is first disclosed, so the controller can compute it.
    let onDiscloseSection: (FacetSection) -> Void

    /// The route that produced the list, where it is a layer's (#1577 lane 4): words found in a held
    /// Meaning list, or a held list ranked by a question. Each is counted over the list itself, as a
    /// Meaning list is, and its preamble says what the list is. `nil` for a search through one engine,
    /// which ``isMeaningSearch`` describes. Both hosts pass it since #1577 lane 5, which gave the Mac's window layers.
    var layerRoute: ExecutedSearchRoute? = nil

    @State private var expanded: Set<FacetSection> = []

    /// Whether the on-screen keyboard is up, which hides the pinned bar (#1070's trap, IPH-3). Never set on the Mac.
    @State private var keyboardIsVisible = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                preamble
                if isChecklistHiding { checklistNote }
                if controller.failed { failureNote }

                section(.years, title: String(localized: "facets.years", defaultValue: "Years"))
                section(.volumes, title: String(localized: "facets.volumes", defaultValue: "Volumes"))
                section(.people, title: String(localized: "facets.people", defaultValue: "People"))
                section(.documentType,
                        title: String(localized: "facets.documentType", defaultValue: "Document type"))
                section(.provenance,
                        title: String(localized: "facets.provenance", defaultValue: "Archival provenance"))
                section(.subjects,
                        title: String(localized: "facets.subjects", defaultValue: "Subjects"))
            }
            .padding(.vertical, 12)
        }
        // The review's IPH-3: what Years and Volumes stage, and its Apply, at the panel's foot while
        // anything is staged, in every container. Drawn after a section's last row and its page
        // footer, Apply was below the fold on a phone for any list longer than the sheet, and a
        // tapped row ticked while nothing on screen said what would make it narrow.
        .safeAreaInset(edge: .bottom, spacing: 0) { stagedSelectionBar }
        #if os(iOS)
        // A bottom inset rides up with the keyboard onto the accessory row where the panel's own
        // `keyboardDismissBar` Done is drawn (#1070), so the bar waits out a typing session in a
        // section's filter field, as the tab shell's banner does.
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            keyboardIsVisible = true
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            keyboardIsVisible = false
        }
        #endif
        // **The panel's single requester** (#850). Fires on first disclosure *and* whenever a new
        // search empties the data under a section that is still open — which are the same
        // condition, "open with nothing in it", rather than two paths to keep in step.
        //
        // Keyed on the derived list, so it re-runs exactly when that list changes and settles to
        // `[]` once every open section is loading or loaded. Requesting is idempotent besides:
        // `load` returns early for a section already loaded or in flight.
        //
        // This is the file's first `.task`. It could not have been added earlier without the
        // controller-side rule above — a view-local "re-request on change" would have had to know
        // *why* the data vanished, and would have missed every cause but invalidation.
        .task(id: pendingSections) {
            for section in pendingSections { onDiscloseSection(section) }
        }
        // One application covers all three hosts — the iPhone sheet, the iPad inspector and the
        // compact-iPad sheet-as-inspector — because this view IS the inspector's content. Do NOT
        // also apply it at the SearchView call site: that is the same responder chain and would
        // put two Done buttons in one accessory bar.
        .keyboardDismissBar()
    }

    /// Open sections with no data — see `FacetPanelController.sectionsNeedingLoad(expanded:)`.
    private var pendingSections: [FacetSection] {
        controller.sectionsNeedingLoad(expanded: expanded)
    }

    // MARK: - Preamble

    private var preamble: some View {
        VStack(alignment: .leading, spacing: 3) {
            // **A meaning search describes a different denominator, so it gets a different
            // sentence.** The keyword wording is built on every result the search found — a set that
            // can be larger than the list, which the facets read past. A similarity ranking finds
            // nothing past its list: the results ARE the set, and these counts describe exactly them.
            // Saying "all N matches" there would be the same overclaim in a new place.
            Text(Self.preambleHeadline(matchCount: matchCount, isMeaningSearch: isMeaningSearch,
                                       layerRoute: layerRoute))
                .font(.callout.weight(.medium))
            // The distinction the design asks for, and the one the Q-M2 work showed matters:
            // the result *list* is capped while these counts are not. In meaning mode the opposite
            // is true and the sentence says so — the counts cover the results themselves, and a
            // bucket's count is what narrowing to it returns, because the backend takes the global
            // top-N and filters afterwards.
            Text(FacetPanelCopy.preambleDetail(isMeaningSearch: isMeaningSearch, layerRoute: layerRoute))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal)
        // #597 Phase 1, and the one SHARED anchor in the set — this file carries no `#if os` gate
        // and is hosted by both SearchView and SearchSheet, so one modifier reaches every platform.
        // On the preamble, not the rows: attaching to the row Button would mint one popover per
        // facet row, dozens per section.
        .popoverTip(FacetNarrowTip())
    }

    /// The preamble's first line: what the panel describes, counted.
    ///
    /// A layer says what its list is (#1577 lane 4), and a list of one has its singular (#1683: "Describing all 1
    /// matches", "Describing the 1 closest matches").
    ///
    /// - Parameters:
    ///   - matchCount: The count the panel heads, or `nil` when it is not known.
    ///   - isMeaningSearch: Whether the rows are a Meaning search's.
    ///   - layerRoute: The layer's route, or `nil` for a search through one engine.
    /// - Returns: The line.
    nonisolated static func preambleHeadline(matchCount: Int?, isMeaningSearch: Bool,
                                             layerRoute: ExecutedSearchRoute?) -> String {
        FacetPanelCopy.preambleHeadline(matchCount: matchCount, isMeaningSearch: isMeaningSearch,
                                        layerRoute: layerRoute)
    }

    private var checklistNote: some View {
        Label(
            FacetPanelCopy.checklistNote,
            systemImage: "checklist")
            .font(.caption2)
            .foregroundStyle(FRUSTheme.warningText)
            .padding(.horizontal)
    }

    /// The line alone. SQLite's own words were behind it as a tooltip, which VoiceOver reads, until row L198 (issue 2403).
    private var failureNote: some View {
        Label(
            String(localized: "facets.failure",
                   defaultValue: "This breakdown could not be computed."),
            systemImage: "exclamationmark.triangle")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .padding(.horizontal)
    }

    // MARK: - Sections

    @ViewBuilder
    private func section(_ kind: FacetSection, title: String) -> some View {
        AnalyticsCollapsibleSection(
            title: title,
            isExpanded: Binding(
                get: { expanded.contains(kind) },
                set: { isOpen in
                    // Opening a section only records that it is open. **Requesting it is not done
                    // here** (#850): disclosure fires once, and on macOS a section outlives the
                    // search that filled it, so a one-shot request left an expanded section blank
                    // forever after any new search. The single requester is the `.task` on the
                    // panel body, which asks for whatever is open and has no data — first
                    // disclosure and post-invalidation recovery being the same case.
                    //
                    // Lazy per decision R-1-1: `sectionsNeedingLoad` derives from this set, so a
                    // section the reader never opened is still never computed. The Provenance →
                    // Volumes companion (#833) moved there with it.
                    if isOpen {
                        expanded.insert(kind)
                    } else {
                        expanded.remove(kind)
                    }
                }),
            controls: { sectionControls(kind) }
        ) {
            sectionBody(kind)
        }
    }

    // MARK: - Section controls (#586)

    /// The sort picker, page-size picker, and filter field for one section.
    ///
    /// Rendered only once the section's rows exist and only where each control earns its
    /// space: a sort picker on the three sections whose ordering is a real choice, a page-size
    /// picker only when there is more than one page's worth to show, and a filter field only
    /// where the list is long enough that reading it is not an option.
    @ViewBuilder
    private func sectionControls(_ kind: FacetSection) -> some View {
        if let facets = controller.facets, case let buckets = rows(for: kind, in: facets),
           !buckets.isEmpty {
            let state = controller.displayState(for: kind)
            let sorts = FacetSort.choices(for: kind)
            let needsPaging = buckets.count > (FacetPageSize.top5.rowCount ?? 5)

            if !sorts.isEmpty || needsPaging {
                HStack(spacing: 8) {
                    if !sorts.isEmpty {
                        Menu {
                            Picker(String(localized: "facets.sort.label", defaultValue: "Sort"),
                                   selection: Binding(
                                    get: { state.sort },
                                    set: { controller.setSort($0, for: kind) })) {
                                ForEach(sorts, id: \.self) { sort in
                                    Text(sort.title(for: kind)).tag(sort)
                                }
                            }
                            .pickerStyle(.inline)
                            .labelsHidden()
                        } label: {
                            controlLabel("arrow.up.arrow.down", state.sort.title(for: kind))
                        }
                        .menuStyle(.borderlessButton)
                        .fixedSize()
                        .accessibilityLabel(String(localized: "facets.sort.a11y",
                                                   defaultValue: "Sort order"))
                    }

                    if needsPaging {
                        Menu {
                            Picker(String(localized: "facets.page.label", defaultValue: "Show"),
                                   selection: Binding(
                                    get: { state.pageSize },
                                    set: { controller.setPageSize($0, for: kind) })) {
                                ForEach(FacetPageSize.allCases, id: \.self) { size in
                                    Text(size.title).tag(size)
                                }
                            }
                            .pickerStyle(.inline)
                            .labelsHidden()
                        } label: {
                            controlLabel("list.bullet", state.pageSize.title)
                        }
                        .menuStyle(.borderlessButton)
                        .fixedSize()
                        .accessibilityLabel(String(localized: "facets.page.a11y",
                                                   defaultValue: "Rows per page"))
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal)
            }

            // Only where a page turner alone would not be navigation. Measured: a whole-corpus
            // match spans 16,385 person rollups, which is 656 pages of 25 — reachable in
            // principle and findable by nobody.
            //
            // Never on a bounded section, even a long one: years runs to 203 rows, but
            // "filter the years by substring" is not a thing a reader wants, and offering it
            // would make the control mean something different in different sections.
            if !kind.hasBoundedDomain, buckets.count > Self.filterFieldThreshold {
                facetFilterField(kind, rowCount: buckets.count, text: state.filterText)
            }
        }
    }

    /// The row count above which an unbounded section gets a filter field.
    ///
    /// Above four pages of 25 the list has stopped being something a reader scans.
    static let filterFieldThreshold = 100

    private func facetFilterField(_ kind: FacetSection, rowCount: Int, text: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: "line.3.horizontal.decrease")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField(
                CountCopy.phrase(rowCount,
                                 one: String(localized: "facets.filter.prompt.one",
                                             defaultValue: "Filter %@ row"),
                                 many: String(localized: "facets.filter.prompt.many",
                                              defaultValue: "Filter %@ rows")),
                text: Binding(get: { text },
                              set: { controller.setFilter($0, for: kind) }))
                .textFieldStyle(.plain)
                .font(.caption)
                #if os(iOS)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                #endif
            if !text.isEmpty {
                Button {
                    controller.setFilter("", for: kind)
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "facets.filter.clear",
                                           defaultValue: "Clear filter"))
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 6))
        .padding(.horizontal)
    }

    private func controlLabel(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: 3) {
            Image(systemName: symbol)
            Text(text)
            Image(systemName: "chevron.down")
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
    }

    @ViewBuilder
    private func sectionBody(_ kind: FacetSection) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            if controller.loadingSections.contains(kind) {
                HStack(spacing: 6) {
                    ProgressView().controlSize(.small)
                    Text(String(localized: "facets.counting", defaultValue: "Counting…"))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            } else if let facets = controller.facets {
                let buckets = rows(for: kind, in: facets)
                // The matches in neither of Document type's rows (the owner's answer 822).
                let inNoRow = kind == .documentType ? FacetPanelCopy.editorsFrontMatter(facets) : nil
                if buckets.isEmpty {
                    Text(inNoRow ?? String(localized: "facets.none",
                                           defaultValue: "Nothing to break down here."))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                } else {
                    let page = FacetPaging.page(buckets,
                                                with: controller.displayState(for: kind))
                    if page.rows.isEmpty {
                        // Only reachable through the filter field — the empty aggregate is
                        // handled above — so it names the filter as the cause rather than
                        // letting the section look like it holds nothing.
                        Text(FacetPanelCopy.filterMatchesNothing(totalCount: page.totalCount))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    ForEach(page.rows) { bucket in
                        row(bucket, in: kind, matchCount: facets.matchCount)
                    }
                    pageFooter(page, in: kind)
                    // The staged choice's Apply is no longer drawn here, after the rows and the
                    // page footer, but pinned to the panel's foot (`stagedSelectionBar`, IPH-3).
                    if kind == .years, facets.undatedCount > 0 {
                        // Reported, not dropped: otherwise the bars sum to less than the
                        // match with nothing explaining the gap.
                        Text(FacetPanelCopy.undated(facets.undatedCount))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    if let inNoRow {
                        // Reported for the same reason: the two rows add up to less than the match.
                        Text(inNoRow)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    if let bound = facets.bounds[kind], bound.isTruncated {
                        // The house rule: no silent truncation. Since #586 this fires only if
                        // the 20,000-row fetch ceiling bit, which no real section reaches —
                        // the largest measured is 16,385 person rollups. The everyday "you are
                        // seeing part of this" is `pageFooter`'s to say.
                        Text(FacetPanelCopy.stoppedAt(bound))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    if kind == .provenance {
                        provenanceCaveat(facets.provenanceCoverage)
                    }
                    if kind == .subjects {
                        subjectsCaveat(facets)
                    }
                    // Suppressed outright when the evidence is partial. "The top three hold
                    // 60%" over a BM25-selected subset is partly a statement about the ranking
                    // that selected it, and unlike a count there is no caveat that repairs a
                    // concentration figure — the honest move is not to make the claim.
                    if kind == .volumes, !isPartialEvidence, let share = facets.topVolumeShare(3) {
                        // Computed, never templated: the design's "Top 3 hold 60%" is 1.7%
                        // for a common term across 552 volumes, so it is only worth saying
                        // when it is actually a concentration.
                        if share >= 0.25 {
                            Text(FacetPanelCopy.concentration(share))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                // OUTSIDE the empty/non-empty branch on purpose (#833 review). The door is made
                // of the result set's VOLUMES, not of this section's rows, so a provenance
                // breakdown with nothing in it — no matched document carrying a resolvable source
                // note — is precisely when a reader most needs the volumes' archival profile. Left
                // in the `else` branch the section said "Nothing to break down here." and offered
                // no way on.
                if kind == .provenance {
                    archivalProfileButton(facets)
                }
                // Same placement rule, same reason (#833 review): OUTSIDE the empty/non-empty
                // branch, because a Subjects breakdown with nothing in it is exactly when a reader
                // most wants the index.
                if kind == .subjects {
                    topicIndexButton
                }
            }
        }
        .padding(.horizontal)
    }

    /// What the section is showing, and the controls to see the rest (#586).
    ///
    /// The count line is unconditional whenever the rows are a subset — of the section or of
    /// the filter — because the house rule that made the old "Showing the top 50 of 552"
    /// caption exist applies just as much to a page as to a cut. It is suppressed only when
    /// the reader is already looking at everything.
    @ViewBuilder
    private func pageFooter(_ page: FacetPage, in kind: FacetSection) -> some View {
        let isShowingEverything = !page.hasMultiplePages && !page.isFiltered
        if !isShowingEverything, !page.rows.isEmpty {
            HStack(spacing: 8) {
                Text(FacetPanelCopy.pageRange(page))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
                if page.hasMultiplePages {
                    Button {
                        controller.setPage(page.pageIndex - 1, for: kind)
                    } label: { Image(systemName: "chevron.left") }
                        .buttonStyle(.plain)
                        .disabled(page.pageIndex == 0)
                        .accessibilityLabel(String(localized: "facets.page.previous",
                                                   defaultValue: "Previous page"))
                    Text(String(localized: "facets.page.indicator",
                                defaultValue: "\(page.pageIndex + 1) / \(page.pageCount)"))
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                    Button {
                        controller.setPage(page.pageIndex + 1, for: kind)
                    } label: { Image(systemName: "chevron.right") }
                        .buttonStyle(.plain)
                        .disabled(page.pageIndex >= page.pageCount - 1)
                        .accessibilityLabel(String(localized: "facets.page.next",
                                                   defaultValue: "Next page"))
                }
            }
            .font(.caption2)
            .padding(.top, 2)
        }
    }

    private func rows(for kind: FacetSection, in facets: ResultSetFacets) -> [FacetBucket] {
        switch kind {
        case .years: return facets.years
        case .volumes: return facets.volumes.map {
            FacetBucket(key: $0.key, label: Self.volumeLabel($0.key, entry: volumeEntry($0.key)), count: $0.count)
        }
        case .people: return facets.people
        case .documentType: return facets.documentTypes.map {
            FacetBucket(key: $0.key,
                        label: $0.key == "1"
                            ? String(localized: "facets.type.editorialNotes",
                                     defaultValue: "Editorial notes")
                            : String(localized: "facets.type.documents",
                                     defaultValue: "Documents"),
                        count: $0.count)
        }
        case .provenance: return facets.provenance
        case .subjects: return facets.subjects
        }
    }

    @ViewBuilder
    private func row(_ bucket: FacetBucket, in kind: FacetSection, matchCount: Int) -> some View {
        if FacetPanelController.stagedSections.contains(kind) {
            stagedRow(bucket, in: kind)
        } else {
            immediateRow(bucket, in: kind)
        }
    }

    /// A row in a section that stages its selection (#775): three states, no search per tap.
    @ViewBuilder
    private func stagedRow(_ bucket: FacetBucket, in kind: FacetSection) -> some View {
        let state = controller.selection(for: kind).state(of: bucket.key)
        Button {
            FacetNarrowTip().invalidate(reason: .actionPerformed)
            controller.cycleSelection(bucket.key, in: kind)
        } label: {
            HStack(spacing: 6) {
                // A glyph rather than a colour alone: excluded and included must be
                // distinguishable without colour vision, and the app has no "excluded" trait to
                // lean on.
                Image(systemName: state == .included ? "checkmark.circle.fill"
                                : state == .excluded ? "minus.circle.fill" : "circle")
                    .font(.caption2)
                    .foregroundStyle(state == .included ? Color.accentColor
                                   : state == .excluded ? Color.secondary : Color.secondary.opacity(0.4))
                stagedRowName(bucket, in: kind, struck: state == .excluded)
                    .font(.caption)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Text(bucket.count.formatted())
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            // Greedy frame BEFORE the content shape, so the whole row is the target rather than
            // the text's intrinsic width.
            .frame(maxWidth: .infinity, minHeight: Self.stagedRowMinHeight, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(bucket.label)
        // There is no "excluded" accessibility trait, so `.isSelected` alone could not tell the
        // two active states apart. The value says which.
        .accessibilityValue(state == .included
            ? String(localized: "facets.row.state.included", defaultValue: "Included")
            : state == .excluded
            ? String(localized: "facets.row.state.excluded", defaultValue: "Excluded")
            : String(localized: "facets.row.state.neutral", defaultValue: "Not selected"))
        .accessibilityHint(String(localized: "facets.row.hint.cycle",
                                  defaultValue: "Cycles between included, excluded, and not selected. Choose rows, then Apply."))
        .accessibilityAddTraits(state == .included ? .isSelected : [])
    }

    /// A staged row's least height: 44 points on iPhone and iPad, a finger's target, and 24 on the Mac, a pointer's
    /// (#2224). At 44, a page of 25 Years or Volumes rows stood about 1,200 points tall in the Mac's inspector, where
    /// People's and Subjects' rows stand 17 points apart. 24 is WCAG 2.2's least target size (2.5.8), which the
    /// reader's links-only boxes keep to as well.
    static var stagedRowMinHeight: CGFloat {
        #if os(macOS)
        24
        #else
        44
        #endif
    }

    /// A staged row's name. A volume's (#2224) is two texts, as Chronology's magnifier draws one: its topic, which gives way
    /// at the tail when the row is too narrow, and its tag, which never does, since the tag is what tells one volume from
    /// another. Drawn as the joined name on one line, a long topic would cut the tag first. Every other row draws its label.
    @ViewBuilder
    private func stagedRowName(_ bucket: FacetBucket, in kind: FacetSection, struck: Bool) -> some View {
        if kind == .volumes, let parts = Self.volumeLabelParts(bucket.key, entry: volumeEntry(bucket.key)),
           !parts.topic.isEmpty {
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Text(verbatim: parts.topic)
                    .truncationMode(.tail)
                    .strikethrough(struck, color: .secondary)
                Text(verbatim: " · \(parts.tag)")
                    .fixedSize(horizontal: true, vertical: false)
                    .strikethrough(struck, color: .secondary)
            }
        } else {
            Text(bucket.label)
                .strikethrough(struck, color: .secondary)
        }
    }

    /// A volume's two halves for its row in Volumes (#2224): its topic, uncut, and its tag, as
    /// `VolumeLabels.distilledVolumeLabelParts` reads them from its catalogue entry, or `nil` where the catalogue holds
    /// none.
    static func volumeLabelParts(_ volumeId: String, entry: VolumeManifestEntry?) -> VolumeLabelParts? {
        guard let entry else { return nil }
        return VolumeLabels.distilledVolumeLabelParts(volumeId: volumeId, subseries: entry.subseries,
                                                      title: entry.displayTitle)
    }

    /// A volume's name in Volumes (#2224), which the filter field matches, A–Z sorts and VoiceOver reads: its topic, uncut,
    /// then its tag (“Germany and Austria · 1948 v2”), its tag alone where the title is boilerplate, and its id
    /// where the catalogue holds no entry. Until #2224 the row was the id (`frus1948v02`).
    static func volumeLabel(_ volumeId: String, entry: VolumeManifestEntry?) -> String {
        guard let parts = volumeLabelParts(volumeId, entry: entry) else { return volumeId }
        return parts.topic.isEmpty ? parts.tag : "\(parts.topic) · \(parts.tag)"
    }

    /// A row's name on one line: its short form where it has one and the whole name doesn't fit, as on the narrowest iPhone at the
    /// five largest text sizes. VoiceOver says the whole name.
    @ViewBuilder
    private func rowLabel(_ bucket: FacetBucket, in kind: FacetSection) -> some View {
        if let short = Self.shortLabel(for: bucket, in: kind) {
            ViewThatFits(in: .horizontal) {
                Text(bucket.label).lineLimit(1)
                Text(short).lineLimit(1)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(bucket.label))
        } else {
            Text(bucket.label).lineLimit(1)
        }
    }

    /// The short form of a row's name, or `nil` where it has none (`SourceProvenanceCategory.shortName`, row L175).
    nonisolated static func shortLabel(for bucket: FacetBucket, in kind: FacetSection) -> String? {
        guard kind == .provenance, let category = SourceProvenanceCategory(rawValue: bucket.key),
              category.shortName != category.displayName else { return nil }
        return category.shortName
    }

    /// A row in a section that narrows on the tap, as all five did before #775.
    @ViewBuilder
    private func immediateRow(_ bucket: FacetBucket, in kind: FacetSection) -> some View {
        let narrowing = FacetNarrowing.forBucket(bucket, in: kind)
        let content = HStack(spacing: 6) {
            rowLabel(bucket, in: kind)
                .font(.caption)
            Spacer(minLength: 4)
            Text(bucket.count.formatted())
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())

        if let narrowing {
            Button {
                // The user learned that rows are filters — retire the tip.
                FacetNarrowTip().invalidate(reason: .actionPerformed)
                onNarrow(narrowing)
            } label: { content }
                .buttonStyle(.plain)
                .help(String(localized: "facets.row.help",
                             defaultValue: "Narrow the search to \(bucket.label)"))
        } else {
            // Descriptive only — see `FacetNarrowing`. No button, so there is nothing to
            // click that would do nothing.
            content
        }
    }

    /// The bar pinned to the panel's foot while Years or Volumes holds a staged choice (#775, IPH-3): what is
    /// staged, **Clear** and **Apply**.
    ///
    /// Until the review's IPH-3 each section drew a strip of its own after its last row and its page footer,
    /// with Apply at `.mini` size: below the fold on a phone for any list longer than the sheet, Years
    /// opening on every year. One bar for the whole panel, so a choice staged in both sections runs as one
    /// search, which is what the hosts' Done does as well.
    ///
    /// It reports the counts rather than the values: a section can stage more rows than fit, and a bar that
    /// listed them would either truncate silently or push the list off screen. Rows carry their own state;
    /// this says how many and offers the commit.
    @ViewBuilder
    private var stagedSelectionBar: some View {
        let staged = controller.stagedSelections
        if !staged.isEmpty, !keyboardIsVisible {
            VStack(spacing: 0) {
                Divider()
                HStack(spacing: 12) {
                    Text(staged.map { Self.stagedSummary(section: $0.section, selection: $0.selection) }
                            .joined(separator: "; "))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        // No vertical `fixedSize`: outside the scroll view, in the Mac's inspector column, a
                        // text that will not compress blanks the column (the memory of L15's volume page).
                        .lineLimit(3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Spacer(minLength: 4)
                    // IPH-5: 44 points to touch on iPhone and iPad, by a twin behind each.
                    Button {
                        controller.clearAllSelections()
                    } label: {
                        Text(String(localized: "facets.selection.clear", defaultValue: "Clear"))
                    }
                    .buttonStyle(.bordered)
                    .accessibilityHint(String(localized: "facets.selection.clear.hint",
                                              defaultValue: "Takes away the rows you chose, and narrows nothing"))
                    .hitTwin { controller.clearAllSelections() }
                    Button {
                        onApplySelection(controller.stagedChoices)
                    } label: {
                        Text(String(localized: "facets.selection.apply", defaultValue: "Apply"))
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityHint(String(localized: "facets.selection.apply.hint",
                                              defaultValue: "Narrows the search to the rows you chose"))
                    .hitTwin { onApplySelection(controller.stagedChoices) }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
            }
            .background(.bar)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("facets.selection.bar")
        }
    }

    /// "Years: 2 included", "Volumes: 1 included · 1 excluded": one section's staged choice, named by its section.
    ///
    /// - Parameters:
    ///   - section: The section, Years or Volumes.
    ///   - selection: Its staged selection.
    /// - Returns: The line.
    static func stagedSummary(section: FacetSection, selection: FacetSelection) -> String {
        FacetPanelCopy.stagedSummary(section: section, selection: selection)
    }

    /// What the subjects section is, and is not (#308).
    ///
    /// Two sentences, and both are load-bearing. The **coverage** line exists because subjects
    /// reach 238,302 of the corpus's 316,839 documents: without it the largest bucket reads as a
    /// share of the match when it is a share of the tagged part of the match. The **provenance**
    /// line exists because these tags are not the volume's own markup — they are the Office of the
    /// Historian's detected topics, from case-insensitive matching of subject names and variants,
    /// which is recall-oriented. A document with no bucket may still be about the subject.
    @ViewBuilder
    private func subjectsCaveat(_ facets: ResultSetFacets) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            // NOT "0 of 1,234" while the subjects are being prepared — that would state as a fact about the
            // corpus what is really the backfill not having finished.
            Text(FacetPanelCopy.subjectsCoverage(facets))
            // The one caption every subject surface carries, in place of this panel's own account
            // ("Detected topics from the Office of the Historian, matched by name", #1905).
            Text(SubjectDataCaption.text)
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
    }

    private func provenanceCaveat(_ coverage: ProvenanceCoverage) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            // Two denominators, because "parsed at all" and "named a record group" are
            // different numbers and the design's single caveat conflates them.
            Text(FacetPanelCopy.provenanceCoverage(coverage))
            Text(FacetPanelCopy.provenanceDescriptiveOnly)
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
    }

    /// The door out of a descriptive-only section (#833).
    ///
    /// This section has always been able to say what the matches' provenance looks like and
    /// never able to do anything with it — the panel's own caveat says so. It cannot become a
    /// filter (the search has no provenance index to narrow on), but the result set's VOLUMES
    /// are a scope the archival surface understands, so the dead end becomes a door.
    ///
    /// The door into the Subject Explorer (#1023).
    ///
    /// ## Why it opens the whole index rather than this row's topic area
    /// A Subjects facet row is a `(category, subcategory)` BUCKET, and it cannot name a subject:
    /// the aggregate joins `document_subjects`, which stores the bucket a document's subjects fold
    /// to and never the subjects themselves. So a per-row door could hand off a GROUP at best —
    /// and this is one button for the whole section, not one per row, because the panel's own note
    /// warns off per-row controls and `pageFooter` paginates the rows anyway.
    ///
    /// Rather than pick a row's group arbitrarily, it opens at `.all`. The alternative a flat
    /// `(ref, name)` payload would have forced — inventing a subject from the bucket, most
    /// plausibly its first — is a fabricated claim about what the reader tapped, on a panel whose
    /// whole job is saying what a number means.
    @ViewBuilder
    private var topicIndexButton: some View {
        if let onBrowseTopics {
            Button {
                onBrowseTopics()
            } label: {
                Label(String(localized: "facets.subjects.browseIndex",
                             defaultValue: "Browse all subjects"),
                      systemImage: "tag")
                    .font(.caption)
            }
            .buttonStyle(.plain)
            .padding(.top, 2)
        }
    }

    /// The distinction the copy has to keep: this is the archival profile of the volumes these
    /// matches sit in, not of the matches. A volume enters whole or not at all.
    @ViewBuilder
    private func archivalProfileButton(_ facets: ResultSetFacets) -> some View {
        if onOpenArchivalProfile != nil, facets.volumes.isEmpty,
           controller.loadingSections.contains(.volumes) {
            // The door is made of the volume breakdown, which disclosing this section requests in
            // the background. Saying so beats a control that materialises seconds later with no
            // warning — on a broad match that second aggregation is the same size as the one the
            // reader is already waiting for.
            HStack(spacing: 6) {
                ProgressView().controlSize(.small)
                Text(String(localized: "facets.provenance.openProfile.preparing",
                            defaultValue: "Working out which volumes these matches sit in…"))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        if let onOpenArchivalProfile, !facets.volumes.isEmpty {
            let ids = facets.volumes.map(\.key)
            Button {
                // `controller.loadedQuery`, never the host's live field: both hosts' query
                // properties are text-field buffers, so a reader who has typed a new term without
                // committing it would otherwise get the OLD result set's volumes under the NEW
                // term's name (#833 review).
                onOpenArchivalProfile(ids, controller.loadedQuery)
            } label: {
                Label(String(localized: "facets.provenance.openProfile",
                             defaultValue: "Open archival profile of these results"),
                      systemImage: "archivebox")
            }
            .font(.caption)
            .buttonStyle(.borderless)
            Text(CountCopy.phrase(facets.volumes.count,
                                  one: String(localized: "facets.provenance.openProfile.detail.one",
                                              defaultValue: "Ranks the collections behind the %@ volume these matches sit in — whole volumes, not the matches themselves."),
                                  many: String(localized: "facets.provenance.openProfile.detail.many",
                                               defaultValue: "Ranks the collections behind all %@ volumes these matches sit in — whole volumes, not the matches themselves.")))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

}

// MARK: - The panel over a first page (row L178)

extension FacetPanelView {

    /// The panel, out of sight while a search's first page stands for its list: what it says is of the last search's match, and
    /// the new one's can't be described until its list is whole. Hidden and not taken away, so that the sections the reader
    /// opened are open when it comes back.
    ///
    /// - Parameter isWaiting: Whether a first page is on screen.
    /// - Returns: The panel, or a progress indicator over it.
    func awaitingTheList(_ isWaiting: Bool) -> some View {
        opacity(isWaiting ? 0 : 1)
            .disabled(isWaiting)
            .accessibilityHidden(isWaiting)
            .overlay { if isWaiting { ProgressView() } }
    }
}
