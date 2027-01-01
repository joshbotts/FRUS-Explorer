// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - Render Node

/// Layer 2 output: a rendering instruction that maps directly to a SwiftUI view or text run.
///
/// `FRUSRenderNode` is the output of `ASTToRenderNodeConverter`, which converts a
/// `FRUSDocumentAST` (Layer 1) into rendering instructions (Layer 2). The SwiftUI
/// renderer (`FRUSDocumentRenderer`, Layer 3) consumes these nodes to build the view.
///
/// ## Block vs Inline
/// Block nodes map to `VStack` children — each renders on its own visual line.
/// Inline nodes contribute to a text run within a block.
///
/// ## Footnotes
/// `footnoteMarker` appears inline at the reference point in the body text.
/// `footnoteBody` is collected by `FRUSDocumentRenderModel` for bottom-of-document rendering.
/// The converter assigns sequential numbers during the single conversion pass.
///
/// Version history:
///   1.0 — Session 06: initial implementation (core elements)
///   1.1 — Session 07: full element coverage (page breaks, tables, lists, editorial notes, etc.)
///   1.x — Session 42: `.footnoteBody` and `.footnoteMarker` gain `displayLabel: String` and `printedNumber: String?`
///   1.2 — Session 78: `.attachmentBlock` and `.attachmentHeading` added for `<frus:attachment>` rendering
///   1.3 — Session 79: `.titlePageBlock` added for `<titlePage>` centred rendering
///   1.4 — #985: `displayLabel` becomes `String?` on both footnote cases — a note the volume
///          printed without a number no longer gets one invented. `.footnoteMarker` gains `type`
///          (to pick an affordance for the `nil` case) and `sequentialNumber` (so it can derive
///          the same DOM key as its body via `footnoteDOMKey`, the pairing having previously
///          rested on a shared label that was neither unique nor well-formed).
///   1.5 — #1371: `.listBlock` carries the list's `heading`, each item's printed label and the
///          list's other children (``ListItemEntry``, ``ListLead``), all outside the flat text.
///          The shape changed rather than a case being added, so every switch that names
///          `.listBlock` had to be revisited by the compiler; a new case would have fallen into
///          the `default:` arms of `appendFlatText`, `appendFlatTextBlocks` and
///          `FRUSURLSchemeHandler`'s scan without a word.
///   1.6 — #1495: `.tableBlock` carries the table's `caption` — its `<head>`, the title or unit line
///          the volume printed above it — converted like any other inline content, so a footnote in
///          it is numbered and collected where it stands. Like a list's heading it is drawn by every
///          renderer and counted by none of the offset walkers. The shape changed again rather than
///          a case being added, for the reason 1.5 gives.
///   1.7 — #1509: `.crossRefLink` carries `citing`, what a page link's footnote names, defaulted to
///          `nil` so a link built without one is unchanged; it is no text, and no walker reads it.
///   1.8 — #1516: `.figureBlock` carries the whole figure (``FigureBlock``) — its image's name, its
///          head, its captions and a video's link — where it carried the graphic's name alone; and
///          `.elementSpace`, the space between two inline elements. Neither is flat text: a figure
///          was already skipped by every offset walker, and `.elementSpace` falls into the same
///          arms, so every document's flat text is byte-identical.
///   1.9 — L173: `.printedMark`, words of the book's own that a volume's file tags as a source note
///          (the owner's answer 795). A `.footnoteMarker` until then, and no more flat text than that
///          was, so every document's flat text is byte-identical. The switches with a `default:` arm
///          were each read by hand, for the reason 1.5 gives.
public indirect enum FRUSRenderNode: Sendable {

    // MARK: Block Elements

    /// Document heading (`<head>`). Rendered with prominent typography.
    case heading([FRUSRenderNode])

    /// Date and location line (`<dateline>`). Rendered with secondary typography.
    case dateline([FRUSRenderNode])

    /// Opening block of a letter or memo (`<opener>`).
    case letterOpener([FRUSRenderNode])

    /// Closing block of a letter or memo (`<closer>`).
    case letterCloser([FRUSRenderNode])

    /// Salutation line within opener or closer (`<salute>`).
    case salutation([FRUSRenderNode])

    /// Paragraph (`<p>`).
    case paragraph([FRUSRenderNode])

    /// Footnote body, rendered in the footnote section at the bottom of the document.
    /// `printedNumber` is the raw TEI `@n` value (nil for notes without `@n`).
    /// `sequentialNumber` is the 1-based counter assigned by the converter.
    /// `displayLabel` is the number **as printed in the volume**, or `nil` when the note carries
    /// none. It is never synthesised — see the `#985` note on `footnoteMarker`.
    case footnoteBody(id: String?, type: FootnoteType, printedNumber: String?, sequentialNumber: Int, displayLabel: String?, children: [FRUSRenderNode])

    // MARK: Inline Elements

    /// Plain character data.
    case plainText(String)

    /// Bold text (`<hi rend="bold">`).
    case boldText([FRUSRenderNode])

    /// Italic text (`<hi rend="italic">`).
    case italicText([FRUSRenderNode])

    /// Small-caps text (`<hi rend="smallcaps">`).
    case smallCapsText([FRUSRenderNode])

    /// Underlined text (`<hi rend="underline">`).
    case underlineText([FRUSRenderNode])

    /// Technical term (`<term>`). Rendered with subtle visual distinction.
    case termText([FRUSRenderNode])

    // MARK: Footnote Marker

    /// Inline superscript footnote reference number.
    ///
    /// `displayLabel` matches the corresponding `footnoteBody.displayLabel`, and is `nil` for a
    /// note the volume printed without a number — chiefly the unnumbered source note, which is
    /// 193,500 of the corpus's 196,040 id-less notes. Before #985 this was a non-optional
    /// `printedNumber ?? "\(sequentialNumber)"`, which handed the source note the label "1" and
    /// collided with the real footnote 1 in 51,368 documents.
    ///
    /// `type` rides along solely so a renderer can pick an affordance for the `nil` case: a
    /// `.source` note is this document's provenance and earns the archival mark, while the ~73
    /// other unnumbered notes in the corpus must not, since an archival glyph on them would
    /// assert a provenance they do not carry.
    ///
    /// `sequentialNumber` is NOT for display. It exists so the marker can derive the same DOM key
    /// as its body through ``footnoteDOMKey(id:sequentialNumber:)`` — the two must agree or the
    /// popover does not open, and they no longer share a label to agree on.
    case footnoteMarker(id: String?, type: FootnoteType, sequentialNumber: Int, displayLabel: String?)

    // MARK: Printed Marks (L173)

    /// Words the book prints in its text that the volume's file tags as a source note: `[Translation.]`,
    /// `[Extract.]`, `No. 263.`, `[Enclosure]` (the owner's answer 795). The children are the note's own.
    ///
    /// Drawn as text where the note stands: a line of its own between blocks, and part of the line
    /// inside one. It cites nothing, so no archival symbol stands for it and no list of notes holds it.
    ///
    /// **None of it is flat text**, as none of the note was. Every renderer draws it and no offset walker
    /// counts it, as with a figure's captions, so no highlight offset moves and no `renderingVersion`.
    case printedMark([FRUSRenderNode])

    // MARK: Interactive Elements

    /// A personal name link (`<persName>`).
    /// `person` is non-nil when the volume's List of Persons has been parsed (Session 07+).
    case persNameLink(ref: String?, children: [FRUSRenderNode], person: PersonEntry?)

    /// A glossary term link (`<gloss>`).
    /// `entry` is non-nil when the volume's Terms list has been parsed (Session 07+).
    case glossLink(ref: String?, children: [FRUSRenderNode], entry: GlossEntry?)

    /// A cross-reference link (`<ref>`).
    /// `broken` is non-nil when the corpus validation dataset (issue #240) flags this target as
    /// unresolvable; the serializer then renders a non-navigable explained span instead of a link,
    /// and the payload drives the reading view's explanation sheet. `nil` = a live link.
    /// `citing` is, for a link to a printed page inside a footnote, what the footnote names
    /// (`PageCitationHint`, #1509): the serializer carries it on the link, so a tap opens the
    /// document the footnote means among several the page names. `nil` otherwise.
    case crossRefLink(target: String, volumeId: String?, broken: BrokenRefInfo?,
                      citing: PageCitationHint? = nil, children: [FRUSRenderNode])

    // MARK: Page Breaks (Session 07)

    /// Page break marker. Not visually rendered; retained for Session 30 citation lookup.
    case pageBreak(pageNumber: PageNumber)

    // MARK: Tables (Session 07)

    /// A rendered `<table>`: the caption the volume printed above it, then its rows. Each outer
    /// element of `rows` is a row; each inner element is a cell.
    ///
    /// `caption` is the table's own `<head>` — `Millions of Dollars`, `Table 1 Weapons Allocation
    /// Priorities` — or `nil` when it has none, which is 14,474 of the 14,690 tables in documents.
    /// Its content is converted like any inline content: the 216 captions hold 91 line breaks
    /// (`.lineBreak`) and 9 footnotes, whose markers they carry.
    ///
    /// **Only the cells are flat text** (#1495). The caption is drawn by every renderer and counted
    /// by none of the offset walkers, the contract a list's heading has (#1371), so restoring it
    /// moved no highlight offset and no `renderingVersion`. Until #1495 the converter kept the rows
    /// alone, and the caption vanished from 216 tables in 96 documents — the 9 footnotes in it with
    /// their markers AND their bodies, leaving a gap in the printed numbering.
    case tableBlock(caption: [FRUSRenderNode]?, rows: [[TableCell]])

    // MARK: Lists (Session 07, #1371)

    /// A rendered `<list>`, with everything the volume printed in it.
    ///
    /// - `type`: the `@type` value when it is a ``ListType`` (`ordered`, `unordered`, `simple`),
    ///   else `nil` — which is every list in the corpus but the `simple` ones, since neither
    ///   `ordered` nor `unordered` occurs in any of its 744 files.
    /// - `heading`: the list's own `<head>` — `SUBJECT`, `PARTICIPANTS:` — drawn above it.
    /// - `items`: each `<item>` with the `<label>` the volume printed beside it and any other list
    ///   child encoded before it.
    /// - `trailing`: list children after the last item — 8 closers, a salute and a gap in the
    ///   corpus.
    ///
    /// **Only the items' content is flat text** (#1371). The heading, the labels and the other
    /// children are drawn by every renderer and counted by none of the offset walkers, so
    /// restoring them moved no highlight offset and no `renderingVersion`. Until #1371 the
    /// converter kept the items alone, and `SUBJECT`/`PARTICIPANTS` heads and printed numbering
    /// such as `(1)` vanished from 79,788 documents.
    case listBlock(type: String?, heading: [FRUSRenderNode]?, items: [ListItemEntry],
                   trailing: [ListLead])

    // MARK: Structural Blocks (Session 07)

    /// An editorial note block, rendered with a visual distinction from body text.
    case editorialNoteBlock([FRUSRenderNode])

    /// A rendered `<figure>`: its image, the head the volume printed above it and the captions
    /// under it, or a link to an embedded video (``FigureBlock``, #1516).
    ///
    /// **None of it is flat text.** Every renderer draws it and no offset walker counts it — the
    /// contract a table's caption and a list's heading have — so restoring a figure's text moved
    /// no highlight offset and no `renderingVersion`. Until #1516 the payload was the graphic's
    /// name alone, printed as the caption (`figure_1162`).
    case figureBlock(FigureBlock)

    // MARK: Inline Editorial Marks (Session 07)

    /// Supplied text (`<supplied>`), rendered in square brackets.
    case suppliedText([FRUSRenderNode])

    /// Source error (`<sic>`), rendered with strikethrough.
    case sicText([FRUSRenderNode])

    /// Editorial correction (`<corr>`), rendered normally.
    case corrText([FRUSRenderNode])

    /// Formula text, rendered verbatim in an italic fixed-width style.
    case formulaText(String)

    /// Line break within flowing text.
    case lineBreak

    /// The space between two inline elements that the TEI encodes as a whitespace-only run
    /// (`FRUSASTNode.elementSpace`, #1516 fold-in). Every renderer draws one space for it and no
    /// offset walker counts it, so the flat text is what it was while the reader dropped the
    /// space: a highlight's stored passage still reads "Washington,February", as the passages of
    /// a numbered list omit its numbering (#1371).
    case elementSpace

    // MARK: Title Page (Session 79)

    /// A `<titlePage>` block from front-matter volumes.
    ///
    /// Rendered as a centred `VStack` with generous vertical padding, matching the
    /// website's centred title-page layout. Children are typically `.unknown` nodes
    /// for `<docTitle>`, `<docAuthor>`, `<docImprint>` etc.; each renders its own
    /// inline text content through the standard `.unknown` path.
    case titlePageBlock([FRUSRenderNode])

    // MARK: Attachments (Session 78)

    /// A `<frus:attachment>` sub-document block.
    ///
    /// Rendered with a prominent top separator (`Divider` + top padding matching
    /// the website's `.attachment { margin-top: 4em }`) and with any `.attachmentHeading`
    /// children styled at a secondary heading level (smaller, distinct from the main
    /// document heading). `n` carries the `@n` attribute if present.
    case attachmentBlock(n: String?, children: [FRUSRenderNode])

    /// The `<head>` inside a `<frus:attachment>`, rendered at a secondary heading level.
    ///
    /// Distinct from `.heading` (main document heading). Matches the website's
    /// `tei-head6` CSS class: smaller font, no size boost above body text.
    case attachmentHeading([FRUSRenderNode])

    // MARK: Passthrough / Unknown

    /// Preserves unrecognised elements for forward compatibility.
    /// Children are rendered as their own nodes.
    case unknown(name: String, children: [FRUSRenderNode])
}

