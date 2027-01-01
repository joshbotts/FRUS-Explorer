// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - QueryInspectorController

/// Owns the inspector's state and decides when it is affordable to refresh.
///
/// ## Why a controller rather than a `.task` in the view
/// The two passes cost wildly different amounts — the cheap one is three lookups, the
/// expensive one is a real query per operand at 6–12 s each on a full corpus. Keeping that
/// decision in one observable object means a view cannot accidentally trigger the
/// expensive pass by re-rendering, which is exactly the mistake a `.task(id:)` on a
/// frequently-changing value invites.
///
/// Version history:
///   1.0 — Q-2b: initial implementation
///   1.1 — #1297: the scoped-count update rebuilds through `replacingOperands(_:)`, so the
///         not-applied operands survive a request for counts
///   1.2 — #1297 round 2: `refresh` keeps the zero-result blame when the new inspection's operands are the old ones,
///         so a filter-only refresh landing after the new search's decomposition no longer wipes what it measured (A4)
///   1.3 — #1297 round 3: `decomposeZeroResult` decomposes the parse of the parameters it is given, the search that ran,
///         not the inspection of the text in the field, so the blame never names a term the empty search did not hold (A3)
///   1.4 — L122: the blame is a `ZeroResultDecomposition`, which keeps every term's count and the search it counted, and
///         the zero-result view reads it through `zeroResultDecomposition(for:)`, for that search alone; `refresh` keeps
///         it when an edit lands on the terms it counted, and `decomposeZeroResult` no longer waits for an inspection
///   1.5 — 2026-12-28 (row L184, #2351; comment only): on iPhone and iPad the search asked about has its own filters, so the
///         blame stays through a filter chosen and not yet run
///   1.6 — 2026-12-31 (row L200, #2388): `searchSent(parameters:service:indexedVolumeCount:)` puts the strip's first line up as the
///         search is sent, and looks its terms up without waiting for the typing to settle
@Observable
@MainActor
final class QueryInspectorController {

    /// The current inspection, or `nil` before the first one completes.
    private(set) var inspection: QueryInspection?

    /// What ``inspection`` describes: the parts of the search's parameters that an inspection reads.
    @ObservationIgnored private var inspected: QueryInspector.Inputs?

    /// The decomposition of the last search that found nothing, or `nil` before one has finished and once the field's
    /// terms are edited away from the ones it counted (``refresh(parameters:service:indexedVolumeCount:)``).
    ///
    /// It says which search it counted, and the zero-result view reads it through ``zeroResultDecomposition(for:)``, so
    /// it is shown for that search alone (L122).
    private(set) var zeroResultDecomposition: ZeroResultDecomposition?

    /// Operands that returned nothing on their own, naming why a query came back empty: those of
    /// ``zeroResultDecomposition``, whichever search it counted.
    var emptyConjuncts: [ParsedOperand] { zeroResultDecomposition?.emptyOperands ?? [] }

    /// Whether the expensive scoped-count pass is running.
    private(set) var isCountingScoped = false

    /// How long typing must settle before the cheap pass runs.
    ///
    /// Matches the `.task(id:)`-plus-sleep idiom used elsewhere in the app
    /// (`PersonCorrectionsView`, `ProjectHomeView`, `CollectionPreviewView`). Note the
    /// design handoff cites `SearchFilterView`'s reach counts as the precedent; that file
    /// contains no debounce at all — its reach values are precomputed taxonomy counts —
    /// so the idiom is taken from the three views that actually implement one.
    static let debounce: Duration = .milliseconds(300)

    /// Refreshes the cheap pass for `parameters`, after the debounce.
    ///
    /// Cancellation-aware: driven from `.task(id:)`, a new keystroke cancels the previous
    /// call during its sleep, so only the settled query costs anything.
    ///
    /// Clears ``zeroResultDecomposition`` only when the researcher edits the terms away from the ones it counted. The
    /// blame names operands, and a change that keeps them — a filter or a scope — re-runs the search, whose own
    /// decomposition (keyed on the executed search, never on this refresh) replaces the blame. Clearing it here as well
    /// raced that decomposition: when the search and its per-operand counts finished inside the debounce, this refresh
    /// landed last and left the zero-result view claiming every term matches on its own, which nothing had measured
    /// (#1297 round 2, A4).
    ///
    /// An edit that lands on the terms the decomposition counted keeps it too. Typing a new search and submitting it
    /// runs the search at once, and this refresh, which waits for the typing to settle, lands after the count more often
    /// than not on a small index. It compared the terms with its own previous inspection's, saw them moved, and wiped a
    /// blame measured for the very terms it was showing (L122, Copy-6m's census).
    func refresh(parameters: SearchParameters, service: SearchService?, indexedVolumeCount: Int) async {
        guard let service else { return }
        try? await Task.sleep(for: Self.debounce)
        guard !Task.isCancelled else { return }

        let inspector = QueryInspector(searchService: service)
        let result = await inspector.inspect(parameters: parameters,
                                             indexedVolumeCount: indexedVolumeCount)
        guard !Task.isCancelled else { return }
        show(result, of: QueryInspector.Inputs(parameters))
    }

