// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData

// MARK: - HighlightReview

/// What a reader can do to one highlight after a volume update, and the one fact the review
/// surface states about it (Volume-Update-Annotation-Integrity design §5.4, R-5 P3).
///
/// All three of the design's verbs now live on this type — **confirm** and **delete** here,
/// **modify** in `HighlightReanchor.swift`, added in R-5 P3b-3. The re-anchor is deliberately a
/// separate file: it is an exact, seam-aware search over the document's block partition with its
/// own vocabulary of outcomes, and §7's rule that a repair is offered, shown and confirmed rather
/// than applied silently is easier to hold to when the search cannot reach a model.
///
/// Confirm rewrites `renderingVersion`, which is the only per-highlight review state the model
/// has — and it is a CloudKit-mirrored field, so a confirmation made on one device clears the amber
/// on every device. Since R-5 P3b-2 the document-level stamp travels too, through the
/// `AnnotationReview` ledger, so both halves of a review now reach the reader's other devices;
/// highlights keep this field rather than gaining a ledger row, because the two key on different
/// hashes (`renderingVersion` against the revision row's `body_hash`, the ledger against its
/// `content_hash`) and an apparatus-only correction moves one and not the other.
///
/// Version history:
///   1.0 — R-5 P3: initial implementation
///   1.1 — R-5 P3b-3: `locate` and `move` join it, in `HighlightReanchor.swift`
///   1.2 — Session 2026-11-08 (FRUS Explorer Light, S21a): `Status` and the status rule moved into
///          FRUSCoreKit (`DocumentView/HighlightReviewStatus.swift`), which declares the type, so
///          this file extends it; `status(of:currentVersion:)` reads the highlight's two values into
///          the kit's `status(renderingVersion:selectedText:currentVersion:)`
///   1.3 — 2026-12-31 (row L207; the owner's answer 1063): ``tapped(_:in:)`` and ``recolor(_:to:)``, for what a tap on a
///          highlight opens in the reader; and a passage that moves to another color is painted again
///   1.4 — 2026-12-31 (row L216): ``isOnThePage(_:of:)``, for a row of the Research rail, which goes to the passage
extension HighlightReview {

    /// The status of `highlight` against `currentVersion` — the open document's
    /// `renderingVersion`, or the revision row's `bodyHash` (P1 pinned the two equal), or nil:
    /// FRUSCoreKit's `status(renderingVersion:selectedText:currentVersion:)` over the two values the
    /// highlight stores.
    static func status(of highlight: DocumentHighlight, currentVersion: String?) -> Status {
        status(renderingVersion: highlight.renderingVersion, selectedText: highlight.selectedText,
               currentVersion: currentVersion)
    }

    /// Confirm: the reader has looked and the highlight stands. Rewrites the version the highlight
    /// carries to the current one, which un-stales the paint and makes it tappable again. The
    /// offsets are NOT touched — that would be a silent re-anchor.
    static func confirm(_ highlight: DocumentHighlight, currentVersion: String) {
        guard !currentVersion.isEmpty else { return }
        highlight.renderingVersion = currentVersion
    }

    /// Delete, once the caller has confirmed it with the same weight as the in-document path.
    /// A note linked through `noteId` is kept — the link was always one-directional and dangling
    /// links are tolerated everywhere else; §7 forbids deleting anything on the app's initiative.
    static func delete(_ highlight: DocumentHighlight, in context: ModelContext) {
        context.delete(highlight)
    }

    // MARK: In the reader

    /// The highlight that a tap on the page is on, or `nil` once it's gone.
    ///
    /// The page says its place and its color. Of two over the same words it's the one in that color, and the later where
    /// both are.
    ///
    /// - Parameters:
    ///   - tap: What the page reports.
    ///   - highlights: The document's highlights, the oldest first.
    static func tapped(_ tap: HighlightTap, in highlights: [DocumentHighlight]) -> DocumentHighlight? {
        let here = highlights.filter { $0.startOffset == tap.start && $0.endOffset == tap.end }
        return here.last { $0.color.rawValue == tap.color } ?? here.last
    }

    /// Whether the page draws the highlight, and so has a passage to go to. It draws none whose places run past the text's end,
    /// as an update that made the document shorter can leave them (`buildRanges`, in FRUSCoreKit's `kHighlightsJS`).
    ///
    /// - Parameters:
    ///   - highlight: A highlight on the document.
    ///   - model: The document as it reads now.
    static func isOnThePage(_ highlight: DocumentHighlight, of model: FRUSDocumentRenderModel) -> Bool {
        highlight.startOffset >= 0 && highlight.startOffset < highlight.endOffset
            && highlight.endOffset <= buildFlatText(from: model).utf16.count
    }

    /// Moves the passage to another color. Its words, its note and the time it was made stay as they are, and so does a
    /// quotation made from it, which keeps the color it was made with.
    static func recolor(_ highlight: DocumentHighlight, to color: DocumentHighlight.Color) {
        // Its own color is no change, which also leaves a color that only a later version knows as it is stored.
        guard highlight.color != color else { return }
        highlight.colorTag = color.rawValue
    }
}

// MARK: - HighlightSignature

/// What the web view compares to decide whether to repaint highlights.
///
/// Until R-5 P3 it compared ID lists, so an in-place confirm — same id, new `renderingVersion` —
/// left the highlight amber until the document reloaded, and a future re-anchor would not have
/// moved on screen. The signature carries the four facts the painter reads, the color among them
/// since a passage can move to another (row L207).
struct HighlightSignature: Hashable, Sendable {
    let id: UUID
    let startOffset: Int
    let endOffset: Int
    let renderingVersion: String
    let colorTag: String

    init(_ highlight: DocumentHighlight) {
        id = highlight.id
        startOffset = highlight.startOffset
        endOffset = highlight.endOffset
        renderingVersion = highlight.renderingVersion
        colorTag = highlight.colorTag
    }

    /// The signature of a whole list, in order.
    static func signature(of highlights: [DocumentHighlight]) -> [HighlightSignature] {
        highlights.map(HighlightSignature.init)
    }
}
