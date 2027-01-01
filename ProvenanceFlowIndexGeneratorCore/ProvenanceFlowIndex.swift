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
/// aggregated to the archival unit each document was drawn from (#764).
///
/// ## What this measures, exactly
/// **Editorial cross-referencing, not archival relationship.** Measured on the corpus at index version 81:
/// **94.6% of document-to-document references are footnotes** — the editor's annotation on
/// document A pointing at document B — and only 8,758 of 161,107 sit in document body text. So a
/// cell does not say "these two archives reference each other"; it says *the editors, annotating
/// material from this collection, sent the reader to material from that one*. That is a real and
/// previously unmapped thing, and it is not the thing the phrase "reference flow" suggests. Every
/// surface rendering this owes that sentence.
///
/// ## The two axes, each with its own coverage block
/// - **Collections**: 38.1% of edges have an authority id at both ends, and 24,970 references survive the same-unit
///   exclusion. The top flows are legible (the Kennedy Library's National Security Files → Central Files, 447 references).
/// - **Classes**: 42.2% of edges have a class key at both ends, and **58.6% of those are within one class**, which leaves
///   28,092, with a largest single cell of 117.
///
/// ## A number that had two meanings is two classes
/// `868.00|1910-1949` is Greece's political affairs, and `868.00|1950-1963` Yugoslavia's economic matters (row L215, the owner's answer
/// 1122). Each document counts under the one it was filed in (`DocumentFilings`). ``renumbered`` lists the numbers, 102 at index version
/// 81, and has them all, whether or not a reference leads to one. No reference runs from one file of a number to its other, so the split
/// moved no total but the pairs' and the classes'.
///
/// Until index version 81 this file read a reference to a document's number alone. That form isn't in the volumes that cover
/// the years before 1945, which cite one another by page and are filed by central-file number, so the class axis was about a
/// quarter of the collections'. A reference by page counts for the document the app places the page on now (the owner's
/// answer 739), and the classes have as much between them as the collections.
///
/// Flows draws both axes, each by itself, since row L188 (the owner's answer 947): the classes are its *Between central
/// files*. Until then this axis was a measurement, whose size Flows' caption and export stated.
///
/// ## What runs from one axis to the other
/// A reference from a document of a collection to one of a central file, or the reverse, is on neither axis. ``Crossing``
/// has them, for Flows' *Between collections and central files* (row L208, the owner's answers 969 and 1003).
///
/// ## Encoding
/// Int-indexed vocabularies and one row per ordered (source, target) pair, including same-unit
/// pairs — the design excludes those from display, and an artifact that had already dropped them
/// could not disclose what the exclusion removed.
///
/// Version history:
///   1.0 — Session 2026-08-08: #764
///   1.1 — 2026-12-30 (row L208, the owner's answers 969 and 1003): ``Crossing``
///   1.2 — 2026-12-31 (row L215, the owner's answer 1122): a class key can end in its years, and ``renumbered``
public struct ProvenanceFlowIndex: Codable, Sendable, Equatable {

    /// One ordered (source unit → target unit) pair and how many references run along it.
    public struct Flow: Codable, Sendable, Equatable {
        /// Index of the source unit in its vocabulary.
        public let source: Int
        /// Index of the target unit.
        public let target: Int
        /// References from a document in `source` to a document in `target`.
        public let count: Int

        /// Whether both ends are the same unit — excluded from display, retained for disclosure.
        public var isSameUnit: Bool { source == target }

        enum CodingKeys: String, CodingKey {
            case source = "s"
            case target = "t"
            case count = "n"
        }

        /// Creates a flow row.
        public init(source: Int, target: Int, count: Int) {
            self.source = source
            self.target = target
            self.count = count
        }
    }

    /// What one axis reached, and what it cost to get there.
    public struct AxisCoverage: Codable, Sendable, Equatable {
        /// Document-to-document references where **both** ends carry a unit on this axis.
        public let joinedReferences: Int
        /// Of those, references whose two ends are the same unit.
        public let sameUnitReferences: Int
        /// Distinct ordered pairs stored (same-unit pairs included).
        public let pairCount: Int
        /// Distinct units appearing at either end.
        public let unitCount: Int
        /// Volumes with a reference between two *different* units: those a flow diagram draws from.
        public let volumesBetweenUnits: Int

        /// References between *different* units — what a flow diagram can actually draw.
        public var betweenUnitReferences: Int { joinedReferences - sameUnitReferences }

        /// Creates an axis coverage block.
        public init(joinedReferences: Int, sameUnitReferences: Int, pairCount: Int, unitCount: Int,
                    volumesBetweenUnits: Int) {
            self.joinedReferences = joinedReferences
            self.sameUnitReferences = sameUnitReferences
            self.pairCount = pairCount
            self.unitCount = unitCount
            self.volumesBetweenUnits = volumesBetweenUnits
        }
    }

