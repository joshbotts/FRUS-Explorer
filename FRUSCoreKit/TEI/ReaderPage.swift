// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - ReaderAppearance

/// The reader's two palettes, which `ReaderPage.cssVariables(appearance:textSize:)` writes. The app
/// takes one from SwiftUI's colour scheme (`ReaderAppearance.init(_:)`, in `FRUSTheme.swift`); a host
/// outside the app from its request.
///
/// Version history:
///   1.0 — Session 2026-10-05 (FRUS Explorer Light, S8a): initial implementation
public enum ReaderAppearance: String, CaseIterable, Sendable {
    case light, dark
}

// MARK: - ReaderMeasure

/// The greatest width of the reader's column, in `ch`, which `ReaderPage.cssVariables` writes as
/// `--reader-measure` (#1665).
///
/// The host chooses it: the app from the reader's Reading Width and the device, a host outside
/// the app however it likes. In `ch`, the width of the font's "0", so a measure keeps the same
/// number of characters a line at every text size. The column's padding is inside it, since the
/// page's boxes are `border-box`: 70ch at Medium text is 606 px, 96 of them padding.
///
/// Measured on the Long Telegram (frus1946v06/d475) at Medium text, on the reader's page in WebKit
/// under iOS 27.0 (the iPhone 17 simulator) and macOS 27.0, alike to the line on both: 60ch holds
/// a mean 63 characters a line, 70ch 77, 87ch 100 and 120ch 145. From Small to Extra Large text
/// each figure moves by at most 11 (120ch: 142 to 152).
///
/// Version history:
///   1.0 — #1665: initial implementation
public struct ReaderMeasure: Hashable, Sendable {

    /// The measure in `ch`.
    public let ch: Int

    /// A measure of `ch` characters' width.
    public init(ch: Int) {
        self.ch = ch
    }

    /// 70ch, the one measure the page had from 2026-08-14 to #1665, and its measure where a host
    /// names none: a mean 77 characters a line at Medium.
    public static let classic = ReaderMeasure(ch: 70)

    /// The measure as a CSS length.
    public var css: String { "\(ch)ch" }
}

// MARK: - ReaderPage

/// The reader's page: a complete `<!DOCTYPE html>` document around a serializer's fragment, with
/// the theme's CSS variables and the reader's stylesheet in its head, suitable for loading directly
/// into `WKWebView` via `loadHTMLString(_:baseURL:)`, or for a browser.
///
/// ## Structure
/// ```
/// <!DOCTYPE html>
/// <html lang="en">
/// <head>
///   <style>
///     :root { /* cssVariables(appearance:textSize:) */ }
///     /* documentCSS */
///   </style>
///   <!-- head, when a host passes one -->
/// </head>
/// <body>
///   <!-- the serializer's fragment, one line -->
/// </body>
/// </html>
/// ```
///
/// Version history:
///   1.0 — Session 2026-10-05 (FRUS Explorer Light, S8a): the app's `HTMLTemplate` page and
///          stylesheets and `FRUSTheme.cssVariables(colorScheme:textSize:)` moved here, which the app's
///          names forward to with the same bytes, so FRUS Explorer Light serves the app's page. A host
///          passes its own serializer (`FRUSRenderNodeHTMLSerializer.reader(figureURL:)`) and `head`
///   1.1 — Session 2026-10-06 (FRUS Explorer Light, S9b): the page meets WCAG 2.2 AA contrast. The
///          accent, person-name and light secondary colours are at least 4.5:1 against the page and
///          the editorial note's tint in both palettes, and person and cross-reference links are
///          underlined, so they differ from the text around them by more than colour (1.4.1)
///   1.2 — Session 2026-10-08: on paper the person and cross-reference links print without their
///          underline (`@media print`), the owner's answer to the question #1578 left open. The
///          screen is unchanged. The rule reaches the Mac's File ▸ Print, which prints the reader's
///          own web view, and a collection's HTML export when a browser prints it
///   1.3 — Session 2026-10-09: #1602 — two places #1578 left under 4.5:1. Text inside one of the
///          reader's highlights is drawn in `--color-highlight-text`, since a link over a tint was
///          as low as 2.00:1; and the wash behind a footnote a cross-reference arrives at is
///          `--color-accent-wash`, a variable the stylesheet had always named and the palette never
///          defined, now light enough (and in the dark palette blue enough) for every text colour
///   1.4 — #1599: `.named-references` and `.named-list`, the two lists the reader writes below a
///          document that names its people and terms on `@ana`. No colour is new
///   1.5 — #1665: the column's measure is `--reader-measure`, which the host sets
///          (`ReaderMeasure`), where it was a fixed 70ch; a host that sets none gets 70ch
///   1.6 — 2026-11-11 (FRUS Explorer Light, S21b's follow-up): on screen, a cross-reference or
///          person link in a list item of links alone (`li.links-only`, which the serializer writes),
///          as an index entry whose page numbers the TEI prints with no comma, is a box at least
///          24 px square, so it meets WCAG 2.2's 2.5.8 (Target Size (Minimum)), which FRUS Explorer
///          Light's axe check found frus1961-63v06's index failing. No colour and no other rule is
///          new, and the printed page is unchanged
///   1.7 — 2026-11-12 (FRUS Explorer Light, S21b's follow-up): the box takes a gloss link in such an
///          item, whose dotted rule is then a dotted underline under the term, and the links of the
///          named lists, one to a line about 22.6 px apart at Medium; a footnote marker beside such
///          links, whose box had no height, is a box 24 px square, its number at the top. No colour
///          is new, and the printed page is unchanged
///   1.8 — R6a (F6): the stylesheet's comment on an index entry's landing says the script brings
///          the entry's first line into view, as it now does, not its centre; no rule changed
///   1.9 — L146 (#2275): the classification chip wraps where it is wider than its note, where it
///          never wrapped, so a long marking no longer pushes the page or its popover sideways; it
///          takes its note's size, where it was 85% of it (the owner's answer 659); and its corners
///          are 1em round, so a chip of one line is the capsule it was. `.visually-hidden` is new:
///          words a screen reader says and the page draws nowhere, left out of a selection, as the
///          chip's words before it. No colour is new
///   1.10 — 2026-12-31 (row L207; the owner's answers 963 and 1058): the page paints highlights in purple, teal and
///          gray too, and `highlightLinesCSS` gives each color but gray a line of its own under the words, for a reader
///          who turns on Differentiate Without Color. It is no part of `documentCSS`: a host adds it to the page's head
///   1.11 — 2026-12-31 (row L201): three more styles that a host may add: the page's sizes for a reader who has asked their
///          device for larger text (`largeTextCSS(for:at:)`), a footnote's card that stays on the screen
///          (`cardsInViewCSS`), and the box a wide table scrolls in (`tableBoxCSS`, from the collection's export), under a
///          title that stays (`tableTitleInViewCSS`). A page whose host adds none is the page it was
///   1.12 — 2026-12-31 (row L216; the owner's answer 1109): one more, a line over the words of a passage that needs review
///          (`reviewLineCSS(appearance:)`)
///   1.13 — 2027-01-01 (row L217; the owner's answer 1143): a card in `cardsInViewCSS` keeps its own width, and opens to the left
///          of its number where there's no room on the right
public enum ReaderPage {

