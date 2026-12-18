// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
// `ClassificationChipRenderTests` sizes the reader's web view to a phone's width.
import UIKit
#endif

// MARK: - FRUSRenderNodeHTMLSerializerTests

/// Unit tests for `FRUSRenderNodeHTMLSerializer`.
///
/// Coverage:
/// - Block-level structural elements (heading, paragraph, dateline, letters, etc.)
/// - Inline formatting elements (bold, italic, small-caps, underline, term, etc.)
/// - Offset-invisible elements and their `data-skip="1"` attributes
/// - Table rendering with `rowspan`/`colspan` attributes
/// - List rendering with ordered, unordered, and simple types
/// - Footnote popover markup (button marker + aside popover)
/// - Interactive link URLs (`frusexplorer://` scheme)
/// - HTML character escaping
/// - Multi-node documents with body + footnotes
@Suite("FRUSRenderNodeHTMLSerializer")
struct FRUSRenderNodeHTMLSerializerTests {

    private let s = FRUSRenderNodeHTMLSerializer()

    /// Convenience: serialise a model whose `bodyNodes` are `nodes` and has no footnotes.
    private func html(_ nodes: [FRUSRenderNode]) -> String {
        s.serialize(model(body: nodes))
    }

    /// Convenience: build a minimal `FRUSDocumentRenderModel`.
    private func model(
        body: [FRUSRenderNode],
        footnotes: [FRUSRenderNode] = []
    ) -> FRUSDocumentRenderModel {
        FRUSDocumentRenderModel(documentId: "doc-1", bodyNodes: body, footnotes: footnotes)
    }

    // MARK: - Document wrapper

    @Test("Output is wrapped in div.frus-document")
    func documentWrapper() {
        let out = html([.plainText("hello")])
        #expect(out.hasPrefix("<div class=\"frus-document\">"))
        // No trailing newline — compact HTML to avoid spurious DOM text nodes
        #expect(out.hasSuffix("</div>"))
    }

    // MARK: - Block elements

    @Test("Heading emits h2.doc-heading")
    func heading() {
        let out = html([.heading([.plainText("Title")])])
        #expect(out.contains("<h2 class=\"doc-heading\">Title</h2>"))
    }

    @Test("Dateline emits p.dateline")
    func dateline() {
        let out = html([.dateline([.plainText("Washington, January 1")])])
        #expect(out.contains("<p class=\"dateline\">Washington, January 1</p>"))
    }

    @Test("Paragraph emits p.body")
    func paragraph() {
        let out = html([.paragraph([.plainText("Body text.")])])
        #expect(out.contains("<p class=\"body\">Body text.</p>"))
    }

    @Test("Letter opener emits div.letter-opener")
    func letterOpener() {
        let out = html([.letterOpener([.plainText("Dear Sir,")])])
        #expect(out.contains("<div class=\"letter-opener\">Dear Sir,</div>"))
    }

    @Test("Letter closer emits div.letter-closer")
    func letterCloser() {
        let out = html([.letterCloser([.plainText("Yours,")])])
        #expect(out.contains("<div class=\"letter-closer\">Yours,</div>"))
    }

    @Test("Salutation emits p.salutation")
    func salutation() {
        let out = html([.salutation([.plainText("To the Secretary:")])])
        #expect(out.contains("<p class=\"salutation\">To the Secretary:</p>"))
    }

    @Test("Editorial note block emits div.editorial-note with role=note")
    func editorialNoteBlock() {
        let out = html([.editorialNoteBlock([.paragraph([.plainText("Ed. note")])])])
        #expect(out.contains("<div class=\"editorial-note\" role=\"note\">"))
    }

    @Test("Title page block emits div.title-page")
    func titlePageBlock() {
        let out = html([.titlePageBlock([.plainText("Cover")])])
        #expect(out.contains("<div class=\"title-page\">"))
    }

    @Test("Attachment block emits section.attachment with data-n attribute")
    func attachmentBlock() {
        let out = html([.attachmentBlock(n: "A", children: [.plainText("content")])])
        #expect(out.contains("<section class=\"attachment\" data-n=\"A\">"))
    }

    @Test("Attachment block without n emits section.attachment without data-n")
    func attachmentBlockNoN() {
        let out = html([.attachmentBlock(n: nil, children: [.plainText("content")])])
        #expect(out.contains("<section class=\"attachment\">"))
        #expect(!out.contains("data-n"))
    }

    @Test("Attachment heading emits h3.attachment-heading")
    func attachmentHeading() {
        let out = html([.attachmentHeading([.plainText("Sub-heading")])])
        #expect(out.contains("<h3 class=\"attachment-heading\">Sub-heading</h3>"))
    }

    // MARK: - Inline elements

    @Test("Bold text emits strong")
    func boldText() {
        let out = html([.paragraph([.boldText([.plainText("bold")])])])
        #expect(out.contains("<strong>bold</strong>"))
    }

    @Test("Italic text emits em")
    func italicText() {
        let out = html([.paragraph([.italicText([.plainText("italic")])])])
        #expect(out.contains("<em>italic</em>"))
    }

    @Test("Small-caps text emits span.small-caps")
    func smallCapsText() {
        let out = html([.paragraph([.smallCapsText([.plainText("SC")])])])
        #expect(out.contains("<span class=\"small-caps\">SC</span>"))
    }

    @Test("Underline text emits span.underline")
    func underlineText() {
        let out = html([.paragraph([.underlineText([.plainText("ul")])])])
        #expect(out.contains("<span class=\"underline\">ul</span>"))
    }

    @Test("Term text emits span.term")
    func termText() {
        let out = html([.paragraph([.termText([.plainText("NSC")])])])
        #expect(out.contains("<span class=\"term\">NSC</span>"))
    }

    @Test("Supplied text emits span.supplied with brackets")
    func suppliedText() {
        let out = html([.paragraph([.suppliedText([.plainText("inserted")])])])
        #expect(out.contains("<span class=\"supplied\">[inserted]</span>"))
    }

    @Test("Sic text emits s.sic")
    func sicText() {
        let out = html([.paragraph([.sicText([.plainText("errror")])])])
        #expect(out.contains("<s class=\"sic\">errror</s>"))
    }

    @Test("Corr text emits span.corr")
    func corrText() {
        let out = html([.paragraph([.corrText([.plainText("error")])])])
        #expect(out.contains("<span class=\"corr\">error</span>"))
    }

    @Test("Formula text emits em.formula")
    func formulaText() {
        let out = html([.paragraph([.formulaText("E=mc²")])])
        #expect(out.contains("<em class=\"formula\">E=mc²</em>"))
    }

    @Test("Line break emits br (no data-skip)")
    func lineBreak() {
        let out = html([.paragraph([.plainText("a"), .lineBreak, .plainText("b")])])
        #expect(out.contains("<br>"))
        // lineBreak must NOT carry data-skip
        #expect(!out.contains("<br data-skip"))
    }

    // MARK: - Offset-invisible elements

    @Test("Page break emits span.page-break with data-skip=1 and data-page")
    func pageBreak() {
        let out = html([.pageBreak(pageNumber: .arabic(42))])
        #expect(out.contains("class=\"page-break\""))
        #expect(out.contains("data-skip=\"1\""))
        #expect(out.contains("data-page=\"42\""))
    }

