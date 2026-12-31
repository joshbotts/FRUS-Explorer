// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - ReferenceType

/// Whether a cross-reference was extracted from a footnote or an editorial note.
public enum ReferenceType: String, Sendable, Codable {
    case footnote
    case editorialNote
}

// MARK: - CrossReferenceEdge

/// A directed reference between two FRUS documents.
///
/// Edges are extracted from `<ref>` elements inside footnote and editorial-note blocks
/// during the indexing pass and stored in the `cross_references` SQLite table.
///
/// `targetVolumeId` always carries the resolved volume ID — `CrossReferenceStore`
/// normalises NULL (same-volume) rows using the source volume before returning edges.
///
/// Version history:
///   1.0 — Session 17: initial implementation
public struct CrossReferenceEdge: Sendable {
    public let sourceDocumentId: String
    public let sourceVolumeId: String
    public let targetDocumentId: String
    public let targetVolumeId: String
    /// Surrounding footnote or editorial-note text captured at index time; may be nil
    /// for edges indexed before Session 17 added the `context` column.
    public let context: String?
    public let referenceType: ReferenceType

    public init(
        sourceDocumentId: String,
        sourceVolumeId: String,
        targetDocumentId: String,
        targetVolumeId: String,
        context: String?,
        referenceType: ReferenceType
    ) {
        self.sourceDocumentId = sourceDocumentId
        self.sourceVolumeId = sourceVolumeId
        self.targetDocumentId = targetDocumentId
        self.targetVolumeId = targetVolumeId
        self.context = context
        self.referenceType = referenceType
    }
}

// MARK: - CitedReference

/// One reference a document's notes make, as the index resolved it (L51; decision 190): the document or page its row
/// names and, where a page pass chose the document, the page the editors cited and how the document was chosen.
///
/// `CrossReferenceStore.citedReferences(forDocuments:)` reads it for a collection's *Documents Cited, Not Included* and
/// its *See also* line, the first readers of `cross_references.cited_page_id` and `page_resolution` (index version 76).
/// ``citing`` reads what it cites as the editors cited it: a document, or a page the index could not settle to one.
///
/// Version history:
///   1.0 — L51: initial implementation
public struct CitedReference: Sendable, Equatable {
    /// The citing document's volume.
    public let sourceVolumeId: String
    /// The citing document's id.
    public let sourceDocumentId: String
    /// The volume cited: the row's target volume, else the citing document's own.
    public let targetVolumeId: String
    /// What the row names: a document's id, a page the index left on its page (`pg_531`), or another anchor.
    public let targetDocumentId: String
    /// The page a page pass resolved to ``targetDocumentId`` (`pg_931`), or `nil` where no pass did.
    public let citedPageId: String?
    /// How the pass chose the document, or `nil` where no pass did.
    public let pageResolution: PageSpanResolver.PageResolution?
    /// What the page the reference leaves open names (``openPage``): its documents and how they stand on it, from the
    /// device's page index where it holds the volume, else from the bundled page map. `nil` where neither says, and
    /// for a reference whose document is settled.
    public var pageDocuments: CitedPageMap.Entry?

    /// A reference as given.
    public init(sourceVolumeId: String, sourceDocumentId: String, targetVolumeId: String, targetDocumentId: String,
                citedPageId: String? = nil, pageResolution: PageSpanResolver.PageResolution? = nil,
                pageDocuments: CitedPageMap.Entry? = nil) {
        self.sourceVolumeId = sourceVolumeId
        self.sourceDocumentId = sourceDocumentId
        self.targetVolumeId = targetVolumeId
        self.targetDocumentId = targetDocumentId
        self.citedPageId = citedPageId
        self.pageResolution = pageResolution
        self.pageDocuments = pageDocuments
    }

    /// What a reference cites, as the editors cited it.
    public enum Citing: Sendable, Equatable {
        /// A document: the reference names it, or a page the index settled to it, because the page names it alone
        /// (`one`), a range's two ends name it alone (`range`), or the note names its number or day (`number`, `day`).
        case document(volumeId: String, documentId: String)
        /// A page the reference leaves open: one several documents share and the note names none of (`first`, the
        /// index's pick set aside), or one the index left on its page ("ff.", an end of a range across documents, a page
        /// naming nothing). `documents` is what it names, where that is known.
        case page(volumeId: String, page: Int, documents: CitedPageMap.Entry?, isFirstOfSeveral: Bool)
    }

