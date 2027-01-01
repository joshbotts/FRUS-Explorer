// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - CollectionItemHTMLRenderer

/// Shared per-item HTML renderer for collection content — the single code path that turns
/// a `CollectionExportItem` into an HTML fragment, used by BOTH `HTMLCollectionExporter`
/// (file export) and the live collection preview (Authoring Phase 2b).
///
/// Because both consumers call the exact same `itemHTML(_:)` function, the preview and the
/// HTML export cannot drift by construction: a new `CollectionExportItem` case added in a
/// later phase gets one HTML function here and appears identically in both surfaces.
///
/// The type is a pure string builder — no file I/O, no SwiftData access, no main-actor
/// requirement. Responsibilities:
///   - `itemHTML(_:)` — one item → one HTML fragment (heading / prose / document section).
///     Documents keep their stable `anchorId(doc:)` anchors (a later entry numbered), inline highlight injection
///     (via `FRUSRenderNodeHTMLSerializer`), body-depth handling, source-note and
///     research-note blocks — exactly as the HTML export has always emitted them.
///   - `headerHTML(metadata:)`, `tableOfContentsHTML(for:)` — the page header and ToC nav.
///   - `pageHTML(metadata:items:wordCloudPNGBase64:)` — assembles a complete standalone
///     HTML page (shared `<head>`/CSS + header + ToC + every item fragment) — the exporter
///     writes this string to disk; the preview loads it into a `WKWebView`.
///   - `embeddedCSS` — the shared stylesheet: the reader page's variables and document layer
///     (FRUSCoreKit's `ReaderPage`, which the app's `FRUSTheme.cssVariables` and
///     `HTMLTemplate.documentCSS` forward to) + collection layout + highlight + print layers.
///
/// Version history:
///   1.0 — Authoring Phase 2b: extracted verbatim from `HTMLCollectionExporter.buildHTML`
///          (v1.7) so the file exporter and the live preview share one item renderer
///   1.1 — Authoring Phase 2b (preview pane): `citationOnlyVolumeIds` — documents from
///          these volumes render a bordered citation card instead of a body (the live
///          preview's un-downloaded-volume treatment; exporters never set it, so export
///          output is unchanged)
///   1.2 — Authoring Phase 2b (preview-review fixes): `showsSummaryPlaceholders` — the
///          preview-only placeholder card for a `.summaryOnly` document with no stored
///          summary (exports still either attach a summary or throw); the preview-only
///          card CSS (citation card + summary placeholder) moved out of the shared
///          stylesheet into `previewCSS`, emitted only when a preview affordance is
///          configured — exported HTML is byte-identical to the pre-Phase-2b output
///   1.3 — Authoring Phase 4 (publication frame): leveled section headings
///          (level 1 → the exact pre-Phase-4 `<h2>`, 2/3 → stepped `<h3>`/`<h4>`);
///          nested ToC lists driven by heading levels (all-level-1 output unchanged);
///          title-page subtitle/author lines and the opt-in colophon footer, all
///          metadata-driven; the frame stylesheet (`frameCSS`) is emitted ONLY when a
///          frame feature is actually used, so a collection using none exports
///          byte-identically to the pre-Phase-4 output
///   1.4 — Authoring Phase 5: footnote inclusion keys off `options.includeFootnotes`
///          (previously `footnoteStyle == .all`; the caller-side nil-pair derivation
///          keeps every legacy tri-state value byte-identical); opt-in headnote block —
///          an italic abstract above the body, or a placeholder note when the entry
///          requested one and no summary is stored — with its stylesheet (`headnoteCSS`)
///          emitted ONLY when some document carries a headnote request
///   1.5 — Authoring Phase 5 (excerpts): `.excerpt` items render as a styled
///          `<figure class="excerpt-block">` — blockquote passage + source-citation
///          line, with a per-colour accent class when the source highlight's colour is
///          known — omitted from the ToC like prose; the stylesheet (`excerptCSS`) is
///          emitted ONLY when the item list contains an excerpt, so excerpt-free
///          collections keep exporting byte-identically
///   1.6 — Authoring Phase 5 (overrides + related documents): footnote, highlight, and
///          research-note gates honor the document's resolved per-entry override when
///          present (`doc.x ?? options.x` — nil payloads keep the collection-level
///          behavior bit-for-bit); a non-empty `relatedDocumentCitations` renders the
///          "See also:" line after the source note, with its stylesheet (`relatedCSS`)
///          emitted ONLY when some document carries the line
///   1.7 — Authoring Phase 6 (generated apparatus): `.generated` items render as a
///          titled `<section class="generated-block">` with a plain row list (text +
///          optional secondary text, linked when the row carries a URL, stepped by
///          indent level); ToCs list the block by title like a section. The stylesheet
///          (`generatedCSS`) is emitted ONLY when the item list contains a generated
///          block, so block-free collections keep exporting byte-identically
///   1.8 — Session 2026-07-03 (prose links): a prose span carrying a `.link` attribute
///          (the rich-text editor's Link control, round-tripped through RTF) renders as
///          an outermost `<a href>` around its formatted text; link-free prose is
///          byte-identical to the 1.7 output
///   1.9 — Session 2026-07-03 (AI attribution): every rendered generated summary — a
///          `.summaryOnly` body block or a filled headnote — carries the shared
///          `CollectionAIAttribution` caption line, with its stylesheet
///          (`attributionCSS`) emitted ONLY when some item actually renders one
///          (`usesAIAttribution`), so a summary-free collection exports byte-identically
///   1.10 — Collections Manager M3 (D4 + review finding 2): the document heading and the
///          citation-only preview card both render `doc.exportHeading` (title override when
///          set, else `citation.isEmpty ? title : citation`), so an entry's `titleOverride`
///          shows in the exported heading AND the un-downloaded preview card; byte-identical
///          to the prior output when no override is set
///   1.11 — #1392: the "See also:" line takes each citation's closing period off before
///          the "; " join (`CitationPunctuation`) and ends in one, instead of printing
///          "…, Document 3.; …"
///   1.12 — #1465: a heading with no text prints as "Untitled section", set apart by the preview stylesheet, in its
///          body element and its Contents row. Only the preview meets one — an export's resolve leaves it out — so
///          exported HTML is unchanged for every heading that has text
///   1.13 — 2026-10-09: #1602 — four of this layer's text colours reach 4.5:1 against the
///          backgrounds they are drawn on: the contents panel's page numbers and the
///          AI-attribution caption (#888 to #6e6e6e), the colophon and the "See also" label
///          (#777 to #757575), and the preview's citation-only card note (#a06a00 to #986500)
///   1.14 — 2026-10-25 (FRUS Explorer Light, S18a): a prose item carries the spans the resolver
///          decoded, which `proseHTML` renders as it rendered `CollectionProse`'s; the colophon is
///          dated by `CollectionExportMetadata.exportDate`, `nil` being now, as before
///   1.15 — 2026-10-25 (FRUS Explorer Light, S18a): moved to FRUSCoreKit, public. The stylesheet's
///          first two layers are `ReaderPage`'s, which `FRUSTheme.cssVariables` and
///          `HTMLTemplate.documentCSS` forward to, so the page is the same to the byte; a figure's
///          image comes from the `FigureImageSource` the host passes in (`figureImages`), where it
///          came from the app's `FigureImageStore.shared`, which the app now passes
///   1.16 — 2026-10-31: a structured summary, in a `.summaryOnly` body or a headnote, prints as its
///          fields (`StructuredSummaryDisplay`), a paragraph each opening with its label in
///          `<strong>`, where it printed its stored JSON; a `.general` summary prints as before
///   1.17 — L29 (#2000): a document's research notes print by `CollectionExportDocument.includesNotes(options:)`,
///          the rule BibTeX, RIS, the Zotero send and a shared file now carry them by; no change to the page
///   1.18 — L34: the page draws the export's plan (`CollectionExportPlan`). A document prints its plan's
///          lines in order: a title of the author's leads, with the citation as a line of its own and
///          *As published:* inside the volume's heading (#1998); the source note prints once (#1991); a
///          call whose note does not print is its number as text (#2007); each heading takes its level
///          in the collection's outline (J32); and a requested headnote with nothing stored prints
///          nothing, the preview alone showing its author the placeholder (J10). The contents list
///          writes its own numbers, the documents' alone (#1993), from the plan's rows
///   1.19 — L36 (#2004): a document entered twice is two places. Its second entry's anchor is the first's
///          with `_2` (`anchorIds(forDocuments:)`), its third's `_3`, and so for its section, its contents
///          row and its notes' ids, which the anchor scopes; a document entered once keeps its anchor
///   1.20 — L50: a block's line of coverage, a paragraph under its title in the rows' secondary style, and no list
///          where the line stands for its only row
///   1.21 — L45 (the Collections design's §5.3; J33): `marksParts`, which the Mac's live preview alone sets,
///          marks each line of a document's plan with its role and its name (`data-part`, `data-part-name`), the
///          text's elements in one element of their own, for *Show Parts*; a part is marked, never made a control.
///          An export never sets it, so its page is unchanged to the byte
///   1.22 — L48: the printed page's breaks between documents follow the collection's choice
///          (`printBreakCSS(for:)`), a stylesheet layer appended only where a choice is set
///   1.23 — L52 (decisions 174 and 202): a term's and a person's links lead to their rows on the page. A row of
///          *Abbreviations & Terms* or the Persons Index that something links to carries an anchor, made from its
///          volume and the editors' id (`placesOnPage(in:)`), and a document's text writes each link to the row the page
///          gives its id, or as its text where the page has none, as a name the editors did not tag always is
///          (`FRUSRenderNodeHTMLSerializer.ReferenceLinks.page`). Until L52 each was a `frusexplorer://` link that a
///          browser cannot follow, and an untagged name a link to `#`
///   1.24 — L55 (the Collections design's A12): `pageHTML(metadata:items:wordCloudPNGBase64:wordCloud:)` takes the
///          word cloud with its terms, and prints them under the image as tables with a header for each column, the
///          terms the image places and the same count's distinctive terms, with the lines that say what was counted
///          and ranked (`wordCloudHTML(base64:description:tables:)`, a stylesheet layer appended only with them); the
///          image's description names the terms it is led by. A cloud with no terms prints 1.0's figure to the byte
///   1.25 — L68 (decision 248's candidate): a cross-reference leads to the cited document's place on the page where the
///          collection holds it, a note's where its document prints it, and to its page on history.state.gov where the
///          collection does not hold it (`CollectionCrossReferences`, `crossReferenceAddresses(of:references:anchors:)`),
///          where it was the reader's `frusexplorer://doc/` link; one that leads nowhere is its words. And the word
///          cloud prints after the contents list, where Word and the PDF print it (#2089), not before
///   1.26 — L84 (#2131): `marksParts` marks the collection's own parts too (`CollectionFrontMatterPart`): the title, the
///          subtitle, the author line and the note on the title page (`headerHTML(metadata:)`), and the introduction,
///          the first item where `leadsWithIntroduction` says the assembly put one there. An export marks none, so its
///          page is unchanged to the byte
///   1.27 — L107: an index's *See* reference leads to its entry in the copy of the index it stands in (#2105): the
///          entry's id is scoped by that copy's anchor on the page, as a note's is (#985), and the reference's address
///          names it (`crossReferenceAddresses(of:at:references:anchors:)`). Printed, a note prints once, in the list
///          under its document's text, and its call prints (#2015): `printCSS` hides the notes' popovers on paper, where
///          it showed them and they kept the popover's fixed place, over the first page in WebKit and over every page in
///          Chromium, and it no longer hides the calls
///   1.28 — L112: a section's and a block's contents rows link to their headings, as a document's does (#2109): the
///          page gives each section's heading `id="section-N"` and each block's title `id="block-N"`, numbered in the
///          page's order, and the contents rows count alike (`sectionAnchor(_:)`, `blockAnchor(_:)`); a one-item
///          fragment carries none. Printed with no break chosen, the new page falls after each document's section, its
///          notes with it, where it fell after its text, and the list of notes may break across pages, its heading kept
///          with its first note (L107's finding (a), answer 222; `printCSS`)
///   1.29 — L134 (#2219): printed, a section's heading and a block of your own text are kept with what follows them, so
///          neither stands alone at the foot of a page or on a page of its own where the browser honours it (`printCSS`)
///   1.30 — 2026-12-19 (#2197): ``place``, where the host's volumes are: on a server, as the web edition's are, a
///          citation-only card says that the volume is not on this server, where the device's says it is not downloaded
///   1.31 — L191 (#2397): printed from Safari too, no page ends on a heading, and no document leaves a blank page after it
///          (`printCSS`); and a document's text keeps narrower side margins where the page is under 600 px wide (#2395;
///          `collectionExportCSS`). `marksParts` marks what the outline and Apparatus print too (#2426): a section's
///          heading and a note, each with its row (``entryIds``, `CollectionRowPart`), and the app's own lists, the
///          project's lines, the query log and the colophon (`CollectionApparatusPart`)
///   1.32 — L197 (the owner's answer 982): the words a model set in bold in a plain summary or headnote print in `<strong>`,
///          and none of its marks prints (`StructuredSummaryDisplay.pieces(_:)`)
///   1.33 — L193: the collection's own number over each document, where it numbers them (`numberCSS`), said once by VoiceOver:
///          inside the document's heading where a title or the citation leads, and in its region's name where the volume's
///          heading does. A page without numbers is unchanged to the byte. A table, a document's or the word cloud's, stands in
///          a box that scrolls by itself (`tableCSS`; L191's finding 9), where a wide one made the whole page scroll sideways
///          on a phone
///   1.34 — 2026-12-31 (row L207; the owner's answer 1062): a highlight's words, and the bar beside a quotation, are in the
///          reader's own seven colors (`FRUSRenderNodeHTMLSerializer.highlightCSS`, `excerptCSS`), where the page had four
///          of its own
///   1.35 — 2026-12-31 (row L201): the rules of a table's box are the reader's too, so they stand in `ReaderPage.tableBoxCSS`.
///          No exported byte changes
///   1.36 — L212: printed, no page ends on a document's number, title, citation and address with its text on the next, and the
///          *Source:* line and *See also* stay with the end of the text (`printCSS`)
public struct CollectionItemHTMLRenderer {

