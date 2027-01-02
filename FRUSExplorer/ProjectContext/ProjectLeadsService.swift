// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import OSLog
import SwiftData

// MARK: - ProjectLeadsService

/// Computes and persists a project's discovery **leads** (#377 Phase 3): documents related to
/// the project's seed that it hasn't engaged yet.
///
/// The seed is the project's **deliberately engaged documents** — its collection documents plus
/// the documents it has research notes on (both are intentional, in-scope engagement). Visited
/// documents are **excluded**: an opened-but-never-tagged/noted/collected document is as likely to
/// have been found irrelevant as relevant, so it would add noise, not signal (owner decision — the
/// engaged set still tracks visits for the "already seen" search filter and the recent-activity
/// log). For each seed the multi-axis related-document engine (#308) is run, the rankings are
/// aggregated across the seed (`ProjectLeadsAggregator`), and the top leads are upserted as
/// `ProjectLeadEntry` records — preserving each lead's `firstSurfacedAt` (the "new since you last
/// looked" anchor) and any `dismissed` flag.
///
/// **The leads sync, and each device ranks over its own index alone.** So a recompute takes away only what this
/// device could judge (``Looked``), and never a lead that the researcher dismissed (row L210; the owner's answer 1068:
/// "Mend both"). Until then a lead that wasn't found again was deleted whatever the reason, dismissed or not: an index that
/// couldn't be read emptied the list on every device, and so did a phone without the project's volumes, each time the
/// project was opened there.
///
/// `@MainActor` because the engine reads `AppState`; its work is bounded and `async`, so it
/// yields between per-seed ranks rather than blocking the UI. Callers should debounce it and
/// re-run when the project's collections or noted documents change.
@MainActor
enum ProjectLeadsService {

    /// Maximum seed documents ranked per recompute (bounds cost on a large collection).
    static let seedCap = 40
    /// Related documents fetched per seed before aggregation.
    static let perSeedRelatedLimit = 30
    /// Maximum leads persisted per project.
    static let leadLimit = 24

    /// The `@AppStorage` key of the global related-documents weight preference (shared with
    /// the document-view Related panel).
    /// The global tuning's key. Aliases ``SettingsKeys/relatedAxisWeights`` rather than
    /// respelling it — the literal was written out in four places before #1029.
    static let globalWeightsKey = SettingsKeys.relatedAxisWeights

    /// The effective lead axis weights for a project (#377 Phase 3): its own per-project
    /// tuning if set, else the researcher's global related-documents preference, else the app
    /// default — always overlaid onto the current defaults so a newly-added axis inherits its
    /// default weight rather than an implicit 0.
    ///
    /// Since #1021 that overlay is **belt and braces**: `AxisWeights.init?(rawValue:)` already
    /// refills absent axes at the persistence boundary, so `base.weights[axis]` is never nil here.
    /// It is kept because this is also the path for a project string, and because the overlay
    /// costs nothing and states the intent locally. Before #1021 it was the intent and never the
    /// behaviour — the serializer wrote every axis, so the `??` could not fire, which is how a
    /// stale `sharedSubjects:0.0` survived a default change that was supposed to reach everyone.
    static func effectiveWeights(for project: Project?) -> AxisWeights {
        effectiveWeights(projectRaw: project?.leadAxisWeights)
    }

    /// The effective weights from a project's already-read raw weight string (the off-main path:
    /// `gatherSeed` reads `Project.leadAxisWeights` on a background context, then `recompute`
    /// resolves the weights on the main actor without re-touching the model). Same precedence and
    /// forward-compatible default merge as `effectiveWeights(for:)`.
    static func effectiveWeights(projectRaw: String?) -> AxisWeights {
        let stored = projectRaw ?? UserDefaults.standard.string(forKey: globalWeightsKey)
        let base = stored.flatMap { AxisWeights(rawValue: $0) } ?? .default
        var merged: [SimilarityAxis: Double] = [:]
        for axis in SimilarityAxis.allCases {
            merged[axis] = base.weights[axis] ?? axis.defaultWeight
        }
        return AxisWeights(weights: merged)
    }

