// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import Foundation
import Testing
#if canImport(CoreGraphics)
import CoreGraphics
#endif
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
import SwiftUI
import UIKit
@testable import FRUSExplorer
#endif

// MARK: - ArchivalNetworkBuilderTests

/// The Network mode's neighbourhood derivation and its deterministic layout (#765 stage 2).
///
/// Version history:
///   1.0 — Session 2026-08-09: #765 stage 2
///   1.1 — index version 69: a file with no subject number folds to its category, a node apart
///          from the category's numbered files
///   1.2 — 2026-12-21 (row L169, the owner's answer 732): the Central Files keep their circle where no class passes
///          the slider
@Suite("Archival analytics — network derivation")
struct ArchivalNetworkBuilderTests {

    // MARK: - Fixtures

    private func record(_ id: String, name: String, repository: String? = nil,
                        lot: String? = nil, volumes: [String]) -> AuthorityCollectionRecord {
        AuthorityCollectionRecord(id: id, name: name, repository: repository, lotFileNorm: lot,
                                  volumeIds: volumes)
    }

    private func usage(volumes: [String],
                       collections: [(String, [Int], [Int])],
                       classes: [(String, [Int], [Int])] = []) throws -> CollectionUsageIndex {
        let collectionIds = collections.map(\.0).sorted()
        let classKeys = classes.map(\.0).sorted()
        func rows(_ source: [(String, [Int], [Int])], keys: [String]) -> [[String: Any]] {
            source.compactMap { key, vols, counts in
                guard let index = keys.firstIndex(of: key) else { return nil }
                return ["k": index, "v": vols, "n": counts]
            }
        }
        let payload: [String: Any] = [
            "schemaVersion": 1, "generated": "2026-08-09", "volumes": volumes,
            "volumeNoteCounts": volumes.map { _ in 0 },
            "collectionIds": collectionIds, "classKeys": classKeys, "categories": [],
            "collections": rows(collections, keys: collectionIds),
            "classes": rows(classes, keys: classKeys), "volumeCategories": [],
            "coverage": ["volumesScanned": volumes.count, "volumesWithNotes": volumes.count,
                          "noteCount": 0, "notesInACollection": 0, "notesWithAClassKey": 0,
                          "authorityCollectionCount": collectionIds.count,
                          "authorityCollectionsReached": collectionIds.count],
        ]
        return try JSONDecoder().decode(
            CollectionUsageIndex.self,
            from: try JSONSerialization.data(withJSONObject: payload))
    }

    // MARK: - The measure the design specified does not survive its own data