    /// Rendering options shared with the exporters — controls the ToC label style,
    /// footnote inclusion, inline highlight annotation, and research-note visibility.
    public let options: CollectionExportOptions

    /// Volume ids whose documents render as **citation-only cards** — a bordered card
    /// carrying the citation and a "Volume not downloaded" note — instead of a body.
    /// Set only by the live preview (whose `.preview` resolution yields empty bodies
    /// for un-downloaded volumes); exporters leave it empty, so the HTML export byte
    /// output is unaffected.
    public var citationOnlyVolumeIds: Set<String> = []

    /// When `true`, a `.summaryOnly` document with no stored summary renders a
    /// **summary-placeholder card** (styled like the citation card) noting that the
    /// summary will be generated at export, instead of an empty body. Set only by the
    /// live preview, whose `.preview` resolution never generates summaries; exporters
    /// leave it `false` — an `.export` resolve either attaches a summary or throws, so
    /// export output never contains the placeholder.
    public var showsSummaryPlaceholders: Bool = false

    /// Where a figure's image comes from (#1516): the page embeds each one's bytes, so an
    /// exported file carries its images and the preview draws them without the reader's scheme
    /// handler. The host's source: the app passes its `FigureImageStore.shared`, a test its own,
    /// and a renderer given none prints each figure's placeholder.
    public var figureImages: any FigureImageSource = NoFigureImages()

    /// When `true`, each line a document prints is marked as a **part** of its plan (L45; the Collections design's
    /// §5.3): its element carries `data-part`, the line's role (``CollectionDocumentPlan/Role``), and
    /// `data-part-name`, the role's ``CollectionDocumentPlan/Role/partName``. The text's elements, which the serializer
    /// writes as several, stand in one `<div>` that carries the mark; every other line is one element already, and is
    /// marked where it stands, so the lead heading stays its section's child (`section > .doc-lead`). The preview's
    /// two placeholders are marked as the lines they stand for: a requested headnote's as the headnote, a summary not
    /// yet written as the summary.
    ///
    /// **The collection's own parts are marked too** (L84; #2131), each with its ``CollectionFrontMatterPart``: the
    /// title, the subtitle, the author line and the note on the title page, where they stand outside every document's
    /// section, and the introduction, where ``leadsWithIntroduction`` says the items begin with it.
    ///
    /// **So is what stands between and around the documents** (L191; #2426): a section's heading and a note, each with its
    /// ``CollectionRowPart`` and the id of its row in Contents (``entryIds``), and what Apparatus adds, each with its
    /// ``CollectionApparatusPart``: the lists the app makes, the project's lines, the query log and the colophon. Two
    /// things are no part. Nothing in the app changes a passage, which is quoted as it was saved; and with *Show Parts* on
    /// a click on a part never follows its links, so a contents list that was one would lead nowhere.
    ///
    /// **A part is marked, never made a control** (the third review's J33): no role, no tab stop, no `<button>` around
    /// it, so its links and footnote calls stay what they were. Set only by the preview of a device that points, the
    /// Mac's and since L59 the iPad's, whose own script draws *Show Parts* over the marks and answers a click or a tap
    /// on a part; an export never sets it, so its page is unchanged to the byte, and so is the preview on iPhone.
    public var marksParts: Bool = false

    /// Whether the items begin with the collection's introduction (L84): the one prose item the assembly puts before
    /// every other (`CollectionContentAssembly.introductionItems(_:)`), which nothing in the items tells from a note
    /// block of the author's. Read only with ``marksParts``, to mark that item as the introduction; the preview sets it
    /// for a collection that has one, and an export never reads it.
    public var leadsWithIntroduction: Bool = false

    /// The entry each of the page's items was made from, in the items' order (`CollectionResolvedItem.entryId`; L191), read
    /// only with ``marksParts``: a section's heading and a note carry theirs (`data-row`), by which a click on one finds its
    /// row in Contents. A heading or a note with none is not marked, since nothing could be opened from it.
    public var entryIds: [UUID?] = []

    /// Where the host's volumes are (#2197), which a citation-only card's note names: on the reader's device, whose
    /// card says "Volume not downloaded", or on a server, as the web edition's are, whose card says "Volume not on this
    /// server". Read only with ``citationOnlyVolumeIds``, which an export leaves empty, so an export never reads it.
    public var place: LibraryPlace = .device

    /// `true` when any preview-only affordance is configured — the gate for emitting the
    /// preview-only card stylesheet (`previewCSS`). Exporters set neither property, so
    /// exported HTML stays byte-identical to the pre-preview output.
    private var isPreviewConfigured: Bool {
        showsSummaryPlaceholders || !citationOnlyVolumeIds.isEmpty
    }

    /// Creates a renderer with the given export options.
    ///
    /// - Parameter options: Rendering options; defaults preserve the standard export look.
    public init(options: CollectionExportOptions = CollectionExportOptions()) {
        self.options = options
    }

    // MARK: - Per-Item Fragment

    /// Renders one collection item to its HTML fragment — THE shared per-item function.
    ///
    /// - `.heading` → a level-stepped heading element with class `section-heading`:
    ///   level 1 → `<h2>` (byte-identical to the pre-Phase-4 output), level 2 → `<h3>`,
    ///   level 3 → `<h4>`. Out-of-range levels clamp defensively. A heading with no text — which only the preview
    ///   receives — prints as "Untitled section" (#1465).
    /// - `.prose` → a `<div class="prose-block">` of formatted paragraphs (or empty when
    ///   the payload decodes to nothing).
    /// - `.excerpt` → a `<figure class="excerpt-block">`: blockquote passage + a
    ///   source-citation line, with a colour-accent class when the source highlight's
    ///   colour is known (Authoring Phase 5).
    /// - `.generated` → a titled `<section class="generated-block">` with a plain row
    ///   list (Authoring Phase 6).
    /// - `.document` → a full `<section id="doc-…">` with citation heading, external link,
    ///   body (per the document's `bodyDepth`), highlights, source note, and research notes.
    ///
    /// - Parameters:
    ///   - item: The resolved item to render; a document takes the anchor of its first entry.
    ///   - number: A document's number in its collection, which prints where the collection numbers its documents (L193);
    ///     `nil`, the default, prints none, since an item alone does not say which it is.
    /// - Returns: An HTML fragment string (may be empty for an empty prose payload).
    public func itemHTML(_ item: CollectionExportItem, number: Int? = nil) -> String {
        let plan = CollectionExportPlan(items: [item], options: options, forPreview: isPreviewConfigured,
                                        firstNumber: number)
        // L68: a fragment is a page of one item, so a document's references lead to its own notes, or off the page.
        return itemHTML(plan.items[0], references: CollectionCrossReferences(plan: plan),
                        anchors: Self.anchorIds(forDocuments: [item].documents))
    }

    /// Renders one item of an export's plan: a document as its plan's lines, at the level its section
    /// gives it (L34), under `anchor`, its entry's place on the page (L36, #2004), with the page's rows that its
    /// terms and persons link to (L52), and the places and addresses its cross-references lead to (L68).
    ///
    /// - Parameters:
    ///   - planned: The item and its plan.
    ///   - anchor: A document's anchor on the page (`anchorIds(forDocuments:)`), `nil` for its first entry's; or a
    ///     section's heading's or a block's title's id on the page (#2109, L112), `nil` for none.
    ///   - places: The page's rows that links lead to (`placesOnPage(in:)`); none by default, so a term and a person
    ///     are plain text, as on a page with no block that lists them.
    ///   - references: Where the page's cross-references lead (`CollectionCrossReferences(plan:)`); by default none
    ///     leads onto the page, and each leads to history.state.gov or its own address.
    ///   - anchors: The page's documents' anchors, in their order (`anchorIds(forDocuments:)`), which a reference to
    ///     the page's document numbered *n* leads to the *n*th of; none by default.
    ///   - rowAnchors: For a block, each of its rows' anchors by the row's index; none by default.
    ///   - entryId: The entry a heading or a note was made from, which its mark carries (``entryIds``); none by default.
    /// - Returns: An HTML fragment string.
    func itemHTML(_ planned: CollectionExportPlan.Item, anchor: String? = nil, places: PlacesOnPage = PlacesOnPage(),
                  references: CollectionCrossReferences = CollectionCrossReferences(), anchors: [String] = [],
                  rowAnchors: [Int: String] = [:], entryId: UUID? = nil) -> String {
        switch planned.item {
        case .heading(let heading, let level):
            let tag = "h\(Self.clampedLevel(level) + 1)"   // level 1 → h2 (pre-Phase-4), 2 → h3, 3 → h4
            let id = anchor.map { " id=\"\(escaped($0))\"" } ?? ""
            return "<\(tag) class=\"\(Self.headingClass("section-heading", heading))\"\(id)\(rowMark(.sectionHeading, entryId: entryId))>"
                + "\(headingText(heading))</\(tag)>\n\n"
        case .prose(let prose):
            return proseHTML(prose, mark: rowMark(.noteBlock, entryId: entryId))
        case .excerpt(let excerpt):
            return excerptHTML(excerpt)
        case .generated(let block):
            return generatedBlockHTML(block, rowAnchors: rowAnchors, anchor: anchor)
        case .document(let doc):
            guard let plan = planned.document else { return "" }
            let place = anchor ?? Self.anchorId(doc: doc)
            return documentSectionHTML(doc, plan: plan, anchor: place,
                                       links: places.links(inVolume: doc.volumeId,
                                                           references: Self.crossReferenceAddresses(
                                                               of: doc, at: place, references: references,
                                                               anchors: anchors)))
        }
    }

    /// Renders a generated apparatus block (Authoring Phase 6): a titled section with a
    /// plain row list — per-block designed layouts are a later exporter-local upgrade.
    /// Rows render their text (linked when the row carries a URL), optional secondary
    /// text, and an `indent-{n}` class when nested.
    ///
    /// The block's line of coverage (L50) is a paragraph under the title, in the rows'
    /// secondary style (`generated-secondary`), so the stylesheet, and every page pinned
    /// without one, is unchanged; a block whose line stands for its only row prints no list.
    ///
    /// A row that links in the documents lead to (L52) carries its anchor as its `id`.
    ///
    /// - Parameters:
    ///   - block: The pre-resolved block payload.
    ///   - rowAnchors: Each row's anchor by its index, for the rows that links lead to.
    ///   - anchor: The title's id, which the block's contents row leads to (#2109, L112); `nil` for none.
    /// - Returns: The `<section class="generated-block …">…</section>` HTML fragment.
    private func generatedBlockHTML(_ block: CollectionGeneratedBlock, rowAnchors: [Int: String] = [:],
                                    anchor: String? = nil) -> String {
        var body = ""
        body += "<section class=\"generated-block generated-\(block.type.rawValue)\"\(apparatusMark(.block(block.type)))>\n"
        let id = anchor.map { " id=\"\(escaped($0))\"" } ?? ""
        body += "  <h2 class=\"generated-title\"\(id)>\(markdownItalics(escaped(block.title)))</h2>\n"
        if let line = block.coverageLine {
            body += "  <p class=\"generated-coverage generated-secondary\">\(markdownItalics(escaped(line)))</p>\n"
        }
        guard !block.rows.isEmpty else {
            body += "</section>\n\n"
            return body
        }
        body += "  <ul class=\"generated-rows\">\n"
        for (index, row) in block.rows.enumerated() {
            let indentClass = row.indentLevel > 0 ? " indent-\(min(row.indentLevel, 4))" : ""
            let id = rowAnchors[index].map { " id=\"\(escaped($0))\"" } ?? ""
            body += "    <li class=\"generated-row\(indentClass)\"\(id)>"
            if let url = row.url, !url.isEmpty {
                body += "<a href=\"\(escaped(url))\" target=\"_blank\" rel=\"noopener noreferrer\">"
                body += markdownItalics(escaped(row.text))
                body += "</a>"
            } else {
                body += markdownItalics(escaped(row.text))
            }
            if let secondary = row.secondaryText, !secondary.isEmpty {
                body += " <span class=\"generated-secondary\">\(markdownItalics(escaped(secondary)))</span>"
            }
            body += "</li>\n"
        }
        body += "  </ul>\n"
        body += "</section>\n\n"
        return body
    }

    /// Renders an excerpt item (Authoring Phase 5): the frozen passage as a blockquote
    /// (paragraphs split on blank lines, verbatim — no markdown transforms, the text is
    /// primary-source material) followed by the auto-citation source line. When the
    /// excerpt carries a known highlight colour, the figure gains an
    /// `excerpt-{color}` accent class; an empty citation omits the source line.
    ///
    /// - Parameter excerpt: The resolved excerpt payload.
    /// - Returns: The `<figure class="excerpt-block">…</figure>` HTML fragment.
    private func excerptHTML(_ excerpt: CollectionExportExcerpt) -> String {
        var classes = "excerpt-block"
        if let color = excerpt.color { classes += " excerpt-\(color.rawValue)" }
        var body = ""
        body += "<figure class=\"\(classes)\">\n"
        body += "  <blockquote>\n"
        let paragraphs = excerpt.text
            .components(separatedBy: "\n\n")
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        for para in paragraphs {
            body += "    <p>\(escaped(para.trimmingCharacters(in: .whitespacesAndNewlines)))</p>\n"
        }
        body += "  </blockquote>\n"
        if !excerpt.citation.isEmpty {
            body += "  <figcaption class=\"excerpt-source\">"
            body += markdownItalics(escaped(excerpt.citation))
            body += "</figcaption>\n"
        }
        body += "</figure>\n\n"
        return body
    }

    /// Defensively clamps a heading level to `1...CollectionOutline.maxLevel` — producers
    /// already emit outline-resolved levels, so this only guards direct callers.
    private static func clampedLevel(_ level: Int) -> Int {
        min(max(level, 1), CollectionOutline.maxLevel)
    }