    @Test("Figure block emits a figure with data-skip=1: its head, the placeholder for its image, its captions")
    func figureBlock() {
        let out = html([.figureBlock(FigureBlock(
            image: FigureImageName(volumeId: "frus1946v01", graphic: "figure_1162"),
            head: [.plainText("Map of the region")],
            captions: [[.plainText("Scale 1:1,000,000")], [.plainText("Drawn in 1946")]]))])
        #expect(out.contains(
            "<figure class=\"frus-figure\" data-skip=\"1\">"
            + "<div class=\"figure-head\">Map of the region</div>"
            + "<span class=\"figure-missing\">[Figure]</span>"
            + "<figcaption><div class=\"figure-caption\">Scale 1:1,000,000</div>"
            + "<div class=\"figure-caption\">Drawn in 1946</div></figcaption></figure>"), "\(out)")
        // The default serializer has no image source: it names no URL and embeds no bytes.
        #expect(!out.contains("<img"), "\(out)")
        #expect(!out.contains("figure_1162"), "the image's file name is printed: \(out)")
    }

    @Test("A figure inside a paragraph is a span with data-skip=1, so the paragraph is not split")
    func figureBlockInsideAParagraph() {
        let out = html([.paragraph([
            .plainText("Case "),
            .figureBlock(FigureBlock(image: FigureImageName(volumeId: "frus1897", graphic: "figure_0222"),
                                     captions: [[.plainText("A mark")]])),
            .plainText(" 17"),
        ])])
        #expect(out.contains(
            "<p class=\"body\">Case <span class=\"frus-figure in-line\" data-skip=\"1\">"
            + "<span class=\"figure-missing\">[Figure]</span>"
            + "<span class=\"figure-caption\">A mark</span></span> 17</p>"), "\(out)")
    }

    @Test("A figure with no image prints no placeholder")
    func figureBlockWithoutAnImage() {
        let out = html([.figureBlock(FigureBlock(head: [.plainText("Figure 2")]))])
        #expect(out.contains("<figure class=\"frus-figure\" data-skip=\"1\">"
                             + "<div class=\"figure-head\">Figure 2</div></figure>"), "\(out)")
        #expect(!out.contains("figure-missing"), "\(out)")
    }

    @Test("Footnote marker emits button.fn-marker with data-skip=1, popovertarget, and aria-label")
    func footnoteMarker() {
        let out = html([.paragraph([
            .plainText("Text"),
            .footnoteMarker(id: nil, type: .footnote, sequentialNumber: 1, displayLabel: "1")
        ])])
        #expect(out.contains("class=\"fn-marker\""))
        #expect(out.contains("data-skip=\"1\""))
        // #985: the target is the DOM key, not the label. This node carries no xml:id, so it
        // takes the synthesised branch of `FRUSRenderNode.footnoteDOMKey`.
        #expect(out.contains("popovertarget=\"fn-n-1\""))
        #expect(out.contains("aria-label=\"Footnote 1\""))
    }

    // MARK: - Footnote body (aside popover)

    @Test("Footnote body in model.footnotes emits aside popover with data-skip=1")
    func footnoteAside() {
        let footnoteNode = FRUSRenderNode.footnoteBody(
            id: "fn1",
            type: .footnote,
            printedNumber: "1",
            sequentialNumber: 1,
            displayLabel: "1",
            children: [.paragraph([.plainText("See also...")])]
        )
        let out = s.serialize(model(body: [], footnotes: [footnoteNode]))
        // #985: this fixture always supplied an xml:id ("fn1") that the old serializer discarded
        // in favour of the label. The id now comes from it.
        #expect(out.contains("<aside class=\"footnote fn-footnote\" id=\"fn-x-fn1\" popover data-skip=\"1\">"))
        #expect(out.contains("See also..."))
        #expect(out.contains("</aside>"))
    }

    @Test("Source footnote emits fn-source class")
    func footnoteAsideSource() {
        let fn = FRUSRenderNode.footnoteBody(
            id: nil, type: .source, printedNumber: nil,
            sequentialNumber: 1, displayLabel: "Source",
            children: [.plainText("NARA")]
        )
        let out = s.serialize(model(body: [], footnotes: [fn]))
        #expect(out.contains("fn-source"))
    }

    @Test("Editorial footnote emits fn-editorial class")
    func footnoteAsideEditorial() {
        let fn = FRUSRenderNode.footnoteBody(
            id: nil, type: .editorial, printedNumber: nil,
            sequentialNumber: 1, displayLabel: "a",
            children: [.plainText("Ed.")]
        )
        let out = s.serialize(model(body: [], footnotes: [fn]))
        #expect(out.contains("fn-editorial"))
    }

    @Test("Marker popovertarget matches footnote aside id")
    func markerMatchesAside() {
        let marker = FRUSRenderNode.footnoteMarker(id: nil, type: .footnote, sequentialNumber: 7, displayLabel: "7")
        let fn = FRUSRenderNode.footnoteBody(
            id: nil, type: .footnote, printedNumber: "7",
            sequentialNumber: 7, displayLabel: "7",
            children: [.plainText("Footnote text.")]
        )
        let out = s.serialize(model(body: [.paragraph([marker])], footnotes: [fn]))
        #expect(out.contains("popovertarget=\"fn-n-7\""))
        #expect(out.contains("id=\"fn-n-7\""))
    }

    /// #985: the test above passed throughout the lifetime of the duplicate-id bug, because a
    /// model holding one footnote cannot express a collision. This is the two-note version — an
    /// unnumbered source note ahead of a real footnote 1, which is what shipped.
    @Test("Two notes sharing a display label still get distinct ids")
    func collidingLabelsGetDistinctIDs() {
        let sourceMarker = FRUSRenderNode.footnoteMarker(
            id: nil, type: .source, sequentialNumber: 1, displayLabel: nil)
        let bodyMarker = FRUSRenderNode.footnoteMarker(
            id: "d1fn1", type: .footnote, sequentialNumber: 2, displayLabel: "1")
        let sourceNote = FRUSRenderNode.footnoteBody(
            id: nil, type: .source, printedNumber: nil, sequentialNumber: 1,
            displayLabel: nil, children: [.plainText("782.022/5-350")])
        let bodyNote = FRUSRenderNode.footnoteBody(
            id: "d1fn1", type: .footnote, printedNumber: "1", sequentialNumber: 2,
            displayLabel: "1", children: [.plainText("Not printed.")])

        let out = s.serialize(model(body: [.paragraph([sourceMarker, bodyMarker])],
                                    footnotes: [sourceNote, bodyNote]))

        let ids = out.matches(of: /id="([^"]*)"/).map { String($0.1) }
        #expect(Set(ids).count == ids.count, "duplicate ids emitted: \(ids)")

        let targets = out.matches(of: /popovertarget="([^"]*)"/).map { String($0.1) }
        #expect(targets == ["fn-n-1", "fn-x-d1fn1"],
                "each marker must target its own note, got \(targets)")
    }

    // MARK: - Tables

    @Test("Table emits table.frus-table")
    func table() {
        let cell = TableCell(rowSpan: 1, colSpan: 1, children: [.plainText("A")])
        let out = html([.tableBlock(caption: nil, rows: [[cell]])])
        #expect(out.contains("<table class=\"frus-table\">"))
        #expect(out.contains("<td"))
        #expect(out.contains("A"))
    }

    @Test("Table cell with colSpan=2 emits colspan=2")
    func tableCellColspan() {
        let cell = TableCell(rowSpan: 1, colSpan: 2, children: [.plainText("Wide")])
        let out = html([.tableBlock(caption: nil, rows: [[cell]])])
        #expect(out.contains("colspan=\"2\""))
        #expect(!out.contains("rowspan"))   // rowspan=1 is omitted
    }

    @Test("Table cell with rowSpan=3 emits rowspan=3")
    func tableCellRowspan() {
        let cell = TableCell(rowSpan: 3, colSpan: 1, children: [.plainText("Tall")])
        let out = html([.tableBlock(caption: nil, rows: [[cell]])])
        #expect(out.contains("rowspan=\"3\""))
        #expect(!out.contains("colspan"))   // colspan=1 is omitted
    }

    @Test("Table cell with both rowSpan=2 and colSpan=3")
    func tableCellBothSpans() {
        let cell = TableCell(rowSpan: 2, colSpan: 3, children: [.plainText("Big")])
        let out = html([.tableBlock(caption: nil, rows: [[cell]])])
        #expect(out.contains("rowspan=\"2\""))
        #expect(out.contains("colspan=\"3\""))
    }

    @Test("Table with multiple rows")
    func tableMultipleRows() {
        let c1 = TableCell(rowSpan: 1, colSpan: 1, children: [.plainText("R1C1")])
        let c2 = TableCell(rowSpan: 1, colSpan: 1, children: [.plainText("R2C1")])
        let out = html([.tableBlock(caption: nil, rows: [[c1], [c2]])])
        let trCount = out.components(separatedBy: "<tr>").count - 1
        #expect(trCount == 2)
        #expect(out.contains("R1C1"))
        #expect(out.contains("R2C1"))
    }

    // MARK: - Lists

    @Test("Ordered list emits ol.frus-list")
    func orderedList() {
        let out = html([.listBlock(type: "ordered", heading: nil, items: [ListItemEntry(children: [.plainText("Item")])], trailing: [])])
        #expect(out.contains("<ol class=\"frus-list\">"))
        #expect(out.contains("<li>Item</li>"))
    }

    @Test("Unordered list emits ul.frus-list")
    func unorderedList() {
        let out = html([.listBlock(type: "unordered", heading: nil, items: [ListItemEntry(children: [.plainText("Item")])], trailing: [])])
        #expect(out.contains("<ul class=\"frus-list\">"))
    }

    @Test("An item with an xml:id keeps it as id=\"ix-…\", escaped, and an item without one has none")
    func listItemIdsAreWritten() {
        let out = html([.listBlock(type: nil, heading: nil, items: [
            ListItemEntry(children: [.plainText("Agreements. See Treaties")]),
            ListItemEntry(children: [.plainText("China")], id: "in2"),
            ListItemEntry(children: [.plainText("Odd")], id: "in<3>&\""),
        ], trailing: [])])
        #expect(out.contains("<li>Agreements. See Treaties</li>"))
        #expect(out.contains("<li id=\"ix-in2\">China</li>"))
        #expect(out.contains("<li id=\"ix-in&lt;3&gt;&amp;&quot;\">Odd</li>"))
    }

    /// #2105 (L107): on a page that holds several documents, an item's id is scoped by its document's place, as a
    /// note's is (#985), so two indexes on one page, or one index entered twice, write no id twice. The reader's
    /// scope is empty, so it writes the id it always wrote, which its landing script finds.
    @Test("An item's id takes the page's scope, as a note's does, and the reader's takes none")
    func listItemIdsTakeTheScope() {
        let index = model(body: [.listBlock(type: nil, heading: nil, items: [
            ListItemEntry(children: [.plainText("China")], id: "in2"),
        ], trailing: [])])
        let scoped = FRUSRenderNodeHTMLSerializer(idScope: "doc-frus1932v04-index-").serialize(index)
        #expect(scoped.contains("<li id=\"ix-doc-frus1932v04-index-in2\">China</li>"), "\(scoped)")
        #expect(s.serialize(index).contains("<li id=\"ix-in2\">China</li>"))
    }

    /// A person link as an index entry or a list of participants names one.
    private static func name(_ text: String) -> FRUSRenderNode {
        .persNameLink(ref: "#p_1", children: [.plainText(text)], person: nil)
    }

    /// A page link as an index prints one, with a note's italic n if `note`.
    private static func page(_ number: String, note: Bool = false) -> FRUSRenderNode {
        .crossRefLink(target: "#pg_\(number)", volumeId: nil, broken: nil,
                      children: [.plainText(number)] + (note ? [.italicText([.plainText("n")])] : []))
    }

    /// An item of links alone is `class="links-only"`, whose cross-reference and person links the
    /// reader's stylesheet draws as boxes at least 24 px square for WCAG 2.2's 2.5.8: frus1961-63v06's
    /// "Davis, Richard H., 18n 24n", whose TEI prints no comma between the pages. An item with text
    /// beside its links, a comma included, is written as before.
    @Test("An item of links alone is written links-only, after its id, and an item with text beside its links as before")
    func anItemOfLinksAloneIsWrittenLinksOnly() {
        let out = html([.listBlock(type: nil, heading: nil, items: [
            ListItemEntry(children: [Self.name("Davis, Richard H.,"), .elementSpace, Self.page("18", note: true),
                                     .elementSpace, Self.page("24", note: true)]),
            ListItemEntry(children: [Self.name("Farley, Philip J.,"), .elementSpace, Self.page("18", note: true)],
                          id: "in7"),
            ListItemEntry(children: [Self.name("Brezhnev, Leonid I.,"), .elementSpace, Self.page("2"),
                                     .plainText(", "), Self.page("3")]),
        ], trailing: [])])
        #expect(out.contains("<li class=\"links-only\"><a class=\"pers-name\" href=\"frusexplorer://person/p_1\">Davis, Richard H.,</a>"
                             + "<span class=\"element-space\" data-skip=\"1\"> </span>"
                             + "<a class=\"cross-ref\" href=\"frusexplorer://doc/%23pg_18\">18<em>n</em></a>"))
        #expect(out.contains("<li id=\"ix-in7\" class=\"links-only\"><a class=\"pers-name\""))
        #expect(out.contains("<li><a class=\"pers-name\" href=\"frusexplorer://person/p_1\">Brezhnev, Leonid I.,</a>"))
        #expect(out.components(separatedBy: "links-only").count == 3, "two items are links-only: \(out)")
    }

    /// What `holdsLinksAlone(_:)` reads as text, which keeps an item's links inline: a word or a
    /// comma, supplied text's brackets and a block other than a paragraph. Formatting and a paragraph
    /// around a link, a label printed beside the item (floated into the margin), a space between two
    /// elements, a page break and a nested list are no text, and a link that holds another link is one
    /// link, whose text it holds, since the serializer writes the inner one as text. What axe reads the
    /// same way: a widget whose block holds no other text, a floated label being a block of its own.
    @Test("An item holds links alone when nothing beside its links is text, and holds none without a link")
    func whatHoldsLinksAlone() {
        let holds = FRUSRenderNodeHTMLSerializer.holdsLinksAlone
        let numeral = Self.page("III")
        let nested = FRUSRenderNode.listBlock(type: nil, heading: nil,
                                              items: [ListItemEntry(children: [.plainText("talks, "), Self.page("4")])],
                                              trailing: [])
        // A name alone, as in a list of participants, and with a label printed beside it; a contents
        // line with its title in bold; a name and a page with no space between (frus1955-57v12's
        // "Armour, Norman, Sr.,365"); a page break in the TEI, in the item and before it; a link
        // before its sub-entries; a passthrough element; a link alone in a paragraph.
        #expect(holds(ListItemEntry(children: [Self.name("William Porter")])))
        #expect(holds(ListItemEntry(lead: [.label([.plainText("(c)")])], children: [Self.name("Phil Talbot")])))
        #expect(holds(ListItemEntry(children: [.boldText([Self.page("Preface")]), .elementSpace, numeral])))
        #expect(holds(ListItemEntry(children: [Self.name("Armour, Norman, Sr.,"), Self.page("365")])))
        #expect(holds(ListItemEntry(children: [Self.page("12"), .pageBreak(pageNumber: .arabic(13)), .elementSpace,
                                               Self.page("14")])))
        #expect(holds(ListItemEntry(lead: [.other([.pageBreak(pageNumber: .arabic(316))])],
                                    children: [Self.name("Davis, Richard H.,"), .elementSpace, numeral])))
        #expect(holds(ListItemEntry(children: [Self.page("Geneva conference"), nested])))
        #expect(holds(ListItemEntry(children: [.unknown(name: "seg", children: [numeral]), .plainText(" ")])))
        #expect(holds(ListItemEntry(children: [.paragraph([numeral])])))
        // Text beside a link.
        #expect(!holds(ListItemEntry(children: [.plainText("Dean, Arthur H., "), Self.page("236")])))
        #expect(!holds(ListItemEntry(children: [Self.name("Brezhnev, Leonid I.,"), .elementSpace, Self.page("2"),
                                                .plainText(", "), Self.page("3")])))
        #expect(!holds(ListItemEntry(children: [.italicText([.plainText("see also")]), .elementSpace, numeral])))
        #expect(!holds(ListItemEntry(children: [.suppliedText([numeral])])))
        #expect(!holds(ListItemEntry(children: [.paragraph([.plainText("Memorandum, "), numeral])])))
        #expect(!holds(ListItemEntry(children: [.tableBlock(caption: nil, rows: [[TableCell(children: [numeral])]])])))
        // A link that holds a link: frus1961-63v06's "List of Kennedy Administration Volumes", whose
        // title names a person, written as one link holding the whole title; beside a comma it is inline.
        let title = FRUSRenderNode.crossRefLink(target: "#subseriesvols", volumeId: nil, broken: nil, children: [
            .boldText([.plainText("List of "), Self.name("Kennedy"), .plainText(" Administration Volumes")]),
        ])
        #expect(holds(ListItemEntry(children: [title, .elementSpace, Self.page("XXV")])))
        #expect(!holds(ListItemEntry(children: [title, .plainText(", "), Self.page("XXV")])))
        // No link.
        #expect(!holds(ListItemEntry(children: [])))
        #expect(!holds(ListItemEntry(children: [.plainText(" "), .elementSpace])))
    }

    /// How many `<a` start tags in `html` open while another `<a>` is open.
    private static func nestedLinks(in html: String) -> Int {
        var depth = 0
        var nested = 0
        var rest = html[...]
        while let tag = rest.range(of: #"<a[ >]|</a>"#, options: .regularExpression) {
            if rest[tag].hasPrefix("</") {
                depth -= 1
            } else {
                if depth > 0 { nested += 1 }
                depth += 1
            }
            rest = rest[tag.upperBound...]
        }
        return nested
    }

    /// `html`'s text, its tags taken out.
    private static func text(of html: String) -> String {
        html.replacingOccurrences(of: #"<[^>]*>"#, with: "", options: .regularExpression)
    }

    /// HTML nests no `<a>` in another: a browser's parser closes the open one at the next `<a>`, which
    /// left frus1961-63v06's contents line "Kennedy-Khrushchev Exchanges" an empty link to page 1, a
    /// person link and loose text. So a link inside a link is written as its text inside the outer
    /// link, keeping its formatting, and a tap anywhere on the outer link's text follows the outer link
    /// (S21b's follow-up, #1898's leftovers).
    @Test("A link inside a link is written as its text inside the outer link, its formatting kept, and the page holds no link inside another")
    func aLinkInsideALinkIsWrittenAsItsText() {
        // frus1961-63v06's two contents lines: a reference to page 1 holding a person, and one whose name
        // has no @corresp, which was a link to "#".
        let contents = html([.listBlock(type: nil, heading: nil, items: [
            ListItemEntry(children: [.crossRefLink(target: "#pg_1", volumeId: nil, broken: nil, children: [
                .boldText([.persNameLink(ref: "#p_ZVA1", children: [.plainText("Kennedy-Khrushchev")], person: nil),
                           .plainText(" Exchanges")]),
            ])]),
            ListItemEntry(children: [.crossRefLink(target: "#pg_XIII", volumeId: nil, broken: nil, children: [
                .boldText([.plainText("List of "), .persNameLink(ref: nil, children: [.plainText("Kennedy")], person: nil),
                           .plainText(" Administration Volumes")]),
            ])]),
        ], trailing: [])])
        #expect(contents.contains("<li class=\"links-only\"><a class=\"cross-ref\" href=\"frusexplorer://doc/%23pg_1\">"
                                  + "<strong>Kennedy-Khrushchev Exchanges</strong></a></li>"), "\(contents)")
        #expect(contents.contains("<li class=\"links-only\"><a class=\"cross-ref\" href=\"frusexplorer://doc/%23pg_XIII\">"
                                  + "<strong>List of Kennedy Administration Volumes</strong></a></li>"), "\(contents)")
        #expect(!contents.contains("pers-name"), "\(contents)")

        // A term inside a citation, a reference inside a reference, a term inside a person, a name with no
        // @corresp inside a dead reference, which keeps its explanation since neither leads anywhere, and a
        // person two levels of formatting down, before the link's text.
        let dead = BrokenRefInfo(target: "#pg_700", reason: "unknownPage", resolvedVolume: nil, resolvedAnchor: "pg_700")
        let nodes: [FRUSRenderNode] = [
            .crossRefLink(target: "frus1969-76v41#d310", volumeId: "frus1969-76v41", broken: nil, children: [
                .italicText([.plainText("Foreign Relations")]), .plainText(", vol. XLI, Western Europe; "),
                .glossLink(ref: "#t_NATO_1", children: [.plainText("NATO")], entry: nil), .plainText(", Document 310"),
            ]),
            .plainText(" and "),
            .crossRefLink(target: "#d414", volumeId: nil, broken: nil, children: [
                .crossRefLink(target: "#d414", volumeId: nil, broken: nil, children: [.italicText([.plainText("infra")])]),
            ]),
            .plainText("; "),
            .persNameLink(ref: "#p_X1", children: [
                .plainText("the "), .glossLink(ref: "#t_S1", children: [.plainText("S")], entry: nil),
            ], person: nil),
            .plainText("; "),
            .crossRefLink(target: "#pg_700", volumeId: nil, broken: dead, children: [
                .plainText("page 700 of "), .persNameLink(ref: nil, children: [.plainText("Rusk")], person: nil),
            ]),
            .plainText("; "),
            .crossRefLink(target: "#d5", volumeId: nil, broken: nil, children: [
                .boldText([.italicText([Self.name("Rusk")])]), .plainText("’s memorandum"),
            ]),
        ]
        let page = html([.paragraph(nodes)])
        #expect(page.contains("<a class=\"cross-ref\" href=\"frusexplorer://doc/frus1969-76v41%23d310/frus1969-76v41\">"
                              + "<em>Foreign Relations</em>, vol. XLI, Western Europe; NATO, Document 310</a>"), "\(page)")
        #expect(page.contains("<a class=\"cross-ref\" href=\"frusexplorer://doc/%23d414\"><em>infra</em></a>"), "\(page)")
        #expect(page.contains("<a class=\"pers-name\" href=\"frusexplorer://person/p_X1\">the S</a>"), "\(page)")
        #expect(page.contains("\">page 700 of Rusk<span class=\"cross-ref-broken-mark\""), "\(page)")
        #expect(page.contains("<a class=\"cross-ref\" href=\"frusexplorer://doc/%23d5\"><strong><em>Rusk</em></strong>’s memorandum</a>"),
                "\(page)")
        #expect(!page.contains("frusexplorer://gloss/") && !page.contains("frusexplorer://person/p_1"), "\(page)")
        // No link opens inside another, and the text is the same, so every offset is.
        for out in [contents, page] {
            #expect(Self.nestedLinks(in: out) == 0, "\(out)")
        }
        #expect(Self.text(of: contents) == "Kennedy-Khrushchev ExchangesList of Kennedy Administration Volumes")
        #expect(Self.text(of: page) == "Foreign Relations, vol. XLI, Western Europe; NATO, Document 310 and infra; the S; "
                + "page 700 of Rusk\u{2020}; Rusk’s memorandum")
        // A link with no link inside is written as before.
        #expect(html([Self.name("Rusk")]).contains("<a class=\"pers-name\" href=\"frusexplorer://person/p_1\">Rusk</a>"))
    }

    /// The outer link holds its whole text but where that would hide a working link behind one that
    /// leads nowhere, or a reference behind a card: then it gives way, written as plain text around the
    /// links it holds (`givesWayToInnerLink(_:)`), and a tap reaches the link it reached when a browser
    /// split them. 171 links in 37 volumes, each shape below the corpus's.
    @Test("A link gives way to the link it holds where it leads nowhere and the inner one works, or is a card around a working reference")
    func aLinkGivesWayToAWorkingLinkInside() {
        let dead = BrokenRefInfo(target: "#in4", reason: "unknownAnchor", resolvedVolume: nil, resolvedAnchor: nil)
        // frus1964-68v12 d238: a name with no @corresp, a link to "#", around a name with one.
        let bill = html([.persNameLink(ref: nil, children: [
            .plainText("Bill "), .persNameLink(ref: "#p_MWMCJ1", children: [.plainText("Martin")], person: nil),
        ], person: nil)])
        #expect(bill.contains("Bill <a class=\"pers-name\" href=\"frusexplorer://person/p_MWMCJ1\">Martin</a>"), "\(bill)")
        #expect(!bill.contains("href=\"#\""), "\(bill)")
        // frus1981-88v38 d123: a name with no @corresp around a term, in bold.
        let lse = html([.persNameLink(ref: nil, children: [
            .boldText([.glossLink(ref: "#t_LSE_1", children: [.plainText("LSE")], entry: nil)]),
        ], person: nil)])
        #expect(lse.contains("<strong><a class=\"gloss\" href=\"frusexplorer://gloss/t_LSE_1\">LSE</a></strong>"), "\(lse)")
        #expect(!lse.contains("pers-name"), "\(lse)")
        // frus1945-50Intel's index: a dead "See" reference around a name.
        let lovett = html([.crossRefLink(target: "#in4", volumeId: nil, broken: dead, children: [
            .persNameLink(ref: "#p_LRA1", children: [.plainText("Lovett")], person: nil), .plainText(" Board proposal"),
        ])])
        #expect(lovett.contains("<a class=\"pers-name\" href=\"frusexplorer://person/p_LRA1\">Lovett</a> Board proposal"), "\(lovett)")
        #expect(!lovett.contains("cross-ref-broken"), "\(lovett)")
        // frus1873p1v1's and frus1948v03's indexes: a "See" reference inside a name, and inside a term.
        let jay = html([.persNameLink(ref: "#p_JJ1", children: [
            .crossRefLink(target: "#in10", volumeId: nil, broken: nil, children: [.plainText("JAY, JOHN")]),
        ], person: nil)])
        #expect(jay.contains("<a class=\"cross-ref\" href=\"frusexplorer://doc/%23in10\">JAY, JOHN</a>"), "\(jay)")
        #expect(!jay.contains("pers-name"), "\(jay)")
        let benelux = html([.glossLink(ref: "#t_Benelux1", children: [
            .crossRefLink(target: "#in8", volumeId: nil, broken: nil, children: [.plainText("Benelux")]),
        ], entry: nil)])
        #expect(benelux.contains("<a class=\"cross-ref\" href=\"frusexplorer://doc/%23in8\">Benelux</a>"), "\(benelux)")
        #expect(!benelux.contains("class=\"gloss\""), "\(benelux)")
        // No giving way where nothing inside leads anywhere, or where a card holds a card: the outer
        // holds all its text (frus1977-80v22's persons list names one person twice, one inside the other).
        let deadNames = html([.persNameLink(ref: nil, children: [
            .plainText("A "), .persNameLink(ref: nil, children: [.plainText("B")], person: nil),
        ], person: nil)])
        #expect(deadNames.contains("<a class=\"pers-name\" href=\"#\">A B</a>"), "\(deadNames)")
        let teng = html([.persNameLink(ref: "#p_TH_1", children: [
            .persNameLink(ref: "#p_TH_1", children: [.plainText("Teng")], person: nil), .plainText(" Hsiao-p’ing"),
        ], person: nil)])
        #expect(teng.contains("<a class=\"pers-name\" href=\"frusexplorer://person/p_TH_1\">Teng Hsiao-p’ing</a>"), "\(teng)")
        for out in [bill, lse, lovett, jay, benelux, deadNames, teng] {
            #expect(Self.nestedLinks(in: out) == 0, "\(out)")
        }
        #expect(Self.text(of: bill + lovett + jay) == "Bill MartinLovett Board proposalJAY, JOHN")
        // An item holds links alone as the links are written: a name that gives way to its "See"
        // reference, or to the one link inside it, does; "Bill" beside Martin's link is text.
        let holds = FRUSRenderNodeHTMLSerializer.holdsLinksAlone
        #expect(holds(ListItemEntry(children: [.persNameLink(ref: "#p_JJ1", children: [
            .crossRefLink(target: "#in10", volumeId: nil, broken: nil, children: [.plainText("JAY, JOHN")]),
        ], person: nil)])))
        #expect(holds(ListItemEntry(children: [.persNameLink(ref: nil, children: [Self.name("Martin")], person: nil)])))
        #expect(!holds(ListItemEntry(children: [.persNameLink(ref: nil, children: [.plainText("Bill "), Self.name("Martin")],
                                                              person: nil)])))
    }

    @Test("Simple list emits ul.frus-list.simple")
    func simpleList() {
        let out = html([.listBlock(type: "simple", heading: nil, items: [ListItemEntry(children: [.plainText("Item")])], trailing: [])])
        #expect(out.contains("<ul class=\"frus-list simple\">"))
    }

    @Test("Nil-type list defaults to ul.frus-list")
    func nilTypeList() {
        let out = html([.listBlock(type: nil, heading: nil, items: [ListItemEntry(children: [.plainText("Item")])], trailing: [])])
        #expect(out.contains("<ul class=\"frus-list\">"))
    }

    // MARK: - Interactive links

    @Test("persNameLink emits a.pers-name with frusexplorer://person/ URL")
    func persNameLink() {
        let out = html([.persNameLink(
            ref: "#p_HK1",
            children: [.plainText("Kissinger")],
            person: nil
        )])
        #expect(out.contains("class=\"pers-name\""))
        #expect(out.contains("href=\"frusexplorer://person/p_HK1\""))
        #expect(out.contains("Kissinger"))
    }

    @Test("persNameLink with nil ref uses # href")
    func persNameLinkNilRef() {
        let out = html([.persNameLink(ref: nil, children: [.plainText("Name")], person: nil)])
        #expect(out.contains("href=\"#\""))
    }

    @Test("glossLink emits a.gloss with frusexplorer://gloss/ URL")
    func glossLink() {
        let out = html([.glossLink(
            ref: "#t_NSC1",
            children: [.plainText("NSC")],
            entry: nil
        )])
        #expect(out.contains("class=\"gloss\""))
        #expect(out.contains("href=\"frusexplorer://gloss/t_NSC1\""))
    }

    @Test("crossRefLink with volumeId emits frusexplorer://doc/docId/vol (target first)")
    func crossRefLinkWithVolume() {
        let out = html([.crossRefLink(
            target: "d42",
            volumeId: "frus1969-76v02",
            broken: nil,
            children: [.plainText("Doc 42")]
        )])
        #expect(out.contains("class=\"cross-ref\""))
        // Target is first so FRUSURLSchemeHandler can extract it as pathComponents[0].
        #expect(out.contains("href=\"frusexplorer://doc/d42/frus1969-76v02\""))
    }

    @Test("crossRefLink without volumeId emits frusexplorer://doc/docId")
    func crossRefLinkNoVolume() {
        let out = html([.crossRefLink(
            target: "d5",
            volumeId: nil,
            broken: nil,
            children: [.plainText("Doc 5")]
        )])
        #expect(out.contains("href=\"frusexplorer://doc/d5\""))
    }

    @Test("A broken crossRefLink emits a non-navigable brokenref span, not a doc link")
    func crossRefLinkBroken() {
        let info = BrokenRefInfo(target: "frus1877#pg_1077", reason: "unknownPage",
                                 resolvedVolume: "frus1877", resolvedAnchor: "pg_1077")
        let out = html([.crossRefLink(
            target: "frus1877#pg_1077",
            volumeId: "frus1877",
            broken: info,
            children: [.plainText("page 1077")]
        )])
        #expect(out.contains("class=\"cross-ref-broken\""))
        #expect(out.contains("frusexplorer://brokenref/"))
        #expect(!out.contains("frusexplorer://doc/"))
        // The marker glyph must be offset-invisible so it doesn't shift highlight offsets.
        #expect(out.contains("cross-ref-broken-mark") && out.contains("data-skip=\"1\""))
        #expect(out.contains("role=\"button\""))
        // The display text (children) is preserved as real flat text.
        #expect(out.contains("page 1077"))
        // VoiceOver's label, by reason. Its sentence is the kit's one `String(localized:)` whose key
        // is itself an interpolated literal, so on Linux this checks FRUSCoreKit's stand-in for it.
        #expect(out.contains("aria-label=\"Unresolved cross-reference: the referenced page could not be found. Activate for details.\""),
                "\(out)")
        for (reason, detail) in [("unknownVolume", "the referenced volume isn't part of this collection"),
                                 ("emptyTarget", "it has no destination"),
                                 ("unknownAnchor", "the referenced document or section no longer exists")] {
            #expect(FRUSRenderNodeHTMLSerializer.brokenRefAriaLabel(reason: reason)
                    == "Unresolved cross-reference: \(detail). Activate for details.")
        }
    }

    // MARK: - A page link carries what its footnote names (#1509)

    @Test("A page link with a footnote's hint carries it as its query; one without carries none; a broken one carries none (#1509)")
    func pageLinkCarriesItsHint() {
        let hint = PageCitationHint(documentNumbers: ["497"], days: [.init(month: 8, day: 17, year: 1888)])
        let hinted = html([.crossRefLink(target: "#pg_683", volumeId: nil, broken: nil, citing: hint,
                                         children: [.plainText("683")])])
        #expect(hinted.contains("href=\"frusexplorer://doc/%23pg_683?no=497&amp;day=8-17-1888\""), "\(hinted)")
        let plain = html([.crossRefLink(target: "#pg_683", volumeId: nil, broken: nil,
                                        children: [.plainText("683")])])
        #expect(plain.contains("href=\"frusexplorer://doc/%23pg_683\""), "\(plain)")
        let info = BrokenRefInfo(target: "#pg_683", reason: "unknownPage", resolvedVolume: nil,
                                 resolvedAnchor: "pg_683")
        let broken = html([.crossRefLink(target: "#pg_683", volumeId: nil, broken: info, citing: hint,
                                         children: [.plainText("683")])])
        #expect(!broken.contains("no=497"), "\(broken)")
    }

    #if !SWIFT_PACKAGE // FRUSURLSchemeHandler is the app's
    @Test("The scheme handler hands a page link's hint back with the tap, and none for a link that carries none (#1509)")
    @MainActor
    func schemeHandlerReadsTheHint() throws {
        let handler = FRUSURLSchemeHandler()
        var received: [(String, String?, PageCitationHint?)] = []
        handler.onCrossRefTap = { received.append(($0, $1, $2)) }
        handler.dispatch(url: try #require(URL(string: "frusexplorer://doc/%23pg_683?no=497&day=8-17-1888")))
        handler.dispatch(url: try #require(URL(string: "frusexplorer://doc/%23pg_683/frus1888p1")))
        #expect(received.count == 2)
        #expect(received.first?.0 == "#pg_683")
        #expect(received.first?.1 == nil)
        #expect(received.first?.2 == PageCitationHint(documentNumbers: ["497"],
                                                       days: [.init(month: 8, day: 17, year: 1888)]))
        #expect(received.last?.1 == "frus1888p1")
        #expect(received.last?.2 == nil)
    }
    #endif

    @Test("The converter gives a page link the hint of the footnote it sits in, and none to one in an editorial note's own text or to a link that is not to a page (#1509)")
    func converterGivesPageLinksTheirFootnotesHint() {
        let note: [FRUSASTNode] = [
            .text("Mr. Bayard to Count Arco Valley, August 17, 1888, printed as Doc. No. 497 post, page "),
            .crossReference(target: "#pg_683", targetVolumeId: nil, children: [.text("683")]),
            .text("; see also "),
            .crossReference(target: "#d12", targetVolumeId: nil, children: [.text("Document 12")]),
            .text("."),
        ]
        let ast = FRUSDocumentAST(documentId: "d230", nodes: [
            .paragraph(children: [.text("Text."), .footnote(id: "d230fn1", type: .footnote,
                                                             printedNumber: "1", children: note)]),
            .editorialNote([.paragraph(children: [
                .text("See August 17, page "),
                .crossReference(target: "#pg_683", targetVolumeId: nil, children: [.text("683")])])]),
        ])
        var converter = ASTToRenderNodeConverter()
        let model = converter.convert(ast)
        var links: [(String, PageCitationHint?)] = []
        func collect(_ nodes: [FRUSRenderNode]) {
            for node in nodes {
                switch node {
                case .crossRefLink(let target, _, _, let citing, let children):
                    links.append((target, citing))
                    collect(children)
                case .paragraph(let children), .editorialNoteBlock(let children):
                    collect(children)
                case .footnoteBody(_, _, _, _, _, let children):
                    collect(children)
                default:
                    break
                }
            }
        }
        collect(model.footnotes)
        collect(model.bodyNodes)
        #expect(links.count == 3, "\(links.map(\.0))")
        // The footnote's page link: what the indexer builds from the same footnote.
        #expect(links.first { $0.0 == "#pg_683" }?.1 == PageCitationHint(noteChildren: note))
        // The whole footnote's: the other reference's own text names Document 12.
        #expect(links.first { $0.0 == "#pg_683" }?.1?.documentNumbers == ["497", "12"])
        #expect(links.first { $0.0 == "#d12" }.map { $0.1 == nil } == true)
        // The editorial note's own page link: in no footnote, so no hint.
        #expect(links.filter { $0.0 == "#pg_683" }.count == 2)
        #expect(links.last { $0.0 == "#pg_683" }.map { $0.1 == nil } == true)
    }

    #if !SWIFT_PACKAGE // FRUSURLSchemeHandler is the app's
    @Test("brokenref href round-trips hostile targets through the scheme handler dispatch")
    @MainActor
    func brokenRefRoundTrip() throws {
        // Targets with '/', '%', '#', and spaces — the strict alphanumeric encoding plus the
        // dispatch's single decode must recover the verbatim string in every case.
        for target in ["frus1877#pg_1077", "#dX", "a/b#pg_1", "we%2Fird#x", "sp ace#1"] {
            let info = BrokenRefInfo(target: target, reason: "unknownAnchor",
                                     resolvedVolume: nil, resolvedAnchor: nil)
            let out = html([.crossRefLink(target: target, volumeId: nil,
                                          broken: info, children: [.plainText("t")])])
            // Extract the emitted href.
            guard let range = out.range(of: "href=\"frusexplorer://brokenref/"),
                  let end = out[range.upperBound...].firstIndex(of: "\"") else {
                Issue.record("no brokenref href for \(target)"); continue
            }
            let encoded = String(out[range.upperBound..<end])
            let url = try #require(URL(string: "frusexplorer://brokenref/\(encoded)"))

            let handler = FRUSURLSchemeHandler()
            let model = FRUSDocumentRenderModel(
                documentId: "d1",
                bodyNodes: [.crossRefLink(target: target, volumeId: nil,
                                          broken: info, children: [.plainText("t")])],
                footnotes: [])
            handler.register(model: model)
            var received: BrokenRefInfo?
            handler.onBrokenRefTap = { received = $0 }
            handler.dispatch(url: url)
            #expect(received?.target == target, "round-trip failed for \(target)")
        }
    }
    #endif

    // MARK: - Unknown elements

    @Test("Unknown element emits span.unknown with data-element-name")
    func unknownElement() {
        let out = html([.unknown(name: "floatingText", children: [.plainText("content")])])
        #expect(out.contains("<span class=\"unknown\" data-element-name=\"floatingText\">"))
        #expect(out.contains("content"))
    }

    // MARK: - HTML escaping

    @Test("Ampersand is escaped to &amp;")
    func escapeAmpersand() {
        let out = html([.plainText("AT&T")])
        #expect(out.contains("AT&amp;T"))
        #expect(!out.contains("AT&T"))
    }

    @Test("Less-than is escaped to &lt;")
    func escapeLessThan() {
        let out = html([.plainText("a < b")])
        #expect(out.contains("a &lt; b"))
    }

    @Test("Greater-than is escaped to &gt;")
    func escapeGreaterThan() {
        let out = html([.plainText("b > a")])
        #expect(out.contains("b &gt; a"))
    }

    @Test("Double quote is escaped to &quot; in text content")
    func escapeDoubleQuote() {
        let out = html([.plainText("He said \"hello\"")])
        #expect(out.contains("He said &quot;hello&quot;"))
    }

    @Test("All four special characters in one string")
    func escapeAll() {
        let out = html([.plainText("<script>alert(\"x\")</script> & done")])
        #expect(out.contains("&lt;script&gt;"))
        #expect(out.contains("&quot;x&quot;"))
        #expect(out.contains("&amp; done"))
    }

    @Test("HTML characters in footnote display label are escaped")
    func escapedFootnoteLabel() {
        let marker = FRUSRenderNode.footnoteMarker(id: nil, type: .footnote, sequentialNumber: 1, displayLabel: "1")
        let fn = FRUSRenderNode.footnoteBody(
            id: nil, type: .footnote, printedNumber: "1",
            sequentialNumber: 1, displayLabel: "1",
            children: [.plainText("Text")]
        )
        let out = s.serialize(model(body: [.paragraph([marker])], footnotes: [fn]))
        // No raw < or > should appear in attribute values
        #expect(!out.contains("popovertarget=\"fn-<"))
        #expect(!out.contains("id=\"fn-<"))
    }

    // MARK: - Multi-node documents

    @Test("Document with body and footnotes: footnote asides appear after body")
    func bodyBeforeFootnotes() {
        let body: [FRUSRenderNode] = [
            .heading([.plainText("Document 1")]),
            .paragraph([.plainText("Content."), .footnoteMarker(id: nil, type: .footnote, sequentialNumber: 1, displayLabel: "1")])
        ]
        let footnote = FRUSRenderNode.footnoteBody(
            id: nil, type: .footnote, printedNumber: nil,
            sequentialNumber: 1, displayLabel: "1",
            children: [.paragraph([.plainText("Footnote text.")])]
        )
        let out = s.serialize(model(body: body, footnotes: [footnote]))

        let headingPos = out.range(of: "<h2")!.lowerBound
        let asidePos  = out.range(of: "<aside")!.lowerBound
        #expect(headingPos < asidePos)
    }

    @Test("Document with no footnotes produces no aside elements")
    func noFootnotes() {
        let out = html([.paragraph([.plainText("Simple paragraph.")])])
        #expect(!out.contains("<aside"))
        #expect(!out.contains("popover"))
    }

    @Test("Empty body nodes produces minimal wrapper")
    func emptyBody() {
        let out = s.serialize(model(body: [], footnotes: []))
        #expect(out == "<div class=\"frus-document\"></div>")
    }

    // MARK: - Page number formats

    @Test("Arabic page break uses integer label")
    func pageBreakArabic() {
        let out = html([.pageBreak(pageNumber: .arabic(17))])
        #expect(out.contains("data-page=\"17\""))
    }

    @Test("Prefixed page break preserves prefix string")
    func pageBreakPrefixed() {
        let out = html([.pageBreak(pageNumber: .prefixed("A-12"))])
        #expect(out.contains("data-page=\"A-12\""))
    }

    @Test("Unparseable page break preserves raw string")
    func pageBreakUnparseable() {
        let out = html([.pageBreak(pageNumber: .unparseable("??"))])
        #expect(out.contains("data-page=\"??\""))
    }

    @Test("A page printed without its number keeps its brackets, as it did while it was unparseable (#1503 review round 1)")
    func pageBreakUnnumbered() {
        let out = html([.pageBreak(pageNumber: .unnumbered(31))])
        #expect(out.contains("data-page=\"[31]\""))
    }

    /// `frus1871`'s d1–d6 and the President's messages of `frus1862` and `frus1865p1` show these
    /// numbers in the reader: the message's own page 20 reads 20, as printed.
    @Test("A page of another pagination shows the number it prints, without brackets (#1511 review round 1)")
    func pageBreakOtherPagination() {
        let out = html([.pageBreak(pageNumber: .otherPagination(20))])
        #expect(out.contains("data-page=\"20\""), "\(out)")
    }

    // MARK: - data-skip invariants (offset model correctness)

    @Test("lineBreak does NOT carry data-skip")
    func lineBreakNoSkip() {
        let out = html([.lineBreak])
        #expect(out.contains("<br>"))
        #expect(!out.contains("data-skip"))
    }

    @Test("pageBreak carries data-skip=1")
    func pageBreakHasSkip() {
        let out = html([.pageBreak(pageNumber: .arabic(1))])
        #expect(out.contains("data-skip=\"1\""))
    }

    @Test("footnoteMarker carries data-skip=1")
    func footnoteMarkerHasSkip() {
        let out = html([.footnoteMarker(id: nil, type: .footnote, sequentialNumber: 2, displayLabel: "2")])
        #expect(out.contains("data-skip=\"1\""))
    }

    @Test("figureBlock carries data-skip=1")
    func figureBlockHasSkip() {
        let out = html([.figureBlock(FigureBlock(head: [.plainText("alt")]))])
        #expect(out.contains("<figure class=\"frus-figure\" data-skip=\"1\">"))
    }

    @Test("footnoteBody aside carries data-skip=1")
    func footnoteBodyHasSkip() {
        let fn = FRUSRenderNode.footnoteBody(
            id: nil, type: .footnote, printedNumber: nil,
            sequentialNumber: 1, displayLabel: "1",
            children: [.plainText("text")]
        )
        let out = s.serialize(model(body: [], footnotes: [fn]))
        #expect(out.contains("data-skip=\"1\""))
    }

    @Test("Regular text nodes do NOT carry data-skip")
    func plainTextNoSkip() {
        let out = html([.plainText("hello")])
        #expect(!out.contains("data-skip"))
    }

    @Test("paragraphs do NOT carry data-skip")
    func paragraphNoSkip() {
        let out = html([.paragraph([.plainText("content")])])
        #expect(!out.contains("data-skip"))
    }
}

