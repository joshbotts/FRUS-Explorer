// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - RelatedDocumentsContent

/// The shared **core** of every find-related presentation: the tuning bar (scope + per-axis weight
/// sliders), the pipeline-readiness / loading / honest-empty states, the ranked list with its
/// overflow hint, and row-tap navigation. Chrome stays with the callers — `RelatedDocumentsSheet`
/// wraps it in a `NavigationStack` with a Done button (iOS), and `RelatedDocumentsWindowView` shows
/// it under window title chrome (macOS + iPad Stage Manager). Mirrors `ArchivalNeighborsContent`
/// (design §6.3): the pipeline-ready placeholder + `.task(id:)` duplicate-fire guard are copied
/// verbatim because the same restore-races-boot race applies.
///
/// Version history:
///   1.0 — #308 Phase 2b: initial implementation
///   1.1 — 2026-10-09: #1586 — the archival chip's words and the pool-cut footer come from
///          `WhyRelatedChip.displayText` and `RelatedDocumentsCounts`, which group their counts
///   1.2 — 2026-10-11: #1618 — Beyond your library's sentence, each volume's count and the
///          "more volumes" line come from `RelatedDocumentsCounts` too
///   1.3 — 2026-10-19 (plan of record §6g): the ranking and every semantic verdict take the
///          anchor's year from the index (`RelatedDocumentsRequest.resolvedAnchorYear(pipeline:)`),
///          not from the door that opened the document
///   1.4 — 2026-12-22 (plan of record row L165; the owner's answer 732): a row's chips are ``WhyRelatedChips``, on as
///          many lines as they need
///   1.5 — L173 (the owner's answer 799): an index that would not open is said, where the list prepared one for good
///   1.6 — 2026-12-30 (row L210, the owner's answer 1069): an empty list whose documents couldn't be looked for says so, with
///          *Retry*, where it read "No Related Documents", or "No indexed documents share…" over those beyond the library
///   1.7 — 2026-12-30 (row L196): tells its window the weights and the scope as they're settled (`onTuned`)
struct RelatedDocumentsContent: View {

    /// Shared app state — resolves the scope, runs the ranking, and receives the row-tap hand-off.
    let appState: AppState
    /// The restorable query this view opened at (anchor + initial weights + scope + limit).
    let request: RelatedDocumentsRequest
    /// Invoked after a row tap posts its navigation hand-off. The sheet passes `dismiss`; the window
    /// passes `nil` so the list stays open beside the reading window (the value of a work list).
    var onNavigate: (() -> Void)? = nil

    /// When set, a row opens the document INSIDE the presenting sheet instead of handing it to the
    /// Browse tab and dismissing (#757 / audit L-41). The window presentation leaves this nil and
    /// keeps its existing routing.
    var onOpenInSheet: ((DocumentBrowserEntry) -> Void)? = nil

    /// Told the weights and the scope each time the reader settles one, so that a window can keep them for its return
    /// (row L196). `nil` in a sheet, which opens afresh.
    var onTuned: ((RelatedDocumentsAsLeft) -> Void)? = nil

    /// The user's persisted default tuning, updated whenever a slider settles so the *next* fresh
    /// open inherits it. The live per-view tuning is `@State` (seeded from `request.weights`), so a
    /// restored macOS window keeps its own tuning independent of this global default.
    @AppStorage(SettingsKeys.relatedAxisWeights) private var persistedWeights = AxisWeights.default

    #if os(macOS)
    /// Mint tail for `AppState.openDocument` — when no document host is live, a row tap
    /// lands in a fresh standalone document window instead of being dropped.
    @Environment(\.openWindow) private var openWindow
    #endif

    /// #338 step 4: the scene this list renders in (iOS sheet), so a row tap's open-document hand-off
    /// addresses the presenting window. Injected at the sheet site; nil on macOS (uses `openDocument`).
    @Environment(\.sceneID) private var sceneID

    @State private var weights: AxisWeights
    @State private var scope: NeighborScope
    @State private var rows: [RelatedDocumentRow] = []
    @State private var totalBeforeLimit = 0

    /// When a generator's candidate pool was cut, how many candidates it had (#645).
    @State private var poolCutFrom: Int?
    /// What the semantic axis saw beyond this device's library (S-3). `.none` whenever the axis
    /// is at weight 0 — which since 2026-09-10 is a value the reader chooses, not the one it ships
    /// at (the default was raised from 0 to 0.5).
    @State private var offIndexLeads: SemanticOffIndexLeads = .none
    /// Whether an axis couldn't be read for the list on screen (`RelatedDocumentsResult.unreadAxes`). An empty list then says
    /// nothing of the document, and the page says that instead (L210). One with rows stands, without what that axis would add.
    @State private var couldNotLook = false
    @State private var isLoading = true
    /// Bumped when a weight slider settles, to re-fire the load without putting the continuously
    /// changing weight values directly in the `.task` id (which would re-rank on every drag tick).
    @State private var weightReloadToken = 0
    /// Guards the load task against the documented Group-modifier duplicate fire (a branch swap
    /// re-fires `.task(id:)`); `nil` until the first load completes.
    @State private var lastLoadedKey: String?
    /// What the list says above its rows when their shared words were compared as printed (#1608);
    /// `nil` when they were compared in dictionary forms, or not compared at all.
    @State private var sharedTermsNote: String?

