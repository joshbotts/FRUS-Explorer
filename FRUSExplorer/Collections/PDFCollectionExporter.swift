// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import CoreGraphics
import CoreText
import ImageIO

// MARK: - PDFCollectionExporter

/// Exports a collection to a multi-page PDF using CoreGraphics + CoreText.
///
/// ## Output structure
/// 1. **Cover page** — collection title, optional note, table of contents with citations
/// 2. **Per document** — citation heading, history.state.gov URL, full body text (flows
///    across as many pages as needed), then a research-note callout page (if any)
///
/// Uses PDF coordinate system (origin at lower-left, 72 DPI).
///
/// ## Tags, title and links (L60)
/// The PDF's title is the collection's, and its links are annotations: each contents row to its document's heading,
/// and the addresses the export prints to their pages. On iOS and macOS 27 the PDF is also tagged, through Core
/// Graphics' structure-tree API: the exporter makes an element (``PDFTag``) for each thing it composes, each range of
/// drawn text carries the innermost one under ``tagKey``, and ``PDFStructureTagWriter`` writes each element the first
/// time anything of it is drawn, so the tree's order is the order the pages are read in. What carries no element is
/// drawn as an artifact. The API is new in 27 (`CGPDFContext.h`), and the push-and-pop API of iOS 13 writes no link
/// into its tree, so a screen reader cannot follow one: before 27 the PDF is untagged, as it was before L60.
///
/// Version history:
///   1.0 — Session 22: initial implementation
///   1.1 — Session 32: replaced Collection parameter with CollectionExportMetadata
///   1.2 — Session 73: multi-page body text flow; citation + URL headers; @MainActor
///   1.3 — Session 81: rich rendering via `FRUSDocumentRenderModel` when available;
///          `renderModelToAttributedString` converts render nodes to NSAttributedString
///          with paragraph styles, bold/italic/superscript attributes; flat-text
///          fallback preserved
///   1.4 — Session 83: `noteAttributedString(_:fontSize:gray:)` parses `_text_` italic
///          spans in the collection note using `NSRegularExpression`; overloaded
///          `draw(_:in:rect:)` and `measureHeight(_:width:)` accept `NSAttributedString`
///   1.5 — Session 128: `noteAttributedString(_:fontSize:gray:)` now used for ToC citation
///          labels, document citation headings, and citation reminders in research-note pages
///          so `_Foreign Relations..._` renders as italic instead of literal underscores;
///          research note body text uses `noteAttributedString` for the same reason;
///          `options: CollectionExportOptions` controls ToC label style;
///          `noteTexts: [String]` and `includeDocumentBody` respected per entry
///   1.6 — Future (unnumbered): inline highlight annotation. When
///          `options.applyHighlights` is set and `doc.highlights` is non-empty,
///          `highlightPaint` tracks flat-text position through
///          `renderModelToAttributedString` and paints `.backgroundColor`-equivalent
///          shading (a custom attribute key, since CoreText ignores
///          `NSAttributedString.Key.backgroundColor`) over highlighted leaf text
///          (`plainText`/`formulaText`/`lineBreak`); `drawFrameWithHighlights`
///          manually fills rectangles behind highlighted glyph runs before
///          `CTFrameDraw`. Table-cell rendering now preserves rich attributed
///          strings (previously flattened to plain joined text) so highlights and
///          inline formatting inside table cells survive export.
///   1.7 — Collections rework Phase 3 (structure): the full composed
///          `[CollectionExportItem]` renders in authored order. Documents keep their
///          page-per-document flow; authored section headings and rich-text prose blocks
///          share a continuous "structural flow" page (`drawHeadingFlow`/`drawProseFlow`),
///          and the cover-page table of contents lists numbered documents interleaved with
///          section-heading labels. Prose formatting is decoded via the shared `CollectionProse`.
///   1.8 — Session 2026-07-02 data-loss fix: `drawProseFlow` no longer silently drops a
///          prose block whose payload predates the RTF storage format — the shared
///          `CollectionProse.paragraphs(fromRTF:)` now decodes legacy Phase 3b JSON
///          `AttributedString` blobs (bold/italic preserved) instead of returning `[]`
///   1.9 — Authoring Phase 4 (publication frame): cover gains subtitle/author lines when
///          set (unset → byte-identical cover); heading flow renders level-stepped
///          typography (level 1 = the exact prior 17-pt ruled heading; 2/3 = smaller,
///          indented, un-ruled); the cover ToC indents heading rows by level; opt-in
///          trailing colophon page (`CollectionColophon`). The introduction needs no code
///          here — it arrives as the resolver's leading `.prose` item
///   1.10 — Authoring Phase 5: opt-in headnote — a labeled italic abstract prepended to
///          the body flow (`headnoteAttributedString`); a requested headnote with no
///          stored summary renders a placeholder note. Footnote rendering here remained
///          ungated (pre-existing behavior — this exporter never consumed the legacy
///          `footnoteStyle`), so untouched collections export byte-identically
///          (gap since closed — see 1.13)
///   1.11 — Authoring Phase 5 (excerpts): `.excerpt` items render into the structural
///          flow as a quote-styled block — indented italic passage with a colour accent
///          bar when the source highlight's colour is known, followed by the
///          source-citation line — and are omitted from the cover ToC like prose
///   1.12 — Authoring Phase 5 (overrides + related documents): the highlight and
///          research-note gates honor the document's resolved per-entry override
///          (`doc.x ?? options.x` — nil keeps collection behavior bit-for-bit); a
///          non-empty `relatedDocumentCitations` appends a small "See also:" line to
///          the body flow (paginating with it). Footnote rendering remained ungated
///          (the pre-existing gap, unchanged — resolved: owner decision 2026-07-03,
///          see 1.13)
///   1.13 — Footnote gate (owner decision 2026-07-03): the body honours
///          `doc.includeFootnotesOverride ?? options.includeFootnotes`, mirroring the
///          shared HTML renderer's semantics exactly — when the flag is `false` the
///          trailing footnotes section is omitted while inline superscript markers
///          still render (HTML likewise keeps its `.fn-marker` buttons). The default
///          pair for an untouched collection is `(true, false)`, so untouched
///          collections keep rendering footnotes op-identically; legacy
///          `footnoteStyle` values of `none`/`sourceNoteOnly` now suppress the
///          footnotes section BY DESIGN (they previously rendered it regardless)
///   1.14 — Authoring Phase 6 (generated apparatus): `.generated` items render as a
///          titled flow block — 14-pt ruled title, then one line per row (text +
///          gray secondary, stepped by indent level), paginating like prose — and the
///          cover ToC lists the block by its title like a section label. A row's URL
///          renders as visible small gray text: bare CoreText frame drawing has no
///          link annotations, so a clickable link would require per-run geometry +
///          `CGPDFContext` link boxes — the documented tradeoff (HTML/DOCX carry the
///          real hyperlink)
///   1.15 — Authoring Phase 6 review fix: a generated row taller than a full page (a
///          persons-index reference list spanning hundreds of documents) continues on
///          the next page via the same framesetter continuation `drawProseFlow` uses,
///          instead of being drawn once into a rect extending below the media box
///          (which viewers clip — the tail silently vanished from the PDF)
///   1.16 — Session 2026-07-03 (prose links): a prose span carrying a `.link` attribute
///          (the rich-text editor's Link control) renders underlined with the URL
///          appended as small gray parenthetical text — the v1.14 visible-URL tradeoff
///          applied inline; link-free prose renders byte-identically to 1.15
///   1.17 — Session 2026-07-03 (AI attribution): every rendered generated summary — a
///          `.summaryOnly` body or a filled headnote — is followed by the shared
///          `CollectionAIAttribution` caption in small gray type; collections rendering
///          no generated summary export byte-identically to 1.16
///   1.18 — Session 2026-07-03 review fix: the visible-URL parenthetical is emitted once
///          per *run of consecutive spans sharing a link*, not once per decoded span —
///          a link with mixed inline formatting (e.g. one bolded word) decodes as
///          several spans all carrying the same `linkURL`, and 1.16 printed the URL
///          after every one of them, injecting it repeatedly mid-phrase
///   1.19 — #1392: the "See also:" line takes each citation's closing period off before
///          the "; " join (`CitationPunctuation`) and ends in one, instead of printing
///          "…, Document 3.; …"
///   1.20 — #1371: a list prints its heading and each item's printed label where the bullet was
///          (an unlabelled item keeps its bullet), plus its other children — a salute, a closer,
///          a footnote marker — all with the highlight tracker parked (`unpainted`), since none
///          of it is flat text. `bodyAttributedString(for:highlights:includeFootnotes:)` is the
///          body step `drawDocumentSection` calls, internal so a test can read the shading.
///   1.21 — #1373: awaits `WordCloudExporter.collectionCloudImage`, which now waits for the
///          language tagger's warm-up off the main thread
///   1.22 — #1463: the file is named through `CollectionExportNaming`, so an unnamed collection
///          writes `Untitled Collection.pdf` rather than a hidden `.pdf`
///   1.23 — #1495: a table prints its caption on a line above its rows, in italics, with the
///          highlight tracker parked; a footnote in the caption prints its marker, and its body
///          among the footnotes
///   1.24 — #1516: a figure prints its image — embedded, from the device's figure store — with
///          its head on a line above it and its captions under it, where it printed the image's
///          file name in brackets; the placeholder stands in for an image that is not on the
///          device, and an embedded video prints its head and its page's address. The image is a
///          one-character run whose delegate reserves its size (`figureImageAttrKey`), drawn by
///          `drawFrameWithHighlights` once the text is. The fold-in: the space between two inline
///          elements prints. All with the highlight tracker parked, since none of it is flat text.
///   1.25 — 2026-10-25 (FRUS Explorer Light, S18a): a prose item carries the spans the resolver decoded, which
///          `proseAttributedString` sets as it set `CollectionProse`'s; the colophon is dated by
///          `CollectionExportMetadata.exportDate`, `nil` being now, as before. The payloads it renders are FRUSCoreKit's
///   1.26 — 2026-10-31: a structured summary, in a `.summaryOnly` body or a headnote, prints as its fields
///          (`StructuredSummaryDisplay`), a line each opening with its label in bold, where it printed its stored
///          JSON (`summaryAttributedString`); a `.general` summary prints as before
///   1.27 — L29 (#2000): a document's research notes print by `CollectionExportDocument.includesNotes(options:)`,
///          the rule BibTeX, RIS, the Zotero send and a shared file now carry them by; no change to the PDF
///   1.28 — L34: the PDF draws the export's plan (`CollectionExportPlan`). The contents list is the plan's rows and
///          runs on over as many pages as it needs, where it stopped at the first page's foot (#1984); the documents
///          alone are numbered (#1993). A document prints its plan's lines in order, each range carrying its role
///          (`planRoleKey`, J19): the source note follows the text and prints whole, where it was one line above the
///          text; a research note flows under its document, where each had a page of its own and a long one was
///          cut; a title of the author's leads, with *As published:* inside the volume's heading (#1998); a call
///          whose note does not print is its number, and nothing where it printed none (#2007); a requested
///          headnote with nothing stored prints nothing (J10); and a summary prints under its label, *Summary*,
///          as the page and Word print it, where the PDF alone printed none
///   1.29 — L50: a block's line of coverage, under its title's rule in the secondary text's gray 9 pt
///   1.30 — L48: the page. Its size is the device's paper, Letter or A4 (`options.paperSize`; Letter, 612 by 792
///          points, until a device chooses), with the same one-inch margins (`PageGeometry`); and run on
///          (`options.documentBreak`), a document begins where the item before it ends, in the flow the section
///          headings and blocks share, its heading kept with the first lines of its text. A new page for each, or
///          no choice, is 1.0's PDF
///   1.31 — L55 (the Collections design's A12): under the word cloud's image, its tables as lines, as a volume's tables
///          print (`drawWordCloudTables`): the terms the image places and the same count's distinctive terms, a row's
///          cells between bars, with the sentences that say what was counted and ranked, on the cloud's page and the
///          pages after it. The rows are the web page's and Word's (`CollectionWordCloud.tables(locale:)`)
///   1.32 — L60 (the Collections design's candidate 12; the third review's J19): the PDF is tagged, titled and linked.
///          Its title is the collection's (`kCGPDFContextTitle`). On iOS and macOS 27 its structure tree holds what
///          every row draws (`PDFStructureTagWriter`), each line under the role its plan gives it: the collection's
///          title and the contents list's heading, each document a section under its heading at the plan's level, a
///          list as a list, a table as a table of rows and cells, a figure with its caption, a footnote as a note, the
///          word cloud as a figure followed by its tables; page numbers, rules and highlights' tints are artifacts, and
///          the document is in English. A contents row links to its document's heading, and a document's citation and
///          address, a prose link, a block row's address and a video's to their pages, each annotation inside its link
///          element. Before 27 the PDF has its title and links and no tags. A line that holds one element is drawn as
///          `CTFrameDraw` drew it, one that holds several a part at a time, at its place in the line
///          (`PDFStructureTagWriter.draw(_:of:)`); `planRoleKey` is gone, the tags carrying each line's role
///   1.33 — L68 (decision 248's candidate): a cross-reference is a link where the web page's is
///          (`CollectionCrossReferences`): to the cited document's heading, the destination its contents row leads to;
///          to a note a reference leads to, whose first line is a destination of its own (`noteDestination(_:_:)`,
///          `destinationKey`); or to its page on history.state.gov. The text is drawn as before. A reference that leads
///          nowhere, and an index's entry, which the PDF holds no place for, are their words, as before
///   1.34 — L107 (#2078): the query log's page reads from its top down, its heading at the top margin and each line
///          below the one before, and a log too long for one page goes on at the next page's top. Core Graphics' origin
///          is the page's lower left, and until L107 the first line was drawn at the foot of the page and each after it
///          above, so the page read from the foot up, its heading last
///   1.35 — L112: every contents row leads to its place, a section's and a block's as a document's does (#2109): each
///          section's heading and block's title is a destination (`sectionDestination(_:)`, `blockDestination(_:)`).
///          The file carries an outline (#2108), which Preview lists in its sidebar: the contents rows, a document
///          nested under the section before it and a deeper section under a shallower one, each leading to the page
///          its row does (`outline(rows:pages:title:)`)
///   1.36 — L173: words of the book's own that a volume's file tags as a source note (`.printedMark`) are a paragraph of
///          the text, where each was a note at the document's end or the *Source:* line
///   1.37 — L172 (the owner's answer 739): a highlight's color is drawn behind its own words, where it was drawn a margin
///          to their left and a margin and 20 points below them, over other words
///   1.38 — L191 (#2396): a block of the text that draws nothing takes no line (`closed(_:breaks:breakSize:)`), as in Word.
///          The call of a source note that the volume prints above its document's heading, and that prints once in the
///          *Source:* line, left an empty line over the heading
///   1.39 — L197 (the owner's answer 982): the words a model set in bold in a plain summary or headnote print in bold, and
///          none of its marks prints (`summaryAttributedString(_:format:fontSize:italic:gray:)`)
///   1.40 — L193: the collection's own number over each document, where it numbers them. Every note's mark is raised
///          (``noteMarkRaise``), where Helvetica ignored the superscript asked for, and the call of a note the volume prints
///          over a heading is at the heading's end, where it stood alone on a line (the owner's answer 1050). A letter's
///          opening and closing print as the volume's lines (L191's finding 7). The last two are `CollectionPageText`'s rules,
///          which Word reads too
///   1.41 — 2026-12-31 (row L207; the owner's answer 1062): a highlight is painted in the reader's own seven colors, and the
///          bar beside a quotation has its highlight's color at its full strength, as the web page and Word have them; both
///          were four paler tints of the export's own
///   1.42 — L212: no page ends on a heading. A section's asks for the room that the document or block under it needs to begin
///          (`roomToBegin(at:)`), a document's first lines for the volume's heading too, however many lines it has
///          (``openingHeight(of:)``), and inside a document the page ends before a heading and an attachment's label
///          (``pageEnd(of:in:)``). The *Source:* line and *See also* never have a page to themselves. A document is set in type
///          before it's drawn (``typeset(_:plan:)``)
final class PDFCollectionExporter: CollectionExporter {

    /// Custom attribute key carrying a highlight `CGColor` for a span of body text.
    /// CoreText's `CTFrameDraw` does not render the Cocoa `NSAttributedString.Key
    /// .backgroundColor` attribute (a higher-level text-system feature), so
    /// highlight shading is painted manually — see `drawFrameWithHighlights`. Internal (#1371)
    /// so a test can read which characters `bodyAttributedString` shades.
    static let highlightAttrKey = NSAttributedString.Key("FRUSHighlightBackgroundColor")

    /// Custom attribute key carrying a figure's image (``FigureImageBox``) on the one character
    /// that reserves its place in the line (#1516). Internal so a test can read the image and the
    /// size `bodyAttributedString` sets it at.
    static let figureImageAttrKey = NSAttributedString.Key("FRUSFigureImage")

    /// A figure's decoded image and the size it prints at, in points: the value of
    /// ``figureImageAttrKey``.
    struct FigureImageBox {
        /// The decoded image.
        let image: CGImage
        /// The size it prints at.
        let size: CGSize
    }

    /// Where figure images come from (#1516). The app's store; a test sets its own.
    var figureImages: FigureImageStore = .shared

    // MARK: - Page geometry

    /// A page's size and the margins every page keeps (L48): the export's paper, with the one-inch margins 1.0's
    /// Letter page has always had.
    struct PageGeometry {
        /// The page's width, in points.
        let width: CGFloat
        /// The page's height, in points.
        let height: CGFloat
        /// The margin on every side, in points: one inch.
        let margin: CGFloat = 72

        /// The page for `paper`.
        init(paper: CollectionPaperSize) {
            width = CGFloat(paper.widthInPoints)
            height = CGFloat(paper.heightInPoints)
        }

        /// The text column's width.
        var contentWidth: CGFloat { width - margin * 2 }
        /// The page, as a media box.
        var rect: CGRect { CGRect(x: 0, y: 0, width: width, height: height) }
    }

    /// The page the export being built is drawn on: the device's paper, else Letter, as 1.0 drew every PDF. Set at the
    /// start of `buildPDF`.
    private var page = PageGeometry(paper: .letter)

    // MARK: - Highlight Annotation State

    /// Tracks flat-text position and highlight overlap while building the body
    /// attributed string for the document currently being rendered. `nil` when
    /// `options.applyHighlights` is off or the document has no highlights.
    ///
    /// Set by `drawDocumentSection` immediately before constructing `bodyAttrStr`
    /// (and `nil`ed out again immediately after, including before the footnotes
    /// section is appended — footnote bodies are not part of the flat text per
    /// `appendFlatText`, so they must not be painted or advance the tracker).
    /// Consulted only by `paintedString(_:attrs:)`, called at the same flat-text
    /// leaf points (`plainText`/`formulaText`/`lineBreak`) that `appendFlatText`
    /// counts, keeping painted ranges aligned with `ExportHighlight` offsets.
    private var highlightPaint: HighlightPaintTracker?

    /// Which notes the text being drawn prints, and how each call is drawn: its plan's (L34).
    private var notePrinting: FootnotePrinting = .all

    /// The plan's label for the text's first heading, until that heading is drawn (L34).
    private var pendingHeadingLabel: String?

    /// Where the export's cross-references lead (L68), from its plan; set for the length of `buildPDF`.
    private var crossReferences = CollectionCrossReferences()

