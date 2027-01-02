// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftUI
#if os(iOS)
import UIKit
#endif

// MARK: - HTMLTemplate

/// Assembles a complete HTML document from a `FRUSDocumentRenderModel` and the current
/// app theme, built by FRUSCoreKit's `ReaderPage`.
///
/// The output is a full `<!DOCTYPE html>` document (not a fragment) suitable for
/// loading directly into `WKWebView` via `loadHTMLString(_:baseURL:)`.
///
/// ## Structure
/// ```
/// <!DOCTYPE html>
/// <html lang="en">
/// <head>
///   <style>
///     :root { /* CSS variables from FRUSTheme.cssVariables */ }
///     /* static layout and typography CSS (documentCSS) */
///   </style>
/// </head>
/// <body>
///   <!-- FRUSRenderNodeHTMLSerializer output -->
/// </body>
/// </html>
/// ```
///
/// ## CSS layering
/// - **Dynamic layer** (`FRUSTheme.cssVariables`): CSS custom properties for colors,
///   font sizes, and font family. Updated whenever the system appearance or the user's
///   text-size preference changes.
/// - **Static layer** (`HTMLTemplate.documentCSS`): Layout, typography rules, table
///   styles, editorial note decoration, and footnote popover styles. All values
///   reference `var(--...)` custom properties; no hard-coded colors or sizes.
///
/// ## Session history
///   1.0 — Session 141: initial implementation; CSS inlined as Swift string constant.
///          Session 146 will refactor `HTMLCollectionExporter` to use this template,
///          and `frus-print.css` will be added as an additional CSS layer.
///   1.1 — FRUSCoreKit, part 1: the fragment is written by `FRUSRenderNodeHTMLSerializer.reader`,
///          FRUSCoreKit's name for the reader's serializer settings, which do not change
///   1.2 — Session 2026-10-05 (FRUS Explorer Light, S8a): the page, `documentCSS` and `figureCSS`
///          moved to FRUSCoreKit's `ReaderPage`, which `build`, `documentCSS` and `figureCSS`
///          forward to with the same bytes, so FRUS Explorer Light serves the app's page
///   1.3 — #1665: `build` takes the column's measure, from the reader's Reading Width
///   1.4 — 2026-12-31 (row L207; the owner's answer 1058): `build` adds a line under each highlight color, for a reader who
///          turns on *Differentiate Without Color*
///   1.5 — 2026-12-31 (row L201; the owner's answers 1090, 1091, 1094 and 1111): `build` takes iOS's text size, as a scale on top
///          of the reader's own choice (`ReaderTextScale`), and can put each table in a box that scrolls by itself. A footnote's
///          card stays on the screen on every page (`ReaderPage.cardsInViewCSS`)
///   1.6 — 2026-12-31 (row L216; the owner's answer 1109): on every page a passage that needs review has a line over its words
///          (`ReaderPage.reviewLineCSS(appearance:)`)
enum HTMLTemplate {

    // MARK: - Public API

    /// Builds a complete HTML document for the given model and app theme.
    ///
    /// - Parameters:
    ///   - model: The render model to display.
    ///   - colorScheme: The current `ColorScheme` from the SwiftUI environment.
    ///   - textSize: The user's text size preference (defaults to `.medium`).
    ///   - measure: The column's greatest width (defaults to `.classic`, 70ch). The reader passes
    ///     its Reading Width's measure on this device (#1665).
    ///   - linesUnderHighlights: Whether each highlight color has a line of its own under the words
    ///     (`ReaderPage.highlightLinesCSS`).
    ///   - textScale: What the text size set in iOS's Settings makes of `textSize` (`ReaderTextScale.init(_:)`), or `nil`
    ///     where it makes nothing of it, as on a Mac.
    ///   - boxesTables: Whether each table stands in a box that scrolls sideways by itself where it's wider than the page, its
    ///     title staying in view (`ReaderPage.tableBoxCSS`, `ReaderPage.tableTitleInViewCSS`).
    /// - Returns: A `String` suitable for `WKWebView.loadHTMLString(_:baseURL:)`.
    static func build(
        model: FRUSDocumentRenderModel,
        colorScheme: ColorScheme,
        textSize: TextSizePreference = .medium,
        measure: ReaderMeasure = .classic,
        linesUnderHighlights: Bool = false,
        textScale: ReaderTextScale? = nil,
        boxesTables: Bool = false
    ) -> String {
        // What this page has besides the stylesheet that every host's has, each in a style of its own at the head's end. A
        // footnote's card that stays on the screen is every page's (L201), and so is the line over a passage that needs review.
        let appearance = ReaderAppearance(colorScheme)
        var styles = [ReaderPage.cardsInViewCSS, ReaderPage.reviewLineCSS(appearance: appearance)]
        if linesUnderHighlights { styles.append(ReaderPage.highlightLinesCSS) }
        if boxesTables { styles += [ReaderPage.tableBoxCSS, ReaderPage.tableTitleInViewCSS] }
        if let textScale { styles.append(ReaderPage.largeTextCSS(for: textSize, at: textScale)) }
        // FRUSCoreKit's `ReaderPage.build`, with the reader's serializer: classification chips on
        // source footnotes (Source Explorer Phase 5), which exports leave off, and figure images
        // named by `frusexplorer://figure/` URLs (#1516), which `FRUSURLSchemeHandler` answers from
        // the device's figure store.
        return ReaderPage.build(model: model, appearance: appearance, textSize: textSize,
                                measure: measure, serializer: boxesTables ? .readerBoxingTables : .reader,
                                head: styles.map { "<style>\n\($0)\n</style>\n" }.joined())
    }

    // MARK: - Static CSS

    /// The rules a figure is drawn by (#1516): `ReaderPage.figureCSS`, in FRUSCoreKit.
    static var figureCSS: String { ReaderPage.figureCSS }

    /// The reader's stylesheet: `ReaderPage.documentCSS`, in FRUSCoreKit.
    static var documentCSS: String { ReaderPage.documentCSS }
}

#if os(iOS)
// MARK: - ReaderTextScale from iOS

extension ReaderTextScale {

    /// What the text size set in iOS's Settings makes of a document's text, or `nil` at the usual size, Large, and at the three
    /// under it: there the page has the reader's own choice alone (the owner's answers 1090 and 1091).
    ///
    /// Each of the page's sizes grows as the system's own style nearest to it does: the text as *Body*, a heading as *Title 2*,
    /// the dateline as *Subheadline*, and the footnotes as *Footnote*. The factors are of the styles' point sizes, where
    /// `UIFontMetrics` goes by their line heights, so that a document at Medium stands to a list as it does at the usual size.
    init?(_ size: DynamicTypeSize) {
        guard size > .large else { return nil }
        let usual = UITraitCollection(preferredContentSizeCategory: .large)
        let asked = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(size))
        func points(_ style: UIFont.TextStyle, _ traits: UITraitCollection) -> Double {
            UIFont.preferredFont(forTextStyle: style, compatibleWith: traits).pointSize
        }
        func grown(_ style: UIFont.TextStyle) -> Double { points(style, asked) / points(style, usual) }
        self.init(body: grown(.body), heading: grown(.title2), dateline: grown(.subheadline), footnote: grown(.footnote),
                  hostBody: points(.body, asked), isForAccessibility: size.isAccessibilitySize)
    }
}
#endif
