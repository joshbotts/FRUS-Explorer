// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import CryptoKit
import Foundation
import SwiftData

/// Resolves a `WordCloudScope` and computes its result, picking the right service
/// path (corpus, persistent subseries, or bounded scope).
///
/// Shared by `WordCloudView` and the comparative columns so the resolve→compute
/// dispatch lives in exactly one place.
///
/// Version history:
///   1.0 — Word Cloud feature: Phase 4 (extracted for reuse by comparison view)
///   1.1 — 2026-11-29: L65 — a working corpus is resolved against `AppState.indexedVolumeIds`, its coverage handed
///          back with the result, and its count reports progress; the cache signature of a scope the reader builds
///          names its documents (`cacheSignature(for:keys:)`), the owner's answer of 2026-11-29
///   1.2 — L117: docs only — `cacheSignature(for:keys:)` names the disk cache's fingerprint as it now reads, the index's
///          count of documents and the file each volume was indexed from
///   1.3 — L117 (answer 242): a subseries' or a subject category's count kept on disk is given the index's fingerprint
///          (`persistentUnder:`, where it took `persistent:`)
///   1.4 — L117 (answer 242): the fingerprint is read before the scope's documents
///   1.5 — 2026-12-22: L172 (the owner's answer 740) — a date range, which now counts every document dated in it, reports
///          its progress and is kept on disk, as a subseries is (`keepsOnDisk(_:)`, `reportsProgress(_:)`); and how much
///          of a saved search was counted is handed back with the result (answer 786)
@MainActor
enum WordCloudLoader {

    /// The standard number of terms requested by the main view.
    ///
    /// ## Why 1,000 and not the 220 this shipped with
    /// The cloud itself never draws more than `WordCloudLayout.place`'s 180-word cap, so this
    /// number is not about the picture — it is the candidate pool the **keyness** measure re-ranks.
    /// Measured on real volumes: at 220 the pool bottoms out at words occurring ~140–240 times in a
    /// volume, and a keyness ranking of *The Conference of Berlin* reached 169 terms; at 1,000 it
    /// bottoms out around 30 and reaches 607. The top ~30 are identical either way — what the extra
    /// depth buys is the second tier (`attlee`, `ruhr`, `clayton`, `mikołajczyk`; `golan`, `assad`,
    /// `unef`), which is usually where the research is.
    ///
    /// It costs no extra CPU: the count's `WordCloudCount.finalize` sorts the whole tally and applies
    /// `.prefix(limit)` afterwards, so only the prefix changes. It does cost **one** recomputation
    /// of every disk-cached scope (corpus, subseries, subject categories), because `limit` is part
    /// of both cache keys — deliberate, and paid once. Scopes a researcher builds (collections,
    /// tags, saved searches, custom scopes) were never persisted, so for them it costs nothing.
    static let standardTermLimit = 1_000

    /// AppStorage key for the diplomatic-boilerplate stopword toggle (mirrors the
    /// `@AppStorage` used by `WordCloudView`).
    static let excludeBoilerplateKey = "frus.wordcloud.excludeBoilerplate"


    /// Computes the word cloud for `scope`.
    ///
    /// - Parameters:
    ///   - scope: The body of material to analyse.
    ///   - excludeBoilerplate: Whether the diplomatic stopword layer is active.
    ///   - hiddenWords: Per-scope user-hidden terms to exclude.
    ///   - limit: Maximum number of terms to return.
    ///   - appState: Provides the services and manifest.
    ///   - modelContext: SwiftData context for collection/tag/saved-search resolution.
    ///   - progress: Optional per-chunk progress callback (heavy scopes, and a working corpus, only).
    /// - Returns: The computed result, a display title, for a working corpus what it amounts to on this device (L65), and
    ///   for a saved search how much of it was counted where that isn't all (L172), or an empty result with an empty title
    ///   when the word-frequency service is unavailable.
    static func load(
        scope: WordCloudScope,
        excludeBoilerplate: Bool,
        hiddenWords: Set<String>,
        limit: Int,
        lens: WordCloudLens = .allTerms,
        appState: AppState,
        modelContext: ModelContext,
        progress: WordCloudProgress? = nil
    ) async throws -> (result: WordCloudResult, title: String, coverage: WorkingCorpusResolution?,
                       searchCut: SavedSearchCut?) {
        guard let service = appState.wordFrequencyService else { return (.empty, "", nil, nil) }

        // The index's fingerprint, read before the scope's documents (L117, answer 242), for the count kept on disk
        // (`persistentUnder:`): a store pass that finishes after it changes it, and the count is then not kept. The
        // series' cloud reads its own, in `WordFrequencyService.corpusTopTerms`.
        let fingerprint = keepsOnDisk(scope) ? await service.indexFingerprint() : nil

        let resolver = WordCloudScopeResolver(
            manifestStore: appState.manifestStore,
            pipeline: appState.indexingPipeline,
            searchService: appState.searchService,
            modelContext: modelContext,
            indexedVolumeIds: appState.indexedVolumeIds,
            personMentionStore: appState.personMentionStore
        )
        let resolved = try await resolver.resolve(scope)

        // Combine the per-scope hidden words with the user's global and per-lens
        // custom stop lists, and read the tunable criteria, all from settings.
        let extras = hiddenWords.union(WordCloudSettings.extraStopwords(for: lens))
        let tuning = WordCloudSettings.tuning

        let cacheSignature = Self.cacheSignature(for: scope, keys: resolved.keys)
        let result: WordCloudResult
        if resolved.isCorpus {
            result = try await service.corpusTopTerms(
                limit: limit, includeDiplomaticStopwords: excludeBoilerplate,
                extraStopwords: extras, lens: lens, tuning: tuning, progress: progress
            )
        } else {
            result = try await service.topTerms(
                signature: cacheSignature, keys: resolved.keys,
                limit: limit, includeDiplomaticStopwords: excludeBoilerplate,
                extraStopwords: extras, lens: lens, tuning: tuning,
                persistentUnder: fingerprint, progress: reportsProgress(scope) ? progress : nil
            )
        }
        return (result, resolved.title, resolved.coverage, resolved.searchCut)
    }