    /// The document whose text is being drawn, and its number in the export (L68): the one a reference in it is read
    /// from, and the one whose notes may be a destination. `nil` outside a document's text.
    private var citingDocument: (volumeId: String, documentId: String, number: Int)?

    // MARK: - Tags (L60)

    /// The attribute a range of drawn text carries the innermost element of the PDF's structure tree it belongs to
    /// under (L60): a ``PDFTag``. A range that carries none is drawn as an artifact: a page number, the space between
    /// paragraphs, a table's bars.
    static let tagKey = NSAttributedString.Key("FRUSPDFTag")

    /// The attribute a linked range of drawn text carries its target under (L60): a ``PDFLink``.
    static let linkKey = NSAttributedString.Key("FRUSPDFLink")

    /// Whether the export writes tags where the OS can (L60). A test turns it off to draw the PDF as it was drawn before
    /// L60, with its title and links, and compare the two.
    var writesTags = true

    /// The writer of the export being drawn: its tags, where the OS writes them, and its links. Set for `buildPDF`.
    private var tags: PDFTagWriter?

    /// The structure tree's root, the document's element.
    private var tagRoot = PDFTag(.document, in: nil, language: PDFTag.documentLanguage)

    /// The element the text being composed is put under: the root, a document's section, or an element composed around
    /// it.
    private lazy var tagParent: PDFTag = tagRoot

    /// The levels the text being composed draws its headings at (L60): the volume's heading's and an attachment's, the
    /// plan's (`CollectionDocumentPlan.TextDrawing`). A document's under no section, outside a plan.
    private var textHeadingLevels = (heading: 3, attachment: 4)

    /// The destination a contents row links to for the collection's document numbered `number` (L60).
    static func documentDestination(_ number: Int) -> String { "document-\(number)" }

    /// The destination a contents row links to for the collection's section heading numbered `number` in the export's
    /// order (#2109, L112).
    static func sectionDestination(_ number: Int) -> String { "section-\(number)" }

    /// The destination a contents row links to for the collection's block numbered `number` in the export's order, at
    /// its title (#2109, L112).
    static func blockDestination(_ number: Int) -> String { "block-\(number)" }

    /// The destination each of `rows` links to, in their order: a document's heading (L60), and since L112 (#2109) a
    /// section's heading and a block's title, as Word's rows lead to their bookmarks.
    static func contentsDestinations(_ rows: [CollectionContentsRow]) -> [String] {
        var sections = 0, blocks = 0
        return rows.map { row in
            switch row.kind {
            case .document(let number):
                return documentDestination(number)
            case .section:
                sections += 1
                return sectionDestination(sections)
            case .block:
                blocks += 1
                return blockDestination(blocks)
            }
        }
    }

    /// The page, counted from one, each destination was named on in the file being drawn (#2108, L112): where the
    /// outline's entries lead.
    private var placesDrawn: [String: Int] = [:]

    /// Names `point` on the page being drawn, `page`, as the place `name` leads to: for the contents rows' links, where
    /// the file is tagged, and for its outline (#2108, L112).
    private func place(_ name: String, at point: CGPoint, page: Int) {
        tags?.addDestination(name, at: point)
        placesDrawn[name] = page
    }

    /// The file's outline (#2108, L112), as `CGPDFContextSetOutline` takes it, so a reader's sidebar lists what the
    /// contents list does: each row an entry under its words (`title`), leading to the page its place is on. A document's
    /// or a block's entry is under the section before it, and a section's under the last section of a shallower level,
    /// as the contents list nests them; a row whose place was not drawn has no entry. An entry leads to its page and not
    /// to a place on it: Core Graphics takes a rectangle for that, which this row did not measure in a reader.
    ///
    /// - Parameters:
    ///   - rows: The contents rows.
    ///   - pages: The page each row's place is on, counted from one, in the rows' order.
    ///   - title: A row's words as the file prints them.
    /// - Returns: The outline's root, or `nil` with no entry.
    static func outline(rows: [CollectionContentsRow], pages: [Int?], title: (String) -> String) -> CFDictionary? {
        final class Entry {
            let title: String, page: Int, level: Int
            var children: [Entry] = []
            init(title: String, page: Int, level: Int) {
                self.title = title
                self.page = page
                self.level = level
            }
            var dictionary: [String: Any] {
                var node: [String: Any] = [kCGPDFOutlineTitle as String: title,
                                           kCGPDFOutlineDestination as String: page as NSNumber]
                if !children.isEmpty { node[kCGPDFOutlineChildren as String] = children.map(\.dictionary) }
                return node
            }
        }
        var top: [Entry] = []
        var sections: [Entry] = []
        for (row, page) in zip(rows, pages) {
            guard let page else { continue }
            let isSection: Bool
            if case .section = row.kind { isSection = true } else { isSection = false }
            let entry = Entry(title: title(row.number == nil ? row.text : row.numberedText), page: page,
                              level: isSection ? row.level : .max)
            if isSection {
                while let last = sections.last, last.level >= row.level { sections.removeLast() }
            }
            if let parent = sections.last { parent.children.append(entry) } else { top.append(entry) }
            if isSection { sections.append(entry) }
        }
        guard !top.isEmpty else { return nil }
        return [kCGPDFOutlineChildren as String: top.map(\.dictionary)] as CFDictionary
    }

    /// The destination a reference to the note keyed `key` of the collection's document numbered `number` leads to
    /// (L68): the note's first line, where the document's first entry prints it.
    static func noteDestination(_ number: Int, _ key: String) -> String { "note-\(number)-\(key)" }

    /// The attribute the first character of a note a reference leads to carries its destination's name under (L68),
    /// which the writer names at the line that character is drawn on (`PDFTagWriter.addLinks(in:of:)`).
    static let destinationKey = NSAttributedString.Key("FRUSPDFDestination")

    // MARK: - CollectionExporter

    @MainActor
    func export(
        metadata: CollectionExportMetadata,
        items: [CollectionExportItem],
        options: CollectionExportOptions
    ) async throws -> URL {
        var wordCloud: (image: CGImage, cloud: CollectionWordCloud)?
        if options.includeWordCloud {
            wordCloud = await WordCloudExporter.collectionCloudImage(
                texts: items.documents.map(\.bodyText), title: metadata.name
            ).map { (image: $0.cgImage, cloud: $0.cloud) }
        }
        let data = try buildPDF(collection: metadata, items: items,
                                options: options, wordCloud: wordCloud)
        let url = CollectionExportNaming.temporaryFileURL(savedName: metadata.name, suffix: ".pdf")
        do {
            try data.write(to: url)
        } catch {
            throw ExportError.writeFailure(underlying: error)
        }
        return url
    }

    // MARK: - PDF Construction

    private func buildPDF(
        collection: CollectionExportMetadata,
        items: [CollectionExportItem],
        options: CollectionExportOptions,
        wordCloud: (image: CGImage, cloud: CollectionWordCloud)? = nil
    ) throws -> Data {
        // L48: the device's paper, else Letter, as every PDF was until a device chose.
        page = PageGeometry(paper: options.paperSize ?? .letter)
        let mutableData = NSMutableData()
        var mediaBox = page.rect
        // L60: the PDF's title is the collection's, as a list row names it, where a reader's window showed the file's.
        let info = [kCGPDFContextTitle: CollectionExportNaming.title(savedName: collection.name)] as CFDictionary
        guard let consumer = CGDataConsumer(data: mutableData as CFMutableData),
              let ctx = CGContext(consumer: consumer, mediaBox: &mediaBox, info) else {
            throw ExportError.renderingFailed
        }
        // L60: the tags, under the document's element, and the links.
        let root = PDFTag(.document, in: nil, language: PDFTag.documentLanguage)
        tagRoot = root
        tagParent = root
        tags = writesTags ? PDFTagWriter.make(context: ctx, root: root) : PDFTagWriter(context: ctx)
        defer { tags = nil }

        let H = page.height, M = page.margin, cw = page.contentWidth
        var pageNumber = 1

        // The export's plan (L34): the contents rows and each document's lines, decided once for the three
        // formats.
        let plan = CollectionExportPlan(items: items, options: options)
        // L68: where each cross-reference leads.
        crossReferences = CollectionCrossReferences(plan: plan)
        defer { crossReferences = CollectionCrossReferences() }
        placesDrawn = [:]

        // Cover page — the table of contents reflects the composed structure (numbered documents plus
        // authored section headings), and runs on over as many pages as it needs (#1984).
        ctx.beginPDFPage(nil)
        drawCoverPage(ctx: ctx, collection: collection, rows: plan.contents,
                      contentsHeading: options.wording.text(for: .contents), pageNumber: &pageNumber)
        drawPageNumber(ctx: ctx, number: pageNumber)
        ctx.endPDFPage()
        pageNumber += 1

        // Word-cloud overview page (optional), and under the image its terms as lines, onto the pages after it (L55)
        if let wordCloud {
            ctx.beginPDFPage(nil)
            let locale = collection.exportDate?.locale ?? .autoupdatingCurrent
            let imageFoot = drawWordCloudPage(ctx: ctx, image: wordCloud.image,
                                              description: wordCloud.cloud.imageDescription(locale: locale))
            drawWordCloudTables(ctx: ctx, tables: wordCloud.cloud.tables(locale: locale),
                                below: imageFoot, pageNumber: &pageNumber)
            drawPageNumber(ctx: ctx, number: pageNumber)
            ctx.endPDFPage()
            pageNumber += 1
        }

        // Composed body. Documents keep their page-per-document flow; section headings and
        // prose blocks share a continuous "structural flow" page so an authored section
        // divider and its introductory prose sit together, with documents starting fresh.
        var flowOpen = false
        var flowY: CGFloat = 0

        func endFlow() {
            guard flowOpen else { return }
            drawPageNumber(ctx: ctx, number: pageNumber)
            ctx.endPDFPage()
            pageNumber += 1
            flowOpen = false
        }
        func beginFlow() {
            ctx.beginPDFPage(nil)
            flowY = H - M
            flowOpen = true
        }
        // Close the current structural-flow page and open a fresh one (mid-item overflow).
        func flowNewPage() {
            drawPageNumber(ctx: ctx, number: pageNumber)
            ctx.endPDFPage()
            pageNumber += 1
            ctx.beginPDFPage(nil)
            flowY = H - M
        }

        // L48: run on, a document begins where the item before it ends, in the flow; otherwise on a page of its own,
        // and what follows it on another, as 1.0 drew every document.
        let runsOn = options.documentBreak == .runOn
        // L212: the documents that a heading over them has asked the size of, by their place in the plan, set in type and
        // waiting to be drawn.
        var waiting: [Int: TypesetDocument] = [:]
        let numbers = plan.items.reduce(into: [Int]()) { numbers, planned in
            var number = numbers.last ?? 0
            if case .document = planned.item { number += 1 }
            numbers.append(number)
        }

        // The document at `index` of the plan, set in type once.
        func document(at index: Int) -> TypesetDocument? {
            if let ready = waiting[index] { return ready }
            guard case .document(let doc) = plan.items[index].item, let documentPlan = plan.items[index].document else { return nil }
            citingDocument = (doc.volumeId, doc.documentId, numbers[index])
            defer { citingDocument = nil }
            let ready = typeset(doc, plan: documentPlan)
            waiting[index] = ready
            return ready
        }

        // A section heading's level in the tree's terms, its size and its indent.
        func headingStyle(_ level: Int) -> (level: Int, size: CGFloat, indent: CGFloat) {
            let l = min(max(level, 1), CollectionOutline.maxLevel)
            return (l, [17, 14, 12.5][l - 1], CGFloat(l - 1) * 18)
        }

        // The room that the item at `index` needs to begin under a heading (L212), the space over it included: a page has
        // it or the heading goes to the next one with its item. A document on a page of its own needs none, whatever leads
        // into it. Every other item begins under a heading with its first lines.
        func roomToBegin(at index: Int) -> CGFloat {
            guard index < plan.items.count else { return Self.leastUnderHeading }
            switch plan.items[index].item {
            case .document:
                guard runsOn, let ready = document(at: index) else { return Self.leastUnderHeading }
                return Self.runOnGap + ready.roomToBegin
            case .heading(let text, let level):
                let style = headingStyle(level)
                let height = measureHeight(noteAttributedString(text, fontSize: style.size, gray: 0.0, bold: true), width: cw - style.indent)
                return 12 + height + 22 + roomToBegin(at: index + 1)
            case .generated(let block):
                return 12 + blockOpening(block)
            case .prose, .excerpt:
                return 10 + Self.runOnTextRoom
            }
        }

        // Draws an authored section heading into the flow with level-stepped typography:
        // level 1 keeps the exact pre-Phase-4 rendering (17 pt bold + underline rule);
        // levels 2/3 render smaller, indented, and un-ruled sub-section headings.
        // `next` is the place in the plan of the item under it, which it isn't parted from (L212).
        func drawHeadingFlow(_ text: String, level: Int, destination: String, next: Int) {
            let (l, size, indentX) = headingStyle(level)
            if !flowOpen { beginFlow() }
            // L60: a section of level l is a heading of level l + 1, the collection's title being 1 (the plan's, J32).
            let attr = element(.heading(l + 1)) { noteAttributedString(text, fontSize: size, gray: 0.0, bold: true) }
            let h = measureHeight(attr, width: cw - indentX)
            // Need room for the heading, its rule, and the first lines of what it heads.
            if flowY < H - M - 1, flowY - 12 - h - 22 - roomToBegin(at: next) < M + 20 { flowNewPage() }
            if flowY < H - M - 1 { flowY -= 12 }   // top gap unless at the very top
            // #2109 (L112): the place the section's contents row and its outline entry lead to, at the heading's top.
            place(destination, at: CGPoint(x: M + indentX, y: flowY), page: pageNumber)
            draw(attr, in: ctx,
                 rect: CGRect(x: M + indentX, y: flowY - h, width: cw - indentX, height: h))
            flowY -= h + 6
            if l == 1 {
                drawHRule(ctx: ctx, y: flowY, gray: 0.5, thickness: 0.5)
                flowY -= 16
            } else {
                flowY -= 8
            }
        }

        // Flows a rich-text prose block into the structural flow, paginating if needed.
        func drawProseFlow(_ paragraphs: [[ProseFormattedSpan]]) {
            let attr = proseAttributedString(paragraphs)
            guard attr.length > 0 else { return }
            if !flowOpen { beginFlow() }
            if flowY < H - M - 1 { flowY -= 8 }   // gap above prose unless at page top

            let framesetter = CTFramesetterCreateWithAttributedString(attr)
            let fullH = measureHeight(attr, width: cw)
            if fullH <= flowY - (M + 20) {
                // Fits entirely on the current page.
                draw(attr, in: ctx, rect: CGRect(x: M, y: flowY - fullH, width: cw, height: fullH))
                flowY -= fullH + 12
                return
            }
            // Multi-page flow: fill each page top-down, then advance to a fresh page.
            var charOffset = 0
            let total = attr.length
            while charOffset < total {
                let availH = flowY - (M + 20)
                if availH < 28 { flowNewPage(); continue }
                let rect = CGRect(x: M, y: M + 20, width: cw, height: availH)
                let path = CGPath(rect: rect, transform: nil)
                let frame = CTFramesetterCreateFrame(framesetter, CFRangeMake(charOffset, 0), path, nil)
                drawFrame(frame, of: attr, in: ctx)
                let visible = CTFrameGetVisibleStringRange(frame)
                if visible.length == 0 { break }
                charOffset += visible.length
                if charOffset < total {
                    flowNewPage()
                } else {
                    // Advance the cursor by the height the final chunk actually consumed.
                    let used = CTFramesetterSuggestFrameSizeWithConstraints(
                        framesetter, CFRangeMake(charOffset - visible.length, visible.length),
                        nil, CGSize(width: cw, height: availH), nil)
                    flowY -= ceil(used.height) + 12
                }
            }
        }

        // Flows an excerpt quotation into the structural flow (Authoring Phase 5):
        // an indented italic passage behind a colour accent bar (the source highlight's
        // colour when known), followed by the source-citation line. Paginates like prose.
        func drawExcerptFlow(_ excerpt: CollectionExportExcerpt) {
            let attr = excerptAttributedString(excerpt)
            guard attr.length > 0 else { return }
            let indentX: CGFloat = 18
            let width = cw - indentX
            let barColor = excerpt.color?.barCGColor ?? CGColor(gray: 0.55, alpha: 1)
            if !flowOpen { beginFlow() }
            if flowY < H - M - 1 { flowY -= 10 }   // gap above the quote unless at page top

            let framesetter = CTFramesetterCreateWithAttributedString(attr)
            var charOffset = 0
            let total = attr.length
            while charOffset < total {
                let availH = flowY - (M + 20)
                if availH < 28 { flowNewPage(); continue }
                // Measure the chunk that fits this page so the accent bar can span
                // exactly the drawn height.
                let used = CTFramesetterSuggestFrameSizeWithConstraints(
                    framesetter, CFRangeMake(charOffset, 0), nil,
                    CGSize(width: width, height: availH), nil)
                let chunkH = min(ceil(used.height) + 4, availH)
                let rect = CGRect(x: M + indentX, y: flowY - chunkH, width: width, height: chunkH)
                // L60: the bar is the quotation's mark, no part of its text.
                drawArtifact(in: ctx) {
                    ctx.setFillColor(barColor)
                    ctx.fill(CGRect(x: M + indentX - 10, y: rect.minY, width: 3, height: rect.height))
                }
                let path = CGPath(rect: rect, transform: nil)
                let frame = CTFramesetterCreateFrame(framesetter, CFRangeMake(charOffset, 0), path, nil)
                drawFrame(frame, of: attr, in: ctx)
                let visible = CTFrameGetVisibleStringRange(frame)
                if visible.length == 0 { break }
                charOffset += visible.length
                if charOffset < total {
                    flowNewPage()
                } else {
                    flowY = rect.minY - 12
                }
            }
        }

        // A generated block's row in type, and its indent. Its item of the tree is under `list`.
        func rowText(_ row: CollectionGeneratedRow, in list: PDFTag) -> (text: NSAttributedString, indent: CGFloat) {
            let link = row.url.flatMap { $0.isEmpty ? nil : URL(string: $0) }.map { PDFLink(.url($0)) }
            let body = PDFTag(.listBody, in: PDFTag(.listItem, in: list))
            let attr = NSMutableAttributedString(attributedString: within(body) {
                let text = noteAttributedString(row.text, fontSize: 10, gray: 0.1)
                return link.map { linked(text, to: $0) } ?? text
            })
            if let secondary = row.secondaryText, !secondary.isEmpty {
                attr.append(NSAttributedString(string: "  ",
                                               attributes: makeAttrs(fontSize: 10, bold: false)))
                attr.append(noteAttributedString(secondary, fontSize: 9, gray: 0.45))
            }
            if let url = row.url, !url.isEmpty {
                // Visible URL text, since paper carries no link; a link to it since L60, as the row's text is.
                attr.append(NSAttributedString(string: "\n",
                                               attributes: makeAttrs(fontSize: 3, bold: false)))
                let address = NSAttributedString(string: url,
                                                 attributes: makeAttrs(fontSize: 8, bold: false, gray: 0.45))
                attr.append(within(body) { link.map { linked(address, to: $0) } ?? address })
            }
            return (tagged(attr, body), CGFloat(min(max(row.indentLevel, 0), 4)) * 16)
        }

        // The most a row can be tall and stand on one page: a taller one begins where it is and runs on.
        let tallestRow = H - 2 * M - 20

        // The room a block needs to begin (L212): its title and rule, its line of coverage and its first row, which is drawn
        // whole, or the first lines of one that no page holds. Nothing set here is drawn, so nothing of it is in the tree.
        func blockOpening(_ block: CollectionGeneratedBlock) -> CGFloat {
            var room = measureHeight(noteAttributedString(block.title, fontSize: 14, gray: 0.0, bold: true), width: cw) + 18
            if let line = block.coverageLine { room += measureHeight(noteAttributedString(line, fontSize: 9, gray: 0.45), width: cw) + 8 }
            guard let first = block.rows.first else { return room }
            let (text, indent) = rowText(first, in: PDFTag(.list, in: nil))
            let height = measureHeight(text, width: cw - indent)
            return room + (height > tallestRow ? Self.runOnTextRoom : height)
        }

        // Flows a generated apparatus block into the structural flow (Authoring
        // Phase 6): a ruled 14-pt title, then the rows as plain lines — text with
        // optional gray secondary text and visible URL, stepped by indent level.
        // Paginates like prose; designed per-block layouts are a later upgrade.
        // The block's line of coverage (L50) is under the rule, in the secondary text's gray 9 pt.
        func drawGeneratedFlow(_ block: CollectionGeneratedBlock, destination: String) {
            if !flowOpen { beginFlow() }
            if flowY < H - M - 1, flowY - 12 - blockOpening(block) < M + 20 { flowNewPage() }
            if flowY < H - M - 1 { flowY -= 12 }   // top gap unless at the very top
            // L60: the block is a section of the tree, as the web page's, under its title, a heading of level 2; its rows
            // are a list, and a row's text and its printed address each a link to the address, where the row has one.
            let section = PDFTag(.section, in: tagParent)
            let titleAttr = element(.heading(2), in: section) {
                noteAttributedString(block.title, fontSize: 14, gray: 0.0, bold: true)
            }
            let titleH = measureHeight(titleAttr, width: cw)
            // #2109 (L112): the place the block's contents row and its outline entry lead to, at its title's top.
            place(destination, at: CGPoint(x: M, y: flowY), page: pageNumber)
            draw(titleAttr, in: ctx, rect: CGRect(x: M, y: flowY - titleH, width: cw, height: titleH))
            flowY -= titleH + 6
            drawHRule(ctx: ctx, y: flowY, gray: 0.5, thickness: 0.5)
            flowY -= 12
            if let line = block.coverageLine {
                let attr = element(.paragraph, in: section) { noteAttributedString(line, fontSize: 9, gray: 0.45) }
                let h = measureHeight(attr, width: cw)
                if flowY - h < M + 20 { flowNewPage() }
                draw(attr, in: ctx, rect: CGRect(x: M, y: flowY - h, width: cw, height: h))
                flowY -= h + 8
            }
            let list = PDFTag(.list, in: section)
            for row in block.rows {
                let (attr, indentX) = rowText(row, in: list)
                let width = cw - indentX
                let h = measureHeight(attr, width: width)
                if flowY - h < M + 20, h <= tallestRow { flowNewPage() }
                if h <= flowY - (M + 20) {
                    draw(attr, in: ctx,
                         rect: CGRect(x: M + indentX, y: flowY - h, width: width, height: h))
                    flowY -= h + 4
                } else {
                    // A single row taller than a fresh page (e.g. a persons-index
                    // reference list spanning hundreds of documents): the same
                    // framesetter continuation drawProseFlow uses, so the overflow
                    // continues on the next page instead of being clipped below the
                    // media box (Phase 6 review fix).
                    let framesetter = CTFramesetterCreateWithAttributedString(attr)
                    var charOffset = 0
                    let total = attr.length
                    while charOffset < total {
                        let availH = flowY - (M + 20)
                        if availH < 28 { flowNewPage(); continue }
                        let rect = CGRect(x: M + indentX, y: M + 20, width: width, height: availH)
                        let path = CGPath(rect: rect, transform: nil)
                        let frame = CTFramesetterCreateFrame(
                            framesetter, CFRangeMake(charOffset, 0), path, nil)
                        drawFrame(frame, of: attr, in: ctx)
                        let visible = CTFrameGetVisibleStringRange(frame)
                        if visible.length == 0 { break }
                        charOffset += visible.length
                        if charOffset < total {
                            flowNewPage()
                        } else {
                            // Advance by the height the final chunk actually consumed.
                            let used = CTFramesetterSuggestFrameSizeWithConstraints(
                                framesetter,
                                CFRangeMake(charOffset - visible.length, visible.length),
                                nil, CGSize(width: width, height: availH), nil)
                            flowY -= ceil(used.height) + 4
                        }
                    }
                }
            }
            flowY -= 8
        }

        // L60: the documents are numbered as the contents rows number them, each row linking to its document's place.
        var sections = 0, blocks = 0
        for (index, planned) in plan.items.enumerated() {
            switch planned.item {
            case .document:
                if runsOn {
                    if !flowOpen { beginFlow() }
                } else {
                    endFlow()   // documents always start on a fresh page
                }
                if let ready = document(at: index) {
                    let end = drawDocumentSection(ctx: ctx, ready, pageNumber: &pageNumber,
                                                  destination: Self.documentDestination(numbers[index]),
                                                  runningOnFrom: runsOn ? flowY : nil)
                    if runsOn { flowY = end }
                    waiting[index] = nil
                }
            case .heading(let text, let level):
                sections += 1
                drawHeadingFlow(text, level: level, destination: Self.sectionDestination(sections), next: index + 1)
            case .prose(let paragraphs):
                drawProseFlow(paragraphs)
            case .excerpt(let excerpt):
                drawExcerptFlow(excerpt)
            case .generated(let block):
                blocks += 1
                drawGeneratedFlow(block, destination: Self.blockDestination(blocks))
            }
        }
        endFlow()

        // Method-appendix page (M-2) — opt-in only. Its own page rather than a trailing
        // paragraph, because it is a section a reader is meant to consult, not a footnote.
        if !collection.methodAppendixLines.isEmpty {
            ctx.beginPDFPage(nil)
            // The top of the next line, from the page's foot (Core Graphics' origin), so the page reads from its top
            // down, as the body's flow does (#2078).
            var y = H - M
            // L60: a section of the tree, its first line a heading of level 2 and the others paragraphs, as the web
            // page's.
            let appendix = PDFTag(.section, in: tagParent)
            for (index, line) in collection.methodAppendixLines.enumerated() where !line.isEmpty {
                let attr = element(index == 0 ? .heading(2) : .paragraph, in: appendix) {
                    noteAttributedString(line, fontSize: 9, gray: 0.35)
                }
                let h = measureHeight(attr, width: cw)
                // A long log runs past one page; start another, at its top, rather than drawing into the margin.
                if y - h < M, y < H - M {
                    drawPageNumber(ctx: ctx, number: pageNumber)
                    ctx.endPDFPage()
                    pageNumber += 1
                    ctx.beginPDFPage(nil)
                    y = H - M
                }
                draw(attr, in: ctx, rect: CGRect(x: M, y: y - h, width: cw, height: h))
                y -= h + 4
            }
            drawPageNumber(ctx: ctx, number: pageNumber)
            ctx.endPDFPage()
            pageNumber += 1
        }

        // Colophon page (Authoring Phase 4) — opt-in only, so collections that never
        // enable it produce exactly the prior page sequence.
        if collection.includeColophon {
            ctx.beginPDFPage(nil)
            // PV-1: the sources block travels with the colophon, in all three rich formats. It
            // is set with the colophon line as one flow so a long block wraps rather than
            // overprinting the page number beneath it.
            // L60: each line a paragraph of the tree, set as one flow as before.
            let colophonLines = [CollectionColophon.text(for: items, dated: collection.exportDate)]
                + CollectionColophon.sourceLines(for: items, embedsWordCloud: wordCloud != nil)
            let attr = NSMutableAttributedString()
            for (index, line) in colophonLines.enumerated() {
                if index > 0 {
                    attr.append(NSAttributedString(string: "\n", attributes: makeStyledAttrs(fontSize: 9, bold: false, gray: 0.45)))
                }
                attr.append(element(.paragraph) { noteAttributedString(line, fontSize: 9, gray: 0.45) })
            }
            let h = measureHeight(attr, width: cw)
            draw(attr, in: ctx, rect: CGRect(x: M, y: H - M - h, width: cw, height: h))
            drawPageNumber(ctx: ctx, number: pageNumber)
            ctx.endPDFPage()
            pageNumber += 1
        }

        // #2108 (L112): the outline a reader's sidebar lists, the contents rows' own tree.
        let titles = { (text: String) in self.noteAttributedString(text, fontSize: 10, gray: 0).string }
        if let outline = Self.outline(rows: plan.contents,
                                      pages: Self.contentsDestinations(plan.contents).map { placesDrawn[$0] },
                                      title: titles) {
            CGPDFContextSetOutline(ctx, outline)
        }
        ctx.closePDF()
        return mutableData as Data
    }

