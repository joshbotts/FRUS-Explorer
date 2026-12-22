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
/// ## What it is for
/// `cross_references` holds only the edges harvested from volumes the reader has **indexed**, so
/// the inbound half of a document's citation graph has always been a function of what happens to
/// be downloaded. A reader with ten volumes was shown the citations from those ten and told
/// nothing about the rest — and the graph's `hasUndownloadedSources` flag could not help, because
/// the missing edge was never in the table to be flagged.
///
/// ## Cross-volume only, and why that is the whole answer
/// 69,261 of the corpus's 77,898 citations of a document by its number are **same-volume**. If you can
/// see a document you have its volume, so the local table already holds every one of those. What
/// is left — 8,700 edges into 5,803 documents from 185 volumes, 63 of them from sections — is
/// exactly the set that is structurally unreachable without this file, and it fits in 285 KB.
///
/// ## Who cites
/// A document, or since #1693 a section's own text: a division's text above the documents it
/// holds (#1536), a container's (#1510), or a prose section such as an introduction or an errata
/// list, under the section's id — the id the local table stores its references under, so
/// `CrossReferenceStore.completingInboundEdges` merges the two as one citer. At corpus
/// `6170e4b32` five sections cite another volume: 1945 Berlin vol. II's introduction and vol. I's
/// "Peace feelers through the Soviet Union", the summary of a microfiche supplement's print
/// volume, and two errata lists. The regenerated file holds every cross-volume citation of a
/// document that a full index at version 69 holds, 8,519 citing pairs, and nothing it does not.
///
/// ## What it does not carry
/// No titles, dates, or document numbers for the citing documents. Those live in the volume's own
/// TEI and would multiply the artifact many times over to restate what a download provides. A
/// surface built on this can say *how many* documents cite this one and *which volumes* they are
/// in — which is what tells a reader what to download — and must not imply it knows more.
///
/// ## A page cites too (A18b)
/// A reference to a printed page of another volume — how the volumes covering 1960 and earlier
/// cite one another — is a citation of the document on that page under rule C (plan of record
/// decision 80): a single page, or a range whose two end pages name the same one document, read
/// through the bundled `cited-page-map.json`, exactly as a device's index stores it at version 71.
/// A page cited with "ff." or a range across documents stays a reference to the volume and is not
/// here. The funnel counts them in `crossVolumePageReferences` and `pageEdges`.
///
/// Version history:
///   1.0 — Session 2026-08-09: #262
///   1.1 — #1693: a citer may be a section; `Coverage` reads the funnel's three section fields and
///          `storedEdges` adds the section edges
///   1.2 — A18b: a page of another volume cites under rule C; `Coverage` reads
///          `crossVolumePageReferences` and `pageEdges`, which `storedEdges` adds
///   1.3 — 2026-11-10 (FRUS Explorer Light, S23b): moved into FRUSCoreKit with `CrossReferenceStore`,
///          public with its decoder and `footnoteSourceCount`, and loaded from a URL the host gives
///          (`init(contentsOf:)`);
///          `ResolvedEdgeIndexStore`, which reads the app's bundle, stays in the app
///   1.4 — Plan of record row L159: a cited row may be a section of another volume; `Coverage`
///          reads `sectionTargetEdges`, optional so that a file made before it decodes, and
///          `storedEdges` adds it
///          (`ResolvedEdgeIndexStore.swift`)
public struct ResolvedEdgeIndex: Decodable, Sendable {

    /// One cited document and everything outside its own volume that cites it.
    struct TargetEdges: Decodable, Sendable {
        /// Index into ``ResolvedEdgeIndex/volumes``.
        let volume: Int
        /// Index into that volume's ``ResolvedEdgeIndex/documents`` row.
        let document: Int
        /// Source endpoints, flattened: `[volume, document, volume, document, …]`.
        let sources: [Int]
        /// Of those sources, how many cite from a footnote rather than body text.
        let footnoteSources: Int

        enum CodingKeys: String, CodingKey {
            case volume = "v"
            case document = "d"
            case sources = "s"
            case footnoteSources = "f"
        }

        /// Decodes, refusing a row whose source array is not endpoint-aligned — a short read would
        /// pair one volume with another edge's document and invent a citation.
        init(from decoder: any Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            volume = try c.decode(Int.self, forKey: .volume)
            document = try c.decode(Int.self, forKey: .document)
            sources = try c.decode([Int].self, forKey: .sources)
            footnoteSources = try c.decode(Int.self, forKey: .footnoteSources)
            guard sources.count.isMultiple(of: 2) else {
                throw DecodingError.dataCorruptedError(
                    forKey: .sources, in: c,
                    debugDescription: "\(sources.count) values is not a whole number of endpoints")
            }
        }
    }

