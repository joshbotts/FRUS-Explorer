// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - RelatedDocumentsRanker

/// The **pure** scoring core of the find-related model: given each generator's raw candidate
/// strengths and each scorer's `[0, 1]` scores, it normalises the generator axes, computes the
/// user-weighted total per candidate, and returns the ranked, limited rows. No I/O — every input
/// is a plain value, so the ranking logic is unit-testable without a live index (`RelatedDocumentsEngine`
/// does the fetching, from its host's `RelatedDocumentsDependencies`, and hands the results here).
///
/// Version history:
///   1.0 — #308 Phase 2: initial implementation
///   1.1 — 2026-11-08: FRUS Explorer Light's S23a — FRUSCoreKit's, and public
public enum RelatedDocumentsRanker {

    /// Ranks the candidate universe.
    ///
    /// - Parameters:
    ///   - anchor: The seed document, excluded from the results.
    ///   - generatorStrengths: Per generator axis, its produced candidates' **raw** strengths.
    ///     Normalised to `[0, 1]` per axis (by the axis's own max) before scoring, so one axis's
    ///     scale never dominates another's.
    ///
    ///     The normalisation is **per query and anchor-relative**: a generator axis score means
    ///     "fraction of the strongest evidence *this anchor* has on this axis", and is deliberately
    ///     not comparable across anchors. The corollary is worth stating plainly, because it is the
    ///     axis's most surprising behaviour: an axis producing exactly one candidate always reads
    ///     1.0, however weak that evidence is. Measured on the owner's index, 48,901 of 88,940
    ///     cross-referenced anchors (**54.98%**) have exactly one candidate.
    ///
    ///     Scorer axes are already absolute `[0, 1]` and are used raw.
    ///   - scorerScores: Per scorer axis, its already-`[0, 1]` scores over the candidate universe.
    ///   - records: Display record per candidate; a candidate without one is dropped (it can't render).
    ///   - weights: The user's per-axis weights. Axes at weight 0 contribute nothing.
    ///   - limit: Maximum rows returned.
    /// - Returns: `rows` sorted by total proximity descending, ties broken by composite key ascending
    ///   (a strict total order for real corpus keys — volume/document ids never contain `/` — so the
    ///   result is fully deterministic regardless of set-iteration order), truncated to `limit`; and
    ///   `rankableCount`, the number of candidates that scored above 0 *before* the limit (the honest
    ///   denominator for an "N more" overflow hint — not the raw candidate count, which includes
    ///   record-less and zero-total drops).
    public static func rank(
        anchor: DocumentKey,
        generatorStrengths: [SimilarityAxis: [DocumentKey: Double]],
        scorerScores: [SimilarityAxis: [DocumentKey: Double]],
        records: [DocumentKey: CandidateRecord],
        weights: AxisWeights,
        limit: Int
    ) -> (rows: [RelatedDocumentRow], rankableCount: Int) {
        // 1. The candidate universe is the union of the generators' outputs, minus the anchor.
        var universe = Set<DocumentKey>()
        for (_, strengths) in generatorStrengths { universe.formUnion(strengths.keys) }
        universe.remove(anchor)
        guard !universe.isEmpty else { return ([], 0) }

        // 2. Normalise each generator axis's raw strengths to [0, 1] by that axis's own max —
        //    EXCEPT an axis that already produces an absolute similarity, which is clamped instead.
        //    #643: max-normalisation is right for a count and destructive for a cosine, because it
        //    hands a document's only semantic neighbour a 1.0 no matter how unlike it actually is.
        var generatorNormalised: [SimilarityAxis: [DocumentKey: Double]] = [:]
        for (axis, strengths) in generatorStrengths {
            if axis.isSelfNormalising {
                // Clamped, not passed through: a similarity below zero is not evidence of
                // relatedness, and float reconstruction can land a hair above one.
                generatorNormalised[axis] = strengths.mapValues { min(1.0, max(0.0, $0)) }
                continue
            }
            let maxStrength = strengths.values.max() ?? 0
            guard maxStrength > 0 else { continue }
            generatorNormalised[axis] = strengths.mapValues { $0 / maxStrength }
        }

        // 3. Weighted-sum each candidate; keep only nonzero contributions in the breakdown.
        var rows: [RelatedDocumentRow] = []
        rows.reserveCapacity(universe.count)
        for key in universe {
            guard let record = records[key] else { continue }   // can't render without a display row
            var axisScores: [SimilarityAxis: Double] = [:]
            var total = 0.0
            for axis in SimilarityAxis.allCases {
                let weight = weights[axis]
                guard weight > 0 else { continue }
                let score = axis.isGenerator
                    ? (generatorNormalised[axis]?[key] ?? 0)
                    : (scorerScores[axis]?[key] ?? 0)
                guard score > 0 else { continue }
                axisScores[axis] = score
                total += weight * score
            }
            guard total > 0 else { continue }
            rows.append(RelatedDocumentRow(key: key, record: record, totalScore: total, axisScores: axisScores))
        }

        // 4. Rank (deterministic total-order tie-break); report the pre-limit rankable count.
        rows.sort { lhs, rhs in
            lhs.totalScore != rhs.totalScore
                ? lhs.totalScore > rhs.totalScore
                : lhs.key.compositeString < rhs.key.compositeString
        }
        return (Array(rows.prefix(max(0, limit))), rows.count)
    }
}