    // MARK: - Page

    /// Builds the reader's page for `model`.
    ///
    /// - Parameters:
    ///   - model: The render model to display.
    ///   - appearance: The palette, `.light` by default.
    ///   - textSize: The body text size, `.medium` by default.
    ///   - measure: The column's greatest width, `.classic` (70ch) by default (#1665).
    ///   - serializer: What writes the fragment: `FRUSRenderNodeHTMLSerializer.reader`, the app's, by
    ///     default.
    ///   - head: Markup a host adds at the end of the head, such as its scripts, each line ending in
    ///     a newline. Empty by default, which adds nothing.
    /// - Returns: The page, whose body is the fragment alone between `<body>\n` and `\n</body>`.
    public static func build(
        model: FRUSDocumentRenderModel,
        appearance: ReaderAppearance = .light,
        textSize: TextSizePreference = .medium,
        measure: ReaderMeasure = .classic,
        serializer: FRUSRenderNodeHTMLSerializer = .reader,
        head: String = ""
    ) -> String {
        let fragment = serializer.serialize(model)
        let cssVars  = cssVariables(appearance: appearance, textSize: textSize, measure: measure)
        return """
        <!DOCTYPE html>
        <html lang="en">
        <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
          <style>
        \(cssVars)
        \(documentCSS)
          </style>
        \(head)</head>
        <body>
        \(fragment)
        </body>
        </html>
        """
    }

    // MARK: - CSS variables