// MARK: - ClassificationChipSerializationTests (Source Explorer Phase 5)

/// Verifies the opt-in classification chip on `.source` footnotes: present in both
/// the popover aside and the visible footnotes section when the serializer is
/// created with `annotateSourceClassification: true` and the note carries a
/// confident marking sentence; absent by default (exports byte-identical), absent
/// for non-source footnotes, and absent when the note has no marking sentence.
///
/// These assertions read markup only, so they passed while the chip was drawn broken (#1386);
/// `FootnoteListIndentRenderTests` below renders it through the stylesheet.
///
/// Version history:
///   1.0 — Session 2026-07-04: Source Explorer Phase 5 step 1
///   1.1 — Session 2026-09-23: `sourceWithMarking` is static, shared with the render test (#1386)
///   1.2 — FRUSCoreKit, part 1: compiled by the package's FRUSCoreKitTests too, against FRUSCoreKit
///          alone
///   1.3 — L146 (#2275): the words a screen reader says before the marking are text, hidden from sight, just
///          before each chip, and the chip carries no `aria-label`; `sourceWithLongestMarking` is the corpus's
///          longest marking, which `ClassificationChipRenderTests` lays out; the words leave Look Up in NARA's
///          candidates as they were; and a host's page, with its own figure links, is the app's, words and rule
@Suite("FRUSRenderNodeHTMLSerializer — classification chip")
struct ClassificationChipSerializationTests {