    /// Whether a heading has no text once trimmed — a Section heading its author has not named (#1465).
    private static func isUntitled(_ heading: String) -> Bool {
        heading.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// The class list of a heading's element, body or Contents row: `base`, and `untitled-section` beside it for a
    /// heading with no text, which the preview's stylesheet sets apart (#1465).
    private static func headingClass(_ base: String, _ heading: String) -> String {
        isUntitled(heading) ? "\(base) untitled-section" : base
    }

    /// A heading's text as the page prints it, in its body element and its Contents row: its own, or "Untitled
    /// section" when it has none (#1465).
    ///
    /// Only the live preview meets an untitled heading — an export's resolve leaves it out
    /// (`CollectionContentResolver`, decision D4) — so the HTML export prints what it always did, and the preview shows
    /// its author a section they made and have not named, where it printed an empty heading and a Contents row of
    /// "1." and nothing.
    private func headingText(_ heading: String) -> String {
        Self.isUntitled(heading)
            ? escaped(CollectionEditorNaming.untitledSection)
            : markdownItalics(escaped(heading))
    }

    /// Renders a resolved document as a `<section>` fragment: its plan's lines in order (L34). The
    /// leading line (a title of the author's, or the citation linked to history.state.gov) is a heading
    /// at the level the document's section gives it; the volume's heading follows inside the text, or as
    /// a line of its own where the text does not print. A requested headnote with nothing stored prints
    /// nothing in an export (J10); the live preview shows its author the placeholder.
    ///
    /// - Parameters:
    ///   - doc: The pre-resolved document payload.
    ///   - plan: The document's plan.
    ///   - anchor: The section's id, its entry's own (#2004), which also scopes the ids of its notes.
    ///   - links: Where its text's term and person links lead, its volume's rows on the page (L52), and its
    ///     cross-references, their addresses (L68).
    /// - Returns: The document's `<section id="doc-…">…</section>` HTML fragment.
    private func documentSectionHTML(_ doc: CollectionExportDocument, plan: CollectionDocumentPlan,
                                     anchor: String, links: FRUSRenderNodeHTMLSerializer.ReferenceLinks) -> String {
        var body = ""
        // Where the volume's heading leads, the region is named by the short citation, apart from every other on the
        // page, which a reader moving by landmarks hears where the headings repeat (J16, L121).
        let region = plan.regionName.map { " aria-label=\"\(escaped($0))\"" } ?? ""
        body += "<section id=\"\(anchor)\"\(region)>\n"

        // The preview's own lines stand where the document's body begins: the missing headnote's
        // placeholder, then the citation-only card of a volume not downloaded, or the summary card of a
        // summary not yet generated. An export sets none of them.
        let citationOnly = citationOnlyVolumeIds.contains(doc.volumeId)
        var bodyBegun = false
        func beginBody() {
            guard !bodyBegun else { return }
            bodyBegun = true
            // L45: each placeholder is marked as the line it stands for. The citation-only card stands for no line.
            if plan.isHeadnoteMissing { body += headnoteMissingHTML(mark: partMark(.headnote)) }
            if citationOnly {
                body += citationOnlyCardHTML(doc)
            } else if doc.bodyDepth == .summaryOnly, showsSummaryPlaceholders,
                      !plan.lines.contains(where: { $0.role == .summary }) {
                body += summaryPlaceholderCardHTML(mark: partMark(.summary))
            }
        }

        // L193: the leading line's heading holds the collection's own number as well, so that a reader who moves by headings
        // hears it, once. On a page whose parts are marked, the number and the words after it are two parts, each marked for
        // itself, and the heading for neither.
        func leadHTML(level: Int, words: String, mark: String) -> String {
            guard let number = plan.numberLine else {
                return Self.headingHTML(level: level, cssClass: "doc-lead", content: words, attributes: mark)
            }
            let rest = mark.isEmpty ? words : "<span style=\"display: block\"\(mark)>\(words)</span>"
            return Self.headingHTML(level: level, cssClass: "doc-lead",
                                    content: "<span class=\"doc-number\"\(partMark(.number))>\(escaped(number.text))</span> "
                                        + rest)
        }

        for line in plan.lines {
            switch line.role {
            case .number, .title, .titleDateLine, .citation, .address, .headnote:
                break
            default:
                beginBody()
            }
            // L45: the line's mark as a part of the plan, where the Mac's preview asks for one; else nothing.
            let mark = partMark(line.role)
            switch line.role {
            case .number:
                // Where the volume's heading leads, the number stands above the small citation, and VoiceOver has said it with
                // the region's name; where a title or the citation leads, it is inside that heading (`leadHTML`).
                if plan.opening == .volumeHeading {
                    body += "  <p class=\"doc-number\" aria-hidden=\"true\"\(mark)>\(escaped(line.text))</p>\n"
                }
            case .title:
                body += "  " + leadHTML(level: line.headingLevel ?? plan.documentLevel,
                                        words: markdownItalics(escaped(line.text)), mark: mark) + "\n"
            case .titleDateLine:
                // The author's date line under their title (L43), drawn as a dateline is; its own class names it.
                body += "  <p class=\"dateline title-date-line\"\(mark)>\(escaped(line.text))</p>\n"
            case .citation:
                let text = markdownItalics(escaped(line.text))
                let linked = line.link.map {
                    "<a href=\"\(escaped($0))\" class=\"doc-ext-link\" target=\"_blank\" rel=\"noopener noreferrer\">\(text)</a>"
                } ?? text
                if let level = line.headingLevel {
                    body += "  " + leadHTML(level: level, words: linked, mark: mark) + "\n"
                } else {
                    body += "  <p class=\"doc-citation\"\(mark)>\(linked)</p>\n"
                }
            case .address:
                body += "  <p class=\"doc-url\"\(mark)>"
                body +=     "<a href=\"\(escaped(line.link ?? line.text))\" target=\"_blank\" rel=\"noopener noreferrer\">"
                body +=     "\(escaped(line.text))</a></p>\n"
            case .headnote:
                body += headnoteHTML(line, mark: mark)
            case .text:
                // A document whose volume is not downloaded has its card in the preview instead.
                guard !citationOnly else { break }
                // L45: the serializer writes the text as several elements, which one element holds to carry the mark.
                // No whitespace is added inside it, as the serializer adds none between its elements.
                if marksParts { body += "  <div\(mark)>" }
                if let drawing = line.drawing, let model = doc.renderModel {
                    // #985: this page carries many documents, and a footnote DOM key is only unique
                    // within one, so each document's ids are scoped by its anchor, its entry's own since
                    // #2004. #1516: a figure's image is embedded in the page, from the device's figure store.
                    let images = figureImages
                    // L52: a term and a person lead to their rows on the page, or are plain text.
                    body += FRUSRenderNodeHTMLSerializer(
                        idScope: "\(anchor)-",
                        figureImages: .embedded(load: { images.data(for: $0) }),
                        headings: .init(document: drawing.headingLevel, attachment: drawing.attachmentHeadingLevel,
                                        notes: drawing.notesHeadingLevel, label: drawing.headingLabel),
                        links: links, boxesTables: true
                    ).serialize(
                        model,
                        footnotes: drawing.footnotes,
                        highlights: drawing.appliesHighlights ? doc.highlights : []
                    )
                } else {
                    let paragraphs = line.text
                        .components(separatedBy: "\n\n")
                        .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                    for para in paragraphs {
                        body += "  <p>\(escaped(para.trimmingCharacters(in: .whitespacesAndNewlines)))</p>\n"
                    }
                }
                if marksParts { body += "</div>\n" }
            case .volumeHeading:
                let label = line.label.map { "<span class=\"as-published\">\(escaped($0)) </span>" } ?? ""
                body += "  " + Self.headingHTML(level: line.headingLevel ?? plan.documentLevel + 1,
                                                cssClass: "doc-heading", content: label + escaped(line.text),
                                                attributes: mark) + "\n"
            case .dateline:
                body += "  <p class=\"dateline\"\(mark)>\(escaped(line.text))</p>\n"
            case .summary:
                guard !citationOnly else { break }
                body += "  <div class=\"summary-block\"\(mark)>\n"
                body += "    <p class=\"summary-label\">\(escaped(line.label ?? ""))</p>\n"
                for para in summaryParagraphsHTML(line.text, format: line.format) {
                    body += "    <p>\(para)</p>\n"
                }
                // AI attribution (v1.9) — generated text is always labeled in exports,
                // mirroring the in-app "AI summary" badge.
                if let attribution = line.attribution {
                    body += "    <p class=\"ai-attribution\">\(escaped(attribution))</p>\n"
                }
                body += "  </div>\n"
            case .sourceNote:
                body += "  <p class=\"source-note\"\(mark)><strong>\(escaped(line.label ?? ""))</strong> "
                    + "\(escaped(line.text))</p>\n"
            case .seeAlso:
                body += "  <p class=\"see-also\"\(mark)><strong>\(escaped(line.label ?? ""))</strong> "
                    + "\(markdownItalics(escaped(line.text)))</p>\n"
            case .researchNote:
                body += "  <aside class=\"research-note\"\(mark)>\n"
                body += "    <strong>\(escaped(line.label ?? ""))</strong>\n"
                let noteParagraphs = line.text
                    .components(separatedBy: "\n\n")
                    .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                for para in noteParagraphs {
                    body += "    <p>\(markdownItalics(escaped(para.trimmingCharacters(in: .whitespacesAndNewlines))))</p>\n"
                }
                body += "  </aside>\n"
            }
        }
        beginBody()

        body += "</section>\n\n"
        return body
    }

    /// A heading element at `level`: `h1` to `h6`, or past six a paragraph with the heading role and its
    /// level (J32), as the serializer writes the document's own. `attributes`, written after the class, is the
    /// line's mark as a part (L45), or empty.
    static func headingHTML(level: Int, cssClass: String, content: String, attributes: String = "") -> String {
        let level = max(level, 1)
        if level <= 6 { return "<h\(level) class=\"\(cssClass)\"\(attributes)>\(content)</h\(level)>" }
        return "<p class=\"\(cssClass)\" role=\"heading\" aria-level=\"\(level)\"\(attributes)>\(content)</p>"
    }

    /// The attributes that mark a line of `role` as a part of its document's plan (L45): ` data-part="sourceNote"
    /// data-part-name="Source note"`, or nothing where ``marksParts`` is off, as it is in every export.
    func partMark(_ role: CollectionDocumentPlan.Role) -> String {
        guard marksParts else { return "" }
        return " data-part=\"\(role.rawValue)\" data-part-name=\"\(escaped(role.partName))\""
    }

    /// The citation-only card emitted (preview only) for a document whose volume is not
    /// downloaded: a bordered card with the document heading and a localized "Volume not
    /// downloaded" note. The *download* affordance is native (a bar above the preview's
    /// web view), never in-page JS.
    ///
    /// Uses `exportHeading` (M3, finding 2) so a `titleOverride` set on the entry shows here
    /// too — matching the heading the same document renders once its volume is downloaded and
    /// in the exported HTML/PDF/DOCX. When no override is set this is byte-identical to the
    /// former `citation.isEmpty ? title : citation`.
    ///
    /// - Parameter doc: The citation-only document (empty body, no render model).
    /// - Returns: The card's `<div class="citation-card">…</div>` HTML fragment.
    private func citationOnlyCardHTML(_ doc: CollectionExportDocument) -> String {
        let note = switch place {
        case .device: String(localized: "collection.preview.volumeNotDownloaded",
                             defaultValue: "Volume not downloaded — citation only")
        case .server: String(localized: "collection.preview.volumeNotDownloaded.server",
                             defaultValue: "Volume not on this server — citation only")
        }
        let citation = doc.exportHeading
        var body = ""
        body += "  <div class=\"citation-card\">\n"
        body += "    <p class=\"citation-card-citation\">\(markdownItalics(escaped(citation)))</p>\n"
        body += "    <p class=\"citation-card-note\">\(escaped(note))</p>\n"
        body += "  </div>\n"
        return body
    }

    /// The headnote block (Authoring Phase 5): a labeled, italic abstract rendered above the volume's
    /// words, and the caption that says who wrote it. It is drawn only where a headnote is stored: since
    /// L34 an export prints nothing for a requested headnote with nothing stored (J10), where 1.0 printed
    /// the author an instruction in a file made for a reader.
    ///
    /// - Parameters:
    ///   - line: The plan's headnote line: its text, the format it was written in, its label and its attribution.
    ///   - mark: Its mark as a part (L45), or empty.
    /// - Returns: The `<div class="headnote">…</div>` HTML fragment.
    private func headnoteHTML(_ line: CollectionDocumentPlan.Line, mark: String) -> String {
        var body = ""
        body += "  <div class=\"headnote\"\(mark)>\n"
        body += "    <p class=\"headnote-label\">\(escaped(line.label ?? ""))</p>\n"
        for para in summaryParagraphsHTML(line.text, format: line.format) {
            body += "    <p><em>\(para)</em></p>\n"
        }
        // The caption names who wrote the headnote (L58; decision 194): Apple Intelligence, a person by name, or a
        // person editing Apple Intelligence's draft; a person's headnote that names nobody has none. It keeps the
        // `ai-attribution` style it had when only Apple Intelligence's headnotes carried one.
        if let attribution = line.attribution {
            body += "    <p class=\"ai-attribution\">\(escaped(attribution))</p>\n"
        }
        body += "  </div>\n"
        return body
    }

    /// The live preview's placeholder for a requested headnote with nothing stored: the label, and a
    /// sentence telling the author how to fill it. An export never draws it (J10). `mark` is its mark as the
    /// headnote's part (L45), or empty.
    private func headnoteMissingHTML(mark: String) -> String {
        let label = String(localized: "collection.headnote.label", defaultValue: "Headnote")
        let missing = String(localized: "collection.headnote.missing",
                             defaultValue: "No stored summary for this document — generate one in the document view to fill this headnote.")
        return "  <div class=\"headnote\"\(mark)>\n"
            + "    <p class=\"headnote-label\">\(escaped(label))</p>\n"
            + "    <p class=\"headnote-missing\">\(escaped(missing))</p>\n"
            + "  </div>\n"
    }

    /// A stored summary's paragraphs, escaped, without their `<p>`: a structured summary's fields, each
    /// opening with its label in `<strong>` (`StructuredSummaryDisplay`), else the text's own
    /// paragraphs (split at blank lines and trimmed), as they printed before 2026-10-31, with the words the
    /// model set in bold in `<strong>` (L197).
    ///
    /// - Parameters:
    ///   - text: The summary's stored text.
    ///   - format: The format it was written in.
    /// - Returns: The inner HTML of each paragraph, in order.
    private func summaryParagraphsHTML(_ text: String, format: ResponseFormat) -> [String] {
        if let fields = StructuredSummaryDisplay.fields(responseText: text, format: format) {
            return fields.map { field in
                let label = "<strong>\(escaped(field.label)):</strong>"
                return field.text.isEmpty ? label : "\(label) \(escaped(field.text))"
            }
        }
        return text
            .components(separatedBy: "\n\n")
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .map { paragraph in
                StructuredSummaryDisplay.pieces(paragraph.trimmingCharacters(in: .whitespacesAndNewlines))
                    .map { $0.isBold ? "<strong>\(escaped($0.text))</strong>" : escaped($0.text) }.joined()
            }
    }

    /// The placeholder card emitted (preview only) for a `.summaryOnly` document with no
    /// stored summary: `.preview` resolution never generates summaries, so the preview
    /// shows a card (styled like the citation card) noting that the summary will be
    /// generated at export. Exports never reach this — an `.export` resolve either
    /// attaches a summary or throws before rendering.
    ///
    /// - Parameter mark: Its mark as the summary's part (L45), or empty.
    /// - Returns: The card's `<div class="summary-placeholder">…</div>` HTML fragment.
    private func summaryPlaceholderCardHTML(mark: String) -> String {
        let note = String(localized: "collection.preview.summaryPlaceholder",
                          defaultValue: "Summary will be generated at export")
        var body = ""
        body += "  <div class=\"summary-placeholder\"\(mark)>\n"
        body += "    <p class=\"summary-placeholder-note\">\(escaped(note))</p>\n"
        body += "  </div>\n"
        return body
    }

    // MARK: - Assembly

    /// Renders the collection header block: title `<h1>`, the optional Phase 4 title-page
    /// lines (subtitle, author) — emitted ONLY when set, so an unset collection's header
    /// is byte-identical to the pre-Phase-4 output — plus the optional collection note.
    ///
    /// With ``marksParts`` the title, the subtitle, the author line and the note are each marked as a part of the
    /// collection's own (L84), and the project's two lines as the part that the project stamp prints (L191).
    ///
    /// - Parameter metadata: The collection's display snapshot.
    /// - Returns: The `<header>…</header>` HTML fragment.
    public func headerHTML(metadata: CollectionExportMetadata) -> String {
        var body = ""
        body += "<header>\n"
        body += "  <h1\(frontMatterMark(.name))>\(escaped(metadata.name))</h1>\n"
        if let subtitle = metadata.subtitle, !subtitle.isEmpty {
            body += "  <p class=\"collection-subtitle\"\(frontMatterMark(.subtitle))>"
                + "\(markdownItalics(escaped(subtitle)))</p>\n"
        }
        if let author = metadata.authorLine, !author.isEmpty {
            body += "  <p class=\"collection-author\"\(frontMatterMark(.authorLine))>\(escaped(author))</p>\n"
        }
        if let projectName = metadata.projectName, !projectName.isEmpty {
            let label = String(localized: "export.frontmatter.project", defaultValue: "Project")
            let mark = apparatusMark(.project)
            body += "  <p class=\"collection-project\"\(mark)>\(escaped(label)): \(escaped(projectName))</p>\n"
            if let question = metadata.projectResearchQuestion, !question.isEmpty {
                body += "  <p class=\"collection-project-question\"\(mark)>\(markdownItalics(escaped(question)))</p>\n"
            }
        }
        if let note = metadata.note, !note.isEmpty {
            body += "  <p class=\"collection-note\"\(frontMatterMark(.note))>\(markdownItalics(escaped(note)))</p>\n"
        }
        body += "</header>\n\n"
        return body
    }

    /// The attributes that mark a line as a part of the collection's own (L84): ` data-part="collectionNote"
    /// data-part-name="Collection note"`, or nothing where ``marksParts`` is off, as it is in every export.
    func frontMatterMark(_ part: CollectionFrontMatterPart) -> String {
        guard marksParts else { return "" }
        return " data-part=\"\(part.rawValue)\" data-part-name=\"\(escaped(part.partName))\""
    }

    /// The attributes that mark a section's heading or a note as the part that its row in Contents changes (L191):
    /// ` data-part="sectionHeading" data-part-name="Section heading" data-row="…"`, the row by its entry's id. Nothing where
    /// ``marksParts`` is off, as it is in every export, or where the item's entry isn't known.
    func rowMark(_ part: CollectionRowPart, entryId: UUID?) -> String {
        guard marksParts, let entryId else { return "" }
        return " data-part=\"\(part.rawValue)\" data-part-name=\"\(escaped(part.partName))\" data-row=\"\(entryId.uuidString)\""
    }

    /// The attributes that mark what a control of Apparatus prints (L191): ` data-part="block.bibliography"
    /// data-part-name="Bibliography"`, or nothing where ``marksParts`` is off, as it is in every export.
    func apparatusMark(_ part: CollectionApparatusPart) -> String {
        guard marksParts else { return "" }
        return " data-part=\"\(part.rawValue)\" data-part-name=\"\(escaped(part.partName))\""
    }

    /// Renders the table of contents `<nav>`: the export plan's rows (`CollectionContentsRow`, L34).
    /// Every row is an anchor link to its place on the page: a document's to its entry, and since L112 (#2109) a section's
    /// to its heading and a block's to its title, as Word's rows lead to their bookmarks. Prose blocks are omitted.
    ///
    /// **The list writes its own numbers, and numbers the documents alone** (#1993): "4. " before the
    /// fourth document's row, none before a section's heading or a block's title. Until L34 the browser
    /// numbered every row of the ordered list, so the fourth document was row 6 where the PDF and Word
    /// call it 4. The list keeps `role="list"`, which WebKit drops from a list drawn without markers.
    /// A row's lines in small type (*As published:* and the volume's heading under a title of the
    /// author's, #1998) are inside its link, so a reader moving by links hears them with the row.
    ///
    /// Heading levels drive **nested lists** (Authoring Phase 4): a deeper heading opens a
    /// `<li class="toc-sub"><ol>` wrapper (valid nesting — the sub-list lives inside an
    /// `<li>`), and documents nest inside the list of their owning section.
    ///
    /// Each document row links to its entry's own section (#2004), so a document entered twice has two rows
    /// that lead to two places.
    ///
    /// - Parameter items: The ordered items whose documents and headings populate the ToC.
    /// - Returns: The `<nav>…</nav>` HTML fragment.
    public func tableOfContentsHTML(for items: [CollectionExportItem]) -> String {
        tableOfContentsHTML(rows: CollectionContentsRow.rows(for: items, style: options.tocStyle),
                            anchors: Self.anchorIds(forDocuments: items.documents))
    }

    /// Renders the table of contents `<nav>` from the plan's rows, the document numbered *n* linking to
    /// `anchors[n - 1]`, its entry's anchor.
    func tableOfContentsHTML(rows: [CollectionContentsRow], anchors: [String]) -> String {
        /// Line indentation for list items at a nesting level (level 1 = the pre-Phase-4
        /// four spaces; each deeper level adds two).
        func indent(_ level: Int) -> String { String(repeating: "  ", count: level + 1) }

        var body = ""
        body += "<nav>\n  <h2>\(escaped(options.wording.text(for: .contents)))</h2>\n  <ol role=\"list\">\n"
        var level = 1
        var sections = 0, blocks = 0
        for row in rows {
            switch row.kind {
            case .document(let number):
                guard let doc = row.document else { continue }
                let anchor = anchors.indices.contains(number - 1) ? anchors[number - 1] : Self.anchorId(doc: doc)
                let lines = row.lines.map { "<span class=\"toc-line\">\(markdownItalics(escaped($0)))</span>" }.joined()
                body += "\(indent(level))<li class=\"toc-document\"><a href=\"#\(anchor)\">"
                    + "<span class=\"toc-number\">\(number).</span> \(markdownItalics(escaped(row.text)))\(lines)</a></li>\n"
            case .section:
                let target = row.level
                while level > target {
                    level -= 1
                    body += "\(indent(level))</ol></li>\n"
                }
                while level < target {
                    body += "\(indent(level))<li class=\"toc-sub\"><ol role=\"list\">\n"
                    level += 1
                }
                sections += 1
                body += "\(indent(level))<li class=\"\(Self.headingClass("toc-section", row.text))\">"
                    + "<a href=\"#\(Self.sectionAnchor(sections))\">\(headingText(row.text))</a></li>\n"
            case .block:
                // A generated block is listed by title, like a section label (Phase 6);
                // it inherits the current nesting level without changing it.
                blocks += 1
                body += "\(indent(level))<li class=\"toc-section\"><a href=\"#\(Self.blockAnchor(blocks))\">"
                    + "\(markdownItalics(escaped(row.text)))</a></li>\n"
            }
        }
        while level > 1 {
            level -= 1
            body += "\(indent(level))</ol></li>\n"
        }
        body += "  </ol>\n</nav>\n\n"
        return body
    }

    /// Assembles a complete standalone HTML page: shared `<head>` (title + embedded CSS),
    /// header block, ToC, optional word-cloud figure, and every item fragment in order. The cloud follows the contents
    /// list, where Word and the PDF print it (#2089, L68); until L68 the page printed it before the list, so a reader
    /// scrolled past its two tables, up to 280 rows, to reach the contents.
    ///
    /// The HTML export writes this string to a file; the live preview loads the identical
    /// string into a `WKWebView` — one assembly path for both consumers.
    ///
    /// - Parameters:
    ///   - metadata: The collection's display snapshot.
    ///   - items: The ordered, pre-resolved items to render.
    ///   - wordCloudPNGBase64: Optional base64-encoded PNG for the word-cloud overview
    ///     figure (export-only; the preview passes `nil`).
    ///   - wordCloud: The word cloud, its image with its terms (L55), whose tables print under the image; its image
    ///     is the figure's where both are given.
    /// - Returns: A full `<!DOCTYPE html>…</html>` document string.
    public func pageHTML(
        metadata: CollectionExportMetadata,
        items: [CollectionExportItem],
        wordCloudPNGBase64: String? = nil,
        wordCloud: CollectionWordCloud? = nil
    ) -> String {
        let title = escaped(metadata.name)
        var body = ""

        // Header
        body += headerHTML(metadata: metadata)

        // The export's plan (L34): the contents rows and each document's lines, decided once for the
        // three formats.
        let plan = CollectionExportPlan(items: items, options: options, forPreview: isPreviewConfigured)
        // Each document's entry is a place of its own (#2004): one numbering for its row and its section.
        let anchors = Self.anchorIds(forDocuments: items.documents)
        // L52: the rows a term's or a person's link leads to, read before anything is drawn.
        let places = Self.placesOnPage(in: items)
        // L68: where each cross-reference leads, the page's documents and the notes they print read once.
        let references = CollectionCrossReferences(plan: plan)

        // Table of contents — label style controlled by options.tocStyle.
        body += tableOfContentsHTML(rows: plan.contents, anchors: anchors)

        // Word-cloud overview (optional), embedded as a base64 PNG, and under it its terms as tables (L55); after the
        // contents list, where Word and the PDF print it (#2089).
        let wordCloudPNGBase64 = wordCloud.map { $0.png.base64EncodedString() } ?? wordCloudPNGBase64
        let cloudLocale = metadata.exportDate?.locale ?? .autoupdatingCurrent
        let cloudTables: [CollectionWordCloud.Table] =
            wordCloudPNGBase64 == nil ? [] : wordCloud?.tables(locale: cloudLocale) ?? []
        if let base64 = wordCloudPNGBase64 {
            let description = wordCloud?.imageDescription(locale: cloudLocale) ?? CollectionWordCloud.descriptionWithoutTerms
            body += wordCloudHTML(base64: base64, description: description, tables: cloudTables)
        }

        // Body items — documents render as sections; headings and prose interleave in order.
        var documents = 0, sections = 0, blocks = 0
        for (index, planned) in plan.items.enumerated() {
            // L84: the introduction, which the assembly puts first, is marked as a part of the collection's own.
            if index == 0, marksParts, leadsWithIntroduction, case .prose(let paragraphs) = planned.item {
                body += proseHTML(paragraphs, mark: frontMatterMark(.introduction))
                continue
            }
            var anchor: String?
            switch planned.item {
            case .document where anchors.indices.contains(documents):
                anchor = anchors[documents]
                documents += 1
            case .heading:
                // #2109 (L112): a section's heading and a block's title are the places their contents rows lead to.
                sections += 1
                anchor = Self.sectionAnchor(sections)
            case .generated:
                blocks += 1
                anchor = Self.blockAnchor(blocks)
            default:
                break
            }
            body += itemHTML(planned, anchor: anchor, places: places, references: references, anchors: anchors,
                             rowAnchors: places.rowAnchors[index] ?? [:],
                             entryId: entryIds.indices.contains(index) ? entryIds[index] : nil)
        }

        // Method appendix (M-2) — the project's query log, opt-in only. Placed before the
        // colophon: the colophon says how the artifact was produced, and this says how the
        // research inside it was done, which belongs with the content rather than after the
        // production note.
        if !metadata.methodAppendixLines.isEmpty {
            body += "<section class=\"method-appendix\"\(apparatusMark(.queryLog))>\n"
            for (index, line) in metadata.methodAppendixLines.enumerated() {
                if line.isEmpty { continue }
                if index == 0 {
                    body += "  <h2>\(escaped(line))</h2>\n"
                } else {
                    body += "  <p>\(escaped(line))</p>\n"
                }
            }
            body += "</section>\n\n"
        }

        // Colophon footer (Authoring Phase 4) — opt-in only, so collections that never
        // enable it keep their pre-Phase-4 bytes.
        if metadata.includeColophon {
            body += "<footer class=\"colophon\"\(apparatusMark(.colophon))>\n"
            body += "  <p>\(escaped(CollectionColophon.text(for: items, dated: metadata.exportDate)))</p>\n"
            // PV-1: the sources block travels with the colophon, in all three rich formats.
            for line in CollectionColophon.sourceLines(for: items, embedsWordCloud: wordCloudPNGBase64 != nil) {
                body += "  <p>\(escaped(line))</p>\n"
            }
            body += "</footer>\n\n"
        }

        // Frame styles (Authoring Phase 4) are appended ONLY when a frame feature is
        // actually used; a no-frame collection interpolates an empty string, keeping the
        // exported file byte-identical to the pre-Phase-4 output.
        let frameStyles = Self.usesFrameFeatures(metadata: metadata, items: items)
            ? "\n" + Self.frameCSS : ""
        // Headnote styles (Authoring Phase 5) are appended ONLY when some document
        // carries a headnote request — same byte-compat discipline as the frame layer.
        let headnoteStyles = Self.usesHeadnotes(items: items) ? "\n" + Self.headnoteCSS : ""
        // Excerpt styles (Authoring Phase 5) are appended ONLY when the item list
        // contains an excerpt — same byte-compat discipline again.
        let excerptStyles = Self.usesExcerpts(items: items) ? "\n" + Self.excerptCSS : ""
        // Related-documents styles (Authoring Phase 5) are appended ONLY when some
        // document carries a "See also:" line — same byte-compat discipline again.
        let relatedStyles = Self.usesRelatedDocuments(items: items) ? "\n" + Self.relatedCSS : ""
        // Generated-block styles (Authoring Phase 6) are appended ONLY when the item
        // list contains a generated apparatus block — same byte-compat discipline again.
        let generatedStyles = Self.usesGeneratedBlocks(items: items) ? "\n" + Self.generatedCSS : ""
        // AI-attribution styles (v1.9) are appended ONLY when some item actually
        // renders a generated summary's attribution caption — same discipline again.
        let attributionStyles = Self.usesAIAttribution(items: items) ? "\n" + Self.attributionCSS : ""
        // Preview-only card styles are appended ONLY when a preview affordance is
        // configured; the export path interpolates an empty string here, keeping the
        // exported file byte-identical to the pre-preview output (v1.2).
        let previewStyles = isPreviewConfigured ? "\n" + Self.previewCSS : ""
        // L48: where the printed page breaks between documents, appended ONLY when the collection chose; with no
        // choice the page prints its own, a new page after each document, its notes with it (`printCSS`, L112).
        let breakStyles = Self.printBreakCSS(for: options.documentBreak).map { "\n" + $0 } ?? ""
        // L55: the word cloud's tables' styles, appended ONLY when the page prints its tables.
        let wordCloudStyles = cloudTables.isEmpty ? "" : "\n" + Self.wordCloudCSS
        // L193: the collection's own numbers' style, and the box a table scrolls in, each appended ONLY when the page has one.
        let numberStyles = plan.items.contains { $0.document?.numberLine != nil } ? "\n" + Self.numberCSS : ""
        let tableStyles = body.contains("class=\"table-scroll\"") ? "\n" + Self.tableCSS : ""
        return """
        <!DOCTYPE html>
        <html lang="en">
        <head>
          <meta charset="UTF-8">
          <meta name="viewport" content="width=device-width, initial-scale=1.0">
          <title>\(title)</title>
          <style>
            \(Self.embeddedCSS)\(frameStyles)\(headnoteStyles)\(excerptStyles)\(relatedStyles)\(generatedStyles)\(attributionStyles)\(previewStyles)\(breakStyles)\(wordCloudStyles)\(numberStyles)\(tableStyles)
          </style>
        </head>
        <body>
          \(body)
        </body>
        </html>
        """
    }

    /// `true` when the page uses any Phase 4 publication-frame feature — a set subtitle or
    /// author line, the colophon opt-in, the M-2 method appendix, or a heading nested deeper
    /// than level 1. Gates
    /// `frameCSS` so a collection using no new feature emits the exact pre-Phase-4 bytes.
    public static func usesFrameFeatures(metadata: CollectionExportMetadata,
                                         items: [CollectionExportItem]) -> Bool {
        if let subtitle = metadata.subtitle, !subtitle.isEmpty { return true }
        if let author = metadata.authorLine, !author.isEmpty { return true }
        if metadata.includeColophon { return true }
        if !metadata.methodAppendixLines.isEmpty { return true }
        return items.contains {
            if case .heading(_, let level) = $0 { return level > 1 }
            return false
        }
    }

    /// `true` when any document item carries a headnote request (Authoring Phase 5).
    /// Gates `headnoteCSS` so a collection with no headnotes emits the exact
    /// pre-Phase-5 stylesheet bytes.
    public static func usesHeadnotes(items: [CollectionExportItem]) -> Bool {
        items.contains {
            if case .document(let doc) = $0 { return doc.includeHeadnote }
            return false
        }
    }

    /// `true` when the item list contains an excerpt (Authoring Phase 5). Gates
    /// `excerptCSS` so an excerpt-free collection emits the exact prior stylesheet bytes.
    public static func usesExcerpts(items: [CollectionExportItem]) -> Bool {
        items.contains {
            if case .excerpt = $0 { return true }
            return false
        }
    }

    /// `true` when some document carries a related-documents line (Authoring Phase 5).
    /// Gates `relatedCSS` so a collection with none emits the exact prior stylesheet bytes.
    public static func usesRelatedDocuments(items: [CollectionExportItem]) -> Bool {
        items.contains {
            if case .document(let doc) = $0 { return !doc.relatedDocumentCitations.isEmpty }
            return false
        }
    }

    /// `true` when the item list contains a generated apparatus block (Authoring
    /// Phase 6). Gates `generatedCSS` so a block-free collection emits the exact prior
    /// stylesheet bytes.
    public static func usesGeneratedBlocks(items: [CollectionExportItem]) -> Bool {
        items.contains {
            if case .generated = $0 { return true }
            return false
        }
    }

    /// `true` when some document actually renders an AI-attribution caption (v1.9) — a
    /// non-empty `.summaryOnly` summary body or a filled (non-placeholder) headnote.
    /// Gates `attributionCSS` so a collection rendering no generated summary emits the
    /// exact prior stylesheet bytes.
    public static func usesAIAttribution(items: [CollectionExportItem]) -> Bool {
        items.contains {
            guard case .document(let doc) = $0 else { return false }
            if doc.bodyDepth == .summaryOnly,
               let summary = doc.summaryText, !summary.isEmpty { return true }
            if doc.includeHeadnote,
               let headnote = doc.headnoteText, !headnote.isEmpty { return true }
            return false
        }
    }

    // MARK: - Anchors

    /// Stable per-document anchor id (`doc-{volumeId}-{documentId}`, non-alphanumerics
    /// collapsed to `-`): the anchor of a document's first entry on the page. A later entry of the
    /// same document takes ``anchorIds(forDocuments:)``'s numbered form.
    ///
    /// - Parameter doc: The document whose anchor id to compute.
    /// - Returns: A sanitized HTML id string.
    public static func anchorId(doc: CollectionExportDocument) -> String {
        anchorId(volumeId: doc.volumeId, documentId: doc.documentId)
    }

    /// The anchor of a document's first entry, from its volume and its id (see ``anchorId(doc:)``).
    public static func anchorId(volumeId: String, documentId: String) -> String {
        "doc-\(volumeId)-\(documentId)"
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .joined(separator: "-")
    }

    /// The id of the page's section heading numbered `number` in the page's order, which its contents row leads to
    /// (#2109, L112): `section-1`, `section-2` … No id the volumes' text gives an element has this form.
    static func sectionAnchor(_ number: Int) -> String { "section-\(number)" }

    /// The id of the page's block title numbered `number` in the page's order, which its contents row leads to (#2109,
    /// L112): `block-1`, `block-2` …
    static func blockAnchor(_ number: Int) -> String { "block-\(number)" }

    /// The anchor of each of `documents` on the page, in their order (L36, #2004): ``anchorId(doc:)`` for
    /// the first entry of a document, and that anchor with `_2`, `_3` … for each later entry with the same
    /// anchor, so that a document entered twice is two places: two sections, two contents rows that lead
    /// to them, and two sets of note ids, which the anchor scopes.
    ///
    /// **A document entered once keeps the anchor it has always had,** so an export of such a collection
    /// writes the bytes it wrote. `_` is never in a first entry's anchor, whose every character outside
    /// letters and digits is `-`, so a numbered anchor is no other document's, and the ids its anchor
    /// scopes are no other document's either. The live preview reads the same numbering over its entries
    /// to bring a chosen row's own copy into view.
    ///
    /// - Parameter documents: The page's documents, in its order.
    /// - Returns: One anchor per document, in the same order.
    public static func anchorIds(forDocuments documents: [CollectionExportDocument]) -> [String] {
        anchorIds(forKeys: documents.map { (volumeId: $0.volumeId, documentId: $0.documentId) })
    }

    /// The anchor of each document named by its volume and its id, in order, numbered as
    /// ``anchorIds(forDocuments:)`` numbers them: what the preview reads over its entries.
    public static func anchorIds(forKeys keys: [(volumeId: String, documentId: String)]) -> [String] {
        var entered: [String: Int] = [:]
        return keys.map { document in
            let anchor = anchorId(volumeId: document.volumeId, documentId: document.documentId)
            let copy = (entered[anchor] ?? 0) + 1
            entered[anchor] = copy
            return copy == 1 ? anchor : "\(anchor)_\(copy)"
        }
    }

    /// The rows on a page that a document's links lead to (L52; decisions 174 and 202), and each row's anchor.
    public struct PlacesOnPage: Sendable, Equatable {
        /// Each block's rows' anchors, by the block's index among the page's items, then by the row's index.
        public var rowAnchors: [Int: [Int: String]] = [:]
        /// The anchor a term's link leads to, by the link's volume, then by the editors' id.
        public var terms: [String: [String: String]] = [:]
        /// The anchor a person's link leads to, by the link's volume, then by the editors' id.
        public var persons: [String: [String: String]] = [:]

        /// No row: a term and a person are plain text.
        public init() {}

        /// The links of a document of `volumeId`, which lead to its volume's rows, and its cross-references to the
        /// addresses `references` gives their targets (L68; ``CollectionItemHTMLRenderer/crossReferenceAddresses(of:references:anchors:)``),
        /// none by default.
        public func links(inVolume volumeId: String,
                          references: [String: String] = [:]) -> FRUSRenderNodeHTMLSerializer.ReferenceLinks {
            .page(terms: terms[volumeId] ?? [:], persons: persons[volumeId] ?? [:], references: references)
        }
    }

    /// The address each of `doc`'s cross-references leads to on the page (L68), by its target as the document writes
    /// it, from `references`' destinations (`CollectionCrossReferences`): the anchor of the cited document's first entry
    /// among `anchors` (`#doc-frus1961-63v06-d7`), of a note its document prints (`#fnote-` and the entry's anchor and
    /// the note's key, the id the notes' list gives it, its entry's anchor scoping it), or of an index entry the document
    /// prints, in the copy of it at `anchor` (`#ix-doc-frus1932v04-index-in2`, its anchor scoping it as the serializer
    /// scopes the entry's id, L107); or an address off the page, on history.state.gov or the reference's own. A reference
    /// that leads nowhere is not listed, and the page writes its words.
    ///
    /// - Parameters:
    ///   - doc: The document whose references are read.
    ///   - anchor: The anchor of the place on the page where this copy of `doc` stands, `doc-…_2` for its second entry;
    ///     its first entry's by default.
    ///   - references: The page's destinations.
    ///   - anchors: The page's documents' anchors, in their order.
    /// - Returns: Each reference's address, by its target.
    public static func crossReferenceAddresses(of doc: CollectionExportDocument, at anchor: String? = nil,
                                               references: CollectionCrossReferences,
                                               anchors: [String]) -> [String: String] {
        guard let model = doc.renderModel else { return [:] }
        var addresses: [String: String] = [:]
        for target in CollectionCrossReferences.targets(in: model) {
            switch references.destination(of: target, inDocumentOf: doc.volumeId, doc.documentId) {
            case .document(let number)?:
                if anchors.indices.contains(number - 1) { addresses[target] = "#" + anchors[number - 1] }
            case .note(let number, let key)?:
                if anchors.indices.contains(number - 1) { addresses[target] = "#fnote-\(anchors[number - 1])-\(key)" }
            case .indexEntry(let id)?:
                addresses[target] = "#ix-\(anchor ?? Self.anchorId(doc: doc))-\(id)"
            case .web(let url)?:
                addresses[target] = url.absoluteString
            case nil:
                break
            }
        }
        return addresses
    }

    /// The rows of `items` that a term's or a person's link leads to (L52), each with an anchor, and the anchor each term
    /// and person leads to: a row of *Abbreviations & Terms* or the Persons Index whose `linkTargets` name them.
    ///
    /// **An anchor is made from what the row is,** its first target's kind, volume and editors' id, as a document's is
    /// made from its volume and id (`anchorId(volumeId:documentId:)`): `term-frus1946v06-t-Dept1`, `person-frus1961-63v11-
    /// p-BMG1`. One abbreviation that means two things is two ids and two anchors (the third review's J5). **A block
    /// placed twice** has its rows twice: a later copy of an anchor takes `_2`, `_3` …, as a document entered twice does
    /// (L36), so every id on the page is one place, and a link leads to the first row on the page that names its target.
    /// Every character of a first anchor outside letters and digits is `-`, so a numbered one is no other row's.
    ///
    /// - Parameter items: The page's items, in order.
    /// - Returns: The places.
    public static func placesOnPage(in items: [CollectionExportItem]) -> PlacesOnPage {
        var places = PlacesOnPage()
        var entered: [String: Int] = [:]
        for (index, item) in items.enumerated() {
            guard case .generated(let block) = item else { continue }
            for (rowIndex, row) in block.rows.enumerated() {
                guard let first = row.linkTargets.first else { continue }
                let base = "\(first.kind.rawValue)-\(first.volumeId)-\(first.ref)"
                    .components(separatedBy: CharacterSet.alphanumerics.inverted)
                    .joined(separator: "-")
                let copy = (entered[base] ?? 0) + 1
                entered[base] = copy
                let anchor = copy == 1 ? base : "\(base)_\(copy)"
                places.rowAnchors[index, default: [:]][rowIndex] = anchor
                for target in row.linkTargets {
                    switch target.kind {
                    case .term:
                        if places.terms[target.volumeId]?[target.ref] == nil {
                            places.terms[target.volumeId, default: [:]][target.ref] = anchor
                        }
                    case .person:
                        if places.persons[target.volumeId]?[target.ref] == nil {
                            places.persons[target.volumeId, default: [:]][target.ref] = anchor
                        }
                    }
                }
            }
        }
        return places
    }

    // MARK: - Embedded CSS (Session 146)

    /// Combined CSS for the assembled HTML page.
    ///
    /// Layer 1: CSS custom properties (light mode, large text size) from `ReaderPage`, which
    ///          `FRUSTheme.cssVariables(colorScheme:textSize:)` forwards to.
    /// Layer 2: Document body styles shared with the in-app WKWebView renderer
    ///          (`ReaderPage.documentCSS`, which `HTMLTemplate.documentCSS` forwards to).
    /// Layer 3: Collection-export-specific layout (header, nav, section, research-note).
    /// Layer 4: Print overrides.
    public static var embeddedCSS: String {
        ReaderPage.cssVariables(appearance: .light, textSize: .large)
        + "\n" + ReaderPage.documentCSS
        + "\n" + collectionExportCSS
        + "\n" + FRUSRenderNodeHTMLSerializer.highlightCSS
        + "\n" + printCSS
    }

    /// Every stylesheet layer this renderer writes of its own, joined: the layout layer every
    /// page carries and the ten a page carries only when it uses them, the word cloud's tables' since L55, and the
    /// collection's own numbers' and the tables' box since L193. What
    /// `CollectionExportContrastTests` measures (#1602); no page is built from it.
    public static var ownLayersCSS: String {
        [collectionExportCSS, frameCSS, headnoteCSS, excerptCSS, relatedCSS, attributionCSS,
         generatedCSS, previewCSS, wordCloudCSS, numberCSS, tableCSS].joined(separator: "\n")
    }

    /// Collection-specific layout styles not covered by `HTMLTemplate.documentCSS`.
    ///
    /// **A narrow window** (#2395, L191): the page has side margins of its own, 1.5rem, and the reader's document has 48 px
    /// inside them, so the Mac's preview at its narrowest, 263 points, gave a document's text 13 characters a line, and an
    /// iPhone 32. The reader's close up as the window narrows from 600 px, where they are what they were, to 504, where they
    /// are gone and the text lines up with its title: 27 characters at 263 points, 45 at 393 and 58 at 480. The reader's own
    /// page has the one pair of margins and keeps it, 40 to 51 characters a line on an iPhone. On paper nothing changes.
    private static let collectionExportCSS = """
    /* ── Page layout ─────────────────────────────────────────────────────── */
    body {
      font-family: Georgia, 'Times New Roman', serif;
      background: #fff;
      max-width: 780px;
      margin: 0 auto;
      padding: 2rem 1.5rem;
    }

    /* L191 (#2395): a document's text keeps the page's own side margins alone in a narrow window. The reader's
       stand inside them, 48 px a side: from 600 px down they close up, and at 504 px they are gone. */
    @media screen and (max-width: 600px) {
      .frus-document, .footnotes-section {
        padding-left: max(0px, (100vw - 504px) / 2);
        padding-right: max(0px, (100vw - 504px) / 2);
      }
    }

    /* ── Collection header ────────────────────────────────────────────────── */
    header {
      border-bottom: 2px solid #222;
      padding-bottom: 1.5rem;
      margin-bottom: 2rem;
    }
    header h1 {
      font-size: 2rem;
      font-weight: bold;
      letter-spacing: -0.02em;
    }
    .collection-note {
      margin-top: 0.75rem;
      font-style: italic;
      color: #555;
    }

    /* ── Table of contents ────────────────────────────────────────────────── */
    nav {
      background: #f7f7f5;
      border: 1px solid #ddd;
      border-radius: 4px;
      padding: 1.25rem 1.5rem;
      margin-bottom: 2.5rem;
    }
    nav h2 {
      font-size: 1rem;
      text-transform: uppercase;
      letter-spacing: 0.08em;
      margin-bottom: 0.75rem;
      color: #555;
    }
    /* L34 (#1993): the list writes its own numbers, the documents' alone. */
    nav ol { list-style: none; padding-left: 0; }
    nav li  { margin: 0.3rem 0; }
    nav a   { color: #1a4c8f; text-decoration: none; }
    nav a:hover { text-decoration: underline; }
    /* L112 (#2109): a section's and a block's rows lead to their headings, drawn as the labels they were. */
    nav .toc-section > a { color: inherit; }
    .toc-entry { display: flex; justify-content: space-between; }
    /* #1602: #6e6e6e is 4.75:1 on the contents panel's #f7f7f5; #888 was 3.30. */
    .toc-page  { color: #6e6e6e; font-size: 0.9em; }
    /* L34 (#1998): under a title of the author's, the volume's heading in small type. #555 is 6.92:1 on
       the contents panel's #f7f7f5. */
    nav .toc-line { display: block; font-size: 0.85em; color: #555; }

    /* ── Document sections ────────────────────────────────────────────────── */
    section {
      border-top: 1px solid #ddd;
      padding-top: 2rem;
      margin-bottom: 3rem;
    }
    section > h2, section > .doc-lead {
      font-size: 1.25rem;
      font-weight: bold;
      margin-bottom: 0.3rem;
      line-height: 1.4;
    }
    a.doc-ext-link { color: inherit; text-decoration: none; }
    a.doc-ext-link:hover { text-decoration: underline; }
    /* L34: the citation as a line of its own, under a title of the author's. */
    .doc-citation { font-size: 0.9rem; line-height: 1.4; margin: 0 0 0.3rem; }
    /* `<hi rend="strong">` serialises to <strong> (#1323). Pinned for the same reason the
       reader's template pins it: WebKit's UA `bolder` is relative, so inside a bold heading
       it climbs. Georgia ships no 900 face, so the visible effect here is smaller than in the
       reader's -apple-system stack — pinned anyway, because the export is a file the reader
       keeps and may open in a browser with a different font stack. */
    strong { font-weight: 700; }
    section > h2 strong,
    section > .doc-lead strong,
    .doc-heading strong,
    .attachment-heading strong,
    h3.section-heading strong,
    h4.section-heading strong { font-weight: inherit; }
    .doc-url {
      font-size: 0.8rem;
      color: #1a4c8f;
      margin-bottom: 1rem;
      word-break: break-all;
    }

    /* ── Heading levels (L34, J32) ──────────────────────────────────────────── */
    /* In an export a document's heading, an attachment's and the notes' take the level the
       collection's outline gives them, so the reader's h2 and h3 rules are given to every level. */
    .doc-heading { font-size: var(--font-size-heading); font-weight: 600; line-height: 1.3; margin: 0 0 0.65em; }
    .attachment-heading { font-size: calc(var(--font-size-body) * 1.1); font-weight: 600; margin: 0 0 0.7em; line-height: 1.3; }
    .fn-section-heading {
      font-size: calc(var(--font-size-body) * 0.9);
      font-weight: 600;
      text-transform: uppercase;
      letter-spacing: 0.07em;
      color: var(--color-secondary);
      margin: 0 0 0.75em;
    }
    /* The words that mark where the volume's begin (decision 154), lighter than the heading's own. */
    .as-published { font-weight: 400; }

    /* ── Research notes ───────────────────────────────────────────────────── */
    aside.research-note {
      margin-top: 1.5rem;
      padding: 1rem 1.25rem;
      background: #fffbea;
      border-left: 3px solid #d4a017;
      border-radius: 2px;
    }
    aside.research-note strong {
      display: block;
      font-size: 0.85rem;
      text-transform: uppercase;
      letter-spacing: 0.06em;
      margin-bottom: 0.4rem;
      color: #7a5c00;
    }
    aside.research-note p { color: #444; }

    /* ── Summary block (bodyDepth == summaryOnly) ──────────────────────────── */
    .summary-block {
      background: #f0f4ff;
      border-left: 3px solid #3a6bc9;
      padding: 1rem 1.25rem;
      margin: 1rem 0;
      border-radius: 2px;
    }
    .summary-label {
      font-size: 0.8rem;
      text-transform: uppercase;
      letter-spacing: 0.08em;
      color: #3a6bc9;
      font-weight: 600;
      margin-bottom: 0.5rem;
    }

    /* ── Source note (footnoteStyle == sourceNoteOnly) ─────────────────────── */
    .source-note {
      margin-top: 1rem;
      font-size: 0.85rem;
      color: #555;
      border-top: 1px solid #ddd;
      padding-top: 0.6rem;
    }
    """

    /// Publication-frame styles (v1.3) — title-page subtitle/author lines, nested-ToC
    /// sub-lists, stepped sub-section headings, and the colophon footer. Emitted by
    /// `pageHTML` **only when a frame feature is used** (`usesFrameFeatures`), so a
    /// collection using none exports byte-identically to the pre-Phase-4 output.
    private static let frameCSS = """
    /* ── Publication frame (Authoring Phase 4) ─────────────────────────────── */
    .collection-subtitle {
      margin-top: 0.6rem;
      font-size: 1.2rem;
      color: #333;
    }
    .collection-author {
      margin-top: 0.4rem;
      font-size: 0.95rem;
      color: #555;
    }
    .collection-project {
      margin-top: 0.4rem;
      font-size: 0.9rem;
      color: #666;
    }
    .collection-project-question {
      margin-top: 0.1rem;
      font-size: 0.9rem;
      font-style: italic;
      color: #666;
    }
    nav li.toc-sub { list-style: none; }
    nav .toc-sub > ol { padding-left: 1.25rem; margin-top: 0.3rem; }
    h3.section-heading { font-size: 1.35rem; margin-left: 0.75rem; }
    h4.section-heading { font-size: 1.15rem; margin-left: 1.5rem; }
    footer.colophon {
      margin-top: 3rem;
      border-top: 1px solid #ddd;
      padding-top: 1rem;
      font-size: 0.8rem;
      /* #1602: #757575 is 4.61:1 on white; #777 was 4.48. */
      color: #757575;
    }
    section.method-appendix {
      margin-top: 3rem;
      border-top: 1px solid #ddd;
      padding-top: 1rem;
      font-size: 0.8rem;
      color: #555;
    }
    section.method-appendix h2 { font-size: 1rem; color: #333; }
    section.method-appendix p { margin: 0.35rem 0; }
    """

    /// Headnote styles (v1.4, Authoring Phase 5) — the labeled italic abstract above a
    /// document body and its missing-summary placeholder. Emitted by `pageHTML` **only
    /// when a document carries a headnote request** (`usesHeadnotes`), so a collection
    /// with no headnotes exports byte-identically to the pre-Phase-5 output. Kept
    /// visually consistent with the design's block furniture (`summary-block` accents).
    private static let headnoteCSS = """
    /* ── Headnote (Authoring Phase 5) ──────────────────────────────────────── */
    .headnote {
      border-left: 3px solid #8a8a86;
      background: #f7f7f5;
      padding: 0.9rem 1.25rem;
      margin: 1rem 0 1.5rem;
      border-radius: 2px;
    }
    .headnote-label {
      font-size: 0.8rem;
      text-transform: uppercase;
      letter-spacing: 0.08em;
      color: #666;
      font-weight: 600;
      margin-bottom: 0.5rem;
    }
    .headnote em { color: #333; }
    .headnote-missing {
      font-size: 0.85rem;
      font-style: italic;
      color: #8a6d1f;
    }
    """

    /// Excerpt styles (v1.5, Authoring Phase 5) — the quoted-passage figure and its
    /// source-citation caption, with per-colour accent borders: each highlight color at its full
    /// strength (`HighlightTint.solidHex`), as Word's bar has it. Emitted by
    /// `pageHTML` **only when the item list contains an excerpt** (`usesExcerpts`), so a
    /// collection with none exports byte-identically to the prior output.
    private static let excerptCSS = """
    /* ── Excerpt quotation (Authoring Phase 5) ─────────────────────────────── */
    figure.excerpt-block {
      margin: 1.5rem 0 1.5rem 1.25rem;
      padding: 0.9rem 1.25rem;
      border-left: 3px solid #8a8a86;
      background: #fafaf8;
      border-radius: 2px;
    }
    .excerpt-block blockquote { margin: 0; }
    .excerpt-block blockquote p {
      font-style: italic;
      color: #333;
      margin: 0 0 0.5rem;
    }
    .excerpt-block blockquote p:last-child { margin-bottom: 0; }
    figcaption.excerpt-source {
      margin-top: 0.6rem;
      font-size: 0.8rem;
      color: #555;
    }
    figcaption.excerpt-source::before { content: "— "; }
    \(HighlightColor.allCases.map { "figure.excerpt-\($0.rawValue) { border-left-color: #\($0.tint.solidHex); }" }
        .joined(separator: "\n"))
    """

    /// Related-documents styles (v1.6, Authoring Phase 5) — the "See also:" citation
    /// line, visually paired with the source-note apparatus line above it. Emitted by
    /// `pageHTML` **only when a document carries the line** (`usesRelatedDocuments`), so
    /// a collection with none exports byte-identically to the prior output.
    private static let relatedCSS = """
    /* ── Related documents (Authoring Phase 5) ─────────────────────────────── */
    .see-also {
      margin-top: 0.6rem;
      font-size: 0.85rem;
      color: #555;
    }
    .see-also strong {
      text-transform: uppercase;
      font-size: 0.75rem;
      letter-spacing: 0.06em;
      /* #1602: 4.61:1 on white, where #777 was 4.48. */
      color: #757575;
    }
    """

    /// AI-attribution styles (v1.9) — the small uppercase caption under a generated
    /// summary block or a filled headnote. Emitted by `pageHTML` **only when some item
    /// renders an attribution caption** (`usesAIAttribution`), so a collection with no
    /// rendered generated summary exports byte-identically to the prior output.
    private static let attributionCSS = """
    /* ── AI attribution (Session 2026-07-03) ───────────────────────────────── */
    .ai-attribution {
      margin-top: 0.6rem;
      margin-bottom: 0;
      font-size: 0.7rem;
      text-transform: uppercase;
      letter-spacing: 0.06em;
      /* #1602: the caption sits in a summary block (#f0f4ff) or a headnote (#f7f7f5). #6e6e6e is
         4.63:1 and 4.75:1 there; #888 was 3.22 and 3.30. */
      color: #6e6e6e;
    }
    """

    /// Generated-block styles (v1.7, Authoring Phase 6) — the titled apparatus section
    /// and its plain row list (deliberately spartan: designed per-block layouts are a
    /// later exporter-local upgrade). Emitted by `pageHTML` **only when the item list
    /// contains a generated block** (`usesGeneratedBlocks`), so a block-free collection
    /// exports byte-identically to the prior output.
    private static let generatedCSS = """
    /* ── Generated apparatus block (Authoring Phase 6) ─────────────────────── */
    section.generated-block { border-top: 1px solid #ddd; padding-top: 2rem; }
    .generated-title {
      font-size: 1.25rem;
      font-weight: bold;
      margin-bottom: 0.75rem;
    }
    ul.generated-rows { list-style: none; padding-left: 0; }
    ul.generated-rows li { margin: 0.35rem 0; }
    ul.generated-rows a { color: #1a4c8f; text-decoration: none; }
    ul.generated-rows a:hover { text-decoration: underline; }
    .generated-secondary { color: #555; font-size: 0.9em; }
    .generated-row.indent-1 { padding-left: 1.25rem; }
    .generated-row.indent-2 { padding-left: 2.5rem; }
    .generated-row.indent-3 { padding-left: 3.75rem; }
    .generated-row.indent-4 { padding-left: 5rem; }
    """

    /// The collection's own number over a document (L193; the owner's answer 1043), appended by `pageHTML` **only where the
    /// collection numbers its documents**, so that a page without numbers has none of its style: a line of its own over the
    /// title, in the small capitals the other labels of the page are in (`summary-label`, `headnote-label`). #555 is 7.46:1 on
    /// the page.
    ///
    /// Inside a heading it goes where the heading goes. As a paragraph over the citation, where the volume's heading leads, it is
    /// the document's first line, which ``printCSS`` keeps with what follows.
    private static let numberCSS = """
    /* ── The collection's own numbers (L193) ───────────────────────────────── */
    .doc-number {
      display: block;
      font-size: 0.8rem;
      font-weight: 600;
      line-height: 1.4;
      text-transform: uppercase;
      letter-spacing: 0.08em;
      color: #555;
      margin: 0 0 0.3rem;
    }
    """

    /// The box a table stands in, a document's or the word cloud's (L193; L191's finding 9), appended by `pageHTML` **only where
    /// the page has one**: ``ReaderPage/tableBoxCSS``, which the reader's page can have too.
    private static let tableCSS = """
    /* ── A table wider than the page (L193) ────────────────────────────────── */
    \(ReaderPage.tableBoxCSS)
    """

    /// Preview-only card styles (v1.2) — the citation-only card (volume not downloaded)
    /// and the summary-placeholder card. Emitted by `pageHTML` **only when a preview
    /// affordance is configured** (`isPreviewConfigured`), never by exporters, so the
    /// exported stylesheet — and therefore the exported file's bytes — are identical to
    /// the pre-Phase-2b output (`htmlExportMatchesSharedRenderer` holds this line).
    private static let previewCSS = """
    /* ── Untitled section heading (preview only: every export leaves it out, #1465) ── */
    .untitled-section { font-style: italic; /* #2274: #555 is 7.46:1 on the page and 6.95:1 in the contents; opacity 0.55 was 3.55:1 and 3.51:1. */ color: #555; }

    /* ── Citation-only card (preview: volume not downloaded) ──────────────── */
    .citation-card {
      border: 1px dashed #b08c3e;
      background: #fdf8ee;
      border-radius: 6px;
      padding: 1rem 1.25rem;
      margin: 1rem 0;
    }
    .citation-card-citation { font-style: italic; color: #444; }
    .citation-card-note {
      margin-top: 0.5rem;
      font-size: 0.8rem;
      text-transform: uppercase;
      letter-spacing: 0.06em;
      /* #1602: #986500 is 4.73:1 on the card's #fdf8ee; #a06a00 was 4.35. */
      color: #986500;
    }

    /* ── Summary-placeholder card (preview: summary pending at export) ─────── */
    .summary-placeholder {
      border: 1px dashed #3a6bc9;
      background: #f0f4ff;
      border-radius: 6px;
      padding: 1rem 1.25rem;
      margin: 1rem 0;
    }
    .summary-placeholder-note {
      font-size: 0.8rem;
      text-transform: uppercase;
      letter-spacing: 0.06em;
      color: #3a6bc9;
    }
    """

    /// Print-specific overrides (Session 146): the rules of `FRUSExplorer/Resources/frus-print.css`, which the app bundles
    /// and `CollectionPageRuleTests` holds alike.
    ///
    /// **A note prints once, in the list under its document's text (#2015, L107),** as the reader's own page prints it
    /// and the PDF does, and its call prints. The page writes each note twice, as a popover inside the document and in
    /// that list, so the popovers are hidden on paper, an open one too, by a rule with the screen rule's selector. Until
    /// L107 this showed them, and they kept the popover's fixed place: WebKit printed every note over the first page and
    /// Chromium over every page, and each again in its list, and the calls were hidden. The issue's first rule, which set
    /// the popovers in the text, printed each note twice in both engines (measured on three documents of `frus1946v06`
    /// with 30 notes).
    ///
    /// **A new page after each document, its notes with it** (L112, L107's finding (a), answer 222): the break falls before
    /// whatever follows a document's section (`section[id^="doc-"] + *`), which holds its text, the list of its notes, its
    /// source note, *See also* and research note. 1.0's rule broke after its text alone, the `div.frus-document`, so its
    /// notes began the next page (L107, on three documents of `frus1946v06`, 3 of 3 in Chromium and WebKit). A break
    /// after the section itself would leave a blank page after the last (L48). **The list of notes may break across
    /// pages**, where `section { break-inside: avoid; }` keeps every other section whole: kept whole, a list longer than
    /// what was left of its text's last page moved whole to the next, and with the break moved alone the same three
    /// documents' notes still began the next page in Chromium for 3 of 3 and in WebKit for 1; with the list free to
    /// break, neither engine moved one.
    ///
    /// **A heading stays with what follows it, in Safari as in Chrome** (#2219, L134; #2397, L191), and a block of the
    /// reader's own text does in Chrome. The break after each document falls before whatever follows it, and when that is a
    /// section's heading or a text block that leads into the next document, the next document's own `break-inside: avoid`
    /// left it alone on its page. `break-after: avoid` says that a heading may not end a page, and Chromium keeps it.
    /// WebKit (macOS 27.3) reads the rule, answers `@supports` that it knows it, and doesn't keep it.
    ///
    /// **What WebKit does keep is `break-inside: avoid`**, so there each heading asks for room under itself: a clear box
    /// after its words (`::after`), whose negative margin gives its height back, so that nothing on the page moves. A
    /// heading whose words and box don't fit what is left of a page goes to the next. The box is 5rem, three lines or so. A
    /// section's heading has 16rem, and a second and a third heading straight under it add 4rem each. A document that a
    /// section's heading or a text block leads into may break across pages there, where every other is kept whole when it fits
    /// one: kept whole it moved to the next page and left the heading behind, however much room the heading had.
    ///
    /// **No page ends on a document's first lines** (L212): the collection's number, the title, the citation and the address,
    /// with the volume's own heading and the text on the next. In Chromium each is kept with what follows it. In WebKit the
    /// first of them asks for 20rem, which hold the others and what the volume's heading asks for itself, and the rest ask for
    /// nothing. Under a section's heading the heading asks for it all, 24rem, and the document for nothing, or the heading would
    /// stay where the document's own box didn't fit. A document that prints none of its text asks for 5rem at most, so that a list
    /// of citations fills its pages.
    ///
    /// **The *Source:* line and *See also* stay with the end of the text or the notes** (L212). They had a page to themselves. In
    /// Chromium `break-before: avoid` keeps them. In WebKit the signature or the last note does, by a box of its own, and so does
    /// the *Source:* line for *See also*. A last paragraph is left to break where it falls: it's over 400 letters in four of ten of
    /// these documents (57 volumes of 1861 to 1954), and kept whole it would leave half a page empty. What stood between the text and the
    /// line was the reader's page's 48 px of padding, which WebKit keeps at a page's foot, and is a margin of half that now.
    ///
    /// **Only WebKit reads those rules.** `-apple-system-body` is a font that no other engine knows, so `@supports` is false
    /// everywhere else. L134 tried a spacer that both engines read and didn't take it, because in Chrome it pulled a
    /// section's notes onto the word cloud's last page (decision 920).
    ///
    /// **A document closes on a margin, not on padding.** Where a page ends WebKit drops a margin and keeps a padding, so a
    /// document whose last line came near its page's foot had a blank page after it. The two spaces that closed a document,
    /// the reader's page's 48 px of padding and the section's 3rem of margin, are one margin of the same 6rem, and the page's
    /// last element has none. A document that is the last thing on the page is named by itself there, or the 6rem, which its own
    /// rule gives it, would be the stronger: with a last page of any height, 4 prints of 41 ended on a blank one until L212.
    ///
    /// Measured on R12's two collections, of 51 and 295 pages in WebKit, printed from each engine before and after, on US
    /// Letter and A4, in WebKit at margins of half an inch, three quarters, one inch and macOS's own (L191): the pages that
    /// end on a heading, a section's, a document's, an attachment's, a list's or its notes', and the pages with nothing on
    /// them.
    /// - WebKit, 16 prints: 27 headings and 20 blank pages before, and none after. On US Letter with one-inch margins the
    ///   two collections took 51 and 295 pages and take 51 and 294.
    /// - Chrome (159), four prints: one heading before, over a list of those present at a meeting, and none after. On US
    ///   Letter they took 50 and 237 pages and take 50 and 236.
    ///
    /// And with a heading of each kind placed at every tenth pixel of a page, 1,212 places in 12 arrangements, WebKit left
    /// 166 at a page's foot and 72 pages blank, and Chrome 3 at a page's foot. Neither leaves any now.
    ///
    /// And L212's, over documents set at random heights of a page, in the three forms their first lines take and at margins of half
    /// an inch, three quarters and one inch (2026-12-31). In WebKit 49 of 936 left their first lines at a page's foot, and 2 do now,
    /// both with the citation as the heading and half an inch of margin; and of 168 with a *Source:* line 25 left it on a page by
    /// itself, and none does. In Chrome none of 156 did the first and 4 of 42 the second, and none does now. In WebKit the pages
    /// come to 1% more.
    static let printCSS = """
    @media print {
      section[id^="doc-"] + * { page-break-before: always; break-before: page; }
      aside.footnote { display: none; }
      .toc-entry { display: flex; justify-content: space-between; }
      body    { max-width: 100%; padding: 0; }
      nav     { break-after: page; }
      section { break-inside: avoid; }
      section.footnotes-section { break-inside: auto; }
      .section-heading, .doc-lead, .doc-heading, .attachment-heading, .fn-section-heading, .generated-title, .list-heading, .prose-block { page-break-after: avoid; break-after: avoid; }
      section[id^="doc-"]:has(> .frus-document) > :is(.doc-number, .doc-citation, .doc-url) { break-after: avoid; }
      .source-note, .see-also { break-before: avoid; }
      section[id^="doc-"] > .frus-document:last-child, section[id^="doc-"] > .footnotes-section:last-child { padding-bottom: 0; margin-bottom: 6rem; }
      section[id^="doc-"] > :is(.frus-document, .footnotes-section):has(+ :is(.source-note, .see-also)) { padding-bottom: 0; margin-bottom: 1.5rem; }
      body > :last-child, body > :last-child > :last-child, body > section[id^="doc-"]:last-child > :last-child { margin-bottom: 0; }
      @supports (font: -apple-system-body) {
        .section-heading { --heading-room: 16rem; }
        .section-heading:has(+ .section-heading) { --heading-room: 20rem; }
        .section-heading:has(+ .section-heading + .section-heading) { --heading-room: 24rem; }
        .section-heading:has(+ section > .frus-document) { --heading-room: 24rem; }
        .section-heading:has(+ .section-heading + section > .frus-document) { --heading-room: 28rem; }
        .section-heading:has(+ .section-heading + .section-heading + section > .frus-document) { --heading-room: 32rem; }
        .section-heading, .doc-lead, .doc-heading, .attachment-heading, .fn-section-heading, .generated-title, .list-heading { break-inside: avoid; }
        .section-heading::after, .doc-lead::after, .doc-heading::after, .attachment-heading::after, .fn-section-heading::after, .generated-title::after, .list-heading::after { content: ""; display: block; height: var(--heading-room, 5rem); margin-bottom: calc(-1 * var(--heading-room, 5rem)); }
        .section-heading + section, .prose-block + section { break-inside: auto; }
        section[id^="doc-"]:has(> .frus-document) > :is(.doc-number, .doc-lead, .doc-citation):first-child { --heading-room: 20rem; break-inside: avoid; }
        section[id^="doc-"]:has(> .frus-document) > :is(.doc-number, .doc-citation):first-child::after { content: ""; display: block; height: var(--heading-room); margin-bottom: calc(-1 * var(--heading-room)); }
        .section-heading + section:has(> .frus-document) > :is(.doc-number, .doc-lead, .doc-citation):first-child::after { content: none; }
        section[id^="doc-"] > :is(.frus-document, .footnotes-section):has(+ :is(.source-note, .see-also)) :is(.letter-closer, .fn-list-item):last-child, .source-note:has(+ .see-also) { break-inside: avoid; }
        section[id^="doc-"] > :is(.frus-document, .footnotes-section):has(+ :is(.source-note, .see-also)) :is(.letter-closer, .fn-list-item):last-child::after, .source-note:has(+ .see-also)::after { content: ""; display: block; height: 5rem; margin-bottom: -5rem; }
      }
    }
    """

    /// The printed page's breaks between documents (L48), by the collection's choice, appended after ``printCSS``,
    /// whose break after each document they keep or undo: `nil` for no choice, which leaves 1.0's printed page as it was
    /// (J28).
    ///
    /// - **A new page for each:** a document's section begins a page, and so does whatever follows it, as the PDF prints
    ///   them. A document's section is the one whose id is its anchor (`doc-…`, ``anchorIds(forDocuments:)``); the
    ///   rule takes the element after it rather than a break after the section, which would leave a blank page after
    ///   the last. A break where `nav`'s already falls is the same break, and adds no page.
    /// - **Run on:** no break between documents; a short document is still kept whole by `printCSS`'s
    ///   `section { break-inside: avoid; }`.
    ///
    /// - Parameter choice: The collection's choice.
    /// - Returns: The rules, or `nil`.
    static func printBreakCSS(for choice: CollectionDocumentBreak?) -> String? {
        switch choice {
        case nil:
            return nil
        case .newPage:
            return """
            /* ── Between documents, printed (L48): a new page for each ─────────────── */
            @media print {
              section[id^="doc-"], section[id^="doc-"] + * { break-before: page; }
            }
            """
        case .runOn:
            return """
            /* ── Between documents, printed (L48): run on ───────────────────────────── */
            @media print {
              section[id^="doc-"] + * { page-break-before: auto; break-before: auto; }
            }
            """
        }
    }

    // MARK: - Helpers

    /// Renders a rich-text prose block — the paragraphs of formatted spans the resolver decoded
    /// from its RTF (or a legacy Phase 3b JSON blob, which the shared decoder recovers rather
    /// than dropping) — to an HTML fragment: bold/italic/underline/colour runs map to
    /// `<strong>`/`<em>`/`<u>`/`<span style=color>`, a `.link` run to an outermost `<a href>`
    /// (Session 2026-07-03: the editor's Link control), blank lines to `<p>` boundaries, single
    /// newlines to `<br>`. Paragraph breaks are resolved *before* spans are emitted
    /// (`CollectionProse`), so open/close tags never straddle a `<p>`.
    ///
    /// `mark` is the block's mark as the introduction's part (L84), or empty.
    private func proseHTML(_ paragraphs: [[ProseFormattedSpan]], mark: String = "") -> String {
        guard !paragraphs.isEmpty else { return "" }

        var out = "<div class=\"prose-block\"\(mark)>\n"
        for paragraph in paragraphs {
            let html = paragraph.map { span -> String in
                var open = "", close = ""
                if span.bold      { open += "<strong>"; close = "</strong>" + close }
                if span.italic    { open += "<em>";     close = "</em>" + close }
                if span.underline { open += "<u>";      close = "</u>" + close }
                if let hex = span.colorHex { open += "<span style=\"color:#\(hex)\">"; close = "</span>" + close }
                if let url = span.linkURL, !url.isEmpty {
                    open = "<a href=\"\(escaped(url))\">" + open
                    close += "</a>"
                }
                return open + escaped(span.text).replacingOccurrences(of: "\n", with: "<br>\n") + close
            }.joined()
            if !html.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                out += "  <p>\(html)</p>\n"
            }
        }
        out += "</div>\n\n"
        return out
    }

