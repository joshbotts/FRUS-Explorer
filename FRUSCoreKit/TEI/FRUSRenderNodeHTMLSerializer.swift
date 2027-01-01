// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
// SourceNoteKit is a module of its own only where a package builds it as one (FRUSCoreKit's SPM
// target); the app compiles its files into the app's own module, where there is nothing to import.
#if canImport(SourceNoteKit)
import SourceNoteKit
#endif

// MARK: - FRUSRenderNodeHTMLSerializer

/// Converts a `FRUSDocumentRenderModel` into a self-contained HTML fragment.
///
/// ## Output structure
/// ```html
/// <div class="frus-document">
///   <!-- body nodes -->
///   <!-- footnote <aside popover> elements (if any) -->
/// </div>
/// ```
/// The output contains no `<html>`, `<head>`, or `<body>` wrappers — it is
/// designed to be embedded inside an HTML template supplied by
/// `FRUSDocumentWebView` (Session 141).
///
/// ## Offset compatibility
/// Elements that `ASTToRenderNodeConverter.flatText()` skips are emitted with
/// `data-skip="1"` so the JavaScript flat-text DFS (Session 143) mirrors the
/// Swift traversal rules exactly:
///
/// | Skipped element    | HTML output                        |
/// |--------------------|------------------------------------|
/// | `.pageBreak`       | `<span data-skip="1" …>`           |
/// | `.footnoteMarker`  | `<button data-skip="1" …>`         |
/// | `.printedMark`     | `<p class="body printed-mark" data-skip="1">`, or inside a line `<span class="printed-mark" data-skip="1">` |
/// | `.figureBlock`     | `<figure class="frus-figure" data-skip="1">`, or inside a line `<span class="frus-figure in-line" data-skip="1">` |
/// | `.elementSpace`    | `<span class="element-space" data-skip="1">` |
/// | `.footnoteBody`    | `<aside data-skip="1" …>`          |
/// | a list's heading   | `<div class="list-heading" data-skip="1">` |
/// | an item's label    | `<span class="list-label" data-skip="1">`  |
/// | other list children| `<span class="list-aside" data-skip="1">`  |
/// | after the last item| `<div class="list-trailing" data-skip="1">`|
/// | a table's caption  | `<caption class="table-caption" data-skip="1">` |
///
/// `.lineBreak` contributes `"\n"` in Swift and is emitted as `<br>` (no
/// `data-skip`) so the JS engine also counts it as a newline character.
///
/// ## Footnote popovers
/// The HTML Popover API (Safari 17+, no JavaScript required) handles show/hide,
/// focus trapping, and light-dismiss natively:
/// ```html
/// <!-- inline marker in body -->
/// <button class="fn-marker" data-skip="1" popovertarget="fn-x-d748fn3">3</button>
/// <!-- aside at end of .frus-document -->
/// <aside class="footnote fn-footnote" id="fn-x-d748fn3" popover data-skip="1">…</aside>
/// ```
/// The id is ``FRUSRenderNode/footnoteDOMKey(id:sequentialNumber:)`` — the TEI `xml:id`, not the
/// displayed number. Keying on the number produced duplicate ids (#985); see that function.
///
/// ## Interactive links
/// persName, gloss, and cross-reference links are emitted with `frusexplorer://`
/// custom URLs, dispatched by `FRUSURLSchemeHandler` (Session 142). On a collection's web page
/// (``ReferenceLinks/page(terms:persons:references:)``, L52) a person's and a term's link lead to their rows on
/// the page instead, or are plain text; and since L68 a cross-reference leads to the address the page gives it, the
/// cited document's place on the page or its page on history.state.gov, or is plain text.
///
/// ## Relation to HTMLCollectionExporter
/// Session 146 unified collection HTML export on this type; the call now comes from
/// `CollectionItemHTMLRenderer` (Authoring Phase 2b), with `HTMLCollectionExporter` a thin
/// assemble-and-write wrapper over it.
///
/// Version history:
///   1.0 — Session 140: initial implementation
///   1.1 — Session 2026-07-04 (Source Explorer Phase 5 step 1): opt-in classification
///          chips. When `annotateSourceClassification` is `true` (the reading views,
///          via `HTMLTemplate.build`), each `.source` footnote whose text carries a
///          classification-markings sentence (`SourceNoteParser.classificationMarking`)
///          gets a quiet `<span class="classification-chip">` appended — in both the
///          popover aside (already `data-skip="1"`) and the visible footnotes section
///          (outside the offset engine's DFS root), so flat-text offsets and existing
///          highlights are untouched. Default `false` keeps every export byte-identical.
///   1.2 — Session 7 / #240B: broken cross-references (non-nil `broken` payload) emit a
///          non-navigable `frusexplorer://brokenref/` explained span — dotted underline,
///          muted colour, and a `data-skip="1"` dagger so highlight offsets never shift.
///   1.3 — Session 7 #240B follow-up: `injectHighlights` is now `data-skip="1"` aware and
///          counts `<br>` as one flat-text character, so its `flatPos` counter mirrors the
///          `frus-offset-engine.js` coordinate space exactly. Previously it counted the text
///          inside skipped subtrees (footnote-marker labels, figure captions, the broken-ref
///          dagger) and skipped `<br>`, so any HTML-export highlight after a footnote marker
///          was shifted and could emit boundary-crossing `<mark>` markup.
///   1.4 — #985: footnote DOM ids are keyed on the TEI `xml:id` via
///          `FRUSRenderNode.footnoteDOMKey`, not on the displayed number. The number was neither
///          unique nor well-formed: the unnumbered source note was labelled "1" beside the real
///          footnote 1 in 51,368 documents, so `id="fn-1"` was emitted twice and `popovertarget`
///          — which resolves to the first match — opened the source note when the reader clicked
///          footnote 1. `@n` is verbatim TEI, so the corpus also produced `id="fn-*"` (3,854),
///          `id="fn-†"` (944), `id="fn- 1"` (a space inside an id) and `id="fn-"`.
///          The endnote list now prints that key's note number from the label span instead of a
///          positional `<ol>` counter, which disagreed with the printed volume in 134,697 of
///          268,465 documents with notes. A note the volume printed unnumbered shows an
///          affordance rather than an invented number — an archival mark for `.source`, a bullet
///          otherwise — because an empty `<button class="fn-marker">` has zero width and cannot
///          be clicked. `idScope` lets a multi-document page keep the ids unique.
///   1.5 — #1371: a list draws its heading above it, each item's printed label where the bullet
///          goes (the list takes the `labelled` class and no bullet), and its other children
///          beside their items — all under `data-skip="1"`, because none of it is flat text.
///          `FRUSOffsetEngineTests` holds the Swift/JS parity on the real shapes: a label drawn
///          outside its skip span would leave `renderingVersion` unmoved and still misalign every
///          highlight after it.
///   1.6 — #1503 review round 1: a `PageNumber.unnumbered` page break's `data-page` reads as
///          printed, `[31]` — what it read while the parser left such a page unparseable.
///   1.7 — #1495: a table draws the caption the volume printed above it as its own `<caption>`,
///          under `data-skip="1"` for the same reason as 1.5. `injectHighlights` needs no change:
///          it copies any `data-skip` subtree through its close tag by name.
///   1.8 — #1509: a page link inside a footnote carries what the footnote names as its query
///          (`PageCitationHint.queryItems`), and a page of another pagination (#1511) shows its
///          printed number.
///   1.9 — #1516: a figure draws its image, its head above it and its captions under it, where
///          it drew the image's file name as a `<figcaption>`. Where the image comes from is the
///          caller's choice (``FigureImages``): the reader names it by a `frusexplorer://figure/`
///          URL its scheme handler serves, the HTML export embeds its bytes, and with neither the
///          figure prints the placeholder. A figure in a paragraph, a cell or an item is a
///          `<span>`, since a `<figure>` start tag would close the paragraph around it. The
///          fold-in: `.elementSpace` draws one space. Both under `data-skip="1"`, as before.
///   1.10 — FRUSCoreKit, part 1: moved to `FRUSCoreKit/TEI/`. Paints `HighlightColor`, collapses a
///          source note through `StoredSourceNote` and names a figure through `FRUSURLScheme`, the
///          kit's homes of what it called in the app, and imports SourceNoteKit where that is a
///          module of its own. The reader's settings are `FRUSRenderNodeHTMLSerializer.reader`
///          (`ReaderRendering.swift`). Its output does not change
///   1.11 — Session 2026-10-05 (FRUS Explorer Light, S8a): `FigureImages.linked(url:)` writes the
///          reader's figure markup with a host's address for each image
///          (`FRUSRenderNodeHTMLSerializer.reader(figureURL:)`). Every other case writes what it did
///   1.12 — Session 2026-10-09: #1602 — `highlightCSS` draws a link inside an export's highlight
///          in the highlight's text colour. The markup is unchanged
///   1.13 — #1599: the reader's serializer writes the persons and terms a document names on its
///          `@ana` as two lists after the footnotes section (`listsNamedReferences`), outside
///          `.frus-document` and so outside the offset space. Off by default: an export's output
///          is unchanged
///   1.14 — 2026-10-25 (FRUS Explorer Light, S18a): `serialize(_:includeFootnotes:highlights:)`, the
///          collection HTML export's call, is public, with the renderer that makes it
///   1.15 — 2026-11-11 (FRUS Explorer Light, S21b's follow-up): a list item that holds links and no
///          text beside them is `<li class="links-only">` (`holdsLinksAlone(_:)`), whose
///          cross-reference and person links the reader's stylesheet draws on screen as targets
///          24 px square for WCAG 2.2's 2.5.8. An attribute, so no flat text; every other item is
///          written as before
///   1.16 — 2026-11-12 (FRUS Explorer Light, S21b's follow-up): a link inside a link is written as
///          its text inside the outer link (`withoutLinks(_:)`), where it was a second `<a>` inside
///          the first, which a browser splits into an outer link holding only the text before the inner
///          one, often none, the inner link, and loose text; a tap anywhere on the outer link's text
///          follows the outer link. An outer link that leads nowhere, a name with no `@corresp` or a
///          dead reference, gives way to a working link it holds, and a person's or a term's card to a
///          working reference (`givesWayToInnerLink(_:)`), written as plain text around them. The
///          text, its formatting and every offset are unchanged; `holdsLinksAlone(_:)` reads the links
///          as written
///   1.17 — L34: `serialize(_:footnotes:highlights:)` prints the notes a collection's plan gives
///          (`FootnotePrinting`), and a call whose note does not print is the volume's number as text, or
///          nothing for a note it printed unnumbered, where it was a button with no popover (#2007).
///          `Headings` levels the document's, an attachment's and the notes' headings (J32), and labels
///          the document's first heading (*As published:*) under `data-skip`. The reader's defaults
///          (`Headings.reader`, every note) write what they wrote
///   1.18 — L52 (decisions 174 and 202): ``ReferenceLinks/page(terms:persons:)``, a collection's web page: a term or a
///          person links to its row on the page, where the page has one, and is written as its text where it has not,
///          as a name the editors did not tag always is; the rules for a link inside a link, and for an item of links
///          alone (`holdsOnlyLinks(_:links:)`), read a link the page writes as text as text. The reader's default
///          (``ReferenceLinks/reader``) writes what it wrote
///   1.19 — L68 (decision 248's candidate): ``ReferenceLinks/page(terms:persons:references:)`` carries the address each
///          of the document's cross-references leads to on a collection's page, by its target, which the page reads from
///          `CollectionCrossReferences`: the cited document's place, a note's, or a page on history.state.gov. A reference
///          the page gives no address, a dead one among them, is written as its words, and gives way to a link inside it,
///          as a term the page has no row for does; until L68 each was the reader's `frusexplorer://doc/` link, which a
///          browser cannot follow. The reader's default writes what it wrote
///   1.20 — L107 (#2105): a list item's id takes `idScope`, as a note's has since #985, so an index's entries on a
///          collection's page are `id="ix-doc-frus1932v04-index-in2"`, and two indexes on one page, or one entered twice,
///          write no id twice. Until L107 each wrote `id="ix-in2"`, and a *See* reference in the second led into the
///          first. The reader's scope is empty, so its ids, which its landing script finds, are unchanged
///   1.21 — L146 (#2275): the classification chip's words for a screen reader, *Classification markings:*, are
///          text in a `visually-hidden` span just before the chip, which the reader's page draws nowhere and leaves
///          out of a selection. Until L146 they were an `aria-label` on the chip's span, which has no role, so a
///          screen reader may pass over them; and a literal, where they are now a localized string
///   1.22 — L173: words of the book's own that a volume's file tags as a source note (`.printedMark`) are drawn as
///          text, in place of the archival symbol, its popover and an entry in the Footnotes list. They're `data-skip`,
///          as a figure's captions are, so no offset moves, and they take a paragraph's style, so the page's
///          stylesheet is what it was
///   1.23 — L193 (L191's finding 9): on a collection's page a table stands in a box that scrolls sideways (`boxesTables`).
///          The reader's default writes what it wrote
///   1.24 — 2026-12-31 (row L207; the owner's answer 1062): `highlightCSS` paints the seven colors as the reader's page
///          does (`HighlightColor.tint`), where it had four of its own, each paler than the reader's, and draws all text
///          inside a highlight in the highlight's text colour, where it did so for links alone. The markup is unchanged
///   1.25 — 2026-12-31 (row L201; the owner's answer 1094): the app's reader has its tables in boxes too
///          (`readerBoxingTables`). `reader` is what it was
public struct FRUSRenderNodeHTMLSerializer {

