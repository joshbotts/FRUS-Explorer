// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
// SemanticVectorsKit is a module of its own in a package; `project.yml` compiles its sources
// directly into both app targets, where the import is compiled out.
#if canImport(SemanticVectorsKit)
import SemanticVectorsKit
#endif

// MARK: - ProjectLeadCandidate

/// One aggregated project lead (#377 Phase 3): a candidate document keyed `"volumeId/documentId"`,
/// its summed relatedness across the project's seed, and which seeds contributed it.
public struct ProjectLeadCandidate: Equatable, Sendable {
    /// The lead document key, `"volumeId/documentId"`.
    public let key: String
    /// Summed relatedness across every seed this document relates to.
    public let aggregateScore: Double
    /// The `"volumeId/documentId"` seeds that surfaced this lead (sorted, de-duplicated).
    public let contributingSeedKeys: [String]
}

// MARK: - ProjectLeadsAggregator

/// Aggregates the per-seed related-document rankings (#308 engine output) into ranked project
/// leads (#377 Phase 3). Pure and deterministic.
///
/// Version history:
///   1.0 — #377 Phase 3: initial implementation
///   1.1 — 2026-11-08: FRUS Explorer Light's S23a — FRUSCoreKit's, and public
///   1.2 — row L172 (the owner's answer 739): a document the project has in one edition of its volume is no lead in the
///          other, one two editions print is one lead, and a dismissed one doesn't come back in its other edition
public enum ProjectLeadsAggregator {

    /// A project's leads over an index: ``aggregate(perSeedRelated:seedKeys:dismissedKeys:withheldKeys:limit:)``, with the
    /// pages it has to know of read from `pipeline`, which is asked only when a document meets its own other edition.
    ///
    /// - Parameters:
    ///   - perSeedRelated: As ``aggregate(perSeedRelated:seedKeys:dismissedKeys:withheldKeys:limit:)`` takes it.
    ///   - seedKeys: The project's full seed set.
    ///   - dismissedKeys: Leads the researcher has dismissed.
    ///   - limit: Maximum **visible** (non-dismissed) leads to return.
    ///   - pipeline: The index the documents are in.
    /// - Returns: The leads, as ``aggregate(perSeedRelated:seedKeys:dismissedKeys:withheldKeys:limit:)`` returns them.
    public static func leads(perSeedRelated: [(seed: String, related: [(key: String, score: Double)])],
                             seedKeys: Set<String>,
                             dismissedKeys: Set<String>,
                             limit: Int,
                             in pipeline: IndexingPipeline?) async -> [ProjectLeadCandidate] {
        let inTwoEditions = keysInTwoEditions(
            perSeedRelated: perSeedRelated, seedKeys: seedKeys, dismissedKeys: dismissedKeys)
        return aggregate(perSeedRelated: perSeedRelated, seedKeys: seedKeys, dismissedKeys: dismissedKeys,
                         withheldKeys: await WithheldPage.keys(among: inTwoEditions, in: pipeline), limit: limit)
    }