    /// A source footnote whose sentence 2 is a classification-markings sentence.
    ///
    /// Static and internal since #1386, because `FootnoteListIndentRenderTests` renders the
    /// same note through the reader's stylesheet: one fixture, so the chip it measures is the
    /// chip this suite pins the markup of.
    static let sourceWithMarking = FRUSRenderNode.footnoteBody(
        id: "fn1", type: .source, printedNumber: "1",
        sequentialNumber: 1, displayLabel: "1",
        children: [.paragraph([.plainText(
            "Source: National Archives, RG 59, Central Files 1967-69, POL 27 ARAB-ISR. Secret; Nodis. Drafted by Read.")])]
    )

    /// The longest marking a source note prints, 93 characters, in `frus1964-68v12/d95` and four other documents
    /// (#2275, read from 1.1 (1865)'s index of the whole corpus: 1,904 markings in 71,171 documents).
    static let longestMarking =
        "Secret; Priority; No Foreign Dissem; Controlled Dissem; No Dissem Abroad; Background Use Only"

    /// `frus1964-68v12/d95`'s source note, as the volume prints it.
    static let sourceWithLongestMarking = FRUSRenderNode.footnoteBody(
        id: "fn1", type: .source, printedNumber: nil,
        sequentialNumber: 1, displayLabel: nil,
        children: [.paragraph([.plainText(
            "Source: Johnson Library, National Security File, Country File, Italy, Vol. 1. \(longestMarking). "
            + "Sent to Army Staff Command, DIA, State Department, and NSA.")])]
    )