    // MARK: - Word Cloud Page

    /// Draws the word-cloud overview image, aspect-fit within the page margins.
    /// A raw Core Graphics PDF context has a bottom-left origin and draws images
    /// upright, so no flip transform is needed.
    ///
    /// **Tagged** (L60), the image is a figure whose alternative text is `description`, the web page's and Word's. Core
    /// Graphics 27 writes that text under `/AltText`, where the PDF standard's key is `/Alt`, so no reader names the
    /// image by it; the description is also the figure's caption, drawn invisibly over the image, which PDFKit names the
    /// image by (measured on macOS 27.2 in PDFKit's accessibility tree, the one VoiceOver reads). Nothing is drawn that
    /// shows: the page prints as before.
    ///
    /// - Parameter description: The image's description (`CollectionWordCloud.imageDescription(locale:)`).
    /// - Returns: The image's lower edge, under which its tables begin (L55).
    @discardableResult
    private func drawWordCloudPage(ctx: CGContext, image: CGImage, description: String) -> CGFloat {
        let page = self.page.rect
        let available = page.insetBy(dx: self.page.margin, dy: self.page.margin)
        let imageAspect = CGFloat(image.width) / CGFloat(image.height)
        var width = available.width
        var height = width / imageAspect
        if height > available.height {
            height = available.height
            width = height * imageAspect
        }
        // Top-aligned, not vertically centred (#960 item 4's remainder): the image is
        // wide-format, so centring floated it in a band of whitespace mid-page — the owner's
        // build-43 export shows the shape. PDF coordinates put the origin bottom-left, so the
        // top of the content area is maxY minus the drawn height.
        let rect = CGRect(
            x: page.midX - width / 2,
            y: available.maxY - height,
            width: width,
            height: height
        )
        let figure = PDFTag(.figure, in: tagParent, alternativeText: description)
        drawContent(of: figure, in: ctx) { ctx.draw(image, in: rect) }
        if tags?.writesTags == true {
            let caption = element(.caption, in: figure) {
                NSAttributedString(string: description, attributes: makeAttrs(fontSize: 8, bold: false))
            }
            ctx.saveGState()
            ctx.setTextDrawingMode(.invisible)
            draw(caption, in: ctx, rect: rect)
            ctx.restoreGState()
        }
        return rect.minY
    }

    /// Draws the word cloud's tables under its image (L55; the Collections design's A12) as the PDF draws a volume's
    /// tables, in lines: each table's caption in bold, its header's cells and then each row's between bars, the
    /// header's in bold, and the sentences that go with it in gray. They are the rows and sentences the web page and
    /// Word print (`CollectionWordCloud.tables(locale:)`), and they run onto as many pages as they need: each page
    /// this ends is numbered, and the caller numbers and ends the last.
    ///
    /// - Parameters:
    ///   - ctx: The PDF context, on the cloud's page.
    ///   - tables: The cloud's tables.
    ///   - top: Where the image ends, the lines beginning under it.
    ///   - pageNumber: The number of the page being drawn, advanced for each page begun.
    private func drawWordCloudTables(ctx: CGContext, tables: [CollectionWordCloud.Table], below top: CGFloat,
                                     pageNumber: inout Int) {
        guard !tables.isEmpty else { return }
        let lines = NSMutableAttributedString()
        /// Appends a line of `cells`, each its own element, the bars between them none (L60): a table's header or row,
        /// or one cell, a caption's or a sentence's. Each piece is drawn as 1.0 drew the line.
        func line(_ cells: [(text: String, tag: PDFTag?)], fontSize: CGFloat, bold: Bool = false, gray: CGFloat) {
            let attributes = makeStyledAttrs(fontSize: fontSize, bold: bold, gray: gray)
            for (index, cell) in cells.enumerated() {
                if index > 0 { lines.append(NSAttributedString(string: " | ", attributes: attributes)) }
                lines.append(tagged(NSAttributedString(string: cell.text, attributes: attributes), cell.tag))
            }
            lines.append(NSAttributedString(string: "\n", attributes: attributes))
        }
        // L60: a table with columns is a table of the tree, its caption its caption, its header's cells header cells and
        // each row's data cells; a table with none, its caption and sentences, paragraphs, as the web page prints them.
        for (index, table) in tables.enumerated() {
            if index > 0 { line([("", nil)], fontSize: 6, gray: 0) }
            if table.columns.isEmpty {
                line([(table.caption, PDFTag(.paragraph, in: tagParent))], fontSize: 11, bold: true, gray: 0)
            } else {
                let grid = PDFTag(.table, in: tagParent)
                line([(table.caption, PDFTag(.caption, in: grid))], fontSize: 11, bold: true, gray: 0)
                let header = PDFTag(.tableRow, in: grid)
                line(table.columns.map { (text: $0, tag: PDFTag(.tableHeaderCell, in: header) as PDFTag?) },
                     fontSize: 9, bold: true, gray: 0)
                for row in table.rows {
                    let tableRow = PDFTag(.tableRow, in: grid)
                    line(row.map { (text: $0, tag: PDFTag(.tableDataCell, in: tableRow) as PDFTag?) }, fontSize: 9, gray: 0.1)
                }
            }
            for note in table.notes { line([(note, PDFTag(.paragraph, in: tagParent))], fontSize: 8.5, gray: 0.45) }
        }
        let M = page.margin
        let framesetter = CTFramesetterCreateWithAttributedString(lines)
        var offset = 0
        var top = top - 18
        while offset < lines.length {
            let height = top - (M + 20)
            if height >= 28 {
                let rect = CGRect(x: M, y: M + 20, width: page.contentWidth, height: height)
                let frame = CTFramesetterCreateFrame(framesetter, CFRangeMake(offset, 0),
                                                     CGPath(rect: rect, transform: nil), nil)
                drawFrame(frame, of: lines, in: ctx)
                let drawn = CTFrameGetVisibleStringRange(frame).length
                // Nothing fits a whole page: stop, rather than begin pages with nothing on them.
                if drawn == 0, top >= page.height - M { break }
                offset += drawn
                if offset >= lines.length { break }
            }
            drawPageNumber(ctx: ctx, number: pageNumber)
            ctx.endPDFPage()
            pageNumber += 1
            ctx.beginPDFPage(nil)
            top = page.height - M
        }
    }

    // MARK: - Cover Page

    private func drawCoverPage(
        ctx: CGContext,
        collection: CollectionExportMetadata,
        rows: [CollectionContentsRow],
        contentsHeading: String,
        pageNumber: inout Int
    ) {
        let H = page.height
        let M = page.margin, cw = page.contentWidth

        var y = H - M - 40

        // Title: the tree's heading of level 1 (L60), as the web page's.
        let titleAttr = element(.heading(1)) {
            NSAttributedString(string: collection.name, attributes: makeAttrs(fontSize: 22, bold: true))
        }
        let titleHeight = measureHeight(titleAttr, width: cw)
        draw(titleAttr, in: ctx, rect: CGRect(x: M, y: y - titleHeight, width: cw, height: titleHeight))
        y -= titleHeight + 16

        // Title-page subtitle and author lines (Authoring Phase 4) — drawn only when set,
        // so an unset collection's cover is unchanged. Each line of the front matter is a paragraph of the tree (L60).
        if let subtitle = collection.subtitle, !subtitle.isEmpty {
            let subAttr = element(.paragraph) { noteAttributedString(subtitle, fontSize: 14, gray: 0.2) }
            let subH = measureHeight(subAttr, width: cw)
            draw(subAttr, in: ctx, rect: CGRect(x: M, y: y - subH, width: cw, height: subH))
            y -= subH + 10
        }
        if let author = collection.authorLine, !author.isEmpty {
            let authorAttr = element(.paragraph) { noteAttributedString(author, fontSize: 11, gray: 0.3) }
            let authorH = measureHeight(authorAttr, width: cw)
            draw(authorAttr, in: ctx, rect: CGRect(x: M, y: y - authorH, width: cw, height: authorH))
            y -= authorH + 12
        }

        // Project provenance (#377 Phase 4) — drawn only when the collection opted in and a
        // project was active at export time, so an unset collection's cover is unchanged.
        if let projectName = collection.projectName, !projectName.isEmpty {
            let label = String(localized: "export.frontmatter.project", defaultValue: "Project")
            let projAttr = element(.paragraph) {
                noteAttributedString("\(label): \(projectName)", fontSize: 11, gray: 0.35)
            }
            let projH = measureHeight(projAttr, width: cw)
            draw(projAttr, in: ctx, rect: CGRect(x: M, y: y - projH, width: cw, height: projH))
            y -= projH + 4
            if let question = collection.projectResearchQuestion, !question.isEmpty {
                let qAttr = element(.paragraph) { noteAttributedString(question, fontSize: 11, gray: 0.4) }
                let qH = measureHeight(qAttr, width: cw)
                draw(qAttr, in: ctx, rect: CGRect(x: M, y: y - qH, width: cw, height: qH))
                y -= qH
            }
            y -= 12
        }

        // Collection note — _text_ spans rendered as italic
        if let note = collection.note, !note.isEmpty {
            let noteAttr = element(.paragraph) { noteAttributedString(note, fontSize: 12, gray: 0.3) }
            let noteH = measureHeight(noteAttr, width: cw)
            draw(noteAttr, in: ctx,
                 rect: CGRect(x: M, y: y - noteH, width: cw, height: noteH))
            y -= noteH + 20
        }

        // Separator
        drawHRule(ctx: ctx, y: y, gray: 0.4, thickness: 0.5)
        y -= 20

        // Contents header, in the collection's own word for it (L43): a heading of level 2 (L60), as the web page's.
        let contentsAttr = element(.heading(2)) {
            NSAttributedString(string: contentsHeading, attributes: makeAttrs(fontSize: 13, bold: true))
        }
        draw(contentsAttr, in: ctx, rect: CGRect(x: M, y: y - 16, width: cw, height: 16))
        y -= 30

        // L60: the rows are the tree's contents list, its items nested by the rows' levels as the web page's lists are
        // (a deeper level opens a list inside an item of its own); a document's row is a link to its document's heading.
        var lists = [PDFTag(.contents, in: tagParent)]

        // The contents rows are the export plan's (L34): the documents alone numbered (#1993), a title of the
        // author's with *As published:* and the volume's heading under it (#1998), authored section headings
        // and block titles as bold, un-numbered labels. A row that does not fit opens a new page, where 1.0
        // stopped at the first page's foot and left the rest of the list out (#1984). Each row is drawn whole.
        for (row, destination) in zip(rows, Self.contentsDestinations(rows)) {
            let depth = min(max(row.level, 1), CollectionOutline.maxLevel)
            while lists.count > depth { lists.removeLast() }
            while lists.count < depth, let list = lists.last {
                lists.append(PDFTag(.contents, in: PDFTag(.contentsItem, in: list)))
            }
            let attr = contentsRowAttributedString(row, to: destination,
                                                   in: PDFTag(.contentsItem, in: lists[lists.count - 1]))
            let indentX = row.number == nil ? CGFloat(row.level - 1) * 16 : 16 + CGFloat(row.level - 1) * 16
            let width = cw - indentX
            let gap: CGFloat = row.number == nil ? 6 : 0
            let rowH = measureHeight(attr, width: width)
            if y - gap - rowH < M + 30 {
                drawPageNumber(ctx: ctx, number: pageNumber)
                ctx.endPDFPage()
                pageNumber += 1
                ctx.beginPDFPage(nil)
                y = H - M
            }
            y -= gap
            draw(attr, in: ctx, rect: CGRect(x: M + indentX, y: y - rowH, width: width, height: rowH))
            y -= rowH + 6
        }
    }