    /// Whether a count of `scope` is kept on disk, so that a later launch need not make it again.
    ///
    /// A subseries, a subject and a date range (L172, the owner's answer 740) each span many volumes, take long enough
    /// to be worth keeping, and are decided by the index alone, whose fingerprint the kept count is under. A scope the
    /// reader builds changes with nothing indexed, so it is held in memory. The series' own cloud is kept too, by
    /// `WordFrequencyService.corpusTopTerms`, and never asks this.
    static func keepsOnDisk(_ scope: WordCloudScope) -> Bool {
        switch scope {
        case .subseries, .subjectCategory, .dateRange: true
        case .document, .volume, .corpus, .collection, .userTag, .savedSearch, .customScope, .workingCorpus: false
        }
    }

    /// Whether a count of `scope` tells the reader how far it has come: every scope kept on disk, and a working corpus.
    ///
    /// A working corpus is held in memory and not on disk, as a collection is, and reports its progress as a subseries
    /// does (L65): a corpus at the record's budget of 7,500 documents (1945's first 7,500 by date, on a full index at
    /// version 76) counted in 19 s on the Mac and in 136 s in the iPhone 17 simulator, long enough to want the bar. The
    /// plan's L65 record has the measurement. The series' own count always reports its progress.
    static func reportsProgress(_ scope: WordCloudScope) -> Bool {
        if case .workingCorpus = scope { return true }
        return keepsOnDisk(scope)
    }

    /// The signature a count of `scope` over `keys` is kept under: in memory, and for a persistent scope on disk.
    ///
    /// Never the scope's canonical signature alone, which names hidden words and windows. A subject cloud's key set
    /// derives from the BUNDLED profiles, not just the index, so its entries must also rotate when an app update ships
    /// a regenerated volume-subject-profiles-index.json (the era-sanity regen did exactly that): decorate with the
    /// bundle's `generated` stamp. The disk cache's index fingerprint covers a volume added, removed or indexed again
    /// from a corrected file (`WordCloudDiskCache.fingerprint(of:)`, L117), and each result's `indexVersion` stamp a
    /// re-index that rewrites the text from the same files (#1421 review); this covers bundle changes.
    ///
    /// A scope the reader builds names its documents too (L65, the owner's answer of 2026-11-29): a collection, a tag,
    /// a saved search, a volume scope and a working corpus. Its set can change in a launch with nothing indexed: a
    /// document added to a collection or tagged, a volume scope's volumes edited, a saved search that filters by a
    /// tag, a volume removed from a corpus's reach. The memory is emptied only when a volume finishes indexing and at
    /// a reset, so under its name alone a cloud opened again gave the count it gave first. The whole series and the
    /// scopes the index alone decides keep their signatures, and so their disk entries.
    ///
    /// - Parameters:
    ///   - scope: The scope counted.
    ///   - keys: The documents it resolved to, which are counted.
    /// - Returns: The signature to keep the count under.
    static func cacheSignature(for scope: WordCloudScope, keys: [WordCloudDocumentKey]) -> String {
        switch scope {
        case .subjectCategory:
            return "\(scope.signature)|vsp=\(VolumeSubjectProfilesStore.shared?.generated ?? "none")"
        case .collection, .userTag, .savedSearch, .customScope, .workingCorpus:
            return "\(scope.signature)|set=\(setDigest(keys))"
        case .document, .volume, .subseries, .corpus, .dateRange:
            return scope.signature
        }
    }

    /// Which documents `keys` are, in 32 hexadecimal digits: the first half of a SHA-256 of their
    /// `"volumeId/documentId"` keys, sorted and one to a line, so the same set in another order is the same digest.
    static func setDigest(_ keys: [WordCloudDocumentKey]) -> String {
        let lines = keys.map { "\($0.volumeId)/\($0.documentId)" }.sorted().joined(separator: "\n")
        return SHA256.hash(data: Data(lines.utf8)).prefix(16).map { String(format: "%02x", $0) }.joined()
    }
}