// MARK: - Footnote DOM key (#985)

public extension FRUSRenderNode {

    /// The stable per-document key identifying one footnote in rendered output.
    ///
    /// Every renderer that pairs a marker with its body MUST derive both sides from this one
    /// function. Before #985 the pairing key was the *display label*, which is neither unique nor
    /// well-formed: an unnumbered source note was labelled `"1"` alongside the real footnote 1
    /// (51,368 documents), and because `@n` is copied verbatim from the TEI the corpus also
    /// produced `id="fn-*"` (3,854 notes), `id="fn-†"` (944), `id="fn- 1"` — a literal space
    /// inside an HTML id — and `id="fn-"` from an empty `@n`.
    ///
    /// The TEI `xml:id` is the right key and is measurably clean: **unique within a volume across
    /// every element type in all 552 shippable volumes**, and matching `^[A-Za-z][A-Za-z0-9_-]*$`
    /// in 574,903 of 574,904 occurrences (the exception is `d89fnǁ` in `frus1919Parisv06`, valid
    /// as both an HTML id and a CSS ident).
    ///
    /// But it is absent exactly where it is most needed: **196,040 in-document notes carry no
    /// `xml:id` (25.4%), and 193,500 of those are the unnumbered source notes**. Having `@n` and
    /// having `xml:id` is very nearly the same property — 574,901 notes have both and 195,518 have
    /// neither — so the note stripped of its label by #985 is, 99.9% of the time, the note that
    /// cannot be keyed by `xml:id`. The synthesised branch is the main path, not an edge case.
    ///
    /// The two branches are made disjoint **structurally**, by a discriminator that precedes any
    /// corpus-supplied text, rather than by the observation that no `xml:id` currently begins with
    /// `n-`. The Office of the Historian re-mints these ids between drops; a guarantee that rests
    /// on today's values is not a guarantee.
    ///
    /// - Parameters:
    ///   - id: the note's TEI `xml:id`, or `nil`.
    ///   - sequentialNumber: the converter's 1-based per-document counter.
    /// - Returns: a key unique within one converted document.
    static func footnoteDOMKey(id: String?, sequentialNumber: Int) -> String {
        // Whitespace is the one character class that is invalid in an HTML id and would silently
        // truncate the attribute. Measured at 0 occurrences in note xml:ids today; a future drop
        // that introduced one would fall back to the synthesised key rather than emit broken HTML.
        if let id, !id.isEmpty, !id.contains(where: \.isWhitespace) {
            return "x-\(id)"
        }
        return "n-\(sequentialNumber)"
    }
}