    /// Puts the strip in its place as a search is sent (row L200, #2388): its first line in this turn, and its terms' counts as soon
    /// as the index gives them.
    ///
    /// The strip stands above the results. Left to ``refresh(parameters:service:indexedVolumeCount:)`` it came in a third of a second
    /// after the last key, when the results of a short search were up already, and they moved down under the reader's finger. The
    /// first line needs nothing from the index (`QueryInspector.firstLine(of:indexedVolumeCount:)`), so the results arrive under it.
    ///
    /// A keystroke still costs nothing, since only a search that is sent comes here. One whose strip is up already, because the
    /// typing had settled before Return, has nothing to do.
    ///
    /// - Parameters:
    ///   - parameters: The text in the field with its filters, as ``refresh(parameters:service:indexedVolumeCount:)`` takes them.
    ///   - service: The search service, or `nil` before the index is open, when this does nothing.
    ///   - indexedVolumeCount: How many volumes this device has indexed.
    /// - Returns: The lookup of the terms, for a test to wait for, or `nil` where there is none to do.
    @discardableResult
    func searchSent(parameters: SearchParameters, service: SearchService?, indexedVolumeCount: Int) -> Task<Void, Never>? {
        let inputs = QueryInspector.Inputs(parameters)
        guard let service, inspected != inputs else { return nil }
        show(QueryInspector.firstLine(of: parameters, indexedVolumeCount: indexedVolumeCount), of: inputs)
        return Task {
            let result = await QueryInspector(searchService: service)
                .inspect(parameters: parameters, indexedVolumeCount: indexedVolumeCount)
            // Words typed since the search was sent have the strip now.
            guard inspected == inputs else { return }
            show(result, of: inputs)
        }
    }

    /// Shows `result`, and lets go of the last blame where it's of other terms.
    ///
    /// Edited terms invalidate a decomposition of other terms: leaving it up would blame a term the researcher has
    /// since edited away. The same terms under a new filter do not, and their new decomposition is not ours to wipe;
    /// nor do edited terms that are the ones it counted.
    private func show(_ result: QueryInspection, of inputs: QueryInspector.Inputs) {
        let operands = result.operands.map(\.operand)
        if operands != inspection?.operands.map(\.operand),
           let counted = zeroResultDecomposition, operands != counted.operands {
            zeroResultDecomposition = nil
        }
        inspection = result
        inspected = inputs
    }

    /// Runs the expensive per-operand scoped counts on demand.
    func loadScopedCounts(parameters: SearchParameters, service: SearchService?) async {
        // Not before the terms have been looked up (row L200): the counts are added to what the index said of each.
        guard let service, let current = inspection, !isCountingScoped,
              !current.operands.contains(where: \.awaitsCount) else { return }
        isCountingScoped = true
        defer { isCountingScoped = false }
        let counted = await QueryInspector(searchService: service)
            .scopedCounts(for: current, parameters: parameters)
        guard !Task.isCancelled else { return }
        // Every other fact — the not-applied operands included — carries across unchanged.
        inspection = current.replacingOperands(counted)
    }

    /// Works out which conjunct is empty, for the zero-result surface.
    ///
    /// `parameters` are the search that came back empty, and their own parse is what is decomposed
    /// (`QueryInspector.zeroResultDecomposition(parameters:)`). The inspection describes the text in the field, which on
    /// macOS is not submitted until Return, so decomposing it could blame a term the empty search never held — and
    /// ``refresh`` keeps a blame across a filter change, which made that blame persist (#1297 round 3, A3).
    ///
    /// Waits for no inspection. Until L122 it did nothing without one, since the refresh that produced the first one
    /// cleared any blame, and nothing ran it again when the inspection arrived: a search that found nothing before the
    /// first refresh settled was never counted. That refresh now keeps a blame of the terms it shows.
    func decomposeZeroResult(parameters: SearchParameters, service: SearchService?) async {
        guard let service else { return }
        let found = await QueryInspector(searchService: service).zeroResultDecomposition(parameters: parameters)
        guard !Task.isCancelled else { return }
        zeroResultDecomposition = found
    }