// MARK: - RelatedDocumentsEngine

/// Orchestrates the find-related fetch: runs the generators to build the bounded candidate
/// universe (and a display-record cache), runs the enabled scorers over it, then hands everything
/// to the pure `RelatedDocumentsRanker`.
///
/// All the heavy work is bounded: the generators are `O(neighbours)` keyed lookups and the scorers
/// batch-extract signatures over the candidate set (chunked `IN`), never per-candidate SQL. Runs on
/// the main actor (it reads its host's `RelatedDocumentsDependencies` there, as it read the app's
/// `AppState`); the SQLite work happens inside the awaited actor calls, off the main thread.
///
/// Version history:
///   1.0 — #308 Phase 2: archival generator + date/subseries/persons scorers; the shared-subjects
///          scorer is inert until the Phase 3 data drop
///   1.1 — #308 Phase 2b: cross-reference generator (direct citation) added to the generator set
///   1.2 — 2026-11-08: FRUS Explorer Light's S23a — FRUSCoreKit's: the generators and scorers read
///          the host's `RelatedDocumentsDependencies` where they read `AppState`, the semantic axis
///          runs only for a host that gives one, and the app's `rank(…, appState:)` passes its own
///          (`RelatedDocumentsEngine+App.swift`)
///   1.3 — 2026-11-22: FRUS Explorer Light (#1907) — `rank` takes a `userSource`, where the shown
///          rows' lines read a document's summary (`IndexingPipeline.documentSnippets(forKeys:maxLength:userSource:)`),
///          for a host that keeps each reader's writing apart from the index it serves; the default,
///          `.index`, reads it from the index by the statement the fetch has always run, so the app's
///          calls are unchanged
///   1.4 — row L172 (the owner's answer 747): ``anchorYears(of:in:)``, the years of a caller's several anchors
///   1.5 — 2026-12-30 (row L210): the result names the axes that couldn't be read (`RelatedDocumentsResult.unreadAxes`),
///          where one that failed gave nothing and nobody was told
public enum RelatedDocumentsEngine {

    /// The bounded candidate producers. Archival is listed first, so on a key a candidate is produced
    /// by both, its (equivalent, `document_cache`-sourced) record wins the engine's first-generator
    /// merge. `@MainActor` because the generators conform to the main-actor-isolated `SimilarityGenerator`.
    @MainActor static let generators: [any SimilarityGenerator] = [
        ArchivalProvenanceGenerator(),
        CrossReferenceGenerator(),
        // Listed last: on a key produced by several generators the FIRST one's record wins the
        // engine's merge, and this generator's records come from the same `document_cache` rows as
        // the others', so ordering changes nothing except which equivalent copy is kept.
        SemanticSimilarityGenerator(),
        // Same record-merge argument as the semantic axis above (W-17 session 2); both skip
        // generation entirely at weight 0 — which since 2026-09-10 is a value the reader has to
        // choose for the semantic axis, rather than the one it ships at.
        LexicalSimilarityGenerator(),
    ]