    /// What the reference cites, or `nil` for an anchor that is neither a document nor an arabic page: a chapter, a
    /// compilation, a part of the front matter or the index, a term (``isDocumentId(_:)``).
    public var citing: Citing? {
        if pageResolution == .first, let page = citedPageId.flatMap(Self.arabicPage) {
            return .page(volumeId: targetVolumeId, page: page, documents: pageDocuments, isFirstOfSeveral: true)
        }
        if let page = Self.arabicPage(targetDocumentId) {
            return .page(volumeId: targetVolumeId, page: page, documents: pageDocuments, isFirstOfSeveral: false)
        }
        guard Self.isDocumentId(targetDocumentId) else { return nil }
        return .document(volumeId: targetVolumeId, documentId: targetDocumentId)
    }

    /// The page the reference leaves open, whose documents ``pageDocuments`` holds: the page of a `first` pick, or the
    /// page a row left on its page; `nil` for a reference whose document is settled.
    public var openPage: Int? {
        if pageResolution == .first { return citedPageId.flatMap(Self.arabicPage) }
        return Self.arabicPage(targetDocumentId)
    }

    /// The documents a reference that leaves its page open may mean: those the page names (``pageDocuments``), else, for
    /// a `first` pick, the pick, the one document known to be on the page; empty for a page left on its page whose
    /// documents are not known, and `nil` for a reference whose document is settled. A collection holding one of them
    /// names it on its *See also* line, with the page, and leaves the page out of *Documents Cited, Not Included* (L51).
    public var documentsOnOpenPage: [String]? {
        guard openPage != nil else { return nil }
        if let pageDocuments { return pageDocuments.documentIds }
        return pageResolution == .first ? [targetDocumentId] : []
    }

    /// The arabic page an id names (`pg_531` → 531), or `nil` for any other id, a roman or front-matter page among them.
    public static func arabicPage(_ id: String) -> Int? {
        guard id.hasPrefix("pg_") else { return nil }
        let digits = id.dropFirst(3)
        guard !digits.isEmpty, digits.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
        return Int(digits).flatMap { $0 > 0 ? $0 : nil }
    }

    /// Whether `id` has a document's form: `d` and a digit (`d463`, `d373a`, `d710a-1`), or a prefix, `_d` and a digit
    /// (`eta_d4`). Counted on a full index at version 76 (2026-11-28), 314,597 of `document_cache`'s 321,749 ids have one
    /// of the two; the rest are promoted sections, compilations and front matter (`ch3`, `comp1`, `preface`), and the 173
    /// targets the index holds no row for are anchors of that kind (`ch2`, `index`, `t_NSC1`, `pg-seq-3`).
    public static func isDocumentId(_ id: String) -> Bool {
        func startsDocument(_ text: Substring) -> Bool {
            text.first == "d" && (text.dropFirst().first.map { $0.isASCII && $0.isNumber } ?? false)
        }
        if startsDocument(id[...]) { return true }
        guard let underscore = id.firstIndex(of: "_") else { return false }
        let prefix = id[..<underscore]
        return !prefix.isEmpty && prefix.allSatisfy { $0.isASCII && $0.isLowercase }
            && startsDocument(id[id.index(after: underscore)...])
    }
}

// MARK: - CrossReferenceNodeMetadata

/// Display-ready metadata for a single node (document) in the cross-reference graph.
///
/// Loaded from `document_cache` (joined with `document_dates`) when building a
/// `CrossReferenceGraph`. Fields may be nil for documents whose volumes have not
/// been downloaded and indexed.
///
/// A node the device holds no row for — a page the index left on its volume (`pg_N`), or a document
/// of a volume that is not on the device — is dated by what the app does hold
/// (`CrossReferenceStore.endpointMetadata`, #1799): ``dateISO`` opens the span it is dated by,
/// ``dateISOMax`` closes it, and ``dating`` says where the span came from.
///
/// Version history:
///   1.0 — Session 17: initial implementation
///   1.1 — Session 161: `dateISO` (timeline layout, node date labels) and `summary`
///          (on-device summary surfaced in the node info panel)
///   1.2 — #1799: `dateISOMax`, `dating` and `citedPage`, for a node dated by the documents on its
///          page or by its volume
///   1.3 — 2026-12-31 (row L209): `isPage`, which a page of the front matter is too
public struct CrossReferenceNodeMetadata: Sendable {

    /// What dated a node the device holds no row for (#1799).
    public enum Dating: Sendable, Equatable {
        /// The documents on its page, from the device's page index: the volume is on the device.
        case pageIndex
        /// The bundled page map's facts: the days of the documents on its page, or of the
        /// document itself, where the map lists them (`cited-page-map.json`).
        case pageMap
        /// Its volume's span in the bundled manifest, the only date the app has for it.
        case volume
    }

