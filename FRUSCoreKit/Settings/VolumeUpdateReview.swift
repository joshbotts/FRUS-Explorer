// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - VolumeUpdateReview

/// What the last volume updates did, at the grain the reader acted: per volume.
///
/// The design's §5.5 asks for a volume-level entry point with document-level content —
/// *"frus1969-76v12 was updated. 3 documents you have annotated changed."* — and this is the
/// arithmetic behind that sentence, kept pure so the hub section that renders it and the test
/// that pins it read the same numbers. The inputs are the two facts the app already holds: the
/// unreviewed rows of `document_revisions`, and the set of `"volumeId/documentId"` keys carrying
/// any of the reader's research (`ResearchDocumentAggregation.annotatedKeys`, the same set
/// `ResearchView` filters on, so the hub's count and the sidebar's count cannot disagree).
///
/// Version history:
///   1.0 — R-5 P2: initial implementation
///   1.1 — Session 2026-11-08 (FRUS Explorer Light, S21a): moved into FRUSCoreKit from the app's
///          `Settings/`, public, and otherwise unchanged
///   1.2 — 2026-12-28 (row L186, #2356): the documents an update added to a volume (``NewDocuments``), under the headings
///          the volume prints over them (``sections(of:in:)``), and counted in no summary of what changed
public enum VolumeUpdateReview {

    /// One updated volume's change set, split the way the reader will read it.
    public struct VolumeSummary: Equatable, Identifiable, Sendable {
        /// The volume the update rewrote.
        public let volumeId: String
        /// Every document the update changed, annotated or not — the denominator.
        public let changedDocuments: Int
        /// Changed documents carrying at least one of the reader's annotations.
        public let annotatedDocuments: Int
        /// Of the annotated ones: the text changed, so highlight positions may have moved.
        public let body: Int
        /// Of the annotated ones: footnotes, source note, or heading changed; the text did not.
        public let apparatus: Int
        /// Of the annotated ones: no longer in the volume.
        public let vanished: Int

        public var id: String { volumeId }
    }

    /// Per-volume summaries for every volume with an unreviewed, stamped change.
    ///
    /// Ordered so the volumes that touch the reader's research come first: annotated documents
    /// descending, then changed documents descending, then volume id — a total order, so the
    /// list is stable across reloads. A volume whose changes touch nothing the reader annotated
    /// is still listed (with `annotatedDocuments == 0`); the caller decides whether to show it.
    /// Rows without a stamp (the first index of a volume) and reviewed rows are not changes, and nor is a document that
    /// an update added, which ``NewDocuments`` is for.
    public static func summaries(revisions: [IndexingPipeline.DocumentRevision],
                          annotatedKeys: Set<String>) -> [VolumeSummary] {
        struct Tally { var changed = 0, annotated = 0, body = 0, apparatus = 0, vanished = 0 }
        var byVolume: [String: Tally] = [:]
        for r in revisions where r.changedAt != nil && r.reviewedAt == nil && !r.recordsAddition {
            var t = byVolume[r.volumeId, default: Tally()]
            t.changed += 1
            if annotatedKeys.contains("\(r.volumeId)/\(r.documentId)") {
                t.annotated += 1
                switch r.changeKind {
                case "body":      t.body += 1
                case "apparatus": t.apparatus += 1
                case "vanished":  t.vanished += 1
                default: break
                }
            }
            byVolume[r.volumeId] = t
        }
        return byVolume
            .map { VolumeSummary(volumeId: $0.key, changedDocuments: $0.value.changed,
                                 annotatedDocuments: $0.value.annotated, body: $0.value.body,
                                 apparatus: $0.value.apparatus, vanished: $0.value.vanished) }
            .sorted {
                if $0.annotatedDocuments != $1.annotatedDocuments { return $0.annotatedDocuments > $1.annotatedDocuments }
                if $0.changedDocuments != $1.changedDocuments { return $0.changedDocuments > $1.changedDocuments }
                return $0.volumeId < $1.volumeId
            }
    }