    /// Where a figure's image comes from (#1516).
    public enum FigureImages: Sendable {
        /// No image: a figure that names one prints ``FigureBlock/missingImageLabel``. The default,
        /// so a serializer built without an image source reads no file and names no URL.
        case placeholder
        /// The reader: `<img src="frusexplorer://figure/{volume}/{file}">`, which
        /// `FRUSURLSchemeHandler` answers from the device's figure store. The placeholder is in
        /// the page too, hidden until the image fails to load.
        case reader
        /// The HTML export and its preview: the image's bytes as a `data:` URL, from `load`; the
        /// placeholder when `load` returns `nil`.
        case embedded(load: @Sendable (FigureImageName) -> Data?)
        /// A reader outside the app, such as FRUS Explorer Light's: the reader's markup, with the
        /// image's address from `url`, which names it as the host serves it; the placeholder when
        /// `url` returns `nil`.
        case linked(url: @Sendable (FigureImageName) -> URL?)
    }

    /// Where a person's, a term's and a cross-reference's links lead (L52, L68).
    public enum ReferenceLinks: Sendable, Equatable {
        /// The reader's: `frusexplorer://person/…` and `frusexplorer://gloss/…`, which a reader's scheme handler opens as
        /// cards, and a name the editors did not tag a link to `#`. The default.
        case reader
        /// A collection's web page (decisions 174 and 202): a term or a person links to its row on the page, by the anchor
        /// `terms` or `persons` gives its id, and is written as its text where the page has no row for it, as a name the
        /// editors did not tag always is. Both maps are the document's volume's, keyed by the editors' bare id, as the
        /// index keys a link (`IndexingPipeline.normalizeTermRef(_:)`): `t_Dept1`, `p_BMG1`.
        ///
        /// A cross-reference (L68) links to the address `references` gives its target, the `@target` as the document
        /// writes it (`#d7`, `frus1961-63v14#pg_387`): an anchor on the page (`#doc-frus1961-63v06-d7`) or an address
        /// outside it (`https://history.state.gov/…`). A reference `references` names no address for, and a dead one, is
        /// written as its text. The map is the document's own: `CollectionItemHTMLRenderer` fills it from
        /// `CollectionCrossReferences`. Empty by default, so every reference is text.
        case page(terms: [String: String], persons: [String: String], references: [String: String] = [:])

        /// The anchor of the row `link` leads to on a collection's page, or `nil`: the reader's links, a name the editors
        /// did not tag, a term or a person the page has no row for, and every other node.
        func pageAnchor(for link: FRUSRenderNode) -> String? {
            guard case .page(let terms, let persons, _) = self else { return nil }
            switch link {
            case .persNameLink(.some(let ref), _, _):
                return IndexingPipeline.normalizePersonRef(ref).flatMap { persons[$0] }
            case .glossLink(.some(let ref), _, _):
                return IndexingPipeline.normalizeTermRef(ref).flatMap { terms[$0] }
            default:
                return nil
            }
        }

        /// The address a cross-reference `link` leads to on a collection's page (L68), or `nil`: the reader's links, a
        /// dead reference, a reference the page gives no address, and every other node.
        func crossReferenceAddress(for link: FRUSRenderNode) -> String? {
            guard case .page(_, _, let references) = self,
                  case .crossRefLink(let target, _, .none, _, _) = link else { return nil }
            return references[target]
        }

        /// Whether the links are a collection's page's.
        var isPage: Bool {
            if case .page = self { return true }
            return false
        }
    }

    /// When `true`, `.source` footnotes are annotated with a classification chip
    /// (see the version-1.1 note above). Reading views pass `true`; exports keep
    /// the default `false` so exported HTML/PDF/DOCX output is unchanged.
    private let annotateSourceClassification: Bool

    /// A prefix applied to every footnote DOM id, and to every list item's (L107), for pages that
    /// concatenate several documents.
    ///
    /// ``FRUSRenderNode/footnoteDOMKey(id:sequentialNumber:)`` is unique within one *document*,
    /// which is all the reading view needs — it renders one. `CollectionItemHTMLRenderer` puts
    /// many documents on one page, and both branches of the key repeat across documents there:
    /// 46,695 note `xml:id`s recur across volumes (`d1fn2` appears in 314 of them), and the
    /// synthesised branch restarts at `n-1` for every document because each gets a fresh
    /// converter. An index's entries repeat theirs as well, `in2` in every index that has one,
    /// and in each copy of an index entered twice (#2105). Empty by default, so the reading
    /// view's ids are unprefixed.
    private let idScope: String

    /// Where a figure's image comes from (#1516). Default ``FigureImages/placeholder``.
    private let figureImages: FigureImages

    /// Whether the persons and terms a document names on its `@ana`
    /// (``FRUSDocumentRenderModel/listedReferences``) are written below it (#1599). The reader
    /// passes `true`. An export keeps the default `false`: the entries are `frusexplorer://`
    /// links, which only a reader answers.
    private let listsNamedReferences: Bool

    /// The levels a document's headings are written at, and the words drawn inside its heading before
    /// its own (L34).
    ///
    /// The reader writes one document on a page: its heading `h2`, an attachment's `h3`, the notes'
    /// heading `h2` (``reader``). A collection's page holds many under its own outline, so each takes
    /// the level its plan gives it (J32): a level past six is a paragraph with the heading role and
    /// `aria-level`, since HTML has six heading elements. Under a title of the author's the plan labels
    /// the volume's heading *As published:*, drawn inside it under `data-skip`, so the flat text and
    /// every highlight offset are what they were.
    public struct Headings: Sendable, Equatable {
        /// The level of the document's heading, the volume's.
        public var document: Int
        /// The level of an attachment's heading.
        public var attachment: Int
        /// The level of the heading over the document's notes, and over the persons and terms it names.
        public var notes: Int
        /// The words drawn inside the document's first heading before its own, or `nil`.
        public var label: String?

        /// Creates the levels and the label.
        public init(document: Int, attachment: Int, notes: Int, label: String? = nil) {
            self.document = document
            self.attachment = attachment
            self.notes = notes
            self.label = label
        }

        /// The reader's: the heading `h2`, an attachment's `h3`, the notes' `h2`, and no label.
        public static let reader = Headings(document: 2, attachment: 3, notes: 2)
    }

    /// The levels and the label this serializer writes headings with. ``Headings/reader`` by default.
    private let headings: Headings

    /// Where a person's and a term's links lead (L52). ``ReferenceLinks/reader`` by default.
    private let links: ReferenceLinks

    /// Whether a table stands in a box of its own, `div.table-scroll`, which scrolls sideways where the table is wider than the
    /// page (L193; L191's finding 9). A collection's page passes `true`: on a phone a wide table made the whole page scroll,
    /// the text beside it too. So can the reader (``readerBoxingTables``, L201). The box takes keyboard focus, so that
    /// the arrow keys scroll it, as they scrolled the page. A table inside a cell stands in no box of its own.
    private let boxesTables: Bool

    /// `table` in that box. The word cloud's tables on a collection's page, which the collection's renderer writes, stand in it
    /// too.
    static func tableBox(_ table: String) -> String { "<div class=\"table-scroll\" tabindex=\"0\">\(table)</div>" }

