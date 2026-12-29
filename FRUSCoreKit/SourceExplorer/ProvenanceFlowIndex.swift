// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - ProvenanceFlowIndex

/// Where FRUS's editors sent the reader when they cross-referenced one document from another,
/// aggregated to the archival unit each document came from — the bundled `provenance-flow-index.json`
/// (#764).
///
/// ## Read this before rendering a cell
/// **94.6% of these references are footnotes.** Measured on the shipped corpus: 152,349 of 161,107
/// document-to-document references sit in an editor's note, and 8,758 in document body text. A
/// cell therefore says *the editors, annotating material from this collection, pointed the reader
/// at material from that one* — a real and unmapped thing, but **not** "these two archives cite
/// each other". Any surface built on this owes that sentence.
///
/// ## A reference by page counts too (index version 81, the owner's answer 739)
/// 83,209 of the references name a printed page, and each counts for the document that the app places the page on. The
/// volumes that cover the years before 1945 cite one another by page alone, so before this 255 of the 553 volumes had any
/// reference here, and now 527 have.
///
/// ## The two axes
/// - **Collections** (``collectionFlows``): 24,970 references between different collections over 5,055 pairs, from 317
///   volumes. The heaviest are legible: the Kennedy Library's National Security Files → Central Files (447, and 269 the
///   other way), the Nixon NSC Files → Central Files 1970–73 (402 and 295), and the Johnson Library's National Security
///   File → Central Files (322 and 194).
/// - **Classes** (``classFlows``): 28,092 references between different classes over 15,079 pairs, 1.9 a pair, from
///   370 volumes. The largest single cell is 117 (`740.00119` → `740.00119-EW`), and the top 100 pairs hold 10.4% of the axis,
///   against 40.4% on the collections'.
///
/// Flows draws each axis by itself since row L188 (the owner's answer 947): the class axis as *Between central files*, one
/// file at a time or the heaviest pairs. A reference whose two ends are on different axes, some 9,000 of them, is on neither.
///
/// Version history:
///   1.0 — Session 2026-08-08: #764
///   1.1 — 2026-11-08 (FRUS Explorer Light, S22a): moved into FRUSCoreKit, public with its decoder, and
///          loaded from a URL the host gives (`init(contentsOf:)`); `ProvenanceFlowIndexStore`, which
///          reads the app's bundle, stays in the app (`ProvenanceFlowIndexStore.swift`)
///   1.2 — 2026-12-06 (row L118, the owner's answer 260): `seriesCount`, its count and the day it was counted
///   1.3 — 2026-12-22 (row L171, the owner's answers 739 and 798): references by a printed page are in the file, and
///          `AxisCoverage.volumesBetweenUnits` says how many volumes lead from one unit to another
///   1.4 — 2026-12-29 (row L188, the owner's answer 947): the class axis is read too, by the look-ups that name a class key
public struct ProvenanceFlowIndex: Decodable, Sendable {

    /// One ordered (source → target) pair and its reference count.
    struct Flow: Decodable, Sendable {
        /// Index of the source unit in its vocabulary.
        let source: Int
        /// Index of the target unit.
        let target: Int
        /// References running along the pair.
        let count: Int

        /// Whether both ends are the same unit — excluded from display, retained for disclosure.
        var isSameUnit: Bool { source == target }

        enum CodingKeys: String, CodingKey {
            case source = "s"
            case target = "t"
            case count = "n"
        }
    }

    /// What one axis reached.
    struct AxisCoverage: Decodable, Sendable {
        /// References with a unit at both ends.
        let joinedReferences: Int
        /// Of those, references whose ends are the same unit.
        let sameUnitReferences: Int
        /// Distinct ordered pairs stored.
        let pairCount: Int
        /// Distinct units at either end.
        let unitCount: Int
        /// Volumes with a reference from one unit to a different one, or `nil` in a file made before index version 81.
        let volumesBetweenUnits: Int?

        /// References a flow diagram can actually draw.
        var betweenUnitReferences: Int { joinedReferences - sameUnitReferences }
    }