// MARK: - Table Cell

/// A single cell within a `tableBlock` row.
///
/// `rowSpan` and `colSpan` preserve the TEI `@rows` / `@cols` spanning attributes
/// for Session 07's functional table rendering and future precise layout.
///
/// Version history:
///   1.0 — Session 07: initial implementation
///   1.1 — L112: `inLabelRow`, whether the cell's row is one the volume marks as a label, which only Word reads
public struct TableCell: Sendable {
    public let rowSpan: Int
    public let colSpan: Int
    public let children: [FRUSRenderNode]
    /// Whether the cell's row is one the volume marks as a label (`<row role="label">`): a title across the table or
    /// its columns' headings, which TEI's `@role` on a row says of all its cells (L112). Only the Word exporter reads
    /// it, to write a table's first such rows as header rows; the reader's page, the flat text and the
    /// `renderingVersion` never do, so they are as they were.
    public let inLabelRow: Bool

    public init(rowSpan: Int = 1, colSpan: Int = 1, children: [FRUSRenderNode], inLabelRow: Bool = false) {
        self.rowSpan = rowSpan
        self.colSpan = colSpan
        self.children = children
        self.inLabelRow = inLabelRow
    }
}

// MARK: - List entries (#1371)

/// One `<item>` of a `.listBlock`, with everything the TEI encodes between it and the item
/// before it.
///
/// In the corpus a `<label>` is a SIBLING of the `<item>` it numbers, not its child — TEI's
/// label/item pairing — so the number `(1)` exists nowhere but in the label. Measured at corpus
/// `550a8c5c5` over the 553 manifest volumes, each list counted once under its nearest document
/// div: every one of the 449,659 labels directly inside a document's lists is followed by an
/// item once any `<pb/>` or `<note>` between them is skipped (41 `<pb/>`s and 2 `<note>`s sit
/// there). The rest of `lead` is the corpus's other list
/// children in the places it puts them — a `<pb/>` between items (21,886), an `<lb/>` (119), a
/// `<salute>` before the first item, a `<note>` or a `<figure>` between items.
///
/// Version history:
///   1.0 — #1371: initial implementation
public struct ListItemEntry: Sendable {
    /// The list's children between the previous item and this one, in document order: the
    /// printed label and anything else. None of it is flat text.
    public let lead: [ListLead]