    /// The rankers over the generated candidates.
    @MainActor static let scorers: [any SimilarityScorer] = [
        DateProximityScorer(),
        SubseriesScorer(),
        SharedPersonScorer(),
        SharedSubjectScorer(),
    ]

    /// The minimum candidate pool each generator fetches, regardless of the display `limit`. Scoring
    /// re-ranks the pool, so it must be *larger* than the display limit for the scorers to surface a
    /// document a generator ranked low — otherwise the top-`limit` after scoring is just the generator's
    /// own first `limit` reordered. The engine fetches `max(displayLimit, candidatePoolFloor)`.
    static let candidatePoolFloor = 120

    /// The year of each of `anchors`, from the index's date for it: the `anchorYear` a caller that ranks several documents
    /// passes with each, read for all of them at once (row L172).
    ///
    /// The archival axis needs it. A decimal file's number was given again in later filing periods, with another meaning
    /// after 1950, and a number that says no year is told apart by its document's. Without one the axis matches the number
    /// alone: `frus1941v01` d877, of May 1941, is filed 611.61/27b, and the 137 other documents of the series under 611.61
    /// date from 1950 to 1963. *Suggested Next* passed no year until then, where Related Documents reads its anchor's.
    ///
    /// - Parameters:
    ///   - anchors: The documents to be ranked from.
    ///   - pipeline: The index they are in.
    /// - Returns: Their years. A document the index gives no date is absent, and ranks as it did, on the number alone: none
    ///   of the series' 112,763 documents filed under a decimal number with no year in it, on 2026-12-22. So do all of them
    ///   where the dates can't be read, which goes in the log.
    public static func anchorYears(of anchors: [DocumentKey], in pipeline: IndexingPipeline?) async -> [DocumentKey: Int] {
        guard let pipeline, !anchors.isEmpty else { return [:] }
        let dates: [String: String]
        do {
            dates = try await pipeline.documentDates(for: anchors.map(\.tuple))
        } catch {
            FailureCause.note(error, "Reading the years of documents to rank from")
            return [:]
        }
        return Dictionary(anchors.compactMap { anchor in
            dates[anchor.compositeString].flatMap { Int($0.prefix(4)) }.map { (anchor, $0) }
        }, uniquingKeysWith: { year, _ in year })
    }

