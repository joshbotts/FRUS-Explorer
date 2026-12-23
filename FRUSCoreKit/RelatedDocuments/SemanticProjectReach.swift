//
//  Copyright 2026 Josh Botts
//
//  Licensed under the Apache License, Version 2.0 (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
//  Unless required by applicable law or agreed to in writing, software
//  distributed under the License is distributed on an "AS IS" BASIS,
//  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
//  See the License for the specific language governing permissions and
//  limitations under the License.
//

import Foundation
// SemanticVectorsKit is a module of its own in a package; `project.yml` compiles its sources
// directly into both app targets (the FTS5Store/WordCloudKit pattern), where its types are in this
// module and the import is compiled out.
#if canImport(SemanticVectorsKit)
import SemanticVectorsKit
#endif

// MARK: - ProjectReach

/// What the semantic axis sees **beyond the volumes the reader holds**, for a whole project.
///
/// Volume-grain, and deliberately so: a document in an undownloaded volume has no `document_cache`
/// row, so it has no header, no document number and no editorial-note flag — nothing a lead row can
/// render. `SemanticSimilarityGenerator` owns the document-grain question, per anchor, with a shard
/// in hand; this type answers the one a project can ask, which is *which volumes should I get?*
///
/// Version history:
///   1.0 — 2026-09-10: S-2, the project reach scan
///   1.1 — 2026-11-23: FRUS Explorer Light's S26a — FRUSCoreKit's, and public, for a host's Project
///          Home
public struct ProjectReach: Sendable, Equatable {

    /// One volume the project reaches into but does not hold.
    public struct VolumeLead: Sendable, Equatable {
        /// Manifest `volumeId`.
        public let volumeID: String
        /// Documents in it that read as close to one of the project's own documents as that
        /// document's nearest neighbours already on the device.
        public let documentCount: Int
        /// How many of the project's seed documents reached it.
        public let reachingSeeds: Int

        /// Creates a lead.
        ///
        /// - Parameters:
        ///   - volumeID: Manifest `volumeId`.
        ///   - documentCount: Its documents that cleared a seed's own cut.
        ///   - reachingSeeds: The seeds that reached it.
        public init(volumeID: String, documentCount: Int, reachingSeeds: Int) {
            self.volumeID = volumeID
            self.documentCount = documentCount
            self.reachingSeeds = reachingSeeds
        }
    }

    /// Volumes, ranked. See ``ProjectReach`` for what ranks them.
    public let volumes: [VolumeLead]
    /// Documents admitted across every volume.
    public let documentCount: Int
    /// Seeds that carried a vector and were actually probed.
    public let seedsProbed: Int

    /// Creates a finding.
    ///
    /// - Parameters:
    ///   - volumes: The volumes, ranked.
    ///   - documentCount: Documents admitted across every volume.
    ///   - seedsProbed: Seeds that carried a vector and were probed.
    public init(volumes: [VolumeLead], documentCount: Int, seedsProbed: Int) {
        self.volumes = volumes
        self.documentCount = documentCount
        self.seedsProbed = seedsProbed
    }

    /// Nothing found, or nothing asked.
    public static let none = ProjectReach(volumes: [], documentCount: 0, seedsProbed: 0)

    /// Whether there is anything to show.
    public var isEmpty: Bool { volumes.isEmpty }
}

// MARK: - SemanticProjectReach