    /// The item's own content — the only part of a list that enters the flat text.
    public let children: [FRUSRenderNode]

    /// The item's `xml:id`, or `nil`: a back-of-volume index entry's (`in2`), which the serializer
    /// writes as `id="ix-in2"` so a "See" reference can land on it. An attribute, so no flat text.
    public let id: String?

    /// Creates an entry. `lead` defaults to empty: an unlabelled item with nothing before it, and
    /// `id` to none.
    public init(lead: [ListLead] = [], children: [FRUSRenderNode], id: String? = nil) {
        self.lead = lead
        self.children = children
        self.id = id
    }

    /// Whether the volume printed a label beside this item. An empty `<label/>` counts: 4,864
    /// labels in documents print nothing (4,302 empty elements, 562 a lone em or figure space),
    /// and the item still takes no bullet, since the volume printed none.
    public var isLabelled: Bool {
        lead.contains { if case .label = $0 { return true }; return false }
    }
}

/// A child of `<list>` that is neither an `<item>` nor the list's `<head>` (#1371).
///
/// Every renderer draws it and no offset walker counts it, the same contract as a page break or
/// a footnote marker: the reader emits it under `data-skip="1"`, and the PDF and DOCX exporters
/// keep it away from the highlight tracker.
///
/// Version history:
///   1.0 — #1371: initial implementation
public enum ListLead: Sendable {
    /// `<label>`: the number or mark the volume printed beside the next item. #1371's count
    /// ranks `2.`, `1.`, `3.`, `(1)`, `a.` and `—` as the commonest.
    case label([FRUSRenderNode])

    /// Any other child of `<list>`, converted exactly as it would be anywhere else: a page
    /// break, a line break, a footnote marker, a salute, a closer, a figure, a gap.
    case other([FRUSRenderNode])
}

// MARK: - Figures (#1516)

/// The image a `<figure>` names: its volume and its `<graphic url>`.
///
/// The corpus's graphic urls are bare names — `figure_1162`, `d310p9`, `Document A.1`,
/// `OpenPitMine.jpg` — and history.state.gov serves each at
/// `https://static.history.state.gov/frus/<volume>/<url>.png`. The suffix is added to EVERY url:
/// measured 2026-10-01, `OpenPitMine.jpg` is served as `OpenPitMine.jpg.png` and under no other
/// name. `FigureImageLibrary` owns where the file is kept on the device.
///
/// Version history:
///   1.0 — #1516: initial implementation
public struct FigureImageName: Sendable, Hashable {
    /// The volume the figure is in, or `nil` when the converter was not told (a model built
    /// outside the reader and the exports), in which case no renderer can find the image.
    public let volumeId: String?
    /// The `<graphic url>` value, verbatim.
    public let graphic: String