    /// Which notes print and how each call is drawn, for the serialization in progress (L34).
    private var footnotePrinting: FootnotePrinting = .all

    /// What one serialization has drawn: whether the document's first heading has been written, so
    /// that the label goes inside it and no other.
    private final class DrawState {
        var headingDrawn = false
        /// How many tables the node being written is inside, so that only the outermost stands in a box (``boxesTables``).
        var openTables = 0
    }

    /// The serialization in progress's state; each `serialize` call starts a fresh one.
    private var drawState = DrawState()

    /// Creates a serializer.
    ///
    /// - Parameters:
    ///   - annotateSourceClassification: Whether `.source` footnotes get a
    ///     classification-markings chip. Default `false` (exports).
    ///   - idScope: A per-document prefix for footnote and list item DOM ids, for multi-document pages.
    ///     Default `""`.
    ///   - figureImages: Where a figure's image comes from. Default `.placeholder`.
    ///   - listsNamedReferences: Whether the persons and terms a document names on its `@ana`
    ///     are listed below it. Default `false` (exports).
    ///   - headings: The levels a document's headings are written at, and its heading's label.
    ///     Default ``Headings/reader``.
    ///   - links: Where a person's and a term's links lead. Default ``ReferenceLinks/reader``.
    ///   - boxesTables: Whether a table stands in a box that scrolls sideways. Default `false`.
    public init(annotateSourceClassification: Bool = false, idScope: String = "",
                figureImages: FigureImages = .placeholder, listsNamedReferences: Bool = false,
                headings: Headings = .reader, links: ReferenceLinks = .reader, boxesTables: Bool = false) {
        self.annotateSourceClassification = annotateSourceClassification
        self.idScope = idScope
        self.figureImages = figureImages
        self.listsNamedReferences = listsNamedReferences
        self.headings = headings
        self.links = links
        self.boxesTables = boxesTables
    }

    /// A heading element at `level`: `h1` to `h6`, or past six a paragraph with the heading role and its
    /// level (J32).
    private func headingElement(level: Int, cssClass: String, content: String) -> String {
        let level = max(level, 1)
        if level <= 6 { return "<h\(level) class=\"\(cssClass)\">\(content)</h\(level)>" }
        return "<p class=\"\(cssClass)\" role=\"heading\" aria-level=\"\(level)\">\(content)</p>"
    }

    // MARK: - Footnote affordance (#985)

    /// The mark shown in place of a number for a note the volume printed without one.
    ///
    /// A `.source` note is the document's own provenance statement, so it takes the app's
    /// established source glyph — `archivebox`, the Sources rail tile ("Resolve this document's
    /// source note in the NARA Catalog"), redrawn here as our own path data.
    ///
    /// **It is deliberately not `building.columns`.** That symbol already means one specific thing
    /// in this app — *View in NARA Catalog* (`VolumeSourcesView.swift:368`, and the
    /// unit nodes on the cross-reference graph) — i.e. a link that leaves for the catalogue. This
    /// marker opens a popover. Reusing the link glyph would promise navigation the control does
    /// not perform.
    ///
    /// Every other unnumbered note gets a neutral bullet, keyed on `type` rather than on the
    /// absence of a label: an archival mark on a note that is not a provenance statement asserts
    /// something untrue. This branch is small but real — `<note rend="inline">` without
    /// `type="source"` never reaches the footnote apparatus at all (`FRUSDocumentParser`'s
    /// `isTransparent` hoists its children into the text flow), which leaves roughly 73 corpus
    /// notes here: 72 bare `<note>` elements and one `type="sourcee"` typo.
    ///
    /// U+2022 is safe as a marker because it is not itself a printed FRUS label — the corpus's
    /// `@n` symbols are `*` (3,854), `†` (944), `‡` (486), `§` (334), `¶`, `║`, `ǁ` and the like,
    /// and a bullet appears among none of them.
    private func markerGlyph(label: String?, type: FootnoteType) -> String {
        if let label { return escaped(label) }
        guard type == .source else { return "\u{2022}" }
        return Self.sourceGlyphSVG
    }

    /// The archival mark, as inline SVG.
    ///
    /// SVG rather than an SF Symbol because this HTML is not a native surface. There is no SF
    /// Symbols font to reference (`CoreGlyphs.bundle` is an asset catalog, and no installed face
    /// covers the U+100000 private-use block), bundling SF Pro as a webfont is barred by Apple's
    /// font licence, and rendering `UIImage(systemName:)` to a base64 PNG would make the output
    /// OS-version-dependent, need the colour scheme threaded in, and — because this same
    /// serializer feeds the HTML *export* — put an Apple system image into a file opened off
    /// Apple platforms, which the Xcode agreement's §2.10 grant does not cover.
    ///
    /// Drawn on a 16×16 viewBox to match SF Symbols' proportions. `fill="currentColor"` and `1em`
    /// sizing inherit the marker's accent colour and text size, so it is correct in dark mode and
    /// at all four `TextSizePreference` sizes without the serializer knowing either.
    /// `aria-hidden` because the button already carries the label.
    private static let sourceGlyphSVG =
        "<svg class=\"fn-glyph\" viewBox=\"0 0 16 16\" aria-hidden=\"true\" focusable=\"false\">"
        + "<path fill=\"currentColor\" d=\"M1.4 2.2h13.2v3H1.4z\"/>"
        // fill-rule="evenodd" is load-bearing: the handle slot is a second subpath wound the same
        // way as the box, and under the default nonzero rule a same-winding subpath is filled
        // rather than cut out — the glyph would render as a solid block with no slot.
        + "<path fill=\"currentColor\" fill-rule=\"evenodd\" d=\"M2.6 6.2h10.8v7.6H2.6zm3 1.9h4.8v1.4H5.6z\"/>"
        + "</svg>"

    /// The VoiceOver announcement for a footnote marker.
    ///
    /// The old label was `"Footnote \(label)"` built from the display label, which had nothing to
    /// say once the label could be absent — it announced "Footnote " — and was a raw literal
    /// rather than `String(localized:)`.
    static func markerAccessibilityLabel(label: String?, type: FootnoteType) -> String {
        if let label {
            return String(localized: "document.footnote.marker",
                          defaultValue: "Footnote \(label)")
        }
        if type == .source {
            return String(localized: "document.footnote.marker.source",
                          defaultValue: "Source note")
        }
        return String(localized: "document.footnote.marker.unnumbered",
                      defaultValue: "Unnumbered note")
    }

    // MARK: - Public API

    /// Serialises `model` to an HTML fragment string.
    ///
    /// The returned string is a `<div class="frus-document">` element followed
    /// by an optional `<section class="footnotes-section">` for visible footnote
    /// display.
    ///
    /// ## Footnote rendering (dual representation)
    /// Footnotes are rendered in two complementary ways:
    ///
    /// 1. **Popover** (`<aside popover data-skip="1">`) — emitted inside
    ///    `.frus-document`. Browser-native: clicking the `<button popovertarget>`
    ///    marker shows a floating card near the insertion point. Has `data-skip="1"`
    ///    so the JS offset engine excludes its text from the character count.
    ///
    /// 2. **Visible section** (`<section class="footnotes-section">`) — emitted
    ///    *outside* `.frus-document` as a traditional numbered list visible at
    ///    the bottom of the document. Because it is outside the DFS root, the JS
    ///    flat-text offset engine does not walk it and the character offsets are
    ///    unaffected.
    ///
    /// Both representations exist simultaneously. Users can click a marker for the
    /// inline popup view or scroll to the section for reading in context.
    public func serialize(_ model: FRUSDocumentRenderModel) -> String {
        serialize(model, includeFootnotes: true, highlights: [])
    }

    /// Serialises `model` with optional footnote suppression and inline highlight annotation.
    ///
    /// - Parameters:
    ///   - model: The render model to serialise.
    ///   - includeFootnotes: When `false`, all `<aside>` popover elements and the
    ///     `<section class="footnotes-section">` are omitted from the output, and each call the volume
    ///     numbered is written as its number (``FootnotePrinting/none``, #2007).
    ///   - highlights: Flat-text character ranges to annotate with `<mark>` elements.
    ///     The serialiser injects highlight markup by post-processing the rendered HTML
    ///     using the same flat-text coordinate space as the JS offset engine.
    public func serialize(
        _ model: FRUSDocumentRenderModel,
        includeFootnotes: Bool,
        highlights: [ExportHighlight]
    ) -> String {
        serialize(model, footnotes: includeFootnotes ? .all : .none, highlights: highlights)
    }

    /// Serialises `model` with the notes `footnotes` prints, and inline highlight annotation (L34).
    ///
    /// A note that does not print has no popover and no entry in the notes' section, and its call is
    /// drawn as `footnotes` says (``FootnotePrinting/call(key:label:)``): the volume's number as text, or
    /// nothing for a note the volume printed unnumbered. Until L34 the export wrote every call as a
    /// button whose popover it had not written, so a click did nothing (#2007).
    ///
    /// - Parameters:
    ///   - model: The render model to serialise.
    ///   - footnotes: Which notes print.
    ///   - highlights: Flat-text character ranges to annotate with `<mark>` elements.
    public func serialize(
        _ model: FRUSDocumentRenderModel,
        footnotes: FootnotePrinting,
        highlights: [ExportHighlight]
    ) -> String {
        var run = self
        run.footnotePrinting = footnotes
        run.drawState = DrawState()
        return run.serializeDocument(model, highlights: highlights)
    }