    /// Returns a CSS `:root { }` block containing all custom properties consumed by
    /// ``documentCSS``.
    ///
    /// Called by ``build(model:appearance:textSize:measure:serializer:head:)``, which the app's
    /// `HTMLTemplate.build(model:colorScheme:textSize:measure:)` calls whenever the model, system
    /// appearance, or user text-size or reading-width preference changes. Because `WKWebView` is reloaded on each
    /// signature change, no JavaScript injection is required to update the theme at runtime — the
    /// full HTML string is rebuilt with the new variables.
    ///
    /// ## Color palette
    /// Colors are hardcoded RGBA values modelled on the iOS/macOS system appearance
    /// semantics for the given appearance. This avoids the complexity of resolving
    /// SwiftUI `Color` or `NSColor`/`UIColor` semantic colors through the platform
    /// appearance APIs. Every text colour meets WCAG 2.2 AA for small text, 4.5:1, against
    /// `--color-background` and against `--color-editorial-bg` laid over it, in both palettes;
    /// the accent and person-name colours are darker (light) or brighter (dark) than the
    /// system blue and teal they started from for that reason. `ReaderPageTests` computes the
    /// ratios from this block.
    ///
    /// ## Variable inventory
    /// | Variable                    | Usage                                      |
    /// |-----------------------------|--------------------------------------------|
    /// | `--color-primary`           | Body text                                  |
    /// | `--color-secondary`         | Dateline, Footnotes heading, broken refs,  |
    /// |                             | classification chip, supplied and sic text,|
    /// |                             | figure placeholder, attachment rule        |
    /// | `--color-footnote-text`     | Visible footnote-list body text            |
    /// | `--color-accent`            | Links, footnote markers and labels         |
    /// | `--color-background`        | Page background, footnote popover bg       |
    /// | `--color-editorial-border`  | Left border of editorial note blocks       |
    /// | `--color-editorial-bg`      | Background tint of editorial note blocks   |
    /// | `--color-pers-name`         | Person name link color (teal)              |
    /// | `--color-highlight-text`    | All text inside one of the reader's        |
    /// |                             | highlights                                 |
    /// | `--color-accent-wash`       | The wash behind a footnote a               |
    /// |                             | cross-reference arrived at                 |
    /// | `--color-table-border`      | Table cell borders and footnote outlines   |
    /// | `--font-size-body`          | Paragraph text; derived from `textSize`    |
    /// | `--font-size-heading`       | h2.doc-heading (≈ 1.28× body)             |
    /// | `--font-size-dateline`      | p.dateline (≈ 0.86× body)                 |
    /// | `--font-size-footnote`      | aside.footnote content (≈ 0.78× body)     |
    /// | `--font-family`             | System font stack                          |
    /// | `--reader-measure`          | The column's greatest width (#1665)        |
    ///
    /// - Parameters:
    ///   - appearance:  `.light` or `.dark`; the app passes SwiftUI's colour scheme.
    ///   - textSize:    The user's body-text size preference. Defaults to `.medium`.
    ///   - measure:     The column's greatest width. Defaults to `.classic`, 70ch.
    public static func cssVariables(
        appearance: ReaderAppearance,
        textSize: TextSizePreference = .medium,
        measure: ReaderMeasure = .classic
    ) -> String {
        let dark = appearance == .dark

        // ── Colors ────────────────────────────────────────────────────────────
        // WCAG 2.2 AA: the reader's text is small text for WCAG — the body runs from 12px (Small)
        // to 19px (Extra Large), the dateline and the footnotes smaller, and a heading is 18px at
        // weight 600 at Medium — so each text colour must reach 4.5:1 against the page AND against
        // the editorial note's tint laid over it, the lower of the two. An alpha colour is measured
        // as it composites over each. The comments below give the ratios, page then editorial
        // note; `ReaderPageTests` computes them from this block, for every text colour, and fails
        // under 4.5.
        let primary            = dark ? "rgba(255,255,255,0.88)" : "rgba(0,0,0,0.85)"
        // The dateline, the Footnotes heading, broken references and the classification chip.
        // Light, 60% black: 5.74 / 5.51 (it was 50%, 3.98 / 3.87). Dark, 52% white: 5.48 / 5.04.
        let secondary          = dark ? "rgba(255,255,255,0.52)" : "rgba(0,0,0,0.60)"
        // Footnote body text is small (≈0.785× body), so it needs more contrast
        // than ordinary secondary text to stay legible — most noticeably in dark
        // mode, where 52% white at footnote size is hard to read.
        let footnoteText       = dark ? "rgba(255,255,255,0.78)"  : "rgba(0,0,0,0.68)"
        // Links, the footnote markers and the footnote list's numbers. In light mode a darker blue
        // than the system blue it started from, rgb(0,122,255), which was 4.02 / 3.52; in dark mode
        // a lighter one than the dark systemBlue, rgb(10,132,255), which was 4.66 / 3.97. Now
        // 5.57 / 4.87 light and 6.01 / 5.11 dark.
        let accent             = dark ? "rgb(64,156,255)" : "rgb(0,102,204)"
        let background         = dark ? "rgb(28,28,30)"           : "rgb(255,255,255)"
        let editorialBorder    = dark ? "rgba(160,120,230,0.60)"  : "rgba(140,0,140,0.50)"
        let editorialBg        = dark ? "rgba(160,120,230,0.12)"  : "rgba(128,0,128,0.07)"
        // Person-name links: teal, darker in light mode and brighter in dark mode than the one
        // teal both palettes shared, rgb(0,150,136), which was 3.67 / 3.22 light and 4.63 / 3.94
        // dark. Now 5.32 / 4.66 light and 6.45 / 5.49 dark.
        let persName           = dark ? "rgb(0,179,161)" : "rgb(0,121,107)"
        // #1602: text inside one of the reader's highlights, whatever colour it has outside one.
        // The tints (`::highlight(frus-…)` below) are the highlight colours every export shares
        // (`HighlightColor.tint`), and over them a link falls to 2.58 (light, purple) and 2.00 (dark,
        // yellow), secondary text to 2.76 (dark, yellow), and body text itself to 4.35 on a yellow
        // highlight inside an editorial note in the dark palette. Full black and full white are at
        // least 9.75 / 8.85 light (purple) and 5.67 / 5.08 dark (yellow) over every tint, on the page
        // and in an editorial note.
        let highlightText      = dark ? "rgb(255,255,255)" : "rgb(0,0,0)"
        // #1602: the wash behind a footnote a cross-reference arrived at (`fn-arrived-flash`). The
        // stylesheet named this variable and no palette defined it, so both palettes drew its
        // fallback, rgba(120,170,255,0.35), over which the note's number and any link in the note
        // were 4.22 light and 2.97 dark, and a person's name 4.03 and 3.19. Every text colour over
        // the wash is now at least 4.63 light and 4.64 dark.
        //
        // The price is a fainter wash, and the arithmetic sets it: for a person's name to keep
        // 4.5:1 a light wash can be no more than 1.18:1 from the page, and for a link to keep it
        // a dark wash no more than 1.34:1. The old wash was 1.32:1 and 2.02:1. The light one is
        // the same blue at half the strength (1.15:1); the dark one is a deeper blue (1.30:1),
        // since blue adds the least luminance for the colour it shows.
        let accentWash         = dark ? "rgba(40,90,255,0.28)" : "rgba(120,170,255,0.18)"
        let tableBorder        = dark ? "rgba(255,255,255,0.20)"  : "rgba(0,0,0,0.18)"

        // ── Typography ────────────────────────────────────────────────────────
        let sizes     = ReaderTextSizes(textSize)      // e.g. 14, 18, 12 and 11
        let fontStack = "-apple-system, 'Helvetica Neue', Helvetica, Arial, sans-serif"

        return """
        :root {
          --color-primary:           \(primary);
          --color-secondary:         \(secondary);
          --color-footnote-text:     \(footnoteText);
          --color-accent:            \(accent);
          --color-background:        \(background);
          --color-editorial-border:  \(editorialBorder);
          --color-editorial-bg:      \(editorialBg);
          --color-pers-name:         \(persName);
          --color-highlight-text:    \(highlightText);
          --color-accent-wash:       \(accentWash);
          --color-table-border:      \(tableBorder);
          --font-size-body:          \(sizes.body)px;
          --font-size-heading:       \(sizes.heading)px;
          --font-size-dateline:      \(sizes.dateline)px;
          --font-size-footnote:      \(sizes.footnote)px;
          --font-family:             \(fontStack);
          --reader-measure:          \(measure.css);
        }
        """
    }

    // MARK: - Static CSS
    //
    // The stylesheet could be moved to a resource (`frus-document.css`) if live-editing it during
    // development became a priority; inline keeps the build simple, and the kit reads no bundle.