    /// Designated initializer — seeds the live tuning + scope from `asLeft`, what a window that came back had, or from
    /// the request.
    ///
    /// The request itself stays the one the window was opened with (row L196): on the Mac it's also what the window that
    /// asked for this list is filed under (`AppState.bindTool(_:to:)`), so with another in its place a row would open its
    /// document in whichever window was used last.
    init(appState: AppState, request: RelatedDocumentsRequest,
         asLeft: RelatedDocumentsAsLeft? = nil,
         onNavigate: (() -> Void)? = nil,
         onOpenInSheet: ((DocumentBrowserEntry) -> Void)? = nil,
         onTuned: ((RelatedDocumentsAsLeft) -> Void)? = nil) {
        self.appState = appState
        self.request = request
        self.onNavigate = onNavigate
        self.onOpenInSheet = onOpenInSheet
        self.onTuned = onTuned
        _weights = State(initialValue: asLeft?.weights ?? request.weights)
        _scope = State(initialValue: asLeft?.scope ?? request.scope)
    }

    /// Whether the live index exists to query — `false` during app boot. Reading the `@Observable`
    /// property re-evaluates the view (and re-fires the load) when the pipeline becomes available, so
    /// a restored window never renders the honest-empty verdict as a lie.
    private var pipelineReady: Bool { appState.indexingPipeline != nil }

