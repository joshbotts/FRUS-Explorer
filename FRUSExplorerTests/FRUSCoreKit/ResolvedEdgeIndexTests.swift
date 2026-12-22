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

// MARK: - ResolvedEdgeIndexTests

/// The shipped `resolved-edge-index.json` (#262) and its reader.
///
/// Version history:
///   1.0 — Session 2026-08-09: #262
///   1.1 — Regenerated after OH's 2026-09-11/14 corrections to frus1981-88v16 (84 in-document refs
///         where there were none): document edges 77,792 → 77,850, same-volume 69,164 → 69,213
///   1.2 — Regenerated at corpus `99d851c79` (2026-10-10), where `frus1952-54v09p1` has its
///         Documents 900–946 again: their 16 references are all to their own volume, so document
///         edges 77,850 → 77,866, same-volume 69,213 → 69,229, and no stored edge moved
///   1.3 — #1693, regenerated at corpus `6170e4b32` (volumes unchanged since `99d851c79`): a
///         reference to a note under the app's widened pattern is a document edge, 77,866 →
///         77,898 and 69,229 → 69,261, all 32 in their own volume; and a section's own text cites,
///         63 references from five sections, so 8,637 → 8,700 stored and 5,747 → 5,803 documents
///         cited. `sectionsCite` pins one
///   1.4 — index version 70 (A18), regenerated at the same corpus through the kit's v70 parse: a
///         heading's footnote and the promoted prose kinds are rows, so references in sections
///         5,537 → 11,381, section edges 799 → 1,459 (736 → 887 in their own volume), 572 across
///         volumes; 8,700 → 9,209 stored, 5,803 → 5,818 documents cited, 185 → 186 citing volumes
///   1.5 — index version 71 (A18b, plan of record decision 80), regenerated at the same corpus:
///         a reference to a page of another volume cites the document on it under rule C, through
///         the bundled page map the same run writes — 29,391 of 48,604 such references, so
///         9,209 → 38,600 stored, 5,818 → 20,273 documents cited (33 of them sections printed on
///         a cited page), 186 → 513 citing volumes, 295,999 → 1,112,590 bytes; `pagesCite` pins
///         the Atlantic Charter
///   1.6 — index version 80 (row L159), regenerated at corpus `e971439bc`: a reference whose
///         target is a chapter's or an appendix's own row in another volume is cited, counted
///         apart in `sectionTargetEdges` (A18b's six), so 38,600 → 38,606 stored, 20,273 → 20,276
///         targets (36 of them sections), 35,901 → 35,907 citing pairs, 1,112,590 → 1,112,785
///         bytes; `coverageIsConsistent` pins the six
@Suite("Resolved edge index — artifact")
struct ResolvedEdgeIndexTests {

