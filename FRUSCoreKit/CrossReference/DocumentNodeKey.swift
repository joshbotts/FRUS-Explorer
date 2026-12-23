// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - DocumentNodeKey

/// Stable identity of a document node in the citation graph: `(volumeId, documentId)`.
///
/// A FRUS document is uniquely identified by its volume plus its `xml:id`; the same
/// document number recurs across volumes, so the volume component is load-bearing.
/// Used by `CrossReferenceStore.resolvedCitationEdges()` and `PageRank`.
///
/// Version history:
///   1.0 — CA-6 (analytics CA-track): initial implementation
///   1.1 — 2026-11-10 (FRUS Explorer Light, S23b): moved into FRUSCoreKit, unchanged, in a file of
///          its own beside `CrossReferenceStore`; it was declared in `CrossReferenceStats.swift`
public struct DocumentNodeKey: Hashable, Sendable {
    /// The volume containing the document.
    public let volumeId: String
    /// The document's `xml:id` within its volume.
    public let documentId: String

    /// Creates a node key from its volume and document identifiers.
    public init(volumeId: String, documentId: String) {
        self.volumeId = volumeId
        self.documentId = documentId
    }
}

// MARK: - DocumentPlace

/// Where a document stands in a list that goes by volume, and in a volume by the document's number: document 9 before document 10.
///
/// A document's id is text, and in the order of its letters a list reads 1, 10, 100, 2. This is the order the index lists documents in
/// (`IndexingPipeline.relatedDocumentOrderSQL`, #1643, which says what the series' ids are made of), for a list that Swift sorts: an
/// Archives Visit's documents, and the concordance aligned by volume (row L175). `ArchivalNeighbourOrderTests` holds the two to one
/// order.
///
/// A place is read from the id once, when it is made, so sort by places made beforehand (``sorted(_:byKey:)``).
///
/// Version history:
///   1.0 — 2026-12-23 (row L175, the owner's answer 856): initial implementation
public struct DocumentPlace: Comparable, Sendable {
    private let volumeId: String
    /// The id's letters before its first number, that number, the letters after it, and its second number: `d`, 710, `a-` and 103 for
    /// `d710a-103`. A number the id doesn't have is 0.
    private let letters: Substring, number: Int, moreLetters: Substring, secondNumber: Int
    private let documentId: String

    /// The place of the document `documentId` of `volumeId`.
    public init(volumeId: String, documentId: String) {
        self.volumeId = volumeId
        self.documentId = documentId
        var rest = documentId[...]
        func next(digits: Bool) -> Substring {
            let part = rest.prefix { ("0"..."9").contains($0) == digits }
            rest = rest[part.endIndex...]
            return part
        }
        letters = next(digits: false)
        number = Int(next(digits: true)) ?? 0
        moreLetters = next(digits: false)
        secondNumber = Int(next(digits: true)) ?? 0
    }

    /// The place of the document that `key` names, as `volumeId/documentId`.
    public init(key: String) {
        let volumeId = key.prefix { $0 != "/" }
        self.init(volumeId: String(volumeId), documentId: String(key.dropFirst(volumeId.count + 1)))
    }

    public static func < (first: DocumentPlace, second: DocumentPlace) -> Bool {
        (first.volumeId, first.letters, first.number, first.moreLetters, first.secondNumber, first.documentId)
            < (second.volumeId, second.letters, second.number, second.moreLetters, second.secondNumber, second.documentId)
    }

    /// `elements` by volume, and in a volume by document number, whatever order they are given in.
    ///
    /// - Parameters:
    ///   - elements: What to sort.
    ///   - key: The `volumeId/documentId` of each one's document. It is asked for once for each.
    public static func sorted<Element>(_ elements: [Element], byKey key: (Element) -> String) -> [Element] {
        elements.map { (place: DocumentPlace(key: key($0)), element: $0) }
            .sorted { $0.place < $1.place }
            .map(\.element)
    }
}