    public let documentId: String
    public let volumeId: String
    public let documentNumber: String?
    public let header: String?
    public let dateline: String?
    /// ISO-8601 document date from `document_dates.date_iso` (`yyyy-MM-dd`, possibly
    /// truncated to `yyyy-MM` or `yyyy`). `nil` for unindexed or undated documents. For a node
    /// dated by ``dating``, the first day of the span it is dated by; the timeline places it at the
    /// span's middle.
    public let dateISO: String?
    /// The last day of the span a node dated by ``dating`` is dated by, when the span is more than
    /// one date; `nil` otherwise.
    public let dateISOMax: String?
    /// What dated a node the device holds no row for, or `nil` for a document it holds (#1799).
    public let dating: Dating?
    /// The page a node keyed `volume/pg_N` stands for: the index left a cross-volume page reference
    /// on its volume, so the node is a page and not a document (#1799).
    public let citedPage: Int?
    /// On-device generated summary from `document_cache.summary_text`, if the user
    /// has summarized this document. `nil` otherwise.
    public let summary: String?

    /// Stable dictionary key: `"volumeId/documentId"`.
    public var nodeKey: String { "\(volumeId)/\(documentId)" }

    /// Whether the node is a page and not a document, so that there is nothing for it to open: `pg_531`, or `pg_IX` of the front matter,
    /// which has a title and no ``citedPage`` (row L209).
    public var isPage: Bool { documentId.hasPrefix("pg_") }

    public init(
        documentId: String,
        volumeId: String,
        documentNumber: String?,
        header: String?,
        dateline: String?,
        dateISO: String? = nil,
        summary: String? = nil,
        dateISOMax: String? = nil,
        dating: Dating? = nil,
        citedPage: Int? = nil
    ) {
        self.documentId = documentId
        self.volumeId = volumeId
        self.documentNumber = documentNumber
        self.header = header
        self.dateline = dateline
        self.dateISO = dateISO
        self.summary = summary
        self.dateISOMax = dateISOMax
        self.dating = dating
        self.citedPage = citedPage
    }
}

// MARK: - CrossReferenceGraph

/// The ego graph centred on a single FRUS document.
///
/// Contains all inbound edges (references TO the central document) and outbound edges
/// (references FROM it), plus display metadata for every node in the graph and a flag
/// indicating whether inbound sources from volumes that are not in the downloaded set
/// may be present.
///
/// `nodeMetadata` is keyed by `"volumeId/documentId"` and includes the central document.
/// Nodes from volumes not present in `document_cache` have `nil` header/dateline fields.
///
/// When `fetchedDegree > 1`, `extendedEdges` carries the degree-2+ edges loaded by
/// `CrossReferenceStore.expandedGraph(forDocumentId:volumeId:degree:downloadedVolumeIds:)`.
/// These connect 1st-degree nodes to their own neighbors and, for degree 3, those
/// neighbors to their neighbors. The `inboundEdges` and `outboundEdges` arrays always
/// contain the degree-1 (direct) edges only.
///
/// Version history:
///   1.0 — Session 17: initial implementation
///   1.1 — Current session: `extendedEdges` and `fetchedDegree` for multi-degree expansion
public struct CrossReferenceGraph: Sendable {
    public let centralDocumentId: String
    public let centralVolumeId: String
    /// References whose target is the central document (degree 1 only).
    public let inboundEdges: [CrossReferenceEdge]
    /// References whose source is the central document (degree 1 only).
    public let outboundEdges: [CrossReferenceEdge]
    /// `true` when at least one inbound edge has a source volume absent from the
    /// caller-supplied `downloadedVolumeIds` set.
    ///
    /// Before #262 this was almost always `false` and its own comment said so: the local table
    /// only ever held edges from indexed volumes, so an edge from a volume you did not have was
    /// not in the table to be flagged. The bundled resolved-edge index supplies those edges, and
    /// this flag now means what it says.
    public let hasUndownloadedSources: Bool
    /// Volumes that cite this document but are not downloaded, sorted — what the reader would
    /// have to fetch to read the citing documents themselves.
    ///
    /// Empty when everything citing this document is already local. Populated only from the
    /// bundled index, so it is corpus-complete rather than a function of the current library.
    public let undownloadedCitingVolumeIds: [String]
    /// Metadata for all nodes reachable from the central document, keyed by `nodeKey`.
    public let nodeMetadata: [String: CrossReferenceNodeMetadata]
    /// Degree-2+ edges loaded by `expandedGraph(degree:)`.
    /// Empty when `fetchedDegree == 1` (the default).
    public let extendedEdges: [CrossReferenceEdge]
    /// How many degrees were fetched when building this graph (1, 2, or 3).
    public let fetchedDegree: Int