    /// The funnel from every `<ref target>` in the corpus down to the joinable edges — the
    /// numbers behind every disclosure this feature owes.
    public struct Coverage: Codable, Sendable, Equatable {
        /// Volumes scanned.
        public let volumesScanned: Int
        /// Volumes contributing at least one document-to-document edge. The gap is the finding:
        /// most of the series does not cross-reference this way at all.
        public let volumesWithEdges: Int
        /// Every `<ref target>` harvested.
        public let referencesScanned: Int
        /// References that sit inside a `<div type="document">` — the only ones with a source unit.
        public let referencesInsideDocuments: Int
        /// References leading to a real document div in a manifest volume, by its id or by a printed page.
        public let documentEdges: Int
        /// Of those, references that give a printed page, counted where the app's index places them on a document.
        public let pageEdges: Int
        /// Of those, references whose source and target are in the same volume.
        public let sameVolumeEdges: Int
        /// Of those, references carried by a footnote rather than document body text.
        public let footnoteEdges: Int
        /// The collection axis.
        public let collections: AxisCoverage
        /// The class axis.
        public let classes: AxisCoverage

        /// Creates a coverage block.
        public init(volumesScanned: Int, volumesWithEdges: Int, referencesScanned: Int,
                    referencesInsideDocuments: Int, documentEdges: Int, pageEdges: Int, sameVolumeEdges: Int,
                    footnoteEdges: Int, collections: AxisCoverage, classes: AxisCoverage) {
            self.volumesScanned = volumesScanned
            self.volumesWithEdges = volumesWithEdges
            self.referencesScanned = referencesScanned
            self.referencesInsideDocuments = referencesInsideDocuments
            self.documentEdges = documentEdges
            self.pageEdges = pageEdges
            self.sameVolumeEdges = sameVolumeEdges
            self.footnoteEdges = footnoteEdges
            self.collections = collections
            self.classes = classes
        }
    }

    /// References between a collection and a central file: one end on each axis.
    ///
    /// From 1950 on, most source notes that give a file's number name the Department's Central Files too, so such a document has a
    /// collection and a file. Here it counts under its file, and a document counts under its collection only where its note gives no
    /// number (the owner's answer 1003). Counted under the Central Files, 7,558 of these references would say only that they led there.
    ///
    /// It has two vocabularies of its own: 61 of its collections and 415 of its files are in neither axis's, and adding them there
    /// would renumber the rows of both.
    public struct Crossing: Codable, Sendable, Equatable {

        /// One collection, one central file, and the references that run one way between them.
        public struct Link: Codable, Sendable, Equatable {
            /// Index of the collection in ``Crossing/collectionIds``.
            public let collection: Int
            /// Index of the file in ``Crossing/classKeys``.
            public let file: Int
            /// The references.
            public let count: Int

            enum CodingKeys: String, CodingKey {
                case collection = "c"
                case file = "f"
                case count = "n"
            }

            /// Creates a row.
            public init(collection: Int, file: Int, count: Int) {
                self.collection = collection
                self.file = file
                self.count = count
            }
        }

        /// Authority collection ids at either end, sorted.
        public let collectionIds: [String]
        /// Central-file class keys at either end, sorted, each with its years where the number had two meanings.
        public let classKeys: [String]
        /// From a document of the collection to one of the file, sorted by (collection, file).
        public let toFiles: [Link]
        /// From a document of the file to one of the collection, sorted the same way.
        public let fromFiles: [Link]
        /// Volumes with such a reference.
        public let volumes: Int
        /// Of the references, those that the collection axis counts too, because the note at the file's end names a collection
        /// as well.
        public let alsoBetweenCollections: Int

        /// Creates the list.
        public init(collectionIds: [String], classKeys: [String], toFiles: [Link], fromFiles: [Link], volumes: Int,
                    alsoBetweenCollections: Int) {
            self.collectionIds = collectionIds
            self.classKeys = classKeys
            self.toFiles = toFiles
            self.fromFiles = fromFiles
            self.volumes = volumes
            self.alsoBetweenCollections = alsoBetweenCollections
        }
    }

    /// Artifact schema version.
    public let schemaVersion: Int
    /// Generation date stamp (`yyyy-MM-dd`).
    public let generated: String
    /// Authority collection ids appearing at either end of a collection flow, sorted.
    public let collectionIds: [String]
    /// Central-file class keys appearing at either end of a class flow, sorted, each with its years where the number had two meanings.
    public let classKeys: [String]
    /// Collection-to-collection flows, sorted by (source, target).
    public let collectionFlows: [Flow]
    /// Class-to-class flows, sorted by (source, target). Thin by measurement — see the type's note.
    public let classFlows: [Flow]
    /// The funnel.
    public let coverage: Coverage
    /// What runs from one axis to the other.
    public let crossing: Crossing
    /// The decimal file's numbers that the Department gave two meanings, by the documents of the series, with the years of each.
    public let renumbered: [String: [String]]

    /// Creates a flow index.
    public init(schemaVersion: Int, generated: String, collectionIds: [String],
                classKeys: [String], collectionFlows: [Flow], classFlows: [Flow],
                coverage: Coverage, crossing: Crossing, renumbered: [String: [String]]) {
        self.schemaVersion = schemaVersion
        self.generated = generated
        self.collectionIds = collectionIds
        self.classKeys = classKeys
        self.collectionFlows = collectionFlows
        self.classFlows = classFlows
        self.coverage = coverage
        self.crossing = crossing
        self.renumbered = renumbered
    }
}