    /// Creates an image name.
    public init(volumeId: String?, graphic: String) {
        self.volumeId = volumeId
        self.graphic = graphic
    }

    /// The image's file name, on history.state.gov and on the device: the url and `.png`. `nil`
    /// when the url cannot be a file name — empty, a `.`/`..` component, or holding a path
    /// separator — so a volume's markup can never name a file outside its own figures folder.
    public var fileName: String? { Self.fileName(forGraphic: graphic) }

    /// ``fileName`` for a bare `<graphic url>` value.
    public static func fileName(forGraphic graphic: String) -> String? {
        let name = graphic.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name != ".", name != "..",
              !name.contains("/"), !name.contains("\\"), !name.contains("\0") else { return nil }
        return name + ".png"
    }
}

/// Everything a `<figure>` prints (#1516): the payload of ``FRUSRenderNode/figureBlock(_:)``.
///
/// Measured at corpus `8e5da08c1` over the 553 manifest volumes, of the 532 figures inside
/// documents 426 are a graphic alone, 50 a head and a graphic, 32 a graphic and paragraphs, 2 a
/// graphic and a description, 2 text with no graphic, and 20 are empty — which the converter
/// drops, since history.state.gov prints nothing for one (owner decision D3c). 20 more, in the
/// sections of three public-diplomacy volumes, hold an embedded video player.
///
/// How it prints (owner decision D3, option (f)4):
/// - the **head** above the image, as history.state.gov prints it;
/// - the **image**, when it is on the device; otherwise ``missingImageLabel`` in its place — while
///   its download has not finished, after a failure, or for a name history.state.gov does not
///   serve (13 of the 566 names outside title pages, measured 2026-10-01);
/// - each **caption** under the image: the figure's paragraphs and its description;
/// - for a video, ``videoLinkLabel`` linking to the document's page on history.state.gov, since
///   the app cannot play the Brightcove player the TEI embeds.
///
/// Version history:
///   1.0 — #1516: initial implementation
public struct FigureBlock: Sendable {
    /// The image the figure names, or `nil` when it has no `<graphic>`.
    public let image: FigureImageName?
    /// The figure's `<figDesc>` as plain text — the image's alternative text — or `nil`.
    public let imageDescription: String?
    /// The figure's own `<head>`, converted like any inline content, or `nil`.
    public let head: [FRUSRenderNode]?
    /// The lines under the image, in document order: each `<p>`'s content and the `<figDesc>`.
    public let captions: [[FRUSRenderNode]]
    /// For an embedded video, the document's page on history.state.gov
    /// (`FRUSCanonicalURL`); `nil` for every other figure, and for a video whose volume the
    /// converter was not told. The 20 players all sit in sections (`appendix-1`), and
    /// history.state.gov resolves a section's id as it does a document's — checked 2026-10-01:
    /// all eight pages the 20 players link to answered 200, and an invented id 404.
    public let videoURL: URL?
    /// Whether the figure embeds a video player. `true` with a `nil` ``videoURL`` prints the
    /// head alone.
    public let isVideo: Bool

    /// Creates a figure.
    public init(image: FigureImageName? = nil, imageDescription: String? = nil,
                head: [FRUSRenderNode]? = nil, captions: [[FRUSRenderNode]] = [],
                videoURL: URL? = nil, isVideo: Bool = false) {
        self.image = image
        self.imageDescription = imageDescription
        self.head = head
        self.captions = captions
        self.videoURL = videoURL
        self.isVideo = isVideo
    }

    /// Whether the figure is an image and nothing else: no head, no caption, no video. Such a
    /// figure can sit inside a line — a shipper's mark in a table cell (`frus1897` d178) — so the
    /// PDF and Word exporters print it as a run of its paragraph instead of splitting the line.
    public var isBare: Bool {
        head == nil && captions.isEmpty && !isVideo
    }

    /// What stands in an image's place while it is not on the device.
    public static var missingImageLabel: String {
        String(localized: "document.figure.missing", defaultValue: "[Figure]")
    }

    /// The link an embedded video prints.
    public static var videoLinkLabel: String {
        String(localized: "document.figure.video.watch", defaultValue: "Watch on history.state.gov ↗")
    }

    /// The image's alternative text when the figure has no description of its own.
    public static var genericImageDescription: String {
        String(localized: "document.figure.alt", defaultValue: "Figure")
    }
}

// MARK: - Document Render Model

/// The fully converted render model for a single FRUS document.
///
/// Produced by `ASTToRenderNodeConverter.convert(_:)`. Consumed by `FRUSDocumentWebView`.
///
/// The `footnotes` array is separated from `bodyNodes` so the renderer can place footnote
/// bodies at the bottom of the document independent of where the markers appear in the body.
///
/// Version history:
///   1.0 — Session 06: initial implementation
///   1.1 — 2026-12-31 (row L201): the model says which volume its document is in, so that a page can tell two documents of one
///          number apart
public struct FRUSDocumentRenderModel: Sendable {
    /// The document identifier from `FRUSDocumentAST`: its number in its volume, `d100`, which other volumes have too.
    public let documentId: String

    /// The main document content in order of appearance.
    /// `footnoteMarker` nodes within this list pair with entries in `footnotes` through
    /// ``FRUSRenderNode/footnoteDOMKey(id:sequentialNumber:)`` — not by displayed number, which
    /// is neither unique nor always present (#985).
    public let bodyNodes: [FRUSRenderNode]