    /// Converts `_text_` spans (already HTML-escaped) to `<em>text</em>`.
    /// Apply to `escaped(note)` so that `_` in the original text is still present
    /// after escaping (no HTML entity conflicts) but `<em>` tags are safe.
    private func markdownItalics(_ input: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: "_([^_\\n]+)_") else { return input }
        return regex.stringByReplacingMatches(
            in: input,
            range: NSRange(input.startIndex..., in: input),
            withTemplate: "<em>$1</em>"
        )
    }

    /// Escapes the four HTML-reserved characters (`&`, `<`, `>`, `"`) in `text`.
    private func escaped(_ text: String) -> String {
        text
            .replacingOccurrences(of: "&",  with: "&amp;")
            .replacingOccurrences(of: "<",  with: "&lt;")
            .replacingOccurrences(of: ">",  with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }
}

// MARK: - A part's name (L45)

extension CollectionDocumentPlan.Role {

    /// The part's name (L45; the Collections design's §5.3): what the Mac's preview writes on a part's outline with
    /// *Show Parts* on, and what VoiceOver says when a click points at it. It names the line, not the collection's own
    /// word printed on it, so that *Commentary* over a research note is still named *Research note*, as the control
    /// that sets it is. The author's lines say whose they are, and the volume's lines that stand alone say the volume's.
    public var partName: String {
        switch self {
        case .number:
            return String(localized: "collection.part.number", defaultValue: "Number")
        case .title:
            return String(localized: "collection.part.title", defaultValue: "Title")
        case .titleDateLine:
            return String(localized: "collection.part.titleDateLine", defaultValue: "Date line")
        case .citation:
            return String(localized: "collection.part.citation", defaultValue: "Citation")
        case .address:
            return String(localized: "collection.part.address", defaultValue: "Address")
        case .headnote:
            return String(localized: "collection.part.headnote", defaultValue: "Headnote")
        case .volumeHeading:
            return String(localized: "collection.part.volumeHeading", defaultValue: "Volume’s heading")
        case .dateline:
            return String(localized: "collection.part.dateline", defaultValue: "Volume’s dateline")
        case .text:
            return String(localized: "collection.part.text", defaultValue: "Text")
        case .summary:
            return String(localized: "collection.part.summary", defaultValue: "Summary")
        case .sourceNote:
            return String(localized: "collection.part.sourceNote", defaultValue: "Source note")
        case .seeAlso:
            return String(localized: "collection.part.seeAlso", defaultValue: "See also")
        case .researchNote:
            return String(localized: "collection.part.researchNote", defaultValue: "Research note")
        }
    }
}