    /// The rules a figure is drawn by (#1516), part of ``documentCSS`` — so the collection HTML
    /// export and its preview, which embed that stylesheet and draw the same markup, have them too.
    ///
    /// A figure between blocks is a centred block; one inside a line (`in-line`) is an
    /// inline-block, so a shipper's mark sits in its table cell's line and a chart in a sentence
    /// takes a line of its own only when it is wider than what is left of the line. An image
    /// never exceeds its column. The head is above the image and the captions under it, each on
    /// a line of its own, the head in italics as history.state.gov prints one. The placeholder
    /// is hidden until the figure is marked `missing` — the reader's `<img onerror>` — or has no
    /// image element at all, which is how every other caller prints it.
    ///
    /// All of a figure is data-skip, and deliberately not `user-select: none`, for the reason
    /// the list parts give above: kSelectionJS moves an endpoint inside one to the first letter
    /// after it.
    public static let figureCSS = """
    /* ─── Figures (#1516) ───────────────────────────────────────────────────── */
        .frus-figure {
          display: block;
          margin: 1.25em 0;
          text-align: center;
        }
        .frus-figure.in-line {
          display: inline-block;
          margin: 0;
          max-width: 100%;
          vertical-align: middle;
        }
        /* A figure the TEI puts between two list items stands between them. */
        .list-aside > .frus-figure.in-line,
        .list-trailing > .frus-figure.in-line {
          display: block;
          margin: 0.5em 0;
        }
        /* White behind the image whatever the theme: the corpus's figures are scans and line
           drawings made for a white page, and one with a transparent ground would lose its black
           lines on the dark theme's background. */
        .frus-figure img.figure-image {
          display: block;
          max-width: 100%;
          height: auto;
          margin: 0 auto;
          background-color: #fff;
        }
        .frus-figure .figure-head,
        .frus-figure .figure-caption {
          display: block;
          font-size: 0.92em;
        }
        .frus-figure .figure-head { font-style: italic; margin-bottom: 0.4em; }
        .frus-figure figcaption,
        .frus-figure.in-line .figure-caption { margin-top: 0.4em; }
        .frus-figure .figure-missing { color: var(--color-secondary, #666); }
        .frus-figure img.figure-image + .figure-missing { display: none; }
        .frus-figure.missing img.figure-image { display: none; }
        .frus-figure.missing img.figure-image + .figure-missing { display: inline; }
    """

