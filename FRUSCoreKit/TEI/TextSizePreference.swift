// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - TextSizePreference

/// User preference for document body text size.
///
/// Stored in `UserDefaults` via `AppStorage("frus.display.textSize")` and applied
/// by `FRUSDocumentRenderer` to all paragraph-level text. `Double` body font sizes
/// avoid a CoreGraphics import in this Foundation-only file.
public enum TextSizePreference: String, CaseIterable, Identifiable, Sendable {
    case small, medium, large, extraLarge

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .small:      return "Small"
        case .medium:     return "Medium"
        case .large:      return "Large"
        case .extraLarge: return "Extra Large"
        }
    }

    /// Point size for body text (paragraphs, salutations, inline defaults).
    public var bodyFontSize: Double {
        switch self {
        case .small:      return 12
        case .medium:     return 14
        case .large:      return 16
        case .extraLarge: return 19
        }
    }
}

// MARK: - ReaderTextSizes

/// The page's four text sizes, in CSS pixels, which are points on a device.
///
/// Version history:
///   1.0 — 2026-12-31 (row L201): from `ReaderPage.cssVariables`, with the same arithmetic
public struct ReaderTextSizes: Hashable, Sendable {

    /// Paragraphs, and what the stylesheet measures from them, such as a table at 0.92 of it.
    public var body: Int
    /// The document's heading.
    public var heading: Int
    /// The dateline.
    public var dateline: Int
    /// The footnotes, in their cards and in the list, and the lists of names below a document.
    public var footnote: Int

    /// Four sizes of a host's own.
    public init(body: Int, heading: Int, dateline: Int, footnote: Int) {
        self.body = body
        self.heading = heading
        self.dateline = dateline
        self.footnote = footnote
    }

    /// The sizes of the reader's own choice: 14, 18, 12 and 11 at Medium.
    public init(_ choice: TextSizePreference) {
        let body = choice.bodyFontSize
        self.init(body: Int(body), heading: Int((body * 1.28).rounded()), dateline: Int((body * 0.857).rounded()),
                  footnote: Int((body * 0.785).rounded()))
    }
}

// MARK: - ReaderTextScale

/// How much larger than usual a reader has asked their device for text, for a host that knows it.
///
/// It works on top of the reader's own choice (``TextSizePreference``): a reader at Large has a larger document than one at
/// Medium at every size of the device's. A host with nothing to say gives none, and its page is the one it always was
/// (``ReaderPage/largeTextCSS(for:at:)``).
///
/// Each of the four sizes has a factor of its own, since a system grows its large styles more slowly than its small ones:
/// iOS's largest size makes its text 3.1 times as large as usual, and a heading 2.5.
///
/// Version history:
///   1.0 — 2026-12-31 (row L201): initial implementation
public struct ReaderTextScale: Hashable, Sendable {

    /// What ``ReaderTextSizes/body`` is multiplied by.
    public var body: Double
    /// What ``ReaderTextSizes/heading`` is multiplied by.
    public var heading: Double
    /// What ``ReaderTextSizes/dateline`` is multiplied by.
    public var dateline: Double
    /// What ``ReaderTextSizes/footnote`` is multiplied by.
    public var footnote: Double
    /// The size of the host's own text at this size, in points, which a document's doesn't pass. At iOS's largest, Extra
    /// Large would be 59 points under lists and menus at 53.
    public var hostBody: Double
    /// Whether it's one of the device's sizes for accessibility, for which the page's lines, margins and cards make room.
    public var isForAccessibility: Bool

    /// A scale of a host's own.
    public init(body: Double, heading: Double, dateline: Double, footnote: Double, hostBody: Double,
                isForAccessibility: Bool) {
        self.body = body
        self.heading = heading
        self.dateline = dateline
        self.footnote = footnote
        self.hostBody = hostBody
        self.isForAccessibility = isForAccessibility
    }

    /// The page's sizes for `choice` at this scale. Where the text would pass the host's own, all four are held back by the
    /// same part, so that a heading stays larger than the text under it. None is smaller than `choice` alone would make it.
    public func sizes(for choice: TextSizePreference) -> ReaderTextSizes {
        let usual = ReaderTextSizes(choice)
        let grown = Double(usual.body) * body
        let part = min(1, max(hostBody, Double(usual.body)) / grown)
        func size(_ usual: Int, _ factor: Double) -> Int {
            max(usual, Int((Double(usual) * factor * part).rounded()))
        }
        return ReaderTextSizes(body: size(usual.body, body), heading: size(usual.heading, heading),
                               dateline: size(usual.dateline, dateline), footnote: size(usual.footnote, footnote))
    }
}
