// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - ResolvedEdgeIndex

/// Which documents in the rest of the series cite a document — the bundled
/// `resolved-edge-index.json` (#262).
///
/// ## The gap this closes
/// `cross_references` holds edges harvested from the volumes the reader has **indexed**. So the
/// inbound half of a document's citation graph is a function of what happens to be downloaded: a
/// reader with ten volumes is shown the citations from those ten and told nothing about the rest.
/// The graph's `hasUndownloadedSources` flag cannot fix that, because the missing edge is not in
/// the table to be flagged — its own doc comment says the flag "is normally false".
///
/// ## Why this is small, and why the issue expected it not to be
/// #262 estimated the artifact from the validator's ~2.70M resolved references and called it "the
/// big artifact". Two filters cut it by three orders of magnitude, and both are properties of the
/// question rather than compression tricks:
///
/// 1. **Only document-to-document references count.** Measured 2026-08-09: of 2,713,592 references, 181,807 sit inside
///    a document div (so they have a source document at all) and 77,792 resolve to a document div
///    in a shippable volume. The rest are page anchors, index entries, and targets outside the
///    manifest.
/// 2. **Only cross-volume edges belong here.** 69,164 of those 77,792 are same-volume — and if
///    you are reading a document you have its volume, so `cross_references` already holds every
///    one of them. Shipping them again would duplicate the local table and add nothing a reader
///    could not already see.
///
/// What is left is the edges that are *structurally* unreachable locally: citations from a volume
/// the reader does not have.
///
/// ## Who cites
/// A citing endpoint is a row the app's index holds: a document, or since #1693 a section's own
/// text — a division's text above the documents it holds (#1536), a container's (#1510), a prose
/// section such as an introduction or an errata list — under the section's `xml:id`, the id the
/// local table stores it under. The funnel counts the two apart, so its document counts stay the
/// provenance flow matrix's.
///
/// ## Encoding
/// Grouped by **target**, because the question is always "what cites this document". Endpoints are
/// two-level `(volume index, document index)` pairs so a document id is stored once per volume
/// rather than once per edge, and each target's sources are a flat alternating array of the two.
///
/// ## A page cites too (A18b)
/// A reference to a printed page of another volume — how the volumes covering 1960 and earlier
/// cite one another: 96.6% of the 44,022 such rows a full v69 index held came from them — is a
/// citation of the document on that page under rule C (plan of record decision 80): a single
/// page, or a range whose two end pages name the same one document, read through the bundled
/// `cited-page-map.json` that the same run writes, so the pair here is the row a device's index
/// stores at version 71. "ff." and a range across documents stay references to the volume. The
/// funnel counts them in `crossVolumePageReferences` and `pageEdges`.
///
/// ## A section is cited too (plan of record row L159)
/// A row the kit's parser gives a section of another volume is a cited target, as a document is.
/// Examples are a chapter whose only text of its own is the footnote on its heading, and an
/// appendix. The index stores a reference to one under the section's id. At index version 79, six
/// such pairs were in a full index and missing from this file, all of them found in October as
/// A18b. The funnel counts them in `sectionTargetEdges`, apart from the document counts.
///
/// Version history:
///   1.0 — Session 2026-08-09: #262
///   1.1 — #1693: a section's row cites, and the funnel counts it in `referencesInSections`,
///          `sectionEdges` and `sameVolumeSectionEdges`; `storedEdges` adds the section edges
///   1.2 — A18b: a page of another volume cites under rule C, through the page map the run writes;
///          the funnel counts `crossVolumePageReferences` and `pageEdges`, which `storedEdges` adds
///   1.3 — Plan of record row L159: a section of another volume is cited; the funnel counts
///          `sectionTargetEdges`, which `storedEdges` adds
public struct ResolvedEdgeIndex: Codable, Sendable, Equatable {

    /// One cited document and everything outside its own volume that cites it.
    public struct TargetEdges: Codable, Sendable, Equatable {
        /// Index into ``ResolvedEdgeIndex/volumes`` of the cited document's volume.
        public let volume: Int
        /// Index into that volume's ``ResolvedEdgeIndex/documents`` row.
        public let document: Int
        /// Source endpoints, flattened: `[volume, document, volume, document, …]`, ascending.
        public let sources: [Int]
        /// Of those sources, how many cite it from a footnote rather than body text.
        ///
        /// Kept as a scalar rather than a flag per edge: 95.3% of document-to-document references
        /// in the corpus are an editor's annotation, so a citation list that does not say so
        /// misdescribes what the reader is looking at — but the per-edge bit would double the
        /// artifact to say something that is almost always the same.
        public let footnoteSources: Int

        enum CodingKeys: String, CodingKey {
            case volume = "v"
            case document = "d"
            case sources = "s"
            case footnoteSources = "f"
        }

        /// Creates a target row.
        public init(volume: Int, document: Int, sources: [Int], footnoteSources: Int) {
            self.volume = volume
            self.document = document
            self.sources = sources
            self.footnoteSources = footnoteSources
        }