    /// Layout and typography CSS that references CSS custom properties set by
    /// ``cssVariables(appearance:textSize:)``.  All color and size values use `var(--...)` so
    /// the stylesheet works correctly in both light and dark mode and at every
    /// user text-size preference without modification.
    public static let documentCSS = """
    /* ─── Reset ────────────────────────────────────────────────────────────── */
    *, *::before, *::after { box-sizing: border-box; }

    html, body {
      margin: 0;
      padding: 0;
      background-color: var(--color-background);
      color: var(--color-primary);
      font-family: var(--font-family);
      font-size: var(--font-size-body);
      line-height: 1.65;
      -webkit-text-size-adjust: none;
    }

    /* ─── Document wrapper ──────────────────────────────────────────────────── */
    /* A maximum measure, reversing the earlier "no max-width, the user can resize freely"
       decision. The 2026-08-14 UI review (X-1, the package's one CRITICAL, filed on Mac and
       iPad independently) measured the consequence of that freedom: ~150-300 characters per
       line on a resized Mac window, ~190 on a 13-inch iPad. The measure is in ch, so it tracks
       the reader's own font size, and margin:auto keeps the column centered, so a wide window
       adds margin rather than line length. Since #1665 the host sets it (--reader-measure), so
       iPad and the Mac read a wider column than a phone and the reader can choose another;
       a page with no measure set keeps the 70ch it had. */
    .frus-document {
      max-width: var(--reader-measure, 70ch);
      margin: 0 auto;
      padding: 24px 48px 48px;
    }

    /* ─── Heading ───────────────────────────────────────────────────────────── */
    h2.doc-heading {
      font-size: var(--font-size-heading);
      font-weight: 600;
      line-height: 1.3;
      margin: 0 0 0.65em;
      color: var(--color-primary);
    }

    /* ─── Dateline ──────────────────────────────────────────────────────────── */
    p.dateline {
      font-size: var(--font-size-dateline);
      color: var(--color-secondary);
      margin: 0 0 1.25em;
    }

    /* ─── Body paragraphs ───────────────────────────────────────────────────── */
    p.body {
      margin: 0 0 0.875em;
    }

    /* ─── Letter blocks ─────────────────────────────────────────────────────── */
    .letter-opener,
    .letter-closer {
      margin-bottom: 0.875em;
    }

    p.salutation {
      margin-bottom: 0.5em;
      font-style: italic;
    }

    /* ─── Editorial notes ───────────────────────────────────────────────────── */
    .editorial-note {
      border-left: 3px solid var(--color-editorial-border);
      background-color: var(--color-editorial-bg);
      padding: 0.75em 1em;
      margin: 1em 0;
      border-radius: 0 4px 4px 0;
    }

    .editorial-note p.body:last-child { margin-bottom: 0; }

    /* ─── Attachments ───────────────────────────────────────────────────────── */
    section.attachment {
      border-top: 1.5px solid var(--color-secondary);
      margin-top: 2.5em;
      padding-top: 1.75em;
    }

    h3.attachment-heading {
      font-size: calc(var(--font-size-body) * 1.1);
      font-weight: 600;
      margin: 0 0 0.7em;
      line-height: 1.3;
    }

    /* ─── Emphasis ──────────────────────────────────────────────────────────── */
    /* `<hi rend="strong">` reaches here as <strong> (#1323). Pin the weight: WebKit's UA
       default is `bolder`, which is RELATIVE, so inside the 600-weight headings above it
       resolves to 900 — and OH wraps 1,004 whole attachment heads in `strong` (820
       documents), which would then print visibly heavier than the same head in a volume
       that does not wrap it. 700 everywhere, inherited inside a heading. */
    strong { font-weight: 700; }
    h2.doc-heading strong,
    h3.attachment-heading strong { font-weight: inherit; }

    /* ─── Title page ────────────────────────────────────────────────────────── */
    .title-page {
      text-align: center;
      padding: 2em 0;
    }

    /* ─── Tables ────────────────────────────────────────────────────────────── */
    .frus-table {
      border-collapse: collapse;
      width: 100%;
      margin: 1em 0;
      font-size: 0.92em;
    }

    .frus-table td {
      border: 1px solid var(--color-table-border);
      padding: 0.4em 0.65em;
      vertical-align: top;
    }

    /* #1495: the caption the volume printed above a table — its title, often its units
       (Millions of Dollars). Above the table, in italics, from its left edge, as
       history.state.gov prints a table's head (its tei-head2 rule); <caption> centres by
       default. data-skip, like a list's heading, so kSelectionJS moves an endpoint inside it
       to the first cell's first letter (ListLabelSelectionTests). */
    .frus-table > caption.table-caption {
      caption-side: top;
      text-align: left;
      font-style: italic;
      padding: 0 0 0.35em;
    }

    \(figureCSS)

    /* ─── Lists ─────────────────────────────────────────────────────────────── */
    .frus-list {
      margin: 0.5em 0 0.875em;
      padding-left: 1.5em;
    }

    .frus-list.simple {
      list-style: none;
      padding-left: 0;
    }

    .frus-list li { margin-bottom: 0.3em; }

    /* #1371: a list's own heading (SUBJECT, PARTICIPANTS:) and the label the volume printed
       beside each item ((1), 2., a.). The label goes where the bullet went, so a labelled list
       has no bullet. It FLOATS into the list's left padding rather than sitting inline, because
       11,343 labelled items open with a <p>: an inline label would take a line of its own above
       the paragraph. A label wider than the padding pushes the item's first line right instead
       of overlapping it. */
    .list-heading {
      font-weight: 600;
      margin: 0.875em 0 0.25em;
    }
    .list-heading + .frus-list { margin-top: 0; }

    .frus-list.labelled {
      list-style: none;
      padding-left: 2.4em;
    }

    .frus-list.labelled > li > .list-label {
      float: left;
      min-width: 2.4em;
      margin-left: -2.4em;
      padding-right: 0.35em;
    }

    /* All four parts are data-skip, and deliberately NOT user-select: none. An endpoint inside
       one has no flat-text offset; kSelectionJS moves it to the item's first letter instead
       (ListLabelSelectionTests). user-select: none was measured first and fixed nothing —
       caretRangeFromPoint still placed the caret inside the label — while it dropped the labels
       from the selection's own text (getSelection().toString(), which Look Up receives). */

    /* ─── Inline formatting ─────────────────────────────────────────────────── */
    .small-caps { font-variant: small-caps; }
    .underline  { text-decoration: underline; }

    .supplied {
      font-style: italic;
      color: var(--color-secondary);
    }

    s.sic {
      text-decoration: line-through;
      color: var(--color-secondary);
    }

    em.formula {
      font-family: Georgia, 'Times New Roman', serif;
    }

    /* ─── Interactive links ─────────────────────────────────────────────────── */
    /* Each link is marked by more than its colour (WCAG 1.4.1): against the body text around it
       none reaches the 3:1 that colour alone would need. Person and cross-reference links carry a
       quiet underline, the font's own thickness set a little below the baseline, which thickens
       on hover; a gloss keeps its dotted rule, which turns solid. */
    a.pers-name {
      color: var(--color-pers-name);
      text-decoration: underline;
      text-decoration-thickness: from-font;
      text-underline-offset: 0.15em;
      cursor: pointer;
    }
    a.pers-name:hover { text-decoration-thickness: 0.125em; }

    a.gloss {
      color: var(--color-accent);
      text-decoration: none;
      border-bottom: 1px dotted var(--color-accent);
      cursor: pointer;
    }
    a.gloss:hover { border-bottom-style: solid; }

    a.cross-ref {
      color: var(--color-accent);
      text-decoration: underline;
      text-decoration-thickness: from-font;
      text-underline-offset: 0.15em;
      cursor: pointer;
    }
    a.cross-ref:hover { text-decoration-thickness: 0.125em; }

    /* A list item of links alone, which the serializer writes as `li.links-only`: a table of
       contents' line ("Preface III"), a name alone in a list of participants, or an index entry
       whose page numbers the TEI prints with no comma between them ("Davis, Richard H., 18n 24n
       131n", frus1961-63v06). It holds no text but its links, so WCAG 2.2's inline exception does
       not reach them: each must be a target 24 px square, or stand 24 px clear of the next (2.5.8,
       Target Size (Minimum)). Drawn inline, one is as tall as its font, about 16 px at Medium, and
       a space from the next, and at Small the items' lines stand 23.4 px apart; to axe in Chromium
       a page number with a note's italic n is two boxes, the n's 8 px wide. So on screen each
       cross-reference, person and gloss link of such an item, or in formatting around one, is a box
       at least 24 px square, set at the top of its line so that a list's bullet stays beside a long
       title's first line. A line holding one grows by about a pixel at Medium and four at Small, a
       page number narrower than 24 px gains the room after it, a link longer than its line wraps
       inside its box with what follows it on the next line, and the underline stays under the text.
       A gloss's dotted rule, a border, would sit at the foot of its box and run its width, so there
       it is a dotted underline, under the term and as wide. The persons and terms a document names
       on its @ana, listed below it one to a line at the footnotes' size, are links alone too, and
       are drawn the same way. A footnote marker beside such links, whose line-height of 0 leaves
       its box no height, so that axe finds no target there, is a box 24 px square too, its number
       at the top, where a raised number sits. On paper, where there is nothing to follow, the links
       print inline as before, as does a link with a comma, a dash or a word beside it in its item. */
    @media screen {
      .frus-list > li.links-only > a.cross-ref,
      .frus-list > li.links-only > a.pers-name,
      .frus-list > li.links-only > a.gloss,
      .frus-list > li.links-only > * > a.cross-ref,
      .frus-list > li.links-only > * > a.pers-name,
      .frus-list > li.links-only > * > a.gloss,
      .named-list > li > a.pers-name,
      .named-list > li > a.gloss {
        display: inline-block;
        min-width: 24px;
        min-height: 24px;
        vertical-align: top;
      }
      .frus-list > li.links-only > a.gloss,
      .frus-list > li.links-only > * > a.gloss,
      .named-list > li > a.gloss {
        border-bottom: none;
        text-decoration: underline dotted;
        text-decoration-thickness: 1px;
        text-underline-offset: 0.2em;
      }
      .frus-list > li.links-only > a.gloss:hover,
      .frus-list > li.links-only > * > a.gloss:hover,
      .named-list > li > a.gloss:hover {
        text-decoration-style: solid;
      }
      .frus-list > li.links-only > button.fn-marker,
      .frus-list > li.links-only > * > button.fn-marker {
        display: inline-flex;
        align-items: flex-start;
        min-width: 24px;
        min-height: 24px;
        line-height: 1;
        vertical-align: top;
      }
    }

    /* On paper there is nothing to follow, and an underline in a printed document reads as the
       writer's own emphasis, so the two links print without theirs. They keep their colour. */
    @media print {
      a.pers-name, a.cross-ref { text-decoration: none; }
    }

    /* Unresolvable cross-reference (issue #240): muted, dotted underline, help cursor,
       and a superscript marker so it reads as broken without relying on colour alone. */
    a.cross-ref-broken {
      color: var(--color-secondary);
      text-decoration: none;
      border-bottom: 1px dotted var(--color-secondary);
      cursor: help;
    }
    a.cross-ref-broken .cross-ref-broken-mark {
      font-size: 0.72em;
      vertical-align: super;
      margin-left: 1px;
    }

    /* ─── Footnote markers ──────────────────────────────────────────────────── */
    button.fn-marker {
      -webkit-appearance: none;
      appearance: none;
      background: none;
      border: none;
      padding: 0 1px;
      margin: 0;
      color: var(--color-accent);
      font-size: 0.72em;
      vertical-align: super;
      line-height: 0;
      cursor: pointer;
      font-family: var(--font-family);
    }

    /* ─── Footnote popovers (HTML Popover API) ──────────────────────────────── */
    aside.footnote {
      font-size: var(--font-size-footnote);
      color: var(--color-footnote-text);
      background: var(--color-background);
      border: 1px solid var(--color-table-border);
      border-radius: 10px;
      box-shadow: 0 4px 20px rgba(0, 0, 0, 0.18);
      padding: 12px 16px;
      max-width: 340px;
      margin: 0;
      position-area: block-end span-inline-end;
    }

    aside.footnote p.body { margin: 0; }
    aside.footnote p.body + p.body { margin-top: 0.5em; }

    /* ─── Classification chip (source footnotes; Source Explorer Phase 5) ───── */
    /* Quiet, semantic: secondary text in a hairline capsule — the text is the
       signal (no color coding), matching the native ClassificationChip view.
       L146 (#2275): it wraps where it is wider than its note, and breaks a word only where
       the word alone is wider, so a long marking pushes neither the page nor its popover
       sideways. It takes its note's size, where it was 85% of it (the owner's answer 659).
       Its corners are 1em round: a chip of one line, at most 1.65em and 2px tall, is the
       capsule it was, and a chip of more lines is a box with round corners, where a
       capsule's ends would cut into its lines. */
    .classification-chip {
      display: inline-block;
      font-weight: 500;
      color: var(--color-secondary);
      border: 1px solid var(--color-table-border);
      border-radius: 1em;
      padding: 0 8px;
      margin-left: 6px;
      overflow-wrap: anywhere;
      vertical-align: baseline;
    }

    /* L146 (#2275): words a screen reader says and the page draws nowhere, as the chip's
       "Classification markings:" before it. Unlike a list's labels and a figure's parts,
       which stay in a selection's text, they are left out of it, so Copy and Look Up
       receive the note as it is drawn. */
    .visually-hidden {
      position: absolute;
      width: 1px;
      height: 1px;
      margin: -1px;
      padding: 0;
      border: 0;
      overflow: hidden;
      clip-path: inset(50%);
      white-space: nowrap;
      -webkit-user-select: none;
      user-select: none;
    }

    /* ─── Page breaks (screen: invisible; Session 146 print CSS shows them) ─── */
    .page-break { display: none; }

    /* ─── Unknown passthrough elements ─────────────────────────────────────── */
    span.unknown { /* renders as inline span; no decoration */ }

    /* ─── Visible footnote section (below body, outside .frus-document) ────── */
    .footnotes-section {
      padding: 0 48px 48px;
    }

    hr.fn-rule {
      border: none;
      border-top: 1px solid var(--color-table-border);
      margin: 0 0 1.25em;
    }

    h2.fn-section-heading {
      font-size: calc(var(--font-size-body) * 0.9);
      font-weight: 600;
      text-transform: uppercase;
      letter-spacing: 0.07em;
      color: var(--color-secondary);
      margin: 0 0 0.75em;
    }

    .fn-list {
      padding-left: 1.5em;
      font-size: var(--font-size-footnote);
      color: var(--color-footnote-text);
      /* #985: the <ol> counter is positional, so it numbered the source note 1 and pushed every
         printed footnote number down by one — and in the volumes whose notes run continuously
         across a printed page (44.2% of documents with numbered notes; frus1915 runs to n=99) it
         restarted at 1 and disagreed outright. 134,697 of 268,465 documents with notes were
         affected. The label span below carries the volume's own number instead. */
      list-style: none;
      padding-left: 0;
    }

    /* #988: a cross-reference can name a specific footnote, and the reader is scrolled to it.
       The offset keeps it clear of the viewport edge; the wash says which note was meant, since
       the endnote list is a wall of similar-looking entries. The wash is the palette's
       --color-accent-wash (#1602), under which every text colour keeps 4.5:1; the fallback is
       the light palette's. */
    .fn-list-item {
      scroll-margin-block: 30vh;
    }

    .fn-list-item.fn-arrived {
      animation: fn-arrived-flash 2.4s ease-out;
      border-radius: 4px;
    }

    @keyframes fn-arrived-flash {
      0%   { background-color: var(--color-accent-wash, rgba(120, 170, 255, 0.18)); }
      70%  { background-color: var(--color-accent-wash, rgba(120, 170, 255, 0.18)); }
      100% { background-color: transparent; }
    }

    /* The wash is the affordance; the motion is not. Under Reduce Motion the class still lands
       and still tints, it just does not animate. The SCROLL is gated separately, in the script
       that adds this class — an explicit `behavior` argument overrides `scroll-behavior`, so a
       CSS-only guard here would leave the larger motion running. */
    @media (prefers-reduced-motion: reduce) {
      .fn-list-item.fn-arrived {
        animation: none;
        background-color: var(--color-accent-wash, rgba(120, 170, 255, 0.18));
      }
    }

    /* An index entry a "See" reference arrived at (Lane 2 of the editors' annotations follow-ups
       plan, 2026-11-08): the serializer gives an item with an xml:id `id="ix-…"`, and the landing
       script brings its first line into view and adds `ix-arrived`. The same wash as the footnote's,
       so the contrast gate's reading of that wash covers it, and the same rule under Reduce Motion. */
    .frus-list > li {
      scroll-margin-block: 30vh;
    }

    .frus-list > li.ix-arrived {
      animation: fn-arrived-flash 2.4s ease-out;
      border-radius: 4px;
    }

    @media (prefers-reduced-motion: reduce) {
      .frus-list > li.ix-arrived {
        animation: none;
        background-color: var(--color-accent-wash, rgba(120, 170, 255, 0.18));
      }
    }

    .fn-list-item {
      margin-bottom: 0.5em;
      line-height: 1.55;
      /* room for the label, which now hangs in the margin like a printed footnote */
      padding-left: 2.2em;
      text-indent: -2.2em;
    }

    /* #1386: the hang belongs to the ITEM's first line and to nothing inside it. `text-indent`
       is inherited and applies to the first line of every block container — an inline-block is
       one — so each child drew its own first line 2.2em left of its box. The classification chip
       ran its text out past its left border ("Top" outside the capsule in frus1961-63v14/d201),
       and a list inside a note pulled every item's first line into the number column; #1386's
       scan counts 518 notes in 173 volumes that hold one. #985 reset its label alone (below).
       Resetting every direct child stops the inheritance one level down, so a list passes 0 to
       its items. FootnoteListIndentRenderTests measures this in a web view. */
    .fn-list-item > * { text-indent: 0; }

    .fn-list-label {
      /* #985: the number as PRINTED IN THE VOLUME — the number a citation names. */
      display: inline-block;
      min-width: 1.8em;
      text-indent: 0;
      color: var(--color-accent);
    }

    /* The archival/bullet mark shown for a note the volume printed without a number. Sized in em
       so it tracks --font-size-body through the four TextSizePreference steps, and filled with
       currentColor so it takes the accent colour and the dark-mode palette for free. */
    .fn-glyph {
      width: 1em;
      height: 1em;
      vertical-align: -0.12em;
    }

    /* The marker button sets line-height:0 for superscript alignment, which gives a replaced
       element no line box to sit in. Restoring it locally keeps the glyph from overlapping the
       line above without disturbing the numeric markers. */
    button.fn-marker-unnumbered {
      line-height: 1;
      vertical-align: baseline;
      font-size: 0.9em;
    }

    .fn-list-item p.body { margin: 0; display: inline; }

    /* ─── Persons and terms a document names on its @ana (#1599) ────────────── */
    /* Below the footnotes and, like them, outside .frus-document. The rule and the two headings
       are the footnotes section's own; each entry is the link an inline name or term would be. */
    .named-references {
      padding: 0 48px 48px;
    }

    .named-list {
      list-style: none;
      margin: 0 0 1.5em;
      padding: 0;
      font-size: var(--font-size-footnote);
      color: var(--color-footnote-text);
    }

    .named-list li { margin: 0 0 0.4em; }

    /* ─── CSS Custom Highlight API — document highlights (Session 144) ──────── */
    /* Color names map 1:1 to DocumentHighlight.Color raw values.                */
    /* #1602: all text inside a highlight is drawn in --color-highlight-text. A link's own colour
       over these tints was as low as 2.00:1, and a link keeps what marks it besides colour: its
       underline, a gloss's dotted rule, a footnote number's raised position. */
    ::highlight(frus-yellow) { background-color: rgba(255, 214,   0, 0.40); color: var(--color-highlight-text); }
    ::highlight(frus-green)  { background-color: rgba(  0, 200,  83, 0.40); color: var(--color-highlight-text); }
    ::highlight(frus-blue)   { background-color: rgba(  0, 122, 255, 0.40); color: var(--color-highlight-text); }
    ::highlight(frus-pink)   { background-color: rgba(255,  45,  85, 0.40); color: var(--color-highlight-text); }
    ::highlight(frus-purple) { background-color: rgba(125,  35, 180, 0.42); color: var(--color-highlight-text); }
    ::highlight(frus-teal)   { background-color: rgba(  0, 190, 215, 0.44); color: var(--color-highlight-text); }
    ::highlight(frus-gray)   { background-color: rgba(135, 135, 143, 0.38); color: var(--color-highlight-text); }
    ::highlight(frus-stale)  { background-color: rgba(255, 149,   0, 0.30); color: var(--color-highlight-text); }
    """