    /// The decomposition the zero-result view shows for the search `parameters` describe: ``zeroResultDecomposition``
    /// where it counted that search, and `nil` before that search's count finishes, when the view says nothing about the
    /// terms (L122).
    ///
    /// A host passes the parameters of the search on screen, the ones it decomposes. Without this the view showed
    /// whatever blame was held: a search submitted before the field's refresh settled was given the last search's blame,
    /// naming a term it never held, and the same words under a new filter the blame measured under the old one.
    ///
    /// Those parameters are the ones the search ran with, its filters among them (`submittedSearchParameters`). The Filters
    /// sheet on iPhone and iPad changes the filters as they are chosen and runs the search again as it closes
    /// (`SearchViewModel.filterSheetClosed()`). Until #2351 the filters here were the ones chosen, so after a change there the
    /// view said nothing about the terms until that search had been counted. It now goes on describing the search that came
    /// back empty until another has run. The Mac runs the search again at each change of a filter.
    func zeroResultDecomposition(for parameters: SearchParameters) -> ZeroResultDecomposition? {
        guard let counted = zeroResultDecomposition, counted.describes(parameters) else { return nil }
        return counted
    }
}

// MARK: - QueryInspectorStrip

/// The inspector's content: what the query became, and what each part of it matches.
///
/// Shared by both platforms — the macOS search window hosts it as a full-width strip
/// between the control rows and the sort bar, and iOS hosts it inside a disclosure card
/// under the search field.
///
/// ## The expression row never disappears
/// Decision Q-2-2, settled: the audience is researchers who publish method appendices, so
/// hiding the raw expression behind a "show technical detail" toggle optimises for the
/// wrong user. The disclosure collapses the *detail* rows, never the expression.
///
/// Version history:
///   1.0 — Q-2b: initial implementation
///   1.1 — #1297: a NOT APPLIED row for each operand the expression leaves out, never counted
///         or offered for counting; the excluded operand's line points at the expression shown above
///         ("removed wherever the expression above applies it", `search.inspector.excludedDetail.v2`),
///         because no shorter statement of where an exclusion applies holds for every query
///   1.2 — #1297 join: an ADVANCED tag on operands from the structured fields
///         (`search.inspector.structuredTag`), and a narrower-than-typed caption under the MATCH
///         line whenever the expression is an approximation (`search.inspector.approximateCaption`)
///   1.3 — #1297 fixes: both gates are read from the model — `QueryInspection.showsApproximateCaption` and
///         `InspectedOperand.showsStructuredTag` — so they are tested at runtime, not only by reading this file
///   1.4 — #1297 round 1: a refused query gets a line saying it cannot run (`search.inspector.refused`) where it
///         used to get nothing, or "filters only" beside a filter; the NOT APPLIED line no longer blames an OR
///         alternative, since `-(war -korea)` leaves war out with no OR typed (`search.inspector.notAppliedDetail`,
///         unshipped and reworded in place)
///   1.5 — #1297 round 2: the EXACT tag reads the operand's `isExactApplied`, the parser's answer for that operand, so
///         `(=cold OR war) cold` tags neither cold (A1); through `QueryInspection.isRefused`, the refused line shows only
///         for a query holding something searchable, never a lone `"` or `(` typed on the way to one (A2)
///   1.6 — #1297 round 4 (comment only): the EXACT comment names a word marked in two spellings, which parser 6.6
///         applies on both
///   1.7 — #1918 (L18, HCD-4): the denominator caption counts its volumes through `CountCopy`
///         (`search.inspector.denominator %@`), where it read "the 1 volumes"
///   1.8 — 2026-12-09 (row Copy-6m): its sentences are FRUSCoreKit's `QueryInspectorCopy`, word for word; the tags and
///         the buttons stay here
///   1.9 — 2026-12-31 (row L200, #2388): a term's count line keeps its place until the term has been looked up
struct QueryInspectorStrip: View {

    /// What to render.
    let inspection: QueryInspection

    /// Whether the detail rows (operands, stems) are shown.
    let isExpanded: Bool

