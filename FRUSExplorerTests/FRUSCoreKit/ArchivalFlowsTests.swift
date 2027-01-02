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
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// MARK: - ArchivalFlowsDataTests

/// The Flows mode's derivation over the #764 aggregate (#765 stage 2).
///
/// Version history:
///   1.0 — Session 2026-08-09: #765 stage 2
@Suite("Archival analytics — flows derivation")
struct ArchivalFlowsDataTests {

    // MARK: - Fixtures

    private func index(collectionIds: [String], flows: [(Int, Int, Int)],
                       documentEdges: Int = 100, footnoteEdges: Int = 95, volumesBetweenUnits: Int? = nil) throws
        -> ProvenanceFlowIndex {
        // A file made before index version 81 has no such count, and its key isn't there.
        let volumesBetween: [String: Int] = volumesBetweenUnits.map { ["volumesBetweenUnits": $0] } ?? [:]
        let payload: [String: Any] = [
            "schemaVersion": 1, "generated": "2026-08-09",
            "collectionIds": collectionIds, "classKeys": [],
            "collectionFlows": flows.map { ["s": $0.0, "t": $0.1, "n": $0.2] },
            "classFlows": [],
            "coverage": [
                "volumesScanned": 552, "volumesWithEdges": 254,
                "referencesScanned": 2_713_592, "referencesInsideDocuments": 181_807,
                "documentEdges": documentEdges, "sameVolumeEdges": 60,
                "footnoteEdges": footnoteEdges,
                "collections": ["joinedReferences": 100, "sameUnitReferences": 20,
                                 "pairCount": flows.count, "unitCount": collectionIds.count]
                    .merging(volumesBetween) { _, new in new },
                "classes": ["joinedReferences": 0, "sameUnitReferences": 0,
                             "pairCount": 0, "unitCount": 0],
            ],
        ]
        return try JSONDecoder().decode(
            ProvenanceFlowIndex.self,
            from: try JSONSerialization.data(withJSONObject: payload))
    }

    private func authority(_ records: [(id: String, name: String, repository: String?)]) throws
        -> CollectionAuthorityIndex {
        let payload: [String: Any] = [
            "schemaVersion": 1, "generated": "2026-08-09",
            "collections": records.map { record -> [String: Any] in
                var row: [String: Any] = ["id": record.id, "name": record.name]
                if let repository = record.repository { row["repository"] = repository }
                return row
            },
        ]
        return try JSONDecoder().decode(
            CollectionAuthorityIndex.self,
            from: try JSONSerialization.data(withJSONObject: payload))
    }

    // MARK: - Focused flows

