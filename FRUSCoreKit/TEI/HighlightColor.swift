// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - HighlightColor

/// The seven highlight colors, in the order that every list of them has. The app names it
/// `DocumentHighlight.Color`, a typealias of this: the SwiftData model that stores a highlight's color, as
/// `colorTag`, cannot leave the app, and the serializer that paints a highlight needs the color without it.
///
/// **A highlight stores the color's word** (`rawValue`), so a word never changes, and a new color goes at the end.
/// A version of the app that doesn't know a word paints it and lists it as ``gray`` (``init(stored:)``), and keeps
/// the word as it is stored.
///
/// Version history:
///   1.0 — FRUSCoreKit, part 1: moved from `DocumentHighlight.Color`
///   1.1 — Session 2026-10-24 (FRUS Explorer Light, S15a): public, for the web edition's reader
///   1.2 — 2026-10-25 (FRUS Explorer Light, S18a): `ooxmlHighlightName`, from the app's extension, with
///          the Word exporter that reads it
///   1.3 — 2026-12-31 (row L207; the owner's answers 963, 1058 and 1062): purple, teal and gray; ``tint``, which
///          every export paints with as the reader's page does, and which took the place of `ooxmlHighlightName`,
///          the nearest of Word's sixteen highlighter colors; and ``init(stored:)``
public enum HighlightColor: String, CaseIterable, Sendable {
    case yellow
    case green
    case blue
    case pink
    case purple
    case teal
    case gray

    /// The color that `word` names, or ``gray`` for a word that this version doesn't know, which a later one stored.
    ///
    /// Every version up to 1.1.1 took such a word for yellow in its lists, and painted nothing for it on the reader's page.
    ///
    /// - Parameter word: A stored color, as `DocumentHighlight.colorTag` holds it.
    public init(stored word: String) {
        self = Self(rawValue: word) ?? .gray
    }
}

// MARK: - HighlightTint

/// The color laid behind a highlight's words, as the reader's page paints it (`::highlight(frus-…)` in
/// `ReaderPage.documentCSS`) and as every export does: the web page, the PDF and Word (the owner's answer 1062). A printed page
/// has it too (``ReaderPrinting``).
///
/// The stylesheet writes its own, and `ReaderPageTests` holds each to this.
///
/// Version history:
///   1.0 — 2026-12-31 (row L207): initial implementation
public struct HighlightTint: Equatable, Sendable {

    /// The red, from 0 to 255.
    public let red: Int
    /// The green, from 0 to 255.
    public let green: Int
    /// The blue, from 0 to 255.
    public let blue: Int
    /// How much of the color shows over what's under it, in hundredths. Whole numbers, so that every platform makes the
    /// same color of it.
    public let percent: Int

    /// The amber behind a passage that needs review, since its document has changed (`::highlight(frus-stale)`). It is no color
    /// that a reader can give, and no export has it.
    public static let needsReview = HighlightTint(red: 255, green: 149, blue: 0, percent: 30)

    /// The tint as a stylesheet writes it: `rgba(255,214,0,0.40)`.
    public var css: String { "rgba(\(red),\(green),\(blue),\(Self.hundredths(percent)))" }

    /// The color that the tint makes on white paper, as the six digits Word takes: a run's shading can't be seen through.
    public var onWhiteHex: String {
        Self.hex([red, green, blue].map { ($0 * percent + 255 * (100 - percent) + 50) / 100 })
    }

    /// The color itself, at its full strength, as six digits: the bar beside a quotation.
    public var solidHex: String { Self.hex([red, green, blue]) }

    /// `percent` as a stylesheet writes it, with two places.
    private static func hundredths(_ percent: Int) -> String {
        "\(percent / 100).\(percent % 100 < 10 ? "0" : "")\(percent % 100)"
    }

    /// Three channels as six hexadecimal digits.
    private static func hex(_ channels: [Int]) -> String {
        channels.map { ($0 < 16 ? "0" : "") + String($0, radix: 16, uppercase: true) }.joined()
    }
}

extension HighlightColor {

    /// What's laid behind the words of a passage in this color.
    ///
    /// Purple, teal and gray were chosen to stand apart from the first four and from the amber of a passage that needs
    /// review, on the page and in an editorial note, light and dark, for a reader with full color vision and for one who
    /// can't see red or green (row L207; the owner's answer 1058). `ReaderPageTests` measures the text over each.
    public var tint: HighlightTint {
        switch self {
        case .yellow: HighlightTint(red: 255, green: 214, blue: 0, percent: 40)
        case .green:  HighlightTint(red: 0, green: 200, blue: 83, percent: 40)
        case .blue:   HighlightTint(red: 0, green: 122, blue: 255, percent: 40)
        case .pink:   HighlightTint(red: 255, green: 45, blue: 85, percent: 40)
        case .purple: HighlightTint(red: 125, green: 35, blue: 180, percent: 42)
        case .teal:   HighlightTint(red: 0, green: 190, blue: 215, percent: 44)
        case .gray:   HighlightTint(red: 135, green: 135, blue: 143, percent: 38)
        }
    }
}