    /// Computes the ranked related documents for an anchor.
    ///
    /// - Parameters:
    ///   - anchor: The seed document.
    ///   - anchorYear: The seed's coverage year, if known, threaded to date-sensitive generators
    ///     (``anchorYears(of:in:)`` reads it for several).
    ///   - weights: The user's per-axis tuning. A scorer whose axis weight is 0 is skipped entirely
    ///     (its query never runs).
    ///   - scopeVolumeIds: The volume set to restrict candidates to (`nil` = all indexed).
    ///   - limit: Maximum rows.
    ///   - includeSnippets: Whether to fetch each shown row's line (`RelatedDocumentRow.snippet`).
    ///     Background callers that never read it pass `false`.
    ///   - userSource: Where a shown row's line reads the document's summary, which it prefers to the
    ///     document's own text: the index's own `summary_text`, as the app reads it (the default), or
    ///     one user's row of `user_search` in a store attached to the index
    ///     (`SearchUserSource.attachedStore(userId:)`), as a host that keeps each reader's writing
    ///     apart from the index it serves reads it (`IndexingPipeline.documentSnippets(forKeys:maxLength:userSource:)`).
    ///     Only the lines read it, so with `includeSnippets: false` it changes nothing. A read that
    ///     fails, as one of an attached store the index does not have, leaves the rows without lines.
    ///   - includeOffIndexLeads: Whether to run the S-3 off-index scan. Background callers pass
    ///     `false` for the same reason they pass `includeSnippets: false` — the scan is a full
    ///     corpus Hamming pass whose only consumer is a section on screen.
    ///   - dependencies: The live index, the stores and the semantic axis, from the host; the app's
    ///     are `RelatedDocumentsDependencies(appState:)`.
    /// - Returns: The ranked result. An axis that couldn't be read contributes nothing, and the others still do: it is
    ///   never thrown to the caller, and ``RelatedDocumentsResult/unreadAxes`` names it. With no index open, every axis
    ///   that these weights ask is unread.
    @MainActor
    public static func rank(
        anchor: DocumentKey,
        anchorYear: Int?,
        weights: AxisWeights,
        scopeVolumeIds: Set<String>?,
        limit: Int,
        includeSnippets: Bool = true,
        userSource: SearchUserSource = .index,
        includeOffIndexLeads: Bool = true,
        dependencies: RelatedDocumentsDependencies
    ) async -> RelatedDocumentsResult {
        guard dependencies.indexingPipeline != nil else {
            return RelatedDocumentsResult(rows: [], totalBeforeLimit: 0, unreadAxes: Set(
                generators.map(\.axis).filter { Self.runsGenerator($0, at: weights) }))
        }
        var unread = Set<SimilarityAxis>()

        // Fetch a candidate pool at least as deep as the display limit (and never below the floor),
        // so the scorers re-rank a pool larger than what's shown rather than just reordering the
        // generator's own first `limit`.
        let candidateFetchLimit = max(limit, Self.candidatePoolFloor)

        // Generators → per-axis raw strengths + a shared display-record cache.
        var generatorStrengths: [SimilarityAxis: [DocumentKey: Double]] = [:]
        var generatorEvidence: [SimilarityAxis: [DocumentKey: Int]] = [:]
        var generatorEvidenceLabel: [SimilarityAxis: [DocumentKey: String]] = [:]
        var records: [DocumentKey: CandidateRecord] = [:]
        // #645: the largest reported pool that was actually cut. The axes overlap, so summing
        // would double-count; the largest is the one whose truncation bounds what a scorer could
        // have surfaced at all.
        var poolCutFrom: Int?
        for generator in generators
        where Self.runsGenerator(generator.axis, at: weights) {
            let pool: GeneratedPool
            do {
                pool = try await generator.candidates(
                    for: anchor, anchorYear: anchorYear, limit: candidateFetchLimit,
                    scopeVolumeIds: scopeVolumeIds, dependencies: dependencies)
            } catch {
                pool = .empty
                Self.note(error, on: generator.axis, in: &unread)
            }
            let produced = pool.candidates
            poolCutFrom = Self.absorbing(pool, into: poolCutFrom)
            var strengths: [DocumentKey: Double] = [:]
            var evidence: [DocumentKey: Int] = [:]
            var evidenceLabel: [DocumentKey: String] = [:]
            for candidate in produced where candidate.key != anchor {
                strengths[candidate.key] = max(strengths[candidate.key] ?? 0, candidate.strength)
                // Merged with `max`, exactly as the strength is, so the two cannot disagree about
                // which of two duplicate candidates won.
                if let count = candidate.evidenceCount {
                    evidence[candidate.key] = max(evidence[candidate.key] ?? 0, count)
                }
                if let label = candidate.evidenceLabel, evidenceLabel[candidate.key] == nil {
                    evidenceLabel[candidate.key] = label
                }
                if records[candidate.key] == nil { records[candidate.key] = candidate.record }
            }
            generatorStrengths[generator.axis] = strengths
            generatorEvidence[generator.axis] = evidence
            generatorEvidenceLabel[generator.axis] = evidenceLabel
        }

        // S-3: what the semantic axis sees BEYOND the reader's library, on the same opt-in gate
        // the axis itself uses. Computed before the early return below, and deliberately so: an
        // anchor with no on-index neighbours at all is exactly the reader this section is for.
        let offIndexLeads: SemanticOffIndexLeads
        if Self.runsOffIndexScan(includeOffIndexLeads: includeOffIndexLeads, weights: weights) {
            offIndexLeads = await SemanticSimilarityGenerator.offIndexSection(
                for: anchor, limit: candidateFetchLimit,
                scopeVolumeIds: scopeVolumeIds, dependencies: dependencies)
        } else {
            offIndexLeads = .none
        }

        // S-1: give the semantic axis the candidates the OTHER generators produced.
        //
        // Without this the axis scores only its own vended neighbours, and every other candidate
        // reads `?? 0` below however near it is — a discontinuity at the axis's own rank `limit`,
        // invisible while the axis shipped at weight 0 and in every ranking since D-D raised the
        // default to 0.5. The floor is the axis's own weakest vended neighbour, for the reason
        // `SemanticSimilarityGenerator.reScore` measures: a fixed cutoff cannot work when the
        // anchor's own band runs 0.543 to 0.836 across anchors while chance sits at 0.472.
        //
        // `applyReScore` owns the fold — the `max` merge and the evidence chip a re-scored row
        // needs in order to explain its own position.
        if Self.runsGenerator(.semanticSimilarity, at: weights),
           let vended = generatorStrengths[.semanticSimilarity],
           let semantic = dependencies.semantic,
           let plan = SemanticSimilarityGenerator.rescorePlan(
               vended: vended,
               allCandidates: Set(generatorStrengths.values.flatMap(\.keys)),
               anchor: anchor) {
            let rescored = await semantic.reScore(
                anchor: anchor, candidates: plan.targets, floor: plan.floor)
            let folded = SemanticSimilarityGenerator.applyReScore(
                rescored, strengths: vended,
                labels: generatorEvidenceLabel[.semanticSimilarity] ?? [:])
            generatorStrengths[.semanticSimilarity] = folded.strengths
            generatorEvidenceLabel[.semanticSimilarity] = folded.labels
        }

        let candidateKeys = Array(Set(generatorStrengths.values.flatMap(\.keys)).subtracting([anchor]))
        guard !candidateKeys.isEmpty else {
            return RelatedDocumentsResult(rows: [], totalBeforeLimit: 0, offIndexLeads: offIndexLeads, unreadAxes: unread)
        }

        // Scorers over the bounded candidate set — skip any axis the user zeroed (its query is work
        // the ranker would discard anyway).
        var scorerScores: [SimilarityAxis: [DocumentKey: Double]] = [:]
        for scorer in scorers where weights[scorer.axis] > 0 {
            do {
                scorerScores[scorer.axis] = try await scorer.scores(
                    anchor: anchor, candidates: candidateKeys, dependencies: dependencies)
            } catch {
                Self.note(error, on: scorer.axis, in: &unread)
            }
        }

        let ranked = RelatedDocumentsRanker.rank(
            anchor: anchor,
            generatorStrengths: generatorStrengths,
            scorerScores: scorerScores,
            records: records,
            weights: weights,
            limit: limit)

        // Fetch a context snippet for the SHOWN rows only (already limited — a bounded batch, not
        // the candidate universe) so the researcher can judge relevance without opening each (#362).
        // Background callers that never read `.snippet` (e.g. the Project Leads aggregator, #377
        // Phase 3, which runs this up to `seedCap` times per recompute) pass `includeSnippets: false`
        // to skip the batched extraction entirely.
        // Evidence counts are attached AFTER ranking, in the same place and for the same reason as
        // the snippet fill below: `RelatedDocumentsRanker.rank` stays a pure function of its
        // inputs, so nothing here can move a row.
        var rows = ranked.rows
        for index in rows.indices {
            var evidence: [SimilarityAxis: Int] = [:]
            var labels: [SimilarityAxis: String] = [:]
            for axis in rows[index].axisScores.keys {
                if let count = generatorEvidence[axis]?[rows[index].key] { evidence[axis] = count }
                if let label = generatorEvidenceLabel[axis]?[rows[index].key] { labels[axis] = label }
            }
            rows[index].axisEvidence = evidence
            rows[index].axisEvidenceLabel = labels
        }

        if includeSnippets, let pipeline = dependencies.indexingPipeline, !rows.isEmpty {
            let keys = rows.map { (volumeId: $0.volumeId, documentId: $0.documentId) }
            // The summaries are read where the host keeps them (#1907); from the index, the default,
            // by the statement this fetch ran before it took a source.
            do {
                let snippets = try await pipeline.documentSnippets(forKeys: keys, userSource: userSource)
                for i in rows.indices { rows[i].snippet = snippets[rows[i].key.compositeString] }
            } catch {
                // A row stands without its line.
                FailureCause.note(error, "Reading the lines of related documents")
            }
        }
        return RelatedDocumentsResult(rows: rows, totalBeforeLimit: ranked.rankableCount,
                                      poolCutFrom: poolCutFrom, offIndexLeads: offIndexLeads, unreadAxes: unread)
    }