    /// Footnote bodies in sequential display order (1-based numbering).
    public let footnotes: [FRUSRenderNode]

    /// The persons and terms the document names on its own `@ana` (#1599), or none. They are no
    /// part of ``bodyNodes`` or ``footnotes``, so the document's flat text, its `renderingVersion`
    /// and every stored highlight are what they were without them.
    public var listedReferences = ListedReferences()

    /// The volume the document is in, where the converter was told (`ASTToRenderNodeConverter.volumeId`), as the reader's always
    /// is. No part of what's drawn.
    public var volumeId: String?
}

/// The persons and terms a document names on its `@ana` and marks nowhere in its text, as the
/// reader lists them below the document (#1599): each the entry of the volume's own list, in the
/// order the document gives them.
///
/// history.state.gov shows the same two lists beside a document, headed Persons and
/// Abbreviations & Terms. A pointer the reader's lookups do not resolve is in neither.
///
/// The entries are whole, as a link node in the body carries its entry
/// (`FRUSRenderNode.persNameLink(ref:children:person:)`): a host answers a tap on one from the
/// model it registered, and the app's `FRUSURLSchemeHandler` had nothing to answer with when
/// these held a name alone.
///
/// Version history:
///   1.0 — #1599: initial implementation
public struct ListedReferences: Sendable {

    /// The persons named, in the document's order. Each one's link carries its `ref`.
    public var persons: [PersonEntry]
    /// The terms named, in the document's order. Each one's link carries its `ref`.
    public var terms: [GlossEntry]

    /// Creates the lists; with no arguments, a document that names nothing this way.
    public init(persons: [PersonEntry] = [], terms: [GlossEntry] = []) {
        self.persons = persons
        self.terms = terms
    }

    /// Whether the document names nothing this way, which is every document but vol. XVI's.
    public var isEmpty: Bool { persons.isEmpty && terms.isEmpty }
}

// MARK: - Figure images (#1516)

public extension FRUSDocumentRenderModel {

    /// Every image the document's figures name, in reading order — in the body and in its
    /// footnotes — each once. A PDF, Word or HTML export fetches the ones not on the device
    /// before it prints, for its full-body documents only (`CollectionContentResolver`).
    var figureImages: [FigureImageName] {
        var images: [FigureImageName] = []
        var seen = Set<FigureImageName>()
        func walk(_ nodes: [FRUSRenderNode]) {
            for node in nodes {
                switch node {
                case .figureBlock(let figure):
                    if let image = figure.image, seen.insert(image).inserted { images.append(image) }
                    walk(figure.head ?? [])
                    figure.captions.forEach(walk)
                case .heading(let c), .dateline(let c), .letterOpener(let c), .letterCloser(let c),
                     .salutation(let c), .paragraph(let c), .boldText(let c), .italicText(let c),
                     .smallCapsText(let c), .underlineText(let c), .termText(let c),
                     .editorialNoteBlock(let c), .suppliedText(let c), .sicText(let c), .corrText(let c),
                     .titlePageBlock(let c), .attachmentHeading(let c), .printedMark(let c):
                    walk(c)
                case .persNameLink(_, let c, _), .glossLink(_, let c, _), .crossRefLink(_, _, _, _, let c),
                     .attachmentBlock(_, let c), .unknown(_, let c), .footnoteBody(_, _, _, _, _, let c):
                    walk(c)
                case .tableBlock(let caption, let rows):
                    walk(caption ?? [])
                    for row in rows { for cell in row { walk(cell.children) } }
                case .listBlock(_, let heading, let items, let trailing):
                    walk(heading ?? [])
                    for item in items {
                        for lead in item.lead {
                            switch lead {
                            case .label(let c), .other(let c): walk(c)
                            }
                        }
                        walk(item.children)
                    }
                    for lead in trailing {
                        switch lead {
                        case .label(let c), .other(let c): walk(c)
                        }
                    }
                case .plainText, .formulaText, .lineBreak, .elementSpace, .pageBreak, .footnoteMarker:
                    break
                }
            }
        }
        walk(bodyNodes)
        walk(footnotes)
        return images
    }
}

// MARK: - Flat-text extraction

/// Builds the flat-text string from `model.bodyNodes` using the deterministic DFS
/// defined in `Planning/Completed/102-DocumentHighlight-Architecture.md §1`.
///
/// Only `.plainText`, `.formulaText`, and `.lineBreak` leaf nodes contribute
/// characters. All container nodes recurse in array order. `.pageBreak`,
/// `.footnoteMarker`, `.printedMark`, `.figureBlock` and `.elementSpace` are skipped, and so are a `.listBlock`'s heading,
/// labels and other non-item children (#1371) and a `.tableBlock`'s caption (#1495) — a list
/// contributes its items and a table its cells. This matches the character
/// positions stored in `DocumentHighlight.startOffset`/`endOffset`, and exactly
/// mirrors the `window.FRUSOffsets.flatText` produced by the offset engine, `kOffsetEngineJS`.
///
/// Used by `FRUSOffsetEngineTests` (equivalence tests), `DocumentView`, and
/// `MacDocumentView` when creating highlights from WebKit selections.
///
/// Version history:
///   1.0 — Session 143: initial implementation in `DocumentHighlightTextView.swift`
///   1.1 — Session 147: moved here after `DocumentHighlightTextView.swift` deleted
public func buildFlatText(from model: FRUSDocumentRenderModel) -> String {
    var flat = ""
    appendFlatText(from: model.bodyNodes, into: &flat)
    return flat
}

