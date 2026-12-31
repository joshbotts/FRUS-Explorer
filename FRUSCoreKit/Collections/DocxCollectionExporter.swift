// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - DocxCollectionExporter

/// Exports a collection's metadata and documents to a `.docx` (Office Open XML) file.
///
/// Produces a well-formed ZIP archive that opens in Word, Pages, and LibreOffice.
/// No external dependencies are required: a minimal stored-mode ZIP writer is
/// included inline (see `// MARK: - ZIP Writer`).
///
/// ## Document structure
///   - Cover page: collection title (Heading1), optional collection note, export
///     date + document/volume counts, and the contents list: the plan's rows, each linked to its entry
///   - One section per document (Heading2): history.state.gov URL, body content
///     (rich when `renderModel` is available, flat-text fallback otherwise),
///     optional research-note callout
///
/// ## ZIP contents
/// ```
/// [Content_Types].xml
/// _rels/.rels
/// word/document.xml
/// word/styles.xml
/// word/_rels/document.xml.rels
/// word/footnotes.xml
/// ```
///
/// Version history:
///   1.0 — Session 82: initial implementation; plain-text bodies, cover page, TOC,
///          research notes; stored-mode ZIP writer; five Open XML parts
///   1.1 — Session 83: rich rendering via FRUSDocumentRenderModel (bold, italic,
///          small caps, underline, strikethrough, datelines, footnotes, tables,
///          list items, attachments); word/footnotes.xml added; cover page gains
///          export date and document/volume count; TOC replaced with Word field-code
///          TOC; new styles: Heading3, Dateline, AttachmentHeading, FootnoteText,
///          DefaultParagraphFont, FootnoteReference
///   1.2 — Session 128: `markdownItalicRuns(_:styleId:)` converts `_text_` patterns
///          to inline italic Word runs; applied to citation headings, collection note,
///          and research note paragraphs; `options: CollectionExportOptions` controls ToC
///          label style; `noteTexts: [String]` and `includeDocumentBody` respected per entry
///   1.3 — Future (unnumbered): inline highlight annotation. When
///          `options.applyHighlights` is set and `doc.highlights` is non-empty, a
///          `HighlightPaintTracker` is threaded through the body render-node walk
///          (`renderModelToDocxParagraphs` → `blockNodeToDocxXML` →
///          `inlineRunsXML`/`inlineNodeRunXML`); highlighted leaf text
///          (`plainText`/`formulaText`/`lineBreak`) is split into separate `<w:r>`
///          runs at highlight boundaries with `<w:highlight w:val="...">` applied
///          via `runsXML(for:props:tracker:)`. Footnote rendering always passes
///          `tracker: nil` — footnote bodies are outside the flat-text coordinate
///          space (see `appendFlatText`), so highlight offsets never point into them.
///   1.4 — Collections rework Phase 3 (structure): renders the full composed
///          `[CollectionExportItem]` in authored order. Section headings use a new
///          `SectionHeading` style (outline level 0, so the Word field-code TOC lists
///          them); rich-text prose blocks render via `proseDocxXML`, mapping the shared
///          `CollectionProse` spans to bold/italic/underline/`<w:color>` runs. Per-document
///          rendering is factored into `documentSectionXML`.
///   1.5 — Session 2026-07-02 data-loss fix: `proseDocxXML` no longer silently drops a
///          prose block whose payload predates the RTF storage format — the shared
///          `CollectionProse.paragraphs(fromRTF:)` now decodes legacy Phase 3b JSON
///          `AttributedString` blobs (bold/italic preserved) instead of returning `[]`
///   1.6 — Authoring Phase 4 (publication frame): cover gains subtitle/author paragraphs
///          (`CollectionSubtitle`/`CollectionAuthor` styles) when set; authored headings
///          map level → `SectionHeading`/`SectionHeading2`/`SectionHeading3` with
///          `outlineLvl` 0/1/2 — NOT the built-in `Heading2`/`Heading3`, which document
///          citations and in-document TEI headings already use (mapping authored sections
///          onto them would make sections indistinguishable from citations in Word's ToC);
///          the ToC field's `\o` range is content-driven: it stays `"1-2"` (the exact
///          pre-Phase-4 field) unless an authored level-3 section exists, widening to
///          `"1-3"` only then — because `\o` bounds the `\u` outline-level sweep, an
///          unconditional widening would have pulled every in-document TEI heading and
///          "Summary" label (built-in Heading3, outlineLvl 2) into Word's regenerated
///          ToC even for collections using no Phase 4 feature. Residual tradeoff for
///          three-deep collections: authored level-3 sections and in-document TEI
///          headings share ToC level 3 and are indistinguishable there. Opt-in trailing
///          colophon paragraph (`Colophon` style). The introduction needs no code here —
///          it arrives as the resolver's leading `.prose` item
///   1.7 — Authoring Phase 5: opt-in headnote — a labeled paragraph plus italic-run
///          abstract above the body (`headnoteXML`); a requested headnote with no stored
///          summary renders a placeholder note. Footnote rendering here remained ungated
///          (pre-existing behavior — this exporter never consumed the legacy
///          `footnoteStyle`), so untouched collections export byte-identically
///          (gap since closed — see 1.10)
///   1.8 — Authoring Phase 5 (excerpts): `.excerpt` items render as quote-styled
///          paragraphs (`ExcerptQuote`: indented, italic, left accent border) plus an
///          `ExcerptSource` source-citation paragraph. The two styles join `stylesXML`
///          unconditionally — the same dormant-style precedent as the Phase 4 cover
///          styles; an excerpt-free document.xml is unchanged
///   1.9 — Authoring Phase 5 (overrides + related documents): the highlight and
///          research-note gates honor the document's resolved per-entry override
///          (`doc.x ?? options.x` — nil keeps collection behavior bit-for-bit); a
///          non-empty `relatedDocumentCitations` emits a "See also:" paragraph after
///          the source note (existing `DocURL` style — no new dormant style needed).
///          Footnote rendering remained ungated (the pre-existing gap, unchanged —
///          resolved: owner decision 2026-07-03, see 1.10)
///   1.10 — Footnote gate (owner decision 2026-07-03): the body honours
///          `doc.includeFootnotesOverride ?? options.includeFootnotes`, mirroring the
///          shared HTML renderer's semantics exactly — when the flag is `false` no
///          footnote body is registered in `word/footnotes.xml` and no
///          `<w:footnoteReference>` is emitted; inline markers fall back to plain
///          superscript label runs (HTML likewise keeps its `.fn-marker` buttons while
///          dropping the bodies). The default pair for an untouched collection is
///          `(true, false)`, so untouched collections keep exporting byte-identically;
///          legacy `footnoteStyle` values of `none`/`sourceNoteOnly` now suppress
///          footnotes BY DESIGN (they previously rendered them regardless)
///   1.11 — Authoring Phase 6 (generated apparatus): `.generated` items render as a
///          `SectionHeading` title (so Word's field-code ToC lists the block like a
///          section) plus one `GeneratedRow` paragraph per row (gray small-run secondary
///          text; per-row `<w:ind>` for indent levels). Rows with a URL emit a real
///          `<w:hyperlink r:id>` — `DocxRenderContext` allocates hyperlink relationship
///          ids (rId3+) and `documentRelsXML` emits the `TargetMode="External"`
///          relationships; the `xmlns:r` declaration and the extra relationships appear
///          ONLY when a hyperlink exists, so hyperlink-free exports are byte-identical.
///          The `GeneratedRow` + `Hyperlink` styles join `stylesXML` unconditionally —
///          the established dormant-style precedent (v1.8): document.xml is unchanged
///          for collections without blocks
///   1.12 — Authoring Phase 6 review fix: generated-block row text and secondary text
///          run through the `_…_`-to-italic conversion (`markdownItalicRunXML`, the
///          run-level core factored out of `markdownItalicRuns`) — bibliography and
///          chronology rows carry the citation formatter's `_Foreign Relations…_`
///          series title, which HTML/PDF already render as italics; DOCX printed the
///          literal underscores. Applies inside `<w:hyperlink>` too (each run keeps
///          the `Hyperlink` rStyle)
///   1.13 — Session 2026-07-03 (prose links): a prose span carrying a `.link` attribute
///          (the rich-text editor's Link control, RTF `HYPERLINK` field) emits a real
///          `<w:hyperlink r:id>` + `Hyperlink` rStyle through the same
///          `DocxRenderContext` relationship plumbing as v1.11 rows; link-free prose
///          output is byte-identical to 1.12
///   1.14 — Session 2026-07-03 (AI attribution): every rendered generated summary — a
///          `.summaryOnly` body or a filled headnote — is followed by the shared
///          `CollectionAIAttribution` caption paragraph (existing `DocURL` apparatus
///          style, so styles.xml is unchanged); collections rendering no generated
///          summary export byte-identically to 1.13
///   1.15 — #1392: the "See also:" paragraph takes each citation's closing period off
///          before the "; " join (`CitationPunctuation`) and ends in one, instead of printing
///          "…, Document 3.; …"
///   1.16 — #1371: a list prints its heading (a bold paragraph) and each item's printed label
///          where the bullet was — an unlabelled item keeps its bullet — plus its other children:
///          a salute or closer as its own paragraph, a footnote reference or line break in the
///          item's. None of it is handed the highlight tracker (`listLeadDocx`). A `<pb/>`
///          between items prints nothing, as one inside an item always has.
///   1.17 — #1371 review: a paragraph, heading, dateline, salute, table cell or list item that
///          holds a block prints it (`paragraphsDocx`): the content is split into Word paragraphs
///          around each list, table or `<p>` instead of being printed as runs, whose block arm
///          printed nothing and did not advance the highlight tracker. So a list inside a `<p>`,
///          an item's own `<p>`s and a list nested in an item print in Word, and a highlight
///          after any of them shades the words it was made on. An item's label opens the first
///          paragraph that holds text of its own; a nested list is indented a step further.
///          Content holding no block prints byte-for-byte as before. A footnote body is not
///          split: it still prints as one paragraph of runs, and drops its blocks (#1414).
///   1.18 — #1371 review, round 2: a paragraph a split opens starts on its first word, not on
///          the space whitespace normalisation left before it (`trimmingLeadingSpace(ofFirstRun:)`,
///          applied to the XML after the highlight tracker painted it, so the tracker still counts
///          the space).
///   1.19 — #1373: awaits `WordCloudExporter.collectionCloudImage`, which now waits for the
///          language tagger's warm-up off the main thread
///   1.20 — #1414: a footnote prints every block it holds (`footnoteXML`). Its content goes through
///          `paragraphsDocx` in the footnote story (`DocxStory`), so a paragraph quoted in a note, a
///          list or a table prints — as `FootnoteText` paragraphs and a table inside the note — and
///          the note's own paragraphs are paragraphs of the note instead of running together. A
///          note holding one paragraph and no block prints as before, save that one opening on
///          whitespace prints one space after its number, not two. #1463: the file is named
///          through `CollectionExportNaming`, so an unnamed collection writes `Untitled
///          Collection.docx` rather than a hidden `.docx`
///   1.21 — #1495: a table prints its caption as the paragraph before it (`tableCaptionDocxXML`),
///          italic and kept with the table, `FootnoteText` in a footnote; a footnote in the caption
///          prints its reference
///   1.22 — #1496: a note inside another printed note gets no Word footnote of its own: its marker prints as its
///          superscript label, and its text follows its outer note inside the outer note's entry, so
///          `word/footnotes.xml` holds no `<w:footnoteReference>`. #1498: the file name is cut to fit the file system
///          (`CollectionExportNaming.fileName`)
///   1.23 — #1516: a figure prints its image — embedded as `word/media/figureN.png`, from the device's figure store —
///          with its head in the paragraph above it and its captions in the paragraphs under it, where it printed
///          `[Figure: figure_1162]`; the placeholder stands in for an image that is not on the device, and an embedded
///          video prints its head and a hyperlink to its page. A figure that is an image alone prints as a run, so a
///          mark in a table cell stays in the cell's line. In a footnote an image prints as its placeholder, since
///          `word/footnotes.xml` has no relationships part to name it by (no image in the corpus sits in a note).
///          The fold-in: the space between two inline elements prints, outside the highlight tracker.
///   1.24 — 2026-10-25 (FRUS Explorer Light, S18a): a prose item carries the spans the resolver decoded, which
///          `proseDocxXML` prints as it printed `CollectionProse`'s; the cover's "Exported" date and the colophon's are
///          `CollectionExportMetadata.exportDate`, `nil` being now, in the device's calendar, as before
///   1.25 — 2026-10-25 (FRUS Explorer Light, S18a): moved to FRUSCoreKit, public, with its ZIP writer. The host passes
///          in where figures come from and how the word cloud is drawn (`wordCloud`), which the exporter took from the
///          app's `FigureImageStore.shared` and `WordCloudExporter`: the app's `ExportFormat.makeExporter()` passes both,
///          and an exporter given none draws no cloud. `documentData(metadata:items:options:wordCloud:)` gives the
///          bytes `export` writes, with the cloud as data, for a host that keeps them
///   1.26 — 2026-10-31: a structured summary, in a `.summaryOnly` body or a headnote, prints as its fields
///          (`StructuredSummaryDisplay`), a paragraph each opening with its label in a bold run, where it printed
///          its stored JSON; a `.general` summary prints as before
///   1.27 — L29 (#2000): a document's research notes print by `CollectionExportDocument.includesNotes(options:)`,
///          the rule BibTeX, RIS, the Zotero send and a shared file now carry them by; no change to the package
///   1.28 — L34: the package draws the export's plan (`CollectionExportPlan`). The contents list is the plan's
///          rows, each a link to a bookmark at its entry and no page number, where it was one `TOC` field
///          over the heading styles, whose rows are Word's own from the headings once it is updated (the
///          design's §3.8 and §12; the Word and Pages run, ``contentsXML(_:)``). A footnote prints the volume's number as a custom mark at its
///          call and its note, where Word counted its own (#2001). Each heading's outline level is its level in
///          the collection's outline (J32): a section of level *L* is outline level *L*, so the three section
///          styles move one level down. A document prints its plan's lines in order: a title of the author's
///          leads, the citation a line of its own and *As published:* inside the volume's heading (#1998); the
///          source note once (#1991); the lines above the text kept with it (J16); and nothing for a
///          requested headnote with nothing stored (J10)
///   1.29 — L50: a block's line of coverage, a paragraph under its title in the secondary text's gray small run
///   1.30 — L48: the page. The section names the device's paper, Letter or A4, with one-inch margins, where a
///          paper is chosen (`sectionPropertiesXML`); a footer numbers the pages where the collection asks for page
///          numbers in Word (`word/footer1.xml`, a `PAGE` field, which Pages 14.5 numbered on every page of four
///          test files); and with a new page for each document, each document, and the item after one, begins a
///          page (`withPageBreakBefore`). With none of the three, the package is 1.0's to the byte
///   1.31 — L55 (the Collections design's A12): under the word cloud's drawing, its tables (`cloudTablesXML(_:)`), the
///          terms the image places and the same count's distinctive terms, each a `<w:tbl>` with a header row and the
///          notes that say what was counted and ranked; the drawing's description names the terms it is led by. A
///          cloud with no terms draws the image alone, described as before
///   1.32 — L68 (decision 248's candidate): a cross-reference is a hyperlink where the web page's is a link
///          (`CollectionCrossReferences`): to the bookmark at the cited document's entry, the one its contents row
///          leads to; to a bookmark at the start of a note a reference leads to (`frus_note_N`); or to its page on
///          history.state.gov, through a relationship of `word/document.xml`'s, or, in a note, of
///          `word/_rels/footnotes.xml.rels`, the part written only where a note holds such a link. The text keeps its own
///          look, as the contents rows' links do. A reference that leads nowhere, and an index's entry, which Word holds
///          no place for, print as their words, as before. With no reference, the package is the one before L68. A
///          paragraph or a note that opens on a reference still opens on its first word: the trim of 1.18 reads through
///          the hyperlink to the first run inside it (`trimmingLeadingSpace(ofFirstRun:)`)
///   1.33 — L88 (#2135, R9b's B3): every table names a width and a grid of its columns, which the schema asks of a
///          `w:tbl` and Pages needs: given neither, Pages drew each column at its narrowest. The width is Word's own,
///          `auto`, so Word lays the table out to fit its contents as it did, and the grid sets each column at what
///          that fit comes to (`tableWidthAndGridXML(columnLengths:textWidth:)`), for a volume's own tables
///          (`tableToDocxXML`) and the word cloud's (`cloudTablesXML(_:)`). The layout stays autofit, and no cell names
///          a width
///   1.34 — L94 (D6 of the owner's Mac sitting of 2026-12-03, answer 150): a table that may run past a page
///          (`estimatedLines(ofRows:gridWidths:)` over `longTableLines`) has its heading as its first row, a header row
///          kept with the row after it (`captionRowXML(runs:columns:paragraphProperties:style:)`), where the paragraph
///          before it was kept with the next block, which Pages 16 reads as the whole table: the word cloud's
///          *Distinctive terms* stood alone at the top of a page and its table began on the next. A volume's captioned
///          tables and the cloud's two alike; a shorter table keeps its heading paragraph as before
///   1.35 — L107 (#2077): a page of the volume turning between two blocks of a document prints nothing, as it never has
///          inside a run, a list or a note. Until L107 it was a paragraph holding a page break, so under every choice a
///          document broke where its volume's page had turned, Run on's included, which asks for no break at all.
///          Between two tables it prints an empty paragraph, which keeps them two tables as the break's paragraph did:
///          Word joins two tables with nothing between them (`blocksDocxXML`)
///   1.36 — L112: two tables with nothing between them stay two (L107's finding (b), answer 223): the empty paragraph
///          that 1.35 wrote where a page turned between them now stands between any two tables printed one after the
///          other, in the text and inside a paragraph (`tableSeparator(after:before:story:)`). A table's leading rows
///          that the volume marks as labels (`<row role="label">`, L107's finding (c), answer 224) are header rows,
///          which Word repeats on each page the table runs onto (`w:tblHeader`), kept whole (`w:cantSplit`) and with the
///          row after them (`keptWithNext(_:)`); a label row below an ordinary one is kept whole and with the next, and
///          not repeated
///   1.37 — L173: words of the book's own that a volume's file tags as a source note (`.printedMark`) are a paragraph of
///          the text, where each was a footnote or the *Source:* line
///   1.38 — L191 (#2396): a block of the text that prints nothing makes no paragraph (`paragraphsDocx`'s `printsEmpty`). The
///          call of a source note that the volume prints above its document's heading, and that prints once in the *Source:*
///          line, left an empty paragraph over the heading
///   1.39 — L197 (the owner's answer 982): the words a model set in bold in a plain summary or headnote are a bold run, and
///          none of its marks prints (`summaryRuns(_:isHeadnote:)`)
///   1.40 — L193: the collection's own number over each document, where it numbers them, in a style of its own
///          (*Document Number*), which the file defines only then. The call of a note the volume prints over a heading is at
///          the heading's end, where it stood alone on a line (the owner's answer 1050), and a letter's opening and closing
///          print as the volume's lines (L191's finding 7), each by `CollectionPageText`'s rule, which the PDF reads too
///   1.41 — 2026-12-31 (row L207; the owner's answer 1062): a highlight is the run's shading, in the color that the
///          reader's page makes on white (`HighlightTint.onWhiteHex`), where it was the nearest of the highlighter's
///          sixteen fixed colors: blue was cyan, which is the app's teal more than its blue, and none is a purple or a
///          teal to read black text on. The words over it are in Word's automatic color, a dateline's too, whose style is
///          gray. And the bar beside a quotation takes its highlight's color, as the web page's and the PDF's do, where it
///          was always gray. A quotation made from no highlight, and a package with neither, are as they were to the byte
///   1.42 — L212 (the owner's answer 1112): the collection's own number is in Word's list of headings, at the start of its
///          document's line. It's the first line of the heading under it, where it was a paragraph of its own, or a heading of its
///          own where the volume's heading leads. The page looks as it did, but for two points less under the number
public final class DocxCollectionExporter: CollectionExporter {

    /// Where figure images come from (#1516): the app's store, which `ExportFormat.makeExporter()`
    /// passes, a test's own, or none, which prints each figure's placeholder.
    public var figureImages: any FigureImageSource

    /// How the collection's word cloud is drawn when the options ask for one: the app draws it with
    /// its tokenizer and renderer (`CollectionWordCloud.drawnByTheApp`); `nil` draws none.
    public var wordCloud: CollectionWordCloudDrawing?

    /// The context of the export being built: where a figure registers its image and a video its link (#1516). Set
    /// for the length of `buildDocx`, because the body's render walk is not handed the context.
    private var renderContext: DocxRenderContext?

    /// How many footnote bodies deep the render walk is (#1516): above zero, a figure's image and a video's link
    /// print as text, since `word/footnotes.xml` carries no relationships.
    private var footnoteDepth = 0

    /// How the text being written is drawn, from its document's plan (L34): its headings' levels, the label inside
    /// its first heading, and which notes print. `nil` outside a document's text, which writes as before.
    private var textDrawing: CollectionDocumentPlan.TextDrawing?

    /// Whether the document's first heading is still to be written, so the plan's label goes inside it and no other.
    private var headingLabelPending = false

