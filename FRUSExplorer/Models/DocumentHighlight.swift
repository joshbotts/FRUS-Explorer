// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import CoreGraphics
import Foundation
import SwiftData
import SwiftUI

// MARK: - DocumentHighlight

/// A user-created text highlight within a FRUS document.
///
/// ## Offset Model
/// `startOffset` and `endOffset` are **UTF-16 code-unit** positions (0-based, half-open
/// `[start, end)`) within the **flat text string** produced by a deterministic
/// depth-first traversal of `FRUSDocumentRenderModel.bodyNodes`. The traversal
/// concatenates `.plainText`, `.formulaText`, and `.lineBreak` leaf nodes; all
/// other leaf types (`.pageBreak`, `.footnoteMarker`, `.figureBlock`, `.elementSpace`) contribute
/// no characters, and neither do the words of a `.printedMark`. Container nodes recurse into their
/// children in array order.
/// Footnote bodies (`FRUSDocumentRenderModel.footnotes`) are excluded from the
/// body offset space.
///
/// See `Planning/Completed/102-DocumentHighlight-Architecture.md` for the complete
/// traversal specification and determinism analysis. **The unit is UTF-16, not the Unicode
/// scalar that document and the older comments here named** (corrected R-5 P3): the offsets
/// come from the web view's `charToNode` map, built by iterating a JS string's `length`, and
/// `flatTextExcerpt` slices with `utf16.count` — both UTF-16. The two agree on every BMP
/// character, which is why the mistake was invisible.
///
/// ## renderingVersion
/// A 16-character hex prefix of `SHA-256(flatText(bodyNodes) ++ kVersion)` — the render model's
/// flat text, not the raw XML (see `ASTToRenderNodeConverter.renderingVersion(for:)`).
/// When `renderingVersion` does not match the value computed from the current
/// document source, the highlight is **stale** — its offsets may no longer align
/// with the correct text range. Stale highlights are displayed with a warning
/// indicator (Session 103) rather than being silently dropped.
///
/// ## CloudKit Compatibility
/// All stored properties have default values (CloudKit requires no non-optional
/// stored properties without defaults). `noteId` is stored as a plain `UUID?`
/// rather than a `@Relationship` to avoid cascading delete side effects across
/// the CloudKit record graph; the linked note is fetched at display time.
///
/// ## Conflict Resolution
/// Each highlight has a unique `id` — inserts from multiple devices are additive.
/// Concurrent edits to `colorTag` or `noteId` resolve by last-write-wins (CloudKit
/// default). See `Planning/Completed/102-DocumentHighlight-Architecture.md §3` for details.
///
/// ## Color Tags
/// `colorTag` holds the color's word, one of FRUSCoreKit's `HighlightColor`: `"yellow"`, `"green"`,
/// `"blue"`, `"pink"`, `"purple"`, `"teal"` and `"gray"`. A word that this version doesn't know, which a later
/// one stored, reads as gray, and stays as it is stored.
///
/// Version history:
///   1.0 — Session 102: initial implementation
///   1.1 — FRUSCoreKit, part 1: `Color` is a typealias of FRUSCoreKit's `HighlightColor`, which the
///          serializer paints; the stored `colorTag` does not change
///   1.2 — Session 2026-10-24 (FRUS Explorer Light, S15a): `HighlightDTO` is a typealias of
///          FRUSCoreKit's `ReaderHighlight`, which holds its stale rule; `init(_:currentVersion:)`
///          stays here
///   1.3 — 2026-10-25 (FRUS Explorer Light, S18a): `Color.ooxmlHighlightName`, the Word export's name
///          for a colour, is FRUSCoreKit's, on `HighlightColor`, with the Word exporter
///   1.4 — 2026-12-31 (row L207; the owner's answers 963, 1058 and 1062): purple, teal and gray; a color that this
///          version doesn't know reads as gray, where it read as yellow; and the PDF paints a highlight as the reader's page
///          does (`HighlightColor.tint`). What is stored doesn't change
///   1.5 — 2026-12-31 (row L216): `pageOrder`, for the lists of a document's highlights
@Model final class DocumentHighlight {

    // MARK: - Identity

    var id: UUID = UUID()

    // MARK: - Document Binding

    var volumeId: String = ""
    var documentId: String = ""

    // MARK: - Text Range

    /// UTF-16 offset of the first selected character (0-based, inclusive) in the flat text.
    var startOffset: Int = 0

    /// UTF-16 offset one past the last selected character (exclusive) in the flat text.
    var endOffset: Int = 0

    // MARK: - Annotation

    /// The highlight's color, by `HighlightColor`'s word for it. See *Color Tags* above.
    var colorTag: String = "yellow"

    /// Optional reference to the UUID of an associated `ResearchNote`.
    /// Stored as a plain `UUID?` (not a `@Relationship`) for CloudKit safety.
    var noteId: UUID? = nil

    // MARK: - Excerpt

    /// The verbatim text the user selected when creating this highlight.
    ///
    /// Stored at creation time so the Research window can display highlight
    /// excerpts without re-parsing the full TEI XML for each document.
    /// Empty string for highlights created before Session 131.
    var selectedText: String = ""

    // MARK: - Versioning

    /// 16-character hex prefix of SHA-256(flatText(bodyNodes) ++ kVersion) — the document's
    /// `ASTToRenderNodeConverter.renderingVersion(for:)` at creation, and since R-5 P3 also
    /// rewritten by a reader's Confirm (`HighlightReview.confirm`) to the current value.
    /// Used to detect stale highlights after source or converter updates.
    var renderingVersion: String = ""