    /// One contents row as the PDF prints it (L34): its number and words, `_…_` as italics, and the lines
    /// under it in small type; a section's heading or a block's title bold.
    ///
    /// Tagged (L60), the row is the contents item `item` and a link to `destination`: a document's row to its document's
    /// heading, the row's lines inside the link as the web page's are, and since L112 (#2109) a section's row to its
    /// heading and a block's to its title, where until then the item held its words alone.
    private func contentsRowAttributedString(_ row: CollectionContentsRow, to destination: String,
                                             in item: PDFTag) -> NSAttributedString {
        let result = NSMutableAttributedString()
        if row.number == nil {
            result.append(noteAttributedString(row.text, fontSize: 11, gray: 0.0, bold: true))
        } else {
            result.append(noteAttributedString(row.numberedText, fontSize: 10, gray: 0.1))
            for line in row.lines {
                result.append(NSAttributedString(string: "\n", attributes: makeAttrs(fontSize: 10, bold: false)))
                result.append(noteAttributedString(line, fontSize: 8.5, gray: 0.35))
            }
        }
        return within(item) { linked(result, to: PDFLink(.destination(destination))) }
    }

    // MARK: - Document Section (multi-page)

    /// The room run on keeps under a document's heading and rule for the first lines of its text (L48): three lines of
    /// the body's 10-point type. A document whose heading and those lines do not fit where the item before it ended
    /// begins on the next page, so that no heading is left at a page's foot apart from its text, as Word keeps the same
    /// lines with what follows (J16). Where the text opens with the volume's own heading, that heading is over the three
    /// (``openingHeight(of:)``, L212).
    static let runOnTextRoom: CGFloat = 40

    /// The room a section's heading keeps under its rule where nothing under it asks for more (L212): a document that begins
    /// a page of its own.
    static let leastUnderHeading: CGFloat = 20

    /// The space run on leaves between a document and the item before it, unless the document begins a page (L48).
    static let runOnGap: CGFloat = 24

    /// Draws one document from its plan (L34): the lines above its text at the head of a fresh page, each
    /// drawn as its own run, then the rest of its lines as one flow that runs on over as many pages as it
    /// needs, in the plan's order. The source note follows the text and prints whole, where 1.0 drew it as one
    /// line above the text and cut it there; a research note flows under its document, where 1.0 gave each
    /// note a page of its own and cut a note longer than the page (the design's §3.8).
    ///
    /// **Run on** (L48; `runningOnFrom`): the document begins on the open page where the item before it ended, below
    /// ``runOnGap``, or at the head of the next page where it hasn't the room to begin
    /// (``TypesetDocument/roomToBegin``), and its last page is left open for what follows. Otherwise it begins a page of
    /// its own and ends its last, as 1.0 drew every document.
    ///
    /// **Where its pages end** (L212): where they're full, or before a heading that would stand last, or a little before the
    /// text's end where only its closing lines are left (``pageEnd(of:in:)``).
    ///
    /// **Tagged** (L60), the document is a section of the structure tree, named by its short citation where the volume's
    /// heading leads (`CollectionDocumentPlan.regionName`; J16, L121), and each line is the element its role makes it:
    /// a heading at the plan's level where the line is one, else a paragraph; a headnote, a summary or a research note a
    /// division of paragraphs; the text its own elements (``blockNodeToAttributedString(_:fontSize:)``). A line the plan
    /// links (the citation, the address) is a link to its address. The document's place is the destination its contents
    /// row links to.
    ///
    /// - Parameters:
    ///   - document: The document, set in type (``typeset(_:plan:)``).
    ///   - destination: The name its contents row links to (``documentDestination(_:)``).
    ///   - startY: Run on, the y on the open page where the item before the document ended; `nil` for a page
    ///     of its own.
    /// - Returns: Run on, the y the document's last line ends at, where the next item may begin; otherwise the y the
    ///   drawing stopped at, its page closed.
    private func drawDocumentSection(
        ctx: CGContext,
        _ document: TypesetDocument,
        pageNumber: inout Int,
        destination: String,
        runningOnFrom startY: CGFloat?
    ) -> CGFloat {
        let H = page.height, M = page.margin, cw = page.contentWidth

        /// Ends the page, with its folio, and begins the next.
        func newPage() {
            drawPageNumber(ctx: ctx, number: pageNumber)
            ctx.endPDFPage()
            pageNumber += 1
            ctx.beginPDFPage(nil)
        }

        // ── First page of document ──────────────────────────────────────────
        var y: CGFloat
        if let startY {
            // Run on (L48): below the item before, unless the page is fresh, or on the next page where the document hasn't
            // the room to begin.
            if startY < H - M - 1, startY - Self.runOnGap - document.roomToBegin < M + 20 {
                newPage()
                y = H - M
            } else {
                y = startY >= H - M - 1 ? startY : startY - Self.runOnGap
            }
        } else {
            ctx.beginPDFPage(nil)
            y = H - M
        }

        // L60: the place the document's contents row links to, at its first line's top.
        place(destination, at: CGPoint(x: M, y: y), page: pageNumber)
        for line in document.head {
            draw(line.attr, in: ctx, rect: CGRect(x: M, y: y - line.height, width: cw, height: line.height))
            y -= line.height + line.spaceAfter
        }

        drawHRule(ctx: ctx, y: y, gray: 0.6, thickness: 0.3)
        y -= 12

        let composedBody = document.body
        if composedBody.length > 0 {
            let framesetter = CTFramesetterCreateWithAttributedString(composedBody)
            var charOffset = 0
            let totalChars = composedBody.length

            /// Run on (L48): where the text drawn in the frame just laid ends, the frame's top at `y`.
            func endOfDrawnText(from start: Int, length: Int, height availH: CGFloat) -> CGFloat {
                let used = CTFramesetterSuggestFrameSizeWithConstraints(
                    framesetter, CFRangeMake(start, length), nil, CGSize(width: cw, height: availH), nil)
                return y - ceil(used.height)
            }

            while charOffset < totalChars {
                let availH = y - (M + 20)
                if availH < 20 {
                    // No room on this page — start a new one
                    newPage()
                    y = H - M
                    continue
                }

                let rect = CGRect(x: M, y: M + 20, width: cw, height: availH)
                let path = CGPath(rect: rect, transform: nil)
                var frame = CTFramesetterCreateFrame(framesetter, CFRangeMake(charOffset, 0), path, nil)
                var visible = CTFrameGetVisibleStringRange(frame)
                if visible.length == 0 { break }
                // L212: no page ends on a heading, and none begins with the lines that close the document.
                let end = pageEnd(of: frame, in: document)
                if end < charOffset + visible.length {
                    frame = CTFramesetterCreateFrame(framesetter, CFRangeMake(charOffset, end - charOffset), path, nil)
                    visible = CFRangeMake(charOffset, end - charOffset)
                }
                drawFrameWithHighlights(frame, attrStr: composedBody, in: ctx)
                let chunkStart = charOffset
                charOffset += visible.length

                if charOffset < totalChars {
                    // #960: a whitespace-only remainder must not open a page. Trailing
                    // newlines in a composed body could overflow onto a fresh page on
                    // which CoreText then draws nothing — a blank page with only its
                    // folio, which is exactly the shipped defect (p18 of the owner's
                    // build-43 export). Whitespace left to draw is drawing done.
                    let remainder = (composedBody.string as NSString).substring(from: charOffset)
                    if remainder.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        charOffset = totalChars
                        y = startY == nil ? M + 20
                            : endOfDrawnText(from: chunkStart, length: visible.length, height: availH)
                    } else {
                        // Text overflowed — new page
                        newPage()
                        y = H - M
                    }
                } else {
                    y = startY == nil ? M + 20
                        : endOfDrawnText(from: chunkStart, length: visible.length, height: availH)
                }
            }
        }