    /// Where the export's cross-references lead (L68), from its plan; set for the length of `documentBodyXML`.
    private var crossReferences = CollectionCrossReferences()

    /// The contents row of each document by its number in the export (L68): the row whose bookmark sits at the
    /// document's entry, which a reference to the document leads to.
    private var documentRows: [Int: Int] = [:]

    /// The bookmark at the start of each note a reference leads to (L68), by the note: its id, after the contents rows',
    /// and its name. A note printed inside another, which has no Word footnote of its own (#1496), has none, and a
    /// reference to it leads to its document.
    private var noteBookmarks: [CollectionCrossReferences.Note: (id: Int, name: String)] = [:]

    /// The document whose text is being written, and its number in the export (L68): the one a reference in it is read
    /// from, and the one whose notes may carry a bookmark. `nil` outside a document's text.
    private var citingDocument: (volumeId: String, documentId: String, number: Int)?

    /// The width of the text on the body's page, in twentieths of a point (L88): the most a table's grid may take. Set
    /// for the length of `buildDocx`, from the paper the device chose.
    private var tableTextWidth = DocxCollectionExporter.textWidthInTwips(paperSize: nil)

    /// Creates an exporter.
    ///
    /// - Parameters:
    ///   - figureImages: Where figure images come from; none by default.
    ///   - wordCloud: How the word cloud is drawn; none by default.
    public init(figureImages: any FigureImageSource = NoFigureImages(),
                wordCloud: CollectionWordCloudDrawing? = nil) {
        self.figureImages = figureImages
        self.wordCloud = wordCloud
    }

    // MARK: - CollectionExporter

    @MainActor
    public func export(
        metadata: CollectionExportMetadata,
        items: [CollectionExportItem],
        options: CollectionExportOptions
    ) async throws -> URL {
        // #960: the word cloud, from the SAME drawing HTML and PDF make — computed here
        // because the renderer is main-actor. Before this the option was silently
        // ignored: a user who ticked the box got no cloud and nothing said so.
        var cloud: CollectionWordCloud?
        if options.includeWordCloud, let wordCloud {
            cloud = await wordCloud(items.documents.map(\.bodyText), metadata.name)
        }
        let data = buildDocx(collection: metadata, items: items, options: options, cloud: cloud)
        let url = CollectionExportNaming.temporaryFileURL(savedName: metadata.name, suffix: ".docx")
        do {
            try data.write(to: url)
        } catch {
            throw ExportError.writeFailure(underlying: error)
        }
        return url
    }

    /// The Word document `export` writes, as bytes: for a host that keeps them rather than a file in
    /// the temporary directory. The word cloud, when the options ask for one, is `wordCloud` as given.
    ///
    /// - Parameters:
    ///   - metadata: The collection's display snapshot.
    ///   - items: The ordered, pre-resolved items.
    ///   - options: The export's options.
    ///   - wordCloud: The word cloud to draw, or `nil` for none.
    /// - Returns: The `.docx` package.
    public func documentData(metadata: CollectionExportMetadata, items: [CollectionExportItem],
                             options: CollectionExportOptions, wordCloud: CollectionWordCloud? = nil) -> Data {
        buildDocx(collection: metadata, items: items, options: options,
                  cloud: options.includeWordCloud ? wordCloud : nil)
    }

    // MARK: - DOCX Assembly

    private func buildDocx(
        collection: CollectionExportMetadata,
        items: [CollectionExportItem],
        options: CollectionExportOptions,
        cloud: CollectionWordCloud? = nil
    ) -> Data {
        let ctx = DocxRenderContext()
        renderContext = ctx
        footnoteDepth = 0
        tableTextWidth = Self.textWidthInTwips(paperSize: options.paperSize)
        defer { renderContext = nil }
        let decl = "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n"

        // L55: the cloud's drawing, described as the collection's own, and its tables under it.
        let cloudLocale = collection.exportDate?.locale ?? .autoupdatingCurrent
        let bodyXML = documentBodyXML(collection: collection, items: items,
                                       ctx: ctx, options: options,
                                       wordCloudXML: cloud.map { cloud in
                                           Self.cloudDrawingXML(widthPx: cloud.pixelWidth, heightPx: cloud.pixelHeight,
                                                                description: escaped(cloud.imageDescription(locale: cloudLocale)))
                                               + cloudTablesXML(cloud.tables(locale: cloudLocale))
                                       })
        let wNS = "http://schemas.openxmlformats.org/wordprocessingml/2006/main"
        // L48: the footer that numbers the pages, where the collection asks for it.
        let numbersPages = options.pageNumbersInWord
        // The relationships namespace is declared ONLY when something references one — a
        // hyperlink run, the word-cloud image, a figure's image (#1516) or the footer (L48) — so a
        // plain export's document.xml bytes are unchanged from prior builds.
        let rNSAttr = (ctx.hyperlinkURLs.isEmpty && cloud == nil && ctx.figureImages.isEmpty && !numbersPages)
            ? ""
            : " xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\""
        let docXML = "<w:document xmlns:w=\"\(wNS)\"\(rNSAttr)>\n  <w:body>\n\(bodyXML)  </w:body>\n</w:document>"

        var entries: [ZipEntry] = [
            ZipEntry(path: "[Content_Types].xml",
                     data: Data((decl + contentTypesXML(hasWordCloud: cloud != nil || !ctx.figureImages.isEmpty,
                                                        hasFooter: numbersPages)).utf8)),
            ZipEntry(path: "_rels/.rels",
                     data: Data((decl + rootRelsXML()).utf8)),
            ZipEntry(path: "word/_rels/document.xml.rels",
                     data: Data((decl + documentRelsXML(hyperlinkURLs: ctx.hyperlinkURLs,
                                                        hasWordCloud: cloud != nil,
                                                        figureCount: ctx.figureImages.count,
                                                        hasFooter: numbersPages)).utf8)),
            ZipEntry(path: "word/styles.xml",
                     data: Data((decl + stylesXML(numbersDocuments: options.numbersDocuments)).utf8)),
            ZipEntry(path: "word/document.xml",
                     data: Data((decl + docXML).utf8)),
            ZipEntry(path: "word/footnotes.xml",
                     data: Data((decl + footnotesPartXML(ctx.footnoteXMLs,
                                                         declaresRelationships: !ctx.noteHyperlinkURLs.isEmpty)).utf8)),
        ]
        // L68: the notes' links off the file, only where a note holds one, so a package without keeps its parts.
        if !ctx.noteHyperlinkURLs.isEmpty {
            entries.append(ZipEntry(path: "word/_rels/footnotes.xml.rels",
                                    data: Data((decl + footnoteRelsXML(ctx.noteHyperlinkURLs)).utf8)))
        }
        if numbersPages {
            entries.append(ZipEntry(path: "word/\(Self.footerPartName)", data: Data((decl + Self.footerXML()).utf8)))
        }
        if let cloud {
            entries.append(ZipEntry(path: "word/media/wordcloud.png", data: cloud.png))
        }
        // #1516: each figure image the body printed, once, under the name its relationship targets.
        for (index, data) in ctx.figureImages.enumerated() {
            entries.append(ZipEntry(path: "word/\(DocxRenderContext.figureMediaPath(index))", data: data))
        }
        return buildZip(entries)
    }

    // MARK: - Open XML Parts

    /// `[Content_Types].xml`. `hasWordCloud` declares the `png` default, which the word cloud and
    /// every figure image (#1516) are stored under; `hasFooter` the footer that numbers the pages (L48).
    private func contentTypesXML(hasWordCloud: Bool = false, hasFooter: Bool = false) -> String {
        let pfx = "http://schemas.openxmlformats.org/package/2006"
        let oxml = "application/vnd.openxmlformats-officedocument.wordprocessingml"
        let png = hasWordCloud
            ? "\n  <Default Extension=\"png\" ContentType=\"image/png\"/>" : ""
        let footer = hasFooter
            ? "\n  <Override PartName=\"/word/\(Self.footerPartName)\"\n    ContentType=\"\(oxml).footer+xml\"/>" : ""
        return """
        <Types xmlns="\(pfx)/content-types">
          <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
          <Default Extension="xml" ContentType="application/xml"/>\(png)
          <Override PartName="/word/document.xml"
            ContentType="\(oxml).document.main+xml"/>
          <Override PartName="/word/styles.xml"
            ContentType="\(oxml).styles+xml"/>
          <Override PartName="/word/footnotes.xml"
            ContentType="\(oxml).footnotes+xml"/>\(footer)
        </Types>
        """
    }

    private func rootRelsXML() -> String {
        let pfx = "http://schemas.openxmlformats.org/package/2006/relationships"
        let rel = "http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument"
        return """
        <Relationships xmlns="\(pfx)">
          <Relationship Id="rId1" Type="\(rel)" Target="word/document.xml"/>
        </Relationships>
        """
    }

    /// Builds `word/_rels/document.xml.rels`. Beyond the fixed styles/footnotes parts,
    /// one external-hyperlink relationship is emitted per URL collected by the render
    /// context (Phase 6 generated-block rows), ids `rId3`+ in first-use order — matching
    /// the ids `DocxRenderContext.hyperlinkRelId(for:)` handed out during body rendering.
    /// With no hyperlinks the output is byte-identical to the pre-Phase-6 part.
    ///
    /// `figureCount` (#1516): one image relationship per figure image the body printed,
    /// `rIdFigure1`… → `media/figure1.png`…, the ids `DocxRenderContext.figureRelId(for:data:)`
    /// handed out. Non-numeric, for the reason the word cloud's is.
    ///
    /// `hasFooter` (L48): the footer that numbers the pages, ``footerRelationshipId`` →
    /// ``footerPartName``, non-numeric for the same reason.
    private func documentRelsXML(hyperlinkURLs: [String] = [],
                                 hasWordCloud: Bool = false,
                                 figureCount: Int = 0,
                                 hasFooter: Bool = false) -> String {
        let pfx  = "http://schemas.openxmlformats.org/package/2006/relationships"
        let oxml = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
        var rels = """
        <Relationships xmlns="\(pfx)">
          <Relationship Id="rId1" Type="\(oxml)/styles"    Target="styles.xml"/>
          <Relationship Id="rId2" Type="\(oxml)/footnotes" Target="footnotes.xml"/>
        """
        for (index, url) in hyperlinkURLs.enumerated() {
            rels += "\n  <Relationship Id=\"rId\(3 + index)\" Type=\"\(oxml)/hyperlink\" "
                + "Target=\"\(xmlEscaped(url))\" TargetMode=\"External\"/>"
        }
        if hasWordCloud {
            // A non-numeric id on purpose: hyperlink ids are handed out as rId3+ in
            // first-use order during body rendering, so any numeric choice here could
            // collide with a collection that has one more link than the id assumed.
            rels += "\n  <Relationship Id=\"rIdCloud\" Type=\"\(oxml)/image\" "
                + "Target=\"media/wordcloud.png\"/>"
        }
        for index in 0..<figureCount {
            rels += "\n  <Relationship Id=\"\(DocxRenderContext.figureRelId(index))\" Type=\"\(oxml)/image\" "
                + "Target=\"\(DocxRenderContext.figureMediaPath(index))\"/>"
        }
        if hasFooter {
            rels += "\n  <Relationship Id=\"\(Self.footerRelationshipId)\" Type=\"\(oxml)/footer\" "
                + "Target=\"\(Self.footerPartName)\"/>"
        }
        rels += "\n</Relationships>"
        return rels
    }

    // MARK: - The page (L48)

    /// The footer part's name, under `word/`.
    static let footerPartName = "footer1.xml"

    /// The style of the collection's own number over a document (L193), which the file defines where the collection numbers its
    /// documents: a paragraph's, where the number has one of its own.
    static let documentNumberStyle = "DocumentNumber"

    /// The style of the number as the first line of its document's heading (L212): the same size and gray, for words and not for a
    /// paragraph.
    static let documentNumberInHeadingStyle = "DocumentNumberInHeading"

    /// The relationship the section's footer reference names the footer by: non-numeric, as the word cloud's is, so
    /// that no count of hyperlinks can reach it.
    static let footerRelationshipId = "rIdFooter1"

    /// The body's section properties (L48): the footer, where the collection numbers its Word pages, then the page's
    /// size and one-inch margins, as the PDF keeps them, where the device chose a paper, in the order `CT_SectPr` gives
    /// them. With neither, `<w:sectPr/>`, as 1.0 wrote it, which leaves the size and the margins to the application that
    /// opens the file.
    ///
    /// - Parameters:
    ///   - paperSize: The device's paper, or `nil` for none chosen.
    ///   - pageNumbers: Whether the pages are numbered.
    /// - Returns: The `<w:sectPr>` element.
    static func sectionPropertiesXML(paperSize: CollectionPaperSize?, pageNumbers: Bool) -> String {
        var properties = ""
        if pageNumbers {
            properties += "<w:footerReference w:type=\"default\" r:id=\"\(footerRelationshipId)\"/>"
        }
        if let paperSize {
            properties += "<w:pgSz w:w=\"\(paperSize.widthInTwips)\" w:h=\"\(paperSize.heightInTwips)\"/>"
            properties += "<w:pgMar w:top=\"1440\" w:right=\"1440\" w:bottom=\"1440\" w:left=\"1440\" "
                + "w:header=\"720\" w:footer=\"720\" w:gutter=\"0\"/>"
        }
        return properties.isEmpty ? "<w:sectPr/>" : "<w:sectPr>\(properties)</w:sectPr>"
    }

    /// The width of the text on the body's page, in twentieths of a point (L88): the paper's less the one-inch margins
    /// `sectionPropertiesXML(paperSize:pageNumbers:)` writes, or a Letter page's where the device chose no paper, the
    /// size Word in the United States gives a new document.
    ///
    /// - Parameter paperSize: The device's paper, or `nil` for none chosen.
    /// - Returns: The text's width: 9,360 on Letter, 9,026 on A4.
    static func textWidthInTwips(paperSize: CollectionPaperSize?) -> Int {
        (paperSize ?? .letter).widthInTwips - 2 * 1440
    }

    /// The fewest characters a column of a table's grid is set for (L88): a column of short numbers keeps room for a
    /// short header.
    static let gridColumnFloor = 4

    /// The most characters a column of a table's grid is set for (L88): a column holding a paragraph wraps it, as
    /// Word's fit does, rather than taking the others' room.
    static let gridColumnCeiling = 40

    /// The twentieths of a point a character takes in a table's grid (L88): half an em of the body's 12-point Times New
    /// Roman (`styles.xml`'s defaults), so a column's longest text fits its line as Word's own fit sets it.
    static let gridTwipsPerCharacter = 120

    /// The twentieths of a point Word leaves around a cell's text, left and right (L88): its default cell margins, 108
    /// each, which the exporter does not change.
    static let gridCellMargins = 216

    /// A table's width and grid (L88; #2135, R9b's B3), which the schema asks of every `w:tbl` and Pages needs: given
    /// neither, Pages drew each column at its narrowest. The width is Word's own, `auto`, the width Word takes where
    /// none is written, so Word lays the table out to fit its contents as it did (its layout stays autofit, and no cell
    /// names a width). The grid sets each column at what that fit comes to: its longest text, counted from
    /// `gridColumnFloor` to `gridColumnCeiling` characters at `gridTwipsPerCharacter`, with `gridCellMargins`, the
    /// columns scaled together to `textWidth` where they would pass it, the last taking what the division leaves.
    ///
    /// - Parameters:
    ///   - columnLengths: Each column's longest text, in characters.
    ///   - textWidth: The text's width, in twentieths of a point: the most the grid takes.
    /// - Returns: The `w:tblW` that opens the table's properties, and the `w:tblGrid` that follows them.
    static func tableWidthAndGridXML(columnLengths: [Int], textWidth: Int) -> (width: String, grid: String) {
        let width = "<w:tblW w:w=\"0\" w:type=\"auto\"/>"
        let widths = gridColumnWidths(columnLengths: columnLengths, textWidth: textWidth)
        guard !widths.isEmpty else { return (width, "<w:tblGrid/>") }
        return (width, "<w:tblGrid>" + widths.map { "<w:gridCol w:w=\"\($0)\"/>" }.joined() + "</w:tblGrid>")
    }

    /// The widths of a table's grid columns, in twentieths of a point (L88): each column's longest text, counted from
    /// `gridColumnFloor` to `gridColumnCeiling` characters at `gridTwipsPerCharacter`, with `gridCellMargins`, the
    /// columns scaled together to `textWidth` where they would pass it, the last taking what the division leaves.
    ///
    /// - Parameters:
    ///   - columnLengths: Each column's longest text, in characters.
    ///   - textWidth: The text's width, in twentieths of a point.
    /// - Returns: A width for each column; none for a table of no columns.
    static func gridColumnWidths(columnLengths: [Int], textWidth: Int) -> [Int] {
        guard !columnLengths.isEmpty else { return [] }
        var widths = columnLengths.map {
            min(max($0, gridColumnFloor), gridColumnCeiling) * gridTwipsPerCharacter + gridCellMargins
        }
        let total = widths.reduce(0, +)
        if total > textWidth {
            widths = widths.map { $0 * textWidth / total }
            widths[widths.count - 1] += textWidth - widths.reduce(0, +)
        }
        return widths
    }

    /// The most lines of text a table may take, by ``estimatedLines(ofRows:gridWidths:)``, and still be kept whole with
    /// the heading above it (L94): a page holds about 43 lines of the body's text, and Pages 16 drew 27 rows of one line
    /// on a Letter page, so a table of 20 lines fits on a page with its heading and room to spare.
    static let longTableLines = 20

    /// About how many lines a table's text takes (L94): each row as many as its fullest cell needs at the width its
    /// columns have in the grid, at `gridTwipsPerCharacter` less `gridCellMargins`, and at least one. An estimate, which
    /// only has to tell a table that fits on a page from one that may not (``longTableLines``).
    ///
    /// - Parameters:
    ///   - rows: Each row's cells, as their text's length in characters and the grid columns each spans.
    ///   - gridWidths: The grid's column widths (``gridColumnWidths(columnLengths:textWidth:)``).
    /// - Returns: The lines.
    static func estimatedLines(ofRows rows: [[(length: Int, span: Int)]], gridWidths: [Int]) -> Int {
        rows.reduce(0) { total, row in
            var column = 0
            var lines = 1
            for cell in row {
                let span = max(cell.span, 1)
                let width = gridWidths.dropFirst(column).prefix(span).reduce(0, +)
                let characters = max(1, (width - gridCellMargins) / gridTwipsPerCharacter)
                lines = max(lines, (cell.length + characters - 1) / characters)
                column += span
            }
            return total + lines
        }
    }

    /// A long table's heading as the table's first row (L94; D6 of the owner's Mac sitting of 2026-12-03, answer 150,
    /// "Keep with first rows"): one cell across every column with no rule above it or beside it, so it reads as the
    /// heading over the table, its paragraph kept with the row after it, and the row a header row, which neither Pages
    /// nor Word leaves at a page's foot without the rows it heads, and which each repeats on every page the table runs
    /// onto, before the column headers where the table has them.
    ///
    /// A heading paragraph kept with its next block, as a short table's is, Pages 16 keeps with the whole table: before a
    /// table longer than a page it drew the heading alone at the top of a new page and the table from the page after
    /// (the sitting's *Distinctive terms*). Without the keep, Pages left the heading alone at a page's foot wherever the
    /// table's first row fell on the next page (L94's probes, the heading 38 to 41 lines down a page of 43). Kept with
    /// the next row inside the table, it was never parted from the first rows.
    ///
    /// - Parameters:
    ///   - runs: The heading's runs.
    ///   - columns: How many grid columns the table has.
    ///   - paragraphProperties: The heading paragraph's own properties after its style and its keep: its spacing.
    ///   - style: The paragraph style it takes in its story.
    /// - Returns: The row, `<w:tr>` to `</w:tr>`.
    static func captionRowXML(runs: String, columns: Int, paragraphProperties: String = "", style: String) -> String {
        let span = columns > 1 ? "<w:gridSpan w:val=\"\(columns)\"/>" : ""
        return "      <w:tr><w:trPr><w:cantSplit/><w:tblHeader/></w:trPr>"
            + "<w:tc><w:tcPr>\(span)<w:tcBorders><w:top w:val=\"nil\"/><w:left w:val=\"nil\"/>"
            + "<w:right w:val=\"nil\"/></w:tcBorders></w:tcPr>"
            + "<w:p><w:pPr><w:pStyle w:val=\"\(style)\"/><w:keepNext/>\(paragraphProperties)</w:pPr>\(runs)</w:p>"
            + "</w:tc></w:tr>\n"
    }