// MARK: - The collection's own parts (L84)

/// A part of the collection's own on its preview's page (L84; #2131): a line of its title page, or its introduction,
/// each set by a field of the collection's settings, where a document's parts are its plan's lines
/// (``CollectionDocumentPlan/Role``). The raw value is the page's mark (`data-part`), none of them a role's, and each
/// stands outside every document's section, which is how the preview's script tells them from a document's.
///
/// The project's two lines on the title page are not among them: the project stamp prints them, a switch of the
/// collection's second step, where these five are fields.
///
/// Version history:
///   1.0 — L84: initial implementation
public enum CollectionFrontMatterPart: String, Sendable, Equatable, CaseIterable {
    /// The collection's title: its name.
    case name = "collectionName"
    /// The title page's subtitle.
    case subtitle = "collectionSubtitle"
    /// The title page's author line.
    case authorLine = "collectionAuthorLine"
    /// The note under the title.
    case note = "collectionNote"
    /// The introduction, which opens the body after the contents list.
    case introduction = "collectionIntroduction"

    /// The part's name: what the preview writes on its outline with *Show Parts* on, and what VoiceOver says when a tap
    /// or a click points at it. It names the field that sets the line, as a document's part is named as its control
    /// is, and *Collection* says whose a name or a note is beside a document's *Title* and *Research note*.
    public var partName: String {
        switch self {
        case .name:
            return String(localized: "collection.part.frontMatter.name", defaultValue: "Collection name")
        case .subtitle:
            return String(localized: "collection.part.frontMatter.subtitle", defaultValue: "Subtitle")
        case .authorLine:
            return String(localized: "collection.part.frontMatter.authorLine", defaultValue: "Author line")
        case .note:
            return String(localized: "collection.part.frontMatter.note", defaultValue: "Collection note")
        case .introduction:
            return String(localized: "collection.part.frontMatter.introduction", defaultValue: "Introduction")
        }
    }
}

