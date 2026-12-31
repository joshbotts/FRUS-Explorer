// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif
#if canImport(FTS5Store)
import FTS5Store
#endif

// MARK: - CrossReferenceStore

/// Queries the `cross_references` and `document_cache` SQLite tables to build
/// `CrossReferenceGraph` values used by the graph renderer in Session 18.
///
/// Opens its own **read-only** SQLite connection to the shared database file.
/// SQLite WAL mode allows concurrent readers alongside `IndexingPipeline`'s
/// read-write connection without blocking. A host that reads an index another program built opens
/// it immutable instead (`init(readingDatabaseAt:volumes:resolvedEdgeIndex:citedPageMap:)`), which
/// takes no lock and reads the file as it is.
///
/// All public methods are actor-isolated and therefore safe to call from any
/// concurrent context.
///
/// Version history:
///   1.0 — Session 17: initial implementation
///   1.1 — Session 129: `expandedGraph(forDocumentId:volumeId:degree:downloadedVolumeIds:)`
///          for multi-degree ego graph expansion
///   1.2 — Session 130: removed 20-node and 15-node caps; all reachable nodes now included
///   1.3 — Session 130: `documentHeaders(for:)` public method for batch header lookup
///   1.4 — Session 130: `documentsWithUserTags()` — returns all (vol, doc, tagIds) rows
///          from document_cache for use by ResearchView's direct-tag data source
///   1.5 — CA-6 (analytics CA-track): statistical queries for CrossReferenceAnalyticsView —
///          `topDocumentsByInDegree(limit:)`, `resolvedInDegrees()`, `resolvedOutDegrees()`,
///          and `resolvedCitationEdges()` (all resolved-target-only, for in-degree ranking,
///          the degree-distribution histogram, and the offline PageRank input)
///   1.6 — Session 7 / #240B: `is_broken = 0` exclusion across every edge/degree/count
///          query (validated-broken refs never reach graphs or analytics) +
///          `excludedBrokenCount(yearRange:volumeIds:)` for the disclosure caption
///   1.7 — 2026-10-11 (#1613, index version 66): a reference to a whole volume is a row with an
///          empty `target_document_id`, which the volume-to-volume queries count as they stand and
///          `outboundEdges`, `edgeCount` and `documentTargetPredicate` now refuse
///          (`namesADocumentPredicate`); a reference to a footnote is stored as its document, so
///          `inboundEdges` and the rankings take it with no change here
///   1.8 — FRUS Explorer Light: `DocumentTitleFacts` is a typealias of the kit's
///          `DocumentDisplayTitle.Facts`, which moved there with the display title
///   1.9 — #1799: a graph endpoint the device holds no row for is dated by the documents on its
///          page, the page map or its volume's span (`endpointMetadata`), and a page is titled by
///          its volume and page; the store takes the bundled catalogue for both
///   1.10 — 2026-11-10 (FRUS Explorer Light, S23b): moved into FRUSCoreKit, SQLite behind the kit's
///          `canImport`. The corpus-wide citation index and the page map are given to it: by the
///          app's initialiser (`CrossReferenceStore+App.swift`) as providers, each read where
///          `ResolvedEdgeIndexStore.shared` and `CitedPageMapStore.shared` were read, and by a
///          host as values. `init(readingDatabaseAt:…)` opens an index read-only and immutable
///          (`isImmutable`), for a host that reads an index another program built, as
///          `PersonMentionStore`'s does. A page of a volume whose id is not its subseries and a
///          volume number reads the kit's `VolumeLabels`, where `ChronologyViewModel`'s label
///          grammar moved. The store's conformance to `RelatedCitationSource` is declared here;
///          `expandedGraph`'s doc drops the 20- and 15-node caps 1.2 removed
///   1.11 — 2026-11-15 (#1892, L16): `expandedGraph` passes the degree-1 graph's
///          `undownloadedCitingVolumeIds` on at two and three hops, where it left them empty, so a
///          graph's banner counts the citing documents in undownloaded volumes at every depth; its
///          doc drops the paragraph on the gap
///   1.12 — L51: `citedReferences(forDocuments:)`, the first read of index version 76's `cited_page_id` and
///          `page_resolution` (decision 190): a collection's documents' references, each with the page a pass resolved
///          and how, and for a page left open what it names, from the device's page index or the bundled page map
///   1.13 — L114 (#2083): every read steps through `step(_:)`, which throws `queryFailed` for a step
///          that neither gives a row nor ends the statement, where each read's loop took it for the
///          end and returned what it had read so far
///   1.14 — 2026-12-23 (row L176): `referencesToNoDocumentCount(yearRange:volumeIds:)`, how many references the
///          document-level figures leave out because they name no one document
///   1.15 — 2026-12-29 (row L190, #2439): `volumeEgoGraph(forVolumeId:)` counts references to an edition the catalogue
///          doesn't list with those to the later one it does (``listedEditions``)
///   1.16 — 2026-12-30 (row L210): a node past the graph's first circle whose row can't be read throws, as one in it does,
///          where it was drawn as a document that isn't on the device
///   1.17 — 2026-12-31 (row L209, from L190): a page of the front matter is titled by its numeral, "1917, p. IX", where it went by its id
public actor CrossReferenceStore {

    // MARK: - SQLite handle

    // nonisolated(unsafe): deinit is nonisolated and must close the handle.
    // Safe because the actor serialises all access and the handle is never
    // read from outside the actor while it is live.
    nonisolated(unsafe) private var db: OpaquePointer?

    // MARK: - Init / deinit

    /// The bundled catalogue's entries by volume id, from which a node the device holds no row for
    /// takes its volume's span and subseries (#1799).
    private let volumesById: [String: VolumeManifestEntry]

    /// Each edition the catalogue leaves out for a later one it lists, with that later one: `frus1977-80v09`, whose second
    /// edition is `frus1977-80v09Ed2` (row L190). The owner prefers a second edition (2026-11-02, #1845), and eight volumes go on
    /// citing the first, so a graph of volumes drew the two apart.
    private let listedEditions: [String: String]

    /// The corpus-wide citation index, read where a graph is built (``resolvedEdgeIndex``).
    private let resolvedEdgeIndexProvider: @Sendable () -> ResolvedEdgeIndex?

    /// The page map, read where a node the device holds no row for is dated (``citedPageMap``).
    private let citedPageMapProvider: @Sendable () -> CitedPageMap?

    /// Whether the file was opened immutable (`init(readingDatabaseAt:volumes:resolvedEdgeIndex:citedPageMap:)`),
    /// so SQLite takes no lock on it and makes no journal or shared-memory file beside it. Either open
    /// is read-only.
    nonisolated public let isImmutable: Bool

    /// Opens a read-only connection to `databaseURL`, with a host's own copies of the two bundled
    /// files, each decoded once: FRUS Explorer Light's server opens an index its own indexer writes
    /// this way. The app opens its store with `init(databaseURL:volumes:)`
    /// (`CrossReferenceStore+App.swift`), which reads its bundle's copies where the store uses them.
    ///
    /// - Parameters:
    ///   - databaseURL: The search index's database.
    ///   - volumes: The host's catalogue (`ManifestStore.citableEntries`). A graph node the device
    ///     holds no row for is dated by its volume's span where nothing nearer dates it, and a page
    ///     node is titled by its volume (#1799); with none, such a node stays undated and untitled.
    ///   - resolvedEdgeIndex: The bundled corpus-wide citation index (`resolved-edge-index.json`), or
    ///     `nil`: a graph's inbound half is then the local table's alone, as before #262.
    ///   - citedPageMap: The bundled page map (`cited-page-map.json`), or `nil`: a node the device
    ///     holds no row for is then dated by the device's page index or its volume's span alone.
    /// - Throws: `CrossReferenceError.databaseOpenFailed` if SQLite cannot open the file.
    public init(databaseURL: URL, volumes: [VolumeManifestEntry] = [],
                resolvedEdgeIndex: ResolvedEdgeIndex?, citedPageMap: CitedPageMap?) throws {
        try self.init(databaseURL: databaseURL, volumes: volumes, immutable: false,
                      resolvedEdgeIndexProvider: { resolvedEdgeIndex }, citedPageMapProvider: { citedPageMap })
    }

    /// Opens the index at `databaseURL` read-only and immutable, to read an index another program
    /// built: FRUS Explorer Light's server opens the Mac's exported index this way. The app never
    /// calls it.
    ///
    /// The file is opened with `?mode=ro&immutable=1` (`FTS5Store.immutableURI(for:)`), so SQLite
    /// takes no lock, writes nothing beside the file and refuses every write. Nothing may write the
    /// file while it is open. Only the busy timeout is set, as `init(databaseURL:…)` sets it.
    ///
    /// - Parameters:
    ///   - databaseURL: File URL of an existing index.
    ///   - volumes: The catalogue, as `init(databaseURL:…)` takes it.
    ///   - resolvedEdgeIndex: The corpus-wide citation index, or `nil`.
    ///   - citedPageMap: The page map, or `nil`.
    /// - Throws: `CrossReferenceError.databaseOpenFailed` if the file cannot be opened, a missing file
    ///   included, which it does not create.
    public init(readingDatabaseAt databaseURL: URL, volumes: [VolumeManifestEntry] = [],
                resolvedEdgeIndex: ResolvedEdgeIndex?, citedPageMap: CitedPageMap?) throws {
        try self.init(databaseURL: databaseURL, volumes: volumes, immutable: true,
                      resolvedEdgeIndexProvider: { resolvedEdgeIndex }, citedPageMapProvider: { citedPageMap })
    }

    /// Opens a read-only connection to `databaseURL`, reading each bundled file through its provider
    /// where the store uses it, never here: the citation index each time a graph is built, the page
    /// map each time a node the device holds no row for is dated. The app's initialiser passes its
    /// lazily decoded stores (`CrossReferenceStore+App.swift`), so the citation index, which only the
    /// store reads, is still decoded on first use on this actor, and the page map where the app first
    /// reads `CitedPageMapStore.shared`, as before.
    ///
    /// - Parameters:
    ///   - databaseURL: The search index's database.
    ///   - volumes: The bundled catalogue, as `init(databaseURL:volumes:resolvedEdgeIndex:citedPageMap:)` takes it.
    ///   - resolvedEdgeIndexProvider: Gives the corpus-wide citation index, or `nil`.
    ///   - citedPageMapProvider: Gives the page map, or `nil`.
    /// - Throws: `CrossReferenceError.databaseOpenFailed` if SQLite cannot open the file.
    init(databaseURL: URL, volumes: [VolumeManifestEntry],
         resolvedEdgeIndexProvider: @escaping @Sendable () -> ResolvedEdgeIndex?,
         citedPageMapProvider: @escaping @Sendable () -> CitedPageMap?) throws {
        try self.init(databaseURL: databaseURL, volumes: volumes, immutable: false,
                      resolvedEdgeIndexProvider: resolvedEdgeIndexProvider, citedPageMapProvider: citedPageMapProvider)
    }

    /// The initialisers' shared body: the file opened read-only, at its path or, immutable, at its
    /// immutable URI.
    private init(databaseURL: URL, volumes: [VolumeManifestEntry], immutable: Bool,
                 resolvedEdgeIndexProvider: @escaping @Sendable () -> ResolvedEdgeIndex?,
                 citedPageMapProvider: @escaping @Sendable () -> CitedPageMap?) throws {
        volumesById = Dictionary(volumes.map { ($0.volumeId, $0) }, uniquingKeysWith: { first, _ in first })
        listedEditions = Self.listedEditions(among: Set(volumesById.keys))
        self.resolvedEdgeIndexProvider = resolvedEdgeIndexProvider
        self.citedPageMapProvider = citedPageMapProvider
        isImmutable = immutable
        var handle: OpaquePointer?
        let rc = immutable
            ? sqlite3_open_v2(FTS5Store.immutableURI(for: databaseURL), &handle,
                              SQLITE_OPEN_READONLY | SQLITE_OPEN_URI | SQLITE_OPEN_FULLMUTEX, nil)
            : sqlite3_open_v2(
            databaseURL.path,
            &handle,
            SQLITE_OPEN_READONLY | SQLITE_OPEN_FULLMUTEX,
            nil
        )
        guard rc == SQLITE_OK, let h = handle else {
            let msg = handle.map { String(cString: sqlite3_errmsg($0)) } ?? "unknown"
            sqlite3_close(handle)
            throw CrossReferenceError.databaseOpenFailed(message: msg)
        }
        db = h

        // Wait up to 5 s instead of failing instantly with SQLITE_BUSY when a WAL
        // checkpoint or recovery briefly locks the file (writers on other connections
        // include FTS5Store and IndexingPipeline's auxiliary connection).
        sqlite3_busy_timeout(h, 5000)

        #if DEBUG
        print("[CrossReferenceStore] Opened read-only \(immutable ? "immutable " : "")connection to \(databaseURL.lastPathComponent)")
        #endif
    }

    deinit {
        if let h = db { sqlite3_close_v2(h) }
    }

    // MARK: - Public API

    /// Builds the full ego graph for the given document.
    ///
    /// - Parameters:
    ///   - documentId: The `xml:id` of the central document.
    ///   - volumeId: The volume the central document belongs to.
    ///   - downloadedVolumeIds: All volume IDs currently downloaded. Used to compute
    ///     `CrossReferenceGraph.hasUndownloadedSources`.
    /// - Returns: A `CrossReferenceGraph` with inbound and outbound edges, node metadata
    ///   for all endpoints, and the `hasUndownloadedSources` flag.
    public func graph(
        forDocumentId documentId: String,
        volumeId: String,
        downloadedVolumeIds: Set<String>
    ) throws -> CrossReferenceGraph {
        let local    = try inboundEdges(forDocumentId: documentId, volumeId: volumeId)
        let outbound = try outboundEdges(forDocumentId: documentId, volumeId: volumeId)

        // #262: complete the inbound half from the bundled corpus-wide index. Without it the
        // answer to "what cites this?" was a function of what the reader happened to have
        // downloaded, and the flag below could never fire for the case it was written for —
        // an edge from a volume you do not have was not in the table to be flagged.
        let inbound = Self.completingInboundEdges(
            local: local, documentId: documentId, volumeId: volumeId, index: resolvedEdgeIndex)
        let undownloadedCiting = inbound
            .filter { !downloadedVolumeIds.contains($0.sourceVolumeId) }
            .map(\.sourceVolumeId)
        let hasUndownloaded = !undownloadedCiting.isEmpty

        var meta: [String: CrossReferenceNodeMetadata] = [:]

        // Resolve metadata for all unique endpoints + the central document.
        var endpoints: Set<String> = ["\(volumeId)/\(documentId)"]
        for edge in inbound  { endpoints.insert("\(edge.sourceVolumeId)/\(edge.sourceDocumentId)") }
        for edge in outbound { endpoints.insert("\(edge.targetVolumeId)/\(edge.targetDocumentId)") }

        for key in endpoints {
            let parts = key.split(separator: "/", maxSplits: 1).map(String.init)
            guard parts.count == 2 else { continue }
            meta[key] = try endpointMetadata(volumeId: parts[0], documentId: parts[1])
        }

        return CrossReferenceGraph(
            centralDocumentId: documentId,
            centralVolumeId: volumeId,
            inboundEdges: inbound,
            outboundEdges: outbound,
            hasUndownloadedSources: hasUndownloaded,
            nodeMetadata: meta,
            undownloadedCitingVolumeIds: Set(undownloadedCiting).sorted()
        )
    }

    /// The local inbound edges, plus every cross-volume citation the bundled index knows about
    /// that the local table does not already hold.
    ///
    /// A local edge always wins: it carries the context text and the real reference type, which
    /// the bundled index does not store. The completion only adds pairs, never replaces one.
    ///
    /// The synthesised edges are typed `.footnote`, and that is a deliberate approximation rather
    /// than a guess: 94.6% of document-to-document references in the corpus are an editor's
    /// annotation, and the index stores the footnote count per target instead of a flag per edge.
    /// Any surface that distinguishes the two must read `ResolvedEdgeIndex.footnoteSourceCount`
    /// rather than trusting an individual synthesised edge's type.
    ///
    /// `nonisolated` and `static` so it is a pure function of its inputs, testable without a
    /// database.
    nonisolated static func completingInboundEdges(
        local: [CrossReferenceEdge],
        documentId: String,
        volumeId: String,
        index: ResolvedEdgeIndex?
    ) -> [CrossReferenceEdge] {
        guard let index else { return local }
        var seen = Set(local.map { "\($0.sourceVolumeId)/\($0.sourceDocumentId)" })
        var result = local
        for source in index.inboundSources(volumeId: volumeId, documentId: documentId) {
            let key = "\(source.volumeId)/\(source.documentId)"
            guard seen.insert(key).inserted else { continue }
            result.append(CrossReferenceEdge(
                sourceDocumentId: source.documentId,
                sourceVolumeId: source.volumeId,
                targetDocumentId: documentId,
                targetVolumeId: volumeId,
                context: nil,
                referenceType: .footnote))
        }
        return result
    }

    /// Builds a multi-degree ego graph centred on a single document.
    ///
    /// - **Degree 1**: returns the same result as `graph(forDocumentId:volumeId:downloadedVolumeIds:)`.
    /// - **Degree 2**: additionally loads inbound + outbound edges for every 1st-degree node
    ///   and stores them in `CrossReferenceGraph.extendedEdges`.
    /// - **Degree 3**: extends further from every 2nd-degree node (the 20- and 15-node caps were
    ///   removed in 1.2).
    ///
    /// Edges already present at a lower degree are deduplicated. All node metadata
    /// encountered during expansion is included in the returned `nodeMetadata` dictionary.
    ///
    /// - Parameters:
    ///   - documentId: The `xml:id` of the central document.
    ///   - volumeId: The volume the central document belongs to.
    ///   - degree: 1, 2, or 3 — how many hops to expand from the central document.
    ///   - downloadedVolumeIds: All volume IDs currently downloaded.
    /// - Returns: A `CrossReferenceGraph` with `fetchedDegree` set to `degree` and
    ///   `extendedEdges` populated for degree > 1.
    public func expandedGraph(
        forDocumentId documentId: String,
        volumeId: String,
        degree: Int,
        downloadedVolumeIds: Set<String>
    ) throws -> CrossReferenceGraph {
        guard degree > 1 else {
            return try graph(forDocumentId: documentId, volumeId: volumeId,
                             downloadedVolumeIds: downloadedVolumeIds)
        }

        // Build the degree-1 base graph.
        let base = try graph(forDocumentId: documentId, volumeId: volumeId,
                             downloadedVolumeIds: downloadedVolumeIds)

        // Collect 1st-degree node keys.
        var firstDegreeKeys: Set<String> = []
        for edge in base.inboundEdges {
            firstDegreeKeys.insert("\(edge.sourceVolumeId)/\(edge.sourceDocumentId)")
        }
        for edge in base.outboundEdges {
            firstDegreeKeys.insert("\(edge.targetVolumeId)/\(edge.targetDocumentId)")
        }

        // Track all edges already present to avoid duplication.
        var seenEdgeKeys: Set<String> = []
        for edge in base.inboundEdges + base.outboundEdges {
            seenEdgeKeys.insert(Self.edgeKey(edge))
        }

        var extendedEdges: [CrossReferenceEdge] = []
        var extendedMeta: [String: CrossReferenceNodeMetadata] = base.nodeMetadata
        var allNodeKeys: Set<String> = Set(["\(volumeId)/\(documentId)"] + firstDegreeKeys)

        // Expand degree-2: load edges for every 1st-degree node.
        let deg2Nodes = Array(firstDegreeKeys).sorted()
        var secondDegreeKeys: Set<String> = []
        for nodeKey in deg2Nodes {
            let newEdges = try edgesFor(nodeKey: nodeKey,
                                        seenEdgeKeys: &seenEdgeKeys,
                                        allNodeKeys: &allNodeKeys,
                                        extendedMeta: &extendedMeta,
                                        downloadedVolumeIds: downloadedVolumeIds)
            for edge in newEdges {
                // A node is 2nd-degree if it's new (not in degree-1 set).
                let srcKey = "\(edge.sourceVolumeId)/\(edge.sourceDocumentId)"
                let tgtKey = "\(edge.targetVolumeId)/\(edge.targetDocumentId)"
                if !firstDegreeKeys.contains(srcKey) && srcKey != "\(volumeId)/\(documentId)" {
                    secondDegreeKeys.insert(srcKey)
                }
                if !firstDegreeKeys.contains(tgtKey) && tgtKey != "\(volumeId)/\(documentId)" {
                    secondDegreeKeys.insert(tgtKey)
                }
            }
            extendedEdges.append(contentsOf: newEdges)
        }

        // Expand degree-3: load edges for every 2nd-degree node.
        if degree >= 3 {
            for nodeKey in Array(secondDegreeKeys).sorted() {
                let newEdges = try edgesFor(nodeKey: nodeKey,
                                            seenEdgeKeys: &seenEdgeKeys,
                                            allNodeKeys: &allNodeKeys,
                                            extendedMeta: &extendedMeta,
                                            downloadedVolumeIds: downloadedVolumeIds)
                extendedEdges.append(contentsOf: newEdges)
            }
        }

        #if DEBUG
        print("[CrossReferenceStore] expandedGraph degree=\(degree): \(base.edgeCount) deg-1 + \(extendedEdges.count) extended edges")
        #endif

        return CrossReferenceGraph(
            centralDocumentId: documentId,
            centralVolumeId:   volumeId,
            inboundEdges:      base.inboundEdges,
            outboundEdges:     base.outboundEdges,
            hasUndownloadedSources: base.hasUndownloadedSources,
            nodeMetadata:      extendedMeta,
            extendedEdges:     extendedEdges,
            fetchedDegree:     degree,
            undownloadedCitingVolumeIds: base.undownloadedCitingVolumeIds
        )
    }

    /// Loads all inbound and outbound edges for `nodeKey`, returning only those not
    /// already in `seenEdgeKeys`. Updates `seenEdgeKeys`, `allNodeKeys`, and `extendedMeta`
    /// in-place.
    private func edgesFor(
        nodeKey: String,
        seenEdgeKeys: inout Set<String>,
        allNodeKeys:  inout Set<String>,
        extendedMeta: inout [String: CrossReferenceNodeMetadata],
        downloadedVolumeIds: Set<String>
    ) throws -> [CrossReferenceEdge] {
        let parts = nodeKey.split(separator: "/", maxSplits: 1).map(String.init)
        guard parts.count == 2 else { return [] }
        let vol = parts[0], doc = parts[1]

        let nodeIn  = try inboundEdges(forDocumentId: doc, volumeId: vol)
        let nodeOut = try outboundEdges(forDocumentId: doc, volumeId: vol)
        var newEdges: [CrossReferenceEdge] = []

        for edge in nodeIn + nodeOut {
            let ek = Self.edgeKey(edge)
            guard !seenEdgeKeys.contains(ek) else { continue }
            seenEdgeKeys.insert(ek)
            newEdges.append(edge)

            // Ensure metadata exists for all endpoints of the new edge.
            for nk in ["\(edge.sourceVolumeId)/\(edge.sourceDocumentId)",
                       "\(edge.targetVolumeId)/\(edge.targetDocumentId)"]
            where !allNodeKeys.contains(nk) {
                allNodeKeys.insert(nk)
                let np = nk.split(separator: "/", maxSplits: 1).map(String.init)
                guard np.count == 2 else { continue }
                // Thrown, as for the first circle of nodes (L210): a document whose row couldn't be read was drawn as one
                // that isn't on the device, by its volume's name and span.
                extendedMeta[nk] = try endpointMetadata(volumeId: np[0], documentId: np[1])
            }
        }
        return newEdges
    }

    /// Stable string key for deduplicating edges.
    private static func edgeKey(_ edge: CrossReferenceEdge) -> String {
        "\(edge.sourceVolumeId)/\(edge.sourceDocumentId)->\(edge.targetVolumeId)/\(edge.targetDocumentId)"
    }

    /// Returns the document header text for a batch of `(volumeId, documentId)` pairs,
    /// queried from the `document_cache` table.
    ///
    /// **A key is omitted when there is no header to give** — either no row (the volume is not
    /// indexed) or a row whose header is empty. It never returns `""`.
    ///
    /// That second half is the fix for a defect this method caused at six call sites. A document
    /// with no `<head>` is stored with `header = ''`, because `IndexingPipeline.extractHeader`
    /// returns `""` rather than nil and the column is `TEXT NOT NULL`. The method used to hand that
    /// back as a present, empty value, so every caller writing `headers[key] ?? documentId` — the
    /// idiom at all six — got `""` instead of the fallback and **rendered a blank row**. Measured
    /// on a full index: 8,474 of 316,839 documents (2.7%), almost all editorial notes.
    /// `CollectionEntryInspector` was the only site that had hand-written `!header.isEmpty`.
    ///
    /// **That population measured the parser, not the corpus** (#1372). Every one of the 8,467
    /// editorial notes prints a `<head>`; the parser wraps a note's children in one
    /// `.editorialNote` node and `extractHeader` did not read through it. From index v55 it does,
    /// and **7 documents in the corpus are headerless** — none of them notes. The omission below
    /// still matters for those seven and for any index not yet rebuilt.
    ///
    /// Omitting is the right shape rather than a convenience: this method answers *what is this
    /// document called*, and a headerless document has no answer. **Membership is a different
    /// question and has its own answers** — ``indexedDocumentKeys(for:)``, or key presence in
    /// ``documentTitleFacts(for:)`` — which no caller may now substitute this one for. Verified
    /// before the change: not one call site read `.keys` or `.contains` on this dictionary; all
    /// seven look up by key. `CrossReferenceAnalyticsView` asked both questions separately, which
    /// is what made the split safe; since #1372 it asks both of `documentTitleFacts` in one query.
    /// **Batched, one query per (volume, chunk) rather than one per key.** The per-key loop this
    /// replaces cost N round-trips and N `LEFT JOIN`s onto `document_dates` for a column it never
    /// read — `fetchMetadata` selects five columns and joins; a header lookup needs one column and
    /// no join. `ResearchView.loadHeaders` passes its whole selection here, so N grew with the
    /// reader's library.
    ///
    /// Grouped by volume so the predicate is `volume_id = ? AND document_id IN (…)`, which uses
    /// `document_cache`'s `PRIMARY KEY (volume_id, document_id)` from its leading column. A
    /// row-value `IN (VALUES …)` would express the composite key directly but does not plan as
    /// reliably across the SQLite versions this app ships against.
    public func documentHeaders(
        for keys: [(volumeId: String, documentId: String)]
    ) throws -> [String: String] {
        var result: [String: String] = [:]
        try forEachDocumentChunk(keys) { volumeId, documentIds in
            // `header IS NOT NULL` mirrors the `if let header = meta.header` this replaced. The
            // column is declared NOT NULL, so it is a no-op against today's rows — it is here so
            // the batched path cannot admit a key the per-key path would have skipped.
            // `header <> ''` is the guard; `IS NOT NULL` is belt-and-braces, since the column is
            // declared NOT NULL and a mutation removing it is equivalent against today's schema.
            let sql = """
                SELECT document_id, header FROM document_cache
                 WHERE volume_id = ? AND header IS NOT NULL AND header <> ''
                   AND document_id IN (\(Self.placeholders(documentIds.count)))
                """
            let stmt = try prepare(sql)
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_CR)
            for (i, doc) in documentIds.enumerated() {
                sqlite3_bind_text(stmt, Int32(i + 2), doc, -1, SQLITE_TRANSIENT_CR)
            }
            while try step(stmt) {
                guard let doc = columnString(stmt, 0), let header = columnString(stmt, 1) else { continue }
                result["\(volumeId)/\(doc)"] = header
            }
        }
        return result
    }

    /// Returns the subset of `keys` present in `document_cache` — the documents actually indexed
    /// locally, regardless of whether they carry a `<head>`. Membership here is the true "is this
    /// document indexed?" signal, distinct from a citation into an un-downloaded volume (#278).
    /// Keyed `"volumeId/documentId"`.
    ///
    /// **It answers membership, and the distinction from ``documentHeaders(for:)`` is real.** Key
    /// presence in ``documentTitleFacts(for:)`` is the same signal, and since #1372 that is what
    /// Cross-Reference Analytics reads, so this method has no production caller; it stays as the
    /// membership primitive its tests pin, for a caller that needs membership and nothing else. An
    /// earlier comment here claimed a headerless editorial note "has a nil header", implying
    /// `documentHeaders` already omitted it; it did not — `extractHeader` returns `""`, the column
    /// is `TEXT NOT NULL`, and `sqlite3_column_text` returns non-NULL for a zero-length value, so
    /// such a document came back mapped to `""` and the two methods agreed on membership exactly.
    ///
    /// `documentHeaders` now omits empty headers, so they genuinely differ: a headerless indexed
    /// document is **absent** there and **present** here. That is the point — a caller asking
    /// "is this downloaded?" must call this, and a caller asking "what is it called?" must accept
    /// that the answer can be missing.
    public func indexedDocumentKeys(
        for keys: [(volumeId: String, documentId: String)]
    ) throws -> Set<String> {
        var result: Set<String> = []
        try forEachDocumentChunk(keys) { volumeId, documentIds in
            // No `header` predicate, deliberately — this is the membership question, and the doc
            // comment above draws the distinction that makes it different from `documentHeaders`.
            let sql = """
                SELECT document_id FROM document_cache
                 WHERE volume_id = ? AND document_id IN (\(Self.placeholders(documentIds.count)))
                """
            let stmt = try prepare(sql)
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_CR)
            for (i, doc) in documentIds.enumerated() {
                sqlite3_bind_text(stmt, Int32(i + 2), doc, -1, SQLITE_TRANSIENT_CR)
            }
            while try step(stmt) {
                if let doc = columnString(stmt, 0) { result.insert("\(volumeId)/\(doc)") }
            }
        }
        return result
    }

    /// What a display title needs about one document, when the header alone is not enough: the
    /// kit's `DocumentDisplayTitle.Facts`, beside the rule that reads it, since FRUS Explorer Light's
    /// lists name documents by that rule too.
    public typealias DocumentTitleFacts = DocumentDisplayTitle.Facts

    /// Returns everything a display title needs for a batch of keys, in one query per volume.
    ///
    /// ``documentHeaders(for:)`` remains the answer when a caller only wants the printed head.
    /// This exists because the six sites that render a document's name were falling back to a raw
    /// document id for the 8,467 headerless editorial notes on a full index — accurate but not
    /// useful, since `d304` names the record rather than describing it. Every one of those notes
    /// carries a `document_number`, so a caller can render *Editorial Note 304* instead.
    ///
    /// **Those notes were headerless only in the index** (#1372): all 8,467 print a head, and
    /// from index v55 `extractHeader` stores it — *245. Editorial Note*, or one of 825 real titles
    /// such as *Memorandum by Prime Minister Churchill*. On a current index `header` is therefore
    /// non-nil for every note. It is not always a name: about 2,676 notes print only *Editorial
    /// Note* or a variant, which `DocumentDisplayTitle` still numbers.
    ///
    /// Keys with no row are omitted, as everywhere else in this file — so **a key's presence is
    /// the membership signal**: present exactly when the document is in `document_cache`, whatever
    /// its header. Cross-Reference Analytics relies on that (#1372).
    public func documentTitleFacts(
        for keys: [(volumeId: String, documentId: String)]
    ) throws -> [String: DocumentTitleFacts] {
        var result: [String: DocumentTitleFacts] = [:]
        try forEachDocumentChunk(keys) { volumeId, documentIds in
            let sql = """
                SELECT document_id, header, document_number, is_editorial_note
                  FROM document_cache
                 WHERE volume_id = ? AND document_id IN (\(Self.placeholders(documentIds.count)))
                """
            let stmt = try prepare(sql)
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_CR)
            for (i, doc) in documentIds.enumerated() {
                sqlite3_bind_text(stmt, Int32(i + 2), doc, -1, SQLITE_TRANSIENT_CR)
            }
            while try step(stmt) {
                guard let doc = columnString(stmt, 0) else { continue }
                // Empty is nil here, matching `documentHeaders`. The whole point of this type is
                // that the caller has something to say when it IS nil.
                let head = columnString(stmt, 1).flatMap { $0.isEmpty ? nil : $0 }
                let number = columnString(stmt, 2).flatMap { $0.isEmpty ? nil : $0 }
                result["\(volumeId)/\(doc)"] = DocumentTitleFacts(
                    header: head,
                    documentNumber: number,
                    isEditorialNote: sqlite3_column_int(stmt, 3) != 0)
            }
        }
        return result
    }

    // MARK: - Batched-lookup plumbing

    /// How many document ids ride in one `IN (…)` list.
    ///
    /// **The bind limit is NOT the reason, and an earlier draft of this comment said it was.** That
    /// draft invoked SQLite's historical 999-variable ceiling; the app's deployment target is
    /// iOS/macOS **26.0** (`project.yml`), whose system SQLite is 3.51 and reports
    /// `SQLITE_LIMIT_VARIABLE_NUMBER` of **500,000** (measured). SQLite raised the default to
    /// 32,766 in 3.32, years below this floor, so no supported OS can hit 999. The compatibility
    /// argument is dead and is recorded here so it is not reintroduced.
    ///
    /// What the chunk still buys is a ceiling on statement size for a caller that passes an
    /// unbounded set — the largest today is `ResearchView.loadHeaders` with the whole selection.
    /// It is defensive rather than required, it costs three queries instead of one for a
    /// 950-document volume, and it keeps the query plan uniform. Kept on those terms only.
    private static let documentChunkSize = 400

    /// Groups `keys` by volume, chunks each volume's document ids, and runs `body` per chunk.
    ///
    /// Grouping is what lets the predicate use the primary key's leading column; chunking is what
    /// keeps the bind count bounded. Duplicate keys collapse here, which is a deliberate change
    /// from the per-key loop: it queried a repeated key twice and wrote the same answer twice.
    /// An empty `keys` array runs no query at all.
    private func forEachDocumentChunk(
        _ keys: [(volumeId: String, documentId: String)],
        _ body: (String, [String]) throws -> Void
    ) rethrows {
        for (volumeId, documentIds) in Self.documentChunks(keys) {
            try body(volumeId, documentIds)
        }
    }

    /// The partition itself, separated so a test can drive it.
    ///
    /// **It has to be reachable directly, because a test that goes through SQLite cannot prove the
    /// partition.** Every supported OS permits 500,000 binds, so a 950-bind statement succeeds
    /// whether or not the ids were chunked — measured: raising `documentChunkSize` past the input
    /// size left the round-trip test green. The grouping and de-duplication are the parts that
    /// change results, so they are asserted where they are decided rather than inferred from a
    /// query that would have worked either way.
    static func documentChunks(
        _ keys: [(volumeId: String, documentId: String)]
    ) -> [(volumeId: String, documentIds: [String])] {
        var byVolume: [String: [String]] = [:]
        var order: [String] = []
        var seen: Set<String> = []
        for (vol, doc) in keys where seen.insert("\(vol)/\(doc)").inserted {
            if byVolume[vol] == nil { order.append(vol) }
            byVolume[vol, default: []].append(doc)
        }
        var out: [(volumeId: String, documentIds: [String])] = []
        for volumeId in order {
            let ids = byVolume[volumeId] ?? []
            for start in stride(from: 0, to: ids.count, by: documentChunkSize) {
                out.append((volumeId, Array(ids[start..<min(start + documentChunkSize, ids.count)])))
            }
        }
        return out
    }

    /// `"?, ?, ?"` for an `IN (…)` list of `count` binds.
    private static func placeholders(_ count: Int) -> String {
        Array(repeating: "?", count: count).joined(separator: ", ")
    }

    /// Returns every `(volumeId, documentId, userTagIds)` tuple where `document_cache`
    /// has at least one user tag stored in the `user_tag_ids` column.
    ///
    /// Used by `FRUSExplorerApp`'s research plumbing to build the directly-tagged-documents source,
    /// (documented as `ResearchView` until 2026-08-15, which no longer references it),
    /// independently of whether those documents also have `ResearchNote` records in
    /// SwiftData. This keeps user tags and research notes as separate annotation types.
    public func documentsWithUserTags() throws -> [(volumeId: String, documentId: String, userTagIds: [UUID])] {
        let sql = """
            SELECT volume_id, document_id, user_tag_ids
            FROM document_cache
            WHERE user_tag_ids IS NOT NULL AND LENGTH(TRIM(user_tag_ids)) > 0
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        var result: [(volumeId: String, documentId: String, userTagIds: [UUID])] = []
        while try step(stmt) {
            let vol = columnString(stmt, 0) ?? ""
            let doc = columnString(stmt, 1) ?? ""
            let raw = columnString(stmt, 2) ?? ""
            let ids = raw.split(separator: " ").compactMap { UUID(uuidString: String($0)) }
            if !ids.isEmpty {
                result.append((volumeId: vol, documentId: doc, userTagIds: ids))
            }
        }
        return result
    }

    /// The bundled corpus-wide citation index, or `nil` when it failed to load — in which case
    /// the graph falls back to the local table alone, which is what shipped before #262.
    ///
    /// Read through a property, each time a graph is built, from what the initialiser was given: the
    /// app's `ResolvedEdgeIndexStore.shared`, or a host's own copy.
    var resolvedEdgeIndex: ResolvedEdgeIndex? { resolvedEdgeIndexProvider() }

    /// Returns all edges whose target is `(documentId, volumeId)`.
    public func inboundEdges(
        forDocumentId documentId: String,
        volumeId: String
    ) throws -> [CrossReferenceEdge] {
        // NULL target_volume_id means "same volume as source", so normalise using COALESCE.
        let sql = """
            SELECT source_volume_id, source_document_id,
                   COALESCE(target_volume_id, source_volume_id) AS resolved_target_volume,
                   target_document_id,
                   reference_type, context
            FROM cross_references
            WHERE target_document_id = ?
              AND COALESCE(target_volume_id, source_volume_id) = ?
              AND is_broken = 0
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, documentId, -1, SQLITE_TRANSIENT_CR)
        sqlite3_bind_text(stmt, 2, volumeId,   -1, SQLITE_TRANSIENT_CR)
        return try collectEdges(stmt)
    }

    /// Whether a row names a document at all (#1613, index version 66): a reference to a whole
    /// volume is stored with the volume as `target_volume_id` and an empty `target_document_id`.
    /// The volume-to-volume queries count such a row, and it is no edge of any document, so every
    /// query that lists or counts a document's own edges asks this. (Unaliased: the queries that
    /// alias the table ask through ``documentTargetPredicate``.)
    static let namesADocumentPredicate = "target_document_id != ''"

    /// Returns all edges whose source is `(documentId, volumeId)` and whose target is a document:
    /// a reference to a whole volume is not one (``namesADocumentPredicate``).
    public func outboundEdges(
        forDocumentId documentId: String,
        volumeId: String
    ) throws -> [CrossReferenceEdge] {
        let sql = """
            SELECT source_volume_id, source_document_id,
                   COALESCE(target_volume_id, source_volume_id) AS resolved_target_volume,
                   target_document_id,
                   reference_type, context
            FROM cross_references
            WHERE source_document_id = ?
              AND source_volume_id = ?
              AND is_broken = 0
              AND \(Self.namesADocumentPredicate)
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, documentId, -1, SQLITE_TRANSIENT_CR)
        sqlite3_bind_text(stmt, 2, volumeId,   -1, SQLITE_TRANSIENT_CR)
        return try collectEdges(stmt)
    }

    /// The references `documents` make, each as the index resolved it (L51; decision 190): every row of theirs that
    /// names a document or a page, with the page a page pass resolved and how it chose (`cited_page_id`,
    /// `page_resolution`), the rows the corpus validation marked broken and the references to a whole volume left out, as
    /// ``outboundEdges(forDocumentId:volumeId:)`` leaves them. Rows come in the order the index stored them, a volume's
    /// documents at a time.
    ///
    /// A reference that leaves its page open (``CitedReference/openPage``: a page several documents share whose note
    /// names none of them, or a page the index left on its page) carries what that page names
    /// (``CitedReference/pageDocuments``): from the device's page index where it holds the volume, by the rule the index
    /// resolved the page by (`PageSpanResolver.documents(onPage:in:)`), else from the bundled page map, which lists the
    /// pages of other volumes that a single-page reference cites. Each volume's page rows are read once.
    ///
    /// A collection's *Documents Cited, Not Included* reads them for its documents, and its *See also* line for each.
    ///
    /// - Parameter documents: The citing documents, in any order; a repeat is read once.
    /// - Returns: Their references.
    public func citedReferences(
        forDocuments documents: [(volumeId: String, documentId: String)]
    ) throws -> [CitedReference] {
        var references: [CitedReference] = []
        try forEachDocumentChunk(documents) { volumeId, documentIds in
            let sql = """
                SELECT source_volume_id, source_document_id,
                       COALESCE(target_volume_id, source_volume_id), target_document_id,
                       cited_page_id, page_resolution
                FROM cross_references
                WHERE source_volume_id = ?
                  AND source_document_id IN (\(Self.placeholders(documentIds.count)))
                  AND is_broken = 0
                  AND \(Self.namesADocumentPredicate)
                ORDER BY id
                """
            let stmt = try prepare(sql)
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_CR)
            for (offset, documentId) in documentIds.enumerated() {
                sqlite3_bind_text(stmt, Int32(offset + 2), documentId, -1, SQLITE_TRANSIENT_CR)
            }
            while try step(stmt) {
                references.append(CitedReference(
                    sourceVolumeId: columnString(stmt, 0) ?? "",
                    sourceDocumentId: columnString(stmt, 1) ?? "",
                    targetVolumeId: columnString(stmt, 2) ?? "",
                    targetDocumentId: columnString(stmt, 3) ?? "",
                    citedPageId: columnString(stmt, 4),
                    pageResolution: columnString(stmt, 5).flatMap(PageSpanResolver.PageResolution.init(rawValue:))))
            }
        }
        // What each open page names, a volume's page rows read once.
        var openPages: [String: Set<Int>] = [:]
        for reference in references {
            if let page = reference.openPage { openPages[reference.targetVolumeId, default: []].insert(page) }
        }
        var named: [String: [Int: CitedPageMap.Entry]] = [:]
        for (volumeId, pages) in openPages {
            let held = try documentPages(ofVolume: volumeId)
            for page in pages {
                if !held.isEmpty {
                    if let claimants = PageSpanResolver.documents(onPage: page, in: held) {
                        named[volumeId, default: [:]][page] = CitedPageMap.Entry(
                            claim: claimants.claim, documentIds: claimants.documents.map(\.documentId))
                    }
                } else if let entry = citedPageMap?.entry(volumeId: volumeId, page: page) {
                    named[volumeId, default: [:]][page] = entry
                }
            }
        }
        return references.map { reference in
            var reference = reference
            reference.pageDocuments = reference.openPage.flatMap { named[reference.targetVolumeId]?[$0] }
            return reference
        }
    }

    /// Every document of `volumeId` with an arabic page recorded, in source order, from the device's page index: the
    /// rows `PageRangeStore` and the indexer's page pass read (`PageSpanResolver.arabicPageRowsSQL`). Empty where the
    /// device does not hold the volume.
    private func documentPages(ofVolume volumeId: String) throws -> [PageSpanResolver.DocumentPages] {
        let stmt = try prepare(PageSpanResolver.arabicPageRowsSQL)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_CR)
        var rows: [(documentId: String, isStart: Bool, pageInt: Int)] = []
        while try step(stmt) {
            guard let documentId = columnString(stmt, 0) else { continue }
            rows.append((documentId, sqlite3_column_int(stmt, 1) != 0, Int(sqlite3_column_int64(stmt, 2))))
        }
        return PageSpanResolver.documentPages(fromRows: rows)
    }

    /// Returns the documents directly cited by, or citing, the anchor — the cross-reference
    /// generator's bounded candidate set for the #308 find-related feature.
    ///
    /// Unions both directions of the anchor's ego edges and groups by the *other* endpoint with its
    /// citation multiplicity. The outbound direction applies the shared `documentTargetPredicate`
    /// (drops page / footnote / index / chapter / appendix / bare-volume / URL anchors that also live
    /// in `target_document_id`); the inbound direction needs no such filter because a citation's
    /// *source* is always a real document. The `JOIN document_cache` is an INNER join — like the
    /// archival-neighbour paths — so only indexed (navigable) candidates surface. `is_broken = 0`
    /// throughout. Cost is `O(ego edges)`: two index-keyed ego scans (`source`/`target_document_id`),
    /// never a corpus scan.
    ///
    /// - Parameters:
    ///   - documentId: The anchor document id.
    ///   - volumeId: The anchor volume id.
    ///   - scopeVolumeIds: Restrict candidates to these volumes (`nil` / empty = all indexed).
    ///   - limit: Maximum candidates, ordered by citation multiplicity (descending) then key.
    /// - Returns: The candidate documents with their citation counts, the anchor itself excluded.
    public func relatedByCitation(
        forDocumentId documentId: String,
        volumeId: String,
        scopeVolumeIds: Set<String>? = nil,
        limit: Int
    ) throws -> [RelatedCitationCandidate] {
        // Sort the scope ids for a deterministic bind order.
        let scopeIds = scopeVolumeIds.map { Array($0).sorted() } ?? []
        let scopeClause = scopeIds.isEmpty
            ? ""
            : "AND i.cand_vol IN (\(scopeIds.map { _ in "?" }.joined(separator: ", ")))"
        let sql = """
            WITH incident(cand_vol, cand_doc) AS (
                SELECT COALESCE(cr.target_volume_id, cr.source_volume_id), cr.target_document_id
                FROM cross_references cr
                WHERE cr.source_document_id = ? AND cr.source_volume_id = ?
                  AND cr.is_broken = 0
                  AND \(Self.documentTargetPredicate)
                UNION ALL
                SELECT cr.source_volume_id, cr.source_document_id
                FROM cross_references cr
                WHERE cr.target_document_id = ?
                  AND COALESCE(cr.target_volume_id, cr.source_volume_id) = ?
                  AND cr.is_broken = 0
            )
            SELECT i.cand_vol, i.cand_doc, COUNT(*) AS citation_count,
                   dc.header, dc.dateline, dc.document_number, dc.is_editorial_note
            FROM incident i
            JOIN document_cache dc ON dc.volume_id = i.cand_vol AND dc.document_id = i.cand_doc
            WHERE NOT (i.cand_vol = ? AND i.cand_doc = ?)
              \(scopeClause)
            GROUP BY i.cand_vol, i.cand_doc
            ORDER BY citation_count DESC, i.cand_vol, i.cand_doc
            LIMIT ?
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        var col: Int32 = 1
        sqlite3_bind_text(stmt, col, documentId, -1, SQLITE_TRANSIENT_CR); col += 1 // outbound source_document_id
        sqlite3_bind_text(stmt, col, volumeId,   -1, SQLITE_TRANSIENT_CR); col += 1 // outbound source_volume_id
        sqlite3_bind_text(stmt, col, documentId, -1, SQLITE_TRANSIENT_CR); col += 1 // inbound target_document_id
        sqlite3_bind_text(stmt, col, volumeId,   -1, SQLITE_TRANSIENT_CR); col += 1 // inbound resolved target volume
        sqlite3_bind_text(stmt, col, volumeId,   -1, SQLITE_TRANSIENT_CR); col += 1 // exclude anchor volume
        sqlite3_bind_text(stmt, col, documentId, -1, SQLITE_TRANSIENT_CR); col += 1 // exclude anchor document
        for vid in scopeIds {
            sqlite3_bind_text(stmt, col, vid, -1, SQLITE_TRANSIENT_CR); col += 1
        }
        sqlite3_bind_int(stmt, col, Int32(max(0, limit)))

        var results: [RelatedCitationCandidate] = []
        while try step(stmt) {
            results.append(RelatedCitationCandidate(
                volumeId:        columnString(stmt, 0) ?? "",
                documentId:      columnString(stmt, 1) ?? "",
                header:          columnString(stmt, 3) ?? "",
                dateline:        columnString(stmt, 4),
                documentNumber:  columnString(stmt, 5),
                isEditorialNote: sqlite3_column_int(stmt, 6) != 0,
                citationCount:   Int(sqlite3_column_int(stmt, 2))))
        }
        return results
    }

    // MARK: - Archival provenance queries

    /// Returns the lot file citation for a document, if one was recorded during indexing.
    ///
    /// Queries `document_sources` for the `lot_file` and `repository` fields stored by
    /// `IndexingPipeline.storeIndexData()`. Returns `nil` when the document has not been
    /// indexed, has no recognizable source note, or has a source note that doesn't include
    /// a lot file number (e.g. decimal-file era notes, "previously published" citations).
    public func lotFileCitation(
        forVolumeId volumeId: String,
        documentId: String
    ) throws -> (repository: String?, lotFile: String, recordGroup: String?)? {
        let sql = """
            SELECT repository, lot_file, record_group
            FROM document_sources
            WHERE volume_id = ? AND document_id = ? AND lot_file IS NOT NULL
            LIMIT 1
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId,   -1, SQLITE_TRANSIENT_CR)
        sqlite3_bind_text(stmt, 2, documentId, -1, SQLITE_TRANSIENT_CR)
        guard try step(stmt),
              let lot = columnString(stmt, 1), !lot.isEmpty else { return nil }
        return (
            repository:   columnString(stmt, 0),
            lotFile:      lot,
            recordGroup:  columnString(stmt, 2)
        )
    }

    /// Returns all distinct FRUS documents that share the same archival lot file as the
    /// given document. Documents are ordered by volume then document ID.
    ///
    /// This enables "archival discovery" — finding other FRUS documents drawn from the
    /// same box or series without following editorial cross-references. Results exclude
    /// the querying document itself.
    ///
    /// - Parameters:
    ///   - lotFile: The lot file number to search for (e.g. `"64 D 199"`).
    ///   - excludingVolumeId: Volume ID to exclude the querying document.
    ///   - excludingDocumentId: Document ID to exclude.
    /// - Returns: Array of `(volumeId, documentId, repository, header)` tuples.
    ///   `header` comes from `document_cache` and may be nil for unindexed docs.
    public func documentsFromSameLotFile(
        lotFile: String,
        excludingVolumeId: String,
        excludingDocumentId: String
    ) throws -> [(volumeId: String, documentId: String, repository: String?, header: String?)] {
        let sql = """
            SELECT ds.volume_id, ds.document_id, ds.repository, dc.header
            FROM document_sources ds
            LEFT JOIN document_cache dc
                   ON dc.volume_id = ds.volume_id AND dc.document_id = ds.document_id
            WHERE ds.lot_file = ?
              AND NOT (ds.volume_id = ? AND ds.document_id = ?)
            ORDER BY ds.volume_id, ds.document_id
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, lotFile,             -1, SQLITE_TRANSIENT_CR)
        sqlite3_bind_text(stmt, 2, excludingVolumeId,   -1, SQLITE_TRANSIENT_CR)
        sqlite3_bind_text(stmt, 3, excludingDocumentId, -1, SQLITE_TRANSIENT_CR)
        var results: [(volumeId: String, documentId: String, repository: String?, header: String?)] = []
        while try step(stmt) {
            results.append((
                volumeId:   columnString(stmt, 0) ?? "",
                documentId: columnString(stmt, 1) ?? "",
                repository: columnString(stmt, 2),
                header:     columnString(stmt, 3)
            ))
        }
        return results
    }

    /// Returns cross-volume reference counts, aggregated by (sourceVolumeId, targetVolumeId).
    ///
    /// Only cross-volume edges are returned — same-volume references (stored with NULL
    /// `target_volume_id`) are excluded. Results are sorted by count descending.
    ///
    /// - Parameter limitToVolumeIds: When non-nil, only edges where BOTH the source and
    ///   target volume are in this set are returned. Pass the volume IDs of a single
    ///   subseries to scope the graph to that subseries rather than the entire corpus.
    ///   `nil` returns all cross-volume connections (corpus-wide).
    ///
    /// Used by **Cross-Reference Analytics' volume heat matrix**, and by nothing else in the app.
    ///
    /// This comment used to name `VolumeConnectionGraphView`, and had not been true since that
    /// view was redesigned onto `volumeEgoGraph`. It is corrected rather than deleted because the
    /// difference is load-bearing: the two surfaces reach volume-to-volume counts by **two
    /// different queries**, so anyone scoping work across them from this comment starts from a
    /// false map — which is exactly what the cross-reference integration assessment found (see
    /// `Planning/Cross-Platform-UI-Adversarial-Review/crossref-integration.md` §1, §3c, where
    /// reconciling the two is logged as its own task).
    public func volumeLevelConnections(limitToVolumeIds: [String]? = nil,
                                       yearRange: ClosedRange<Int>? = nil) throws -> [VolumeConnectionEdge] {
        // The heat matrix is a volume×volume adjacency, so `limitToVolumeIds` keeps its
        // both-endpoints contract (source AND target volume in the set). The year filter is
        // source-anchored like the other CA-6 queries (a single defensible edge date).
        var sql = """
            SELECT cr.source_volume_id, cr.target_volume_id, COUNT(*) AS ref_count
            FROM cross_references cr
            \(Self.sourceDateJoin(yearRange))
            WHERE cr.target_volume_id IS NOT NULL
              AND cr.target_volume_id != cr.source_volume_id
              AND cr.is_broken = 0
            """
        let datePredicate = Self.sourceDatePredicate(yearRange)
        if !datePredicate.isEmpty { sql += "\n  AND \(datePredicate)" }
        if let vids = limitToVolumeIds, !vids.isEmpty {
            let placeholders = vids.map { _ in "?" }.joined(separator: ", ")
            sql += "\n  AND cr.source_volume_id IN (\(placeholders))"
            sql += "\n  AND cr.target_volume_id IN (\(placeholders))"
        }
        sql += "\nGROUP BY cr.source_volume_id, cr.target_volume_id ORDER BY ref_count DESC"

        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }

        // The year params (if any) bind first; the volume-id double-bind follows, so its columns
        // shift right by 2 when a year range is active.
        var col = Self.bindDateRange(yearRange, to: stmt, from: 1)
        if let vids = limitToVolumeIds, !vids.isEmpty {
            // Bind the volume IDs twice — once for source_volume_id, once for target_volume_id.
            for vid in vids {
                sqlite3_bind_text(stmt, col, vid, -1, SQLITE_TRANSIENT_CR)
                col += 1
            }
            for vid in vids {
                sqlite3_bind_text(stmt, col, vid, -1, SQLITE_TRANSIENT_CR)
                col += 1
            }
        }

        var result: [VolumeConnectionEdge] = []
        while try step(stmt) {
            let src = columnString(stmt, 0) ?? ""
            let tgt = columnString(stmt, 1) ?? ""
            let cnt = Int(sqlite3_column_int64(stmt, 2))
            result.append(VolumeConnectionEdge(sourceVolumeId: src, targetVolumeId: tgt, count: cnt))
        }
        return result
    }

    /// Returns the ego graph for a single volume: all cross-volume inbound and outbound edges,
    /// aggregated by partner volume.
    ///
    /// - Inbound edges: other volumes whose documents contain `<ref target="volumeId#...">`.
    /// - Outbound edges: volumes that documents in `volumeId` reference.
    ///
    /// Same-volume references (NULL `target_volume_id`) and self-loop references are excluded.
    ///
    /// **An edition the catalogue leaves out counts as the later one it lists** (row L190): the twelve references to the first
    /// edition of 1977–1980, volume IX, count with the second's, on both sides, and the second edition's to the first, if it had
    /// any, would be the volume's own. Each of the twelve names the volume as a whole, so none is moved to a document it doesn't mean. A
    /// first edition this device has indexed, from a reader's own file, stays a volume of its own.
    public func volumeEgoGraph(forVolumeId volumeId: String) throws -> VolumeEgoGraph {
        let editions = try [volumeId] + listedEditions.filter { try $0.value == volumeId && !holdsDocuments(ofVolume: $0.key) }
            .map(\.key).sorted()
        var outbound: [VolumeConnectionEdge] = []
        for edge in try volumeOutboundConnectionEdges(forVolumeId: volumeId) {
            let target = try listedEdition(of: edge.targetVolumeId)
            guard target != volumeId else { continue }
            let known = outbound.firstIndex { $0.targetVolumeId == target }
            let count = edge.count + (known.map { outbound[$0].count } ?? 0)
            let joined = VolumeConnectionEdge(sourceVolumeId: volumeId, targetVolumeId: target, count: count)
            if let known { outbound[known] = joined } else { outbound.append(joined) }
        }
        return VolumeEgoGraph(centralVolumeId: volumeId,
                              inboundEdges: try volumeInboundConnectionEdges(forVolumeId: volumeId, editions: editions),
                              outboundEdges: outbound)
    }

    /// The edition a reference to `volumeId` counts with: a later one where the catalogue lists that alone and this device
    /// hasn't indexed `volumeId` itself, else `volumeId`.
    private func listedEdition(of volumeId: String) throws -> String {
        guard let listed = listedEditions[volumeId], try !holdsDocuments(ofVolume: volumeId) else { return volumeId }
        return listed
    }

    /// Whether this device has indexed `volumeId`.
    private func holdsDocuments(ofVolume volumeId: String) throws -> Bool {
        let stmt = try prepare("SELECT 1 FROM document_cache WHERE volume_id = ? LIMIT 1")
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_CR)
        return try step(stmt)
    }

    /// Each edition `volumeIds` leaves out for a later one it holds, with the latest it holds: an id that ends in `Ed2`, `Ed3`
    /// and so on, and whose stem isn't among them.
    ///
    /// Pure, so a test reads it over the bundled catalogue.
    nonisolated static func listedEditions(among volumeIds: Set<String>) -> [String: String] {
        var latest: [String: (edition: Int, volumeId: String)] = [:]
        for volumeId in volumeIds {
            guard let id = volumeId.wholeMatch(of: /(.+)Ed([0-9]+)/), let edition = Int(id.2) else { continue }
            let stem = String(id.1)
            guard !volumeIds.contains(stem), edition > latest[stem]?.edition ?? 0 else { continue }
            latest[stem] = (edition, volumeId)
        }
        return latest.mapValues(\.volumeId)
    }

    /// The volumes that cite `volumeId` or another of `editions`, which is `volumeId` and those that count with it.
    private func volumeInboundConnectionEdges(forVolumeId volumeId: String, editions: [String]) throws -> [VolumeConnectionEdge] {
        let sql = """
            SELECT source_volume_id, target_volume_id, COUNT(*) AS ref_count
            FROM cross_references
            WHERE target_volume_id IN (\(Self.placeholders(editions.count)))
              AND source_volume_id NOT IN (\(Self.placeholders(editions.count)))
              AND is_broken = 0
            GROUP BY source_volume_id
            ORDER BY ref_count DESC
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        for (index, edition) in (editions + editions).enumerated() {
            sqlite3_bind_text(stmt, Int32(index + 1), edition, -1, SQLITE_TRANSIENT_CR)
        }
        return try collectVolumeEdges(stmt).map {
            VolumeConnectionEdge(sourceVolumeId: $0.sourceVolumeId, targetVolumeId: volumeId, count: $0.count)
        }
    }

    private func volumeOutboundConnectionEdges(forVolumeId volumeId: String) throws -> [VolumeConnectionEdge] {
        let sql = """
            SELECT source_volume_id, target_volume_id, COUNT(*) AS ref_count
            FROM cross_references
            WHERE source_volume_id = ?
              AND target_volume_id IS NOT NULL
              AND target_volume_id != ?
              AND is_broken = 0
            GROUP BY target_volume_id
            ORDER BY ref_count DESC
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_CR)
        sqlite3_bind_text(stmt, 2, volumeId, -1, SQLITE_TRANSIENT_CR)
        return try collectVolumeEdges(stmt)
    }

    private func collectVolumeEdges(_ stmt: OpaquePointer) throws -> [VolumeConnectionEdge] {
        var edges: [VolumeConnectionEdge] = []
        while try step(stmt) {
            let src = columnString(stmt, 0) ?? ""
            let tgt = columnString(stmt, 1) ?? ""
            let cnt = Int(sqlite3_column_int64(stmt, 2))
            edges.append(VolumeConnectionEdge(sourceVolumeId: src, targetVolumeId: tgt, count: cnt))
        }
        return edges
    }

    /// Returns the total reference count (inbound + outbound) for each of `keys`,
    /// keyed by `"volumeId/documentId"`.
    ///
    /// Used by the graph renderer to scale node size with connectivity. Each key
    /// costs one indexed `COUNT(*)` query; callers pass the (small) node set of a
    /// single ego graph.
    public func connectionCounts(
        forKeys keys: [(volumeId: String, documentId: String)]
    ) throws -> [String: Int] {
        var result: [String: Int] = [:]
        for (vol, doc) in keys {
            result["\(vol)/\(doc)"] = try edgeCount(forDocumentId: doc, volumeId: vol)
        }
        return result
    }

    /// Returns the total number of inbound + outbound edges for the given document.
    public func edgeCount(
        forDocumentId documentId: String,
        volumeId: String
    ) throws -> Int {
        let sql = """
            SELECT COUNT(*) FROM cross_references
            WHERE is_broken = 0
              AND ((source_document_id = ? AND source_volume_id = ? AND \(Self.namesADocumentPredicate))
                OR (target_document_id = ? AND COALESCE(target_volume_id, source_volume_id) = ?))
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, documentId, -1, SQLITE_TRANSIENT_CR)
        sqlite3_bind_text(stmt, 2, volumeId,   -1, SQLITE_TRANSIENT_CR)
        sqlite3_bind_text(stmt, 3, documentId, -1, SQLITE_TRANSIENT_CR)
        sqlite3_bind_text(stmt, 4, volumeId,   -1, SQLITE_TRANSIENT_CR)
        guard try step(stmt) else { return 0 }
        return Int(sqlite3_column_int64(stmt, 0))
    }

    // MARK: - CA-6 statistical queries

    // MARK: - CA-6 Filter Helpers (year-range + volume scope, #189-B)

    /// Normalises an optional volume scope: `nil`/empty → `nil` (no filter), else deduplicated.
    /// A `nil` scope emits no SQL, so whole-corpus output is byte-for-byte unchanged.
    private static func normalizedScope(_ volumeIds: [String]?) -> [String]? {
        guard let ids = volumeIds, !ids.isEmpty else { return nil }
        return Array(Set(ids))
    }

    /// The `JOIN document_dates` clause binding each edge to its **source** document's date, or
    /// `""` when no year range is active. CA-6 filters are **source-anchored** (#189-B): the year
    /// and volume scope gate the *citing* document, so a heavily-cited target outside the slice
    /// still surfaces (the foundational documents a project leans on). Undated sources are
    /// dropped by this INNER JOIN.
    private static func sourceDateJoin(_ yearRange: ClosedRange<Int>?) -> String {
        yearRange == nil ? "" :
            "JOIN document_dates dds ON dds.volume_id = cr.source_volume_id AND dds.document_id = cr.source_document_id"
    }

    /// The bare WHERE predicate restricting the source document's `date_iso` year to `yearRange`
    /// (point-year on the start date, matching the Person/Corpus dashboards), or `""` when nil.
    private static func sourceDatePredicate(_ yearRange: ClosedRange<Int>?) -> String {
        yearRange == nil ? "" :
            "dds.date_iso IS NOT NULL AND length(dds.date_iso) >= 4 AND CAST(substr(dds.date_iso, 1, 4) AS INTEGER) BETWEEN ? AND ?"
    }

    /// Excludes the non-document citation-target forms that also live in `target_document_id` and
    /// would otherwise be crowned as "documents" in the ranking / histogram / PageRank (#209). Real
    /// documents and editorial notes are `d`/`en`-prefixed numbered ids; the anchor forms actually
    /// present in the corpus are (verified against real indexes, e.g. frus1952-54v10, where a
    /// footnote `d197fn2` had the top in-degree and index items outranked real documents):
    ///   - page / front-matter anchors — `pg_*` (roman pages `pg_III`, front matter `pg_fm12`, and
    ///     cross-volume `pg_*` fragments `resolvePageBasedCrossReferences` leaves unresolved),
    ///   - footnote anchors — any id containing `fn` (e.g. `d197fn2`),
    ///   - back-of-book index items (`in5`), chapter / appendix anchors (`ch3`, `app*`),
    ///   - bare volume ids (`frus…`) and URLs (`*://*`), which an index older than version 66 holds;
    ///   - and, from 66, the empty id a reference to a whole volume is stored with (#1613).
    ///
    /// A denylist (rather than a `d[0-9]*` allow-list) because document ids in the wild aren't
    /// strictly `d`+digits, and the store's own fixtures use bare stand-in ids. Applied to **every**
    /// degree/edge query so the in-degree ranking, degree histogram, and PageRank landmark list stay
    /// lockstep and never crown a non-document anchor as a "landmark document".
    private static let documentTargetPredicate = """
        cr.target_document_id NOT GLOB 'pg_*' \
        AND cr.target_document_id NOT GLOB '*fn*' \
        AND cr.target_document_id NOT GLOB 'in[0-9]*' \
        AND cr.target_document_id NOT GLOB 'ch[0-9]*' \
        AND cr.target_document_id NOT GLOB 'app*' \
        AND cr.target_document_id NOT GLOB 'frus*' \
        AND cr.target_document_id NOT GLOB '*://*' \
        AND cr.target_document_id != ''
        """

    /// Excludes cross-references the corpus validation dataset flags as unresolvable (#240B), so the
    /// degree rankings / edge lists / analytics never count a dead reference. Uses the `cr` alias the
    /// analytics queries assign.
    private static let brokenExclusionPredicate = "cr.is_broken = 0"

    /// The bare `<columnExpr> IN (?, …)` predicate for a normalised volume scope, or `""` when nil.
    private static func volumeScopePredicate(_ scope: [String]?, columnExpr: String) -> String {
        guard let scope, !scope.isEmpty else { return "" }
        let ph = scope.map { _ in "?" }.joined(separator: ", ")
        return "\(columnExpr) IN (\(ph))"
    }

    /// Assembles a `WHERE` clause from bare predicates, dropping the empty ones; `""` when none.
    private static func whereClause(_ predicates: [String]) -> String {
        let kept = predicates.filter { !$0.isEmpty }
        return kept.isEmpty ? "" : "WHERE " + kept.joined(separator: " AND ")
    }

    /// Binds the year range's `[lower, upper]` at `col` when active; returns the next free column.
    private static func bindDateRange(_ yearRange: ClosedRange<Int>?, to stmt: OpaquePointer?, from col: Int32) -> Int32 {
        guard let yearRange else { return col }
        sqlite3_bind_int64(stmt, col, Int64(yearRange.lowerBound))
        sqlite3_bind_int64(stmt, col + 1, Int64(yearRange.upperBound))
        return col + 2
    }

    /// Binds a normalised volume scope's ids as text starting at `col`; returns the next column.
    private static func bindVolumeScope(_ scope: [String]?, to stmt: OpaquePointer?, from col: Int32) -> Int32 {
        guard let scope, !scope.isEmpty else { return col }
        var c = col
        for vid in scope {
            sqlite3_bind_text(stmt, c, vid, -1, SQLITE_TRANSIENT_CR)
            c += 1
        }
        return c
    }

    /// The top-N documents by inbound citation count (in-degree), joined to their header.
    ///
    /// A NULL `target_volume_id` denotes a **same-volume** reference (the TEI `<ref>` used a
    /// bare `#…` fragment, so the target lives in the source's own volume — this includes the
    /// page references resolved at index time). Such edges are attributed to the node
    /// `(source_volume_id, target_document_id)` via `COALESCE(target_volume_id, source_volume_id)`
    /// — the same normalisation the ego-graph queries (`inboundEdges`/`outboundEdges`) already
    /// use — so within-volume citations count toward a document's in-degree instead of being
    /// dropped. Ranking is over the resolved node `(resolved_target_volume, target_document_id)`.
    ///
    /// - Parameters:
    ///   - limit: Maximum rows to return, ordered by in-degree descending.
    ///   - yearRange: When non-nil, count only citations whose **source** document is dated in
    ///     this year span (source-anchored, #189-B). `nil` counts every year.
    ///   - volumeIds: When non-empty, count only citations whose **source** volume is in this set.
    ///     `nil`/empty counts the whole corpus (byte-for-byte unchanged).
    /// - Returns: `(volumeId, documentId, inDegree, header)` — `header` from `document_cache`,
    ///   `nil` when the target is not in the cache (a not-yet-indexed cross-volume target, or a
    ///   non-document anchor such as an unresolved roman-numeral page reference).
    public func topDocumentsByInDegree(
        limit: Int,
        yearRange: ClosedRange<Int>? = nil,
        volumeIds: [String]? = nil
    ) throws -> [(volumeId: String, documentId: String, inDegree: Int, header: String?)] {
        let scope = Self.normalizedScope(volumeIds)
        let sql = """
            SELECT COALESCE(cr.target_volume_id, cr.source_volume_id) AS resolved_target_volume,
                   cr.target_document_id, COUNT(*) AS in_degree, dc.header
            FROM cross_references cr
            \(Self.sourceDateJoin(yearRange))
            LEFT JOIN document_cache dc
                   ON dc.volume_id = COALESCE(cr.target_volume_id, cr.source_volume_id)
                  AND dc.document_id = cr.target_document_id
            \(Self.whereClause([Self.documentTargetPredicate, Self.brokenExclusionPredicate,
                                Self.sourceDatePredicate(yearRange),
                                Self.volumeScopePredicate(scope, columnExpr: "cr.source_volume_id")]))
            GROUP BY resolved_target_volume, cr.target_document_id
            ORDER BY in_degree DESC, resolved_target_volume, cr.target_document_id
            LIMIT ?
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        var col = Self.bindDateRange(yearRange, to: stmt, from: 1)
        col = Self.bindVolumeScope(scope, to: stmt, from: col)
        sqlite3_bind_int(stmt, col, Int32(max(0, limit)))
        var result: [(volumeId: String, documentId: String, inDegree: Int, header: String?)] = []
        while try step(stmt) {
            result.append((
                volumeId:   columnString(stmt, 0) ?? "",
                documentId: columnString(stmt, 1) ?? "",
                inDegree:   Int(sqlite3_column_int64(stmt, 2)),
                header:     columnString(stmt, 3)
            ))
        }
        return result
    }

    /// The in-degree of every target document — one row per distinct resolved node
    /// `(COALESCE(target_volume_id, source_volume_id), target_document_id)`, giving its inbound
    /// citation count. Same-volume references (NULL target volume) are attributed to their
    /// source volume, matching `topDocumentsByInDegree`.
    ///
    /// The view buckets these per-document counts into a histogram with
    /// `CrossReferenceStats.degreeDistribution(_:)` (a pure, testable function) rather than
    /// bucketing in SQL, so the bucketing rule is unit-testable without a database.
    ///
    /// - Parameters:
    ///   - yearRange: When non-nil, count only edges whose source document is dated in this span
    ///     (source-anchored, matching `topDocumentsByInDegree` so the histograms stay lockstep).
    ///   - volumeIds: When non-empty, count only edges whose source volume is in this set.
    /// - Returns: The in-degree value for each target document (unordered).
    public func resolvedInDegrees(yearRange: ClosedRange<Int>? = nil, volumeIds: [String]? = nil) throws -> [Int] {
        let scope = Self.normalizedScope(volumeIds)
        let sql = """
            SELECT COUNT(*) AS in_degree
            FROM cross_references cr
            \(Self.sourceDateJoin(yearRange))
            \(Self.whereClause([Self.documentTargetPredicate, Self.brokenExclusionPredicate,
                                Self.sourceDatePredicate(yearRange),
                                Self.volumeScopePredicate(scope, columnExpr: "cr.source_volume_id")]))
            GROUP BY COALESCE(cr.target_volume_id, cr.source_volume_id), cr.target_document_id
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        let col = Self.bindDateRange(yearRange, to: stmt, from: 1)
        _ = Self.bindVolumeScope(scope, to: stmt, from: col)
        var result: [Int] = []
        while try step(stmt) {
            result.append(Int(sqlite3_column_int64(stmt, 0)))
        }
        return result
    }

    /// The number of unresolvable cross-references (`is_broken = 1`) emitted by source documents in
    /// the given scope — the count disclosed in the analytics footnote (#240B). Source-anchored like
    /// the degree queries so it moves in lockstep with the era/scope filters.
    ///
    /// - Parameters:
    ///   - yearRange: When non-nil, count only refs whose source document is dated in this span.
    ///   - volumeIds: When non-empty, count only refs whose source volume is in this set.
    /// - Returns: The count of excluded broken references.
    public func excludedBrokenCount(yearRange: ClosedRange<Int>? = nil, volumeIds: [String]? = nil) throws -> Int {
        try referenceCount(where: "cr.is_broken = 1", yearRange: yearRange, volumeIds: volumeIds)
    }

    /// The number of references that name no one document, which every document-level figure leaves out: those to a page
    /// the index could not place on a document, to a chapter or an appendix, and to a whole volume (row L176, the owner's
    /// answer 838). Counted by the figures' own rule for a document (``documentTargetPredicate``), with the ranking's join
    /// and scope, so together with the documents' references and ``excludedBrokenCount(yearRange:volumeIds:)`` it is every
    /// reference in the scope. Over the series at index version 81: 27,053 of 193,162, beside 166,075 and 34.
    ///
    /// - Parameters:
    ///   - yearRange: When non-nil, count only refs whose source document is dated in this span.
    ///   - volumeIds: When non-empty, count only refs whose source volume is in this set.
    /// - Returns: The count.
    public func referencesToNoDocumentCount(yearRange: ClosedRange<Int>? = nil, volumeIds: [String]? = nil) throws -> Int {
        try referenceCount(where: "NOT (\(Self.documentTargetPredicate)) AND \(Self.brokenExclusionPredicate)",
                           yearRange: yearRange, volumeIds: volumeIds)
    }

    /// How many references in the scope meet `condition`, a predicate over `cr`.
    private func referenceCount(where condition: String, yearRange: ClosedRange<Int>?, volumeIds: [String]?) throws -> Int {
        let scope = Self.normalizedScope(volumeIds)
        let sql = """
            SELECT COUNT(*)
            FROM cross_references cr
            \(Self.sourceDateJoin(yearRange))
            \(Self.whereClause([condition,
                                Self.sourceDatePredicate(yearRange),
                                Self.volumeScopePredicate(scope, columnExpr: "cr.source_volume_id")]))
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        let col = Self.bindDateRange(yearRange, to: stmt, from: 1)
        _ = Self.bindVolumeScope(scope, to: stmt, from: col)
        guard try step(stmt) else { return 0 }
        return Int(sqlite3_column_int64(stmt, 0))
    }

    /// The out-degree of every source document that emits at least one cross-reference —
    /// one row per distinct `(source_volume_id, source_document_id)` counting its outbound
    /// edges. Same-volume edges are included (they are attributed to the source volume in the
    /// in-degree query), so the in- and out-degree distributions are drawn from the same
    /// edge population.
    ///
    /// - Parameters:
    ///   - yearRange: When non-nil, count only edges whose source document is dated in this span.
    ///   - volumeIds: When non-empty, count only edges whose source volume is in this set.
    /// - Returns: The out-degree value for each such source document (unordered).
    public func resolvedOutDegrees(yearRange: ClosedRange<Int>? = nil, volumeIds: [String]? = nil) throws -> [Int] {
        let scope = Self.normalizedScope(volumeIds)
        let sql = """
            SELECT COUNT(*) AS out_degree
            FROM cross_references cr
            \(Self.sourceDateJoin(yearRange))
            \(Self.whereClause([Self.documentTargetPredicate, Self.brokenExclusionPredicate,
                                Self.sourceDatePredicate(yearRange),
                                Self.volumeScopePredicate(scope, columnExpr: "cr.source_volume_id")]))
            GROUP BY cr.source_volume_id, cr.source_document_id
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        let col = Self.bindDateRange(yearRange, to: stmt, from: 1)
        _ = Self.bindVolumeScope(scope, to: stmt, from: col)
        var result: [Int] = []
        while try step(stmt) {
            result.append(Int(sqlite3_column_int64(stmt, 0)))
        }
        return result
    }

    /// Every document-to-document citation edge, as `(source, target)` node keys.
    ///
    /// Same-volume references (NULL target volume) are attributed to the node
    /// `(source_volume_id, target_document_id)` via `COALESCE(target_volume_id, source_volume_id)`
    /// — the same node identity as `topDocumentsByInDegree` — so within-volume citations feed
    /// the offline `PageRank` power iteration rather than being dropped. The node set is the
    /// union of the sources and the resolved targets.
    ///
    /// Self-loops (`source == resolved target`) are excluded — a document citing itself carries
    /// no influence signal and would distort PageRank's dangling/mass handling.
    ///
    /// - Parameters:
    ///   - yearRange: When non-nil, keep only edges whose source document is dated in this span
    ///     (source-anchored). PageRank then runs over the sub-graph seen from the in-slice sources.
    ///   - volumeIds: When non-empty, keep only edges whose source volume is in this set.
    /// - Returns: One `(source, target)` pair per stored edge (with multiplicity — repeated
    ///   citations between the same pair appear repeatedly, so PageRank weights a heavily-cited
    ///   pair more, matching the heat matrix's `ref_count`).
    public func resolvedCitationEdges(yearRange: ClosedRange<Int>? = nil, volumeIds: [String]? = nil) throws -> [(source: DocumentNodeKey, target: DocumentNodeKey)] {
        let scope = Self.normalizedScope(volumeIds)
        // The self-loop exclusion is always present, so it leads the WHERE; the date/volume
        // predicates are AND-appended after it.
        let selfLoop = "NOT (COALESCE(cr.target_volume_id, cr.source_volume_id) = cr.source_volume_id AND cr.target_document_id = cr.source_document_id)"
        let sql = """
            SELECT cr.source_volume_id, cr.source_document_id,
                   COALESCE(cr.target_volume_id, cr.source_volume_id) AS resolved_target_volume,
                   cr.target_document_id
            FROM cross_references cr
            \(Self.sourceDateJoin(yearRange))
            \(Self.whereClause([selfLoop,
                                Self.documentTargetPredicate, Self.brokenExclusionPredicate,
                                Self.sourceDatePredicate(yearRange),
                                Self.volumeScopePredicate(scope, columnExpr: "cr.source_volume_id")]))
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        let col = Self.bindDateRange(yearRange, to: stmt, from: 1)
        _ = Self.bindVolumeScope(scope, to: stmt, from: col)
        var result: [(source: DocumentNodeKey, target: DocumentNodeKey)] = []
        while try step(stmt) {
            let src = DocumentNodeKey(volumeId: columnString(stmt, 0) ?? "",
                                      documentId: columnString(stmt, 1) ?? "")
            let tgt = DocumentNodeKey(volumeId: columnString(stmt, 2) ?? "",
                                      documentId: columnString(stmt, 3) ?? "")
            result.append((source: src, target: tgt))
        }
        return result
    }

    // MARK: - Private helpers

    private func fetchMetadata(
        volumeId: String,
        documentId: String
    ) throws -> CrossReferenceNodeMetadata? {
        let sql = """
            SELECT dc.document_number, dc.header, dc.dateline, dd.date_iso, dc.summary_text
            FROM document_cache dc
            LEFT JOIN document_dates dd
                   ON dd.volume_id = dc.volume_id AND dd.document_id = dc.document_id
            WHERE dc.volume_id = ? AND dc.document_id = ?
            LIMIT 1
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId,   -1, SQLITE_TRANSIENT_CR)
        sqlite3_bind_text(stmt, 2, documentId, -1, SQLITE_TRANSIENT_CR)
        guard try step(stmt) else { return nil }
        return CrossReferenceNodeMetadata(
            documentId: documentId,
            volumeId:   volumeId,
            documentNumber: columnString(stmt, 0),
            header:     columnString(stmt, 1),
            dateline:   columnString(stmt, 2),
            dateISO:    columnString(stmt, 3),
            summary:    columnString(stmt, 4)
        )
    }

    // MARK: - Nodes the device holds no row for (#1799)

    /// The bundled page map, or `nil` when it failed to load. Read through a property, as
    /// ``resolvedEdgeIndex`` is: the app's `CitedPageMapStore.shared`, or a host's own copy.
    var citedPageMap: CitedPageMap? { citedPageMapProvider() }

    /// A graph endpoint's metadata: its `document_cache` row where the device holds one, and
    /// otherwise a node dated by what the app does hold (#1799).
    ///
    /// Until #1799 such a node had no date and no title, and the timeline parked it in its Undated
    /// column. The Long Telegram (`frus1946v06` d475) cites 1943 vol. III, pp. 531–532 and
    /// 542–543 in its note 45, two ranges across documents that the index leaves on the volume as
    /// four pages, so the four nodes never reached the axis, which ran from the telegram to
    /// 1 April 1946.
    ///
    /// - Parameters:
    ///   - volumeId: The endpoint's volume.
    ///   - documentId: The endpoint's id: a document's, or a page's (`pg_N`).
    /// - Returns: The row, or the node ``undatedEndpoint(volumeId:documentId:pageSpan:map:volume:)``
    ///   makes; the page index is asked about a page, and a failed read of it dates nothing.
    private func endpointMetadata(volumeId: String, documentId: String) throws -> CrossReferenceNodeMetadata {
        if let row = try fetchMetadata(volumeId: volumeId, documentId: documentId) { return row }
        let span = Self.citedPage(in: documentId).flatMap { (try? pageDateSpan(volumeId: volumeId, page: $0)) ?? nil }
        return undatedEndpoint(volumeId: volumeId, documentId: documentId, pageSpan: span)
    }

    /// ``undatedEndpoint(volumeId:documentId:pageSpan:map:volume:)`` with this store's page map and
    /// catalogue.
    private func undatedEndpoint(volumeId: String, documentId: String,
                                 pageSpan: ClosedRange<String>?) -> CrossReferenceNodeMetadata {
        Self.undatedEndpoint(volumeId: volumeId, documentId: documentId, pageSpan: pageSpan,
                             map: citedPageMap, volume: volumesById[volumeId])
    }

    /// The days the documents on `page` of `volumeId` are dated, the first day of the earliest to
    /// the last day of the latest, from the device's page index.
    ///
    /// - Returns: The span, or `nil` when the volume is not indexed, the page names no document, or
    ///   none of the documents on it is dated.
    private func pageDateSpan(volumeId: String, page: Int) throws -> ClosedRange<String>? {
        let sql = """
            SELECT MIN(dd.date_iso), MAX(COALESCE(dd.date_iso_max, dd.date_iso))
            FROM page_ranges pr
            JOIN document_dates dd ON dd.volume_id = pr.volume_id AND dd.document_id = pr.document_id
            WHERE pr.volume_id = ? AND pr.page_number_type = 'arabic' AND pr.page_number_int = ?
              AND dd.date_iso IS NOT NULL AND dd.date_iso != ''
            """
        let stmt = try prepare(sql)
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, SQLITE_TRANSIENT_CR)
        sqlite3_bind_int64(stmt, 2, Int64(page))
        guard try step(stmt),
              let first = columnString(stmt, 0), let last = columnString(stmt, 1) else { return nil }
        return first...max(first, last)
    }

    /// The node of an endpoint the device holds no row for (#1799): dated by the nearest of three
    /// sources, and titled by its volume and page when it is a page.
    ///
    /// - A page (`pg_N`) is dated by the documents on it: from the device's page index
    ///   (`pageSpan`) when its volume is on the device, else from the page map's facts where the
    ///   map lists the page and the days of its documents.
    /// - A document of a volume not on the device is dated by its own day where the page map
    ///   carries one; the map carries the facts of the documents on the pages that name several.
    /// - Anything else is dated by its volume's span in the catalogue (``volumeSpan(_:)``), the
    ///   only date the app has for it, and the date label draws it as that span.
    ///
    /// The timeline places the node at the middle of its span (`CrossReferenceGraphDisplay.buildDateValues`).
    /// An endpoint none of the three dates stays undated: a volume outside the catalogue, side-loaded,
    /// with no page index for the page.
    ///
    /// Pure, so a test drives every branch without a database.
    ///
    /// - Parameters:
    ///   - volumeId: The endpoint's volume.
    ///   - documentId: The endpoint's id: a document's, or a page's.
    ///   - pageSpan: For a page, what the device's page index dates it by (``pageDateSpan``), or `nil`.
    ///   - map: The bundled page map, or `nil`.
    ///   - volume: The volume's catalogue entry, or `nil` when the catalogue has none.
    /// - Returns: The node's metadata, with no number, dateline or summary.
    nonisolated static func undatedEndpoint(volumeId: String, documentId: String,
                                            pageSpan: ClosedRange<String>?, map: CitedPageMap?,
                                            volume: VolumeManifestEntry?) -> CrossReferenceNodeMetadata {
        let page = citedPage(in: documentId)
        var span: ClosedRange<String>?
        var dating: CrossReferenceNodeMetadata.Dating?
        if page != nil, let pageSpan {
            (span, dating) = (pageSpan, .pageIndex)
        } else if let map {
            let ids = page.map { map.entry(volumeId: volumeId, page: $0)?.documentIds ?? [] } ?? [documentId]
            let days = map.facts(volumeId: volumeId, documentIds: ids).values.compactMap { facts -> String? in
                guard let day = facts.day, let year = day.year else { return nil }
                return String(format: "%04ld-%02ld-%02ld", year, day.month, day.day)
            }.sorted()
            if let first = days.first, let last = days.last { (span, dating) = (first...last, .pageMap) }
        }
        if span == nil, let volume, let volumeSpan = volumeSpan(volume) {
            (span, dating) = (volumeSpan, .volume)
        }
        return CrossReferenceNodeMetadata(
            documentId: documentId, volumeId: volumeId, documentNumber: nil,
            header: page.map { pageTitle(volumeId: volumeId, subseries: volume?.subseries, page: $0) }
                ?? romanPageTitle(volumeId: volumeId, subseries: volume?.subseries, documentId: documentId),
            dateline: nil,
            dateISO: span?.lowerBound,
            dateISOMax: span.flatMap { $0.upperBound == $0.lowerBound ? nil : $0.upperBound },
            dating: dating,
            citedPage: page)
    }

    /// The arabic page a node id names (`pg_531` → 531), or `nil` for any other id: a document, a
    /// roman or front-matter page (`pg_III`, `pg_fm12`).
    nonisolated static func citedPage(in documentId: String) -> Int? {
        guard documentId.hasPrefix("pg_") else { return nil }
        let digits = documentId.dropFirst(3)
        guard !digits.isEmpty, digits.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
        return Int(digits)
    }

    /// A volume's span in the catalogue, its first and last days (`yyyy-MM-dd`), or `nil` when the
    /// catalogue gives none. The catalogue writes each end as an instant at −05:00, and its first
    /// ten characters are the day: 1943 vol. III's `1942-05-30T00:00:00-05:00` and
    /// `1944-03-24T19:00:00-05:00` are 30 May 1942 and 24 March 1944.
    nonisolated static func volumeSpan(_ volume: VolumeManifestEntry) -> ClosedRange<String>? {
        guard let earliest = volume.dateRange.earliest.map({ String($0.prefix(10)) }),
              earliest.wholeMatch(of: /[0-9]{4}-[0-9]{2}-[0-9]{2}/) != nil else { return nil }
        let latest = volume.dateRange.latest.map { String($0.prefix(10)) }
            .flatMap { $0.wholeMatch(of: /[0-9]{4}-[0-9]{2}-[0-9]{2}/) != nil ? $0 : nil } ?? earliest
        return earliest...max(earliest, latest)
    }

    /// A page node's title, as a footnote cites the page: "1943, vol. III, p. 531".
    nonisolated static func pageTitle(volumeId: String, subseries: String?, page: Int) -> String {
        String(format: String(localized: "graph.node.pageTitle %@ %lld", defaultValue: "%1$@, p. %2$lld"),
               volumeCitation(volumeId: volumeId, subseries: subseries), Int64(page))
    }

    /// The title of a page of the front matter, by the numeral the volume prints on it, "1917, p. IX", or `nil` for any other id (row
    /// L209). Such a page went by its id, `pg_IX`: in a full index 117 references go to 79 of them.
    nonisolated static func romanPageTitle(volumeId: String, subseries: String?, documentId: String) -> String? {
        FRUSURLScheme.romanPage(ofAnchor: documentId.lowercased()).map { page in
            String(format: String(localized: "graph.node.pageTitle.roman %@ %@", defaultValue: "%1$@, p. %2$@"),
                   volumeCitation(volumeId: volumeId, subseries: subseries), PageLink.romanNumeral(page))
        }
    }

    /// A volume as a footnote names it, "1943, vol. III" or "1952–54, vol. II, pt. 1", where its id
    /// is its subseries and those tokens alone (`frus1943v03`, `frus1952-54v02p1`,
    /// `frus1969-76ve05p1`, `frus1864p1`, `frus1913`). Any other id reads as the tag the app's volume
    /// labels use (`frus1919Parisv01` → "1919 Paris v1", `frus1961-63v10-12mSupp` →
    /// "1961-63 v10–12 fiche"): a citation's form would drop what tells such a volume from the
    /// one beside it. With no catalogue entry, the id itself.
    nonisolated static func volumeCitation(volumeId: String, subseries: String?) -> String {
        guard let subseries else { return volumeId }
        let prefix = "frus" + subseries
        guard volumeId.hasPrefix(prefix),
              volumeId.dropFirst(prefix.count).wholeMatch(of: /(ve?[0-9]+)?(p[0-9]+)?/) != nil else {
            return VolumeLabels.distilledVolumeLabelParts(volumeId: volumeId, subseries: subseries,
                                                          title: "").tag
        }
        var text = subseries.replacingOccurrences(of: "-", with: "–")
        if let designation = CitationNumerals.volumeDesignation(inVolumeId: volumeId) {
            text = String(format: String(localized: "graph.node.volumeCitation %@ %@", defaultValue: "%1$@, vol. %2$@"),
                          text, designation.replacingOccurrences(of: "-", with: "–"))
        }
        if let part = CitationNumerals.partNumber(inVolumeId: volumeId) {
            text = String(format: String(localized: "graph.node.volumePart %@ %lld", defaultValue: "%1$@, pt. %2$lld"),
                          text, Int64(part))
        }
        return text
    }

    private func collectEdges(_ stmt: OpaquePointer) throws -> [CrossReferenceEdge] {
        var edges: [CrossReferenceEdge] = []
        while try step(stmt) {
            let srcVol  = columnString(stmt, 0) ?? ""
            let srcDoc  = columnString(stmt, 1) ?? ""
            let tgtVol  = columnString(stmt, 2) ?? ""
            let tgtDoc  = columnString(stmt, 3) ?? ""
            let refType = ReferenceType(rawValue: columnString(stmt, 4) ?? "") ?? .footnote
            let context = columnString(stmt, 5)
            edges.append(CrossReferenceEdge(
                sourceDocumentId: srcDoc,
                sourceVolumeId:   srcVol,
                targetDocumentId: tgtDoc,
                targetVolumeId:   tgtVol,
                context:          context,
                referenceType:    refType
            ))
        }
        return edges
    }

    private func prepare(_ sql: String) throws -> OpaquePointer {
        guard let db else { throw CrossReferenceError.databaseOpenFailed(message: "connection closed") }
        var stmt: OpaquePointer?
        let rc = sqlite3_prepare_v2(db, sql, -1, &stmt, nil)
        guard rc == SQLITE_OK, let s = stmt else {
            let msg = String(cString: sqlite3_errmsg(db))
            throw CrossReferenceError.queryFailed(message: msg)
        }
        return s
    }

    /// Steps `stmt` once: `true` for a row, `false` once the statement is done, and an error for
    /// any other result, so a read that cannot finish throws rather than returning the rows it read
    /// before it stopped (#2083). Until L114 each read looped while a step gave a row, and took any
    /// other result for the end: a file locked past the five-second wait, or a page that cannot be
    /// read, ended a batch read short, or empty, with no error. Every read in the store steps here,
    /// which `CrossReferenceStoreFailedStepTests` checks in this file's source.
    ///
    /// - Throws: `CrossReferenceError.queryFailed` with SQLite's own message.
    private func step(_ stmt: OpaquePointer) throws -> Bool {
        switch sqlite3_step(stmt) {
        case SQLITE_ROW:
            return true
        case SQLITE_DONE:
            return false
        default:
            let msg = db.map { String(cString: sqlite3_errmsg($0)) } ?? "connection closed"
            throw CrossReferenceError.queryFailed(message: msg)
        }
    }

    private func columnString(_ stmt: OpaquePointer, _ col: Int32) -> String? {
        guard let ptr = sqlite3_column_text(stmt, col) else { return nil }
        return String(cString: ptr)
    }
}

// MARK: - RelatedCitationSource

/// Related Documents' cross-reference generator's query is the store's own `relatedByCitation`
/// (FRUS Explorer Light, S23a, which declared this in the app's `RelatedDocumentsEngine+App.swift`
/// while the store was the app's).
extension CrossReferenceStore: RelatedCitationSource {}

// MARK: - SQLITE_TRANSIENT shim

private let SQLITE_TRANSIENT_CR = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

// MARK: - CrossReferenceError

public enum CrossReferenceError: Error, ReadableError, CustomStringConvertible {
    case databaseOpenFailed(message: String)
    case queryFailed(message: String)

    /// What a reader is shown, under the cross-reference graphs' *The Graph Didn’t Load*: what failed, in a reader's words.
    /// It named the store and gave SQLite's message, "CrossReferenceStore: query failed — database is locked", until
    /// row Copy-6m (L114's finding); the log keeps both (`description`).
    public var errorDescription: String? {
        switch self {
        case .databaseOpenFailed:
            return String(localized: "crossReference.error.open",
                          defaultValue: "The app couldn’t open this device’s index to read the cross-references. Try again in a moment, or index the volume again if this keeps happening.")
        case .queryFailed:
            return String(localized: "crossReference.error.read",
                          defaultValue: "The app couldn’t read the cross-references from this device’s index. Try again in a moment, or index the volume again if this keeps happening.")
        }
    }

    /// The store's own words and SQLite's message, for a log: what `errorDescription` said until row Copy-6m.
    public var description: String {
        switch self {
        case .databaseOpenFailed(let msg): return "CrossReferenceStore: database open failed — \(msg)"
        case .queryFailed(let msg):        return "CrossReferenceStore: query failed — \(msg)"
        }
    }
}