    /// Each paragraph of `xml` kept with the next (`<w:keepNext/>`, after the paragraph's style where it names one): a
    /// label row's cells (L112, L107's finding (c), answer 224). The render nodes kept no row's `role` until L112, so Word
    /// wrote a label row as any row, and in Pages 16 `frus1955-57v06`'s d19 drew its *Public Law 480 Agreements—Title I*
    /// table's title row alone at a page's foot. 362 of the corpus's 21,501 tables begin with a label row, in 67 volumes:
    /// 35 with a title across the table, in 19, and 327 with its columns' headings, in 60 (L107's count on the TEI).
    ///
    /// - Parameter xml: A cell's paragraphs.
    /// - Returns: The paragraphs, each kept with the next.
    static func keptWithNext(_ xml: String) -> String {
        var result = ""
        var rest = Substring(xml)
        while let open = rest.range(of: "<w:p>") {
            result += rest[..<open.upperBound]
            rest = rest[open.upperBound...]
            guard rest.hasPrefix("<w:pPr>") else {
                result += "<w:pPr><w:keepNext/></w:pPr>"
                continue
            }
            result += "<w:pPr>"
            rest = rest.dropFirst("<w:pPr>".count)
            if rest.hasPrefix("<w:pStyle "), let style = rest.range(of: "/>") {
                result += rest[..<style.upperBound]
                rest = rest[style.upperBound...]
            }
            if !rest.hasPrefix("<w:keepNext/>") { result += "<w:keepNext/>" }
        }
        return result + rest
    }

    /// Each grid column's longest text in a volume's table (L88), in characters: a cell spanning one column counts for
    /// it, and one spanning several counts for none, as its columns have their own cells elsewhere; a column only
    /// spanned counts nothing, so takes the floor.
    ///
    /// - Parameter rows: The table's rows.
    /// - Returns: A length for each column the widest row spans.
    static func columnLengths(of rows: [[TableCell]]) -> [Int] {
        var lengths: [Int] = []
        for row in rows {
            var column = 0
            for cell in row {
                let span = max(cell.colSpan, 1)
                if lengths.count < column + span {
                    lengths += Array(repeating: 0, count: column + span - lengths.count)
                }
                if span == 1 { lengths[column] = max(lengths[column], flatText(of: cell.children).count) }
                column += span
            }
        }
        return lengths
    }

    /// `word/footer1.xml` (L48): one centred paragraph holding the page's number, a `PAGE` field, in the PDF's folio's
    /// size and gray (10 points, `808080`).
    ///
    /// **The field is computed by the application, and was seen computed** before it was written here, as L34's run
    /// asks of any field: on 2026-11-28 Pages 14.5 exported four test files to PDF, each three A4 pages, and numbered
    /// their footers 1, 2 and 3, whether the field was simple or complex and with or without a stored result. A `PAGE`
    /// field at the foot of a page is what Word's own *Insert ▸ Page Number* writes. It is written with no stored
    /// result, so an application that does not compute it prints no number rather than a wrong one. Word's own reading
    /// of it is the owner's check (L48's record): L34's run saw Word compute no `PAGEREF`, a field of another kind.
    static func footerXML() -> String {
        let w = "http://schemas.openxmlformats.org/wordprocessingml/2006/main"
        let rPr = "<w:rPr><w:color w:val=\"808080\"/><w:sz w:val=\"20\"/><w:szCs w:val=\"20\"/></w:rPr>"
        return """
        <w:ftr xmlns:w="\(w)">
          <w:p>
            <w:pPr><w:jc w:val="center"/></w:pPr>
            <w:r>\(rPr)<w:fldChar w:fldCharType="begin"/></w:r>
            <w:r>\(rPr)<w:instrText xml:space="preserve"> PAGE </w:instrText></w:r>
            <w:r>\(rPr)<w:fldChar w:fldCharType="separate"/></w:r>
            <w:r>\(rPr)<w:fldChar w:fldCharType="end"/></w:r>
          </w:p>
        </w:ftr>
        """
    }

    /// `xml`, an item's paragraphs, with its first paragraph beginning a new page (L48): `<w:pageBreakBefore/>` in that
    /// paragraph's properties, after its style and its keep-with rules, where `CT_PPr`'s order puts it, so the break
    /// leaves no empty paragraph at the top of the page as a break run does. A first paragraph with no properties gains
    /// them. `xml` with no paragraph is returned as it is.
    ///
    /// - Parameter xml: The item's paragraphs, as this exporter writes them.
    /// - Returns: The same paragraphs, the first beginning a page.
    static func withPageBreakBefore(_ xml: String) -> String {
        guard let paragraph = xml.range(of: "<w:p>") else { return xml }
        let rest = xml[paragraph.upperBound...]
        let leading = rest.prefix { $0.isWhitespace }
        guard rest.dropFirst(leading.count).hasPrefix("<w:pPr>") else {
            return xml.replacingCharacters(in: paragraph, with: "<w:p><w:pPr><w:pageBreakBefore/></w:pPr>")
        }
        var cursor = xml.index(paragraph.upperBound, offsetBy: leading.count + "<w:pPr>".count)
        // The style, then the two keep-with rules, precede the break in `CT_PPr`.
        if xml[cursor...].hasPrefix("<w:pStyle "), let end = xml[cursor...].range(of: "/>") {
            cursor = end.upperBound
        }
        for rule in ["<w:keepNext/>", "<w:keepLines/>"] where xml[cursor...].hasPrefix(rule) {
            cursor = xml.index(cursor, offsetBy: rule.count)
        }
        var result = xml
        result.insert(contentsOf: "<w:pageBreakBefore/>", at: cursor)
        return result
    }

    /// `word/styles.xml`. `numbersDocuments` defines the styles of the collection's own numbers (L193), *Document Number* and
    /// *Document Number in Heading* (L212): a small bold line over a document's title, in the gray of the export's other labels.
    /// The second doesn't say that it's bold, which it takes from the heading: Word reads bold in a paragraph's style and in a
    /// character's as one canceling the other. A file without numbers keeps its bytes.
    private func stylesXML(numbersDocuments: Bool = false) -> String {
        let w = "http://schemas.openxmlformats.org/wordprocessingml/2006/main"
        let documentNumber = numbersDocuments ? """

          <w:style w:type="paragraph" w:styleId="\(Self.documentNumberStyle)">
            <w:name w:val="Document Number"/>
            <w:basedOn w:val="Normal"/>
            <w:pPr><w:keepNext/><w:spacing w:before="240" w:after="40"/></w:pPr>
            <w:rPr><w:b/><w:color w:val="555555"/><w:sz w:val="20"/><w:szCs w:val="20"/></w:rPr>
          </w:style>
          <w:style w:type="character" w:styleId="\(Self.documentNumberInHeadingStyle)">
            <w:name w:val="Document Number in Heading"/>
            <w:basedOn w:val="DefaultParagraphFont"/>
            <w:rPr><w:color w:val="555555"/><w:sz w:val="20"/><w:szCs w:val="20"/></w:rPr>
          </w:style>
        """ : ""
        return """
        <w:styles xmlns:w="\(w)" w:docDefaults="true">
          <w:docDefaults>
            <w:rPrDefault>
              <w:rPr>
                <w:rFonts w:ascii="Times New Roman" w:hAnsi="Times New Roman"/>
                <w:sz w:val="24"/>
                <w:szCs w:val="24"/>
              </w:rPr>
            </w:rPrDefault>
          </w:docDefaults>
          <w:style w:type="paragraph" w:styleId="Normal" w:default="1">
            <w:name w:val="Normal"/>
            <w:pPr><w:spacing w:after="160" w:line="276" w:lineRule="auto"/></w:pPr>
          </w:style>
          <w:style w:type="paragraph" w:styleId="Heading1">
            <w:name w:val="heading 1"/>
            <w:basedOn w:val="Normal"/>
            <w:pPr>
              <w:outlineLvl w:val="0"/>
              <w:spacing w:before="360" w:after="120"/>
            </w:pPr>
            <w:rPr><w:b/><w:sz w:val="48"/><w:szCs w:val="48"/></w:rPr>
          </w:style>
          <w:style w:type="paragraph" w:styleId="Heading2">
            <w:name w:val="heading 2"/>
            <w:basedOn w:val="Normal"/>
            <w:pPr>
              <w:outlineLvl w:val="1"/>
              <w:spacing w:before="240" w:after="80"/>
            </w:pPr>
            <w:rPr><w:b/><w:sz w:val="28"/><w:szCs w:val="28"/></w:rPr>
          </w:style>
          <w:style w:type="paragraph" w:styleId="Heading3">
            <w:name w:val="heading 3"/>
            <w:basedOn w:val="Normal"/>
            <w:pPr>
              <w:outlineLvl w:val="2"/>
              <w:spacing w:before="160" w:after="60"/>
            </w:pPr>
            <w:rPr><w:b/><w:sz w:val="24"/><w:szCs w:val="24"/></w:rPr>
          </w:style>
          <w:style w:type="paragraph" w:styleId="SectionHeading">
            <w:name w:val="Section Heading"/>
            <w:basedOn w:val="Normal"/>
            <w:pPr>
              <w:pBdr><w:bottom w:val="single" w:sz="6" w:space="4" w:color="999999"/></w:pBdr>
              <w:spacing w:before="480" w:after="160"/>
              <w:outlineLvl w:val="1"/>
            </w:pPr>
            <w:rPr><w:b/><w:sz w:val="36"/><w:szCs w:val="36"/></w:rPr>
          </w:style>
          <w:style w:type="paragraph" w:styleId="SectionHeading2">
            <w:name w:val="Section Heading 2"/>
            <w:basedOn w:val="Normal"/>
            <w:pPr>
              <w:spacing w:before="360" w:after="120"/>
              <w:outlineLvl w:val="2"/>
            </w:pPr>
            <w:rPr><w:b/><w:sz w:val="30"/><w:szCs w:val="30"/></w:rPr>
          </w:style>
          <w:style w:type="paragraph" w:styleId="SectionHeading3">
            <w:name w:val="Section Heading 3"/>
            <w:basedOn w:val="Normal"/>
            <w:pPr>
              <w:spacing w:before="240" w:after="80"/>
              <w:outlineLvl w:val="3"/>
            </w:pPr>
            <w:rPr><w:b/><w:sz w:val="26"/><w:szCs w:val="26"/></w:rPr>
          </w:style>
          <w:style w:type="paragraph" w:styleId="CollectionSubtitle">
            <w:name w:val="Collection Subtitle"/>
            <w:basedOn w:val="Normal"/>
            <w:pPr><w:spacing w:after="80"/></w:pPr>
            <w:rPr><w:sz w:val="32"/><w:szCs w:val="32"/><w:color w:val="333333"/></w:rPr>
          </w:style>
          <w:style w:type="paragraph" w:styleId="CollectionAuthor">
            <w:name w:val="Collection Author"/>
            <w:basedOn w:val="Normal"/>
            <w:pPr><w:spacing w:after="160"/></w:pPr>
            <w:rPr><w:sz w:val="24"/><w:szCs w:val="24"/><w:color w:val="555555"/></w:rPr>
          </w:style>
          <w:style w:type="paragraph" w:styleId="Colophon">
            <w:name w:val="Colophon"/>
            <w:basedOn w:val="Normal"/>
            <w:pPr>
              <w:pBdr><w:top w:val="single" w:sz="4" w:space="8" w:color="DDDDDD"/></w:pBdr>
              <w:spacing w:before="480"/>
            </w:pPr>
            <w:rPr><w:sz w:val="16"/><w:szCs w:val="16"/><w:color w:val="777777"/></w:rPr>
          </w:style>
          <w:style w:type="paragraph" w:styleId="Dateline">
            <w:name w:val="Dateline"/>
            <w:basedOn w:val="Normal"/>
            <w:pPr><w:spacing w:after="80"/></w:pPr>
            <w:rPr><w:i/><w:color w:val="555555"/></w:rPr>
          </w:style>
          <w:style w:type="paragraph" w:styleId="AttachmentHeading">
            <w:name w:val="Attachment Heading"/>
            <w:basedOn w:val="Normal"/>
            <w:pPr><w:spacing w:before="120" w:after="60"/></w:pPr>
            <w:rPr><w:b/><w:sz w:val="22"/><w:szCs w:val="22"/></w:rPr>
          </w:style>
          <w:style w:type="paragraph" w:styleId="CollectionNote">
            <w:name w:val="Collection Note"/>
            <w:basedOn w:val="Normal"/>
            <w:rPr><w:i/><w:color w:val="555555"/></w:rPr>
          </w:style>
          <w:style w:type="paragraph" w:styleId="DocCitation">
            <w:name w:val="Document Citation"/>
            <w:basedOn w:val="Normal"/>
            <w:pPr><w:spacing w:after="60"/></w:pPr>
            <w:rPr><w:sz w:val="20"/><w:szCs w:val="20"/></w:rPr>
          </w:style>\(documentNumber)
          <w:style w:type="paragraph" w:styleId="TOC1">
            <w:name w:val="toc 1"/>
            <w:basedOn w:val="Normal"/>
            <w:pPr><w:spacing w:before="120" w:after="40"/></w:pPr>
            <w:rPr><w:b/></w:rPr>
          </w:style>
          <w:style w:type="paragraph" w:styleId="TOC2">
            <w:name w:val="toc 2"/>
            <w:basedOn w:val="Normal"/>
            <w:pPr><w:spacing w:after="20"/><w:ind w:left="240"/></w:pPr>
          </w:style>
          <w:style w:type="paragraph" w:styleId="TOC3">
            <w:name w:val="toc 3"/>
            <w:basedOn w:val="Normal"/>
            <w:pPr><w:spacing w:after="60"/><w:ind w:left="480"/></w:pPr>
            <w:rPr><w:color w:val="555555"/><w:sz w:val="18"/><w:szCs w:val="18"/></w:rPr>
          </w:style>
          <w:style w:type="paragraph" w:styleId="DocURL">
            <w:name w:val="Document URL"/>
            <w:basedOn w:val="Normal"/>
            <w:pPr><w:spacing w:after="80"/></w:pPr>
            <w:rPr><w:color w:val="1A4C8F"/><w:sz w:val="18"/><w:szCs w:val="18"/></w:rPr>
          </w:style>
          <w:style w:type="paragraph" w:styleId="ExcerptQuote">
            <w:name w:val="Excerpt Quote"/>
            <w:basedOn w:val="Normal"/>
            <w:pPr>
              <w:pBdr><w:left w:val="single" w:sz="12" w:space="8" w:color="8A8A86"/></w:pBdr>
              <w:ind w:left="360" w:right="360"/>
              <w:spacing w:before="160" w:after="80"/>
            </w:pPr>
            <w:rPr><w:i/><w:color w:val="333333"/></w:rPr>
          </w:style>
          <w:style w:type="paragraph" w:styleId="ExcerptSource">
            <w:name w:val="Excerpt Source"/>
            <w:basedOn w:val="Normal"/>
            <w:pPr>
              <w:ind w:left="360" w:right="360"/>
              <w:spacing w:after="160"/>
            </w:pPr>
            <w:rPr><w:sz w:val="18"/><w:szCs w:val="18"/><w:color w:val="555555"/></w:rPr>
          </w:style>
          <w:style w:type="paragraph" w:styleId="GeneratedRow">
            <w:name w:val="Generated Row"/>
            <w:basedOn w:val="Normal"/>
            <w:pPr><w:spacing w:after="60"/></w:pPr>
          </w:style>
          <w:style w:type="paragraph" w:styleId="ResearchNote">
            <w:name w:val="Research Note"/>
            <w:basedOn w:val="Normal"/>
            <w:pPr>
              <w:ind w:left="360" w:right="360"/>
              <w:shd w:val="clear" w:color="auto" w:fill="FFFBEA"/>
            </w:pPr>
            <w:rPr><w:color w:val="444444"/></w:rPr>
          </w:style>
          <w:style w:type="paragraph" w:styleId="FootnoteText">
            <w:name w:val="footnote text"/>
            <w:basedOn w:val="Normal"/>
            <w:pPr><w:spacing w:after="80"/></w:pPr>
            <w:rPr><w:sz w:val="18"/><w:szCs w:val="18"/></w:rPr>
          </w:style>
          <w:style w:type="character" w:default="1" w:styleId="DefaultParagraphFont">
            <w:name w:val="Default Paragraph Font"/>
          </w:style>
          <w:style w:type="character" w:styleId="FootnoteReference">
            <w:name w:val="footnote reference"/>
            <w:basedOn w:val="DefaultParagraphFont"/>
            <w:rPr><w:vertAlign w:val="superscript"/></w:rPr>
          </w:style>
          <w:style w:type="character" w:styleId="Hyperlink">
            <w:name w:val="Hyperlink"/>
            <w:basedOn w:val="DefaultParagraphFont"/>
            <w:rPr><w:color w:val="1A4C8F"/><w:u w:val="single"/></w:rPr>
          </w:style>
        </w:styles>
        """
    }

    // MARK: - Document Body

    private func documentBodyXML(
        collection: CollectionExportMetadata,
        items: [CollectionExportItem],
        ctx: DocxRenderContext,
        options: CollectionExportOptions,
        wordCloudXML: String? = nil
    ) -> String {
        var body = ""
        let documents = items.documents

        // Cover: collection title
        body += styledPara(escaped(collection.name), styleId: "Heading1")

        // Cover: title-page subtitle and author paragraphs (Authoring Phase 4) — emitted
        // only when set, so an unset collection's cover is unchanged.
        if let subtitle = collection.subtitle, !subtitle.isEmpty {
            body += markdownItalicRuns(subtitle, styleId: "CollectionSubtitle")
        }
        if let author = collection.authorLine, !author.isEmpty {
            body += styledPara(escaped(author), styleId: "CollectionAuthor")
        }

        // Cover: project provenance (#377 Phase 4) — emitted only when the collection opted in and
        // a project was active; reuses the CollectionAuthor/CollectionNote styles (no styles-part
        // change). Unset collections' covers are unchanged.
        if let projectName = collection.projectName, !projectName.isEmpty {
            let label = String(localized: "export.frontmatter.project", defaultValue: "Project")
            body += styledPara(escaped("\(label): \(projectName)"), styleId: "CollectionAuthor")
            if let question = collection.projectResearchQuestion, !question.isEmpty {
                body += markdownItalicRuns(question, styleId: "CollectionNote")
            }
        }

        // Cover: optional note — markdownItalicRuns converts _text_ to italic Word runs.
        if let note = collection.note, !note.isEmpty {
            body += markdownItalicRuns(note, styleId: "CollectionNote")
        }

        // Cover: export metadata
        let docCount = documents.count
        let volCount = Set(documents.map { $0.volumeId }).count
        let exportDate = collection.exportDate ?? CollectionExportDate()
        let df = exportDate.formatter
        let info = "\(docCount) document\(docCount == 1 ? "" : "s") from "
            + "\(volCount) volume\(volCount == 1 ? "" : "s") · Exported \(df.string(from: exportDate.date))"
        body += styledPara(info, styleId: "Normal")

        // The export's plan (L34): the contents rows and each document's lines, decided once for the three
        // formats. The contents list is the plan's rows, each linked to a bookmark at its entry.
        let plan = CollectionExportPlan(items: items, options: options)
        body += styledPara(escaped(options.wording.text(for: .contents)), styleId: "Heading2")
        body += contentsXML(plan.contents)

        // Word-cloud overview on its own page after the contents — the position the PDF
        // gives it (page 2) and the HTML gives its figure (#960).
        if let wordCloudXML {
            body += "    <w:p><w:r><w:br w:type=\"page\"/></w:r></w:p>\n"
            body += wordCloudXML
        }

        // Page break before the composed body
        body += "    <w:p><w:r><w:br w:type=\"page\"/></w:r></w:p>\n"

        // Composed items — documents, section headings, and prose blocks in authored order. Each item the
        // contents list has a row for carries that row's bookmark, which the row links to and counts the
        // page of.
        //
        // L48: with a new page for each document, each document begins a page, and so does the item after one, as the
        // PDF has always printed them; the body's first item follows the break above. Run on, or no choice, is 1.0's
        // Word file, which breaks nowhere between items.
        let breaksBetweenDocuments = options.documentBreak == .newPage
        var itemsWritten = 0
        var lastWasDocument = false
        /// `xml`, an item's paragraphs, beginning a page where a new page for each document puts a break before it.
        func placed(_ xml: String, isDocument: Bool) -> String {
            guard !xml.isEmpty else { return xml }
            defer {
                itemsWritten += 1
                lastWasDocument = isDocument
            }
            let breaks = breaksBetweenDocuments && itemsWritten > 0 && (isDocument || lastWasDocument)
            return breaks ? Self.withPageBreakBefore(xml) : xml
        }
        // L68: where each cross-reference leads, and the bookmarks a reference lands on.
        prepareCrossReferences(plan)
        defer { crossReferences = CollectionCrossReferences(); documentRows = [:]; noteBookmarks = [:] }
        var row = 0
        var documentNumber = 0
        for planned in plan.items {
            switch planned.item {
            case .heading(let text, let level):
                // markdownItalicRuns handles _text_ spans; the SectionHeading styles are
                // bold. Levels map to SectionHeading/SectionHeading2/SectionHeading3,
                // outline levels 1/2/3: a section of level L is the export's level L + 1, below its title.
                row += 1
                let styles = ["SectionHeading", "SectionHeading2", "SectionHeading3"]
                let l = min(max(level, 1), CollectionOutline.maxLevel)
                body += placed(markdownItalicRuns(text, styleId: styles[l - 1], bold: true, bookmark: row),
                               isDocument: false)
            case .prose(let paragraphs):
                body += placed(proseDocxXML(paragraphs, ctx: ctx), isDocument: false)
            case .excerpt(let excerpt):
                body += placed(excerptDocxXML(excerpt), isDocument: false)
            case .generated(let block):
                row += 1
                body += placed(generatedDocxXML(block, ctx: ctx, bookmark: row), isDocument: false)
            case .document(let doc):
                row += 1
                documentNumber += 1
                if let documentPlan = planned.document {
                    citingDocument = (doc.volumeId, doc.documentId, documentNumber)
                    body += placed(documentSectionXML(doc: doc, plan: documentPlan, ctx: ctx, bookmark: row),
                                   isDocument: true)
                    citingDocument = nil
                }
            }
        }

        // Method appendix (M-2) — one paragraph per line, opt-in only. Reuses the Colophon
        // style rather than adding one: both are small, grey, end-of-document apparatus, and a
        // second near-identical style is a thing that drifts.
        var backMatter = ""
        for line in collection.methodAppendixLines where !line.isEmpty {
            backMatter += styledPara(escaped(line), styleId: "Colophon")
        }

        // Trailing colophon paragraph (Authoring Phase 4) — opt-in only.
        if collection.includeColophon {
            backMatter += styledPara(escaped(CollectionColophon.text(for: items, dated: collection.exportDate)),
                                     styleId: "Colophon")
            // PV-1: the sources block travels with the colophon, in all three rich formats.
            for line in CollectionColophon.sourceLines(for: items, embedsWordCloud: wordCloudXML != nil) {
                backMatter += styledPara(escaped(line), styleId: "Colophon")
            }
        }
        // L48: after a document, the back matter begins a page of its own too, with a new page for each document.
        body += placed(backMatter, isDocument: false)

        // L48: the device's paper and the collection's page numbers; `<w:sectPr/>` with neither, as 1.0 wrote it.
        body += "    \(Self.sectionPropertiesXML(paperSize: options.paperSize, pageNumbers: options.pageNumbersInWord))\n"
        return body
    }