    /// The document's page, as the serialization in progress prints it.
    private func serializeDocument(_ model: FRUSDocumentRenderModel, highlights: [ExportHighlight]) -> String {
        let printedNotes = model.footnotes.filter { note in
            guard case .footnoteBody(let id, _, _, let seq, _, _) = note else { return false }
            return footnotePrinting.prints(FRUSRenderNode.footnoteDOMKey(id: id, sequentialNumber: seq))
        }
        // IMPORTANT: no whitespace is added between elements. Any inter-element
        // newline or space creates a DOM text node that the JS flat-text DFS
        // (kOffsetEngineJS) would count as a character, breaking the
        // Swift–JS offset equivalence. All formatting whitespace is deliberately
        // omitted to keep the DOM clean.
        var html = "<div class=\"frus-document\">"

        html += block(model.bodyNodes)

        // Footnote popovers (inline popup behavior) — inside .frus-document, marked data-skip="1" so the
        // offset engine skips them. Only a note that prints has one, so every call drawn as a button has
        // a popover to open (#2007).
        for footnote in printedNotes {
            html += footnoteAsideHTML(footnote)
        }

        html += "</div>"

        // Inject inline highlight annotations BEFORE the footnote section is appended.
        // The offset space ends at this `</div>`: the JS engine roots its DFS at
        // `.frus-document`, and `footnoteSectionHTML` sits outside it carrying no
        // `data-skip="1"`. `injectHighlights` has no root concept — it walks whatever
        // string it is given — so injecting into body+footnotes let `flatPos` keep
        // advancing over the footnote prose, where a STALE highlight (the resolver
        // filters on volume/document/selected-ids, never on `renderingVersion`) could
        // open a `<mark>` and close it after `</section>`. Appending afterwards makes
        // the walked string and the offset space the same string.
        if !highlights.isEmpty {
            html = injectHighlights(into: html, highlights: highlights)
        }

        if !printedNotes.isEmpty {
            html += footnoteSectionHTML(printedNotes)
        }

        // #1599: after everything the document prints. Outside `.frus-document`, as the footnotes
        // section is, so the offset engine does not walk it and no stored highlight moves.
        if listsNamedReferences {
            html += namedReferencesHTML(model.listedReferences)
        }

        return html
    }

    /// The heading of the list of persons a document names on its `@ana`, as history.state.gov
    /// heads it.
    static let namedPersonsHeading = "Persons"
    /// The heading of the list of terms a document names on its `@ana`, as history.state.gov
    /// heads it.
    static let namedTermsHeading = "Abbreviations & Terms"

    /// The persons and terms a document names on its `@ana` and marks nowhere in its text
    /// (#1599), as two headed lists under one rule, or nothing when it names none.
    ///
    /// Each entry is the link an inline `<persName corresp>` or `<gloss target>` would have been:
    /// the same class and the same `frusexplorer://person/` or `frusexplorer://gloss/` address, so
    /// a host that answers those links (`FRUSURLScheme.readerLink(from:)`) opens the same person
    /// and the same definition from here. A list the document does not name is not headed.
    private func namedReferencesHTML(_ listed: ListedReferences) -> String {
        guard !listed.isEmpty else { return "" }
        func list(_ heading: String, _ entries: [(ref: String, name: String)],
                  linkClass: String, host: String) -> String {
            guard !entries.isEmpty else { return "" }
            let items = entries.map { entry in
                "<li><a class=\"\(linkClass)\" href=\"frusexplorer://\(host)/\(urlEncoded(entry.ref))\">"
                    + "\(escaped(entry.name))</a></li>"
            }.joined()
            return headingElement(level: headings.notes, cssClass: "fn-section-heading", content: escaped(heading))
                + "<ul class=\"named-list\">\(items)</ul>"
        }
        return "<section class=\"named-references\"><hr class=\"fn-rule\">"
            + list(Self.namedPersonsHeading, listed.persons.map { ($0.ref, $0.name) },
                   linkClass: "pers-name", host: "person")
            + list(Self.namedTermsHeading, listed.terms.map { ($0.ref, $0.term) },
                   linkClass: "gloss", host: "gloss")
            + "</section>"
    }

    // MARK: - Highlight Injection

    /// Injects `<mark class="hl-{color}">` elements into a serialised HTML string.
    ///
    /// The algorithm walks the HTML character by character, tracking a `flatPos`
    /// counter that mirrors the JS offset engine's flat-text coordinate space
    /// (`kOffsetEngineJS`) exactly — the same space `ExportHighlight` offsets
    /// (verbatim `DocumentHighlight.startOffset`/`endOffset`) live in; at each
    /// highlight boundary the algorithm inserts `<mark>` or `</mark>` tags.
    ///
    /// ## The unit is UTF-16, not the Character this walked in
    /// `charToNode` holds one entry per **UTF-16 code unit** (`for (let i = 0; i <
    /// val.length; i++)`), so every stored offset is a UTF-16 position. This walk steps
    /// by Swift `Character`, which is a grapheme cluster, and advanced `flatPos` by one
    /// per step — so an astral character or a combining sequence anywhere earlier in the
    /// document left `flatPos` short of the truth for the whole rest of the walk.
    ///
    /// **The consequence was not a shifted mark, it was no mark or an unclosed one**,
    /// because the boundary tests were equalities: a counter that is permanently one
    /// behind never equals the stored offset, so `<mark>` either never opened or never
    /// closed and leaked past `</p></div>` — the boundary-crossing HTML this function's
    /// skip-subtree handling exists to prevent. `flatPos` now advances by
    /// `ch.utf16.count` and the tests are half-open ranges, which are exactly the old
    /// equalities for a one-unit character. `<br>` and an escaped entity stay at one:
    /// the JS appends a single `"\n"` for the first, and `escaped()` emits only
    /// `& < > " '`, every one a single BMP character in the DOM.
    ///
    /// **Measured 2026-09-10: no shippable volume can trigger it.** All 744 corpus files
    /// carry zero non-BMP characters, zero combining marks and zero CR — and the only
    /// numeric character references anywhere are `&#x93;`/`&#x94;`, both BMP. So this is
    /// a correctness fix with no observable change to any export today, and the absence
    /// of a failing test before it is not evidence the walk was right.
    ///
    /// ## Offset-space fidelity (issue: Session 7 #240B adversarial review)
    /// The flat-text space the offsets index deliberately **excludes** any
    /// `data-skip="1"` subtree (footnote-marker button labels, figure captions,
    /// page-break spans, footnote-aside popovers, and the broken cross-reference
    /// dagger) and **counts `<br>` as one `"\n"` character**. This walker therefore:
    ///
    /// - Copies each `data-skip="1"` subtree verbatim through its matching close
    ///   tag **without** advancing `flatPos` or emitting any mark boundary inside
    ///   it. Without this, a highlight positioned after a footnote marker (or any
    ///   skipped subtree) would be shifted left by the cumulative length of the
    ///   preceding skipped text, and a `<mark>` could open inside a `<button>` and
    ///   close outside it — malformed, boundary-crossing HTML.
    /// - Hoists an open `<mark>` out of a skipped subtree (closes it before, lazily
    ///   reopens it at the next flat-text character) so the mark never wraps a
    ///   skipped, possibly block-level element (`<figure>`, `<aside>`).
    /// - Advances `flatPos` by one at each `<br>` (mirroring `.lineBreak → "\n"`),
    ///   so a highlight after a line break lands on the right characters.
    ///
    /// ## Limitations of the post-processing approach
    /// - A highlight that spans across an HTML element boundary (e.g. `<em>`, or a
    ///   hoisted skip subtree) has its mark split across the element, which is valid
    ///   HTML.
    /// - Overlapping highlights are handled by prioritising the one that opens first.
    func injectHighlights(into html: String, highlights: [ExportHighlight]) -> String {
        // Sort highlights by start offset ascending for clean insertion.
        let sorted = highlights.sorted { $0.startOffset < $1.startOffset }
        guard !sorted.isEmpty else { return html }

        var result   = ""
        var flatPos  = 0           // position in the flat-text coordinate space
        var idx      = html.startIndex
        var openEnd  = -1          // endOffset of the logically-open highlight (-1 = none)
        var openCSS  = ""          // CSS class of the logically-open highlight
        var markOpen = false       // whether a physical <mark> is currently unclosed

        func cssClass(_ color: HighlightColor) -> String {
            "hl-\(color.rawValue)"
        }

        // Close the physical <mark> without touching the *logical* highlight state.
        // Used both at a genuine highlight end and to hoist a <mark> out of a
        // skipped, offset-invisible subtree so element nesting stays well-formed.
        func closeMarkTag() {
            if markOpen { result += "</mark>"; markOpen = false }
        }

        // Reconcile the physical <mark> with the logical highlight state at the
        // current flatPos, just before emitting a flat-text character: start a
        // highlight that opens here, and (re)open the <mark> tag when a highlight
        // is logically active but the tag is closed (freshly opened, or previously
        // hoisted around a skip subtree).
        //
        // `width` is how many flat-text positions the character about to be emitted
        // occupies — its UTF-16 code-unit count, because that is the unit the stored
        // offsets are in. The test is a half-open RANGE rather than equality: a stored
        // start can fall INSIDE a multi-unit character, and a `<mark>` cannot split a
        // grapheme cluster, so it opens at the character containing the start. For a
        // one-unit character `flatPos <= s < flatPos + 1` is exactly `s == flatPos`,
        // which is what this was and what every existing test pins.
        func openMarkIfNeeded(width: Int) {
            if openEnd < 0 {
                for hl in sorted where hl.startOffset >= flatPos && hl.startOffset < flatPos + width {
                    openEnd = hl.endOffset; openCSS = cssClass(hl.color)
                    break
                }
            }
            if openEnd >= 0 && !markOpen {
                result += "<mark class=\"\(openCSS)\">"
                markOpen = true
            }
        }

        while idx < html.endIndex {
            let ch = html[idx]

            // ── HTML tag ──
            if ch == "<" {
                let tagStart = idx
                var tagEnd = idx
                while tagEnd < html.endIndex && html[tagEnd] != ">" {
                    tagEnd = html.index(after: tagEnd)
                }
                if tagEnd < html.endIndex { tagEnd = html.index(after: tagEnd) }
                let tag = html[tagStart..<tagEnd]

                // <br> contributes "\n" (one flat-text character) — mirror the
                // offset engine's `.lineBreak → "\n"` so highlights after a line
                // break stay aligned. Treated exactly like a regular character.
                if Self.openTagName(tag) == "br" {
                    openMarkIfNeeded(width: 1)
                    result += tag
                    flatPos += 1
                    idx = tagEnd
                    if openEnd >= 0 && openEnd <= flatPos { closeMarkTag(); openEnd = -1; openCSS = "" }
                    continue
                }

                // A data-skip="1" opening tag begins an offset-invisible subtree
                // the flat-text space excludes. Copy the whole subtree verbatim,
                // never advancing flatPos or emitting a mark boundary inside it,
                // and hoist any open <mark> out of it.
                if let skipTag = Self.skipSubtreeTagName(tag) {
                    closeMarkTag()               // hoist; keep openEnd/openCSS to reopen later
                    result += tag
                    idx = tagEnd
                    // Copy through the matching close tag, tracking nesting depth on
                    // the same tag name. The depth is load-bearing: a list part (#1371)
                    // routinely holds an element of its own tag — a label span holding a
                    // small-caps span, an aside span holding a page-break span, the trailing
                    // div holding a closer div — and ending the skip at the INNER close tag
                    // would count the rest of the part as flat text. A self-closing skip tag
                    // has no subtree to consume.
                    if !Self.isSelfClosing(tag) {
                        var depth = 1
                        while idx < html.endIndex && depth > 0 {
                            if html[idx] == "<" {
                                var tEnd = idx
                                while tEnd < html.endIndex && html[tEnd] != ">" {
                                    tEnd = html.index(after: tEnd)
                                }
                                if tEnd < html.endIndex { tEnd = html.index(after: tEnd) }
                                let inner = html[idx..<tEnd]
                                result += inner
                                idx = tEnd
                                if Self.isCloseTag(inner, name: skipTag) {
                                    depth -= 1
                                } else if Self.isOpenTag(inner, name: skipTag) {
                                    depth += 1
                                }
                            } else {
                                result += String(html[idx])
                                idx = html.index(after: idx)
                            }
                        }
                    }
                    continue
                }

                // ── Ordinary tag — copy verbatim, don't advance flatPos ──
                result += tag
                idx = tagEnd
                continue
            }

            // ── HTML entity — counts as 1 flat-text character ──
            if ch == "&" {
                var entEnd = idx
                while entEnd < html.endIndex && html[entEnd] != ";" {
                    entEnd = html.index(after: entEnd)
                }
                if entEnd < html.endIndex { entEnd = html.index(after: entEnd) }
                let entity = String(html[idx..<entEnd])

                openMarkIfNeeded(width: 1)
                result += entity
                flatPos += 1
                idx = entEnd
                if openEnd >= 0 && openEnd <= flatPos { closeMarkTag(); openEnd = -1; openCSS = "" }
                continue
            }

            // ── Regular flat-text character ──
            // Advance by the character's UTF-16 code-unit count, not by one. The
            // offsets are UTF-16 (the JS `charToNode` map holds one entry per code
            // unit), while `html[idx]` steps by Swift Character, so a step of 1 put
            // every position after an astral character or a combining sequence one
            // short — and because the boundary tests were equalities, the `<mark>`
            // did not open late, it never opened or never closed.
            let width = ch.utf16.count
            openMarkIfNeeded(width: width)
            result += String(ch)
            flatPos += width
            idx = html.index(after: idx)
            if openEnd >= 0 && openEnd <= flatPos { closeMarkTag(); openEnd = -1; openCSS = "" }
        }

        // Close any highlight still physically open at end of document.
        closeMarkTag()

        return result
    }

