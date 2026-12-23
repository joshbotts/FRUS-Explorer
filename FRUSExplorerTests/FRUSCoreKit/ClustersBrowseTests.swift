// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
// The package builds SemanticVectorsKit as a module of its own; Xcode compiles it into the app.
#if canImport(SemanticVectorsKit)
import SemanticVectorsKit
#endif

// MARK: - ClustersAxisTests

/// Pins the Semantic Clusters axis's pure logic (#1051 B-7): ordering, the era
/// mini-histogram, the honesty caption, the digest guard, and — against the LIVE bundled
/// artifacts — the membership enumeration the drill and the capture both ride.
///
/// The membership test drives the REAL reader over a binary built by the REAL packer
/// (`SemanticMapArtifacts.mapBinary`), and then the real bundled artifact — never a
/// hand-rolled byte layout that could agree with the test and disagree with the shipped
/// file.
///
/// Version history:
///   1.0 — #1051 B-7: initial implementation
///   1.1 — 2026-11-24: FRUS Explorer Light's S28a — moved into the kit's suites with the axis, the bundled
///          files read through `SemanticMapFixture`, the digest's rule the kit's `SemanticMapReveal`'s;
///          the browse save's capture and description
@Suite("Clusters browse axis (#1051 B-7)")
struct ClustersAxisTests {

    private func cluster(id: Int, count: Int,
                         terms: [String] = ["a", "b", "c", "d"],
                         eraCounts: [String: Int] = [:]) -> SemanticMapArtifacts.Cluster {
        .init(id: id, terms: terms, documentCount: count,
              centreX: 0, centreY: 0, eraCounts: eraCounts)
    }

    // MARK: Ordering and labels