// MARK: - ReaderHighlight

/// Serialisable snapshot of a single highlight, injected into `WKWebView` as JSON
/// so the CSS Custom Highlight API renderer (`kHighlightsJS`) can paint
/// highlight ranges using the `FRUSOffsets.charToNode` map.
///
/// `isStale` is computed at call time from the `renderingVersion` mismatch so the
/// web layer doesn't need to know the current document version.
///
/// It is the shape `window.FRUSHighlights.render` reads (`kHighlightsJS`), which paints a stale
/// highlight in the amber `frus-stale` class and skips it for a tap. The app names it
/// `DocumentHighlight.HighlightDTO`, a typealias of this, and builds one from a `DocumentHighlight`
/// with `init(_:currentVersion:)`, beside the model; a host outside the app builds one from the
/// values it stores.
///
/// Version history:
///   1.0 — Session 2026-10-24 (FRUS Explorer Light, S15a): moved from `DocumentHighlight.HighlightDTO`,
///          public, with its stale rule as `isStale(renderingVersion:currentVersion:)` and an
///          initialiser that takes the highlight's values
///   1.1 — 2026-12-31 (row L207): a color that this version doesn't know is painted gray, where it wasn't painted
public struct ReaderHighlight: Encodable, Sendable {
    /// UTF-16 start offset, matching `DocumentHighlight.startOffset`.
    public let startOffset: Int
    /// UTF-16 end offset (exclusive), matching `DocumentHighlight.endOffset`.
    public let endOffset: Int
    /// The color's word, one of `HighlightColor`'s, which the page names its paint by. A stored word that this version
    /// doesn't know is ``HighlightColor/gray``'s here, since the page has no paint for it (`HighlightColor.init(stored:)`).
    public let color: String
    /// `true` when the stored `renderingVersion` does not match the document's
    /// current version. Stale highlights are rendered in amber by `::highlight(frus-stale)`.
    public let isStale: Bool

    /// A highlight's values, with `isStale` computed from its stored version.
    ///
    /// - Parameters:
    ///   - startOffset:      The stored start offset.
    ///   - endOffset:        The stored end offset (exclusive).
    ///   - color:            The stored color tag. One that this version doesn't know is painted gray.
    ///   - renderingVersion: The rendering version the highlight stored when it was made or last
    ///                       confirmed.
    ///   - currentVersion:   The rendering version for the currently displayed document,
    ///                       from `ASTToRenderNodeConverter.renderingVersion(for:)`.
    public init(startOffset: Int, endOffset: Int, color: String,
                renderingVersion: String, currentVersion: String) {
        self.startOffset = startOffset
        self.endOffset   = endOffset
        self.color       = HighlightColor(stored: color).rawValue
        self.isStale     = Self.isStale(renderingVersion: renderingVersion, currentVersion: currentVersion)
    }

    /// The stale rule: a highlight is stale when the rendering version it stored is not the
    /// page's. Its offsets may no longer align with the text they were made over.
    public static func isStale(renderingVersion: String, currentVersion: String) -> Bool {
        renderingVersion != currentVersion
    }
}

// MARK: - ExportHighlight

/// A snapshot of one `DocumentHighlight` used by exporters to annotate the
/// document body. Carries flat-text character offsets (same coordinate space as
/// `DocumentHighlight.startOffset`/`endOffset`) and the highlight colour.
///
/// Version history:
///   1.0 — Session 153: initial implementation
///   1.1 — FRUSCoreKit, part 1: moved from `CollectionExporter.swift`; `color` is the kit's
///          `HighlightColor`, which `DocumentHighlight.Color` names
///   1.2 — 2026-10-25 (FRUS Explorer Light, S18a): public, with its initialiser spelled out, since
///          the export payloads that carry it are
public struct ExportHighlight: Sendable {
    /// Where the highlight starts in the document's flat text, in UTF-16 code units.
    public let startOffset: Int
    /// Where it ends, exclusive.
    public let endOffset:   Int
    /// Its colour.
    public let color:       HighlightColor

    /// Creates a highlight snapshot.
    public init(startOffset: Int, endOffset: Int, color: HighlightColor) {
        self.startOffset = startOffset
        self.endOffset = endOffset
        self.color = color
    }
}