    // MARK: - Highlight injection tag helpers

    /// The lowercased tag name of an *opening* element tag substring
    /// (`<button …>` → `"button"`), or `nil` if `tag` is a closing tag (`</…>`),
    /// a comment/PI/doctype (`<!…`, `<?…`), or otherwise not an opening tag.
    private static func openTagName(_ tag: Substring) -> String? {
        guard tag.hasPrefix("<"), !tag.hasPrefix("</"),
              !tag.hasPrefix("<!"), !tag.hasPrefix("<?") else { return nil }
        var name = ""
        for ch in tag.dropFirst() {
            if ch.isLetter || ch.isNumber { name.append(ch) } else { break }
        }
        return name.isEmpty ? nil : name.lowercased()
    }

    /// The lowercased tag name of a *closing* element tag substring
    /// (`</aside>` → `"aside"`), or `nil` if `tag` is not a closing tag.
    private static func closeTagName(_ tag: Substring) -> String? {
        guard tag.hasPrefix("</") else { return nil }
        var name = ""
        for ch in tag.dropFirst(2) {
            if ch.isLetter || ch.isNumber { name.append(ch) } else { break }
        }
        return name.isEmpty ? nil : name.lowercased()
    }

    /// Returns the opening tag's lowercased name when `tag` is an opening element
    /// tag carrying `data-skip="1"` — the marker the flat-text offset engine uses
    /// to exclude a subtree — else `nil`. Closing tags and comments never match.
    private static func skipSubtreeTagName(_ tag: Substring) -> String? {
        guard tag.contains("data-skip=\"1\"") else { return nil }
        return openTagName(tag)
    }

    /// `true` when `tag` is a self-closing element tag (`<… />`). The serializer
    /// never emits a self-closing `data-skip` element today, but the skip walk
    /// stays correct if one is ever introduced.
    private static func isSelfClosing(_ tag: Substring) -> Bool {
        guard tag.hasSuffix(">") else { return false }
        for ch in tag.dropLast().reversed() {
            if ch == "/" { return true }
            if !ch.isWhitespace { return false }
        }
        return false
    }

    /// `true` when `tag` is the closing tag `</name>` (case-insensitive).
    private static func isCloseTag(_ tag: Substring, name: String) -> Bool {
        closeTagName(tag) == name
    }

    /// `true` when `tag` opens a (non-self-closing) element named `name`
    /// (case-insensitive) — used to bump skip-subtree nesting depth for same-name
    /// descendants.
    private static func isOpenTag(_ tag: Substring, name: String) -> Bool {
        openTagName(tag) == name && !isSelfClosing(tag)
    }

    /// CSS for the export's highlight colours, each the reader's own (`HighlightColor.tint`). Embed in the export stylesheet,
    /// after ``ReaderPage/documentCSS``, whose text colours its last rule stands over.
    ///
    /// It paints the elements that ``injectHighlights(into:highlights:)`` writes, `<mark class="hl-{color}">`.
    public static let highlightCSS: String = (HighlightColor.allCases.map {
        "mark.hl-\($0.rawValue) { background: \($0.tint.css); }"
    } + ["""
    /* #1602, L207: all text inside a highlight is drawn in the highlight's text colour, as the reader's
       page draws it. Over these tints a link's own colour is as low as 2.47:1 (a person's name on
       purple), and a dateline's 4.34:1. A link keeps its underline. */
    mark[class^="hl-"], mark[class^="hl-"] * { color: var(--color-highlight-text, rgb(0,0,0)); }
    """]).joined(separator: "\n")

    /// Renders a traditional numbered footnote section for visible display below
    /// the document body. This section is outside `.frus-document` and therefore
    /// excluded from the JS flat-text offset engine.
    private func footnoteSectionHTML(_ footnotes: [FRUSRenderNode]) -> String {
        var html = "<section class=\"footnotes-section\"><hr class=\"fn-rule\">"
            + headingElement(level: headings.notes, cssClass: "fn-section-heading", content: "Footnotes")
            + "<ol class=\"fn-list\">"
        for footnote in footnotes {
            guard case .footnoteBody(let id, let type, _, let seq, let label, let children) = footnote else { continue }
            let key = idScope + FRUSRenderNode.footnoteDOMKey(id: id, sequentialNumber: seq)
            // The label span is the PRINTED number and is now visible (HTMLTemplate no longer
            // hides it, and the list no longer carries a decimal counter). The `<ol>` counter it
            // replaces was positional, so it disagreed with the volume in 134,697 of 268,465
            // documents with notes — every volume whose footnotes run continuously across a page,
            // plus every document whose unnumbered source note occupied slot 1.
            html += "<li class=\"fn-list-item\" id=\"fnote-\(escaped(key))\">"
                + "<span class=\"fn-list-label\">\(markerGlyph(label: label, type: type))</span>"
            html += block(children)
            // The footnotes section sits outside .frus-document (the offset engine's
            // DFS root), so the chip cannot perturb flat-text offsets.
            html += classificationChipHTML(type: type, children: children)
            html += "</li>"
        }
        html += "</ol></section>"
        return html
    }

    // MARK: - Node Rendering