// MARK: - What the outline and Apparatus print (L191)

/// A part of the preview's page that a row of Contents prints and changes (L191; #2426): a section's heading, or a note
/// between the documents. The raw value is the page's mark (`data-part`), beside which the row stands by its entry's id
/// (`data-row`). An excerpt has a row too and is no part: it is quoted as it was saved, and nothing in the app changes it.
///
/// Version history:
///   1.0 — L191: initial implementation
public enum CollectionRowPart: String, Sendable, Equatable, CaseIterable {
    /// A section's heading, at any level.
    case sectionHeading
    /// A note of the author's between the documents.
    case noteBlock

    /// The part's name on the page, on its outline's corner, and VoiceOver's when a click points at it: what the editors'
    /// Add menu calls the row.
    public var partName: String {
        switch self {
        case .sectionHeading:
            return String(localized: "collection.part.sectionHeading", defaultValue: "Section heading")
        case .noteBlock:
            return String(localized: "collection.part.noteBlock", defaultValue: "Note block")
        }
    }
}

/// A part of the preview's page that Apparatus, the second step of the collection's settings, adds around the documents
/// (L191; #2426), each by a switch of its own there: a list the app makes, the project's name and question, the query log
/// and the colophon. The raw value is the page's mark (`data-part`).
///
/// Version history:
///   1.0 — L191: initial implementation
public enum CollectionApparatusPart: RawRepresentable, Sendable, Hashable, CaseIterable {
    /// A list the app makes: *Chronology*, *Persons Index*, *Bibliography* and the rest.
    case block(CollectionGeneratedBlockType)
    /// The project's name and research question, on the title page.
    case project
    /// The query log, at the page's end.
    case queryLog
    /// The colophon, last on the page.
    case colophon