/// Builds the flat-text string of an arbitrary render-node list using the same
/// deterministic DFS as `buildFlatText(from:)`. Used by the HTML serializer to
/// recover a source footnote's plain text for the classification chip
/// (Source Explorer Phase 5) without duplicating the traversal.
func flatText(of nodes: [FRUSRenderNode]) -> String {
    var flat = ""
    appendFlatText(from: nodes, into: &flat)
    return flat
}

private func appendFlatText(from nodes: [FRUSRenderNode], into flat: inout String) {
    for node in nodes {
        switch node {
        case .plainText(let s), .formulaText(let s):
            flat += s
        case .lineBreak:
            flat += "\n"
        case .tableBlock(_, let rows):
            // #1495: only the cells — the caption is drawn under data-skip and is not flat text.
            for row in rows {
                for cell in row { appendFlatText(from: cell.children, into: &flat) }
            }
        case .listBlock(_, _, let items, _):
            // #1371: only each item's content — the heading, labels and other list children
            // are drawn under data-skip and are not flat text.
            for item in items { appendFlatText(from: item.children, into: &flat) }
        case .heading(let cs), .dateline(let cs), .letterOpener(let cs),
             .letterCloser(let cs), .salutation(let cs), .paragraph(let cs),
             .boldText(let cs), .italicText(let cs), .smallCapsText(let cs),
             .underlineText(let cs), .termText(let cs), .suppliedText(let cs),
             .sicText(let cs), .corrText(let cs), .editorialNoteBlock(let cs),
             .titlePageBlock(let cs), .attachmentHeading(let cs):
            appendFlatText(from: cs, into: &flat)
        case .persNameLink(_, let cs, _):
            appendFlatText(from: cs, into: &flat)
        case .glossLink(_, let cs, _):
            appendFlatText(from: cs, into: &flat)
        case .crossRefLink(_, _, _, _, let cs):
            appendFlatText(from: cs, into: &flat)
        case .attachmentBlock(_, let cs), .unknown(_, let cs):
            appendFlatText(from: cs, into: &flat)
        case .footnoteBody(_, _, _, _, _, let cs):
            appendFlatText(from: cs, into: &flat)
        default:
            // .pageBreak, .footnoteMarker, .printedMark, .figureBlock, .elementSpace — contribute no characters
            break
        }
    }
}

// MARK: - Block-aware flat-text extraction (Authoring Phase 5)

/// Partitions the flat text into block-level segments whose concatenation is exactly
/// `buildFlatText(from:)` — the same DFS, so flat-text offsets index into the joined
/// blocks unchanged. Block boundaries follow the HTML serializer's block elements
/// (`paragraph`, `heading`, `dateline`, opener/closer, salutation, editorial notes,
/// title pages, attachments, footnote bodies, plus each table cell and list item);
/// inline containers (`bold`/`italic`/links/`unknown` spans, …) never split a block.
///
/// The flat text itself has **no separator between blocks** (adjacent paragraphs are
/// fused), which is fine for offset arithmetic but corrupts any string extracted
/// across a block boundary. `flatTextExcerpt(from:start:end:)` uses this partition to
/// re-introduce paragraph breaks when freezing a selection into display text.
///
/// Version history:
///   1.0 — Authoring Phase 5 review fixes: initial implementation
public func buildFlatTextBlocks(from model: FRUSDocumentRenderModel) -> [String] {
    var blocks: [String] = []
    var current = ""
    appendFlatTextBlocks(from: model.bodyNodes, into: &blocks, current: &current)
    flushFlatTextBlock(&blocks, &current)
    return blocks
}

/// Extracts the flat-text range `start..<end` (UTF-16 offsets, the coordinate space of
/// `DocumentHighlight.startOffset`/`endOffset` and the WebKit selection range) as
/// display text: per-block slices joined with `"\n\n"`, so a selection spanning block
/// boundaries keeps its paragraph breaks instead of fusing "…first paragraph.Start of
/// second…". A single-block range returns exactly the raw flat-text slice.
///
/// The offsets remain pure flat-space anchors: they delimit the *flat-text span*, not
/// the returned string (which inserts separators the flat text does not contain).
/// Whitespace-only per-block slices are dropped.
///
/// - Parameters:
///   - model: The document render model to extract from.
///   - start: UTF-16 start offset into `buildFlatText(from: model)`.
///   - end: UTF-16 end offset (exclusive).
/// - Returns: The block-separated passage, or `nil` when the range is empty, inverted,
///   or covers only whitespace — callers fall back to their pre-existing behavior (raw
///   selection text or empty string).
///
/// **This does NOT return `nil` for a range that splits a surrogate pair**, though an
/// earlier version of this comment said so. The offsets are clamped in-bounds below, and
/// a clamped `NSRange` never fails to convert: `Range(NSRange:in:)` snaps to a scalar
/// boundary and returns a slice of a DIFFERENT length instead. Measured over every
/// in-bounds `(location, length)` of a string containing an astral character, it returned
/// `nil` zero times. A caller that guards on `nil` for that case is guarding against
/// something that cannot happen, and a test asserting `!= nil` there passes against a
/// wrong answer. (No shippable volume contains a non-BMP or combining character, measured
/// across all 553 as of 2026-09-10 — zero non-BMP characters, zero combining marks, zero
/// CR, and the only numeric character references in the corpus are `&#x93;`/`&#x94;`, both
/// BMP — so this is a contract statement rather than a live hazard.)
///
/// Version history:
///   1.0 — Authoring Phase 5 review fixes: initial implementation
///   1.1 — R-5 P3b-3: the `blocks:` overload, so a caller that already holds the partition
///          does not rebuild it per call; the surrogate-pair claim corrected.
public func flatTextExcerpt(from model: FRUSDocumentRenderModel, start: Int, end: Int) -> String? {
    flatTextExcerpt(blocks: buildFlatTextBlocks(from: model), start: start, end: end)
}