    /// The words a screen reader says before a chip's marking, as the chip's `aria-label` began until #2275.
    static let chipWords = "Classification markings: "

    /// The markup of a chip and the words before it, for `marking`.
    static func chipHTML(_ marking: String) -> String {
        "<span class=\"visually-hidden\" data-skip=\"1\">\(chipWords)</span>"
            + "<span class=\"classification-chip\" data-skip=\"1\">\(marking)</span>"
    }

    private func serialize(_ footnote: FRUSRenderNode, annotate: Bool) -> String {
        FRUSRenderNodeHTMLSerializer(annotateSourceClassification: annotate)
            .serialize(FRUSDocumentRenderModel(documentId: "doc-1", bodyNodes: [], footnotes: [footnote]))
    }

    /// #2275: the chip's words were an `aria-label` on a plain `<span>`, which ARIA says can't be named, so whether a
    /// screen reader said them was up to the screen reader (axe-core lists it as `aria-prohibited-attr`); one that
    /// skipped them read the marking twice, in the note and in the chip, with nothing to say why. Now they are text,
    /// hidden from sight, just before each chip and in the same parent: the note's item in the Footnotes list, whose
    /// own children take no hanging indent, and its popover.
    @Test("Annotated source footnote gets the chip in aside AND footnotes section, each after its words for a screen reader")
    func chipPresentWhenAnnotated() {
        let out = serialize(Self.sourceWithMarking, annotate: true)
        let occurrences = out.components(separatedBy: "class=\"classification-chip\"").count - 1
        #expect(occurrences == 2,
                "the chip must appear in the popover aside and the visible footnotes section; got \(occurrences)")
        #expect(out.contains(">Secret; Nodis</span>"),
                "the chip text is the extracted marking sentence")
        let chip = Self.chipHTML("Secret; Nodis")
        #expect(out.components(separatedBy: chip + "</aside>").count - 1 == 1,
                "the popover must end with the chip, its words just before it: \(out)")
        #expect(out.components(separatedBy: chip + "</li>").count - 1 == 1,
                "the Footnotes list's item must end with the chip, its words just before it: \(out)")
        #expect(!out.contains("aria-label=\"Classification markings"),
                "the words are text now; an aria-label on a span may go unheard")
    }

    /// #2275: a host outside the app writes the reader's page with its own figure links
    /// (`FRUSRenderNodeHTMLSerializer.reader(figureURL:)`, `ReaderRendering.swift`). For a document with no figure its
    /// page is the app's byte for byte, so it has the words before each chip and the rule that hides them.
    @Test("A host's reader page, with its own figure links, has the words before each chip and the rule that hides them")
    func aHostsPageHasTheWordsAndTheirRule() {
        let model = FRUSDocumentRenderModel(
            documentId: "frus1964-68v12/d95",
            bodyNodes: [.paragraph([.plainText("The Ambassador called at noon.")])],
            footnotes: [Self.sourceWithLongestMarking]
        )
        let hosted = ReaderPage.build(model: model, serializer: .reader(figureURL: { _ in nil }))
        #expect(hosted == ReaderPage.build(model: model), "a host's page differs from the app's")
        #expect(hosted.components(separatedBy: Self.chipHTML(Self.longestMarking)).count - 1 == 2,
                "the host's page must hold the words before both chips")
        #expect(hosted.contains(ReaderPage.documentCSS) && ReaderPage.documentCSS.contains("\n.visually-hidden {\n"),
                "the host's page lacks the rule that hides the words")
    }

    /// #2275: a selection in a note that the offset engine can't map sends Look Up in NARA the note's whole text, its
    /// item's or its popover's `textContent` (`enclosingBlockText`), and the chip's words are in it now, before the
    /// marking that was in it already. For notes that name a lot, a decimal file and a library, each with its marking,
    /// the lookup offers the same candidates with the words and without them, from the item and from the popover.
    @Test("The words before the chip leave what Look Up in NARA offers for a note as it was")
    func chipWordsLeaveTheLookupAlone() throws {
        let notes: [(note: String, marking: String, citation: String)] = [
            // frus1961-63v06/d96, which FRUS Explorer Light tried the change on.
            ("Source: Department of State, Presidential Correspondence, Lot 66 D 204. "
             + "Secret; Verbatim Text; Operational Immediate; Eyes Only. Drafted and approved by James E. Goodby of ACDA "
             + "and cleared by Bundy, Foster (ACDA), and Davis (EUR). Repeated to Geneva and London.",
             "Secret; Verbatim Text; Operational Immediate; Eyes Only", "Lot 66 D 204"),
            // frus1955-57v10/d42.
            ("Source: Department of State, Central Files, 460.509/1–755. Secret; Priority. Repeated to Paris.",
             "Secret; Priority", "460.509/1–755"),
            // frus1964-68v12/d95.
            ("Source: Johnson Library, National Security File, Country File, Italy, Vol. 1. \(Self.longestMarking). "
             + "Sent to Army Staff Command, DIA, State Department, and NSA.",
             Self.longestMarking, "Johnson Library, National Security File, Country File, Italy"),
        ]
        var offered = 0
        for (note, marking, citation) in notes {
            let footnote = FRUSRenderNode.footnoteBody(id: "fn1", type: .source, printedNumber: nil, sequentialNumber: 1,
                                                       displayLabel: nil, children: [.paragraph([.plainText(note)])])
            let html = serialize(footnote, annotate: true)
            for (open, close) in [("<aside ", "</aside>"), ("<li class=\"fn-list-item\"", "</li>")] {
                let start = try #require(html.range(of: open), "no \(open)")
                let end = try #require(html.range(of: close, range: start.upperBound..<html.endIndex), "no \(close)")
                let text = Self.textContent(String(html[start.lowerBound..<end.upperBound]))
                #expect(text.contains(Self.chipWords + marking), "\(open): the words are not before the marking: \(text)")
                let before = text.replacingOccurrences(of: Self.chipWords, with: "")
                for selection in [citation, marking, note] {
                    let now = NARALookupAnalyzer.candidates(selection: selection, context: text)
                    #expect(now == NARALookupAnalyzer.candidates(selection: selection, context: before),
                            "\(open) “\(selection)”: the words change what the lookup offers")
                    offered += now.count
                }
            }
        }
        // Vacuity: the notes' citations are ones the lookup reads, so the comparisons compare candidates.
        #expect(offered > 0, "the lookup offered nothing for any note, so the comparison proves nothing")
    }

    /// The text of an element's markup, as the DOM's `textContent` reads it: its tags dropped and its five entities
    /// read, which is all the serializer writes.
    static func textContent(_ html: String) -> String {
        html.replacingOccurrences(of: "<[^>]*>", with: "", options: .regularExpression)
            .replacingOccurrences(of: "&lt;", with: "<").replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&quot;", with: "\"").replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&amp;", with: "&")
    }

    @Test("Default serializer (exports) emits no chip")
    func chipAbsentByDefault() {
        let out = serialize(Self.sourceWithMarking, annotate: false)
        #expect(!out.contains("classification-chip"),
                "export output must be unchanged by the Phase 5 chip")
    }

    @Test("Non-source footnotes never get a chip")
    func chipAbsentForRegularFootnote() {
        let fn = FRUSRenderNode.footnoteBody(
            id: "fn2", type: .footnote, printedNumber: "2",
            sequentialNumber: 2, displayLabel: "2",
            children: [.paragraph([.plainText("See document 12. Secret; Nodis.")])]
        )
        let out = serialize(fn, annotate: true)
        #expect(!out.contains("classification-chip"))
    }

    @Test("Source note without a marking sentence gets no chip")
    func chipAbsentWithoutMarking() {
        let fn = FRUSRenderNode.footnoteBody(
            id: "fn3", type: .source, printedNumber: "1",
            sequentialNumber: 1, displayLabel: "1",
            children: [.paragraph([.plainText(
                "Source: Department of State, Central Files, 711.11/3-1545.")])]
        )
        let out = serialize(fn, annotate: true)
        #expect(!out.contains("classification-chip"),
                "a citation-only note has no sentence 2 marking — no chip, no junk")
    }

    @Test("Bracket-wrapped [Source: …] notes normalize before marking extraction")
    func chipHandlesBracketWrapper() {
        let fn = FRUSRenderNode.footnoteBody(
            id: "fn4", type: .source, printedNumber: "1",
            sequentialNumber: 1, displayLabel: "1",
            children: [.paragraph([.plainText(
                "[Source: Johnson Library, National Security File, Country File, Vietnam. Top Secret; Sensitive.]")])]
        )
        let out = serialize(fn, annotate: true)
        #expect(out.contains(">Top Secret; Sensitive</span>"),
                "the [Source: …] wrapper must collapse exactly as indexing does before extraction")
    }
}

#if !SWIFT_PACKAGE // HTMLTemplate and the WebKit harness are the app's
// MARK: - FootnoteListIndentRenderTests (#1386)