    /// Reads where `plan`'s cross-references lead (L68): ``crossReferences``; each document's contents row, counted as the
    /// body's loop counts the rows that carry a bookmark (a section's heading, a block's title, a document); and a
    /// bookmark for each note a reference leads to that has a Word footnote of its own, numbered after the rows', in the
    /// notes' order by document and key.
    private func prepareCrossReferences(_ plan: CollectionExportPlan) {
        crossReferences = CollectionCrossReferences(plan: plan)
        documentRows = [:]
        noteBookmarks = [:]
        var row = 0
        var number = 0
        var models: [Int: FRUSDocumentRenderModel] = [:]
        for planned in plan.items {
            switch planned.item {
            case .heading, .generated:
                row += 1
            case .document(let doc):
                row += 1
                number += 1
                documentRows[number] = row
                models[number] = doc.renderModel
            case .prose, .excerpt:
                break
            }
        }
        var nextId = row
        let notes = crossReferences.notesLinked.sorted { ($0.number, $0.key) < ($1.number, $1.key) }
        for note in notes {
            guard let model = models[note.number], !Self.nestedFootnoteKeys(in: model).contains(note.key) else { continue }
            nextId += 1
            noteBookmarks[note] = (id: nextId, name: "frus_note_\(nextId - row)")
        }
    }

    /// The attributes of the `<w:hyperlink>` a cross-reference to `target` in the document being written is (L68): an
    /// anchor, the bookmark at the cited document's entry or at a note's start, or a relationship to an address off the
    /// file, the document part's in the body and the notes part's in a note; `nil` where it leads nowhere Word holds,
    /// and prints as its words.
    private func crossReferenceHyperlinkAttributes(_ target: String) -> String? {
        guard let citing = citingDocument,
              let destination = crossReferences.destination(of: target, inDocumentOf: citing.volumeId,
                                                            citing.documentId) else { return nil }
        switch destination {
        case .document(let number):
            return documentRows[number].map { "w:anchor=\"\(Self.bookmarkName(row: $0))\"" }
        case .note(let number, let key):
            if let bookmark = noteBookmarks[CollectionCrossReferences.Note(number: number, key: key)] {
                return "w:anchor=\"\(bookmark.name)\""
            }
            return documentRows[number].map { "w:anchor=\"\(Self.bookmarkName(row: $0))\"" }
        case .indexEntry:
            return nil
        case .web(let url):
            guard let ctx = renderContext else { return nil }
            let id = footnoteDepth > 0
                ? ctx.noteHyperlinkRelId(for: url.absoluteString) : ctx.hyperlinkRelId(for: url.absoluteString)
            return "r:id=\"\(id)\""
        }
    }

    /// Renders one document entry as Word paragraphs: its plan's lines in order (L34). The leading line, a
    /// title of the author's or the citation, is a heading at the outline level the document's section
    /// gives it, and carries the contents row's bookmark; the volume's heading follows inside the text, or as
    /// a paragraph of its own where the text does not print. The lines above the text keep with what follows
    /// (J16), so that Word leaves no heading or citation at the foot of a page apart from its document.
    ///
    /// **The collection's own number stands on a line over the rest** (L193), and Word's list of headings has it at the start of the
    /// document's (L212; the owner's answer 1112). So where a title or the citation leads, the number is the first line of that
    /// heading. Where the volume's heading leads, the citation stands between the two: the number is a paragraph and a heading of
    /// its own, at the document's level, and the volume's heading and its attachments' are each one level under where they'd be.
    ///
    /// - Parameters:
    ///   - doc: The resolved document.
    ///   - plan: The document's plan.
    ///   - ctx: The export's render context.
    ///   - bookmark: The contents row whose bookmark the document's first paragraph carries.
    private func documentSectionXML(doc: CollectionExportDocument, plan: CollectionDocumentPlan,
                                    ctx: DocxRenderContext, bookmark: Int?) -> String {
        var body = ""
        var pendingBookmark = bookmark
        /// `runs` inside the row's bookmark, for the document's first paragraph alone.
        func marked(_ runs: String) -> String {
            defer { pendingBookmark = nil }
            return Self.bookmarked(runs, row: pendingBookmark)
        }
        // The number, for the heading that begins with it.
        var number = ""
        let numberLeads = plan.numberLine != nil && plan.opening == .volumeHeading
        for line in plan.lines {
            switch line.role {
            case .number where numberLeads:
                body += wParaXML(pPr: Self.paragraphProperties(Self.documentNumberStyle, level: plan.documentLevel, keepNext: true),
                                 runs: marked("<w:r><w:t xml:space=\"preserve\">\(escaped(line.text))</w:t></w:r>"))
            case .number:
                // The space parts the number from the heading's words where Word gives them on one line, in its list of headings.
                number = "<w:r><w:rPr><w:rStyle w:val=\"\(Self.documentNumberInHeadingStyle)\"/></w:rPr>"
                    + "<w:t xml:space=\"preserve\">\(escaped(line.text)) </w:t><w:br/></w:r>"
            case .title:
                body += wParaXML(pPr: Self.paragraphProperties("Heading2", level: line.headingLevel, keepNext: true),
                                 runs: marked(number + markdownItalicRunXML(line.text, baseRPr: "<w:b/>")))
            case .titleDateLine:
                // The author's date line under their title (L43), in the volume's dateline's style.
                body += styledPara(escaped(line.text), styleId: "Dateline")
            case .citation:
                if let level = line.headingLevel {
                    body += wParaXML(pPr: Self.paragraphProperties("Heading2", level: level, keepNext: true),
                                     runs: marked(number + markdownItalicRunXML(line.text, baseRPr: "<w:b/>")))
                } else {
                    body += wParaXML(pPr: Self.paragraphProperties("DocCitation", keepNext: true),
                                     runs: marked(markdownItalicRunXML(line.text)))
                }
            case .address:
                body += wParaXML(pPr: Self.paragraphProperties("DocURL", keepNext: true),
                                 runs: marked("<w:r><w:t xml:space=\"preserve\">\(escaped(line.text))</w:t></w:r>"))
            case .headnote:
                body += headnoteXML(line)
            case .text:
                if let drawing = numberLeads ? line.drawing?.underANumber : line.drawing, let model = doc.renderModel {
                    // Highlight offsets are flat-text positions over the render model's body nodes
                    // (see `ExportHighlight`); the plain `bodyText` fallback below uses a different
                    // extraction path, so painting only applies here.
                    let tracker: HighlightPaintTracker? = (drawing.appliesHighlights && !doc.highlights.isEmpty)
                        ? HighlightPaintTracker(doc.highlights) : nil
                    body += renderModelToDocxParagraphs(model, ctx: ctx, tracker: tracker, drawing: drawing)
                } else {
                    let paras = line.text
                        .components(separatedBy: "\n\n")
                        .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                    for para in paras {
                        body += styledPara(
                            escaped(para.trimmingCharacters(in: .whitespacesAndNewlines)
                                       .replacingOccurrences(of: "\n", with: " ")),
                            styleId: "Normal")
                    }
                }
            case .volumeHeading:
                var runs = ""
                if let label = line.label {
                    runs += "<w:r><w:rPr><w:b w:val=\"0\"/></w:rPr><w:t xml:space=\"preserve\">\(escaped(label)) </w:t></w:r>"
                }
                runs += "<w:r><w:t xml:space=\"preserve\">\(escaped(line.text))</w:t></w:r>"
                body += wParaXML(pPr: Self.paragraphProperties("Heading3", level: line.headingLevel.map { numberLeads ? $0 + 1 : $0 }),
                                 runs: runs)
            case .dateline:
                body += styledPara(escaped(line.text), styleId: "Dateline")
            case .summary:
                // The label is not a heading (J32): Heading3's look, at the outline's body-text level.
                body += wParaXML(pPr: Self.paragraphProperties("Heading3", bodyText: true),
                                 runs: "<w:r><w:t xml:space=\"preserve\">\(escaped(line.label ?? ""))</w:t></w:r>")
                if let fields = StructuredSummaryDisplay.fields(responseText: line.text, format: line.format) {
                    for field in fields {
                        body += wPara(runs: fieldRuns(field, italic: false), styleId: "Normal")
                    }
                } else {
                    let summaryParas = line.text
                        .components(separatedBy: "\n\n")
                        .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                    for para in summaryParas {
                        body += wPara(runs: summaryRuns(para.trimmingCharacters(in: .whitespacesAndNewlines), isHeadnote: false),
                                      styleId: "Normal")
                    }
                }
                // AI attribution (v1.14): generated text is always labeled in exports — a caption
                // paragraph in the existing DocURL apparatus style.
                if let attribution = line.attribution {
                    body += styledPara(escaped(attribution), styleId: "DocURL")
                }
            case .sourceNote:
                body += styledPara("\(escaped(line.label ?? "")) \(escaped(line.text))", styleId: "DocURL")
            case .seeAlso:
                body += markdownItalicRuns("\(line.label ?? "") \(line.text)", styleId: "DocURL")
            case .researchNote:
                body += researchNoteHeadingPara(line.label ?? "")
                let noteParagraphs = line.text
                    .components(separatedBy: "\n\n")
                    .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                for para in noteParagraphs {
                    let text = para
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                        .replacingOccurrences(of: "\n", with: " ")
                    body += markdownItalicRuns(text, styleId: "ResearchNote")
                }
            }
        }
        return body
    }

    /// A paragraph's properties (L34): its style; whether it keeps with the next paragraph; and its outline
    /// level where it is a heading, the export's `level` less one (Word's levels run 0 to 8), or the body
    /// text's level 9 where its style's look is a heading's and it is not one.
    static func paragraphProperties(_ style: String, level: Int? = nil, keepNext: Bool = false,
                                    bodyText: Bool = false) -> String {
        var properties = "<w:pStyle w:val=\"\(style)\"/>"
        if keepNext { properties += "<w:keepNext/>" }
        if let level {
            properties += "<w:outlineLvl w:val=\"\(min(max(level - 1, 0), 8))\"/>"
        } else if bodyText {
            properties += "<w:outlineLvl w:val=\"9\"/>"
        }
        return "<w:pPr>\(properties)</w:pPr>"
    }

    /// Renders a rich-text prose block (the spans the resolver decoded from its RTF, or from a
    /// legacy Phase 3b JSON blob the shared decoder recovers rather than dropping) to Word
    /// paragraph XML. Bold/italic/underline/colour spans map to `<w:r>` run
    /// properties; a span carrying a link URL is wrapped in a real `<w:hyperlink r:id>`
    /// whose external relationship is allocated by `ctx` (Session 2026-07-03 — the same
    /// Phase 6 plumbing generated-block rows use); blank lines split paragraphs; single
    /// newlines within a paragraph become `<w:br/>`. Empty (whitespace-only) paragraphs
    /// are dropped.
    private func proseDocxXML(_ paragraphs: [[ProseFormattedSpan]], ctx: DocxRenderContext) -> String {
        guard !paragraphs.isEmpty else { return "" }
        var xml = ""
        for paragraph in paragraphs {
            var runs = ""
            for span in paragraph {
                let runXML = proseRunXML(span)
                guard !runXML.isEmpty else { continue }
                if let url = span.linkURL, !url.isEmpty {
                    runs += "<w:hyperlink r:id=\"\(ctx.hyperlinkRelId(for: url))\">"
                        + runXML + "</w:hyperlink>"
                } else {
                    runs += runXML
                }
            }
            guard !runs.isEmpty else { continue }
            xml += wPara(runs: runs, styleId: "Normal")
        }
        return xml
    }

    /// Builds the `<w:r>` run(s) for one prose span, applying bold/italic/underline/colour
    /// (plus the `Hyperlink` character style for linked spans) and splitting on single
    /// newlines so each intra-paragraph break becomes a `<w:br/>`.
    private func proseRunXML(_ span: ProseFormattedSpan) -> String {
        // Emit run properties in CT_RPr schema order (rStyle first; color precedes
        // underline) so the output validates strictly, not just in lenient consumers
        // like Word/Pages.
        var props = ""
        if let url = span.linkURL, !url.isEmpty { props += "<w:rStyle w:val=\"Hyperlink\"/>" }
        if span.bold      { props += "<w:b/>" }
        if span.italic    { props += "<w:i/>" }
        if let hex = span.colorHex { props += "<w:color w:val=\"\(hex)\"/>" }
        if span.underline { props += "<w:u w:val=\"single\"/>" }
        let rPr = props.isEmpty ? "" : "<w:rPr>\(props)</w:rPr>"

        let parts = span.text.components(separatedBy: "\n")
        var runs = ""
        for (index, part) in parts.enumerated() {
            if index > 0 { runs += "<w:r>\(rPr)<w:br/></w:r>" }
            if !part.isEmpty {
                runs += "<w:r>\(rPr)<w:t xml:space=\"preserve\">\(xmlEscaped(part))</w:t></w:r>"
            }
        }
        return runs
    }

    /// Renders an excerpt item (Authoring Phase 5): the frozen passage as `ExcerptQuote`
    /// paragraphs (blank lines split paragraphs, single newlines become `<w:br/>` —
    /// verbatim primary-source text, so no markdown transforms), followed by an
    /// `ExcerptSource` paragraph carrying "— citation" (the citation runs through
    /// `markdownItalicRuns` so `_…_` spans render as italics). An empty citation omits
    /// the source paragraph.
    ///
    /// The bar at the left is the style's own gray, or, for a quotation made from a highlight, the highlight's color at
    /// its full strength, which each paragraph names in the style's place (row L207; the owner's answer 1062).
    private func excerptDocxXML(_ excerpt: CollectionExportExcerpt) -> String {
        let bar = excerpt.color.map {
            "<w:pBdr><w:left w:val=\"single\" w:sz=\"12\" w:space=\"8\" w:color=\"\($0.tint.solidHex)\"/></w:pBdr>"
        } ?? ""
        let pPr = "<w:pPr><w:pStyle w:val=\"ExcerptQuote\"/>\(bar)</w:pPr>"
        var xml = ""
        let paragraphs = excerpt.text
            .components(separatedBy: "\n\n")
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        for para in paragraphs {
            let parts = para.trimmingCharacters(in: .whitespacesAndNewlines)
                .components(separatedBy: "\n")
            var runs = ""
            for (index, part) in parts.enumerated() {
                if index > 0 { runs += "<w:r><w:br/></w:r>" }
                if !part.isEmpty {
                    runs += "<w:r><w:t xml:space=\"preserve\">\(xmlEscaped(part))</w:t></w:r>"
                }
            }
            guard !runs.isEmpty else { continue }
            xml += wParaXML(pPr: pPr, runs: runs)
        }
        if !excerpt.citation.isEmpty {
            xml += markdownItalicRuns("\u{2014} \(excerpt.citation)", styleId: "ExcerptSource")
        }
        return xml
    }