    // MARK: - Timestamps

    /// Optional for CloudKit schema compatibility — always non-nil in practice.
    var createdAt: Date? = nil

    // MARK: - Initialiser

    init(
        volumeId: String,
        documentId: String,
        startOffset: Int,
        endOffset: Int,
        colorTag: String = "yellow",
        noteId: UUID? = nil,
        selectedText: String = "",
        renderingVersion: String
    ) {
        self.id = UUID()
        self.volumeId = volumeId
        self.documentId = documentId
        self.startOffset = startOffset
        self.endOffset = endOffset
        self.colorTag = colorTag
        self.noteId = noteId
        self.selectedText = selectedText
        self.renderingVersion = renderingVersion
        self.createdAt = .now
    }
}

// MARK: - Order

extension DocumentHighlight {

    /// The order of the page, for a list of one document's highlights (row L216): by where the passage begins. Of two that begin
    /// at one letter the shorter comes first, and of two over the same words the one that was made first, so that a list doesn't
    /// change its order from one look to the next.
    static var pageOrder: [SortDescriptor<DocumentHighlight>] {
        [SortDescriptor(\.startOffset), SortDescriptor(\.endOffset), SortDescriptor(\.createdAt)]
    }
}

// MARK: - Color Tag

extension DocumentHighlight {

    /// The seven highlight colors: FRUSCoreKit's `HighlightColor`, whose render pipeline
    /// paints them, under the name the app calls them by.
    typealias Color = HighlightColor

    /// The highlight's color; gray for one that this version doesn't know (`HighlightColor.init(stored:)`).
    var color: Color { Color(stored: colorTag) }
}

// MARK: - Highlight DTO

extension DocumentHighlight {

    /// Serialisable snapshot of a single highlight, injected into `WKWebView` as JSON
    /// so the CSS Custom Highlight API renderer (`kHighlightsJS`) can paint
    /// highlight ranges using the `FRUSOffsets.charToNode` map: FRUSCoreKit's `ReaderHighlight`,
    /// with its stale rule, under the name the app calls it by.
    typealias HighlightDTO = ReaderHighlight
}

extension ReaderHighlight {

    /// Convenience initialiser that computes `isStale` automatically.
    ///
    /// - Parameters:
    ///   - highlight:       The `DocumentHighlight` to convert.
    ///   - currentVersion:  The rendering version for the currently displayed document,
    ///                      from `ASTToRenderNodeConverter.renderingVersion(for:)`.
    init(_ highlight: DocumentHighlight, currentVersion: String) {
        self.init(startOffset: highlight.startOffset, endOffset: highlight.endOffset,
                  color: highlight.colorTag, renderingVersion: highlight.renderingVersion,
                  currentVersion: currentVersion)
    }
}

// MARK: - Color display helpers

extension DocumentHighlight.Color {

    /// The color's own name. What the reader calls it, which every screen shows in its place, is
    /// ``HighlightColorNames``' to say.
    var displayName: String {
        switch self {
        case .yellow: return String(localized: "highlight.color.yellow", defaultValue: "Yellow")
        case .green:  return String(localized: "highlight.color.green",  defaultValue: "Green")
        case .blue:   return String(localized: "highlight.color.blue",   defaultValue: "Blue")
        case .pink:   return String(localized: "highlight.color.pink",   defaultValue: "Pink")
        case .purple: return String(localized: "highlight.color.purple", defaultValue: "Purple")
        case .teal:   return String(localized: "highlight.color.teal",   defaultValue: "Teal")
        case .gray:   return String(localized: "highlight.color.gray",   defaultValue: "Gray")
        }
    }

    /// The color at its full strength, as a dot beside its name is drawn.
    ///
    /// The first four are the system's. The system's own purple is close to its blue for a reader who can't see green, and its
    /// teal to its green for one who can't see red, so those two and the gray are the reader's page's own colors, the purple
    /// and the gray a little lighter in the dark (row L207; the owner's answer 1058).
    var swiftUIColor: SwiftUI.Color {
        switch self {
        case .yellow: return .yellow
        case .green:  return .green
        case .blue:   return .blue
        case .pink:   return .pink
        case .purple: return FRUSTheme.adaptiveColor(lightHex: 0x7D23B4, darkHex: 0x963CD7)
        case .teal:   return FRUSTheme.adaptiveColor(lightHex: 0x00BED7, darkHex: 0x00BED7)
        case .gray:   return FRUSTheme.adaptiveColor(lightHex: 0x87878F, darkHex: 0x8E8E93)
        }
    }

    /// SF Symbol name for use in the Research sidebar icon column.
    var symbolName: String { "highlighter" }

    /// What's laid behind a highlight's words in a PDF (`PDFCollectionExporter`): the tint that the reader's page, the
    /// exported web page and Word have (``HighlightColor/tint``; the owner's answer 1062).
    var cgColor: CGColor { Self.cgColor(tint, alpha: CGFloat(tint.percent) / 100) }

    /// The bar beside a quotation in a PDF: the color at its full strength, as the exported web page and Word have it.
    var barCGColor: CGColor { Self.cgColor(tint, alpha: 1) }

    /// A tint's red, green and blue with `alpha`.
    private static func cgColor(_ tint: HighlightTint, alpha: CGFloat) -> CGColor {
        CGColor(srgbRed: CGFloat(tint.red) / 255, green: CGFloat(tint.green) / 255, blue: CGFloat(tint.blue) / 255,
                alpha: alpha)
    }
}