    /// A line under the words of each highlight but a gray one, for a reader who asks the system not to tell things apart by
    /// color alone (*Differentiate Without Color*; the owner's answer 1058): thin for yellow, dashed for green, dotted for
    /// blue, wavy for pink, double for purple and thick for teal. Both manuals name them so.
    ///
    /// No part of ``documentCSS``, so a page without it is the page every other reader has. A host puts it in the page's
    /// head, in a `<style>` element, through the `head` of
    /// ``build(model:appearance:textSize:measure:serializer:head:)``.
    ///
    /// Gray has none. The amber of a passage that needs review has a line too, over the words and for every reader
    /// (``reviewLineCSS(appearance:)``).
    public static let highlightLinesCSS = """
    ::highlight(frus-yellow) { text-decoration: underline solid 1.5px; text-underline-offset: 0.12em; }
    ::highlight(frus-green)  { text-decoration: underline dashed 2px; text-underline-offset: 0.12em; }
    ::highlight(frus-blue)   { text-decoration: underline dotted 2.5px; text-underline-offset: 0.12em; }
    ::highlight(frus-pink)   { text-decoration: underline wavy 1.5px; text-underline-offset: 0.12em; }
    ::highlight(frus-purple) { text-decoration: underline double 1.5px; text-underline-offset: 0.12em; }
    ::highlight(frus-teal)   { text-decoration: underline solid 3.5px; text-underline-offset: 0.12em; }
    """