    /// What the generating scan saw.
    struct Coverage: Decodable, Sendable {
        /// Volumes scanned.
        let volumesScanned: Int
        /// Every `<ref target>` harvested.
        let referencesScanned: Int
        /// References inside a document div.
        let referencesInsideDocuments: Int
        /// Of those, references citing a document in a shippable volume, directly or through one
        /// of its notes.
        let documentEdges: Int
        /// Of those, same-volume edges — excluded, because the local table holds them.
        let sameVolumeEdges: Int
        /// `<ref>`s in the rows the index holds for sections (#1693).
        let referencesInSections: Int
        /// Of those, references citing a document in a shippable volume.
        let sectionEdges: Int
        /// Of those, same-volume edges — excluded, as `sameVolumeEdges` are.
        let sameVolumeSectionEdges: Int
        /// References to a printed page of another volume, in the rows the index holds (A18b).
        let crossVolumePageReferences: Int
        /// Of those, references rule C resolves to the document on the page, through the bundled
        /// page map — each stored as a citation of that document, as the index stores it.
        let pageEdges: Int
        /// References to a section's row in another volume, from documents and sections (L159),
        /// each stored as the index stores it. `nil` in a file made before L159, which holds none.
        let sectionTargetEdges: Int?
        /// Distinct cited rows: documents, and since L159 the sections cited.
        let targetCount: Int
        /// Volumes contributing a cross-volume citation.
        let citingVolumeCount: Int

        /// Cross-volume edges stored — what the artifact actually carries, from documents, from
        /// sections and from references to a page, to a document or (L159) to a section.
        var storedEdges: Int {
            documentEdges - sameVolumeEdges + sectionEdges - sameVolumeSectionEdges + pageEdges
                + (sectionTargetEdges ?? 0)
        }
    }

    /// Artifact schema version.
    let schemaVersion: Int
    /// Generation date stamp.
    let generated: String
    /// Volume ids, sorted.
    let volumes: [String]
    /// The xml:ids at an endpoint per volume, parallel to ``volumes``: a document's, a citing
    /// section's (#1693), or a cited section's (L159).
    let documents: [[String]]
    /// One row per cited document or section.
    let targets: [TargetEdges]
    /// The funnel.
    let coverage: Coverage

    /// Row lookup by `"volume/document"`, built once on decode — the query runs on every graph
    /// load and a linear scan of 5,803 rows per load is not free.
    private var rowByKey: [String: Int] = [:]

    private enum CodingKeys: String, CodingKey {
        case schemaVersion, generated, volumes, documents, targets, coverage
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try c.decode(Int.self, forKey: .schemaVersion)
        generated = try c.decode(String.self, forKey: .generated)
        volumes = try c.decode([String].self, forKey: .volumes)
        documents = try c.decode([[String]].self, forKey: .documents)
        targets = try c.decode([TargetEdges].self, forKey: .targets)
        coverage = try c.decode(Coverage.self, forKey: .coverage)

        for (position, target) in targets.enumerated() {
            guard let key = Self.key(volume: target.volume, document: target.document,
                                     volumes: volumes, documents: documents) else { continue }
            rowByKey[key] = position
        }
    }

    // MARK: - Lookups

    /// Every document or section outside `volumeId` that cites `(volumeId, documentId)`.
    ///
    /// Returns an empty array both when nothing cites it and when the document is not in the
    /// index at all. Those are the same answer here — the index covers every shippable volume, so
    /// absence means no cross-volume citation was found — but a caller phrasing it for a reader
    /// should say "none found", never "none exist".
    func inboundSources(volumeId: String,
                        documentId: String) -> [(volumeId: String, documentId: String)] {
        guard let position = rowByKey["\(volumeId)/\(documentId)"] else { return [] }
        let target = targets[position]
        var result: [(volumeId: String, documentId: String)] = []
        result.reserveCapacity(target.sources.count / 2)
        for offset in stride(from: 0, to: target.sources.count, by: 2) {
            let volume = target.sources[offset]
            let document = target.sources[offset + 1]
            guard volumes.indices.contains(volume),
                  documents[volume].indices.contains(document) else { continue }
            result.append((volumes[volume], documents[volume][document]))
        }
        return result
    }

    /// Of those citing documents, how many cite from an editor's footnote rather than body text.
    ///
    /// 94.6% of document-to-document references in the corpus are footnotes, so a surface that
    /// presents these as the documents' own citations misdescribes almost all of them.
    public func footnoteSourceCount(volumeId: String, documentId: String) -> Int {
        guard let position = rowByKey["\(volumeId)/\(documentId)"] else { return 0 }
        return targets[position].footnoteSources
    }

    private static func key(volume: Int, document: Int, volumes: [String],
                            documents: [[String]]) -> String? {
        guard volumes.indices.contains(volume),
              documents.indices.contains(volume),
              documents[volume].indices.contains(document) else { return nil }
        return "\(volumes[volume])/\(documents[volume][document])"
    }
}

// MARK: - Loading

extension ResolvedEdgeIndex {

    /// The index in the `resolved-edge-index.json` at `url`, decoded as `ResolvedEdgeIndexStore` decodes
    /// the copy bundled with the app, for a host that keeps the file elsewhere.
    public init(contentsOf url: URL) throws {
        self = try JSONDecoder().decode(ResolvedEdgeIndex.self, from: Data(contentsOf: url))
    }
}