    /// Every part: a list of each type, then the three.
    public static var allCases: [CollectionApparatusPart] {
        CollectionGeneratedBlockType.allCases.map(CollectionApparatusPart.block) + [.project, .queryLog, .colophon]
    }

    /// The part a page's mark names, or `nil` for a mark of another kind.
    public init?(rawValue: String) {
        guard let part = Self.allCases.first(where: { $0.rawValue == rawValue }) else { return nil }
        self = part
    }

    /// The page's mark: `block.` before a list's type.
    public var rawValue: String {
        switch self {
        case .block(let type): return "block.\(type.rawValue)"
        case .project: return "projectProvenance"
        case .queryLog: return "queryLog"
        case .colophon: return "colophon"
        }
    }

    /// The part's name on the page, on its outline's corner, and VoiceOver's when a click points at it: a list's own name.
    public var partName: String {
        switch self {
        case .block(let type):
            return type.displayName
        case .project:
            return String(localized: "collection.part.project", defaultValue: "Project")
        case .queryLog:
            return String(localized: "collection.part.queryLog", defaultValue: "Query log")
        case .colophon:
            return String(localized: "collection.part.colophon", defaultValue: "Colophon")
        }
    }
}

// MARK: - The word cloud (L55)

extension CollectionItemHTMLRenderer {