        // Run on (L48): the last page stays open for what follows.
        guard startY == nil else { return y }
        drawPageNumber(ctx: ctx, number: pageNumber)
        ctx.endPDFPage()
        pageNumber += 1
        return y
    }

    /// A document set in type and not yet drawn (L212), so that what stands over it can ask what it needs.
    private struct TypesetDocument {
        /// The lines above its text, each with its height and the space under it.
        let head: [(attr: NSAttributedString, height: CGFloat, spaceAfter: CGFloat)]
        /// Every other line, as one flow.
        let body: NSAttributedString
        /// Where the lines that close it begin in ``body``, the *Source:* line and *See also*, or its end where it has none.
        let closing: Int
        /// The room it needs to begin on a page: the lines above its text, their rule, and the text's opening
        /// (``PDFCollectionExporter/openingHeight(of:)``).
        let roomToBegin: CGFloat
    }

    /// Sets `doc` in type from its plan: the lines above its text, then the rest as one flow. It draws nothing, and an element
    /// of the tree is written as it's drawn, so a document can be set before the heading over it is drawn (L212).
    private func typeset(_ doc: CollectionExportDocument, plan: CollectionDocumentPlan) -> TypesetDocument {
        let cw = page.contentWidth
        let outside = tagParent
        tagParent = PDFTag(.section, in: tagParent, title: plan.regionName)
        defer { tagParent = outside }

        /// A line's element: a heading at its level where the plan makes it one, else a paragraph (L60).
        func kind(_ line: CollectionDocumentPlan.Line) -> PDFTag.Kind {
            line.headingLevel.map { .heading($0) } ?? .paragraph
        }
        /// `text` as a link to the address the plan links `line` to, where it links one (L60).
        func linkedIfLinked(_ text: NSAttributedString, _ line: CollectionDocumentPlan.Line) -> NSAttributedString {
            guard let address = line.link, let url = URL(string: address) else { return text }
            return linked(text, to: PDFLink(.url(url)))
        }

        // The lines above the text: the collection's own number (L193), a title of the author's or the citation at the
        // heading's size, the citation as a smaller line under a title or above the volume's heading, and the address.
        let headRoles: Set<CollectionDocumentPlan.Role> = [.number, .title, .titleDateLine, .citation, .address]
        let above: [(attr: NSAttributedString, height: CGFloat, spaceAfter: CGFloat)] = plan.lines
            .filter { headRoles.contains($0.role) }
            .map { line in
                let attr = element(kind(line)) {
                    switch line.role {
                    case .number:
                        return NSAttributedString(string: line.text,
                                                  attributes: makeAttrs(fontSize: 9.5, bold: true, gray: 0.35))
                    case .address:
                        return linkedIfLinked(NSAttributedString(string: line.text,
                                                                 attributes: makeAttrs(fontSize: 8, bold: false, gray: 0.45)), line)
                    case .titleDateLine:
                        // The author's date line under their title (L43), as the volume's dateline is drawn.
                        return NSAttributedString(string: line.text,
                                                  attributes: makeStyledAttrs(fontSize: 10, bold: false, italic: true, gray: 0))
                    default:
                        return linkedIfLinked(line.headingLevel != nil
                            ? noteAttributedString(line.text, fontSize: 13, gray: 0.0, bold: true)
                            : noteAttributedString(line.text, fontSize: 9.5, gray: 0.2), line)
                    }
                }
                return (attr, measureHeight(attr, width: cw), line.role == .address ? 6 : 4)
            }

        // The flow: every other line, in the plan's order, each part the element its role makes it (L60).
        let composedBody = NSMutableAttributedString()
        var closing: Int?
        func append(_ part: NSAttributedString) {
            guard part.length > 0 else { return }
            if composedBody.length > 0, !composedBody.string.hasSuffix("\n") {
                composedBody.append(NSAttributedString(string: "\n", attributes: makeAttrs(fontSize: 10, bold: false)))
            }
            composedBody.append(part)
        }
        let gap = { NSAttributedString(string: "\n", attributes: self.makeAttrs(fontSize: 4, bold: false)) }
        for line in plan.lines where !headRoles.contains(line.role) {
            switch line.role {
            case .headnote:
                append(container(.division) { headnoteAttributedString(line) })
            case .text:
                if let drawing = line.drawing, let model = doc.renderModel {
                    // Highlight offsets are flat-text positions over the render model's body nodes (see
                    // `ExportHighlight`); the plain `bodyText` fallback below uses a different extraction
                    // path, so painting is only valid when a render model is present.
                    append(bodyAttributedString(for: model,
                                                highlights: drawing.appliesHighlights ? doc.highlights : [],
                                                drawing: drawing))
                } else if !line.text.isEmpty {
                    append(paragraphs(NSAttributedString(string: line.text, attributes: makeAttrs(fontSize: 10, bold: false)),
                                      between: "\n\n"))
                }
            case .volumeHeading:
                append(element(kind(line)) {
                    let heading = NSMutableAttributedString()
                    if let label = line.label {
                        heading.append(NSAttributedString(string: label + " ", attributes: makeAttrs(fontSize: 13, bold: false)))
                    }
                    heading.append(NSAttributedString(string: line.text, attributes: makeAttrs(fontSize: 13, bold: true)))
                    return heading
                })
            case .dateline:
                append(element(.paragraph) {
                    NSAttributedString(string: line.text,
                                       attributes: makeStyledAttrs(fontSize: 10, bold: false, italic: true, gray: 0))
                })
            case .summary:
                // The plan's label over the summary, drawn as a headnote's is (L34: 1.0's PDF alone left it
                // out). AI attribution (v1.17): generated text is always labeled in exports — a small gray
                // caption line after the summary, mirroring the in-app "AI summary" badge. A division of paragraphs
                // (L60): the label, the summary's paragraphs or fields, the attribution.
                append(container(.division) {
                    let labeled = NSMutableAttributedString()
                    if let label = line.label {
                        labeled.append(element(.paragraph) {
                            NSAttributedString(string: label, attributes: makeAttrs(fontSize: 8, bold: true, gray: 0.35))
                        })
                        labeled.append(NSAttributedString(string: "\n", attributes: makeAttrs(fontSize: 8, bold: true, gray: 0.35)))
                    }
                    labeled.append(summaryParagraphs(line.text, format: line.format, fontSize: 10, italic: false, gray: 0))
                    if let attribution = line.attribution {
                        labeled.append(NSAttributedString(string: "\n\n", attributes: makeAttrs(fontSize: 4, bold: false)))
                        labeled.append(element(.paragraph) {
                            NSAttributedString(string: attribution, attributes: makeAttrs(fontSize: 7.5, bold: false, gray: 0.45))
                        })
                    }
                    return labeled
                })
            case .sourceNote:
                let source = NSMutableAttributedString(attributedString: gap())
                source.append(element(.paragraph) {
                    NSAttributedString(string: "\(line.label ?? "") \(line.text)",
                                       attributes: makeAttrs(fontSize: 9, bold: false, gray: 0.45))
                })
                closing = closing ?? composedBody.length
                append(source)
            case .seeAlso:
                let seeAlso = NSMutableAttributedString(attributedString: gap())
                // noteAttributedString renders _text_ citation spans as italics.
                seeAlso.append(element(.paragraph) {
                    noteAttributedString("\(line.label ?? "") \(line.text)", fontSize: 9, gray: 0.45)
                })
                closing = closing ?? composedBody.length
                append(seeAlso)
            case .researchNote:
                // A division of paragraphs (L60): the label, then the note's paragraphs.
                let note = NSMutableAttributedString(attributedString: gap())
                note.append(container(.division) {
                    let parts = NSMutableAttributedString(attributedString: element(.paragraph) {
                        NSAttributedString(string: line.label ?? "", attributes: makeAttrs(fontSize: 9.5, bold: true, gray: 0.2))
                    })
                    parts.append(NSAttributedString(string: "\n", attributes: makeAttrs(fontSize: 9.5, bold: true, gray: 0.2)))
                    // noteAttributedString renders _text_ as italic.
                    parts.append(paragraphs(noteAttributedString(line.text, fontSize: 10.5, gray: 0.1), between: "\n\n"))
                    return parts
                })
                append(note)
            case .number, .title, .titleDateLine, .citation, .address:
                break
            }
        }

        let head = above.reduce(0) { $0 + $1.height + $1.spaceAfter } + 12
        return TypesetDocument(head: above, body: composedBody, closing: closing ?? composedBody.length,
                               roomToBegin: head + max(Self.runOnTextRoom, openingHeight(of: composedBody)))
    }

    // MARK: Where a document's pages end (L212)

    /// A drawn line that has words on it.
    private struct WordedLine {
        /// Its place in the text.
        let range: NSRange
        /// Where its first word begins: what stands before it, a tab or a space, is in no element of the tree.
        let words: Int
        /// Its lower edge, from the frame's top.
        let foot: CGFloat
    }

    /// The lines of `frame`, laid out from `text`, that have words on them, from the top down, where `height` is the frame's.
    private func lines(of frame: CTFrame, in text: NSAttributedString, height: CGFloat) -> [WordedLine] {
        let drawn = CTFrameGetLines(frame) as? [CTLine] ?? []
        var origins = [CGPoint](repeating: .zero, count: drawn.count)
        CTFrameGetLineOrigins(frame, CFRangeMake(0, 0), &origins)
        return zip(drawn, origins).compactMap { line, origin in
            let range = CTLineGetStringRange(line), place = NSRange(location: range.location, length: range.length)
            let words = (text.string as NSString).rangeOfCharacter(from: Self.word, range: place).location
            guard words != NSNotFound else { return nil }
            var descent: CGFloat = 0
            CTLineGetTypographicBounds(line, nil, &descent, nil)
            return WordedLine(range: place, words: words, foot: height - origin.y + descent)
        }
    }

    /// Every character but a space, a tab and a line's end.
    private static let word = CharacterSet.whitespacesAndNewlines.inverted

    /// The heading that the words at `location` of `text` are in, or `nil` where they're in none.
    private func heading(at location: Int, of text: NSAttributedString) -> PDFTag? {
        var tag = text.attribute(Self.tagKey, at: location, effectiveRange: nil) as? PDFTag
        while let one = tag {
            if case .heading = one.kind { return one }
            tag = one.parent
        }
        return nil
    }

    /// The height of the lines that `text` opens with and that aren't parted from what stands over them: the headings it begins
    /// with, the volume's own and any under it, and three lines more.
    private func openingHeight(of text: NSAttributedString) -> CGFloat {
        guard text.length > 0 else { return 0 }
        let size = CGSize(width: page.contentWidth, height: page.height - 2 * page.margin - 20)
        let frame = CTFramesetterCreateFrame(CTFramesetterCreateWithAttributedString(text), CFRangeMake(0, 0),
                                             CGPath(rect: CGRect(origin: .zero, size: size), transform: nil), nil)
        var after = 0, foot: CGFloat = 0
        for line in lines(of: frame, in: text, height: size.height) {
            foot = line.foot
            if after > 0 || heading(at: line.words, of: text) == nil { after += 1 }
            if after == 3 { break }
        }
        // A picture among them can be a page tall, and a document needs no more than a page to begin.
        return min(foot, size.height / 2)
    }

    /// Where a page of `document`'s flow ends: where `frame` filled it, or earlier, so that neither of two things happens.
    ///
    /// - **A heading left at the page's foot.** The page ends before it, and before an attachment's label over it.
    /// - **The *Source:* line and *See also* alone on the next page.** The page ends two lines sooner, so that they close the text
    ///   and don't stand by themselves.
    ///
    /// Never at the frame's own first line, so that every page has something on it.
    private func pageEnd(of frame: CTFrame, in document: TypesetDocument) -> Int {
        let visible = CTFrameGetVisibleStringRange(frame), full = visible.location + visible.length, text = document.body
        let next = (text.string as NSString).rangeOfCharacter(from: Self.word, range: NSRange(location: full, length: text.length - full)).location
        let drawn = lines(of: frame, in: text, height: 0)
        guard next != NSNotFound, let first = drawn.first, let last = drawn.last else { return full }
        var kept = drawn[...]
        if next >= document.closing, last.words < document.closing { kept = kept.dropLast(2) }
        /// Takes an attachment's label off the page's foot where `heading`, which stands under it, goes to the next page. A label is a
        /// line of its own or two, in the attachment's section and in no other. Of the series' 49,328 attachments none has text of its
        /// own over a heading (2027-01-01).
        func takeLabel(over heading: PDFTag) {
            guard let attachment = heading.parent, attachment.kind == .section, attachment.parent?.kind == .section else { return }
            while let label = kept.last, (text.attribute(Self.tagKey, at: label.words, effectiveRange: nil) as? PDFTag)?.parent === attachment {
                kept = kept.dropLast()
            }
        }
        // The heading that the next page begins with as it is, and then each one at this page's foot.
        if let heading = heading(at: next, of: text) { takeLabel(over: heading) }
        while let foot = kept.last, let heading = heading(at: foot.words, of: text) {
            kept = kept.dropLast()
            takeLabel(over: heading)
        }
        guard kept.count < drawn.count, let end = kept.last.map({ NSMaxRange($0.range) }), end > first.range.location else { return full }
        return end
    }

    // MARK: - Headnote (Authoring Phase 5)

    /// The headnote's part of a document's flow: a small bold "Headnote" label, the italic abstract and the
    /// caption saying who wrote it, then a small gap. It is drawn only where a headnote is stored: since
    /// L34 a requested headnote with nothing stored prints nothing (J10), where 1.0 printed the author an
    /// instruction in a file made for a reader.
    ///
    /// Tagged (L60), its label, each of its paragraphs or fields and its caption are paragraphs of the division the
    /// caller composes it in.
    ///
    /// - Parameter line: The plan's headnote line.
    /// - Returns: The headnote's attributed string.
    private func headnoteAttributedString(_ line: CollectionDocumentPlan.Line) -> NSAttributedString {
        let combined = NSMutableAttributedString()
        let labelAttrs = makeAttrs(fontSize: 8, bold: true, gray: 0.35)
        combined.append(element(.paragraph) { NSAttributedString(string: line.label ?? "", attributes: labelAttrs) })
        combined.append(NSAttributedString(string: "\n", attributes: labelAttrs))
        let attrs = makeStyledAttrs(fontSize: 10, bold: false, italic: true, gray: 0.15)
        combined.append(summaryParagraphs(line.text, format: line.format, fontSize: 10, italic: true, gray: 0.15))
        combined.append(NSAttributedString(string: "\n", attributes: attrs))
        // Attribution honors the headnote's authorship (Composer redesign): AI keeps the caption, an
        // AI-edited headnote discloses the edit, a user-written one shows none.
        if let attribution = line.attribution {
            let captionAttrs = makeAttrs(fontSize: 7.5, bold: false, gray: 0.45)
            combined.append(element(.paragraph) { NSAttributedString(string: attribution, attributes: captionAttrs) })
            combined.append(NSAttributedString(string: "\n", attributes: captionAttrs))
        }
        combined.append(NSAttributedString(string: "\n", attributes: makeAttrs(fontSize: 4, bold: false)))
        return combined
    }

    /// A stored summary's text as ``summaryAttributedString(_:format:fontSize:italic:gray:)`` draws it, each field of a
    /// structured summary a paragraph of the tree and each paragraph of a general one (L60).
    private func summaryParagraphs(_ text: String, format: ResponseFormat,
                                   fontSize: CGFloat, italic: Bool, gray: CGFloat) -> NSAttributedString {
        let drawn = summaryAttributedString(text, format: format, fontSize: fontSize, italic: italic, gray: gray)
        let structured = StructuredSummaryDisplay.fields(responseText: text, format: format) != nil
        return paragraphs(drawn, between: structured ? "\n" : "\n\n")
    }

    /// A stored summary's text in `fontSize` and `gray`, italic when `italic` (a headnote's): a structured
    /// summary's fields a line each, the label and colon bold (`StructuredSummaryDisplay`), else the text as
    /// it is stored, as it printed before 2026-10-31, with the words the model set in bold in bold (L197).
    ///
    /// - Parameters:
    ///   - text: The summary's stored text.
    ///   - format: The format it was written in.
    /// - Returns: The attributed text, with no line break after it.
    func summaryAttributedString(_ text: String, format: ResponseFormat,
                                 fontSize: CGFloat, italic: Bool, gray: CGFloat) -> NSAttributedString {
        // Not italic, `makeStyledAttrs` is `makeAttrs`, which the summary body printed in until now.
        let plain = makeStyledAttrs(fontSize: fontSize, bold: false, italic: italic, gray: gray)
        let label = makeStyledAttrs(fontSize: fontSize, bold: true, italic: italic, gray: gray)
        let result = NSMutableAttributedString()
        guard let fields = StructuredSummaryDisplay.fields(responseText: text, format: format) else {
            for piece in StructuredSummaryDisplay.pieces(text) {
                result.append(NSAttributedString(string: piece.text, attributes: piece.isBold ? label : plain))
            }
            return result
        }
        for (index, field) in fields.enumerated() {
            if index > 0 { result.append(NSAttributedString(string: "\n", attributes: plain)) }
            result.append(NSAttributedString(string: field.label + ":", attributes: label))
            if !field.text.isEmpty {
                result.append(NSAttributedString(string: " " + field.text, attributes: plain))
            }
        }
        return result
    }

    // MARK: - Excerpt (Authoring Phase 5)

    /// Builds the attributed string for an excerpt quotation: the frozen passage in
    /// italics (verbatim — no markdown transforms, it is primary-source text), then a
    /// small gap and the "— citation" source line (the citation runs through
    /// `noteAttributedString` so `_…_` spans render as italics, matching document
    /// citations). An empty citation omits the source line.
    ///
    /// Tagged (L60), a block quote of the tree: each of the passage's paragraphs a paragraph, and the source line one.
    ///
    /// - Parameter excerpt: The resolved excerpt payload.
    /// - Returns: The combined attributed string for the flow block.
    private func excerptAttributedString(_ excerpt: CollectionExportExcerpt) -> NSAttributedString {
        container(.blockQuote) {
            let combined = NSMutableAttributedString()
            combined.append(paragraphs(NSAttributedString(
                string: excerpt.text,
                attributes: makeStyledAttrs(fontSize: 10, bold: false, italic: true, gray: 0.15)), between: "\n\n"))
            if !excerpt.citation.isEmpty {
                combined.append(NSAttributedString(string: "\n",
                                                   attributes: makeAttrs(fontSize: 5, bold: false)))
                combined.append(element(.paragraph) {
                    let source = NSMutableAttributedString(string: "\u{2014} ",
                                                           attributes: makeAttrs(fontSize: 8, bold: false, gray: 0.45))
                    source.append(noteAttributedString(excerpt.citation, fontSize: 8, gray: 0.45))
                    return source
                })
            }
            return combined
        }
    }

    // MARK: - Rich Rendering (Session 81)

    /// One document's body exactly as `drawDocumentSection` lays it out, with `highlights`
    /// shaded through `highlightAttrKey` (none when empty).
    ///
    /// Internal since #1371 so a test can read the shading a PDF draws — PDFKit reads back a
    /// page's text but not the rectangles `drawFrameWithHighlights` paints behind it — and the
    /// export itself calls it, so the test reads the path the export takes.
    func bodyAttributedString(for model: FRUSDocumentRenderModel,
                              highlights: [ExportHighlight],
                              includeFootnotes: Bool) -> NSAttributedString {
        bodyAttributedString(for: model, highlights: highlights,
                             notes: includeFootnotes ? .all : .none, headingLabel: nil, headingLevels: (3, 4))
    }

    /// One document's text as its plan draws it (L34): the notes the plan prints, each call by the plan's
    /// printing, and the plan's label inside the first heading; tagged (L60), its headings at the plan's levels.
    func bodyAttributedString(for model: FRUSDocumentRenderModel, highlights: [ExportHighlight],
                              drawing: CollectionDocumentPlan.TextDrawing) -> NSAttributedString {
        bodyAttributedString(for: model, highlights: highlights, notes: drawing.footnotes,
                             headingLabel: drawing.headingLabel,
                             headingLevels: (drawing.headingLevel, drawing.attachmentHeadingLevel))
    }

    /// The text with `notes` printed, `headingLabel` inside its first heading, and its headings tagged at
    /// `headingLevels`: the volume's heading's and an attachment's.
    private func bodyAttributedString(for model: FRUSDocumentRenderModel, highlights: [ExportHighlight],
                                      notes: FootnotePrinting, headingLabel: String?,
                                      headingLevels: (heading: Int, attachment: Int)) -> NSAttributedString {
        highlightPaint = highlights.isEmpty ? nil : HighlightPaintTracker(highlights)
        notePrinting = notes
        pendingHeadingLabel = headingLabel
        let levels = textHeadingLevels
        textHeadingLevels = headingLevels
        defer { highlightPaint = nil; notePrinting = .all; pendingHeadingLabel = nil; textHeadingLevels = levels }
        return renderModelToAttributedString(model, notes: notes)
    }

    /// Converts a `FRUSDocumentRenderModel` into a single `NSAttributedString` for CoreText
    /// framesetting. Block nodes are concatenated with paragraph breaks; footnote bodies
    /// are appended after the main content with a rule separator and reduced font size.
    ///
    /// - Parameter includeFootnotes: When `false` (owner decision 2026-07-03), the
    ///   trailing footnotes section is omitted — matching the shared HTML renderer,
    ///   which drops footnote bodies while keeping inline markers (rendered here as
    ///   superscript labels regardless).
    private func renderModelToAttributedString(_ model: FRUSDocumentRenderModel,
                                               notes: FootnotePrinting) -> NSAttributedString {
        let result = NSMutableAttributedString()
        // A call that the volume prints over the heading stands at the heading's end (L193), as in Word.
        for node in CollectionPageText.callsAtTheHeading(model.bodyNodes, notes: notes) {
            let block = blockNodeToAttributedString(node)
            if block.length > 0 {
                result.append(block)
                // Paragraph gap between blocks
                if !result.string.hasSuffix("\n") {
                    result.append(NSAttributedString(string: "\n",
                                                     attributes: makeAttrs(fontSize: 10, bold: false)))
                }
            }
        }
        // Footnote bodies are not part of the flat-text traversal `appendFlatText`
        // walks (only `model.bodyNodes` is counted), so highlight offsets never
        // point into them — stop tracking/painting before appending this section.
        highlightPaint = nil

        // Footnotes section — gated on the resolved include-footnotes flag (owner
        // decision 2026-07-03), matching the shared HTML renderer's footnote gate.
        // L34: only the notes the plan prints (#1991).
        let printed = model.footnotes.filter { note in
            guard case .footnoteBody(let id, _, _, let seq, _, _) = note else { return false }
            return notes.prints(FRUSRenderNode.footnoteDOMKey(id: id, sequentialNumber: seq))
        }
        if !printed.isEmpty {
            let ruleAttrs: [NSAttributedString.Key: Any] = makeAttrs(fontSize: 4, bold: false,
                                                                      gray: 0.7)
            result.append(NSAttributedString(string: "\n\u{00A0}\n", attributes: ruleAttrs))
            for note in printed {
                if case .footnoteBody(let id, _, _, let seq, let label, let children) = note {
                    // L68: a note a reference leads to is a destination, named at its first character's line.
                    let key = FRUSRenderNode.footnoteDOMKey(id: id, sequentialNumber: seq)
                    let start = result.length
                    defer {
                        if let citing = citingDocument, result.length > start,
                           crossReferences.notesLinked.contains(CollectionCrossReferences.Note(number: citing.number,
                                                                                               key: key)) {
                            result.addAttribute(Self.destinationKey, value: Self.noteDestination(citing.number, key),
                                                range: NSRange(location: start, length: 1))
                        }
                    }
                    // L60: a note of the tree, its number a label and its body its paragraphs.
                    result.append(container(.note) {
                        let body = NSMutableAttributedString()
                        // #985: the printed number, or a bullet when the volume printed none.
                        body.append(element(.label) {
                            NSAttributedString(string: label.map { "\($0). " } ?? "\u{2022} ",
                                               attributes: makeAttrs(fontSize: 8, bold: false, gray: 0.3))
                        })
                        for child in children {
                            body.append(blockNodeToAttributedString(child, fontSize: 8))
                        }
                        return body
                    })
                    if !result.string.hasSuffix("\n") {
                        result.append(NSAttributedString(string: "\n",
                                                         attributes: makeAttrs(fontSize: 8, bold: false)))
                    }
                }
            }
        }
        return result
    }

    /// One block of a document's text, drawn as 1.0 drew it and, tagged (L60), as the element its kind makes it under the
    /// one being composed: a heading at the plan's level, a paragraph, a list of items each a label and a body, a table
    /// of rows of cells, a figure, an editorial note a division and an attachment a section. The breaks between blocks
    /// and a table's bars are no element's, so they are drawn as artifacts.
    private func blockNodeToAttributedString(_ node: FRUSRenderNode,
                                              fontSize: CGFloat = 10) -> NSAttributedString {
        let result = NSMutableAttributedString()
        switch node {
        case .heading(let c):
            // The document's first heading carries the plan's label (L34: *As published:* under a title of
            // the author's), drawn outside the highlight walk, as no part of the volume's text.
            result.append(closed(element(.heading(textHeadingLevels.heading)) {
                let heading = NSMutableAttributedString()
                if let label = pendingHeadingLabel, !label.isEmpty {
                    heading.append(unpainted { NSAttributedString(string: label + " ", attributes: makeAttrs(fontSize: 13, bold: false)) })
                }
                pendingHeadingLabel = nil
                heading.append(inlineAttributedString(c, fontSize: 13, bold: true))
                return heading
            }, breaks: "\n", breakSize: 4))
        case .dateline(let c):
            result.append(closed(element(.paragraph) { inlineAttributedString(c, fontSize: fontSize, bold: false, italic: true) },
                                 breaks: "\n", breakSize: 4))
        case .salutation(let c):
            result.append(closed(element(.paragraph) { inlineAttributedString(c, fontSize: fontSize, bold: false, italic: true) },
                                 breaks: "\n", breakSize: 4))
        case .paragraph(let c):
            // Double newline after each paragraph provides natural visual separation
            result.append(closed(element(.paragraph) { inlineAttributedString(c, fontSize: fontSize) },
                                 breaks: "\n\n", breakSize: fontSize))
        case .letterOpener(let c), .letterCloser(let c):
            // Each of its lines a paragraph, with the volume's breaks inside it, as Word prints it (L193; L191's finding 7).
            for part in CollectionPageText.letterParts(c) {
                switch part {
                case .block(let node):
                    result.append(blockNodeToAttributedString(node, fontSize: fontSize))
                case .line(let nodes):
                    result.append(closed(element(.paragraph) {
                        Self.withoutOuterBreaks(inlineAttributedString(nodes, fontSize: fontSize))
                    }, breaks: "\n", breakSize: fontSize))
                }
            }
        case .editorialNoteBlock(let c):
            result.append(container(.division) {
                let inner = NSMutableAttributedString()
                for child in c { inner.append(blockNodeToAttributedString(child, fontSize: fontSize - 1)) }
                return inner
            })
        case .attachmentBlock(_, let c):
            // Extra leading space to suggest visual break
            result.append(NSAttributedString(string: "\n",
                                             attributes: makeAttrs(fontSize: fontSize, bold: false)))
            result.append(container(.section) {
                let inner = NSMutableAttributedString()
                for child in c { inner.append(blockNodeToAttributedString(child, fontSize: fontSize)) }
                return inner
            })
        case .attachmentHeading(let c):
            result.append(closed(element(.heading(textHeadingLevels.attachment)) { inlineAttributedString(c, fontSize: 11, bold: true) },
                                 breaks: "\n", breakSize: 4))
        case .titlePageBlock(let c):
            for child in c { result.append(blockNodeToAttributedString(child, fontSize: fontSize)) }
        case .listBlock(_, let heading, let items, let trailing):
            // #1371: the heading, each printed label and the list's other children print, but
            // none of it is flat text, so all of it is drawn with the highlight tracker parked —
            // counting "(1)" would shade every later highlight three characters early.
            // L60: a list of the tree, its heading its caption and each item a label and a body; what trails the items
            // a paragraph after it.
            result.append(container(.list) {
                let list = NSMutableAttributedString()
                if let heading {
                    list.append(element(.caption) { unpainted { inlineAttributedString(heading, fontSize: fontSize, bold: true) } })
                    list.append(NSAttributedString(string: "\n",
                                                   attributes: makeAttrs(fontSize: fontSize, bold: false)))
                }
                for item in items {
                    list.append(container(.listItem) {
                        let entry = NSMutableAttributedString()
                        entry.append(element(.label) {
                            let label = NSMutableAttributedString(attributedString: unpainted {
                                listLeadAttributedString(item.lead, fontSize: fontSize)
                            })
                            // The label takes the bullet's place; an unlabelled item keeps the bullet.
                            if !item.isLabelled {
                                label.append(NSAttributedString(string: "• ",
                                                                attributes: makeAttrs(fontSize: fontSize, bold: false)))
                            }
                            return label
                        })
                        entry.append(element(.listBody) { inlineAttributedString(item.children, fontSize: fontSize) })
                        return entry
                    })
                    list.append(NSAttributedString(string: "\n",
                                                   attributes: makeAttrs(fontSize: fontSize, bold: false)))
                }
                return list
            })
            if !trailing.isEmpty {
                result.append(element(.paragraph) { unpainted { listLeadAttributedString(trailing, fontSize: fontSize) } })
                result.append(NSAttributedString(string: "\n",
                                                 attributes: makeAttrs(fontSize: fontSize, bold: false)))
            }
        case .tableBlock(let caption, let rows):
            // L60: a table of the tree, its caption its caption and each row's cells data cells: the volumes mark no
            // header cell. The bars between cells are no cell's.
            result.append(container(.table) {
                let table = NSMutableAttributedString()
                // #1495: the caption the volume printed, on a line of its own above the rows, in
                // italics as history.state.gov prints a table's head. It is not flat text, so it is
                // drawn with the highlight tracker parked — a footnote in it prints its marker.
                if let caption {
                    table.append(element(.caption) {
                        unpainted { inlineAttributedString(caption, fontSize: fontSize - 1, bold: false, italic: true) }
                    })
                    table.append(NSAttributedString(string: "\n",
                                                    attributes: makeAttrs(fontSize: fontSize - 1, bold: false)))
                }
                // Preserve each cell's rich attributed string (rather than flattening
                // to plain joined text) so highlight shading and inline formatting
                // (bold/italic/etc.) inside cells survive export. " | " separators and
                // the trailing "\n" are appended directly — `appendFlatText` does not
                // count them, so they must bypass `paintedString`/`highlightPaint`.
                for row in rows {
                    table.append(container(.tableRow) {
                        let cells = NSMutableAttributedString()
                        for (i, cell) in row.enumerated() {
                            if i > 0 {
                                cells.append(NSAttributedString(string: " | ",
                                                                attributes: makeAttrs(fontSize: fontSize - 1, bold: false)))
                            }
                            cells.append(element(.tableDataCell) { inlineAttributedString(cell.children, fontSize: fontSize - 1) })
                        }
                        return cells
                    })
                    table.append(NSAttributedString(string: "\n",
                                                    attributes: makeAttrs(fontSize: fontSize - 1, bold: false)))
                }
                return table
            })
        case .figureBlock(let figure):
            // #1516: the figure's head, image and captions, each on a line of its own. None of it
            // is flat text, so it is drawn with the highlight tracker parked.
            result.append(unpainted { figureAttributedString(figure, fontSize: fontSize) })
        case .printedMark(let c):
            // L173: words of the book's own, a paragraph of the text's. None of them is flat text either.
            result.append(closed(element(.paragraph) { unpainted { inlineAttributedString(c, fontSize: fontSize) } },
                                 breaks: "\n\n", breakSize: fontSize))
        case .footnoteBody, .pageBreak, .elementSpace:
            // `.elementSpace` separates two inline elements; between blocks it separates nothing.
            break // handled separately
        case .unknown(_, let c):
            for child in c { result.append(blockNodeToAttributedString(child, fontSize: fontSize)) }
        default:
            // Inline node at block level — treat as a paragraph
            result.append(closed(element(.paragraph) { inlineAttributedString([node], fontSize: fontSize) },
                                 breaks: "\n", breakSize: fontSize))
        }
        return result
    }

    /// A block of the text as `drawn`, then the `breaks` that part it from the next, at `breakSize`; nothing at all where
    /// it draws nothing (L191, #2396, as in Word: `DocxCollectionExporter.paragraphsDocx`). The call of a source note that
    /// the volume prints above its document's heading is a block of its own, and draws nothing where the note prints once,
    /// in the *Source:* line, so its break left an empty line over the heading.
    private func closed(_ drawn: NSAttributedString, breaks: String, breakSize: CGFloat) -> NSAttributedString {
        guard drawn.length > 0 else { return drawn }
        let result = NSMutableAttributedString(attributedString: drawn)
        result.append(NSAttributedString(string: breaks, attributes: makeAttrs(fontSize: breakSize, bold: false)))
        return result
    }

    /// A line of a letter's opening or closing as drawn, without the breaks that open or end it, which its paragraph's own edges
    /// make, and without the spaces after a break inside it (L193). They come off what was drawn, after the highlight tracker
    /// has counted them, so every highlight keeps its words.
    static func withoutOuterBreaks(_ drawn: NSAttributedString) -> NSAttributedString {
        let result = NSMutableAttributedString(attributedString: drawn)
        for pattern in ["^\\s+", "\\s+$", "(?<=\\n)[ \\t]+"] {
            while let found = result.string.range(of: pattern, options: .regularExpression) {
                result.deleteCharacters(in: NSRange(found, in: result.string))
            }
        }
        return result
    }

    // MARK: - Figures (#1516)

    /// How far a note's mark is raised, as a share of the size of the text it stands in (L193): the most that makes no line
    /// taller at any size the PDF sets text in, 8 to 13 points, so that raising the marks moves no page (measured with
    /// `CTFramesetter`, 2026-12-30: at 0.3 a heading's line grows by a point).
    static let noteMarkRaise: CGFloat = 0.28

    /// The tallest a figure's image prints. A line taller than the text frame of an empty page
    /// (the page's height less both margins and the folio's 20 points: 628 on Letter, 677.89 on
    /// A4) can be laid out on no page, and the body's page loop stops at a line it cannot place —
    /// losing everything after it.
    private static let figureMaxHeight: CGFloat = 560

    /// The size an image of `pixelWidth` by `pixelHeight` prints at: two pixels to the point —
    /// the corpus's figures are scans, and at one pixel to the point a shipper's mark would fill
    /// its table cell's line — scaled down, keeping its shape, to fit the column and the page.
    ///
    /// - Parameter maxWidth: The widest it prints, the page's text column: Letter's, 468 points,
    ///   unless the export's paper gives another (L48; A4's is 451.28).
    static func figureDisplaySize(pixelWidth: Int, pixelHeight: Int,
                                  maxWidth: CGFloat = PageGeometry(paper: .letter).contentWidth) -> CGSize {
        var size = CGSize(width: CGFloat(pixelWidth) / 2, height: CGFloat(pixelHeight) / 2)
        let scale = min(1, maxWidth / max(size.width, 1), figureMaxHeight / max(size.height, 1))
        size.width *= scale
        size.height *= scale
        return size
    }

    /// A figure as lines of its own: its head in italics, as history.state.gov prints one; its
    /// image, or the placeholder when the image is not on the device; each caption; and for an
    /// embedded video its link's words and its page's address (the address prints, as a generated
    /// block's does, since paper carries no link). The caller parks the highlight tracker.
    ///
    /// Tagged (L60), a figure whose image is drawn is a figure of the tree, its alternative text the web page's
    /// (``alternativeText(of:head:)``): its head and captions its caption, which PDFKit names the image by, its image
    /// its own content, and the video's words and address a link to the address. A figure whose image is not on the
    /// device draws none, so it is no figure: its head, its placeholder and its captions are paragraphs, as they print.
    /// PDFKit's text leaves out what a figure holds of its own, and would leave out the placeholder.
    private func figureAttributedString(_ figure: FigureBlock, fontSize: CGFloat) -> NSAttributedString {
        let result = NSMutableAttributedString()
        let newline = NSAttributedString(string: "\n", attributes: makeAttrs(fontSize: fontSize - 1, bold: false))
        // The image first, to know whether the figure draws one.
        let image = figure.image.map { figureImageAttributedString($0, fontSize: fontSize) }
        let tag = image.map(Self.drawsImage) == true ? PDFTag(.figure, in: tagParent) : nil
        let caption = tag.map { PDFTag(.caption, in: $0) }
        /// A line of words: the figure's caption's, or a paragraph of its own where there is no figure.
        func words(_ build: () -> NSAttributedString) -> NSAttributedString {
            guard let caption else { return element(.paragraph, build) }
            return tagged(within(caption, build), caption)
        }
        var head = ""
        if let nodes = figure.head {
            let line = words { inlineAttributedString(nodes, fontSize: fontSize - 1, bold: false, italic: true) }
            head = line.string
            result.append(line)
            result.append(newline)
        }
        tag?.alternativeText = Self.alternativeText(of: figure, head: head)
        if let image {
            result.append(tag == nil ? element(.paragraph) { image } : image)
            result.append(newline)
        }
        for line in figure.captions {
            result.append(words { inlineAttributedString(line, fontSize: fontSize - 1) })
            result.append(newline)
        }
        if let url = figure.videoURL {
            let link = NSAttributedString(string: "\(FigureBlock.videoLinkLabel) \(url.absoluteString)",
                                          attributes: makeAttrs(fontSize: fontSize - 1, bold: false, gray: 0.4))
            if let tag {
                result.append(within(tag) { linked(link, to: PDFLink(.url(url))) })
            } else {
                result.append(element(.paragraph) { linked(link, to: PDFLink(.url(url))) })
            }
            result.append(newline)
        }
        return tagged(result, tag)
    }

    /// Whether `string`, a figure's image as ``figureImageAttributedString(_:fontSize:)`` makes it, draws the image: its
    /// one character carries ``figureImageAttrKey``, where the placeholder is words.
    private static func drawsImage(_ string: NSAttributedString) -> Bool {
        string.length > 0 && string.attribute(figureImageAttrKey, at: 0, effectiveRange: nil) != nil
    }

    /// A figure's alternative text, the web page's (`FRUSRenderNodeHTMLSerializer`): its description, else its head's
    /// words, else the word for a figure (L60).
    static func alternativeText(of figure: FigureBlock, head: String) -> String {
        figure.imageDescription ?? (head.isEmpty ? FigureBlock.genericImageDescription : head)
    }

    /// A figure's image as one character whose run delegate reserves the image's size in its
    /// line — `drawFrameWithHighlights` draws the image there — or the placeholder, in gray, when
    /// the image is not on the device or cannot be decoded.
    private func figureImageAttributedString(_ image: FigureImageName, fontSize: CGFloat) -> NSAttributedString {
        guard let data = figureImages.data(for: image),
              let source = CGImageSourceCreateWithData(data as CFData, nil),
              let decoded = CGImageSourceCreateImageAtIndex(source, 0, nil),
              let delegate = Self.figureRunDelegate(
                size: Self.figureDisplaySize(pixelWidth: decoded.width, pixelHeight: decoded.height,
                                             maxWidth: page.contentWidth)) else {
            return NSAttributedString(string: FigureBlock.missingImageLabel,
                                      attributes: makeAttrs(fontSize: fontSize - 1, bold: false, gray: 0.4))
        }
        var attrs = makeAttrs(fontSize: fontSize, bold: false)
        attrs[NSAttributedString.Key(kCTRunDelegateAttributeName as String)] = delegate
        attrs[Self.figureImageAttrKey] = FigureImageBox(
            image: decoded,
            size: Self.figureDisplaySize(pixelWidth: decoded.width, pixelHeight: decoded.height,
                                         maxWidth: page.contentWidth))
        // U+FFFC, the object replacement character: one glyph for the delegate to size.
        return NSAttributedString(string: "\u{FFFC}", attributes: attrs)
    }

    /// A run delegate that gives its run `size`'s width, its height as ascent and no descent, so
    /// the image stands on the baseline of its line.
    private static func figureRunDelegate(size: CGSize) -> CTRunDelegate? {
        let extent = UnsafeMutablePointer<CGSize>.allocate(capacity: 1)
        extent.initialize(to: size)
        var callbacks = CTRunDelegateCallbacks(
            version: kCTRunDelegateVersion1,
            dealloc: { pointer in
                let extent = pointer.assumingMemoryBound(to: CGSize.self)
                extent.deinitialize(count: 1)
                extent.deallocate()
            },
            getAscent: { pointer in pointer.assumingMemoryBound(to: CGSize.self).pointee.height },
            getDescent: { _ in 0 },
            getWidth: { pointer in pointer.assumingMemoryBound(to: CGSize.self).pointee.width })
        guard let delegate = CTRunDelegateCreate(&callbacks, extent) else {
            extent.deinitialize(count: 1)
            extent.deallocate()
            return nil
        }
        return delegate
    }

    /// A list's labels and other non-item children, in order (#1371): a label and a space where
    /// the bullet would go; anything else as it prints anywhere — a footnote marker as a
    /// superscript, a salute or closer as its own block, a page break as nothing. The caller
    /// parks the highlight tracker around it (`unpainted`).
    private func listLeadAttributedString(_ lead: [ListLead], fontSize: CGFloat) -> NSAttributedString {
        let result = NSMutableAttributedString()
        for part in lead {
            switch part {
            case .label(let children):
                result.append(inlineAttributedString(children, fontSize: fontSize))
                result.append(NSAttributedString(string: " ",
                                                 attributes: makeAttrs(fontSize: fontSize, bold: false)))
            case .other(let children):
                for child in children {
                    // A figure between two items stands on lines of its own (#1516): as a run it
                    // would open the next item's line, ahead of that item's own label.
                    if case .figureBlock(let figure) = child {
                        result.append(figureAttributedString(figure, fontSize: fontSize))
                    } else {
                        result.append(inlineAttributedString([child], fontSize: fontSize))
                    }
                }
            }
        }
        return result
    }

    /// Runs `build` with the highlight tracker parked, for printed text that is not flat text
    /// (#1371: a list's heading, labels and other non-item children; #1495: a table's caption).
    /// `paintedString` then neither shades that text nor advances the tracker's position past it.
    private func unpainted(_ build: () -> NSAttributedString) -> NSAttributedString {
        let tracker = highlightPaint
        highlightPaint = nil
        defer { highlightPaint = tracker }
        return build()
    }

    private func inlineAttributedString(_ nodes: [FRUSRenderNode],
                                         fontSize: CGFloat = 10,
                                         bold: Bool = false,
                                         italic: Bool = false) -> NSAttributedString {
        let result = NSMutableAttributedString()
        for node in nodes {
            result.append(inlineNodeToAttributedString(node,
                                                        fontSize: fontSize,
                                                        bold: bold,
                                                        italic: italic))
        }
        return result
    }

    private func inlineNodeToAttributedString(_ node: FRUSRenderNode,
                                               fontSize: CGFloat = 10,
                                               bold: Bool = false,
                                               italic: Bool = false) -> NSAttributedString {
        switch node {
        case .plainText(let s):
            return paintedString(s, attrs: makeStyledAttrs(fontSize: fontSize,
                                                            bold: bold, italic: italic))
        case .boldText(let c):
            return inlineAttributedString(c, fontSize: fontSize, bold: true, italic: italic)
        case .italicText(let c):
            return inlineAttributedString(c, fontSize: fontSize, bold: bold, italic: true)
        case .smallCapsText(let c):
            // CoreText: use lowercase-small-caps feature via descriptor (CTFontCreateCopyWithFeatures removed in iOS 19 SDK)
            let fontName = bold ? "Helvetica-Bold" : "Helvetica"
            let baseFont = CTFontCreateWithName(fontName as CFString, fontSize, nil)
            let baseDescriptor = CTFontCopyFontDescriptor(baseFont)
            let scDescriptor = CTFontDescriptorCreateCopyWithFeature(
                baseDescriptor,
                kLowerCaseType as CFNumber,
                kLowerCaseSmallCapsSelector as CFNumber)
            let scFont = CTFontCreateWithFontDescriptor(scDescriptor, fontSize, nil)
            let attrs: [NSAttributedString.Key: Any] = [
                NSAttributedString.Key(kCTFontAttributeName as String): scFont,
                NSAttributedString.Key(kCTForegroundColorAttributeName as String): CGColor(gray: 0, alpha: 1)
            ]
            let result = NSMutableAttributedString()
            for child in c {
                let inner = inlineNodeToAttributedString(child, fontSize: fontSize, bold: bold, italic: italic)
                let m = NSMutableAttributedString(attributedString: inner)
                m.addAttributes(attrs, range: NSRange(location: 0, length: m.length))
                result.append(m)
            }
            return result
        case .underlineText(let c):
            let inner = inlineAttributedString(c, fontSize: fontSize, bold: bold, italic: italic)
            let m = NSMutableAttributedString(attributedString: inner)
            m.addAttribute(NSAttributedString.Key(kCTUnderlineStyleAttributeName as String),
                           value: CTUnderlineStyle.single.rawValue as CFNumber,
                           range: NSRange(location: 0, length: m.length))
            return m
        case .termText(let c), .corrText(let c):
            return inlineAttributedString(c, fontSize: fontSize, bold: bold, italic: italic)
        case .suppliedText(let c):
            let inner = inlineAttributedString(c, fontSize: fontSize, bold: bold, italic: italic)
            let result = NSMutableAttributedString(string: "[",
                                                   attributes: makeStyledAttrs(fontSize: fontSize, bold: bold, italic: italic))
            result.append(inner)
            result.append(NSAttributedString(string: "]",
                                             attributes: makeStyledAttrs(fontSize: fontSize, bold: bold, italic: italic)))
            return result
        case .sicText(let c):
            let inner = inlineAttributedString(c, fontSize: fontSize, bold: bold, italic: italic)
            let m = NSMutableAttributedString(attributedString: inner)
            m.addAttribute(.strikethroughStyle,
                           value: 1,
                           range: NSRange(location: 0, length: m.length))
            return m
        case .formulaText(let s):
            return paintedString(s, attrs: makeStyledAttrs(fontSize: fontSize, bold: false, italic: true))
        case .lineBreak:
            return paintedString("\n", attrs: makeAttrs(fontSize: fontSize, bold: false))
        case .footnoteMarker(let id, _, let seq, let label):
            // L34: a call whose note does not print is the volume's number, and nothing where it printed
            // none (#2007, §3.5), as the web page and Word draw it.
            let key = FRUSRenderNode.footnoteDOMKey(id: id, sequentialNumber: seq)
            if case .omitted = notePrinting.call(key: key, label: label) { return NSAttributedString() }
            var attrs = makeAttrs(fontSize: max(fontSize - 3, 6), bold: false)
            // Raised by its baseline (L193; the owner's answer 1050). Until then it asked for a superscript, which Helvetica
            // ignores, so a mark was small and stood on the line: "ForMin,1 Olszewski2".
            attrs[NSAttributedString.Key(kCTBaselineOffsetAttributeName as String)]
                = (fontSize * Self.noteMarkRaise) as CFNumber
            // #985: a note the volume printed unnumbered gets a bullet, not an invented number.
            // The reading view shows an archival glyph for `.source` here; a PDF cannot carry the
            // inline SVG, and a bullet keeps the marker paired with its endnote entry either way.
            return NSAttributedString(string: label ?? "\u{2022}", attributes: attrs)
        case .persNameLink(_, let c, _), .glossLink(_, let c, _):
            return inlineAttributedString(c, fontSize: fontSize, bold: bold, italic: italic)
        case .crossRefLink(let target, _, let broken, _, let c):
            // L68: a link where the web page's reference is a link, around its words, a link inside it drawn as its
            // words; its words alone where it leads nowhere, the links inside them each by this rule.
            if broken == nil, let link = crossReferenceLink(target) {
                return linked(inlineAttributedString(FRUSRenderNodeHTMLSerializer.withoutLinks(c), fontSize: fontSize,
                                                     bold: bold, italic: italic), to: link)
            }
            return inlineAttributedString(c, fontSize: fontSize, bold: bold, italic: italic)
        case .pageBreak:
            return NSAttributedString()
        case .elementSpace:
            // #1516 fold-in: the space between two inline elements. Not flat text, so it is not
            // handed to `paintedString`, which would advance the highlight tracker past it.
            return NSAttributedString(string: " ", attributes: makeStyledAttrs(fontSize: fontSize,
                                                                              bold: bold, italic: italic))
        case .figureBlock(let figure):
            // #1516: inside a line. A figure that is an image alone — a shipper's mark in a table
            // cell — is a run of that line; one with a head or captions (a chart inside a
            // sentence, `frus1969-76ve16` d77) takes lines of its own, opening on a new one.
            // L60: either way, where its image is drawn, a figure of the tree inside the element whose line it is in.
            if figure.isBare, let image = figure.image {
                let drawn = unpainted { figureImageAttributedString(image, fontSize: fontSize) }
                guard Self.drawsImage(drawn) else { return drawn }
                return element(.figure, alternativeText: Self.alternativeText(of: figure, head: "")) { drawn }
            }
            let lines = NSMutableAttributedString(string: "\n",
                                                  attributes: makeAttrs(fontSize: fontSize, bold: false))
            lines.append(unpainted { figureAttributedString(figure, fontSize: fontSize) })
            return lines
        case .printedMark(let c):
            // L173: words of the book's own inside a line, as in a postscript.
            return unpainted { inlineAttributedString(c, fontSize: fontSize, bold: bold, italic: italic) }
        case .unknown(_, let c):
            return inlineAttributedString(c, fontSize: fontSize, bold: bold, italic: italic)
        default:
            return blockNodeToAttributedString(node, fontSize: fontSize)
        }
    }

    // MARK: - Highlight Annotation

    /// Plain-Swift wrapper around a highlight `CGColor`, stored as the value of
    /// `Self.highlightAttrKey` attributes.
    ///
    /// `CGColor` is a Core Foundation type that is toll-free-bridged to
    /// `AnyObject`; conditional casts from `Any` straight to `CGColor` are
    /// statically flagged by the compiler as "always succeeds" (and rejected as an
    /// error under this project's warnings-as-errors policy). Wrapping it in an
    /// ordinary struct sidesteps that bridging quirk so the attribute value can be
    /// safely round-tripped through `NSAttributedString` and recovered with a
    /// normal `as?` conditional cast in `drawFrameWithHighlights`.
    private struct HighlightColorBox {
        let cgColor: CGColor
    }

    /// Builds an attributed string for one flat-text leaf chunk (`.plainText`,
    /// `.formulaText`, or `.lineBreak` content), applying `Self.highlightAttrKey`
    /// shading to any sub-ranges that `highlightPaint` reports as overlapping an
    /// `ExportHighlight`, and advancing the tracker's flat-text position by
    /// `text.count`.
    ///
    /// Must be called exactly once, in traversal order, for every chunk of text
    /// that `appendFlatText` would count toward the document's flat text — see
    /// `HighlightPaintTracker`'s usage contract. All other leaf-string construction
    /// in this file (brackets around supplied text, footnote labels, figure
    /// captions, table separators, etc.) intentionally bypasses this method so the
    /// tracker's position counter stays aligned with stored highlight offsets.
    private func paintedString(_ text: String,
                               attrs: [NSAttributedString.Key: Any]) -> NSAttributedString {
        guard let tracker = highlightPaint, tracker.isActive else {
            return NSAttributedString(string: text, attributes: attrs)
        }
        let result = NSMutableAttributedString()
        for (range, color) in tracker.partition(text) {
            var spanAttrs = attrs
            if let color { spanAttrs[Self.highlightAttrKey] = HighlightColorBox(cgColor: color.cgColor) }
            result.append(NSAttributedString(string: String(text[range]), attributes: spanAttrs))
        }
        return result
    }

    /// Draws `frame`'s text, first manually painting filled rectangles behind any
    /// glyph runs carrying `Self.highlightAttrKey` shading.
    ///
    /// CoreText's `CTFrameDraw` does not render the Cocoa `NSAttributedString.Key
    /// .backgroundColor` attribute — that's a higher-level text-system feature not
    /// implemented by bare CoreText frame drawing — so highlight backgrounds must
    /// be painted as rectangles derived from each line's typographic bounds and
    /// per-glyph string-index offsets, *before* the text itself is drawn on top.
    ///
    /// - Parameters:
    ///   - frame: The CoreText frame about to be drawn.
    ///   - attrStr: The full attributed string `frame` was created from — needed
    ///     to look up `Self.highlightAttrKey` runs by string index, since `CTFrame`
    ///     does not expose attributes directly.
    ///   - ctx: The destination graphics context (PDF page context).
    private func drawFrameWithHighlights(_ frame: CTFrame, attrStr: NSAttributedString, in ctx: CGContext) {
        guard let lines = CTFrameGetLines(frame) as? [CTLine], !lines.isEmpty else {
            drawFrame(frame, of: attrStr, in: ctx)
            return
        }

        var origins = [CGPoint](repeating: .zero, count: lines.count)
        CTFrameGetLineOrigins(frame, CFRangeMake(0, 0), &origins)

        // A line's origin is relative to the frame's box, whose origin is added here as `drawFigureImages` adds it (row
        // L172). A document's text is laid out in a box at (72, 92), so without it a tint stood 72 points to the left of
        // its words and 92 below them, about six lines down.
        let frameOrigin = CTFrameGetPath(frame).boundingBoxOfPath.origin

        // L60: a highlight's tint is the reader's mark, no part of the text: an artifact.
        var tinted = false
        attrStr.enumerateAttribute(Self.highlightAttrKey, in: NSRange(location: 0, length: attrStr.length)) { value, _, stop in
            if value != nil { tinted = true; stop.pointee = true }
        }
        if tinted { drawArtifact(in: ctx) {
            ctx.saveGState()
            for (i, line) in lines.enumerated() {
                let lineRange = CTLineGetStringRange(line)
                guard lineRange.length > 0 else { continue }
                let nsLineRange = NSRange(location: lineRange.location, length: lineRange.length)
                guard nsLineRange.location + nsLineRange.length <= attrStr.length else { continue }

                var ascent: CGFloat = 0, descent: CGFloat = 0, leading: CGFloat = 0
                _ = CTLineGetTypographicBounds(line, &ascent, &descent, &leading)
                let origin = origins[i]

                attrStr.enumerateAttribute(Self.highlightAttrKey, in: nsLineRange, options: []) { value, subRange, _ in
                    guard let box = value as? HighlightColorBox else { return }
                    let startX = CTLineGetOffsetForStringIndex(line, subRange.location, nil)
                    let endX   = CTLineGetOffsetForStringIndex(line, subRange.location + subRange.length, nil)
                    let rect = CGRect(x: frameOrigin.x + origin.x + min(startX, endX),
                                      y: frameOrigin.y + origin.y - descent,
                                      width: abs(endX - startX),
                                      height: ascent + descent)
                    ctx.setFillColor(box.cgColor)
                    ctx.fill(rect)
                }
            }
            ctx.restoreGState()
        } }

        drawFrame(frame, of: attrStr, in: ctx)
        drawFigureImages(in: frame, lines: lines, origins: origins, attrStr: attrStr, ctx: ctx)
    }

    /// Draws each figure image whose place `frame` reserves (#1516): a run carrying
    /// ``figureImageAttrKey`` is one object-replacement character sized by its run delegate, and
    /// the image is drawn standing on that run's baseline, at the run's offset in its line.
    ///
    /// A line's origin is relative to the origin of the frame path's bounding box, which is added
    /// here; a PDF context's origin is bottom-left and draws an image upright, so no flip.
    ///
    /// Tagged (L60), each image is the content of the figure its character belongs to.
    private func drawFigureImages(in frame: CTFrame, lines: [CTLine], origins: [CGPoint],
                                  attrStr: NSAttributedString, ctx: CGContext) {
        let frameOrigin = CTFrameGetPath(frame).boundingBoxOfPath.origin
        for (i, line) in lines.enumerated() {
            let lineRange = CTLineGetStringRange(line)
            let nsLineRange = NSRange(location: lineRange.location, length: lineRange.length)
            guard lineRange.length > 0, NSMaxRange(nsLineRange) <= attrStr.length else { continue }
            attrStr.enumerateAttribute(Self.figureImageAttrKey, in: nsLineRange, options: []) { value, subRange, _ in
                guard let box = value as? FigureImageBox else { return }
                let x = CTLineGetOffsetForStringIndex(line, subRange.location, nil)
                let figure = attrStr.attribute(Self.tagKey, at: subRange.location, effectiveRange: nil) as? PDFTag
                drawContent(of: figure, in: ctx) {
                    ctx.draw(box.image, in: CGRect(x: frameOrigin.x + origins[i].x + x,
                                                   y: frameOrigin.y + origins[i].y,
                                                   width: box.size.width, height: box.size.height))
                }
            }
        }
    }

    // MARK: - Text Drawing

    private func draw(_ attrStr: NSAttributedString, in ctx: CGContext, rect: CGRect) {
        guard attrStr.length > 0, rect.height > 0, rect.width > 0 else { return }
        let framesetter = CTFramesetterCreateWithAttributedString(attrStr)
        let path = CGPath(rect: rect, transform: nil)
        drawFrame(CTFramesetterCreateFrame(framesetter, CFRangeMake(0, 0), path, nil), of: attrStr, in: ctx)
    }

    /// Draws `frame`, laid out from `string`, through the export's tags and links (L60), or as `CTFrameDraw` draws it
    /// outside an export.
    private func drawFrame(_ frame: CTFrame, of string: NSAttributedString, in ctx: CGContext) {
        if let tags { tags.draw(frame, of: string) } else { CTFrameDraw(frame, ctx) }
    }

    /// Draws `draw`'s image as the content of the element `tag` (L60).
    private func drawContent(of tag: PDFTag?, in ctx: CGContext, _ draw: () -> Void) {
        if let tags { tags.drawContent(of: tag, draw) } else { draw() }
    }

    /// Draws what `draw` draws as an artifact (L60): a rule, a tint, a bar, no part of the content.
    private func drawArtifact(in ctx: CGContext, _ draw: () -> Void) {
        if let tags { tags.drawArtifact(draw) } else { draw() }
    }

    // MARK: - Composing the tags (L60)

    /// `string`, each range of which that carries no element given `tag`: the element's own text, beside the elements
    /// composed inside it. `nil` leaves the string as it is.
    private func tagged(_ string: NSAttributedString, _ tag: PDFTag?) -> NSAttributedString {
        guard let tag, string.length > 0 else { return string }
        let result = NSMutableAttributedString(attributedString: string)
        result.enumerateAttribute(Self.tagKey, in: NSRange(location: 0, length: result.length)) { value, range, _ in
            if value == nil { result.addAttribute(Self.tagKey, value: tag, range: range) }
        }
        return result
    }

    /// What `build` composes with `tag` as the element the elements it makes are put under.
    private func within(_ tag: PDFTag, _ build: () -> NSAttributedString) -> NSAttributedString {
        let outside = tagParent
        tagParent = tag
        defer { tagParent = outside }
        return build()
    }

    /// What `build` composes, as an element of `kind` under `parent` (the element being composed in, by default): the
    /// ranges that carry no element are the new one's.
    private func element(_ kind: PDFTag.Kind, in parent: PDFTag? = nil, alternativeText: String? = nil,
                         _ build: () -> NSAttributedString) -> NSAttributedString {
        let tag = PDFTag(kind, in: parent ?? tagParent, alternativeText: alternativeText)
        return tagged(within(tag, build), tag)
    }

    /// What `build` composes inside a new element of `kind` that holds elements and no text of its own: a section, a
    /// list, a table, a row. The ranges that carry no element stay artifacts, as the bars between a row's cells are.
    private func container(_ kind: PDFTag.Kind, _ build: () -> NSAttributedString) -> NSAttributedString {
        within(PDFTag(kind, in: tagParent), build)
    }

    /// Where a cross-reference to `target` in the document being drawn leads in the PDF (L68): the cited document's
    /// heading, a note's first line, or an address off the file; `nil` where it leads nowhere the PDF holds.
    private func crossReferenceLink(_ target: String) -> PDFLink? {
        guard let citing = citingDocument,
              let destination = crossReferences.destination(of: target, inDocumentOf: citing.volumeId,
                                                            citing.documentId) else { return nil }
        switch destination {
        case .document(let number): return PDFLink(.destination(Self.documentDestination(number)))
        case .note(let number, let key): return PDFLink(.destination(Self.noteDestination(number, key)))
        case .indexEntry: return nil
        case .web(let url): return PDFLink(.url(url))
        }
    }

    /// `string` as a link to `link`'s target: a link element under the element being composed in, every range of it
    /// carrying the target.
    private func linked(_ string: NSAttributedString, to link: PDFLink) -> NSAttributedString {
        let result = NSMutableAttributedString(attributedString: tagged(string, PDFTag(.link, in: tagParent)))
        result.addAttribute(Self.linkKey, value: link, range: NSRange(location: 0, length: result.length))
        return result
    }

    /// `string` with each stretch of it between `separator`s a paragraph of the tree under the element being composed
    /// in; the separators are no paragraph's. A range that already carries an element keeps it.
    private func paragraphs(_ string: NSAttributedString, between separator: String) -> NSAttributedString {
        let result = NSMutableAttributedString(attributedString: string)
        let text = string.string as NSString
        var start = 0
        while start < text.length {
            let found = text.range(of: separator, options: [], range: NSRange(location: start, length: text.length - start))
            let end = found.location == NSNotFound ? text.length : found.location
            if end > start {
                let piece = NSRange(location: start, length: end - start)
                if !text.substring(with: piece).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    let tag = PDFTag(.paragraph, in: tagParent)
                    result.enumerateAttribute(Self.tagKey, in: piece) { value, range, _ in
                        if value == nil { result.addAttribute(Self.tagKey, value: tag, range: range) }
                    }
                }
            }
            guard found.location != NSNotFound else { break }
            start = NSMaxRange(found)
        }
        return result
    }

    private func measureHeight(_ attrStr: NSAttributedString, width: CGFloat) -> CGFloat {
        guard attrStr.length > 0 else { return 0 }
        let framesetter = CTFramesetterCreateWithAttributedString(attrStr)
        let constraint = CGSize(width: width, height: CGFloat.greatestFiniteMagnitude)
        let size = CTFramesetterSuggestFrameSizeWithConstraints(
            framesetter, CFRangeMake(0, 0), nil, constraint, nil)
        return ceil(size.height) + 4
    }

    /// Builds an `NSAttributedString` converting `_text_` patterns to italic runs.
    /// Non-italic spans use the specified font weight and gray level.
    ///
    /// - Parameters:
    ///   - text: Raw text, may contain `_span_` markers.
    ///   - fontSize: Point size for non-italic runs.
    ///   - gray: Grayscale level (0 = black, 1 = white) for all runs.
    ///   - bold: When `true`, non-italic runs use the bold font face.
    private func noteAttributedString(_ text: String, fontSize: CGFloat,
                                       gray: CGFloat = 0.2,
                                       bold: Bool = false) -> NSAttributedString {
        let result = NSMutableAttributedString()
        let ns = text as NSString
        guard let regex = try? NSRegularExpression(pattern: "_([^_\\n]+)_") else {
            return NSAttributedString(string: text,
                                      attributes: makeStyledAttrs(fontSize: fontSize,
                                                                   bold: bold, gray: gray))
        }
        var lastEnd = 0
        for match in regex.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
            let beforeRange = NSRange(location: lastEnd, length: match.range.location - lastEnd)
            if beforeRange.length > 0 {
                result.append(NSAttributedString(
                    string: ns.substring(with: beforeRange),
                    attributes: makeStyledAttrs(fontSize: fontSize, bold: bold, gray: gray)))
            }
            let g1 = match.range(at: 1)
            if g1.location != NSNotFound, g1.length > 0 {
                result.append(NSAttributedString(
                    string: ns.substring(with: g1),
                    attributes: makeStyledAttrs(fontSize: fontSize, bold: bold,
                                                italic: true, gray: gray)))
            }
            lastEnd = match.range.upperBound
        }
        if lastEnd < ns.length {
            result.append(NSAttributedString(
                string: ns.substring(from: lastEnd),
                attributes: makeStyledAttrs(fontSize: fontSize, bold: bold, gray: gray)))
        }
        return result
    }

    /// Builds an `NSAttributedString` for a rich-text prose block (the spans the resolver decoded
    /// from its RTF, or from a legacy Phase 3b JSON blob the shared decoder recovers rather than
    /// dropping). Bold/italic/underline/colour spans map to font-face,
    /// underline, and foreground-colour attributes; paragraphs are separated by a blank line.
    /// A linked span renders underlined with the URL appended as small gray text in
    /// parentheses — the v1.14 no-annotation tradeoff (bare CoreText frame drawing has no
    /// link boxes; HTML/DOCX carry the real hyperlink), applied inline for prose. The
    /// decoder splits one user-applied link into multiple consecutive spans wherever any
    /// other inline attribute changes inside the linked range (a bolded word, a colour),
    /// so the parenthetical is emitted once per *run* of consecutive spans sharing the
    /// same `linkURL` — after the run's last span — never once per span (v1.18); the
    /// self-describing-link suppression compares the URL against the whole run's text.
    ///
    /// Tagged (L60), each paragraph is a paragraph of the tree and each run of spans sharing a link, its parenthetical
    /// with it, a link to the address inside it: the words a reader follows, the address paper shows.
    private func proseAttributedString(_ paragraphs: [[ProseFormattedSpan]],
                                       fontSize: CGFloat = 11) -> NSAttributedString {
        let result = NSMutableAttributedString()
        for (index, paragraph) in paragraphs.enumerated() {
            if index > 0 {
                result.append(NSAttributedString(string: "\n\n",
                                                 attributes: makeAttrs(fontSize: fontSize, bold: false)))
            }
            let tag = PDFTag(.paragraph, in: tagParent)
            /// The link of the current run of spans, made at its first span (L60).
            var link: (tag: PDFTag, target: PDFLink?)?
            /// Text accumulated across the current run of consecutive spans sharing one
            /// `linkURL` — the unit the visible-URL parenthetical is emitted for.
            var linkRunText = ""
            for (spanIndex, span) in paragraph.enumerated() {
                var attrs = makeStyledAttrs(fontSize: fontSize, bold: span.bold,
                                            italic: span.italic, gray: 0)
                if span.underline || span.linkURL != nil {
                    attrs[NSAttributedString.Key(kCTUnderlineStyleAttributeName as String)] =
                        CTUnderlineStyle.single.rawValue as CFNumber
                }
                if let hex = span.colorHex, let color = Self.cgColor(fromHex: hex) {
                    attrs[NSAttributedString.Key(kCTForegroundColorAttributeName as String)] = color
                }
                if let url = span.linkURL, !url.isEmpty {
                    let run: (tag: PDFTag, target: PDFLink?)
                    if let open = link {
                        run = open
                    } else {
                        run = (tag: PDFTag(.link, in: tag), target: URL(string: url).map { PDFLink(.url($0)) })
                    }
                    link = run
                    attrs[Self.tagKey] = run.tag
                    attrs[Self.linkKey] = run.target
                } else {
                    attrs[Self.tagKey] = tag
                }
                result.append(NSAttributedString(string: span.text, attributes: attrs))
                if let url = span.linkURL, !url.isEmpty {
                    linkRunText += span.text
                    let nextURL = spanIndex + 1 < paragraph.count
                        ? paragraph[spanIndex + 1].linkURL : nil
                    if nextURL != url {
                        // Last span of this link run — emit the parenthetical once,
                        // unless the linked text IS the URL (self-describing link).
                        if url != linkRunText.trimmingCharacters(in: .whitespacesAndNewlines) {
                            var parenthetical = makeAttrs(fontSize: 8, bold: false, gray: 0.45)
                            parenthetical[Self.tagKey] = link?.tag
                            parenthetical[Self.linkKey] = link?.target
                            result.append(NSAttributedString(string: " (\(url))", attributes: parenthetical))
                        }
                        linkRunText = ""
                        link = nil
                    }
                } else {
                    linkRunText = ""
                }
            }
        }
        return result
    }

    /// Parses an uppercase `RRGGBB` string into an opaque sRGB `CGColor`, or `nil` if malformed.
    private static func cgColor(fromHex hex: String) -> CGColor? {
        guard hex.count == 6, let value = Int(hex, radix: 16) else { return nil }
        let r = CGFloat((value >> 16) & 0xFF) / 255
        let g = CGFloat((value >> 8) & 0xFF) / 255
        let b = CGFloat(value & 0xFF) / 255
        return CGColor(red: r, green: g, blue: b, alpha: 1)
    }

    /// Font + color attributes with optional italic style.
    private func makeStyledAttrs(fontSize: CGFloat, bold: Bool,
                                  italic: Bool = false, gray: CGFloat = 0) -> [NSAttributedString.Key: Any] {
        let fontName: String
        switch (bold, italic) {
        case (true,  true):  fontName = "Helvetica-BoldOblique"
        case (true,  false): fontName = "Helvetica-Bold"
        case (false, true):  fontName = "Helvetica-Oblique"
        case (false, false): fontName = "Helvetica"
        }
        let font: CTFont
        if let cgFont = CGFont(fontName as CFString) {
            font = CTFontCreateWithGraphicsFont(cgFont, fontSize, nil, nil)
        } else {
            font = CTFontCreateWithName("Helvetica" as CFString, fontSize, nil)
        }
        return [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): CGColor(gray: gray, alpha: 1)
        ]
    }


    private func makeAttrs(fontSize: CGFloat, bold: Bool, gray: CGFloat = 0) -> [NSAttributedString.Key: Any] {
        let fontName = bold ? "Helvetica-Bold" : "Helvetica"
        let font: CTFont
        if let cgFont = CGFont(fontName as CFString) {
            font = CTFontCreateWithGraphicsFont(cgFont, fontSize, nil, nil)
        } else {
            font = CTFontCreateWithName("Helvetica" as CFString, fontSize, nil)
        }
        return [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): CGColor(gray: gray, alpha: 1)
        ]
    }

    /// A rule across the text column: an artifact (L60).
    private func drawHRule(ctx: CGContext, y: CGFloat, gray: CGFloat, thickness: CGFloat) {
        let M = page.margin, W = page.width
        drawArtifact(in: ctx) {
            ctx.setStrokeColor(CGColor(gray: gray, alpha: 1))
            ctx.setLineWidth(thickness)
            ctx.move(to: CGPoint(x: M, y: y))
            ctx.addLine(to: CGPoint(x: W - M, y: y))
            ctx.strokePath()
        }
    }

    /// The page's number at its foot. It carries no element, so it is drawn as an artifact (L60).
    private func drawPageNumber(ctx: CGContext, number: Int) {
        let W = page.width, M = page.margin
        draw(NSAttributedString(string: "\(number)", attributes: makeAttrs(fontSize: 10, bold: false, gray: 0.5)),
             in: ctx, rect: CGRect(x: W / 2 - 20, y: M / 2 - 8, width: 40, height: 14))
    }
}