    /// Gives `project` one weight, and leaves the others as they stand now, which another device may have changed since the page that
    /// shows the sliders was opened (L212). That page wrote all of them as it had drawn them.
    ///
    /// - Returns: Whether the project had another weight for that axis.
    static func setWeight(_ weight: Double, for axis: SimilarityAxis, of project: Project) -> Bool {
        var weights = effectiveWeights(for: project)
        guard weights[axis] != weight else { return false }
        weights[axis] = weight
        project.leadAxisWeights = weights.rawValue
        return true
    }

    /// The project's seed: the `"volumeId/documentId"` keys of its collection documents,
    /// de-duplicated and sorted. `nonisolated` so `gatherSeed` can run it on a background context
    /// off the main actor (the fetch pulls every collection and faults each one's `documentEntries`
    /// relationship — the Phase-2a lesson is to never do that synchronously in a UI path).
    nonisolated static func collectionSeedKeys(forProject projectId: UUID, in context: ModelContext) -> [String] {
        let collections = ((try? context.fetch(FetchDescriptor<Collection>())) ?? [])
            .filter { $0.projectIds.contains(projectId) }
        var keys = Set<String>()
        for collection in collections {
            for entry in collection.documentEntries ?? []
            where entry.kind == CollectionEntryKind.document.rawValue
                && !entry.volumeId.isEmpty && !entry.documentId.isEmpty {
                keys.insert("\(entry.volumeId)/\(entry.documentId)")
            }
        }
        return keys.sorted()
    }

    /// The project's noted-document seed: the `"volumeId/documentId"` keys of the documents that
    /// have a research note tagged to this project, de-duplicated and sorted. A note is a deliberate,
    /// in-scope engagement (unlike a mere visit), so noted documents anchor suggestions alongside
    /// collection documents. `nonisolated` so `gatherSeed` can run it off the main actor (an
    /// unscoped fetch filtered in memory — `[UUID].contains` predicates are unreliable in SwiftData).
    nonisolated static func noteSeedKeys(forProject projectId: UUID, in context: ModelContext) -> [String] {
        let notes = ((try? context.fetch(FetchDescriptor<ResearchNote>())) ?? [])
            .filter { $0.projectIds.contains(projectId) && !$0.volumeId.isEmpty && !$0.documentId.isEmpty }
        var keys = Set<String>()
        for note in notes {
            keys.insert("\(note.volumeId)/\(note.documentId)")
        }
        return keys.sorted()
    }

    /// The project's tag-focus seed: the `"volumeId/documentId"` keys of documents carrying any of
    /// the project's chosen focus tags (`Project.defaultUserTagIds`). A document is "tagged" via a
    /// direct `DocumentTagAssignment` **or** a `ResearchNote` whose `userTagIds` include a focus tag
    /// (the same two sources the Research sidebar unions). User tags are global, so this is the
    /// project's deliberate lens over them. Empty focus set → no contribution. `nonisolated` for the
    /// off-main gather; unscoped fetches filtered in memory (`[UUID].contains` predicates unreliable).
    nonisolated static func taggedSeedKeys(forTags focusTags: Set<UUID>, in context: ModelContext) -> [String] {
        guard !focusTags.isEmpty else { return [] }
        var keys = Set<String>()
        for assignment in ((try? context.fetch(FetchDescriptor<DocumentTagAssignment>())) ?? [])
        where focusTags.contains(assignment.tagId)
            && !assignment.volumeId.isEmpty && !assignment.documentId.isEmpty {
            keys.insert("\(assignment.volumeId)/\(assignment.documentId)")
        }
        for note in ((try? context.fetch(FetchDescriptor<ResearchNote>())) ?? [])
        where !Set(note.userTagIds).isDisjoint(with: focusTags)
            && !note.volumeId.isEmpty && !note.documentId.isEmpty {
            keys.insert("\(note.volumeId)/\(note.documentId)")
        }
        return keys.sorted()
    }