    /// The whole picture in three numbers: changed documents, volumes, annotated documents.
    public struct Totals: Equatable, Sendable {
        public let changedDocuments: Int
        public let volumes: Int
        public let annotatedDocuments: Int
    }

    /// Sums over `summaries` — the sentence the status row states.
    public static func totals(of summaries: [VolumeSummary]) -> Totals {
        Totals(changedDocuments: summaries.reduce(0) { $0 + $1.changedDocuments },
               volumes: summaries.count,
               annotatedDocuments: summaries.reduce(0) { $0 + $1.annotatedDocuments })
    }

    // MARK: - What an update added (L186)

    /// A volume that updates have added documents to, with those documents (`IndexingPipeline.newDocuments()`).
    public struct NewDocuments: Equatable, Identifiable, Sendable {
        /// The volume.
        public let volumeId: String
        /// The documents, in the volume's order.
        public private(set) var documents: [DocumentBrowserEntry]
        /// When each update that added one was indexed, in ISO 8601. An update gives all of its documents one time.
        private var times: Set<String>

        public var id: String { volumeId }
        /// When the last update that added one was indexed, in ISO 8601.
        public var addedAt: String { times.max() ?? "" }
        /// How many updates added them.
        public var updates: Int { times.count }

        /// A volume's new documents.
        ///
        /// - Parameters:
        ///   - volumeId: The volume.
        ///   - addedAt: When the update that added them was indexed, in ISO 8601.
        ///   - documents: The documents, in the volume's order.
        public init(volumeId: String, addedAt: String, documents: [DocumentBrowserEntry]) {
            self.volumeId = volumeId
            self.times = [addedAt]
            self.documents = documents
        }

        /// Takes in the volume's next document, and the time of the update that added it.
        mutating func add(_ document: DocumentBrowserEntry, addedAt: String) {
            documents.append(document)
            times.insert(addedAt)
        }
    }

    /// The new documents that one chapter of a volume holds, or one compilation, under its heading.
    public struct NewDocumentSection: Equatable, Identifiable, Sendable {
        /// The section's id in the volume's outline, or an empty string for documents the outline doesn't place.
        public let id: String
        /// The section's heading, or `nil` for documents the outline doesn't place.
        public let title: String?
        /// The documents, in the volume's order.
        public fileprivate(set) var documents: [DocumentBrowserEntry]
    }

    /// A volume's new documents, under the headings the volume prints over them: a chapter that an update added is one
    /// heading with its documents under it.
    ///
    /// A document goes under the innermost section that holds it, which is where Browse lists it. The sections come in the
    /// order of their first new document. A document the outline doesn't place comes last, under no heading: an outline
    /// can be missing, but the list must still name everything that came.
    ///
    /// - Parameters:
    ///   - documents: The new documents, in the volume's order.
    ///   - outline: The volume's sections (`IndexingPipeline.cachedVolumeStructure(forVolumeId:)`).
    /// - Returns: The sections that hold at least one of them.
    public static func sections(of documents: [DocumentBrowserEntry], in outline: [VolumeSection]) -> [NewDocumentSection] {
        var holders: [String: VolumeSection] = [:]
        func walk(_ section: VolumeSection) {
            for id in section.documentIds { holders[id] = section }
            section.subsections.forEach(walk)
        }
        outline.forEach(walk)

        var sections: [NewDocumentSection] = []
        var places: [String: Int] = [:]
        var unplaced: [DocumentBrowserEntry] = []
        for document in documents {
            guard let holder = holders[document.documentId] else { unplaced.append(document); continue }
            if let place = places[holder.sectionId] {
                sections[place].documents.append(document)
            } else {
                places[holder.sectionId] = sections.count
                sections.append(NewDocumentSection(id: holder.sectionId, title: holder.title, documents: [document]))
            }
        }
        return unplaced.isEmpty ? sections : sections + [NewDocumentSection(id: "", title: nil, documents: unplaced)]
    }
}