// MARK: - PDFTag (L60)

/// One element of the collection PDF's structure tree (L60; the Collections design's candidate 12): what it is, the
/// element it is in, and what a reader is told of it beyond its text.
///
/// `PDFCollectionExporter` makes the elements as it composes what it draws: each range of drawn text carries the
/// innermost one under ``PDFCollectionExporter/tagKey``, and an image is drawn as its figure's content.
/// ``PDFStructureTagWriter`` writes an element the first time anything of it is drawn, after its parent, so the
/// tree's order is the order the pages are read in.
///
/// Version history:
///   1.0 — L60: initial implementation
final class PDFTag {

    /// The language the document's element names: English, as the web page's `lang`. The volumes are in English, and
    /// so are the export's own words.
    static let documentLanguage = "en"

    /// The structure types the export uses, the PDF standard's.
    enum Kind: Equatable {
        /// The document's element, the tree's root.
        case document
        /// A document of the collection, a block, an attachment, the method appendix.
        case section
        /// A headnote, a summary, a research note, an editorial note: paragraphs that go together.
        case division
        /// A heading at its level, the collection's title being 1.
        case heading(Int)
        /// A paragraph: a line of the front matter, of a document, of its text.
        case paragraph
        /// The contents list, or a list inside it.
        case contents
        /// One of its rows.
        case contentsItem
        /// A link: its text, and its annotation.
        case link
        /// A list: a volume's, or a block's rows.
        case list
        /// One item of a list.
        case listItem
        /// An item's label, or a footnote's number.
        case label
        /// An item's text.
        case listBody
        /// A table.
        case table
        /// One row of a table.
        case tableRow
        /// A cell of a table's header.
        case tableHeaderCell
        /// A cell of a table's rows.
        case tableDataCell
        /// A table's, a list's or a figure's caption.
        case caption
        /// A figure: an image, the word cloud.
        case figure
        /// A footnote.
        case note
        /// An excerpt.
        case blockQuote