    /// Gathers the project's seed keys (its collection documents, noted documents, and focus-tagged
    /// documents unioned) and its raw per-project weight string on a **background** context, off the
    /// main actor. The seed fetches pull every collection/note/tag-assignment and filter in memory
    /// (the `projectIds`-contains predicate is unreliable in SwiftData); doing that — plus faulting
    /// each collection's `documentEntries` relationship — synchronously on the main thread froze the
    /// UI on a large library in Phase 2a, so it runs here on a detached task, returning Sendable values.
    nonisolated static func gatherSeed(
        forProject projectId: UUID, container: ModelContainer
    ) async -> (seedKeys: [String], projectWeightsRaw: String?) {
        await Task.detached {
            let context = ModelContext(container)
            let pid = projectId
            let project = try? context.fetch(
                FetchDescriptor<Project>(predicate: #Predicate { $0.id == pid })).first
            let raw = project?.leadAxisWeights
            let focusTags = Set(project?.defaultUserTagIds ?? [])
            let seed = Set(collectionSeedKeys(forProject: projectId, in: context))
                .union(noteSeedKeys(forProject: projectId, in: context))
                .union(taggedSeedKeys(forTags: focusTags, in: context))
            return (seed.sorted(), raw)
        }.value
    }

    /// Recomputes the project's leads end-to-end: gather the seed, rank each seed's related
    /// documents, aggregate, and upsert the top leads. Clears the leads when the seed is empty.
    ///
    /// The seed gathering runs off-main (`gatherSeed`); the per-seed ranking must stay on the main
    /// actor (the engine reads `AppState`) but its heavy SQLite work happens inside the awaited
    /// actor calls, so the loop yields. Honors `Task` cancellation between seeds and before the
    /// upsert, so a superseding recompute (the debounce fired again) doesn't run to completion and
    /// race the fresher pass's writes.
    // MARK: - Cost

    /// The signposter every recompute reports through, so the cost of this loop is visible in
    /// Instruments without a build flag (#1025).
    ///
    /// **Why a signposter and not a `#if DEBUG` timing print.** The thing being priced is not a
    /// one-off number: `recompute` runs the whole multi-axis related-documents rank once per seed,
    /// up to `seedCap` times, on the main actor, on every debounced change to a project's
    /// collections or notes — and the axis set has grown three times since the loop was written.
    /// A measurement that only exists while someone is holding a stopwatch prices the version they
    /// happened to measure. `OSSignposter` costs nothing when no tool is attached, so the next
    /// person to ask "why is Project Home slow" can attach Instruments and see it.
    ///
    /// Intervals emitted: `recompute` (the whole pass, with the seed count and the resolved weight
    /// vector) and `rank-seed` (one per seed). The weight vector is on the interval deliberately —
    /// the question #1025 asks is what an axis costs, and a trace that does not say which axes were
    /// live cannot answer it.
    private static let signposter = OSSignposter(
        subsystem: "bottsywattsy.FRUS-Explorer", category: "ProjectLeads")

    /// The most recent recompute's measured cost, for the in-app report and for tests.
    ///
    /// Held as a static rather than returned, because `recompute` is fire-and-forget from three
    /// call sites and none of them wants a return value. Overwritten each pass; a reader takes the
    /// last one.
    private(set) static var lastCost: RecomputeCost?

    /// What one recompute cost, in the terms #1025 asks about.
    struct RecomputeCost: Sendable, Equatable {
        /// Seeds actually ranked (`min(seed.count, seedCap)`).
        let seedsRanked: Int
        /// Wall time for the whole pass, including the off-main seed gather.
        let total: Duration
        /// Wall time inside the per-seed `RelatedDocumentsEngine.rank` calls.
        let ranking: Duration
        /// The slowest single seed — the tail that a p50 hides.
        let slowestSeed: Duration
        /// The axes that were live (weight > 0) for this pass, so a measurement can be attributed.
        let liveAxes: [SimilarityAxis]
        /// Σ of each seed's rankable candidate count — the scale the scorers actually ran at.
        ///
        /// A LOWER BOUND on the candidate universe, not the universe itself: it counts what still
        /// scored above zero after ranking. It is recorded because the scorer cost measured in CI
        /// is a cost PER CANDIDATE (#1025 measured 22.6 µs), and per-candidate × scale is the only
        /// way to turn that into a recompute figure. Without it a trace says a pass was slow and
        /// cannot say whether that is many candidates or an expensive axis.
        let candidatesRanked: Int

        /// Mean time per ranked seed, or zero when nothing was ranked.
        var perSeed: Duration { seedsRanked > 0 ? ranking / seedsRanked : .zero }

        /// The share of the pass spent inside the ranking loop, `0...1`.
        ///
        /// The complement is the off-main seed gather plus the SwiftData upsert, so a slow
        /// recompute whose ranking share is low is not an axis-cost problem however many axes are
        /// live — which is the misattribution this figure exists to prevent.
        var rankingShare: Double {
            let totalMs = total.milliseconds
            return totalMs > 0 ? ranking.milliseconds / totalMs : 0
        }
    }

    @discardableResult
    static func recompute(forProject projectId: UUID, appState: AppState,
                          in context: ModelContext) async -> ProjectReach {
        // Flush pending main-context edits before reading the seed on a *separate* background
        // context: a document just added to (or removed from) a collection is only in the main
        // context's memory until the app autosaves, and `gatherSeed`'s fresh `ModelContext` sees
        // only the persisted store. Without this, a just-added seed document wouldn't be excluded
        // from the leads — the discovery feedback loop would appear broken (it wouldn't recover
        // until some later save *and* another recompute trigger). Cheap for a small changeset,
        // a no-op when clean.
        try? context.save()
        // A window left open at a quit asks before there's an index: the years and the volumes below are read from it, and
        // each ranking waits for it as well (`RelatedDocumentsEngine.rank(…, appState:)`).
        await appState.launchWork?.value
        let clock = ContinuousClock()
        let startedAt = clock.now
        let recomputeState = signposter.beginInterval("recompute", id: signposter.makeSignpostID())
        let (seedKeys, projectWeightsRaw) = await gatherSeed(
            forProject: projectId, container: context.container)
        if Task.isCancelled {
            signposter.endInterval("recompute", recomputeState, "cancelled")
            return .none
        }
        let weights = effectiveWeights(projectRaw: projectWeightsRaw)
        let liveAxes = SimilarityAxis.allCases.filter { weights[$0] > 0 }
        guard !seedKeys.isEmpty else {
            signposter.endInterval("recompute", recomputeState, "no seed")
            // No seed → no basis to rank, so there are no visible suggestions. Clear the visible
            // (non-dismissed) leads but KEEP the researcher's dismissed markers: an empty seed is a
            // degenerate/transient state (a reorg, or a remove-then-re-add of the last collection
            // document), and wiping every ProjectLeadEntry here would lose the dismissals and resurface
            // those leads as NEW once the seed repopulates. This asks nothing of the index: the project
            // itself says that there's nothing to be related to.
            clearVisibleLeads(forProject: projectId, in: context)
            return .none
        }
        let seedSet = Set(seedKeys)
        // Each seed's own year, as Related Documents gives its document's (row L172): without it the archival axis
        // matched a decimal file on its number alone, across the filing periods that used it again.
        let seedYears = await RelatedDocumentsEngine.anchorYears(
            of: seedKeys.prefix(seedCap).compactMap(DocumentKey.init(compositeString:)), in: appState.indexingPipeline)
        // Before the ranking, so that a volume indexed while it runs isn't taken for one that it read.
        let heldVolumes = await Self.volumesHeld(
            among: seedSet.union(leadKeys(forProject: projectId, in: context)), in: appState.indexingPipeline)
        var unreadSeeds = Set<String>()
        var perSeed: [(seed: String, related: [(key: String, score: Double)])] = []
        var recordByKey: [String: CandidateRecord] = [:]   // display fields for the shown leads
        var rankingTime = Duration.zero
        var slowestSeed = Duration.zero
        var seedsRanked = 0
        var candidatesRanked = 0
        for seedKey in seedKeys.prefix(seedCap) {
            if Task.isCancelled {
                signposter.endInterval("recompute", recomputeState, "cancelled")
                return .none
            }
            guard let anchor = DocumentKey(compositeString: seedKey) else { continue }
            // Leads never render the snippet, so skip the batched snippet extraction (× up to seedCap).
            // Off-index leads are skipped for the same reason and a sharper one: the S-3 scan is a
            // full corpus Hamming pass, its only consumer is a section in the Related panel, and
            // this loop runs up to `seedCap` times per recompute.
            let seedState = signposter.beginInterval("rank-seed", id: signposter.makeSignpostID())
            let seedStartedAt = clock.now
            let result = await RelatedDocumentsEngine.rank(
                anchor: anchor, anchorYear: seedYears[anchor], weights: weights,
                scopeVolumeIds: nil, limit: perSeedRelatedLimit,
                includeSnippets: false, includeOffIndexLeads: false, appState: appState)
            let seedElapsed = clock.now - seedStartedAt
            signposter.endInterval("rank-seed", seedState)
            rankingTime += seedElapsed
            slowestSeed = max(slowestSeed, seedElapsed)
            seedsRanked += 1
            candidatesRanked += result.totalBeforeLimit
            if !result.unreadAxes.isEmpty { unreadSeeds.insert(seedKey) }
            perSeed.append((seed: seedKey,
                            related: result.rows.map { ($0.key.compositeString, $0.totalScore) }))
            for row in result.rows where recordByKey[row.key.compositeString] == nil {
                recordByKey[row.key.compositeString] = row.record
            }
        }
        // The keys the researcher has dismissed from Suggested Next — so the aggregator can backfill
        // their display slots with the next-best leads while keeping the dismissed ones hidden. A
        // small scoped fetch on the main context (it sees the just-dismissed state, saved above).
        let pid = projectId
        let dismissedKeys = Set(
            ((try? context.fetch(FetchDescriptor<ProjectLeadEntry>(
                predicate: #Predicate { $0.projectId == pid && $0.dismissed == true }))) ?? [])
                .map(\.documentKey))
        let candidates = await ProjectLeadsAggregator.leads(
            perSeedRelated: perSeed, seedKeys: seedSet, dismissedKeys: dismissedKeys, limit: leadLimit,
            in: appState.indexingPipeline)
        // After the last wait before the upsert, so that a superseded pass writes nothing.
        if Task.isCancelled {
            signposter.endInterval("recompute", recomputeState, "cancelled")
            return .none
        }
        applyLeads(candidates, records: recordByKey, forProject: projectId, in: context,
                   looked: Looked(seedKeys: seedSet, heldVolumes: heldVolumes, unreadSeeds: unreadSeeds))

        // S-2: what the project reaches BEYOND the reader's library — one multi-probe pass over
        // the bundled sign bits, probed by every seed at once, on the same consent gate the axis
        // itself uses. It runs AFTER `applyLeads` so the leads the reader came for are on screen
        // before the wider question is asked, and it is the reason `recompute` returns a value at
        // all: the finding is a fact about one device's disk, so it is handed to the caller rather
        // than persisted (see `ProjectReach`).
        let reach = await SemanticProjectReach.reach(
            seedKeys: Array(seedKeys.prefix(seedCap)), weights: weights, appState: appState)

        let cost = RecomputeCost(seedsRanked: seedsRanked, total: clock.now - startedAt,
                                 ranking: rankingTime, slowestSeed: slowestSeed, liveAxes: liveAxes,
                                 candidatesRanked: candidatesRanked)
        lastCost = cost
        signposter.endInterval("recompute", recomputeState,
                               "seeds=\(seedsRanked) candidates=\(candidatesRanked) axes=\(liveAxes.count)")
        #if DEBUG
        print("""
            [ProjectLeadsService] recompute: \(seedsRanked) seeds, \
            total \(cost.total.milliseconds)ms, ranking \(cost.ranking.milliseconds)ms \
            (mean \(cost.perSeed.milliseconds)ms, slowest \(cost.slowestSeed.milliseconds)ms), \
            \(candidatesRanked) candidates, \
            live axes: \(liveAxes.map(\.rawValue).sorted().joined(separator: ","))
            """)
        #endif
        return reach
    }

    /// Deletes a project's **visible** (non-dismissed) `ProjectLeadEntry` records, leaving its
    /// dismissed markers intact. Used for the empty-seed case, so a transiently-empty collection
    /// clears the suggestions on screen without discarding the researcher's dismissals (which would
    /// otherwise resurface as new leads once the seed repopulated).
    static func clearVisibleLeads(forProject projectId: UUID, in context: ModelContext) {
        let pid = projectId
        let visible = ((try? context.fetch(FetchDescriptor<ProjectLeadEntry>(
            predicate: #Predicate { $0.projectId == pid && $0.dismissed == false }))) ?? [])
        for entry in visible { context.delete(entry) }
    }

    // MARK: - What a recompute may take away

    /// What this device could look at in one recompute, which decides what the recompute may take away (row L210; the owner's
    /// answer 1068).
    ///
    /// A lead that wasn't found again is no longer related, or it wasn't looked for: one of the documents that led to it
    /// isn't in this device's index or couldn't be read, or its own volume isn't here to be found in. Only the first is a
    /// reason to take it away, and the records sync, so what one device deletes is gone from them all.
    struct Looked {
        /// The project's documents, every one, among them those past `seedCap`, which aren't ranked.
        let seedKeys: Set<String>
        /// The volumes in this device's index, among those of the project's documents and of its leads, or `nil` where the
        /// index couldn't say.
        let heldVolumes: Set<String>?
        /// The project's documents that a read failed for, so that what they lead to isn't known.
        let unreadSeeds: Set<String>

        /// Whether `lead`, which the recompute didn't find again, may go.
        ///
        /// - **A dismissed one, never.** It's what the researcher said of the document, and without it the document comes
        ///   back as a new lead.
        /// - **One that is in the project now, always.** It is no suggestion any more, whatever the index says.
        /// - **Any other** only where its own volume is in this index, and so is each document that led to it, and read. One
        ///   that has left the project since has no more say.
        func mayTakeAway(_ lead: ProjectLeadEntry) -> Bool {
            if lead.dismissed { return false }
            if seedKeys.contains(lead.documentKey) { return true }
            guard let heldVolumes, heldVolumes.contains(lead.volumeId) else { return false }
            return lead.contributingSeedKeys.filter(seedKeys.contains).allSatisfy { seed in
                !unreadSeeds.contains(seed)
                    && DocumentKey(compositeString: seed).map { heldVolumes.contains($0.volumeId) } ?? true
            }
        }
    }

    /// The keys of the project's leads, dismissed ones too.
    private static func leadKeys(forProject projectId: UUID, in context: ModelContext) -> [String] {
        let pid = projectId
        return ((try? context.fetch(FetchDescriptor<ProjectLeadEntry>(
            predicate: #Predicate { $0.projectId == pid }))) ?? []).map(\.documentKey)
    }

    /// The volumes that `documentKeys` are in and that the index holds whole, or `nil` where the index isn't open or can't
    /// say.
    ///
    /// Asked of the index and not of `AppState.indexedVolumeIds`, which goes on naming a volume while Rebuild From Scratch
    /// has yet to store it again. A volume whose pass was cut short can lack what a document led by. Off the main actor,
    /// since the question can wait for a pass that is writing.
    nonisolated static func volumesHeld(among documentKeys: Set<String>, in pipeline: IndexingPipeline?) async -> Set<String>? {
        guard let pipeline else { return nil }
        let volumes = Set(documentKeys.compactMap { DocumentKey(compositeString: $0)?.volumeId })
        return await Task.detached {
            do {
                return try volumes.filter { try pipeline.isVolumeIndexed($0) && !pipeline.isStoreUnfinished($0) }
            } catch {
                FailureWords.note(error, "Finding which of a project’s volumes are indexed")
                return nil
            }
        }.value
    }

    /// Upserts the computed `candidates` into `ProjectLeadEntry` records for the project:
    /// updates the score/seeds of existing (non-dismissed) leads, inserts new ones (stamping
    /// `firstSurfacedAt`), and deletes those that are no longer candidates and that this device could judge
    /// (``Looked/mayTakeAway(_:)``). A dismissed lead's ranking is left untouched, so it stays hidden, and it is
    /// kept whether or not it was found again.
    ///
    /// - Parameter looked: What this device could look at in the recompute that found the candidates. It has no default: a
    ///   caller that leaves it out would delete what it never looked for.
    static func applyLeads(_ candidates: [ProjectLeadCandidate],
                           records: [String: CandidateRecord] = [:],
                           forProject projectId: UUID,
                           in context: ModelContext,
                           looked: Looked,
                           now: Date = .now) {
        let pid = projectId
        let existing = ((try? context.fetch(FetchDescriptor<ProjectLeadEntry>(
            predicate: #Predicate { $0.projectId == pid }))) ?? [])
        let existingByKey = Dictionary(existing.map { ($0.documentKey, $0) },
                                       uniquingKeysWith: { first, _ in first })
        let candidateKeys = Set(candidates.map(\.key))

        for candidate in candidates {
            let record = records[candidate.key]
            if let entry = existingByKey[candidate.key] {
                if !entry.dismissed {
                    entry.aggregateScore = candidate.aggregateScore
                    entry.contributingSeedKeys = candidate.contributingSeedKeys
                    if let record {
                        entry.header = record.header
                        entry.documentNumber = record.documentNumber
                        entry.isEditorialNote = record.isEditorialNote
                    }
                }
                entry.lastComputedAt = now
            } else if let key = DocumentKey(compositeString: candidate.key) {
                context.insert(ProjectLeadEntry(
                    projectId: pid, volumeId: key.volumeId, documentId: key.documentId,
                    aggregateScore: candidate.aggregateScore,
                    contributingSeedKeys: candidate.contributingSeedKeys,
                    header: record?.header ?? "",
                    documentNumber: record?.documentNumber,
                    isEditorialNote: record?.isEditorialNote ?? false,
                    firstSurfacedAt: now, lastComputedAt: now))
            }
        }

        for entry in existing where !candidateKeys.contains(entry.documentKey) && looked.mayTakeAway(entry) {
            context.delete(entry)
        }
    }
}

// MARK: - Duration reporting

extension Duration {

    /// This duration in milliseconds, for logging and for the cost report.
    ///
    /// `components` is (seconds, attoseconds); 1 ms is 1e15 attoseconds. Computed rather than
    /// stored so the report keeps full precision until something formats it.
    var milliseconds: Double {
        let (seconds, attoseconds) = components
        return Double(seconds) * 1_000 + Double(attoseconds) / 1_000_000_000_000_000
    }
}