/// Renders the reader's Footnotes list through its real stylesheet in a `WKWebView` and
/// measures what `ClassificationChipSerializationTests` cannot: the chip's markup was right
/// all along, and the chip was still drawn broken.
///
/// #985 hung each footnote's printed number in the margin with `padding-left: 2.2em;
/// text-indent: -2.2em` on `li.fn-list-item`. `text-indent` is INHERITED and applies to the
/// first line of every block container — and an `inline-block` is one — so the classification
/// chip (an inline-block appended to the same `li`) drew its text 2.2em left of where its box
/// began: "Top" outside the capsule in `frus1961-63v14/d201`. A `.frus-list` inside a note
/// inherited the same indent, pulling each item's first line into the number column. #985
/// reset its own label and nothing else. The fix stops the hang at the item's own first line
/// (`.fn-list-item > * { text-indent: 0; }`); these tests are the class guard, so a chip-only
/// reset fails the sweep on the list.
///
/// Version history:
///   1.0 — Session 2026-09-23: #1386
///   1.1 — FRUSCoreKit, part 1: inside `#if !SWIFT_PACKAGE`, since it loads the app's
///          `HTMLTemplate` page in WebKit; the package's FRUSCoreKitTests compiles the rest of this
///          file against FRUSCoreKit alone
@Suite("Reader footnotes — the hanging indent stops at the item's own first line (#1386)")
@MainActor
struct FootnoteListIndentRenderTests {

    /// One computed-style row from the sweep: a non-inline descendant of a `li.fn-list-item`.
    private struct SweptElement: Decodable {
        /// The element's path below its footnote item, e.g. `fnote-x-fn2 ul.frus-list.simple > li`.
        let path: String
        /// Lower-cased tag name.
        let tag: String
        /// The raw `class` attribute, or `""`.
        let className: String
        /// `true` when the element sits inside a `.frus-list` (a list held by the note).
        let inList: Bool
        /// Computed `display`.
        let display: String
        /// Computed `text-indent`, as WebKit serialises it (`0px`, `-24.200001px`).
        let textIndent: String
    }

    /// What the sweep script returns.
    private struct SweepReport: Decodable {
        /// Computed `text-indent` of each `li.fn-list-item`, in document order.
        let itemIndents: [String]
        /// Every descendant of those items whose computed `display` is not `inline`.
        let sweep: [SweptElement]
    }

    /// The chip's border box and the box of its text, in viewport coordinates.
    private struct ChipGeometry: Decodable {
        /// The chip's text, so a failure names what it measured.
        let text: String
        /// Left edge of the chip's border box.
        let borderLeft: Double
        /// Right edge of the chip's border box.
        let borderRight: Double
        /// Computed left border width.
        let borderLeftWidth: Double
        /// Computed left padding.
        let paddingLeft: Double
        /// Left edge of the chip's rendered text.
        let textLeft: Double
        /// Right edge of the chip's rendered text.
        let textRight: Double
    }

    /// A note holding a `.listBlock`, the shape 518 footnotes in 173 volumes carry (#1386's scan
    /// at corpus `550a8c5c5`) — with each `(a)` a `<label>` beside its item, as the converter
    /// delivers it since #1371, so the sweep also visits the label that floats where a bullet
    /// would go.
    private static let noteWithList = FRUSRenderNode.footnoteBody(
        id: "fn2", type: .footnote, printedNumber: "2",
        sequentialNumber: 2, displayLabel: "2",
        children: [
            .paragraph([.plainText("The enclosures were:")]),
            .listBlock(type: nil, heading: nil, items: [
                ListItemEntry(lead: [.label([.plainText("(a)")])],
                              children: [.plainText("A memorandum of conversation of June 14, which runs long enough to wrap onto a second line in the footnote column.")]),
                ListItemEntry(lead: [.label([.plainText("(b)")])],
                              children: [.plainText("A draft reply to the Soviet note.")])
            ], trailing: [])
        ]
    )

    /// The reader's page for a document with both notes, built exactly as the macOS and iOS
    /// representables build it (`FRUSDocumentWebView.swift`), loaded into the production
    /// web-view configuration.
    private func loadedHarness(textSize: TextSizePreference) async throws -> OffsetEngineTestHarness {
        let model = FRUSDocumentRenderModel(
            documentId: "frus1961-63v14/d201",
            bodyNodes: [.paragraph([.plainText("The Ambassador called at noon.")])],
            footnotes: [ClassificationChipSerializationTests.sourceWithMarking, Self.noteWithList]
        )
        let html = HTMLTemplate.build(model: model, colorScheme: .light, textSize: textSize)
        let harness = OffsetEngineTestHarness()
        try await harness.load(html)
        return harness
    }

    /// Parses a computed CSS length such as `-24.2px`; `nil` for anything else.
    private func pixels(_ length: String) -> Double? {
        guard length.hasSuffix("px") else { return nil }
        return Double(length.dropLast(2))
    }

    @Test("No block or inline-block inside a footnote item inherits the item's −2.2em hanging indent")
    func noDescendantInheritsTheHangingIndent() async throws {
        let harness = try await loadedHarness(textSize: .medium)
        let raw = try await harness.evaluateString("""
        (() => {
          const items = Array.from(document.querySelectorAll('li.fn-list-item'));
          const describe = (el) => {
            const cls = (el.getAttribute('class') || '').trim();
            return el.tagName.toLowerCase() + (cls ? '.' + cls.split(/\\s+/).join('.') : '');
          };
          const pathBelow = (el, item) => {
            const parts = [];
            for (let n = el; n && n !== item; n = n.parentElement) parts.unshift(describe(n));
            return item.id + ' ' + parts.join(' > ');
          };
          const sweep = [];
          for (const item of items) {
            for (const el of item.querySelectorAll('*')) {
              const cs = getComputedStyle(el);
              if (cs.display === 'inline') continue;
              sweep.push({
                path: pathBelow(el, item),
                tag: el.tagName.toLowerCase(),
                className: el.getAttribute('class') || '',
                inList: el.closest('.frus-list') !== null,
                display: cs.display,
                textIndent: cs.textIndent
              });
            }
          }
          return JSON.stringify({ itemIndents: items.map(i => getComputedStyle(i).textIndent), sweep });
        })()
        """)
        let json = try #require(raw, "the sweep script must return a JSON string")
        let report = try JSONDecoder().decode(SweepReport.self, from: Data(json.utf8))

        // Vacuity guards. Both notes must reach the Footnotes list, and each item must still
        // hang — a sweep of zeroes under an item that no longer indents would prove nothing,
        // and would also mean #985's printed number had stopped hanging in the margin.
        #expect(report.itemIndents.count == 2,
                "both footnotes must render as li.fn-list-item; got \(report.itemIndents)")
        for indent in report.itemIndents {
            let px = try #require(pixels(indent), "unparseable item text-indent \(indent)")
            #expect(px < 0, "the item's own first line must still hang (#985); computed \(indent)")
        }

        // The sweep must have visited the two elements the defect was seen or predicted on.
        #expect(!report.sweep.isEmpty, "the sweep visited no non-inline descendant")
        #expect(report.sweep.contains { $0.className.split(separator: " ").contains("classification-chip") },
                "the sweep must visit the classification chip; visited \(report.sweep.map(\.path))")
        #expect(report.sweep.contains { $0.tag == "li" && $0.inList },
                "the sweep must visit an item of a list inside a note; visited \(report.sweep.map(\.path))")
        #expect(report.sweep.contains { $0.className.split(separator: " ").contains("list-label") },
                "the sweep must visit a list label floated beside its item; visited \(report.sweep.map(\.path))")

        let offenders = report.sweep.filter { $0.textIndent != "0px" }
        #expect(offenders.isEmpty,
                "\(offenders.count) of \(report.sweep.count) non-inline descendants inherit the hanging indent: \(offenders.map { "\($0.path) [\($0.display)] text-indent \($0.textIndent)" })")
    }

    @Test("The classification chip's text starts inside its own border box",
          arguments: TextSizePreference.allCases)
    func chipTextStartsInsideItsBorder(textSize: TextSizePreference) async throws {
        let harness = try await loadedHarness(textSize: textSize)
        let raw = try await harness.evaluateString("""
        (() => {
          const chip = document.querySelector('li.fn-list-item .classification-chip');
          if (!chip) return 'no chip';
          const box = chip.getBoundingClientRect();
          const range = document.createRange();
          range.selectNodeContents(chip);
          const text = range.getBoundingClientRect();
          const cs = getComputedStyle(chip);
          return JSON.stringify({
            text: chip.textContent,
            borderLeft: box.left, borderRight: box.right,
            borderLeftWidth: parseFloat(cs.borderLeftWidth), paddingLeft: parseFloat(cs.paddingLeft),
            textLeft: text.left, textRight: text.right
          });
        })()
        """)
        let json = try #require(raw, "the geometry script must return a string")
        #expect(json != "no chip", "the Footnotes list must carry a classification chip for the source note")
        let chip = try JSONDecoder().decode(ChipGeometry.self, from: Data(json.utf8))

        #expect(chip.text == "Secret; Nodis", "measured the wrong element: \(chip.text)")
        // Half a point of slack for sub-pixel rounding; the defect is 15 px at Medium.
        #expect(chip.textLeft >= chip.borderLeft - 0.5,
                "\(textSize): \"\(chip.text)\" starts \(chip.borderLeft - chip.textLeft) px left of the chip's border (text \(chip.textLeft), border \(chip.borderLeft))")
        let contentLeft = chip.borderLeft + chip.borderLeftWidth + chip.paddingLeft
        #expect(chip.textLeft >= contentLeft - 0.5,
                "\(textSize): the text must start at the chip's padding edge \(contentLeft), not \(chip.textLeft)")
        #expect(chip.textRight <= chip.borderRight + 0.5,
                "\(textSize): the text must end inside the border (text \(chip.textRight), border \(chip.borderRight))")
    }
}

// MARK: - ClassificationChipRenderTests (#2275)

/// Lays out the corpus's longest classification marking in the reader's own web view, at an iPhone 17's width
/// (402 px) and at the 320 px WCAG 2.2's 1.4.10 (Reflow) asks a page to fit without scrolling sideways, and reads
/// what the chip's words do there.
///
/// The chip never wrapped (`white-space: nowrap`), so a long marking ran past its note and, in some documents, off an
/// iPhone's screen: FRUS Explorer Light's audit, which measured the 1,904 markings of 1.1 (1865)'s index in Chromium
/// with the reader's own styles, counted 50 documents whose page scrolled sideways at Medium at 402 px, 373 at 320 px,
/// and 3,283 at Extra Large at 320 px, and the popover, at most 340 px wide, scrolled sideways inside itself for 59
/// at Medium. The 93-character marking here is the longest of them.
///
/// Version history:
///   1.0 — L146 (#2275): initial implementation
@Suite("Reader footnotes — a long classification chip wraps inside the page and its popover (#2275)")
@MainActor
struct ClassificationChipRenderTests {

    /// What the layout script returns.
    private struct Layout: Decodable {
        /// The width the page is laid out at, `document.documentElement.clientWidth`.
        let viewWidth: Double
        /// The page's scrolling width, `document.documentElement.scrollWidth`: wider than `viewWidth` when it scrolls
        /// sideways.
        let pageWidth: Double
        /// The open popover's inner width and its scrolling width.
        let popoverWidth: Double
        let popoverScrollWidth: Double
        /// Each chip's text and the right edge of its box: the Footnotes list's, then the popover's.
        let chipTexts: [String]
        let chipRights: [Double]
    }