    /// Fixture chosen so id order ALONE yields the wrong answer: count-desc must move
    /// cluster 1 last, and only then does the id tiebreak order the tied pair.
    @Test("The index orders largest first, artifact id as the tiebreak")
    func orderedIsLargestFirst() {
        let ordered = ClustersAxis.ordered([
            cluster(id: 1, count: 5), cluster(id: 3, count: 9), cluster(id: 2, count: 9),
        ])
        #expect(ordered.map(\.id) == [2, 3, 1], """
            Got \(ordered.map(\.id)). The labels are machine terms with no alphabetical \
            meaning, so size is the one predictable order — and the tied pair must fall \
            back to artifact id, not stay in input order.
            """)
    }

    @Test("The row label is all four terms; the map-style name is the map's three")
    func labels() {
        let c = cluster(id: 0, count: 1, terms: ["shah", "iran", "iranian", "mosadeq"])
        #expect(ClustersAxis.rowLabel(c) == "shah · iran · iranian · mosadeq")
        #expect(ClustersAxis.mapStyleName(c) == "shah iran iranian",
                "corpus names must match the map's region naming so both save paths read alike")
    }

    // MARK: Era mini-histogram

    @Test("Every era keeps its slot; zero-count eras never peak")
    func eraBarsSlots() {
        let bars = ClustersAxis.eraBars(["1": 3])
        #expect(bars.count == CoverageEra.allCases.count,
                "zero-count eras keep their slot so histograms are positionally comparable")
        #expect(bars.map(\.count) == [0, 3, 0, 0])
        #expect(bars.map(\.isPeak) == [false, true, false, false],
                "a single non-zero bar is the only peak — zero bars must never be accented")
    }

    /// A three-way tie: exactly two peaks, and they go to the EARLIER slots.
    @Test("Peak ties resolve to the earlier era, and only two bars ever peak")
    func eraBarsPeakTies() {
        let bars = ClustersAxis.eraBars(["0": 40, "1": 40, "2": 40])
        #expect(bars.map(\.isPeak) == [true, true, false, false])
        #expect(bars.filter(\.isPeak).count == 2)
    }

    @Test("Non-era keys pool into a trailing bar, and the bars account for every document")
    func eraBarsPooling() {
        let counts = ["0": 5, "unknown": 7]
        let bars = ClustersAxis.eraBars(counts)
        #expect(bars.count == CoverageEra.allCases.count + 1,
                "the pooled bar exists only when the artifact carries non-era keys")
        #expect(bars.last?.era == nil)
        #expect(bars.last?.count == 7)
        #expect(bars.map(\.count).reduce(0, +) == counts.values.reduce(0, +),
                "dropping a key would make the histogram disagree with the row's count")

        #expect(ClustersAxis.eraBars(["0": 5]).count == CoverageEra.allCases.count,
                "no pooled bar when every key is an era")
    }

    // MARK: The honesty caption

    @Test("The caption computes its figures from the artifact, grouping separators included")
    func indexCaption() {
        let caption = ClustersAxis.indexCaption(
            clusterCount: 179, unclusteredCount: 88_207, documentCount: 314_483)
        // Interpolated Ints in String(localized:) localize WITH grouping separators
        // (the B-4 lesson), so the assertions use .formatted() forms.
        #expect(caption.contains(179.formatted()))
        #expect(caption.contains(88_207.formatted()))
        #expect(caption.contains("28.0"), "88,207 of 314,483 is 28.0% to one decimal")
        #expect(caption.contains("not a subject heading"),
                "the labels-are-sampled-terms disclosure is mandatory (A-8)")
        #expect(caption.contains("by the era each one’s volume covers, not by its own date"),
                "the era disclosure travels with every era histogram (A-8)")
        #expect(caption.hasPrefix("An AI model and a clustering algorithm grouped the series’ documents into"),
                "it says who made the clusters, before anything they are (row L176, answer 831)")
        #expect(caption.hasSuffix("Another 88,207 documents (28.0%) belong to no cluster, so they aren’t in this list."))
        #expect(ClustersAxis.indexCaption(clusterCount: 1, unclusteredCount: 1, documentCount: 314_483)
            .hasSuffix("Another 1 document (0.0%) belongs to no cluster, so it isn’t in this list."))
        // The map calls the same groups regions, so the list says so (row L172, the owner's answer 745), at one cluster too.
        for count in [1, 179] {
            #expect(ClustersAxis.indexCaption(clusterCount: count, unclusteredCount: 88_207, documentCount: 314_483)
                .contains("not a subject heading. The semantic map draws each cluster as a colored region."),
                    "\(count)")
        }
    }

    @Test("A zero-document artifact cannot divide by zero")
    func indexCaptionZeroDenominator() {
        _ = ClustersAxis.indexCaption(clusterCount: 0, unclusteredCount: 0, documentCount: 0)
    }

    // MARK: The digest guard

    /// The comparison's MECHANICS only — equality, and that either side missing refuses.
    ///
    /// **This test cannot see the release scenario, and its message used to claim it could.**
    /// It compared `"abc"` against `"def"` under the words *"ids re-mint per generation"*, which is
    /// a tautology: in the scenario those words describe, the two strings are IDENTICAL. Anyone
    /// grepping the suite for that protection found this and concluded it was covered. R-1b found
    /// it was not. `regionFocusRefusedAcrossRelayout` below is the test those words belong to.
    @Test("The digest guard's mechanics: equal applies, unequal or missing refuses")
    func regionFocusDigestGuard() {
        #expect(SemanticMapReveal.regionFocusApplies(requestDigest: "abc", artifactDigest: "abc"))
        #expect(!SemanticMapReveal.regionFocusApplies(requestDigest: "abc", artifactDigest: "def"))
        #expect(!SemanticMapReveal.regionFocusApplies(requestDigest: nil, artifactDigest: "abc"))
        #expect(!SemanticMapReveal.regionFocusApplies(requestDigest: "abc", artifactDigest: nil))
    }

    /// R-1b: a cluster focus minted before a relayout must not apply after it — driven against
    /// the SHIPPED artifact, because the whole difficulty is that the obvious pin does not move.
    ///
    /// Adding a volume re-runs the layout stage and re-derives every cluster id, then repacks
    /// under the **same vector family** — the release plan requires that, and `EXPECT_DIGEST`
    /// enforces it. So a guard on `provenanceDigest` sees no change across precisely the event
    /// that invalidates every id. This test asserts the two families are EQUAL, which is what
    /// makes the refusal below meaningful rather than trivially true.
    @Test("A cluster focus is refused across a relayout that keeps the vector family")
    func regionFocusRefusedAcrossRelayout() throws {
        let url = try SemanticMapFixture.resource("semantic-map-index", "json")
        let raw = try Data(contentsOf: url)
        let shipped = try JSONDecoder().decode(SemanticMapArtifacts.MapIndex.self, from: raw)

        // The next release, modelled on the artifact itself: same family pin, new generation.
        var object = try #require(JSONSerialization.jsonObject(with: raw) as? [String: Any])
        object["generated"] = "2099-01-01"
        let rebuilt = try JSONDecoder().decode(
            SemanticMapArtifacts.MapIndex.self,
            from: JSONSerialization.data(withJSONObject: object))

        #expect(rebuilt.provenanceDigest == shipped.provenanceDigest, """
            The premise: a relayout keeps the vector family. If this ever fails the scenario has \
            changed and the rest of this test no longer measures what it claims.
            """)
        #expect(rebuilt.layoutIdentity != shipped.layoutIdentity,
                "the layout identity must move when the family digest does not")

        #expect(SemanticMapReveal.regionFocusApplies(requestDigest: shipped.layoutIdentity,
                                                    artifactDigest: shipped.layoutIdentity))
        #expect(!SemanticMapReveal.regionFocusApplies(requestDigest: shipped.layoutIdentity,
                                                     artifactDigest: rebuilt.layoutIdentity), """
            A focus minted before the relayout applied after it — it would land on whatever \
            different cluster now wears that id, which is the NVR §4.5 hazard this guard exists \
            to prevent.
            """)

        // The defect itself, pinned so nobody "simplifies" the guard back onto the family digest.
        #expect(SemanticMapReveal.regionFocusApplies(requestDigest: shipped.provenanceDigest,
                                                    artifactDigest: rebuilt.provenanceDigest), """
            Documents what R-1b found: a guard comparing the vector family digest PASSES across a \
            relayout. This assertion is expected to hold; it is here so that a change making it \
            fail is noticed as a change of premise, not as a fix.
            """)
    }

    // MARK: The browse save

    @Test("A cluster's capture is capped at the record's budget, counts the whole, and is named as the map names it")
    func captureIsCappedAndNamed() {
        // More documents than a corpus holds, whatever its limit is: the fixture's 9,000 were over 7,500 and under 15,000 (L178).
        let count = SemanticMapPicking.corpusCaptureLimit + 1_500
        let region = cluster(id: 5, count: count, terms: ["shah", "iran", "iranian", "mosadeq"])
        let keys = (0..<count).map { "v/d\($0)" }
        let capture = ClustersAxis.capture(keys: keys, cluster: region)
        #expect(capture.documentKeys == Array(keys.prefix(SemanticMapPicking.corpusCaptureLimit)))
        #expect(capture.total == count)
        #expect(capture.isTruncated)
        #expect(capture.regionNames == ["shah iran iranian"])
        #expect(!ClustersAxis.capture(keys: ["v/d1"], cluster: region).isTruncated)
        #expect(ClustersAxis.corpusSourceDescription == "Semantic cluster, browsed")
    }

    // MARK: Membership enumeration — the real packer, the real reader

    private static let syntheticProvenance = SemanticVectorsArtifacts.Provenance(
        model: "test-model", modelFileSHA256: String(repeating: "0", count: 64),
        nativeDims: 8, shippingDims: 8, chunkChars: 100, overlapChars: 10,
        prefix: "p ", pooling: "mean", quantization: "int8")

    /// Packs a tiny map with the REAL packer, reads it with the REAL reader, and checks
    /// the one-pass enumeration against hand-countable membership — including that the
    /// unclustered marker is refused and an unrepresentable id returns nothing.
    @Test("Membership enumeration agrees with the packed placements")
    func membershipAgainstSyntheticBinary() throws {
        let placements: [SemanticMapArtifacts.Placement] = [
            .init(x: 0, y: 0, cluster: 1),
            .init(x: 1, y: 1, cluster: 0),
            .init(x: 2, y: 2, cluster: 1),
            .init(x: 3, y: 3, cluster: SemanticMapArtifacts.unclustered),
            .init(x: 4, y: 4, cluster: 1),
        ]
        let data = SemanticMapArtifacts.mapBinary(
            placements: placements, clusterCount: 2, gridExtent: 100,
            provenance: Self.syntheticProvenance)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("clusters-test-\(UUID().uuidString).bin")
        try data.write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        let map = try SemanticMapVectors(
            contentsOf: url, provenance: Self.syntheticProvenance, expectedDocumentCount: 5)

        let one = ClustersAxis.membershipRows(in: map, clusterId: 1)
        #expect(one.rows == [0, 2, 4])
        #expect(one.total == 3)

        let zero = ClustersAxis.membershipRows(in: map, clusterId: 0)
        #expect(zero.rows == [1])

        let unclustered = ClustersAxis.membershipRows(
            in: map, clusterId: Int(SemanticMapArtifacts.unclustered))
        #expect(unclustered.rows.isEmpty && unclustered.total == 0,
                "the unclustered marker is not a cluster and must enumerate nothing")

        let unrepresentable = ClustersAxis.membershipRows(in: map, clusterId: 70_000)
        #expect(unrepresentable.rows.isEmpty,
                "an id outside UInt16 must return nothing, not trap in the conversion")
    }

    // MARK: The live bundled artifacts

    private static func bundledMapIndex() throws -> SemanticMapArtifacts.MapIndex {
        let url = try SemanticMapFixture.resource("semantic-map-index", "json")
        return try JSONDecoder().decode(SemanticMapArtifacts.MapIndex.self,
                                        from: Data(contentsOf: url))
    }

    /// The partition invariant the caption depends on: every placed document is in
    /// exactly one cluster or unclustered, so the counts must sum exactly.
    @Test("The shipped artifact's cluster counts partition the corpus")
    func shippedArtifactPartitions() throws {
        let index = try Self.bundledMapIndex()
        #expect(!index.clusters.isEmpty)
        let clustered = index.clusters.map(\.documentCount).reduce(0, +)
        #expect(clustered + index.layout.unclusteredCount == index.documentCount, """
            \(clustered) clustered + \(index.layout.unclusteredCount) unclustered != \
            \(index.documentCount) placed. The index caption states all three figures, so \
            a regeneration that broke this identity would ship a self-contradicting screen.
            """)
        #expect(index.clusters.allSatisfy { !$0.terms.isEmpty },
                "a cluster with no terms would render an empty row label")
        let ordered = ClustersAxis.ordered(index.clusters)
        #expect(ordered.count == index.clusters.count, "ordering must not drop a cluster")
        #expect(Set(ordered.map(\.id)).count == ordered.count, "no duplication")
        for cluster in index.clusters {
            let bars = ClustersAxis.eraBars(cluster.eraCounts)
            #expect(bars.map(\.count).reduce(0, +) == cluster.eraCounts.values.reduce(0, +),
                    "cluster \(cluster.id): the histogram must account for every counted document")
        }
    }

    /// The drill's enumeration against the SHIPPED binary: for the largest cluster and
    /// two more, the one-pass scan must find exactly the count the 25KB index states —
    /// the two artifacts describing the same membership is what makes the list level's
    /// counts and the drill's rows the same truth.
    @Test("The shipped binary's membership matches the shipped index's counts")
    func shippedMembershipMatchesCounts() throws {
        let mapIndex = try Self.bundledMapIndex()
        let vectorsURL = try SemanticMapFixture.resource("semantic-vectors-index", "json")
        let vectorsFile = try JSONDecoder().decode(SemanticVectorsArtifacts.Index.self,
                                                   from: Data(contentsOf: vectorsURL))
        #expect(mapIndex.provenanceDigest == vectorsFile.provenanceDigest,
                "the bundled pair must be one generation — mixing is refused at runtime")
        let binURL = try SemanticMapFixture.resource("semantic-map", "bin")
        let map = try SemanticMapVectors(contentsOf: binURL,
                                         provenance: vectorsFile.provenance,
                                         expectedDocumentCount: vectorsFile.documentCount)
        let vectorIndex = SemanticVectorIndex(file: vectorsFile)

        let bysize = ClustersAxis.ordered(mapIndex.clusters)
        let sample = [bysize.first, bysize.dropFirst(bysize.count / 2).first, bysize.last]
            .compactMap { $0 }
        for cluster in sample {
            let found = ClustersAxis.membershipRows(in: map, clusterId: cluster.id)
            #expect(found.total == cluster.documentCount, """
                cluster \(cluster.id): the binary enumerates \(found.total) members but the \
                index states \(cluster.documentCount) — the list level and the drill would \
                show different truths.
                """)
            let keys = ClustersAxis.documentKeys(rows: found.rows, index: vectorIndex)
            #expect(keys.count == found.rows.count,
                    "cluster \(cluster.id): every row must resolve to a document key")
            #expect(keys.allSatisfy { $0.split(separator: "/", maxSplits: 1).count == 2 },
                    "keys must be volumeId/documentId composites")
        }
    }
}

// MARK: - SemanticMapRequestFocusTests

/// Pins the cluster-focus fields added to `SemanticMapRequest` (#1051 B-7).
///
/// Version history:
///   1.0 — #1051 B-7: initial implementation
@Suite("Semantic map request cluster focus (#1051 B-7)")
struct SemanticMapRequestFocusTests {

    @Test("The focus fields round-trip through Codable")
    func focusRoundTrips() throws {
        let request = SemanticMapRequest(
            volumeIDs: nil, scopeLabel: nil,
            lensRawValue: "cluster",
            focusClusterID: 8, focusClusterDigest: "a726ca60")
        let data = try JSONEncoder().encode(request)
        let decoded = try JSONDecoder().decode(SemanticMapRequest.self, from: data)
        #expect(decoded == request)
        #expect(decoded.focusClusterID == 8)
        #expect(decoded.focusClusterDigest == "a726ca60")
    }

    /// A payload written before the fields existed — a restored window from an older
    /// build — must decode with `nil` focus, not fail.
    @Test("An older payload without the focus fields decodes unchanged")
    func olderPayloadDecodes() throws {
        let older = Data(#"{"lensRawValue":"cluster"}"#.utf8)
        let decoded = try JSONDecoder().decode(SemanticMapRequest.self, from: older)
        #expect(decoded.focusClusterID == nil)
        #expect(decoded.focusClusterDigest == nil)
        #expect(decoded.lensRawValue == "cluster")
    }

    /// The focus is part of the window identity, like `focusDocumentKey` — two different
    /// cluster focuses must not be `openWindow`-equal, or the second tap focuses the
    /// first window and appears to do nothing.
    @Test("The focus participates in identity")
    func focusIsIdentity() {
        let base = SemanticMapRequest.wholeCorpus
        let focused = SemanticMapRequest(
            volumeIDs: nil, scopeLabel: nil,
            lensRawValue: SemanticMapLens.cluster.rawValue,
            focusClusterID: 8, focusClusterDigest: "d")
        #expect(base != focused)
        #expect(focused != SemanticMapRequest(
            volumeIDs: nil, scopeLabel: nil,
            lensRawValue: SemanticMapLens.cluster.rawValue,
            focusClusterID: 9, focusClusterDigest: "d"))
    }
}