    @Test("A tiny subset collection does not outrank a real neighbour")
    func smallSubsetsDoNotWin() {
        // This is the defect that forced the measure change. Under the approved overlap
        // coefficient (shared ÷ the SMALLER list), `tiny` scores exactly 1.000 — the maximum —
        // because both of its volumes are inside the focus's. Measured on the shipped authority,
        // that is not an edge case: the top eight neighbours of the Whitman File under that
        // weighting are all two-to-seven-volume lot files at 1.000, and no threshold removes
        // them, because they sit at the top of the scale.
        let focus = record("f", name: "Focus", volumes: (1...20).map { "v\($0)" })
        let tiny = record("tiny", name: "Tiny", volumes: ["v1", "v2"])
        let peer = record("peer", name: "Peer", volumes: (1...18).map { "v\($0)" })
        let graph = ArchivalNetworkBuilder.graph(
            focus: focus, in: [focus, tiny, peer], usage: nil, measure: .sharedVolumes,
            minimumRelativeStrength: 0, expansion: .collapsed)
        #expect(graph.nodes.first?.id == "peer", """
            The strongest neighbour is \(graph.nodes.first?.id ?? "none"). `tiny` shares two of \
            the focus's twenty volumes and `peer` shares eighteen; a measure that ranks tiny \
            first is measuring smallness.
            """)
        let tinyStrength = graph.nodes.first { $0.id == "tiny" }?.relativeStrength ?? 1
        #expect(tinyStrength < 0.3, "tiny scored \(tinyStrength) of the strongest link")
    }

    @Test("The threshold is relative, so one slider serves both measures")
    func thresholdIsRelative() throws {
        let focus = record("f", name: "Focus", volumes: ["v1", "v2", "v3", "v4"])
        let strong = record("strong", name: "Strong", volumes: ["v1", "v2", "v3", "v4"])
        let weak = record("weak", name: "Weak", volumes: ["v1", "v2", "x1", "x2", "x3", "x4"])
        let all = [focus, strong, weak]

        let wide = ArchivalNetworkBuilder.graph(
            focus: focus, in: all, usage: nil, measure: .sharedVolumes,
            minimumRelativeStrength: 0.1, expansion: .collapsed)
        #expect(wide.nodes.count == 2)
        #expect(wide.nodes.first?.relativeStrength == 1.0, "the strongest link is the unit")

        let narrow = ArchivalNetworkBuilder.graph(
            focus: focus, in: all, usage: nil, measure: .sharedVolumes,
            minimumRelativeStrength: 0.5, expansion: .collapsed)
        #expect(narrow.nodes.map(\.id) == ["strong"], """
            Raising the threshold left \(narrow.nodes.map(\.id)). The weak partner scores a \
            quarter of the strong one and must drop out at a half.
            """)
        #expect(narrow.partnersTotal == 2, "the total is what was co-cited, not what survived")
        #expect(narrow.nodesAboveThreshold == 1)
    }

    // MARK: - An unknown joint count is not a zero (#1467)

    /// The three partners the issue asks for, around one counted focus: `nr` has no usage row (the
    /// count is unknown), `rz` has a row but no volume where both supplied a document (a measured
    /// 0), and `ov` overlaps (a measured N). Under the default Shared volumes measure all three are
    /// drawn — which is how the unknown one used to print "together they supplied 0 documents".
    @Test("A partner with no usage row has no joint count, and its sentence says so")
    func unknownJointCountIsNotZero() throws {
        let focus = record("f", name: "S/P – NSC Files: Lot 62 D 1", volumes: ["v1", "v2", "v3"])
        let noRow = record("nr", name: "Whitman File", volumes: ["v1", "v2"])
        let rowNoOverlap = record("rz", name: "Row Without Overlap", volumes: ["v1", "v2"])
        let overlap = record("ov", name: "Overlapping", volumes: ["v1", "v2"])
        let index = try usage(volumes: ["v1", "v2", "v3", "x9"], collections: [
            ("f", [0, 1], [10, 4]),
            ("rz", [3], [7]),          // documents only in x9, a volume the focus never cites
            ("ov", [0, 1], [3, 9]),    // min(10,3) + min(4,9) = 7
        ])
        let graph = ArchivalNetworkBuilder.graph(
            focus: focus, in: [focus, noRow, rowNoOverlap, overlap], usage: index,
            measure: .sharedVolumes, minimumRelativeStrength: 0, expansion: .collapsed)
        let nodes = Dictionary(uniqueKeysWithValues: graph.nodes.map { ($0.id, $0) })
        let unknown = try #require(nodes["nr"])
        let zero = try #require(nodes["rz"])
        let counted = try #require(nodes["ov"])

        #expect(unknown.sharedDocumentCount == nil)
        #expect(zero.sharedDocumentCount == 0)
        #expect(counted.sharedDocumentCount == 7)

        // The words are the owner's (row L176, answer 834): the card said that the two "jointly supplied" their documents,
        // and no document is counted for both.
        let us = Locale(identifier: "en_US")
        let cited = "Both this collection and S/P – NSC Files: Lot 62 D 1 are cited in 2 volumes. "
        let how = ": for each of those volumes, the app takes the smaller of the two collections’ document counts, and adds these "
            + "up. No document is counted for both."
        #expect(ArchivalNetworkBuilder.cardDetail(for: unknown, in: graph, usage: index, locale: us)
                == cited + "The app matched no document to this collection, so it can’t count their shared documents.")
        #expect(ArchivalNetworkBuilder.cardDetail(for: zero, in: graph, usage: index, locale: us)
                == cited + "Their shared documents come to 0" + how)
        #expect(ArchivalNetworkBuilder.cardDetail(for: counted, in: graph, usage: index, locale: us)
                == cited + "Their shared documents come to 7" + how)
    }

    /// When the FOCUS has no usage row, no partner has a joint count, and the sentence names the
    /// focus as the uncounted side — "this collection" would blame the partner.
    @Test("A focus with no usage row counts no partner, and the sentence names the focus")
    func uncountedFocusNamesTheFocus() throws {
        let focus = record("f", name: "Whitman File", volumes: ["v1", "v2"])
        let partner = record("p", name: "Partner", volumes: ["v1", "v2"])
        let index = try usage(volumes: ["v1", "v2"], collections: [("p", [0, 1], [5, 5])])
        let graph = ArchivalNetworkBuilder.graph(
            focus: focus, in: [focus, partner], usage: index, measure: .sharedVolumes,
            minimumRelativeStrength: 0, expansion: .collapsed)
        let node = try #require(graph.nodes.first { $0.id == "p" })
        #expect(node.sharedDocumentCount == nil)
        let text = ArchivalNetworkBuilder.cardDetail(for: node, in: graph, usage: index)
        #expect(text == "Both this collection and Whitman File are cited in 2 volumes. The app matched no document to Whitman File, "
            + "so it can’t count their shared documents.")
    }

    /// The class branch: a class square's own row always exists, so its joint count is unknown
    /// exactly when the focus has none — and known (a real sum) when it has one.
    @Test("A class square's joint count is unknown exactly when the focus is uncounted")
    func classCountFollowsTheFocus() throws {
        let umbrella = record(ArchivalCollectionsData.umbrellaCollectionId,
                              name: "Central Files", repository: "Department of State",
                              volumes: ["v1", "v2"])
        let counted = record("f", name: "Focus", volumes: ["v1", "v2"])
        let uncounted = record("u", name: "Uncounted Focus", volumes: ["v1", "v2"])
        let index = try usage(volumes: ["v1", "v2"], collections: [
            ("f", [0, 1], [10, 10]),
            (ArchivalCollectionsData.umbrellaCollectionId, [0, 1], [900, 900]),
        ], classes: [("763.72", [0, 1], [40, 3])])
        func classNode(_ focus: AuthorityCollectionRecord) throws -> (node: ArchivalNetworkNode, card: String) {
            let graph = ArchivalNetworkBuilder.graph(
                focus: focus, in: [focus, umbrella], usage: index, measure: .sharedVolumes,
                minimumRelativeStrength: 0, expansion: .decimalClasses)
            let node = try #require(graph.nodes.first { $0.kind == .centralFileClass })
            return (node, ArchivalNetworkBuilder.cardDetail(for: node, in: graph, usage: index))
        }
        #expect(try classNode(counted).node.sharedDocumentCount == 13)   // min(10,40) + min(10,3)
        #expect(try classNode(uncounted).node.sharedDocumentCount == nil)
        // A square is a class, and no collection, so its card doesn't call it one (row L176).
        #expect(try classNode(counted).card == "Both this class and Focus are cited in 2 volumes. Their shared documents come to 13: "
            + "for each of those volumes, the app takes the smaller of their two document counts, and adds these up. No document is "
            + "counted for both.")
        #expect(try classNode(uncounted).card == "Both this class and Uncounted Focus are cited in 2 volumes. The app matched no "
            + "document to Uncounted Focus, so it can’t count their shared documents.")
    }

    /// Without the usage index nothing is counted, and the sentence says why rather than blaming
    /// either collection.
    @Test("With no usage index the sentence says the index is unavailable")
    func noUsageIndexCountsNothing() throws {
        let focus = record("f", name: "Focus", volumes: ["v1", "v2"])
        let partner = record("p", name: "Partner", volumes: ["v1", "v2"])
        let graph = ArchivalNetworkBuilder.graph(
            focus: focus, in: [focus, partner], usage: nil, measure: .sharedVolumes,
            minimumRelativeStrength: 0, expansion: .collapsed)
        let node = try #require(graph.nodes.first { $0.id == "p" })
        #expect(node.sharedDocumentCount == nil)
        let text = ArchivalNetworkBuilder.cardDetail(for: node, in: graph, usage: nil)
        #expect(text == "Both this collection and Focus are cited in 2 volumes. The app couldn’t read its document counts, so it "
            + "can’t count their shared documents.")
    }

    /// The export follows the card's rule: an empty cell, never "0" — which the table shows under
    /// the shared-volumes measure, where a node with an unknown count is drawn. The accessibility
    /// detail's "not known" is pinned too, but it is a defensive branch: under shared documents a
    /// node with an unknown count has strength 0 and is never drawn, and under shared volumes the
    /// detail does not read the count, so no node's accessibility value shows it today.
    @Test("The accessibility detail and the export cell leave an unknown count unstated")
    func accessibilityAndExportLeaveUnknownUnstated() {
        #expect(ArchivalEdgeMeasure.sharedDocuments.detail(shared: 13, documents: nil)
                == "shared documents not known")
        #expect(ArchivalEdgeMeasure.sharedDocuments.detail(shared: 13, documents: 0)
                == "0 shared documents")
        func node(_ documents: Int?) -> ArchivalNetworkNode {
            ArchivalNetworkNode(id: "n", label: "Whitman File", name: "Whitman File",
                                kind: .collection, category: .otherInstitution,
                                sharedVolumeCount: 13, sharedDocumentCount: documents,
                                measureValue: 0.2, relativeStrength: 0.5)
        }
        #expect(ArchivalNetworkBuilder.exportCells(for: node(nil))[4] == "")
        #expect(ArchivalNetworkBuilder.exportCells(for: node(0))[4] == "0")
        #expect(ArchivalNetworkBuilder.exportCells(for: node(139))[4] == "139")
        // The strength is written in the file's own form, whatever the reader's region (row L126, #2216).
        #expect(ArchivalNetworkBuilder.exportCells(for: node(139))[5] == "50%")
    }

    @Test("The two measures rank differently, which is why both are offered")
    func measuresDisagree() throws {
        // `broad` shares more volumes; `deep` supplies far more documents to the ones it shares.
        let focus = record("f", name: "Focus", volumes: ["v1", "v2", "v3", "v4"])
        let broad = record("broad", name: "Broad", volumes: ["v1", "v2", "v3", "v4"])
        let deep = record("deep", name: "Deep", volumes: ["v1", "v2", "x1", "x2"])
        let index = try usage(volumes: ["v1", "v2", "v3", "v4", "x1", "x2"], collections: [
            ("f", [0, 1, 2, 3], [500, 500, 5, 5]),
            ("broad", [0, 1, 2, 3], [1, 1, 5, 5]),
            ("deep", [0, 1], [400, 400]),
        ])
        let all = [focus, broad, deep]

        let byVolumes = ArchivalNetworkBuilder.graph(
            focus: focus, in: all, usage: index, measure: .sharedVolumes,
            minimumRelativeStrength: 0, expansion: .collapsed)
        #expect(byVolumes.nodes.first?.id == "broad")

        let byDocuments = ArchivalNetworkBuilder.graph(
            focus: focus, in: all, usage: index, measure: .sharedDocuments,
            minimumRelativeStrength: 0, expansion: .collapsed)
        #expect(byDocuments.nodes.first?.id == "deep", """
            Under the document measure the strongest neighbour is \
            \(byDocuments.nodes.first?.id ?? "none"). `deep` supplies 800 documents to the two \
            volumes it shares and `broad` supplies 12 to four — if the two measures agreed here, \
            one of them would be redundant.
            """)
    }

    @Test("A partner sharing one volume is not a neighbour")
    func oneSharedVolumeIsNotEvidence() {
        let focus = record("f", name: "Focus", volumes: ["v1", "v2", "v3"])
        let coincidence = record("c", name: "Coincidence", volumes: ["v1"])
        let graph = ArchivalNetworkBuilder.graph(
            focus: focus, in: [focus, coincidence], usage: nil, measure: .sharedVolumes,
            minimumRelativeStrength: 0, expansion: .collapsed)
        #expect(graph.nodes.isEmpty, """
            One shared volume is a coincidence of compilation, and 2,846 shipped records cite \
            exactly one volume — the same floor #762 applies for the same reason.
            """)
    }

    @Test("A focus citing one volume has no neighbourhood at all")
    func singleVolumeFocusIsEmpty() {
        let focus = record("f", name: "Focus", volumes: ["v1"])
        let other = record("o", name: "Other", volumes: ["v1", "v2"])
        let graph = ArchivalNetworkBuilder.graph(
            focus: focus, in: [focus, other], usage: nil, measure: .sharedVolumes,
            minimumRelativeStrength: 0, expansion: .collapsed)
        #expect(graph.nodes.isEmpty)
        #expect(graph.partnersTotal == 0)
    }

    // MARK: - The cap discloses

    @Test("The cap is per custodian, so a crowded sector cannot crowd out a quiet one")
    func capIsPerSector() {
        // Twenty lot files and one presidential library. A global top-N ranked by strength would
        // drop the library; the per-sector cap is what keeps every custodian on screen.
        let focus = record("f", name: "Focus", volumes: (1...20).map { "v\($0)" })
        var all = [focus]
        for index in 1...20 {
            all.append(record("lot\(index)", name: "Lot \(index)", lot: "L\(index)",
                              volumes: (1...19).map { "v\($0)" }))
        }
        all.append(record("lib", name: "Library", repository: "Ford Library",
                          volumes: ["v1", "v2", "v3"]))
        let graph = ArchivalNetworkBuilder.graph(
            focus: focus, in: all, usage: nil, measure: .sharedVolumes,
            minimumRelativeStrength: 0, expansion: .collapsed)

        let lots = graph.nodes.count { $0.category == .lotFile }
        #expect(lots == ArchivalNetworkGraph.sectorCap, "drew \(lots) lot files")
        #expect(graph.nodes.contains { $0.id == "lib" }, """
            The one presidential library was dropped. Twenty lot files all outrank it, so a \
            global cap would lose the only node in its quadrant — which is the whole reason the \
            cap is per sector.
            """)
        #expect(graph.isCapped)
        #expect(graph.withheldCount == 21 - graph.nodes.count, """
            Withheld \(graph.withheldCount) of \(graph.nodesAboveThreshold) above the threshold. \
            A cap that does not say what it withheld is the silent truncation the design forbids.
            """)
    }

    @Test("The disclosure's numerator and denominator count the same population")
    func capCountsAreCommensurable() throws {
        // The first draft put the drawn nodes — class squares included — over a count of
        // collections only, so an expanded umbrella could report drawing more collections than
        // were co-cited at all.
        let focus = record("f", name: "Focus", volumes: ["v1", "v2"])
        let umbrella = record(ArchivalCollectionsData.umbrellaCollectionId,
                              name: "Central Files", volumes: ["v1", "v2"])
        let index = try usage(volumes: ["v1", "v2"], collections: [
            ("f", [0, 1], [10, 10]),
            (ArchivalCollectionsData.umbrellaCollectionId, [0, 1], [900, 900]),
        ], classes: [("763.72", [0, 1], [40, 30]), ("890.00", [0, 1], [20, 10])])
        let graph = ArchivalNetworkBuilder.graph(
            focus: focus, in: [focus, umbrella], usage: index, measure: .sharedVolumes,
            minimumRelativeStrength: 0, expansion: .decimalClasses)
        #expect(graph.nodes.count <= graph.nodesAboveThreshold, """
            Drew \(graph.nodes.count) of \(graph.nodesAboveThreshold). The numerator counts \
            squares and circles alike, so the denominator must too.
            """)
        #expect(graph.classNodeCount == 2)
        #expect(graph.partnersTotal == 1, "one collection is co-cited, whatever is drawn from it")
    }

    @Test("Class squares obey the threshold slider, like every other node")
    func classesObeyTheThreshold() throws {
        // Measured on the shipped artifacts, 23 of the 40 most-cited foci drew class squares
        // below their own threshold before this was fixed — the slider governed half the graph.
        let focus = record("f", name: "Focus", volumes: ["v1", "v2", "v3", "v4"])
        let umbrella = record(ArchivalCollectionsData.umbrellaCollectionId,
                              name: "Central Files", volumes: ["v1", "v2", "v3", "v4"])
        let index = try usage(volumes: ["v1", "v2", "v3", "v4"], collections: [
            ("f", [0, 1, 2, 3], [100, 100, 100, 100]),
            (ArchivalCollectionsData.umbrellaCollectionId, [0, 1, 2, 3], [90, 90, 90, 90]),
        ], classes: [("763.72", [0, 1, 2, 3], [80, 80, 80, 80]), ("890.00", [0, 1], [2, 1])])
        let graph = ArchivalNetworkBuilder.graph(
            focus: focus, in: [focus, umbrella], usage: index, measure: .sharedDocuments,
            minimumRelativeStrength: 0.5, expansion: .decimalClasses)
        for node in graph.nodes {
            #expect(node.relativeStrength >= 0.5 - 0.0001,
                    "\(node.name) is drawn at \(node.relativeStrength), below the threshold")
        }
        #expect(!graph.nodes.contains { $0.name == "890.00" })
    }

    @Test("A class stronger than every collection does not clamp to the maximum")
    func classesShareTheStrengthScale() throws {
        // On `Conference Files, Lot 60 D 627` four classes exceeded the strongest collection, the
        // largest by 76%. Normalising them against a collection-only maximum clamped all four to
        // 1.0, so they drew at identical size and identical radius, on top of the focus disc.
        let focus = record("f", name: "Focus", volumes: ["v1", "v2"])
        let umbrella = record(ArchivalCollectionsData.umbrellaCollectionId,
                              name: "Central Files", volumes: ["v1", "v2"])
        let small = record("small", name: "Small Partner", volumes: ["v1", "v2"])
        let index = try usage(volumes: ["v1", "v2"], collections: [
            ("f", [0, 1], [500, 500]),
            (ArchivalCollectionsData.umbrellaCollectionId, [0, 1], [400, 400]),
            ("small", [0, 1], [10, 10]),
        ], classes: [("763.72", [0, 1], [300, 300]), ("890.00", [0, 1], [60, 60])])
        let graph = ArchivalNetworkBuilder.graph(
            focus: focus, in: [focus, umbrella, small], usage: index, measure: .sharedDocuments,
            minimumRelativeStrength: 0, expansion: .decimalClasses)
        let strengths = Dictionary(uniqueKeysWithValues: graph.nodes.map { ($0.name, $0.relativeStrength) })
        #expect(strengths["763.72"] == 1.0, "the strongest node of either kind is the unit")
        let strongestCollection = strengths["Small Partner"] ?? 0
        #expect(strongestCollection < 1.0)
        #expect(graph.strongestMeasureValue == 600, """
            The rings are drawn as fractions of \(graph.strongestMeasureValue), but the strongest \
            drawn node supplies 600 jointly. A ring legend that misquotes its own maximum is \
            worse than no legend.
            """)
    }

    @Test("The class cap binds, and binds separately from the sector caps")
    func classCapBinds() throws {
        // Survived the first sweep: nothing asserted the class cap at all, so raising it to 100
        // changed no test. Ten classes would crowd the State wedge they share a sub-arc with.
        let focus = record("f", name: "Focus", volumes: ["v1", "v2"])
        let umbrella = record(ArchivalCollectionsData.umbrellaCollectionId,
                              name: "Central Files", volumes: ["v1", "v2"])
        let keys = (1...12).map { "76\($0).72" }
        let index = try usage(volumes: ["v1", "v2"], collections: [
            ("f", [0, 1], [500, 500]),
            (ArchivalCollectionsData.umbrellaCollectionId, [0, 1], [400, 400]),
        ], classes: keys.enumerated().map { ($0.element, [0, 1], [50 - $0.offset, 50 - $0.offset]) })
        let graph = ArchivalNetworkBuilder.graph(
            focus: focus, in: [focus, umbrella], usage: index, measure: .sharedDocuments,
            minimumRelativeStrength: 0, expansion: .decimalClasses)
        #expect(graph.classNodeCount == ArchivalNetworkGraph.classCap,
                "drew \(graph.classNodeCount) classes, cap is \(ArchivalNetworkGraph.classCap)")
        #expect(graph.isCapped, "twelve classes passed the threshold and six were withheld")
    }

    @Test("Among equals the narrower partner wins, because it is the more specific claim")
    func specificityTieBreak() throws {
        // Survived the first sweep: every earlier fixture separated its candidates on value or
        // shared count, so reversing this comparator changed nothing.
        //
        // The tie is only reachable under the DOCUMENT measure. Jaccard puts the partner's own
        // breadth in its denominator, so two partners of different breadth can never tie on it —
        // the volume measure cannot test this comparator at all.
        //
        // Both share two volumes and supply 100 documents each; they differ only in how widely
        // they are otherwise cited. They are named so the alphabetical fallback would order them
        // the OTHER way, or a later tie-break could pass this test for the wrong reason.
        let focus = record("f", name: "Focus", volumes: ["v1", "v2", "v3", "v4"])
        let broad = record("a", name: "A Broad",
                           volumes: ["v1", "v2", "x1", "x2", "x3", "x4"])
        let narrow = record("z", name: "Z Narrow", volumes: ["v1", "v2", "y1"])
        let index = try usage(volumes: ["v1", "v2", "v3", "v4", "x1", "x2", "x3", "x4", "y1"],
                              collections: [
                                  ("f", [0, 1], [100, 100]),
                                  ("a", [0, 1], [100, 100]),
                                  ("z", [0, 1], [100, 100]),
                              ])
        let graph = ArchivalNetworkBuilder.graph(
            focus: focus, in: [focus, broad, narrow], usage: index, measure: .sharedDocuments,
            minimumRelativeStrength: 0, expansion: .collapsed)

        #expect(graph.nodes.count == 2)
        #expect(graph.nodes[0].measureValue == graph.nodes[1].measureValue,
                "the fixture must tie on the measure or it tests nothing")
        #expect(graph.nodes[0].sharedVolumeCount == graph.nodes[1].sharedVolumeCount,
                "and on shared volumes, or the earlier comparator decides it")
        #expect(graph.nodes.map(\.id) == ["z", "a"], """
            Ranked \(graph.nodes.map(\.id)). Among partners equal on evidence, the one drawn on \
            by fewer volumes is the more specific claim about this focus — and `a` sorts first \
            alphabetically, so a missing breadth comparator would put it first.
            """)
    }

    @Test("Three records sharing a name and a repository still get three distinct labels")
    func lastResortDisambiguation() {
        // Survived two sweeps before this fixture was right. With only TWO colliding records the
        // fallback is untested: dropping it leaves "Conference Files · Department of State" and a
        // bare "Conference Files", which are still distinct. It takes a THIRD record for the
        // missing id to collide with the second — the same trap as naming a tie-break fixture in
        // the expected order.
        let focus = record("f", name: "Focus", volumes: ["v1", "v2", "v3"])
        let all = [focus] + ["a", "b", "c"].map {
            record("txt:state|\($0)", name: "Conference Files",
                   repository: "Department of State", volumes: ["v1", "v2", "v3"])
        }
        let graph = ArchivalNetworkBuilder.graph(
            focus: focus, in: all, usage: nil, measure: .sharedVolumes,
            minimumRelativeStrength: 0, expansion: .collapsed)
        #expect(graph.nodes.count == 3)
        #expect(Set(graph.nodes.map(\.label)).count == 3, """
            The three nodes are labelled \(graph.nodes.map(\.label)). When the repository cannot \
            separate records sharing a name, the id must — and it must do so for every one of \
            them, not just the first collision.
            """)
    }

    @Test("The ranking is a total order, so the same focus always draws the same graph")
    func rankingIsDeterministic() {
        // Two partners identical in every measured respect: only the id can separate them, and
        // it must, or the cap would keep a different one on each launch.
        let focus = record("f", name: "Focus", volumes: ["v1", "v2", "v3"])
        let a = record("aaa", name: "Same Name", volumes: ["v1", "v2", "v3"])
        let b = record("bbb", name: "Same Name", volumes: ["v1", "v2", "v3"])
        let first = ArchivalNetworkBuilder.graph(
            focus: focus, in: [focus, a, b], usage: nil, measure: .sharedVolumes,
            minimumRelativeStrength: 0, expansion: .collapsed)
        let second = ArchivalNetworkBuilder.graph(
            focus: focus, in: [focus, b, a], usage: nil, measure: .sharedVolumes,
            minimumRelativeStrength: 0, expansion: .collapsed)
        #expect(first.nodes.map(\.id) == second.nodes.map(\.id))
        #expect(first.nodes.map(\.id) == ["aaa", "bbb"])
    }

    @Test("Two collections sharing a name get distinct labels")
    func labelsAreDisambiguated() {
        let focus = record("f", name: "Focus", volumes: ["v1", "v2", "v3"])
        let ford = record("txt:ford|whcf", name: "White House Central Files",
                          repository: "Ford Library", volumes: ["v1", "v2", "v3"])
        let carter = record("txt:carter|whcf", name: "White House Central Files",
                            repository: "Carter Library", volumes: ["v1", "v2", "v3"])
        let graph = ArchivalNetworkBuilder.graph(
            focus: focus, in: [focus, ford, carter], usage: nil, measure: .sharedVolumes,
            minimumRelativeStrength: 0, expansion: .collapsed)
        #expect(Set(graph.nodes.map(\.label)).count == 2, """
            Both nodes are labelled \(graph.nodes.map(\.label)). `White House Central Files` is \
            six distinct records on the shipped authority; two identical circles in one sector \
            cannot be told apart, and the reader has no way to know which one they tapped.
            """)
        #expect(graph.nodes.allSatisfy { $0.name == "White House Central Files" })
    }

    // MARK: - A node that reads like the focus (#1437)

    /// The graph around `focus` of `others`, each sharing all three of its volumes.
    private func graph(focus: AuthorityCollectionRecord,
                       _ others: [AuthorityCollectionRecord]) -> ArchivalNetworkGraph {
        ArchivalNetworkBuilder.graph(focus: focus, in: [focus] + others, usage: nil,
                                     measure: .sharedVolumes, minimumRelativeStrength: 0,
                                     expansion: .collapsed)
    }

    @Test("A node with the focus's name and no repository draws its bare name, and the focus names its repository")
    func aRepositoryLessNodeBesideTheFocus() throws {
        // The Mac capture of 2026-09-25: focus Whitman File (Eisenhower Library) beside the
        // repository-less record two microfiche supplements cite, both drawn "Whitman File".
        let focus = record("txt:eisenhower library|whitman file", name: "Whitman File",
                           repository: "Eisenhower Library", volumes: ["v1", "v2", "v3"])
        let bare = record("txt:|whitman file", name: "Whitman File", volumes: ["v1", "v2", "v3"])
        let g = graph(focus: focus, [bare])
        let node = try #require(g.nodes.first)
        #expect(g.focusLabel == "Whitman File · Eisenhower Library")
        #expect(node.label == "Whitman File")
        let drawn = ArchivalNetworkBuilder.drawnLabels(in: g)
        #expect(drawn[focus.id] != drawn[node.id], "\(drawn)")
    }

    @Test("A node with the focus's name held elsewhere is qualified by its repository")
    func aSameNamedNodeHeldElsewhere() {
        // NSC Institutional Files is a record under Nixon, Ford and Carter.
        let focus = record("txt:nixon|nsc institutional file", name: "NSC Institutional Files",
                           repository: "Nixon", volumes: ["v1", "v2", "v3"])
        let ford = record("txt:ford library|nsc institutional file", name: "NSC Institutional Files",
                          repository: "Ford Library", volumes: ["v1", "v2", "v3"])
        let g = graph(focus: focus, [ford])
        #expect(g.nodes.map(\.label) == ["NSC Institutional Files · Ford Library"])
        // Its name, where it was the keyword the authority is built on (the owner's answer 1071). The other way around too.
        #expect(g.focusLabel == "NSC Institutional Files · Nixon Library")
        #expect(graph(focus: ford, [focus]).nodes.map(\.label) == ["NSC Institutional Files · Nixon Library"])
    }

    @Test("A focus with no repository keeps its name, and a node with its name and none is qualified by its id")
    func aRepositoryLessFocus() {
        let focus = record("txt:|jcs record", name: "JCS Records", volumes: ["v1", "v2", "v3"])
        let other = record("txt:|jcs records 2", name: "JCS Records", volumes: ["v1", "v2", "v3"])
        let archives = record("txt:national archives|jcs record", name: "JCS Records",
                              repository: "National Archives", volumes: ["v1", "v2", "v3"])
        let g = graph(focus: focus, [other, archives])
        #expect(g.focusLabel == "JCS Records")
        #expect(Set(g.nodes.map(\.label))
                == ["JCS Records · txt:|jcs records 2", "JCS Records · National Archives"])
    }

    @Test("A node with the focus's name and repository is qualified by its id")
    func aNodeWithTheFocusRepository() {
        let focus = record("txt:state|conference file", name: "Conference Files",
                           repository: "Department of State", volumes: ["v1", "v2", "v3"])
        let twin = record("txt:state|conference file 2", name: "Conference Files",
                          repository: "Department of State", volumes: ["v1", "v2", "v3"])
        let g = graph(focus: focus, [twin])
        #expect(g.focusLabel == "Conference Files · Department of State")
        #expect(g.nodes.map(\.label) == ["Conference Files · txt:state|conference file 2"])
    }

    @Test("With no node of its name the focus keeps its bare name")
    func anUnsharedFocusNameIsBare() {
        let focus = record("txt:eisenhower library|whitman file", name: "Whitman File",
                           repository: "Eisenhower Library", volumes: ["v1", "v2", "v3"])
        let dulles = record("txt:eisenhower library|dulles paper", name: "Dulles Papers",
                            repository: "Eisenhower Library", volumes: ["v1", "v2", "v3"])
        let g = graph(focus: focus, [dulles])
        #expect(g.focusLabel == "Whitman File")
        #expect(ArchivalNetworkBuilder.drawnLabel(for: focus.id, in: g) == "Whitman File")
    }

    // MARK: - Umbrella expansion

    @Test("Expanding the umbrella replaces its circle with class squares")
    func umbrellaExpandsToClasses() throws {
        let focus = record("f", name: "Focus", volumes: ["v1", "v2"])
        let umbrella = record(ArchivalCollectionsData.umbrellaCollectionId,
                              name: "Central Files", repository: "Department of State",
                              volumes: ["v1", "v2"])
        let index = try usage(volumes: ["v1", "v2"], collections: [
            ("f", [0, 1], [10, 10]),
            (ArchivalCollectionsData.umbrellaCollectionId, [0, 1], [900, 900]),
        ], classes: [("763.72", [0, 1], [40, 30]), ("POL 27 VIET S", [0, 1], [5, 5])])
        let all = [focus, umbrella]

        let collapsed = ArchivalNetworkBuilder.graph(
            focus: focus, in: all, usage: index, measure: .sharedVolumes,
            minimumRelativeStrength: 0, expansion: .collapsed)
        #expect(collapsed.nodes.map(\.id) == [ArchivalCollectionsData.umbrellaCollectionId])
        #expect(collapsed.expandedUmbrella == nil)

        let expanded = ArchivalNetworkBuilder.graph(
            focus: focus, in: all, usage: index, measure: .sharedVolumes,
            minimumRelativeStrength: 0, expansion: .decimalClasses)
        #expect(!expanded.nodes.contains { $0.id == ArchivalCollectionsData.umbrellaCollectionId },
                "the umbrella circle must be gone once its inside is on screen")
        #expect(expanded.expandedUmbrella?.name == "Central Files")
        let classes = expanded.nodes.filter { $0.kind == .centralFileClass }
        #expect(classes.map(\.name) == ["763.72"], """
            The decimal lens drew \(classes.map(\.name)). A subject-numeric designator is a \
            different filing system and belongs to the other lens.
            """)
        #expect(classes.allSatisfy { $0.category == .stateDepartment }, """
            A central-file class is a heading inside the Department's own filing system. Any \
            other sector would put it under a custodian that does not hold it.
            """)
    }

    @Test("The subject-numeric lens folds leaves to category and number")
    func subjectNumericIsFolded() throws {
        // At leaf grain the lens is unrankable — measured under #763, 691 of 1,362 keys carry a
        // single document. Folded, `POL 27 VIET S` and `POL 27 ARAB-ISR` are one group.
        let focus = record("f", name: "Focus", volumes: ["v1", "v2"])
        let umbrella = record(ArchivalCollectionsData.umbrellaCollectionId,
                              name: "Central Files", volumes: ["v1", "v2"])
        let index = try usage(volumes: ["v1", "v2"], collections: [
            ("f", [0, 1], [10, 10]),
            (ArchivalCollectionsData.umbrellaCollectionId, [0, 1], [900, 900]),
        ], classes: [("POL 27 VIET S", [0, 1], [8, 8]), ("POL 27 ARAB-ISR", [0, 1], [6, 6]),
                     ("763.72", [0, 1], [50, 50])])
        let graph = ArchivalNetworkBuilder.graph(
            focus: focus, in: [focus, umbrella], usage: index, measure: .sharedDocuments,
            minimumRelativeStrength: 0, expansion: .subjectNumeric)
        let classes = graph.nodes.filter { $0.kind == .centralFileClass }
        #expect(classes.map(\.name) == ["POL 27"], """
            Drew \(classes.map(\.name)). The two POL 27 leaves must fold into one group, and the \
            decimal class belongs to the other lens.
            """)
        // The focus supplies 10 documents to each of v1 and v2. The POL 27 group supplies
        // 8 + 6 = 14 to each. The joint total is min(10, 14) per volume = 20 — NOT 28, which is
        // what taking a separate min() per leaf key produced: two leaves in one volume each
        // clipped against the same focus contribution and were then added, so a group could claim
        // more jointly-supplied documents than the focus contributed at all.
        #expect(classes.first?.sharedDocumentCount == 20, """
            The fold reported \(classes.first?.sharedDocumentCount ?? -1). It must clip once per \
            volume, after summing the leaves, or the number exceeds what either side supplied.
            """)
    }

    /// A file under the primary subject alone has no number, and since index version 69 it has a
    /// class key (`POL US-USSR`). The lens folds such files to their category, a node of its own
    /// beside the category's numbered files, so the two never share a node and a file with a
    /// number is never counted under the bare category.
    @Test("The subject-numeric lens folds a file with no number to its category, apart from the numbered files")
    func aFileWithNoNumberFoldsToItsCategory() throws {
        let focus = record("f", name: "Focus", volumes: ["v1", "v2"])
        let umbrella = record(ArchivalCollectionsData.umbrellaCollectionId,
                              name: "Central Files", volumes: ["v1", "v2"])
        let index = try usage(volumes: ["v1", "v2"], collections: [
            ("f", [0, 1], [10, 10]),
            (ArchivalCollectionsData.umbrellaCollectionId, [0, 1], [900, 900]),
        ], classes: [("POL US-USSR", [0, 1], [3, 3]), ("POL INDIA-PAK", [0], [2]),
                     ("POL 27 VIET S", [0, 1], [8, 8]), ("AID (US) INDIA", [0, 1], [4, 1])])
        let graph = ArchivalNetworkBuilder.graph(
            focus: focus, in: [focus, umbrella], usage: index, measure: .sharedDocuments,
            minimumRelativeStrength: 0, expansion: .subjectNumeric)
        let classes = graph.nodes.filter { $0.kind == .centralFileClass }
        #expect(Set(classes.map(\.name)) == ["POL", "POL 27", "AID (US)"], "drew \(classes.map(\.name))")
        // v1: 3 + 2 = 5 against the focus's 10; v2: 3 against 10. The numbered file's 8 a volume
        // are not in it: with them the node would read 10 + 10.
        #expect(classes.first { $0.name == "POL" }?.sharedDocumentCount == 8)
        #expect(classes.first { $0.name == "POL 27" }?.sharedDocumentCount == 16)
        #expect(classes.first { $0.name == "AID (US)" }?.sharedDocumentCount == 5)
    }

    @Test("An expansion that yields no class leaves the umbrella circle in place")
    func emptyExpansionKeepsTheUmbrella() throws {
        // Deleting the circle before knowing whether anything replaced it produced a graph that
        // said "No Co-Cited Collections" about a collection that had passed the threshold.
        let focus = record("f", name: "Focus", volumes: ["v1", "v2"])
        let umbrella = record(ArchivalCollectionsData.umbrellaCollectionId,
                              name: "Central Files", volumes: ["v1", "v2"])
        // Only a subject-numeric key exists, and the decimal lens asks for decimals.
        let index = try usage(volumes: ["v1", "v2"], collections: [
            ("f", [0, 1], [10, 10]),
            (ArchivalCollectionsData.umbrellaCollectionId, [0, 1], [900, 900]),
        ], classes: [("POL 27 VIET S", [0, 1], [5, 5])])
        let graph = ArchivalNetworkBuilder.graph(
            focus: focus, in: [focus, umbrella], usage: index, measure: .sharedVolumes,
            minimumRelativeStrength: 0, expansion: .decimalClasses)
        #expect(graph.nodes.map(\.id) == [ArchivalCollectionsData.umbrellaCollectionId])
        #expect(graph.expandedUmbrella == nil, "nothing replaced it, so nothing was expanded")
    }

    /// An expansion can find classes and have none of them pass the slider. The circle was gone all the same, and the graph
    /// read as if the focus shared no volumes with the Central Files.
    @Test("Classes too weak for the slider leave the umbrella's circle in place (row L169)")
    func weakClassesKeepTheUmbrella() throws {
        // Over the focus's eight volumes the papers share all eight (1), the Central Files four (0.5) and the class two (0.25).
        let volumes = (1...8).map { "v\($0)" }
        let focus = record("f", name: "Focus", volumes: volumes)
        let papers = record("papers", name: "Papers", volumes: volumes)
        let umbrella = record(ArchivalCollectionsData.umbrellaCollectionId, name: "Central Files",
                              repository: "Department of State", volumes: Array(volumes.prefix(4)))
        let index = try usage(volumes: volumes, collections: [
            ("f", Array(0..<8), Array(repeating: 10, count: 8)),
            ("papers", Array(0..<8), Array(repeating: 10, count: 8)),
            (umbrella.id, Array(0..<4), Array(repeating: 900, count: 4)),
        ], classes: [("763.72", [0, 1], [40, 30])])
        func graph(_ expansion: ArchivalUmbrellaExpansion, above slider: Double) -> ArchivalNetworkGraph {
            ArchivalNetworkBuilder.graph(focus: focus, in: [focus, papers, umbrella], usage: index,
                                         measure: .sharedVolumes, minimumRelativeStrength: slider,
                                         expansion: expansion)
        }

        let tooWeak = graph(.decimalClasses, above: 0.4)
        #expect(tooWeak.nodes.map(\.name) == ["Papers", "Central Files"], "drew \(tooWeak.nodes.map(\.name))")
        let plain = graph(.collapsed, above: 0.4)
        #expect(tooWeak.nodes == plain.nodes && tooWeak.expandedUmbrella == nil && tooWeak.expansion == .collapsed,
                "nothing took the circle's place, so nothing was expanded")
        // The dock says why there is no square (row L176, the owner's answer 834).
        #expect(tooWeak.expansionNotDrawn == .decimalClasses && plain.expansionNotDrawn == .collapsed)

        // The class takes the circle's place as soon as the slider lets it in.
        let passing = graph(.decimalClasses, above: 0.2)
        #expect(passing.nodes.map(\.name) == ["Papers", "763.72"], "drew \(passing.nodes.map(\.name))")
        #expect(passing.expandedUmbrella?.id == umbrella.id)
        #expect(passing.expansionNotDrawn == .collapsed)

        // A circle that does not pass the slider itself does not come back in the class's place.
        #expect(graph(.decimalClasses, above: 0.6).nodes.map(\.name) == ["Papers"])
        #expect(graph(.decimalClasses, above: 0.6).expansionNotDrawn == .decimalClasses, "it says that no class is strong enough")
        #expect(passing.measure == .sharedVolumes && passing.minimumRelativeStrength == 0.2, "a graph says what it was built with")
    }

    @Test("Without the usage index the umbrella cannot expand, and does not pretend to")
    func expansionNeedsTheUsageIndex() {
        let focus = record("f", name: "Focus", volumes: ["v1", "v2"])
        let umbrella = record(ArchivalCollectionsData.umbrellaCollectionId,
                              name: "Central Files", volumes: ["v1", "v2"])
        let graph = ArchivalNetworkBuilder.graph(
            focus: focus, in: [focus, umbrella], usage: nil, measure: .sharedVolumes,
            minimumRelativeStrength: 0, expansion: .decimalClasses)
        #expect(graph.nodes.isEmpty || graph.nodes.allSatisfy { $0.kind == .collection })
    }

    // MARK: - Layout

    @Test("Each custodian gets its own quadrant, and nothing lands on top of the focus")
    func layoutSeparatesSectors() throws {
        let focus = record("f", name: "Focus", repository: "Department of State",
                           volumes: ["v1", "v2", "v3", "v4"])
        let partners = [
            record("s", name: "State", repository: "Department of State",
                   volumes: ["v1", "v2", "v3", "v4"]),
            record("l", name: "Lot", lot: "63D351", volumes: ["v1", "v2", "v3"]),
            record("p", name: "Library", repository: "Ford Library", volumes: ["v1", "v2", "v3"]),
            record("o", name: "Other", repository: "National Archives", volumes: ["v1", "v2"]),
        ]
        let graph = ArchivalNetworkBuilder.graph(
            focus: focus, in: [focus] + partners, usage: nil, measure: .sharedVolumes,
            minimumRelativeStrength: 0, expansion: .collapsed)
        let layout = ArchivalNetworkBuilder.layout(graph, in: CGSize(width: 600, height: 600))

        #expect(layout.positions[focus.id] == layout.center)
        for node in graph.nodes {
            let position = try #require(layout.positions[node.id])
            let dx = position.x - layout.center.x
            let dy = position.y - layout.center.y
            // Screen y grows downward: State is west-north, lots north-east, libraries
            // south-east, everything else south-west.
            switch node.category {
            case .stateDepartment: #expect(dx < 0, "State left of centre")
            case .lotFile: #expect(dy < 0, "lots above centre")
            case .presidentialLibrary: #expect(dx > 0, "libraries right of centre")
            case .otherInstitution: #expect(dy > 0, "other below centre")
            }
            #expect(hypot(dx, dy) > 30, "\(node.id) overlaps the focus node")
        }
    }

    @Test("A stronger link sits nearer the centre, and the rings mark real fractions")
    func layoutMapsStrengthToRadius() {
        let focus = record("f", name: "Focus", volumes: (1...10).map { "v\($0)" })
        let near = record("near", name: "Near", volumes: (1...10).map { "v\($0)" })
        let far = record("far", name: "Far", volumes: ["v1", "v2"] + (1...20).map { "x\($0)" })
        let graph = ArchivalNetworkBuilder.graph(
            focus: focus, in: [focus, near, far], usage: nil, measure: .sharedVolumes,
            minimumRelativeStrength: 0, expansion: .collapsed)
        let layout = ArchivalNetworkBuilder.layout(graph, in: CGSize(width: 600, height: 600))
        let nearRadius = hypot((layout.positions["near"]?.x ?? 0) - layout.center.x,
                               (layout.positions["near"]?.y ?? 0) - layout.center.y)
        let farRadius = hypot((layout.positions["far"]?.x ?? 0) - layout.center.x,
                              (layout.positions["far"]?.y ?? 0) - layout.center.y)
        #expect(nearRadius < farRadius, """
            The stronger link sits at \(nearRadius) and the weaker at \(farRadius). Distance from \
            the centre is the whole radial encoding; inverting it inverts the reading.
            """)
        #expect(layout.ringFractions == [0.75, 0.50, 0.25])
        #expect(layout.ringRadii == layout.ringRadii.sorted(), "rings grow outward as strength falls")
    }

    @Test("The layout is a pure function of its inputs")
    func layoutIsDeterministic() {
        let focus = record("f", name: "Focus", volumes: ["v1", "v2", "v3"])
        let partner = record("p", name: "Partner", volumes: ["v1", "v2", "v3"])
        let graph = ArchivalNetworkBuilder.graph(
            focus: focus, in: [focus, partner], usage: nil, measure: .sharedVolumes,
            minimumRelativeStrength: 0, expansion: .collapsed)
        let size = CGSize(width: 480, height: 520)
        #expect(ArchivalNetworkBuilder.layout(graph, in: size)
                == ArchivalNetworkBuilder.layout(graph, in: size), """
                The design's direction 2a is a deterministic layout precisely so that two \
                readers comparing screens are comparing the same picture.
                """)
    }

    @Test("Node radius grows with strength and stays inside a tappable range")
    func radiusRange() {
        let weak = ArchivalNetworkNode(id: "w", label: "W", name: "W", kind: .collection,
                                       category: .lotFile, sharedVolumeCount: 2,
                                       sharedDocumentCount: 0, measureValue: 0.1,
                                       relativeStrength: 0)
        let strong = ArchivalNetworkNode(id: "s", label: "S", name: "S", kind: .collection,
                                         category: .lotFile, sharedVolumeCount: 20,
                                         sharedDocumentCount: 90, measureValue: 1,
                                         relativeStrength: 1)
        #expect(ArchivalNetworkBuilder.radius(for: weak) >= 11)
        #expect(ArchivalNetworkBuilder.radius(for: strong) <= 22)
        #expect(ArchivalNetworkBuilder.radius(for: strong)
                > ArchivalNetworkBuilder.radius(for: weak))
    }

    // MARK: - The shipped artifacts

    private static let shipped: [AuthorityCollectionRecord] =
        CollectionAuthorityStore.shared?.collections ?? []

    @Test("On the shipped authority the measure surfaces real neighbourhoods, not small records")
    func shippedNeighbourhoodsAreLegible() throws {
        let records = Self.shipped
        try #require(!records.isEmpty)
        let whitman = try #require(records.first { $0.name == "Whitman File" })
        let graph = ArchivalNetworkBuilder.graph(
            focus: whitman, in: records, usage: CollectionUsageIndexStore.shared,
            measure: .sharedVolumes, minimumRelativeStrength: 0.25, expansion: .collapsed)

        #expect(!graph.nodes.isEmpty)
        #expect(graph.nodes.count
                <= ArchivalNetworkGraph.sectorCap * ArchivalRepositoryCategory.allCases.count)
        // The Eisenhower-era State/White House circuit. Under the overlap coefficient the top of
        // this list was `MID Files, Lot 57 D 59` — two volumes, zero documents in common.
        let top = graph.nodes.prefix(8).map(\.name)
        #expect(top.contains { $0.contains("Dulles") } || top.contains { $0.contains("S/S–NSC") },
                "the strongest neighbours are \(top); neither the Dulles Papers nor the S/S–NSC files appear")
        for node in graph.nodes {
            #expect(node.sharedVolumeCount >= ArchivalNetworkBuilder.minimumSharedVolumes)
            #expect(node.relativeStrength >= 0.25 - 0.0001)
            #expect(node.relativeStrength <= 1)
        }
    }

    @Test("Every drawn label is unique, for every focus a reader is likely to open")
    func shippedLabelsAreUnique() throws {
        let records = Self.shipped
        try #require(!records.isEmpty)
        // The twelve most widely cited collections — the ones the picker offers first.
        let candidates = records
            .sorted { $0.volumeIds.count > $1.volumeIds.count }
            .prefix(12)
        var checked = 0
        for focus in candidates {
            for measure in ArchivalEdgeMeasure.allCases {
                let graph = ArchivalNetworkBuilder.graph(
                    focus: focus, in: records, usage: CollectionUsageIndexStore.shared,
                    measure: measure, minimumRelativeStrength: 0.25, expansion: .collapsed)
                #expect(Set(graph.nodes.map(\.label)).count == graph.nodes.count,
                        "\(focus.name) / \(measure.title) has a repeated label")
                checked += 1
            }
        }
        #expect(checked == 24, "swept \(checked) combinations, not 24")
    }

    /// The sixty most widely cited collections at the settings the network opens with, under each measure. The four named
    /// here are the ones the fault was shown to the owner with: at shared volumes no decimal class passes the slider for
    /// the first two, and no subject-numeric one for the others.
    @Test("On the shipped authority the Central Files are drawn as classes or as their circle, never neither (row L169)")
    func shippedUmbrellaIsNeverLost() throws {
        let records = Self.shipped
        try #require(!records.isEmpty)
        let index = try #require(CollectionUsageIndexStore.shared)
        let umbrella = ArchivalCollectionsData.umbrellaCollectionId
        let foci = records.filter { $0.id != umbrella }.sorted {
            $0.volumeIds.count != $1.volumeIds.count ? $0.volumeIds.count > $1.volumeIds.count : $0.name < $1.name
        }.prefix(60)
        var lost: [String] = [], keptItsCircle: Set<String> = [], drawnAsClasses = 0
        for focus in foci {
            for measure in ArchivalEdgeMeasure.allCases {
                func graph(_ expansion: ArchivalUmbrellaExpansion) -> ArchivalNetworkGraph {
                    ArchivalNetworkBuilder.graph(focus: focus, in: records, usage: index, measure: measure,
                                                 minimumRelativeStrength: 0.25, expansion: expansion)
                }
                let whole = graph(.collapsed)
                guard whole.nodes.contains(where: { $0.id == umbrella }) else { continue }
                for expansion in [ArchivalUmbrellaExpansion.decimalClasses, .subjectNumeric] {
                    let split = graph(expansion)
                    let name = "\(focus.name) | \(measure.rawValue) | \(expansion.rawValue)"
                    if split.classNodeCount > 0 {
                        drawnAsClasses += 1
                    } else if split.nodes == whole.nodes, split.expandedUmbrella == nil, split.expansion == .collapsed {
                        keptItsCircle.insert(name)
                        // And the dock says that no class of that kind has a link strong enough (row L176).
                        #expect(split.expansionNotDrawn == expansion, "\(name) says nothing of the classes it couldn't draw")
                    } else {
                        lost.append(name)
                    }
                }
            }
        }
        #expect(lost.isEmpty, "\(lost.count) graphs draw neither: \(lost.joined(separator: "; "))")
        for (name, expansion) in [("Conference Files: Lot 66 D 110", ArchivalUmbrellaExpansion.decimalClasses),
                                  ("S/S-NSC Files: Lot 70 D 265", .decimalClasses),
                                  ("S/P–NSC Files: Lot 62 D 1", .subjectNumeric),
                                  ("Presidential Correspondence: Lot 66 D 204", .subjectNumeric)] {
            #expect(keptItsCircle.contains("\(name) | sharedVolumes | \(expansion.rawValue)"),
                    "\(name) no longer keeps its circle: the bundled files moved, or the rule did")
        }
        #expect(drawnAsClasses > 0, "no graph drew a class, so the sweep says nothing of the other half of the rule")
    }

    @Test("The cap really does bind on the shipped data, which is why it exists")
    func shippedCapBinds() throws {
        let records = Self.shipped
        try #require(!records.isEmpty)
        let umbrella = try #require(
            records.first { $0.id == ArchivalCollectionsData.umbrellaCollectionId })
        let graph = ArchivalNetworkBuilder.graph(
            focus: umbrella, in: records, usage: nil, measure: .sharedVolumes,
            minimumRelativeStrength: 0.25, expansion: .collapsed)
        #expect(graph.isCapped, """
            The Central Files umbrella no longer exceeds the sector caps. The design's "no hard \
            cap" position was overturned by that measurement; if it has stopped being true, \
            revisit the decision rather than inherit it.
            """)
        for category in ArchivalRepositoryCategory.ordered {
            let drawn = graph.nodes.count { $0.category == category }
            #expect(drawn <= ArchivalNetworkGraph.sectorCap,
                    "\(category) drew \(drawn), past the per-sector cap")
        }
    }
}

#if !SWIFT_PACKAGE // both suites read the view's code, the app's
// MARK: - ArchivalNetworkWiringTests

/// The two structural properties of the Network view that no derivation test can see (#765).
///
/// Both exist because the view shipped with them broken and the suite stayed green: the mode
/// drew nothing at all, and the derivation tests could not tell.
///
/// Version history:
///   1.0 — Session 2026-08-09: #765 stage 2
@Suite("Archival analytics — network view wiring")
struct ArchivalNetworkWiringTests {

    private static func source(_ relative: String) throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/\(relative)")
        return try String(contentsOf: url, encoding: .utf8)
    }

    @Test("The canvas size never round-trips through state the drawn branch alone can write")
    func layoutDoesNotDeadlock() throws {
        // The defect: `layout` was a computed property gated on a `@State canvasSize`, and the
        // ONLY writer of that state was a GeometryReader inside the branch `layout` gated. The
        // branch could never be constructed, the size stayed zero, and the Network mode drew a
        // spinner forever on every device. The layout is now derived from the GeometryReader's
        // own proxy, so there is no cycle to re-enter.
        let source = try Self.source("Analytics/ArchivalNetworkView.swift")
        #expect(!source.contains("canvasSize"), """
            `canvasSize` is back. If the canvas size is stored in state, check that something \
            OUTSIDE the branch which consumes it can write it — otherwise the mode renders \
            nothing and every derivation test still passes.
            """)
        #expect(source.contains("let layout = ArchivalNetworkBuilder.layout(graph, in: geometry.size)"),
                "the layout must come from the GeometryReader proxy")
    }

    @Test("The focus picker carries the #498 status-bar preference")
    func focusPickerIsProtected() throws {
        // The picker hosts a `.searchable` field inside a sheet's own NavigationStack — the exact
        // shape that wedges under rotation. BrowserView's own comment names this surface: "the
        // Network mode's focus search would silently re-open the defect".
        let source = try Self.source("Analytics/ArchivalNetworkView.swift")
        let sheet = try #require(source.range(of: ".sheet(isPresented: $isChoosingFocus)"))
        let window = source[sheet.lowerBound...].prefix(600)
        #expect(window.contains("statusBarHidden(false)"), """
            The focus picker sheet does not author the status-bar preference. #498 measured \
            29,040,997 AttributeGraph cycle detections and a hang from this exact shape.
            """)
    }
}

// MARK: - ArchivalNetworkSectorZoneTests

/// The custodian wedges as tap targets (#825f). Everything here is a source scan or a pure
/// derivation: the wedge is a `Path` inside a `Canvas`-backed view with no view model to drive,
/// so what can be pinned is the wiring and the two rules that make it safe.
///
/// Version history:
///   1.0 — Session 2026-08-11: #825(f)
@Suite("Archival network — sector zones (#825f)")
struct ArchivalNetworkSectorZoneTests {

    private static func source() throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Analytics/ArchivalNetworkView.swift")
        return try String(contentsOf: url, encoding: .utf8)
    }

    @Test("Wedge hit areas sit under the node buttons")
    func nodesWinATap() throws {
        // A wedge covers a quarter of the canvas. In a ZStack a later view wins the tap, so the
        // wedges must be emitted BEFORE the nodes — reversing the two lines makes every node in
        // the graph untappable, which no test of node behaviour would catch because the node
        // buttons would still exist.
        let source = try Self.source()
        let zones = try #require(source.range(of: "sectorZones(layout, size: geometry.size)"))
        let nodes = try #require(source.range(of: "hitAreas(graph, layout: layout)"))
        #expect(zones.upperBound < nodes.lowerBound, """
            The sector wedges are layered ON TOP of the node hit areas, so a tap meant for a \
            collection selects its custodian group instead.
            """)
    }

    @Test("The group filter re-scales the rings, and the dock says so")
    func filteringDisclosesTheRescale() throws {
        // The guide rings are fractions of the strongest link DRAWN. Dropping three sectors can
        // change which link that is, so the same partner moves to a different radius while
        // meaning the same thing. That is legitimate — the axis is self-scaling by design — but
        // it has to be said, or the filter looks like it changed the data.
        let source = try Self.source()
        #expect(source.contains("strongestMeasureValue: kept.map(\\.measureValue).max()"), """
            The filtered graph must recompute its own strongest link; keeping the unfiltered \
            value would draw every survivor at a radius the legend no longer describes.
            """)
        #expect(source.contains("archival.network.group.rescaled"),
                "the re-scale must be disclosed in the dock while the filter is on")
    }

    @Test("Clearing the group restores every sector and drops the filter")
    func clearingRestoresEverything() throws {
        let source = try Self.source()
        #expect(source.contains("""
            private func clearSector() {
                    selectedSector = nil
                    showsOnlySelectedSector = false
                }
            """.replacingOccurrences(of: "\n            ", with: "\n    ")), """
            Clearing the chip must drop BOTH the inspection and the filter: leaving \
            showsOnlySelectedSector set with no sector would draw a filtered graph with nothing \
            on screen saying it is filtered.
            """)
    }

    /// Since row L169 (the owner's answer 738) the card's sentence is the kit's, `ArchivalCounts.networkGroup`, which has
    /// one for a group with no partner. `ArchivalNetworkGroupSentenceTests` reads each of its sentences.
    @Test("An empty group says so rather than showing a filter that would blank the canvas")
    func emptyGroupIsExplained() throws {
        let source = try Self.source()
        let sentence = try #require(source.range(of: "Text(ArchivalCounts.networkGroup(category, in: graph,"))
        // The filter button lives inside the non-empty branch, so a sector with no partners
        // above the threshold cannot be filtered to nothing.
        let holdsPartners = try #require(source.range(of: "if !partners.isEmpty {",
                                                      range: sentence.upperBound..<source.endIndex))
        let only = try #require(source.range(of: "archival.network.group.only"))
        #expect(holdsPartners.upperBound < only.lowerBound)
        // The card reads the whole graph, whatever the filter draws, which is what its sentence says.
        #expect(source.contains("graphRegion(drawnGraph(graph))"))
        #expect(source.contains("infoDock(graph)"))
        #expect(source.contains("guard !kept.isEmpty else { return graph }"),
                "an empty survivor set must fall back to the full graph rather than draw nothing")
    }
}
#endif

// MARK: - ArchivalNetworkLabelTests (#1384)

/// The archival network's side of #1384. It drew every node's label 8 pt under the node, measured
/// nothing and checked nothing, and cut a disambiguated label's repository half to ten characters
/// with no mark — the two defects #1384 fixed in the co-mention and volume graphs. It now places
/// its labels through the same `GraphNodeLabels.place(_:)`, whose own fixtures are
/// `GraphNodeLabelTests`, and marks every cut.
///
/// Version history:
///   1.0 — 2026-09-24: #1384 review
///   1.1 — 2026-09-24: #1384 review round 2 — by the owner's decision the focus is labelled at
///          every size, on the one plate, over the disc that lies under it at 390 × 300
///   1.2 — 2026-10-01: #1514's regenerated authority — the Whitman File's neighbourhood places 6
///          labels at 1000 × 640 and at 700 × 420
///   1.3 — 2026-10-01: #1437 — the identifier-keeping and distinguishing cuts, and a sweep of the 200
///          most widely cited foci for a node drawn like the focus or like another node; #1438 — the
///          laid-out cases place through the captions and the class box as obstacles, with the place
///          above, and an expanded-umbrella case
///   1.4 — 2026-12-30 (row L208, the owner's answer 1071): the repositories' names, where two had their keyword
struct ArchivalNetworkLabelTests {

    /// A node for the hand-made graphs below.
    private func node(_ id: String, label: String? = nil, kind: ArchivalNetworkNode.Kind = .collection,
                      strength: Double) -> ArchivalNetworkNode {
        ArchivalNetworkNode(id: id, label: label ?? id, name: label ?? id, kind: kind,
                            category: .lotFile, sharedVolumeCount: 2, sharedDocumentCount: 0,
                            measureValue: strength, relativeStrength: strength)
    }

    /// A graph of `nodes` around a focus named "Focus Collection", strongest first as given.
    private func graph(_ nodes: [ArchivalNetworkNode]) -> ArchivalNetworkGraph {
        let focus = AuthorityCollectionRecord(id: "focus", name: "Focus Collection", repository: nil,
                                              lotFileNorm: nil, volumeIds: ["v1", "v2"])
        return ArchivalNetworkGraph(focus: focus, focusCategory: .stateDepartment, nodes: nodes,
                                    nodesAboveThreshold: nodes.count, partnersTotal: nodes.count,
                                    strongestMeasureValue: 1, expandedUmbrella: nil)
    }

    @Test("A disambiguated label marks a cut in either half, and only a cut")
    func aDisambiguatedLabelMarksEachCutHalf() {
        // The name half is cut and marked; the repository — the half that tells the two White House
        // Central Files apart — is whole.
        #expect(ArchivalNetworkBuilder.drawnLabel("White House Central Files · Ford Library")
                == "White House Ce… · Ford Library")
        // Neither half is cut, so neither is marked, though the whole runs past twenty-six. Before
        // #1384 this drew "Dulles Papers… · Eisenhower", marking the half that was whole and
        // cutting the one that told it apart, unmarked.
        #expect(ArchivalNetworkBuilder.drawnLabel("Dulles Papers · Eisenhower Library")
                == "Dulles Papers · Eisenhower Library")
        // Both halves cut, both marked.
        #expect(ArchivalNetworkBuilder.drawnLabel("Staff Secretary Records · Washington National Records Center")
                == "Staff Secretar… · Washington National R…")
        // A label naming one record is cut and marked, with no space left hanging before the mark,
        // and since #1437 its lot number is kept whole.
        #expect(ArchivalNetworkBuilder.drawnLabel("Secretary’s Memoranda of Conversation: Lot 65 D 330")
                == "Secretary’s… Lot 65 D 330")
        #expect(ArchivalNetworkBuilder.drawnLabel("Secretary’s Memoranda of Conversation and Staff Meetings")
                == "Secretary’s Memoranda of…")
        #expect(ArchivalNetworkBuilder.drawnLabel("Whitman File") == "Whitman File")
        // Each half keeps to its limit, the mark included.
        #expect(ArchivalNetworkBuilder.markedCut("Washington National Records Center",
                                                 limit: ArchivalNetworkBuilder.labelQualifierLimit).count
                == ArchivalNetworkBuilder.labelQualifierLimit)
    }

    @Test("A cut keeps a trailing lot or file number whole, so two lots of one series draw apart")
    func aCutKeepsTheTrailingIdentifier() {
        // #1437: the hard cut drew "Conference Files: Lot 64…" for both 64 D 559 and 64 D 560.
        #expect(ArchivalNetworkBuilder.drawnLabel("Conference Files: Lot 64 D 559")
                == "Conference F… Lot 64 D 559")
        #expect(ArchivalNetworkBuilder.drawnLabel("Conference Files: Lot 64 D 560")
                == "Conference F… Lot 64 D 560")
        // The focus label "S/P – NSC Files: Lot 62 D…" lost its final "1".
        #expect(ArchivalNetworkBuilder.drawnLabel("S/P – NSC Files: Lot 62 D 1")
                == "S/P – NSC File… Lot 62 D 1")
        // An accession, and a lot written run together.
        #expect(ArchivalNetworkBuilder.drawnLabel("OSD Files: Executive Office: FRC 71 A 6682")
                == "OSD Files… FRC 71 A 6682")
        #expect(ArchivalNetworkBuilder.drawnLabel("Secretary’s Staff Meetings: Lot 63D75")
                == "Secretary’s Sta… Lot 63D75")
        // Every cut keeps to the limit.
        for name in ["Conference Files: Lot 64 D 559", "S/P – NSC Files: Lot 62 D 1",
                     "OSD Files: Executive Office: FRC 71 A 6682"] {
            #expect(ArchivalNetworkBuilder.drawnLabel(name).count <= ArchivalNetworkBuilder.labelLimit)
        }
    }

    @Test("A name that ends in no identifier, or only an identifier, is cut from the end")
    func aCutWithoutAnIdentifierIsMarkedAtTheEnd() {
        // Letters only after the last digit-free word: no identifier.
        #expect(ArchivalNetworkBuilder.trailingIdentifier(of: "National Security Council Institutional Files (H-Files)") == nil)
        #expect(ArchivalNetworkBuilder.drawnLabel("National Security Council Institutional Files (H-Files)")
                == "National Security Council…")
        // The whole name is the identifier: there is no head to cut.
        #expect(ArchivalNetworkBuilder.trailingIdentifier(of: "Lot 64 D 199 65 D 330 66 D 110") == nil)
        #expect(ArchivalNetworkBuilder.identifierKeepingCut("Lot 64 D 199 65 D 330 66 D 110", limit: 26)
                == ArchivalNetworkBuilder.markedCut("Lot 64 D 199 65 D 330 66 D 110", limit: 26))
        // A keyword with no number after it is not an identifier.
        #expect(ArchivalNetworkBuilder.trailingIdentifier(of: "Records of the Office of the Lot") == nil)
    }

    @Test("Where the identifier leaves too little room for a head, the half draws it alone, marked")
    func aShortHalfDrawsTheIdentifierAlone() {
        // The name half of a qualified label is fifteen characters: "FRC 66 A 3542" leaves one.
        #expect(ArchivalNetworkBuilder.drawnLabel("OSD Files: FRC 66 A 3542 · National Archives")
                == "…FRC 66 A 3542 · National Archives")
        #expect(ArchivalNetworkBuilder.drawnLabel("OSD Files: FRC 65 A 3464 · National Archives")
                == "…FRC 65 A 3464 · National Archives")
        // An identifier that cannot fit even alone falls back to the cut from the end.
        #expect(ArchivalNetworkBuilder.identifierKeepingCut("Records: Lot 64 D 199", limit: 10)
                == ArchivalNetworkBuilder.markedCut("Records: Lot 64 D 199", limit: 10))
    }

    @Test("A node a plain cut draws like the focus or another node is re-cut to show where it differs")
    func alikeNodesShowTheirEnds() throws {
        let focus = AuthorityCollectionRecord(id: "focus", name: "National Security Council Files",
                                              repository: nil, lotFileNorm: nil, volumeIds: ["v1", "v2"])
        let hFiles = node("h", label: "National Security Council Institutional Files (H-Files)", strength: 1)
        let current = node("c", label: "Office of Current Intelligence Files", strength: 0.8)
        let bare = node("b", label: "Office of Current Intelligence", strength: 0.6)
        let g = ArchivalNetworkGraph(focus: focus, focusCategory: .otherInstitution,
                                     nodes: [hFiles, current, bare], nodesAboveThreshold: 3,
                                     partnersTotal: 3, strongestMeasureValue: 1, expandedUmbrella: nil)
        // A plain cut draws all three pairs alike.
        #expect(ArchivalNetworkBuilder.drawnLabel(hFiles.label) == ArchivalNetworkBuilder.drawnLabel(focus.name))
        #expect(ArchivalNetworkBuilder.drawnLabel(current.label) == ArchivalNetworkBuilder.drawnLabel(bare.label))
        let drawn = ArchivalNetworkBuilder.drawnLabels(in: g)
        // The focus keeps its cut; each node shows its own ending.
        #expect(drawn["focus"] == "National Security Council…")
        #expect(drawn["h"] == "National Securi… (H-Files)")
        #expect(drawn["c"] == "Office of Current I… Files")
        #expect(drawn["b"] == "Office of Cu… Intelligence")
        #expect(Set(drawn.values).count == 4, "\(drawn)")
        #expect(drawn.values.allSatisfy { $0.count <= ArchivalNetworkBuilder.labelLimit }, "\(drawn)")
        // The view draws what this says.
        #expect(ArchivalNetworkBuilder.drawnLabel(for: "h", in: g) == drawn["h"])
    }

    @Test("Two qualified nodes a plain cut draws alike are re-cut in their name half")
    func alikeQualifiedNodesShowTheirEnds() {
        let a = node("a", label: "Office of Support Services, Directorate of Intelligence · Central Intelligence Agency", strength: 1)
        let b = node("b", label: "Office of Support Services (DI) · Central Intelligence Agency", strength: 0.5)
        let drawn = ArchivalNetworkBuilder.drawnLabels(in: graph([a, b]))
        #expect(drawn["a"] != drawn["b"], "\(drawn)")
        #expect(drawn["a"]?.hasSuffix(" · Central Intelligence…") == true, "\(drawn)")
        #expect(drawn["b"]?.hasSuffix(" · Central Intelligence…") == true, "\(drawn)")
    }

    /// The 200 most widely cited foci (by citing volumes, then name) under both measures at the
    /// default threshold, collapsed: the graphs #1437 was measured over.
    private static func sweptGraphs() -> [ArchivalNetworkGraph] {
        let records = CollectionAuthorityStore.shared?.collections ?? []
        let foci = records.sorted {
            $0.volumeIds.count != $1.volumeIds.count ? $0.volumeIds.count > $1.volumeIds.count
                : $0.name < $1.name
        }.prefix(200)
        return foci.flatMap { focus in
            ArchivalEdgeMeasure.allCases.map { measure in
                ArchivalNetworkBuilder.graph(focus: focus, in: records,
                                             usage: CollectionUsageIndexStore.shared,
                                             measure: measure, minimumRelativeStrength: 0.25,
                                             expansion: .collapsed)
            }
        }.filter { !$0.nodes.isEmpty }
    }

    @Test("Over the 200 most widely cited foci no node draws like the focus, and no two nodes draw alike")
    func noNodeDrawsLikeTheFocusOrAnother() {
        // Measured with the same sweep on v2 at f5625ca2, before #1437: a node drew exactly like
        // the focus in 40 of 377 graphs (17 a same-named record held elsewhere, 23 a cut), and two
        // nodes alike in 74.
        let graphs = Self.sweptGraphs()
        #expect(graphs.count == ArchivalNetworkLabelTests.sweptGraphCount, "swept \(graphs.count) graphs")
        var likeFocus: [String] = []
        var likeEachOther: [String] = []
        for g in graphs {
            let drawn = ArchivalNetworkBuilder.drawnLabels(in: g)
            let nodeLabels = g.nodes.compactMap { drawn[$0.id] }
            if let focus = drawn[g.focus.id], nodeLabels.contains(focus) {
                likeFocus.append("\(g.focus.name): \(focus)")
            }
            if Set(nodeLabels).count < nodeLabels.count { likeEachOther.append(g.focus.name) }
        }
        #expect(likeFocus.isEmpty, "\(likeFocus.count) graph(s): \(likeFocus.prefix(5))")
        // One graph does since index version 81 (row L171), and over every collection two of 2,558. The two nodes are one file
        // under two records: "Current Economic Developments" stands before FRC 72 A 6248 with a comma in some volumes'
        // lists and a colon in others', and a stray space had kept the names apart.
        #expect(likeEachOther == ["P/PG Files: Lot 60 D 661"], "\(likeEachOther.count) graph(s): \(likeEachOther.prefix(5))")
    }

    /// Graphs with a node among the 400 `sweptGraphs()` builds, on the authority this build bundles.
    static let sweptGraphCount = 377

    @Test("Every repository in the bundled authority is still told from every other once drawn")
    func everyRepositoryStaysDistinctWhenDrawn() throws {
        let repositories = Set((CollectionAuthorityStore.shared?.collections ?? []).compactMap(\.repositoryName))
        #expect(repositories.count > 20, "read \(repositories.count) repositories")
        let drawn = Set(repositories.map {
            ArchivalNetworkBuilder.markedCut($0, limit: ArchivalNetworkBuilder.labelQualifierLimit)
        })
        // Before #1384 the ten-character cut drew "Department" for State and Defense alike.
        #expect(drawn.count == repositories.count,
                "\(repositories.count - drawn.count) repositories drawn alike: \(repositories.sorted())")
        #expect(drawn.allSatisfy { $0.count <= ArchivalNetworkBuilder.labelQualifierLimit })
    }

    @Test("Labels are ranked: the focus, the selected node, then the others strongest first")
    func labelsAreRankedFocusSelectedThenStrength() {
        let g = graph([node("a", strength: 1), node("b", strength: 0.6), node("c", strength: 0.3)])
        #expect(ArchivalNetworkBuilder.labelPriority(g, selectedNodeId: nil) == ["focus", "a", "b", "c"])
        #expect(ArchivalNetworkBuilder.labelPriority(g, selectedNodeId: "c") == ["focus", "c", "a", "b"])
        #expect(ArchivalNetworkBuilder.drawnLabel(for: "focus", in: g) == "Focus Collection")
        #expect(ArchivalNetworkBuilder.drawnLabel(for: "missing", in: g) == nil)
    }

    @Test("Each request carries the radius and shape the canvas draws, and a node with no position or size asks for none")
    func requestsCarryTheDrawnRadiusAndShape() {
        let g = graph([node("a", strength: 1), node("class", kind: .centralFileClass, strength: 0.5),
                       node("gone", strength: 0.2)])
        let layout = ArchivalNetworkLayout(
            positions: ["focus": CGPoint(x: 300, y: 300), "a": CGPoint(x: 200, y: 200),
                        "class": CGPoint(x: 400, y: 200)],
            center: CGPoint(x: 300, y: 300), ringRadii: [], ringFractions: [], outerRadius: 200,
            classHull: nil)
        let size = CGSize(width: 40, height: 10)
        let sizes = ["focus": size, "a": size, "class": size, "gone": size]
        // "gone" has a size and no position.
        let requests = ArchivalNetworkBuilder.labelRequests(g, layout: layout, selectedNodeId: "class",
                                                            sizes: sizes)
        #expect(requests.map(\.id) == ["focus", "class", "a"])
        // The focus's 26 pt; a node's 11 + 11 × strength, 3 pt more while selected.
        let radii: [CGFloat] = [ArchivalNetworkBuilder.focusRadius, 11 + 5.5 + 3, 22]
        #expect(requests.map(\.radius) == radii)
        #expect(requests.map(\.shape) == [.disc, .square, .disc])
        // "a" has a position and no size.
        #expect(ArchivalNetworkBuilder.labelRequests(g, layout: layout, selectedNodeId: nil,
                                                     sizes: ["focus": size, "class": size]).map(\.id)
                == ["focus", "class"])
    }

    /// One laid-out case: a canvas, how many of the Whitman File's labels fit on it, and whether a
    /// node lies under the focus's label there.
    struct LayoutCase: CustomTestStringConvertible, Sendable {
        /// The canvas.
        let canvas: CGSize
        /// Labels placed there, the focus's counted.
        let placed: Int
        /// Of them, labels in the place above their node (#1438).
        let above: Int
        /// Whether a node's circle or square comes within the clearance of the focus's label —
        /// measured, and what #1384's rule would have dropped the focus's label for.
        let nodeUnderFocus: Bool
        /// How the umbrella is drawn — decimal classes put the class box and its border on the canvas.
        var expansion: ArchivalUmbrellaExpansion = .collapsed
        /// The case name Swift Testing shows.
        var testDescription: String {
            "\(Int(canvas.width)) × \(Int(canvas.height))\(expansion == .collapsed ? "" : ", \(expansion.rawValue)") places \(placed), \(above) above\(nodeUnderFocus ? ", a node under the focus" : "")"
        }
    }

    @Test("Over the Whitman File's real neighbourhood, the focus is labelled on its plate, and no partner label touches a label, the plate, a node, a caption or the class box's border",
          // Each authority rebuild moved which partners the wedges draw, so which labels fit moved
          // too: 6 and 6 after #1514's, 7 and 5 after #1466/#1469's, 8 and 4 before. #1438 adds the
          // place above and the obstacles; #1468's regenerated authority renames Indexed Central Files.
          // #1470's review round 1 bounds a class square's corner, moving every caption 4 pt farther
          // out: at 390 × 300 that frees a third label (2 before). L171's authority, at index version 81, moves partners
          // again: 8 and 4 at 700 × 420 (7 and 1 before), and 2 above beside the class box (1 before).
          arguments: [LayoutCase(canvas: CGSize(width: 1000, height: 640), placed: 8, above: 2, nodeUnderFocus: false),
                      LayoutCase(canvas: CGSize(width: 700, height: 420), placed: 8, above: 4, nodeUnderFocus: false),
                      LayoutCase(canvas: CGSize(width: 390, height: 300), placed: 3, above: 1, nodeUnderFocus: true),
                      LayoutCase(canvas: CGSize(width: 1000, height: 640), placed: 6, above: 2, nodeUnderFocus: false,
                                 expansion: .decimalClasses)])
    func aLaidOutNeighbourhoodPlacesClearLabels(_ layoutCase: LayoutCase) throws {
        let records = CollectionAuthorityStore.shared?.collections ?? []
        let whitman = try #require(records.first { $0.name == "Whitman File" && $0.repository == "Eisenhower Library" })
        let g = ArchivalNetworkBuilder.graph(focus: whitman, in: records,
                                             usage: CollectionUsageIndexStore.shared,
                                             measure: .sharedVolumes, minimumRelativeStrength: 0.25,
                                             expansion: layoutCase.expansion)
        #expect((g.expandedUmbrella != nil) == (layoutCase.expansion != .collapsed))
        let layout = ArchivalNetworkBuilder.layout(g, in: layoutCase.canvas)
        var sizes: [String: CGSize] = [:]
        for id in ArchivalNetworkBuilder.labelPriority(g, selectedNodeId: nil) {
            sizes[id] = GraphNodeLabelTests.estimatedSize(ArchivalNetworkBuilder.drawnLabel(for: id, in: g) ?? "",
                                                          fontSize: id == whitman.id ? 9 : 8)
        }
        let requests = ArchivalNetworkBuilder.labelRequests(g, layout: layout, selectedNodeId: nil, sizes: sizes)
        let obstacles = ArchivalNetworkBuilder.labelObstacles(layout)
        let placed = GraphNodeLabels.place(requests, avoiding: obstacles)

        #expect(requests.count == g.nodes.count + 1)
        // Four custodian captions, and with the class box its caption and four border rects.
        #expect(obstacles.count == (layoutCase.expansion == .collapsed ? 4 : 9), "\(obstacles.count) obstacles")
        // The layout the graph really produces collides: drawn as before #1384, every label under
        // its node, the labels break the placement's promise.
        let everyLabel = requests.reduce(into: [String: CGRect]()) { $0[$1.id] = GraphNodeLabels.labelRect(for: $1) }
        #expect(!GraphNodeLabelTests.clearanceViolations(placed: everyLabel, requests: requests).isEmpty)
        #if !SWIFT_PACKAGE // pinned where the captions are measured with UIKit, which the package estimates
        // Pinned, so the counts `Planning/DEVELOPMENT-PLAN.md` states cannot drift unnoticed.
        #expect(placed.count == layoutCase.placed, "placed \(placed.count) of \(requests.count)")
        let above = requests.dropFirst().filter { placed[$0.id] == GraphNodeLabels.labelRectAbove(for: $0) }
        #expect(above.count == layoutCase.above, "\(above.count) above their node")
        #endif
        // The focus is labelled at every size — at 390 × 300 over the node under it (the owner's
        // decision) — on the one plate, which no partner label overlaps.
        let focusRect = GraphNodeLabels.labelRect(for: requests[0])
        let under = GraphNodeLabelTests.discsUnder(focusRect, of: whitman.id, requests: requests)
        #expect(under.isEmpty == !layoutCase.nodeUnderFocus, "\(under)")
        #expect(placed[whitman.id] == focusRect)
        #expect(GraphNodeLabels.plate(for: requests, placed: placed)
                == GraphNodeLabels.plateRect(behind: focusRect))
        let overlaps = GraphNodeLabelTests.plateOverlaps(placed: placed, requests: requests)
        #expect(overlaps.isEmpty, "\(overlaps)")
        let violations = GraphNodeLabelTests.clearanceViolations(placed: placed, requests: requests)
        #expect(violations.isEmpty, "\(violations.count) violation(s): \(violations.prefix(5))")
        // #1438: no partner label comes within the clearance of a caption or the box's border.
        let onObstacles = placed.filter { id, rect in
            id != whitman.id && obstacles.contains { ArchivalNetworkBuilder.rectGap(rect, $0) < GraphNodeLabels.clearance }
        }
        #expect(onObstacles.isEmpty, "\(onObstacles)")
    }
}


// MARK: - ArchivalNetworkCaptionTests (#1470, #1438)

/// The custodian captions' reserved rects (#1470, owner decision D12) and the labels that keep clear
/// of them (#1438), over real neighbourhoods at six canvas sizes.
///
/// Before #1470 a caption was drawn first, at 45° into its wedge and 0.93 × the outer radius, and
/// the nodes, class squares and class box drawn after it covered it on a small canvas; nothing kept
/// a label off it either ("JCS Records" ran into "OTHER INSTITUTIONS" on the Mac). The layout now
/// reserves each caption's rect beyond every node, and the placement takes the captions and the box
/// as obstacles. The sizes are the Mac's smallest and larger windows, an iPhone's portrait sheet and
/// its compact-height landscape one; the graphs, the 100 most widely cited foci under each umbrella
/// expansion that draws one.
///
/// Every node is taken as selected, the largest it is drawn, and by the outline it is drawn with: a
/// collection's disc, and a class's rounded square, whose corners reach past the disc of the same
/// radius (`selectedOutlineGap(from:to:at:)`). At the swept 25% threshold a class sits at least
/// 9.75 pt inside the outer ring, so no corner comes near a caption there; the bound a corner can
/// reach, at no strength on the ring, is `theNodeReachBoundsEveryNode`'s to hold.
///
/// Version history:
///   1.0 — 2026-10-01: #1470, #1438
///   1.1 — 2026-10-01: #1470 review round 1 — a class is its rounded square, not a disc, in the
///          sweep and in the node reach; the caption font against what the layout measures
@Suite("Archival network — reserved captions (#1470, #1438)")
struct ArchivalNetworkCaptionTests {

    /// The gap between `rect` and the outline `node` draws at `p` while selected — its white
    /// ring's outer edge — negative when they overlap. A collection's is a disc; a class's is a
    /// rounded square, which is a square of half-side `h − c` grown by `c` every way, `h` being the
    /// ring's outer half-side and `c` its outer corner radius. Read from the builder's drawing
    /// constants, which the canvas draws with.
    static func selectedOutlineGap(from rect: CGRect, to node: ArchivalNetworkNode, at p: CGPoint) -> CGFloat {
        let r = ArchivalNetworkBuilder.drawnRadius(for: node, isSelected: true)
        let ring = ArchivalNetworkBuilder.selectionRingGap + ArchivalNetworkBuilder.selectionRingWidth / 2
        switch node.kind {
        case .collection:
            return hypot(max(rect.minX - p.x, 0, p.x - rect.maxX), max(rect.minY - p.y, 0, p.y - rect.maxY))
                - (r + ring)
        case .centralFileClass:
            let c = r * ArchivalNetworkBuilder.selectedClassCornerFraction + ArchivalNetworkBuilder.selectionRingWidth / 2
            let core = r + ring - c
            return hypot(max(rect.minX - (p.x + core), 0, (p.x - core) - rect.maxX),
                         max(rect.minY - (p.y + core), 0, (p.y - core) - rect.maxY)) - c
        }
    }

    /// The farthest the outline `node` draws while selected reaches from its own centre, in any
    /// direction: a disc's radius and ring, or a rounded square's corner.
    static func selectedOutlineExtent(of node: ArchivalNetworkNode) -> CGFloat {
        let r = ArchivalNetworkBuilder.drawnRadius(for: node, isSelected: true)
        let ring = ArchivalNetworkBuilder.selectionRingGap + ArchivalNetworkBuilder.selectionRingWidth / 2
        guard node.kind == .centralFileClass else { return r + ring }
        let c = r * ArchivalNetworkBuilder.selectedClassCornerFraction + ArchivalNetworkBuilder.selectionRingWidth / 2
        return (r + ring - c) * 2.squareRoot() + c
    }

    /// The canvases swept.
    static let canvases: [CGSize] = [CGSize(width: 390, height: 300), CGSize(width: 700, height: 420),
                                     CGSize(width: 1000, height: 640), CGSize(width: 1300, height: 800),
                                     CGSize(width: 402, height: 520), CGSize(width: 874, height: 180)]

    /// The 100 most widely cited foci, collapsed and under each expansion that draws classes, built once
    /// for the twelve cases that sweep them.
    private static let sweptGraphs: [ArchivalNetworkGraph] = {
        let records = CollectionAuthorityStore.shared?.collections ?? []
        let foci = records.sorted {
            $0.volumeIds.count != $1.volumeIds.count ? $0.volumeIds.count > $1.volumeIds.count
                : $0.name < $1.name
        }.prefix(100)
        // An expansion that drew no class leaves the collapsed graph, which is swept once.
        return foci.flatMap { focus in
            ArchivalUmbrellaExpansion.allCases.compactMap { expansion -> ArchivalNetworkGraph? in
                let g = ArchivalNetworkBuilder.graph(focus: focus, in: records,
                                                     usage: CollectionUsageIndexStore.shared,
                                                     measure: .sharedVolumes, minimumRelativeStrength: 0.25,
                                                     expansion: expansion)
                return !g.nodes.isEmpty && g.expansion == expansion ? g : nil
            }
        }
    }()

    @Test("Every custodian caption keeps clear of every node, the class box and its caption, inside the canvas",
          arguments: canvases)
    func captionsAreReservedClearOfEverything(_ canvas: CGSize) {
        let graphs = Self.sweptGraphs
        #expect(graphs.count > 150, "swept \(graphs.count) graphs")
        #expect(graphs.contains { $0.expansion != .collapsed }, "no graph drew the class box")
        let clearance = GraphNodeLabels.clearance
        var failures: [String] = []
        var captionsChecked = 0
        for g in graphs {
            let layout = ArchivalNetworkBuilder.layout(g, in: canvas)
            let bounds = CGRect(origin: .zero, size: canvas)
            for category in ArchivalRepositoryCategory.ordered {
                guard let caption = layout.captions[category] else {
                    failures.append("\(g.focus.name): no \(category) caption")
                    continue
                }
                captionsChecked += 1
                let rect = caption.rect
                #expect(caption.text == ArchivalNetworkBuilder.captionText(for: category))
                if !bounds.contains(rect) { failures.append("\(g.focus.name) \(category): off the canvas") }
                for node in g.nodes {
                    guard let p = layout.positions[node.id] else { continue }
                    if Self.selectedOutlineGap(from: rect, to: node, at: p) < clearance {
                        failures.append("\(g.focus.name) \(category): under \(node.label)")
                    }
                }
                if let hull = layout.classHull, g.expansion != .collapsed,
                   ArchivalNetworkBuilder.rectGap(rect, hull) < clearance {
                    failures.append("\(g.focus.name) \(category): on the class box")
                }
                if let hullCaption = layout.hullCaption,
                   ArchivalNetworkBuilder.rectGap(rect, hullCaption.rect) < clearance {
                    failures.append("\(g.focus.name) \(category): on the class box's caption")
                }
            }
            let rects = layout.captions.values.map(\.rect)
            for i in rects.indices {
                for j in rects.indices where j > i && ArchivalNetworkBuilder.rectGap(rects[i], rects[j]) < clearance {
                    failures.append("\(g.focus.name): two captions meet")
                }
            }
        }
        #expect(captionsChecked == graphs.count * 4)
        #expect(failures.isEmpty, "\(failures.count) failure(s): \(failures.prefix(6))")
    }

    @Test("No partner label comes within the clearance of a caption or the class box's border",
          arguments: canvases)
    func labelsKeepClearOfTheCaptions(_ canvas: CGSize) {
        var failures: [String] = []
        var labelsChecked = 0
        for g in Self.sweptGraphs {
            let layout = ArchivalNetworkBuilder.layout(g, in: canvas)
            var sizes: [String: CGSize] = [:]
            for id in ArchivalNetworkBuilder.labelPriority(g, selectedNodeId: nil) {
                sizes[id] = GraphNodeLabelTests.estimatedSize(ArchivalNetworkBuilder.drawnLabel(for: id, in: g) ?? "",
                                                              fontSize: id == g.focus.id ? 9 : 8)
            }
            let requests = ArchivalNetworkBuilder.labelRequests(g, layout: layout, selectedNodeId: nil, sizes: sizes)
            let obstacles = ArchivalNetworkBuilder.labelObstacles(layout)
            let placed = GraphNodeLabels.place(requests, avoiding: obstacles)
            for (id, rect) in placed where id != g.focus.id {
                labelsChecked += 1
                if obstacles.contains(where: { ArchivalNetworkBuilder.rectGap(rect, $0) < GraphNodeLabels.clearance }) {
                    failures.append("\(g.focus.name): \(id)")
                }
            }
        }
        #expect(labelsChecked > 100, "checked \(labelsChecked) placed labels")
        #expect(failures.isEmpty, "\(failures.count) label(s) on an obstacle: \(failures.prefix(6))")
    }

    @Test("A caption is reserved beyond the farthest a node can reach, a class square's corner included",
          arguments: [CGSize(width: 240, height: 160), CGSize(width: 700, height: 420)])
    func theNodeReachBoundsEveryNode(_ canvas: CGSize) {
        // Every strength from nothing to the strongest, selected, as a collection's disc and as a
        // class's rounded square: on the 240 × 160 canvas the outer radius sits at its 60 pt floor,
        // where `outer − inner` is at its least, 39 pt.
        let focus = AuthorityCollectionRecord(id: "f", name: "Focus", repository: nil, lotFileNorm: nil,
                                              volumeIds: ["v1", "v2"])
        let strengths = Array(stride(from: 0.0, through: 1.0, by: 0.05))
        let nodes = strengths.map { s in
            ArchivalNetworkNode(id: "n\(s)", label: "n", name: "n", kind: .collection,
                                category: .otherInstitution, sharedVolumeCount: 2,
                                sharedDocumentCount: nil, measureValue: s, relativeStrength: s)
        } + strengths.map { s in
            ArchivalNetworkNode(id: "c\(s)", label: "c", name: "c", kind: .centralFileClass,
                                category: .stateDepartment, sharedVolumeCount: 2,
                                sharedDocumentCount: nil, measureValue: s, relativeStrength: s)
        }
        let g = ArchivalNetworkGraph(focus: focus, focusCategory: .stateDepartment, nodes: nodes,
                                     nodesAboveThreshold: nodes.count, partnersTotal: nodes.count,
                                     strongestMeasureValue: 1, expandedUmbrella: nil)
        let layout = ArchivalNetworkBuilder.layout(g, in: canvas)
        let reach = ArchivalNetworkBuilder.nodeReach(outerRadius: layout.outerRadius)
        var checked = 0
        for node in nodes {
            guard let p = layout.positions[node.id] else { continue }
            checked += 1
            let farthest = hypot(p.x - layout.center.x, p.y - layout.center.y) + Self.selectedOutlineExtent(of: node)
            #expect(farthest <= reach + 0.001, "\(node.kind) at \(node.relativeStrength): \(farthest) past \(reach)")
        }
        #expect(checked == nodes.count, "laid out \(checked) of \(nodes.count) nodes")
        // The bound is tight: the weakest class, selected, reaches it.
        let weakestClass = Self.selectedOutlineExtent(of: nodes[strengths.count]) + layout.outerRadius
        #expect(abs(weakestClass - reach) < 0.001, "\(weakestClass) against \(reach)")
    }

    #if !SWIFT_PACKAGE // the canvas's font and the app's measure of it are UIKit's
    @MainActor
    @Test("The canvas draws every caption in the font the layout measures")
    func theCaptionFontIsTheMeasuredOne() {
        let texts = ArchivalRepositoryCategory.ordered.map(ArchivalNetworkBuilder.captionText(for:))
            + ArchivalUmbrellaExpansion.allCases.filter { $0 != .collapsed }
                .map(ArchivalNetworkBuilder.hullCaptionText(for:))
        #expect(texts.count >= 6, "\(texts)")
        for text in texts {
            let drawn = UIHostingController(rootView: Text(verbatim: text)
                .font(ArchivalNetworkBuilder.captionFont).fixedSize())
                .sizeThatFits(in: CGSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude))
            let measured = ArchivalNetworkBuilder.measuredCaptionSize(text)
            #expect(abs(ceil(drawn.width) - measured.width) <= 1 && abs(ceil(drawn.height) - measured.height) <= 1,
                    "\(text): drawn \(drawn), measured \(measured)")
        }
    }
    #endif

    @Test("On a canvas too small to clear every node, each caption still sits inside the canvas, in its own quadrant")
    func aTinyCanvasKeepsEachCaptionInItsQuadrant() throws {
        // 240 × 160: the outer radius is held at its 60 pt floor, so a node can reach 77 pt from the
        // centre and no caption 70–125 pt wide clears it anywhere on its ray. The layout takes the
        // point that comes closest instead.
        let records = CollectionAuthorityStore.shared?.collections ?? []
        let whitman = try #require(records.first { $0.name == "Whitman File" && $0.repository == "Eisenhower Library" })
        let g = ArchivalNetworkBuilder.graph(focus: whitman, in: records, usage: CollectionUsageIndexStore.shared,
                                             measure: .sharedVolumes, minimumRelativeStrength: 0.25,
                                             expansion: .collapsed)
        let canvas = CGSize(width: 240, height: 160)
        let layout = ArchivalNetworkBuilder.layout(g, in: canvas)
        let reach = ArchivalNetworkBuilder.nodeReach(outerRadius: layout.outerRadius)
        for category in ArchivalRepositoryCategory.ordered {
            let rect = try #require(layout.captions[category]?.rect)
            #expect(CGRect(origin: .zero, size: canvas).contains(rect), "\(category): \(rect)")
            let left = category == .stateDepartment || category == .otherInstitution
            let top = category == .stateDepartment || category == .lotFile
            #expect((rect.midX < layout.center.x) == left && (rect.midY < layout.center.y) == top,
                    "\(category) at \(rect), centre \(layout.center)")
            // Nothing cleared the nodes here: this is the fallback, not the rule.
            let nearest = hypot(max(rect.minX - layout.center.x, 0, layout.center.x - rect.maxX),
                                max(rect.minY - layout.center.y, 0, layout.center.y - rect.maxY))
            #expect(nearest - reach < GraphNodeLabels.clearance, "\(category) cleared the nodes at \(nearest)")
        }
    }

    @Test("The class box's caption is reserved above the box, and slides sideways only to clear a custodian's")
    func theBoxCaptionSitsAboveTheBox() throws {
        let records = CollectionAuthorityStore.shared?.collections ?? []
        let whitman = try #require(records.first { $0.name == "Whitman File" && $0.repository == "Eisenhower Library" })
        let g = ArchivalNetworkBuilder.graph(focus: whitman, in: records, usage: CollectionUsageIndexStore.shared,
                                             measure: .sharedVolumes, minimumRelativeStrength: 0.25,
                                             expansion: .decimalClasses)
        #expect(g.expansion == .decimalClasses)
        let layout = ArchivalNetworkBuilder.layout(g, in: CGSize(width: 1000, height: 640))
        let hull = try #require(layout.classHull)
        let caption = try #require(layout.hullCaption)
        #expect(caption.text == ArchivalNetworkBuilder.hullCaptionText(for: .decimalClasses))
        // Centred on the box, 8 pt above its top.
        #expect(abs(caption.rect.midX - hull.midX) < 0.001)
        #expect(abs(caption.rect.midY - (hull.minY - 8)) < 0.001)
        // A collapsed graph draws no box and reserves no box caption.
        let collapsed = ArchivalNetworkBuilder.graph(focus: whitman, in: records, usage: CollectionUsageIndexStore.shared,
                                                     measure: .sharedVolumes, minimumRelativeStrength: 0.25,
                                                     expansion: .collapsed)
        #expect(ArchivalNetworkBuilder.layout(collapsed, in: CGSize(width: 1000, height: 640)).hullCaption == nil)
    }
}

// MARK: - ArchivalNetworkGroupSentenceTests

/// The Network's card for a selected wedge (row L169): `ArchivalCounts.networkGroup`, which has a sentence for each state
/// a wedge can hold. Each expectation is the owner's own text (answer 738), or that text around another name or count.
///
/// The figures in the approved text were measured on the bundled indexes at the slider's default. These graphs are made by
/// hand, so an index that is regenerated moves none of them.
///
/// Version history:
///   1.0 — 2026-12-21: row L169
@Suite("Archival network — the group card's sentence (row L169)")
struct ArchivalNetworkGroupSentenceTests {

    /// The locale the counts below are grouped in.
    private static let us = Locale(identifier: "en_US")

    /// The card's sentence for the lot files, in a graph of `lots` and then of as many libraries as `libraries` says.
    ///
    /// - Parameters:
    ///   - lots: The lot files the graph draws, each a name and the volumes it shares with the focus, in the graph's order.
    ///   - libraries: How many presidential libraries it draws after them, each sharing 90 volumes, more than any lot file.
    private func sentence(_ lots: [(name: String, volumes: Int)], libraries: Int = 0,
                          canLowerThreshold: Bool = true) -> String {
        func node(_ id: String, _ name: String, _ category: ArchivalRepositoryCategory, _ volumes: Int) -> ArchivalNetworkNode {
            ArchivalNetworkNode(id: id, label: name, name: name, kind: .collection, category: category,
                                sharedVolumeCount: volumes, sharedDocumentCount: 0, measureValue: 1, relativeStrength: 1)
        }
        let nodes = lots.enumerated().map { node("lot\($0.offset)", $0.element.name, .lotFile, $0.element.volumes) }
            + (0..<libraries).map { node("library\($0)", "Library \($0)", .presidentialLibrary, 90) }
        let focus = AuthorityCollectionRecord(id: "focus", name: "Focus Collection", repository: nil, lotFileNorm: nil,
                                              volumeIds: ["v1", "v2"])
        let graph = ArchivalNetworkGraph(focus: focus, focusCategory: .stateDepartment, nodes: nodes,
                                         nodesAboveThreshold: nodes.count, partnersTotal: nodes.count,
                                         strongestMeasureValue: 1, expandedUmbrella: nil)
        return ArchivalCounts.networkGroup(.lotFile, in: graph, canLowerThreshold: canLowerThreshold, locale: Self.us)
    }

    @Test("Some of the graph's partners: one leads, several tie, or all share the same number")
    func someOfThePartners() {
        #expect(sentence([("INR – NIE Files", 40), ("IO Files", 12), ("Lot 54 D 270", 3), ("NAC Files", 3), ("CFM Files", 2)],
                         libraries: 18)
                == "The full graph shows 23 partners, 5 of them in this group. Of those 5, INR – NIE Files shares the most volumes: 40.")
        #expect(sentence([("Dulles Papers", 42), ("Whitman File", 42), ("IO Files", 9), ("NAC Files", 8), ("CFM Files", 3),
                          ("Lot 54 D 270", 2)], libraries: 12)
                == "The full graph shows 18 partners, 6 of them in this group. Of those 6, Dulles Papers is one of 2 that share the most volumes: 42 each.")
        #expect(sentence([("Dulles Papers", 14), ("Whitman File", 14)], libraries: 16)
                == "The full graph shows 18 partners, 2 of them in this group, with 14 shared volumes each.")
        #expect(sentence([("Central Foreign Policy File", 24)], libraries: 18)
                == "The full graph shows 19 partners, 1 of them in this group: Central Foreign Policy File, with 24 shared volumes.")
    }

    @Test("Every one of the graph's partners: the only one, both of two, or all of more")
    func everyPartner() {
        #expect(sentence([("IO Files", 2)])
                == "The full graph shows 1 partner, and it’s in this group: IO Files, with 2 shared volumes.")
        #expect(sentence([("IO Files", 2), ("NAC Files", 2)])
                == "The full graph shows 2 partners, both in this group, with 2 shared volumes each.")
        #expect(sentence([("Lot 52–M45", 3), ("NAC Files", 2)])
                == "The full graph shows 2 partners, both in this group. Lot 52–M45 shares the most volumes: 3.")
        #expect(sentence([("IO Files", 2), ("NAC Files", 2), ("CFM Files", 2)])
                == "The full graph shows 3 partners, all in this group, with 2 shared volumes each.")
        #expect(sentence([("Roosevelt Papers", 6), ("IO Files", 5), ("NAC Files", 5), ("CFM Files", 2), ("Lot 54 D 270", 2),
                          ("Lot 60 D 137", 2)])
                == "The full graph shows 6 partners, all in this group. Roosevelt Papers shares the most volumes: 6.")
        #expect(sentence([("White House Files", 4), ("IO Files", 4), ("NAC Files", 4), ("CFM Files", 4), ("Lot 54 D 270", 2),
                          ("Lot 60 D 137", 2)])
                == "The full graph shows 6 partners, all in this group. White House Files is one of 4 that share the most volumes: 4 each.")
    }

    @Test("No partner: the slider is offered only while it can go lower")
    func noPartner() {
        #expect(sentence([], libraries: 3)
                == "No partner in this group has a link strong enough to show. Lower “Show links above” to look for weaker ones.")
        #expect(sentence([], libraries: 3, canLowerThreshold: false)
                == "No partner in this group has a link strong enough to show.")
    }

    @Test("The one that shares the most volumes is named, wherever the measure ranks it")
    func namesByVolumes() {
        // The graph ranks by the share of volumes in common, or by documents, so its first partner can share fewer volumes.
        #expect(sentence([("Dulles Papers", 12), ("Whitman File", 40)], libraries: 1)
                == "The full graph shows 3 partners, 2 of them in this group. Of those 2, Whitman File shares the most volumes: 40.")
        // Of several that tie, the first in the graph's order.
        #expect(sentence([("IO Files", 3), ("Whitman File", 40), ("Dulles Papers", 40)])
                == "The full graph shows 3 partners, all in this group. Whitman File is one of 2 that share the most volumes: 40 each.")
    }

    @Test("Counts are grouped, and a long name is cut like every name in a panel's sentence")
    func countsAndLongNames() {
        #expect(sentence([("IO Files", 1_204)], libraries: 1_304)
                == "The full graph shows 1,305 partners, 1 of them in this group: IO Files, with 1,204 shared volumes.")
        let long = String(repeating: "Conference Files ", count: 12)
        let cut = ArchivalNetworkBuilder.sentenceName(long)
        #expect(cut.hasSuffix("…"))
        #expect(sentence([(long, 3), ("IO Files", 2)])
                == "The full graph shows 2 partners, both in this group. \(cut) shares the most volumes: 3.")
    }
}

// MARK: - ArchivalNetworkCardNameTests

/// The two cards' sentences around a name that ends in a mark (row L169).
///
/// The authority takes a collection's name from a volume's list of sources, and 260 of the 3,977 bundled ones kept the mark
/// the list printed after it: *Rusk Files:*, *ODDI Registry of NIE and SNIE Files.* The bundled list has had none since row
/// L171, but for the period of an abbreviation. A card's sentence still drops a mark, for an older list, unless it's an
/// abbreviation's period; at the sentence's end that goes too, since the sentence has its own.
///
/// Version history:
///   1.0 — 2026-12-22: row L169
///   1.1 — 2026-12-22: row L171: the bundled names have lost their marks, so these are names as the list had them
@Suite("Archival network — a card's sentence around a name that ends in a mark (row L169)")
struct ArchivalNetworkCardNameTests {

    /// Names as the bundled list had them until row L171, one of each kind: as they were filed, before another word or a
    /// comma, and before the sentence's period.
    ///
    /// Two had a space before their period, and a card cuts both long before it. One is here as the card
    /// showed it, beside a made-up name short enough to reach the mark.
    private static let names: [(filed: String, inside: String, atTheEnd: String)] = [
        ("ODDI Registry of NIE and SNIE Files.", "ODDI Registry of NIE and SNIE Files", "ODDI Registry of NIE and SNIE Files"),
        ("Rusk Files:", "Rusk Files", "Rusk Files"),
        ("Glenn R. Schleede Files,", "Glenn R. Schleede Files", "Glenn R. Schleede Files"),
        ("National Defense University, Fort McNair, Washington, D.C.", "National Defense University, Fort McNair, Washington, D.C.",
         "National Defense University, Fort McNair, Washington, D.C"),
        ("National Defense University, Washington, D. C.", "National Defense University, Washington, D. C.",
         "National Defense University, Washington, D. C"),
        ("POL HK – US , political affairs and relations, Hong Kong and the U.S.",
         "POL HK – US , political affairs and relations, Hong Kong and the U.S.",
         "POL HK – US , political affairs and relations, Hong Kong and the U.S"),
        ("Papers of Arthur Schlesinger, Jr.", "Papers of Arthur Schlesinger, Jr.", "Papers of Arthur Schlesinger, Jr"),
        ("US Govt-State Dept.", "US Govt-State Dept.", "US Govt-State Dept"),
        ("Conference Files, 1953 ff.", "Conference Files, 1953 ff.", "Conference Files, 1953 ff"),
        ("Directorate of Operations Near East Division files, including material concerning the attack on the USS Liberty .",
         "Directorate of Operations Near East Division files, including material…",
         "Directorate of Operations Near East Division files, including material…"),
        ("Near East Division Files .", "Near East Division Files", "Near East Division Files"),
        ("INR – NIE Files", "INR – NIE Files", "INR – NIE Files"),
    ]

    /// A graph of one lot file, or of two, around a focus.
    private func graph(focus: String, lots: [(name: String, volumes: Int)], documents: Int? = nil) -> ArchivalNetworkGraph {
        let nodes = lots.enumerated().map { place, lot in
            ArchivalNetworkNode(id: "lot\(place)", label: lot.name, name: lot.name, kind: .collection, category: .lotFile,
                                sharedVolumeCount: lot.volumes, sharedDocumentCount: documents, measureValue: 1, relativeStrength: 1)
        }
        return ArchivalNetworkGraph(
            focus: AuthorityCollectionRecord(id: "focus", name: focus, repository: nil, lotFileNorm: nil, volumeIds: ["v1", "v2"]),
            focusCategory: .stateDepartment, nodes: nodes, nodesAboveThreshold: nodes.count, partnersTotal: nodes.count,
            strongestMeasureValue: 1, expandedUmbrella: nil)
    }

    @Test("The group's card: before a comma, and as the sentence's first words")
    func groupCard() {
        let us = Locale(identifier: "en_US")
        for name in Self.names {
            #expect(ArchivalCounts.networkGroup(.lotFile, in: graph(focus: "Focus", lots: [(name.filed, 3)]),
                                                canLowerThreshold: true, locale: us)
                    == "The full graph shows 1 partner, and it’s in this group: \(name.inside), with 3 shared volumes.")
            #expect(ArchivalCounts.networkGroup(.lotFile, in: graph(focus: "Focus", lots: [(name.filed, 3), ("IO Files", 2)]),
                                                canLowerThreshold: true, locale: us)
                    == "The full graph shows 2 partners, both in this group. \(name.inside) shares the most volumes: 3.")
        }
    }

    @Test("The selected partner's card: inside a sentence, and before a comma")
    func partnerCard() throws {
        // An index with no row for the focus, which one of the card's sentences says.
        let payload: [String: Any] = [
            "schemaVersion": 1, "generated": "2026-12-22", "volumes": ["v1", "v2"], "volumeNoteCounts": [0, 0],
            "collectionIds": ["lot0"], "classKeys": [String](), "categories": [String](),
            "collections": [["k": 0, "v": [0, 1], "n": [5, 5]]], "classes": [[String: Any]](), "volumeCategories": [[String: Any]](),
            "coverage": ["volumesScanned": 2, "volumesWithNotes": 2, "noteCount": 0, "notesInACollection": 0,
                         "notesWithAClassKey": 0, "authorityCollectionCount": 1, "authorityCollectionsReached": 1],
        ]
        let usage = try JSONDecoder().decode(CollectionUsageIndex.self, from: JSONSerialization.data(withJSONObject: payload))
        func detail(_ focus: String, documents: Int?, usage: CollectionUsageIndex?) throws -> String {
            let graph = graph(focus: focus, lots: [("IO Files", 3)], documents: documents)
            return ArchivalNetworkBuilder.cardDetail(for: try #require(graph.nodes.first), in: graph, usage: usage)
        }
        for name in Self.names {
            let cited = "Both this collection and \(name.inside) are cited in 3 volumes. "
            #expect(try detail(name.filed, documents: 31, usage: usage)
                    == cited + "Their shared documents come to 31: for each of those volumes, the app takes the smaller of the two collections’ document counts, and adds these up. No document is counted for both.")
            #expect(try detail(name.filed, documents: nil, usage: usage)
                    == cited + "The app matched no document to \(name.inside), so it can’t count their shared documents.")
            #expect(try detail(name.filed, documents: nil, usage: nil)
                    == cited + "The app couldn’t read its document counts, so it can’t count their shared documents.")
        }
    }
}

#if !SWIFT_PACKAGE // the dock and the card are SwiftUI views, hosted in UIKit
// MARK: - ArchivalNetworkNodeCardTests (#1468)

/// The selected node's card (#1468): however long the name, the actions stay in the dock.
///
/// It hosts the dock itself (`ArchivalNetworkInfoDock`) with the card in it, in a window, at an
/// iPhone's width, and reads where each of the three buttons a collection node offers was laid out
/// — so it reads the real layout, the card's order and the dock's padding included, rather than a
/// description of them. A button counts as in the dock when its frame lies inside the dock's
/// padding on both sides and ends above the bottom padding, where the dock would have to scroll to
/// it. The widths are an iPhone 17 (402 pt), an iPhone SE (375 pt, the narrowest) and an iPhone 17
/// Pro Max (440 pt) in portrait, and an iPhone SE turned sideways (667 pt) for the compact-height
/// dock. The default text size is pinned, since at larger sizes the rows outgrow the fixed dock,
/// which then scrolls (the card's doc says so). Each hosted dock prints the rows it measured
/// (`[#1468] dock …`).
///
/// Version history:
///   1.0 — 2026-10-01: #1468
///   1.1 — 2026-10-01: #1468 review round 1 — the buttons' frames inside the hosted dock, where
///          the first version measured the lead's height alone and passed with "Open Collection"
///          scrolled past the dock's right edge on an iPhone; the real 2,150-character paragraph
@MainActor
@Suite("Archival network — the selected node's card (#1468)")
struct ArchivalNetworkNodeCardTests {

    /// The front-matter paragraph Indexed Central Files was named by before #1468, which the bundled
    /// authority keeps as that record's longest alias: 2,149 characters, and 2,150 until index version 81 took
    /// the space before a comma that the page doesn't print (row L171, the owner's answer 797).
    static func longName() throws -> String {
        let record = try #require(CollectionAuthorityStore.shared?.collections.first {
            $0.id == "txt:department of state|indexed central file"
        })
        let paragraph = try #require(record.aliases.max { $0.count < $1.count })
        #expect(paragraph.count == 2_149, "\(paragraph.count) characters")
        return paragraph
    }

    /// The three actions a collection node offers, as `ArchivalNetworkView.nodeActions(_:)` titles them.
    static let actions: [(title: String, symbol: String)] = [
        ("Explore This Collection", "point.3.connected.trianglepath.dotted"),
        ("Show Archival Neighbors", "square.stack.3d.up"),
        ("Open Collection", "archivebox"),
    ]

    /// The detail sentence under the card: the counted one, as a partner of Whitman File gets it.
    static let detail = "Both this collection and Whitman File are cited in 2 volumes. Their shared documents come to 31: for each of those volumes, the app takes the smaller of the two collections’ document counts, and adds these up. No document is counted for both."

    /// A card for `name` with the three actions.
    private func card(_ name: String, isCompact: Bool,
                      onButton: @escaping (String, CGRect) -> Void = { _, _ in }) -> some View {
        ArchivalNetworkNodeCard(name: name, caption: "Department of State", detail: Self.detail,
                                isCompact: isCompact) {
            ForEach(Self.actions, id: \.title) { action in
                Button {} label: { Label(action.title, systemImage: action.symbol) }
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: {
                        onButton(action.title, $0)
                    }
            }
        }
    }

    /// Where the hosted dock and each of its card's buttons were laid out, in window coordinates.
    private func hostedFrames(name: String, width: CGFloat,
                              isCompact: Bool) async throws -> (dock: CGRect, buttons: [String: CGRect]) {
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
            "The test host has no window scene to host the dock in")
        let frames = FrameLog()
        let dock = ArchivalNetworkInfoDock(isCompact: isCompact) {
            card(name, isCompact: isCompact) { frames.buttons[$0] = $1 }
        }
        .frame(width: width)
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frames.dock = $0 }
        .environment(\.dynamicTypeSize, .large)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: VStack(spacing: 0) { dock; Spacer(minLength: 0) })
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        defer {
            window.isHidden = true
            window.rootViewController = nil
        }
        var polls = 0
        while frames.dock == nil || frames.buttons.count < Self.actions.count, polls < 100 {
            try await Task.sleep(for: .milliseconds(20))
            polls += 1
        }
        // One more pass, so a frame reported before the layout settled is replaced.
        try await Task.sleep(for: .milliseconds(100))
        let dockFrame = try #require(frames.dock, "the dock reported no frame")
        // The log's record of the layout measured: each button's frame in the dock's coordinates.
        // A row is the buttons whose middles lie within 8 pt of one another's.
        let rows = frames.buttons.values.map(\.midY).sorted()
            .reduce(into: [CGFloat]()) { rows, y in if rows.last.map({ y - $0 > 8 }) ?? true { rows.append(y) } }.count
        let where_ = Self.actions.compactMap { action in
            frames.buttons[action.title].map {
                "\(action.title) x \(Int($0.minX - dockFrame.minX))–\(Int($0.maxX - dockFrame.minX)), "
                    + "y \(Int($0.minY - dockFrame.minY))–\(Int($0.maxY - dockFrame.minY))"
            }
        }
        print("[#1468] dock \(Int(width)) × \(Int(dockFrame.height)), \(name.count)-character name: "
              + "\(rows) row(s): \(where_.joined(separator: "; "))")
        return (dockFrame, frames.buttons)
    }

    /// Every button that does not lie inside the dock's padding, with where it was.
    private func outside(_ hosted: (dock: CGRect, buttons: [String: CGRect])) -> [String] {
        let pad = ArchivalNetworkDock.padding
        let inner = CGRect(x: hosted.dock.minX + pad - 0.5, y: hosted.dock.minY + pad - 0.5,
                           width: hosted.dock.width - 2 * pad + 1, height: hosted.dock.height - 2 * pad + 1)
        return Self.actions.compactMap { action in
            guard let frame = hosted.buttons[action.title] else { return "\(action.title): not laid out" }
            return inner.contains(frame) ? nil : "\(action.title) at \(frame) outside \(inner)"
        }
    }

    /// The docks measured: an iPhone 17, an iPhone SE and an iPhone 17 Pro Max in portrait, and an
    /// iPhone SE turned sideways for the compact-height dock.
    nonisolated static let docks: [(CGFloat, Bool)] = [(402, false), (375, false), (440, false), (667, true)]

    @Test("Every action lies inside the dock under a 2,149-character name, at each width", arguments: docks)
    func theActionsStayInTheDock(width: CGFloat, isCompact: Bool) async throws {
        let hosted = try await hostedFrames(name: try Self.longName(), width: width, isCompact: isCompact)
        #expect(abs(hosted.dock.width - width) < 0.5, "the dock is \(hosted.dock.width) pt wide")
        #expect(abs(hosted.dock.height - ArchivalNetworkDock.height(isCompact: isCompact)) < 0.5,
                "the dock is \(hosted.dock.height) pt tall")
        let lost = outside(hosted)
        #expect(lost.isEmpty, "at \(width) pt: \(lost)")
    }

    @Test("A short name's actions lie inside the dock too, above its caption and detail")
    func aShortNamesActionsStayInTheDock() async throws {
        let lost = outside(try await hostedFrames(name: "Whitman File", width: 402, isCompact: false))
        #expect(lost.isEmpty, "\(lost)")
    }

    /// The height the card's lead takes in a dock `width` wide — at the dock's width less its
    /// padding — measured on its own.
    private func leadHeight(name: String, width: CGFloat, isCompact: Bool) -> CGFloat {
        let inner = width - 2 * ArchivalNetworkDock.padding
        let lead = ArchivalNetworkNodeCard(name: name, caption: "", detail: "", isCompact: isCompact) {
            ForEach(Self.actions, id: \.title) { action in
                Button {} label: { Label(action.title, systemImage: action.symbol) }
            }
        }.lead.frame(width: inner, alignment: .leading).environment(\.dynamicTypeSize, .large)
        return UIHostingController(rootView: lead)
            .sizeThatFits(in: CGSize(width: inner, height: .greatestFiniteMagnitude)).height
    }

    @Test("A long name keeps its heading's lines where the actions leave room, and never pushes the lead past the dock")
    func theHeadingYieldsToTheActions() throws {
        let long = try Self.longName()
        for (width, isCompact) in Self.docks {
            let height = leadHeight(name: long, width: width, isCompact: isCompact)
            print("[#1468] lead in a \(Int(width)) pt dock\(isCompact ? ", compact" : ""): \(height) pt")
            #expect(height <= ArchivalNetworkDock.leadHeight(isCompact: isCompact) + 0.5,
                    "at \(width) pt the lead takes \(height) of \(ArchivalNetworkDock.leadHeight(isCompact: isCompact)) pt")
        }
        // The control: in an iPhone 17 Pro Max's dock the actions take two rows, which leave the
        // heading room for two of its lines, so the long name takes a line more than a short one's
        // one — the heading yields only what the actions need.
        let short = leadHeight(name: "Whitman File", width: 440, isCompact: false)
        let long440 = leadHeight(name: long, width: 440, isCompact: false)
        print("[#1468] lead in a 440 pt dock: \(long440) pt under the long name, \(short) pt under a short one")
        #expect(long440 > short + 15, "\(long440) against \(short)")
    }

    @Test("The panel's sentences cut a long focus name and keep a short one whole")
    func sentencesCutALongName() throws {
        let longName = try Self.longName()
        #expect(ArchivalNetworkBuilder.sentenceName("Whitman File") == "Whitman File")
        let cut = ArchivalNetworkBuilder.sentenceName(longName)
        #expect(cut.count <= ArchivalNetworkBuilder.sentenceNameLimit)
        #expect(cut.hasSuffix("…"))
        let focus = AuthorityCollectionRecord(id: "f", name: longName, repository: nil,
                                              lotFileNorm: nil, volumeIds: ["v1", "v2"])
        let node = ArchivalNetworkNode(id: "n", label: "Partner", name: "Partner", kind: .collection,
                                       category: .lotFile, sharedVolumeCount: 2, sharedDocumentCount: 3,
                                       measureValue: 1, relativeStrength: 1)
        let g = ArchivalNetworkGraph(focus: focus, focusCategory: .otherInstitution, nodes: [node],
                                     nodesAboveThreshold: 1, partnersTotal: 1, strongestMeasureValue: 1,
                                     expandedUmbrella: nil)
        let detail = ArchivalNetworkBuilder.cardDetail(for: node, in: g, usage: nil)
        #expect(detail.contains(cut), "\(detail)")
        #expect(detail.count < 400, "\(detail.count) characters")
        // A saved table's line cuts it too, and its title gives it whole (row L176).
        let statement = ArchivalAnalyticsExport.network(g)
        #expect(statement.figureTitle.hasSuffix(longName) && statement.extraCaveats.last?.contains(cut) == true)
    }
}

/// Where a hosted dock and its card's buttons were laid out — a reference, so the views' geometry
/// callbacks can write to it (`ArchivalNetworkNodeCardTests`).
@MainActor
private final class FrameLog {
    /// The dock's frame in window coordinates.
    var dock: CGRect?
    /// Each button's frame in window coordinates, by its title.
    var buttons: [String: CGRect] = [:]
}
#endif