    /// The reader's page for a document whose source note prints the longest marking, loaded into the production
    /// web view at `width` by 874 px, an iPhone 17's height.
    private func loaded(textSize: TextSizePreference, width: Double) async throws -> OffsetEngineTestHarness {
        let model = FRUSDocumentRenderModel(
            documentId: "frus1964-68v12/d95",
            bodyNodes: [.paragraph([.plainText("The Ambassador called at noon.")])],
            footnotes: [ClassificationChipSerializationTests.sourceWithLongestMarking]
        )
        let harness = OffsetEngineTestHarness()
        harness.webView.frame = CGRect(x: 0, y: 0, width: width, height: 874)
        try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light, textSize: textSize))
        return harness
    }

    @Test("At an iPhone 17's width and at 320 px, the longest marking scrolls neither the page nor its popover sideways",
          arguments: TextSizePreference.allCases, [402.0, 320.0])
    func theLongestMarkingWraps(textSize: TextSizePreference, width: Double) async throws {
        let harness = try await loaded(textSize: textSize, width: width)
        let raw = try await harness.evaluateString("""
        (() => {
          const root = document.documentElement;
          const aside = document.querySelector('aside.footnote');
          aside.showPopover();
          const chips = [document.querySelector('li.fn-list-item .classification-chip'),
                         aside.querySelector('.classification-chip')].filter(Boolean);
          return JSON.stringify({
            viewWidth: root.clientWidth, pageWidth: root.scrollWidth,
            popoverWidth: aside.clientWidth, popoverScrollWidth: aside.scrollWidth,
            chipTexts: chips.map(c => c.textContent), chipRights: chips.map(c => c.getBoundingClientRect().right)
          });
        })()
        """)
        let json = try #require(raw, "the layout script must return a string")
        let layout = try JSONDecoder().decode(Layout.self, from: Data(json.utf8))
        let key = "\(textSize) at \(Int(width)) px"

        // Vacuity: both chips are drawn, each the whole marking, and the page is laid out at the width asked for.
        #expect(layout.chipTexts == Array(repeating: ClassificationChipSerializationTests.longestMarking, count: 2),
                "\(key): measured the wrong chips: \(layout.chipTexts)")
        #expect(layout.viewWidth == width, "\(key): the page is laid out \(layout.viewWidth) px wide")

        #expect(layout.pageWidth <= width,
                "\(key): the page scrolls sideways, \(layout.pageWidth) px wide in a view \(Int(width)) px wide")
        #expect(layout.popoverScrollWidth <= layout.popoverWidth,
                "\(key): the popover scrolls sideways, \(layout.popoverScrollWidth) px of content in \(layout.popoverWidth) px")
        #expect(layout.chipRights.first.map { $0 <= width } ?? false,
                "\(key): the Footnotes list's chip ends at \(layout.chipRights.first ?? .nan) px, past the page's edge")
    }

    /// What the words script returns, for the Footnotes list's item and for the popover.
    private struct Words: Decodable {
        /// The element just before each chip: its class, its text and its box.
        let classes: [String]
        let texts: [String]
        let widths: [Double]
        let heights: [Double]
        /// The text a selection of the whole note's item gives, which Copy and Look Up receive, and its `textContent`,
        /// which a screen reader and Look Up's context read.
        let selected: String
        let itemText: String
    }

    /// #2275: the words a screen reader says before the marking are hidden from sight, take no room, and stay out of
    /// what a reader selects and copies (`user-select: none`), while the note's text, which a screen reader reads, has
    /// them.
    @Test("The words before each chip are text a screen reader has, drawn nowhere and left out of a selection of the note")
    func theWordsAreHiddenAndUncopied() async throws {
        let harness = try await loaded(textSize: .medium, width: 402)
        let raw = try await harness.evaluateString("""
        (() => {
          const item = document.querySelector('li.fn-list-item');
          const aside = document.querySelector('aside.footnote');
          aside.showPopover();
          const before = [item, aside].map(p => p.querySelector('.classification-chip').previousElementSibling);
          const range = document.createRange();
          range.selectNodeContents(item);
          const selection = window.getSelection();
          selection.removeAllRanges();
          selection.addRange(range);
          const selected = selection.toString();
          selection.removeAllRanges();
          return JSON.stringify({
            classes: before.map(e => e ? (e.getAttribute('class') || '') : 'none'),
            texts: before.map(e => e ? e.textContent : ''),
            widths: before.map(e => e ? e.getBoundingClientRect().width : -1),
            heights: before.map(e => e ? e.getBoundingClientRect().height : -1),
            selected, itemText: item.textContent
          });
        })()
        """)
        let json = try #require(raw, "the words script must return a string")
        let words = try JSONDecoder().decode(Words.self, from: Data(json.utf8))
        let marking = ClassificationChipSerializationTests.longestMarking
        let chipWords = ClassificationChipSerializationTests.chipWords

        #expect(words.classes == ["visually-hidden", "visually-hidden"], "the elements before the chips: \(words.classes)")
        #expect(words.texts == [chipWords, chipWords], "the words before the chips: \(words.texts)")
        #expect(words.widths.allSatisfy { $0 >= 0 && $0 <= 1 } && words.heights.allSatisfy { $0 >= 0 && $0 <= 1 },
                "the words take room: widths \(words.widths), heights \(words.heights)")
        #expect(words.itemText.contains(chipWords + marking), "the note's text lacks the words: \(words.itemText)")
        #expect(words.selected.contains(marking) && words.selected.contains("Johnson Library"),
                "the selection missed the note: \(words.selected.debugDescription)")
        #expect(!words.selected.contains("Classification markings"),
                "a selection of the note takes the hidden words: \(words.selected.debugDescription)")
    }

    /// #2275: the words, like the chip, are `data-skip`, so the page's flat text, which every offset and stored
    /// highlight counts in, is the model's, as `buildFlatText(from:)` writes it, with the words in the page.
    @Test("The words before the chip leave the page's flat text, and so its offsets and highlights, as they were")
    func theWordsLeaveTheOffsetsAlone() async throws {
        let model = FRUSDocumentRenderModel(
            documentId: "frus1964-68v12/d95",
            bodyNodes: [.paragraph([
                .plainText("The Ambassador called at noon."),
                .footnoteMarker(id: "fn1", type: .source, sequentialNumber: 1, displayLabel: nil)
            ])],
            footnotes: [ClassificationChipSerializationTests.sourceWithLongestMarking]
        )
        let harness = OffsetEngineTestHarness()
        try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light, textSize: .medium))
        let words = try await harness.evaluateString(
            "String(document.querySelectorAll('.visually-hidden').length)")
        #expect(words == "2", "the page holds \(words ?? "no") hidden words, so the check proves nothing")
        let flat = try await harness.evalFlatText()
        #expect(flat == buildFlatText(from: model), "the page's flat text: \(flat.debugDescription)")
        #expect(!flat.contains("Classification markings"), "the flat text takes the words: \(flat.debugDescription)")
    }
}
#endif

// MARK: - HighlightInjectionTests (Session 7 #240B follow-up)

/// Verifies that `injectHighlights` places `<mark>` elements using the same
/// flat-text coordinate space as the offset engine, `kOffsetEngineJS` — i.e. it excludes every
/// `data-skip="1"` subtree (footnote-marker labels, figure captions, page-break
/// spans, the broken cross-reference dagger) and counts `<br>` as one character.
///
/// This guards the pre-existing offset-shift bug found in the Session 7 #240B
/// adversarial review: a flat position counter that counted skipped text would
/// drag every highlight after a footnote marker to the left and could emit a
/// boundary-crossing `<mark>` (opened inside a `<button>`, closed outside it).
///
/// Each test derives the highlight's offsets from the document's own flat text
/// (`flatText(of:)`, the offset coordinate space) so the assertions can't drift
/// out of sync with a hand-counted index.
@Suite("FRUSRenderNodeHTMLSerializer — highlight injection")
struct HighlightInjectionTests {

    private let s = FRUSRenderNodeHTMLSerializer()

    private func model(_ body: [FRUSRenderNode]) -> FRUSDocumentRenderModel {
        FRUSDocumentRenderModel(documentId: "doc-1", bodyNodes: body, footnotes: [])
    }

    /// Serialises `body` with a single yellow highlight over the flat-text range of
    /// `substring`. Offsets come from `flatText(of:)`, the exact space stored
    /// `DocumentHighlight` offsets live in.
    ///
    /// **The offsets are minted in UTF-16, and that is the point.** This used
    /// `String.distance`, which counts Swift Characters — the same wrong unit
    /// `injectHighlights` was walking in, so the two agreed and every fixture passed
    /// however wrong the walker was. Every existing ASCII fixture still passes with
    /// `NSString` arithmetic, because the units coincide there; a fixture carrying an
    /// astral character or a combining mark now fails against a Character-counting
    /// walker, which is what the two tests at the end of this suite exist to prove.
    /// Do not "simplify" this back to `distance(from:to:)`.
    private func utf16Range(of substring: String, in flat: String) -> (Int, Int)? {
        let ns = flat as NSString
        let r = ns.range(of: substring)
        guard r.location != NSNotFound else { return nil }
        return (r.location, r.location + r.length)
    }

    private func highlighted(_ body: [FRUSRenderNode], mark substring: String,
                             color: HighlightColor = .yellow) -> String {
        let flat = flatText(of: body)
        guard let (start, end) = utf16Range(of: substring, in: flat) else {
            Issue.record("substring \(substring) not present in flat text \(flat)")
            return ""
        }
        return s.serialize(model(body), includeFootnotes: true,
                           highlights: [ExportHighlight(startOffset: start, endOffset: end, color: color)])
    }

    // MARK: - Baselines (no skipped subtrees)

    @Test("A whole-word highlight wraps exactly that word")
    func baselineWholeWord() {
        let out = highlighted([.paragraph([.plainText("Hello world")])], mark: "world")
        #expect(out.contains("<mark class=\"hl-yellow\">world</mark>"))
        #expect(out.contains("<p class=\"body\">Hello <mark class=\"hl-yellow\">world</mark></p>"))
    }

    @Test("A highlight over an HTML entity counts the entity as one character")
    func highlightOverEntity() {
        // "AT&T" serialises to "AT&amp;T"; flat text is "AT&T", so "&T" is 2..4.
        let out = highlighted([.paragraph([.plainText("AT&T")])], mark: "&T")
        #expect(out.contains("AT<mark class=\"hl-yellow\">&amp;T</mark>"))
    }

    // MARK: - Footnote markers (the reported bug)

    @Test("A highlight after a footnote marker is not dragged onto the marker label")
    func highlightAfterFootnoteMarker() {
        // Flat text = "Text more text" — the marker label "12" is offset-invisible.
        let body: [FRUSRenderNode] = [.paragraph([
            .plainText("Text "),
            .footnoteMarker(id: nil, type: .footnote, sequentialNumber: 12, displayLabel: "12"),
            .plainText("more text")
        ])]
        let out = highlighted(body, mark: "more")
        // The mark opens *after* the button, on the real word "more".
        #expect(out.contains(">12</button><mark class=\"hl-yellow\">more</mark> text"))
        // It must NOT open inside the button on the "12" label (the old bug).
        #expect(!out.contains("<mark class=\"hl-yellow\">12"))
    }

    @Test("A highlight spanning a footnote marker is hoisted around the button")
    func highlightSpanningFootnoteMarker() {
        let body: [FRUSRenderNode] = [.paragraph([
            .plainText("Text "),
            .footnoteMarker(id: nil, type: .footnote, sequentialNumber: 12, displayLabel: "12"),
            .plainText("more text")
        ])]
        // Highlight "Text more" — it straddles the offset-invisible marker.
        let out = highlighted(body, mark: "Text more")
        // The mark closes before the button and reopens after — never wrapping it,
        // so the <mark>/<button> nesting is well-formed.
        #expect(out.contains("<mark class=\"hl-yellow\">Text </mark><button"))
        #expect(out.contains(">12</button><mark class=\"hl-yellow\">more</mark> text"))
        // The button label is never inside a mark.
        #expect(!out.contains("<mark class=\"hl-yellow\">Text <button"))
        #expect(!out.contains("<mark class=\"hl-yellow\">12"))
    }

    // MARK: - Figure captions

    @Test("A highlight after a figure caption ignores the caption text")
    func highlightAfterFigcaption() {
        // Flat text = "After text" — the figure's head and caption are offset-invisible.
        let body: [FRUSRenderNode] = [
            .figureBlock(FigureBlock(image: FigureImageName(volumeId: "v", graphic: "figure_1"),
                                     head: [.plainText("Map of X")],
                                     captions: [[.plainText("After the war")]])),
            .paragraph([.plainText("After text")])
        ]
        let out = highlighted(body, mark: "After")
        // The head and caption survive verbatim, un-marked …
        #expect(out.contains("<div class=\"figure-head\">Map of X</div>"))
        #expect(out.contains("<figcaption><div class=\"figure-caption\">After the war</div></figcaption>"))
        // … and the mark lands on the real word after the figure.
        #expect(out.contains("<mark class=\"hl-yellow\">After</mark> text"))
        #expect(!out.contains("<mark class=\"hl-yellow\">Map"))
    }

    // MARK: - Broken cross-reference dagger (data-skip span)

    @Test("A highlight after a broken cross-reference dagger ignores the dagger")
    func highlightAfterBrokenRefDagger() {
        // Flat text = "See page 1077 now" — the dagger glyph is offset-invisible.
        let broken = BrokenRefInfo(target: "frus1877#pg_1077", reason: "unknownPage",
                                   resolvedVolume: "frus1877", resolvedAnchor: "pg_1077")
        let body: [FRUSRenderNode] = [.paragraph([
            .plainText("See "),
            .crossRefLink(target: "frus1877#pg_1077", volumeId: "frus1877",
                          broken: broken, children: [.plainText("page 1077")]),
            .plainText(" now")
        ])]
        let out = highlighted(body, mark: "now")
        // The dagger span is present and offset-invisible …
        #expect(out.contains("cross-ref-broken-mark") && out.contains("data-skip=\"1\""))
        // … the mark lands on "now", never on the dagger or the link text.
        #expect(out.contains("<mark class=\"hl-yellow\">now</mark>"))
        #expect(!out.contains("<mark class=\"hl-yellow\">\u{2020}"))
        #expect(!out.contains("hl-yellow\">page"))
    }