        /// The structure type Core Graphics writes for it. A heading past level 6, which the plan's rule reaches under a
        /// title in a section of the third level, is written at 6, the deepest the standard names.
        var tagType: CGPDFTagType {
            switch self {
            case .document: return .document
            case .section: return .section
            case .division: return .div
            case .heading(let level):
                switch min(max(level, 1), 6) {
                case 1: return .header1
                case 2: return .header2
                case 3: return .header3
                case 4: return .header4
                case 5: return .header5
                default: return .header6
                }
            case .paragraph: return .paragraph
            case .contents: return .TOC
            case .contentsItem: return .TOCI
            case .link: return .link
            case .list: return .list
            case .listItem: return .listItem
            case .label: return .label
            case .listBody: return .listBody
            case .table: return .table
            case .tableRow: return .tableRow
            case .tableHeaderCell: return .tableHeaderCell
            case .tableDataCell: return .tableDataCell
            case .caption: return .caption
            case .figure: return .figure
            case .note: return .note
            case .blockQuote: return .blockQuote
            }
        }
    }

    /// What the element is.
    let kind: Kind
    /// The element it is in; `nil` for the root.
    let parent: PDFTag?
    /// Its title (`/T`): a document's region, named by its short citation where the volume's heading leads (J16, L121).
    let title: String?
    /// Its alternative text: a figure's. Set once the figure's head is composed.
    var alternativeText: String?
    /// Its language: the root's.
    let language: String?