    var body: some View {
        VStack(spacing: 0) {
            tuningBar
            Divider()
            Group {
                if !pipelineReady {
                    ProgressView(String(localized: "related.preparingIndex",
                                        defaultValue: "Preparing your index…"))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .givesWayToIndexFailure(in: appState)
                } else if isLoading {
                    ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if rows.isEmpty, offIndexLeads.documentCount == 0, couldNotLook {
                    UnreadListView(sentence: FailureWords.relatedDocumentsNotLookedFor) { weightReloadToken += 1 }
                } else if rows.isEmpty, offIndexLeads.documentCount == 0 {
                    ContentUnavailableView(
                        String(localized: "related.empty", defaultValue: "No Related Documents"),
                        systemImage: "doc.on.doc",
                        description: Text(emptyDetail))
                } else {
                    List {
                        // The rows can be empty while the off-index section is not: an anchor with
                        // no neighbour in this library is precisely the reader S-3 exists for, so
                        // the verdict is stated here rather than swallowed by the section below.
                        if rows.isEmpty, couldNotLook {
                            UnreadListRow(sentence: FailureWords.relatedDocumentsNotLookedFor) { weightReloadToken += 1 }
                        } else if rows.isEmpty {
                            Text(emptyDetail)
                                .font(.caption).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        // Shared words compared as printed say so above the rows (#1608). A row of
                        // the list, like the two notes below the rows, so it wraps to its whole
                        // length and scrolls with them.
                        if let sharedTermsNote {
                            Text(sharedTermsNote)
                                .font(.caption).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityIdentifier(Self.sharedTermsNoteIdentifier)
                        }
                        ForEach(rows) { row in
                            Button { open(row) } label: { rowLabel(row) }
                                .buttonStyle(.plain)
                                // The semantic axis shipped without the quality gate its design
                                // specified, on the understanding that testers would judge it
                                // instead. This is where they do that. Only rows the semantic axis
                                // actually scored carry the menu — a verdict on a row it did not
                                // produce would be evidence about a different axis.
                                .contextMenu {
                                    if row.axisScores[.semanticSimilarity] != nil {
                                        semanticFeedbackButtons(for: row)
                                    }
                                }
                        }
                        if totalBeforeLimit > rows.count {
                            Text(String(
                                format: String(localized: "related.overflow %lld",
                                               defaultValue: "%lld more related — raise a weight or narrow the scope to refine."),
                                Int64(totalBeforeLimit - rows.count)))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        // #645: the line above counts what scored inside the fetched pool, and the
                        // pool itself may have been cut. Saying so is the house rule — a truncated
                        // total is never presented as a complete one — and it matters here because
                        // ranking can only surface a document the pool contained: an anchor with
                        // 1,063 neighbours and a 120-row pool has 943 the scorers never saw.
                        if let poolCutFrom, poolCutFrom > totalBeforeLimit {
                            // #1586: both numbers grouped, in `RelatedDocumentsCounts`.
                            Text(RelatedDocumentsCounts.poolCut(ranked: totalBeforeLimit, of: poolCutFrom))
                                .font(.caption2).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        offIndexSection
                    }.measuresLastRows()
                    .listStyle(.plain)
                }
            }
        }
        .task(id: reloadKey) {
            let claimedKey = reloadKey
            guard pipelineReady, lastLoadedKey != claimedKey else { return }
            lastLoadedKey = claimedKey
            isLoading = true
            // The index's year for the anchor, not the door's (§6g): most doors open the reader
            // with no dateline, and the archival axis bands a decimal file without a year of its
            // own by this one.
            let anchorYear = await request.resolvedAnchorYear(pipeline: appState.indexingPipeline)
            let result = await RelatedDocumentsEngine.rank(
                anchor: request.anchor,
                anchorYear: anchorYear,
                weights: weights,
                scopeVolumeIds: scope.resolveVolumeIds(appState: appState),
                limit: request.limit,
                appState: appState)
            // A scope switch / slider release / window hide cancels this task; a cancelled
            // load must not resume here and overwrite a newer task's results. Release the
            // claim (unless a newer task already re-claimed the guard) so a re-fire for the
            // SAME key — e.g. the window re-appearing — reloads instead of showing the
            // spinner this task never got to clear; and clear the spinner this task set
            // (when the claim is still ours, no newer task owns `isLoading` — leaving it
            // true could strand the spinner if a same-key re-fire raced this resume).
            guard !Task.isCancelled else {
                if lastLoadedKey == claimedKey {
                    lastLoadedKey = nil
                    isLoading = false
                }
                return
            }
            rows = result.rows
            totalBeforeLimit = result.totalBeforeLimit
            poolCutFrom = result.poolCutFrom
            offIndexLeads = result.offIndexLeads
            couldNotLook = !result.unreadAxes.isEmpty
            // The new rows' shared words have not been compared yet, so nothing is said of how
            // until the pass below has compared them.
            sharedTermsNote = nil
            isLoading = false

            // The semantic axis's "why related" evidence, computed AFTER ranking and only for the
            // rows actually on screen — the design's §6.1 shape. Doing it in the generator would
            // tokenise candidates the ranker then discarded, and would still miss rows another axis
            // promoted into view. The rows are already displayed with a percentage while this runs,
            // so a slow pass degrades to the interim chip rather than delaying the list.
            attachSubjectEvidence()
            await attachSemanticEvidence(claimedKey: claimedKey)
        }
        // Row L196: a scope chosen, and a weight once its slider settles or all of them are set back. *Retry* moves the token
        // too, and keeps the scope and the weights that the list has.
        .onChange(of: scope) { onTuned?(RelatedDocumentsAsLeft(weights: weights, scope: scope)) }
        .onChange(of: weightReloadToken) { onTuned?(RelatedDocumentsAsLeft(weights: weights, scope: scope)) }
    }

    /// The tester-feedback controls for one semantic row.
    ///
    /// A context menu rather than an inline control because the row is already a `Button`, and a
    /// button inside a button is a hit-testing argument nobody wins.
    ///
    /// - Parameter row: The ranked row being judged.
    @ViewBuilder
    private func semanticFeedbackButtons(for row: RelatedDocumentRow) -> some View {
        Button {
            recordSemanticFeedback(row: row, verdict: .helpful)
        } label: {
            Label(String(localized: "related.semantic.helpful",
                         defaultValue: "Semantic match: helpful"),
                  systemImage: "hand.thumbsup")
        }
        Button {
            recordSemanticFeedback(row: row, verdict: .notHelpful)
        } label: {
            Label(String(localized: "related.semantic.notHelpful",
                         defaultValue: "Semantic match: not useful"),
                  systemImage: "hand.thumbsdown")
        }
    }

    /// Records a tester's verdict on a semantic row.
    ///
    /// Captures the anchor's era, because that is the question the retired blind panel existed to
    /// answer and a verdict without it cannot answer it. The era comes from the app's own
    /// `CoverageEra` banding rather than a second one, so this feedback is comparable with every
    /// other era-split surface in the app, and from the index's year for the anchor rather than the
    /// door's (`RelatedDocumentsRequest.semanticFeedback`, plan of record §6g), so a verdict given
    /// after Continue reading is banded as one given after Search.
    ///
    /// - Parameters:
    ///   - row: The row being judged.
    ///   - verdict: The tester's verdict.
    private func recordSemanticFeedback(
        row: RelatedDocumentRow, verdict: SemanticFeedbackEntry.Verdict
    ) {
        let request = request
        let recordedAt = Date()
        let pipeline = appState.indexingPipeline
        let provenanceDigest = BundledSemanticVectors.provenance?.digestHex
        Task {
            let entry = await request.semanticFeedback(
                verdict, on: row, pipeline: pipeline,
                provenanceDigest: provenanceDigest, recordedAt: recordedAt)
            await SemanticFeedbackLog.shared.record(entry)
        }
    }

    /// Fills in the shared-distinctive-terms chip for the displayed semantic rows.
    ///
    /// Guarded on `claimedKey` the same way the load is: a scope switch or a weight change starts a
    /// new load, and a late-arriving evidence pass must not write terms computed for the previous
    /// anchor onto the current rows. Terms are joined with a unit separator because
    /// `axisEvidenceLabel` is the `[SimilarityAxis: String]` the engine already carries — adding a
    /// parallel `[SimilarityAxis: [String]]` for one axis would be a second thing to keep in step.
    ///
    /// Names the detected topics each row shares with the anchor, for the `sharedSubjects` chip
    /// (#1020).
    ///
    /// Synchronous, unlike its semantic sibling below: the subject index is an in-memory dictionary,
    /// so there is nothing to await and no cancellation window to guard. It therefore needs no
    /// `claimedKey` — it cannot outlive the reload that scheduled it.
    ///
    /// Runs over the ROWS, not the candidate pool, for the same reason the semantic pass does: this
    /// is display evidence, and a row nobody sees needs none.
    private func attachSubjectEvidence() {
        guard let store = DocumentSubjectStore.shared else { return }
        let scored = rows.indices.filter { rows[$0].axisScores[.sharedSubjects] != nil }
        guard !scored.isEmpty else { return }
        let names = store.sharedSubjectNames(anchor: request.anchor,
                                             candidates: scored.map { rows[$0].key })
        guard !names.isEmpty else { return }
        for index in scored {
            guard let found = names[rows[index].key], !found.isEmpty else { continue }
            rows[index].axisEvidenceLabel[.sharedSubjects] = found.joined(separator: "\u{1F}")
        }
    }

    /// - Parameter claimedKey: The reload identity this pass belongs to.
    ///
    /// Covers BOTH vocabulary-evidenced axes since W-17 session 2: the lexical axis's chip
    /// wants exactly the same thing — the distinctive terms the pair actually shares, in
    /// the anchor's own spelling — so one `SemanticSharedTerms` call over the union of
    /// scored rows serves both, and the label is written under each axis that scored the
    /// row. A second terms machine would be a second vocabulary to drift.
    private func attachSemanticEvidence(claimedKey: String) async {
        let vocabularyAxes: [SimilarityAxis] = [.semanticSimilarity, .lexicalSimilarity]
        let scoredRows = rows.filter { row in
            vocabularyAxes.contains { row.axisScores[$0] != nil }
        }
        guard !scoredRows.isEmpty else { return }
        let evidence = await SemanticSharedTerms.sharedTerms(
            anchor: request.anchor, candidates: scoredRows.map(\.key), appState: appState)
        guard !Task.isCancelled, lastLoadedKey == claimedKey else { return }
        // How these rows' shared words were compared, whether or not a row has one to show
        // (#1608): with none, the note is what explains a list of percentages where a device that
        // reduces words names the words. Set with the chips, never before the pass has run.
        sharedTermsNote = evidence.printedFormsNote
        guard !evidence.terms.isEmpty else { return }
        for index in rows.indices {
            guard let found = evidence.terms[rows[index].key], !found.isEmpty else { continue }
            for axis in vocabularyAxes where rows[index].axisScores[axis] != nil {
                rows[index].axisEvidenceLabel[axis] = found.joined(separator: "\u{1F}")
            }
        }
    }

    /// The accessibility identifier of the row that says the chips compared printed forms (#1608).
    static let sharedTermsNoteIdentifier = "related.sharedTerms.printedFormsNote"

    /// Reload identity: re-runs when the pipeline becomes ready, the scope changes, a weight
    /// slider settles (via `weightReloadToken`), or the read-only stores are recreated after an
    /// in-session reindex (`readOnlyStoresGeneration`, the #275 convention — the engine's
    /// cross-reference and person axes read those stores, so a ranking computed against the
    /// pre-refresh connections must re-run once the stores are reopened). And, since #1608, when
    /// the form the tagger counts in changes (`SemanticSharedTerms.reloadToken(for:)`): the rows'
    /// shared words were compared as printed and the list says "right now" of it, so once a
    /// re-check adopts a lemmatiser they are compared again, in dictionary forms, and the note
    /// goes. Not on every re-check: one that adopts names or lexical classes changes nothing here.
    private var reloadKey: String {
        let scopeKey: String
        switch scope {
        case .allIndexed:          scopeKey = "all"
        case .volume(let v):       scopeKey = "vol:\(v)"
        case .subseries(let k, _): scopeKey = "sub:\(k)"
        }
        return "\(pipelineReady)|\(scopeKey)|\(weightReloadToken)|\(appState.readOnlyStoresGeneration)"
            + "|\(SemanticSharedTerms.reloadToken(for: LanguageAnalysisMonitor.shared.status))"
    }

    /// The empty-state detail, scope-aware so a scoped empty invites widening.
    private var emptyDetail: String {
        switch scope {
        case .allIndexed:
            return String(localized: "related.empty.detail",
                defaultValue: "No indexed documents share this document’s archival provenance or cross-references — indexing more volumes may surface some.")
        case .volume, .subseries:
            return String(localized: "related.empty.detail.scoped",
                defaultValue: "No related documents in this scope — switch to All volumes to search the whole index.")
        }
    }

    // MARK: Tuning

    /// The scope picker (when the anchor has a volume) plus a collapsible per-axis weight panel.
    @ViewBuilder
    private var tuningBar: some View {
        VStack(spacing: 8) {
            if availableScopes.count > 1 {
                Picker(selection: $scope) {
                    ForEach(availableScopes, id: \.self) { option in
                        Text(scopeLabel(option)).tag(option)
                    }
                } label: {
                    Text(String(localized: "related.scope.label", defaultValue: "Scope"))
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }
            DisclosureGroup(String(localized: "related.weights.label", defaultValue: "Adjust weights")) {
                VStack(spacing: 6) {
                    ForEach(SimilarityAxis.allCases) { axis in
                        AxisWeightRow(
                            axis: axis,
                            value: Binding(get: { weights[axis] }, set: { weights[axis] = $0 }),
                            // Only this surface explains the semantic axis — see AxisWeightRow.caption.
                            caption: axisCaption(for: axis),
                            onCommit: {
                                persistedWeights = weights   // one write per drag, not per tick
                                weightReloadToken += 1       // re-rank once the drag settles
                            })
                    }
                    resetRow
                }
                .padding(.top, 4)
            }
            .font(.subheadline)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    /// "Reset to app defaults" — the global tier of the same affordance the per-project panel has
    /// carried since #377 (#1029).
    ///
    /// ## It CLEARS the key, it does not write defaults into it
    /// Writing `AxisWeights.default` would pin today's numbers as an explicit tuning and re-create
    /// #1021 for the next axis anyone adds: `rawValue` spells out every axis, and
    /// `effectiveWeights` only falls back to a default when the axis is ABSENT, so a written-out
    /// value is indistinguishable from a deliberate one. Removing the key makes the reader genuinely
    /// unconfigured, which is the state every future default change can reach.
    ///
    /// Reset returns EVERY axis, `semanticSimilarity` included — back to its deliberate
    /// experimental 0.0 (owner decision 2026-08-12). One meaning of "default"; the sliders visibly
    /// moving is the disclosure that the opt-in was switched off.
    @ViewBuilder
    private var resetRow: some View {
        HStack {
            Spacer()
            Button(String(localized: "related.weights.reset", defaultValue: "Reset to app defaults")) {
                UserDefaults.standard.removeObject(forKey: SettingsKeys.relatedAxisWeights)
                weights = .default          // re-seed the live sliders
                weightReloadToken += 1      // and re-rank against them
            }
            .buttonStyle(.borderless)
            .font(.caption)
            .disabled(UserDefaults.standard.object(forKey: SettingsKeys.relatedAxisWeights) == nil)
        }
    }

    /// What the semantic axis is, said where the reader actually meets it.
    ///
    /// **This axis was the only one nobody could learn about from its own surface.** Every other
    /// axis names itself adequately — "Shared people", "Close in date", "Archival provenance" — but
    /// "Semantically similar (experimental)" says nothing about what it matches on — and when this
    /// was written it also shipped at weight 0, so a reader who never dragged the slider never saw
    /// a single semantic result, while the only prose describing it lived in Settings ▸ Data &
    /// Recovery ▸ Semantic Match Feedback, a screen reached for an entirely different purpose. The
    /// app's most usable semantic feature was its least discoverable. **Half of that is now fixed
    /// from the other end**: the default was raised to 0.5 on 2026-09-10, so the results arrive
    /// whether or not the reader finds this caption — which makes the caption's job explaining what
    /// they are looking at, rather than persuading anyone to turn it on.
    ///
    /// Two states, because the useful sentence differs. At zero the reader needs to know what
    /// turning it on would buy and what it costs in confidence; above zero they need to know that
    /// their judgement of the results is the thing being collected.
    /// The per-axis explanatory caption, or `nil` for the axes that need none. The two
    /// experimental axes carry theirs where the slider is — the V-3 rule.
    private func axisCaption(for axis: SimilarityAxis) -> String? {
        switch axis {
        case .semanticSimilarity: return semanticAxisCaption
        case .lexicalSimilarity: return lexicalAxisCaption
        default: return nil
        }
    }

    /// The lexical axis's on-surface cost disclosure (W-17 §0.12): the query runs over
    /// the LOCAL index, so what it can find depends on what this device has indexed.
    private var lexicalAxisCaption: String {
        weights[.lexicalSimilarity] == 0
            ? String(localized: "related.weights.lexical.off",
                     defaultValue: "Off. Raise it to also match documents that reuse this one’s distinctive wording. Experimental; searches only the volumes indexed on this device, so results vary with your library.")
            : String(localized: "related.weights.lexical.on",
                     defaultValue: "Matches share this document’s distinctive wording. Searches only the volumes indexed on this device, so results vary with your library.")
    }

    private var semanticAxisCaption: String {
        weights[.semanticSimilarity] == 0
            ? String(localized: "related.weights.semantic.off.v2",
                     defaultValue: "Off. Raise it to also match documents whose meaning an AI model measured as alike, even when they share no words, citations, or archive. It’s experimental, and no one knows yet how well it works on nineteenth-century material.")
            : String(localized: "related.weights.semantic.on",
                     defaultValue: "Each match shows the distinctive words it shares with this document. If there are none, a percentage shows how close its meaning is. Consider providing feedback to say whether it helped. Those verdicts are how this axis gets judged.")
    }

    /// The scopes offered: this volume, this subseries (when it has more than one known member), all
    /// volumes. The anchor always has a volume, so the picker always offers at least volume + all.
    private var availableScopes: [NeighborScope] {
        let anchorVolumeId = request.anchorVolumeId
        var scopes: [NeighborScope] = [.volume(anchorVolumeId)]
        if let key = anchorSubseriesKey, subseriesMemberCount(key) > 1 {
            scopes.append(.subseries(key: key, anchorVolumeId: anchorVolumeId))
        }
        scopes.append(.allIndexed)
        return scopes
    }

    /// The anchor volume's non-empty subseries key, or `nil`.
    private var anchorSubseriesKey: String? {
        guard let key = appState.manifestStore.entry(forVolumeId: request.anchorVolumeId)?.subseries,
              !key.isEmpty else { return nil }
        return key
    }

    /// How many known volumes share a subseries key.
    private func subseriesMemberCount(_ key: String) -> Int {
        let entries = appState.manifestStore.catalogueEntries
        return entries.filter { $0.subseries == key }.count
    }

    /// The short segmented-control label for a scope.
    private func scopeLabel(_ scope: NeighborScope) -> String {
        switch scope {
        case .allIndexed: return String(localized: "related.scope.all", defaultValue: "All volumes")
        case .volume:     return String(localized: "related.scope.volume", defaultValue: "This volume")
        case .subseries:  return String(localized: "related.scope.subseries", defaultValue: "This subseries")
        }
    }

    // MARK: Beyond the library (S-3)

    /// How many off-index volumes the section names before it says "and N more". The list is a
    /// lead, not an inventory — a reader holding little of the corpus can clear the cut in dozens
    /// of volumes, and a section that printed all of them would bury the ranked rows above it.
    private static let offIndexVolumeDisplayLimit = 5

    /// What the semantic axis found in volumes this device does not hold (S-3).
    ///
    /// Two registers, because two different things are known. Where a volume's Tier-2 shard is
    /// already on this device the document is **named and scored** on the same cosine scale as the
    /// rows above (the owner approved that register for this surface on 2026-09-06; it is the one
    /// `SemanticUndownloadedRow` already ships in search). Everywhere else only the count and the
    /// volume are known — never the document — which is the ceiling CLAUDE.md sets for a
    /// cross-corpus index: how many, and which volumes, never what they are.
    @ViewBuilder
    private var offIndexSection: some View {
        if offIndexLeads.documentCount > 0 {
            Section {
                // **`isCapped` changes the claim, not the wording around it.** The scan stops at
                // `SemanticSimilarityGenerator.offIndexScanCap`, and when it stopped without
                // falling past the anchor's band the count is a floor, so the sentence says "At
                // least" where it would otherwise report a cap as a total.
                Text(RelatedDocumentsCounts.offIndexCaption(
                    documents: offIndexLeads.documentCount,
                    volumes: offIndexLeads.volumes.count,
                    isCapped: offIndexLeads.isCapped,
                    matchesAbove: !rows.isEmpty))
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(offIndexLeads.documents) { document in
                    let entry = appState.manifestStore.entry(forVolumeId: document.volumeID)
                    SemanticUndownloadedRow(
                        volumeID: document.volumeID,
                        documentID: document.documentID,
                        score: document.score,
                        volumeTitle: entry?.displayTitle ?? document.volumeID,
                        isDownloadable: entry?.downloadUrl != nil)
                }
                ForEach(offIndexLeads.volumes.prefix(Self.offIndexVolumeDisplayLimit)) { lead in
                    OffIndexVolumeRow(
                        lead: lead,
                        title: appState.manifestStore.entry(forVolumeId: lead.volumeID)?.displayTitle,
                        isDownloadable: appState.manifestStore
                            .entry(forVolumeId: lead.volumeID)?.downloadUrl != nil)
                }
                if offIndexLeads.volumes.count > Self.offIndexVolumeDisplayLimit {
                    Text(RelatedDocumentsCounts.offIndexMoreVolumes(
                        offIndexLeads.volumes.count - Self.offIndexVolumeDisplayLimit))
                        .font(.caption2).foregroundStyle(.secondary)
                }
            } header: {
                Label(String(localized: "related.offIndex.header",
                             defaultValue: "Beyond your library"),
                      systemImage: SemanticGlyph.feature)
            }
        }
    }

    // MARK: Rows

    /// One related-document row: header, volume + dateline, a context snippet, and the "why
    /// related" axis chips with their scores.
    @ViewBuilder
    private func rowLabel(_ row: RelatedDocumentRow) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(row.record.header.isEmpty ? row.documentId : row.record.header)
                .font(.body).lineLimit(2)
            HStack(spacing: 6) {
                Text(row.volumeId).font(.caption).foregroundStyle(.secondary)
                if let dateline = row.record.dateline, !dateline.isEmpty {
                    Text(verbatim: "·").font(.caption).foregroundStyle(.tertiary)
                    Text(dateline).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            // A leading excerpt (or on-device summary) so the reader can judge relevance without
            // opening the document (#362).
            if let snippet = row.snippet, !snippet.isEmpty {
                Text(snippet)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            WhyRelatedChips(chips: row.whyRelatedChips)
        }
        .padding(.vertical, 2)
    }

    /// Navigates to the tapped document (Browse tab on iOS; this window's provenance host on macOS
    /// via `AppState.openDocument(_:from: .tool(.relatedDocuments(request)))`), then invokes
    /// `onNavigate` (dismiss for the sheet, nothing for the window).
    private func open(_ row: RelatedDocumentRow) {
        let entry = DocumentBrowserEntry(
            documentId: row.documentId,
            volumeId: row.volumeId,
            header: row.record.header.isEmpty ? row.documentId : row.record.header)
        // #757 (L-41): the sheet reads in place, so the ranked list is still there on Back.
        if let onOpenInSheet {
            onOpenInSheet(entry)
            return
        }
        #if os(macOS)
        appState.openDocument(entry, from: .tool(.relatedDocuments(request)), using: openWindow)
        #else
        appState.openBrowseDocument(entry, from: sceneID)
        appState.openTab(.browse, from: sceneID)
        #endif
        onNavigate?()
    }
}

// MARK: - OffIndexVolumeRow

/// One volume beyond the reader's library, with how many of its documents cleared the anchor's
/// own band (S-3).
///
/// **It names no document, and that is the register rather than a limitation of the scan.** The
/// scan knows exactly which rows cleared the cut; what it cannot do is render them — their volume
/// has no `document_cache` row on this device, so there is no header, no dateline and no number to
/// show. Saying "14 documents in this volume" is the true statement available, and it is also the
/// one that answers the reader's actual question, which is whether to download it.
///
/// Sibling of `SemanticUndownloadedRow`, which is used in the same section for the volumes whose
/// Tier-2 shard *is* present; the two share the download affordance and the caption voice.
private struct OffIndexVolumeRow: View {

    /// The volume and its count.
    let lead: SemanticOffIndexLeads.VolumeLead
    /// The volume's shown title (`displayTitle`), or `nil` for a volume the manifest does not carry.
    let title: String?
    /// Whether the manifest carries a download URL (side-loaded volumes do not).
    let isDownloadable: Bool

    @Environment(AppState.self) private var appState
    /// Local queued-state so the button reads "queued" after the tap — `SemanticUndownloadedRow`'s
    /// pattern, so the two rows in one section behave identically.
    @State private var downloadQueued = false

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title ?? lead.volumeID)
                .font(.callout)
                .multilineTextAlignment(.leading)
            HStack(spacing: 12) {
                Text(RelatedDocumentsCounts.offIndexVolumeCount(lead.count))
                    .font(.caption).foregroundStyle(.secondary)
                if downloadQueued {
                    Text(String(localized: "related.offIndex.downloadQueued",
                                defaultValue: "Download queued"))
                        .font(.caption).foregroundStyle(.secondary)
                } else if isDownloadable {
                    Button {
                        queueDownload()
                    } label: {
                        Text(String(localized: "related.offIndex.download",
                                    defaultValue: "Download Volume"))
                            .font(.caption)
                    }
                    .buttonStyle(.bordered)
                    .disabled(!appState.isOnline)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func queueDownload() {
        guard let entry = appState.manifestStore.entry(forVolumeId: lead.volumeID),
              let downloadManager = appState.downloadManager else { return }
        downloadQueued = true
        Task { await downloadManager.enqueueDownload(entry) }
    }
}

// MARK: - WhyRelatedChips

/// The chips under a related document that name the axes that put it there, strongest first — the "why related"
/// affordance (#362).
///
/// Generator axes state their **evidence** and scorer axes state their **score**, because a
/// generator score is normalised by that anchor's own strongest candidate and so is not a
/// quantity worth printing: archival provenance emits a constant, so its chip read exactly
/// "100%" on every row it ever rendered, and an identical single citation read "100%" beside a
/// lone partner but as little as "21%" beside a 48×-cited one. See ``WhyRelatedChip``.
///
/// A chip that doesn't fit beside the others goes on the next line (L165, the owner's answer 732). Until L165 they
/// shared one line whatever its width. On an iPhone 17 the archival chip, the widest, lost the count it's there to
/// give: "Lot 66…" for "Lot 66 D 204 · 1 of 61". At the largest text size every chip lost all its words, and seven of
/// them made the row wider than the screen, so its heading was cut at both edges. At an accessibility text size each
/// chip now has a line of its own, and wraps on it.
///
/// Version history:
///   1.0 — 2026-12-22 (plan of record row L165; the owner's answer 732): moved here from `RelatedDocumentsContent`,
///         on as many lines as the chips need
struct WhyRelatedChips: View {

    /// The chips, as `RelatedDocumentRow.whyRelatedChips` orders them.
    let chips: [(axis: SimilarityAxis, chip: WhyRelatedChip)]

    /// The reader's text size: at an accessibility size each chip has a line of its own.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let stacked = dynamicTypeSize.isAccessibilitySize
        let layout = stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
            : AnyLayout(FlowLayout(spacing: 8))
        if !chips.isEmpty {
            layout {
                ForEach(chips, id: \.axis) { axis, chip in
                    // One computed string drives both the visible chip and the a11y label, so they
                    // can never disagree. The words are `WhyRelatedChip.displayText` (#1586).
                    let display = chip.displayText()
                    HStack(alignment: stacked ? .firstTextBaseline : .center, spacing: 2) {
                        Image(systemName: axis.systemImage)
                        Text(display).monospacedDigit()
                            .lineLimit(stacked ? nil : 1)
                            .truncationMode(Self.keepsItsEnd(chip) ? .middle : .tail)
                    }
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text("\(axis.displayName), \(display)"))
                }
            }
        }
    }

    /// Whether a chip wider than the row is cut in its middle, which keeps its end: the archival chip's count, which
    /// follows a container's name of any length.
    ///
    /// - Parameter chip: The chip.
    static func keepsItsEnd(_ chip: WhyRelatedChip) -> Bool {
        if case .cohort = chip { return true }
        return false
    }
}

// MARK: - RelatedDocumentsSheet

/// The iOS sheet presentation of find-related — the shared content core wrapped in a
/// `NavigationStack` with a Done button. Presented where windows are unavailable (iPhone, iPads
/// without Stage Manager); where they exist, callers open `RelatedDocumentsWindowView` instead.
///
/// Version history:
///   1.0 — #308 Phase 2b: initial implementation
struct RelatedDocumentsSheet: View {

    /// Shared app state.
    let appState: AppState
    /// The query to present.
    let request: RelatedDocumentsRequest

    @Environment(\.dismiss) private var dismiss

    /// Documents opened from the ranked list, pushed INSIDE this sheet (#757 / audit L-41).
    @State private var navigationPath: [DocumentBrowserEntry] = []

    var body: some View {
        NavigationStack(path: $navigationPath) {
            listContent
                .navigationTitle(String(localized: "related.title", defaultValue: "Related Documents"))
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(String(localized: "common.done", defaultValue: "Done")) { dismiss() }
                    }
                }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 420)
        #endif
    }

    /// The ranked list, and — on iOS — the in-sheet reader it pushes into (#757 / audit L-41).
    ///
    /// The row used to hand the document to the Browse tab and then `dismiss()`, so stepping through
    /// a ranked work list meant re-opening the sheet after every document, re-running the query and
    /// re-scrolling from the top; Back landed in the Browse stack, not the list. The *window*
    /// presentation keeps its list alive (`onNavigate: nil`) — only this iPhone fallback threw it
    /// away.
    ///
    /// Simply dropping the dismiss would be #750's H-5 defect: the document lands invisibly beneath
    /// the still-presented sheet. Pushing inside the sheet is the shape Chronology, Citation Lookup
    /// and the graph sheet already use. Extracted into its own builder because a `#if` inside the
    /// body detaches the trailing modifier chain.
    ///
    /// macOS keeps the old routing: `DocumentView` is an iOS type, and there this sheet is only a
    /// fallback for a window that already preserves its list.
    @ViewBuilder
    private var listContent: some View {
        #if os(iOS)
        RelatedDocumentsContent(appState: appState, request: request,
                                onOpenInSheet: { navigationPath.append($0) })
            .navigationDestination(for: DocumentBrowserEntry.self) { entry in
                DocumentView(entry: entry, onNavigateToDocument: pushInSheet)
            }
        #else
        RelatedDocumentsContent(appState: appState, request: request, onNavigate: { dismiss() })
        #endif
    }

    /// Follows a cross-reference or page-turn inside this sheet, honouring #751's push/replace.
    private func pushInSheet(_ entry: DocumentBrowserEntry, _ jump: DocumentJump) {
        jump.apply(to: &navigationPath, appending: entry)
    }
}

// MARK: - RelatedDocumentsWindowView

/// The macOS (and iPad Stage Manager) window presentation of find-related: the shared content core
/// under window chrome. A window, not a sheet, because the ranked list is a work list the researcher
/// steps through — a row tap hands the document to the main window and this window stays open beside
/// it, exactly like the Archival Neighbors window (design §6.3, the C2/#317 value-based pattern).
///
/// Version history:
///   1.0 — #308 Phase 2b: initial implementation
///   1.1 — 2026-12-30 (row L196; the owner's answers 946 and 1036): comes back at the scope and the weights the reader left it
///          with, where it came back at the ones it had been opened with
struct RelatedDocumentsWindowView: View {

    /// The restorable query this window presents.
    let request: RelatedDocumentsRequest

    /// The scope and the weights, once the reader has changed either here. The window's own value stays as it was: it's what
    /// finds this window when the document's Related Documents are asked for again (#357).
    @SceneStorage("frus.relatedDocuments.asLeft") private var asLeft: KeptByWindow<RelatedDocumentsAsLeft>?

    @Environment(AppState.self) private var appState

    var body: some View {
        #if os(iOS)
        // `.auxWindowOrigin` republishes the launching window's scene so a row-tap document routes
        // back to it (#338 aux-window origin).
        NavigationStack { content }
            .auxWindowOrigin(appState)
        #else
        content
        #endif
    }

    /// The shared content core under its title chrome, container-agnostic. The window stays open on a
    /// row tap (`onNavigate: nil`).
    private var content: some View {
        RelatedDocumentsContent(appState: appState, request: request, asLeft: asLeft?.value, onNavigate: nil,
                                onTuned: { asLeft = KeptByWindow($0) })
            .navigationTitle(String(localized: "related.title", defaultValue: "Related Documents"))
            #if os(macOS)
            .frame(minWidth: 480, minHeight: 420)
            #endif
    }
}