    /// Aggregates related documents across a project's seed into ranked leads.
    ///
    /// A document's `aggregateScore` is the **sum** of its relatedness over every seed it
    /// relates to, so a document related to *many* seeds — or strongly to a few — rises. This
    /// rewards recurrence (more seeds → more terms) and strength (higher per-seed scores) in a
    /// single number. Documents already in the seed are excluded (they're already engaged).
    ///
    /// **A document two editions print is one document** (``EditionKeySet``, row L172). `frus1951-54Iran` and
    /// `frus1969-76ve15p2` each have a second edition, and a project with a document of one was offered the same document in
    /// the other. A second edition's text is a lead only where the project's copy is a page withheld from print.
    ///
    /// - Parameters:
    ///   - perSeedRelated: For each seed key, its ranked related documents as
    ///     `(key, score)` pairs (from `RelatedDocumentRow.compositeString` / `.totalScore`).
    ///   - seedKeys: The project's full seed set — leads in this set are dropped.
    ///   - dismissedKeys: Leads the researcher has dismissed. A dismissed lead no longer consumes a
    ///     display slot (so dismissing one lets the next-best backfill), but it is still *returned*
    ///     while it remains in the ranking so `applyLeads` keeps it hidden and it doesn't resurface.
    ///     One that has left the ranking isn't returned, and the app keeps that one as well (row L210).
    ///   - withheldKeys: Those of ``keysInTwoEditions(perSeedRelated:seedKeys:dismissedKeys:)`` whose page prints no text
    ///     (``WithheldPage``).
    ///   - limit: Maximum **visible** (non-dismissed) leads to return.
    /// - Returns: Up to `limit` non-dismissed leads (ranked by `aggregateScore` descending, key
    ///   ascending as a stable tie-break), followed by every dismissed lead still in the ranking.
    public static func aggregate(perSeedRelated: [(seed: String, related: [(key: String, score: Double)])],
                          seedKeys: Set<String>,
                          dismissedKeys: Set<String> = [],
                          withheldKeys: Set<String> = [],
                          limit: Int) -> [ProjectLeadCandidate] {
        let engaged = EditionKeySet(seedKeys, withheld: withheldKeys)
        let dismissed = EditionKeySet(dismissedKeys, withheld: withheldKeys)
        var scoreByKey: [String: Double] = [:]
        var seedsByKey: [String: Set<String>] = [:]
        for (seed, related) in perSeedRelated {
            for candidate in related where !engaged.has(candidate.key) {
                scoreByKey[candidate.key, default: 0] += candidate.score
                seedsByKey[candidate.key, default: []].insert(seed)
            }
        }
        let ranked = scoreByKey.keys
            .map { key in
                ProjectLeadCandidate(
                    key: key,
                    aggregateScore: scoreByKey[key] ?? 0,
                    contributingSeedKeys: (seedsByKey[key] ?? []).sorted())
            }
            .sorted { lhs, rhs in
                lhs.aggregateScore != rhs.aggregateScore
                    ? lhs.aggregateScore > rhs.aggregateScore
                    : lhs.key < rhs.key
            }
        // Of one document in two editions, the lead is the one that prints its text, and then the better ranked.
        var editionOfDocument: [String: String] = [:]
        for candidate in ranked where !dismissedKeys.contains(candidate.key) {
            let document = EditionKeySet.document(candidate.key)
            if let chosen = editionOfDocument[document],
               !withheldKeys.contains(chosen) || withheldKeys.contains(candidate.key) { continue }
            editionOfDocument[document] = candidate.key
        }
        // Fill `limit` with the top-ranked NON-dismissed leads (so a dismissed slot backfills with the
        // next-best), and retain every dismissed lead still in the ranking (hidden, non-resurfacing).
        let cap = max(0, limit)
        var visible: [ProjectLeadCandidate] = []
        var retainedDismissed: [ProjectLeadCandidate] = []
        for candidate in ranked {
            if dismissedKeys.contains(candidate.key) {
                retainedDismissed.append(candidate)
            } else if visible.count < cap, !dismissed.has(candidate.key),
                      editionOfDocument[EditionKeySet.document(candidate.key)] == candidate.key {
                visible.append(candidate)
            }
        }
        return visible + retainedDismissed
    }

    /// The documents whose pages ``aggregate(perSeedRelated:seedKeys:dismissedKeys:withheldKeys:limit:)`` has to know of: each
    /// related document that another of the project's documents, dismissed leads or related documents is in its volume's
    /// other edition, and that other. None in a project that touches neither pair of editions.
    ///
    /// - Parameters:
    ///   - perSeedRelated: As ``aggregate(perSeedRelated:seedKeys:dismissedKeys:withheldKeys:limit:)`` takes it.
    ///   - seedKeys: The project's full seed set.
    ///   - dismissedKeys: Leads the researcher has dismissed.
    /// - Returns: The keys, `"volumeId/documentId"`.
    static func keysInTwoEditions(perSeedRelated: [(seed: String, related: [(key: String, score: Double)])],
                                  seedKeys: Set<String>, dismissedKeys: Set<String> = []) -> Set<String> {
        let related = Set(perSeedRelated.flatMap { $0.related.map(\.key) })
        var keysByDocument: [String: Set<String>] = [:]
        for key in related { keysByDocument[EditionKeySet.document(key), default: []].insert(key) }
        for key in seedKeys.union(dismissedKeys) {
            let document = EditionKeySet.document(key)
            if keysByDocument[document] != nil { keysByDocument[document]?.insert(key) }
        }
        return keysByDocument.values.reduce(into: []) { keys, copies in if copies.count > 1 { keys.formUnion(copies) } }
    }
}

// MARK: - EditionKeySet