    /// Creates an element of `kind` in `parent`.
    init(_ kind: Kind, in parent: PDFTag?, title: String? = nil, alternativeText: String? = nil, language: String? = nil) {
        self.kind = kind
        self.parent = parent
        self.title = title
        self.alternativeText = alternativeText
        self.language = language
    }
}

// MARK: - PDFLink (L60)

/// Where a linked range of the collection PDF's text leads (L60): the value of ``PDFCollectionExporter/linkKey``. A
/// class, so that the ranges of one link carry one value.
///
/// Version history:
///   1.0 — L60: initial implementation
final class PDFLink {

    /// A link's target.
    enum Target {
        /// A page on the web: history.state.gov, an archive's catalogue, a prose link's address.
        case url(URL)
        /// A place in the PDF by name: a document's heading (``PDFCollectionExporter/documentDestination(_:)``).
        case destination(String)
    }

    /// Where it leads.
    let target: Target

    /// Creates a link to `target`.
    init(_ target: Target) { self.target = target }
}

// MARK: - PDFTagWriter (L60)

/// Draws the collection PDF's text, images and artifacts, and writes its links (L60). This one, for iOS and macOS
/// before 27, draws as the PDF was drawn before L60 and writes each link's annotation; ``PDFStructureTagWriter``, on
/// 27, also writes the structure tree.
///
/// Version history:
///   1.0 — L60: initial implementation
class PDFTagWriter {

    /// The PDF context drawn into.
    let context: CGContext

    /// Creates a writer for `context` that writes no tags.
    init(context: CGContext) { self.context = context }

    /// The writer for `context`: on iOS and macOS 27 the structure tree's, its root `root`'s element, else this one.
    static func make(context: CGContext, root: PDFTag) -> PDFTagWriter {
        if #available(iOS 27.0, macOS 27.0, *) { return PDFStructureTagWriter(context: context, root: root) }
        return PDFTagWriter(context: context)
    }

    /// Whether the writer writes the structure tree.
    var writesTags: Bool { false }

    /// Draws `frame`, laid out from `string`, as `CTFrameDraw` draws it, then its linked ranges' annotations.
    func draw(_ frame: CTFrame, of string: NSAttributedString) {
        CTFrameDraw(frame, context)
        addLinks(in: frame, of: string)
    }

    /// Draws `draw`'s image as the content of the element `tag`.
    func drawContent(of tag: PDFTag?, _ draw: () -> Void) { draw() }

    /// Draws what `draw` draws as an artifact.
    func drawArtifact(_ draw: () -> Void) { draw() }

    /// Writes the annotation `make` writes, inside the link element `tag` where the tree is written.
    func annotate(_ tag: PDFTag?, _ make: () -> Void) { make() }

    /// Names `point` on the page being drawn as the place `name` leads to.
    func addDestination(_ name: String, at point: CGPoint) {
        context.addDestination(name as CFString, at: point)
    }

    /// An annotation for each line of each linked range of `frame` (``PDFCollectionExporter/linkKey``), over the line's
    /// words: a URL's, or a destination's. And, since L68, a destination at the top of the line each character that
    /// names one is drawn on (``PDFCollectionExporter/destinationKey``): a note a reference leads to.
    final func addLinks(in frame: CTFrame, of string: NSAttributedString) {
        guard let lines = CTFrameGetLines(frame) as? [CTLine], !lines.isEmpty else { return }
        var origins = [CGPoint](repeating: .zero, count: lines.count)
        CTFrameGetLineOrigins(frame, CFRangeMake(0, 0), &origins)
        let base = CTFrameGetPath(frame).boundingBoxOfPath.origin
        for (line, origin) in zip(lines, origins) {
            let range = CTLineGetStringRange(line)
            let lineRange = NSRange(location: range.location, length: range.length)
            guard lineRange.length > 0, NSMaxRange(lineRange) <= string.length else { continue }
            var ascent: CGFloat = 0, descent: CGFloat = 0, leading: CGFloat = 0
            _ = CTLineGetTypographicBounds(line, &ascent, &descent, &leading)
            string.enumerateAttribute(PDFCollectionExporter.destinationKey, in: lineRange) { value, _, _ in
                guard let name = value as? String else { return }
                addDestination(name, at: CGPoint(x: base.x + origin.x, y: base.y + origin.y + ascent))
            }
            string.enumerateAttribute(PDFCollectionExporter.linkKey, in: lineRange) { value, linked, _ in
                guard let link = value as? PDFLink else { return }
                // The words alone: a line's break, or the space a wrapped line ends in, is no part of the link's box.
                let text = (string.string as NSString).substring(with: linked)
                let trimmed = text.replacingOccurrences(of: "\\s+$", with: "", options: .regularExpression)
                guard !trimmed.isEmpty else { return }
                let start = CTLineGetOffsetForStringIndex(line, linked.location, nil)
                let end = CTLineGetOffsetForStringIndex(line, linked.location + (trimmed as NSString).length, nil)
                guard end > start else { return }
                let box = CGRect(x: base.x + origin.x + start, y: base.y + origin.y - descent,
                                 width: end - start, height: ascent + descent)
                let tag = string.attribute(PDFCollectionExporter.tagKey, at: linked.location, effectiveRange: nil) as? PDFTag
                annotate(tag) {
                    switch link.target {
                    case .url(let url): context.setURL(url as CFURL, for: box)
                    case .destination(let name): context.setDestination(name as CFString, for: box)
                    }
                }
            }
        }
    }
}

// MARK: - PDFStructureTagWriter (L60)

/// The collection PDF's tags, written through Core Graphics' structure-tree API of iOS and macOS 27 (L60).
///
/// - **An element is written the first time anything of it is drawn**, after its parent, so the tree's order is the
///   order the pages are read in, and one element holds what it draws on every page it crosses: a paragraph that runs
///   over a page break is one paragraph.
/// - **Text is drawn a line at a time** (`CTLineDraw` at the line's origin, as `CTFrameDraw` draws it), each line inside
///   the marked-content sequence of the element its words belong to, one sequence for the lines of one element. A line
///   that holds several elements — a table's row of cells, a list item's label and body, a link inside a paragraph — is
///   drawn a part at a time, each part a line of its own (`CTLineCreateWithAttributedString`) set where the whole line
///   draws its first glyph (``glyphX(in:at:)``), so its glyphs stand where the whole line's would, a kern across the
///   part's edge included, and an underline is drawn as the line draws it. A line
///   whose runs do not follow the string's order, right to left, is drawn whole, as its first element's.
/// - **What carries no element is an artifact**, written as no part of the tree: page numbers, the space between
///   paragraphs, a table's bars, rules and highlights' tints.
/// - **A link's annotation is inside its link element**, by object reference, so a screen reader follows it: in PDFKit
///   on macOS 27.2 a press of a contents row's link through the accessibility tree opened its document's page, where a
///   link written with the push-and-pop API of iOS 13 (`CGPDFContextBeginTag`) did nothing, its annotation outside the
///   tree.
///
/// Version history:
///   1.0 — L60: initial implementation
@available(iOS 27.0, macOS 27.0, *)
final class PDFStructureTagWriter: PDFTagWriter {

    /// Each element written, by its tag, with the tag, which the entry keeps alive while its identifier is the key.
    private var elements: [ObjectIdentifier: (tag: PDFTag, element: CGPDFStructureElement)] = [:]
    /// Whether a marked-content sequence is open.
    private var isOpen = false
    /// The open sequence's element, or `nil` for an artifact.
    private var openTag: PDFTag?

    /// Creates the writer for `context`, the tree's root `root`'s element.
    init(context: CGContext, root: PDFTag) {
        super.init(context: context)
        _ = element(for: root)
    }

    override var writesTags: Bool { true }

    /// The element written for `tag`, written now under its parent's, or at the tree's root, if it is not yet.
    private func element(for tag: PDFTag) -> CGPDFStructureElement {
        if let written = elements[ObjectIdentifier(tag)] { return written.element }
        let element = CGPDFStructureElement(tagType: tag.kind.tagType, attributes: .init(
            title: tag.title, language: tag.language.map { Locale.Language(identifier: $0) },
            alternativeText: tag.alternativeText))
        elements[ObjectIdentifier(tag)] = (tag, element)
        if let parent = tag.parent {
            _ = self.element(for: parent).addChild(element)
        } else {
            _ = context.addStructureTreeRootChild(element)
        }
        return element
    }

    /// Opens the marked-content sequence of `tag`, an artifact's for `nil`, unless it is the one open; another open
    /// one is closed first, since sequences of the tree do not nest.
    private func open(_ tag: PDFTag?) {
        if isOpen, openTag === tag { return }
        close()
        if let tag {
            let element = self.element(for: tag)
            guard let item = context.beginMarkedContentSequence(tag.kind.tagType) else { return }
            _ = element.addMarkedContentItem(item)
        } else {
            context.beginNonStructuralMarkedContentSequence(.artifact)
        }
        isOpen = true
        openTag = tag
    }

    /// Closes the open marked-content sequence, if one is.
    private func close() {
        guard isOpen else { return }
        context.endMarkedContentSequence()
        isOpen = false
        openTag = nil
    }

    override func draw(_ frame: CTFrame, of string: NSAttributedString) {
        guard let lines = CTFrameGetLines(frame) as? [CTLine], !lines.isEmpty else { return }
        var origins = [CGPoint](repeating: .zero, count: lines.count)
        CTFrameGetLineOrigins(frame, CFRangeMake(0, 0), &origins)
        let base = CTFrameGetPath(frame).boundingBoxOfPath.origin
        for (line, origin) in zip(lines, origins) {
            let position = CGPoint(x: base.x + origin.x, y: base.y + origin.y)
            let parts = Self.parts(of: line, in: string)
            guard !parts.isEmpty else { continue }
            if parts.count == 1 {
                open(parts[0].tag)
                context.textMatrix = .identity
                context.textPosition = position
                CTLineDraw(line, context)
            } else {
                for part in parts {
                    open(part.tag)
                    let piece = CTLineCreateWithAttributedString(string.attributedSubstring(from: part.range))
                    context.textMatrix = .identity
                    // At the whole line's own place for the part's first glyph, kerning and all: a caret's offset for
                    // the index leaves out a kern across the part's edge ("1. " then "The", a space before a "T").
                    context.textPosition = CGPoint(
                        x: position.x + Self.glyphX(in: line, at: part.range.location) - Self.glyphX(in: piece, at: 0),
                        y: position.y)
                    CTLineDraw(piece, context)
                }
            }
        }
        close()
        addLinks(in: frame, of: string)
    }

    override func drawContent(of tag: PDFTag?, _ draw: () -> Void) {
        open(tag)
        draw()
        close()
    }

    override func drawArtifact(_ draw: () -> Void) {
        open(nil)
        draw()
        close()
    }

    override func annotate(_ tag: PDFTag?, _ make: () -> Void) {
        close()
        guard let tag, let item = context.beginObjectReference() else {
            make()
            return
        }
        make()
        context.endObjectReference()
        _ = element(for: tag).addMarkedContentItem(item)
    }

    /// Where `line` draws the first glyph of the run that holds the character at `index`, from the line's origin:
    /// kerning and all, which a caret's offset for the index is not. A part of a line begins at a run's first character.
    static func glyphX(in line: CTLine, at index: Int) -> CGFloat {
        for run in CTLineGetGlyphRuns(line) as? [CTRun] ?? [] {
            let range = CTRunGetStringRange(run)
            guard index >= range.location, index < range.location + range.length, CTRunGetGlyphCount(run) > 0 else { continue }
            var position = CGPoint.zero
            CTRunGetPositions(run, CFRangeMake(0, 1), &position)
            return position.x
        }
        return CTLineGetOffsetForStringIndex(line, index, nil)
    }

    /// The parts of `line` by the element each belongs to, in order: each part's element and its range in `string`.
    /// A run of spaces or a line's break goes with the part before it, or after it where it opens the line, so a line
    /// of one element's words is one part; a line of spaces alone is an artifact. Empty for a line with no text. A line
    /// whose runs do not follow the string's order (a right-to-left run) is one part, its first element's.
    static func parts(of line: CTLine, in string: NSAttributedString) -> [(tag: PDFTag?, range: NSRange)] {
        guard let runs = CTLineGetGlyphRuns(line) as? [CTRun] else { return [] }
        let text = string.string as NSString
        var parts: [(tag: PDFTag?, range: NSRange)] = []
        var leading: NSRange?
        var inOrder = true
        for run in runs {
            let found = CTRunGetStringRange(run)
            let range = NSRange(location: found.location, length: found.length)
            guard range.length > 0, NSMaxRange(range) <= text.length else { continue }
            if CTRunGetStatus(run).contains(.rightToLeft) { inOrder = false }
            let tag = string.attribute(PDFCollectionExporter.tagKey, at: range.location, effectiveRange: nil) as? PDFTag
            let blank = text.substring(with: range).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            if let last = parts.last {
                if NSMaxRange(last.range) != range.location { inOrder = false }
                if blank || last.tag === tag {
                    parts[parts.count - 1].range = NSUnionRange(last.range, range)
                    continue
                }
                parts.append((tag, range))
            } else if blank {
                leading = leading.map { NSUnionRange($0, range) } ?? range
            } else {
                parts.append((tag, leading.map { NSUnionRange($0, range) } ?? range))
                leading = nil
            }
        }
        if parts.isEmpty, let leading { return [(nil, leading)] }
        guard !inOrder, let first = parts.first else { return parts }
        return [(first.tag, parts.dropFirst().reduce(first.range) { NSUnionRange($0, $1.range) })]
    }
}