    /// Recursively converts a single `FRUSRenderNode` to an HTML string.
    ///
    /// ## Whitespace policy
    /// No formatting whitespace (newlines, indentation) is inserted between or
    /// around elements. Every inter-element `\n` or space would create a DOM text
    /// node that `kOffsetEngineJS` counts as a character, breaking the
    /// Swift–JS offset equivalence. All HTML is deliberately compact.
    ///
    /// The only `\n` characters in the output are those explicitly contributed by
    /// `.lineBreak` nodes (via `<br>` elements) — exactly matching the Swift DFS
    /// which appends `"\n"` only for `.lineBreak`.
    private func nodeToHTML(_ node: FRUSRenderNode) -> String {
        switch node {

        // MARK: Block elements — no trailing newline (whitespace = spurious text node)

        case .heading(let children):
            // The document's first heading carries the plan's label (L34: *As published:* under a title of
            // the author's), under data-skip, so the flat text is what it was.
            var label = ""
            if !drawState.headingDrawn, let text = headings.label, !text.isEmpty {
                label = "<span class=\"as-published\" data-skip=\"1\">\(escaped(text)) </span>"
            }
            drawState.headingDrawn = true
            return headingElement(level: headings.document, cssClass: "doc-heading", content: label + inline(children))

        case .dateline(let children):
            return "<p class=\"dateline\">\(inline(children))</p>"

        case .paragraph(let children):
            return "<p class=\"body\">\(inline(children))</p>"

        case .letterOpener(let children):
            return "<div class=\"letter-opener\">\(inline(children))</div>"

        case .letterCloser(let children):
            return "<div class=\"letter-closer\">\(inline(children))</div>"

        case .salutation(let children):
            return "<p class=\"salutation\">\(inline(children))</p>"

        case .editorialNoteBlock(let children):
            return "<div class=\"editorial-note\" role=\"note\">\(block(children))</div>"

        case .titlePageBlock(let children):
            return "<div class=\"title-page\">\(block(children))</div>"

        case .attachmentBlock(let n, let children):
            let attr = n.map { " data-n=\"\(escaped($0))\"" } ?? ""
            return "<section class=\"attachment\"\(attr)>\(block(children))</section>"

        case .attachmentHeading(let children):
            return headingElement(level: headings.attachment, cssClass: "attachment-heading", content: inline(children))

        case .tableBlock(let caption, let rows):
            // No whitespace between table elements — every character inside
            // <table> that is not inside a <td> is a spurious text node.
            let isBoxed = boxesTables && drawState.openTables == 0
            drawState.openTables += 1
            defer { drawState.openTables -= 1 }
            var t = "<table class=\"frus-table\">"
            // #1495: the caption the volume printed, as the table's own <caption> — which HTML
            // requires be the table's first child — under data-skip, since it is not flat text.
            if let caption {
                t += "<caption class=\"table-caption\" data-skip=\"1\">\(inline(caption))</caption>"
            }
            for row in rows {
                t += "<tr>"
                for cell in row {
                    var attrs = " class=\"frus-cell\""
                    if cell.rowSpan > 1 { attrs += " rowspan=\"\(cell.rowSpan)\"" }
                    if cell.colSpan > 1 { attrs += " colspan=\"\(cell.colSpan)\"" }
                    t += "<td\(attrs)>\(inline(cell.children))</td>"
                }
                t += "</tr>"
            }
            t += "</table>"
            return isBoxed ? Self.tableBox(t) : t

        case .listBlock(let type, let heading, let items, let trailing):
            let tag: String
            let extraClass: String
            switch type {
            case "ordered":  tag = "ol"; extraClass = ""
            case "simple":   tag = "ul"; extraClass = " simple"
            default:         tag = "ul"; extraClass = ""
            }
            // #1371: a list the volume numbered draws its own labels where the bullet goes, so it
            // takes no bullet. #1371's count finds as many labels as items in every labelled list.
            let labelled = items.contains(where: \.isLabelled) ? " labelled" : ""
            var html = ""
            if let heading {
                html += "<div class=\"list-heading\" data-skip=\"1\">\(inline(heading))</div>"
            }
            // No whitespace between <ul>/<ol> and <li> elements. An item with an `xml:id` keeps it
            // as `id="ix-…"`, the id an index's "See" reference lands on; the prefix keeps it apart
            // from `fnote-`, `x-` and a document's own anchors, and the scope, as a note's, keeps
            // two indexes on one page apart (#2105). An item of links alone is
            // `class="links-only"`, which the reader's stylesheet draws as targets.
            let inner = items.map { entry in
                let id = entry.id.map { " id=\"ix-\(escaped(idScope + $0))\"" } ?? ""
                let linksOnly = Self.holdsOnlyLinks(entry, links: links) ? " class=\"links-only\"" : ""
                return "<li\(id)\(linksOnly)>\(listLeadHTML(entry.lead))\(inline(entry.children))</li>"
            }.joined()
            html += "<\(tag) class=\"frus-list\(extraClass)\(labelled)\">\(inner)</\(tag)>"
            if !trailing.isEmpty {
                html += "<div class=\"list-trailing\" data-skip=\"1\">\(listLeadHTML(trailing))</div>"
            }
            return html

        // MARK: Inline elements

        case .plainText(let text):
            return escaped(text)

        case .boldText(let children):
            return "<strong>\(inline(children))</strong>"

        case .italicText(let children):
            return "<em>\(inline(children))</em>"

        case .smallCapsText(let children):
            return "<span class=\"small-caps\">\(inline(children))</span>"

        case .underlineText(let children):
            return "<span class=\"underline\">\(inline(children))</span>"

        case .termText(let children):
            return "<span class=\"term\">\(inline(children))</span>"

        case .suppliedText(let children):
            return "<span class=\"supplied\">[\(inline(children))]</span>"

        case .sicText(let children):
            return "<s class=\"sic\">\(inline(children))</s>"

        case .corrText(let children):
            return "<span class=\"corr\">\(inline(children))</span>"

        case .formulaText(let text):
            return "<em class=\"formula\">\(escaped(text))</em>"

        case .lineBreak:
            // <br> contributes "\n" to flat text — the JS walker handles
            // <br> specially, emitting "\n". No trailing whitespace here.
            return "<br>"

        // MARK: Offset-invisible leaf elements (data-skip="1")

        case .pageBreak(let number):
            let label = pageLabel(number)
            return "<span class=\"page-break\" data-skip=\"1\" data-page=\"\(escaped(label))\"></span>"

        case .figureBlock(let figure):
            // Reached from an inline context — a paragraph, a cell, an item: `block(_:)` draws a
            // figure that stands between blocks.
            return figureHTML(figure, asBlock: false)

        case .elementSpace:
            // #1516 fold-in: the space the TEI encodes between two inline elements. Drawn, and
            // not flat text, so data-skip — the offset engine and `injectHighlights` pass over it.
            return "<span class=\"element-space\" data-skip=\"1\"> </span>"

        case .printedMark(let children):
            // L173: inside a line, as in a postscript. `block(_:)` draws a mark that stands between blocks.
            return "<span class=\"printed-mark\" data-skip=\"1\">\(inline(children))</span>"

        case .footnoteMarker(let id, let type, let seq, let label):
            // data-skip="1" — marker text is excluded from flat-text offset count.
            let domKey = FRUSRenderNode.footnoteDOMKey(id: id, sequentialNumber: seq)
            switch footnotePrinting.call(key: domKey, label: label) {
            case .note:
                break
            case .text:
                // The note does not print: the volume's number stays, as text (#2007).
                return "<sup class=\"fn-call\" data-skip=\"1\">\(escaped(label ?? ""))</sup>"
            case .omitted:
                return ""
            }
            let key = idScope + domKey
            return "<button class=\"fn-marker\(label == nil ? " fn-marker-unnumbered" : "")\" "
                + "data-skip=\"1\" popovertarget=\"fn-\(escaped(key))\" "
                + "aria-label=\"\(escaped(Self.markerAccessibilityLabel(label: label, type: type)))\">"
                + "\(markerGlyph(label: label, type: type))</button>"

        case .footnoteBody:
            // Footnote bodies appear in model.footnotes, not model.bodyNodes.
            // If one appears here via an unexpected path, render it as an aside.
            return footnoteAsideHTML(node)

        // MARK: Interactive links

        // HTML nests no `<a>`: a link that holds another is written around its text alone
        // (`withoutLinks(_:)`), or, where it gives way to the one inside, as plain text around it
        // (`givesWayToInnerLink(_:links:)`). On a collection's page (L52) a person or a term the page has no row for
        // gives way, and is written as its text, as a cross-reference the page gives no address does (L68).
        case .persNameLink(let ref, let children, _):
            if Self.givesWayToInnerLink(node, links: links) { return inline(children) }
            let href = links.pageAnchor(for: node).map { "#\(escaped($0))" }
                ?? ref.map { "frusexplorer://person/\(urlEncoded($0.hasPrefix("#") ? String($0.dropFirst()) : $0))" } ?? "#"
            return "<a class=\"pers-name\" href=\"\(href)\">\(inline(Self.withoutLinks(children)))</a>"

        case .glossLink(let ref, let children, _):
            if Self.givesWayToInnerLink(node, links: links) { return inline(children) }
            let href = links.pageAnchor(for: node).map { "#\(escaped($0))" }
                ?? ref.map { "frusexplorer://gloss/\(urlEncoded($0.hasPrefix("#") ? String($0.dropFirst()) : $0))" } ?? "#"
            return "<a class=\"gloss\" href=\"\(href)\">\(inline(Self.withoutLinks(children)))</a>"

        case .crossRefLink(let target, let volumeId, let broken, let citing, let children):
            if Self.givesWayToInnerLink(node, links: links) { return inline(children) }
            // L68: on a collection's page, the address the page gives the reference: the cited document's place or a
            // note's on the page, or a page on history.state.gov, where 1.0 wrote the reader's link below, which a
            // browser cannot follow. A reference the page gives no address has given way above, and is its words.
            if let address = links.crossReferenceAddress(for: node) {
                return "<a class=\"cross-ref\" href=\"\(escaped(address))\">\(inline(Self.withoutLinks(children)))</a>"
            }
            // URL: frusexplorer://doc/{target}/{volumeId} (target first so
            // FRUSURLSchemeHandler can extract it as pathComponents[0]).
            //
            // Encoded with `urlComponentEncoded`, NOT `urlEncoded`: `.urlPathAllowed` leaves both
            // '/' and ':' bare, so an external target arrived at `dispatch(url:)` already split.
            // `http://would.be` became `frusexplorer://doc/http://would.be`, whose path components
            // are ["http:", "would.be"] — read as target "http:" in a VOLUME NAMED "would.be", so
            // tapping an external link offered to download a volume that does not exist. The
            // broken-ref branch below already guards this; the ordinary branch did not.
            let path: String
            if let vol = volumeId, !vol.isEmpty {
                path = "\(urlComponentEncoded(target))/\(urlComponentEncoded(vol))"
            } else {
                path = urlComponentEncoded(target)
            }
            if let broken {
                // A dead reference (issue #240): still an <a> so the tap is captured, but the
                // `brokenref` host routes to the explanation sheet and never navigates a document.
                // Dotted underline + muted colour + a data-skip'd marker glyph is a non-colour-only
                // affordance. The marker MUST carry data-skip="1" so the JS flat-text walker doesn't
                // count it and shift every downstream highlight offset.
                //
                // The target is encoded with the strict alphanumeric charset (NOT urlPathAllowed):
                // `.urlPathAllowed` leaves '/' bare — a target containing one would split into two
                // path components and the dispatch registry lookup would silently miss.
                let a11y = Self.brokenRefAriaLabel(reason: broken.reason)
                let strictTarget = target.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? target
                return "<a class=\"cross-ref-broken\" href=\"frusexplorer://brokenref/\(strictTarget)\" "
                    + "role=\"button\" aria-label=\"\(escaped(a11y))\">\(inline(Self.withoutLinks(children)))"
                    + "<span class=\"cross-ref-broken-mark\" data-skip=\"1\" aria-hidden=\"true\">\u{2020}</span></a>"
            }
            // #1509: a page link carries what its footnote names as a query, which
            // `FRUSURLSchemeHandler` hands back with the tap — `?no=497&day=6-5` — so the reader opens
            // the document the footnote means among several the page names.
            var query = ""
            if let citing {
                var components = URLComponents()
                components.queryItems = citing.queryItems
                query = "?" + escaped(components.percentEncodedQuery ?? "")
            }
            return "<a class=\"cross-ref\" href=\"frusexplorer://doc/\(path)\(query)\">\(inline(Self.withoutLinks(children)))</a>"

        // MARK: Unknown / passthrough

        case .unknown(let name, let children):
            return "<span class=\"unknown\" data-element-name=\"\(escaped(name))\">\(inline(children))</span>"
        }
    }

    // MARK: - List leads (#1371)

    /// Draws a list's labels and other non-item children, each in its own `data-skip="1"`
    /// span: they are printed text but not flat text, so neither the offset engine nor
    /// `injectHighlights` may count them.
    private func listLeadHTML(_ lead: [ListLead]) -> String {
        lead.map { part in
            switch part {
            case .label(let children):
                return "<span class=\"list-label\" data-skip=\"1\">\(inline(children))</span>"
            case .other(let children):
                return "<span class=\"list-aside\" data-skip=\"1\">\(inline(children))</span>"
            }
        }.joined()
    }

    /// Whether a list item holds links and no text beside them: a table of contents' line
    /// ("Preface III"), a name alone in a list of participants, or an index entry whose page numbers
    /// the TEI prints with no comma between them ("Davis, Richard H., 18n 24n 131n",
    /// frus1961-63v06). The serializer writes such an item as `<li class="links-only">`, and on
    /// screen the reader's stylesheet (`ReaderPage.documentCSS`) draws its links, and the footnote
    /// markers beside them, as boxes at least 24 px square: with no text beside them, the inline
    /// exception of WCAG 2.2's 2.5.8 (Target Size (Minimum)) does not reach them, and axe checks each.
    ///
    /// Text is any character but whitespace in the item's content. Supplied text's brackets and a block
    /// inside the item other than a paragraph count as text. A link that holds another link is read as
    /// the serializer writes it: one link, whose whole text it holds (`withoutLinks(_:)`), or, where it
    /// gives way to the link inside (`givesWayToInnerLink(_:)`), its own text as text and the links
    /// inside it as links. Until S21b's follow-up the serializer wrote two nested `<a>` elements, which
    /// a browser's parser splits, and such an item counted as text. Formatting
    /// and a paragraph around a link are looked into (`<strong><a>Preface</a></strong>`). A label
    /// printed beside the item, which the stylesheet floats into the list's margin and axe reads as a
    /// block of its own, a space between two inline elements, a page break, a line break, a footnote
    /// marker and a nested list, whose items are blocks of their own, are no text. An item with no
    /// link holds no links. The reader's rule: ``holdsOnlyLinks(_:links:)`` with ``ReferenceLinks/reader``.
    static func holdsLinksAlone(_ entry: ListItemEntry) -> Bool {
        holdsOnlyLinks(entry, links: .reader)
    }

    /// Whether `entry` holds links alone, its links read as `links` write them (L52): ``holdsLinksAlone(_:)``'s rule,
    /// where on a collection's page a person or a term the page writes as its text is read as text around what it
    /// holds. A name of its own, so that `holdsLinksAlone` stays one function a caller can pass.
    static func holdsOnlyLinks(_ entry: ListItemEntry, links: ReferenceLinks) -> Bool {
        var linkCount = 0
        /// Counts the links in `nodes`, and returns `false` at the first text.
        func holdsNoText(_ nodes: [FRUSRenderNode]) -> Bool {
            for node in nodes {
                switch node {
                case .plainText(let text), .formulaText(let text):
                    if text.contains(where: { !$0.isWhitespace }) { return false }
                case .persNameLink(_, let children, _), .glossLink(_, let children, _),
                     .crossRefLink(_, _, _, _, let children):
                    if givesWayToInnerLink(node, links: links) {
                        if !holdsNoText(children) { return false }
                    } else {
                        linkCount += 1
                    }
                case .boldText(let children), .italicText(let children), .smallCapsText(let children),
                     .underlineText(let children), .termText(let children), .sicText(let children),
                     .corrText(let children), .unknown(_, let children), .paragraph(let children),
                     .printedMark(let children):
                    if !holdsNoText(children) { return false }
                case .elementSpace, .pageBreak, .lineBreak, .footnoteMarker, .listBlock:
                    continue
                case .suppliedText, .heading, .dateline, .letterOpener, .letterCloser, .salutation,
                     .footnoteBody, .tableBlock, .editorialNoteBlock, .figureBlock, .titlePageBlock,
                     .attachmentBlock, .attachmentHeading:
                    return false
                }
            }
            return true
        }
        let leadHoldsNoText = entry.lead.allSatisfy { part in
            switch part {
            case .label: return true
            case .other(let children): return holdsNoText(children)
            }
        }
        return leadHoldsNoText && holdsNoText(entry.children) && linkCount > 0
    }

    // MARK: - A link inside a link

    /// `nodes` with every link in them, at any depth of formatting, written as what it holds: the
    /// children a link writes inside its own `<a>`, since HTML nests no `<a>` in another.
    ///
    /// A browser's parser closes an open `<a>` at the next `<a>` start tag, so a link written inside
    /// another was split: the outer link kept only its text before the inner one, often none, an empty
    /// link (axe's `link-name`); the inner took its own text; and the rest of the outer's text was plain.
    /// frus1961-63v06's contents print "Kennedy-Khrushchev Exchanges" as a `<ref>` to page 1 holding a
    /// `<persName>`, and no part of the line went to page 1; an index's "See" reference whose text is a
    /// name without `@corresp` went to `#`. Of the catalogue's outermost links, 3,268 in 258 volumes hold
    /// another outside a footnote (a reference a person, a term or a reference; a person or a term
    /// another), 2,136 with no text before it. Now the outer link holds all its text and a tap anywhere
    /// on it follows the outer link, the inner's text keeping its formatting, not its link, unless the
    /// outer gives way to the link inside (`givesWayToInnerLink(_:)`). The text, and so every offset, is
    /// the same.
    static func withoutLinks(_ nodes: [FRUSRenderNode]) -> [FRUSRenderNode] {
        nodes.flatMap { node -> [FRUSRenderNode] in
            switch node {
            case .persNameLink(_, let children, _), .glossLink(_, let children, _),
                 .crossRefLink(_, _, _, _, let children):
                return withoutLinks(children)
            case .boldText(let children): return [.boldText(withoutLinks(children))]
            case .italicText(let children): return [.italicText(withoutLinks(children))]
            case .smallCapsText(let children): return [.smallCapsText(withoutLinks(children))]
            case .underlineText(let children): return [.underlineText(withoutLinks(children))]
            case .termText(let children): return [.termText(withoutLinks(children))]
            case .suppliedText(let children): return [.suppliedText(withoutLinks(children))]
            case .sicText(let children): return [.sicText(withoutLinks(children))]
            case .corrText(let children): return [.corrText(withoutLinks(children))]
            case .unknown(let name, let children): return [.unknown(name: name, children: withoutLinks(children))]
            default: return [node]
            }
        }
    }

    /// Whether `link`, which holds another link, gives way to it: written as plain text around the
    /// links it holds, each written by these same rules, rather than as one link holding them as text.
    ///
    /// The outer link holds its whole text, as the TEI wraps it, but where it would hide a link that
    /// works behind one that does not, or a reference behind a card. It gives way when it leads
    /// nowhere and holds a link that does: a name with no `@corresp`, which is written as a link to
    /// `#`, or a dead reference, which opens only its explanation. And it gives way when it is a
    /// person's or a term's card and holds a working reference: a reference goes somewhere in the
    /// volumes, as an index's "See" reference written inside a name goes to its entry (frus1873p1v1's
    /// index, frus1948v03's and frus1949v04's), and outranks a card. Of the catalogue's 3,268 outermost
    /// links that hold another, 171 in 37 volumes give way: in each, the link a tap reaches is the one
    /// it reached when the browser split them.
    ///
    /// **On a collection's page** (`links`, L52) a person or a term the page has no row for leads nowhere
    /// and always gives way, written as its text, the links inside it by these rules, whether it holds one
    /// or not; one the page has a row for is a card, as in the reader; and a link that works is one that
    /// leads somewhere on the page, or a reference. Since L68 a reference the page gives no address, a dead one
    /// among them, leads nowhere too and always gives way, and a working reference is one with an address.
    static func givesWayToInnerLink(_ link: FRUSRenderNode, links: ReferenceLinks = .reader) -> Bool {
        if links.isPage {
            switch link {
            case .persNameLink, .glossLink:
                if links.pageAnchor(for: link) == nil { return true }
            case .crossRefLink:
                if links.crossReferenceAddress(for: link) == nil { return true }
            default:
                break
            }
        }
        switch link {
        case .persNameLink(.none, let children, _), .crossRefLink(_, _, .some(_), _, let children):
            return holdsLink(children) { isWorkingLink($0, links: links) }
        case .persNameLink(.some(_), let children, _), .glossLink(_, let children, _):
            return holdsLink(children) { node in
                guard case .crossRefLink(_, _, .none, _, _) = node else { return false }
                return links.isPage ? links.crossReferenceAddress(for: node) != nil : true
            }
        default:
            return false
        }
    }

    /// Whether `link` leads somewhere: a reference that is not dead, a person's card, a term's card; on a
    /// collection's page (L52), a person's or a term's row, and a reference the page gives an address (L68).
    private static func isWorkingLink(_ link: FRUSRenderNode, links: ReferenceLinks = .reader) -> Bool {
        switch link {
        case .crossRefLink(_, _, let broken, _, _):
            return links.isPage ? links.crossReferenceAddress(for: link) != nil : broken == nil
        case .persNameLink(let ref, _, _): return links.isPage ? links.pageAnchor(for: link) != nil : ref != nil
        case .glossLink(let ref, _, _): return links.isPage ? links.pageAnchor(for: link) != nil : ref != nil
        default: return false
        }
    }

    /// Whether `nodes` hold a link `matching` answers yes for, inside formatting or another link, at any
    /// depth.
    private static func holdsLink(_ nodes: [FRUSRenderNode], where matching: (FRUSRenderNode) -> Bool) -> Bool {
        nodes.contains { node in
            switch node {
            case .persNameLink(_, let children, _), .glossLink(_, let children, _),
                 .crossRefLink(_, _, _, _, let children):
                return matching(node) || holdsLink(children, where: matching)
            case .boldText(let children), .italicText(let children), .smallCapsText(let children),
                 .underlineText(let children), .termText(let children), .suppliedText(let children),
                 .sicText(let children), .corrText(let children), .unknown(_, let children):
                return holdsLink(children, where: matching)
            default:
                return false
            }
        }
    }

    // MARK: - Footnote Aside

    /// Renders a `footnoteBody` node as an `<aside popover>` element.
    ///
    /// Called for nodes in `model.footnotes`. `data-skip="1"` marks the aside
    /// as offset-invisible so the JS flat-text engine excludes its text.
    private func footnoteAsideHTML(_ node: FRUSRenderNode) -> String {
        guard case .footnoteBody(let id, let type, _, let seq, _, let children) = node else {
            return ""
        }
        let key = idScope + FRUSRenderNode.footnoteDOMKey(id: id, sequentialNumber: seq)
        let typeClass = footnoteTypeClass(type)
        // No whitespace inside or after the aside — it has data-skip="1" so the
        // JS walker skips the element, but sibling text nodes (e.g. "\n" after
        // </aside>) ARE visible to the walker and would cause mismatches.
        // The chip rides inside the (already offset-invisible) aside.
        return "<aside class=\"footnote \(typeClass)\" id=\"fn-\(escaped(key))\" popover data-skip=\"1\">\(block(children))\(classificationChipHTML(type: type, children: children))</aside>"
    }

    // MARK: - Classification Chip (Source Explorer Phase 5)

    /// Builds the classification chip for a `.source` footnote, or `""` when chips
    /// are disabled (exports), the footnote is not a source note, or the note carries
    /// no confident classification-markings sentence.
    ///
    /// The note text is recovered with the shared flat-text DFS, its `[Source: …]`
    /// wrapper collapsed exactly as indexing does (`StoredSourceNote.normalizeWrapper`),
    /// and the marking extracted by the same S1 derivation stored in
    /// `document_sources.classification` — so the chip in the reading view always
    /// matches the Source Explorer's.
    ///
    /// The chip follows its words for a screen reader, *Classification markings:*, written as text in a
    /// `visually-hidden` span, which `ReaderPage` draws nowhere and leaves out of a selection (L146, #2275).
    /// Until L146 they were an `aria-label` on the chip's span, which has no role, so a screen reader may pass
    /// over them. They are in the note's `textContent`, the context Look Up in NARA reads beside a selection;
    /// `ClassificationChipSerializationTests` holds what it offers for three real notes to what it offered
    /// without them.
    private func classificationChipHTML(type: FootnoteType, children: [FRUSRenderNode]) -> String {
        guard annotateSourceClassification, type == .source else { return "" }
        // Collapse whitespace the same way indexing's `normalizedWhitespace` does.
        let collapsed = flatText(of: children)
            .split(whereSeparator: \.isWhitespace).joined(separator: " ")
        let note = StoredSourceNote.normalizeWrapper(collapsed)
        guard let marking = SourceNoteParser.classificationMarking(fromSourceNote: note) else {
            return ""
        }
        // Joined with the marking after one space: "Classification markings: Secret; Nodis".
        let words = String(localized: "document.footnote.classification",
                           defaultValue: "Classification markings:")
        // data-skip is belt-and-suspenders: both insertion points are already
        // offset-invisible (aside data-skip; footnotes section outside the DFS root).
        return "<span class=\"visually-hidden\" data-skip=\"1\">\(escaped(words)) </span>"
            + "<span class=\"classification-chip\" data-skip=\"1\">\(escaped(marking))</span>"
    }

    // MARK: - Broken cross-references

    /// A concise localized VoiceOver label for a broken cross-reference, by failure reason.
    /// The full explanation is in the tap-through sheet; this is the inline announcement.
    static func brokenRefAriaLabel(reason: String) -> String {
        let detail: String
        switch reason {
        case "unknownPage":
            detail = String(localized: "the referenced page could not be found")
        case "unknownVolume":
            detail = String(localized: "the referenced volume isn’t part of this collection")
        case "emptyTarget":
            detail = String(localized: "it has no destination")
        default:   // unknownAnchor and any future reason
            detail = String(localized: "the referenced document or section no longer exists")
        }
        return String(localized: "Unresolved cross-reference: \(detail). Activate for details.")
    }

    // MARK: - Aggregation Helpers

    /// Renders an array of nodes as concatenated HTML (inline context).
    private func inline(_ nodes: [FRUSRenderNode]) -> String {
        nodes.map { nodeToHTML($0) }.joined()
    }

    /// Renders an array of nodes as concatenated HTML (block context, no separator): the document
    /// body, an attachment, an editorial note, a title page, a footnote's blocks. A figure here
    /// stands between blocks and is drawn as a `<figure>` (#1516); anywhere else it is a `<span>`.
    /// So does a mark of the book's own (L173), which is drawn as a paragraph of the text is.
    private func block(_ nodes: [FRUSRenderNode]) -> String {
        nodes.map { node -> String in
            switch node {
            case .figureBlock(let figure):
                return figureHTML(figure, asBlock: true)
            case .printedMark(let children):
                return "<p class=\"body printed-mark\" data-skip=\"1\">\(inline(children))</p>"
            default:
                return nodeToHTML(node)
            }
        }.joined()
    }

    // MARK: - Figures (#1516)

    /// Draws a figure: its head, its image (or the placeholder), its captions and a video's link.
    ///
    /// All of it under `data-skip="1"`: none of it is flat text, so neither the offset engine nor
    /// `injectHighlights` may count it.
    ///
    /// - Parameter asBlock: `true` between blocks, where the figure is a `<figure>`. `false` inside
    ///   a paragraph, a table cell or a list item, where it must be a `<span>`: a `<figure>` start
    ///   tag closes an open `<p>` when the page is parsed, so the rest of the sentence would fall
    ///   out of its paragraph (32 figures with a graphic sit in a `<p>` in the corpus's documents,
    ///   45 in a cell).
    private func figureHTML(_ figure: FigureBlock, asBlock: Bool) -> String {
        let container = asBlock ? "figure" : "span"
        let part = asBlock ? "div" : "span"
        var html = "<\(container) class=\"frus-figure\(asBlock ? "" : " in-line")\" data-skip=\"1\">"
        if let head = figure.head {
            html += "<\(part) class=\"figure-head\">\(inline(head))</\(part)>"
        }
        if let image = figure.image {
            html += figureImageHTML(image, figure: figure)
        }
        var lines = figure.captions.map { "<\(part) class=\"figure-caption\">\(inline($0))</\(part)>" }
        if let url = figure.videoURL {
            lines.append("<\(part) class=\"figure-caption\">\(videoLinkHTML(url))</\(part)>")
        }
        if !lines.isEmpty {
            html += asBlock ? "<figcaption>\(lines.joined())</figcaption>" : lines.joined()
        }
        return html + "</\(container)>"
    }

    /// The image of a figure, by ``figureImages``: an `<img>`, the placeholder, or — in the
    /// reader — both, the placeholder hidden until the image fails to load.
    private func figureImageHTML(_ image: FigureImageName, figure: FigureBlock) -> String {
        let missing = "<span class=\"figure-missing\">\(escaped(FigureBlock.missingImageLabel))</span>"
        let headText = figure.head.map { flatText(of: $0) } ?? ""
        let alt = escaped(figure.imageDescription
            ?? (headText.isEmpty ? FigureBlock.genericImageDescription : headText))
        switch figureImages {
        case .placeholder:
            return missing
        case .reader, .linked:
            let address: URL?
            if case .linked(let url) = figureImages {
                address = url(image)
            } else {
                address = FRUSURLScheme.figureURL(for: image)
            }
            guard let url = address else { return missing }
            // The handler answers with the image when it is on the device and with a failure
            // when it is not; `onerror` then shows the placeholder in the image's place.
            return "<img class=\"figure-image\" src=\"\(escaped(url.absoluteString))\" alt=\"\(alt)\" "
                + "onerror=\"this.parentNode.classList.add('missing')\">" + missing
        case .embedded(let load):
            guard let data = load(image) else { return missing }
            return "<img class=\"figure-image\" src=\"data:image/png;base64,\(data.base64EncodedString())\" "
                + "alt=\"\(alt)\">"
        }
    }

    /// The link an embedded video prints. In a reader it is a `frusexplorer://doc/` link, which
    /// the app opens in the browser as it opens every external reference, and a host's reader
    /// handles as it handles every reader link; anywhere else it is the page's own address, since an
    /// exported file is read outside the app.
    private func videoLinkHTML(_ url: URL) -> String {
        let label = escaped(FigureBlock.videoLinkLabel)
        switch figureImages {
        case .reader, .linked:
            return "<a class=\"cross-ref figure-video\" "
                + "href=\"frusexplorer://doc/\(urlComponentEncoded(url.absoluteString))\">\(label)</a>"
        case .placeholder, .embedded:
            return "<a class=\"cross-ref figure-video\" href=\"\(escaped(url.absoluteString))\">\(label)</a>"
        }
    }

    // MARK: - Type Helpers

    private func footnoteTypeClass(_ type: FootnoteType) -> String {
        switch type {
        case .footnote:      return "fn-footnote"
        case .editorial:     return "fn-editorial"
        case .source:        return "fn-source"
        case .unclassified:  return "fn-unclassified"
        }
    }

    private func pageLabel(_ number: PageNumber) -> String {
        switch number {
        case .arabic(let n):       return "\(n)"
        case .roman(let n):        return "\(n)"
        case .prefixed(let s):     return s
        case .unparseable(let s):  return s
        // A page printed without its number shows as printed, in brackets (#1503 review round 1).
        case .unnumbered(let n):   return "[\(n)]"
        // A page of the volume's other pagination shows the number it prints (#1511).
        case .otherPagination(let n): return "\(n)"
        // A misprinted number shows as the TEI writes it, with the editors' reading (#2075): the
        // label the break showed when it was unparseable.
        case .misnumbered(let printed, let page): return "\(printed) [\(page)]"
        }
    }

    // MARK: - String Escaping

    /// HTML-escapes the five characters that are special in HTML text and attributes.
    private func escaped(_ text: String) -> String {
        text
            .replacingOccurrences(of: "&",  with: "&amp;")
            .replacingOccurrences(of: "<",  with: "&lt;")
            .replacingOccurrences(of: ">",  with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'",  with: "&#39;")
    }

    /// Percent-encodes a string for inclusion in a URL path component.
    private func urlEncoded(_ text: String) -> String {
        text.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? text
    }

    /// Percent-encodes one path COMPONENT, so a value containing '/' or ':' survives as a single
    /// component instead of splitting into several.
    ///
    /// `.urlPathAllowed` permits both characters — correct for a whole path, wrong for a component
    /// spliced into one. Only 83 of the corpus's 1,964,788 `<ref target>` values contain either
    /// (53 `http`, 14 `https`, 16 `mailto`), so this changes the emitted href for those and is a
    /// no-op for every other cross-reference.
    private func urlComponentEncoded(_ text: String) -> String {
        let allowed = CharacterSet.urlPathAllowed.subtracting(CharacterSet(charactersIn: "/:"))
        return text.addingPercentEncoding(withAllowedCharacters: allowed) ?? text
    }
}