    /// Whether the expensive scoped-count pass is running.
    let isCountingScoped: Bool

    /// Invoked when the researcher asks for exact in-scope counts.
    let onRequestScopedCounts: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            expressionRow
            if isExpanded {
                if inspection.showsTermRows { operandRows }
                denominatorCaption
            }
        }
    }

    // MARK: - Rows

    @ViewBuilder
    private var expressionRow: some View {
        if let expression = inspection.expression?.displayed {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                microTag(String(localized: "search.inspector.matchTag", defaultValue: "MATCH"))
                Text(expression)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                    .lineLimit(3)
                Spacer(minLength: 0)
            }
            // Here rather than among the detail rows: this row never collapses, and when what was
            // left out is a demoted operator word there is no NOT APPLIED row to say anything.
            if inspection.showsApproximateCaption {
                Text(QueryInspectorCopy.approximateCaption)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            if inspection.expression?.expressionsDiffer == true {
                Text(QueryInspectorCopy.expressionsDiffer)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        } else if inspection.isFilterOnly {
            Text(QueryInspectorCopy.filterOnly)
                .font(.caption)
                .foregroundStyle(.secondary)
        } else if let proximity = inspection.malformedProximity {
            // #1304: name the NEAR rather than the generic refusal. "Nothing left to search for"
            // is true here and useless — the reader cannot tell which part to change.
            Text(QueryInspectorCopy.refusedNear(proximity))
                .font(.caption)
                .foregroundStyle(.secondary)
        } else if inspection.isRefused {
            Text(QueryInspectorCopy.refused)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var operandRows: some View {
        ForEach(Array(inspection.operands.enumerated()), id: \.offset) { _, item in
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 6) {
                    Text(item.operand.text)
                        .font(.system(.caption, design: .monospaced))
                        .fontWeight(.medium)
                    if item.operand.isNegated {
                        microTag(String(localized: "search.inspector.excludedTag",
                                        defaultValue: "EXCLUDED"))
                    }
                    // Only where the search filters on the literal word, as the parser decides for this operand: in
                    // `=cold OR war` no tag, in `(=cold OR war) =cold`, `=cold war OR =cold peace` and
                    // `=Cold war OR =cold. peace` on both colds.
                    if item.operand.isExactApplied {
                        microTag(String(localized: "search.inspector.exactTag",
                                        defaultValue: "EXACT"))
                    }
                    // A term the researcher did not type into the box — a restored saved search's
                    // phrase, prefix or excluded term. No control sets those fields any more (the
                    // Advanced Filters sheet and popover lost them in Session 2026-06-08), so the tag
                    // names the Advanced fields the search was saved with, not a place to edit it.
                    if item.showsStructuredTag {
                        microTag(String(localized: "search.inspector.structuredTag",
                                        defaultValue: "ADVANCED"))
                    }
                    Spacer(minLength: 0)
                }
                // Its line is kept while the term is looked up, so that the results under the strip don't move (row L200, #2388).
                Text(item.awaitsCount ? " " : QueryInspectorCopy.countLine(for: item))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                if item.isStemBroadening, let stem = item.stem {
                    Label(
                        QueryInspectorCopy.stemWarning(term: item.operand.text, stem: stem),
                        systemImage: "exclamationmark.triangle")
                        .font(.caption2)
                        .foregroundStyle(FRUSTheme.warningText)
                }
            }
        }

        // Beside the operands, and before the count offer, which reads `operands` only: a term
        // the search did not use has no count to fetch.
        ForEach(Array(inspection.notApplied.enumerated()), id: \.offset) { _, operand in
            notAppliedRow(for: operand)
        }

        if !isCountingScoped, inspection.hasUncountedOperands {
            Button(String(localized: "search.inspector.countInScope",
                          defaultValue: "Count each term in scope…")) {
                onRequestScopedCounts()
            }
            .font(.caption2)
            .buttonStyle(.plain)
            .foregroundStyle(Color.accentColor)
        } else if isCountingScoped {
            Text(String(localized: "search.inspector.counting", defaultValue: "Counting…"))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    /// One operand the expression leaves out: its text, a NOT APPLIED tag, and why.
    ///
    /// No count line, stem warning, or EXCLUDED/EXACT tag: each describes how a term took
    /// part in the search, and this one took none. The row is one accessibility element so
    /// VoiceOver reads the term, the tag and the reason together rather than as three
    /// unrelated fragments — where the strip is hosted directly, as in the macOS Search window.
    /// On iOS the strip sits inside a disclosure Button whose own accessibility label currently
    /// replaces all of its content, so VoiceOver reaches none of these rows there (a separate
    /// fix, not part of #1297).
    private func notAppliedRow(for operand: ParsedOperand) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 6) {
                Text(operand.text)
                    .font(.system(.caption, design: .monospaced))
                    .fontWeight(.medium)
                    .foregroundStyle(.secondary)
                microTag(String(localized: "search.inspector.notAppliedTag",
                                defaultValue: "NOT APPLIED"))
                Spacer(minLength: 0)
            }
            Text(QueryInspectorCopy.notAppliedDetail)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    private var denominatorCaption: some View {
        Text(QueryInspectorCopy.denominator(indexedVolumeCount: inspection.indexedVolumeCount))
            .font(.caption2)
            .foregroundStyle(.secondary)
    }

    private func microTag(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .semibold))
            .tracking(0.8)
            .foregroundStyle(.tertiary)
            .padding(.horizontal, 4)
            .padding(.vertical, 1)
            .background(.quaternary, in: RoundedRectangle(cornerRadius: 3))
    }
}