    /// A line over the words of a passage that needs review, since its document has changed (row L216; the owner's answer 1109).
    /// It's for every reader, whatever they've asked the system for.
    ///
    /// The amber behind such a passage is hard to tell by itself. A reader who can't see red has it for green, and to one who
    /// sees every color it is closer to yellow, on a light page, than any other two of the eight are to each other. The lines in
    /// ``highlightLinesCSS`` are all under the words, so one over them can only mean this.
    ///
    /// The line is in the color that the app draws a warning in (`FRUSTheme.warningText`). Over the amber that reads 3.64 to 1 at
    /// the least, where a mark needs 3.
    ///
    /// No part of ``documentCSS``, as ``highlightLinesCSS`` isn't, and added by a host in the same way. On paper the page's copy
    /// brings its own (`ReaderPrinting`).
    ///
    /// - Parameter appearance: The palette that the page is drawn in.
    public static func reviewLineCSS(appearance: ReaderAppearance) -> String {
        "::highlight(frus-stale) { text-decoration: overline solid 2px \(appearance == .dark ? "#FF9230" : "#A84F00"); }"
    }

    // MARK: - What a host may add for large text (L201)

    /// A footnote's card that stays on the screen, at every text size: above its number where there's no room for it below, to the
    /// left of it where there's none on the right, and on a narrow page as wide as the page.
    ///
    /// A page without it opens a card below the foot of the view when its number stands on the last line, and nothing on the
    /// screen says so. And a card begins at its number, so a number near the end of its line leaves it what's left of the line:
    /// the first note of a telegram of 1961 stood 808 points tall on an iPhone held upright, in a view of 606, and on an iPad with
    /// the Research rail open. So a card is as wide as its text, up to the page's own 340 points, and no wider than half the page:
    /// one side of its number always has that.
    ///
    /// No part of ``documentCSS``, as ``highlightLinesCSS`` isn't, and added by a host in the same way.
    public static let cardsInViewCSS = """
    @position-try --to-the-left { position-area: block-end span-inline-start; margin: 1.1em 0 0.3em; }
    aside.footnote { width: max-content; max-width: min(340px, 50vw); position-try-fallbacks: flip-block, --to-the-left, flip-block --to-the-left; }
    @media screen and (max-width: \(narrowPage)px) {
      aside.footnote { \(wideCard) width: calc(100vw - 24px); }
    }
    """