/// Runs the S-2 project reach scan: one multi-probe Hamming pass over the bundled corpus tier,
/// probed by every one of a project's seed documents at once.
///
/// ## What it is for
/// `ProjectLeadsService` calls `RelatedDocumentsEngine.rank` once per seed with
/// `includeOffIndexLeads: false`, so a project's leads can only ever name documents in volumes the
/// reader already has. The semantic axis's one unique capability — seeing past the library — was
/// switched off for the scope where it is most useful, because switching it on meant a full corpus
/// pass per seed. **Measured, 40 seeds against the shipped artifacts: 52.07 ms that way, 13.09 ms
/// fused.** `SemanticMultiProbeScan` carries the measurement and the two rejected loop shapes.
///
/// ## The ranking is by REACHING SEEDS, not document count
/// A volume is ranked by how many of the project's own documents point at it, and shows its
/// document count second. That is not a presentation preference — `reachingSeeds` is the only
/// quantity in the pass that is commensurable across seeds. Each seed contributes at most 1 to it,
/// where `documentCount` is bounded only by the volume's size, so ranking by documents would let a
/// single seed sitting in a sparse neighbourhood (a loose cut admits far more rows) outvote the
/// other thirty-nine, and would systematically prefer the largest volumes — the shipped index runs
/// from 2 to 1,915 documents per volume, median 480, so a raw count with no denominator recommends
/// the 1910s annuals to almost every project.
///
/// ## It runs unless the reader turned the axis off
/// Gated on `weights[.semanticSimilarity] > 0` — the same gate `RelatedDocumentsEngine`
/// `runsOffIndexScan` applies to S-3, unchanged. What changed is where the default sits relative to
/// it: the owner raised `semanticSimilarity.defaultWeight` from 0 to **0.5 on 2026-09-10**, so this
/// runs for every reader who has not deliberately zeroed the axis, where it would have run for
/// almost nobody. The population the gate protects is now the reader who opted OUT.
///
/// The scan needs no shard — it reads only the bundled sign bits — so it queues no download, which
/// is worth stating now that it runs by default: the #926 question the default change does raise
/// belongs to the per-anchor generator's Tier-2 rerank, not here.
///
/// Version history:
///   1.0 — 2026-09-10: S-2, the project reach scan
///   1.1 — 2026-11-23: FRUS Explorer Light's S26a — FRUSCoreKit's, and public: the scan reads a
///          ``SemanticSimilarityHost``'s tiers and indexed volumes where it read the app's
///          `BundledSemanticVectors` and `AppState`; the app's `reach(seedKeys:weights:appState:)`
///          loads the bundled tiers, after the gate, as this did, and then calls this
///   1.2 — row L172 (the owner's answer 739): a document the reader holds in one edition of its volume isn't counted in the
///          other (``rowsHeldInAnotherEdition(held:index:corpus:pipeline:)``). A reader with the first edition of
///          `frus1951-54Iran` alone was told that its second had some 350 documents beyond their library; it has two
@MainActor
public enum SemanticProjectReach {

    /// The rank whose distance becomes each seed's own cut.
    ///
    /// `RelatedDocumentsEngine.candidatePoolFloor`, so a project's bar is the same bar the Related
    /// panel's S-3 section uses for a single document — the two surfaces are one feature and a
    /// reader moving between them should not meet two different definitions of "close".
    public nonisolated static let cutRank = 120

    /// How many volumes the caller is offered.
    public nonisolated static let volumeLimit = 5

    /// Whether the scan runs.
    ///
    /// Extracted for the reason `runsGenerator` was: so a test can drive the rule instead of
    /// grepping for it.
    ///
    /// - Parameter weights: The reader's tuning.
    /// - Returns: `true` when the reader has turned the semantic axis on.
    public nonisolated static func runsScan(weights: AxisWeights) -> Bool {
        weights[.semanticSimilarity] > 0
    }