    /// Notes that `axis` couldn't be read, in `unread` and in the log. A ranking that was stopped, since a newer one took its
    /// place, wasn't refused anything, and is left out of both.
    private static func note(_ error: any Error, on axis: SimilarityAxis, in unread: inout Set<SimilarityAxis>) {
        guard !(error is CancellationError) else { return }
        unread.insert(axis)
        FailureCause.note(error, "Finding related documents", during: axis.rawValue)
    }

    /// Folds one generator's pool into the running "largest cut" (#645).
    ///
    /// Extracted from `rank`'s generator loop so the rule can be tested against the real
    /// implementation rather than pinned by reading the source. A mutation sweep is what asked
    /// for it: deleting the `isTruncated` guard survived every test, and it should not have —
    /// without the guard a pool that returned **everything** contributes its total, and since
    /// `totalBeforeLimit` counts only what stayed rankable after scoring, that total can exceed
    /// it and light the disclosure on an anchor whose neighbours all fit.
    ///
    /// Two rules, both load-bearing:
    /// - **Only a truncated pool contributes.** `nil` means the generator did not count, which is
    ///   neither "none" nor "no truncation"; a complete pool has nothing to disclose.
    /// - **`max`, not sum.** The axes overlap, so adding their totals double-counts every
    ///   document two generators both produced. The largest is the one whose truncation actually
    ///   bounds what a scorer could have surfaced.
    nonisolated static func absorbing(_ pool: GeneratedPool, into existing: Int?) -> Int? {
        guard pool.isTruncated, let total = pool.availableTotal else { return existing }
        return max(existing ?? 0, total)
    }