// MARK: - QueryZeroResultView

/// What to show instead of "Try different keywords" — the reason the query is empty.
///
/// "No results" is indistinguishable from a typo, a stemming surprise, and a genuine
/// historical absence. Naming the conjunct that matched nothing tells those apart, and the
/// third case is a finding rather than a failure.
///
/// Version history:
///   1.0 — Q-2b: initial implementation
///   1.1 — #1918 (L18, HCD-4): the denominator line counts its volumes through `CountCopy`
///         (`search.empty.denominator %@`); with no volume indexed both hosts show `EmptyLibraryNotice` instead
///   1.2 — 2026-12-09 (row Copy-6m): its sentences are FRUSCoreKit's `ZeroResultCopy`, word for word
///   1.3 — L122: takes the decomposition of the search on screen, or `nil` before its count finishes, in place of the
///         blamed operands, whose empty list meant both "not yet counted" and "every term matches on its own"; with no
///         sentence to give (`ZeroResultCopy.explanation(for:)`), it shows the heading and the last line alone
///   1.4 — L129 (#2223): the last line is the one for what the search ran over
///         (`ZeroResultCopy.denominator(for:hasTextTerms:indexedVolumeCount:locale:)`), so a search a filter or a
///         working corpus narrowed no longer reads as one of every indexed volume, and a search of filters alone has
///         none. Until L129 it was drawn with no condition
struct QueryZeroResultView: View {

    /// The inspection for the empty query: the text in the field, whose denominator the last line states for a search of
    /// everything indexed.
    let inspection: QueryInspection

    /// What the search on screen ran over, which the last line names: `ZeroResultScope` of the parameters that ran.
    let scope: ZeroResultScope

    /// Whether the search on screen held text to match (`SearchParameters.hasTextTerms` of the parameters that ran). A
    /// search of filters alone has no last line: the sentence above it already says that no document passes them.
    let hasTextTerms: Bool

    /// What the decomposition of the search on screen counted, or `nil` before its count finishes
    /// (`QueryInspectorController.zeroResultDecomposition(for:)`).
    let decomposition: ZeroResultDecomposition?

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text(ZeroResultCopy.title)
                .font(.headline)

            if let explanation = ZeroResultCopy.explanation(for: decomposition) {
                // A term to blame is the finding, in the primary colour; any other sentence is secondary.
                Text(explanation)
                    .font(.callout)
                    .foregroundStyle(decomposition?.emptyOperands.isEmpty == false ? .primary : .secondary)
                    .multilineTextAlignment(.center)
            }

            // A search with no volume indexed shows `EmptyLibraryNotice` instead of this view, so it never reads
            // "0 volumes" there.
            if let line = ZeroResultCopy.denominator(for: scope, hasTextTerms: hasTextTerms,
                                                     indexedVolumeCount: inspection.indexedVolumeCount) {
                Text(line)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(24)
        .frame(maxWidth: 420)
    }
}

// MARK: - DeletedTagZeroResultView

/// What a search that found nothing says when it filters by a tag that has been deleted: the reason, and a way to search
/// without it (L174, the owner's answers 787 and 811).
///
/// Shown in place of `QueryZeroResultView`'s two sentences and of a Meaning search's own, on both platforms.
///
/// Version history:
///   1.0 — L174: initial implementation
struct DeletedTagZeroResultView: View {