    @Test("A highlight spanning into the broken-ref link hoists around the dagger")
    func highlightSpanningBrokenRefDagger() {
        let broken = BrokenRefInfo(target: "frus1877#pg_1077", reason: "unknownPage",
                                   resolvedVolume: "frus1877", resolvedAnchor: "pg_1077")
        let body: [FRUSRenderNode] = [.paragraph([
            .plainText("See "),
            .crossRefLink(target: "frus1877#pg_1077", volumeId: "frus1877",
                          broken: broken, children: [.plainText("page 1077")]),
            .plainText(" now")
        ])]
        // "1077 now" straddles the link's trailing dagger and the following text.
        let out = highlighted(body, mark: "1077 now")
        // The mark closes before the dagger span (inside the <a>) and reopens after
        // it (after the </a>) — the dagger is never inside a mark.
        #expect(out.contains("<mark class=\"hl-yellow\">1077</mark>"))
        #expect(!out.contains("<mark class=\"hl-yellow\">\u{2020}"))
        // "now" is still highlighted after the link closes.
        #expect(out.contains("<mark class=\"hl-yellow\"> now</mark>")
                || out.contains("<mark class=\"hl-yellow\">now</mark>"))
    }

    // MARK: - Line breaks (br counts as one flat character)

    @Test("A highlight after a line break lands on the right characters")
    func highlightAfterLineBreak() {
        // Flat text = "ab\ncd" — <br> counts as one "\n" character.
        let body: [FRUSRenderNode] = [.paragraph([
            .plainText("ab"), .lineBreak, .plainText("cd")
        ])]
        let out = highlighted(body, mark: "cd")
        #expect(out.contains("<br><mark class=\"hl-yellow\">cd</mark>"))
        #expect(!out.contains("<mark class=\"hl-yellow\">ab"))
    }

    @Test("A highlight before a line break stops at the break")
    func highlightBeforeLineBreak() {
        let body: [FRUSRenderNode] = [.paragraph([
            .plainText("ab"), .lineBreak, .plainText("cd")
        ])]
        let out = highlighted(body, mark: "ab")
        #expect(out.contains("<mark class=\"hl-yellow\">ab</mark><br>"))
    }

    // MARK: - Page break span

    @Test("A highlight after an empty page-break span ignores it")
    func highlightAfterPageBreak() {
        // Flat text = "abcd" — the page-break span contributes nothing.
        let body: [FRUSRenderNode] = [.paragraph([
            .plainText("ab"), .pageBreak(pageNumber: .arabic(5)), .plainText("cd")
        ])]
        let out = highlighted(body, mark: "cd")
        #expect(out.contains("</span><mark class=\"hl-yellow\">cd</mark>"))
        #expect(!out.contains("<mark class=\"hl-yellow\">ab"))
    }

    // MARK: - Footnote aside (data-skip subtree inside .frus-document)

    @Test("A body-spanning highlight is unaffected by the footnote aside popover")
    func highlightWithFootnoteAside() {
        // The aside popover is emitted inside .frus-document with data-skip="1";
        // its text must not shift or absorb a body highlight.
        let body: [FRUSRenderNode] = [.paragraph([
            .plainText("Alpha"),
            .footnoteMarker(id: nil, type: .footnote, sequentialNumber: 1, displayLabel: "1"),
            .plainText("Bravo")
        ])]
        let footnote = FRUSRenderNode.footnoteBody(
            id: nil, type: .footnote, printedNumber: "1",
            sequentialNumber: 1, displayLabel: "1",
            children: [.paragraph([.plainText("Aside body text.")])]
        )
        let flat = flatText(of: body)   // "AlphaBravo"
        guard let (start, end) = utf16Range(of: "Bravo", in: flat) else {
            Issue.record("fixture substring missing"); return
        }
        let out = s.serialize(
            FRUSDocumentRenderModel(documentId: "doc-1", bodyNodes: body, footnotes: [footnote]),
            includeFootnotes: true,
            highlights: [ExportHighlight(startOffset: start, endOffset: end, color: .green)])
        #expect(out.contains(">1</button><mark class=\"hl-green\">Bravo</mark>"))
        // The aside's own text is never wrapped in a mark.
        #expect(out.contains("Aside body text."))
        #expect(!out.contains("<mark class=\"hl-green\">Aside"))
    }

    // MARK: - The offset unit is UTF-16, not Swift's Character

    // Stored offsets are UTF-16 code-unit positions: the JS `charToNode` map holds one
    // entry per code unit. `injectHighlights` walks by Swift Character, which is a
    // grapheme cluster, so it must advance `flatPos` by `ch.utf16.count` — it advanced by
    // one. Every fixture above is ASCII, where the two units coincide, and the helper
    // used to mint its offsets with `String.distance`, in the walker's own wrong unit;
    // between them nothing in this suite could see the difference. These three can.
    //
    // Counts verified: "𝐀 target here" is 13 Characters / 13 scalars / **14 UTF-16**, and
    // "target" sits at UTF-16 (3,9) against Character (2,8). "Café note" (e + U+0301) is
    // 9 Characters / 10 scalars / **10 UTF-16**, with "note" at (6,10) against (5,9). The
    // pair is deliberate: the astral case also catches a *scalar*-counting walker (the
    // unit the older docs wrongly named), because scalars and Characters agree there,
    // while the combining case separates Character from scalar.

    @Test("An astral character before a highlight does not shift it")
    func astralCharacterDoesNotShiftTheMark() {
        let out = highlighted([.paragraph([.plainText("\u{1D400} target here")])], mark: "target")
        #expect(out.contains("<mark class=\"hl-yellow\">target</mark>"))
        // Counting Characters put the mark one position early, over "arget ".
        #expect(!out.contains("hl-yellow\">arget"))
    }

    @Test("A combining sequence counts as its two UTF-16 units, and the mark stays in the paragraph")
    func combiningSequenceDoesNotShiftTheMark() {
        let out = highlighted([.paragraph([.plainText("Cafe\u{0301} note")])], mark: "note")
        #expect(out.contains("<mark class=\"hl-yellow\">note</mark>"))
        // The failure was not a shifted mark but an unclosed one: with the counter
        // permanently short, `openEnd == flatPos` never held and the `</mark>` was
        // emitted at end of document, past the paragraph and the document div.
        #expect(!out.contains("</p></div></mark>"))
    }

    @Test("An astral character INSIDE the highlighted span does not lengthen it")
    func astralCharacterInsideTheSpan() {
        let out = highlighted([.paragraph([.plainText("pre \u{1D400}mark post")])],
                              mark: "\u{1D400}mark")
        #expect(out.contains("<mark class=\"hl-yellow\">\u{1D400}mark</mark>"))
        // A six-Character span read against a six-UTF-16-unit range swallowed the space.
        #expect(!out.contains("\u{1D400}mark </mark>"))
    }

    // MARK: - List parts (#1371): skip elements nested in skip elements of the same tag

    /// A list's labels and other children are drawn in `data-skip` spans and divs that hold
    /// elements of their own tag — a small-caps span in a label, a page-break span in an aside,
    /// a closer div in the trailing div — so the walker ends each skip only at the close tag at
    /// its own depth. The highlights sit after all of it, in an item and in the paragraph after
    /// the list, the way the HTML collection export and its preview paint them.
    @Test("A highlight after a list's labels, page break, footnote marker and closer lands on its own words")
    func highlightsAfterNestedListPartsLandOnTheirWords() async throws {
        let model = try await ListShapeFixtures.renderModel("""
        <div type="document" xml:id="d1">
          <p>Opening paragraph.</p>
          <list>
            <label><hi rend="smallcaps">a</hi>.</label>
            <item>First item text.</item>
            <pb facs="0101" n="101" xml:id="pg_101"/>
            <label>b<note n="1" xml:id="d1fn1">A note on the label.</note>.</label>
            <item>Second item text.</item>
            <closer><salute>Sincerely,</salute><signed>Henry A. Kissinger</signed></closer>
          </list>
          <p>Closing paragraph.</p>
        </div>
        """)
        let flat = buildFlatText(from: model)
        #expect(flat == "Opening paragraph.First item text.Second item text.Closing paragraph.")
        let marks: [(String, HighlightColor)] = [("Second item text.", .yellow), ("Closing paragraph.", .green)]
        let highlights = try marks.map { text, color in
            let (start, end) = try #require(utf16Range(of: text, in: flat))
            return ExportHighlight(startOffset: start, endOffset: end, color: color)
        }
        let out = s.serialize(model, includeFootnotes: true, highlights: highlights)
        // The shapes under test are really in the page: a same-tag span inside a label with text
        // after it, a page-break span inside an aside span, a button inside a label, a closer div
        // inside the trailing div.
        for shape in ["<span class=\"list-label\" data-skip=\"1\"><span class=\"small-caps\">a</span>.</span>",
                      "<span class=\"list-aside\" data-skip=\"1\"><span class=\"page-break\" data-skip=\"1\"",
                      "<span class=\"list-label\" data-skip=\"1\">b<button",
                      "<div class=\"list-trailing\" data-skip=\"1\"><span class=\"list-aside\" data-skip=\"1\"><div class=\"letter-closer\">"] {
            #expect(out.contains(shape), "the serializer no longer draws \(shape)")
        }
        #expect(out.contains("<mark class=\"hl-yellow\">Second item text.</mark>"),
                "the item's highlight moved: \(out)")
        #expect(out.contains("<mark class=\"hl-green\">Closing paragraph.</mark>"),
                "the highlight after the list moved: \(out)")
        #expect(out.components(separatedBy: "<mark").count == 3, "a mark opened inside a list part: \(out)")
    }
}

// MARK: - ExternalRefTargetRoundTripTests

/// An external `<ref target>` must survive the trip from serializer to tap handler intact.
///
/// ## The bug
/// The cross-ref href was built with `.urlPathAllowed`, which permits **both `/` and `:`**. An
/// external target therefore arrived at `FRUSURLSchemeHandler.dispatch(url:)` already split:
/// `http://would.be` became `frusexplorer://doc/http://would.be`, whose path components are
/// `["http:", "would.be"]` — read as target `"http:"` in a **volume named `would.be`**. Tapping an
/// external link offered to download a volume that does not exist. The broken-ref branch of the
/// same function already guarded this and said so in a comment; the ordinary branch did not.
///
/// Corpus scale: 83 of 1,964,788 `<ref target>` values contain `/` or `:` — 53 `http`, 14 `https`,
/// 16 `mailto`. Some are real (`https://history.state.gov/historicaldocuments`,
/// `mailto:history@state.gov`); the 18 inside document bodies are autolink noise (#659). Both kinds
/// were broken the same way.
///
/// ## Why a round trip
/// Asserting the emitted string alone would pin an encoding without proving it decodes back, and
/// asserting the resolver alone would pass while the serializer still split the value. The two
/// halves are only correct *together*, so the test walks the real path: serialize → parse the href
/// with the parse `dispatch(url:)` calls → resolve.
///
/// Version history:
///   1.0 — build 38: external targets misrouted as volume ids
///   1.1 — FRUSCoreKit, part 1: resolves through FRUSCoreKit's `FRUSURLScheme`, so the package's
///          FRUSCoreKitTests runs it too
///   1.2 — Session 2026-10-06 (FRUS Explorer Light, S9b): parses the href with
///          `FRUSURLScheme.readerLink(from:)`, the parse `dispatch(url:)` now calls, where it kept a
///          copy of it
@Suite("External ref target round trip")
struct ExternalRefTargetRoundTripTests {

    private let serializer = FRUSRenderNodeHTMLSerializer()

    /// Extracts the `frusexplorer://` href the serializer emitted for a cross-ref.
    private func emittedHref(target: String, volumeId: String? = nil) throws -> URL {
        let node = FRUSRenderNode.crossRefLink(
            target: target, volumeId: volumeId, broken: nil,
            children: [.plainText("link")])
        let html = serializer.serialize(
            FRUSDocumentRenderModel(documentId: "d303", bodyNodes: [node], footnotes: []))
        let match = try #require(html.firstMatch(of: /href="(frusexplorer:\/\/[^"]+)"/),
                                 "no frusexplorer href emitted for \(target)")
        return try #require(URL(string: String(match.1)), "emitted href is not a URL")
    }

    /// Reads the href as `FRUSURLSchemeHandler.dispatch(url:)` does (`FRUSURLScheme.readerLink(from:)`),
    /// then resolves its target.
    private func resolve(_ url: URL) -> CrossRefDestination {
        guard case .crossReference(let target, let volumeId, _) = FRUSURLScheme.readerLink(from: url) else {
            return .unresolved
        }
        return FRUSURLScheme.resolveCrossRefTarget(target, volumeId: volumeId)
    }

    @Test("An http target round-trips to .external, not to a volume named after its host",
          arguments: ["http://would.be",
                      "http://bookstore.gpo.gov",
                      "https://history.state.gov/historicaldocuments",
                      "mailto:history@state.gov"])
    func externalTargetsSurvive(_ target: String) throws {
        let url = try emittedHref(target: target)
        guard case .external(let resolved) = resolve(url) else {
            Issue.record("""
                \(target) did not resolve to .external — it resolved to \(resolve(url)). Before the \
                fix this became a document lookup in a volume named after the URL's host, which \
                offered to download a volume that does not exist.
                """)
            return
        }
        #expect(resolved.absoluteString == target,
                "the target was mangled in transit: \(resolved.absoluteString) != \(target)")
    }

    /// The other 1.96M targets must be unaffected — including the two-component form, where the
    /// separating slash between target and volume id is structural and must stay literal.
    @Test("Ordinary cross-references are unchanged")
    func ordinaryTargetsUnaffected() throws {
        let sameVolume = try emittedHref(target: "d42")
        guard case .document(let vol, let doc) = resolve(sameVolume) else {
            Issue.record("d42 no longer resolves to a document"); return
        }
        #expect(vol == nil && doc == "d42")

        let crossVolume = try emittedHref(target: "d42", volumeId: "frus1969-76v01")
        guard case .document(let vol2, let doc2) = resolve(crossVolume) else {
            Issue.record("cross-volume target no longer resolves to a document"); return
        }
        #expect(doc2 == "d42")
        #expect(vol2 == "frus1969-76v01",
                "the separator between target and volume id must stay a literal '/'")
    }
}