    private func index() throws -> ResolvedEdgeIndex {
        try #require(ResolvedEdgeIndexStore.shared, """
            resolved-edge-index.json must decode from the app bundle (the repository's copy in the \
            package). If it was just regenerated \
            it needs `xcodegen generate` to be enrolled — followed by \
            `git checkout -- FRUSExplorer.xcodeproj/xcshareddata/xcschemes/`.
            """)
    }

    @Test("The artifact decodes and every endpoint points inside its vocabulary")
    func shape() throws {
        let edges = try index()
        #expect(edges.schemaVersion == 1)
        #expect(edges.volumes == edges.volumes.sorted())
        #expect(edges.documents.count == edges.volumes.count)
        for row in edges.documents { #expect(row == row.sorted()) }

        var checked = 0
        for target in edges.targets {
            #expect(edges.volumes.indices.contains(target.volume))
            #expect(edges.documents[target.volume].indices.contains(target.document))
            #expect(target.sources.count.isMultiple(of: 2), "a ragged source row")
            for offset in stride(from: 0, to: target.sources.count, by: 2) {
                let volume = target.sources[offset]
                #expect(edges.volumes.indices.contains(volume))
                #expect(edges.documents[volume].indices.contains(target.sources[offset + 1]))
                checked += 1
            }
            #expect(target.footnoteSources <= target.sources.count / 2)
        }
        #expect(checked > 5_000, "guard is vacuous — only \(checked) edges checked")
    }

    @Test("Nothing in the index is a same-volume citation")
    func noSameVolumeEdges() throws {
        // The whole size argument rests on this: 69,261 of the corpus's 77,898 document-to-document
        // citations are same-volume, and every one of them is already in the reader's local table
        // whenever they can see the document at all. One leaking through would be dead weight and,
        // worse, would be merged as a duplicate of an edge the graph already has.
        let edges = try index()
        for target in edges.targets {
            for offset in stride(from: 0, to: target.sources.count, by: 2) {
                #expect(target.sources[offset] != target.volume, """
                    \(edges.volumes[target.volume]) cites itself in the index. Same-volume edges \
                    belong to cross_references, not here.
                    """)
            }
        }
    }

    @Test("The funnel is internally consistent and matches the cross-reference harvest")
    func coverageIsConsistent() throws {
        let coverage = try index().coverage
        #expect(coverage.referencesInsideDocuments <= coverage.referencesScanned)
        #expect(coverage.documentEdges <= coverage.referencesInsideDocuments)
        #expect(coverage.sameVolumeEdges < coverage.documentEdges)
        #expect(coverage.sectionEdges <= coverage.referencesInSections)
        #expect(coverage.sameVolumeSectionEdges <= coverage.sectionEdges)
        #expect(coverage.pageEdges <= coverage.crossVolumePageReferences)
        #expect(coverage.storedEdges == coverage.documentEdges - coverage.sameVolumeEdges
                + coverage.sectionEdges - coverage.sameVolumeSectionEdges + coverage.pageEdges
                + (coverage.sectionTargetEdges ?? 0))
        // A18b (index version 71): the references to a page of another volume in the rows the
        // index holds, and the ones rule C resolves through the bundled page map — the figures a
        // full index at version 71 stores (29,391 of 48,604), since the two come from one map
        // through one function.
        #expect(coverage.crossVolumePageReferences == 48_604)
        #expect(coverage.pageEdges == 29_391)
        // The same harvest #764 reports, so the two artifacts cannot disagree about the corpus. The flow index counts a
        // reference by page as well since index version 81, and says how many of its references are.
        #expect(coverage.documentEdges == 77_898, """
            \(coverage.documentEdges) document edges, not the 77,898 that the provenance flow index \
            has by number from the same harvester. Two artifacts disagreeing about the corpus means one \
            of them is reading it differently.
            """)
        #expect(coverage.sameVolumeEdges == 69_261)
        // #1693: five sections cite another volume, 63 references. Index version 70 (A18) gives a
        // row to a section whose only text of its own is a footnote on its heading and to the
        // prose kinds the index had left out, and their references make it 572.
        #expect(coverage.sectionEdges - coverage.sameVolumeSectionEdges == 572)
        // Index version 80 (A18b, row L159): a reference whose target is a chapter's or an
        // appendix's own row in another volume is cited too, and counted apart. Six, four of them
        // from 1949 vol. III to the first chapter of 1948 vol. II.
        #expect(coverage.sectionTargetEdges == 6)
    }

    @Test("A section's own text is among a document's citers, under the id the index stores")
    func sectionsCite() throws {
        // 1945 Berlin vol. II's introduction cites Document 140 of vol. I, in its text and in a
        // note. A full index stores the two references under the section's id, `introduction`
        // (index version 68), so a reader with vol. II downloaded sees the introduction cite
        // Document 140; one without it must see the same (#1693). Before the regeneration the
        // index kept only references inside a document div, and this list was empty.
        let edges = try index()
        let sources = edges.inboundSources(volumeId: "frus1945Berlinv01", documentId: "d140")
        #expect(sources.contains { $0.volumeId == "frus1945Berlinv02"
                                   && $0.documentId == "introduction" }, """
            frus1945Berlinv01/d140's citers are \(sources). The introduction of vol. II cites it \
            in a full index, so the bundled list a reader without vol. II sees must too.
            """)
        #expect(edges.footnoteSourceCount(volumeId: "frus1945Berlinv01", documentId: "d140") >= 1)

        // And the merge takes the bundled section and the local table's as one citer.
        let local = [CrossReferenceEdge(sourceDocumentId: "introduction",
                                        sourceVolumeId: "frus1945Berlinv02",
                                        targetDocumentId: "d140", targetVolumeId: "frus1945Berlinv01",
                                        context: "See vol. i, document No. 140.",
                                        referenceType: .footnote)]
        let merged = CrossReferenceStore.completingInboundEdges(
            local: local, documentId: "d140", volumeId: "frus1945Berlinv01", index: edges)
        #expect(merged.count { $0.sourceVolumeId == "frus1945Berlinv02"
                               && $0.sourceDocumentId == "introduction" } == 1)
        let bundledOnly = CrossReferenceStore.completingInboundEdges(
            local: [], documentId: "d140", volumeId: "frus1945Berlinv01", index: edges)
        #expect(bundledOnly.count { $0.sourceDocumentId == "introduction" } == 1)
    }

    @Test("A page of another volume cites the document on it: the Atlantic Charter's citers (A18b)")
    func pagesCite() throws {
        // The Roosevelt–Churchill joint statement of 14 August 1941 (`frus1941v01` d372) is
        // printed on p. 367, and the volumes of the 1940s cite it by that page — "Foreign
        // Relations, 1941, vol. I, p. 367" — never by its id, so until index version 71 no
        // document in another volume cited it here. Under rule C every single-page reference to
        // p. 367 is a citation of d372: 156 citing documents and sections across the series,
        // where the bundled file before A18b held none and a full v70 index's Analytics counted 6.
        let edges = try index()
        let sources = edges.inboundSources(volumeId: "frus1941v01", documentId: "d372")
        #expect(sources.count == 156, "\(sources.count) citers")
        #expect(sources.allSatisfy { $0.volumeId != "frus1941v01" })
        // Two of them, each a single page in a footnote of its own volume.
        for citer in [("frus1941v02", "d366"), ("frus1941-43", "d13")] {
            #expect(sources.contains { $0.volumeId == citer.0 && $0.documentId == citer.1 },
                    "\(citer.0)/\(citer.1) cites p. 367 of 1941 vol. I and is not among its citers")
        }
        #expect(edges.footnoteSourceCount(volumeId: "frus1941v01", documentId: "d372") >= 100)
        // The Potsdam communiqué (`frus1945Berlinv02` d1384) likewise: from 29 citers by id at
        // version 70 — the most cited document from another volume then — to 122.
        #expect(edges.inboundSources(volumeId: "frus1945Berlinv02", documentId: "d1384").count == 122)
    }

    @Test("Most citations are same-volume, which is why this artifact is small")
    func theSizeArgumentHolds() throws {
        let coverage = try index().coverage
        let share = Double(coverage.sameVolumeEdges) / Double(coverage.documentEdges)
        #expect(share > 0.8, """
            Same-volume citations are \(Int(share * 100))% of the corpus. #262 estimated this \
            artifact from 2.70M resolved references; it was 282 KB, and is 1.1 MB with the page \
            citations A18b adds, because two filters — \
            document-to-document only, then cross-volume only — remove three orders of magnitude. \
            If that share collapsed, the size design would need revisiting rather than inheriting.
            """)
        #expect(coverage.storedEdges > 5_000)
        #expect(coverage.targetCount > 1_000)
    }

    // MARK: - The reader

    @Test("A cited document resolves to its citing documents, none of them local")
    func readerResolves() throws {
        let edges = try index()
        // Pick the most-cited document from the artifact, so the test cannot pass by naming an id
        // that has drifted.
        let busiest = try #require(edges.targets.max { $0.sources.count < $1.sources.count })
        let volumeId = edges.volumes[busiest.volume]
        let documentId = edges.documents[busiest.volume][busiest.document]

        let sources = edges.inboundSources(volumeId: volumeId, documentId: documentId)
        #expect(sources.count == busiest.sources.count / 2)
        #expect(!sources.isEmpty)
        for source in sources {
            #expect(source.volumeId != volumeId, "a same-volume source reached the reader")
            #expect(edges.volumes.contains(source.volumeId))
        }
        #expect(edges.footnoteSourceCount(volumeId: volumeId, documentId: documentId)
                <= sources.count)
    }

    @Test("An unknown document reads as empty rather than resolving to something")
    func unknownDocumentIsEmpty() throws {
        let edges = try index()
        #expect(edges.inboundSources(volumeId: "frusNotAVolume", documentId: "d1").isEmpty)
        #expect(edges.footnoteSourceCount(volumeId: "frusNotAVolume", documentId: "d1") == 0)
    }
}

// MARK: - InboundCompletionTests

/// The merge that closes #262 in the graph itself.
///
/// Version history:
///   1.0 — Session 2026-08-09: #262
@Suite("Resolved edge index — inbound completion")
struct InboundCompletionTests {

    private func fixture(volumes: [String], documents: [[String]],
                         targets: [(volume: Int, document: Int, sources: [Int], footnotes: Int)])
        throws -> ResolvedEdgeIndex {
        let payload: [String: Any] = [
            "schemaVersion": 1, "generated": "2026-08-09",
            "volumes": volumes, "documents": documents,
            "targets": targets.map {
                ["v": $0.volume, "d": $0.document, "s": $0.sources, "f": $0.footnotes]
            },
            "coverage": ["volumesScanned": 2, "referencesScanned": 10,
                          "referencesInsideDocuments": 5, "documentEdges": 3,
                          "sameVolumeEdges": 1, "referencesInSections": 0, "sectionEdges": 0,
                          "sameVolumeSectionEdges": 0, "crossVolumePageReferences": 0,
                          "pageEdges": 0, "targetCount": targets.count,
                          "citingVolumeCount": 1],
        ]
        return try JSONDecoder().decode(
            ResolvedEdgeIndex.self,
            from: try JSONSerialization.data(withJSONObject: payload))
    }

    private func edge(from source: (String, String), to target: (String, String))
        -> CrossReferenceEdge {
        CrossReferenceEdge(sourceDocumentId: source.1, sourceVolumeId: source.0,
                           targetDocumentId: target.1, targetVolumeId: target.0,
                           context: "local context", referenceType: .footnote)
    }

    @Test("A corpus citation the local table lacks is added")
    func completionAddsMissingEdges() throws {
        let index = try fixture(volumes: ["volA", "volB"], documents: [["d1"], ["d9"]],
                                targets: [(volume: 1, document: 0, sources: [0, 0], footnotes: 1)])
        let merged = CrossReferenceStore.completingInboundEdges(
            local: [], documentId: "d9", volumeId: "volB", index: index)
        #expect(merged.count == 1)
        #expect(merged.first?.sourceVolumeId == "volA")
        #expect(merged.first?.sourceDocumentId == "d1")
        #expect(merged.first?.targetVolumeId == "volB")
    }

    @Test("A local edge always wins, because it carries context the index does not store")
    func localEdgesAreNotDuplicated() throws {
        let index = try fixture(volumes: ["volA", "volB"], documents: [["d1"], ["d9"]],
                                targets: [(volume: 1, document: 0, sources: [0, 0], footnotes: 1)])
        let local = [edge(from: ("volA", "d1"), to: ("volB", "d9"))]
        let merged = CrossReferenceStore.completingInboundEdges(
            local: local, documentId: "d9", volumeId: "volB", index: index)
        #expect(merged.count == 1, """
            The merge produced \(merged.count) edges for one citation. A duplicated edge would \
            draw two arrows between the same pair of documents and double every inbound count.
            """)
        #expect(merged.first?.context == "local context",
                "the local edge, with its context text, is the one that survives")
    }

    @Test("A missing index leaves the local answer exactly as it was")
    func missingIndexIsANoOp() {
        let local = [edge(from: ("volA", "d1"), to: ("volB", "d9"))]
        let merged = CrossReferenceStore.completingInboundEdges(
            local: local, documentId: "d9", volumeId: "volB", index: nil)
        #expect(merged.count == 1)
        #expect(merged.first?.sourceVolumeId == "volA")
    }

    @Test("Completion is scoped to the document asked about")
    func completionDoesNotLeakAcrossDocuments() throws {
        let index = try fixture(volumes: ["volA", "volB"], documents: [["d1"], ["d8", "d9"]],
                                targets: [(volume: 1, document: 1, sources: [0, 0], footnotes: 1)])
        let merged = CrossReferenceStore.completingInboundEdges(
            local: [], documentId: "d8", volumeId: "volB", index: index)
        #expect(merged.isEmpty, """
            Asking about d8 returned \(merged.count) edges, but only d9 is cited. A lookup that \
            ignored the document id would attribute every citation in a volume to every document \
            in it.
            """)
    }
}