    public init(
        centralDocumentId: String,
        centralVolumeId: String,
        inboundEdges: [CrossReferenceEdge],
        outboundEdges: [CrossReferenceEdge],
        hasUndownloadedSources: Bool,
        nodeMetadata: [String: CrossReferenceNodeMetadata],
        extendedEdges: [CrossReferenceEdge] = [],
        fetchedDegree: Int = 1,
        undownloadedCitingVolumeIds: [String] = []
    ) {
        self.centralDocumentId = centralDocumentId
        self.centralVolumeId = centralVolumeId
        self.inboundEdges = inboundEdges
        self.outboundEdges = outboundEdges
        self.hasUndownloadedSources = hasUndownloadedSources
        self.nodeMetadata = nodeMetadata
        self.extendedEdges = extendedEdges
        self.fetchedDegree = fetchedDegree
        self.undownloadedCitingVolumeIds = undownloadedCitingVolumeIds
    }

    /// Total number of degree-1 edges (inbound + outbound).
    public var edgeCount: Int { inboundEdges.count + outboundEdges.count }

    /// Total number of edges across all degrees.
    public var totalEdgeCount: Int { inboundEdges.count + outboundEdges.count + extendedEdges.count }
}

// MARK: - VolumeConnectionEdge

/// A directed summary of cross-references between two FRUS volumes.
///
/// Produced by `CrossReferenceStore.volumeLevelConnections()`, which aggregates
/// the document-level `cross_references` table by volume. Only cross-volume edges
/// are included (same-volume references are stored with NULL `target_volume_id`
/// and are excluded from the aggregation).
///
/// Version history:
///   1.0 — Added for volume-level graph in CorpusBrowserWindowView
public struct VolumeConnectionEdge: Sendable {
    /// The volume containing the source documents.
    public let sourceVolumeId: String
    /// The volume containing the target documents.
    public let targetVolumeId: String
    /// Number of individual document-level cross-references from source to target.
    public let count: Int

    public init(sourceVolumeId: String, targetVolumeId: String, count: Int) {
        self.sourceVolumeId = sourceVolumeId
        self.targetVolumeId = targetVolumeId
        self.count = count
    }
}

// MARK: - VolumeEgoGraph

/// The ego graph centred on a single FRUS volume.
///
/// Contains all inbound edges (references from other volumes TO the central volume)
/// and outbound edges (references FROM the central volume TO other volumes).
/// Produced by `CrossReferenceStore.volumeEgoGraph(forVolumeId:)`.
///
/// Version history:
///   1.0 — Added when the volume-level graph was redesigned as a per-volume ego graph
public struct VolumeEgoGraph: Sendable {
    /// The volume this graph is centred on.
    public let centralVolumeId: String
    /// Other volumes that contain references to documents in the central volume.
    /// Each edge's `sourceVolumeId` is the referencing volume; `targetVolumeId` is `centralVolumeId`.
    public let inboundEdges: [VolumeConnectionEdge]
    /// Volumes that the central volume's documents reference.
    /// Each edge's `sourceVolumeId` is `centralVolumeId`; `targetVolumeId` is the referenced volume.
    public let outboundEdges: [VolumeConnectionEdge]

    public init(
        centralVolumeId: String,
        inboundEdges: [VolumeConnectionEdge],
        outboundEdges: [VolumeConnectionEdge]
    ) {
        self.centralVolumeId = centralVolumeId
        self.inboundEdges = inboundEdges
        self.outboundEdges = outboundEdges
    }

    /// All unique partner volume IDs (sources of inbound + targets of outbound), sorted.
    public var partnerVolumeIds: [String] {
        var seen = Set<String>()
        var ids: [String] = []
        for edge in inboundEdges  { if seen.insert(edge.sourceVolumeId).inserted { ids.append(edge.sourceVolumeId) } }
        for edge in outboundEdges { if seen.insert(edge.targetVolumeId).inserted { ids.append(edge.targetVolumeId) } }
        return ids.sorted()
    }

    /// Volume IDs that appear in both inbound and outbound edges.
    public var bidirectionalVolumeIds: Set<String> {
        Set(inboundEdges.map(\.sourceVolumeId)).intersection(Set(outboundEdges.map(\.targetVolumeId)))
    }
}