/// The same extraction against a block partition the caller already holds.
///
/// The model-taking overload rebuilds the partition on every call, which is fine for the
/// one-shot uses (freezing a selection, an excerpt capture) and quadratic for a search
/// that must re-extract at many candidate spans. `HighlightReanchor.locate` is that search,
/// and it is the reason this overload exists: the partition is built once per document.
///
/// The partition must be `buildFlatTextBlocks(from:)`'s output for the same model, whose
/// concatenation IS `buildFlatText(from:)` — there is no separator between blocks — so the
/// offsets mean the same thing in both.
public func flatTextExcerpt(blocks: [String], start: Int, end: Int) -> String? {
    guard start >= 0, end > start else { return nil }
    var pieces: [String] = []
    var position = 0
    for block in blocks {
        let blockStart = position
        let blockLength = block.utf16.count
        position += blockLength
        let sliceStart = max(start, blockStart)
        let sliceEnd = min(end, blockStart + blockLength)
        guard sliceStart < sliceEnd else {
            if blockStart >= end { break }
            continue
        }
        guard let range = Range(
            NSRange(location: sliceStart - blockStart, length: sliceEnd - sliceStart),
            in: block
        ) else { return nil }
        let piece = String(block[range])
        if !piece.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            pieces.append(piece)
        }
    }
    guard !pieces.isEmpty else { return nil }
    return pieces.joined(separator: "\n\n")
}

/// Ends the current block: appends it to `blocks` when non-empty and resets the
/// accumulator. Empty flushes are no-ops, so the concatenation invariant holds.
private func flushFlatTextBlock(_ blocks: inout [String], _ current: inout String) {
    guard !current.isEmpty else { return }
    blocks.append(current)
    current = ""
}

/// The block-partitioning twin of `appendFlatText`: identical DFS and identical
/// character contribution, but block-level containers flush the accumulator on entry
/// and exit so each visual block lands in its own segment.
private func appendFlatTextBlocks(
    from nodes: [FRUSRenderNode],
    into blocks: inout [String],
    current: inout String
) {
    for node in nodes {
        switch node {
        case .plainText(let s), .formulaText(let s):
            current += s
        case .lineBreak:
            current += "\n"
        case .tableBlock(_, let rows):
            // The cells only, as in `appendFlatText` (#1495).
            flushFlatTextBlock(&blocks, &current)
            for row in rows {
                for cell in row {
                    appendFlatTextBlocks(from: cell.children, into: &blocks, current: &current)
                    flushFlatTextBlock(&blocks, &current)
                }
            }
        case .listBlock(_, _, let items, _):
            // Items only, as in `appendFlatText` (#1371).
            flushFlatTextBlock(&blocks, &current)
            for item in items {
                appendFlatTextBlocks(from: item.children, into: &blocks, current: &current)
                flushFlatTextBlock(&blocks, &current)
            }
        case .heading(let cs), .dateline(let cs), .letterOpener(let cs),
             .letterCloser(let cs), .salutation(let cs), .paragraph(let cs),
             .editorialNoteBlock(let cs), .titlePageBlock(let cs),
             .attachmentHeading(let cs):
            flushFlatTextBlock(&blocks, &current)
            appendFlatTextBlocks(from: cs, into: &blocks, current: &current)
            flushFlatTextBlock(&blocks, &current)
        case .boldText(let cs), .italicText(let cs), .smallCapsText(let cs),
             .underlineText(let cs), .termText(let cs), .suppliedText(let cs),
             .sicText(let cs), .corrText(let cs):
            appendFlatTextBlocks(from: cs, into: &blocks, current: &current)
        case .persNameLink(_, let cs, _):
            appendFlatTextBlocks(from: cs, into: &blocks, current: &current)
        case .glossLink(_, let cs, _):
            appendFlatTextBlocks(from: cs, into: &blocks, current: &current)
        case .crossRefLink(_, _, _, _, let cs):
            // Inline in the HTML serializer (<a>), so it never splits a block.
            appendFlatTextBlocks(from: cs, into: &blocks, current: &current)
        case .unknown(_, let cs):
            // Serialized as an inline <span class="unknown">, so inline here too.
            appendFlatTextBlocks(from: cs, into: &blocks, current: &current)
        case .attachmentBlock(_, let cs):
            flushFlatTextBlock(&blocks, &current)
            appendFlatTextBlocks(from: cs, into: &blocks, current: &current)
            flushFlatTextBlock(&blocks, &current)
        case .footnoteBody(_, _, _, _, _, let cs):
            flushFlatTextBlock(&blocks, &current)
            appendFlatTextBlocks(from: cs, into: &blocks, current: &current)
            flushFlatTextBlock(&blocks, &current)
        default:
            // .pageBreak, .footnoteMarker, .printedMark, .figureBlock, .elementSpace — contribute no characters
            break
        }
    }
}