    @Test("A focused view fans out to every destination, heaviest first")
    func focusedFanOut() throws {
        let ids = ["a", "b", "c", "d"]
        let flows = try index(collectionIds: ids,
                              flows: [(0, 1, 40), (0, 2, 90), (0, 3, 10), (0, 0, 500)])
        let records = try authority(ids.map { (id: $0, name: $0.uppercased(), repository: nil) })
        let data = ArchivalFlowsData.focused(
            on: try #require(records.record(id: "a")), direction: .outgoing,
            index: flows, authority: records)

        #expect(data.endpoints.map(\.id) == ["c", "b", "d"], "heaviest first")
        #expect(data.totalReferences == 140)
        #expect(data.sameUnitReferences == 500, """
            Self-references came back as \(data.sameUnitReferences). They are excluded from the \
            diagram but must be *reported*, or the reader cannot tell that 500 of the 640 \
            references this collection carries were removed from the picture.
            """)
    }

    @Test("Direction is not symmetric, and the derivation preserves that")
    func directionIsPreserved() throws {
        let ids = ["a", "b"]
        let flows = try index(collectionIds: ids, flows: [(0, 1, 449), (1, 0, 317)])
        let records = try authority(ids.map { (id: $0, name: $0.uppercased(), repository: nil) })
        let focus = try #require(records.record(id: "a"))
        let outgoing = ArchivalFlowsData.focused(on: focus, direction: .outgoing,
                                                 index: flows, authority: records)
        let incoming = ArchivalFlowsData.focused(on: focus, direction: .incoming,
                                                 index: flows, authority: records)
        #expect(outgoing.endpoints.first?.count == 449)
        #expect(incoming.endpoints.first?.count == 317, """
            Incoming reported \(incoming.endpoints.first?.count ?? 0). The heaviest pair in the \
            shipped artifact runs 449 one way and 317 the other; a derivation that answered the \
            outgoing question twice would look right and be wrong.
            """)
    }

    // MARK: - No silent truncation

    @Test("Destinations past the block cap are folded into one block that counts itself")
    func remainderFoldsRatherThanTruncates() throws {
        let count = ArchivalFlowsData.endpointCap + 7
        let ids = ["focus"] + (0..<count).map { "d\($0)" }
        let flows = try index(collectionIds: ids,
                              flows: (0..<count).map { (0, $0 + 1, count - $0) })
        let records = try authority(ids.map { (id: $0, name: $0, repository: nil) })
        let data = ArchivalFlowsData.focused(
            on: try #require(records.record(id: "focus")), direction: .outgoing,
            index: flows, authority: records)

        #expect(data.endpoints.count == ArchivalFlowsData.endpointCap + 1,
                "the cap's worth of blocks plus one remainder")
        let remainder = try #require(data.endpoints.last)
        #expect(remainder.isRemainder)
        #expect(remainder.foldedCount == 7)
        #expect(data.allEndpoints.count == count, "the full list survives for the expansion")
        // The whole point: the reference total the diagram shows must equal the real total, or
        // folding would be truncation wearing a label.
        #expect(data.endpoints.reduce(0) { $0 + $1.count } == data.totalReferences, """
            The blocks sum to \(data.endpoints.reduce(0) { $0 + $1.count }) but the real total is \
            \(data.totalReferences). A remainder block that does not carry its own references is \
            silent truncation.
            """)
    }

    @Test("Exactly the cap's worth of destinations produces no remainder block")
    func noRemainderWhenNothingIsFolded() throws {
        let count = ArchivalFlowsData.endpointCap
        let ids = ["focus"] + (0..<count).map { "d\($0)" }
        let flows = try index(collectionIds: ids,
                              flows: (0..<count).map { (0, $0 + 1, count - $0) })
        let records = try authority(ids.map { (id: $0, name: $0, repository: nil) })
        let data = ArchivalFlowsData.focused(
            on: try #require(records.record(id: "focus")), direction: .outgoing,
            index: flows, authority: records)
        #expect(data.endpoints.count == count)
        #expect(!data.endpoints.contains { $0.isRemainder })
    }

    @Test("Two equal-weight destinations fold reproducibly")
    func foldIsDeterministic() throws {
        // Without an id tie-break, two destinations of equal weight could swap places between
        // launches and the remainder would hold a different collection each time.
        let ids = ["focus"] + (0..<(ArchivalFlowsData.endpointCap + 2)).map { "d\($0)" }
        let flows = try index(collectionIds: ids,
                              flows: (0..<(ArchivalFlowsData.endpointCap + 2)).map { (0, $0 + 1, 5) })
        let records = try authority(ids.map { (id: $0, name: $0, repository: nil) })
        let focus = try #require(records.record(id: "focus"))
        let first = ArchivalFlowsData.focused(on: focus, direction: .outgoing,
                                              index: flows, authority: records)
        let second = ArchivalFlowsData.focused(on: focus, direction: .outgoing,
                                               index: flows, authority: records)
        #expect(first.endpoints.map(\.id) == second.endpoints.map(\.id))
        #expect(first.allEndpoints.map(\.id) == first.allEndpoints.map(\.id).sorted())
    }

    // MARK: - Labels

    @Test("Two destinations sharing a name get distinct blocks")
    func blockLabelsAreDisambiguated() throws {
        let ids = ["focus", "ford", "carter"]
        let flows = try index(collectionIds: ids, flows: [(0, 1, 20), (0, 2, 10)])
        let records = try authority([
            (id: "focus", name: "Focus", repository: nil),
            (id: "ford", name: "White House Central Files", repository: "Ford Library"),
            (id: "carter", name: "White House Central Files", repository: "Carter Library"),
        ])
        let data = ArchivalFlowsData.focused(
            on: try #require(records.record(id: "focus")), direction: .outgoing,
            index: flows, authority: records)
        #expect(Set(data.endpoints.map(\.label)).count == 2, """
            Both blocks read \(data.endpoints.map(\.label)). Measured over the 1,111 collections \
            in the flow vocabulary, 16 names are carried by more than one record and \
            `White House Central Files` is six of them.
            """)
        // Unique is not enough: the id fallback would also produce two distinct labels, and a
        // reader cannot tell `txt:ford|whcf` from `txt:carter|whcf`. The repository is what makes
        // the distinction legible, so it is what the test pins.
        #expect(data.endpoints.contains { $0.label.contains("Ford Library") }, """
            Labels are \(data.endpoints.map(\.label)). The repository is the disambiguator a \
            reader can actually use.
            """)
        #expect(data.endpoints.contains { $0.label.contains("Carter Library") })
    }

    // MARK: - Disclosure

    @Test("The footnote share is read off the artifact, never written down")
    func footnoteShareComesFromCoverage() throws {
        let flows = try index(collectionIds: ["a", "b"], flows: [(0, 1, 5)],
                              documentEdges: 200, footnoteEdges: 50)
        let records = try authority([(id: "a", name: "A", repository: nil),
                                     (id: "b", name: "B", repository: nil)])
        let data = ArchivalFlowsData.corpusWide(index: flows, authority: records)
        #expect(abs(data.footnoteShare - 0.25) < 0.0001, """
            The share came back \(data.footnoteShare) for an artifact reporting 50 of 200. \
            Hard-coding 95.3% would survive a regeneration that changed it.
            """)
        #expect(data.volumesWithEdges == 254)
        #expect(data.volumesScanned == 552)
    }

    @Test("The volumes that lead from one collection to another are read off the artifact, and an older file states none")
    func volumesBetweenCollectionsComeFromCoverage() throws {
        let records = try authority([(id: "a", name: "A", repository: nil), (id: "b", name: "B", repository: nil)])
        let focus = try #require(records.record(id: "a"))
        for stated in [240, nil] {
            let flows = try index(collectionIds: ["a", "b"], flows: [(0, 1, 5)], volumesBetweenUnits: stated)
            #expect(ArchivalFlowsData.corpusWide(index: flows, authority: records).volumesBetweenCollections == stated)
            #expect(ArchivalFlowsData.focused(on: focus, direction: .outgoing, index: flows, authority: records)
                .volumesBetweenCollections == stated)
        }
    }

    @Test("An artifact reporting no edges yields a zero share rather than a division by zero")
    func zeroEdgesIsSafe() throws {
        let flows = try index(collectionIds: ["a", "b"], flows: [], documentEdges: 0,
                              footnoteEdges: 0)
        let records = try authority([(id: "a", name: "A", repository: nil),
                                     (id: "b", name: "B", repository: nil)])
        let data = ArchivalFlowsData.corpusWide(index: flows, authority: records)
        #expect(data.footnoteShare == 0)
        #expect(data.isEmpty)
    }

    @Test("Same-unit pairs never reach the diagram, in either view")
    func sameUnitPairsAreExcluded() throws {
        let flows = try index(collectionIds: ["a", "b"], flows: [(0, 0, 900), (0, 1, 3)])
        let records = try authority([(id: "a", name: "A", repository: nil),
                                     (id: "b", name: "B", repository: nil)])
        let corpus = ArchivalFlowsData.corpusWide(index: flows, authority: records)
        #expect(corpus.topPairs.count == 1)
        #expect(corpus.topPairs.first?.source.id == "a")
        #expect(corpus.topPairs.first?.target.id == "b")

        let focused = ArchivalFlowsData.focused(
            on: try #require(records.record(id: "a")), direction: .outgoing,
            index: flows, authority: records)
        #expect(!focused.endpoints.contains { $0.id == "a" })
        #expect(focused.sameUnitReferences == 900)
    }

    @Test("Focus candidates are only collections that appear in a between-unit flow")
    func focusCandidatesAreReachable() throws {
        let flows = try index(collectionIds: ["a", "b", "orphan"],
                              flows: [(0, 1, 30), (2, 2, 90)])
        let records = try authority([(id: "a", name: "A", repository: nil),
                                     (id: "b", name: "B", repository: nil),
                                     (id: "orphan", name: "Orphan", repository: nil)])
        let candidates = ArchivalFlowsData.focusCandidates(index: flows, authority: records)
        #expect(candidates.map(\.record.id) == ["a", "b"], """
            Offered \(candidates.map(\.record.id)). A collection whose only stored flow points \
            at itself has nothing to draw, and offering it leads straight to the empty state.
            """)
        #expect(candidates.allSatisfy { $0.references == 30 })
    }

    // MARK: - The shipped artifact

    @Test("The shipped flows resolve, rank, and reproduce the known heaviest hand-off")
    func shippedCorpusWide() throws {
        let flows = try #require(ProvenanceFlowIndexStore.shared)
        let records = try #require(CollectionAuthorityStore.shared)
        let data = ArchivalFlowsData.corpusWide(index: flows, authority: records)

        #expect(data.topPairs.count == ArchivalFlowsData.topPairCap)
        let heaviest = try #require(data.topPairs.first)
        // Nixon's NSC Files → Central Files 1970–73 led until index version 81, with 461 references. It has 402 now that a
        // document is filed by where its source note begins (row L171, the owner's answer 796): some of those documents
        // are the NSC Files' own, and a remark had put them in the Central Files. The Kennedy Library's file leads with 447.
        #expect(heaviest.source.label == "National Security Files")
        #expect(heaviest.target.label == "Central Files", """
            The heaviest hand-off in the series is \(heaviest.source.label) → \
            \(heaviest.target.label). It should be Kennedy's National Security Files → Central Files.
            """)
        #expect(data.footnoteShare > 0.9, """
            Footnotes are \(data.footnoteShare) of these references, not the >90% every \
            disclosure on this surface is written around.
            """)
        // Every drawn label must resolve; an unresolved endpoint would render as a blank block.
        for pair in data.topPairs {
            #expect(!pair.source.label.isEmpty)
            #expect(!pair.target.label.isEmpty)
        }
    }

    @Test("The busiest focus fans out past the cap, which is why the remainder block exists")
    func shippedFanOutIsReal() throws {
        let flows = try #require(ProvenanceFlowIndexStore.shared)
        let records = try #require(CollectionAuthorityStore.shared)
        let umbrella = try #require(
            records.record(id: ArchivalCollectionsData.umbrellaCollectionId))
        let data = ArchivalFlowsData.focused(on: umbrella, direction: .outgoing,
                                             index: flows, authority: records)
        #expect(data.allEndpoints.count > ArchivalFlowsData.endpointCap * 5, """
            The busiest collection has \(data.allEndpoints.count) destinations. The design's \
            "no cap while focused" promise is honoured by folding, not by drawing them all — if \
            this ever dropped to a drawable number, the remainder block could go.
            """)
        #expect(data.endpoints.last?.isRemainder == true)
        #expect(data.endpoints.reduce(0) { $0 + $1.count } == data.totalReferences)
    }

    /// The owner's answer 1071. A block's color still comes from the keyword the authority is built on.
    @Test("A block says who holds it in full, and so does the label of one whose name another has")
    func aBlockNamesItsRepositoryInFull() throws {
        let flows = try #require(ProvenanceFlowIndexStore.shared)
        let records = try #require(CollectionAuthorityStore.shared)
        let central = try #require(records.record(id: "txt:department of state|central files 1970-73"))
        let first = try #require(ArchivalFlowsData.focused(on: central, direction: .outgoing, index: flows, authority: records).endpoints.first)
        #expect(first.label == "NSC Files" && first.repository == "Nixon Library" && first.category == .presidentialLibrary)
        let labels = ArchivalFlowsData.focused(on: try #require(records.record(id: "txt:nixon|nsc file")), direction: .outgoing,
                                               index: flows, authority: records).allEndpoints.map(\.label)
        #expect(labels.contains("NSC Institutional Files · Nixon Library") && labels.contains("President’s Office Files · Nixon Library"))
        #expect(!labels.contains { $0.hasSuffix("· Nixon") }, "\(labels.filter { $0.contains(" · ") })")
    }

    @Test("Every shipped focus's blocks carry unique labels")
    func shippedLabelsAreUnique() throws {
        let flows = try #require(ProvenanceFlowIndexStore.shared)
        let records = try #require(CollectionAuthorityStore.shared)
        let candidates = ArchivalFlowsData.focusCandidates(index: flows, authority: records)
            .prefix(20)
        var checked = 0
        for candidate in candidates {
            for direction in ArchivalFlowDirection.allCases {
                let data = ArchivalFlowsData.focused(on: candidate.record, direction: direction,
                                                     index: flows, authority: records)
                #expect(Set(data.endpoints.map(\.label)).count == data.endpoints.count,
                        "\(candidate.record.name) / \(direction.title) has a repeated block label")
                checked += 1
            }
        }
        #expect(checked == 40, "swept \(checked) combinations, not 40")
    }
}

// MARK: - ArchivalFlowsUnprintedLayerTests

/// The Flows mode's second layer (#784): footnote citations of material FRUS did not print.
///
/// The tests that matter are the ones that keep the two layers apart. They are the same claim
/// shape over different evidence, and the failure mode is not a crash — it is a diagram that adds
/// them, or copy from one describing the other.
///
/// Version history:
///   1.0 — Session 2026-08-10: #784
///   1.1 — 2026-12-23 (row L176, the owner's answer 834): the volumes whose citations the layer can draw, and their years
@Suite("Archival analytics — the unprinted layer (#784)")
struct ArchivalFlowsUnprintedLayerTests {

    // MARK: - Fixtures

    private func externalIndex(targetIds: [String], sourceIds: [String],
                               pairs: [(Int, Int, Int)],
                               targets: [(key: Int, volumes: [Int], counts: [Int])],
                               volumes: [String] = ["frus1955-57v19", "frus1958-60v03"],
                               referencesFound: Int = 120, referencesJoined: Int = 100,
                               referencesInherited: Int = 12,
                               classTargetKeys: [String] = [],
                               classSourceKeys: [String] = [],
                               classTargets: [(key: Int, volumes: [Int], counts: [Int])] = [],
                               classPairs: [(Int, Int, Int)] = [],
                               decimalReferences: Int = 0,
                               decimalSameClassReferences: Int = 0) throws -> ExternalCitationIndex {
        // Schema 2 (#834). The class axis is present but EMPTY in most fixtures on purpose: these
        // suites test the collection axis, and a fixture carrying both would not distinguish a
        // collection-axis defect from a class-axis one. `classTargetKeys` etc. are non-optional in
        // the app struct, so omitting them throws `keyNotFound` and every consumer reads the nil
        // as "unavailable" — which is exactly how these five tests failed when the field was added.
        let payload: [String: Any] = [
            "schemaVersion": 2, "generated": "2026-08-20",
            "volumes": volumes, "targetIds": targetIds, "sourceIds": sourceIds,
            "targets": targets.map { ["k": $0.key, "v": $0.volumes, "n": $0.counts] },
            "pairs": pairs.map { ["f": $0.0, "t": $0.1, "n": $0.2] },
            "classTargetKeys": classTargetKeys,
            "classSourceKeys": classSourceKeys,
            "classTargets": classTargets.map { ["k": $0.key, "v": $0.volumes, "n": $0.counts] },
            "classPairs": classPairs.map { ["f": $0.0, "t": $0.1, "n": $0.2] },
            "coverage": [
                "volumesScanned": 552, "volumesWithReferences": volumes.count,
                "documentsScanned": 314_479, "footnotesScanned": 470_827,
                "footnotesExcluded": 299_643, "headNestedExcluded": 31_301,
                "headNestedExcludedWithAnchor": 533,
                "referencesFound": referencesFound, "referencesInherited": referencesInherited,
                "absenceClaimsRefused": 140, "lotReferences": 60, "libraryReferences": 60,
                "referencesJoined": referencesJoined, "referencesWithBothEnds": 90,
                "sameUnitReferences": 30, "authorityCollectionCount": 4423,
                "decimalReferences": decimalReferences,
                "decimalReferencesInherited": 0,
                "decimalReferencesWithBothEnds": decimalReferences,
                "decimalSameClassReferences": decimalSameClassReferences,
                "decimalSubjectNumericRefused": 0,
                "decimalNotComposingRefused": 0,
                "decimalNotInSharedVocabularyRefused": 0,
            ],
        ]
        return try JSONDecoder().decode(
            ExternalCitationIndex.self,
            from: try JSONSerialization.data(withJSONObject: payload))
    }

    private func authority(_ records: [(id: String, name: String, repository: String?)]) throws
        -> CollectionAuthorityIndex {
        let payload: [String: Any] = [
            "schemaVersion": 1, "generated": "2026-08-10",
            "collections": records.map { record -> [String: Any] in
                var row: [String: Any] = ["id": record.id, "name": record.name]
                if let repository = record.repository { row["repository"] = repository }
                return row
            },
        ]
        return try JSONDecoder().decode(
            CollectionAuthorityIndex.self,
            from: try JSONSerialization.data(withJSONObject: payload))
    }

    private func entries(_ spans: [(String, String, String)]) -> [String: VolumeManifestEntry] {
        Dictionary(uniqueKeysWithValues: spans.map { id, earliest, latest in
            (id, VolumeManifestEntry(
                volumeId: id, filename: "\(id).xml", subseries: "s", title: id,
                dateRange: DateRange(earliest: earliest, latest: latest),
                publicationDate: nil, status: .published, editors: [], generalEditor: nil,
                sizeBytes: 0, tags: []))
        })
    }

    // MARK: - The derivation

    @Test("A focused collection's outgoing citations become endpoint blocks")
    func buildsFocusedEndpoints() throws {
        let index = try externalIndex(
            targetIds: ["lot:63D351", "txt:johnson library|national security file"],
            sourceIds: ["lot:60D627"],
            pairs: [(0, 0, 40), (0, 1, 15)],
            targets: [(0, [0, 1], [30, 10]), (1, [0], [15])])
        let auth = try authority([
            ("lot:60D627", "Conference Files", "Department of State"),
            ("lot:63D351", "S/S–NSC Files", "Department of State"),
            ("txt:johnson library|national security file", "National Security File", "Johnson Library"),
        ])
        let focus = try #require(auth.record(id: "lot:60D627"))

        let data = ArchivalFlowsData.focusedExternal(
            on: focus, direction: .outgoing, index: index, authority: auth,
            entriesById: entries([("frus1955-57v19", "1955-01-01", "1957-12-31"),
                                  ("frus1958-60v03", "1958-01-01", "1960-12-31")]))
        #expect(data.layer == .toUnprinted)
        #expect(data.endpoints.map(\.label) == ["S/S–NSC Files", "National Security File"])
        #expect(data.totalReferences == 55)
    }

    @Test("The layer carries its own disclosures and none of the printed layer's")
    func carriesItsOwnDisclosures() throws {
        let index = try externalIndex(
            targetIds: ["lot:63D351"], sourceIds: ["lot:60D627"],
            pairs: [(0, 0, 40)], targets: [(0, [0], [40])],
            referencesFound: 19_800, referencesJoined: 19_011, referencesInherited: 1_780)
        let auth = try authority([
            ("lot:60D627", "Conference Files", "Department of State"),
            ("lot:63D351", "S/S–NSC Files", "Department of State"),
        ])
        let data = ArchivalFlowsData.corpusWideExternal(
            index: index, authority: auth,
            entriesById: entries([("frus1955-57v19", "1955-01-01", "1957-12-31"),
                                  ("frus1958-60v03", "1958-01-01", "1960-12-31")]))
        let facts = try #require(data.externalFacts)
        #expect(facts.referencesFound == 19_800)
        #expect(facts.referencesJoined == 19_011)
        #expect(abs(facts.inheritedShare - 1_780.0 / 19_800.0) < 0.0001)
        #expect(data.classBetweenReferences == 0, """
            The printed layer's class-exclusion caveat describes `provenance-flow-index.json`. \
            Carrying a non-zero here would put a sentence about central-file classes under a \
            table that has nothing to do with them.
            """)
        #expect(data.footnoteShare == 0, """
            Every citation on this layer is a footnote, so "95.3% are footnotes" is not the \
            disclosure it owes; the view branches on `layer`, not on this number.
            """)
    }

    @Test("The era span is read off the manifest, not predicted")
    func statesTheEraItActuallyCovers() throws {
        let index = try externalIndex(
            targetIds: ["lot:63D351"], sourceIds: ["lot:60D627"],
            pairs: [(0, 0, 40)], targets: [(0, [0, 1], [20, 20])])
        let auth = try authority([
            ("lot:60D627", "Conference Files", "Department of State"),
            ("lot:63D351", "S/S–NSC Files", "Department of State"),
        ])
        let data = ArchivalFlowsData.corpusWideExternal(
            index: index, authority: auth,
            entriesById: entries([("frus1955-57v19", "1955-01-01", "1957-12-31"),
                                  ("frus1958-60v03", "1958-01-01", "1960-12-31")]))
        #expect(data.externalFacts?.eraSpan == 1955...1960, """
            #784's case rests on this harvest reaching 1910–1945. At the scope the same issue \
            mandates it does not, so the surface states the span the data has. A hard-coded era \
            sentence is exactly what this replaces.
            """)
    }

    /// Row L176 (the owner's answer 834). The layer said that 438 volumes from 1900 on contributed to it, 151 of which cite
    /// only central-file numbers, which it never draws.
    @Test("The volumes the layer draws from are the ones that cite a collection, and their years are their titles'")
    func countsTheVolumesItCanDraw() throws {
        let index = try externalIndex(
            targetIds: ["lot:63D351"], sourceIds: ["lot:60D627"],
            pairs: [(0, 0, 40)], targets: [(0, [1, 2], [20, 20])],
            volumes: ["frus1900", "frus1952-54v05p1", "frus1958-60v03"],
            classTargetKeys: ["decimal|763.72"], classTargets: [(0, [0, 1], [12, 3])])
        #expect(index.volumesCitingCollections == ["frus1952-54v05p1", "frus1958-60v03"])
        let auth = try authority([
            ("lot:60D627", "Conference Files", "Department of State"),
            ("lot:63D351", "S/S–NSC Files", "Department of State"),
        ])
        let data = ArchivalFlowsData.corpusWideExternal(
            index: index, authority: auth,
            entriesById: entries([("frus1900", "1900-01-01", "1900-12-31"),
                                  // Its documents begin in 1950, and its title in 1952.
                                  ("frus1952-54v05p1", "1950-12-19", "1954-12-30"),
                                  ("frus1958-60v03", "1958-01-01", "1960-12-31")]))
        let facts = try #require(data.externalFacts)
        #expect(facts.volumesMatched == 2, "frus1900 cites only a central-file number, which Flows doesn't draw")
        #expect(facts.eraSpan == 1952...1960, "by the years in the titles, and never from 1900")
        #expect(data.volumesWithEdges == 3, "the file's own count, which takes in every kind of citation")
    }

    @Test("A self-referencing collection is counted and excluded, never silently dropped")
    func excludesSameUnitEdgesAndSaysSo() throws {
        let index = try externalIndex(
            targetIds: ["lot:60D627", "lot:63D351"], sourceIds: ["lot:60D627"],
            pairs: [(0, 0, 25), (0, 1, 40)],
            targets: [(0, [0], [25]), (1, [0], [40])])
        let auth = try authority([
            ("lot:60D627", "Conference Files", "Department of State"),
            ("lot:63D351", "S/S–NSC Files", "Department of State"),
        ])
        let focus = try #require(auth.record(id: "lot:60D627"))
        let data = ArchivalFlowsData.focusedExternal(
            on: focus, direction: .outgoing, index: index, authority: auth,
            entriesById: entries([("frus1955-57v19", "1955-01-01", "1957-12-31")]))
        #expect(data.endpoints.map(\.label) == ["S/S–NSC Files"])
        #expect(data.sameUnitReferences == 25,
                "the diagram excludes it; the caption states it")
    }

    @Test("The focus picker offers only collections this layer actually has")
    func focusCandidatesComeFromThisLayer() throws {
        // `lot:77D777` appears in exactly one pair, and it points at itself. The mutation sweep is
        // why the fixture carries it: without a self-only collection, dropping the self-edge guard
        // changes nothing and the filter is untested — which is what M10 showed.
        let index = try externalIndex(
            targetIds: ["lot:63D351", "lot:77D777"],
            sourceIds: ["lot:60D627", "lot:77D777"],
            pairs: [(0, 0, 40), (1, 1, 10)],
            targets: [(0, [0], [40]), (1, [0], [10])])
        let auth = try authority([
            ("lot:60D627", "Conference Files", "Department of State"),
            ("lot:63D351", "S/S–NSC Files", "Department of State"),
            ("lot:77D777", "A collection that only cites itself", "Department of State"),
            ("lot:99D999", "A collection no footnote cites", "Department of State"),
        ])
        let candidates = ArchivalFlowsData.externalFocusCandidates(index: index, authority: auth)
        #expect(candidates.map(\.record.id).sorted() == ["lot:60D627", "lot:63D351"], """
            Two ways to land a reader on an empty diagram with no explanation: a collection the \
            printed layer knows but no footnote cites, and one whose only citations point back \
            into itself — which the diagram excludes by design.
            """)
    }
}

// MARK: - ArchivalFlowsCopyTests

/// Flows' sentences that carry a count (`ArchivalFlowsCopy`), in the words the owner approved.
///
/// Version history:
///   1.0 — 2026-12-23 (row L176, the owner's answer 834)
@Suite("Archival analytics — Flows' sentences")
struct ArchivalFlowsCopyTests {

    /// The locale the counts are read in here.
    private static let english = Locale(identifier: "en_US")

    private static func caption(_ layer: ArchivalFlowLayer, _ direction: ArchivalFlowDirection, _ total: Int,
                                inside: Int) -> String {
        ArchivalFlowsCopy.caption(
            ArchivalFlowsData(focus: nil, focusCategory: nil, endpoints: [], allEndpoints: [], totalReferences: total,
                              sameUnitReferences: inside, topPairs: [], footnoteShare: 0.946, volumesWithEdges: 527,
                              volumesScanned: 553, classBetweenReferences: 28_092, classBetweenPairs: 15_085, layer: layer),
            direction: direction, locale: english)
    }

    private static func card(_ count: Int, of total: Int, _ layer: ArchivalFlowLayer,
                             _ direction: ArchivalFlowDirection) -> String {
        ArchivalFlowsCopy.card(count, of: total, layer: layer, direction: direction, locale: english)
    }

    /// One footnote can cite several things, so a caption that said "1,150 footnotes" counted the wrong thing.
    @Test("A caption counts citations of unprinted material, and references between printed documents")
    func captionsCountCitations() {
        #expect(Self.caption(.toUnprinted, .outgoing, 1_150, inside: 165) == """
            Footnotes on documents from this collection cite unprinted material in other collections 1,150 times. Another 165 \
            citations are to unprinted material in this collection itself, and these are left out because the diagram only \
            shows where FRUS editors sent you *away* to.
            """)
        #expect(Self.caption(.toUnprinted, .incoming, 286, inside: 165) == """
            Footnotes on documents from other collections cite unprinted material in this one 286 times. Another 165 citations \
            come from documents already in this collection, and are left out.
            """)
        #expect(Self.caption(.toUnprinted, .outgoing, 1, inside: 1) == """
            Footnotes on documents from this collection cite unprinted material in other collections once. Another citation is \
            to unprinted material in this collection itself, and it is left out because the diagram only shows where FRUS \
            editors sent you *away* to.
            """)
        #expect(Self.caption(.toUnprinted, .incoming, 1, inside: 1) == """
            Footnotes on documents from other collections cite unprinted material in this one once. Another citation comes from \
            a document already in this collection, and is left out.
            """)
        #expect(Self.caption(.betweenPrinted, .outgoing, 1_774, inside: 5_605) == """
            1,774 references run from this collection to others. A further 5,605 stay inside the collection itself and are excluded.
            """)
        #expect(Self.caption(.betweenPrinted, .incoming, 1, inside: 1) == """
            1 reference runs from other collections to this one. A further 1 stays inside the collection itself and is excluded.
            """)
    }

    @Test("A caption says nothing of what it left out where it left out nothing", arguments: ArchivalFlowLayer.allCases)
    func nothingLeftOutIsNotSaid(layer: ArchivalFlowLayer) {
        for direction in ArchivalFlowDirection.allCases {
            let text = Self.caption(layer, direction, 40, inside: 0)
            #expect(text.filter { $0 == "." }.count == 1, "one sentence, not \(text)")
            let withSomeInside = Self.caption(layer, direction, 40, inside: 7)
            // Between a collection and a file nothing is left out: the two are never the same.
            if layer == .betweenCollectionsAndFiles {
                #expect(withSomeInside == text)
            } else {
                #expect(withSomeInside.hasPrefix(text + " "), "and it is the first of two")
            }
        }
    }

    /// It cut the share short: 461 of 1,774 is 25.99%, and the card said 25%.
    @Test("A card rounds its share, and says what it is a share of")
    func cardsRound() {
        #expect(Self.card(461, of: 1_774, .betweenPrinted, .outgoing)
            == "461 references, 26% of the 1,774 that run from this collection to others.")
        #expect(Self.card(4, of: 426, .betweenPrinted, .outgoing)
            == "4 references, under 1% of the 426 that run from this collection to others.")
        #expect(Self.card(320, of: 1_983, .betweenPrinted, .incoming)
            == "320 references, 16% of the 1,983 that run from other collections to this one.")
        #expect(Self.card(542, of: 1_150, .toUnprinted, .outgoing)
            == "542 citations, 47% of the 1,150 that footnotes on this collection’s documents make to others.")
        #expect(Self.card(41, of: 286, .toUnprinted, .incoming)
            == "41 citations, 14% of the 286 that footnotes on other collections’ documents make to this one.")
        #expect(Self.card(1, of: 24, .betweenPrinted, .outgoing)
            == "1 reference, 4.2% of the 24 that run from this collection to others.")
        #expect(Self.card(1, of: 24, .toUnprinted, .outgoing)
            == "1 citation, 4.2% of the 24 that footnotes on this collection’s documents make to others.")
    }

    @Test("A card for the only reference there is states no share of one")
    func theOnlyReference() {
        #expect(Self.card(1, of: 1, .betweenPrinted, .outgoing)
            == "1 reference, the only one that runs from this collection to others.")
        #expect(Self.card(1, of: 1, .betweenPrinted, .incoming)
            == "1 reference, the only one that runs from other collections to this one.")
        #expect(Self.card(1, of: 1, .toUnprinted, .outgoing)
            == "1 citation, the only one that footnotes on this collection’s documents make to others.")
        #expect(Self.card(1, of: 1, .toUnprinted, .incoming)
            == "1 citation, the only one that footnotes on other collections’ documents make to this one.")
    }

    @Test("What the unprinted layer draws from: its citations, its volumes and their years")
    func theUnprintedLayersScope() {
        func scope(_ found: Int, _ matched: Int, _ volumes: Int, _ years: ClosedRange<Int>?) -> String {
            ArchivalFlowsCopy.unprintedScope(
                ArchivalFlowsData.ExternalFacts(referencesFound: found, referencesJoined: matched, volumesMatched: volumes,
                                                inheritedShare: 0.078, eraSpan: years),
                volumesScanned: 553, locale: Self.english)
        }
        let why = " The ⓘ says why there’s so little from before 1945."
        #expect(scope(19_612, 18_967, 287, 1939...1991) == """
            The app found 19,612 citations to lot files and to collections in the presidential libraries, and matched 18,967 of \
            them to a collection it knows. Of the series’ 553 volumes, 287 have a match, and they cover 1939 to 1991.\(why)
            """)
        #expect(scope(1, 1, 1, 1961...1963) == """
            The app found 1 citation to lot files and to collections in the presidential libraries, and matched it to a \
            collection it knows. Of the series’ 553 volumes, 1 has a match, and it covers 1961 to 1963.\(why)
            """)
        #expect(scope(1, 0, 0, nil) == """
            The app found 1 citation to lot files and to collections in the presidential libraries, and couldn’t match it to a \
            collection it knows. Of the series’ 553 volumes, 0 have a match.\(why)
            """)
    }
}

// MARK: - ArchivalFlowsCentralFilesTests

/// The Flows mode's layer between the State Department's central files (row L188, the owner's answer 947).
///
/// Most of these read the shipped files, because what matters is what a reader meets: which files are named and how, that
/// what is left out is counted, and that the search finds a file by what a reader would type.
///
/// Version history:
///   1.0 — 2026-12-29 (row L188): initial implementation
///   1.1 — 2026-12-31 (row L215, the owner's answer 1122): a number that is two files
@Suite("Archival analytics — flows between central files")
struct ArchivalFlowsCentralFilesTests {

    private static let english = Locale(identifier: "en_US")

    /// The shipped index, and the names from the shipped tables over the shipped volumes' years.
    private static func shipped() throws -> (index: ProvenanceFlowIndex, names: CentralFileNames) {
        // Each is asked for by itself: `#require` inside the call would take the optional the parameter takes, and let a
        // missing table through.
        let index = try #require(ProvenanceFlowIndexStore.shared), usage = try #require(CollectionUsageIndexStore.shared)
        let labels = try #require(DecimalClassLabelStore.shared), subjects = try #require(SubjectNumericLabelStore.shared)
        let coverage = ArchivalVolumeCoverage.map(from: try testManifestEntries())
        return (index, CentralFileNames(usage: usage, coverage: coverage, labels: labels, subjectNumericLabels: subjects))
    }

    // MARK: What the manuals agree on

    @Test("Where a number's years cross 1950 the table gives what its manuals agree on: the reading, or else the country")
    func theSchedulesAgree() throws {
        let table = try #require(DecimalClassLabelStore.shared)
        // China's political affairs until 1949, and an economic file of China's after. The subject changed.
        #expect(table.gloss(for: "893.00", coveringYears: 1910...1960) == "China")
        // National defense under the later ones, where the first has no such figures.
        #expect(table.gloss(for: "740.5", coveringYears: 1949...1963) == "Europe — National defense")
        #expect(table.gloss(for: "684A.86", coveringYears: 1951...1963) == table.gloss(for: "684A.86", coveringYears: 1951...1959))
        // Greece's until 1949 and Yugoslavia's after: nothing is true of both.
        #expect(table.gloss(for: "868.00", coveringYears: 1914...1960) == nil)
        // A conference's file is the same in all of the later ones.
        #expect(table.gloss(for: "396.1-GE", coveringYears: 1952...1963) == "International conferences at Geneva")
    }

    @Test("A country renamed between two manuals is one country, by its later name, where either lists the other's name for it")
    func aRenamedCountryIsOne() throws {
        func table(_ earlier: String, _ later: String) throws -> DecimalClassLabelTable {
            try JSONDecoder().decode(DecimalClassLabelTable.self, from: Data("""
            {"schemaVersion": 2, "generated": "2026-12-29", "provenance": "test", "schedules": [
              {"id": "1910-1949", "startYear": 1910, "endYear": 1949, "source": "test", "classes": {"8": "Internal Affairs"},
               "relationsClasses": ["7"], "countryArrangedClasses": ["8"], "countries": {"92": "Siam", "68": "Greece"},
               "countryAlternates": {"92": \(earlier)}, "subjects": {"8": {"00": "Political affairs"}}},
              {"id": "1950-1959", "startYear": 1950, "endYear": 1959, "source": "test", "classes": {"8": "Internal Economic Affairs"},
               "relationsClasses": ["6"], "countryArrangedClasses": ["8"], "countries": {"92": "Thailand", "68": "Yugoslavia"},
               "countryAlternates": {"92": \(later)}, "subjects": {"8": {"00": "Economic matters"}}}]}
            """.utf8))
        }
        let years = 1945...1955
        for named in [try table(#"["Thailand"]"#, #"["Siam"]"#), try table(#"["Thailand"]"#, "[]"), try table("[]", #"["Siam"]"#)] {
            #expect(named.gloss(for: "892.00", coveringYears: years) == "Thailand")
            #expect(named.alternates(for: "892.00", coveringYears: years) == ["Siam"], "so that a search for Siam finds it")
            #expect(named.gloss(for: "868.00", coveringYears: years) == nil, "68 went to another country")
        }
        // Neither manual says that the two are one.
        #expect(try table("[]", "[]").gloss(for: "892.00", coveringYears: years) == nil)
        #expect(try table("[]", "[]").alternates(for: "892.00", coveringYears: years).isEmpty)
    }

    @Test("It says what the one manual of a file's years does, and nothing before the first or past the last")
    func theYearsAManualCovers() throws {
        let table = try #require(DecimalClassLabelStore.shared)
        #expect(table.gloss(for: "893.00", coveringYears: 1912...1949) == "China — Political affairs")
        #expect(table.gloss(for: "740.5", coveringYears: 1949...1968) == nil, "the decimal file closed in 1963")
        #expect(table.gloss(for: "740.5", coveringYears: 1870...1900) == nil, "and began in 1910")
        #expect(table.alternates(for: "868.00", coveringYears: 1914...1960).isEmpty, "no name, so none beside it")
        #expect(table.alternates(for: "861.00", coveringYears: 1914...1950).contains("Russia"))
    }

    // MARK: Names

    @Test("A file is named with its country and its subject, in either filing system, and is left a number where nothing is sure")
    func filesAreNamed() throws {
        let names = try Self.shipped().names
        #expect(names.file("793.94").title == "793.94, China and Japan")
        #expect(names.file("893.51").name == "China — Financial conditions")
        // The largest number on both sides of 1950. It was "China" until row L215, and is two files (the owner's answer 1122).
        #expect(names.file("893.00|1910-1949").title == "893.00, China — Political affairs (1910–1949)")
        #expect(names.file("893.00|1950-1963").title == "893.00, China — Economic matters (1950–1963)")
        #expect(names.file("893.00|1910-1949").id == "893.00|1910-1949" && names.file("893.00|1910-1949").key == "893.00")
        #expect(names.file("893.00|1910-1949").numberInWords == "893.00 (1910–1949)" && names.file("793.94").numberInWords == "793.94")
        // Over a file made before that, its number is one, by most of its documents.
        #expect(names.file("893.00").name == "China — Political affairs")
        #expect(names.file("740.5").name == "Europe — National defense" && names.file("711.56396").name == "United States — Bases in the Philippines")
        // The country is part of the file in the Subject-Numeric File, and the ranking's group leaves it out.
        #expect(names.file("POL 27 VIET S").name == "Vietnam, South — MILITARY OPERATIONS")
        #expect(names.file("396.1-GE") == CentralFile(key: "396.1-GE", name: "International conferences at Geneva", otherNames: []))
        #expect(names.file("501.BB") == CentralFile(key: "501.BB", name: nil, otherNames: []))
        #expect(names.file("501.BB").title == "501.BB", "no comma after a number with no name")
        #expect(names.file("no such file").name == nil)
    }

    @Test("Without its tables a file is a number, and nothing else changes")
    func namesNeedTheirTables() throws {
        let index = try #require(ProvenanceFlowIndexStore.shared)
        let bare = CentralFileNames(usage: nil, coverage: [:], labels: nil, subjectNumericLabels: nil)
        let data = ArchivalFlowsData.focused(onFile: "793.94", direction: .outgoing, index: index, names: bare)
        #expect(data.focusTitle == "793.94")
        #expect(data.endpoints.allSatisfy { $0.file?.name == nil } && data.totalReferences == 317)
    }

    // MARK: The diagram

    @Test("One file's diagram draws both ways, folds the rest into a block that counts files, and counts what stays inside")
    func oneFile() throws {
        let (index, names) = try Self.shipped()
        let out = ArchivalFlowsData.focused(onFile: "793.94", direction: .outgoing, index: index, names: names)
        #expect(out.layer == .betweenCentralFiles && out.isFocused && out.focus == nil)
        #expect(out.allEndpoints.count == 100 && out.totalReferences == 317 && out.sameUnitReferences == 962)
        #expect(out.endpoints.count == ArchivalFlowsData.endpointCap + 1)
        #expect(out.endpoints.last?.label == "90 more files", "\(out.endpoints.last?.label ?? "")")
        #expect(out.endpoints.reduce(0) { $0 + $1.count } == out.totalReferences, "nothing is dropped without being counted")
        #expect(out.endpoints.first?.id == "711.00|1910-1949" && out.endpoints.first?.label == "711.00")
        #expect(out.endpoints.first?.spokenName == "711.00, United States and The World (1910–1949)")
        #expect(!out.allEndpoints.contains { $0.id == "793.94" }, "a file's references to itself are counted, not drawn")
        #expect(Set(out.allEndpoints.map(\.label)).count == 100)

        let into = ArchivalFlowsData.focused(onFile: "793.94", direction: .incoming, index: index, names: names)
        #expect(into.allEndpoints.count == 108 && into.totalReferences == 408)
        #expect(into != out)
    }

    @Test("The whole series lists the heaviest pairs, and the axis's own counts")
    func theWholeSeries() throws {
        let (index, names) = try Self.shipped()
        let data = ArchivalFlowsData.corpusWideFiles(index: index, names: names)
        #expect(!data.isFocused && data.focusTitle == nil && data.endpoints.isEmpty)
        #expect(data.topPairs.count == ArchivalFlowsData.topPairCap)
        let first = try #require(data.topPairs.first)
        #expect(first.source.label == "740.00119" && first.target.label == "740.00119-EW" && first.source.count == 117)
        #expect(data.topPairs.allSatisfy { $0.source.id != $0.target.id })
        #expect(data.volumesBetweenFiles == 370 && data.volumesBetweenCollections == nil)
        #expect(data.classBetweenReferences == 28_092 && data.classBetweenPairs == 15_085 && data.classSameUnitReferences == 39_832)
        // The other layers don't carry the files' own counts.
        let collections = ArchivalFlowsData.corpusWide(index: index, authority: try #require(CollectionAuthorityStore.shared))
        #expect(collections.volumesBetweenFiles == nil && collections.classSameUnitReferences == nil)
    }

    // MARK: Choosing a file

    @Test("Every file at an end of a reference to another can be chosen, and most of the largest have a name")
    func choices() throws {
        let (index, names) = try Self.shipped()
        let choices = ArchivalFlowsData.fileChoices(index: index, names: names)
        #expect(choices.count == 5_845)
        #expect(choices.first?.file?.key == "740.00119" && choices.first?.references == 1_677)
        #expect(zip(choices, choices.dropFirst()).allSatisfy { $0.references >= $1.references })
        let large = choices.filter { $0.references >= 20 }
        let named = large.count { $0.file?.name != nil }
        #expect(large.count == 523)
        // 317 by the ranking's rule alone, which leaves China's 893.00, Korea's 795.00 and Indochina's 751G.00 as numbers.
        #expect(named >= 420, "\(named) of \(large.count) files with twenty references or more have a name")
    }

    @Test("A search finds a file by its number first, then by its name, and by what else its country was called")
    func searchingTheChoices() throws {
        let (index, names) = try Self.shipped()
        let choices = ArchivalFlowsData.fileChoices(index: index, names: names)
        func found(_ query: String) -> [ArchivalFlowChoice] { ArchivalFlowChoice.matching(query, among: choices) }

        #expect(found("").count == choices.count && found("   ").count == choices.count)
        let number = found("793.94")
        #expect(number.first?.file?.key == "793.94")
        #expect(number.dropFirst().first?.file?.key.hasPrefix("793.94") == true, "then the numbers that begin with it")
        #expect(found("793.94/7465").first?.file?.key == "793.94", "a document's whole number finds its file")
        #expect(found("pol27viets").first?.file?.key == "POL 27 VIET S" || found("pol 27 viet s").first?.file?.key == "POL 27 VIET S")
        // By name, in the order of the list: the largest file of China's comes before the smaller.
        let china = found("china").filter { $0.foundBy == nil }
        #expect(china.first?.file?.key == "793.94" && china.contains { $0.file?.key == "893.00" })
        #expect(found("financial china").contains { $0.file?.key == "893.51" }, "words in any order")
        #expect(found("indochina").contains { $0.file?.key == "751G.00" }, "the manual prints Indo China")
        // By another name of the country, which the row then says.
        let russia = found("russia")
        #expect(russia.first?.file?.key == "861.00" && russia.first?.foundBy == "Russia",
                "the file with the most references that the manuals also list as Russia's: \(russia.prefix(3).map(\.file?.title))")
        #expect(russia.first?.listedName == "Union of Soviet Socialist Republics — Political affairs (1910–1949; also Russia)",
                "its years and that name share a bracket, as in a saved table")
        #expect(russia.first { $0.file?.key == "861.77" }?.listedName == "Union of Soviet Socialist Republics — Railway (also Russia)")
        #expect(number.first?.listedName != nil && number.first?.listedName == number.first?.file?.name, "found by its number, it has its name alone")
        // Sakhalin Island's is named "(Russian portion)", which holds the word and isn't it.
        let whole = russia.prefix { $0.foundBy == "Russia" }.count
        let part = try #require(russia.firstIndex { $0.file?.key == "861B.6363" }, "a part of a word is found too")
        #expect(part >= whole && russia.prefix(part).allSatisfy { $0.foundBy != nil })
        #expect(zip(russia.prefix(whole), russia.prefix(whole).dropFirst()).allSatisfy { $0.references >= $1.references },
                "inside a group the list keeps its order")
        #expect(found("russi").first?.file?.key == "861.00", "and halfway through the word, where every match is a part of one")
        #expect(found("zzzz").isEmpty)
    }

    /// `868.00` was Greece's political affairs until 1949, and is Yugoslavia's economic matters from 1950 (row L215, the owner's answer
    /// 1122). It was one file, whose diagram drew what both lead to.
    @Test("A number that the Department gave two meanings is two files: both are found, and each has a diagram of its own (L215)")
    func aNumberOfTwoFiles() throws {
        let (index, names) = try Self.shipped()
        let choices = ArchivalFlowsData.fileChoices(index: index, names: names)
        let found = ArchivalFlowChoice.matching("868.00", among: choices)
        #expect(found.prefix(2).map { $0.file?.title } == ["868.00, Greece — Political affairs (1910–1949)",
                                                           "868.00, Yugoslavia — Economic matters (1950–1963)"], "\(found.prefix(3).map(\.id))")
        #expect(found.prefix(2).map(\.id) == ["868.00|1910-1949", "868.00|1950-1963"] && found.prefix(2).map(\.references) == [196, 12])
        #expect(ArchivalFlowChoice.matching("greece political", among: choices).first?.id == "868.00|1910-1949")
        #expect(ArchivalFlowChoice.matching("868.00 1950", among: choices).map(\.id) == ["868.00|1950-1963"], "and a year finds the one of its years")
        #expect(Set(choices.map(\.id)).count == choices.count)

        let greece = ArchivalFlowsData.focused(onFile: "868.00|1910-1949", direction: .outgoing, index: index, names: names)
        let yugoslavia = ArchivalFlowsData.focused(onFile: "868.00|1950-1963", direction: .outgoing, index: index, names: names)
        #expect(greece.totalReferences == 91 && yugoslavia.totalReferences == 9)
        #expect(greece.focusTitle == "868.00, Greece — Political affairs (1910–1949)")
        // Both lead to one file besides. A memorandum of 1950 on Yugoslavia (`frus1950v04/d810`) cites Acheson's talk with Kardelj of
        // November 1949, which is in the Security Council's file, as what three documents on Greece cite is.
        let both = Set(greece.allEndpoints.map(\.id)).intersection(yugoslavia.allEndpoints.map(\.id))
        #expect(both == ["501.BC"] && greece.allEndpoints.count > 30 && yugoslavia.allEndpoints.count == 5, "what one leads to, the other doesn't: \(both)")

        // The list of such numbers, and the files of the index's own keys: each key with years is one of its number's.
        #expect(index.renumbered.count == 102 && index.renumbered["868.00"] == [1910...1949, 1950...1963])
        #expect(index.renumbered["310"] == [1950...1959, 1960...1963])
        let keys = index.classKeys + (index.crossing?.classKeys ?? [])
        for file in keys.map(CentralFileID.init) {
            #expect(file.years.map { index.renumbered[file.number]?.contains($0) == true } ?? (index.renumbered[file.number] == nil), "\(file.text)")
        }
        // No reference in the series runs from one file of a number to its other, so the split moved no total.
        for flow in index.classFlows where flow.source != flow.target {
            #expect(CentralFileID(index.classKeys[flow.source]).number != CentralFileID(index.classKeys[flow.target]).number)
        }
    }

    /// The index's list and the table of names are made by two generators. A name that changed for one meaning of a number could end it.
    @Test("Every number the index has as two files has two names by the manuals of those years, and the years are the manuals' (L215)")
    func theListFollowsTheManuals() throws {
        let index = try #require(ProvenanceFlowIndexStore.shared), labels = try #require(DecimalClassLabelStore.shared)
        for (number, years) in index.renumbered {
            let once = Dictionary(uniqueKeysWithValues: years.map { ($0.lowerBound...$0.lowerBound, 1) })
            #expect(labels.periods(of: number, citedIn: once)?.all == years,
                    "\(number): make provenance-flow-index.json again after decimal-class-labels.json")
            let names = years.map { labels.file(number, in: $0).name }
            #expect(!names.contains(nil) && Set(names).count == years.count, "\(number): \(names)")
        }
    }

    // MARK: Words

    @Test("The caption, the card and what is measured speak of files")
    func theSentences() throws {
        let (index, names) = try Self.shipped()
        let data = ArchivalFlowsData.focused(onFile: "793.94", direction: .outgoing, index: index, names: names)
        #expect(ArchivalFlowsCopy.caption(data, direction: .outgoing, locale: Self.english)
                == "This file has 317 references to others. A further 962 stay inside the file itself and are excluded.")
        let into = ArchivalFlowsData.focused(onFile: "793.94", direction: .incoming, index: index, names: names)
        #expect(ArchivalFlowsCopy.caption(into, direction: .incoming, locale: Self.english)
                == "Other files have 408 references to this one. A further 962 stay inside the file itself and are excluded.")
        #expect(ArchivalFlowsCopy.card(9, of: 317, layer: .betweenCentralFiles, direction: .outgoing, locale: Self.english)
                == "9 references, 2.8% of the 317 that run from this file to others.")
        #expect(ArchivalFlowsCopy.card(1, of: 1, layer: .betweenCentralFiles, direction: .incoming, locale: Self.english)
                == "1 reference, the only one that runs from other files to this one.")
        #expect(ArchivalFlowsCopy.filesMeasured(data, locale: Self.english)
                == "Of the series’ 553 volumes, 370 have a reference from one central file to another. "
                + "There are 28,092 of those references, over 15,085 pairs of files. "
                + "Another 39,832 stay inside one file, and the diagrams leave them out.")
    }

    @Test("A saved table between files says what it holds and leaves out, and a table of collections no longer leaves files out")
    func theExports() throws {
        let (index, names) = try Self.shipped()
        func caveats(_ data: ArchivalFlowsData) -> [String] {
            ArchivalAnalyticsExport.flows(title: "T", axisLabel: "A", data: data, locale: Self.english).extraCaveats
        }
        let one = caveats(ArchivalFlowsData.focused(onFile: "793.94", direction: .outgoing, index: index, names: names))
        #expect(one.count == 4)
        #expect(one[0].hasPrefix("Read this first: of all the references between printed documents, 94.6% are footnotes."))
        #expect(one[1].hasPrefix("Coverage: of the 553 volumes counted, 370 have a reference from one of the State Department’s central files to another."))
        #expect(one[2] == "Excluded: 962 references from one document in this file to another. This table counts only references between files.")
        #expect(one[3].hasPrefix("Names: FRUS Explorer reads what a file’s number means from the State Department’s filing manuals"))
        let series = caveats(ArchivalFlowsData.corpusWideFiles(index: index, names: names))
        #expect(series[2] == "Excluded: 39,832 references from one document to another in the same file. This table counts only references between files.")
        let statement = ArchivalAnalyticsExport.flows(
            title: "T", axisLabel: "A",
            data: ArchivalFlowsData.focused(onFile: "893.00|1910-1949", direction: .incoming, index: index, names: names))
        #expect(statement.scopeLabel == "893.00, China — Political affairs (1910–1949)")

        let authority = try #require(CollectionAuthorityStore.shared)
        let collections = caveats(ArchivalFlowsData.corpusWide(index: index, authority: authority))
        #expect(collections.count == 2 && !collections.contains { $0.contains("central-file") }, "\(collections)")
    }
}

// MARK: - FlowHolderTests

/// Who holds a collection, under its block's label (row L209, from L208's second find).
///
/// Version history:
///   1.0 — 2026-12-31 (row L209): initial implementation
@Suite("Archival analytics — a flow's block says who holds it once (L209)")
struct FlowHolderTests {

    @Test("A label that has its holder, since another collection has its name, isn't followed by the holder again")
    func theHolderIsSaidOnce() {
        func block(_ id: String, _ name: String, _ holder: String?) -> ArchivalFlowEndpoint {
            ArchivalFlowEndpoint(id: id, label: name, repository: holder, category: .otherInstitution, count: 1, foldedCount: 0)
        }
        let blocks = ArchivalFlowsData.disambiguate([
            block("a", "NSC Institutional Files", "Nixon Library"), block("b", "NSC Institutional Files", "National Archives"),
            block("c", "Whitman File", "Eisenhower Library"), block("d", "White House Tapes", nil),
        ])
        #expect(blocks.map(\.label) == ["NSC Institutional Files · Nixon Library", "NSC Institutional Files · National Archives",
                                        "Whitman File", "White House Tapes"])
        #expect(blocks.map(\.holderUnderLabel) == [nil, nil, "Eisenhower Library", nil])
        #expect(blocks.map(\.repository) == ["Nixon Library", "National Archives", "Eisenhower Library", nil], "the saved table still has each")
        // VoiceOver read the name alone, over a block that shows the holder under it (row L214).
        #expect(blocks.map(\.spokenName) == ["NSC Institutional Files · Nixon Library", "NSC Institutional Files · National Archives",
                                             "Whitman File, Eisenhower Library", "White House Tapes"])
    }

    @Test("In the series' diagrams between collections, a block's label and its line never say the holder twice")
    func inTheSeriesDiagrams() throws {
        let index = try #require(ProvenanceFlowIndexStore.shared), authority = try #require(CollectionAuthorityStore.shared)
        var saidInLabel = 0, blocks = 0
        for candidate in ArchivalFlowsData.focusCandidates(index: index, authority: authority).prefix(200) {
            let data = ArchivalFlowsData.focused(on: candidate.record, direction: .outgoing, index: index, authority: authority)
            for block in data.endpoints {
                blocks += 1
                guard let holder = block.repository else { continue }
                #expect(!(block.label.hasSuffix(holder) && block.holderUnderLabel != nil), "\(block.label)")
                saidInLabel += block.holderUnderLabel == nil ? 1 : 0
            }
        }
        #expect(blocks > 1_000 && saidInLabel > 0, "\(saidInLabel) of \(blocks) blocks have the holder in their label")
    }
}

// MARK: - ArchivalFlowsCrossingTests

/// The Flows mode's layer between collections and the State Department's central files (row L208, the owner's answers 969,
/// 1003 and 1011 to 1013), over the shipped files.
///
/// Version history:
///   1.0 — 2026-12-30 (row L208): initial implementation
@Suite("Archival analytics — flows between collections and central files")
struct ArchivalFlowsCrossingTests {

    private static let english = Locale(identifier: "en_US")
    /// The Johnson Library's, whose documents point to the most central files of the war in Vietnam.
    private static let johnson = "txt:johnson library|national security file"

    private struct Shipped {
        let index: ProvenanceFlowIndex, authority: CollectionAuthorityIndex, names: CentralFileNames
        func record(_ id: String) throws -> AuthorityCollectionRecord { try #require(authority.record(id: id), "no \(id)") }
        func collection(_ id: String, _ direction: ArchivalFlowDirection) throws -> ArchivalFlowsData {
            ArchivalFlowsData.focusedCrossing(on: try record(id), direction: direction, index: index, names: names)
        }
        func file(_ key: String, _ direction: ArchivalFlowDirection) -> ArchivalFlowsData {
            ArchivalFlowsData.focusedCrossing(onFile: key, direction: direction, index: index, authority: authority, names: names)
        }
    }

    private static func shipped() throws -> Shipped {
        // Each by itself, or `#require` takes the optional a parameter takes and lets a missing table through.
        let index = try #require(ProvenanceFlowIndexStore.shared), usage = try #require(CollectionUsageIndexStore.shared)
        let labels = try #require(DecimalClassLabelStore.shared), subjects = try #require(SubjectNumericLabelStore.shared)
        let authority = try #require(CollectionAuthorityStore.shared)
        return Shipped(index: index, authority: authority,
                       names: CentralFileNames(usage: usage, coverage: ArchivalVolumeCoverage.map(from: try testManifestEntries()),
                                               labels: labels, subjectNumericLabels: subjects))
    }

    // MARK: What is counted

    @Test("The shipped file has 16,307 references between the two, and says which are between collections too")
    func whatTheFileHolds() throws {
        let index = try Self.shipped().index
        let crossing = try #require(index.crossing, "the shipped file has no crossing list")
        #expect(crossing.references == 16_307 && crossing.pairCount == 6_715 && crossing.volumes == 322)
        #expect(crossing.toFiles.reduce(0) { $0 + $1.count } == 8_540 && crossing.fromFiles.reduce(0) { $0 + $1.count } == 7_767)
        #expect(crossing.collectionIds.count == 723 && crossing.classKeys.count == 2_121)
        #expect(crossing.alsoBetweenCollections == 7_558)
        #expect(crossing.collectionIds == crossing.collectionIds.sorted() && crossing.classKeys == crossing.classKeys.sorted())
        // Its vocabularies are its own: 61 collections and 415 files are at no end of a reference on their own axis.
        #expect(Set(crossing.collectionIds).subtracting(index.collectionIds).count == 61)
        #expect(Set(crossing.classKeys).subtracting(index.classKeys).count == 415)
    }

    @Test("A file made before the list has none, and the layer is then empty")
    func anOlderFile() throws {
        let json = """
        {"schemaVersion": 1, "generated": "2026-12-22", "collectionIds": ["a"], "classKeys": ["793.94"], "collectionFlows": [],
         "classFlows": [], "coverage": {"volumesScanned": 553, "volumesWithEdges": 527, "referencesScanned": 1,
         "referencesInsideDocuments": 1, "documentEdges": 1, "sameVolumeEdges": 1, "footnoteEdges": 1,
         "collections": {"joinedReferences": 0, "sameUnitReferences": 0, "pairCount": 0, "unitCount": 0},
         "classes": {"joinedReferences": 0, "sameUnitReferences": 0, "pairCount": 0, "unitCount": 0}}}
        """
        let index = try JSONDecoder().decode(ProvenanceFlowIndex.self, from: Data(json.utf8))
        let shipped = try Self.shipped()
        #expect(index.crossing == nil)
        let series = ArchivalFlowsData.corpusWideCrossing(index: index, authority: shipped.authority, names: shipped.names)
        #expect(series.isEmpty && series.crossingFacts == nil && series.layer == .betweenCollectionsAndFiles)
        #expect(ArchivalFlowsData.crossingChoices(index: index, authority: shipped.authority, names: shipped.names).isEmpty)
    }

    // MARK: The views

    @Test("The whole series lists the heaviest pairs, one of each kind to a pair, and what the layer counts")
    func theWholeSeries() throws {
        let shipped = try Self.shipped()
        let data = ArchivalFlowsData.corpusWideCrossing(index: shipped.index, authority: shipped.authority, names: shipped.names)
        #expect(data.layer == .betweenCollectionsAndFiles && !data.isFocused && data.endpoints.isEmpty)
        #expect(data.topPairs.count == ArchivalFlowsData.topPairCap)
        #expect(data.topPairs.prefix(5).map { "\($0.source.label) → \($0.target.label): \($0.source.count)" } == [
            "740.00119 → Truman Papers: 418", "740.00119 → CFM Files, Lot M–88: 411", "Truman Papers → 740.00119: 365",
            "CFM Files, Lot M–88 → 740.00119: 197", "National Security File → POL 27 VIET S: 107",
        ])
        #expect(data.topPairs.allSatisfy { ($0.source.file == nil) != ($0.target.file == nil) }, "a collection and a file, always")
        #expect(zip(data.topPairs, data.topPairs.dropFirst()).allSatisfy { $0.source.count >= $1.source.count })
        #expect(data.crossingFacts == ArchivalFlowsData.CrossingFacts(references: 16_307, pairs: 6_715, volumes: 322,
                                                                      alsoBetweenCollections: 7_558))
        #expect(data.volumesBetweenCollections == nil && data.volumesBetweenFiles == nil && data.classSameUnitReferences == nil)
        // The other layers don't carry this one's counts.
        #expect(ArchivalFlowsData.corpusWide(index: shipped.index, authority: shipped.authority).crossingFacts == nil)
    }

    @Test("A collection leads to files, and the block that folds the rest counts files")
    func aCollection() throws {
        let shipped = try Self.shipped()
        let out = try shipped.collection(Self.johnson, .outgoing)
        #expect(out.focusTitle == "National Security File" && out.focusFile == nil && out.focusCategory == .presidentialLibrary)
        #expect(out.totalReferences == 585 && out.allEndpoints.count == 204 && out.sameUnitReferences == 0)
        #expect(out.leadsToFiles && out.allEndpoints.allSatisfy { $0.file != nil && $0.category == .stateDepartment })
        #expect(out.endpoints.first?.label == "POL 27 VIET S" && out.endpoints.first?.count == 107)
        #expect(out.endpoints.first?.file?.name == "Vietnam, South — MILITARY OPERATIONS")
        #expect(out.endpoints.count == ArchivalFlowsData.endpointCap + 1 && out.endpoints.last?.label == "194 more files")
        #expect(out.endpoints.reduce(0) { $0 + $1.count } == out.totalReferences, "nothing is dropped without being counted")
        let into = try shipped.collection(Self.johnson, .incoming)
        #expect(into.totalReferences == 461 && into != out)
    }

    @Test("A file leads to collections, which are told apart where two have one name, and the rest are counted as collections")
    func aFile() throws {
        let shipped = try Self.shipped()
        let into = shipped.file("751J.00", .incoming), out = shipped.file("751J.00", .outgoing)
        #expect(into.focusTitle == "751J.00, Laos — Political affairs" && into.focus == nil && into.focusCategory == .stateDepartment)
        #expect(into.totalReferences == 94 && into.allEndpoints.count == 18 && out.totalReferences == 53)
        #expect(!into.leadsToFiles && into.allEndpoints.allSatisfy { $0.file == nil })
        #expect(into.endpoints.first?.label == "National Security Files" && into.endpoints.first?.repository == "Kennedy Library")
        #expect(into.endpoints.first?.count == 49 && into.endpoints.last?.label == "8 more collections")
        // In every file's diagram, both ways, no two blocks read alike.
        var alike: [String] = []
        for key in try #require(shipped.index.crossing).classKeys {
            for direction in ArchivalFlowDirection.allCases {
                let labels = shipped.file(key, direction).allEndpoints.map(\.label)
                if Set(labels).count != labels.count { alike.append("\(key) \(direction)") }
            }
        }
        #expect(alike.isEmpty, "\(alike.prefix(5))")
    }

    @Test("A focus with nothing to draw one way still says which kind it leads to, so that its saved table has that kind's columns")
    func nothingOneWay() throws {
        let shipped = try Self.shipped()
        // Two of the four on the owner's page: no reference runs from 860H.01 to a collection, nor from S/S–NSC Files to a file.
        let file = shipped.file("860H.01", .outgoing), intoFile = shipped.file("860H.01", .incoming)
        let collection = try shipped.collection("lot:66D148", .outgoing), intoCollection = try shipped.collection("lot:66D148", .incoming)
        #expect(file.isEmpty && !intoFile.isEmpty)
        #expect(collection.isEmpty && !intoCollection.isEmpty)
        #expect(!file.leadsToFiles && collection.leadsToFiles)
        let between = ArchivalFlowsData.focused(onFile: "no such file", direction: .outgoing, index: shipped.index, names: shipped.names)
        #expect(between.isEmpty && between.leadsToFiles)
    }

    @Test("Each reference is in one collection's diagram and in one file's, whichever of the two the reader chooses")
    func theTwoSidesAgree() throws {
        let shipped = try Self.shipped()
        let crossing = try #require(shipped.index.crossing)
        for direction in ArchivalFlowDirection.allCases {
            let byCollection = crossing.collectionIds.reduce(0) { sum, id in
                sum + crossing.files(ofCollection: id, direction).reduce(0) { $0 + $1.count }
            }
            // What runs out of a collection runs into a file.
            let other: ArchivalFlowDirection = direction == .outgoing ? .incoming : .outgoing
            let byFile = crossing.classKeys.reduce(0) { sum, key in
                sum + crossing.collections(ofFile: key, other).reduce(0) { $0 + $1.count }
            }
            #expect(byCollection == byFile && byCollection == (direction == .outgoing ? 8_540 : 7_767))
        }
        #expect(crossing.files(ofCollection: "no such collection", .outgoing).isEmpty)
        #expect(crossing.collections(ofFile: "no such file", .outgoing).isEmpty)
    }

    // MARK: Choosing a focus

    @Test("One list has both kinds, those with the most references first")
    func theList() throws {
        let shipped = try Self.shipped()
        let choices = ArchivalFlowsData.crossingChoices(index: shipped.index, authority: shipped.authority, names: shipped.names)
        #expect(choices.count == 723 + 2_121, "\(choices.count)")
        #expect(choices.prefix(3).map(\.id) == ["740.00119", "txt:|truman paper", "lot:M88"], "\(choices.prefix(3).map(\.id))")
        #expect(choices.first?.references == 1_842)
        #expect(zip(choices, choices.dropFirst()).allSatisfy { $0.references >= $1.references })
        #expect(choices.allSatisfy { ($0.file == nil) != ($0.collection == nil) })
        #expect(choices.prefix(200).count { $0.collection != nil } == 88)
        // Each line opens a diagram with something in it, one way or the other.
        let none = choices.filter { choice in
            ArchivalFlowDirection.allCases.allSatisfy { direction in
                choice.file.map { shipped.file($0.id, direction).isEmpty }
                    ?? (try? shipped.collection(choice.id, direction).isEmpty) ?? true
            }
        }
        #expect(none.isEmpty, "\(none.prefix(3).map(\.id))")
    }

    @Test("One search finds a file by its number or its name, and a collection by its name, its holder or its lot's number")
    func searchingTheList() throws {
        let shipped = try Self.shipped()
        let choices = ArchivalFlowsData.crossingChoices(index: shipped.index, authority: shipped.authority, names: shipped.names)
        func found(_ query: String) -> [ArchivalFlowChoice] { ArchivalFlowChoice.matching(query, among: choices) }

        let vietnam = found("vietnam")
        #expect(vietnam.first?.file?.key == "POL 27 VIET S")
        #expect(vietnam.contains { $0.collection?.name == "Vietnam Working Group Files: Lot 66 D 193" })
        #expect(vietnam.contains { $0.file != nil } && vietnam.count < 100, "\(vietnam.count)")
        #expect(found("751J.00").first?.file?.key == "751J.00")
        #expect(found("751J.00/11–261").first?.file?.key == "751J.00", "a document's whole number finds its file")
        // By who holds it, and by a word of its name with one of its holder's.
        #expect(found("eisenhower library").first?.collection?.name == "Whitman File")
        #expect(found("johnson national security").contains { $0.id == Self.johnson })
        // FRUS prints this lot's number with a dash and no space, and a reader types it any way.
        for typed in ["54D270", "54 D 270", "Lot 54–D270", "lot 54 d 270", "54-D270"] {
            #expect(found(typed).first?.id == "lot:54D270", "\(typed) found \(found(typed).first?.id ?? "nothing") first")
        }
        #expect(found("60 D 627/CF 5").first?.id == "lot:60D627", "what follows a slash is the document's folder")
        // An office's symbol has a slash of its own. Its letters are words of "President’s Secretary’s File" too, which isn't meant.
        let secretariat = found("S/S")
        #expect(!secretariat.isEmpty && secretariat.allSatisfy { $0.collection?.name.contains("S/S") == true },
                "\(secretariat.filter { $0.collection?.name.contains("S/S") != true }.prefix(3).map(\.id))")
        #expect(found("zzzz").isEmpty && found(" ").count == choices.count)
    }

    /// The owner's answer 1071. The authority is built on keywords, and two of them aren't names: "Nixon" and "Naval Historical".
    @Test("A block has its repository's full name, and the list finds a collection by that name or by its keyword")
    func aRepositorysFullName() throws {
        let shipped = try Self.shipped()
        let berlin = try #require(shipped.file("POL 28 GER B", .incoming).endpoints.first)
        #expect(berlin.label == "NSC Files" && berlin.repository == "Nixon Library" && berlin.category == .presidentialLibrary)
        let burke = try #require(shipped.file("511.00", .incoming).endpoints.first { $0.label == "Burke Papers" })
        #expect(burke.repository == "Naval Historical Center" && burke.category == .otherInstitution)

        let choices = ArchivalFlowsData.crossingChoices(index: shipped.index, authority: shipped.authority, names: shipped.names)
        // A file is found by a word of its name too: *Visits of Vice President Nixon* has one since row L215.
        for (name, keyword, count, files) in [("Nixon Library", "nixon", 9, ["033.1100-NI"]), ("Naval Historical Center", "Naval Historical", 1, [])] {
            let held = choices.filter { $0.collection?.repositoryName == name }.map(\.id)
            #expect(held.count == count, "\(held)")
            #expect(ArchivalFlowChoice.matching(name, among: choices).map(\.id) == held, "by its name")
            let found = ArchivalFlowChoice.matching(keyword, among: choices)
            #expect(found.filter { $0.collection != nil }.map(\.id) == held, "by its keyword")
            #expect(found.filter { $0.collection == nil }.map(\.id) == files, "and no other file: \(found.map(\.id))")
        }
        #expect(ArchivalFlowChoice.matching("nixon library nsc files", among: choices).first?.id == "txt:nixon|nsc file")
    }

    // MARK: Words

    @Test("The caption, the card and what is measured say which of the two the focus is")
    func theSentences() throws {
        let shipped = try Self.shipped()
        let johnson = try shipped.collection(Self.johnson, .outgoing), into = try shipped.collection(Self.johnson, .incoming)
        let laos = shipped.file("751J.00", .outgoing), intoLaos = shipped.file("751J.00", .incoming)
        func caption(_ data: ArchivalFlowsData, _ direction: ArchivalFlowDirection) -> String {
            ArchivalFlowsCopy.caption(data, direction: direction, locale: Self.english)
        }
        #expect(caption(johnson, .outgoing) == "This collection has 585 references to central files.")
        #expect(caption(into, .incoming) == "Central files have 461 references to this collection.")
        #expect(caption(laos, .outgoing) == "This file has 53 references to collections.")
        #expect(caption(intoLaos, .incoming) == "Collections have 94 references to this file.")
        func card(_ count: Int, of total: Int, onFile: Bool, _ direction: ArchivalFlowDirection) -> String {
            ArchivalFlowsCopy.card(count, of: total, layer: .betweenCollectionsAndFiles, onFile: onFile, direction: direction,
                                   locale: Self.english)
        }
        #expect(card(107, of: 585, onFile: false, .outgoing) == "107 references, 18% of the 585 that run from this collection to central files.")
        #expect(card(69, of: 461, onFile: false, .incoming) == "69 references, 15% of the 461 that run from central files to this collection.")
        #expect(card(21, of: 53, onFile: true, .outgoing) == "21 references, 40% of the 53 that run from this file to collections.")
        #expect(card(49, of: 94, onFile: true, .incoming) == "49 references, 52% of the 94 that run from collections to this file.")
        #expect(card(1, of: 1, onFile: false, .outgoing) == "1 reference, the only one that runs from this collection to a central file.")
        #expect(card(1, of: 1, onFile: false, .incoming) == "1 reference, the only one that runs from a central file to this collection.")
        #expect(card(1, of: 1, onFile: true, .outgoing) == "1 reference, the only one that runs from this file to a collection.")
        #expect(card(1, of: 1, onFile: true, .incoming) == "1 reference, the only one that runs from a collection to this file.")
        #expect(ArchivalFlowsCopy.crossingMeasured(try #require(johnson.crossingFacts), volumesScanned: johnson.volumesScanned,
                                                   locale: Self.english)
                == "Of the series’ 553 volumes, 322 have a reference between a collection and a central file. "
                + "There are 16,307 of those references, over 6,715 pairs. "
                + "Of them, 7,558 also count in **Between collections**, but under the State Department’s Central Files and not "
                + "under each file.")
    }

    @Test("Each sentence with a count has a form for one")
    func theSentencesAtOne() throws {
        let shipped = try Self.shipped()
        // A collection and a file with one reference, each way, found in the shipped file so that the sentence is a real one.
        let crossing = try #require(shipped.index.crossing)
        func one(_ direction: ArchivalFlowDirection) throws -> (collection: ArchivalFlowsData, file: ArchivalFlowsData) {
            let id = try #require(crossing.collectionIds.first { crossing.files(ofCollection: $0, direction).reduce(0) { $0 + $1.count } == 1 })
            let key = try #require(crossing.classKeys.first { crossing.collections(ofFile: $0, direction).reduce(0) { $0 + $1.count } == 1 })
            return (try shipped.collection(id, direction), shipped.file(key, direction))
        }
        let out = try one(.outgoing), into = try one(.incoming)
        #expect(ArchivalFlowsCopy.caption(out.collection, direction: .outgoing) == "This collection has 1 reference to a central file.")
        #expect(ArchivalFlowsCopy.caption(into.collection, direction: .incoming) == "A central file has 1 reference to this collection.")
        #expect(ArchivalFlowsCopy.caption(out.file, direction: .outgoing) == "This file has 1 reference to a collection.")
        #expect(ArchivalFlowsCopy.caption(into.file, direction: .incoming) == "A collection has 1 reference to this file.")
        let single = ArchivalFlowsData.CrossingFacts(references: 1, pairs: 1, volumes: 1, alsoBetweenCollections: 1)
        #expect(ArchivalFlowsCopy.crossingMeasured(single, volumesScanned: 553, locale: Self.english)
                == "Of the series’ 553 volumes, 1 has a reference between a collection and a central file. "
                + "There is 1 of those references, over 1 pair. Of them, 1 also counts in **Between collections**, but under the "
                + "State Department’s Central Files and not under its file.")
        let apart = ArchivalFlowsData.CrossingFacts(references: 2, pairs: 2, volumes: 1, alsoBetweenCollections: 0)
        #expect(!ArchivalFlowsCopy.crossingMeasured(apart, volumesScanned: 553).contains("also"))
    }

    @Test("A saved table says what a row is, what it covers, and which end a document counts under")
    func theExports() throws {
        let shipped = try Self.shipped()
        let johnson = try shipped.collection(Self.johnson, .outgoing)
        let statement = ArchivalAnalyticsExport.flows(title: "T", axisLabel: ArchivalAnalyticsExport.centralFileAxis, data: johnson,
                                                      locale: Self.english)
        #expect(statement.scopeLabel == "National Security File")
        let caveats = statement.extraCaveats
        try #require(caveats.count == 4, "\(caveats)")
        #expect(caveats[0] == "Read this first: of all the references between printed documents, 94.6% are footnotes. A row describes how "
            + "the editors annotated. While annotating a document from a collection, they pointed the reader to a document from a "
            + "central file, or the other way around. It is not a relationship between the records themselves.")
        #expect(caveats[1].hasPrefix("Coverage: of the 553 volumes counted, 322 have a reference between a collection and one of the State "
            + "Department’s central files. A file is a number of the decimal file, such as 793.94,"))
        #expect(caveats[1].hasSuffix("The figures carry no document dates: the stored data is a collection, a file, and a count. You cannot "
            + "narrow this view to a period."))
        #expect(caveats[2] == "Counted: a document counts under a central file where its source note gives the file’s number, and under "
            + "its collection where the note gives no number. Many notes name the State Department’s Central Files and give a number "
            + "too. The table of references between collections counts those documents under the Central Files.")
        #expect(caveats[3].hasPrefix("Names: FRUS Explorer reads what a file’s number means from the State Department’s filing manuals"))
        // The whole series' has the same four, and its rows are pairs.
        let series = ArchivalAnalyticsExport.flows(
            title: "T", axisLabel: ArchivalAnalyticsExport.collectionAndFilePairAxis,
            data: ArchivalFlowsData.corpusWideCrossing(index: shipped.index, authority: shipped.authority, names: shipped.names),
            locale: Self.english)
        #expect(series.extraCaveats == caveats && series.scopeLabel == nil)
        #expect(series.axisLabel == "Pair of a collection and a central file")
    }
}

// MARK: - ArchivalFlowGeometryTests

/// How the diagram divides its width and where its ribbons run (row L208, the owner's answer 1004).
///
/// Version history:
///   1.0 — 2026-12-30 (row L208): initial implementation
@Suite("Archival analytics — the diagram's proportions")
struct ArchivalFlowGeometryTests {

    /// From an iPhone SE's page, and a narrower one, to a wide Mac window's.
    private static let widths: [Double] = [240, 288, 343, 370, 408, 668, 1_000, 1_068, 1_600]

    @Test("The two sides never meet, and the ribbons have a fifth of the page at the least", arguments: ArchivalFlowGeometryTests.widths)
    func theSidesLeaveRoom(width: Double) {
        for words in [20.0, 90, 160, 900] {
            let focus = ArchivalFlowGeometry.focusWidth(forWords: words, in: width)
            let blocks = ArchivalFlowGeometry.destinationWidth(in: width)
            #expect(width - focus - blocks >= width / 5, "\(focus) and \(blocks) of \(width)")
            #expect(focus <= width / 3 && focus >= min(words, width / 3), "the block is no narrower than its words, and a third at most")
        }
    }

    @Test("In a wide window the block is as wide as its words, and no wider")
    func theBlockIsItsWords() {
        #expect(ArchivalFlowGeometry.focusWidth(forWords: 92, in: 1_068) == 92, "it took 659 points before")
        #expect(ArchivalFlowGeometry.focusWidth(forWords: 12, in: 1_068) == 60)
        #expect(ArchivalFlowGeometry.focusWidth(forWords: 146, in: 370) == 370.0 / 3)
        #expect(ArchivalFlowGeometry.destinationWidth(in: 1_068) == 1_068 * 0.34 && ArchivalFlowGeometry.destinationWidth(in: 668) == 260)
        #expect(ArchivalFlowGeometry.destinationWidth(in: 370) == 370 * 0.46)
    }

    @Test("Ribbons leave the block one under another, in their blocks' order, centered on it", arguments: [
        [107, 31, 22, 12, 11, 10, 9, 9, 8, 8, 358], [49, 8, 8, 5, 4, 3, 3, 2, 2, 2, 8], [418], [1, 1], [1_842, 1],
    ])
    func ribbonsDoNotCoverEachOther(counts: [Int]) throws {
        let ribbons = ArchivalFlowGeometry.ribbons(for: counts, middle: 240)
        #expect(ribbons.count == counts.count)
        for (above, below) in zip(ribbons, ribbons.dropFirst()) {
            #expect(abs((below.y - below.thickness / 2) - (above.y + above.thickness / 2) - 1.5) < 0.000_001, "they all left from one point")
        }
        let top = try #require(ribbons.first), bottom = try #require(ribbons.last)
        #expect(abs((top.y - top.thickness / 2) + (bottom.y + bottom.thickness / 2) - 480) < 0.000_001, "centered on the block")
        #expect(ribbons.map(\.thickness).max() == 22 && ribbons.allSatisfy { $0.thickness >= 2 })
        // Together they fit beside the blocks they lead to, which are 36 points tall at the least, 8 apart.
        #expect((bottom.y + bottom.thickness / 2) - (top.y - top.thickness / 2) <= Double(counts.count) * 44 - 8)
    }

    @Test("With nothing to draw there is no ribbon")
    func noRibbons() {
        #expect(ArchivalFlowGeometry.ribbons(for: [], middle: 100).isEmpty)
        #expect(ArchivalFlowGeometry.ribbons(for: [0], middle: 100) == [.init(y: 100, thickness: 2)])
    }
}