    /// Where a card as wide as the page stands: under the line its number is on, or over it, with the number in sight.
    private static let wideCard = "position-area: block-end span-all; justify-self: center; margin: 1.1em 0 0.3em; max-width: none; position-try-fallbacks: flip-block;"

    /// The box that a table stands in where the serializer writes one (`FRUSRenderNodeHTMLSerializer`'s `boxesTables`): it
    /// scrolls sideways by itself where the table is wider than the page, so that the text beside it stays where it is. The
    /// box takes the table's own margins, which are 1em of its 0.92em type. On paper it does nothing: a wide table prints as
    /// it did.
    ///
    /// A collection's export has had it since L193. A host of the reader's page adds it as it adds ``highlightLinesCSS``,
    /// with ``FRUSRenderNodeHTMLSerializer/readerBoxingTables``.
    public static let tableBoxCSS = """
    .table-scroll { overflow-x: auto; overflow-y: hidden; margin: 0.92em 0; }
    .table-scroll > .frus-table { margin: 0; }
    @media print { .table-scroll { overflow: visible; } }
    """

    /// A boxed table's title, as wide as the page and not as the table, which stays in view while the table slides under it. A
    /// title is the table's `<caption>` and takes the table's width, so at iOS's largest text size *Shares of Global Power
    /// Resources* ran on out of its box, and was gone once the table was slid.
    ///
    /// For the reader's page, beside ``tableBoxCSS``, and for a screen alone. An export has the box without it.
    public static let tableTitleInViewCSS = """
    @media screen {
      .table-scroll { container-type: inline-size; }
      .table-scroll > .frus-table > caption.table-caption { position: sticky; left: 0; width: 100cqi; }
    }
    """

    /// The widest page that counts as narrow, in points: an iPhone's held upright, and an iPad's narrow windows.
    public static let narrowPage = 600

    /// The page's side margins on a narrow page at the sizes for accessibility, in points, where they're 48 elsewhere.
    public static let narrowMargin = 16

    /// The style for a reader who has asked their device for larger text: the page's four sizes at `scale`, and what large
    /// text needs besides.
    ///
    /// - **At every size,** a word wider than its line is broken, where it would push the page sideways.
    /// - **At the sizes for accessibility,** lines stand closer, since a tall line needs less of its own height between it
    ///   and the next. A card is as wide as the page at any width, no taller than two fifths of the view, and scrolls. On a
    ///   narrow page the margins are ``narrowMargin``, and a list, a footnote and an editorial note give up most of their
    ///   indents. At iOS's largest, *Memorandum* in a heading then fits on a line of an iPhone SE.
    ///
    /// It's for a screen: a printed page has the reader's own choice. A card needs ``cardsInViewCSS`` beside it. No part of
    /// ``documentCSS``, and added by a host in the same way as ``highlightLinesCSS``. It moves no highlight, since a
    /// highlight's place is counted in the page's letters, and nothing here adds one.
    ///
    /// - Parameters:
    ///   - choice: The reader's own choice, which `scale` works on top of.
    ///   - scale: What the device's text size makes of it.
    public static func largeTextCSS(for choice: TextSizePreference, at scale: ReaderTextScale) -> String {
        let sizes = scale.sizes(for: choice)
        let everySize = """
        @media screen {
          :root { --font-size-body: \(sizes.body)px; --font-size-heading: \(sizes.heading)px; --font-size-dateline: \(sizes.dateline)px; --font-size-footnote: \(sizes.footnote)px; }
          body { overflow-wrap: break-word; }
        }
        """
        guard scale.isForAccessibility else { return everySize }
        return everySize + """

        @media screen {
          html, body, .fn-list-item { line-height: \(sizes.body < 30 ? "1.5" : "1.38"); }
          aside.footnote { \(wideCard) width: min(34em, calc(100vw - 24px)); max-height: 40vh; overflow-y: auto; }
        }
        @media screen and (max-width: \(narrowPage)px) {
          .frus-document { padding: 20px \(narrowMargin)px 40px; }
          .footnotes-section, .named-references { padding: 0 \(narrowMargin)px 40px; }
          .frus-list { padding-left: 0.9em; }
          .frus-list.labelled { padding-left: 0; }
          .frus-list.labelled > li > .list-label { min-width: 0; margin-left: 0; padding-right: 0.4em; }
          .fn-list-item { padding-left: 0; text-indent: 0; }
          .fn-list-label { min-width: 0; margin-right: 0.35em; }
          .editorial-note { padding: 0.5em; }
        }
        """
    }
}