        /// Decodes, refusing a row whose source array is not endpoint-aligned — a short read
        /// would pair one volume with another edge's document and invent a citation.
        public init(from decoder: any Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            volume = try c.decode(Int.self, forKey: .volume)
            document = try c.decode(Int.self, forKey: .document)
            sources = try c.decode([Int].self, forKey: .sources)
            footnoteSources = try c.decode(Int.self, forKey: .footnoteSources)
            guard sources.count.isMultiple(of: 2) else {
                throw DecodingError.dataCorruptedError(
                    forKey: .sources, in: c,
                    debugDescription: "\(sources.count) source values is not a whole number of endpoints")
            }
        }

        /// Edges into this target.
        public var edgeCount: Int { sources.count / 2 }
    }

    /// What the generating scan saw — every number a disclosure is built from.
    public struct Coverage: Codable, Sendable, Equatable {
        /// Volumes scanned.
        public let volumesScanned: Int
        /// Every `<ref target>` harvested.
        public let referencesScanned: Int
        /// References sitting inside a document div, and so having a source document.
        public let referencesInsideDocuments: Int
        /// Of those, references citing a document div in a shippable volume, directly or through
        /// one of its notes.
        public let documentEdges: Int
        /// Of those, references whose ends share a volume — excluded, because the local table
        /// already holds them whenever the reader can see the document at all.
        public let sameVolumeEdges: Int
        /// `<ref>`s in the rows the index holds for sections (#1693), which no document holds.
        public let referencesInSections: Int
        /// Of those, references citing a document div in a shippable volume.
        public let sectionEdges: Int
        /// Of those, references whose ends share a volume — excluded, as `sameVolumeEdges` are.
        public let sameVolumeSectionEdges: Int
        /// References to a printed page of another volume (`pg_N`), in the rows the kit's parser
        /// emits — documents' and sections' alike (A18b).
        public let crossVolumePageReferences: Int
        /// Of those, references rule C resolves to the document on the page through the bundled
        /// page map (`PageSpanResolver.citedDocument(inVolume:page:form:citing:map:)`), each stored
        /// as a citation of that document, as the app's index stores it at version 71. A cross-volume
        /// page reference is in no document-to-document count, so none is counted twice.
        public let pageEdges: Int
        /// References from a document or a section to a row the kit's parser gives a section of
        /// another volume, such as a chapter whose only text is its heading's footnote (plan of
        /// record row L159). Each is stored as the index stores it. They are counted here and in
        /// no other field, so `documentEdges` and `sameVolumeEdges` stay the series maps' (their
        /// tool checks them against its own count), and `sectionEdges` stays a count of documents
        /// cited.
        public let sectionTargetEdges: Int
        /// Distinct cited rows in the index: documents, and since L159 the sections cited.
        public let targetCount: Int
        /// Volumes contributing at least one cross-volume citation.
        public let citingVolumeCount: Int

        /// Cross-volume references stored, from documents, from sections and from references to a
        /// page, to a document or (L159) to a section. A source citing a target more than once is
        /// one source in its row, so a row's sources can be fewer.
        public var storedEdges: Int {
            documentEdges - sameVolumeEdges + sectionEdges - sameVolumeSectionEdges + pageEdges
                + sectionTargetEdges
        }

        /// Creates a coverage block.
        public init(volumesScanned: Int, referencesScanned: Int, referencesInsideDocuments: Int,
                    documentEdges: Int, sameVolumeEdges: Int, referencesInSections: Int,
                    sectionEdges: Int, sameVolumeSectionEdges: Int, crossVolumePageReferences: Int,
                    pageEdges: Int, sectionTargetEdges: Int = 0, targetCount: Int, citingVolumeCount: Int) {
            self.volumesScanned = volumesScanned
            self.referencesScanned = referencesScanned
            self.referencesInsideDocuments = referencesInsideDocuments
            self.documentEdges = documentEdges
            self.sameVolumeEdges = sameVolumeEdges
            self.referencesInSections = referencesInSections
            self.sectionEdges = sectionEdges
            self.sameVolumeSectionEdges = sameVolumeSectionEdges
            self.crossVolumePageReferences = crossVolumePageReferences
            self.pageEdges = pageEdges
            self.sectionTargetEdges = sectionTargetEdges
            self.targetCount = targetCount
            self.citingVolumeCount = citingVolumeCount
        }
    }

    /// Artifact schema version.
    public let schemaVersion: Int
    /// Generation date stamp (`yyyy-MM-dd`).
    public let generated: String
    /// Volume ids appearing at either end, sorted.
    public let volumes: [String]
    /// The xml:ids at an endpoint per volume, parallel to ``volumes``, each sorted: a document's,
    /// a citing section's (#1693), or a cited section's (L159).
    public let documents: [[String]]
    /// One row per cited document or section, sorted by (volume, document).
    public let targets: [TargetEdges]
    /// The funnel.
    public let coverage: Coverage

    /// Creates an index.
    public init(schemaVersion: Int, generated: String, volumes: [String],
                documents: [[String]], targets: [TargetEdges], coverage: Coverage) {
        self.schemaVersion = schemaVersion
        self.generated = generated
        self.volumes = volumes
        self.documents = documents
        self.targets = targets
        self.coverage = coverage
    }
}