    /// Ranks a project's off-index volumes.
    ///
    /// The host's bundled tiers must be loaded already: with either missing the finding is
    /// ``ProjectReach/none``. The scan reads no shard, and asks the host for none.
    ///
    /// - Parameters:
    ///   - seedKeys: The project's seed document keys, `"volumeId/documentId"`.
    ///   - weights: The reader's tuning — the consent gate.
    ///   - host: Holds the bundled vectors and the indexed-volume set.
    /// - Returns: The ranked finding, or ``ProjectReach/none`` when the axis is off, the artifacts
    ///   are unavailable, no seed carries a vector, or the pass was cancelled.
    public static func reach(
        seedKeys: [String], weights: AxisWeights, host: SemanticSimilarityHost
    ) async -> ProjectReach {
        guard runsScan(weights: weights) else { return .none }
        guard let corpus = host.corpusVectors,
              let index = host.index
        else { return .none }

        // Seeds → corpus rows. A seed whose volume is outside the artifact, or whose document has
        // no vector, is skipped exactly as the generator skips it; the pass reports how many were
        // actually probed so a caller never implies coverage it did not have.
        var probeRows: [Int] = []
        var probeSeeds: [String] = []
        for key in seedKeys {
            guard probeRows.count < SemanticMultiProbeScan.maxProbes else { break }
            guard let document = DocumentKey(compositeString: key),
                  let row = index.row(documentID: document.documentId, volumeID: document.volumeId)
            else { continue }
            probeRows.append(row)
            probeSeeds.append(key)
        }
        guard !probeRows.isEmpty else { return .none }

        let eligible = SemanticSimilarityGenerator.eligibleVolumeIDs(
            indexed: host.indexedVolumeIds, scope: nil)
        let order = Self.slotOrder(index.volumes)
        let copies = await Self.rowsHeldInAnotherEdition(
            held: eligible, index: index, corpus: corpus, pipeline: host.indexingPipeline)

        let scan = await runScan(probeRows: probeRows, corpus: corpus, index: index,
                                 eligible: eligible, copies: copies, groupStarts: order.starts)
        guard !scan.groups.isEmpty else { return .none }

        var leads: [ProjectReach.VolumeLead] = []
        leads.reserveCapacity(scan.groups.count)
        for group in scan.groups {
            guard group.slot < order.volumeIDs.count else { continue }
            leads.append(ProjectReach.VolumeLead(
                volumeID: order.volumeIDs[group.slot],
                documentCount: group.documentCount,
                reachingSeeds: group.reachingProbes))
        }
        return ProjectReach(
            volumes: rank(leads),
            documentCount: scan.admittedRows,
            seedsProbed: probeSeeds.count)
    }

    /// The rows of volumes the reader doesn't hold that print a document they hold in the volume's other edition, so
    /// that no surface calls it beyond their library (row L172).
    ///
    /// A held page that was withheld doesn't count (``WithheldPage``): the other edition may print it, as the second edition of
    /// `frus1951-54Iran` prints documents 148 and 149. What that edition prints can't be read on this device, but its vector
    /// can: a page withheld in both has the same vector in both, and is the same page. Measured on 2026-12-22 over the bundled
    /// vectors: 0 bits of 512 between the two for each of the 13 pages withheld in both editions, and 153 and 156 for
    /// documents 148 and 149.
    ///
    /// - Parameters:
    ///   - held: The volumes the reader holds.
    ///   - index: The bundled index.
    ///   - corpus: The bundled corpus tier.
    ///   - pipeline: The index the held pages are read from; without it, each held page counts.
    /// - Returns: The rows, none for a reader who holds neither or both of each pair.
    nonisolated static func rowsHeldInAnotherEdition(
        held: Set<String>, index: SemanticVectorIndex, corpus: SemanticCorpusVectors, pipeline: IndexingPipeline?
    ) async -> [Int] {
        let copies = index.editionCopies(ofHeld: held)
        guard !copies.isEmpty else { return [] }
        let withheld = await WithheldPage.keys(among: Set(copies.map { "\($0.heldVolumeID)/\($0.documentID)" }), in: pipeline)
        return copies.filter { copy in
            !withheld.contains("\(copy.heldVolumeID)/\(copy.documentID)")
                || SemanticRetrievalKernel.binarySimilarity(copy.row, copy.heldRow, in: corpus) == 1
        }.map(\.row)
    }