    /// The word cloud's figure, and under it the tables of its terms (L55; the Collections design's A12): the image
    /// with its description, the collection's own where the cloud has terms, and its caption; then each of the
    /// cloud's tables (`CollectionWordCloud.tables(locale:)`) as a table with a caption and a header for each column,
    /// numbers to the right, in the box a wide table scrolls in (L193), the sentences that go with it under it; a table with no
    /// columns as its caption and sentences alone. With no tables it is the figure 1.0 drew, byte for byte.
    ///
    /// - Parameters:
    ///   - base64: The image, as base64 PNG.
    ///   - description: The image's alternative text.
    ///   - tables: The tables to print under it.
    /// - Returns: The figure and its tables.
    func wordCloudHTML(base64: String, description: String, tables: [CollectionWordCloud.Table]) -> String {
        var html = "<figure class=\"word-cloud\">\n"
        html += "  <img alt=\"\(escaped(description))\" "
        html += "src=\"data:image/png;base64,\(base64)\" style=\"max-width:100%;height:auto;\" />\n"
        html += "  <figcaption>Most frequent terms in this collection</figcaption>\n"
        html += "</figure>\n"
        for table in tables {
            if table.columns.isEmpty {
                html += "<p class=\"word-cloud-caption\">\(escaped(table.caption))</p>\n"
            } else {
                var drawn = "<table class=\"frus-table word-cloud-table\">\n"
                drawn += "  <caption class=\"table-caption\">\(escaped(table.caption))</caption>\n"
                drawn += "  <thead><tr>"
                for (index, column) in table.columns.enumerated() {
                    drawn += "<th scope=\"col\"\(Self.numberClass(index, in: table))>\(escaped(column))</th>"
                }
                drawn += "</tr></thead>\n  <tbody>\n"
                for row in table.rows {
                    drawn += "    <tr>"
                    for (index, cell) in row.enumerated() {
                        drawn += "<td\(Self.numberClass(index, in: table))>\(escaped(cell))</td>"
                    }
                    drawn += "</tr>\n"
                }
                drawn += "  </tbody>\n</table>"
                html += FRUSRenderNodeHTMLSerializer.tableBox(drawn) + "\n"
            }
            for note in table.notes {
                html += "<p class=\"word-cloud-note\">\(escaped(note))</p>\n"
            }
        }
        return html + "\n"
    }

    /// ` class="num"` for a cell of a column that holds numbers, which the stylesheet aligns to the right.
    private static func numberClass(_ column: Int, in table: CollectionWordCloud.Table) -> String {
        table.numericColumns.contains(column) ? " class=\"num\"" : ""
    }

    /// The word cloud's tables' styles (L55), appended ONLY when the page prints a cloud's tables, so a page without
    /// keeps its stylesheet's bytes. The tables take the reader's own (`.frus-table`, its cells' borders and its
    /// caption's italics); these add the header cells' borders, the numbers to the right, and the sentences' size.
    /// They set no colour of text, so the export's contrast list (`CollectionExportContrastTests`) gains nothing.
    static let wordCloudCSS = """
    /* ── The word cloud's terms (L55) ─────────────────────────────────────────── */
    table.word-cloud-table { width: auto; min-width: 50%; }
    table.word-cloud-table th {
      border: 1px solid var(--color-table-border);
      padding: 0.4em 0.65em;
      text-align: left;
      vertical-align: bottom;
    }
    table.word-cloud-table .num { text-align: right; font-variant-numeric: tabular-nums; }
    p.word-cloud-caption { font-style: italic; margin: 1em 0 0.35em; }
    p.word-cloud-note { font-size: 0.9em; margin: 0.35em 0; }
    """
}