    /// Whether a generator runs at these weights.
    ///
    /// **Extracted for exactly the reason `absorbing(_:into:)` above was**: so the rule can be
    /// driven by a test rather than pinned by reading the source. `SemanticAxisTests.engineWiring`
    /// used to assert that this FILE CONTAINED the literal
    /// `where !generator.axis.skipsGenerationAtZeroWeight` — a future stage could have bypassed the
    /// gate entirely while that string stayed in the file and the test stayed green.
    ///
    /// The rule is the experimental-axis contract. An axis that skips generation at zero weight
    /// must not run for a reader who never raised it: its candidates would change the default
    /// results of every existing user for a feature nobody opted into, and for the semantic axis it
    /// would also spend their bandwidth — `AppState`'s exemption of `.readerAskedForSemantics` from
    /// the #926 auto-download switch is justified *by this gate*, so bypassing it here silently
    /// falsifies the consent argument made over there.
    ///
    /// - Parameters:
    ///   - axis: The generator's axis.
    ///   - weights: The reader's tuning.
    /// - Returns: `true` when the generator should run.
    nonisolated static func runsGenerator(_ axis: SimilarityAxis, at weights: AxisWeights) -> Bool {
        !axis.skipsGenerationAtZeroWeight || weights[axis] > 0
    }

    /// Whether the S-3 off-index scan runs.
    ///
    /// Two conditions, each load-bearing on its own. A background caller opts out because the scan
    /// is a full corpus Hamming pass whose only consumer is a section on screen; and the semantic
    /// weight gates it for the same consent reason `runsGenerator` gives, since the section is that
    /// axis's output by another route.
    ///
    /// - Parameters:
    ///   - includeOffIndexLeads: The caller's opt-in.
    ///   - weights: The reader's tuning.
    /// - Returns: `true` when the scan should run.
    nonisolated static func runsOffIndexScan(
        includeOffIndexLeads: Bool, weights: AxisWeights
    ) -> Bool {
        includeOffIndexLeads && weights[.semanticSimilarity] > 0
    }
}