    /// The volumes in row order, as the two parallel arrays the scan partitions by.
    ///
    /// **This replaced a `Dictionary(uniqueKeysWithValues:)` keyed on `rowOffset`, which could
    /// trap.** Two volumes share a row offset exactly when one has zero documents, and that
    /// initialiser is a runtime crash on a duplicate key — on Project Home, on a path D-D made
    /// default-on. It was latent (the shipped index has 553 distinct offsets and its smallest
    /// volume, `frus1919Parisv13`, has 2 documents), which is the worst shape for a defect: nothing
    /// would have surfaced it until an artifact regeneration produced an empty volume.
    ///
    /// Returning the ids in the SAME order the starts are sorted in makes the lookup an index
    /// rather than a search, so there is no key to collide: the scan hands back a `slot` into
    /// `groupStarts`, and `volumeIDs[slot]` is that group's volume by construction. A duplicate
    /// offset now costs a zero-width group the scan admits nothing into, rather than a crash.
    ///
    /// - Parameter volumes: The bundled index's volume entries, in any order.
    /// - Returns: Row offsets ascending, and the volume ids in the same order.
    nonisolated static func slotOrder(
        _ volumes: [SemanticVectorsArtifacts.VolumeEntry]
    ) -> (starts: [Int], volumeIDs: [String]) {
        let ordered = volumes.sorted { $0.rowOffset < $1.rowOffset }
        return (ordered.map(\.rowOffset), ordered.map(\.volumeID))
    }

    /// The pass itself, off the main actor.
    ///
    /// `nonisolated` **and** `async`, which is what takes it off the actor while keeping it in the
    /// calling Task — so `Task.isCancelled` inside the scan is the recompute's own cancellation.
    /// `Task.detached` would have been wrong twice over: it does not inherit cancellation, and this
    /// is superseded on every project switch, so a reader flipping between projects could stack
    /// passes that nothing could stop.
    ///
    /// The held mask is built HERE rather than by the caller for the same reason the scan is: it is
    /// one byte per corpus row — 314,616 writes — which has no business on a frame.
    ///
    /// - Parameters:
    ///   - probeRows: The seeds' corpus rows.
    ///   - corpus: The mapped bundled tier.
    ///   - index: The bundled index, for the volume row blocks.
    ///   - eligible: Volume ids the reader holds.
    ///   - copies: Rows of other volumes that print a document they hold (``rowsHeldInAnotherEdition(held:index:corpus:pipeline:)``).
    ///   - groupStarts: Volume row offsets, ascending.
    /// - Returns: The raw finding.
    nonisolated private static func runScan(
        probeRows: [Int], corpus: SemanticCorpusVectors, index: SemanticVectorIndex,
        eligible: Set<String>, copies: [Int], groupStarts: [Int]
    ) async -> SemanticMultiProbeScan.Reach {
        var held = [UInt8](repeating: 0, count: index.documentCount)
        for volume in index.volumes where eligible.contains(volume.volumeID) {
            for row in volume.rowOffset..<(volume.rowOffset + volume.documentCount) {
                held[row] = 1
            }
        }
        for row in copies { held[row] = 2 }
        return SemanticMultiProbeScan.reach(
            probeRows: probeRows, in: corpus, held: held,
            cutRank: cutRank, groupStarts: groupStarts,
            isCancelled: { Task.isCancelled })
    }

    /// Ranks and truncates the volume leads.
    ///
    /// Pure and `nonisolated` so the rule is testable without an `AppState`. Reaching seeds first,
    /// documents second, `volumeID` last — the final key is a total order, so the list cannot
    /// reshuffle between two recomputes that found the same thing.
    ///
    /// - Parameter leads: The unranked leads.
    /// - Returns: At most ``volumeLimit`` leads, best first.
    nonisolated static func rank(_ leads: [ProjectReach.VolumeLead]) -> [ProjectReach.VolumeLead] {
        leads.sorted {
            if $0.reachingSeeds != $1.reachingSeeds { return $0.reachingSeeds > $1.reachingSeeds }
            if $0.documentCount != $1.documentCount { return $0.documentCount > $1.documentCount }
            return $0.volumeID < $1.volumeID
        }
        .prefix(volumeLimit)
        .map { $0 }
    }
}