    /// How many of the search's tags have been deleted; at least one.
    let deleted: Int
    /// Runs the search again without them.
    let onSearchWithout: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label(ZeroResultCopy.title, systemImage: "tag.slash")
        } description: {
            Text(DeletedTagCopy.emptyResult(deleted: deleted))
        } actions: {
            Button(DeletedTagCopy.searchWithout(deleted: deleted), action: onSearchWithout)
                .accessibilityIdentifier("search.deletedTag.searchWithout")
        }
        // Fills the results area on the Mac, where nothing else in the column grows (`EmptyLibraryNotice`).
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - EmptyLibraryNotice

/// What a search shows, and the Subseries list filtered to downloaded volumes, while no volume on the device can be
/// searched or listed: the library is the cause, not the words (the review's HCD-4, with IPA-1 and MAC-12).
///
/// Before HCD-4 a search after onboarding's Skip ran its terms one at a time and said "Berlin matches no document in
/// your current scope. The rest of your query is not the problem.", with the real cause on the last line in tertiary
/// grey, "0 volumes on this device", and under it an offer to download a 310 MB search model. The Subseries list
/// filtered to downloaded volumes stood blank with no word at all.
///
/// Shared by both platforms' search screens and both Browse lists; the host passes where **Download Volumes…** goes:
/// the download browser on iPhone and iPad, Settings ▸ Library ▸ Volumes & Storage on the Mac.
///
/// Version history:
///   1.0 — #1918 (L18, HCD-4): initial implementation
///   1.1 — 2026-12-09 (row Copy-6m): its sentences and its two enums are FRUSCoreKit's `EmptyLibraryCopy`, word for
///         word; `ScreenPlatform.current` chooses the Mac's words where `#if os(macOS)` did
struct EmptyLibraryNotice: View {

    /// Why nothing can be searched or listed: FRUSCoreKit's, whose sentences these are (row Copy-6m).
    typealias Reason = EmptyLibraryCopy.Reason

    /// Where the notice is shown, which decides what its sentence says the library is for.
    typealias Context = EmptyLibraryCopy.Context

    /// Why nothing can be searched or listed.
    let reason: Reason
    /// Where the notice is shown.
    let context: Context
    /// Opens where volumes are downloaded, or `nil` for no button. Offered only for ``Reason/noVolumes``: while
    /// volumes are on their way, the next step is to wait for them.
    var onDownloadVolumes: (() -> Void)? = nil
    /// Takes the downloaded-only filter off, for the Browse list, or `nil` for no button.
    var onShowAll: (() -> Void)? = nil

    /// The reason a search over `indexedVolumeCount` volumes finds nothing because of the library, or `nil` when
    /// some volume is indexed and the search's own words and filters are what found nothing.
    ///
    /// - Parameters:
    ///   - indexedVolumeCount: How many volumes the index holds.
    ///   - isPreparing: Whether volumes are downloading or being indexed.
    /// - Returns: The reason, or `nil`.
    nonisolated static func reason(indexedVolumeCount: Int, isPreparing: Bool) -> Reason? {
        EmptyLibraryCopy.reason(indexedVolumeCount: indexedVolumeCount, isPreparing: isPreparing)
    }

    /// The notice's headline, which a finished search also says to VoiceOver (A11Y-2), in this platform's words.
    /// `nonisolated`, as a view's statics are main-actor otherwise, and the announcement's rule is not.
    nonisolated static func title(for reason: Reason) -> String {
        EmptyLibraryCopy.title(for: reason, platform: .current)
    }

    /// The sentence under the headline, in this platform's words.
    nonisolated static func detail(for reason: Reason, in context: Context) -> String {
        EmptyLibraryCopy.detail(for: reason, in: context, platform: .current)
    }

    var body: some View {
        ContentUnavailableView {
            Label(Self.title(for: reason), systemImage: "books.vertical")
        } description: {
            Text(Self.detail(for: reason, in: context))
        } actions: {
            if reason == .noVolumes, let onDownloadVolumes {
                Button(String(localized: "library.empty.download", defaultValue: "Download Volumes…"),
                       action: onDownloadVolumes)
                    .buttonStyle(.borderedProminent)
            }
            if let onShowAll {
                Button(String(localized: "library.empty.showAll", defaultValue: "Show All Volumes"),
                       action: onShowAll)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("library.empty")
    }
}