    /// The funnel from every reference in the corpus down to the joinable edges.
    struct Coverage: Decodable, Sendable {
        /// Volumes scanned.
        let volumesScanned: Int
        /// Volumes contributing at least one edge.
        let volumesWithEdges: Int
        /// Every `<ref target>` harvested.
        let referencesScanned: Int
        /// References inside a document div.
        let referencesInsideDocuments: Int
        /// References resolving to a real document in a manifest volume.
        let documentEdges: Int
        /// Of those, references whose ends share a volume.
        let sameVolumeEdges: Int
        /// Of those, references carried by a footnote rather than body text.
        let footnoteEdges: Int
        /// The collection axis.
        let collections: AxisCoverage
        /// The class axis.
        let classes: AxisCoverage
    }

    /// Artifact schema version.
    let schemaVersion: Int
    /// Generation date stamp.
    let generated: String
    /// Authority collection ids at either end of a collection flow, sorted.
    let collectionIds: [String]
    /// Class keys at either end of a class flow, sorted.
    let classKeys: [String]
    /// Collection-to-collection flows.
    let collectionFlows: [Flow]
    /// Class-to-class flows, which Flows draws between central files.
    let classFlows: [Flow]
    /// The funnel.
    let coverage: Coverage

    /// How many volumes this file counted, and the day it counted them: what an archival export that claims the whole
    /// series from it names (row L118, the owner's answer 260). `nil` when `generated` is not a day.
    public var seriesCount: AnalyticsProvenance.SeriesCount? {
        AnalyticsProvenance.SeriesCount(generated: generated, volumes: coverage.volumesScanned)
    }

    // MARK: - Lookups

    /// References **out of** a collection, to other collections, heaviest first.
    ///
    /// Same-unit flows are excluded, because a collection referencing itself is not a hand-off —
    /// but they are 59% of the joined references, which is why ``Coverage`` keeps the number.
    func outgoingFlows(fromCollectionId id: String) -> [(collectionId: String, count: Int)] {
        guard let index = collectionIds.firstIndex(of: id) else { return [] }
        return collectionFlows
            .filter { $0.source == index && !$0.isSameUnit }
            .sorted { $0.count > $1.count }
            .map { (collectionIds[$0.target], $0.count) }
    }

    /// References **into** a collection, from other collections, heaviest first.
    func incomingFlows(toCollectionId id: String) -> [(collectionId: String, count: Int)] {
        guard let index = collectionIds.firstIndex(of: id) else { return [] }
        return collectionFlows
            .filter { $0.target == index && !$0.isSameUnit }
            .sorted { $0.count > $1.count }
            .map { (collectionIds[$0.source], $0.count) }
    }

    /// References from a collection to itself — the number the "between units only" disclosure
    /// has to quote.
    func sameUnitReferences(forCollectionId id: String) -> Int {
        guard let index = collectionIds.firstIndex(of: id) else { return 0 }
        return collectionFlows.first { $0.source == index && $0.target == index }?.count ?? 0
    }

    /// References **out of** a central file, to other files, in the index's own order.
    func outgoingFlows(fromClassKey key: String) -> [(key: String, count: Int)] {
        guard let index = classKeys.firstIndex(of: key) else { return [] }
        return classFlows.filter { $0.source == index && !$0.isSameUnit && classKeys.indices.contains($0.target) }
            .map { (classKeys[$0.target], $0.count) }
    }

    /// References **into** a central file, from other files, in the index's own order.
    func incomingFlows(toClassKey key: String) -> [(key: String, count: Int)] {
        guard let index = classKeys.firstIndex(of: key) else { return [] }
        return classFlows.filter { $0.target == index && !$0.isSameUnit && classKeys.indices.contains($0.source) }
            .map { (classKeys[$0.source], $0.count) }
    }

    /// References from a central file to itself, which the diagram leaves out and its caption counts.
    func sameUnitReferences(forClassKey key: String) -> Int {
        guard let index = classKeys.firstIndex(of: key) else { return 0 }
        return classFlows.first { $0.source == index && $0.target == index }?.count ?? 0
    }
}

// MARK: - Loading

extension ProvenanceFlowIndex {

    /// The flow index in the `provenance-flow-index.json` at `url`, decoded as `ProvenanceFlowIndexStore`
    /// decodes the copy bundled with the app, for a host that keeps the file elsewhere.
    public init(contentsOf url: URL) throws {
        self = try JSONDecoder().decode(ProvenanceFlowIndex.self, from: Data(contentsOf: url))
    }
}