    /// Renders a generated apparatus block (Authoring Phase 6): the block title as a
    /// `SectionHeading` paragraph (outline level 1, under the collection's title, so Word's
    /// Navigation pane lists it like an authored section), then one `GeneratedRow` paragraph per row — the row
    /// text (wrapped in a real `<w:hyperlink>` when the row carries a URL), an optional
    /// gray small-run secondary text, and a per-row `<w:ind>` for indent levels.
    ///
    /// The block's line of coverage (L50) is a `GeneratedRow` paragraph under the title, in the secondary text's gray
    /// small run, so the package's styles are unchanged.
    private func generatedDocxXML(_ block: CollectionGeneratedBlock,
                                  ctx: DocxRenderContext, bookmark: Int? = nil) -> String {
        var xml = markdownItalicRuns(block.title, styleId: "SectionHeading", bold: true, bookmark: bookmark)
        if let line = block.coverageLine {
            xml += "    <w:p>\n"
                + "      <w:pPr><w:pStyle w:val=\"GeneratedRow\"/></w:pPr>\n"
                + "      \(markdownItalicRunXML(line, baseRPr: "<w:color w:val=\"555555\"/><w:sz w:val=\"18\"/><w:szCs w:val=\"18\"/>"))\n"
                + "    </w:p>\n"
        }
        for row in block.rows {
            // Row text and secondary text run through the run-level `_…_` conversion:
            // bibliography/chronology rows carry the citation formatter's italicized
            // series title, which every other format renders as italics — DOCX must
            // not print the literal underscores (Phase 6 review fix).
            var runs = ""
            if let url = row.url, !url.isEmpty {
                let relId = ctx.hyperlinkRelId(for: url)
                runs += "<w:hyperlink r:id=\"\(relId)\">"
                    + markdownItalicRunXML(row.text, baseRPr: "<w:rStyle w:val=\"Hyperlink\"/>")
                    + "</w:hyperlink>"
            } else {
                runs += markdownItalicRunXML(row.text)
            }
            if let secondary = row.secondaryText, !secondary.isEmpty {
                runs += markdownItalicRunXML(
                    "  \(secondary)",
                    baseRPr: "<w:color w:val=\"555555\"/><w:sz w:val=\"18\"/><w:szCs w:val=\"18\"/>")
            }
            let indent = min(max(row.indentLevel, 0), 4)
            let ind = indent > 0 ? "<w:ind w:left=\"\(indent * 360)\"/>" : ""
            xml += "    <w:p>\n"
                + "      <w:pPr><w:pStyle w:val=\"GeneratedRow\"/>\(ind)</w:pPr>\n"
                + "      \(runs)\n"
                + "    </w:p>\n"
        }
        return xml
    }

    // MARK: - Rich Rendering (Session 83)

    // Context object that tracks footnote IDs, collects footnote XML, and allocates
    // external-hyperlink relationship ids across all documents in one export run.
    // Created fresh per buildDocx call.
    private final class DocxRenderContext {
        private(set) var nextId = 1
        private(set) var footnoteXMLs: [String] = []
        /// External hyperlink targets in first-use order; index `i` is relationship
        /// `rId(3 + i)` (rId1/rId2 are the fixed styles/footnotes parts).
        private(set) var hyperlinkURLs: [String] = []
        /// The external targets of the hyperlinks inside notes (L68), in first-use order: index `i` is relationship
        /// `rIdNote(i + 1)` of `word/_rels/footnotes.xml.rels`.
        private(set) var noteHyperlinkURLs: [String] = []

        func allocate() -> Int {
            defer { nextId += 1 }
            return nextId
        }

        func addFootnote(_ xml: String) {
            footnoteXMLs.append(xml)
        }

        /// Returns the relationship id for an external hyperlink target, allocating a
        /// new one (`rId3`+) on first use and reusing it for repeated URLs. The matching
        /// `<Relationship TargetMode="External">` entries are emitted by
        /// `documentRelsXML(hyperlinkURLs:)` after body rendering completes.
        func hyperlinkRelId(for url: String) -> String {
            if let index = hyperlinkURLs.firstIndex(of: url) {
                return "rId\(3 + index)"
            }
            hyperlinkURLs.append(url)
            return "rId\(3 + hyperlinkURLs.count - 1)"
        }

        /// The relationship id, in the notes part's relationships, for an external hyperlink inside a note (L68),
        /// allocating `rIdNote1`+ on first use and reusing it for a repeated address.
        func noteHyperlinkRelId(for url: String) -> String {
            if let index = noteHyperlinkURLs.firstIndex(of: url) { return "rIdNote\(index + 1)" }
            noteHyperlinkURLs.append(url)
            return "rIdNote\(noteHyperlinkURLs.count)"
        }

        /// The bytes of each figure image the body printed, in first-use order (#1516): index `i`
        /// is relationship ``figureRelId(_:)`` and part ``figureMediaPath(_:)``.
        private(set) var figureImages: [Data] = []
        /// The index each image was registered at, so a figure printed twice is stored once.
        private var figureIndexes: [FigureImageName: Int] = [:]

        /// The relationship id of the `index`th figure image.
        static func figureRelId(_ index: Int) -> String { "rIdFigure\(index + 1)" }

        /// The `index`th figure image's part, relative to `word/`.
        static func figureMediaPath(_ index: Int) -> String { "media/figure\(index + 1).png" }

        /// Registers `image`'s bytes and returns its index, the same one for a repeated image.
        func figureIndex(for image: FigureImageName, data: Data) -> Int {
            if let index = figureIndexes[image] { return index }
            figureImages.append(data)
            figureIndexes[image] = figureImages.count - 1
            return figureImages.count - 1
        }
    }

    // Accumulated run properties passed down during inline rendering
    private struct RunProps {
        var bold      = false
        var italic    = false
        var smallCaps = false
        var underline = false
        var strike    = false

        init(bold: Bool = false, italic: Bool = false, smallCaps: Bool = false,
             underline: Bool = false, strike: Bool = false) {
            self.bold = bold; self.italic = italic; self.smallCaps = smallCaps
            self.underline = underline; self.strike = strike
        }

        func rPrXML() -> String {
            var p = ""
            if bold      { p += "<w:b/>" }
            if italic    { p += "<w:i/>" }
            if smallCaps { p += "<w:smallCaps/>" }
            if underline { p += "<w:u w:val=\"single\"/>" }
            if strike    { p += "<w:strike/>" }
            return p.isEmpty ? "" : "<w:rPr>\(p)</w:rPr>"
        }

        func adding(bold: Bool = false, italic: Bool = false,
                    smallCaps: Bool = false, underline: Bool = false,
                    strike: Bool = false) -> RunProps {
            RunProps(bold: self.bold || bold, italic: self.italic || italic,
                     smallCaps: self.smallCaps || smallCaps,
                     underline: self.underline || underline, strike: self.strike || strike)
        }
    }

    /// The Word story a block prints into (#1414): the document body, or one note in `word/footnotes.xml`.
    ///
    /// A block prints the same way in both, except for the style of the paragraphs it makes. In the body a list's
    /// paragraphs are `Normal`, a heading `Heading3`, a table cell's paragraphs unstyled; in a footnote every one of
    /// them is a `FootnoteText` paragraph, so a list or table in a note prints at the note's size.
    private enum DocxStory {
        /// `word/document.xml`.
        case body
        /// One `<w:footnote>` in `word/footnotes.xml`.
        case footnote

        /// The style a paragraph the body gives `bodyStyle` takes in this story.
        func style(_ bodyStyle: String) -> String {
            self == .body ? bodyStyle : "FootnoteText"
        }

        /// A paragraph of a table cell holding `runs`: unstyled in the body, as a cell's paragraphs always printed,
        /// and a `FootnoteText` paragraph in a footnote.
        func cellParagraph(_ runs: String) -> String {
            self == .body ? "<w:p>\(runs)</w:p>" : "<w:p>\(Self.footnotePPr)\(runs)</w:p>"
        }

        /// The empty paragraph a table cell ending in a table must close on: `<w:p/>` in the body, and an empty
        /// `FootnoteText` paragraph in a footnote.
        var closingCellParagraph: String {
            self == .body ? "<w:p/>" : "<w:p>\(Self.footnotePPr)</w:p>"
        }

        /// The paragraph style an attachment's rule carries: none in the body, `FootnoteText` in a footnote.
        var rulePStyle: String {
            self == .body ? "" : "<w:pStyle w:val=\"FootnoteText\"/>"
        }

        /// The paragraph properties of a footnote paragraph, as the exporter has always written a note's.
        static let footnotePPr = "<w:pPr><w:pStyle w:val=\"FootnoteText\"/></w:pPr>"
    }

    /// Renders a `FRUSDocumentRenderModel` to Word paragraph XML.
    /// Pre-scans footnote labels to assign integer IDs, renders body nodes,
    /// then adds footnote bodies to `ctx`.
    ///
    /// - Parameters:
    ///   - tracker: When non-`nil`, highlight ranges are painted onto
    ///     body text as shaded runs (`<w:shd>`) as flat-text leaf content is emitted.
    ///     Always passed as `nil` into footnote rendering — footnote bodies fall
    ///     outside the flat-text coordinate space (`appendFlatText` only walks
    ///     `model.bodyNodes`), so highlight offsets never point into them.
    ///   - drawing: How the document's plan draws its text (L34): which notes print, the levels of its
    ///     headings and the label inside its first. A note that does not print is registered with no Word
    ///     id, so its call falls back to the volume's number as a superscript run, or to nothing for a note
    ///     the volume printed unnumbered (`FootnotePrinting.call(key:label:)`), as the web page draws it.
    private func renderModelToDocxParagraphs(
        _ model: FRUSDocumentRenderModel,
        ctx: DocxRenderContext,
        tracker: HighlightPaintTracker? = nil,
        drawing: CollectionDocumentPlan.TextDrawing
    ) -> String {
        textDrawing = drawing
        headingLabelPending = true
        defer { textDrawing = nil; headingLabelPending = false }
        // Pre-assign Word integer IDs to every footnote in this document. Skipped when
        // footnotes are gated off — an empty map routes every marker to the
        // superscript-label fallback and nothing references word/footnotes.xml.
        // #985: keyed on the footnote's DOM key, NOT its display label. Keying on the label
        // silently corrupted the export: an unnumbered source note was labelled "1" alongside the
        // real footnote 1 in 51,368 documents, so the second `allocate()` overwrote the first and
        // both footnote bodies registered against one Word id — every marker in the document then
        // resolved to the same note. Dropping the fabricated label (part (a)) would have made it
        // worse, collapsing every unnumbered note in a document onto the key "" (2,128 documents
        // have two or more; one has 28).
        //
        // #1496: a note that only another note cites — one printed inside a source note or a footnote — gets no Word
        // id. Word has no footnote in a footnote, so it prints inside its outer note's entry instead
        // (`footnoteXML`'s `nested`).
        let nested = Self.nestedFootnoteKeys(in: model)
        var footnoteIDMap: [String: Int] = [:]
        for note in model.footnotes {
            if case .footnoteBody(let id, _, _, let seq, _, _) = note {
                let key = FRUSRenderNode.footnoteDOMKey(id: id, sequentialNumber: seq)
                if drawing.footnotes.prints(key), !nested.contains(key) { footnoteIDMap[key] = ctx.allocate() }
            }
        }

        // Render body paragraphs, a call that the volume prints over the heading at the heading's end (L193).
        let bodyXML = blocksDocxXML(CollectionPageText.callsAtTheHeading(model.bodyNodes, notes: drawing.footnotes),
                                    story: .body, footnoteIDMap: footnoteIDMap, tracker: tracker)

        // Render footnote bodies and register with context — tracker: nil (see above).
        // With footnotes gated off the map is empty, so nothing registers.
        // Only the notes no Word footnote holds print inside another: one the body cites has its own entry.
        let nestedBodies = Self.footnoteBodiesByKey(model).filter { nested.contains($0.key) }
        for note in model.footnotes {
            if case .footnoteBody(let id, _, _, let seq, let label, let children) = note {
                let key = FRUSRenderNode.footnoteDOMKey(id: id, sequentialNumber: seq)
                guard let wordId = footnoteIDMap[key] else { continue }
                // L68: the bookmark a reference to this note lands on, at the document's first entry alone.
                let bookmark = citingDocument.flatMap {
                    noteBookmarks[CollectionCrossReferences.Note(number: $0.number, key: key)]
                }
                ctx.addFootnote(footnoteXML(id: wordId, label: label, children: children, nested: nestedBodies,
                                            bookmark: bookmark))
            }
        }

        return bodyXML
    }

    /// `nodes` one after another, each as `blockNodeToDocxXML` prints it in `story`, and the story's empty paragraph between
    /// two tables with nothing printed between them (``tableSeparator(after:before:story:)``). A page of the volume turning
    /// between two blocks prints nothing (#2077).
    private func blocksDocxXML(_ nodes: [FRUSRenderNode], story: DocxStory, footnoteIDMap: [String: Int],
                               tracker: HighlightPaintTracker? = nil) -> String {
        var xml = ""
        for node in nodes {
            if case .pageBreak = node { continue }
            let block = blockNodeToDocxXML(node, story: story, footnoteIDMap: footnoteIDMap, tracker: tracker)
            xml += Self.tableSeparator(after: xml, before: block, story: story) + block
        }
        return xml
    }

    /// The story's empty paragraph (`closingCellParagraph`, the one a table cell ending in a table closes on) where `block`
    /// opens on a table and `xml` closes on one, else nothing. Word joins two tables with nothing between them into one,
    /// and Pages 16 draws them touching.
    ///
    /// L107 wrote it where the volume's page turned between the two tables (decision 516): until then the paragraph that
    /// held the page's break kept them apart, and the 553 volumes' documents hold 58 such turns in 28 volumes. L112 writes
    /// it between any two (L107's finding (b), answer 223): exported, the documents print 219 more pairs of tables with
    /// nothing between them, in 79 volumes, 214 that the volume prints together and 5 where a page turned between two
    /// tables inside a `<p>`, whose content `paragraphsDocx` joins; `frus1955-57v06`'s d19 holds one. Where the second
    /// table prints its caption first, as one short enough for a page does (L94), the caption keeps the two apart.
    private static func tableSeparator(after xml: String, before block: String, story: DocxStory) -> String {
        xml.hasSuffix("</w:tbl>\n") && block.hasPrefix("    <w:tbl>") ? "    \(story.closingCellParagraph)\n" : ""
    }

    /// Converts a block render node to one or more `<w:p>` XML strings.
    ///
    /// - Parameters:
    ///   - story: The body, or a footnote (#1414): in a footnote each paragraph the block makes is a
    ///     `FootnoteText` paragraph (`DocxStory.style(_:)`).
    ///   - tracker: Threaded through to inline-run rendering so highlight
    ///     spans can be painted onto leaf text. `nil` for footnote-body rendering.
    private func blockNodeToDocxXML(_ node: FRUSRenderNode, story: DocxStory, footnoteIDMap: [String: Int],
                                     tracker: HighlightPaintTracker? = nil) -> String {
        /// Each child of a container block, in the same story: two tables a page's turn stood between kept two.
        func children(_ c: [FRUSRenderNode]) -> String {
            blocksDocxXML(c, story: story, footnoteIDMap: footnoteIDMap, tracker: tracker)
        }
        switch node {
        // #1371 review: each paragraph-like block prints through `paragraphsDocx`, so a list, table
        // or `<p>` inside it prints — and advances the tracker — instead of vanishing.
        case .heading(let c):
            // In the body, the plan's level and, inside the document's first heading, its label (L34: *As
            // published:* under a title of the author's), a run outside the tracker's walk.
            guard story == .body, let drawing = textDrawing else {
                return paragraphsDocx(c, props: RunProps(), printsEmpty: false, story: story,
                                      footnoteIDMap: footnoteIDMap, tracker: tracker) {
                    wPara(runs: $0, styleId: story.style("Heading3"))
                }
            }
            var lead = ""
            if headingLabelPending, let label = drawing.headingLabel, !label.isEmpty {
                lead = "<w:r><w:rPr><w:b w:val=\"0\"/></w:rPr><w:t xml:space=\"preserve\">\(escaped(label)) </w:t></w:r>"
            }
            headingLabelPending = false
            return paragraphsDocx(c, props: RunProps(), lead: lead, printsEmpty: false, story: story, footnoteIDMap: footnoteIDMap,
                                  tracker: tracker) {
                wParaXML(pPr: Self.paragraphProperties("Heading3", level: drawing.headingLevel), runs: $0)
            }
        case .dateline(let c):
            return paragraphsDocx(c, props: RunProps(italic: true), printsEmpty: false, story: story, footnoteIDMap: footnoteIDMap,
                                  tracker: tracker) {
                wPara(runs: $0, styleId: story.style("Dateline"))
            }
        case .salutation(let c), .paragraph(let c):
            return paragraphsDocx(c, props: RunProps(), printsEmpty: false, story: story,
                                  footnoteIDMap: footnoteIDMap, tracker: tracker) {
                wPara(runs: $0, styleId: story.style("Normal"))
            }
        case .letterOpener(let c), .letterCloser(let c):
            return letterDocxXML(c, story: story, footnoteIDMap: footnoteIDMap, tracker: tracker)
        case .editorialNoteBlock(let c):
            return children(c)
        case .attachmentBlock(_, let c):
            let sep = "    <w:p><w:pPr>\(story.rulePStyle)<w:pBdr><w:top w:val=\"single\" w:sz=\"6\" w:space=\"1\"/></w:pBdr></w:pPr></w:p>\n"
            return sep + children(c)
        case .attachmentHeading(let c):
            return paragraphsDocx(c, props: RunProps(), printsEmpty: false, story: story,
                                  footnoteIDMap: footnoteIDMap, tracker: tracker) {
                if story == .body, let drawing = self.textDrawing {
                    // One level below the volume's heading (J32), which under a title is one below the
                    // document's: no attachment's heading is the volume's peer.
                    return self.wParaXML(pPr: Self.paragraphProperties("AttachmentHeading",
                                                                       level: drawing.attachmentHeadingLevel),
                                         runs: $0)
                }
                return self.wPara(runs: $0, styleId: story.style("AttachmentHeading"))
            }
        case .titlePageBlock(let c):
            return children(c)
        case .tableBlock(let caption, let rows):
            return tableToDocxXML(rows, caption: caption, story: story, footnoteIDMap: footnoteIDMap, tracker: tracker)
        case .listBlock(let type, let heading, let items, let trailing):
            return listDocxXML(type: type, heading: heading, items: items, trailing: trailing,
                               indent: Self.listIndent, story: story, footnoteIDMap: footnoteIDMap, tracker: tracker)
        case .figureBlock(let figure):
            // #1516: none of a figure is flat text, so none of it is handed the tracker.
            return figureDocxXML(figure, story: story, footnoteIDMap: footnoteIDMap)
        case .printedMark(let c):
            // L173: nor are words of the book's own, a paragraph of the text's.
            return paragraphsDocx(c, props: RunProps(), printsEmpty: false, story: story,
                                  footnoteIDMap: footnoteIDMap, tracker: nil) {
                wPara(runs: $0, styleId: story.style("Normal"))
            }
        case .elementSpace:
            // `.elementSpace` separates two inline elements; between blocks it separates nothing.
            return ""
        case .footnoteBody:
            return "" // serialised separately via model.footnotes
        case .pageBreak:
            // A page of the volume turning is not a page of the export turning (#2077): between two blocks
            // it prints nothing, as a `<pb/>` in a run, a list or a note always has, and between two tables
            // the empty paragraph that keeps them two (`blocksDocxXML`). The export's pages break where its
            // own parts and the collection's choice ask: before the word cloud's page and before the body,
            // and before each document under a new page for each (`withPageBreakBefore(_:)`).
            return ""
        case .unknown(_, let c):
            return children(c)
        default:
            // Inline node at block level — wrap in Normal paragraph (split around any block it
            // holds, as a paragraph's content is).
            return paragraphsDocx([node], props: RunProps(), printsEmpty: false, story: story, footnoteIDMap: footnoteIDMap,
                                  tracker: tracker) {
                wPara(runs: $0, styleId: story.style("Normal"))
            }
        }
    }

    /// A letter's opening or closing (L193; L191's finding 7): each of its lines a paragraph, with the volume's breaks inside it,
    /// and each of its blocks as it prints anywhere (``CollectionPageText/letterParts(_:)``).
    ///
    /// A break that opens or ends a line prints nothing, since the paragraph's own edge breaks it already, and the space that
    /// whitespace normalisation leaves after a break goes too, as it goes after a split (`trimmingLeadingSpace(ofFirstRun:)`).
    /// Each comes off the XML after the tracker has counted it, so every highlight keeps its words.
    private func letterDocxXML(_ nodes: [FRUSRenderNode], story: DocxStory, footnoteIDMap: [String: Int],
                               tracker: HighlightPaintTracker?) -> String {
        let lineBreak = "<w:r><w:br/></w:r>"
        var xml = ""
        for part in CollectionPageText.letterParts(nodes) {
            switch part {
            case .block(let node):
                let block = blockNodeToDocxXML(node, story: story, footnoteIDMap: footnoteIDMap, tracker: tracker)
                xml += Self.tableSeparator(after: xml, before: block, story: story) + block
            case .line(let line):
                var lines = inlineRunsXML(line, props: RunProps(), footnoteIDMap: footnoteIDMap, tracker: tracker)
                    .components(separatedBy: lineBreak)
                    .map(Self.trimmingLeadingSpace(ofFirstRun:))
                while lines.first?.isEmpty == true { lines.removeFirst() }
                while lines.last?.isEmpty == true { lines.removeLast() }
                if !lines.isEmpty {
                    xml += wPara(runs: lines.joined(separator: lineBreak), styleId: story.style("Normal"))
                }
            }
        }
        return xml
    }

    // MARK: - Figures (#1516)

    /// A figure as paragraphs of its own: its head in italics, kept with what follows, as a table's caption is; its
    /// image; each caption; and an embedded video's link. In a footnote each is a `FootnoteText` paragraph.
    private func figureDocxXML(_ figure: FigureBlock, story: DocxStory, footnoteIDMap: [String: Int]) -> String {
        var xml = ""
        if let head = figure.head {
            let pPr = "<w:pPr><w:pStyle w:val=\"\(story.style("Normal"))\"/><w:keepNext/></w:pPr>"
            xml += wParaXML(pPr: pPr, runs: inlineRunsXML(head, props: RunProps(italic: true),
                                                          footnoteIDMap: footnoteIDMap))
        }
        if let image = figure.image {
            xml += wPara(runs: figureImageRunXML(image, figure: figure), styleId: story.style("Normal"))
        }
        for caption in figure.captions {
            xml += wPara(runs: inlineRunsXML(caption, props: RunProps(), footnoteIDMap: footnoteIDMap),
                         styleId: story.style("Normal"))
        }
        if let url = figure.videoURL {
            xml += wPara(runs: figureVideoRunsXML(url), styleId: story.style("Normal"))
        }
        return xml
    }

    /// A figure's image as one run: an inline drawing of its bytes, registered with the export's context — or the
    /// placeholder, when the image is not on the device, is no PNG, or the run is inside a footnote, whose part has no
    /// relationships to name an image by.
    private func figureImageRunXML(_ image: FigureImageName, figure: FigureBlock) -> String {
        let placeholder = "<w:r><w:t xml:space=\"preserve\">\(xmlEscaped(FigureBlock.missingImageLabel))</w:t></w:r>"
        guard footnoteDepth == 0, let ctx = renderContext,
              let data = figureImages.data(for: image),
              let pixels = FigureImagePNG.pixelSize(of: data) else { return placeholder }
        let index = ctx.figureIndex(for: image, data: data)
        let headText = figure.head.map { flatText(of: $0) } ?? ""
        return Self.figureDrawingRunXML(
            index: index, widthPx: pixels.width, heightPx: pixels.height,
            description: figure.imageDescription
                ?? (headText.isEmpty ? FigureBlock.genericImageDescription : headText))
    }

    /// The runs of an embedded video's link: a hyperlink to its page in the body; in a footnote, its words and the
    /// page's address as text.
    private func figureVideoRunsXML(_ url: URL) -> String {
        let label = xmlEscaped(FigureBlock.videoLinkLabel)
        guard footnoteDepth == 0, let ctx = renderContext else {
            return "<w:r><w:t xml:space=\"preserve\">\(label) \(xmlEscaped(url.absoluteString))</w:t></w:r>"
        }
        return "<w:hyperlink r:id=\"\(ctx.hyperlinkRelId(for: url.absoluteString))\">"
            + "<w:r><w:rPr><w:rStyle w:val=\"Hyperlink\"/></w:rPr><w:t xml:space=\"preserve\">\(label)</w:t></w:r>"
            + "</w:hyperlink>"
    }

    /// The inline-drawing run of the `index`th figure image. Two pixels to the point, as the PDF export prints one
    /// (EMUs: 914,400 per inch, so 6,350 per pixel), scaled down to fit a 6.5-inch column and an 8-inch page.
    static func figureDrawingRunXML(index: Int, widthPx: Int, heightPx: Int, description: String) -> String {
        var cx = widthPx * 6350
        var cy = heightPx * 6350
        let maxCX = 5_943_600, maxCY = 7_315_200
        if cx > maxCX {
            cy = cy * maxCX / cx
            cx = maxCX
        }
        if cy > maxCY {
            cx = cx * maxCY / cy
            cy = maxCY
        }
        let wp = "http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing"
        let a = "http://schemas.openxmlformats.org/drawingml/2006/main"
        let pic = "http://schemas.openxmlformats.org/drawingml/2006/picture"
        // Unique in the document: the word cloud's drawing is 1001.
        let id = 2000 + index
        let descr = description.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;").replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
        return "<w:r><w:drawing>"
            + "<wp:inline xmlns:wp=\"\(wp)\" distT=\"0\" distB=\"0\" distL=\"0\" distR=\"0\">"
            + "<wp:extent cx=\"\(cx)\" cy=\"\(cy)\"/>"
            + "<wp:docPr id=\"\(id)\" name=\"Figure \(index + 1)\" descr=\"\(descr)\"/>"
            + "<a:graphic xmlns:a=\"\(a)\"><a:graphicData uri=\"\(pic)\"><pic:pic xmlns:pic=\"\(pic)\">"
            + "<pic:nvPicPr><pic:cNvPr id=\"\(id)\" name=\"figure\(index + 1).png\"/><pic:cNvPicPr/></pic:nvPicPr>"
            + "<pic:blipFill><a:blip r:embed=\"\(DocxRenderContext.figureRelId(index))\"/>"
            + "<a:stretch><a:fillRect/></a:stretch></pic:blipFill>"
            + "<pic:spPr><a:xfrm><a:off x=\"0\" y=\"0\"/><a:ext cx=\"\(cx)\" cy=\"\(cy)\"/></a:xfrm>"
            + "<a:prstGeom prst=\"rect\"><a:avLst/></a:prstGeom></pic:spPr>"
            + "</pic:pic></a:graphicData></a:graphic></wp:inline></w:drawing></w:r>"
    }

    /// The left indent, in twentieths of a point, of a list at the top of a block, and the step
    /// each list nested in an item adds to its item's.
    private static let listIndent = 360

    /// A list, as Word paragraphs (#1371). The heading, each printed label and the list's other
    /// children print, but none of it is flat text, so none of it is handed the tracker — only
    /// the items are. An item prints through `paragraphsDocx`, its label (or its bullet) opening
    /// the first paragraph that holds text of its own: outside footnote bodies, 33,572 `<p>`s and
    /// 38,372 lists sit directly in an `<item>` in the corpus, and until the #1371 review Word
    /// printed none of them. A list nested in an item is indented one step further than the item.
    /// In a footnote (#1414) each of its paragraphs is a `FootnoteText` paragraph, indented the same.
    private func listDocxXML(type: String?, heading: [FRUSRenderNode]?, items: [ListItemEntry],
                             trailing: [ListLead], indent: Int, story: DocxStory, footnoteIDMap: [String: Int],
                             tracker: HighlightPaintTracker?) -> String {
        var xml = ""
        if let heading {
            xml += wPara(runs: inlineRunsXML(heading, props: RunProps(bold: true),
                                             footnoteIDMap: footnoteIDMap),
                         styleId: story.style("Normal"))
        }
        let itemPPr = "<w:pPr><w:pStyle w:val=\"\(story.style("Normal"))\"/><w:ind w:left=\"\(indent)\"/></w:pPr>"
        for (i, item) in items.enumerated() {
            let lead = listLeadDocx(item.lead, story: story, footnoteIDMap: footnoteIDMap)
            xml += lead.blocks
            // The printed label takes the bullet's place; an unlabelled item keeps it.
            let bullet = (type == "ordered") ? "\(i + 1). " : "• "
            let bulletRun = item.isLabelled ? "" : "<w:r><w:t xml:space=\"preserve\">\(bullet)</w:t></w:r>"
            xml += paragraphsDocx(item.children, props: RunProps(), lead: lead.runs + bulletRun,
                                  listIndent: indent + Self.listIndent, story: story,
                                  footnoteIDMap: footnoteIDMap, tracker: tracker) {
                wParaXML(pPr: itemPPr, runs: $0)
            }
        }
        let tail = listLeadDocx(trailing, story: story, footnoteIDMap: footnoteIDMap)
        xml += tail.blocks
        if !tail.runs.isEmpty {
            xml += wPara(runs: tail.runs, styleId: story.style("Normal"))
        }
        return xml
    }

    /// What a run context holds, in document order, for `paragraphsDocx` (#1371 review).
    private enum DocxPiece {
        /// Runs that continue the paragraph being gathered.
        case runs(String)
        /// The end of that paragraph: a `<p>` inside the context starts one of the context's own.
        case paragraphBreak
        /// Whole paragraphs, or a table, printed between the context's own paragraphs.
        case blocks(String)
    }

    /// Prints `nodes` — the content of one paragraph, table cell or list item — as one or more
    /// Word paragraphs, each made by `paragraph` from its runs.
    ///
    /// Word cannot hold a paragraph inside a paragraph, and TEI can. Measured at corpus
    /// `550a8c5c5` over the 553 manifest volumes, in documents and outside footnote bodies:
    /// 91,332 `<p>`s sit in a `<quote>` inside a `<p>`; 53,759 lists sit directly in a `<p>` and
    /// 1,693 more in a `<quote>` there; 38,372 lists and 33,572 `<p>`s sit directly in an
    /// `<item>`, and 3,960 more `<p>`s in a `<quote>` there; 3,223 tables sit directly in a `<p>`;
    /// and a table cell directly holds a `<p>`, a table or a list 1,136 times. 68,897 documents
    /// hold at least one of these. The run path printed each of them through
    /// `inlineNodeRunXML`, whose block arm prints nothing and does not advance the highlight
    /// tracker, so each vanished from Word AND every highlight after it in the document shaded
    /// the wrong words. Blocks of these shapes sit inside footnote bodies too, and since #1414 a
    /// note prints through this function as well (`footnoteXML`, with `story` `.footnote`); no
    /// highlight moves for them, since footnote bodies are outside the flat text.
    ///
    /// Runs gather into a paragraph. A `<p>` in the context ends it and starts another, styled the
    /// same way — an item's second paragraph is the item's; any other block (a list, a table, a
    /// figure) ends it and prints as its own paragraphs through `blockNodeToDocxXML` (a list
    /// through `listDocxXML` at `listIndent`) in the same `story`, and the runs after it start
    /// another. Every piece is made in document order with the tracker, so the tracker stays in
    /// step with the flat text. `lead` — an item's label or bullet, or a note's number — opens the
    /// first paragraph that holds runs of its own, so an item that opens with a `<p>` prints its
    /// label beside that paragraph's words; before a list or table it prints on a line of its own.
    /// Every paragraph gathered after a split — a `<p>`'s edge or a printed block — opens on its
    /// first word, not on the space whitespace normalisation left before it
    /// (`trimmingLeadingSpace(ofFirstRun:)`).
    ///
    /// Content holding no block prints exactly as it always has: one paragraph of runs. Where it prints no run, a table
    /// cell and a list item still make their paragraph, since Word asks one of every cell and an item has its bullet; a
    /// block of the text makes none (`printsEmpty`; L191, #2396). About 188,000 of the series' 314,616 documents print
    /// their source note above their heading, as the volume prints the file number there, and its call prints nothing
    /// where the note prints once, in the *Source:* line: a paragraph of its own then stood empty over the heading.
    ///
    /// - Parameter printsEmpty: Whether content that prints no run makes a paragraph all the same.
    private func paragraphsDocx(_ nodes: [FRUSRenderNode], props: RunProps, lead: String = "",
                                listIndent: Int = DocxCollectionExporter.listIndent, printsEmpty: Bool = true,
                                story: DocxStory, footnoteIDMap: [String: Int], tracker: HighlightPaintTracker?,
                                paragraph: (String) -> String) -> String {
        guard nodes.contains(where: Self.holdsBlock) else {
            let runs = lead + inlineRunsXML(nodes, props: props, footnoteIDMap: footnoteIDMap, tracker: tracker)
            return runs.isEmpty && !printsEmpty ? "" : paragraph(runs)
        }
        let pieces = docxPieces(nodes, props: props, listIndent: listIndent, story: story,
                                footnoteIDMap: footnoteIDMap, tracker: tracker)
        var xml = ""
        var pendingLead = lead
        var runs = ""
        // Whether a split — a paragraph break or a printed block — has passed. Every paragraph
        // gathered after one is a paragraph the split opened.
        var afterSplit = false
        func closeParagraph() {
            guard !runs.isEmpty else { return }
            let body = afterSplit ? Self.trimmingLeadingSpace(ofFirstRun: runs) : runs
            runs = ""
            guard !body.isEmpty else { return }
            xml += paragraph(pendingLead + body)
            pendingLead = ""
        }
        for piece in pieces {
            switch piece {
            case .runs(let r):
                runs += r
            case .paragraphBreak:
                closeParagraph()
                afterSplit = true
            case .blocks(let b):
                // A block that prints nothing — a figure with no graphic — does not split the
                // paragraph around it.
                guard !b.isEmpty else { continue }
                closeParagraph()
                if !pendingLead.isEmpty {
                    xml += paragraph(pendingLead)
                    pendingLead = ""
                }
                xml += Self.tableSeparator(after: xml, before: b, story: story) + b
                afterSplit = true
            }
        }
        closeParagraph()
        if !pendingLead.isEmpty { xml += paragraph(pendingLead) }
        return xml
    }

    /// `runs` without the whitespace that opens its first run, for a paragraph a split opened
    /// (#1371 review, round 2). Whitespace normalisation keeps one space where the TEI had
    /// whitespace before a text node, so the words after a block — `</list> and nothing more.` —
    /// begin " and". In the paragraph they were written in, that space sat between two words;
    /// opening a Word paragraph of their own, it prints as a visible indent.
    ///
    /// Only the first run is touched, and only its leading spaces: the words inside it and every
    /// other run print as they were. A run that held nothing but the space is dropped rather than
    /// printed empty. The space comes off the XML after the tracker painted it, never off the text
    /// before, so the tracker still counts it, as the flat text does: a highlight that starts on
    /// the space shades the words after it, and every later highlight keeps its words. A first run
    /// holding no text — a footnote reference, a line break — leaves `runs` as it is.
    ///
    /// Since L68 a cross-reference's runs sit inside its `<w:hyperlink>`, so a paragraph or a note
    /// that opens on one (`frus1969-76v41` d76 fn 4, ` Document 71`) opens on the hyperlink: the
    /// space comes off the first run inside it, and a hyperlink left holding no run goes with it.
    private static func trimmingLeadingSpace(ofFirstRun runs: String) -> String {
        if runs.hasPrefix("<w:hyperlink "), let tagEnd = runs.range(of: ">") {
            let inside = trimmingLeadingSpace(ofFirstRun: String(runs[tagEnd.upperBound...]))
            let close = "</w:hyperlink>"
            return inside.hasPrefix(close) ? String(inside.dropFirst(close.count))
                : String(runs[..<tagEnd.upperBound]) + inside
        }
        guard runs.hasPrefix("<w:r>"), let runEnd = runs.range(of: "</w:r>") else { return runs }
        let run = runs[..<runEnd.upperBound]
        guard let open = run.range(of: "<w:t xml:space=\"preserve\">") ?? run.range(of: "<w:t>"),
              let close = run.range(of: "</w:t>", range: open.upperBound..<run.endIndex) else { return runs }
        let text = run[open.upperBound..<close.lowerBound]
        let kept = text.drop(while: { $0 == " " || $0 == "\t" })
        guard kept.startIndex != text.startIndex else { return runs }
        guard !kept.isEmpty else { return String(runs[runEnd.upperBound...]) }
        return String(runs[..<open.upperBound]) + kept + String(runs[close.lowerBound...])
    }

    /// `nodes` as `DocxPiece`s, in document order: runs for inline content, a paragraph break
    /// either side of each `<p>`, and whole blocks for the rest. An inline element holding a
    /// block is opened up and its formatting carried to the runs either side of the block.
    private func docxPieces(_ nodes: [FRUSRenderNode], props: RunProps, listIndent: Int, story: DocxStory,
                            footnoteIDMap: [String: Int], tracker: HighlightPaintTracker?) -> [DocxPiece] {
        var pieces: [DocxPiece] = []
        func open(_ c: [FRUSRenderNode], _ p: RunProps) {
            pieces += docxPieces(c, props: p, listIndent: listIndent, story: story,
                                 footnoteIDMap: footnoteIDMap, tracker: tracker)
        }
        for node in nodes {
            guard Self.holdsBlock(node) else {
                pieces.append(.runs(inlineNodeRunXML(node, props: props, footnoteIDMap: footnoteIDMap,
                                                     tracker: tracker)))
                continue
            }
            switch node {
            case .paragraph(let c):
                pieces.append(.paragraphBreak)
                open(c, props)
                pieces.append(.paragraphBreak)
            case .listBlock(let type, let heading, let items, let trailing):
                pieces.append(.blocks(listDocxXML(type: type, heading: heading, items: items,
                                                  trailing: trailing, indent: listIndent, story: story,
                                                  footnoteIDMap: footnoteIDMap, tracker: tracker)))
            case .boldText(let c): open(c, props.adding(bold: true))
            case .italicText(let c): open(c, props.adding(italic: true))
            case .smallCapsText(let c): open(c, props.adding(smallCaps: true))
            case .underlineText(let c): open(c, props.adding(underline: true))
            case .sicText(let c): open(c, props.adding(strike: true))
            case .suppliedText(let c):
                pieces.append(.runs("<w:r>\(props.rPrXML())<w:t>[</w:t></w:r>"))
                open(c, props)
                pieces.append(.runs("<w:r>\(props.rPrXML())<w:t>]</w:t></w:r>"))
            case .termText(let c), .corrText(let c), .unknown(_, let c),
                 .persNameLink(_, let c, _), .glossLink(_, let c, _), .crossRefLink(_, _, _, _, let c):
                open(c, props)
            default:
                pieces.append(.blocks(blockNodeToDocxXML(node, story: story, footnoteIDMap: footnoteIDMap,
                                                         tracker: tracker)))
            }
        }
        return pieces
    }

    /// Whether `node` is a block, or an inline element with a block somewhere inside it — content
    /// `inlineNodeRunXML` would print as nothing.
    static func holdsBlock(_ node: FRUSRenderNode) -> Bool {
        guard printsAsRuns(node) else { return true }
        switch node {
        case .boldText(let c), .italicText(let c), .smallCapsText(let c), .underlineText(let c),
             .termText(let c), .suppliedText(let c), .sicText(let c), .corrText(let c),
             .unknown(_, let c), .persNameLink(_, let c, _), .glossLink(_, let c, _),
             .crossRefLink(_, _, _, _, let c):
            return c.contains(where: holdsBlock)
        default:
            return false
        }
    }

    /// A list's labels and other non-item children for Word (#1371). `runs` open the item's own
    /// paragraph — a label and a space where the bullet would go, a footnote reference, a line
    /// break; `blocks` are whole paragraphs printed before it — a salute, a closer, a figure
    /// caption, in `story`'s style. None of it is handed the highlight tracker, since none of it is
    /// flat text.
    ///
    /// A page break is a run, and prints nothing: one between two items stays as silent as one
    /// inside an item always has, rather than splitting a numbered list with a hard page break.
    private func listLeadDocx(_ lead: [ListLead], story: DocxStory,
                              footnoteIDMap: [String: Int]) -> (blocks: String, runs: String) {
        var blocks = ""
        var runs = ""
        for part in lead {
            switch part {
            case .label(let children):
                runs += inlineRunsXML(children, props: RunProps(), footnoteIDMap: footnoteIDMap)
                runs += "<w:r><w:t xml:space=\"preserve\"> </w:t></w:r>"
            case .other(let nodes):
                for node in nodes {
                    // A figure between two items stands between them (#1516): as a run it would
                    // open the next item's line, ahead of that item's own label.
                    var isFigure = false
                    if case .figureBlock = node { isFigure = true }
                    if Self.printsAsRuns(node), !isFigure {
                        runs += inlineNodeRunXML(node, props: RunProps(), footnoteIDMap: footnoteIDMap)
                    } else {
                        blocks += blockNodeToDocxXML(node, story: story, footnoteIDMap: footnoteIDMap)
                    }
                }
            }
        }
        return (blocks, runs)
    }

    /// Whether `node` prints as runs inside a Word paragraph (`inlineNodeRunXML`) rather than as
    /// paragraphs of its own (`blockNodeToDocxXML`, whose inline twin prints a block node as
    /// nothing). Exhaustive on purpose, so a new render node has to be placed.
    private static func printsAsRuns(_ node: FRUSRenderNode) -> Bool {
        switch node {
        case .plainText, .boldText, .italicText, .smallCapsText, .underlineText, .termText,
             .suppliedText, .sicText, .corrText, .formulaText, .lineBreak, .footnoteMarker,
             .persNameLink, .glossLink, .crossRefLink, .pageBreak, .unknown, .elementSpace:
            return true
        case .figureBlock(let figure):
            // #1516: a figure that is an image alone is a run of the line it sits in — a
            // shipper's mark in a table cell stays in the cell's paragraph. One with a head or
            // captions prints as paragraphs of its own.
            return figure.isBare
        case .heading, .dateline, .letterOpener, .letterCloser, .salutation, .paragraph,
             .footnoteBody, .tableBlock, .listBlock, .editorialNoteBlock,
             .titlePageBlock, .attachmentBlock, .attachmentHeading, .printedMark:
            return false
        }
    }

    private func inlineRunsXML(_ nodes: [FRUSRenderNode], props: RunProps,
                                footnoteIDMap: [String: Int], tracker: HighlightPaintTracker? = nil) -> String {
        nodes.map { inlineNodeRunXML($0, props: props, footnoteIDMap: footnoteIDMap, tracker: tracker) }.joined()
    }

    /// Converts an inline render node to `<w:r>` run XML.
    ///
    /// - Parameter tracker: When non-`nil`, leaf content that contributes to the
    ///   flat-text coordinate space (`.plainText`, `.formulaText`, `.lineBreak`)
    ///   is split into separate runs at highlight boundaries via `runsXML(for:props:tracker:)`,
    ///   each carrying a `<w:shd>` when it falls within a highlight.
    ///   All other leaf/container cases simply thread `tracker` through unchanged.
    private func inlineNodeRunXML(_ node: FRUSRenderNode, props: RunProps,
                                   footnoteIDMap: [String: Int], tracker: HighlightPaintTracker? = nil) -> String {
        switch node {
        case .plainText(let s):
            guard !s.isEmpty else { return "" }
            return runsXML(for: s, props: props, tracker: tracker)
        case .boldText(let c):
            return inlineRunsXML(c, props: props.adding(bold: true), footnoteIDMap: footnoteIDMap, tracker: tracker)
        case .italicText(let c):
            return inlineRunsXML(c, props: props.adding(italic: true), footnoteIDMap: footnoteIDMap, tracker: tracker)
        case .smallCapsText(let c):
            return inlineRunsXML(c, props: props.adding(smallCaps: true), footnoteIDMap: footnoteIDMap, tracker: tracker)
        case .underlineText(let c):
            return inlineRunsXML(c, props: props.adding(underline: true), footnoteIDMap: footnoteIDMap, tracker: tracker)
        case .sicText(let c):
            return inlineRunsXML(c, props: props.adding(strike: true), footnoteIDMap: footnoteIDMap, tracker: tracker)
        case .suppliedText(let c):
            let rpr = props.rPrXML()
            let open  = "<w:r>\(rpr)<w:t>[</w:t></w:r>"
            let inner = inlineRunsXML(c, props: props, footnoteIDMap: footnoteIDMap, tracker: tracker)
            let close = "<w:r>\(rpr)<w:t>]</w:t></w:r>"
            return open + inner + close
        case .formulaText(let s):
            let ip = props.adding(italic: true)
            return runsXML(for: s, props: ip, tracker: tracker)
        case .lineBreak:
            // Advance the flat-position counter (the HTML serializer counts "\n"
            // for line breaks) without emitting a highlight — a bare <w:br/>
            // cannot itself be shaded, so we just keep offsets aligned.
            _ = tracker?.partition("\n")
            return "<w:r><w:br/></w:r>"
        case .footnoteMarker(let id, _, let seq, let label):
            let key = FRUSRenderNode.footnoteDOMKey(id: id, sequentialNumber: seq)
            guard let wordId = footnoteIDMap[key] else {
                // No Word footnote: a note printed inside another (#1496), whose call prints its label as
                // superscript text, a bullet for one the volume printed unnumbered; or a note that does not
                // print (L34), whose call is the volume's number as text, and nothing where it printed none.
                if case .omitted = (textDrawing?.footnotes ?? .all).call(key: key, label: label) { return "" }
                return superscriptLabelRun(label)
            }
            // The volume's number is the mark (#2001): Word's own count disagreed with it wherever a volume's
            // notes run on across documents. A custom mark follows the reference, and its note opens on it.
            return "<w:r><w:rPr><w:rStyle w:val=\"FootnoteReference\"/></w:rPr>"
                + "<w:footnoteReference w:customMarkFollows=\"1\" w:id=\"\(wordId)\"/>"
                + "<w:t xml:space=\"preserve\">\(xmlEscaped(Self.footnoteMark(label)))</w:t></w:r>"
        case .termText(let c), .corrText(let c):
            return inlineRunsXML(c, props: props, footnoteIDMap: footnoteIDMap, tracker: tracker)
        case .persNameLink(_, let c, _), .glossLink(_, let c, _):
            return inlineRunsXML(c, props: props, footnoteIDMap: footnoteIDMap, tracker: tracker)
        case .crossRefLink(let target, _, let broken, _, let c):
            // L68: a hyperlink where the web page's reference is a link, around its words, a link inside it written as
            // its words, since Word nests no hyperlink; its words alone where it leads nowhere, the links inside them
            // each by this rule, as the web page's reference gives way to them.
            if broken == nil, let attributes = crossReferenceHyperlinkAttributes(target) {
                return "<w:hyperlink \(attributes) w:history=\"1\">"
                    + inlineRunsXML(FRUSRenderNodeHTMLSerializer.withoutLinks(c), props: props,
                                    footnoteIDMap: footnoteIDMap, tracker: tracker)
                    + "</w:hyperlink>"
            }
            return inlineRunsXML(c, props: props, footnoteIDMap: footnoteIDMap, tracker: tracker)
        case .pageBreak:
            return ""
        case .elementSpace:
            // #1516 fold-in: the space between two inline elements. Not flat text, so the tracker
            // is not handed it: `runsXML` would advance the highlight position past it.
            return "<w:r>\(props.rPrXML())<w:t xml:space=\"preserve\"> </w:t></w:r>"
        case .figureBlock(let figure) where figure.isBare:
            // #1516: an image alone, as a run of its line (`printsAsRuns`). Not flat text.
            guard let image = figure.image else { return "" }
            return figureImageRunXML(image, figure: figure)
        case .unknown(_, let c):
            return inlineRunsXML(c, props: props, footnoteIDMap: footnoteIDMap, tracker: tracker)
        default:
            // A block in a run context. `paragraphsDocx` prints every block in a paragraph, cell,
            // item or footnote body before it can reach here (#1371 review, #1414); what still
            // does is a block inside a list's heading or label, or a table's caption (#1495; the
            // corpus's 216 captions hold none) — none of it flat text, and none of it handed the
            // tracker — and it prints nothing.
            return ""
        }
    }

    /// Splits `text` into one or more `<w:r>` runs at highlight boundaries, shading
    /// (`<w:shd>`) the spans that fall within an `ExportHighlight`.
    /// When `tracker` is `nil` or inactive, emits a single run with no highlight markup
    /// (preserving the exact prior output for non-highlighted exports).
    private func runsXML(for text: String, props: RunProps, tracker: HighlightPaintTracker?) -> String {
        guard !text.isEmpty else { return "" }
        guard let tracker, tracker.isActive else {
            return "<w:r>\(props.rPrXML())<w:t xml:space=\"preserve\">\(xmlEscaped(text))</w:t></w:r>"
        }
        var xml = ""
        for (range, color) in tracker.partition(text) {
            let chunk = String(text[range])
            guard !chunk.isEmpty else { continue }
            let rPr = highlightedRPrXML(props: props, color: color)
            xml += "<w:r>\(rPr)<w:t xml:space=\"preserve\">\(xmlEscaped(chunk))</w:t></w:r>"
        }
        return xml
    }

    /// Builds `<w:rPr>` XML combining `props`' formatting flags with the shading of a highlight in
    /// the given color, if any.
    ///
    /// Shading and not Word's highlighter (`<w:highlight>`), whose sixteen colors are fixed (row L207). Word's
    /// highlighter button doesn't take it off; its Shading button does.
    ///
    /// The words are in Word's automatic color, which is black on every tint, as they are on the reader's page and the web
    /// page. The one style with a color of its own that a highlight falls in is *Dateline*, whose gray is 3.47:1 on purple.
    private func highlightedRPrXML(props: RunProps, color: HighlightColor?) -> String {
        var inner = ""
        if props.bold      { inner += "<w:b/>" }
        if props.italic    { inner += "<w:i/>" }
        if props.smallCaps { inner += "<w:smallCaps/>" }
        // In the order Word's schema has them: the color after a deletion's line, and before an underline.
        if props.strike    { inner += "<w:strike/>" }
        if color != nil    { inner += "<w:color w:val=\"auto\"/>" }
        if props.underline { inner += "<w:u w:val=\"single\"/>" }
        if let color { inner += "<w:shd w:val=\"clear\" w:color=\"auto\" w:fill=\"\(color.tint.onWhiteHex)\"/>" }
        return inner.isEmpty ? "" : "<w:rPr>\(inner)</w:rPr>"
    }

    /// A table's printed caption (#1495) as the paragraph before its table, or nothing when the table has none.
    ///
    /// Italic, as history.state.gov prints a table's head, and `keepNext`, so a page never ends on the caption with its
    /// table on the next. A body paragraph is `Normal`; in a footnote it is a `FootnoteText` paragraph, as every paragraph
    /// a block makes there is (`DocxStory`). The caption is not flat text, so it is not handed the tracker. A footnote
    /// in it prints its reference — how the corpus's 9 notes in captions reach Word.
    private func tableCaptionDocxXML(_ caption: [FRUSRenderNode]?, story: DocxStory,
                                     footnoteIDMap: [String: Int]) -> String {
        guard let caption else { return "" }
        let pPr = "<w:pPr><w:pStyle w:val=\"\(story.style("Normal"))\"/><w:keepNext/></w:pPr>"
        return wParaXML(pPr: pPr, runs: inlineRunsXML(caption, props: RunProps(italic: true),
                                                      footnoteIDMap: footnoteIDMap))
    }

    /// A table under its printed caption, if it has one, as a `<w:tbl>` whose cells print their content through
    /// `paragraphsDocx` in `story`: in a footnote (#1414) each cell paragraph is a `FootnoteText` paragraph.
    ///
    /// The caption is the paragraph before the table, kept with it (`tableCaptionDocxXML`), unless the table may run
    /// past a page (``estimatedLines(ofRows:gridWidths:)`` over ``longTableLines``): then it is the table's first row
    /// (``captionRowXML(runs:columns:paragraphProperties:style:)``, L94), kept with the rows after it and not with the
    /// whole table, which Pages 16 read a kept caption as.
    private func tableToDocxXML(_ rows: [[TableCell]], caption: [FRUSRenderNode]? = nil, story: DocxStory,
                                 footnoteIDMap: [String: Int], tracker: HighlightPaintTracker? = nil) -> String {
        // L88: the table's width and grid (`tableWidthAndGridXML(columnLengths:textWidth:)`).
        let lengths = Self.columnLengths(of: rows)
        let frame = Self.tableWidthAndGridXML(columnLengths: lengths, textWidth: tableTextWidth)
        let gridWidths = Self.gridColumnWidths(columnLengths: lengths, textWidth: tableTextWidth)
        let isLong = Self.estimatedLines(
            ofRows: rows.map { $0.map { (length: flatText(of: $0.children).count, span: $0.colSpan) } },
            gridWidths: gridWidths) > Self.longTableLines
        var xml = caption != nil && isLong && !gridWidths.isEmpty
            ? "" : tableCaptionDocxXML(caption, story: story, footnoteIDMap: footnoteIDMap)
        xml += "    <w:tbl>\n"
        xml += "      <w:tblPr>\(frame.width)<w:tblBorders>"
        for side in ["top", "left", "bottom", "right", "insideH", "insideV"] {
            xml += "<w:\(side) w:val=\"single\" w:sz=\"4\" w:space=\"0\" w:color=\"auto\"/>"
        }
        xml += "</w:tblBorders></w:tblPr>\n"
        xml += "      \(frame.grid)\n"
        // L94: a long table's caption is its first row, italic as the paragraph prints it.
        if let caption, isLong, !gridWidths.isEmpty {
            xml += Self.captionRowXML(runs: inlineRunsXML(caption, props: RunProps(italic: true),
                                                          footnoteIDMap: footnoteIDMap),
                                      columns: gridWidths.count, style: story.style("Normal"))
        }
        // L112: a row the volume marks as a label is kept whole and with the row after it, and the table's first such
        // rows are header rows, which Word repeats at the top of each page the table runs onto, as the caption's row is.
        var leading = true
        for row in rows {
            let label = !row.isEmpty && row.allSatisfy(\.inLabelRow)
            leading = leading && label
            xml += label ? "      <w:tr><w:trPr><w:cantSplit/>\(leading ? "<w:tblHeader/>" : "")</w:trPr>" : "      <w:tr>"
            for cell in row {
                var tcPr = ""
                if cell.colSpan > 1 { tcPr += "<w:gridSpan w:val=\"\(cell.colSpan)\"/>" }
                let tcPrXML = tcPr.isEmpty ? "" : "<w:tcPr>\(tcPr)</w:tcPr>"
                // A cell holding a `<p>`, a list or a table prints each (#1371 review). A cell must
                // end in a paragraph, and one ending in a nested table would not.
                var content = paragraphsDocx(cell.children, props: RunProps(), story: story,
                                             footnoteIDMap: footnoteIDMap, tracker: tracker) {
                    story.cellParagraph($0)
                }
                if !content.trimmingCharacters(in: .whitespacesAndNewlines).hasSuffix("</w:p>") {
                    content += story.closingCellParagraph
                }
                xml += "<w:tc>\(tcPrXML)\(label ? Self.keptWithNext(content) : content)</w:tc>"
            }
            xml += "</w:tr>\n"
        }
        xml += "    </w:tbl>\n"
        return xml
    }

    /// One note's `<w:footnote>` entry for `word/footnotes.xml`: the note's content as `FootnoteText` paragraphs,
    /// the first opening on the note's number.
    ///
    /// Before #1414 a note printed as ONE paragraph of runs, and a block in a run context prints nothing — so a
    /// paragraph quoted in the note's `<p>`, a list or a table in the note, vanished from Word while HTML and PDF
    /// printed it, and the note's own paragraphs ran together (`(Sprouse):“This letter`). Measured over the 553
    /// manifest volumes, counting every `<note>` in a document (a note nested in a note on its own): 2,076 `<p>`s sit
    /// in a `<quote>` inside a note's `<p>`, in 941 documents; notes hold 566 outermost lists (142 labelled) and 61
    /// outermost tables — 1,571 notes, in 1,409 documents, hold at least one of the three. 154 more quoted `<p>`s sit
    /// in a `<quote>` directly in a note (148) or in a `<cit>` there (6, in 3 notes), in 65 notes with no `<p>` of their
    /// own, and vanished the same way. 8,342 notes have two or more `<p>`s of their own and 1,069 have one beside words
    /// or elements of the note's own (`frus1944v01` d414 fn 80: `Counselor, Soviet Foreign Office. <p>Press
    /// Officer…`) — 9,411 notes, in 8,720 documents, whose paragraphs ran together into one.
    ///
    /// The note's children now print through `paragraphsDocx`, as a body paragraph's do, in the footnote story: each
    /// `<p>` is a paragraph of the note, each list, table or figure prints as its own paragraphs between them, every
    /// one of them `FootnoteText` (`DocxStory`). The number opens the first paragraph that holds words; a note that
    /// opens with a list or table — 13 in those volumes — prints its number on a line of its own. A note whose last
    /// block is a table — 21 do — closes on an empty paragraph, as a table cell ending in a table does, so the note
    /// never ends on the table. Every note takes the split, since the converter wraps a note of words in one
    /// paragraph. A note that holds one paragraph and no block prints the paragraph it always did, except that one
    /// whose words open on whitespace no longer prints that as a second space after its number, and neither does any
    /// other note: 8 notes open on whitespace. Five are bare words — one opening on the space itself, three inside an
    /// italic `<hi>` (` Ibid`) and one inside a `<ref>` (` Document 71`), since the trim cuts the first run whatever
    /// its formatting — and three open in their first `<p>`.
    ///
    /// **A note inside the note prints after it, in the same entry (#1496).** Word has no footnote in a footnote, and
    /// this wrote one: the inner note had a Word id of its own, and its marker printed inside the outer note as a
    /// `<w:footnoteReference>` in `word/footnotes.xml` — a footnote referenced only from another footnote. The
    /// 2026-09-27 triage measured, over the 553 manifest volumes, 349 notes in 342 documents inside another printed
    /// note, 343 of them inside a document's source note (`frus1951v01` d2's "President’s Secretary’s File."), the
    /// other 6 inside a footnote (`frus1950v01` d1's source note sits in one). So the note's markers print
    /// as their superscript labels — the note is printed with no footnote map, the arm's fallback — and each note
    /// only notes cite (`nested`, keyed by DOM key) follows the outer note as paragraphs of its own, opening on its
    /// superscript label, with any note inside IT after that. HTML and PDF are unchanged.
    private func footnoteXML(id: Int, label: String?, children: [FRUSRenderNode],
                             nested: [String: (label: String?, children: [FRUSRenderNode])],
                             bookmark: (id: Int, name: String)? = nil) -> String {
        // The note opens on the volume's number, the custom mark its call carries (#2001, L34), where it
        // opened on Word's count (`<w:footnoteRef/>`). L68: a note a reference leads to holds its bookmark around it.
        var refRun = "<w:r><w:rPr><w:rStyle w:val=\"FootnoteReference\"/></w:rPr>"
            + "<w:t xml:space=\"preserve\">\(xmlEscaped(Self.footnoteMark(label)))</w:t></w:r>"
        if let bookmark {
            refRun = "<w:bookmarkStart w:id=\"\(bookmark.id)\" w:name=\"\(bookmark.name)\"/>" + refRun
                + "<w:bookmarkEnd w:id=\"\(bookmark.id)\"/>"
        }
        let spacer = "<w:r><w:t xml:space=\"preserve\"> </w:t></w:r>"
        let paragraph = { (runs: String) in "        <w:p>\(DocxStory.footnotePPr)\(runs)</w:p>\n" }
        // #1516: inside a note, a figure's image and a video's link print as text.
        footnoteDepth += 1
        defer { footnoteDepth -= 1 }
        // An empty map: a marker in a note never prints a reference, only its label (#1496).
        var content = paragraphsDocx(children, props: RunProps(), lead: refRun + spacer, story: .footnote,
                                     footnoteIDMap: [:], tracker: nil, paragraph: paragraph)
        if !content.trimmingCharacters(in: .whitespacesAndNewlines).hasSuffix("</w:p>") {
            content += paragraph("")
        }
        // The notes this note cites and nothing else does, in the order it cites them, each followed by its own.
        var printed = Set<String>()
        func appendNested(citedIn nodes: [FRUSRenderNode]) {
            for marker in Self.footnoteMarkers(in: nodes) where printed.insert(marker.key).inserted {
                guard let inner = nested[marker.key] else { continue }
                content += paragraphsDocx(inner.children, props: RunProps(),
                                          lead: superscriptLabelRun(inner.label) + spacer, story: .footnote,
                                          footnoteIDMap: [:], tracker: nil, paragraph: paragraph)
                if !content.trimmingCharacters(in: .whitespacesAndNewlines).hasSuffix("</w:p>") {
                    content += paragraph("")
                }
                appendNested(citedIn: inner.children)
            }
        }
        appendNested(citedIn: children)
        return "      <w:footnote w:id=\"\(id)\">\n" + content + "      </w:footnote>\n"
    }

    /// The mark a printed note's call and its note carry in Word (L34): the number the volume printed, or the
    /// bullet the PDF draws for a note it printed unnumbered. The run of 2026-11-27 opened a note marked this
    /// way in Pages, which drew 44, 45 and the bullet at the call and at the note and no count of its own.
    static func footnoteMark(_ label: String?) -> String { label ?? "\u{2022}" }

    /// A footnote's label as a superscript run, the way a marker with no Word footnote prints — and, since #1496, the
    /// way a note printed inside another opens: the number the volume printed, or a bullet for a note it printed
    /// unnumbered (an empty `<w:t>` would be an invisible run rather than a marker).
    private func superscriptLabelRun(_ label: String?) -> String {
        "<w:r><w:rPr><w:vertAlign w:val=\"superscript\"/></w:rPr><w:t>\(xmlEscaped(label ?? "\u{2022}"))</w:t></w:r>"
    }

    /// Every footnote body in `model`, by its DOM key, with the label it prints (#1496).
    static func footnoteBodiesByKey(_ model: FRUSDocumentRenderModel)
        -> [String: (label: String?, children: [FRUSRenderNode])] {
        var bodies: [String: (label: String?, children: [FRUSRenderNode])] = [:]
        for note in model.footnotes {
            if case .footnoteBody(let id, _, _, let seq, let label, let children) = note {
                bodies[FRUSRenderNode.footnoteDOMKey(id: id, sequentialNumber: seq)] = (label, children)
            }
        }
        return bodies
    }

    /// The DOM keys of the notes in `model` that only another note cites (#1496): a marker inside some note's body,
    /// and none in the document's own text. Such a note gets no Word footnote of its own; it prints inside the note
    /// that cites it. A note the body cites keeps its footnote even where a note cites it too.
    static func nestedFootnoteKeys(in model: FRUSDocumentRenderModel) -> Set<String> {
        let citedByTheBody = Set(footnoteMarkers(in: model.bodyNodes).map(\.key))
        var citedByANote = Set<String>()
        for note in model.footnotes {
            if case .footnoteBody(_, _, _, _, _, let children) = note {
                citedByANote.formUnion(footnoteMarkers(in: children).map(\.key))
            }
        }
        return citedByANote.subtracting(citedByTheBody)
    }

    /// Every footnote marker in `nodes`, in reading order, with its DOM key and the label it prints — through every
    /// container a marker can sit in: inline formatting, links, a table's caption and cells, a list's heading, labels
    /// and items. A footnote body's own children are not walked, since its markers are that note's. Exhaustive on
    /// purpose, as `printsAsRuns` is, so a new render node has to be placed.
    static func footnoteMarkers(in nodes: [FRUSRenderNode]) -> [(key: String, label: String?)] {
        var markers: [(key: String, label: String?)] = []
        func walk(_ nodes: [FRUSRenderNode]) {
            for node in nodes {
                switch node {
                case .footnoteMarker(let id, _, let seq, let label):
                    markers.append((FRUSRenderNode.footnoteDOMKey(id: id, sequentialNumber: seq), label))
                case .heading(let c), .dateline(let c), .letterOpener(let c), .letterCloser(let c),
                     .salutation(let c), .paragraph(let c), .boldText(let c), .italicText(let c),
                     .smallCapsText(let c), .underlineText(let c), .termText(let c), .editorialNoteBlock(let c),
                     .suppliedText(let c), .sicText(let c), .corrText(let c), .titlePageBlock(let c),
                     .attachmentHeading(let c), .printedMark(let c):
                    walk(c)
                case .persNameLink(_, let c, _), .glossLink(_, let c, _), .crossRefLink(_, _, _, _, let c),
                     .attachmentBlock(_, let c), .unknown(_, let c):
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
                case .figureBlock(let figure):
                    // #1516: a figure's head and captions are converted like any inline content,
                    // so a note in one would carry its marker (none of the corpus's figures does).
                    walk(figure.head ?? [])
                    figure.captions.forEach(walk)
                case .footnoteBody, .plainText, .formulaText, .lineBreak, .pageBreak, .elementSpace:
                    break
                }
            }
        }
        walk(nodes)
        return markers
    }

    /// Builds `word/footnotes.xml` from collected footnote XML fragments.
    /// `word/_rels/footnotes.xml.rels` (L68): one external-hyperlink relationship for each address a note's reference
    /// links to, `rIdNote1`… in first-use order, the ids `DocxRenderContext.noteHyperlinkRelId(for:)` handed out.
    private func footnoteRelsXML(_ urls: [String]) -> String {
        let pfx  = "http://schemas.openxmlformats.org/package/2006/relationships"
        let oxml = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
        var rels = "<Relationships xmlns=\"\(pfx)\">"
        for (index, url) in urls.enumerated() {
            rels += "\n  <Relationship Id=\"rIdNote\(index + 1)\" Type=\"\(oxml)/hyperlink\" "
                + "Target=\"\(xmlEscaped(url))\" TargetMode=\"External\"/>"
        }
        return rels + "\n</Relationships>"
    }

    /// `word/footnotes.xml`: the separators, then each note. `declaresRelationships` (L68) declares the relationships
    /// namespace, which a note's link off the file names its relationship in; without one the part is as before.
    private func footnotesPartXML(_ footnoteXMLs: [String], declaresRelationships: Bool = false) -> String {
        let w = "http://schemas.openxmlformats.org/wordprocessingml/2006/main"
        let separators = """
              <w:footnote w:type="separator" w:id="-1">
                <w:p><w:pPr><w:pStyle w:val="FootnoteText"/></w:pPr><w:r><w:separator/></w:r></w:p>
              </w:footnote>
              <w:footnote w:type="continuationSeparator" w:id="0">
                <w:p><w:pPr><w:pStyle w:val="FootnoteText"/></w:pPr><w:r><w:continuationSeparator/></w:r></w:p>
              </w:footnote>
        """
        let body = footnoteXMLs.joined()
        let rNS = declaresRelationships
            ? " xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\"" : ""
        return "<w:footnotes xmlns:w=\"\(w)\"\(rNS)>\n\(separators)\n\(body)</w:footnotes>"
    }

    /// The contents list (L34): the plan's rows, each a paragraph linked to the bookmark at its entry
    /// (``bookmarked(_:row:)``), a document's opening on its number among the documents (#1993), and a
    /// row's lines in small type under it, linked to the same entry. A row carries no page number.
    ///
    /// **Until L34 the list was one `TOC` field** over the heading styles. Updated, such a field takes its
    /// rows from the headings, so no word of the plan's could stay: a *Header & Dateline* list would come
    /// back as citations, and a title's *As published:* line could not be in it (the design's §3.8). The
    /// design, and 1.0's comment on the field's `w:dirty`, had Word rebuild it on first open; in the run
    /// below neither application rebuilt a field so marked.
    ///
    /// **The Word and Pages run of 2026-11-27** (§12) opened two files, Pages by the session and Word, on
    /// Windows, by the owner. Rows linked to bookmarks kept their words and their links in both, each
    /// landing on its entry (in Word on a Ctrl-click), where a field over entries the exporter marked
    /// printed its stored rows, unlinked. A `PAGEREF` field at a row's end gave no page number in either:
    /// Pages printed its stored result, and Word printed none on open, none after Ctrl+A and F9, and
    /// offered no Update Field at it. So a row ends at its words, with no tab or leader before a number
    /// that never came (the owner's choice, *Drop the field*).
    ///
    /// - Parameter rows: The plan's rows.
    /// - Returns: The list's paragraphs.
    private func contentsXML(_ rows: [CollectionContentsRow]) -> String {
        guard !rows.isEmpty else {
            return styledPara("This collection has no entries.", styleId: "Normal")
        }
        var xml = ""
        for (index, row) in rows.enumerated() {
            let name = Self.bookmarkName(row: index + 1)
            let isDocument = row.number != nil
            let indent = (row.level - 1) * 360 + (isDocument ? 240 : 0)
            var runs = ""
            if let number = row.number {
                runs += "<w:r><w:t xml:space=\"preserve\">\(number). </w:t></w:r>"
            }
            runs += markdownItalicRunXML(row.text)
            xml += wParaXML(pPr: "<w:pPr><w:pStyle w:val=\"\(isDocument ? "TOC2" : "TOC1")\"/><w:ind w:left=\"\(indent)\"/></w:pPr>",
                            runs: "<w:hyperlink w:anchor=\"\(name)\" w:history=\"1\">\(runs)</w:hyperlink>")
            for line in row.lines {
                xml += wParaXML(pPr: "<w:pPr><w:pStyle w:val=\"TOC3\"/><w:ind w:left=\"\(indent + 240)\"/></w:pPr>",
                                runs: "<w:hyperlink w:anchor=\"\(name)\" w:history=\"1\">\(markdownItalicRunXML(line))</w:hyperlink>")
            }
        }
        return xml
    }

    /// The inline-image paragraph for the word cloud, sized to the content width.
    ///
    /// EMUs: 914,400 per inch; the renderer draws at scale 2 over a 96-dpi logical size, so
    /// one pixel is 9,525/2 EMU. Width is capped at 6.5" (5,943,600 EMU) preserving aspect —
    /// the letter-page content width the styles assume.
    ///
    /// - Parameters:
    ///   - widthPx: The image's width in pixels.
    ///   - heightPx: Its height in pixels.
    ///   - description: Its description, Word's alternative text, escaped for an attribute: the collection's own since
    ///     L55 (`CollectionWordCloud.imageDescription(locale:)`), and by default the sentence every collection had.
    static func cloudDrawingXML(widthPx: Int, heightPx: Int,
                                description: String = CollectionWordCloud.descriptionWithoutTerms) -> String {
        var cx = widthPx * 9525 / 2
        var cy = heightPx * 9525 / 2
        let maxCX = 5_943_600
        if cx > maxCX {
            cy = cy * maxCX / cx
            cx = maxCX
        }
        let wp = "http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing"
        let a = "http://schemas.openxmlformats.org/drawingml/2006/main"
        let pic = "http://schemas.openxmlformats.org/drawingml/2006/picture"
        return "    <w:p><w:r><w:drawing>\n"
        + "      <wp:inline xmlns:wp=\"\(wp)\" distT=\"0\" distB=\"0\" distL=\"0\" distR=\"0\">\n"
        + "        <wp:extent cx=\"\(cx)\" cy=\"\(cy)\"/>\n"
        + "        <wp:docPr id=\"1001\" name=\"Word cloud\" descr=\"\(description)\"/>\n"
        + "        <a:graphic xmlns:a=\"\(a)\">\n"
        + "          <a:graphicData uri=\"\(pic)\">\n"
        + "            <pic:pic xmlns:pic=\"\(pic)\">\n"
        + "              <pic:nvPicPr><pic:cNvPr id=\"1001\" name=\"wordcloud.png\"/><pic:cNvPicPr/></pic:nvPicPr>\n"
        + "              <pic:blipFill><a:blip r:embed=\"rIdCloud\"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill>\n"
        + "              <pic:spPr><a:xfrm><a:off x=\"0\" y=\"0\"/><a:ext cx=\"\(cx)\" cy=\"\(cy)\"/></a:xfrm>\n"
        + "                <a:prstGeom prst=\"rect\"><a:avLst/></a:prstGeom></pic:spPr>\n"
        + "            </pic:pic>\n"
        + "          </a:graphicData>\n"
        + "        </a:graphic>\n"
        + "      </wp:inline>\n"
        + "    </w:drawing></w:r></w:p>\n"
    }

    /// The word cloud's tables, under its drawing (L55; the Collections design's A12): each a caption in italics kept
    /// with its table, or, where the table may run past a page, its first row (L94, `captionRowXML`); a `<w:tbl>` ruled as a volume's tables are, titled for Word's accessibility (`w:tblCaption`),
    /// whose first row is a header row Word repeats at the top of each page it runs onto (`w:tblHeader`), its cells in
    /// bold, and a number to the right; then the sentences that go with it, as notes. A table with no columns is its
    /// caption and its sentences alone. The rows and sentences are `CollectionWordCloud.tables(locale:)`'s, which the
    /// web page and the PDF print too.
    ///
    /// - Parameter tables: The cloud's tables.
    /// - Returns: Their paragraphs and tables, in order.
    private func cloudTablesXML(_ tables: [CollectionWordCloud.Table]) -> String {
        var xml = ""
        for table in tables {
            let captionRuns = "<w:r><w:rPr><w:i/></w:rPr><w:t xml:space=\"preserve\">\(escaped(table.caption))</w:t></w:r>"
            // L88: the table's width and grid, each column counted by its header and its cells.
            let lengths = table.columns.indices.map { column in
                ([table.columns] + table.rows).map { $0.indices.contains(column) ? $0[column].count : 0 }.max() ?? 0
            }
            let gridWidths = Self.gridColumnWidths(columnLengths: lengths, textWidth: tableTextWidth)
            // L94: a table that may run past a page has its caption as its first row (`captionRowXML`), where the
            // paragraph kept with it took the whole table in Pages; a table of no columns is its caption alone.
            let isLong = !table.columns.isEmpty && Self.estimatedLines(
                ofRows: ([table.columns] + table.rows).map { $0.map { (length: $0.count, span: 1) } },
                gridWidths: gridWidths) > Self.longTableLines
            if !isLong {
                xml += wParaXML(pPr: "<w:pPr><w:pStyle w:val=\"Normal\"/><w:keepNext/><w:spacing w:before=\"240\"/></w:pPr>",
                                runs: captionRuns)
            }
            if !table.columns.isEmpty {
                let frame = Self.tableWidthAndGridXML(columnLengths: lengths, textWidth: tableTextWidth)
                xml += "    <w:tbl>\n"
                xml += "      <w:tblPr>\(frame.width)<w:tblBorders>"
                for side in ["top", "left", "bottom", "right", "insideH", "insideV"] {
                    xml += "<w:\(side) w:val=\"single\" w:sz=\"4\" w:space=\"0\" w:color=\"auto\"/>"
                }
                xml += "</w:tblBorders><w:tblCaption w:val=\"\(escaped(table.caption))\"/></w:tblPr>\n"
                xml += "      \(frame.grid)\n"
                if isLong {
                    xml += Self.captionRowXML(runs: captionRuns, columns: table.columns.count,
                                              paragraphProperties: "<w:spacing w:before=\"240\"/>", style: "Normal")
                }
                xml += "      <w:tr><w:trPr><w:tblHeader/></w:trPr>"
                for (index, column) in table.columns.enumerated() {
                    xml += cloudCellXML(column, numeric: table.numericColumns.contains(index), header: true,
                                        keepNext: isLong)
                }
                xml += "</w:tr>\n"
                for row in table.rows {
                    xml += "      <w:tr>"
                    for (index, cell) in row.enumerated() {
                        xml += cloudCellXML(cell, numeric: table.numericColumns.contains(index), header: false)
                    }
                    xml += "</w:tr>\n"
                }
                xml += "    </w:tbl>\n"
            }
            for note in table.notes {
                xml += styledPara(escaped(note), styleId: "CollectionNote")
            }
        }
        return xml
    }

    /// One cell of a word cloud's table: its text as one paragraph with no space after it, to the right in a column of
    /// numbers, and bold in the header row; kept with the next row where `keepNext`, as a long table's header row is
    /// (L94), so Word keeps the column headers with the first row under them.
    private func cloudCellXML(_ text: String, numeric: Bool, header: Bool, keepNext: Bool = false) -> String {
        "<w:tc><w:p><w:pPr>\(keepNext ? "<w:keepNext/>" : "")<w:spacing w:after=\"0\"/>"
            + "\(numeric ? "<w:jc w:val=\"right\"/>" : "")</w:pPr>"
            + "<w:r>\(header ? "<w:rPr><w:b/></w:rPr>" : "")<w:t xml:space=\"preserve\">\(escaped(text))</w:t></w:r></w:p></w:tc>"
    }

    // MARK: - XML Element Helpers

    /// Emits a styled paragraph whose text may contain `_span_` Markdown italic markers.
    ///
    /// Splits `text` on `_..._` patterns and emits alternating normal / italic runs so that
    /// `_Foreign Relations of the United States_` appears as italic text in Word/Pages/LibreOffice
    /// rather than literal underscores.
    ///
    /// - Parameters:
    ///   - text: Raw (un-escaped) source text with optional `_span_` markers.
    ///   - styleId: The Word paragraph style to apply.
    ///   - bold: When `true`, the base run properties include `<w:b/>`.
    private func markdownItalicRuns(_ text: String, styleId: String, bold: Bool = false,
                                    bookmark: Int? = nil) -> String {
        let runs = Self.bookmarked(markdownItalicRunXML(text, baseRPr: bold ? "<w:b/>" : ""), row: bookmark)
        return runs.isEmpty
            ? styledPara("", styleId: styleId)
            : wPara(runs: runs, styleId: styleId)
    }

    /// The name of the bookmark at the entry of the contents list's `row`th row (L34), which the row links to
    /// and whose page its field prints. Visible bookmark names, since Pages kept the links to them in the
    /// owner's run of 2026-11-27 (`frus_doc1` in the run's file).
    static func bookmarkName(row: Int) -> String { "frus_row_\(row)" }

    /// `runs` inside the bookmark of the contents list's `row`th row, or `runs` alone when `row` is `nil`.
    static func bookmarked(_ runs: String, row: Int?) -> String {
        guard let row else { return runs }
        return "<w:bookmarkStart w:id=\"\(row)\" w:name=\"\(bookmarkName(row: row))\"/>" + runs
            + "<w:bookmarkEnd w:id=\"\(row)\"/>"
    }

    /// The run-level core of `markdownItalicRuns` (Authoring Phase 6 review fix): emits
    /// alternating normal / italic `<w:r>` runs for `_span_` markers, with **no**
    /// enclosing `<w:p>` — for renderers that assemble their own paragraphs from
    /// multiple run groups (the generated-block rows, whose citations carry the
    /// formatter's `_Foreign Relations…_` series-title markers).
    ///
    /// - Parameters:
    ///   - text: Raw (un-escaped) source text with optional `_span_` markers.
    ///   - baseRPr: Run-property XML applied to every run (e.g. `<w:b/>`, a
    ///     `<w:rStyle w:val="Hyperlink"/>`, or the secondary-text colour/size pair);
    ///     italic spans append `<w:i/>` after it.
    /// - Returns: The run XML; empty when `text` is empty.
    private func markdownItalicRunXML(_ text: String, baseRPr: String = "") -> String {
        guard let regex = try? NSRegularExpression(pattern: "_([^_\\n]+)_") else {
            return "<w:r><w:rPr>\(baseRPr)</w:rPr><w:t xml:space=\"preserve\">\(xmlEscaped(text))</w:t></w:r>"
        }
        let ns = text as NSString
        let length = ns.length
        var runs = ""
        var lastEnd = 0

        for match in regex.matches(in: text, range: NSRange(location: 0, length: length)) {
            // Normal run before the italic span
            let beforeRange = NSRange(location: lastEnd, length: match.range.location - lastEnd)
            if beforeRange.length > 0 {
                let chunk = xmlEscaped(ns.substring(with: beforeRange))
                runs += "<w:r><w:rPr>\(baseRPr)</w:rPr><w:t xml:space=\"preserve\">\(chunk)</w:t></w:r>"
            }
            // Italic run for the matched span content
            let g1 = match.range(at: 1)
            if g1.location != NSNotFound, g1.length > 0 {
                let chunk = xmlEscaped(ns.substring(with: g1))
                runs += "<w:r><w:rPr>\(baseRPr)<w:i/></w:rPr><w:t xml:space=\"preserve\">\(chunk)</w:t></w:r>"
            }
            lastEnd = match.range.upperBound
        }
        // Trailing normal run
        if lastEnd < length {
            let chunk = xmlEscaped(ns.substring(from: lastEnd))
            runs += "<w:r><w:rPr>\(baseRPr)</w:rPr><w:t xml:space=\"preserve\">\(chunk)</w:t></w:r>"
        }
        return runs
    }

    /// Emits a styled paragraph with a single plain-text run.
    private func styledPara(_ text: String, styleId: String) -> String {
        "    <w:p>\n"
        + "      <w:pPr><w:pStyle w:val=\"\(styleId)\"/></w:pPr>\n"
        + "      <w:r><w:t xml:space=\"preserve\">\(text)</w:t></w:r>\n"
        + "    </w:p>\n"
    }

    /// Emits a paragraph with arbitrary run XML and an optional style.
    private func wPara(runs: String, styleId: String) -> String {
        wParaXML(pPr: "<w:pPr><w:pStyle w:val=\"\(styleId)\"/></w:pPr>", runs: runs)
    }

    /// One body paragraph with its whole `<w:pPr>` element given — a list item's carries an
    /// indent as well as a style.
    private func wParaXML(pPr: String, runs: String) -> String {
        "    <w:p>\n"
        + "      \(pPr)\n"
        + "      \(runs)\n"
        + "    </w:p>\n"
    }

    /// A structured summary's field as the runs of one paragraph: its label and colon in a bold run,
    /// then its text, every run italic when `italic` (a headnote's). A line break in the text, which a
    /// summary stored before 2026-10-31 can hold, prints as a space, as a headnote's always has.
    private func fieldRuns(_ field: StructuredSummaryDisplay.Field, italic: Bool) -> String {
        let slant = italic ? "<w:i/>" : ""
        var runs = "<w:r><w:rPr><w:b/>\(slant)</w:rPr><w:t xml:space=\"preserve\">\(escaped(field.label)):</w:t></w:r>"
        if !field.text.isEmpty {
            let text = field.text.replacingOccurrences(of: "\n", with: " ")
            let properties = italic ? "<w:rPr><w:i/></w:rPr>" : ""
            runs += "<w:r>\(properties)<w:t xml:space=\"preserve\"> \(escaped(text))</w:t></w:r>"
        }
        return runs
    }

    /// A plain summary's paragraph as runs: one, or one for each piece where the model set words in bold
    /// (`StructuredSummaryDisplay.pieces(_:)`, L197). A headnote's are italic, and a line break in one prints as a space, as
    /// it always has.
    private func summaryRuns(_ paragraph: String, isHeadnote: Bool) -> String {
        StructuredSummaryDisplay.pieces(paragraph).map { piece in
            let weight = (piece.isBold ? "<w:b/>" : "") + (isHeadnote ? "<w:i/>" : "")
            let properties = weight.isEmpty ? "" : "<w:rPr>\(weight)</w:rPr>"
            let words = isHeadnote ? piece.text.replacingOccurrences(of: "\n", with: " ") : piece.text
            return "<w:r>\(properties)<w:t xml:space=\"preserve\">\(escaped(words))</w:t></w:r>"
        }.joined()
    }

    /// Emits the headnote block (Authoring Phase 5): a small bold "Headnote" label paragraph followed by the
    /// abstract in italic runs, and the caption saying who wrote it. Paragraph breaks in the abstract split
    /// into separate paragraphs; a structured headnote (`format`) prints a paragraph per field, its label
    /// bold. It is written only where a headnote is stored: since L34 a requested headnote with nothing
    /// stored prints nothing (J10), where 1.0 printed the author an instruction in a file made for a reader.
    private func headnoteXML(_ line: CollectionDocumentPlan.Line) -> String {
        var xml = wPara(
            runs: "<w:r><w:rPr><w:b/></w:rPr><w:t xml:space=\"preserve\">\(escaped(line.label ?? ""))</w:t></w:r>",
            styleId: "Normal")
        if let fields = StructuredSummaryDisplay.fields(responseText: line.text, format: line.format) {
            for field in fields {
                xml += wPara(runs: fieldRuns(field, italic: true), styleId: "Normal")
            }
        } else {
            let paragraphs = line.text
                .components(separatedBy: "\n\n")
                .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            for para in paragraphs {
                xml += wPara(runs: summaryRuns(para.trimmingCharacters(in: .whitespacesAndNewlines), isHeadnote: true),
                             styleId: "Normal")
            }
        }
        // Attribution honors the headnote's authorship (Composer redesign): AI keeps the caption,
        // an AI-edited headnote discloses the edit, a user-written one shows none.
        if let attribution = line.attribution {
            xml += styledPara(escaped(attribution), styleId: "DocURL")
        }
        return xml
    }

    private func researchNoteHeadingPara(_ label: String) -> String {
        "    <w:p>\n"
        + "      <w:pPr><w:pStyle w:val=\"ResearchNote\"/></w:pPr>\n"
        + "      <w:r><w:rPr><w:b/></w:rPr>"
        + "<w:t xml:space=\"preserve\">\(escaped(label))</w:t></w:r>\n"
        + "    </w:p>\n"
    }

    private func escaped(_ text: String) -> String {
        xmlEscaped(text)
    }

    private func xmlEscaped(_ text: String) -> String {
        text
            .replacingOccurrences(of: "&",  with: "&amp;")
            .replacingOccurrences(of: "<",  with: "&lt;")
            .replacingOccurrences(of: ">",  with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    // MARK: - ZIP Writer

    private struct ZipEntry {
        let path: String
        let data: Data
    }

    private struct PreparedEntry {
        let pathBytes: Data
        let data: Data
        let crc: UInt32
        let size: UInt32
        var nameLen: UInt16 { UInt16(pathBytes.count) }
    }

    private func buildZip(_ entries: [ZipEntry]) -> Data {
        let prepared: [PreparedEntry] = entries.map { e in
            PreparedEntry(
                pathBytes: Data(e.path.utf8),
                data:      e.data,
                crc:       zipCRC32(e.data),
                size:      UInt32(e.data.count)
            )
        }

        var archive = Data()
        var offsets  = [UInt32]()

        for p in prepared {
            offsets.append(UInt32(archive.count))
            archive += pack32(0x04034b50)
            archive += pack16(20)
            archive += pack16(0)
            archive += pack16(0)    // stored
            archive += pack16(0)
            archive += pack16(0)
            archive += pack32(p.crc)
            archive += pack32(p.size)
            archive += pack32(p.size)
            archive += pack16(p.nameLen)
            archive += pack16(0)
            archive += p.pathBytes
            archive += p.data
        }

        let cdOffset = UInt32(archive.count)
        var centralDir = Data()
        for (i, p) in prepared.enumerated() {
            centralDir += pack32(0x02014b50)
            centralDir += pack16(20)
            centralDir += pack16(20)
            centralDir += pack16(0)
            centralDir += pack16(0)
            centralDir += pack16(0)
            centralDir += pack16(0)
            centralDir += pack32(p.crc)
            centralDir += pack32(p.size)
            centralDir += pack32(p.size)
            centralDir += pack16(p.nameLen)
            centralDir += pack16(0)
            centralDir += pack16(0)
            centralDir += pack16(0)
            centralDir += pack16(0)
            centralDir += pack32(0)
            centralDir += pack32(offsets[i])
            centralDir += p.pathBytes
        }

        archive += centralDir

        archive += pack32(0x06054b50)
        archive += pack16(0)
        archive += pack16(0)
        archive += pack16(UInt16(prepared.count))
        archive += pack16(UInt16(prepared.count))
        archive += pack32(UInt32(centralDir.count))
        archive += pack32(cdOffset)
        archive += pack16(0)

        return archive
    }

    private func pack16(_ v: UInt16) -> Data {
        withUnsafeBytes(of: v.littleEndian) { Data($0) }
    }

    private func pack32(_ v: UInt32) -> Data {
        withUnsafeBytes(of: v.littleEndian) { Data($0) }
    }

    private func zipCRC32(_ data: Data) -> UInt32 {
        let poly: UInt32 = 0xEDB8_8320
        var table = [UInt32](repeating: 0, count: 256)
        for n in 0..<256 {
            var c = UInt32(n)
            for _ in 0..<8 { c = (c & 1) == 1 ? poly ^ (c >> 1) : c >> 1 }
            table[n] = c
        }
        var crc: UInt32 = 0xFFFF_FFFF
        for byte in data {
            crc = table[Int((crc ^ UInt32(byte)) & 0xFF)] ^ (crc >> 8)
        }
        return ~crc
    }
}