/// A set of documents that answers for either edition of a volume printed twice (row L172).
///
/// The two editions print the same documents under the same numbers (`SemanticVectorIndex.editionCopies(ofHeld:)` has the
/// measurement), so a reader with a document of one has it in the other. Except one whose page was withheld: the first
/// edition of `frus1951-54Iran` prints documents 148 and 149 as a heading, a date line and "[Source: … 4 pages not
/// declassified.]", and the second prints them whole.
struct EditionKeySet {

    /// The set's keys, `"volumeId/documentId"`, by the document they are.
    private let keysByDocument: [String: [String]]
    /// The keys whose page prints no text.
    private let withheld: Set<String>

    /// Creates the set.
    ///
    /// - Parameters:
    ///   - keys: Its documents, `"volumeId/documentId"`.
    ///   - withheld: The documents whose page prints no text, whether in the set or asked about.
    init(_ keys: Set<String>, withheld: Set<String>) {
        keysByDocument = Dictionary(grouping: keys, by: Self.document)
        self.withheld = withheld
    }

    /// Whether the set has `key`'s document: the key itself, or its other edition's copy, unless that copy's page is
    /// withheld and this one's isn't.
    func has(_ key: String) -> Bool {
        (keysByDocument[Self.document(key)] ?? []).contains { copy in
            copy == key || !withheld.contains(copy) || withheld.contains(key)
        }
    }

    /// The document `key` is, whichever edition it is in (`SemanticEditionTwins.foldKey(volumeID:documentID:)`).
    static func document(_ key: String) -> String {
        guard let parts = DocumentKey(compositeString: key) else { return key }
        return SemanticEditionTwins.foldKey(volumeID: parts.volumeId, documentID: parts.documentId)
    }
}

// MARK: - WithheldPage

/// A document FRUS lists but doesn't print, because its pages were not declassified.
///
/// Its page is a heading, a date line and a source note in brackets that says so: "[Source: National Archives, RG 59, Central
/// Files 1950–1954, 788.00/12–352. Top Secret; Security Information; Special Handling. 2 pages not declassified.]" Counted by
/// this rule over the series on 2026-12-22, 448 documents. Seven more print the note twice, once without the brackets, and
/// are not found; none is in a volume with two editions, the only ones this is asked about.
enum WithheldPage {

    /// Whether `body` prints no text of its document: its only source note is in brackets and says that its pages are not
    /// declassified, and nothing follows it.
    ///
    /// - Parameter body: The document's plain text, as the index stores it.
    /// - Returns: `true` when the page has no text. A document printed with parts withheld has text, and is not one, though
    ///   it end in an attachment withheld with a bracketed note of its own, as four in the series do.
    static func printsNoText(_ body: String) -> Bool {
        let page = body.trimmingCharacters(in: .whitespacesAndNewlines)
        guard page.hasSuffix("]"), let opening = page.range(of: "[Source:"),
              page.range(of: "Source:")?.lowerBound == page.index(after: opening.lowerBound) else { return false }
        let note = page[opening.lowerBound...]
        var depth = 0
        for index in note.indices {
            // A note can hold a bracket of its own: "Folder 13, [text not declassified]. Secret. 8 pages not declassified.]"
            if note[index] == "[" { depth += 1 } else if note[index] == "]" { depth -= 1 } else { continue }
            if depth == 0 { return note.index(after: index) == note.endIndex && note.contains("not declassified") }
        }
        return false
    }

    /// Those of `keys` whose page prints no text.
    ///
    /// - Parameters:
    ///   - keys: Documents, `"volumeId/documentId"`.
    ///   - pipeline: The index they are in.
    /// - Returns: The withheld ones. A document the index doesn't hold, or can't be read, is not one.
    static func keys(among keys: Set<String>, in pipeline: IndexingPipeline?) async -> Set<String> {
        guard !keys.isEmpty, let pipeline else { return [] }
        let documents = keys.compactMap(DocumentKey.init(compositeString:))
            .map { WordCloudDocumentKey(volumeId: $0.volumeId, documentId: $0.documentId) }
        do {
            let pages = try await pipeline.documentBodyTextsByKey(forKeys: documents)
            return Set(pages.filter { printsNoText($0.value) }.keys)
        } catch {
            FailureCause.note(error, "Reading the pages of documents printed in two editions")
            return []
        }
    }
}
